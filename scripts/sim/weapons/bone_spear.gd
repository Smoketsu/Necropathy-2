## BoneSpearSpell: the piercing line (GDD §5). Each cast throws `count` spears straight
## at the nearest enemy ahead (within `cone` rad of the necromancer's direction of
## travel: its ground velocity, or its facing when nearly still), fanned `spread` rad
## apart and never turning; each passes through `pierce`
## enemies (Shots does the flying and the hits). Damage grows with speed (`speed_scale`,
## in Weapon.hit_damage()). Evolved (Ossuary Lance) it also throws `back` spears behind.
## A cast waits while no enemy is ahead within the spears' reach.
class_name BoneSpearSpell
extends Spell

## Scratch list of enemy slots near the necromancer.
var scan: PackedInt32Array = PackedInt32Array()


func cast(sim: Sim) -> bool:
	var from: Vector3 = origin(sim)
	var spd: float = float(stats["speed"])
	var life: float = float(stats["life"])
	var m: NecroMotor = sim.motor
	var h := Vector2(m.vel.x, m.vel.z)
	var ahead: Vector2 = h.normalized() if h.length() > 1.0 else m.facing
	var e: int = _nearest_ahead(sim, from, ahead, spd * life)
	if e < 0:
		return false
	# The volley flies straight at the nearest enemy ahead and on through everything behind it.
	var to: Vector3 = sim.swarm.centre(e) - from
	var aim := Vector2(to.x, to.z).normalized()
	var pitch: float = atan2(to.y, Vector2(to.x, to.z).length())
	var sprite_index: int = sim.shots.sprite_id(row["sprite"])
	var dmg: float = hit_damage(sim)
	var spread: float = float(stats["spread"])
	for side: int in [1, -1]:
		var n: int = int(stats["count"]) if side == 1 else int(stats.get("back", 0))
		for j in n:
			var a: float = (float(j) - float(n - 1) * 0.5) * spread
			var d: Vector2 = (aim * float(side)).rotated(a)
			var heading := Vector3(d.x * cos(pitch), sin(pitch) if side == 1 else 0.0, d.y * cos(pitch))
			sim.shots.fire(id, sprite_index, from, heading, spd, life, dmg,
					float(stats["hit_radius"]), -1, 0, 0.0, int(stats["pierce"]))
	return true


## The nearest enemy within r of `from` whose ground-plane bearing is within `cone` rad of
## `ahead`, or -1 (lowest slot on a tie, so the pick is deterministic).
func _nearest_ahead(sim: Sim, from: Vector3, ahead: Vector2, r: float) -> int:
	var sw: EnemySwarm = sim.swarm
	sw.grid.query(from.x, from.z, r, scan)
	var cos_cone: float = cos(float(stats["cone"]))
	var best: int = -1
	var best_d2: float = r * r
	for i: int in scan:
		if sw.alive[i] == 0:
			continue
		var to := Vector2(sw.xs[i] - from.x, sw.zs[i] - from.z)
		var d2: float = to.length_squared()
		if d2 < 0.0001 or to.dot(ahead) < cos_cone * sqrt(d2):
			continue
		if d2 < best_d2 or (d2 == best_d2 and i < best):
			best_d2 = d2
			best = i
	return best
