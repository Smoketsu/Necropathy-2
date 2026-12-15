# Necropathy 2 character atelier

Open [atelier.tscn](atelier.tscn) in Godot and press **F6**. Use the arrow keys to change pages, drag to turn the figures, scroll to zoom, press Space to spin and R to reset. Each of the first 13 pages shows a summon on the left and its evolution on the right.

[Summons 01–06](../../../docs/models/atelier/retinue.jpg) · [Summons 07–13](../../../docs/models/atelier/apparitions.jpg)

## Roster

The 34 self-contained GLBs include the 13 summon classes and their 13 evolutions, Crypt Warder, Gravecaller, Wither Witch, Bone Oracle, Houndmaster, Crimson Footman, Templar Knight and Purifier. Crypt Warder is a separate alternate. The live Grave Mender evolution is Profane Bishop.

## Loading a model

Use the IDs from [catalog.gd](catalog.gd). The catalog loads only the requested asset. Each instance belongs to the caller.

```gdscript
## Display a single evolution in a Node3D preview.
extends Node3D

## Static preview model registry.
const Catalog := preload("res://assets/models/atelier/catalog.gd")

func _ready() -> void:
    var figure: Node3D = Catalog.make("frost_wraith", true)
    if figure != null:
        add_child(figure)
```

## Gameplay handoff

These are static review meshes with embedded materials. The gallery adds a cel shader to its own instances. The existing player and crowd models, simulation, spawns and animation tables are unchanged. The Web preset omits this preview folder.

1. Use the chosen GLB as the art source. Check height, pivot, facing and silhouette against the corresponding live figure. The gallery looks toward the models from +Z. Preserve the ground gap on hovering forms.
2. Create a separate gameplay mesh at the existing unit's triangle budget. Most summons have about 15–18k triangles. Bound Succubus and Lilim Matriarch have about 111k and 128k, respectively. The heroes also need reduction. The Bone Oracle has 14 mesh nodes.
3. Rig and author the required clips using [the model pipeline](../../../tools/models/README.md). Match the attack contact frame, walk cycle and idle. Verify the rig before baking crowd frames. Use custom skeletons for quadrupeds and tentacles.
4. Put approved gameplay exports outside the preview folder. Map them in the view layer and preserve billboard fallback. The current ghost table uses a tint for an evolution. Selecting a distinct evolved mesh in combat also requires a view change.
5. Run the project self-check, deterministic autotest, visual checks and Web performance test before switching live models.

## Asset check

From the project root, run the following commands.

```sh
godot --headless --import
godot --headless --script res://assets/models/atelier/check_atelier.gd
```

The second command opens each preview page and checks model instantiation, mesh bounds, triangles, shader assignment and evolution lookup. Expect 18 pages, 34 models, 13 pairs and zero failures.
