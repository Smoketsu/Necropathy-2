## SpatialHash: a uniform grid over the world's ground plane, rebuilt every tick by
## counting sort (no allocations per tick). Answers "which enemies are near this
## point" for separation and hit tests (GDD §13: enemies use a spatial hash on the
## ground plane plus the height sample).
class_name SpatialHash
extends RefCounted

## Side of one grid cell, m.
const CELL: float = 2.0
## Cells per side of the world grid.
var side: int = 0
## For each cell, the index in `items` where its entries start (size side*side + 1).
var starts: PackedInt32Array = PackedInt32Array()
## Enemy indices sorted by cell.
var items: PackedInt32Array = PackedInt32Array()
## Cell of each enemy from the last build (-1 = not in the grid).
var cell_of: PackedInt32Array = PackedInt32Array()


func _init(capacity: int) -> void:
	side = int(ceil(WorldData.HALF_SIZE * 2.0 / CELL))
	starts.resize(side * side + 1)
	items.resize(capacity)
	cell_of.resize(capacity)


## Grid cell coordinate of a world x or z, clamped to the grid.
func coord(v: float) -> int:
	return clampi(int(floor((v + WorldData.HALF_SIZE) / CELL)), 0, side - 1)


## Rebuilds the grid from enemy positions; only entries with alive[i] true are added.
func build(xs: PackedFloat32Array, zs: PackedFloat32Array, alive: PackedByteArray) -> void:
	starts.fill(0)
	var n: int = xs.size()
	for i in n:
		if alive[i] == 0:
			cell_of[i] = -1
			continue
		var c: int = coord(zs[i]) * side + coord(xs[i])
		cell_of[i] = c
		starts[c + 1] += 1
	for c in side * side:
		starts[c + 1] += starts[c]
	var fill: PackedInt32Array = starts.duplicate()
	for i in n:
		var c: int = cell_of[i]
		if c < 0:
			continue
		items[fill[c]] = i
		fill[c] += 1


## Appends to `out` every enemy in the cells overlapping the square of half-size r around (x, z).
func query(x: float, z: float, r: float, out: PackedInt32Array) -> void:
	out.clear()
	var x0: int = coord(x - r)
	var x1: int = coord(x + r)
	for cz in range(coord(z - r), coord(z + r) + 1):
		for cx in range(x0, x1 + 1):
			var c: int = cz * side + cx
			for k in range(starts[c], starts[c + 1]):
				out.append(items[k])
