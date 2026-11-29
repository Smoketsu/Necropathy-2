## WorldData: the grey-box M0 world's shape (rolling hills plus long ramps), read
## by Ground (the height function) and the terrain mesh. Data only, no logic.
## The GDD asks for "a grey-box heightmap with ramps" (§14 M0) and gives no numbers.
class_name WorldData
extends RefCounted

## Half the side of the square world, m (the world spans -HALF_SIZE..+HALF_SIZE on x and z).
const HALF_SIZE: float = 150.0  # TUNING (not in GDD), "about 300 m square" (M0 brief)
## Units are kept this far inside the world edge, m.
const EDGE_MARGIN: float = 2.0  # TUNING (not in GDD)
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

## The ramps (slide lines). Each is a long downslope added on top of the hills:
##   top     Vector2  the high end on the ground plane, m (x, z);
##   heading float    downhill direction, rad (0 = +x, PI/2 = +z);
##   length  float    length of the downslope, m (its steepest grade is 1.5 * height / length);
##   back    float    length of the short climb behind the top, m;
##   width   float    full width, m;
##   height  float    height of the top above the hills, m.
const RAMPS: Array[Dictionary] = [
	{"top": Vector2(-30.0, -40.0), "heading": 0.35, "length": 70.0, "back": 22.0, "width": 26.0, "height": 16.0},  # TUNING (not in GDD)
	{"top": Vector2(60.0, -80.0), "heading": 1.9, "length": 55.0, "back": 18.0, "width": 22.0, "height": 18.0},  # TUNING (not in GDD)
	{"top": Vector2(95.0, 40.0), "heading": 3.3, "length": 85.0, "back": 25.0, "width": 30.0, "height": 20.0},  # TUNING (not in GDD)
	{"top": Vector2(-20.0, 95.0), "heading": -1.2, "length": 60.0, "back": 20.0, "width": 24.0, "height": 14.0},  # TUNING (not in GDD)
	{"top": Vector2(-110.0, 20.0), "heading": -0.6, "length": 75.0, "back": 22.0, "width": 26.0, "height": 17.0},  # TUNING (not in GDD)
	{"top": Vector2(-90.0, -105.0), "heading": 0.9, "length": 50.0, "back": 16.0, "width": 20.0, "height": 15.0},  # TUNING (not in GDD)
]

## Terrain mesh resolution: quads per side (the mesh is built from Ground.height()).
const MESH_QUADS: int = 150  # TUNING (not in GDD), 2 m per quad
