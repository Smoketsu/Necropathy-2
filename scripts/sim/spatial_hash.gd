## SpatialHash: a uniform grid over the world's ground plane, rebuilt every tick by
## counting sort (no allocations per tick). The grid wraps (cell coordinates modulo `side`), so its
## size and its per-tick cost do not grow with the map: a query can also return enemies from a cell
## SIDE × CELL m away, and every caller checks the real distance anyway. Answers "which enemies are near this
## point" for separation and hit tests (GDD §13: enemies use a spatial hash on the
## ground plane plus the height sample).
class_name SpatialHash
extends RefCounted

## Side of one grid cell, m.
const CELL: float = 2.0
## Cells per side of the wrapping grid (it repeats every SIDE × CELL m; every query is far smaller).
const SIDE: int = 96
## Cells per side of the grid (SIDE).
var side: int = SIDE
## For each cell, the index in `items` where its entries start (size side*side + 1).
var starts: PackedInt32Array = PackedInt32Array()
## Enemy indices sorted by cell.
var items: PackedInt32Array = PackedInt32Array()
## Cell of each enemy from the last build (-1 = not in the grid).
var cell_of: PackedInt32Array = PackedInt32Array()


func _init(capacity: int) -> void:
	starts.resize(side * side + 1)
	items.resize(capacity)
	cell_of.resize(capacity)


## Grid cell coordinate of a world x or z, wrapped into the grid.
func coord(v: float) -> int:
	return posmod(int(floor(v / CELL)), side)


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
	var x0: int = int(floor((x - r) / CELL))
	var nx: int = mini(int(floor((x + r) / CELL)) - x0 + 1, side)  # never visit a wrapped cell twice
	var z0: int = int(floor((z - r) / CELL))
	var nz: int = mini(int(floor((z + r) / CELL)) - z0 + 1, side)
	for jz in nz:
		var cz: int = posmod(z0 + jz, side)
		for jx in nx:
			var c: int = cz * side + posmod(x0 + jx, side)
			for k in range(starts[c], starts[c + 1]):
				out.append(items[k])
