## LandmarkData: scenery only. The three named meshes per row share a glTF gallery.
extends RefCounted

## Mesh names, horizontal clearance radii (m), number of large sites and loose satellite pairs.
const KITS: Dictionary = {
	"graveyard": [["Mausoleum", "Headstone", "GraveCross"], [4.8, 0.78, 0.73], 3, 21], # TUNING (not in GDD)
	"crimson_march": [["Pavilion", "SupplyCart", "Campfire"], [5.4, 2.7, 0.84], 4, 11], # TUNING (not in GDD)
	"sanctum": [["RoseArch", "FallenColumn", "Votives"], [4.8, 1.46, 0.8], 3, 14], # TUNING (not in GDD)
	"cove": [["SmugglersShack", "Cargo", "Skiff"], [6.1, 1.52, 2.73], 3, 10], # TUNING (not in GDD)
	"fleet": [["StrandedStern", "Helm", "HullRibs"], [6.1, 1.55, 2.7], 3, 12], # TUNING (not in GDD)
	"maelstrom": [["LeviathanSkull", "WhaleRib", "Coral"], [6.4, 1.48, 1.65], 1, 14], # TUNING (not in GDD)
}
## Candidate count per large site and per satellite when a disc is crowded.
const TRIES: int = 480  # TUNING (not in GDD)
## Separation of primary landmarks in metres.
const BETWEEN: float = 83.0  # TUNING (not in GDD)
## Margin around interactables, jars and the play areas, m.
const CLEAR: float = 5.0  # TUNING (not in GDD)
## Margin beyond the marked approach and an exit for clear landings, m.
const LANDING: float = 12.0  # TUNING (not in GDD)
## Width of one index cell for avoiding scenery while scattering small clutter, m.
const CELL: float = 10.0  # TUNING (not in GDD)
## Max rise or drop from a large foundation centre, m.
const SILL: float = 0.79  # TUNING (not in GDD)
## Surface slope limits at large and small roots, rise/run.
const GRADE: Vector2 = Vector2(0.185, 0.34)  # TUNING (not in GDD)
