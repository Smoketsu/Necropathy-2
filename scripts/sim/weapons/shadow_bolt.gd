## ShadowBoltSpell: the homing bolt (GDD §5, the Gravecaller's starting spell). Each
## cast fires `count` bolts from the necromancer, each at a different one of the
## nearest enemies within `range` (extra bolts double up on the nearest); a bolt
## turns toward its target at `turn` rad/s and re-targets if it dies (Shots does the
## flying and the hit). Evolved (Void Barrage) its bolts pierce.
class_name ShadowBoltSpell
extends Spell

## Scratch list of enemies already aimed at in this cast.
var aimed: PackedInt32Array = PackedInt32Array()


func cast(sim: Sim) -> bool:
	var swarm: EnemySwarm = sim.swarm
	var from: Vector3 = origin(sim)
	var r: float = float(stats["range"])
	var first: int = swarm.nearest(from, r)
	if first < 0:
		return false
	var sprite_index: int = sim.shots.sprite_id(row["sprite"])  # looked up per cast: evolving changes the sprite
	aimed.clear()
	var e: int = first
	for n in int(stats["count"]):
		if n > 0:
			e = swarm.nearest(from, r, aimed)
			if e < 0:
				e = first
		aimed.append(e)
		sim.shots.fire(id, sprite_index, from, swarm.centre(e) - from, float(stats["speed"]),
				float(stats["life"]), hit_damage(sim), float(stats["hit_radius"]), e, swarm.gen[e],
				float(stats["turn"]), int(stats.get("pierce", 0)))
	return true
