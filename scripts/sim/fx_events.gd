## FxEvents: an append-only list of what just happened in the fight, for the view's effects
## (GDD §11, §15.0 "Cheap combat effects"): a hit at a point by a weapon, an enemy death, a
## Shadow Blast detonation, a spell cast, a link of a lightning chain. The Sim fills it only when a view has attached one
## (`Sim.fx`, null in the autotest and the self-check) and never reads it back; the view
## drains it each frame with clear(). Beyond CAP events the newest are dropped until the view
## drains it. Recording uses no RNG and changes no sim state, so a seed's summary is the same
## with or without a view.
class_name FxEvents
extends RefCounted

const FX := preload("res://scripts/data/fx_data.gd")

## Event kinds.
enum Kind {
	HIT,    ## a hit on an enemy: pos = its body centre, a = 0
	DEATH,  ## an enemy died: pos = its body centre, a = its body radius (m)
	BLAST,  ## a Shadow Blast detonation or a Bone Hound's bite: pos = its centre, a = its radius (m)
	CAST,   ## a spell fired: pos = the necromancer's body centre, a = 0
	ARC,    ## one link of a Soul Chains bolt: pos = where it leapt from, to = the enemy it struck, a = 0
}

## Kind of each event (Kind).
var kind: PackedInt32Array = PackedInt32Array()
## Where each event happened, m.
var pos: PackedVector3Array = PackedVector3Array()
## Each event's size number (see Kind), m.
var a: PackedFloat32Array = PackedFloat32Array()
## Weapon id behind each event ("" for a death).
var src: PackedStringArray = PackedStringArray()
## Second point of each event, m (ARC: the end of the link; zero for every other kind).
var to: PackedVector3Array = PackedVector3Array()


## Records one event (dropped once CAP events wait).
func add(k: int, p: Vector3, size: float, source: String, end: Vector3 = Vector3.ZERO) -> void:
	if kind.size() >= FX.EVENT_CAP:
		return
	kind.append(k)
	pos.append(p)
	a.append(size)
	src.append(source)
	to.append(end)


## Number of events waiting.
func size() -> int:
	return kind.size()


## Empties the list (the view, after drawing them).
func clear() -> void:
	kind.clear()
	pos.clear()
	a.clear()
	src.clear()
	to.clear()
