## FeatureProps: decoration set along the terrain features (GDD §15.0 "Acts: Act II, the Black Tide"): a
## stage row's "lip_props" rows [feature kind, sprite, spacing m, scale] put upright billboards along the lips of
## every feature of that kind, so a feature reads as the thing it stands for (a half-pipe as a beached hull with
## its ribs along both lips, a trench as a split hull, a bowl as a cannon crater, the whirlpool ringed with bone spires
## that also trace its spiral ridges).
## Positions come only from the feature rows and the Ground (no randomness); one MultiMesh per row (Clutter's
## billboard layer) with oriented 3D replacements while models are enabled. No collision; the simulation never reads it. View only.
class_name FeatureProps
extends RefCounted

## Model batches shared by both scatter paths.
const Detail := preload("res://scripts/view/clutter_models.gd")
## Reserved locations of the themed props.
const Scenery := preload("res://scripts/view/landmarks.gd")

## Shared clearance test for the stage's marked riding routes.
const Trails := preload("res://scripts/view/trail_art.gd")


## Returns billboard layers to hide while their 3D replacements are enabled.
static func build(parent: Node3D, ground: Ground, shader: Shader, rows: Array, trails: Array[Dictionary] = [], scenery: Scenery = null, detail: Detail = null) -> Array[Node3D]:
	var swapped: Array[Node3D] = []
	for row: Array in rows:
		var spots := PackedVector3Array()
		var picks := PackedVector2Array()
		var kind: Array = [row[1], 0.0, row[3]]
		for f: Dictionary in ground.features:
			if String(f["kind"]) != String(row[0]):
				continue
			for p: Vector2 in lip_points(f, float(row[2])):
				if p.length() >= ground.rim_start or Trails.occupied(p, trails) or (scenery != null and scenery.occupied(p)):
					continue
				if detail != null and not detail.fits(kind, p, trails):
					continue
				spots.append(Vector3(p.x, ground.height(p.x, p.y) - 0.05, p.y))
				picks.append(Vector2(Detail.facing(f, p, row[1]), 0.5))
		var replaced: bool = detail != null and detail.add(kind, spots, picks, true)
		var layer: Node3D = Clutter._layer(parent, kind, spots, shader)
		if replaced:
			swapped.append(layer)
	return swapped


## Ground points along a whirlpool's spiral ridge crests (where Features._whirlpool()'s ridge is highest), about
## `spacing` m apart, none in its exit lanes: the props trace the spiral so it reads from afar and on the map.
static func spiral_points(f: Dictionary, spacing: float) -> PackedVector2Array:
	var out := PackedVector2Array()
	var fl: float = float(f["floor"]) + float(f["ridge_in"])
	var rad: float = float(f["radius"]) - float(f["ridge_out"])
	var arms: float = f["arms"]
	var lanes: float = f["lanes"]
	var top: Vector2 = f["top"]
	for j in int(arms):
		var r: float = fl
		while r < rad:
			var phase: float = TAU * float(f["turns"]) * (r - float(f["floor"])) / (float(f["radius"]) - float(f["floor"]))
			var theta: float = (PI * 0.5 + TAU * float(j) - phase) / arms
			var lane: float = cos(lanes * (theta - float(f["heading"])))
			if lane < cos(float(f["lane_width"]) * lanes * 0.5):  # outside the exit lanes
				out.append(top + Vector2(cos(theta), sin(theta)) * r)
			# the next point about `spacing` m along the crest: dθ/dr from the phase, arc length sqrt(dr² + (r dθ)²)
			var dtheta_dr: float = TAU * float(f["turns"]) / ((float(f["radius"]) - float(f["floor"])) * arms)
			r += spacing / sqrt(1.0 + r * r * dtheta_dr * dtheta_dr)
	return out


## Ground points along feature f's lips, about `spacing` m apart: both lips of a channel (a pipe's or trench's wall
## tops, a ramp's sides), the rim of a bowl or a whirlpool.
static func lip_points(f: Dictionary, spacing: float) -> PackedVector2Array:
	var out := PackedVector2Array()
	var top: Vector2 = f["top"]
	var kind: String = f["kind"]
	if kind == "bowl" or kind == "whirlpool":
		var rad: float = float(f["radius"]) + 2.0 if kind == "whirlpool" else \
				float(f["floor"]) + Features.transition_run(f["curve"], f["grade"], float(f["depth"]) + float(f["berm"]))
		var n: int = maxi(6, int(TAU * rad / spacing))
		for i in n:
			var ang: float = TAU * float(i) / float(n)
			if kind == "bowl" and absf(angle_difference(ang, float(f["heading"]))) < float(f["notch"]) + float(f["notch_blend"]):
				continue  # the exit lane stays clear
			out.append(top + Vector2(cos(ang), sin(ang)) * rad)
		if kind == "whirlpool":
			out.append_array(spiral_points(f, spacing))
		return out
	var dir: Vector2 = f["dir"]
	var side := Vector2(-dir.y, dir.x)
	var across: float
	var from: float = ((f["a"] as Vector2) - top).dot(dir)
	var to: float = ((f["b"] as Vector2) - top).dot(dir)
	if f.has("wall"):  # a half-pipe: the top of its walls
		across = float(f["floor"]) + Features.transition_run(f["curve"], f["grade"], f["wall"])
		from = 0.0
		to = float(f["length"])
	elif kind == "trench":
		across = float(f["floor"]) + Features.transition_run(f["curve"], f["grade"], f["depth"]) + 0.5
	else:
		across = float(f["width"]) * 0.5 - float(f["edge"]) * 0.5
	var n2: int = maxi(2, int((to - from) / spacing))
	for i in n2 + 1:
		var c: Vector2 = top + dir * lerpf(from, to, float(i) / float(n2))
		out.append(c + side * across)
		out.append(c - side * across)
	return out
