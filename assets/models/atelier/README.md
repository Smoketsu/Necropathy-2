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

This is a motion review pass. Check fast movement for minor cloth, hand and prop intersections, especially on long robes and during slides. The clips contain poses only. The game must drive travel, damage timing, spell effects and projectile release.

The gallery adds a cel shader to its own instances. The existing player and crowd models, simulation, spawns and animation tables are unchanged. The Web preset omits this preview folder.

1. Use the chosen GLB as the art source. Check height, pivot, facing and silhouette against the corresponding live figure. The gallery looks toward the models from +Z. Preserve the ground gap on hovering forms.
2. Create a separate gameplay mesh at the existing unit's triangle budget. Most summons have about 13–18k triangles. Bound Succubus and Lilim Matriarch have about 72k each. The heroes also need reduction. The Bone Oracle has 14 mesh nodes.
3. Retain skin weights during reduction and retest each clip with [the model pipeline](../../../tools/models/README.md). Match the attack contact frame, walk cycle and idle. Verify the rig before baking crowd frames.
4. Put approved gameplay exports outside the preview folder. Map them in the view layer and preserve billboard fallback. The current ghost table uses a tint for an evolution. Selecting a distinct evolved mesh in combat also requires a view change.
5. Run the project self-check, deterministic autotest, visual checks and Web performance test before switching live models.

## Asset check

From the project root, run the following commands.

```sh
godot --headless --import
godot --headless --script res://assets/models/atelier/check_atelier.gd
```

The second command opens each preview page and checks model instantiation, mesh bounds, triangles, shader assignment, skeleton bindings and evolution lookup. It samples five poses per clip and rejects frozen or nonfinite animation. Expect 18 pages, 34 models, 13 pairs, 106 clips and zero failures.
