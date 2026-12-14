"""Environment kit, hazards, portal, switch and the Gloom Engine — all procedurally built in Blender.
Ground tiles and plank/crate bodies use Cycles-baked PBR maps; other props use authored Principled PBR.
"""
import math
import os
import random
import sys

sys.path.insert(0, os.path.dirname(__file__))
from common import *  # noqa
from common import _mat_cache, _activate
import bpy
from mathutils import Vector


def palette():
    return dict(
        sand=mat("sandstone", "#D4A96A", roughness=0.82),
        sand_d=mat("sandstone_dark", "#B08652", roughness=0.86),
        sand_dd=mat("sandstone_shadow", "#8B6845", roughness=0.88),
        teal=mat("paint_teal", "#178C92", roughness=0.55),
        orange=mat("paint_orange", "#E9692C", roughness=0.55),
        gold=mat("gold", "#FFC13B", metallic=0.62, roughness=0.28, emission="#FFB226", emission_strength=0.25),
        leaf1=mat("leaf_jade", "#2F9B58", roughness=0.62),
        leaf2=mat("leaf_lime", "#46B96A", roughness=0.58),
        leaf3=mat("leaf_forest", "#227A48", roughness=0.66),
        trunk=mat("trunk", "#8B5D3B", roughness=0.8),
        trunk_d=mat("trunk_dark", "#664129", roughness=0.82),
        wood=mat("wood", "#A26C3D", roughness=0.72),
        wood_d=mat("wood_dark", "#774C2C", roughness=0.76),
        wood_l=mat("wood_light", "#BE8550", roughness=0.7),
        rock=mat("rock", "#7E756C", roughness=0.9),
        rock_d=mat("rock_dark", "#5D5650", roughness=0.92),
        iron=mat("iron", "#39404C", metallic=0.65, roughness=0.38),
        iron_d=mat("iron_dark", "#22262E", metallic=0.6, roughness=0.44),
        iron_l=mat("iron_light", "#7A8598", metallic=0.7, roughness=0.3),
        dark=mat("void", "#120D14", roughness=0.6),
        cream=mat("cream", "#F6E7C5", roughness=0.55),
    )


def srgb_hex(h):
    return hexcol(h)


def set_origin(obj, point):
    bpy.context.scene.cursor.location = Vector(point)
    _activate(obj)
    bpy.ops.object.origin_set(type="ORIGIN_CURSOR")


def frond_mesh(name, base, angle, length, width, arch, droop, material, fold=0.2, segs=7, up_bias=0.0):
    """Curved tapered leaf blade built from a V-folded triangle strip."""
    d = Vector((math.cos(angle), math.sin(angle), 0))
    s = Vector((-math.sin(angle), math.cos(angle), 0))
    base = Vector(base)
    verts, faces = [], []
    for i in range(segs + 1):
        u = i / segs
        out = u * length
        z = arch * math.sin(math.pi * 0.62 * u) - droop * (u ** 2.0) + up_bias * u
        c = base + d * out + Vector((0, 0, z))
        w = width * (0.16 + 0.84 * (math.sin(math.pi * min(1.0, u * 1.02)) ** 0.75))
        l = c + s * (w * 0.5) + Vector((0, 0, -fold * w))
        r = c - s * (w * 0.5) + Vector((0, 0, -fold * w))
        verts += [tuple(c + Vector((0, 0, 0.015))), tuple(l), tuple(r)]
    for i in range(segs):
        a = i * 3
        b = (i + 1) * 3
        faces.append((a, a + 1, b + 1, b))
        faces.append((a, b, b + 2, a + 2))
    mesh = bpy.data.meshes.new(name)
    mesh.from_pydata(verts, [], faces)
    mesh.update()
    obj = bpy.data.objects.new(name, mesh)
    bpy.context.collection.objects.link(obj)
    mesh.materials.append(material)
    for p in mesh.polygons:
        p.use_smooth = True
    return obj


def joined(parts, name, uv=False):
    j = join_objects(parts, name)
    if uv:
        uv_unwrap(j, 60.0, 0.015)
    cleanup_materials([j])
    return j


# ============================================================================
# Baked ground tiles
# ============================================================================
def build_ground(kind):
    reset(); _mat_cache.clear()
    body = cube("body", (0, 0, -0.3), (7.8, 4.0, 0.6), None, bevel_w=0.09, bevel_seg=2)
    m = bpy.data.materials.new(f"ground_{kind}_proc")
    m.use_nodes = True
    nt = m.node_tree
    bsdf = nt.nodes.get("Principled BSDF")
    coord = nt.nodes.new("ShaderNodeTexCoord")

    if kind == "beach":
        n1 = nt.nodes.new("ShaderNodeTexNoise")
        n1.inputs["Scale"].default_value = 2.6
        n1.inputs["Detail"].default_value = 7.0
        n1.inputs["Roughness"].default_value = 0.6
        nt.links.new(coord.outputs["Object"], n1.inputs["Vector"])
        ramp = nt.nodes.new("ShaderNodeValToRGB")
        e = ramp.color_ramp.elements
        e[0].position = 0.28; e[0].color = hexcol("#BE8A4D")
        e[1].position = 0.74; e[1].color = hexcol("#F2D392")
        mid = ramp.color_ramp.elements.new(0.5); mid.color = hexcol("#E3BB78")
        nt.links.new(n1.outputs["Fac"], ramp.inputs["Fac"])
        n2 = nt.nodes.new("ShaderNodeTexNoise")
        n2.inputs["Scale"].default_value = 34.0
        n2.inputs["Detail"].default_value = 3.0
        nt.links.new(coord.outputs["Object"], n2.inputs["Vector"])
        mul = nt.nodes.new("ShaderNodeMixRGB"); mul.blend_type = "OVERLAY"; mul.inputs["Fac"].default_value = 0.22
        nt.links.new(ramp.outputs["Color"], mul.inputs["Color1"]); nt.links.new(n2.outputs["Color"], mul.inputs["Color2"])
        nt.links.new(mul.outputs["Color"], bsdf.inputs["Base Color"])
        bump = nt.nodes.new("ShaderNodeBump"); bump.inputs["Strength"].default_value = 0.28; bump.inputs["Distance"].default_value = 0.08
        mixh = nt.nodes.new("ShaderNodeMixRGB"); mixh.blend_type = "ADD"; mixh.inputs["Fac"].default_value = 0.5
        nt.links.new(n1.outputs["Fac"], mixh.inputs["Color1"]); nt.links.new(n2.outputs["Fac"], mixh.inputs["Color2"])
        nt.links.new(mixh.outputs["Color"], bump.inputs["Height"]); nt.links.new(bump.outputs["Normal"], bsdf.inputs["Normal"])
        rr = nt.nodes.new("ShaderNodeMapRange"); rr.inputs["To Min"].default_value = 0.74; rr.inputs["To Max"].default_value = 0.93
        nt.links.new(n2.outputs["Fac"], rr.inputs["Value"]); nt.links.new(rr.outputs["Result"], bsdf.inputs["Roughness"])
    else:
        # sandstone paving slabs
        brick = nt.nodes.new("ShaderNodeTexBrick")
        brick.offset = 0.5; brick.offset_frequency = 2; brick.squash = 1.0; brick.squash_frequency = 2
        brick.inputs["Scale"].default_value = 1.35
        brick.inputs["Brick Width"].default_value = 1.25
        brick.inputs["Row Height"].default_value = 0.72
        brick.inputs["Mortar Size"].default_value = 0.035
        brick.inputs["Mortar Smooth"].default_value = 0.35
        brick.inputs["Bias"].default_value = 0.0
        nt.links.new(coord.outputs["Object"], brick.inputs["Vector"])
        brick.inputs["Color1"].default_value = hexcol("#C99A5D")
        brick.inputs["Color2"].default_value = hexcol("#DDB273")
        brick.inputs["Mortar"].default_value = hexcol("#7F5E3E")
        nw = nt.nodes.new("ShaderNodeTexNoise"); nw.inputs["Scale"].default_value = 13.0; nw.inputs["Detail"].default_value = 6.0
        nt.links.new(coord.outputs["Object"], nw.inputs["Vector"])
        mix = nt.nodes.new("ShaderNodeMixRGB"); mix.blend_type = "MULTIPLY"; mix.inputs["Fac"].default_value = 0.32
        nt.links.new(brick.outputs["Color"], mix.inputs["Color1"]); nt.links.new(nw.outputs["Color"], mix.inputs["Color2"])
        nt.links.new(mix.outputs["Color"], bsdf.inputs["Base Color"])
        bump = nt.nodes.new("ShaderNodeBump"); bump.inputs["Strength"].default_value = 0.55; bump.inputs["Distance"].default_value = 0.05
        nt.links.new(brick.outputs["Fac"], bump.inputs["Height"]); nt.links.new(bump.outputs["Normal"], bsdf.inputs["Normal"])
        rr = nt.nodes.new("ShaderNodeMapRange"); rr.inputs["To Min"].default_value = 0.7; rr.inputs["To Max"].default_value = 0.93
        nt.links.new(nw.outputs["Fac"], rr.inputs["Value"]); nt.links.new(rr.outputs["Result"], bsdf.inputs["Roughness"])
    body.data.materials.append(m)
    bake_pbr(body, f"ground_{kind}", size=1024, do_normal=True, samples=4)
    export_glb(f"ground_{kind}.glb", [body], animations=False)
    log("GROUND DONE", kind)


def build_plank_tile():
    reset(); _mat_cache.clear(); P = palette()
    parts = []
    xs = [-3.24 + i * 1.296 for i in range(6)]
    mats = [P["wood"], P["wood_d"], P["wood_l"], P["wood"], P["wood_l"], P["wood_d"]]
    for i, x in enumerate(xs):
        yoff = random.uniform(-0.035, 0.035)
        parts.append(cube(f"plank_{i}", (x, yoff, -0.09), (1.205, 3.93, 0.18), mats[i], rot=(0, 0, random.uniform(-0.025, 0.025)), bevel_w=0.035, bevel_seg=2))
        for ny in (-1.55, 1.55):
            parts.append(sphere("nail", (x + 0.42 * (1 if ny > 0 else -1), ny, 0.012), (0.045, 0.045, 0.02), P["iron"], segments=10, rings=6))
    for cy in (-1.35, 1.35):
        parts.append(cube("bearer", (0, cy, -0.26), (7.6, 0.24, 0.18), P["wood_d"], bevel_w=0.045, bevel_seg=2))
        for rx in (-3.5, 3.5):
            parts.append(limb("rope", (rx, cy - 0.2, -0.25), (rx, cy + 0.2, -0.25), 0.07, 0.07, P["trunk_d"], verts=8))
    j = joined(parts, "PlankTile", uv=True)
    export_glb("plank_tile.glb", [j], animations=False)
    log("PLANK TILE DONE")


# ============================================================================
# Foliage & rocks
# ============================================================================
def build_palm():
    reset(); _mat_cache.clear(); P = palette()
    pts = [Vector((0, 0, 0)), Vector((0.03, 0.02, 0.95)), Vector((0.10, 0.11, 1.9)), Vector((0.20, 0.28, 2.85)), Vector((0.24, 0.52, 3.65)), Vector((0.22, 0.72, 4.35))]
    radii = [0.29, 0.255, 0.225, 0.20, 0.175, 0.155]
    trunk_parts = []
    for i in range(len(pts) - 1):
        trunk_parts.append(limb(f"trunk_seg_{i}", pts[i], pts[i + 1], radii[i], radii[i + 1], P["trunk"] if i % 2 == 0 else P["trunk_d"], verts=16))
        trunk_parts.append(sphere(f"trunk_joint_{i}", pts[i], (radii[i] * 1.05, radii[i] * 1.05, radii[i] * 0.7), P["trunk_d"], segments=16, rings=8))
    for i, z in enumerate((0.9, 1.8, 2.7, 3.55)):
        trunk_parts.append(torus(f"trunk_ring_{i}", tuple(pts[i + 1]), radii[i + 1] * 1.14, 0.045, P["trunk_d"], major_seg=18, minor_seg=7))
    # exposed roots
    for k in range(5):
        a = k * 2 * math.pi / 5 + 0.3
        trunk_parts.append(limb(f"root_{k}", (0.0, 0.0, 0.22), (0.42 * math.cos(a), 0.42 * math.sin(a), -0.02), 0.12, 0.045, P["trunk_d"], verts=10))
    trunk = joined(trunk_parts, "Trunk", uv=True)
    # crown
    pivot = Vector((0.22, 0.72, 4.35))
    crown_parts = [sphere("crown_core", pivot + Vector((0, 0, -0.05)), (0.30, 0.30, 0.26), P["leaf3"], segments=16, rings=10)]
    leaves = [P["leaf1"], P["leaf2"], P["leaf3"], P["leaf1"], P["leaf2"], P["leaf1"], P["leaf2"], P["leaf3"], P["leaf1"], P["leaf2"]]
    for i in range(10):
        ang = i * 2 * math.pi / 10 + random.uniform(-0.12, 0.12)
        L = random.uniform(2.1, 2.7)
        arch = random.uniform(0.95, 1.45)
        droop = random.uniform(1.7, 2.15)
        crown_parts.append(frond_mesh(f"frond_{i}", pivot + Vector((0, 0, 0.06)), ang, L, random.uniform(0.62, 0.78), arch, droop, leaves[i], fold=0.22))
        # a second, shorter upright frond on top for volume
        if i % 2 == 0:
            crown_parts.append(frond_mesh(f"frond_top_{i}", pivot + Vector((0, 0, 0.10)), ang + 0.35, L * 0.68, 0.5, arch * 1.25, droop * 0.95, leaves[(i + 1) % len(leaves)], fold=0.24))
    for k, (dx, dy, dz) in enumerate(((0.2, 0.14, -0.24), (-0.18, 0.16, -0.27), (0.02, -0.22, -0.25))):
        crown_parts.append(sphere(f"coconut_{k}", pivot + Vector((dx, dy, dz)), (0.17, 0.17, 0.19), P["trunk_d"], segments=16, rings=10))
    crown = joined(crown_parts, "Crown", uv=True)
    set_origin(crown, pivot)
    export_glb("palm.glb", [trunk, crown], animations=False)
    log("PALM DONE")


def build_bush():
    reset(); _mat_cache.clear(); P = palette()
    parts = [sphere("bush_core", (0, 0, 0.16), (0.34, 0.34, 0.22), P["leaf3"], segments=16, rings=10)]
    mats = [P["leaf1"], P["leaf2"], P["leaf3"], P["leaf2"], P["leaf1"], P["leaf3"], P["leaf2"], P["leaf1"]]
    for i in range(8):
        ang = i * 2 * math.pi / 8 + (0.2 if i % 2 else 0)
        parts.append(frond_mesh(f"bush_leaf_{i}", (0, 0, 0.12), ang, 0.95 + 0.25 * math.sin(i * 1.7), 0.27, 0.48 + 0.1 * (i % 3), 0.92, mats[i], fold=0.3, segs=6))
    for k, (fx, fy) in enumerate(((0.18, 0.2), (-0.22, 0.12), (0.05, -0.24))):
        parts.append(sphere(f"flower_{k}", (fx, fy, 0.52), (0.065, 0.065, 0.055), P["orange"] if k != 1 else P["gold"], segments=10, rings=6))
    j = joined(parts, "Bush", uv=True)
    export_glb("bush.glb", [j], animations=False)
    log("BUSH DONE")


def build_rock(name, seed, scale=(1, 1, 0.8), moss=False):
    reset(); _mat_cache.clear(); P = palette()
    random.seed(seed)
    rng = random.Random(seed)
    parts = []
    for k, (ox, oy, oz, sc) in enumerate(((0, 0, 0, 1.0), (0.62, 0.18, 0.0, 0.58), (-0.45, 0.22, 0.0, 0.45))):
        bpy.ops.mesh.primitive_ico_sphere_add(subdivisions=2, radius=1.0)
        o = bpy.context.object; o.name = f"rock_{name}_{k}"
        sx, sy, sz = scale[0] * sc, scale[1] * sc * 0.82, scale[2] * sc * 0.72
        for v in o.data.vertices:
            p = v.co
            n = 1.0 + 0.16 * math.sin(p.x * 3.1 + seed + k) * math.cos(p.y * 2.7 + seed * 0.3) + 0.08 * math.sin(p.z * 4.3 + k * 1.7)
            v.co = Vector((p.x * sx * n + ox, p.y * sy * n + oy, max(-0.15 * sc, p.z * sz * n) + sz * 0.72 + 0.02))
        o.data.materials.append(P["rock"] if (k + seed) % 2 == 0 else P["rock_d"])
        shade(o, 70.0)
        parts.append(o)
        if moss and k == 0:
            for j in range(3):
                oxm = rng.uniform(-0.35, 0.35) * sx; oym = rng.uniform(-0.3, 0.3) * sy
                parts.append(sphere(f"moss_{j}", (oxm, oym, sz * 1.32), (0.23 * sc, 0.19 * sc, 0.06 * sc), P["leaf3"], segments=12, rings=6))
    j = joined(parts, name, uv=True)
    shift = -min(v.co.z for v in j.data.vertices)
    for v in j.data.vertices:
        v.co.z += shift
    export_glb(f"{name}.glb", [j], animations=False)
    log("ROCK DONE", name)


# ============================================================================
# Ruins props
# ============================================================================
def build_pillar():
    reset(); _mat_cache.clear(); P = palette(); parts = []
    parts.append(cube("plinth", (0, 0, 0.22), (1.55, 1.55, 0.44), P["sand_d"], bevel_w=0.07, bevel_seg=2))
    parts.append(cube("base2", (0, 0, 0.52), (1.28, 1.28, 0.22), P["sand"], bevel_w=0.06, bevel_seg=2))
    parts.append(cylinder("shaft", (0, 0, 2.2), 0.47, 3.0, P["sand"], verts=16, bevel_w=0.03))
    parts.append(torus("ring_low", (0, 0, 0.86), 0.50, 0.075, P["sand_d"], major_seg=20, minor_seg=8))
    parts.append(torus("band1", (0, 0, 2.0), 0.50, 0.085, P["teal"], major_seg=20, minor_seg=8))
    parts.append(torus("band2", (0, 0, 3.3), 0.50, 0.085, P["gold"], major_seg=20, minor_seg=8))
    parts.append(torus("ring_top", (0, 0, 3.62), 0.50, 0.075, P["sand_d"], major_seg=20, minor_seg=8))
    parts.append(cube("capital", (0, 0, 3.92), (1.34, 1.34, 0.30), P["sand"], bevel_w=0.07, bevel_seg=2))
    parts.append(cube("abacus", (0, 0, 4.14), (1.62, 1.62, 0.16), P["sand_d"], bevel_w=0.05, bevel_seg=2))
    # glyph tiles on shaft
    for k in range(4):
        a = k * math.pi / 2
        parts.append(cube(f"glyph_{k}", (0.455 * math.cos(a + math.pi / 4), 0.455 * math.sin(a + math.pi / 4), 2.66), (0.10, 0.36, 0.5), P["sand_dd"],
                          rot=(0, 0, a + math.pi / 4 + math.pi / 2), bevel_w=0.02))
        parts.append(cube(f"glyph_cap_{k}", (0.468 * math.cos(a + math.pi / 4), 0.468 * math.sin(a + math.pi / 4), 2.66), (0.055, 0.22, 0.12), P["orange"],
                          rot=(0, 0, a + math.pi / 4 + math.pi / 2), bevel_w=0.012))
    j = joined(parts, "Pillar", uv=True)
    export_glb("pillar.glb", [j], animations=False)
    log("PILLAR DONE")


def build_arch():
    reset(); _mat_cache.clear(); P = palette(); parts = []
    px = 4.85
    for sx in (-1, 1):
        parts.append(cube(f"arch_base_{sx}", (sx * px, 0, 0.42), (2.05, 1.95, 0.84), P["sand_d"], bevel_w=0.09, bevel_seg=2))
        parts.append(cube(f"arch_plinth_{sx}", (sx * px, 0, 1.15), (1.62, 1.55, 0.6), P["sand"], bevel_w=0.08, bevel_seg=2))
        parts.append(cube(f"arch_shaft_low_{sx}", (sx * px, 0, 2.55), (1.28, 1.24, 2.25), P["sand"], bevel_w=0.08, bevel_seg=2))
        parts.append(cube(f"arch_shaft_high_{sx}", (sx * px, 0, 4.35), (1.12, 1.10, 1.35), P["sand_d"], bevel_w=0.08, bevel_seg=2))
        parts.append(torus(f"arch_band_{sx}", (sx * px, 0, 3.62), 0.66, 0.09, P["teal"], scale=(1, 0.95, 1), major_seg=20, minor_seg=8))
        parts.append(torus(f"arch_band2_{sx}", (sx * px, 0, 3.22), 0.66, 0.055, P["gold"], scale=(1, 0.95, 1), major_seg=20, minor_seg=8))
        parts.append(cube(f"arch_capital_{sx}", (sx * px, 0, 5.18), (1.78, 1.72, 0.48), P["sand"], bevel_w=0.08, bevel_seg=2))
        # painted glyph panels on inner & front faces
        for gy, rot in ((0.64, 0), (-0.64, 0)):
            parts.append(cube(f"glyph_front_{sx}_{gy}", (sx * px, gy, 2.55), (0.34, 0.06, 0.86), P["sand_dd"], bevel_w=0.02))
            parts.append(cube(f"glyph_stripe_{sx}_{gy}", (sx * px, gy + 0.035 * (1 if gy > 0 else -1), 2.55), (0.20, 0.035, 0.52), P["orange"], bevel_w=0.012))
            parts.append(sphere(f"glyph_gem_{sx}_{gy}", (sx * px, gy + 0.04 * (1 if gy > 0 else -1), 2.86), (0.085, 0.03, 0.085), P["teal"], segments=12, rings=8))
        # vines
        parts.append(limb(f"vine_a_{sx}", (sx * (px - 0.66), 0.62, 4.9), (sx * (px - 0.72), 0.72, 3.4), 0.085, 0.06, P["leaf3"], verts=8))
        parts.append(limb(f"vine_b_{sx}", (sx * (px - 0.72), 0.72, 3.4), (sx * (px - 0.58), 0.7, 2.4), 0.06, 0.035, P["leaf1"], verts=8))
        for k in range(3):
            parts.append(sphere(f"vine_leaf_{sx}_{k}", (sx * (px - 0.6 - 0.06 * k), 0.72, 4.4 - k * 0.55), (0.22, 0.07, 0.13), P["leaf1"] if k % 2 else P["leaf2"],
                                rot=(0.2, 0, 0.5 * (1 if k % 2 else -1)), segments=12, rings=8))
    # lintel + stepped cap
    parts.append(cube("lintel", (0, 0, 6.1), (12.4, 1.72, 1.15), P["sand"], bevel_w=0.1, bevel_seg=2))
    parts.append(cube("lintel_paint", (0, 0, 6.1), (6.6, 0.10, 0.55), P["sand_dd"], bevel_w=0.03))
    parts.append(cube("lintel_cap", (0, 0, 6.95), (7.2, 1.5, 0.58), P["sand_d"], bevel_w=0.09, bevel_seg=2))
    parts.append(cube("lintel_top", (0, 0, 7.42), (3.6, 1.2, 0.42), P["sand"], bevel_w=0.08, bevel_seg=2))
    # central sun disc (both faces)
    for sgn in (1, -1):
        parts.append(cylinder(f"sun_disc_{sgn}", (0, sgn * 0.72, 6.88), 0.82, 0.20, P["gold"], rot=(math.radians(-90 if sgn > 0 else 90), 0, 0), verts=26, bevel_w=0.03))
        parts.append(cylinder(f"sun_inner_{sgn}", (0, sgn * 0.84, 6.88), 0.46, 0.10, P["orange"], rot=(math.radians(-90 if sgn > 0 else 90), 0, 0), verts=22, bevel_w=0.02))
        parts.append(sphere(f"sun_core_{sgn}", (0, sgn * 0.90, 6.88), (0.22, 0.08, 0.22), P["teal"], segments=16, rings=10))
        for k in range(12):
            a = k * math.pi / 6
            x = 1.18 * math.cos(a); z = 6.88 + 1.18 * math.sin(a)
            parts.append(cone(f"sun_ray_{sgn}_{k}", (x, sgn * 0.80, z), 0.13, 0.015, 0.42, P["orange"],
                              rot=(0, math.radians(90) - a, 0), verts=10))
    j = joined(parts, "ArchRuin", uv=True)
    export_glb("arch_ruin.glb", [j], animations=False)
    log("ARCH RUIN DONE")


def build_totem():
    reset(); _mat_cache.clear(); P = palette(); parts = []
    wood = mat("totem_wood", "#8C4D2C", roughness=0.62)
    wood_d = mat("totem_wood_d", "#5A2F1C", roughness=0.66)
    glow = mat("totem_glow", "#7DF7FF", emission="#4DEEFF", emission_strength=2.6, roughness=0.2)
    magenta = mat("totem_magenta", "#C23B8A", roughness=0.5)
    # stepped base
    parts.append(cylinder("base1", (0, 0, 0.25), 1.05, 0.5, P["sand_d"], verts=10, bevel_w=0.08))
    parts.append(cylinder("base2", (0, 0, 0.62), 0.86, 0.30, P["sand"], verts=10, bevel_w=0.07))
    parts.append(cube("body_low", (0, 0, 1.22), (1.08, 0.95, 0.92), wood_d, bevel_w=0.12, bevel_seg=3))
    parts.append(cube("paint_low", (0, 0, 1.22), (1.10, 0.97, 0.28), P["teal"], bevel_w=0.04, bevel_seg=2))
    for k in range(4):
        parts.append(sphere("stud", (0.52 * (1 if k % 2 else -1), 0.50 * (1 if k < 2 else -1), 1.22), (0.095, 0.095, 0.095), P["gold"], segments=12, rings=8))
    parts.append(cube("face", (0, 0.05, 2.02), (1.16, 0.86, 0.86), wood, bevel_w=0.12, bevel_seg=3))
    # brow + eyes + nose + mouth
    parts.append(cube("brow", (0, 0.46, 2.30), (1.0, 0.12, 0.14), wood_d, bevel_w=0.05, bevel_seg=2))
    for sx in (-1, 1):
        parts.append(sphere(f"eye_socket_{sx}", (sx * 0.27, 0.45, 2.13), (0.21, 0.07, 0.15), P["dark"], segments=18, rings=10))
        parts.append(sphere(f"eye_{sx}", (sx * 0.25, 0.50, 2.13), (0.105, 0.04, 0.075), glow, segments=16, rings=10))
        parts.append(cube(f"eye_brow_{sx}", (sx * 0.27, 0.50, 2.28), (0.34, 0.08, 0.075), P["orange"], rot=(0, sx * math.radians(-16), 0), bevel_w=0.025, bevel_seg=2))
        parts.append(cube(f"cheek_{sx}", (sx * 0.44, 0.47, 1.93), (0.11, 0.05, 0.30), magenta, bevel_w=0.025, bevel_seg=2))
    parts.append(limb("nose", (0, 0.46, 2.06), (0, 0.66, 1.88), 0.10, 0.14, wood_d, verts=12))
    parts.append(sphere("nose_tip", (0, 0.67, 1.86), (0.16, 0.10, 0.09), wood, segments=16, rings=10))
    parts.append(cube("mouth", (0, 0.45, 1.73), (0.64, 0.11, 0.17), P["dark"], bevel_w=0.04, bevel_seg=2))
    for k in range(5):
        parts.append(cube(f"tooth_{k}", (-0.24 + k * 0.12, 0.505, 1.73), (0.085, 0.05, 0.14), P["cream"], bevel_w=0.018, bevel_seg=2))
    # headdress: winged sun
    parts.append(cube("crown_band", (0, 0.03, 2.58), (1.28, 0.94, 0.26), P["teal"], bevel_w=0.07, bevel_seg=2))
    parts.append(cylinder("crown_sun", (0, 0.12, 2.98), 0.40, 0.22, P["gold"], rot=(math.radians(90), 0, 0), verts=24, bevel_w=0.035))
    parts.append(sphere("crown_core", (0, 0.25, 2.98), (0.19, 0.10, 0.19), P["orange"], segments=18, rings=10))
    for sx in (-1, 1):
        for k in range(3):
            ang = math.radians(24 + k * 26)
            col = [P["orange"], P["teal"], P["gold"]][k]
            parts.append(sphere(f"wing_{sx}_{k}", (sx * (0.66 + k * 0.30), 0.02, 2.86 + 0.22 * math.sin(ang) - k * 0.11), (0.44 - k * 0.06, 0.075, 0.16 - k * 0.02),
                                col, segments=16, rings=9, rot=(0, sx * (0.25 + k * 0.28), 0)))
        parts.append(sphere(f"wing_knob_{sx}", (sx * 0.62, 0.02, 2.9), (0.13, 0.13, 0.13), P["gold"], segments=14, rings=8))
    # rays
    for k in range(7):
        a = math.radians(20 + k * 23.3)
        parts.append(cone(f"ray_{k}", (0.58 * math.cos(a), 0.12, 2.98 + 0.58 * math.sin(a)), 0.075, 0.012, 0.34, P["gold"],
                          rot=(0, math.radians(90) - a, 0), verts=10))
    j = joined(parts, "SunTotem", uv=True)
    export_glb("totem.glb", [j], animations=False)
    log("TOTEM DONE")


def build_torch():
    reset(); _mat_cache.clear(); P = palette(); parts = []
    parts.append(cylinder("torch_base", (0, 0, 0.12), 0.38, 0.24, P["sand_d"], verts=10, bevel_w=0.05))
    parts.append(cylinder("torch_base2", (0, 0, 0.30), 0.27, 0.18, P["sand"], verts=10, bevel_w=0.035))
    parts.append(cylinder("torch_stem", (0, 0, 0.95), 0.10, 1.15, P["iron"], verts=12, bevel_w=0.03))
    for z in (0.55, 1.1, 1.42):
        parts.append(torus(f"torch_ring_{z}", (0, 0, z), 0.135, 0.035, P["gold"], major_seg=16, minor_seg=7))
    parts.append(cone("torch_bowl", (0, 0, 1.64), 0.16, 0.40, 0.34, P["iron_d"], verts=16, bevel_w=0.04))
    parts.append(cylinder("torch_rim", (0, 0, 1.82), 0.43, 0.07, P["gold"], verts=20, bevel_w=0.025))
    ember = mat("torch_ember", "#FF8A1F", emission="#FF6A0A", emission_strength=2.8, roughness=0.3)
    parts.append(sphere("torch_coals", (0, 0, 1.86), (0.34, 0.34, 0.10), ember, segments=18, rings=10))
    j = joined(parts, "Torch", uv=True)
    export_glb("torch.glb", [j], animations=False)
    log("TORCH DONE")


def build_barrel():
    reset(); _mat_cache.clear(); P = palette(); parts = []
    parts.append(sphere("barrel_body", (0, 0, 0.52), (0.44, 0.44, 0.52), P["wood"], segments=22, rings=14))
    parts.append(cylinder("barrel_lid", (0, 0, 1.02), 0.36, 0.07, P["wood_l"], verts=20, bevel_w=0.025))
    parts.append(cylinder("barrel_bottom", (0, 0, 0.02), 0.36, 0.05, P["wood_d"], verts=20, bevel_w=0.02))
    for z, r in ((0.23, 0.40), (0.52, 0.445), (0.81, 0.40)):
        parts.append(torus(f"barrel_band_{z}", (0, 0, z), r, 0.035, P["iron"], major_seg=22, minor_seg=8))
    parts.append(sphere("barrel_mark", (0, 0.445, 0.52), (0.12, 0.03, 0.12), P["gold"], segments=14, rings=8))
    for k in range(8):
        a = k * math.pi / 4 + 0.2
        parts.append(cube(f"stave_line_{k}", (0.425 * math.cos(a), 0.425 * math.sin(a), 0.52), (0.035, 0.035, 0.86), P["wood_d"],
                          rot=(0, 0, a), bevel_w=0.012))
    j = joined(parts, "Barrel", uv=True)
    export_glb("barrel.glb", [j], animations=False)
    log("BARREL DONE")


# ============================================================================
# Warp portal, Nitro switch
# ============================================================================
def build_warp_portal():
    reset(); _mat_cache.clear(); P = palette(); parts = []
    # base platform & steps
    parts.append(cube("portal_base", (0, 0, 0.13), (4.9, 1.7, 0.26), P["sand_d"], bevel_w=0.07, bevel_seg=2))
    parts.append(cube("portal_step", (0, 0.5, 0.30), (4.0, 0.9, 0.16), P["sand"], bevel_w=0.05, bevel_seg=2))
    # side pylons
    for sx in (-1, 1):
        parts.append(cube(f"pylon_{sx}", (sx * 2.05, 0, 1.85), (0.62, 0.9, 3.1), P["sand"], bevel_w=0.09, bevel_seg=2))
        parts.append(cube(f"pylon_cap_{sx}", (sx * 2.05, 0, 3.46), (0.86, 1.06, 0.24), P["sand_d"], bevel_w=0.07, bevel_seg=2))
        parts.append(cube(f"pylon_paint_{sx}", (sx * 2.05, 0.465, 2.4), (0.36, 0.05, 0.85), P["teal"], bevel_w=0.02))
        parts.append(sphere(f"pylon_gem_{sx}", (sx * 2.05, 0.505, 2.4), (0.13, 0.04, 0.13), P["gold"], segments=16, rings=10))
        parts.append(cone(f"pylon_spike_{sx}", (sx * 2.05, 0, 3.82), 0.25, 0.03, 0.52, P["gold"], verts=12, bevel_w=0.03))
    # the great ring, axis along Y
    ring_c = Vector((0, 0, 2.16)); R = 1.55
    parts.append(torus("portal_ring", tuple(ring_c), R, 0.25, P["sand"], rot=(math.radians(90), 0, 0), major_seg=40, minor_seg=12))
    parts.append(torus("portal_ring_trim1", (0, -0.05, 2.16), R, 0.09, P["teal"], rot=(math.radians(90), 0, 0), major_seg=40, minor_seg=8))
    parts.append(torus("portal_ring_trim2", (0, 0.08, 2.16), R + 0.22, 0.075, P["gold"], rot=(math.radians(90), 0, 0), major_seg=40, minor_seg=8))
    # guardian wedges / rays around the ring
    cols = [P["gold"], P["teal"], P["orange"], P["gold"], P["teal"], P["orange"], P["gold"], P["teal"], P["orange"], P["gold"]]
    for k in range(10):
        a = math.radians(18 + k * 36)
        x = (R + 0.12) * math.cos(a); z = 2.16 + (R + 0.12) * math.sin(a)
        parts.append(cone(f"portal_ray_{k}", (x, 0, z), 0.17, 0.02, 0.52, cols[k], rot=(0, math.radians(90) - a, 0), verts=10, bevel_w=0.025))
        x2 = (R - 0.20) * math.cos(a + math.radians(18)); z2 = 2.16 + (R - 0.20) * math.sin(a + math.radians(18))
        parts.append(sphere(f"portal_stud_{k}", (x2, 0.22, z2), (0.11, 0.055, 0.11), P["cream"], segments=12, rings=8))
    # keystone + side wings
    parts.append(cylinder("keystone", (0, 0, 4.05), 0.34, 0.62, P["gold"], rot=(math.radians(90), 0, 0), verts=22, bevel_w=0.05))
    parts.append(sphere("keystone_core", (0, 0.28, 4.05), (0.15, 0.10, 0.20), P["teal"], segments=16, rings=10))
    for sx in (-1, 1):
        for k in range(3):
            col = [P["teal"], P["gold"], P["orange"]][k]
            parts.append(sphere(f"portal_wing_{sx}_{k}", (sx * (2.52 + k * 0.26), 0, 3.25 - k * 0.14), (0.36 - k * 0.05, 0.07, 0.14 - k * 0.02),
                                col, segments=14, rings=9, rot=(0, sx * (0.2 + k * 0.3), 0)))
    j = joined(parts, "WarpPortal", uv=True)
    export_glb("warp_portal.glb", [j], animations=False)
    log("WARP PORTAL DONE")


ROT_FRONT = (math.radians(90), 0, math.radians(180))
ROT_BACK = (math.radians(90), 0, 0)


def build_nitro_switch():
    reset(); _mat_cache.clear(); P = palette(); parts = []
    parts.append(cube("sw_base", (0, 0, 0.12), (1.55, 1.3, 0.24), P["sand_d"], bevel_w=0.06, bevel_seg=2))
    parts.append(cube("sw_base2", (0, 0, 0.36), (1.15, 1.0, 0.24), P["sand"], bevel_w=0.06, bevel_seg=2))
    parts.append(cube("sw_body", (0, 0, 0.92), (0.82, 0.66, 0.92), P["iron"], bevel_w=0.09, bevel_seg=3))
    parts.append(cube("sw_panel_f", (0, 0.335, 0.92), (0.58, 0.05, 0.58), P["sand_d"], bevel_w=0.04, bevel_seg=2))
    parts.append(cube("sw_panel_b", (0, -0.335, 0.92), (0.58, 0.05, 0.58), P["sand_d"], bevel_w=0.04, bevel_seg=2))
    parts.append(text_mesh("sw_txt_f", "NITRO", (0, 0.37, 0.92), ROT_FRONT, 0.19, P["dark"], extrude=0.018))
    parts.append(text_mesh("sw_txt_b", "NITRO", (0, -0.37, 0.92), ROT_BACK, 0.19, P["dark"], extrude=0.018))
    parts.append(torus("sw_collar", (0, 0, 1.38), 0.25, 0.075, P["gold"], scale=(1.0, 0.82, 1.0), major_seg=24, minor_seg=9))
    parts.append(cube("sw_top", (0, 0, 1.42), (0.52, 0.42, 0.14), P["iron_d"], bevel_w=0.04, bevel_seg=2))
    for sx in (-1, 1):
        for k in range(3):
            parts.append(sphere("sw_rivet", (sx * 0.29, 0.36, 0.68 + k * 0.24), (0.045, 0.03, 0.045), P["gold"], segments=10, rings=6))
        parts.append(cube(f"sw_side_pipe_{sx}", (sx * 0.46, 0, 0.9), (0.14, 0.32, 0.8), P["iron_d"], bevel_w=0.035, bevel_seg=2))
    body = joined(parts, "SwitchBody", uv=True)

    # lever (pivot object so the engine can rotate it)
    pivot = Vector((0, 0, 1.45))
    lp = []
    lp.append(limb("lever_arm", pivot, pivot + Vector((0, -0.16, 0.62)), 0.07, 0.052, P["iron_l"], verts=12))
    lp.append(sphere("lever_joint", pivot, (0.13, 0.13, 0.13), P["gold"], segments=16, rings=10))
    lp.append(sphere("lever_grip", pivot + Vector((0, -0.17, 0.68)), (0.15, 0.16, 0.15), P["orange"], segments=20, rings=12))
    lp.append(torus("lever_grip_ring", pivot + Vector((0, -0.16, 0.60)), 0.10, 0.035, P["gold"], major_seg=18, minor_seg=7))
    lever = joined(lp, "Lever", uv=True)
    set_origin(lever, pivot)

    lamp_mat = mat("sw_lamp_red", "#FF4433", emission="#FF2A1A", emission_strength=3.0, roughness=0.2)
    lamp = sphere("Lamp", (0, 0.30, 1.52), (0.135, 0.135, 0.135), lamp_mat, segments=20, rings=12)
    export_glb("nitro_switch.glb", [body, lever, lamp], animations=False)
    log("NITRO SWITCH DONE")


# ============================================================================
# The Gloom Engine (cutscene/title centerpiece)
# ============================================================================
def build_gloom_engine():
    reset(); _mat_cache.clear(); P = palette(); parts = []
    purple = mat("ge_purple", "#5B2B8E", roughness=0.5)
    purple_d = mat("ge_purple_d", "#32204E", roughness=0.55)
    glow = mat("ge_glow", "#B45CFF", emission="#9A3DFF", emission_strength=3.0, roughness=0.2)
    glass = mat("ge_glass", "#BFF4FF", alpha=0.24, roughness=0.05, metallic=0.0)
    amber = mat("ge_amber", "#FFB347", emission="#FF9A1F", emission_strength=2.2, roughness=0.2)
    emerald = mat("ge_emerald", "#3DFFC0", emission="#20F0A8", emission_strength=2.2, roughness=0.2)
    gold_orb = mat("ge_gold_orb", "#FFD95A", emission="#FFC21F", emission_strength=2.3, roughness=0.2)

    # dais
    parts.append(cylinder("dais1", (0, 0, 0.16), 2.55, 0.32, P["iron_d"], verts=12, bevel_w=0.06))
    parts.append(cylinder("dais2", (0, 0, 0.43), 2.05, 0.26, P["iron"], verts=12, bevel_w=0.06))
    parts.append(torus("dais_trim", (0, 0, 0.58), 2.05, 0.075, P["gold"], major_seg=36, minor_seg=8))
    # boiler
    parts.append(cylinder("boiler", (0, 0, 1.55), 0.95, 1.7, P["iron"], verts=24, bevel_w=0.08))
    for z in (0.85, 1.55, 2.25):
        parts.append(torus(f"boiler_band_{z}", (0, 0, z), 0.97, 0.075, P["gold"], major_seg=28, minor_seg=8))
    parts.append(sphere("boiler_dome", (0, 0, 2.42), (0.84, 0.84, 0.5), purple_d, segments=24, rings=12))
    parts.append(cylinder("boiler_collar", (0, 0, 2.72), 0.42, 0.22, P["gold"], verts=20, bevel_w=0.05))
    # antenna & storm orb
    parts.append(limb("antenna", (0, 0, 2.8), (0, 0, 3.55), 0.075, 0.045, P["iron_l"], verts=12))
    parts.append(torus("antenna_coil1", (0, 0, 3.05), 0.17, 0.04, P["gold"], major_seg=20, minor_seg=7))
    parts.append(torus("antenna_coil2", (0, 0, 3.25), 0.12, 0.035, P["teal"], major_seg=20, minor_seg=7))
    parts.append(sphere("antenna_orb", (0, 0, 3.72), (0.27, 0.27, 0.27), glow, segments=22, rings=14))
    # the great eye (front +Y)
    parts.append(cylinder("eye_socket", (0, 0.90, 1.82), 0.46, 0.22, P["dark"], rot=(math.radians(-90), 0, 0), verts=24, bevel_w=0.04))
    parts.append(torus("eye_ring", (0, 1.03, 1.82), 0.44, 0.075, P["gold"], rot=(math.radians(90), 0, 0), major_seg=28, minor_seg=9))
    parts.append(sphere("eye_ball", (0, 1.04, 1.82), (0.32, 0.12, 0.32), glow, segments=22, rings=12))
    parts.append(sphere("eye_pupil", (0, 1.14, 1.82), (0.075, 0.055, 0.24), P["dark"], segments=16, rings=10))
    # brow armor
    parts.append(cube("brow_armor", (0, 0.92, 2.27), (1.25, 0.25, 0.16), purple_d, rot=(math.radians(-16), 0, 0), bevel_w=0.06, bevel_seg=2))
    # side pipes
    for sx in (-1, 1):
        parts.append(limb(f"manifold_{sx}", (sx * 0.86, 0.0, 1.28), (sx * 1.38, 0.0, 1.28), 0.11, 0.11, P["gold"], verts=12))
        parts.append(sphere(f"manifold_joint_{sx}", (sx * 1.4, 0.0, 1.28), (0.16, 0.16, 0.16), P["iron_l"], segments=14, rings=8))
        parts.append(limb(f"manifold_up_{sx}", (sx * 1.4, 0.0, 1.28), (sx * 1.4, 0.55, 1.8), 0.085, 0.075, P["iron_l"], verts=10))
        parts.append(limb(f"exhaust_{sx}", (sx * 0.62, -0.62, 2.52), (sx * 0.88, -0.82, 3.35), 0.16, 0.13, P["iron_d"], verts=14))
        parts.append(torus(f"exhaust_ring_{sx}", (sx * 0.845, -0.795, 3.22), 0.145, 0.045, P["gold"], major_seg=18, minor_seg=7))
        parts.append(sphere(f"exhaust_ember_{sx}", (sx * 0.89, -0.83, 3.38), (0.12, 0.12, 0.07), glow, segments=14, rings=8))
    # three jar pedestals along the front arc
    jars = [("Amber", -0.85, 2.15, amber), ("Emerald", 0.0, 2.42, emerald), ("Gold", 0.85, 2.15, gold_orb)]
    glass_parts = []
    for nm, jx, jy, orbmat in jars:
        parts.append(cylinder(f"jar_ped_{nm}", (jx, jy, 0.28), 0.40, 0.56, P["sand_d"], verts=12, bevel_w=0.06))
        parts.append(cylinder(f"jar_ped_top_{nm}", (jx, jy, 0.62), 0.33, 0.12, P["gold"], verts=16, bevel_w=0.035))
        parts.append(cylinder(f"jar_bottom_{nm}", (jx, jy, 0.74), 0.34, 0.14, P["gold"], verts=20, bevel_w=0.04))
        parts.append(cylinder(f"jar_top_{nm}", (jx, jy, 1.86), 0.36, 0.16, P["gold"], verts=20, bevel_w=0.045))
        parts.append(sphere(f"jar_finial_{nm}", (jx, jy, 2.0), (0.12, 0.12, 0.12), P["gold"], segments=14, rings=8))
        # connecting pipe back to boiler
        parts.append(limb(f"jar_pipe_{nm}", (jx, jy - 0.15, 1.5), (jx * 0.45, 0.35, 1.9), 0.07, 0.075, P["gold"], verts=10))
        # glass shell and orb are exported as named objects
        glass_parts.append((nm, jx, jy, orbmat))

    # gears (left/right of eye, facing +Y), joined & pivoted
    gear_nodes = []
    for nm, gx, gz, rad, teeth in (("GearBig", -1.02, 1.42, 0.40, 10), ("GearSmall", 1.02, 1.46, 0.28, 8)):
        gp = [torus(f"{nm}_rim", (gx, 0.92, gz), rad, 0.075, P["gold"], rot=(math.radians(90), 0, 0), major_seg=24, minor_seg=8)]
        gp.append(cylinder(f"{nm}_hub", (gx, 0.93, gz), rad * 0.28, 0.10, P["iron_l"], rot=(math.radians(-90), 0, 0), verts=14, bevel_w=0.02))
        for k in range(4):
            gp.append(cube(f"{nm}_spoke_{k}", (gx, 0.94, gz), (rad * 1.75, 0.06, 0.075), P["gold"], rot=(0, k * math.pi / 4, 0), bevel_w=0.02, bevel_seg=2))
        for k in range(teeth):
            a = k * 2 * math.pi / teeth
            gp.append(cube(f"{nm}_tooth_{k}", (gx + (rad + 0.10) * math.cos(a), 0.92, gz + (rad + 0.10) * math.sin(a)), (0.13, 0.105, 0.15), P["gold"],
                           rot=(0, -a, 0), bevel_w=0.025, bevel_seg=2))
        g = joined(gp, nm)
        set_origin(g, (gx, 0.93, gz))
        gear_nodes.append(g)

    body = joined(parts, "GloomEngineBody", uv=True)
    out_objs = [body] + gear_nodes
    for g in gear_nodes:
        out_objs.append(g)
    for nm, jx, jy, orbmat in glass_parts:
        shell = cylinder(f"Glass{nm}", (jx, jy, 1.30), 0.31, 1.02, glass, verts=20, bevel_w=0.0)
        shade(shell, 180.0)
        orb = sphere(f"Orb{nm}", (jx, jy, 1.28), (0.21, 0.21, 0.24), orbmat, segments=20, rings=12)
        out_objs += [shell, orb]
    export_glb("gloom_engine.glb", out_objs, animations=False)
    log("GLOOM ENGINE DONE")


if __name__ == "__main__":
    which = sys.argv[sys.argv.index("--") + 1:] if "--" in sys.argv else ["grounds", "plank", "palm", "bush", "rocks", "pillar", "arch", "totem", "torch", "barrel", "portal", "switch", "engine"]
    fns = {
        "grounds": lambda: (build_ground("beach"), build_ground("ruins")),
        "plank": build_plank_tile, "palm": build_palm, "bush": build_bush,
        "rocks": lambda: (build_rock("rock_a", 3, (1.05, 0.9, 0.85), True), build_rock("rock_b", 11, (0.75, 0.7, 0.7), False), build_rock("rock_c", 23, (1.6, 1.3, 1.25), True)),
        "pillar": build_pillar, "arch": build_arch, "totem": build_totem, "torch": build_torch, "barrel": build_barrel,
        "portal": build_warp_portal, "switch": build_nitro_switch, "engine": build_gloom_engine,
    }
    only = [w for w in which if w != "grounds"]
    if "grounds" in which:
        build_ground("beach"); build_ground("ruins")
    for w in only:
        log("=== BUILD", w, "===")
        fns[w]()
    log("ENV DONE")
