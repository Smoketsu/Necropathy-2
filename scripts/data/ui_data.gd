## UiData: the HUD, card screen and results panel's look (GDD §10: Jersey 10 at N1's
## fixed sizes, colour with meaning). Nothing here touches the simulation. Data only, no logic.
class_name UiData
extends RefCounted

## The UI font (N1's Jersey 10, OFL; licence beside it).
const FONT: String = "res://assets/fonts/Jersey10-Regular.ttf"  # GDD §10
## Type sizes, px: small hints, body text, headers, hero numbers (N1's tiers 19 / 28 / 38 / 57).
const SIZE_SMALL: int = 19  # GDD §10
## See SIZE_SMALL.
const SIZE_BODY: int = 28  # GDD §10
## See SIZE_SMALL.
const SIZE_HEADER: int = 38  # GDD §10
## See SIZE_SMALL.
const SIZE_HERO: int = 57  # GDD §10

## Gold: evolution, coffin, victory, selection, gold held.
const GOLD: Color = Color(0.95, 0.78, 0.30)  # GDD §10
## Crimson: danger, damage, defeat, the Reckoning.
const CRIMSON: Color = Color(0.86, 0.18, 0.22)  # GDD §10
## Soul-teal: XP, new, affordable.
const SOUL: Color = Color(0.35, 1.0, 0.85)  # GDD §10
## Violet: the base of panels.
const VIOLET: Color = Color(0.16, 0.11, 0.24, 0.92)  # GDD §10
## Bar and slot background.
const BAR_BACK: Color = Color(0.05, 0.04, 0.08, 0.8)  # TUNING (not in GDD)
## Rarity colours, common to legendary.
const RARITY_COLORS: Array[Color] = [Color(0.85, 0.85, 0.85), Color(0.35, 1.0, 0.85), Color(0.75, 0.45, 1.0), Color(0.95, 0.78, 0.30)]  # TUNING (not in GDD)

## HP bar size, px.
const HP_BAR_SIZE: Vector2 = Vector2(320, 26)  # TUNING (not in GDD)
## XP bar height, px (it spans the screen's width).
const XP_BAR_HEIGHT: float = 12.0  # TUNING (not in GDD)
## Side of one weapon or tome slot, px.
const SLOT_SIZE: float = 52.0  # TUNING (not in GDD)
## Size of one level-up card, px.
const CARD_SIZE: Vector2 = Vector2(332, 436)  # TUNING (not in GDD)
## Room left at the screen's sides when a row of more than three cards is narrowed to fit (the Ferryman's shop), px.
const CARD_ROW_INSET: float = 80.0  # TUNING (not in GDD)
## Margin from the screen edges, px.
const MARGIN: float = 16.0  # TUNING (not in GDD)

# --- Map HUD (Boss Gate marker, relics) -----------------------------------------------

## Side of one relic icon in the HUD's relic row, px.
const RELIC_ICON_SIZE: float = 30.0  # TUNING (not in GDD)
## Width of the relic row before it wraps onto another row, px (40 relics since Dec 7, 2026; clear of the compass strip).
const RELIC_ROW_WIDTH: float = 300.0  # TUNING (not in GDD)
## Seconds the "new relic" line stays on screen, s (sim time).
const RELIC_TOAST_TIME: float = 4.0  # TUNING (not in GDD)
## Height above the Boss Gate's feet the gate marker points at, m.
const GATE_MARKER_HEIGHT: float = 4.5  # TUNING (not in GDD)
## The portal's beacon (PortalBeacon): radius of its column of light, m.
const PORTAL_BEAM_RADIUS: float = 1.6  # TUNING (not in GDD)
## Height of the column, m (it rises far above every feature and the rim's 40 m, so it shows across the map).
const PORTAL_BEAM_HEIGHT: float = 120.0  # TUNING (not in GDD)
## Colour of the column (soul-teal, GDD §10; alpha = strength, additive).
const PORTAL_BEAM_COLOR: Color = Color(0.35, 1.0, 0.85, 0.55)  # TUNING (not in GDD)
## Radius of the glowing ring at its foot, m (about the portal's step-in radius).
const PORTAL_RING_RADIUS: float = 3.5  # TUNING (not in GDD)
## Height of that ring, m.
const PORTAL_RING_HEIGHT: float = 1.2  # TUNING (not in GDD)
## Colour of the ring (soul-teal, additive).
const PORTAL_RING_COLOR: Color = Color(0.35, 1.0, 0.85, 0.8)  # TUNING (not in GDD)
## How much the beacon swells and shrinks, share of its radius (0..1).
const PORTAL_PULSE: float = 0.25  # TUNING (not in GDD)
## One pulse, s.
const PORTAL_PULSE_TIME: float = 1.2  # TUNING (not in GDD)
## The gate marker stays this far inside the screen edges, px.
const GATE_MARKER_INSET: float = 60.0  # TUNING (not in GDD)
## The gate marker stays at least this far below the top edge, px (clear of the HP, XP and boss bars).
const GATE_MARKER_TOP: float = 140.0  # TUNING (not in GDD)
## Size of the boss's health bar, px.
const BOSS_BAR_SIZE: Vector2 = Vector2(640, 18)  # TUNING (not in GDD)
## Distance of the boss bar's name line from the top of the screen, px (under the depth clock).
const BOSS_BAR_TOP: float = 112.0  # TUNING (not in GDD); was 60, moved under the compass strip (Dec 7, 2026)

# --- Title screen and Arsenal (GDD §15.0 "Save, title screen, Arsenal and unlocks") ----------

## Background colour behind the title screen and the Arsenal.
const TITLE_BACK: Color = Color(0.06, 0.05, 0.09)  # TUNING (not in GDD), GDD §10 violet base
## The game's name on the title screen.
const TITLE_TEXT: String = "NECROPATHY II"  # GDD title
## Width of a title screen button, px.
const TITLE_BUTTON_WIDTH: float = 320.0  # TUNING (not in GDD)
## Size of the Arsenal's panel, px (inside 1280 × 720).
const ARSENAL_SIZE: Vector2 = Vector2(980, 600)  # TUNING (not in GDD)
## Side of an icon in the Arsenal's rows, px.
const ARSENAL_ICON: float = 40.0  # TUNING (not in GDD)
## Width of the name column in the Arsenal's rows, px.
const ARSENAL_NAME_WIDTH: float = 250.0  # TUNING (not in GDD)
## Width of the short effect text column in the Arsenal's relic rows, px.
const ARSENAL_DESC_WIDTH: float = 260.0  # TUNING (not in GDD)
## Tint of a locked item's icon (a dark silhouette).
const LOCKED_ICON: Color = Color(0.08, 0.07, 0.12, 1.0)  # TUNING (not in GDD)
## Colour of muted text (locked rows, "Original").
const MUTED: Color = Color(0.62, 0.6, 0.7)  # TUNING (not in GDD)
## Distance of the unlock banner from the top of the screen in a run, px (under the clock and boss bar).
const UNLOCK_BANNER_TOP: float = 210.0  # TUNING (not in GDD); was 104, moved under the compass strip and the boss bar (Dec 7, 2026)

# --- Evolution Altars (GDD §15.0 "Evolutions: Ready and Mastered") ----------------------------------

## An altar's column of light (AltarBeacons): radius, m.
const ALTAR_BEAM_RADIUS: float = 1.0  # TUNING (not in GDD)
## Height of the column, m (it shows across the map, like the portal's).
const ALTAR_BEAM_HEIGHT: float = 90.0  # TUNING (not in GDD)
## Colour of the column while a weapon is Ready and the altar can be used (gold, GDD §10; additive).
const ALTAR_BEAM_COLOR: Color = Color(1.0, 0.78, 0.3, 0.55)  # TUNING (not in GDD)
## Colour of the column otherwise (no Ready weapon, resting or cold): a faint gold.
const ALTAR_BEAM_IDLE_COLOR: Color = Color(1.0, 0.78, 0.3, 0.12)  # TUNING (not in GDD)
## Height of the challenge's ring wall at ALTAR_RING_RADIUS, m.
const ALTAR_RING_HEIGHT: float = 2.0  # TUNING (not in GDD)
## Colour of the ring wall (gold, additive).
const ALTAR_RING_COLOR: Color = Color(1.0, 0.75, 0.25, 0.45)  # TUNING (not in GDD)
## Radius of the gold ring under each marked challenge enemy, m.
const ALTAR_MARK_RADIUS: float = 1.0  # TUNING (not in GDD)
## Height of that ring, m.
const ALTAR_MARK_HEIGHT: float = 0.35  # TUNING (not in GDD)
## Colour of that ring (gold, additive).
const ALTAR_MARK_COLOR: Color = Color(1.0, 0.8, 0.3, 0.9)  # TUNING (not in GDD)
## Height above an altar's feet its HUD marker points at, m.
const ALTAR_MARKER_HEIGHT: float = 3.0  # TUNING (not in GDD)
## Seconds the altar's won / failed banner stays on screen, s (sim time).
const ALTAR_BANNER_TIME: float = 4.0  # TUNING (not in GDD)
## Width of the HUD's synergy line (active army synergies, above the weapon slots), px.
const SYNERGY_LINE_WIDTH: float = 900.0  # TUNING (not in GDD)
## Height of the synergy line's top above the screen's bottom edge, px (just above the weapon slots).
const SYNERGY_LINE_UP: float = 160.0  # TUNING (not in GDD)

# --- The meta screens (GDD §10, §15.0 "Meta: Soul Ash, quests, the Ossuary, characters, the Codex") ---

## Panel size of the Ossuary, Quests, Codex and character screens, px (fits 1280×720 with margins).
const META_SIZE: Vector2 = Vector2(1080, 640)  # TUNING (not in GDD)
## Icon size in the meta screens' rows, px.
const META_ICON: float = 40.0  # TUNING (not in GDD)
## Width of a name column in the meta screens' rows, px.
const META_NAME_WIDTH: float = 300.0  # TUNING (not in GDD)
## Width of a quest's progress bar, px.
const QUEST_BAR_WIDTH: float = 180.0  # TUNING (not in GDD)
## Size of one act button on the character screen (the act choice above the cards), px.
const ACT_BUTTON: Vector2 = Vector2(380, 56)  # TUNING (not in GDD)
## Size of one character card on the character screen, px.
const CHARACTER_CARD: Vector2 = Vector2(242, 368)  # TUNING (not in GDD)
## Portrait height on a character card, px (the sprite scaled with nearest filtering).
const CHARACTER_PORTRAIT: float = 150.0  # TUNING (not in GDD)
## Icon of Soul Ash (from the first game).
const SOUL_ASH_ICON: String = "res://assets/icons/soul_ash.png"  # TUNING (not in GDD)
## Codex: entries per row of its grid.
const CODEX_COLUMNS: int = 2  # TUNING (not in GDD)

# --- Compass strip and full map (GDD §10; §15.0 "World content: compass strip and full map") ---------------------

## Width of the compass strip at the top of the screen, px.
const COMPASS_WIDTH: float = 560.0  # GDD §10 (a compass strip), size TUNING
## Height of the compass strip (icons and their distances), px.
const COMPASS_HEIGHT: float = 44.0  # TUNING (not in GDD)
## Top of the compass strip from the screen's top edge, px (right under the clock; the boss bar, toasts and banners
## sit below it).
const COMPASS_TOP: float = 56.0  # TUNING (not in GDD)
## Top of the relic / evolution toast line from the screen's top edge, px (was XP bar + 52, under the compass since Dec 7, 2026).
const TOAST_TOP: float = 150.0  # TUNING (not in GDD)
## Top of the altar challenge's countdown / result banner from the screen's top edge, px (was XP bar + 84).
const ALTAR_BANNER_TOP: float = 176.0  # TUNING (not in GDD)
## Bearing range the strip spans from edge to edge, rad (things beyond it sit pinned at an edge).
const COMPASS_FOV: float = PI  # TUNING (not in GDD)
## Height of an icon on the strip, px.
const COMPASS_ICON: float = 22.0  # TUNING (not in GDD)
## Least horizontal gap between two distance labels on the strip, px (a farther icon closer than this shows no label).
const COMPASS_LABEL_GAP: float = 52.0  # TUNING (not in GDD)
## Background of the strip, RGBA.
const COMPASS_BACK: Color = Color(0.05, 0.04, 0.08, 0.55)  # TUNING (not in GDD), GDD §10 violet base
## Points of interest farther than this are left off the strip, m (the full map shows them all).
const COMPASS_RANGE: float = 320.0  # TUNING (not in GDD)
## Side of the full map's square on screen, px (fits 1280×720 with room for its legend).
const MAP_SIZE: float = 560.0  # TUNING (not in GDD)
## Pixels per side of the terrain image the full map draws (rendered once per stage), px.
const MAP_RES: int = 256  # TUNING (not in GDD)
## Height on the full map's shading that shows brightest, m (the rim's top and the tallest features).
const MAP_SHADE_HEIGHT: float = 30.0  # TUNING (not in GDD)
## Height of a point of interest's icon on the full map, px.
const MAP_ICON: float = 18.0  # TUNING (not in GDD)
## Alpha of a used point of interest on the full map (0..1).
const MAP_USED_ALPHA: float = 0.3  # TUNING (not in GDD)
## Size of the necromancer's arrow on the full map, px.
const MAP_ARROW: float = 12.0  # TUNING (not in GDD)

## Maximum simultaneous overhead enemy cues, prioritising the nearest windups.
const CUE_LIMIT: int = 5  # TUNING (not in GDD)
## Overhead cues stop beyond this radius in metres.
const CUE_RANGE: float = 16.0  # TUNING (not in GDD)
## Seconds a wounded enemy's bar stays visible, including fade.
const CUE_LIFE: float = 1.35  # TUNING (not in GDD)
## Time to drain a full bar of lost health, seconds.
const CHIP_TIME: float = 0.88  # TUNING (not in GDD)
## Recently lost health, shared by the player's and enemies' bars.
const CHIP: Color = Color(1.0, 0.81, 0.53)  # TUNING (not in GDD)
## The player's locator appears once this many summons join the host.
const LOCATOR_HOST: int = 4  # TUNING (not in GDD)

## Menu ink, muted amethyst border and main text (GDD §10).
const INK := Color("130f22")  # GDD §10
const EDGE := Color("655582")  # TUNING (not in GDD)
const PAPER := Color("f4eadd")  # TUNING (not in GDD)
## Hide the beginner key strip after this many seconds of stage time.
const HELP_SECONDS: float = 12.0  # TUNING (not in GDD)
## Pre-rendered portraits of the gameplay rigs, shared by title and selection.
const PORTRAITS: String = "res://assets/portraits/"  # GDD §10
