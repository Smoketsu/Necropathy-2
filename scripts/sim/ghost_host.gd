## GhostHost: the Bone Ring of ghosts (GDD §4), shared by every summon class. A ghost
## has no world position of its own: only a post relative to the necromancer (angle,
## radius, height) and its attack state. Melee classes stand on the ring; ranged and
## support classes stand inside it and slightly above. Classes are interleaved
## around each ring so no class bunches up on one side. Each class owns a contiguous
## run of ghost indices [first, first + count) and steps them itself (SummonClass);
## the host only lays the posts out, holds the per-ghost state, and keeps the list of
## enemies already claimed by a striking ghost this tick. The ring is re-laid out
## whenever a class's wanted ghost count changes (a level-up, the Ghost Count stat),
## capped at ARMY_CAP in slot order. Ghosts cannot be hurt and block nothing; the
## follow lag is drawing only (the view does it).
class_name GhostHost
extends RefCounted

const H := preload("res://scripts/data/host_data.gd")

## Arsenal slot of the class each ghost belongs to.
var owner: PackedInt32Array = PackedInt32Array()
## Post angle of each ghost, rad, relative to the necromancer's facing.
var post_angle: PackedFloat32Array = PackedFloat32Array()
## Post distance of each ghost from the necromancer, m.
var post_radius: PackedFloat32Array = PackedFloat32Array()
## Post height of each ghost above the necromancer's feet, m.
var post_height: PackedFloat32Array = PackedFloat32Array()
## Seconds until each ghost may attack again.
var timer: PackedFloat32Array = PackedFloat32Array()
## Seconds into the current strike of each ghost (-1 = on its post).
var strike_t: PackedFloat32Array = PackedFloat32Array()
## Enemy slot each striking ghost flies at (-1 = none).
var target: PackedInt32Array = PackedInt32Array()
## The target slot's EnemySwarm.gen when it was claimed (a changed gen = it died).
var target_gen: PackedInt32Array = PackedInt32Array()
## Sim tick of each ghost's latest slash (Skeleton Warrior) or arrow (Skeleton Archer; -1 =
## none since the last layout). Written by the class for the view to draw; the sim never reads it back.
var slash_tick: PackedInt32Array = PackedInt32Array()
## World facing of each ghost's latest slash or arrow on the ground plane, rad (atan2(z, x), as post angles).
var slash_yaw: PackedFloat32Array = PackedFloat32Array()
## Sim tick each Bone Hound last leapt (-1 = none since the last layout); its pounce lasts
## 2 × its `travel` s from then. The hound reads it to time its bite; the view draws the arc.
var pounce_tick: PackedInt32Array = PackedInt32Array()
## Landing point of each Bone Hound's latest pounce (the prey's body centre when it leapt), m.
var pounce_at: PackedVector3Array = PackedVector3Array()
## Ghosts per Arsenal slot as last laid out (0 for spells and empty slots).
var counts: PackedInt32Array = PackedInt32Array()
## Outer ring radius for the current host size, m.
var radius: float = H.RING_RADIUS_MIN
## Enemy slots claimed by a striking ghost this tick (so two ghosts do not chase one enemy).
var claimed: PackedInt32Array = PackedInt32Array()
## Strikes and shots started by all ghosts this run.
var attacks: int = 0


## Number of ghosts.
func size() -> int:
	return owner.size()


## Re-lays the ring if any class's wanted ghost count changed. Called once a tick by Arsenal.
func sync(sim: Sim) -> void:
	var weapons: Array[Weapon] = sim.arsenal.weapons
	var want := PackedInt32Array()
	var left: int = H.ARMY_CAP
	for w: Weapon in weapons:
		var n: int = 0
		if w is SummonClass:
			n = mini(left, (w as SummonClass).wanted_ghosts(sim))
		left -= n
		want.append(n)
	if want != counts:
		_layout(sim, want)


## Fills `claimed` with the targets of ghosts already mid-strike (or a hound mid-leap, before
## its bite). Called once a tick before the classes step.
func begin_tick() -> void:
	claimed.clear()
	for k in size():
		if target[k] >= 0:
			claimed.append(target[k])


## World position of ghost k's post for a necromancer at feet p facing f (unit, x z).
func post_pos(k: int, p: Vector3, f: Vector2) -> Vector3:
	var a: float = atan2(f.y, f.x) + post_angle[k]
	var r: float = post_radius[k]
	return p + Vector3(cos(a) * r, post_height[k], sin(a) * r)


func _layout(sim: Sim, want: PackedInt32Array) -> void:
	counts = want
	var total: int = 0
	for n: int in want:
		total += n
	owner.resize(total)
	post_angle.resize(total)
	post_radius.resize(total)
	post_height.resize(total)
	timer.resize(total)
	strike_t.resize(total)
	target.resize(total)
	target_gen.resize(total)
	slash_tick.resize(total)
	slash_yaw.resize(total)
	pounce_tick.resize(total)
	pounce_at.resize(total)
	radius = lerpf(H.RING_RADIUS_MIN, H.RING_RADIUS_MAX, float(total) / float(H.ARMY_CAP))
	# Contiguous index runs per class, in slot order.
	var first := PackedInt32Array()
	var k: int = 0
	for s in want.size():
		first.append(k)
		var w: Weapon = sim.arsenal.weapons[s]
		if w is SummonClass:
			var sc := w as SummonClass
			sc.first = k
			sc.count = want[s]
			var iv: float = sc.attack_interval(sim)
			for j in want[s]:
				owner[k + j] = s
				timer[k + j] = iv * float(j) / float(want[s])  # staggered so attacks ripple
				strike_t[k + j] = -1.0
				target[k + j] = -1
				target_gen[k + j] = 0
				slash_tick[k + j] = -1
				slash_yaw[k + j] = 0.0
				pounce_tick[k + j] = -1
				pounce_at[k + j] = Vector3.ZERO
		k += want[s]
	# Posts: classes interleaved round-robin around the outer (melee) and inner rings.
	for inner_ring in [false, true]:
		var order := PackedInt32Array()
		var most: int = 0
		for n: int in want:
			most = maxi(most, n)
		for j in most:
			for s in want.size():
				var w2: Weapon = sim.arsenal.weapons[s]
				if j < want[s] and (w2 as SummonClass).inner() == inner_ring:
					order.append(first[s] + j)
		var m: int = order.size()
		for i in m:
			var g: int = order[i]
			if inner_ring:
				post_angle[g] = TAU * (float(i) + 0.5) / float(m)
				post_radius[g] = radius * H.INNER_RADIUS_SHARE
				post_height[g] = H.INNER_POST_HEIGHT
			else:
				post_angle[g] = TAU * float(i) / float(m)
				post_radius[g] = radius
				post_height[g] = H.POST_HEIGHT
