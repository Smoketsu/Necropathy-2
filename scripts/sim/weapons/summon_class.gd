## SummonClass: the base of a weapon made of ghosts in the host (GDD §4). It owns the
## ghost indices [first, first + count) that GhostHost lays out for it and steps each
## ghost's timer; when a ghost is ready, attack() runs. Two behaviours come built in,
## chosen by the row's "role":
##   "melee"  : the ghost claims the nearest unclaimed enemy within reach of the
##              necromancer, flies to it for `travel` s, the hit lands, it snaps back;
##   "ranged" : the ghost fires a shot (Shots) from its post at the nearest enemy
##              within reach, using the row's shot numbers (speed, life, hit_radius, turn).
## A class with another shape (stomp, dive, heal, the Skeleton Warrior's slash from its
## post, the Skeleton Archer's recorded shot, the Bone Hounds' pounce) overrides attack()
## and, if it flies out, land() (or step()). Evolved rows may add `pierce` (ranged shots).
## Reach is measured from the necromancer (GDD §4), except the Skeleton Warrior's slash and
## the Bone Hounds' pounce, which reach from the ghost's post.
class_name SummonClass
extends Weapon

## First ghost index of this class in GhostHost (set by GhostHost's layout).
var first: int = 0
## Ghosts of this class in the host right now (set by GhostHost's layout).
var count: int = 0


## Ghosts this class wants: its level's ghosts + the Ghost Count stat (rounded down).
func wanted_ghosts(sim: Sim) -> int:
	return int(stats["ghosts"]) + int(floor(sim.stats.value(S.Stat.GHOST_COUNT)))


## True if this class stands on the inner ring (ranged and support), false on the outer ring (melee).
func inner() -> bool:
	return String(row.get("role", "melee")) != "melee"


## Distance from the necromancer within which this class picks targets right now, m.
func reach(sim: Sim) -> float:
	return float(stats["range"]) * sim.stats.value(S.Stat.STRIKE_RANGE)


## Where ghost k stands right now for a necromancer at feet p facing f (unit, x z), m: its post. A class
## whose idle ghosts move on a fixed path (the Crypt Gargoyle's orbit) overrides it; the view draws idle
## ghosts here and a sortie starts from here.
func ghost_pos(sim: Sim, k: int, p: Vector3, f: Vector2) -> Vector3:
	return sim.host.post_pos(k, p, f)


## True if ghost k is drawn right now (override; the Powder Wraith is gone between its burst and re-forming at
## its post). View only: the sim never reads it.
func ghost_visible(_sim: Sim, _k: int) -> bool:
	return true


## Steps every ghost of this class one tick.
func step(sim: Sim, dt: float) -> void:
	var h: GhostHost = sim.host
	for k in range(first, first + count):
		if h.strike_t[k] >= 0.0:
			h.strike_t[k] += dt
			if h.strike_t[k] >= float(stats["travel"]):
				land(sim, k)
				h.strike_t[k] = -1.0  # snap back to the post
				h.target[k] = -1
			continue
		h.timer[k] -= dt
		if h.timer[k] > 0.0:
			continue
		if attack(sim, k):
			h.timer[k] += attack_interval(sim)
			h.attacks += 1
		else:
			h.timer[k] = 0.0


## Starts ghost k's attack; returns false if there was nothing to attack (it tries next tick).
func attack(sim: Sim, k: int) -> bool:
	var h: GhostHost = sim.host
	var swarm: EnemySwarm = sim.swarm
	var centre: Vector3 = sim.motor.pos + Vector3(0.0, MovementData.BODY_CENTRE, 0.0)
	if row.get("role", "melee") == "ranged":
		var e: int = swarm.nearest(centre, reach(sim))
		if e < 0:
			return false
		var shot_sprite: int = sim.shots.sprite_id(row["shot_sprite"])  # per shot: evolving changes the sprite
		var from: Vector3 = h.post_pos(k, sim.motor.pos, sim.motor.facing)
		sim.shots.fire(id, shot_sprite, from, swarm.centre(e) - from, float(stats["speed"]),
				float(stats["life"]), hit_damage(sim), float(stats["hit_radius"]), e, swarm.gen[e],
				float(stats.get("turn", 0.0)), int(stats.get("pierce", 0)))
		return true
	var e2: int = swarm.nearest(centre, reach(sim), h.claimed)
	if e2 < 0:
		return false
	h.claimed.append(e2)
	h.target[k] = e2
	h.target_gen[k] = swarm.gen[e2]
	h.strike_t[k] = 0.0
	return true


## The end of ghost k's strike flight: the hit lands if the target still lives.
func land(sim: Sim, k: int) -> void:
	var h: GhostHost = sim.host
	var e: int = h.target[k]
	if e >= 0 and sim.swarm.alive[e] == 1 and sim.swarm.gen[e] == h.target_gen[k]:
		sim.damage_enemy(e, hit_damage(sim), id, ghost_pos(sim, k, sim.motor.pos, sim.motor.facing))  # origin: the ghost


## How far ghost k is through its strike flight, 0..1, or -1 while on its post (the view reads it).
func strike_progress(sim: Sim, k: int) -> float:
	var t: float = sim.host.strike_t[k]
	if t < 0.0 or sim.host.target[k] < 0:
		return -1.0
	return clampf(t / float(stats["travel"]), 0.0, 1.0)
