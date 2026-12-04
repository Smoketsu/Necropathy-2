## WorldData: the world numbers every stage shares (the bounding square, margins, the rolling
## hills, the flat arenas, the terrain mesh), read by Ground (the height function), MapGen and the
## terrain mesh. Each stage's own size and features are in StageData / MapData. Data only, no logic.
class_name WorldData
extends RefCounted

## Half the side of the square that holds every stage's disc, rim and mesh skirt, m (the spatial
## hash, the feature index and the clutter grid span -HALF_SIZE..+HALF_SIZE on x and z). The disc's
## own size is in its StageData row. Was 150 (the 300 m square world), owner Dec 4, 2026: a larger, circular map.
const HALF_SIZE: float = 270.0  # TUNING (not in GDD)
## Units are kept this far inside the rim's top (Ground.edge_radius), m.
const EDGE_MARGIN: float = 2.0  # TUNING (not in GDD)
## Enemies appear (and are put back when far) this far inside the rim's foot (Ground.rim_start), m.
const SPAWN_FLOOR_MARGIN: float = 4.0  # TUNING (not in GDD)
## Where the necromancer starts a run, m on the ground plane (x, z).
const START: Vector2 = Vector2(0.0, 0.0)  # TUNING (not in GDD)

## Rolling hills: a sum of sine waves. Each row is [amplitude m, x frequency rad/m,
## z frequency rad/m, phase rad]; height += amp * sin(fx*x + fz*z + phase).
const HILLS: Array[Vector4] = [
	Vector4(2.4, 0.031, 0.012, 1.3),  # TUNING (not in GDD)
	Vector4(1.8, -0.009, 0.034, 0.4),  # TUNING (not in GDD)
	Vector4(0.9, 0.064, 0.051, 2.1),  # TUNING (not in GDD)
	Vector4(0.35, -0.13, 0.11, 0.7),  # TUNING (not in GDD)
]

## Edge falloff of a ramp's sides, m (the ramp's height fades out over this width).
const RAMP_EDGE: float = 7.0  # TUNING (not in GDD)

## Share of the hills' height kept at the middle of a flat arena (the start, the Boss Gate), × (0..1).
const ARENA_HILL_KEEP: float = 0.25  # TUNING (not in GDD)
## Width of the band over which an arena's flattening fades back to the full hills, m.
const ARENA_BLEND: float = 25.0  # TUNING (not in GDD)
## Side of one square of Ground's feature index, m (a height looks only at the features near it).
const INDEX_CELL: float = 40.0  # TUNING (not in GDD), performance only

## Terrain mesh: side of one quad, m (the mesh is built from Ground.height() over the disc).
const MESH_QUAD: float = 2.0  # TUNING (not in GDD), the M0 density
## The terrain mesh runs this far past the rim's top, m (a skirt, so the edge never shows the void).
const MESH_SKIRT: float = 24.0  # TUNING (not in GDD)
