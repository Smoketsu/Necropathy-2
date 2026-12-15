## CombatCues: one canvas for the player's locator and a bounded set of enemy tells.
## Keep the simulation untouched. Slot generations distinguish a hit from a new spawn.
extends Control

const U := preload("res://scripts/data/ui_data.gd")
const C := preload("res://scripts/data/combat_data.gd")
const E := preload("res://scripts/data/enemy_data.gd")

## Stage identity, so restarting or taking a portal clears old wounds.
var swarm: EnemySwarm
## The swarm reuses the same slots across portals.
var stage: int = 0
## Generation last drawn for each slot.
var generation := PackedInt32Array()
## Highest health seen per generation, including overhealth on staged enemies.
var peak := PackedFloat32Array()
## Last observed health fraction.
var health := PackedFloat32Array()
## Trailing edge of the last burst of damage.
var chip := PackedFloat32Array()
## Simulation time when the last hit landed.
var hit := PackedFloat32Array()
## Slots ordered by attack priority, then distance, bounded by CUE_LIMIT.
var slots := PackedInt32Array()
## Corresponding screen anchors.
var anchors := PackedVector2Array()
## Lower scores take precedence. A negative score indicates an imminent attack.
var scores := PackedFloat32Array()
## Projected player locator, hidden with a negative y.
var locator := Vector2.UP
## Stage clock at the last refresh.
var clock: float = 0.0
## Trailing fraction for the player's HP bar.
var player_chip: float = 0.0


func _ready() -> void:
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	for a in [generation, peak, health, chip, hit]:
		a.resize(C.ALIVE_CAP)


func update(sim: Sim, cam: Camera3D, hero: Vector3) -> void:
	if swarm != sim.swarm or clock > sim.t or stage != sim.depth:
		stage = sim.depth
		swarm = sim.swarm
		generation.fill(-1)
		player_chip = 0.0
	var drain: float = maxf(0.0, sim.t - clock) / U.CHIP_TIME
	clock = sim.t
	player_chip = maxf(sim.hp / sim.max_hp, player_chip - drain)
	slots.clear()
	anchors.clear()
	scores.clear()
	locator = Vector2.UP
	var crown := hero + Vector3.UP * 2.28
	if sim.host.size() >= U.LOCATOR_HOST and not cam.is_position_behind(crown):
		locator = cam.unproject_position(crown)
	var limit: float = U.CUE_RANGE * U.CUE_RANGE
	for i in C.ALIVE_CAP:
		if not swarm.alive[i]:
			continue
		var ceiling: float = maxf(swarm.hp_max[i], swarm.hp[i])
		peak[i] = ceiling if generation[i] != swarm.gen[i] else maxf(peak[i], ceiling)
		var fraction: float = clampf(swarm.hp[i] / maxf(peak[i], 0.001), 0.0, 1.0)
		if generation[i] != swarm.gen[i]:
			generation[i] = swarm.gen[i]
			chip[i] = 1.0
			hit[i] = clock if fraction < 1.0 else -INF
		elif fraction < health[i]:
			hit[i] = clock
		health[i] = fraction
		chip[i] = maxf(fraction, chip[i] - drain)
		var centre: Vector3 = swarm.centre(i)
		var dist: float = centre.distance_squared_to(hero)
		if dist >= limit:
			continue
		var kind: Dictionary = E.KINDS[swarm.kind[i]]
		if kind.get("boss", false) or kind.get("miniboss", false):
			continue
		var kit: EnemyBehavior = sim.spawner.behaviours[swarm.kind[i]]
		var warning: bool = kit != null and WorldSprites.strike_time(kit, i) >= 0.0
		if not warning and clock - hit[i] >= U.CUE_LIFE:
			continue
		var head := centre + Vector3.UP * (swarm.ctr[i] + 0.28)
		if cam.is_position_behind(head):
			continue
		var at := cam.unproject_position(head).round()
		if at.y < 105 or at.y > size.y - 62 or at.x < 32 or at.x > size.x - 32:
			continue
		if locator.y > 0 and absf(at.x - locator.x) < 40 and absf(at.y - locator.y) < 28:
			continue
		_offer(i, at, dist - limit if warning else dist)
	queue_redraw()


## Reject overlaps before drawing. A more urgent cue can displace a stale one.
func _offer(i: int, at: Vector2, score: float) -> void:
	var rank: int = scores.bsearch(score)
	if rank >= U.CUE_LIMIT:
		return
	for j in range(slots.size() - 1, -1, -1):
		if absf(anchors[j].x - at.x) < 54 and absf(anchors[j].y - at.y) < 24:
			if j < rank:
				return
	for j in range(slots.size() - 1, rank - 1, -1):
		if (absf(anchors[j].x - at.x) < 54 and absf(anchors[j].y - at.y) < 24):
			slots.remove_at(j)
			anchors.remove_at(j)
			scores.remove_at(j)
	if slots.size() == U.CUE_LIMIT:
		slots.resize(U.CUE_LIMIT - 1)
		anchors.resize(U.CUE_LIMIT - 1)
		scores.resize(U.CUE_LIMIT - 1)
	slots.insert(rank, i)
	anchors.insert(rank, at)
	scores.insert(rank, score)


func _draw() -> void:
	if locator.y > 0:
		var caret := PackedVector2Array([locator + Vector2(-10,-7), locator, locator + Vector2(10,-7)])
		draw_polyline(caret, U.BAR_BACK, 8.0, true)
		draw_polyline(caret, U.SOUL, 4.0, true)
	for j in slots.size():
		var i: int = slots[j]
		var at: Vector2 = anchors[j]
		var warning: bool = scores[j] < 0.0
		var alpha: float = 1.0 if warning else clampf((U.CUE_LIFE - clock + hit[i]) * 3.0, 0.0, 1.0)
		var elite: bool = E.KINDS[swarm.kind[i]].get("elite", false)
		draw_rect(Rect2(at - Vector2(24, 5), Vector2(48, 10)), Color(U.GOLD if elite else U.BAR_BACK, alpha))
		draw_rect(Rect2(at - Vector2(23, 4), Vector2(46, 8)), Color(U.BAR_BACK, alpha))
		draw_rect(Rect2(at - Vector2(21, 2), Vector2(42 * chip[i], 4)), Color(U.CHIP, alpha))
		draw_rect(Rect2(at - Vector2(21, 2), Vector2(42 * health[i], 4)), Color(U.CRIMSON, alpha))
		if warning:
			draw_circle(at, 10, U.BAR_BACK)
			draw_circle(at, 8, U.CRIMSON)
			draw_rect(Rect2(at - Vector2(1.5, 6), Vector2(3, 7)), Color.WHITE)
			draw_circle(at + Vector2(0, 4), 1.6, Color.WHITE)
