## ViewData: camera, sprite and look numbers for the 3D view (GDD §3 camera, §11
## art direction). Nothing here touches the simulation. Data only, no logic.
class_name ViewData
extends RefCounted

## World size of one sprite pixel, m (a 50 px N1 figure stands ~1.8 m tall).
const PIXEL_SIZE: float = 0.036  # TUNING (not in GDD)
## Camera distance behind the necromancer's head, m.
const CAM_DISTANCE: float = 7.5  # TUNING (not in GDD)
## Height of the camera's look-at point above the necromancer's feet, m.
const CAM_PIVOT_HEIGHT: float = 1.6  # TUNING (not in GDD)
## Starting camera pitch, rad (negative looks down).
const CAM_PITCH_START: float = -0.32  # TUNING (not in GDD)
## Lowest and highest camera pitch, rad.
const CAM_PITCH_MIN: float = -1.2  # TUNING (not in GDD)
## See CAM_PITCH_MIN.
const CAM_PITCH_MAX: float = 0.35  # TUNING (not in GDD)
## The camera stays at least this high above the ground under it, m.
const CAM_GROUND_CLEARANCE: float = 0.6  # TUNING (not in GDD)
## Mouse look sensitivity, rad per pixel of mouse motion.
const MOUSE_SENSITIVITY: float = 0.0035  # TUNING (not in GDD)
## Right-stick look speed at full tilt, rad/s.
const STICK_LOOK_SPEED: float = 3.0  # TUNING (not in GDD)
## Camera field of view, degrees (vertical).
const CAM_FOV: float = 70.0  # TUNING (not in GDD)

## Ghost colour: soul-teal, additive; alpha is the ghost's strength (GDD §11).
const GHOST_TINT: Color = Color(0.35, 1.0, 0.85, 0.8)  # GDD §11 (soul-teal), value TUNING
## Ground colour of the rolling hills (grey box).
const GROUND_COLOR: Color = Color(0.42, 0.45, 0.43)  # TUNING (not in GDD)
## Ground colour on the ramps, so slide lines read at a glance.
const RAMP_COLOR: Color = Color(0.55, 0.47, 0.36)  # TUNING (not in GDD)
## Side of one checker square on the ground, m (lets the eye read speed).
const CHECKER_SIZE: float = 4.0  # TUNING (not in GDD)
## Sky and fog colour.
const SKY_COLOR: Color = Color(0.20, 0.22, 0.30)  # TUNING (not in GDD)
## Fog density (exponential), 1/m; hides the terrain edge and the far swarm.
const FOG_DENSITY: float = 0.012  # TUNING (not in GDD)
