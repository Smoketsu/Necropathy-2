## ClutterData: names in the two scenery libraries, chosen by the actual stage sprite stem.
extends RefCounted

## Each row is [mesh, sprite scale at reference size, model scale, camera clearance
## radius in metres (zero for low details), maximum tilt in radians, draw range in m].
## All entries are view tuning. The regular scatter and feature lips share these rows.
const PIECES: Dictionary = {  # TUNING (not in GDD)
	"grass_1": ["Sedge", 1.6, 1.0, 0.0, 0.62, 54.0],
	"grass_2": ["Broadleaf", 1.6, 1.0, 0.0, 0.62, 54.0],
	"grass_3": ["BentGrass", 1.6, 1.0, 0.0, 0.62, 54.0],
	"skull": ["BoneSkull", 1.2, 1.04, 0.0, 0.62, 65.0],
	"bones": ["OldBones", 1.2, 1.0, 0.0, 0.62, 65.0],
	"march_stakes": ["Stakes", 1.4, 0.92, 0.82, 0.24, 96.0],
	"march_banner": ["WarStandard", 1.6, 0.9, 0.77, 0.06, 132.0],
	"march_barricade": ["Roadblock", 1.3, 0.94, 1.55, 0.48, 110.0],
	"march_brazier": ["Campfire", 1.2, 0.74, 0.79, 0.1, 99.0],
	"sanctum_candles": ["PrayerStand", 1.4, 0.8, 0.54, 0.09, 88.0],
	"sanctum_pillar": ["FallenColumn", 1.3, 0.8, 1.39, 0.09, 126.0],
	"sanctum_gargoyle": ["Gargoyle", 1.3, 0.95, 0.97, 0.08, 115.0],
	"tide_harbour_mudflats_kelp": ["Kelp", 2.4, 0.96, 0.0, 0.74, 63.0],
	"tide_harbour_mudflats_shells": ["Scallops", 2.4, 1.0, 0.0, 0.62, 53.0],
	"tide_deck_barrels_s": ["Casks", 1.4, 1.0, 0.81, 0.28, 96.0],
	"tide_crates_s": ["Cargo", 1.3, 0.57, 1.44, 0.22, 95.0],
	"tide_net_pile_s": ["NettedCatch", 1.4, 0.94, 0.88, 0.45, 85.0],
	"tide_stone_lantern_lit": ["HarborLight", 1.4, 0.93, 0.86, 0.06, 115.0],
	"tide_anchor_monument_s": ["MooringAnchor", 1.4, 0.93, 1.1, 0.085, 120.0],
	"tide_wreck_ribs_l": ["HullRibs", 2.6, 1.18, 2.61, 0.3, 136.0],
	"tide_wreck_ribs_s": ["HullRibs", 2.2, 0.76, 2.61, 0.32, 110.0],
	"tide_wreck_plate_s": ["WreckPlate", 1.5, 0.95, 1.29, 0.53, 105.0],
	"tide_crate_stack_s": ["CrateStack", 1.4, 1.0, 0.85, 0.27, 93.0],
	"tide_deck_cannon_l": ["DeckRelic", 1.5, 0.94, 1.12, 0.54, 117.0],
	"tide_smuggler_cache": ["SalvageChest", 1.4, 1.0, 1.05, 0.29, 98.0],
	"tide_crater_rim_s": ["CraterStone", 1.6, 0.88, 0.0, 0.42, 100.0],
	"tide_sea_rock_l": ["ReefRock", 1.6, 1.0, 1.2, 0.28, 103.0],
	"tide_coral_pillar_s": ["Coral", 1.8, 0.77, 1.59, 0.28, 96.0],
	"tide_barnacle_pillar_s": ["BarnaclePost", 1.6, 1.0, 0.73, 0.12, 118.0],
	"tide_drowned_idol_s": ["DrownedIdol", 1.5, 0.93, 0.94, 0.07, 112.0],
	"tide_skull_pillar_s": ["OssuarySpire", 1.8, 0.89, 0.99, 0.12, 134.0],
}
## Side of each culling region, m. The material fades individual pieces before the region vanishes.
const REGION: float = 64.0  # TUNING (not in GDD)
## Size variation at each cell for loose scatter. Rows following terrain edges use a fixed scale.
const SCALE_JITTER: float = 0.09  # TUNING (not in GDD)
## Clear space around interactables and coin jars for tall props, m.
const INTERACT: float = 2.0  # TUNING (not in GDD)
## Embed bases slightly in the visible triangle, m, matching the original sprite offsets.
const SCATTER_SINK: float = 0.03  # TUNING (not in GDD)
const EDGE_SINK: float = 0.05  # TUNING (not in GDD)
