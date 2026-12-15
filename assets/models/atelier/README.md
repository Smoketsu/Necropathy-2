# Necropathy 2 character atelier

Open [atelier.tscn](atelier.tscn) in Godot and press **F6**. Use the arrow keys to change pages, drag to turn the figures, scroll to zoom, press Space to spin and R to reset. Each of the first 13 pages shows a summon on the left and its evolution on the right.

[Summons 01–06](../../../docs/models/atelier/retinue.jpg) · [Summons 07–13](../../../docs/models/atelier/apparitions.jpg)

[Watch a staged encounter](../../../docs/models/atelier/encounter.mp4) with seven figures. The arena, travel, timing, impacts and spell overlays are for this shot only. This is an offline render of the same rigs.

[Watch the motion reel](../../../docs/models/atelier/motion.mp4) to see all 34 characters. The reel renders the GLB clips with a separate cel renderer, including camera turns, crossfades and slower attack playback. Characters are framed individually for readability. Use the gallery to compare actual scale and timing.

| Key | Motion |
| --- | --- |
| 1 | Idle |
| 2 | Walk, trot or flight, depending on the rig |
| 3 | Attack or cast |
| 4 | Slide on the two hero pages |
| P | Freeze or resume the pose while orbiting |

The gallery replays one-shots for inspection. It leaves the original animations untouched.

## Roster

The 34 self-contained GLBs include the 13 summon classes and their 13 evolutions, Crypt Warder, Gravecaller, Wither Witch, Bone Oracle, Houndmaster, Crimson Footman, Templar Knight and Purifier. Crypt Warder is a separate alternate. The live Grave Mender evolution is Profane Bishop.

## Loading a model

Use the IDs from [catalog.gd](catalog.gd). The catalog loads only the requested asset. Each instance belongs to the caller.

```gdscript
## Display a single evolution in a Node3D preview.
extends Node3D

## Preview model registry.
const Catalog := preload("res://assets/models/atelier/catalog.gd")

func _ready() -> void:
    var figure: Node3D = Catalog.make("frost_wraith", true)
    if figure != null:
        add_child(figure)
        var players := figure.find_children("*", "AnimationPlayer", true, false)
        if not players.is_empty():
            var player := players[0] as AnimationPlayer
            player.play(&"attack")
```

## Gameplay handoff

The GLBs include their own skin, skeleton, materials and in-place animation. Each has `idle`, `walk` and `attack`. The four heroes also have `slide`. Bind by bone name, since the 18–27 joint skeletons vary by creature. Hounds have separate forelegs, hind legs and a jaw. The winged and aquatic rigs include secondary motion for wings or tendrils. Hair and cloth movement is baked where present. There is no runtime cloth simulation or facial rig.

## Live cast

The Web preset excludes this source gallery. All 34 gameplay meshes live in
[`../cast/`](../cast/). Rebuild them from the project root with Blender 4.3 and Python with Pillow.

```sh
blender -b -t 4 --python-exit-code 1 -P tools/models/reduce_atelier.py
python3 tools/models/reduce_atelier.py
godot --headless --import
godot --headless --script res://scripts/test/cast_check.gd
```

The reducer keeps bind matrices and animation keys. It targets 1,550 triangles for
Covenant crowds, 3,000 for summons and 10,500 for heroes. Some disconnected surfaces
stop simplifying earlier, including both succubus forms at about 8,100 triangles.
The view rotates these +Z rigs into the existing -Z convention. Heroes use an
AnimationTree and keep all mesh parts. Summons sample a single live rig per slot.
The flight midpoint and attack timer drive the strike pose. Damage remains in the
simulation. Covenant units share baked frames and distant geometry with their elites.

## Asset check

From the project root, run the following commands.

```sh
godot --headless --import
godot --headless --script res://assets/models/atelier/check_atelier.gd
```

The second command opens each preview page and checks model instantiation, mesh bounds, triangles, shader assignment, skeleton bindings and evolution lookup. It samples five poses per clip and rejects frozen or nonfinite animation. Expect 18 pages, 34 models, 13 pairs, 106 clips and zero failures.
