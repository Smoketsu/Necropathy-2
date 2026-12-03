"""Scripted animation authoring for a rig made by self_rig.py: the `attack` (one-handed horizontal swing, ~0.4 s) and `idle`
(2 s looping breathing and weight shift) actions, keyed on the pose bones by WORLD-space rotations.

Why world space: the donor skeleton's bone roll axes are whatever Tripo made them, so an angle keyed "about the bone's X"
is a guess.  Here every key is described as rotations about the character's own axes (+X right, +Y front, +Z up; Blender
orientation, as exported) around the bone's head, applied root to leaf, and then converted to the bone's local quaternion
by assigning `pose_bone.matrix`.  The same description works for any character built on this 53-bone rig, and a left- or
right-handed weapon only flips the sign of the Y / Z angles (a mirror across x = 0).

Entry point: add_actions(arm, bone_pos, hand_of) creates the actions and parks them as NLA strips (the walk stays the active
action), the way reduce_tripo_rigged.py ships `slash`.
"""
import math

import bpy
from mathutils import Matrix, Quaternion, Vector

# Duration of the attack (s) and its key times as fractions of it: rest, wind-up peak, mid swing, end of swing, rest.
ATTACK_SECONDS: float = 0.4
ATTACK_KEYS: tuple = (0.0, 0.25, 0.45, 0.65, 1.0)
# Duration of the idle loop (s) and keys per loop.
IDLE_SECONDS: float = 2.0
IDLE_KEYS: int = 8
# Spine chain (root to leaf) the torso twist is shared over, with each bone's share of the twist.
SPINE: tuple = (("Waist", 0.30), ("Spine01", 0.35), ("Spine02", 0.35))
# Attack design for a RIGHT-handed swing, per key: torso yaw (deg about +Z; negative = turn right), arm abduction (deg about +Y;
# negative lifts the right arm out to the side), arm yaw (deg about +Z, after the abduction; positive sweeps the arm forward and
# across the body), elbow bend (deg about +Z at the forearm), held-pole elevation (deg above horizontal; None = leave the grip as the arm carries it).  The pole is turned to lie HORIZONTAL along the arm's own
# azimuth (a bar swung out and across), by aiming the hand's rest +Z axis (the way a held spear points) there.
ATTACK_TORSO: tuple = (0.0, -38.0, -6.0, 34.0, 0.0)
ATTACK_ABDUCT: tuple = (0.0, -50.0, -55.0, -52.0, 0.0)
ATTACK_YAW: tuple = (0.0, -62.0, 5.0, 70.0, 0.0)
ATTACK_ELBOW: tuple = (0.0, 25.0, 8.0, 0.0, 0.0)
ATTACK_WRIST: tuple = (None, 8.0, 8.0, 8.0, None)
# Idle design: chest pitch amplitude (deg), shoulder lift (deg), head counter-pitch (deg), hip sway (fraction of body height),
# pelvis roll (deg), arm sway (deg).
IDLE_CHEST: float = 1.6
IDLE_SHOULDER: float = 1.5
IDLE_HEAD: float = 0.8
IDLE_SWAY: float = 0.006
IDLE_ROLL: float = 1.4
IDLE_ARM: float = 1.8
# Bones keyed in every action (all of the rig's bones get identity keys so a clip never leaves a leftover pose).
ORDER_ROOT_TO_LEAF: tuple = ("BoneRoot", "Hip", "Pelvis", "Waist", "Spine01", "Spine02", "Head", "L_Clavicle", "L_Upperarm", "L_Forearm", "L_Hand",
                             "R_Clavicle", "R_Upperarm", "R_Forearm", "R_Hand")
AXIS: dict = {"X": Vector((1, 0, 0)), "Y": Vector((0, 1, 0)), "Z": Vector((0, 0, 1))}


def reset(arm) -> None:
    for pb in arm.pose.bones:
        pb.location = (0, 0, 0)
        pb.rotation_mode = "QUATERNION"
        pb.rotation_quaternion = (1, 0, 0, 0)
        pb.scale = (1, 1, 1)
    bpy.context.view_layer.update()


def apply_world(arm, name: str, rots: list, move: Vector = None, quat: Quaternion = None) -> None:
    """Rotates pose bone `name` (and so its children) by world rotations [(axis letter, degrees), ...] around its head, applied in order."""
    pb = arm.pose.bones[name]
    mw = arm.matrix_world
    M = mw @ pb.matrix
    head = M.translation.copy()
    R = Matrix.Identity(4)
    for ax, deg in rots:
        R = Matrix.Rotation(math.radians(deg), 4, AXIS[ax]) @ R
    if quat is not None:
        R = quat.to_matrix().to_4x4() @ R
    T = Matrix.Translation(head) @ R @ Matrix.Translation(-head)
    if move is not None:
        T = Matrix.Translation(move) @ T
    pb.matrix = mw.inverted() @ (T @ M)
    bpy.context.view_layer.update()


def key_all(arm, frame: int, last: dict) -> None:
    """Keys location, rotation, scale of every pose bone at `frame` (quaternions made compatible with the previous key)."""
    for pb in arm.pose.bones:
        q = pb.rotation_quaternion.copy()
        if pb.name in last:
            q.make_compatible(last[pb.name])
            pb.rotation_quaternion = q
        last[pb.name] = q
        pb.keyframe_insert("location", frame=frame)
        pb.keyframe_insert("rotation_quaternion", frame=frame)
        pb.keyframe_insert("scale", frame=frame)


def new_action(arm, name: str):
    for a in list(bpy.data.actions):
        if a.name == name:
            bpy.data.actions.remove(a)
    act = bpy.data.actions.new(name)
    arm.animation_data.action = act
    return act


def attack(arm, side: str, fps: float) -> int:
    """Authors the `attack` action; side 'R' or 'L' is the weapon hand.  Returns the number of frames."""
    sg = 1.0 if side == "R" else -1.0
    n = max(4, int(round(ATTACK_SECONDS * fps)))
    new_action(arm, "attack")
    last: dict = {}
    reset(arm)
    # the hand's rest rotation (armature-space 3x3): the held pole's axis is its +Z world direction at rest
    rest_hand = (arm.matrix_world.to_3x3() @ arm.pose.bones[side + "_Hand"].matrix.to_3x3())
    for k, frac in enumerate(ATTACK_KEYS):
        reset(arm)
        t, ab, yw, el, wr = ATTACK_TORSO[k] * sg, ATTACK_ABDUCT[k], ATTACK_YAW[k], ATTACK_ELBOW[k], ATTACK_WRIST[k]
        for bn, share in SPINE:
            apply_world(arm, bn, [("Z", t * share)])
        apply_world(arm, side + "_Clavicle", [("Z", yw * 0.25 * sg)])
        apply_world(arm, side + "_Upperarm", [("Y", ab * sg), ("Z", yw * sg)])
        apply_world(arm, side + "_Forearm", [("Z", el * sg)])
        if wr is not None:
            hb = arm.pose.bones[side + "_Hand"]
            dir_now = (arm.matrix_world.to_3x3() @ hb.matrix.to_3x3() @ rest_hand.inverted() @ Vector((0, 0, 1))).normalized()
            az = math.radians(yw * sg)
            out = Vector((sg, 0, 0))
            tgt = Vector((out.x * math.cos(az) - out.y * math.sin(az), out.x * math.sin(az) + out.y * math.cos(az), 0)).normalized()
            tgt = (tgt * math.cos(math.radians(wr)) + Vector((0, 0, math.sin(math.radians(wr))))).normalized()
            q = dir_now.rotation_difference(tgt)
            apply_world(arm, side + "_Hand", [], quat=q)
        key_all(arm, int(round(frac * n)), last)
    return n


def idle(arm, body_height: float, fps: float) -> int:
    """Authors the looping `idle` action (last key = first key).  Returns the number of frames."""
    n = max(8, int(round(IDLE_SECONDS * fps)))
    new_action(arm, "idle")
    last: dict = {}
    for k in range(IDLE_KEYS + 1):
        ph = 2 * math.pi * (k % IDLE_KEYS) / IDLE_KEYS  # the last key is the first key
        br = math.sin(ph)  # breath: in on the first half, out on the second
        sway = math.sin(ph - math.pi / 2)  # weight shift, a quarter cycle behind the breath
        reset(arm)
        apply_world(arm, "Hip", [("Y", -IDLE_ROLL * sway * 0.5)], move=Vector((IDLE_SWAY * body_height * sway, 0, 0)))
        apply_world(arm, "Pelvis", [("Y", -IDLE_ROLL * sway * 0.5)])
        apply_world(arm, "Spine01", [("X", -IDLE_CHEST * 0.6 * br), ("Y", IDLE_ROLL * sway * 0.7)])
        apply_world(arm, "Spine02", [("X", -IDLE_CHEST * br), ("Y", IDLE_ROLL * sway * 0.4)])
        apply_world(arm, "Head", [("X", IDLE_HEAD * br), ("Y", IDLE_ROLL * sway * 0.3)])
        for sd, sg in (("L", -1.0), ("R", 1.0)):
            apply_world(arm, sd + "_Clavicle", [("Y", sg * IDLE_SHOULDER * br)])
            apply_world(arm, sd + "_Upperarm", [("X", IDLE_ARM * math.sin(ph + (0 if sd == "L" else math.pi)) * 0.7)])
        key_all(arm, int(round(k * n / IDLE_KEYS)), last)
    return n


def add_actions(arm, bone_pos: dict, weapon_hand: str) -> None:
    """Adds `attack` and `idle` to the armature as NLA strips; weapon_hand is 'L_Hand' / 'R_Hand' (None = right)."""
    sc = bpy.context.scene
    fps = sc.render.fps / sc.render.fps_base
    walk = arm.animation_data.action
    side = (weapon_hand or "R_Hand")[0]
    height = max(p[1][2] for p in bone_pos.values())
    arm.animation_data.action = None
    print("anims: fps", fps, "weapon side", side)
    na = attack(arm, side, fps)
    ni = idle(arm, height, fps)
    for name, a in (("attack", bpy.data.actions["attack"]), ("idle", bpy.data.actions["idle"])):
        arm.animation_data.action = None
        track = arm.animation_data.nla_tracks.new()
        track.name = name
        track.strips.new(name, 0, a)
    arm.animation_data.action = walk
    reset(arm)
    print("anims: attack frames", na, "= %.2f s;  idle frames %d = %.2f s" % (na / fps, ni, ni / fps))
