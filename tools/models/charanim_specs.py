"""Per-character `idle` / `attack` descriptions for charanim.py (the 53-bone Tripo rig; world axes, +X right, +Y front, +Z up).

All numbers are in metres (offsets from the REST hand / foot position, at the rig's own scale) and degrees, and are
TUNING (not game data): they were found by looking at contact sheets.  An attack is a list of keys (time s, easing, {param: value});
a param not named in a key holds its previous value; the clip starts and ends on the rest pose (all offsets 0).  An idle is
sums of sines (amplitude, harmonic, phase deg) over the loop length, 0 at t = 0, so it starts on the rest pose and loops exactly;
metre amplitudes are given for a 1.8 m body and scaled by height / 1.8.
Per character:
  file       model stem in assets/models (<file>_rigged.glb)
  height     body height m (idle scale)
  side       the weapon hand, 'L' or 'R'
  axis       the held item's long axis at rest, hand -> tip (world direction)
  tip_len    hand -> tip distance along that axis (m), the point reported as the item tip
  grip2      None, or the distance below the weapon hand along the axis where a two-handed grip puts the off hand
  arms       per hand: frame 'chest' (follows the torso) or 'world' (fixed in space), 'weapon' / 'follow' flags
  attack     duration s, hit time s (the moment of impact / release), keys
  idle       duration s, terms
Aim vectors are written (x, y, z) and need not be unit length.
"""

# Idle terms shared by the humanoids standing on two feet (weight shift, breathing, a slow look about).
_BASE_IDLE: dict = {
    "hip_x": [(0.045, 1, 0)], "hip_z": [(-0.016, 2, -90)], "hip_roll": [(2.2, 1, 0)], "hip_yaw": [(2.5, 1, 0)],
    "sp_pitch": [(3.6, 2, 0)], "sp_roll": [(-3.0, 1, 0)], "sp_yaw": [(3.5, 1, 0)], "hd_pitch": [(-2.5, 2, 0)], "hd_yaw": [(6.0, 1, 0)],
    "L_shrug": [(2.2, 2, 0)], "R_shrug": [(2.2, 2, 0)],
}

SPECS: dict = {
    # ---- Skeleton Warrior: one-handed horizontal slash, right to left
    "skeleton_warrior": {
        "file": "skeleton_warrior", "height": 1.85, "side": "R", "axis": (0.35, 0.45, -0.82), "tip_len": 0.80, "grip2": None,
        "arms": {"R": {"frame": "chest", "weapon": True}, "L": {"frame": "chest"}},
        "attack": {
            "duration": 0.50, "hit": 0.20,
            "keys": [
                (0.12, "smooth", {"sp_yaw": -30, "hip_yaw": -8, "hd_yaw": 14, "hip_z": -0.03, "R_x": 0.10, "R_y": 0.09, "R_z": 0.33,
                                  "R_ax": 0.79, "R_ay": 0.60, "R_az": 0.10, "L_y": -0.08, "L_z": 0.10}),
                (0.20, "lin", {"sp_yaw": 0, "hip_yaw": 0, "hd_yaw": 0, "hip_y": 0.04, "R_x": -0.25, "R_y": 0.36, "R_z": 0.28,
                               "R_ax": 0.0, "R_ay": 1.0, "R_az": 0.08}),
                (0.30, "out", {"sp_yaw": 28, "hip_yaw": 10, "hd_yaw": -10, "hip_y": 0.0, "R_x": -0.50, "R_y": 0.24, "R_z": 0.28,
                               "R_ax": -0.79, "R_ay": 0.60, "R_az": 0.10}),
                (0.50, "smooth", {"sp_yaw": 0, "hip_yaw": 0, "hd_yaw": 0, "hip_z": 0, "R_x": 0, "R_y": 0, "R_z": 0, "R_ax": 0.35, "R_ay": 0.45,
                                  "R_az": -0.82, "L_y": 0, "L_z": 0}),
            ]},
        "idle": {"duration": 2.4, "terms": dict(_BASE_IDLE, R_y=[(0.02, 2, 0)], R_z=[(0.025, 1, 0)], R_ax=[(0.06, 1, 0)], L_y=[(0.03, 1, 0)], L_z=[(0.02, 2, 0)])},
    },
    # ---- Covenant Recruit: spear thrust along the facing
    "covenant_recruit": {
        "file": "covenant_recruit", "height": 2.0, "side": "L", "axis": (0.0, 0.09, 1.0), "tip_len": 0.89, "grip2": None,
        "arms": {"L": {"frame": "chest", "weapon": True}, "R": {"frame": "chest"}},
        "attack": {
            "duration": 0.50, "hit": 0.22,
            "keys": [
                (0.17, "smooth", {"sp_yaw": 14, "hip_yaw": 6, "hd_yaw": -10, "hip_y": -0.04, "L_x": 0.12, "L_y": -0.14, "L_z": -0.04,
                                  "L_ax": -0.10, "L_ay": 1.0, "L_az": 0.12, "R_y": -0.05, "R_z": 0.04}),
                (0.22, "lin", {"sp_yaw": -18, "hip_yaw": -8, "hd_yaw": 12, "hip_y": 0.12, "hip_z": -0.05, "sp_pitch": 6, "L_x": 0.06, "L_y": 0.24,
                               "L_z": 0.0, "L_ax": -0.05, "L_ay": 1.0, "L_az": 0.10}),
                (0.30, "smooth", {"L_y": 0.22}),
                (0.50, "smooth", {"sp_yaw": 0, "hip_yaw": 0, "hd_yaw": 0, "hip_y": 0, "hip_z": 0, "sp_pitch": 0, "L_x": 0, "L_y": 0, "L_z": 0,
                                  "L_ax": 0.0, "L_ay": 0.09, "L_az": 1.0, "R_y": 0, "R_z": 0}),
            ]},
        "idle": {"duration": 2.4, "terms": dict(_BASE_IDLE, L_x=[(0.015, 1, 0)], L_y=[(0.02, 1, 0)], L_z=[(0.02, 2, 0)], R_y=[(0.03, 1, 0)], R_z=[(0.02, 2, 0)])},
    },
    # ---- Footman: a short sword stab from behind the shield
    "footman": {
        "file": "footman", "height": 1.8, "side": "R", "axis": (-0.42, 0.57, -0.71), "tip_len": 0.80, "grip2": None,
        "arms": {"R": {"frame": "chest", "weapon": True}, "L": {"frame": "chest"}},
        "attack": {
            "duration": 0.50, "hit": 0.20,
            "keys": [
                (0.15, "smooth", {"sp_yaw": -12, "hip_yaw": -5, "hd_yaw": 8, "hip_y": -0.03, "R_x": -0.14, "R_y": -0.10, "R_z": 0.14,
                                  "R_ax": -0.12, "R_ay": 1.0, "R_az": 0.05, "L_y": 0.10, "L_z": 0.12, "L_rx": 15}),
                (0.20, "lin", {"sp_yaw": 14, "hip_yaw": 6, "hd_yaw": -8, "hip_y": 0.12, "hip_z": -0.04, "sp_pitch": 6, "R_x": -0.10, "R_y": 0.28,
                               "R_z": 0.10, "R_ax": -0.04, "R_ay": 1.0, "R_az": 0.03, "L_y": 0.14}),
                (0.28, "smooth", {"R_y": 0.26}),
                (0.50, "smooth", {"sp_yaw": 0, "hip_yaw": 0, "hd_yaw": 0, "hip_y": 0, "hip_z": 0, "sp_pitch": 0, "R_x": 0, "R_y": 0, "R_z": 0,
                                  "R_ax": -0.42, "R_ay": 0.57, "R_az": -0.71, "L_y": 0, "L_z": 0, "L_rx": 0}),
            ]},
        "idle": {"duration": 2.4, "terms": dict(_BASE_IDLE, R_y=[(0.02, 2, 0)], R_z=[(0.025, 1, 0)], R_ax=[(0.06, 1, 0)], L_y=[(0.03, 1, 0)], L_z=[(0.025, 2, 0)])},
    },
    # ---- Sir Alaric: heavy two-handed overhead hammer slam (the hammer is in the left hand, the right hand joins on the shaft)
    "sir_alaric": {
        "file": "sir_alaric", "height": 3.0, "side": "L", "axis": (-0.04, 0.23, 0.97), "tip_len": 0.74, "grip2": 0.55,
        "arms": {"L": {"frame": "world", "weapon": True}, "R": {"frame": "chest", "follow": True}},
        "attack": {
            "duration": 1.00, "hit": 0.70,
            "keys": [
                (0.12, "smooth", {"hip_z": -0.10, "sp_pitch": -6, "hd_pitch": -4}),
                (0.44, "smooth", {"hip_z": -0.06, "sp_pitch": -14, "sp_yaw": 22, "hd_pitch": -10, "L_x": 0.62, "L_y": -0.25, "L_z": 0.85,
                                  "L_ax": 0.0, "L_ay": -0.45, "L_az": 0.90, "L_shrug": 8, "R_shrug": 8, "R_follow": 1.0}),
                (0.70, "in", {"hip_z": -0.42, "hip_y": 0.22, "sp_pitch": 52, "sp_yaw": 24, "hd_pitch": 22, "L_x": 0.58, "L_y": 0.60, "L_z": -0.78,
                              "L_ax": 0.0, "L_ay": 0.55, "L_az": -0.83, "L_shrug": 0, "R_shrug": 0, "RF_y": 0.30}),
                (0.80, "out", {"sp_pitch": 54, "hip_z": -0.44}),
                (1.00, "smooth", {"hip_z": 0, "hip_y": 0, "sp_pitch": 0, "hd_pitch": 0, "L_x": 0, "L_y": 0, "L_z": 0, "L_ax": -0.04, "L_ay": 0.23,
                                  "L_az": 0.97, "RF_y": 0, "R_follow": 0.0, "sp_yaw": 0}),
            ]},
        "idle": {"duration": 3.0, "terms": {
            "hip_x": [(0.035, 1, 0)], "hip_z": [(-0.016, 1, -90)], "hip_roll": [(1.8, 1, 0)], "hip_yaw": [(1.8, 1, 0)],
            "sp_pitch": [(2.6, 1, 0)], "sp_roll": [(-2.0, 1, 0)], "sp_yaw": [(2.4, 1, 0)], "hd_pitch": [(-1.8, 1, 0)], "hd_yaw": [(4.0, 1, 0)],
            "L_shrug": [(2.4, 1, 0)], "R_shrug": [(2.4, 1, 0)], "L_x": [(0.012, 1, 0)], "L_z": [(0.012, 1, 0)]}},
    },
    # ---- Necromancer: a quick cast with the free (right) hand; the staff stays planted in the left
    "necromancer": {
        "file": "necromancer", "height": 2.0, "side": "L", "axis": (0.0, 0.0, 1.0), "tip_len": 0.8, "grip2": None,
        "arms": {"L": {"frame": "world", "weapon": True}, "R": {"frame": "chest"}},
        "attack": {
            "duration": 0.35, "hit": 0.15,
            "keys": [
                (0.09, "smooth", {"sp_yaw": -10, "hip_yaw": -4, "hd_yaw": 6, "R_y": -0.08, "R_z": 0.12, "R_rx": -20}),
                (0.15, "out", {"sp_yaw": 8, "hip_yaw": 3, "hd_yaw": -5, "sp_pitch": 6, "hip_y": 0.03, "R_x": -0.10, "R_y": 0.34, "R_z": 0.36, "R_rx": 100}),
                (0.20, "smooth", {"R_y": 0.32}),
                (0.35, "smooth", {"sp_yaw": 0, "hip_yaw": 0, "hd_yaw": 0, "sp_pitch": 0, "hip_y": 0, "R_x": 0, "R_y": 0, "R_z": 0, "R_rx": 0}),
            ]},
        "idle": {"duration": 3.0, "terms": {
            "hip_x": [(0.025, 1, 0)], "hip_z": [(-0.010, 2, -90)], "hip_roll": [(1.4, 1, 0)], "hip_yaw": [(1.8, 1, 0)],
            "sp_pitch": [(2.4, 2, 0)], "sp_roll": [(-1.8, 1, 0)], "sp_yaw": [(2.4, 1, 0)], "hd_pitch": [(-1.8, 2, 0)], "hd_yaw": [(4.5, 1, 0)],
            "L_shrug": [(1.8, 2, 0)], "R_shrug": [(2.0, 2, 0)],
            "R_x": [(0.02, 1, 0)], "R_y": [(0.03, 2, 0)], "R_z": [(0.05, 1, 0)], "R_rx": [(6.0, 1, 0)]}},
    },
}


# ---- Necromancer `slide`: a looping low ground slide (a pose with a little life, ~1 s).  Hips drop SLIDE hip_z below rest, the right
# leg leads straight out in front, the left is folded under, the torso leans back ~30 deg with the head kept up, the staff trails
# behind to the left, the free hand hangs low.  Loop terms are sums of sines over `duration` (whole harmonics, so it is seamless).
SLIDE: dict = {
    "duration": 1.0,
    "base": {"hip_z": -0.45, "hip_y": -0.05, "hip_pitch": -8, "sp_pitch": -24, "hd_pitch": 26, "sp_yaw": 0, "RF_y": 0.62, "RF_x": 0.04, "RF_z": 0.0,
             "LF_x": 0.20, "LF_y": -0.32, "LF_z": 0.0,
             "L_x": -0.25, "L_y": 0.0, "L_z": -0.05, "L_ax": -0.12, "L_ay": -1.0, "L_az": 0.22,
             "R_x": 0.08, "R_y": 0.04, "R_z": 0.10, "R_rx": 20},
    "terms": {"hip_x": [(0.03, 1, 0)], "hip_roll": [(2.5, 1, 0)], "hip_z": [(0.012, 6, 0), (0.008, 9, 40)], "sp_roll": [(-2.5, 1, 0)],
              "sp_pitch": [(1.5, 2, 0)], "hd_pitch": [(-1.5, 2, 0)], "sp_yaw": [(2.0, 1, 90)],
              "L_z": [(0.03, 2, 0)], "L_y": [(0.02, 1, 0)], "L_ax": [(0.05, 1, 0)], "R_z": [(0.03, 2, 90)], "R_y": [(0.02, 1, 0)]},
}
