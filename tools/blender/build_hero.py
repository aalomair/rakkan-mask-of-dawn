"""Procedurally builds & rigs RAKKAN, the dune-runner hero, with NLA animations.
Blender axes: hero faces +Y, up +Z (exported Y-up; +Y Blender → -Z Godot forward).
"""
import math
import os
import sys

sys.path.insert(0, os.path.dirname(__file__))
from common import *  # noqa
from common import _mat_cache
import bpy


def build_hero():
    reset()
    _mat_cache.clear()

    SKIN = mat("skin", "#C97B4A", roughness=0.62)
    SKIN_D = mat("skin_dark", "#A65C34", roughness=0.66)
    HAIR = mat("hair", "#2A1A15", roughness=0.45)
    VEST = mat("vest", "#F2DFAE", roughness=0.78)
    TEAL = mat("scarf_teal", "#12A3A3", roughness=0.7)
    TEAL_D = mat("teal_dark", "#0C6F78", roughness=0.75)
    ORANGE = mat("orange", "#F26B1D", roughness=0.55)
    ORANGE_D = mat("orange_deep", "#D94A1E", roughness=0.55)
    CREAM = mat("cream", "#FFF2D2", roughness=0.5)
    EYE_WHITE = mat("eye_white", "#FFFFFF", roughness=0.25)
    IRIS = mat("iris", "#1C8C86", roughness=0.25)
    PUPIL = mat("pupil", "#0B1114", roughness=0.2)
    GOLD = mat("gold", "#FFC13B", metallic=0.55, roughness=0.3, emission="#FFB020", emission_strength=0.25)
    LEATHER = mat("leather", "#6E4327", roughness=0.72)
    SOLE = mat("sole", "#FFF0D0", roughness=0.6)
    GLOVE = mat("glove", "#E9813A", roughness=0.6)

    # ---------------------------------------------------------------- parts
    P = []  # (object, bone)

    # hips / shorts
    P.append((cube("shorts", (0, 0, 0.84), (0.5, 0.36, 0.30), TEAL_D, bevel_w=0.11, bevel_seg=3), "hips"))
    P.append((cylinder("belt", (0, 0, 0.925), 0.29, 0.085, LEATHER, scale=(1, 0.68, 1), verts=24, bevel_w=0.025), "hips"))
    P.append((cube("buckle", (0, 0.205, 0.925), (0.13, 0.045, 0.11), GOLD, bevel_w=0.025), "hips"))
    # satchel on his left hip
    P.append((cube("satchel", (0.34, -0.04, 0.84), (0.18, 0.22, 0.25), LEATHER, rot=(0, 0.1, 0), bevel_w=0.055, bevel_seg=2), "hips"))
    P.append((cube("satchel_flap", (0.34, -0.04, 0.925), (0.19, 0.23, 0.08), ORANGE, rot=(0, 0.1, 0), bevel_w=0.03), "hips"))

    # torso vest (chest bone)
    P.append((cube("vest", (0, 0, 1.14), (0.6, 0.4, 0.52), VEST, bevel_w=0.15, bevel_seg=3), "chest"))
    P.append((sphere("belly", (0, 0.04, 1.02), (0.25, 0.19, 0.2), VEST, segments=20, rings=10), "spine"))
    # chest sun emblem
    P.append((cylinder("emblem_rim", (0, 0.205, 1.2), 0.115, 0.045, GOLD, rot=(math.radians(-90), 0, 0), verts=24, bevel_w=0.015), "chest"))
    P.append((cylinder("emblem_core", (0, 0.232, 1.2), 0.062, 0.03, ORANGE, rot=(math.radians(-90), 0, 0), verts=20, bevel_w=0.01), "chest"))
    # shoulder strap across chest (diagonal)
    P.append((cube("strap", (0.005, 0.2, 1.16), (0.075, 0.05, 0.58), LEATHER, rot=(0, math.radians(42), 0), bevel_w=0.02), "chest"))
    # scarf collar
    P.append((torus("scarf_collar", (0, -0.01, 1.4), 0.24, 0.105, TEAL, scale=(1.16, 0.95, 1.0), major_seg=28, minor_seg=12), "chest"))
    # scarf ribbons trailing behind (scarf bones)
    s1 = cube("scarf_seg1", (0, -0.43, 1.36), (0.33, 0.4, 0.085), TEAL, rot=(math.radians(13), 0, 0), bevel_w=0.035, bevel_seg=2)
    s2 = cube("scarf_seg2", (0, -0.8, 1.26), (0.30, 0.42, 0.075), TEAL, rot=(math.radians(23), 0, math.radians(3)), bevel_w=0.035, bevel_seg=2)
    s3 = cube("scarf_seg3", (0.02, -1.13, 1.11), (0.27, 0.32, 0.07), ORANGE, rot=(math.radians(33), 0, math.radians(6)), bevel_w=0.03, bevel_seg=2)
    s4 = cube("scarf_band", (0.015, -0.98, 1.18), (0.30, 0.11, 0.08), TEAL_D, rot=(math.radians(28), 0, math.radians(4)), bevel_w=0.025, bevel_seg=2)
    P += [(s1, "scarf_1"), (s2, "scarf_2"), (s3, "scarf_3"), (s4, "scarf_3")]

    # head / neck
    P.append((cylinder("neck", (0, 0, 1.4), 0.11, 0.17, SKIN_D, verts=16, bevel_w=0.03), "head"))
    P.append((sphere("head", (0, 0.015, 1.63), (0.355, 0.335, 0.35), SKIN, segments=28, rings=18), "head"))
    P.append((sphere("jaw", (0, 0.09, 1.51), (0.25, 0.23, 0.19), SKIN, segments=24, rings=12), "head"))
    # ears
    for sx in (-1, 1):
        P.append((sphere(f"ear_{sx}", (sx * 0.355, 0.0, 1.64), (0.075, 0.07, 0.13), SKIN, segments=14, rings=10), "head"))
        P.append((sphere(f"ear_in_{sx}", (sx * 0.385, 0.03, 1.645), (0.034, 0.035, 0.07), SKIN_D, segments=12, rings=8), "head"))
    # eyes
    for sx in (-1, 1):
        P.append((sphere(f"eye_white_{sx}", (sx * 0.128, 0.288, 1.675), (0.088, 0.058, 0.105), EYE_WHITE, segments=20, rings=12), "head"))
        P.append((sphere(f"iris_{sx}", (sx * 0.128, 0.337, 1.678), (0.045, 0.026, 0.053), IRIS, segments=18, rings=10), "head"))
        P.append((sphere(f"pupil_{sx}", (sx * 0.128, 0.356, 1.678), (0.023, 0.018, 0.031), PUPIL, segments=14, rings=8), "head"))
        P.append((sphere(f"glint_{sx}", (sx * 0.118, 0.372, 1.697), (0.012, 0.010, 0.014), EYE_WHITE, segments=10, rings=6), "head"))
        # eyebrows
        ry = -0.24 if sx > 0 else 0.24
        P.append((cube(f"brow_{sx}", (sx * 0.132, 0.315, 1.795), (0.155, 0.045, 0.045), HAIR, rot=(0, ry, sx * math.radians(-6)), bevel_w=0.02), "head"))
    # nose
    P.append((sphere("nose", (0, 0.345, 1.585), (0.064, 0.075, 0.056), SKIN_D, segments=18, rings=10), "head"))
    # cheeky grin
    P.append((sphere("mouth_dark", (0, 0.305, 1.445), (0.175, 0.055, 0.085), HAIR, segments=20, rings=10), "head"))
    P.append((cube("teeth", (0, 0.335, 1.468), (0.25, 0.04, 0.068), CREAM, bevel_w=0.03, bevel_seg=2), "head"))
    P.append((cube("tooth_gap", (0, 0.358, 1.468), (0.012, 0.01, 0.06), HAIR, bevel_w=0.004), "head"))
    # hair cap + swept quiff spikes
    P.append((sphere("hair_cap", (0, -0.055, 1.86), (0.35, 0.31, 0.215), HAIR, segments=24, rings=14), "head"))
    P.append((sphere("hair_back", (0, -0.21, 1.7), (0.28, 0.2, 0.25), HAIR, segments=20, rings=12), "head"))
    P.append((sphere("quiff_base", (0, 0.07, 1.98), (0.27, 0.23, 0.13), HAIR, segments=20, rings=12), "head"))
    quiffs = [
        ("quiff_c", (0.0, 0.05, 2.16), 0.15, 0.56, (math.radians(26), 0, 0)),
        ("quiff_l", (-0.17, 0.08, 2.09), 0.13, 0.46, (math.radians(18), math.radians(-22), 0)),
        ("quiff_r", (0.17, 0.08, 2.09), 0.13, 0.46, (math.radians(18), math.radians(22), 0)),
        ("quiff_f", (0.02, 0.24, 2.03), 0.11, 0.36, (math.radians(-18), 0, 0)),
        ("quiff_bl", (-0.16, -0.15, 2.0), 0.12, 0.36, (math.radians(52), math.radians(-14), 0)),
        ("quiff_br", (0.16, -0.15, 2.0), 0.12, 0.36, (math.radians(52), math.radians(14), 0)),
    ]
    for nm, loc, r1, depth, rot in quiffs:
        P.append((cone(nm, loc, r1, 0.018, depth, HAIR, rot=rot, verts=16, bevel_w=0.02), "head"))
    # headband
    P.append((torus("headband", (0, 0.01, 1.77), 0.325, 0.05, ORANGE, scale=(1.04, 0.98, 1.0), major_seg=32, minor_seg=10), "head"))
    P.append((sphere("headband_knot", (-0.27, -0.245, 1.775), (0.09, 0.09, 0.09), ORANGE, segments=14, rings=8), "head"))
    P.append((cube("headband_tail1", (-0.36, -0.37, 1.73), (0.085, 0.34, 0.055), ORANGE, rot=(math.radians(22), math.radians(14), math.radians(-18)), bevel_w=0.025), "head"))
    P.append((cube("headband_tail2", (-0.42, -0.34, 1.65), (0.08, 0.28, 0.05), ORANGE_D, rot=(math.radians(48), math.radians(20), math.radians(-22)), bevel_w=0.025), "head"))

    # arms
    for side, sx in (("L", 1), ("R", -1)):
        sh = Vector((sx * 0.33, 0.0, 1.27))
        el = Vector((sx * 0.56, 0.035, 1.10))
        wr = Vector((sx * 0.635, 0.085, 0.90))
        hd = Vector((sx * 0.68, 0.10, 0.77))
        P.append((sphere(f"shoulder_{side}", sh, (0.165, 0.165, 0.16), VEST, segments=18, rings=10), f"upper_arm.{side}"))
        P.append((limb(f"upper_arm_{side}", sh, el, 0.108, 0.088, SKIN), f"upper_arm.{side}"))
        P.append((sphere(f"elbow_{side}", el, (0.094, 0.094, 0.094), SKIN, segments=14, rings=8), f"forearm.{side}"))
        P.append((limb(f"forearm_{side}", el, wr, 0.088, 0.10, SKIN), f"forearm.{side}"))
        # teal wrist cuff
        c0 = el.lerp(wr, 0.74)
        c1 = el.lerp(wr, 0.92)
        P.append((limb(f"cuff_{side}", c0, c1, 0.122, 0.125, TEAL), f"forearm.{side}"))
        # oversized mascot glove
        P.append((sphere(f"glove_{side}", hd, (0.165, 0.175, 0.185), GLOVE, segments=22, rings=14), f"hand.{side}"))
        P.append((sphere(f"thumb_{side}", (hd.x - sx * 0.115, hd.y + 0.08, hd.z + 0.075), (0.075, 0.085, 0.08), GLOVE, segments=16, rings=10), f"hand.{side}"))
        for k in range(3):
            P.append((sphere(f"knuckle_{side}_{k}", (hd.x - sx * 0.055 + sx * 0.005 * k, hd.y + 0.105, hd.z - 0.075 - k * 0.035), (0.06, 0.075, 0.07), GLOVE, segments=14, rings=8), f"hand.{side}"))
        # gold wrist ring
        P.append((torus(f"wrist_ring_{side}", wr.lerp(hd, 0.2), 0.115, 0.028, GOLD, rot=(math.radians(65), 0, 0), major_seg=18, minor_seg=7), f"hand.{side}"))

    # legs
    for side, sx in (("L", 1), ("R", -1)):
        hip = Vector((sx * 0.155, 0.0, 0.84))
        knee = Vector((sx * 0.17, 0.035, 0.47))
        ankle = Vector((sx * 0.17, 0.0, 0.145))
        P.append((limb(f"thigh_{side}", hip, knee, 0.142, 0.118, TEAL_D), f"thigh.{side}"))
        P.append((sphere(f"knee_{side}", knee, (0.112, 0.118, 0.115), SKIN, segments=16, rings=10), f"shin.{side}"))
        P.append((limb(f"shin_{side}", knee, ankle, 0.105, 0.092, SKIN), f"shin.{side}"))
        # sock
        P.append((limb(f"sock_{side}", knee.lerp(ankle, 0.74), ankle + Vector((0, 0, 0.015)), 0.108, 0.112, CREAM), f"shin.{side}"))
        # chunky sneaker
        P.append((cube(f"sneaker_{side}", (sx * 0.17, 0.085, 0.105), (0.225, 0.42, 0.185), ORANGE_D, bevel_w=0.075, bevel_seg=3), f"foot.{side}"))
        P.append((cube(f"sole_{side}", (sx * 0.17, 0.09, 0.035), (0.245, 0.45, 0.075), SOLE, bevel_w=0.035, bevel_seg=2), f"foot.{side}"))
        P.append((cube(f"toecap_{side}", (sx * 0.17, 0.26, 0.10), (0.205, 0.14, 0.14), CREAM, bevel_w=0.065, bevel_seg=3), f"foot.{side}"))
        P.append((cube(f"tongue_{side}", (sx * 0.17, 0.035, 0.21), (0.125, 0.14, 0.075), TEAL, bevel_w=0.04, bevel_seg=2), f"foot.{side}"))
        for li, ly in enumerate((0.08, 0.145, 0.21)):
            P.append((cube(f"lace_{side}_{li}", (sx * 0.17, ly, 0.205 + li * 0.012), (0.145, 0.036, 0.032), CREAM, bevel_w=0.015), f"foot.{side}"))

    # ---------------------------------------------------------------- armature
    bones = [
        ("root", (0, 0, 0), (0, 0, 0.2), None),
        ("hips", (0, 0, 0.82), (0, 0, 1.0), "root"),
        ("spine", (0, 0, 1.0), (0, 0, 1.19), "hips"),
        ("chest", (0, 0, 1.19), (0, 0, 1.39), "spine"),
        ("head", (0, 0, 1.4), (0, 0, 1.96), "chest"),
        ("scarf_1", (0, -0.19, 1.37), (0, -0.5, 1.33), "chest"),
        ("scarf_2", (0, -0.5, 1.33), (0, -0.83, 1.24), "scarf_1"),
        ("scarf_3", (0, -0.83, 1.24), (0, -1.16, 1.08), "scarf_2"),
    ]
    for side, sx in (("L", 1), ("R", -1)):
        bones += [
            (f"upper_arm.{side}", (sx * 0.33, 0, 1.27), (sx * 0.56, 0.035, 1.10), "chest"),
            (f"forearm.{side}", (sx * 0.56, 0.035, 1.10), (sx * 0.635, 0.085, 0.90), f"upper_arm.{side}"),
            (f"hand.{side}", (sx * 0.635, 0.085, 0.90), (sx * 0.68, 0.10, 0.77), f"forearm.{side}"),
            (f"thigh.{side}", (sx * 0.155, 0, 0.84), (sx * 0.17, 0.035, 0.47), "hips"),
            (f"shin.{side}", (sx * 0.17, 0.035, 0.47), (sx * 0.17, 0, 0.145), f"thigh.{side}"),
            (f"foot.{side}", (sx * 0.17, 0, 0.145), (sx * 0.17, 0.26, 0.07), f"shin.{side}"),
        ]
    arm = make_armature("RakkanRig", bones)
    mesh = bind_parts(arm, P, "RakkanMesh")
    uv_unwrap(mesh, 60.0, 0.01)
    cleanup_materials([mesh])

    # ---------------------------------------------------------------- animation
    A = []
    # --- Idle (2.5 s loop)
    keys = []
    for f, sgn in ((1, 1), (16, 0), (31, -1), (46, 0), (61, 1)):
        keys += [
            (f, "root", {"loc": (0, 0.012 + 0.022 * sgn, 0)}),
            (f, "chest", {"rot": (-1.5 + 1.5 * sgn, 0, 2.0 * sgn)}),
            (f, "head", {"rot": (1.5 - 1.0 * sgn, 0, -4.5 * sgn)}),
            (f, "upper_arm.L", {"rot": (4 + 4 * sgn, 0, 0)}),
            (f, "upper_arm.R", {"rot": (4 + 4 * sgn, 0, 0)}),
            (f, "forearm.L", {"rot": (14 + 4 * sgn, 0, 0)}),
            (f, "forearm.R", {"rot": (14 + 4 * sgn, 0, 0)}),
            (f, "scarf_1", {"rot": (8 + 4 * sgn, 0, 10 * sgn)}),
            (f, "scarf_2", {"rot": (6, 0, 17 * sgn)}),
            (f, "scarf_3", {"rot": (1.6 * sgn, 0, 25 * sgn)}),
            (f, "hips", {"rot": (0, 2.2 * sgn, 0)}),
        ]
    A.append((add_action(arm, "Idle", keys, 61), 1))

    # --- Run (0.83 s loop, 24 fps: frames 1..21)
    keys = []
    run_frames = [
        # frame, thighL, shinL, thighR, shinR, armL, armR, bob, twist
        (1, 46, -14, -40, -58, -44, 46, 0.035, -5),
        (6, 8, -38, -8, -30, -8, 10, 0.085, 0),
        (11, -40, -58, 46, -14, 46, -44, 0.035, 5),
        (16, -8, -30, 8, -38, 10, -8, 0.085, 0),
        (21, 46, -14, -40, -58, -44, 46, 0.035, -5),
    ]
    for f, tl, sl, tr, sr, al, ar, bob, twist in run_frames:
        keys += [
            (f, "root", {"loc": (0, bob, 0)}),
            (f, "hips", {"rot": (0, 4, twist * 0.6)}),
            (f, "spine", {"rot": (-7, 0, -twist)}),
            (f, "chest", {"rot": (-10, 0, -twist * 0.7)}),
            (f, "head", {"rot": (9, 0, twist * 0.5)}),
            (f, "thigh.L", {"rot": (tl, 0, 0)}),
            (f, "shin.L", {"rot": (sl, 0, 0)}),
            (f, "foot.L", {"rot": (max(-18, -sl * 0.35), 0, 0)}),
            (f, "thigh.R", {"rot": (tr, 0, 0)}),
            (f, "shin.R", {"rot": (sr, 0, 0)}),
            (f, "foot.R", {"rot": (max(-18, -sr * 0.35), 0, 0)}),
            (f, "upper_arm.L", {"rot": (al, 0, 0)}),
            (f, "upper_arm.R", {"rot": (ar, 0, 0)}),
            (f, "forearm.L", {"rot": (58 + al * 0.2, 0, 0)}),
            (f, "forearm.R", {"rot": (58 + ar * 0.2, 0, 0)}),
            (f, "scarf_1", {"rot": (-34 + bob * 180, 0, 8)}),
            (f, "scarf_2", {"rot": (-8, 0, 18 * (1 if twist >= 0 else -1))}),
            (f, "scarf_3", {"rot": (4, 0, 26 * (1 if twist >= 0 else -1))}),
        ]
    A.append((add_action(arm, "Run", keys, 21), 1))

    # --- Jump (launch/tuck, 0.5 s non-loop)
    keys = []
    jf = [
        (1, 34, -58, 26, -48, 66, 10, -75, 30),
        (5, -12, -22, 42, -72, 128, 28, -30, -8),
        (10, 20, -40, 24, -68, 112, 20, -10, 8),
        (13, 30, -52, 14, -38, 82, 16, -22, 4),
    ]
    for f, tl, sl, tr, sr, al, ar, sc1, lean in jf:
        keys += [
            (f, "root", {"loc": (0, 0.04, 0)}),
            (f, "chest", {"rot": (lean, 0, 0)}),
            (f, "head", {"rot": (-lean * 0.5, 0, 0)}),
            (f, "thigh.L", {"rot": (tl, 0, 0)}), (f, "shin.L", {"rot": (sl, 0, 0)}),
            (f, "thigh.R", {"rot": (tr, 0, 0)}), (f, "shin.R", {"rot": (sr, 0, 0)}),
            (f, "upper_arm.L", {"rot": (al, 0, 0)}), (f, "upper_arm.R", {"rot": (ar, 0, 0)}),
            (f, "forearm.L", {"rot": (36, 0, 0)}), (f, "forearm.R", {"rot": (36, 0, 0)}),
            (f, "scarf_1", {"rot": (sc1, 0, 4)}), (f, "scarf_2", {"rot": (-14, 0, 8)}), (f, "scarf_3", {"rot": (-8, 0, 12)}),
        ]
    A.append((add_action(arm, "Jump", keys, 13), 1))

    # --- Fall (loop 0.55 s)
    keys = []
    for f, sgn in ((1, 1), (7, -1), (13, 1)):
        keys += [
            (f, "root", {"loc": (0, 0.03, 0)}),
            (f, "chest", {"rot": (-4, 0, 3 * sgn)}), (f, "head", {"rot": (4, 0, -3 * sgn)}),
            (f, "thigh.L", {"rot": (22 + 6 * sgn, 0, 0)}), (f, "shin.L", {"rot": (-48, 0, 0)}),
            (f, "thigh.R", {"rot": (6 - 6 * sgn, 0, 0)}), (f, "shin.R", {"rot": (-34, 0, 0)}),
            (f, "upper_arm.L", {"rot": (92 + 10 * sgn, 0, -15)}), (f, "upper_arm.R", {"rot": (92 - 10 * sgn, 0, 15)}),
            (f, "forearm.L", {"rot": (28, 0, 0)}), (f, "forearm.R", {"rot": (28, 0, 0)}),
            (f, "scarf_1", {"rot": (-52 + 6 * sgn, 0, 6 * sgn)}), (f, "scarf_2", {"rot": (-16, 0, 12 * sgn)}), (f, "scarf_3", {"rot": (-8, 0, 18 * sgn)}),
        ]
    A.append((add_action(arm, "Fall", keys, 13), 1))

    # --- Spin (0.45 s)
    keys = []
    for f, twist in ((1, -12), (4, 6), (7, 14), (11, -4)):
        keys += [
            (f, "root", {"loc": (0, 0.06, 0)}),
            (f, "hips", {"rot": (0, 0, twist)}),
            (f, "spine", {"rot": (-4, 0, twist * 0.7)}), (f, "chest", {"rot": (-6, 0, twist * 0.5)}),
            (f, "head", {"rot": (2, 0, -twist)}),
            (f, "upper_arm.L", {"rot": (18, 0, -62)}), (f, "upper_arm.R", {"rot": (18, 0, 62)}),
            (f, "forearm.L", {"rot": (12, 0, -18)}), (f, "forearm.R", {"rot": (12, 0, 18)}),
            (f, "thigh.L", {"rot": (16, 0, 0)}), (f, "shin.L", {"rot": (-22, 0, 0)}),
            (f, "thigh.R", {"rot": (-10, 0, 0)}), (f, "shin.R", {"rot": (-30, 0, 0)}),
            (f, "scarf_1", {"rot": (-58, 0, 18 * (1 if twist > 0 else -1))}),
            (f, "scarf_2", {"rot": (-10, 0, 24 * (1 if twist > 0 else -1))}),
            (f, "scarf_3", {"rot": (-6, 0, 30 * (1 if twist > 0 else -1))}),
        ]
    A.append((add_action(arm, "Spin", keys, 11), 1))

    # --- Slam (tucked dive 0.4 s)
    keys = []
    for f, tuck in ((1, 0.55), (4, 1.0), (10, 0.92)):
        keys += [
            (f, "root", {"loc": (0, -0.04 * tuck, 0)}),
            (f, "spine", {"rot": (-22 * tuck, 0, 0)}), (f, "chest", {"rot": (-26 * tuck, 0, 0)}),
            (f, "head", {"rot": (26 * tuck, 0, 0)}),
            (f, "thigh.L", {"rot": (74 * tuck, 0, 0)}), (f, "shin.L", {"rot": (-112 * tuck, 0, 0)}),
            (f, "thigh.R", {"rot": (64 * tuck, 0, 0)}), (f, "shin.R", {"rot": (-104 * tuck, 0, 0)}),
            (f, "upper_arm.L", {"rot": (72 * tuck, 0, -12)}), (f, "upper_arm.R", {"rot": (72 * tuck, 0, 12)}),
            (f, "forearm.L", {"rot": (82 * tuck, 0, 0)}), (f, "forearm.R", {"rot": (82 * tuck, 0, 0)}),
            (f, "scarf_1", {"rot": (-68 * tuck, 0, 6)}), (f, "scarf_2", {"rot": (-24 * tuck, 0, 10)}), (f, "scarf_3", {"rot": (-10 * tuck, 0, 14)}),
        ]
    A.append((add_action(arm, "Slam", keys, 10), 1))

    # --- Hit / recoil (0.375 s)
    keys = []
    for f, k in ((1, 0.35), (4, 1.0), (9, 0.25)):
        keys += [
            (f, "root", {"loc": (0, -0.03 * k, 0.05 * k)}),
            (f, "spine", {"rot": (14 * k, 0, 4 * k)}), (f, "chest", {"rot": (22 * k, 0, -4 * k)}),
            (f, "head", {"rot": (20 * k, 0, 6 * k)}),
            (f, "upper_arm.L", {"rot": (66 * k, 0, -28 * k)}), (f, "upper_arm.R", {"rot": (72 * k, 0, 28 * k)}),
            (f, "forearm.L", {"rot": (44 * k, 0, 0)}), (f, "forearm.R", {"rot": (44 * k, 0, 0)}),
            (f, "thigh.L", {"rot": (24 * k, 0, 0)}), (f, "shin.L", {"rot": (-36 * k, 0, 0)}),
            (f, "thigh.R", {"rot": (-16 * k, 0, 0)}), (f, "shin.R", {"rot": (-26 * k, 0, 0)}),
            (f, "scarf_1", {"rot": (12 * k, 0, 18 * k)}), (f, "scarf_2", {"rot": (10 * k, 0, 26 * k)}), (f, "scarf_3", {"rot": (8 * k, 0, 34 * k)}),
        ]
    A.append((add_action(arm, "Hit", keys, 9), 1))

    # --- Victory (loop 2.5 s, fist pumps)
    keys = []
    for i, (f, side) in enumerate(((1, 1), (16, -1), (31, 1), (46, -1), (61, 1))):
        up, dn = ("L", "R") if side > 0 else ("R", "L")
        keys += [
            (f, "root", {"loc": (0, 0.04 + 0.03 * side, 0)}),
            (f, "hips", {"rot": (0, 5 * side, 0)}),
            (f, "spine", {"rot": (-2, -3 * side, 4 * side)}), (f, "chest", {"rot": (-3, 0, 6 * side)}),
            (f, "head", {"rot": (-3 + 3 * side, 0, -6 * side)}),
            (f, f"upper_arm.{up}", {"rot": (142, 0, -10)}), (f, f"upper_arm.{dn}", {"rot": (34, 0, 12)}),
            (f, f"forearm.{up}", {"rot": (38, 0, 0)}), (f, f"forearm.{dn}", {"rot": (72, 0, 0)}),
            (f, "thigh.L", {"rot": (18 if side > 0 else -4, 0, 6)}), (f, "shin.L", {"rot": (-28 if side > 0 else -8, 0, 0)}),
            (f, "thigh.R", {"rot": (-4 if side > 0 else 18, 0, -6)}), (f, "shin.R", {"rot": (-8 if side > 0 else -28, 0, 0)}),
            (f, "scarf_1", {"rot": (10 + 8 * side, 0, 14 * side)}), (f, "scarf_2", {"rot": (6, 0, 22 * side)}), (f, "scarf_3", {"rot": (2, 0, 30 * side)}),
        ]
    A.append((add_action(arm, "Victory", keys, 61), 1))

    push_nla(arm, A)
    arm.name = "Rakkan"
    export_glb("hero.glb", [arm, mesh], animations=True, mode="NLA_TRACKS")
    log("HERO DONE: verts", len(mesh.data.vertices), "tris~", len(mesh.data.polygons))


if __name__ == "__main__":
    build_hero()
