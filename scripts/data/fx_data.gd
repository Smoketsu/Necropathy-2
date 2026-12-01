## FxData: numbers of the view's cheap combat effects (GDD §11, §15.0 "Skeleton Warrior
## rework"): the Skeleton Warrior's slash arc and its procedural swing on the model. Read by
## WorldFx and WorldSprites. View only: nothing here touches the simulation, and effect
## timing runs on view or tick time, never the sim's RNG. Data only, no logic.
class_name FxData
extends RefCounted

# --- Skeleton Warrior slash (drawn from GhostHost.slash_tick / slash_yaw) ---------------

## Seconds a slash arc stays on screen after the hit.
const SLASH_TIME: float = 0.2  # TUNING (not in GDD), owner brief: ~0.15-0.25 s
## Share of SLASH_TIME the arc's leading edge takes to sweep from one side of the cone to the other, 0..1.
const SLASH_SWEEP_SHARE: float = 0.55  # TUNING (not in GDD)
## Height of the slash arc above the warrior's drawn feet, m (about its waist; the model is 1.85 m).
const SLASH_HEIGHT: float = 0.9  # TUNING (not in GDD)
## Inner edge of the crescent, share of the slash reach (0..1; the band runs from here to the reach).
const SLASH_INNER: float = 0.45  # TUNING (not in GDD)
## Slash arc colour (soul-teal, additive; alpha = peak strength).
const SLASH_COLOR: Color = Color(0.35, 1.0, 0.85, 0.9)  # GDD §11 (soul-teal), value TUNING
## Slash arc colour once evolved (Death Knight): paler, colder and stronger.
const SLASH_COLOR_EVOLVED: Color = Color(0.7, 0.85, 1.0, 1.0)  # TUNING (not in GDD)
## Seconds the warrior model's swing lasts (lunge and twist).
const SWING_TIME: float = 0.25  # TUNING (not in GDD)
## How far the model lunges toward its slash at the swing's peak, m (it recovers to its post).
const SWING_LUNGE: float = 0.35  # TUNING (not in GDD)
## Largest twist of the model about the vertical axis during the swing, rad (windup, then follow-through).
const SWING_TWIST: float = 0.6  # TUNING (not in GDD)
## Seconds the warrior keeps facing its latest slash before turning back to the necromancer's way.
const SLASH_HOLD: float = 0.6  # TUNING (not in GDD)

# --- The effect batch ------------------------------------------------------------------

## Most slash arcs drawn at once (one per warrior ghost at most), count.
const ARC_CAP: int = 40  # TUNING (not in GDD), = HostData.ARMY_CAP
