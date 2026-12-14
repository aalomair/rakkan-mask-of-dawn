"""Builds the seven crate types, sunfruit pickup and box gem. Real PBR maps are baked for the
sunwood crate body; all other parts use authored Principled PBR materials."""
import math
import os
import sys

sys.path.insert(0, os.path.dirname(__file__))
from common import *  # noqa
from common import _mat_cache, _activate
import bpy


def sandbox_materials():
    return dict(
        wood_slat=mat("slat_wood", "#7A4A2A", roughness=0.7),
        cream=mat("c_cream", "#FFF0CF", roughness=0.5),
        gold=mat("c_gold", "#FFC13B", metallic=0.6, roughness=0.28, emission="#FFB226", emission_strength=0.25),
        orange=mat("c_orange", "#F26B1D", roughness=0.5),
        iron=mat("c_iron", "#333945", metallic=0.65, roughness=0.38),
        iron_d=mat("c_iron_dark", "#20242C", metallic=0.6, roughness=0.42),
        iron_l=mat("c_iron_light", "#7C8799", metallic=0.7, roughness=0.3),
        teal=mat("c_teal", "#168A99", roughness=0.55),
        purple=mat("c_purple", "#6A2F8F", roughness=0.55),
        purple_d=mat("c_purple_d", "#45206A", roughness=0.55),
        magenta=mat("c_magenta", "#FF3FA4", roughness=0.3, emission="#FF2E98", emission_strength=1.4),
        red=mat("c_red", "#C42B22", roughness=0.45),
        dark=mat("c_dark", "#2A1818", roughness=0.6),
        lime=mat("c_lime", "#7FDB2A", roughness=0.4, emission="#5EFF12", emission_strength=0.45),
        black=mat("c_black", "#161B15", roughness=0.5),
        glow_cyan=mat("c_glow_cyan", "#7DF7FF", emission="#4DEEFF", emission_strength=2.4, roughness=0.25),
        glow_orange=mat("c_glow_orange", "#FFD36A", emission="#FF8A1F", emission_strength=3.0, roughness=0.25),
    )


def crate_body(proc=False):
    if not proc:
        return cube("body", (0, 0, 0.5), (0.94, 0.94, 0.94), mat("crate_plain", "#A86E3D", roughness=0.65), bevel_w=0.07, bevel_seg=3)
    # procedural sunwood material for baking
    body = cube("body", (0, 0, 0.5), (0.94, 0.94, 0.94), None, bevel_w=0.07, bevel_seg=3)
    m = bpy.data.materials.new("crate_wood_proc")
    m.use_nodes = True
    nt = m.node_tree
    bsdf = nt.nodes.get("Principled BSDF")
    coord = nt.nodes.new("ShaderNodeTexCoord")
    mapping = nt.nodes.new("ShaderNodeMapping")
    mapping.inputs["Scale"].default_value = (1.0, 1.0, 2.6)
    nt.links.new(coord.outputs["Object"], mapping.inputs["Vector"])
    wave = nt.nodes.new("ShaderNodeTexWave")
    wave.wave_type = "BANDS"
    wave.bands_direction = "X"
    wave.wave_profile = "SIN"
    wave.inputs["Scale"].default_value = 4.6
    wave.inputs["Distortion"].default_value = 5.0
    wave.inputs["Detail"].default_value = 2.5
    wave.inputs["Detail Scale"].default_value = 1.4
    nt.links.new(mapping.outputs["Vector"], wave.inputs["Vector"])
    grain = nt.nodes.new("ShaderNodeTexNoise")
    grain.inputs["Scale"].default_value = 26.0
    grain.inputs["Detail"].default_value = 4.0
    nt.links.new(mapping.outputs["Vector"], grain.inputs["Vector"])
    ramp = nt.nodes.new("ShaderNodeValToRGB")
    e = ramp.color_ramp.elements
    e[0].position = 0.15
    e[0].color = hexcol("#8B5730")
    e[1].position = 0.85
    e[1].color = hexcol("#C78B4E")
    mid = ramp.color_ramp.elements.new(0.55)
    mid.color = hexcol("#A66D3A")
    nt.links.new(wave.outputs["Fac"], ramp.inputs["Fac"])
    mix = nt.nodes.new("ShaderNodeMixRGB")
    mix.blend_type = "MULTIPLY"
    mix.inputs["Fac"].default_value = 0.35
    nt.links.new(ramp.outputs["Color"], mix.inputs["Color1"])
    nt.links.new(grain.outputs["Color"], mix.inputs["Color2"])
    nt.links.new(mix.outputs["Color"], bsdf.inputs["Base Color"])
    bump = nt.nodes.new("ShaderNodeBump")
    bump.inputs["Strength"].default_value = 0.35
    bump.inputs["Distance"].default_value = 0.045
    nt.links.new(wave.outputs["Fac"], bump.inputs["Height"])
    nt.links.new(bump.outputs["Normal"], bsdf.inputs["Normal"])
    rmap = nt.nodes.new("ShaderNodeMapRange")
    rmap.inputs["To Min"].default_value = 0.58
    rmap.inputs["To Max"].default_value = 0.85
    nt.links.new(grain.outputs["Fac"], rmap.inputs["Value"])
    nt.links.new(rmap.outputs["Result"], bsdf.inputs["Roughness"])
    body.data.materials.append(m)
    bake_pbr(body, "crate_sunwood", size=512, do_normal=True, samples=4)
    return body


def frame(parts, m, thick=0.105, extent=0.468, z_top=0.985, z_bot=0.015, zc=0.5):
    for sx in (-1, 1):
        for sy in (-1, 1):
            parts.append(cube("frame_post", (sx * extent, sy * extent, zc), (thick, thick, z_top - z_bot), m, bevel_w=0.028, bevel_seg=2))
    for sz in (z_bot + 0.035, z_top - 0.035):
        for sy in (-1, 1):
            parts.append(cube("frame_h", (0, sy * extent, sz), (0.985, thick, thick), m, bevel_w=0.028, bevel_seg=2))
        for sx in (-1, 1):
            parts.append(cube("frame_v", (sx * extent, 0, sz), (thick, 0.985, thick), m, bevel_w=0.028, bevel_seg=2))


ROT_FRONT = (math.radians(90), 0, math.radians(180))  # +Y face, upright
ROT_BACK = (math.radians(90), 0, 0)                   # -Y face, upright
ROT_SIDE_P = (math.radians(90), 0, math.radians(90))  # +X face
ROT_SIDE_N = (math.radians(90), 0, math.radians(-90)) # -X face


def labels(parts, text, size, material, y=0.503, x=0.503, four=False, z=0.5, extrude=0.014):
    parts.append(text_mesh("txt_front", text, (0, y, z), ROT_FRONT, size, material, extrude=extrude))
    parts.append(text_mesh("txt_back", text, (0, -y, z), ROT_BACK, size, material, extrude=extrude))
    if four:
        parts.append(text_mesh("txt_sidep", text, (x, 0, z), ROT_SIDE_P, size, material, extrude=extrude))
        parts.append(text_mesh("txt_siden", text, (-x, 0, z), ROT_SIDE_N, size, material, extrude=extrude))


def finish_crate(name, body, flat_parts, extra_objects=None, uv_flat=True):
    if flat_parts:
        fj = join_objects(flat_parts, "frame_join")
        if uv_flat:
            uv_unwrap(fj, 60.0, 0.015)
        full = join_objects([body, fj], name)
    else:
        full = body
    cleanup_materials([full])
    objs = [full] + (extra_objects or [])
    export_glb(name + ".glb", objs, animations=False)
    return full


def build_standard():
    reset(); _mat_cache.clear(); M = sandbox_materials()
    body = crate_body(proc=True)
    P = []
    frame(P, M["wood_slat"])
    for sx in (-1, 1):
        for sy in (-1, 1):
            P.append(sphere("corner_cap", (sx * 0.49, sy * 0.49, 0.985), (0.075, 0.075, 0.06), M["gold"], segments=14, rings=8))
        P.append(cylinder("emblem", (0, 0.488 * sx, 0.5), 0.19, 0.035, M["gold"], rot=(math.radians(90 * sx if sx > 0 else -90), 0, 0), verts=24, bevel_w=0.012))
        P.append(sphere("emblem_core", (0, 0.512 * sx, 0.5), (0.085, 0.03, 0.085), M["orange"], segments=16, rings=10))
    finish_crate("crate_standard", body, P)


def build_multibounce():
    reset(); _mat_cache.clear(); M = sandbox_materials()
    teal_body = mat("mb_body", "#187F92", roughness=0.5)
    body = cube("body", (0, 0, 0.5), (0.94, 0.94, 0.94), teal_body, bevel_w=0.07, bevel_seg=3)
    P = []
    frame(P, M["gold"])
    labels(P, "3", 0.62, M["cream"], four=True, extrude=0.02)
    # coil spring pad on top
    P.append(cylinder("spring_base", (0, 0, 1.0), 0.30, 0.07, M["iron"], verts=20, bevel_w=0.02))
    for i in range(3):
        P.append(torus(f"coil_{i}", (0, 0, 1.06 + i * 0.045), 0.21, 0.036, M["orange"], major_seg=20, minor_seg=8))
    P.append(cylinder("spring_cap", (0, 0, 1.22), 0.32, 0.075, M["gold"], verts=24, bevel_w=0.035))
    for sx in (-1, 1):
        for sy in (-1, 1):
            P.append(sphere("stud", (sx * 0.492, sy * 0.492, 0.5), (0.06, 0.06, 0.09), M["gold"], segments=12, rings=8))
    finish_crate("crate_multibounce", body, P)


def build_mystery():
    reset(); _mat_cache.clear(); M = sandbox_materials()
    purple_body = mat("my_body", "#5E2A8C", roughness=0.48)
    body = cube("body", (0, 0, 0.5), (0.94, 0.94, 0.94), purple_body, bevel_w=0.07, bevel_seg=3)
    P = []
    frame(P, M["gold"])
    labels(P, "?", 0.66, M["gold"], four=True, extrude=0.02)
    for sx in (-1, 1):
        for sy in (-1, 1):
            P.append(sphere("gem_corner", (sx * 0.49, sy * 0.49, 0.985), (0.07, 0.07, 0.07), M["magenta"], segments=12, rings=8))
            P.append(sphere("star_f", (sx * 0.25, 0.507 * sy, 0.16), (0.035, 0.02, 0.035), M["glow_cyan"], segments=10, rings=6))
    finish_crate("crate_mystery", body, P)


def build_checkpoint():
    reset(); _mat_cache.clear(); M = sandbox_materials()
    teal_body = mat("cp_body", "#0F5F6B", roughness=0.5)
    body = cube("body", (0, 0, 0.5), (0.94, 0.94, 0.94), teal_body, bevel_w=0.07, bevel_seg=3)
    P = []
    frame(P, M["gold"])
    # sunburst emblem front & back
    for sgn in (1, -1):
        rot = (math.radians(-90), 0, 0) if sgn > 0 else (math.radians(90), 0, 0)
        y = 0.49 * sgn
        P.append(cylinder("cp_sun", (0, y, 0.5), 0.17, 0.04, M["gold"], rot=rot, verts=22, bevel_w=0.012))
        P.append(sphere("cp_sun_core", (0, (0.515) * sgn, 0.5), (0.075, 0.03, 0.075), M["orange"], segments=14, rings=8))
        for k in range(8):
            ang = k * math.pi / 4
            P.append(cone("cp_ray", (0.27 * math.cos(ang), y, 0.5 + 0.27 * math.sin(ang)), 0.05, 0.008, 0.16, M["gold"],
                          rot=(math.radians(-90 * sgn), ang + math.radians(90) if sgn > 0 else -(ang + math.radians(90)), 0), verts=8))
    # beacon post + separate Lamp object (engine re-colors/animates)
    P.append(cylinder("lamp_post", (0, 0, 1.06), 0.075, 0.16, M["gold"], verts=16, bevel_w=0.02))
    P.append(torus("lamp_ring", (0, 0, 1.12), 0.18, 0.04, M["gold"], major_seg=22, minor_seg=8))
    lamp_mat = mat("cp_lamp", "#7DF7FF", emission="#4DEEFF", emission_strength=3.0, roughness=0.2)
    lamp = sphere("Lamp", (0, 0, 1.28), (0.13, 0.13, 0.14), lamp_mat, segments=20, rings=12)
    finish_crate("crate_checkpoint", body, P, extra_objects=[lamp])


def build_tnt():
    reset(); _mat_cache.clear(); M = sandbox_materials()
    red_body = mat("tnt_body", "#BD2A22", roughness=0.46)
    body = cube("body", (0, 0, 0.5), (0.94, 0.94, 0.94), red_body, bevel_w=0.07, bevel_seg=3)
    P = []
    frame(P, M["dark"], thick=0.1, extent=0.466)
    labels(P, "TNT", 0.36, M["cream"], four=True, extrude=0.022, z=0.5)
    for z in (0.13, 0.87):
        for sy in (-1, 1):
            P.append(cube("tnt_stripe_f", (0, sy * 0.475, z), (0.84, 0.05, 0.075), M["dark"], bevel_w=0.018))
        for sx in (-1, 1):
            P.append(cube("tnt_stripe_s", (sx * 0.475, 0, z), (0.05, 0.84, 0.075), M["dark"], bevel_w=0.018))
    # fuse
    P.append(limb("fuse1", (0.10, 0, 1.02), (0.18, 0.03, 1.16), 0.035, 0.03, M["dark"], verts=8))
    P.append(limb("fuse2", (0.18, 0.03, 1.16), (0.30, 0.08, 1.21), 0.03, 0.022, M["dark"], verts=8))
    P.append(sphere("fuse_spark", (0.31, 0.085, 1.215), (0.06, 0.06, 0.06), M["glow_orange"], segments=14, rings=10))
    finish_crate("crate_tnt", body, P)


def build_nitro():
    reset(); _mat_cache.clear(); M = sandbox_materials()
    lime_body = mat("ni_body", "#74D322", roughness=0.4, emission="#48C80A", emission_strength=0.25)
    body = cube("body", (0, 0, 0.5), (0.94, 0.94, 0.94), lime_body, bevel_w=0.07, bevel_seg=3)
    P = []
    frame(P, M["black"], thick=0.11, extent=0.466)
    labels(P, "NITRO", 0.235, M["black"], four=True, extrude=0.02, z=0.5)
    labels(P, "!", 0.36, M["cream"], four=True, extrude=0.018, z=0.2)
    # cap / valve
    P.append(cylinder("valve_base", (0, 0, 1.0), 0.22, 0.09, M["black"], verts=18, bevel_w=0.025))
    P.append(cylinder("valve_cap", (0, 0, 1.09), 0.09, 0.14, M["iron_l"], verts=14, bevel_w=0.025))
    P.append(torus("valve_wheel", (0, 0, 1.16), 0.16, 0.03, M["glow_orange"], major_seg=18, minor_seg=7))
    for k in range(4):
        P.append(sphere("hazard_dot", (0.26 * math.cos(k * math.pi / 2 + 0.4), 0.26 * math.sin(k * math.pi / 2 + 0.4), 1.045), (0.055, 0.055, 0.055), M["glow_cyan"], segments=10, rings=6))
    finish_crate("crate_nitro", body, P)


def build_iron():
    reset(); _mat_cache.clear(); M = sandbox_materials()
    steel = mat("ir_body", "#454D5C", metallic=0.7, roughness=0.4)
    body = cube("body", (0, 0, 0.5), (0.95, 0.95, 0.95), steel, bevel_w=0.065, bevel_seg=3)
    P = []
    frame(P, M["iron_d"], thick=0.11, extent=0.468)
    # X cross braces and rivets on front/back
    for sy in (-1, 1):
        for ang in (math.radians(45), math.radians(-45)):
            P.append(cube("brace", (0, sy * 0.495, 0.5), (1.16, 0.055, 0.11), M["iron_l"], rot=(0, ang, 0), bevel_w=0.02, bevel_seg=2))
        for sx in (-1, 1):
            for sz in (0.12, 0.88):
                P.append(sphere("rivet", (sx * 0.38, sy * 0.53, sz), (0.06, 0.045, 0.06), M["iron_l"], segments=12, rings=8))
    for sx in (-1, 1):
        for ang in (math.radians(45), math.radians(-45)):
            P.append(cube("brace_side", (sx * 0.495, 0, 0.5), (0.055, 1.16, 0.11), M["iron_l"], rot=(ang, 0, 0), bevel_w=0.02, bevel_seg=2))
    finish_crate("crate_iron", body, P)


def build_fruit():
    reset(); _mat_cache.clear()
    ORANGE = mat("fruit_orange", "#FF9A1A", roughness=0.28, emission="#FF7A0A", emission_strength=1.0)
    GOLD = mat("fruit_gold", "#FFD45A", roughness=0.3, emission="#FFC23A", emission_strength=0.7)
    LEAF = mat("fruit_leaf", "#2F9E4F", roughness=0.55)
    STEM = mat("fruit_stem", "#6B4226", roughness=0.7)
    P = []
    P.append(sphere("fruit", (0, 0, 0), (0.17, 0.17, 0.19), ORANGE, segments=22, rings=14))
    P.append(torus("fruit_rib", (0, 0, 0.0), 0.165, 0.022, GOLD, rot=(math.radians(18), 0, 0), scale=(1, 1, 0.9), major_seg=22, minor_seg=8))
    P.append(sphere("fruit_glint", (0.075, 0.13, 0.09), (0.045, 0.03, 0.04), GOLD, segments=12, rings=8))
    P.append(limb("stem", (0, 0, 0.17), (0.02, 0, 0.27), 0.028, 0.022, STEM, verts=8))
    P.append(sphere("leaf_l", (-0.10, 0.01, 0.27), (0.15, 0.055, 0.03), LEAF, rot=(0, math.radians(-28), 0.2), segments=14, rings=8))
    P.append(sphere("leaf_r", (0.11, 0.01, 0.26), (0.13, 0.05, 0.028), LEAF, rot=(0, math.radians(30), -0.2), segments=14, rings=8))
    j = join_objects(P, "Sunfruit")
    uv_unwrap(j, 60.0, 0.02); cleanup_materials([j])
    export_glb("fruit.glb", [j], animations=False)


def build_gem():
    reset(); _mat_cache.clear()
    CRY = mat("gem_teal", "#3BF2D6", roughness=0.12, metallic=0.1, emission="#20E8CC", emission_strength=1.4)
    CRY2 = mat("gem_mint", "#B5FFF4", roughness=0.1, emission="#8CFFEE", emission_strength=1.4)
    GOLD = mat("gem_gold", "#FFC13B", metallic=0.65, roughness=0.25, emission="#FFB226", emission_strength=0.3)
    P = []
    P.append(cone("gem_top", (0, 0, 0.17), 0.27, 0.02, 0.36, CRY, rot=(0, 0, math.radians(45)), verts=6, bevel_w=0.015))
    P.append(cone("gem_bottom", (0, 0, -0.18), 0.02, 0.27, 0.34, CRY, rot=(0, 0, math.radians(45)), verts=6, bevel_w=0.015))
    P.append(torus("gem_band", (0, 0, 0.0), 0.23, 0.035, GOLD, major_seg=24, minor_seg=8))
    P.append(sphere("gem_glint", (0.1, 0.19, 0.12), (0.045, 0.03, 0.055), CRY2, segments=12, rings=8))
    j = join_objects(P, "BoxGem")
    uv_unwrap(j, 60.0, 0.02); cleanup_materials([j])
    export_glb("gem.glb", [j], animations=False)


if __name__ == "__main__":
    which = sys.argv[sys.argv.index("--") + 1:] if "--" in sys.argv else ["standard", "multibounce", "mystery", "checkpoint", "tnt", "nitro", "iron", "fruit", "gem"]
    fns = {"standard": build_standard, "multibounce": build_multibounce, "mystery": build_mystery, "checkpoint": build_checkpoint,
           "tnt": build_tnt, "nitro": build_nitro, "iron": build_iron, "fruit": build_fruit, "gem": build_gem}
    for w in which:
        log("=== BUILD", w, "===")
        fns[w]()
    log("CRATES DONE")
