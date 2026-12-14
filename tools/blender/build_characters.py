"""Builds WAHEJ (three-tier dawn mask), DR. QATRAN (villain) and the three enemy types.
All are rigged, procedurally modelled, UV-unwrapped and exported with NLA animations.
"""
import math
import os
import sys

sys.path.insert(0, os.path.dirname(__file__))
from common import *  # noqa
from common import _mat_cache, _activate
import bpy


def skin_group(arm, parts, name):
    """Join parts into one rigid-skinned mesh bound to `arm` (does not disturb other meshes)."""
    parts = [(o, b) for o, b in parts if o is not None]
    for obj, bone in parts:
        _activate(obj)
        bpy.ops.object.transform_apply(location=True, rotation=True, scale=True)
        vg = obj.vertex_groups.get(bone) or obj.vertex_groups.new(name=bone)
        vg.add(list(range(len(obj.data.vertices))), 1.0, "REPLACE")
    mesh = join_objects([o for o, _ in parts], name)
    _activate(mesh)
    bpy.ops.object.transform_apply(location=True, rotation=True, scale=True)
    uv_unwrap(mesh, 62.0, 0.01)
    cleanup_materials([mesh])
    mod = mesh.modifiers.new("Armature", "ARMATURE")
    mod.object = arm
    mesh.parent = arm
    return mesh


# ============================================================================
# WAHEJ — the Mask of Dawn
# ============================================================================
def build_mask():
    reset(); _mat_cache.clear()
    WOOD = mat("wood", "#8A4B2A", roughness=0.62)
    WOOD_D = mat("wood_dark", "#4E2818", roughness=0.66)
    TEAL = mat("mask_teal", "#15A6A6", roughness=0.5)
    ORANGE = mat("mask_orange", "#F26B1D", roughness=0.5)
    CREAM = mat("mask_cream", "#F7E9C4", roughness=0.55)
    GOLD = mat("mask_gold", "#FFC13B", metallic=0.6, roughness=0.25, emission="#FFB224", emission_strength=0.55)
    DARK = mat("mask_dark", "#150C0A", roughness=0.7)
    GLOW = mat("mask_glow", "#7DF7FF", roughness=0.2, emission="#59F2FF", emission_strength=3.2)
    GLOW_GREEN = mat("mask_glow_green", "#95FF9B", roughness=0.2, emission="#67FF7A", emission_strength=2.2)

    base, crown, feathers = [], [], []
    B = lambda o, b="root": base.append((o, b))

    # main carved oval face
    B(sphere("face", (0, 0, 0), (0.275, 0.12, 0.36), WOOD, segments=28, rings=18))
    B(sphere("forehead_plate", (0, 0.075, 0.20), (0.24, 0.09, 0.15), TEAL, segments=24, rings=12))
    B(cube("brow_bar", (0, 0.115, 0.155), (0.43, 0.075, 0.07), WOOD_D, bevel_w=0.035, bevel_seg=2))
    B(cube("cheek_l", (0.185, 0.08, -0.05), (0.09, 0.075, 0.25), ORANGE, rot=(0, math.radians(-10), 0), bevel_w=0.035, bevel_seg=2))
    B(cube("cheek_r", (-0.185, 0.08, -0.05), (0.09, 0.075, 0.25), ORANGE, rot=(0, math.radians(10), 0), bevel_w=0.035, bevel_seg=2))
    # eye sockets + glowing eyes
    for sx in (-1, 1):
        B(sphere(f"socket_{sx}", (sx * 0.112, 0.10, 0.065), (0.098, 0.055, 0.075), DARK, segments=20, rings=12))
        B(sphere(f"eye_{sx}", (sx * 0.10, 0.145, 0.07), (0.055, 0.03, 0.042), GLOW, segments=18, rings=10))
        B(sphere(f"pupil_{sx}", (sx * 0.095, 0.172, 0.07), (0.015, 0.012, 0.032), DARK, segments=12, rings=8))
        B(cube(f"brow_{sx}", (sx * 0.115, 0.142, 0.142), (0.165, 0.055, 0.045), WOOD_D, rot=(0, sx * math.radians(-17), 0), bevel_w=0.02, bevel_seg=2))
    # long carved nose
    B(limb("nose_bridge", (0, 0.105, 0.075), (0, 0.235, -0.105), 0.06, 0.085, WOOD_D, verts=12))
    B(sphere("nose_tip", (0, 0.24, -0.115), (0.095, 0.06, 0.055), WOOD, segments=16, rings=10))
    # mouth + blocky teeth
    B(cube("mouth_back", (0, 0.10, -0.185), (0.30, 0.06, 0.12), DARK, bevel_w=0.035, bevel_seg=2))
    for i in range(5):
        tx = -0.112 + i * 0.056
        B(cube(f"tooth_{i}", (tx, 0.137, -0.186), (0.042, 0.035, 0.092), CREAM, bevel_w=0.012, bevel_seg=2))
    B(cube("chin_bar", (0, 0.085, -0.285), (0.29, 0.075, 0.065), TEAL, bevel_w=0.03, bevel_seg=2))
    # forehead sun gem + ear knobs
    B(cylinder("sun_gem", (0, 0.155, 0.225), 0.055, 0.035, GOLD, rot=(math.radians(-90), 0, 0), verts=20, bevel_w=0.012))
    B(torus("sun_ring", (0, 0.165, 0.225), 0.066, 0.016, GLOW, rot=(math.radians(90), 0, 0), major_seg=20, minor_seg=7))
    for sx in (-1, 1):
        B(cylinder(f"ear_knob_{sx}", (sx * 0.285, 0.0, 0.03), 0.075, 0.07, WOOD_D, rot=(0, math.radians(90), 0), verts=16, bevel_w=0.02))
        B(cylinder(f"ear_gem_{sx}", (sx * 0.325, 0.0, 0.03), 0.042, 0.03, GOLD, rot=(0, math.radians(90), 0), verts=16, bevel_w=0.01))
    # hanging beads below the chin
    for i, (bx, col) in enumerate(((-0.10, ORANGE), (0.0, GOLD), (0.10, TEAL))):
        B(limb(f"bead_string_{i}", (bx, 0.02, -0.34), (bx * 1.1, 0.02, -0.47 - 0.02 * abs(i - 1)), 0.014, 0.014, WOOD_D, verts=8))
        B(sphere(f"bead_{i}", (bx * 1.1, 0.02, -0.50 - 0.03 * (i == 1)), (0.05, 0.05, 0.065), col, segments=14, rings=10))

    # tier-2 crown (hidden unless tier >= 2)
    crown.append((cone("crown_ray_c", (0, -0.02, 0.52), 0.10, 0.02, 0.30, GOLD, rot=(0, 0, 0), verts=12, bevel_w=0.02), "crown"))
    for sx in (-1, 1):
        crown.append((cone(f"crown_ray_a_{sx}", (sx * 0.15, -0.02, 0.47), 0.075, 0.015, 0.25, TEAL, rot=(0, sx * math.radians(32), 0), verts=12, bevel_w=0.015), "crown"))
        crown.append((cone(f"crown_ray_b_{sx}", (sx * 0.25, -0.02, 0.39), 0.06, 0.015, 0.22, ORANGE, rot=(0, sx * math.radians(58), 0), verts=12, bevel_w=0.015), "crown"))
    crown.append((sphere("crown_gem", (0, 0.045, 0.36), (0.075, 0.045, 0.055), GOLD, segments=18, rings=10), "crown"))
    crown.append((torus("crown_band", (0, -0.01, 0.345), 0.21, 0.035, GOLD, scale=(1.0, 0.65, 1.0), rot=(math.radians(8), 0, 0), major_seg=24, minor_seg=8), "crown"))

    # tier-2 feathers (three per side, skinned to feather.L / feather.R)
    fdata = [
        ("top", 0.20, 0.34, -34, TEAL, 0.40),
        ("mid", 0.08, 0.30, -10, ORANGE, 0.46),
        ("low", -0.05, 0.27, 14, CREAM, 0.38),
    ]
    for sx, bn in ((1, "feather.L"), (-1, "feather.R")):
        for nm, z0, x0, tilt, col, ln in fdata:
            ang = tilt if sx > 0 else -tilt
            cx = sx * (x0 + ln * 0.5)
            cz = z0 + math.sin(math.radians(abs(ang))) * ln * 0.5 * (1 if sx > 0 else 1)
            feathers.append((sphere(f"feather_{nm}_{sx}", (cx, -0.02, cz), (ln * 0.52, 0.032, 0.085), col, rot=(0, sx * math.radians(ang), 0), segments=18, rings=10), bn))
            feathers.append((limb(f"quill_{nm}_{sx}", (sx * (x0 + 0.02), -0.045, z0), (sx * (x0 + ln * 0.88), -0.045, z0 - math.sin(math.radians(ang)) * ln * 0.8), 0.028, 0.012, GOLD, verts=8), bn))
        feathers.append((sphere(f"feather_clasp_{sx}", (sx * 0.33, 0.0, 0.06), (0.075, 0.075, 0.09), GOLD, segments=16, rings=10), bn))

    bones = [
        ("root", (0, 0, 0), (0, 0, 0.22), None),
        ("crown", (0, 0, 0.35), (0, 0, 0.66), "root"),
        ("feather.L", (0.30, 0, 0.07), (0.95, 0, 0.25), "root"),
        ("feather.R", (-0.30, 0, 0.07), (-0.95, 0, 0.25), "root"),
    ]
    arm = make_armature("Wahij", bones)
    m_base = skin_group(arm, base, "MaskBase")
    m_crown = skin_group(arm, crown, "MaskCrown")
    m_feathers = skin_group(arm, feathers, "MaskFeathers")
    arm.name = "Wahij"

    A = []
    keys = []
    for f, sgn in ((1, 1), (16, 0), (31, -1), (46, 0), (61, 1)):
        keys += [
            (f, "root", {"loc": (0, 0.035 * sgn, 0), "rot": (4 * sgn, 0, 4 * sgn)}),
            (f, "feather.L", {"rot": (0, 0, -9 * sgn)}),
            (f, "feather.R", {"rot": (0, 0, 9 * sgn)}),
            (f, "crown", {"loc": (0, 0.015 * sgn, 0), "rot": (0, 6 * sgn, 0)}),
        ]
    A.append((add_action(arm, "Idle", keys, 61), 1))
    keys = []
    for f, sgn in ((1, 0), (7, 1), (14, 0), (21, 1)):
        keys += [
            (f, "root", {"loc": (0, 0.05 + 0.03 * sgn, 0), "rot": (-3, 0, 0)}),
            (f, "feather.L", {"rot": (0, 18 * sgn, -28 * sgn)}),
            (f, "feather.R", {"rot": (0, -18 * sgn, 28 * sgn)}),
            (f, "crown", {"loc": (0, 0.04 * sgn, 0), "rot": (0, 12 * sgn, 0)}),
        ]
    A.append((add_action(arm, "Surge", keys, 21), 1))
    keys = []
    for f, sgn in ((1, 1), (21, -1), (41, 1)):
        keys += [
            (f, "root", {"loc": (0, -0.02, 0), "rot": (10, 0, 5 * sgn)}),
            (f, "feather.L", {"rot": (0, 0, 16)}), (f, "feather.R", {"rot": (0, 0, -16)}),
            (f, "crown", {"loc": (0, -0.02, 0), "rot": (0, 4 * sgn, 0)}),
        ]
    A.append((add_action(arm, "Droop", keys, 41), 1))
    push_nla(arm, A)
    export_glb("mask.glb", [arm, m_base, m_crown, m_feathers], animations=True, mode="NLA_TRACKS")
    log("MASK DONE, verts", len(m_base.data.vertices), len(m_crown.data.vertices), len(m_feathers.data.vertices))


# ============================================================================
# DR. QATRAN — mad clockmaker-alchemist
# ============================================================================
def build_villain():
    reset(); _mat_cache.clear()
    COAT = mat("coat", "#4B2A73", roughness=0.62)
    COAT_D = mat("coat_dark", "#2E1B49", roughness=0.68)
    TRIM = mat("trim", "#DBA541", metallic=0.55, roughness=0.32)
    PANTS = mat("pants", "#262238", roughness=0.7)
    BOOT = mat("boot", "#3A2419", roughness=0.55)
    SKIN = mat("vskin", "#A8B890", roughness=0.6)
    SKIN_D = mat("vskin_dark", "#80936C", roughness=0.64)
    HAIR = mat("vhair", "#F1EFE4", roughness=0.5)
    LENS = mat("vlens", "#7CFF5A", roughness=0.15, emission="#52FF3A", emission_strength=3.4)
    IRON = mat("v_iron", "#3B404C", metallic=0.65, roughness=0.35)
    IRON_L = mat("v_iron_light", "#6B7484", metallic=0.6, roughness=0.32)
    DARK = mat("v_dark", "#110C10", roughness=0.6)
    GLOW = mat("v_glow", "#8CFF6A", emission="#6CFF45", emission_strength=3.0, roughness=0.2)
    CREAM = mat("v_cream", "#E8DFC8", roughness=0.65)

    P = []
    add = lambda o, b: P.append((o, b))

    # boots & legs
    for side, sx in (("L", 1), ("R", -1)):
        add(cube(f"boot_{side}", (sx * 0.165, 0.075, 0.12), (0.24, 0.46, 0.24), BOOT, bevel_w=0.075, bevel_seg=3), f"foot.{side}")
        add(cube(f"boot_cuff_{side}", (sx * 0.165, 0.0, 0.27), (0.26, 0.30, 0.11), COAT_D, bevel_w=0.04), f"foot.{side}")
        add(cube(f"boot_buckle_{side}", (sx * 0.165, 0.31, 0.14), (0.13, 0.04, 0.09), TRIM, bevel_w=0.025), f"foot.{side}")
        add(limb(f"shin_{side}", (sx * 0.18, 0.03, 0.55), (sx * 0.165, 0.0, 0.24), 0.085, 0.075, PANTS), f"shin.{side}")
        add(sphere(f"knee_{side}", (sx * 0.18, 0.04, 0.56), (0.10, 0.10, 0.10), PANTS, segments=14, rings=8), f"shin.{side}")
        add(limb(f"thigh_{side}", (sx * 0.16, 0.0, 0.96), (sx * 0.18, 0.035, 0.56), 0.105, 0.085, PANTS), f"thigh.{side}")
    # long coat skirt panels
    add(cube("coat_back", (0, -0.19, 0.70), (0.54, 0.12, 0.72), COAT, rot=(math.radians(-8), 0, 0), bevel_w=0.09, bevel_seg=2), "hips")
    add(cube("coat_l", (0.27, -0.02, 0.69), (0.16, 0.40, 0.68), COAT, rot=(0, math.radians(8), 0), bevel_w=0.07, bevel_seg=2), "hips")
    add(cube("coat_r", (-0.27, -0.02, 0.69), (0.16, 0.40, 0.68), COAT, rot=(0, math.radians(-8), 0), bevel_w=0.07, bevel_seg=2), "hips")
    add(cube("coat_trim_back", (0, -0.235, 0.36), (0.52, 0.06, 0.075), TRIM, bevel_w=0.025), "hips")
    add(cube("coat_trim_l", (0.315, -0.02, 0.37), (0.06, 0.41, 0.075), TRIM, rot=(0, math.radians(8), 0), bevel_w=0.025), "hips")
    add(cube("coat_trim_r", (-0.315, -0.02, 0.37), (0.06, 0.41, 0.075), TRIM, rot=(0, math.radians(-8), 0), bevel_w=0.025), "hips")
    add(cylinder("coat_belt", (0, 0, 0.99), 0.275, 0.10, COAT_D, scale=(1, 0.72, 1), verts=24, bevel_w=0.025), "hips")
    add(cube("belt_buckle", (0, 0.21, 0.99), (0.14, 0.05, 0.12), TRIM, bevel_w=0.03), "hips")

    # torso & lapels
    add(cube("torso", (0, 0, 1.27), (0.52, 0.38, 0.64), COAT, bevel_w=0.15, bevel_seg=3), "chest")
    add(cube("shirt_front", (0, 0.172, 1.32), (0.23, 0.08, 0.40), CREAM, bevel_w=0.04, bevel_seg=2), "chest")
    add(cube("lapel_l", (0.125, 0.205, 1.5), (0.15, 0.065, 0.26), COAT_D, rot=(0, 0, math.radians(-24)), bevel_w=0.03), "chest")
    add(cube("lapel_r", (-0.125, 0.205, 1.5), (0.15, 0.065, 0.26), COAT_D, rot=(0, 0, math.radians(24)), bevel_w=0.03), "chest")
    for i, bz in enumerate((1.42, 1.30, 1.18)):
        add(sphere(f"button_{i}", (0.0, 0.222, bz), (0.04, 0.03, 0.04), TRIM, segments=14, rings=8), "chest")
    # pocket watch chain
    add(torus("watch_chain", (0.08, 0.215, 1.19), 0.09, 0.018, TRIM, rot=(math.radians(90), 0, 0), major_seg=18, minor_seg=6), "chest")
    # epaulettes
    for sx in (-1, 1):
        add(cube(f"epaulette_{sx}", (sx * 0.33, 0.0, 1.585), (0.24, 0.28, 0.085), TRIM, rot=(0, sx * math.radians(-12), 0), bevel_w=0.035, bevel_seg=2), "chest")
        for k in range(4):
            add(cone(f"ep_fringe_{sx}_{k}", (sx * (0.27 + k * 0.035), 0.09, 1.55), 0.018, 0.008, 0.1, TRIM, verts=8), "chest")

    # neck & head
    add(cylinder("neck", (0, 0, 1.6), 0.10, 0.22, SKIN_D, verts=16, bevel_w=0.03), "head")
    add(sphere("head", (0, 0.03, 1.86), (0.265, 0.255, 0.295), SKIN, segments=26, rings=16), "head")
    add(sphere("chin", (0, 0.1, 1.725), (0.16, 0.17, 0.155), SKIN, segments=20, rings=12), "head")
    # huge pointed nose
    add(limb("nose_bridge", (0, 0.25, 1.86), (0, 0.46, 1.80), 0.085, 0.042, SKIN, verts=14), "head")
    add(sphere("nose_tip", (0, 0.47, 1.795), (0.075, 0.085, 0.075), SKIN_D, segments=18, rings=10), "head")
    # goggles
    for sx in (-1, 1):
        add(cylinder(f"goggle_ring_{sx}", (sx * 0.105, 0.255, 1.9), 0.095, 0.08, TRIM, rot=(math.radians(90), 0, 0), verts=20, bevel_w=0.025), "head")
        add(cylinder(f"goggle_dark_{sx}", (sx * 0.105, 0.292, 1.9), 0.075, 0.03, DARK, rot=(math.radians(90), 0, 0), verts=20, bevel_w=0.01), "head")
        add(sphere(f"lens_{sx}", (sx * 0.105, 0.31, 1.9), (0.062, 0.035, 0.062), LENS, segments=18, rings=10), "head")
        add(cube(f"vbrow_{sx}", (sx * 0.11, 0.245, 2.0), (0.185, 0.07, 0.06), HAIR, rot=(0, sx * math.radians(-18), 0), bevel_w=0.025, bevel_seg=2), "head")
    add(torus("goggle_strap", (0, 0.015, 1.9), 0.268, 0.035, COAT_D, scale=(1.0, 0.97, 1.0), major_seg=28, minor_seg=8), "head")
    add(cube("goggle_bridge", (0, 0.30, 1.9), (0.065, 0.05, 0.045), TRIM, bevel_w=0.015), "head")
    # handlebar moustache
    for sx in (-1, 1):
        add(limb(f"moustache_{sx}", (0.02 * sx, 0.27, 1.70), (sx * 0.30, 0.28, 1.745), 0.042, 0.014, HAIR, verts=12), "head")
        add(limb(f"moustache_tip_{sx}", (sx * 0.30, 0.28, 1.745), (sx * 0.365, 0.255, 1.86), 0.028, 0.01, HAIR, verts=10), "head")
    add(sphere("mouth_dark", (0, 0.235, 1.66), (0.105, 0.05, 0.055), DARK, segments=16, rings=8), "head")
    add(cube("tooth", (0.035, 0.272, 1.675), (0.045, 0.025, 0.065), CREAM, bevel_w=0.01), "head")
    # wild hair
    add(sphere("hair_cap", (0, -0.06, 2.11), (0.30, 0.29, 0.19), HAIR, segments=22, rings=12), "head")
    for sx in (-1, 1):
        add(sphere(f"hair_side_{sx}", (sx * 0.275, -0.02, 1.98), (0.11, 0.13, 0.17), HAIR, segments=18, rings=10), "head")
        add(cone(f"hair_side_spike_{sx}", (sx * 0.36, -0.02, 2.02), 0.075, 0.012, 0.26, HAIR, rot=(0, sx * math.radians(52), 0), verts=12, bevel_w=0.015), "head")
    hair_spikes = [
        ((0.0, -0.08, 2.36), 0.115, 0.42, (math.radians(12), 0, 0)),
        ((0.17, -0.03, 2.30), 0.10, 0.34, (math.radians(8), math.radians(28), 0)),
        ((-0.17, -0.03, 2.30), 0.10, 0.34, (math.radians(8), math.radians(-28), 0)),
        ((0.08, 0.11, 2.26), 0.085, 0.28, (math.radians(-24), math.radians(14), 0)),
        ((-0.09, 0.10, 2.25), 0.085, 0.27, (math.radians(-28), math.radians(-14), 0)),
        ((0.0, -0.24, 2.15), 0.11, 0.36, (math.radians(62), 0, 0)),
    ]
    for i, (loc, r1, depth, rot) in enumerate(hair_spikes):
        add(cone(f"hair_spike_{i}", loc, r1, 0.015, depth, HAIR, rot=rot, verts=14, bevel_w=0.02), "head")

    # left arm (normal)
    shL, elL, wrL, hdL = Vector((-0.34, 0, 1.52)), Vector((-0.6, 0.05, 1.26)), Vector((-0.65, 0.18, 1.0)), Vector((-0.66, 0.23, 0.9))
    add(sphere("shoulder_L", shL, (0.15, 0.15, 0.16), COAT, segments=18, rings=10), "upper_arm.L")
    add(limb("upper_arm_L", shL, elL, 0.115, 0.095, COAT), "upper_arm.L")
    add(sphere("elbow_L", elL, (0.10, 0.10, 0.10), COAT, segments=14, rings=8), "forearm.L")
    add(limb("forearm_L", elL, wrL, 0.09, 0.075, COAT_D), "forearm.L")
    add(cylinder("cuff_L", elL.lerp(wrL, 0.82), 0.095, 0.10, TRIM, rot=(math.radians(65), 0, 0), verts=16, bevel_w=0.02), "forearm.L")
    add(sphere("hand_L", hdL, (0.095, 0.10, 0.115), SKIN, segments=18, rings=10), "hand.L")
    for k in range(3):
        add(sphere(f"finger_L_{k}", (hdL.x - 0.05 + k * 0.05, hdL.y + 0.075, hdL.z - 0.085), (0.032, 0.075, 0.04), SKIN, segments=12, rings=8), "hand.L")

    # right arm — THE GLOOM GAUNTLET
    shR, elR, wrR = Vector((0.34, 0, 1.52)), Vector((0.64, 0.04, 1.29)), Vector((0.76, 0.2, 1.03))
    add(sphere("shoulder_R", shR, (0.16, 0.16, 0.17), COAT, segments=18, rings=10), "upper_arm.R")
    add(limb("upper_arm_R", shR, elR, 0.12, 0.105, COAT), "upper_arm.R")
    add(sphere("elbow_R", elR, (0.13, 0.13, 0.13), IRON, segments=16, rings=10), "forearm.R")
    add(limb("gauntlet_base", elR, wrR, 0.125, 0.20, IRON, verts=16), "forearm.R")
    add(torus("gauntlet_ring1", elR.lerp(wrR, 0.3), 0.145, 0.04, TRIM, rot=(math.radians(72), 0, 0), major_seg=20, minor_seg=8), "forearm.R")
    add(torus("gauntlet_ring2", elR.lerp(wrR, 0.85), 0.205, 0.05, TRIM, rot=(math.radians(72), 0, 0), major_seg=22, minor_seg=8), "forearm.R")
    add(cube("gauntlet_plate", (0.72, 0.155, 1.16), (0.26, 0.10, 0.22), IRON_L, rot=(0, 0, math.radians(-18)), bevel_w=0.05, bevel_seg=2), "forearm.R")
    add(sphere("gauntlet_fist", (0.79, 0.25, 0.93), (0.215, 0.21, 0.22), IRON, segments=22, rings=14), "hand.R")
    for k in range(3):
        add(sphere(f"gauntlet_knuckle_{k}", (0.72 + k * 0.075, 0.40, 0.99), (0.07, 0.08, 0.075), TRIM, segments=14, rings=8), "hand.R")
        add(cone(f"gauntlet_claw_{k}", (0.70 + k * 0.09, 0.44, 0.84), 0.045, 0.012, 0.18, IRON_L, rot=(math.radians(155), 0, math.radians(-20 + k * 18)), verts=10), "hand.R")
    add(sphere("gauntlet_core", (0.86, 0.36, 0.87), (0.085, 0.075, 0.085), GLOW, segments=18, rings=10), "hand.R")
    add(torus("gauntlet_core_ring", (0.86, 0.36, 0.87), 0.10, 0.028, DARK, rot=(math.radians(90), 0, 0), major_seg=20, minor_seg=7), "hand.R")
    for k in range(2):
        add(cylinder(f"gauntlet_pipe_{k}", (0.64 - k * 0.05, -0.06, 1.25 - k * 0.06), 0.035, 0.36, IRON_L, rot=(math.radians(18), math.radians(22), 0), verts=12, bevel_w=0.01), "upper_arm.R")

    bones = [
        ("root", (0, 0, 0), (0, 0, 0.2), None),
        ("hips", (0, 0, 0.96), (0, 0, 1.1), "root"),
        ("spine", (0, 0, 1.1), (0, 0, 1.28), "hips"),
        ("chest", (0, 0, 1.28), (0, 0, 1.58), "spine"),
        ("head", (0, 0, 1.63), (0, 0, 2.2), "chest"),
    ]
    for side, sx in (("L", -1), ("R", 1)):
        bones += [
            (f"upper_arm.{side}", (sx * 0.34, 0, 1.52), (sx * 0.6 if side == "L" else 0.64, 0.04, 1.27), "chest"),
            (f"forearm.{side}", (sx * 0.6 if side == "L" else 0.64, 0.04, 1.27), (sx * 0.68, 0.16, 1.02), f"upper_arm.{side}"),
            (f"hand.{side}", (sx * 0.68, 0.16, 1.02), (sx * 0.75, 0.23, 0.9), f"forearm.{side}"),
            (f"thigh.{side}", (sx * 0.16, 0, 0.96), (sx * 0.18, 0.035, 0.56), "hips"),
            (f"shin.{side}", (sx * 0.18, 0.035, 0.56), (sx * 0.165, 0, 0.24), f"thigh.{side}"),
            (f"foot.{side}", (sx * 0.165, 0, 0.24), (sx * 0.165, 0.28, 0.08), f"shin.{side}"),
        ]
    arm = make_armature("QatranRig", bones)
    mesh = bind_parts(arm, P, "QatranMesh")
    uv_unwrap(mesh, 60.0, 0.01)
    cleanup_materials([mesh])
    arm.name = "Qatran"

    A = []
    # Idle — smug breathing
    keys = []
    for f, s in ((1, 1), (16, 0), (31, -1), (46, 0), (61, 1)):
        keys += [
            (f, "root", {"loc": (0, 0.02 + 0.02 * s, 0)}),
            (f, "chest", {"rot": (-2 + 2 * s, 0, 2 * s)}),
            (f, "head", {"rot": (2 * s, 5 * s, -3 * s)}),
            (f, "upper_arm.L", {"rot": (8 + 5 * s, 0, 0)}), (f, "forearm.L", {"rot": (38 + 6 * s, 0, 0)}),
            (f, "upper_arm.R", {"rot": (10 + 6 * s, 0, 0)}), (f, "forearm.R", {"rot": (46 + 8 * s, 0, 0)}),
        ]
    A.append((add_action(arm, "Idle", keys, 61), 1))

    # Laugh — theatrical cackle (loop 2 s)
    keys = []
    for f, s in ((1, 1), (7, -1), (13, 1), (19, -1), (25, 1), (31, -1), (37, 1), (43, -1), (49, 1)):
        keys += [
            (f, "root", {"loc": (0, 0.035 + 0.045 * s, 0)}),
            (f, "spine", {"rot": (6, 0, 3 * s)}),
            (f, "chest", {"rot": (11, 0, 5 * s)}),
            (f, "head", {"rot": (24 + 5 * s, 0, 7 * s)}),
            (f, "upper_arm.L", {"rot": (48 + 14 * s, 0, 10)}), (f, "forearm.L", {"rot": (86 + 18 * s, 0, 0)}),
            (f, "upper_arm.R", {"rot": (40 + 12 * s, 0, -8)}), (f, "forearm.R", {"rot": (58 + 14 * s, 0, 0)}),
            (f, "hand.R", {"rot": (0, 0, 14 * s)}),
        ]
    A.append((add_action(arm, "Laugh", keys, 49), 1))

    # Taunt — points with the gauntlet
    keys = []
    for f, s in ((1, 0), (9, 1), (21, 1), (33, 0.6), (45, 1), (61, 0)):
        keys += [
            (f, "root", {"loc": (0, 0.02, 0)}),
            (f, "spine", {"rot": (-8 * s, 0, -4 * s)}), (f, "chest", {"rot": (-8 * s, 0, -8 * s)}),
            (f, "head", {"rot": (8 * s, -6 * s, 5 * s)}),
            (f, "upper_arm.R", {"rot": (82 * s, 0, -14 * s)}), (f, "forearm.R", {"rot": (14 + 8 * s, 0, 0)}),
            (f, "upper_arm.L", {"rot": (30 * s, 0, 8 * s)}), (f, "forearm.L", {"rot": (60, 0, 0)}),
        ]
    A.append((add_action(arm, "Taunt", keys, 61), 1))

    # Defeat — recoil & slump
    keys = []
    for f, k in ((1, 0.2), (7, 1.0), (17, 0.85), (28, 0.35), (37, 0.4)):
        keys += [
            (f, "root", {"loc": (0, 0.02 - 0.10 * k, 0.10 * k), "rot": (12 * k, 0, 0)}),
            (f, "chest", {"rot": (-20 * k, 0, 6 * k)}), (f, "head", {"rot": (-18 * k, 0, -8 * k)}),
            (f, "upper_arm.L", {"rot": (108 * k, 0, 24 * k)}), (f, "forearm.L", {"rot": (42 * k, 0, 0)}),
            (f, "upper_arm.R", {"rot": (118 * k, 0, -24 * k)}), (f, "forearm.R", {"rot": (32 * k, 0, 0)}),
            (f, "thigh.L", {"rot": (28 * k, 0, 0)}), (f, "shin.L", {"rot": (-46 * k, 0, 0)}),
            (f, "thigh.R", {"rot": (18 * k, 0, 0)}), (f, "shin.R", {"rot": (-34 * k, 0, 0)}),
        ]
    A.append((add_action(arm, "Defeat", keys, 37), 1))
    push_nla(arm, A)
    export_glb("villain.glb", [arm, mesh], animations=True, mode="NLA_TRACKS")
    log("VILLAIN DONE: verts", len(mesh.data.vertices))


# ============================================================================
# SCUTTLEBOT — patrolling clockwork crab
# ============================================================================
def build_scuttlebot():
    reset(); _mat_cache.clear()
    SHELL = mat("sb_shell", "#1E6470", roughness=0.45)
    BRONZE = mat("sb_bronze", "#C98B3C", metallic=0.6, roughness=0.32)
    IRON = mat("sb_iron", "#343A46", metallic=0.55, roughness=0.4)
    DARK = mat("sb_dark", "#14161C", roughness=0.5)
    EYE = mat("sb_eye", "#FFF4D8", roughness=0.25)
    GLOW = mat("sb_glow", "#FF5A2A", emission="#FF3D1A", emission_strength=3.0, roughness=0.2)
    GOLD = mat("sb_gold", "#FFCB4D", metallic=0.65, roughness=0.28)

    P = []
    add = lambda o, b: P.append((o, b))
    add(sphere("belly", (0, 0, 0.43), (0.33, 0.28, 0.17), IRON, segments=22, rings=12), "root")
    add(sphere("shell", (0, 0, 0.54), (0.36, 0.31, 0.22), SHELL, segments=26, rings=16), "root")
    add(sphere("shell_plate", (0, -0.01, 0.63), (0.29, 0.25, 0.13), BRONZE, segments=22, rings=12), "root")
    add(torus("shell_rim", (0, 0, 0.47), 0.345, 0.045, BRONZE, scale=(1.0, 0.86, 1.0), major_seg=28, minor_seg=8), "root")
    for i in range(6):
        a = i * math.pi / 3 + 0.3
        add(sphere(f"rivet_{i}", (0.30 * math.cos(a), 0.26 * math.sin(a), 0.62), (0.034, 0.034, 0.025), GOLD, segments=10, rings=6), "root")
    # eye stalks
    for sx in (-1, 1):
        add(limb(f"eye_stalk_{sx}", (sx * 0.13, 0.22, 0.58), (sx * 0.16, 0.34, 0.80), 0.032, 0.028, IRON, verts=10), "root")
        add(sphere(f"eye_white_{sx}", (sx * 0.165, 0.36, 0.83), (0.085, 0.085, 0.09), EYE, segments=18, rings=10), "root")
        add(sphere(f"eye_glow_{sx}", (sx * 0.175, 0.43, 0.835), (0.042, 0.03, 0.045), GLOW, segments=14, rings=8), "root")
        add(sphere(f"eye_pupil_{sx}", (sx * 0.178, 0.452, 0.835), (0.018, 0.018, 0.028), DARK, segments=10, rings=6), "root")
        add(cube(f"eye_lid_{sx}", (sx * 0.165, 0.39, 0.915), (0.16, 0.11, 0.045), SHELL, rot=(math.radians(18), 0, sx * math.radians(-10)), bevel_w=0.02), "root")
        add(sphere(f"body_light_{sx}", (sx * 0.21, 0.24, 0.5), (0.04, 0.03, 0.04), GLOW, segments=10, rings=6), "root")
    # mouth grille
    add(cube("grille", (0, 0.27, 0.43), (0.2, 0.06, 0.09), DARK, bevel_w=0.025), "root")
    for k in range(4):
        add(cube(f"grille_tooth_{k}", (-0.072 + k * 0.048, 0.305, 0.43), (0.022, 0.025, 0.07), BRONZE, bevel_w=0.008), "root")

    # claws
    for side, sx in (("L", 1), ("R", -1)):
        add(limb(f"claw_arm_{side}", (sx * 0.24, 0.24, 0.45), (sx * 0.40, 0.40, 0.37), 0.07, 0.065, IRON, verts=12), f"claw.{side}")
        add(sphere(f"claw_hand_{side}", (sx * 0.43, 0.45, 0.38), (0.125, 0.15, 0.09), BRONZE, segments=18, rings=10), f"claw.{side}")
        add(cube(f"claw_top_{side}", (sx * 0.43, 0.58, 0.42), (0.11, 0.22, 0.075), BRONZE, rot=(math.radians(-14), 0, 0), bevel_w=0.035, bevel_seg=2), f"claw.{side}")
        add(cube(f"claw_bot_{side}", (sx * 0.43, 0.57, 0.33), (0.095, 0.19, 0.06), IRON, rot=(math.radians(16), 0, 0), bevel_w=0.03, bevel_seg=2), f"claw.{side}")
    # legs: 3 per side
    for side, sx in (("L", 1), ("R", -1)):
        for li, ly in enumerate((-0.18, 0.0, 0.18)):
            bn = f"leg.{side}{li}"
            hip = Vector((sx * 0.27, ly, 0.40))
            knee = Vector((sx * 0.46, ly + 0.02, 0.50))
            foot = Vector((sx * 0.56, ly, 0.07))
            add(limb(f"leg_up_{side}{li}", hip, knee, 0.052, 0.042, IRON, verts=10), bn)
            add(sphere(f"leg_joint_{side}{li}", knee, (0.06, 0.06, 0.06), BRONZE, segments=10, rings=6), bn)
            add(limb(f"leg_low_{side}{li}", knee, foot, 0.042, 0.028, IRON, verts=10), bn)
            add(cone(f"leg_foot_{side}{li}", (sx * 0.60, ly, 0.055), 0.055, 0.012, 0.2, BRONZE, rot=(0, sx * math.radians(78), 0), verts=8), bn)
    # wind-up key on the back
    add(limb("key_stem", (0, -0.27, 0.60), (0, -0.43, 0.72), 0.035, 0.035, IRON, verts=10), "key")
    add(torus("key_loop1", (-0.09, -0.45, 0.74), 0.085, 0.032, GOLD, rot=(math.radians(90), 0, 0), major_seg=18, minor_seg=7), "key")
    add(torus("key_loop2", (0.09, -0.45, 0.74), 0.085, 0.032, GOLD, rot=(math.radians(90), 0, 0), major_seg=18, minor_seg=7), "key")

    bones = [("root", (0, 0, 0.3), (0, 0, 0.6), None), ("key", (0, -0.25, 0.6), (0, -0.45, 0.72), "root")]
    for side, sx in (("L", 1), ("R", -1)):
        bones.append((f"claw.{side}", (sx * 0.24, 0.24, 0.45), (sx * 0.43, 0.50, 0.38), "root"))
        for li, ly in enumerate((-0.18, 0.0, 0.18)):
            bones.append((f"leg.{side}{li}", (sx * 0.27, ly, 0.40), (sx * 0.52, ly, 0.25), "root"))
    arm = make_armature("ScuttlebotRig", bones)
    mesh = bind_parts(arm, P, "ScuttlebotMesh")
    uv_unwrap(mesh, 60.0, 0.01); cleanup_materials([mesh]); arm.name = "Scuttlebot"

    A = []
    keys = []
    for f, s in ((1, 1), (16, 0), (31, -1), (46, 0), (61, 1)):
        keys += [
            (f, "root", {"loc": (0, 0.02 + 0.025 * s, 0)}),
            (f, "claw.L", {"rot": (8 * s, 0, 0)}), (f, "claw.R", {"rot": (-8 * s, 0, 0)}),
            (f, "key", {"rot": (0, 45 * s, 0)}),
        ]
        for side, sx in (("L", 1), ("R", -1)):
            for li in range(3):
                keys.append((f, f"leg.{side}{li}", {"rot": (2.5 * s * sx, 0, 0)}))
    A.append((add_action(arm, "Idle", keys, 61), 1))
    keys = []
    for f in (1, 7, 13, 19, 25):
        ph = 1 if f in (1, 13, 25) else -1
        keys += [
            (f, "root", {"loc": (0, 0.035 + 0.025 * (1 if f in (7, 19) else -1), 0), "rot": (0, 3 * ph, 0)}),
            (f, "claw.L", {"rot": (14 * ph, 0, 0)}), (f, "claw.R", {"rot": (-14 * ph, 0, 0)}),
            (f, "key", {"rot": (0, 90 * (f // 6), 0)}),
        ]
        for side, sx in (("L", 1), ("R", -1)):
            for li in range(3):
                # tripod gait: L0,R1,L2 together vs R0,L1,R2
                grp = 1 if ((side == "L" and li in (0, 2)) or (side == "R" and li == 1)) else -1
                keys.append((f, f"leg.{side}{li}", {"rot": (15 * ph * grp, 0, 0)}))
    A.append((add_action(arm, "Walk", keys, 25), 1))
    push_nla(arm, A)
    export_glb("scuttlebot.glb", [arm, mesh], animations=True, mode="NLA_TRACKS")
    log("SCUTTLEBOT DONE: verts", len(mesh.data.vertices))


# ============================================================================
# SPIKETOTEM — spiky, spin-only enemy
# ============================================================================
def build_spiketotem():
    reset(); _mat_cache.clear()
    PLUM = mat("st_plum", "#6E2B5E", roughness=0.55)
    PLUM_D = mat("st_plum_d", "#3D1B3A", roughness=0.6)
    STONE = mat("st_stone", "#E8D2A8", roughness=0.75)
    STONE_D = mat("st_stone_d", "#6A5768", roughness=0.7)
    SPIKE = mat("st_spike", "#FF9A2E", metallic=0.35, roughness=0.3, emission="#FF6A1A", emission_strength=0.35)
    GLOW = mat("st_glow", "#FF3FA4", emission="#FF1F98", emission_strength=3.2, roughness=0.2)
    GOLD = mat("st_gold", "#FFC13B", metallic=0.55, roughness=0.3)
    DARK = mat("st_dark", "#190B1A", roughness=0.6)
    TEAL = mat("st_teal", "#1DA7A0", roughness=0.45)

    P = []
    add = lambda o, b: P.append((o, b))
    # base / feet
    add(cube("foot_L", (0.2, 0.03, 0.07), (0.24, 0.32, 0.14), STONE_D, bevel_w=0.055, bevel_seg=2), "root")
    add(cube("foot_R", (-0.2, 0.03, 0.07), (0.24, 0.32, 0.14), STONE_D, bevel_w=0.055, bevel_seg=2), "root")
    add(cylinder("base", (0, 0, 0.22), 0.35, 0.28, PLUM_D, scale=(1, 0.86, 1), verts=14, bevel_w=0.055), "root")
    add(cube("body", (0, 0, 0.54), (0.58, 0.50, 0.48), PLUM, bevel_w=0.1, bevel_seg=2), "root")
    # face plate
    add(cube("face", (0, 0.23, 0.62), (0.52, 0.13, 0.42), STONE, bevel_w=0.075, bevel_seg=2), "root")
    for sx in (-1, 1):
        add(cube(f"eye_socket_{sx}", (sx * 0.13, 0.30, 0.68), (0.155, 0.035, 0.085), DARK, rot=(0, sx * math.radians(-18), 0), bevel_w=0.02), "root")
        add(cube(f"eye_{sx}", (sx * 0.125, 0.323, 0.68), (0.10, 0.025, 0.045), GLOW, rot=(0, sx * math.radians(-18), 0), bevel_w=0.012), "root")
        add(cube(f"stripe_{sx}", (sx * 0.205, 0.305, 0.53), (0.045, 0.025, 0.16), TEAL, rot=(0, sx * math.radians(8), 0), bevel_w=0.012), "root")
    # mouth (jaw bone)
    add(cube("mouth_back", (0, 0.30, 0.49), (0.24, 0.04, 0.085), DARK, bevel_w=0.02), "jaw")
    for k in range(3):
        add(cone(f"tooth_up_{k}", (-0.07 + k * 0.07, 0.33, 0.50), 0.034, 0.006, 0.075, STONE, rot=(math.radians(180), 0, 0), verts=8), "jaw")
    # top cap & topknot (ring bone)
    add(cylinder("top_cap", (0, 0, 0.84), 0.30, 0.16, PLUM_D, scale=(1, 0.9, 1), verts=14, bevel_w=0.045), "root")
    add(sphere("top_sun", (0, 0, 0.95), (0.13, 0.13, 0.10), GOLD, segments=18, rings=10), "root")
    add(cone("top_horn_c", (0, 0, 1.18), 0.10, 0.015, 0.34, SPIKE, verts=12, bevel_w=0.02), "ring")
    for sx in (-1, 1):
        add(cone(f"top_horn_side_{sx}", (sx * 0.19, 0, 1.08), 0.075, 0.012, 0.28, SPIKE, rot=(0, sx * math.radians(30), 0), verts=12, bevel_w=0.015), "ring")
        add(cone(f"top_horn_back_{sx}", (sx * 0.11, -0.17, 1.06), 0.07, 0.012, 0.26, SPIKE, rot=(math.radians(-28), sx * math.radians(14), 0), verts=12, bevel_w=0.015), "ring")
    # radial thorns everywhere
    for i in range(12):
        ang = i * math.pi * 2.0 / 12.0
        r = 0.39
        x = r * math.cos(ang) * 0.88
        y = r * math.sin(ang) * 0.82
        z = 0.52 + (0.12 if i % 3 == 0 else -0.05 if i % 3 == 1 else 0.03)
        # point radially outward in XY
        rot = (math.radians(90), 0, ang + math.radians(90))
        # cone default +Z; rotate X 90 => apex points -Y; rotate Z to orient radial
        add(cone(f"thorn_{i}", (x, y + 0.0, z), 0.07, 0.01, 0.34, SPIKE, rot=(math.radians(90), 0, ang - math.radians(90)), verts=10, bevel_w=0.012), "root")
        add(sphere(f"thorn_base_{i}", (x * 0.94, y * 0.94, z), (0.065, 0.065, 0.065), GOLD, segments=10, rings=6), "root")

    bones = [("root", (0, 0, 0), (0, 0, 0.25), None), ("jaw", (0, 0.22, 0.52), (0, 0.3, 0.48), "root"), ("ring", (0, 0, 0.9), (0, 0, 1.3), "root")]
    arm = make_armature("SpiketotemRig", bones)
    mesh = bind_parts(arm, P, "SpiketotemMesh")
    uv_unwrap(mesh, 60.0, 0.01); cleanup_materials([mesh]); arm.name = "Spiketotem"

    A = []
    keys = []
    for f, s in ((1, 1), (8, -1), (16, 1), (23, -1), (31, 1)):
        keys += [
            (f, "root", {"loc": (0, 0.04 + 0.04 * s, 0), "scale": (1.0 + 0.03 * s, 1.0, 1.0 - 0.025 * s)}),
            (f, "jaw", {"rot": (10 + 8 * s, 0, 0)}),
            (f, "ring", {"rot": (0, 45 * s, 0)}),
        ]
    A.append((add_action(arm, "Idle", keys, 31), 1))
    keys = []
    for f, s in ((1, 1), (8, 0), (16, -1), (24, 0), (32, 1)):
        keys += [
            (f, "root", {"loc": (0, 0.08 + 0.05 * s, 0), "scale": (1.0 - 0.04 * s, 1.0, 1.0 + 0.05 * s), "rot": (0, 8 * s, 0)}),
            (f, "jaw", {"rot": (22 + 8 * s, 0, 0)}),
            (f, "ring", {"rot": (0, 90 * (f // 8), 0)}),
        ]
    A.append((add_action(arm, "Throb", keys, 32), 1))
    push_nla(arm, A)
    export_glb("spiketotem.glb", [arm, mesh], animations=True, mode="NLA_TRACKS")
    log("SPIKETOTEM DONE: verts", len(mesh.data.vertices))


# ============================================================================
# SPARK HOUND — charging / projectile enemy
# ============================================================================
def build_hound():
    reset(); _mat_cache.clear()
    BODY = mat("hd_body", "#2D2A3B", roughness=0.48)
    ARMOR = mat("hd_armor", "#B57A35", metallic=0.6, roughness=0.34)
    IRON = mat("hd_iron", "#444B59", metallic=0.6, roughness=0.36)
    DARK = mat("hd_dark", "#121017", roughness=0.5)
    GLOW = mat("hd_glow", "#FF7A1A", emission="#FF5A0A", emission_strength=3.4, roughness=0.2)
    GREEN = mat("hd_green", "#9BFF6B", emission="#6DFF3A", emission_strength=2.2, roughness=0.25)
    TEETH = mat("hd_teeth", "#F4EBD3", roughness=0.4)
    GOLD = mat("hd_gold", "#FFC13B", metallic=0.65, roughness=0.28)

    P = []
    add = lambda o, b: P.append((o, b))
    add(cube("body", (0, 0, 0.64), (0.44, 0.94, 0.38), BODY, bevel_w=0.12, bevel_seg=3), "root")
    add(cube("back_plate", (0, -0.03, 0.85), (0.34, 0.72, 0.11), ARMOR, bevel_w=0.05, bevel_seg=2), "root")
    add(cube("back_spine", (0, -0.03, 0.92), (0.12, 0.56, 0.06), IRON, bevel_w=0.025), "root")
    for k in range(4):
        add(cone(f"back_fin_{k}", (0, 0.22 - k * 0.16, 0.96), 0.07, 0.012, 0.2, GOLD, rot=(math.radians(20), 0, 0), verts=10), "root")
    for sx in (-1, 1):
        for k in range(3):
            add(cube(f"vent_{sx}_{k}", (sx * 0.223, -0.12 + k * 0.1, 0.66), (0.022, 0.065, 0.15), GREEN, bevel_w=0.008), "root")
        add(sphere(f"shoulder_armor_{sx}", (sx * 0.20, 0.4, 0.66), (0.16, 0.22, 0.20), ARMOR, segments=18, rings=10), "root")
        add(sphere(f"hip_armor_{sx}", (sx * 0.20, -0.37, 0.66), (0.15, 0.2, 0.19), ARMOR, segments=18, rings=10), "root")
    # chest
    add(sphere("chest", (0, 0.43, 0.64), (0.235, 0.24, 0.25), BODY, segments=22, rings=12), "root")
    add(cube("chest_plate", (0, 0.57, 0.67), (0.3, 0.1, 0.26), ARMOR, rot=(math.radians(-8), 0, 0), bevel_w=0.045, bevel_seg=2), "root")
    # neck + head
    add(limb("neck", (0, 0.42, 0.74), (0, 0.6, 0.9), 0.13, 0.11, BODY, verts=14), "root")
    add(cube("head", (0, 0.69, 0.95), (0.31, 0.37, 0.29), BODY, bevel_w=0.09, bevel_seg=3), "head")
    add(cube("snout", (0, 0.9, 0.89), (0.21, 0.3, 0.16), IRON, bevel_w=0.055, bevel_seg=2), "head")
    add(sphere("nose", (0, 1.055, 0.915), (0.058, 0.05, 0.048), DARK, segments=14, rings=8), "head")
    add(cube("brow_plate", (0, 0.83, 1.065), (0.34, 0.16, 0.07), ARMOR, bevel_w=0.035, bevel_seg=2), "head")
    for sx in (-1, 1):
        add(cube(f"eye_{sx}", (sx * 0.135, 0.865, 1.005), (0.085, 0.03, 0.038), GLOW, rot=(0, 0, sx * math.radians(-12)), bevel_w=0.012), "head")
        add(cone(f"ear_{sx}", (sx * 0.125, 0.63, 1.16), 0.075, 0.015, 0.24, IRON, rot=(math.radians(-10), sx * math.radians(12), 0), verts=12, bevel_w=0.018), "head")
        for k in range(2):
            add(cone(f"fangs_top_{sx}_{k}", (sx * 0.065, 0.96 + k * 0.07, 0.815), 0.028, 0.006, 0.085, TEETH, rot=(math.radians(180), 0, 0), verts=8), "head")
    # antenna beacon
    add(limb("antenna", (0, 0.6, 1.09), (0, 0.5, 1.34), 0.025, 0.02, IRON, verts=8), "head")
    add(sphere("antenna_bulb", (0, 0.495, 1.365), (0.062, 0.062, 0.062), GLOW, segments=16, rings=10), "head")
    add(torus("antenna_ring", (0, 0.56, 1.22), 0.055, 0.016, GOLD, rot=(math.radians(52), 0, 0), major_seg=16, minor_seg=6), "head")
    # lower jaw
    add(cube("jaw", (0, 0.89, 0.77), (0.185, 0.31, 0.065), IRON, bevel_w=0.03, bevel_seg=2), "jaw")
    for sx in (-1, 1):
        for k in range(2):
            add(cone(f"fangs_bot_{sx}_{k}", (sx * 0.06, 0.9 + k * 0.085, 0.82), 0.026, 0.006, 0.08, TEETH, verts=8), "jaw")
    add(cube("jaw_glow", (0, 0.96, 0.79), (0.11, 0.11, 0.035), GLOW, bevel_w=0.012), "jaw")
    # legs
    legs = [("fl", 1, 0.42), ("fr", -1, 0.42), ("bl", 1, -0.36), ("br", -1, -0.36)]
    for nm, sx, ly in legs:
        bn = f"leg.{nm}"
        hip = Vector((sx * 0.2, ly, 0.58)); knee = Vector((sx * 0.25, ly + 0.04, 0.35)); foot = Vector((sx * 0.25, ly + 0.02, 0.07))
        add(limb(f"leg_up_{nm}", hip, knee, 0.08, 0.06, IRON, verts=12), bn)
        add(sphere(f"leg_knee_{nm}", knee, (0.075, 0.08, 0.075), ARMOR, segments=14, rings=8), bn)
        add(limb(f"leg_low_{nm}", knee, foot, 0.058, 0.05, IRON, verts=12), bn)
        add(cube(f"paw_{nm}", (sx * 0.25, ly + 0.07, 0.065), (0.19, 0.27, 0.13), BODY, bevel_w=0.055, bevel_seg=2), bn)
        add(cube(f"paw_cap_{nm}", (sx * 0.25, ly + 0.15, 0.11), (0.16, 0.12, 0.06), ARMOR, bevel_w=0.03), bn)
    # tail
    add(limb("tail_base", (0, -0.46, 0.72), (0, -0.72, 0.9), 0.055, 0.04, IRON, verts=12), "tail")
    add(limb("tail_mid", (0, -0.72, 0.9), (0, -0.91, 0.98), 0.04, 0.03, IRON, verts=10), "tail")
    add(sphere("tail_tip", (0, -0.93, 0.99), (0.065, 0.08, 0.065), GLOW, segments=14, rings=8), "tail")

    bones = [("root", (0, 0, 0.55), (0, 0, 0.85), None), ("head", (0, 0.5, 0.8), (0, 0.78, 1.0), "root"),
             ("jaw", (0, 0.74, 0.79), (0, 1.0, 0.77), "head"), ("tail", (0, -0.45, 0.7), (0, -0.9, 0.98), "root")]
    for nm, sx, ly in legs:
        bones.append((f"leg.{nm}", (sx * 0.2, ly, 0.58), (sx * 0.25, ly, 0.1), "root"))
    arm = make_armature("HoundRig", bones)
    mesh = bind_parts(arm, P, "HoundMesh")
    uv_unwrap(mesh, 60.0, 0.01); cleanup_materials([mesh]); arm.name = "SparkHound"

    A = []
    # Idle — menace breathing, panting jaw, tail swish
    keys = []
    for f, s in ((1, 1), (8, 0), (16, -1), (23, 0), (31, 1)):
        keys += [
            (f, "root", {"loc": (0, 0.015 + 0.015 * s, 0)}),
            (f, "head", {"rot": (4 + 4 * s, 6 * s, 0)}),
            (f, "jaw", {"rot": (16 + 10 * s, 0, 0)}),
            (f, "tail", {"rot": (4 * s, 0, 14 * s)}),
        ]
    A.append((add_action(arm, "Idle", keys, 31), 1))
    # Run — gallop (0.67 s loop)
    keys = []
    for f, ph in ((1, 1), (5, 0), (9, -1), (13, 0), (17, 1)):
        keys += [
            (f, "root", {"loc": (0, 0.06 + 0.04 * (1 if f in (5, 13) else -1), 0)}),
            (f, "head", {"rot": (14, 0, 0)}),
            (f, "jaw", {"rot": (26, 0, 0)}),
            (f, "tail", {"rot": (-24, 0, 6 * ph)}),
        ]
        for nm, sx, ly in legs:
            front = nm[0] == "f"
            group = 1 if ((front and nm[1] == "l") or ((not front) and nm[1] == "r")) else -1
            keys.append((f, f"leg.{nm}", {"rot": (34 * ph * group, 0, 0)}))
    A.append((add_action(arm, "Run", keys, 17), 1))
    # Charge telegraph (0.5 s)
    keys = []
    for f, k in ((1, 0.2), (5, 1.0), (10, 1.0), (13, 0.8)):
        keys += [
            (f, "root", {"loc": (0, -0.03 * k, 0.03 * k)}),
            (f, "head", {"rot": (-18 * k, 0, 0)}), (f, "jaw", {"rot": (34 * k, 0, 0)}),
            (f, "tail", {"rot": (-18 * k, 0, 0)}),
        ]
    A.append((add_action(arm, "Charge", keys, 13), 1))
    # Shoot telegraph (0.4 s)
    keys = []
    for f, k in ((1, 0.2), (3, 1.0), (8, 1.0), (11, 0.5)):
        keys += [
            (f, "root", {"loc": (0, 0.02, -0.03 * k)}),
            (f, "head", {"rot": (-16 * k, 0, 0)}), (f, "jaw", {"rot": (42 * k, 0, 0)}),
            (f, "tail", {"rot": (0, 0, 24 * k)}),
        ]
    A.append((add_action(arm, "Shoot", keys, 11), 1))
    push_nla(arm, A)
    export_glb("hound.glb", [arm, mesh], animations=True, mode="NLA_TRACKS")
    log("HOUND DONE: verts", len(mesh.data.vertices))


if __name__ == "__main__":
    which = sys.argv[sys.argv.index("--") + 1:] if "--" in sys.argv else ["mask", "villain", "scuttlebot", "spiketotem", "hound"]
    fns = {"mask": build_mask, "villain": build_villain, "scuttlebot": build_scuttlebot, "spiketotem": build_spiketotem, "hound": build_hound}
    for w in which:
        log("=== BUILD", w, "===")
        fns[w]()
    log("CHARACTERS DONE")
