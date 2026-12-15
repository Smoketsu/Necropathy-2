## WorldFx: the view's cheap combat effects (GDD §11, §15.0 "Skeleton Warrior rework" and
## "Cheap combat effects"): the Skeleton Warrior's slash arcs, impact bursts where hits
## land, cores and trails on the necromancer's shots, Shadow Blast ground rings with a centre
## flash, death puffs and a flash at the staff on each spell cast, coloured per weapon
## (an evolution brighter, bigger and recoloured), and the enemies' bolts: a crimson-gold
## trail behind each and a burst where it ends (read from HostileShots), Soul Chains' lightning links
## (jagged flashes, from ARC events), a glow and orbit trail on each Orb Shield orb, and every held weapon's own
## shapes from Weapon.marks() (the M2 spells' swings, beams, telegraphs, clouds, auras and tethers) and the later classes'
## moments (_classes(): the Skeleton Mage's orb in flight, the leap and dive marks, the Grave Rogue's dash
## streak, the Frost Wraith's chill ring and the ice on frozen enemies). Everything is one MultiMesh of 2 × 2
## quads with the procedural additive shader (shaders/fx.gdshader): one draw call, no
## textures; each frame the instances are written into one float buffer and handed over in
## one call. The pooled effects (bursts, puffs, rings, flashes) live in a fixed ring of
## POOL_CAP slots, a new one replacing the oldest; trails and arcs are drawn straight from
## the sim's shots and ghosts each frame. Events come from the sim's FxEvents (attached here,
## drained each frame). View only: it reads the Sim, never changes its state, and uses no
## RNG; timing runs on view time. Numbers in FxData.
class_name WorldFx
extends MultiMeshInstance3D

const FX := preload("res://scripts/data/fx_data.gd")
const C := preload("res://scripts/data/combat_data.gd")
const HD := preload("res://scripts/data/hostile_data.gd")
const S := preload("res://scripts/data/stat_data.gd")

## Low three bits of INSTANCE_CUSTOM.x. Higher bits select a player spell motif.
const SHAPE_BITS: int = 3

## Quad types shared with fx.gdshader.
enum Shape { DOT, RING, CRESCENT, STREAK, BOLT, BEAM, HOSTILE, WAKE }

## Floats per instance in the MultiMesh buffer: a 3 × 4 transform, a colour, custom data.
const STRIDE: int = 20

## The instance buffer, rewritten each frame (instance_count × STRIDE floats).
var buf: PackedFloat32Array = PackedFloat32Array()
## Instances written this frame.
var n: int = 0
## The batch's MultiMesh.
var mm: MultiMesh
## User preference, separate from whether this frame has any geometry to draw.
var effects_enabled: bool = true
## View time, s (drives the pooled effects; never read by the Sim).
var view_t: float = 0.0
## Shared batch shader. Its clock advances only during a visible view update.
var fx_material: ShaderMaterial
## The camera's basis this frame (billboards face it).
var cam_basis: Basis = Basis.IDENTITY
## The camera's position this frame, m (trails turn their flat side to it).
var cam_pos: Vector3 = Vector3.ZERO

# --- The pool of short-lived effects (index = slot, 0..POOL_CAP-1) ---------------------

## Shape of each pooled effect (Shape; DOT faces the camera, RING lies on the ground).
var p_shape: PackedInt32Array = PackedInt32Array()
## Centre of each pooled effect when it began, m.
var p_pos: PackedVector3Array = PackedVector3Array()
## Drift of each pooled effect over its whole life, m (a puff rises).
var p_drift: PackedVector3Array = PackedVector3Array()
## Radius of each pooled effect at its start and at its end, m.
var p_size0: PackedFloat32Array = PackedFloat32Array()
## See p_size0.
var p_size1: PackedFloat32Array = PackedFloat32Array()
## Share of the life over which the size grows from p_size0 to p_size1 (0..1; it holds after).
var p_grow: PackedFloat32Array = PackedFloat32Array()
## View time each pooled effect began, s.
var p_born: PackedFloat32Array = PackedFloat32Array()
## Life of each pooled effect, s (<= 0 = a free slot).
var p_life: PackedFloat32Array = PackedFloat32Array()
## Colour of each pooled effect (alpha = peak strength).
var p_col: PackedColorArray = PackedColorArray()
## Second number of each pooled effect: a BOLT's jag seed (another shape ignores it).
var p_aux: PackedFloat32Array = PackedFloat32Array()
## Next pool slot to fill (the oldest effect is replaced when the pool is full).
var head: int = 0
## View time each shot slot was first seen alive, s (-1 = free last frame; index = Shots slot).
var trail_born: PackedFloat32Array = PackedFloat32Array()
## View time each enemy bolt slot was first seen alive, s (-1 = free last frame; index = HostileShots slot).
var h_born: PackedFloat32Array = PackedFloat32Array()
## Where each enemy bolt was last seen, m (its burst goes there when it ends).
var h_last: PackedVector3Array = PackedVector3Array()
## Counter giving each lightning link its own jag pattern (view only; never the sim's RNG).
var arc_seed: int = 0
## Instances drawn last frame (the debug readout).
var drawn: int = 0


func _ready() -> void:
	var quad := QuadMesh.new()
	quad.size = Vector2(2.0, 2.0)  # unit half-extents: an instance's basis carries its size
	var mat := ShaderMaterial.new()
	fx_material = mat
	mat.shader = load("res://shaders/fx.gdshader")
	mat.set_shader_parameter("sweep_share", FX.SLASH_SWEEP_SHARE)
	quad.material = mat
	mm = MultiMesh.new()
	mm.transform_format = MultiMesh.TRANSFORM_3D
	mm.use_colors = true
	mm.use_custom_data = true
	mm.mesh = quad
	mm.instance_count = FX.ARC_CAP + FX.POOL_CAP + FX.FX_PER_SHOT * (C.SHOT_POOL + HD.SHOT_POOL) + FX.BODY_FX_CAP + FX.SPELL_FX_CAP + FX.CLASS_FX_CAP
	visible = false
	mm.visible_instance_count = 0
	multimesh = mm
	cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	custom_aabb = AABB(Vector3(-200, -100, -200), Vector3(400, 300, 400))  # effects roam the whole map
	buf.resize(mm.instance_count * STRIDE)
	p_shape.resize(FX.POOL_CAP)
	p_pos.resize(FX.POOL_CAP)
	p_drift.resize(FX.POOL_CAP)
	p_size0.resize(FX.POOL_CAP)
	p_size1.resize(FX.POOL_CAP)
	p_grow.resize(FX.POOL_CAP)
	p_born.resize(FX.POOL_CAP)
	p_life.resize(FX.POOL_CAP)
	p_col.resize(FX.POOL_CAP)
	p_aux.resize(FX.POOL_CAP)
	trail_born.resize(C.SHOT_POOL)
	trail_born.fill(-1.0)
	h_born.resize(HD.SHOT_POOL)
	h_born.fill(-1.0)
	h_last.resize(HD.SHOT_POOL)


## Draws this frame's effects. `sprites` holds where each ghost is drawn. Attaches the
## sim's event list on first use, and drains it.
func update(sim: Sim, sprites: WorldSprites, delta: float) -> void:
	if sim.fx == null:
		sim.fx = FxEvents.new()
	if not effects_enabled:
		if visible:
			# Clear old trails and impacts so a toggle cannot replay them on a new shot.
			trail_born.fill(-1.0)
			h_born.fill(-1.0)
			p_life.fill(0.0)
			mm.visible_instance_count = 0
			visible = false
		drawn = 0
		sim.fx.clear()  # effects switched off: drop the events, draw nothing
		return
	view_t += delta
	fx_material.set_shader_parameter("phase_seconds", fmod(view_t, TAU * 60.0))
	var cam: Camera3D = get_viewport().get_camera_3d()
	if cam != null:
		cam_basis = cam.global_transform.basis
		cam_pos = cam.global_position
	_take_events(sim)
	n = 0
	_hostile(sim)
	_slashes(sim, sprites)
	_trails(sim)
	_bodies(sim, sprites)
	_weapon_marks(sim, sprites)
	_classes(sim, sprites)
	_pool()
	if n > 0:
		# Attenuate stacked friendly glows without reducing projectile coverage.
		fx_material.set_shader_parameter("pressure", smoothstep(FX.SOFT_START, FX.SOFT_FULL, float(n)))
		mm.buffer = buf
	mm.visible_instance_count = n
	visible = n > 0
	drawn = n


## Colour, size factor and current motif of effects from weapon `id` in its current form.
func _look(sim: Sim, id: String) -> Array:
	var cols: Array = FX.WEAPON_COLORS.get(id, [])
	if cols.is_empty():
		return [FX.DEFAULT_COLOR, 1.0, 0]
	var w: Weapon = sim.arsenal.weapon(id)
	var evo: bool = w != null and w.evolved
	var motif: int = FX.SPELL_MOTIFS.get(id, 0)
	if evo and motif != 0:
		motif += 1
	return [cols[1] if evo else cols[0], FX.EVOLVED_SCALE if evo else 1.0, motif]


## Pack the motif at creation so a pooled blast retains its original form across an evolution.
static func _styled(shape: int, look: Array) -> int:
	return shape | (int(look[2]) << SHAPE_BITS)


## Turns the sim's events since the last frame into pooled effects, then empties the list.
func _take_events(sim: Sim) -> void:
	var ev: FxEvents = sim.fx
	for e in ev.size():
		var at: Vector3 = ev.pos[e]
		match ev.kind[e]:
			FxEvents.Kind.HIT:
				var look: Array = _look(sim, ev.src[e])
				var k: float = look[1]
				var hc: Color = look[0]
				hc.a *= FX.HIT_ALPHA
				_spawn(Shape.DOT, at, Vector3.ZERO, FX.HIT_SIZE_START * k, FX.HIT_SIZE_END * k, 1.0, FX.HIT_TIME, hc, 1.0)
			FxEvents.Kind.DEATH:
				var r: float = ev.a[e]
				_spawn(Shape.DOT, at, Vector3(0.0, FX.DEATH_RISE, 0.0), r * FX.DEATH_SIZE_START, r * FX.DEATH_SIZE_END, 1.0, FX.DEATH_TIME, FX.DEATH_COLOR, 2.0)
			FxEvents.Kind.BLAST:
				var look2: Array = _look(sim, ev.src[e])
				var r2: float = ev.a[e]
				var gy: float = sim.ground.height(at.x, at.z)
				for j in FX.RING_SAMPLES:  # the flat ring sits on the highest ground under it, so no hill buries part of it
					var ang: float = TAU * float(j) / float(FX.RING_SAMPLES)
					gy = maxf(gy, sim.ground.height(at.x + cos(ang) * r2, at.z + sin(ang) * r2))
				var ground := Vector3(at.x, gy + FX.RING_LIFT, at.z)
				_spawn(_styled(Shape.RING, look2), ground, Vector3.ZERO, 0.0, r2, FX.RING_GROW_SHARE, FX.RING_TIME, look2[0])
				_spawn(Shape.DOT, at, Vector3.ZERO, r2 * FX.FLASH_SHARE, r2 * FX.FLASH_SHARE * 0.6, 1.0, FX.FLASH_TIME, look2[0])
			FxEvents.Kind.CAST:
				var look3: Array = _look(sim, ev.src[e])
				var f: Vector2 = sim.motor.facing
				var staff: Vector3 = at + Vector3(f.x * FX.CAST_AHEAD, FX.CAST_UP, f.y * FX.CAST_AHEAD)
				var s: float = FX.CAST_SIZE * float(look3[1])
				_spawn(Shape.DOT, staff, Vector3.ZERO, s, s * 0.5, 1.0, FX.CAST_TIME, look3[0])
			FxEvents.Kind.ARC:
				var look4: Array = _look(sim, ev.src[e])
				var from: Vector3 = at
				if ev.src[e] != "" and sim.arsenal.weapon(ev.src[e]) != null and from.distance_to(sim.motor.pos) < 2.0:
					var f2: Vector2 = sim.motor.facing  # the first link leaves from the staff's head
					from = at + Vector3(f2.x * FX.CAST_AHEAD, FX.CAST_UP, f2.y * FX.CAST_AHEAD)
				arc_seed += 1
				_spawn(_styled(Shape.BOLT, look4), from, ev.to[e] - from, FX.ARC_WIDTH * float(look4[1]), 0.0, 1.0, FX.ARC_TIME, look4[0], float(arc_seed % 97))
	ev.clear()


## Starts one pooled effect in the next slot (replacing the oldest when the pool is full).
## A BOLT runs from `at` along `drift` (it does not move), `size0` m wide, with jag seed `aux`.
func _spawn(shape: int, at: Vector3, drift: Vector3, size0: float, size1: float, grow: float, life: float, col: Color, aux: float = 0.0) -> void:
	var i: int = head
	head = (head + 1) % FX.POOL_CAP
	p_shape[i] = shape
	p_pos[i] = at
	p_drift[i] = drift
	p_size0[i] = size0
	p_size1[i] = size1
	p_grow[i] = grow
	p_born[i] = view_t
	p_life[i] = life
	p_col[i] = col
	p_aux[i] = aux


## Draws every live pooled effect: it grows, drifts and fades out over its life.
func _pool() -> void:
	for i in FX.POOL_CAP:
		if p_life[i] <= 0.0:
			continue
		var u: float = (view_t - p_born[i]) / p_life[i]
		if u >= 1.0:
			p_life[i] = 0.0
			continue
		var size: float = lerpf(p_size0[i], p_size1[i], minf(1.0, u / p_grow[i]))
		var col: Color = p_col[i]
		col.a *= 1.0 - u * u
		var kind: int = p_shape[i] & ((1 << SHAPE_BITS) - 1)
		if kind == Shape.BOLT:
			var v: Vector3 = p_drift[i] * 0.5
			var mid: Vector3 = p_pos[i] + v
			var side: Vector3 = v.cross(cam_pos - mid)
			if side.length_squared() > 0.0001 and v.length_squared() > 0.0001:
				side = side.normalized() * p_size0[i]
				emit(p_shape[i], mid, v, side, v.cross(side).normalized() * 0.01, col, u, p_aux[i], 0.0)
			continue
		var at: Vector3 = p_pos[i] + p_drift[i] * u
		if kind == Shape.RING:
			emit(p_shape[i], at, Vector3(size, 0.0, 0.0), Vector3(0.0, 0.0, -size), Vector3(0.0, size, 0.0), col, u, FX.RING_WIDTH, 0.0)
		else:
			emit(p_shape[i], at, cam_basis.x * size, cam_basis.y * size, cam_basis.z * size, col, u, 0.0, p_aux[i])


## A compact tip in the same additive batch as the trail. Its axes stay visible even
## when a shot flies down the sightline or has not yet travelled far enough for a trail.
func _core(at: Vector3, radius: float, col: Color, shape: int = Shape.DOT) -> void:
	emit(shape, at, cam_basis.x * radius, cam_basis.y * radius, cam_basis.z * radius, col, 0.0, 0.0, 0.0)


## A core and a directional wake. Shadow Blast's cosmetic shards are already drawn
## by its blast ring. Meteor Call also has zero hit radius but needs a falling core.
func _trails(sim: Sim) -> void:
	var shots: Shots = sim.shots
	for b in C.SHOT_POOL:
		if shots.life[b] <= 0.0:
			trail_born[b] = -1.0
			continue
		if trail_born[b] < 0.0:
			trail_born[b] = view_t
		if shots.src[b] == "shadow_blast":
			continue
		var look: Array = _look(sim, shots.src[b])
		var k: float = look[1]
		var radius: float = FX.METEOR_CORE if shots.src[b] == "meteor_call" else FX.SHOT_CORE
		_core(shots.pos[b], radius * k, look[0])
		if shots.hit_radius[b] <= 0.0:
			continue
		var d: Vector3 = shots.dir[b]
		var half: float = 0.5 * shots.speed[b] * minf(FX.TRAIL_TIME, view_t - trail_born[b])
		if half < 0.05:
			continue
		var side: Vector3 = d.cross(cam_pos - shots.pos[b])
		if side.length_squared() < 0.0001:
			continue  # flying straight at the camera: nothing to see of a trail
		side = side.normalized() * FX.TRAIL_WIDTH * k
		var col: Color = look[0]
		col.a *= FX.TRAIL_ALPHA
		emit(_styled(Shape.STREAK, look), shots.pos[b] - d * half, d * half, side, d.cross(side).normalized() * 0.01, col, 0.0, 0.0, 0.0)


## A crimson-gold streak behind every enemy bolt (as long as HOSTILE_TRAIL_TIME of its flight,
## never longer than it has flown), and a gold burst where one ended since the last frame
## (it hit the necromancer, struck the ground or ran out). The burst is spawned before this
## frame's pool is drawn, so it shows at once.
func _hostile(sim: Sim) -> void:
	var hs: HostileShots = sim.hostile_shots
	for b in HD.SHOT_POOL:
		if hs.life[b] <= 0.0:
			if h_born[b] >= 0.0:
				_spawn(Shape.DOT, h_last[b], Vector3.ZERO, FX.HOSTILE_HIT_SIZE_START, FX.HOSTILE_HIT_SIZE_END, 1.0, FX.HOSTILE_HIT_TIME, FX.HOSTILE_HIT_COLOR)
				h_born[b] = -1.0
			continue
		if h_born[b] < 0.0:
			h_born[b] = view_t
		h_last[b] = hs.pos[b]
		_core(hs.pos[b], FX.HOSTILE_CORE, FX.HOSTILE_TRAIL_COLOR, Shape.HOSTILE)
		var v: Vector3 = hs.vel[b]
		var spd: float = v.length()
		if spd < 0.01:
			continue
		var d: Vector3 = v / spd
		var half: float = 0.5 * spd * minf(FX.HOSTILE_TRAIL_TIME, view_t - h_born[b])
		if half < 0.05:
			continue
		var side: Vector3 = d.cross(cam_pos - hs.pos[b])
		if side.length_squared() < 0.0001:
			continue  # flying straight at the camera
		side = side.normalized() * FX.HOSTILE_TRAIL_WIDTH
		emit(Shape.WAKE, hs.pos[b] - d * half, d * half, side, d.cross(side).normalized() * 0.01, FX.HOSTILE_TRAIL_COLOR, 0.0, 0.0, 0.0)


## A glow on every weapon body (Orb Shield's orbs) where WorldSprites drew it, and a short
## streak trailing it along its orbit (the ring turns toward +angle, so the trail lies the other way).
func _bodies(sim: Sim, sprites: WorldSprites) -> void:
	for j in sprites.body_at.size():
		var look: Array = _look(sim, sprites.body_src[j])
		var k: float = look[1]
		var at: Vector3 = sprites.body_at[j]
		var col: Color = look[0]
		col.a *= FX.ORB_GLOW_ALPHA
		var g: float = FX.ORB_GLOW_SIZE * k
		emit(_styled(Shape.DOT, look), at, cam_basis.x * g, cam_basis.y * g, cam_basis.z * g, col, 0.0, 0.0, 0.0)
		var off: Vector3 = at - sprites.player_pos
		var tangent := Vector3(-off.z, 0.0, off.x)
		if tangent.length_squared() < 0.0001:
			continue
		var d: Vector3 = tangent.normalized()
		var half: float = FX.ORB_TRAIL_LENGTH * k * 0.5
		var side: Vector3 = d.cross(cam_pos - at)
		if side.length_squared() < 0.0001:
			continue
		side = side.normalized() * FX.ORB_TRAIL_WIDTH * k
		var tc: Color = look[0]
		tc.a *= FX.ORB_TRAIL_ALPHA
		emit(_styled(Shape.STREAK, look), at - d * half, d * half, side, d.cross(side).normalized() * 0.01, tc, 0.0, 0.0, 0.0)


## One crescent per warrior ghost that slashed within SLASH_TIME, at its drawn position,
## sized to its real reach and arc, sweeping across the cone in front of it.
func _slashes(sim: Sim, sprites: WorldSprites) -> void:
	var host: GhostHost = sim.host
	for g in mini(host.size(), sprites.ghost_at.size()):
		if host.slash_tick[g] < 0:
			continue
		var age: float = float(sim.ticks - host.slash_tick[g]) * MovementData.TICK
		if age >= FX.SLASH_TIME:
			continue
		var w := sim.arsenal.weapons[host.owner[g]] as SummonClass
		if not w.stats.has("arc"):
			continue  # an archer's shot: its arrow and trail are the effect
		var r: float = w.reach(sim)
		var yaw: float = host.slash_yaw[g]
		var fwd := Vector3(cos(yaw), 0.0, sin(yaw))
		var right := Vector3(-fwd.z, 0.0, fwd.x)
		var u: float = age / FX.SLASH_TIME
		var col: Color = FX.SLASH_COLOR_EVOLVED if w.evolved else FX.SLASH_COLOR
		col.a *= 1.0 - u * u  # holds, then fades out
		var at: Vector3 = sprites.ghost_at[g] + Vector3(0.0, FX.SLASH_HEIGHT, 0.0)
		emit(Shape.CRESCENT, at, right * r, fwd * r, Vector3.UP * r, col, u, FX.SLASH_INNER, float(w.stats["arc"]))


## Every held weapon's own shapes this frame (Weapon.marks(): the six M2 spells' swings, beams,
## telegraphs, clouds, auras and tethers), in its colour; at most SPELL_FX_CAP of them. Flat shapes lie
## on the highest ground under them; anchored ones follow the necromancer's drawn position.
func _weapon_marks(sim: Sim, sprites: WorldSprites) -> void:
	var shift: Vector3 = sprites.player_pos - sim.motor.pos
	var list: Array = []
	var start: int = n
	# Moving spells lost their sprite fallback while FX is on. Draw their marks before
	# optional ground details so a full mark budget cannot hide an incoming wheel.
	for moving: bool in [true, false]:
		_marks_pass(sim, shift, list, start, moving)


## Append one priority group against the same per-frame mark budget.
func _marks_pass(sim: Sim, shift: Vector3, list: Array, start: int, moving: bool) -> void:
	for w: Weapon in sim.arsenal.weapons:
		if (w.id in FX.MOVING_PROPS) != moving:
			continue
		list.clear()
		w.marks(sim, list)
		if list.is_empty():
			continue
		var look: Array = _look(sim, w.id)
		for m: Dictionary in list:
			if n - start >= FX.SPELL_FX_CAP:
				return
			var col: Color = look[0]
			col.a *= float(m.get("k", 1.0))
			var off: Vector3 = shift if m.get("anchor", false) else Vector3.ZERO
			var at: Vector3 = m["at"] + off
			match String(m["type"]):
				"arc":
					var yaw: float = m["yaw"]
					var r: float = m["r"]
					var fwd := Vector3(cos(yaw), 0.0, sin(yaw))
					var right := Vector3(-fwd.z, 0.0, fwd.x) * (-1.0 if m.get("flip", false) else 1.0)
					emit(_styled(Shape.CRESCENT, look), at, right * r, fwd * r, Vector3.UP * r, col, float(m.get("u", 0.5)), FX.SPELL_ARC_INNER, float(m["half"]))
				"ring", "disc":
					var r2: float = m["r"]
					var gy: float = sim.ground.height(at.x, at.z)
					for j in FX.RING_SAMPLES:
						var ang: float = TAU * float(j) / float(FX.RING_SAMPLES)
						gy = maxf(gy, sim.ground.height(at.x + cos(ang) * r2, at.z + sin(ang) * r2))
					var g := Vector3(at.x, gy + FX.RING_LIFT, at.z)
					if m["type"] == "ring":
						emit(_styled(Shape.RING, look), g, Vector3(r2, 0.0, 0.0), Vector3(0.0, 0.0, -r2), Vector3(0.0, r2, 0.0), col, 0.0, float(m.get("w", FX.RING_WIDTH)), 0.0)
					else:
						emit(_styled(Shape.DOT, look), g, Vector3(r2, 0.0, 0.0), Vector3(0.0, 0.0, -r2), Vector3(0.0, r2, 0.0), col, 0.0, 0.0, 0.0)
				"glow":
					var r3: float = m["r"]
					# Only the wheel hub carries the eye. The fainter trail stays soft.
					var mark_shape: int = _styled(Shape.DOT, look)
					if w.id == "wheel_of_eyes" and float(m.get("k", 1.0)) < FX.WHEEL_HUB_STRENGTH:
						mark_shape = Shape.DOT
					emit(mark_shape, at, cam_basis.x * r3, cam_basis.y * r3, cam_basis.z * r3, col, 0.0, 0.0, 0.0)
				"beam", "tether":
					var to: Vector3 = m["to"] + off
					var v: Vector3 = (to - at) * 0.5
					var mid: Vector3 = at + v
					var side: Vector3 = v.cross(cam_pos - mid)
					if side.length_squared() < 0.0001 or v.length_squared() < 0.0001:
						continue
					side = side.normalized() * float(m["w"])
					var bolt: bool = m["type"] == "tether"
					emit(_styled(Shape.BOLT if bolt else Shape.BEAM, look), mid, v, side, v.cross(side).normalized() * 0.01, col, 0.25 if bolt else 0.0, float(m.get("seed", 0.0)), 0.0)


## Writes one instance: shape, centre, the quad's x / y / z axes (half-extents, m), colour,
## age (0..1) and the shape's two parameters. Past the batch's size the instance is dropped.
func emit(shape: int, at: Vector3, x: Vector3, y: Vector3, z: Vector3, col: Color, age: float, p1: float, p2: float) -> void:
	if n >= mm.instance_count:
		return
	var o: int = n * STRIDE
	buf[o] = x.x
	buf[o + 1] = y.x
	buf[o + 2] = z.x
	buf[o + 3] = at.x
	buf[o + 4] = x.y
	buf[o + 5] = y.y
	buf[o + 6] = z.y
	buf[o + 7] = at.y
	buf[o + 8] = x.z
	buf[o + 9] = y.z
	buf[o + 10] = z.z
	buf[o + 11] = at.z
	buf[o + 12] = col.r
	buf[o + 13] = col.g
	buf[o + 14] = col.b
	buf[o + 15] = col.a
	buf[o + 16] = float(shape)
	buf[o + 17] = age
	buf[o + 18] = p1
	buf[o + 19] = p2
	n += 1


## The later summon classes' moments (GDD §15.0 "Five more summon classes"), read from the host and the
## classes each frame: a Skeleton Mage's orb on its arc from where the mage is drawn to its burst point; a
## shrinking ring on the mark under a Corpse Abomination's leap or a Crypt Gargoyle's dive while it drops;
## a streak along a Grave Rogue's lane while it dashes; a faint ring of each Frost Wraith's chill; a pale
## glint on every enemy a Frost Wraith holds frozen. The bursts, stomps, dives and freezes themselves are
## BLAST events (rings and flashes in the pool).
func _classes(sim: Sim, sprites: WorldSprites) -> void:
	var host: GhostHost = sim.host
	var area: float = sim.stats.value(S.Stat.AREA)
	for g in mini(host.size(), sprites.ghost_at.size()):
		var w := sim.arsenal.weapons[host.owner[g]] as SummonClass
		var look: Array = _look(sim, w.id)
		var col: Color = look[0]
		var k: float = look[1]
		if w is SkeletonMage and host.target[g] >= 0 and host.slash_tick[g] >= 0:
			var u: float = float(sim.ticks - host.slash_tick[g]) * MovementData.TICK / float(w.stats["travel"])
			if u < 1.0:
				var from: Vector3 = sprites.ghost_at[g] + Vector3(0.0, FX.LOB_FROM_UP, 0.0)
				var at: Vector3 = SkeletonMage.lob_pos(from, host.pounce_at[g], u, FX.LOB_HEIGHT)
				var gs: float = FX.LOB_GLOW * k
				var gc: Color = col
				gc.a *= FX.LOB_GLOW_ALPHA
				emit(Shape.DOT, at, cam_basis.x * gs, cam_basis.y * gs, cam_basis.z * gs, gc, 0.0, 0.0, 0.0)
				var cs: float = FX.LOB_CORE * k
				emit(Shape.DOT, at, cam_basis.x * cs, cam_basis.y * cs, cam_basis.z * cs, FX.LOB_CORE_COLOR, 0.0, 0.0, 0.0)
		elif w is FrostWraith:
			var ar: float = float(w.stats["aura_radius"]) * area
			var ac: Color = col
			ac.a *= FX.AURA_ALPHA
			var foot: Vector3 = sprites.ghost_at[g]
			var gy: float = sim.ground.height(foot.x, foot.z) + FX.RING_LIFT
			emit(Shape.RING, Vector3(foot.x, gy, foot.z), Vector3(ar, 0.0, 0.0), Vector3(0.0, 0.0, -ar), Vector3(0.0, ar, 0.0), ac, 0.0, FX.AURA_WIDTH, 0.0)
		if host.pounce_tick[g] < 0:
			continue
		var t: float = float(w.stats.get("travel", 0.0))
		var age: float = float(sim.ticks - host.pounce_tick[g]) * MovementData.TICK
		if t <= 0.0 or age >= 2.0 * t:
			continue
		if FX.SORTIE_MARKS.has(w.id) and age < t:  # the mark under a leap or a dive, closing to the real radius
			var r: float = float(w.stats[FX.SORTIE_MARKS[w.id]]) * area * lerpf(FX.MARK_START, 1.0, age / t)
			var m: Vector3 = host.pounce_at[g]
			var my: float = sim.ground.height(m.x, m.z) + FX.RING_LIFT
			var mc: Color = col
			mc.a *= FX.MARK_ALPHA
			emit(Shape.RING, Vector3(m.x, my, m.z), Vector3(r, 0.0, 0.0), Vector3(0.0, 0.0, -r), Vector3(0.0, r, 0.0), mc, 0.0, FX.MARK_WIDTH, 0.0)
		if w is GraveRogue and g - w.first < (w as GraveRogue).lane_from.size():  # the dash streak, fading over the dash
			var a: Vector3 = (w as GraveRogue).lane_from[g - w.first]
			var b: Vector3 = host.pounce_at[g]
			var half: Vector3 = (b - a) * 0.5
			var mid: Vector3 = a + half
			var side: Vector3 = half.cross(cam_pos - mid)
			if side.length_squared() > 0.0001 and half.length_squared() > 0.0001:
				side = side.normalized() * FX.DASH_WIDTH * k
				var dc: Color = col
				dc.a *= FX.DASH_ALPHA * (1.0 - age / (2.0 * t))
				emit(Shape.STREAK, mid, half, side, half.cross(side).normalized() * 0.01, dc, 0.0, 0.0, 0.0)
	for w2: Weapon in sim.arsenal.weapons:  # the ice on frozen enemies
		if not w2 is FrostWraith:
			continue
		var fl: SlowList = (w2 as FrostWraith).freezes
		var ic: Color = FX.ICE_COLOR_EVOLVED if w2.evolved else FX.ICE_COLOR
		for n2 in fl.slot.size():
			var i: int = fl.slot[n2]
			if sim.swarm.alive[i] == 0 or sim.swarm.gen[i] != fl.gen[n2] or fl.factor[n2] > FX.ICE_MAX_FACTOR:
				continue  # dead, reused, or a boss only slowed: no ice
			var s2: float = sim.swarm.radius[i] * FX.ICE_SIZE
			emit(Shape.DOT, sim.swarm.centre(i), cam_basis.x * s2, cam_basis.y * s2, cam_basis.z * s2, ic, 0.0, 0.0, 0.0)

