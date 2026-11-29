## GhostHost: the ring of Warrior ghosts (GDD §4). A ghost has no world position of
## its own: only a post on the Bone Ring around the necromancer and a strike timer.
## When its timer runs out, a ghost claims the nearest enemy within STRIKE_RANGE of
## the necromancer (not already claimed by another ghost), flies to it for
## STRIKE_TRAVEL_TIME, the hit lands, and it snaps back to its post. Ghosts cannot
## be hurt and block nothing. The follow lag is drawing only (the view does it).
class_name GhostHost
extends RefCounted

const H := preload("res://scripts/data/host_data.gd")

## Post angle of each ghost on the ring, rad, relative to the necromancer's facing.
var post_angle: PackedFloat32Array = PackedFloat32Array()
## Seconds until each ghost may strike again.
var timer: PackedFloat32Array = PackedFloat32Array()
## Seconds into the current strike of each ghost (-1 = on its post).
var strike_t: PackedFloat32Array = PackedFloat32Array()
## Enemy slot each striking ghost flies at (-1 = none).
var target: PackedInt32Array = PackedInt32Array()
## The target slot's EnemySwarm.gen when it was claimed (a changed gen = it died).
var target_gen: PackedInt32Array = PackedInt32Array()
## Ring radius for this host's size, m.
var radius: float = 0.0
## Scratch list of claimed enemy slots.
var claimed: PackedInt32Array = PackedInt32Array()


func _init(n: int) -> void:
	radius = lerpf(H.RING_RADIUS_MIN, H.RING_RADIUS_MAX, float(n) / float(H.ARMY_CAP))
	for k in n:
		post_angle.append(TAU * float(k) / float(n))
		timer.append(H.WARRIOR_INTERVAL * float(k) / float(n))  # staggered so strikes ripple
		strike_t.append(-1.0)
		target.append(-1)
		target_gen.append(0)


## Number of ghosts.
func size() -> int:
	return post_angle.size()


## World position of ghost k's post for a necromancer at feet p facing f (unit, x z).
func post_pos(k: int, p: Vector3, f: Vector2) -> Vector3:
	var a: float = atan2(f.y, f.x) + post_angle[k]
	return p + Vector3(cos(a) * radius, H.POST_HEIGHT, sin(a) * radius)


## Advances every ghost one tick; hits go through sim.damage_enemy().
func step(sim: Sim, dt: float) -> void:
	var swarm: EnemySwarm = sim.swarm
	var centre: Vector3 = sim.motor.pos + Vector3(0.0, MovementData.BODY_CENTRE, 0.0)
	claimed.clear()
	for k in size():
		if strike_t[k] >= 0.0:
			claimed.append(target[k])
	for k in size():
		if strike_t[k] >= 0.0:
			strike_t[k] += dt
			if strike_t[k] >= H.STRIKE_TRAVEL_TIME:
				var e: int = target[k]
				if swarm.alive[e] == 1 and swarm.gen[e] == target_gen[k]:
					sim.damage_enemy(e, H.WARRIOR_DAMAGE, Sim.SRC_GHOST)
				strike_t[k] = -1.0  # snap back to the post
				target[k] = -1
			continue
		timer[k] -= dt
		if timer[k] > 0.0:
			continue
		var e2: int = swarm.nearest(centre, H.STRIKE_RANGE, claimed)
		if e2 < 0:
			timer[k] = 0.0
			continue
		claimed.append(e2)
		target[k] = e2
		target_gen[k] = swarm.gen[e2]
		strike_t[k] = 0.0
		timer[k] += H.WARRIOR_INTERVAL
		sim.ghost_strikes += 1
