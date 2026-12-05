## PackFinder: "where is the densest pack?" for the spells that drop something on one (GDD §5:
## Meteor Call "falls on the densest pack", Plague Cloud "settles on packed enemies"). densest()
## looks at up to SpellData.PACK_CANDIDATES enemies within reach (the grid's own order, every
## step-th one: deterministic) and returns the one with the most enemies within `radius` of its
## body centre, skipping any closer than `gap` to a point already chosen this cast. Pure function
## on the swarm (self-checked).
class_name PackFinder
extends RefCounted

const SP := preload("res://scripts/data/spell_data.gd")


## Slot of the enemy at the centre of the densest pack within `reach` of `from` (horizontal), or -1;
## a candidate within `gap` of any point in `taken` is passed over. Ties go to the nearer candidate,
## then the lower slot. `scratch` / `scratch2` are reusable lists.
static func densest(sw: EnemySwarm, from: Vector3, reach: float, radius: float, taken: PackedVector3Array, gap: float,
		scratch: PackedInt32Array, scratch2: PackedInt32Array) -> int:
	sw.grid.query(from.x, from.z, reach, scratch)
	var cands := PackedInt32Array()
	for i: int in scratch:
		if sw.alive[i] == 1 and Vector2(sw.xs[i] - from.x, sw.zs[i] - from.z).length_squared() <= reach * reach:
			cands.append(i)
	var stride: int = maxi(1, ceili(float(cands.size()) / float(SP.PACK_CANDIDATES)))
	var best: int = -1
	var best_n: int = 0
	var best_d: float = INF
	var k: int = 0
	while k < cands.size():
		var i: int = cands[k]
		k += stride
		var c := Vector2(sw.xs[i], sw.zs[i])
		var near_taken: bool = false
		for p: Vector3 in taken:
			near_taken = near_taken or c.distance_squared_to(Vector2(p.x, p.z)) < gap * gap
		if near_taken:
			continue
		sw.grid.query(c.x, c.y, radius, scratch2)
		var count: int = 0
		for j: int in scratch2:
			if sw.alive[j] == 1 and c.distance_squared_to(Vector2(sw.xs[j], sw.zs[j])) <= radius * radius:
				count += 1
		var d: float = c.distance_squared_to(Vector2(from.x, from.z))
		if count > best_n or (count == best_n and (d < best_d or (d == best_d and i < best))):
			best = i
			best_n = count
			best_d = d
	return best
