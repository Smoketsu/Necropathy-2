## WorldSprites: draws everything in the Sim that is a billboard (GDD §11, §13): the
## necromancer, every enemy kind, the ghosts of every summon class, the bodies a weapon
## shows around the necromancer (Orb Shield's orbs), the fallback shots and bolts, soul crystals, gold, map objects and the Coin Jars. One MultiMesh per sprite (made the
## first time that sprite is needed), filled from the front each frame and cut with
## visible_instance_count, so a new kind, class, shot or object needs no change
## here: it only names its sprite in its data. The ghost ring is drawn around a
## lagged copy of the necromancer (GHOST_FOLLOW_LAG); that lag is drawing only.
## Figures that are rigged 3D models (ModelData) go to `models` instead, at the same
## positions. Combat Effects owns flying shots and moving spells independently of Models.
class_name WorldSprites
extends Node3D

const PD := preload("res://scripts/data/poi_data.gd")
const V := preload("res://scripts/data/view_data.gd")
const H := preload("res://scripts/data/host_data.gd")
const C := preload("res://scripts/data/combat_data.gd")
const R := preload("res://scripts/data/run_data.gd")
const E := preload("res://scripts/data/enemy_data.gd")
const HD := preload("res://scripts/data/hostile_data.gd")
const FX := preload("res://scripts/data/fx_data.gd")

## Necromancer position the ghost ring is drawn around: lags the real one by GHOST_FOLLOW_LAG, m.
var ring_pos: Vector3 = Vector3.ZERO
## Necromancer facing the ghost ring is drawn with, smoothed like ring_pos (unit, x z).
var ring_facing: Vector2 = Vector2(0.0, -1.0)
## One MultiMesh per layer key ("<kind>:<sprite path>"); view only, never iterated for gameplay.
var layers: Dictionary = {}
## Instances filled this frame per layer key.
var used: Dictionary = {}
## The upright billboard shader.
var sprite_shader: Shader
## The additive soul-teal ghost shader.
var ghost_shader: Shader
## Draws the figures that are 3D models (null = every figure is a billboard).
var models: WorldModels = null
## Where each ghost was drawn this frame (feet, m; index = ghost): WorldFx puts the slash arcs there.
var ghost_at: PackedVector3Array = PackedVector3Array()
## Where each weapon body (Weapon.bodies(): Orb Shield's orbs) was drawn this frame (its centre, m):
## WorldFx puts their glow and trails there.
var body_at: PackedVector3Array = PackedVector3Array()
## Weapon id of each body in body_at.
var body_src: PackedStringArray = PackedStringArray()
## Scratch list of one weapon's body offsets.
var body_off: PackedVector3Array = PackedVector3Array()
## Scratch list of one weapon's prop feet positions (Weapon.props()), m.
var prop_at: PackedVector3Array = PackedVector3Array()


func _init() -> void:
	sprite_shader = load("res://shaders/billboard.gdshader")
	ghost_shader = load("res://shaders/ghost.gdshader")


## Where the necromancer is drawn this frame, m: its position smoothed between the last two sim
## ticks (set by Main before update(); drawing only).
var player_pos: Vector3 = Vector3.ZERO


## The necromancer's billboard (the character's sprite, CharacterData "sprite"; set by Main).
var player_sprite: String = "res://assets/sprites/necromancer.png"


## Draws the sim as it is now. cam_right: the camera's right on the ground plane; player_flip: ±1.
func update(sim: Sim, delta: float, cam_right: Vector3, player_flip: float, effects_enabled: bool) -> void:
	var m: NecroMotor = sim.motor
	if models != null:
		models.begin(delta)
	var cast: bool = false  # a spell fired since the last frame (the model's cast animation); WorldFx drains the events after
	if sim.fx != null:
		for e in sim.fx.size():
			cast = cast or sim.fx.kind[e] == FxEvents.Kind.CAST
	if models == null or not models.put_player(m, player_pos, sim.damage_taken, cast):
		_put("p:necromancer", player_sprite, sprite_shader, 1, 1.0, player_pos, player_flip)

	# Ghosts: posts around a lagged necromancer (drawing only); a striking ghost flies to its target.
	var k: float = 1.0 - exp(-delta / H.GHOST_FOLLOW_LAG)
	ring_pos = ring_pos.lerp(player_pos, k)
	if ring_pos.distance_to(player_pos) > 30.0:
		ring_pos = player_pos  # a teleport; do not stream across the map
	var f: Vector2 = ring_facing.lerp(m.facing, k)
	ring_facing = f.normalized() if f.length() > 0.01 else m.facing
	var host: GhostHost = sim.host
	ghost_at.resize(host.size())
	for g in host.size():
		var w := sim.arsenal.weapons[host.owner[g]] as SummonClass
		var p: Vector3 = w.ghost_pos(sim, g, ring_pos, ring_facing)  # its post (a Crypt Gargoyle: its orbit)
		p.y = maxf(p.y, sim.ground.height(p.x, p.z) + 0.1)  # keep posts out of hillsides
		var flip: float = player_flip
		var prog: float = w.strike_progress(sim, g)
		var heading: Vector2 = ring_facing  # a model ghost faces the necromancer's way, or its target mid-strike
		var age: float = 1e9  # seconds since its latest slash or shot (large = none)
		var modelled: bool = models != null and models.has_ghost_model(String(w.row["id"]))  # its attack clip replaces the lunge
		if host.slash_tick[g] >= 0:  # a warrior's slash (an archer's shot): face it; a billboard lunges toward it (recoil)
			age = float(sim.ticks - host.slash_tick[g]) * MovementData.TICK
			if age < FX.SLASH_HOLD or (modelled and host.timer[g] > 0.0 and host.timer[g] <= FX.SLASH_HOLD):
				heading = Vector2(cos(host.slash_yaw[g]), sin(host.slash_yaw[g]))  # a model winding up faces its last slash's way
				flip = _face_flip(heading, cam_right, flip)
			if age < FX.SWING_TIME and not modelled:
				var u: float = age / FX.SWING_TIME
				var lunge: float = FX.SWING_LUNGE if w.stats.has("arc") else FX.SHOT_KICK
				p += Vector3(heading.x, 0.0, heading.y) * lunge * sin(PI * u)
		var flight: float = -1.0  # normalised flight time, contact at 0.5, negative at rest
		if host.pounce_tick[g] >= 0:  # a hound's pounce (an abomination's leap, a rogue's dash, a gargoyle's dive): out and back
			var pu: float = float(sim.ticks - host.pounce_tick[g]) * MovementData.TICK / (2.0 * float(w.stats["travel"]))
			if pu < 1.0:
				flight = pu
				var at: Vector3 = host.pounce_at[g] - Vector3(0.0, 0.5, 0.0)  # feet a little under the prey's centre
				heading = Vector2(at.x - p.x, at.z - p.z) * (1.0 if pu < 0.5 else -1.0)
				flip = _face_flip(heading, cam_right, flip)
				p = BoneHounds.pounce_pos(p, at, pu, float(FX.POUNCE_HEIGHTS.get(w.id, FX.POUNCE_HEIGHT)))
		ghost_at[g] = p
		if not w.ghost_visible(sim, g):
			continue  # burst and not re-formed yet (a Powder Wraith)
		if prog >= 0.0:
			var e: Vector3 = sim.swarm.centre(host.target[g]) - Vector3(0.0, 0.6, 0.0)
			heading = Vector2(e.x - p.x, e.z - p.z)
			p = p.lerp(e, prog)
			var side: float = (e - m.pos).dot(cam_right)
			flip = signf(side) if absf(side) > 0.01 else flip
		if models != null and models.put_ghost(String(w.row["id"]), g, p, heading, Vector2(m.vel.x, m.vel.z).length(), w.evolved, age, host.timer[g], flight):
			continue
		_put("g:" + String(w.row["sprite"]), w.row["sprite"], ghost_shader, H.ARMY_CAP, float(V.GHOST_SCALES.get(w.id, 1.0)), p, flip)

	# Weapon bodies (Orb Shield's orbs): offsets from the necromancer, around where he is drawn.
	body_at.clear()
	body_src.clear()
	for w: Weapon in sim.arsenal.weapons:
		body_off.clear()
		w.bodies(sim, body_off)
		for off: Vector3 in body_off:
			var bp: Vector3 = player_pos + off
			body_at.append(bp)
			body_src.append(w.id)
			if not effects_enabled:
				_put("b:" + String(w.row["sprite"]), w.row["sprite"], sprite_shader, V.BODY_CAP, 1.0, bp - Vector3(0.0, V.BODY_SPRITE_DROP, 0.0), 1.0)

	# Weapon props (Weapon.props(): mines, wheels, wall spikes): world-fixed feet positions.
	for w: Weapon in sim.arsenal.weapons:
		# Only moving props with a complete WorldFx replacement switch renderers.
		# A mine, wall or corpse still needs its physical marker under the telegraph.
		if effects_enabled and w.id in FX.MOVING_PROPS:
			continue
		prop_at.clear()
		w.props(sim, prop_at)
		for q: Vector3 in prop_at:
			_put("p:" + String(w.row["sprite"]), w.row["sprite"], sprite_shader, V.PROP_CAP, float(V.PROP_SCALES.get(String(w.row["sprite"]), 1.0)), q, 1.0)

	# Enemies by kind.
	var sw: EnemySwarm = sim.swarm
	for i in C.ALIVE_CAP:
		if sw.alive[i] == 0:
			continue
		var ep := Vector3(sw.xs[i], sw.ys[i], sw.zs[i])
		var slam_in: float = -1.0  # seconds until its slam goes off (Sir Alaric's model times its hammer by it)
		var behavior: EnemyBehavior = sim.spawner.behaviours[sw.kind[i]]
		var kit := behavior as CovenantKit
		var heading := Vector2.ZERO
		if models != null and E.KINDS[sw.kind[i]].get("act", "") == "black_tide":
			slam_in = strike_time(behavior, i)
			# Keep the shell and the charging crew aligned with the actual danger arc or lane.
			if behavior is ShieldKit:
				var shield := behavior as ShieldKit
				heading = Vector2(shield.face_x[i], shield.face_z[i])
			elif kit != null and kit.mode[i] in [CovenantKit.AIM, CovenantKit.CHARGE_WARN, CovenantKit.CHARGE]:
				heading = Vector2(kit.dir_x[i], kit.dir_z[i])
		elif kit != null and kit.mode[i] == CovenantKit.SLAM_WARN:
			slam_in = kit.timer[i]
		if models != null and models.put_enemy(sw, i, ep, m.pos, slam_in, heading):
			continue
		var spr: String = E.KINDS[sw.kind[i]]["sprite"]
		_put("e:" + spr, spr, sprite_shader, C.ALIVE_CAP, 1.0, ep, 1.0 if (m.pos - ep).dot(cam_right) >= 0.0 else -1.0)

	# Use the setting, since the FX batch can be empty on the frame before a shot.
	if not effects_enabled:
		_shot_sprites(sim, cam_right)

	# Pickups.
	var pk: Pickups = sim.pickups
	for i in R.PICKUP_POOL:
		if pk.alive[i] == 0:
			continue
		if models != null:
			models.put_pickup(pk.kind[i], i, pk.pos[i])
			continue
		var spr3: String = V.GOLD_SPRITE if pk.kind[i] == Pickups.GOLD else V.CRYSTAL_SPRITE
		_put("k:" + spr3, spr3, sprite_shader, R.PICKUP_POOL, V.PICKUP_SCALE, pk.pos[i] - Vector3(0.0, 0.2, 0.0), 1.0)

	# Map objects.
	for o: MapObject in sim.objects:
		if o is RibVault or o is PactAltar:
			continue  # static architecture, even with character models off
		if o.alive and o.sprite != "" and (models == null or not models.put_object(o)):
			_put("o:" + o.sprite, o.sprite, sprite_shader, V.OBJECT_CAP, 1.0, o.pos, 1.0)

	# Coin Jars (a prop each, or a billboard without models).
	var jars: CoinJars = sim.jars
	for j in jars.placed():
		if jars.alive[j] == 1 and (models == null or not models.put_jar(j, jars.pos[j])):
			_put("j:", PD.JAR_SPRITE, sprite_shader, PD.JAR_CAP, 1.0, jars.pos[j], 1.0)

	for key: String in layers:
		# Keep empty layers out of the WebGL render list, as for baked crowds.
		WorldModels._show(layers[key], int(used.get(key, 0)))
	used.clear()
	if models != null:
		models.finish()


## Combat Effects off. Both sides still need a visible projectile, including on the first frame.
func _shot_sprites(sim: Sim, cam_right: Vector3) -> void:
	# Shots by sprite.
	var shots: Shots = sim.shots
	for b in C.SHOT_POOL:
		if shots.life[b] <= 0.0:
			continue
		var spr2: String = shots.sprites[shots.sprite[b]]
		_put("s:" + spr2, spr2, sprite_shader, C.SHOT_POOL, 1.0, shots.pos[b] - Vector3(0.0, 0.08, 0.0),
				1.0 if shots.dir[b].dot(cam_right) >= 0.0 else -1.0)

	# Hostile bolts.
	var hs: HostileShots = sim.hostile_shots
	for b in HD.SHOT_POOL:
		if hs.life[b] > 0.0:
			_put("h:", HD.BOLT_SPRITE, sprite_shader, HD.SHOT_POOL, 1.0, hs.pos[b] - Vector3(0.0, HD.BOLT_SPRITE_DROP, 0.0),
					1.0 if hs.vel[b].dot(cam_right) >= 0.0 else -1.0)


## A billboard's flip (±1) to look along `heading` (x, z): +1 when it points to the camera's
## right; `keep` when it points straight at or away from the camera.
func _face_flip(heading: Vector2, cam_right: Vector3, keep: float) -> float:
	var side: float = heading.x * cam_right.x + heading.y * cam_right.z
	return signf(side) if absf(side) > 0.01 else keep


func _put(key: String, path: String, shader: Shader, cap: int, scale: float, p: Vector3, flip: float) -> void:
	var mm: MultiMesh = layers.get(key)
	if mm == null:
		mm = _make(path, shader, cap, scale)
		layers[key] = mm
	var n: int = int(used.get(key, 0))
	if n >= mm.instance_count:
		return
	mm.set_instance_transform(n, Transform3D(Basis.IDENTITY, p))
	mm.set_instance_custom_data(n, Color(flip, 0.0, 0.0, 0.0))
	used[key] = n + 1


## One MultiMesh of upright billboards for one sprite, origin at the sprite's feet.
func _make(path: String, shader: Shader, count: int, scale: float) -> MultiMesh:
	var tex: Texture2D = load(path)
	var quad := QuadMesh.new()
	quad.size = tex.get_size() * V.PIXEL_SIZE * scale
	quad.center_offset = Vector3(0.0, quad.size.y * 0.5, 0.0)
	var mat := ShaderMaterial.new()
	mat.shader = shader
	mat.set_shader_parameter("tex", tex)
	if shader == ghost_shader:
		mat.set_shader_parameter("tint", V.GHOST_TINT)
	quad.material = mat
	var mmesh := MultiMesh.new()
	mmesh.transform_format = MultiMesh.TRANSFORM_3D
	mmesh.use_custom_data = true
	mmesh.mesh = quad
	mmesh.instance_count = count
	mmesh.visible_instance_count = 0
	var mi := MultiMeshInstance3D.new()
	mi.multimesh = mmesh
	mi.visible = false
	mmesh.set_meta("mmi", mi)
	mi.custom_aabb = AABB(Vector3(-200, -100, -200), Vector3(400, 300, 400))  # instances roam the whole map
	add_child(mi)
	return mmesh


## Seconds to a strike, read from the same timers as the warnings.
## Moving barrages have independent marks. Use the earliest pending impact.
static func strike_time(behavior: EnemyBehavior, i: int) -> float:
	if behavior is KegKit:
		return (behavior as KegKit).fuse_left[i]
	if behavior is HolyGroundKit:
		var caster := behavior as HolyGroundKit
		return caster.timer[i] if caster.mode[i] == HolyGroundKit.AIM else -1.0
	var kit := behavior as CovenantKit
	if kit == null:
		return -1.0
	if kit.mode[i] in [CovenantKit.AIM, CovenantKit.CHARGE_WARN, CovenantKit.SLAM_WARN, TideMinibossKit.BARRAGE]:
		return kit.timer[i]
	var next: float = INF
	if kit is BossKit:
		for strike: Dictionary in (kit as BossKit).strikes:
			if float(strike["warn"]) > 0.0:
				next = minf(next, float(strike["warn"]))
	elif kit is TideMinibossKit:
		for time: float in (kit as TideMinibossKit).st:
			if time > 0.0:
				next = minf(next, time)
	return next if is_finite(next) else -1.0
