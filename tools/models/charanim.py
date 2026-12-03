"""Pose-by-description engine for the 53-bone Tripo rig: authors `idle` and `attack` actions for any character built on it.

Every frame is solved from a few NAMED PARAMETERS (see PARAMS) instead of per-bone angles, because the rigs' bone roll axes are
arbitrary.  A pose is built root to leaf in WORLD axes (+X the character's right, +Y front, +Z up; Blender orientation as exported):
  1. Hip: rotated (pitch / roll / yaw about the world axes) and moved; 2. Waist / Spine01 / Spine02: share the spine twist;
  3. Head; clavicle shrugs; 4. arms by analytic two-bone IK to a hand target, the weapon hand's rotation set so the held item's
  long axis points along an `aim` vector; the off hand either has its own target or FOLLOWS the weapon (a two-handed grip);
  5. legs by two-bone IK to the rest ankle positions (feet stay planted while the hips move; a foot that cannot reach is lifted).
An arm target is in the CHEST frame (it moves with the torso, "attached to the chest") or the WORLD frame (fixed in space: a planted
staff, a hammer that must reach the ground).  Parameters are interpolated per frame (attack: keys with easings; idle: sums of
sines that are 0 at t = 0, so every clip starts and ends on the rest pose, and idle loops exactly) and EVERY frame is keyed,
so the IK never drifts between keys.

Used by author_char_anims.py (specs in charanim_specs.py).
"""
import math

import bpy
from mathutils import Matrix, Quaternion, Vector

# Spine bones root to leaf with their share of the spine rotation.
SPINE: tuple = (("Waist", 0.30), ("Spine01", 0.35), ("Spine02", 0.35))
# All pose parameters with their rest value 0 (metres / degrees); per arm S in L, R: offset (m), aim vector, spin (deg) about the aim,
# euler rotation (deg, used when the arm has no aim), shrug (deg).  Aim components default to the weapon's rest axis (see Rig).
PARAMS: tuple = (
    "hip_x", "hip_y", "hip_z", "hip_pitch", "hip_roll", "hip_yaw",
    "sp_pitch", "sp_roll", "sp_yaw", "hd_pitch", "hd_roll", "hd_yaw",
    "L_x", "L_y", "L_z", "L_ax", "L_ay", "L_az", "L_spin", "L_rx", "L_ry", "L_rz", "L_shrug",
    "R_x", "R_y", "R_z", "R_ax", "R_ay", "R_az", "R_spin", "R_rx", "R_ry", "R_rz", "R_shrug",
    "L_follow", "R_follow", "LF_x", "LF_y", "LF_z", "RF_x", "RF_y", "RF_z",
)


def euler(rx: float, ry: float, rz: float) -> Matrix:
    """World rotation: X first, then Y, then Z (degrees)."""
    return (Matrix.Rotation(math.radians(rz), 3, "Z") @ Matrix.Rotation(math.radians(ry), 3, "Y") @ Matrix.Rotation(math.radians(rx), 3, "X"))


def ease(kind: str, s: float) -> float:
    if kind == "lin":
        return s
    if kind == "out":  # fast start, soft stop (a strike)
        return 1 - (1 - s) ** 2.5
    if kind == "in":  # slow start, fast end (a wind-up that falls into the blow)
        return s ** 2.2
    return s * s * (3 - 2 * s)  # smooth


class Rig:
    """Wraps an armature object; captures the rest pose; poses it from a parameter dict."""

    def __init__(self, arm, weapon_side: str, axis_rest, tip_rest, grip2=None, height: float = 1.8):
        self.arm = arm
        self.mw = arm.matrix_world.copy()
        self.side = weapon_side  # 'L' or 'R'
        self.axis = Vector(axis_rest).normalized()  # rest direction of the held item's long axis (hand -> tip), world
        self.tip_rest = Vector(tip_rest)  # a point on the item (tip / head), world rest
        self.height = height  # body height (m), scales idle amplitudes
        self.clamped = 0.0  # largest IK overreach seen in the current clip (m)
        self.reset()
        self.rest_w = {pb.name: self.mw @ pb.matrix for pb in arm.pose.bones}
        self.rest_q = {n: m.to_3x3().normalized().to_quaternion() for n, m in self.rest_w.items()}
        self.rest_head = {n: m.translation.copy() for n, m in self.rest_w.items()}
        self.grip2 = Vector(grip2) if grip2 is not None else None  # world rest point the off hand grips on the item (two-handed items)
        self.len = {}
        for s in "LR":
            self.len[s + "arm"] = ((self.rest_head[s + "_Upperarm"] - self.rest_head[s + "_Forearm"]).length, (self.rest_head[s + "_Forearm"] - self.rest_head[s + "_Hand"]).length)
            self.len[s + "leg"] = ((self.rest_head[s + "_Thigh"] - self.rest_head[s + "_Calf"]).length, (self.rest_head[s + "_Calf"] - self.rest_head[s + "_Foot"]).length)
        self.pole0 = {}
        for s in "LR":
            self.pole0[s + "arm"] = self._pole(s + "_Upperarm", s + "_Forearm", s + "_Hand", Vector((1.0 if s == "R" else -1.0, -1.0, -0.2)))
            self.pole0[s + "leg"] = self._pole(s + "_Thigh", s + "_Calf", s + "_Foot", Vector((0, 1, 0)))

    # ---- low level
    def _pole(self, a, b, c, default: Vector) -> Vector:
        """Rest bend direction of a two-bone chain: the knee / elbow's offset from the root-to-end line."""
        ra, rb, rc = self.rest_head[a], self.rest_head[b], self.rest_head[c]
        line = (rc - ra).normalized()
        p = (rb - ra) - line * (rb - ra).dot(line)
        return p.normalized() if p.length > 0.01 * (rc - ra).length else default.normalized()

    def reset(self) -> None:
        for pb in self.arm.pose.bones:
            pb.location = (0, 0, 0)
            pb.rotation_mode = "QUATERNION"
            pb.rotation_quaternion = (1, 0, 0, 0)
            pb.scale = (1, 1, 1)
        bpy.context.view_layer.update()

    def world(self, name: str) -> Matrix:
        return self.mw @ self.arm.pose.bones[name].matrix

    def head(self, name: str) -> Vector:
        return self.world(name).translation.copy()

    def rotate(self, name: str, rot, pivot: Vector = None, move: Vector = None) -> None:
        """Rotate pose bone `name` (and children) about `pivot` (default its head) by a 3x3 matrix or quaternion, then translate."""
        M = self.world(name)
        p = pivot if pivot is not None else M.translation.copy()
        R = rot.to_matrix() if isinstance(rot, Quaternion) else rot
        T = Matrix.Translation(p) @ R.to_4x4() @ Matrix.Translation(-p)
        if move is not None:
            T = Matrix.Translation(move) @ T
        self.arm.pose.bones[name].matrix = self.mw.inverted() @ (T @ M)
        bpy.context.view_layer.update()

    def aim(self, name: str, child: str, direction: Vector) -> None:
        cur = (self.head(child) - self.head(name)).normalized()
        self.rotate(name, cur.rotation_difference(direction.normalized()))

    def set_rot(self, name: str, q_target: Quaternion) -> None:
        cur = self.world(name).to_3x3().normalized().to_quaternion()
        self.rotate(name, q_target @ cur.inverted())

    def ik2(self, up: str, mid: str, end: str, lens: tuple, target: Vector, pole: Vector) -> Vector:
        """Two-bone IK: returns the position the end actually reaches (clamped to the chain's length)."""
        S = self.head(up)
        a, b = lens
        v = target - S
        d = v.length
        reach = a + b - 1e-4
        self.last_over = max(0.0, d - reach)
        if d > reach:
            self.clamped = max(self.clamped, d - reach)
            v = v * (reach / d)
            d = reach
        d = max(d, abs(a - b) + 1e-3)
        u = v.normalized()
        x = (d * d + a * a - b * b) / (2 * d)
        h = math.sqrt(max(a * a - x * x, 0.0))
        p = pole - u * pole.dot(u)
        p = p.normalized() if p.length > 1e-6 else Vector((0, 1, 0))
        E = S + u * x + p * h
        self.aim(up, mid, E - S)
        T = S + u * d
        self.aim(mid, end, T - self.head(mid))
        return T

    # ---- the pose
    def pose(self, P: dict, arms: dict) -> dict:
        """Poses the rig from parameters P (missing = 0).  arms[side] = {'frame': 'chest'|'world', 'weapon': bool, 'follow': bool}.
        Returns {'tip': item tip world position, 'hand': weapon hand position}."""
        g = lambda k: P.get(k, 0.0)
        self.reset()
        self.over = {}  # per chain: how far (m) its target was beyond reach in this frame
        mw0 = self.rest_w
        # hip
        self.rotate("Hip", euler(g("hip_pitch"), g("hip_roll"), g("hip_yaw")), move=Vector((g("hip_x"), g("hip_y"), g("hip_z"))))
        for bn, sh in SPINE:
            self.rotate(bn, euler(g("sp_pitch") * sh, g("sp_roll") * sh, g("sp_yaw") * sh))
        self.rotate("Head", euler(g("hd_pitch"), g("hd_roll"), g("hd_yaw")))
        for s, sg in (("L", -1.0), ("R", 1.0)):
            if g(s + "_shrug"):
                self.rotate(s + "_Clavicle", euler(0, -sg * g(s + "_shrug"), 0))
        chest = self.world("Spine02") @ mw0["Spine02"].inverted()
        hipd = self.world("Hip") @ mw0["Hip"].inverted()
        out = {"over": self.over}
        order = [s for s in "LR" if not arms[s].get("follow")] + [s for s in "LR" if arms[s].get("follow")]
        weapon_xf = None
        for s in order:
            cfg = arms[s]
            D = chest if cfg.get("frame", "chest") == "chest" else Matrix.Identity(4)
            D3 = D.to_3x3()
            hand0 = self.rest_head[s + "_Hand"]
            off = Vector((g(s + "_x"), g(s + "_y"), g(s + "_z")))
            tgt = D @ (hand0 + off) if cfg.get("frame", "chest") == "chest" else hand0 + off
            if cfg.get("weapon"):
                aim = Vector((g(s + "_ax"), g(s + "_ay"), g(s + "_az")))
                aim = aim.normalized() if aim.length > 1e-6 else self.axis
                q = self.axis.rotation_difference(aim)
                R3 = Matrix.Rotation(math.radians(g(s + "_spin")), 3, aim) @ q.to_matrix()
            else:
                R3 = euler(g(s + "_rx"), g(s + "_ry"), g(s + "_rz"))
            R3 = D3.normalized() @ R3
            w = g(s + "_follow") if cfg.get("follow") else 0.0
            if w > 0:  # blend the free hand toward a grip on the weapon (two-handed items); w = 0 is the free hand, 1 the grip
                Wrot, Hw = weapon_xf
                grip = Hw + Wrot @ (self.grip2 - self.rest_head[self.side + "_Hand"])
                tgt = tgt + (grip - tgt) * w
                R3 = R3.to_quaternion().slerp(Wrot.to_quaternion(), w).to_matrix()
            pole = D3.normalized() @ self.pole0[s + "arm"]
            if cfg.get("rigid") == "forearm":
                # the item is skinned to the FOREARM (the necromancer's staff shaft): move forearm + hand as one rigid piece.  The elbow
                # goes where that puts the hand on the target, clamped to the upper arm's length; the hand just follows its parent.
                E0 = self.rest_head[s + "_Forearm"]
                # in this mode the offset parameters move the ELBOW (the hand ends where the rigid forearm puts it)
                Ew = D @ (E0 + off) if cfg.get("frame", "chest") == "chest" else E0 + off
                S = self.head(s + "_Upperarm")
                v = Ew - S
                self.over[s + "arm"] = max(0.0, v.length - self.len[s + "arm"][0])
                self.aim(s + "_Upperarm", s + "_Forearm", v)
                self.rotate(s + "_Upperarm", Quaternion(), move=Vector((0, 0, 0)))
                E = self.head(s + "_Forearm")
                self.set_rot(s + "_Forearm", R3.to_quaternion() @ self.rest_q[s + "_Forearm"])
                Hp = self.head(s + "_Hand")
            else:
                Hp = self.ik2(s + "_Upperarm", s + "_Forearm", s + "_Hand", self.len[s + "arm"], tgt, pole)
                self.over[s + "arm"] = self.last_over
                self.set_rot(s + "_Hand", R3.to_quaternion() @ self.rest_q[s + "_Hand"])
            if cfg.get("weapon"):
                weapon_xf = (R3, Hp)
                out["hand"] = Hp
                out["tip"] = Hp + R3 @ (self.tip_rest - hand0)
        for s in "LR":
            foot0 = self.rest_head[s + "_Foot"]
            tgt = foot0 + Vector((g(s + "F_x"), g(s + "F_y"), g(s + "F_z")))
            pole = hipd.to_3x3().normalized() @ self.pole0[s + "leg"]
            self.ik2(s + "_Thigh", s + "_Calf", s + "_Foot", self.len[s + "leg"], tgt, pole)
            self.over[s + "leg"] = self.last_over
            self.set_rot(s + "_Foot", self.rest_q[s + "_Foot"])
        return out


def key_frame(arm, frame: int, last: dict) -> None:
    """Keys location / rotation / scale of every pose bone (quaternions made compatible with the previous key)."""
    for pb in arm.pose.bones:
        q = pb.rotation_quaternion.copy()
        if pb.name in last:
            q.make_compatible(last[pb.name])
            pb.rotation_quaternion = q
        last[pb.name] = q.copy()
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


def attack_params(keys: list, t: float, rest_aim: dict) -> dict:
    """Parameters at time t from keys [(time, easing, {param: value})]; values not given hold their previous value."""
    cur: dict = dict(rest_aim)
    prev_t, prev = 0.0, dict(rest_aim)
    for kt, ez, vals in keys:
        nxt = dict(prev)
        nxt.update(vals)
        if t <= kt + 1e-9:
            s = 0.0 if kt <= prev_t else min(1.0, max(0.0, (t - prev_t) / (kt - prev_t)))
            e = ease(ez, s)
            return {k: prev.get(k, 0.0) + (nxt.get(k, 0.0) - prev.get(k, 0.0)) * e for k in set(prev) | set(nxt)}
        prev_t, prev = kt, nxt
    return prev


def idle_params(terms: dict, t: float, T: float, scale: float, rest_aim: dict) -> dict:
    """Idle parameters: sum over terms {param: [(amplitude, harmonic, phase_deg)]} of amplitude * sin(2 pi h t / T + phase) minus its
    value at t = 0 (so the clip starts and ends on the rest pose); metre-valued params (names ending _x _y _z) scale with body height."""
    out = dict(rest_aim)
    for k, lst in terms.items():
        v = 0.0
        for amp, h, ph in lst:
            v += amp * (math.sin(2 * math.pi * h * t / T + math.radians(ph)) - math.sin(math.radians(ph)))
        if k.endswith(("_x", "_y", "_z")) and not k.endswith(("_ax", "_ay", "_az")):
            v *= scale
        out[k] = out.get(k, 0.0) + v
    return out
