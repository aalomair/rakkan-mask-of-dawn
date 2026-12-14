"""Shared Blender helpers for the Rakkan asset pipeline (Blender 5.0, headless)."""
import math
import os
import random

import bpy
from mathutils import Vector, Euler

ROOT = os.path.abspath(os.path.join(os.path.dirname(__file__), "..", ".."))
MODELS = os.path.join(ROOT, "assets", "models")
TEXTURES = os.path.join(ROOT, "assets", "textures")
os.makedirs(MODELS, exist_ok=True)
os.makedirs(TEXTURES, exist_ok=True)


def log(*a):
    print("[rakkan-blender]", *a, flush=True)


def srgb(c):
    return c / 12.92 if c <= 0.04045 else ((c + 0.055) / 1.055) ** 2.4


def hexcol(h, a=1.0):
    h = h.lstrip("#")
    r, g, b = (int(h[i:i + 2], 16) / 255.0 for i in (0, 2, 4))
    return (srgb(r), srgb(g), srgb(b), a)


def reset():
    bpy.ops.wm.read_factory_settings(use_empty=True)
    for b in (bpy.data.meshes, bpy.data.materials, bpy.data.images, bpy.data.armatures, bpy.data.actions):
        for x in list(b):
            if x.users == 0:
                b.remove(x)


def _activate(obj):
    if bpy.context.object and bpy.context.object.mode != "OBJECT":
        bpy.ops.object.mode_set(mode="OBJECT")
    bpy.ops.object.select_all(action="DESELECT")
    obj.select_set(True)
    bpy.context.view_layer.objects.active = obj


def apply_transforms(obj, loc=True, rot=True, scale=True):
    _activate(obj)
    bpy.ops.object.transform_apply(location=loc, rotation=rot, scale=scale)


def shade(obj, angle=38.0, smooth=True):
    """Smooth shading with sharp edges above `angle` degrees (works on Blender 4.1+/5)."""
    if not smooth:
        for p in obj.data.polygons:
            p.use_smooth = False
        return
    for p in obj.data.polygons:
        p.use_smooth = True
    try:
        obj.data.set_sharp_from_angle(angle=math.radians(angle))
    except Exception:
        pass


_mat_cache = {}


def mat(name, color, metallic=0.0, roughness=0.55, emission=None, emission_strength=0.0, alpha=1.0):
    """Create (or reuse) a Principled material. color/emission are sRGB hex strings or RGBA tuples."""
    if name in _mat_cache:
        return _mat_cache[name]
    m = bpy.data.materials.new(name)
    m.use_nodes = True
    bsdf = m.node_tree.nodes.get("Principled BSDF")
    rgba = hexcol(color, alpha) if isinstance(color, str) else color
    bsdf.inputs["Base Color"].default_value = rgba
    bsdf.inputs["Metallic"].default_value = metallic
    bsdf.inputs["Roughness"].default_value = roughness
    bsdf.inputs["Alpha"].default_value = alpha
    if emission is not None:
        ergba = hexcol(emission) if isinstance(emission, str) else emission
        bsdf.inputs["Emission Color"].default_value = ergba
        bsdf.inputs["Emission Strength"].default_value = emission_strength
    m.diffuse_color = rgba
    if alpha < 1.0:
        try:
            m.surface_render_method = "BLENDED"
        except Exception:
            pass
    _mat_cache[name] = m
    return m


def _finish(obj, material, loc=None, rot=None, scale=None, bevel_w=None, bevel_seg=2, smooth_angle=38.0, apply=True):
    if loc is not None:
        obj.location = loc
    if rot is not None:
        obj.rotation_euler = Euler(rot, "XYZ")
    if scale is not None:
        obj.scale = scale
    if apply:
        apply_transforms(obj)
    if material is not None:
        obj.data.materials.append(material)
    if bevel_w and bevel_w > 0:
        mod = obj.modifiers.new("Bevel", "BEVEL")
        mod.width = bevel_w
        mod.segments = bevel_seg
        mod.limit_method = "ANGLE"
        mod.angle_limit = math.radians(35)
        mod.miter_outer = "MITER_ARC"
        _activate(obj)
        bpy.ops.object.modifier_apply(modifier=mod.name)
    shade(obj, smooth_angle)
    return obj


def cube(name, loc, scale, material, rot=(0, 0, 0), bevel_w=0.05, bevel_seg=2, smooth_angle=38.0):
    bpy.ops.mesh.primitive_cube_add(size=1.0)
    obj = bpy.context.object
    obj.name = name
    return _finish(obj, material, loc, rot, scale, bevel_w, bevel_seg, smooth_angle)


def sphere(name, loc, scale, material, segments=24, rings=14, rot=(0, 0, 0)):
    bpy.ops.mesh.primitive_uv_sphere_add(segments=segments, ring_count=rings, radius=1.0)
    obj = bpy.context.object
    obj.name = name
    return _finish(obj, material, loc, rot, scale, None, 2, 180.0)


def ico(name, loc, scale, material, subdiv=2, rot=(0, 0, 0), smooth_angle=180.0):
    bpy.ops.mesh.primitive_ico_sphere_add(subdivisions=subdiv, radius=1.0)
    obj = bpy.context.object
    obj.name = name
    return _finish(obj, material, loc, rot, scale, None, 2, smooth_angle)


def cylinder(name, loc, radius, depth, material, rot=(0, 0, 0), scale=(1, 1, 1), verts=20, bevel_w=0.04, radius2=None):
    if radius2 is None:
        bpy.ops.mesh.primitive_cylinder_add(vertices=verts, radius=radius, depth=depth)
    else:
        bpy.ops.mesh.primitive_cone_add(vertices=verts, radius1=radius, radius2=radius2, depth=depth)
    obj = bpy.context.object
    obj.name = name
    return _finish(obj, material, loc, rot, scale, bevel_w, 2, 50.0)


def limb(name, p1, p2, r1, r2, material, verts=14, bevel_w=0.0):
    p1 = Vector(p1)
    p2 = Vector(p2)
    d = p2 - p1
    length = d.length
    if length < 1e-5:
        return None
    bpy.ops.mesh.primitive_cone_add(vertices=verts, radius1=r1, radius2=r2, depth=length)
    obj = bpy.context.object
    obj.name = name
    obj.rotation_mode = "QUATERNION"
    obj.rotation_quaternion = Vector((0, 0, 1)).rotation_difference(d.normalized())
    obj.location = (p1 + p2) * 0.5
    bpy.ops.object.transform_apply(location=True, rotation=True, scale=True)
    if material is not None:
        obj.data.materials.append(material)
    if bevel_w > 0:
        mod = obj.modifiers.new("Bevel", "BEVEL")
        mod.width = bevel_w
        mod.segments = 2
        mod.limit_method = "ANGLE"
        mod.angle_limit = math.radians(35)
        _activate(obj)
        bpy.ops.object.modifier_apply(modifier=mod.name)
    shade(obj, 55.0)
    return obj


def torus(name, loc, major, minor, material, rot=(0, 0, 0), scale=(1, 1, 1), major_seg=28, minor_seg=10):
    bpy.ops.mesh.primitive_torus_add(major_radius=major, minor_radius=minor, major_segments=major_seg, minor_segments=minor_seg)
    obj = bpy.context.object
    obj.name = name
    return _finish(obj, material, loc, rot, scale, None, 2, 180.0)


def cone(name, loc, r1, r2, depth, material, rot=(0, 0, 0), scale=(1, 1, 1), verts=16, bevel_w=0.0):
    bpy.ops.mesh.primitive_cone_add(vertices=verts, radius1=r1, radius2=r2, depth=depth)
    obj = bpy.context.object
    obj.name = name
    return _finish(obj, material, loc, rot, scale, bevel_w, 2, 50.0)


def plane(name, loc, scale, material, rot=(0, 0, 0), subdiv=0):
    bpy.ops.mesh.primitive_plane_add(size=1.0)
    obj = bpy.context.object
    obj.name = name
    obj.location = loc
    obj.rotation_euler = Euler(rot, "XYZ")
    obj.scale = scale
    apply_transforms(obj)
    if subdiv:
        _activate(obj)
        bpy.ops.object.mode_set(mode="EDIT")
        bpy.ops.mesh.select_all(action="SELECT")
        bpy.ops.mesh.subdivide(number_cuts=subdiv)
        bpy.ops.object.mode_set(mode="OBJECT")
    if material:
        obj.data.materials.append(material)
    shade(obj, 60.0)
    return obj


def text_mesh(name, text, loc, rot, size, material, extrude=0.012, align_x="CENTER", align_y="CENTER"):
    bpy.ops.object.text_add(location=loc, rotation=rot)
    obj = bpy.context.object
    obj.name = name
    d = obj.data
    d.body = text
    d.size = size
    d.extrude = extrude
    d.align_x = align_x
    d.align_y = align_y
    d.space_character = 1.0
    bpy.ops.object.convert(target="MESH")
    obj = bpy.context.object
    bpy.context.view_layer.update()
    obj.data.materials.clear()
    obj.data.materials.append(material)
    return obj


def uv_unwrap(obj, angle=66.0, margin=0.02):
    _activate(obj)
    if obj.type != "MESH":
        return
    bpy.ops.object.mode_set(mode="EDIT")
    bpy.ops.mesh.select_all(action="SELECT")
    try:
        bpy.ops.uv.smart_project(angle_limit=math.radians(angle), island_margin=margin)
    except Exception as e:
        log("uv smart_project failed on", obj.name, e)
    bpy.ops.object.mode_set(mode="OBJECT")


def join_objects(objs, name):
    """Join mesh objects into one; returns joined object (world-space applied)."""
    objs = [o for o in objs if o is not None]
    for o in objs:
        _activate(o)
        bpy.ops.object.transform_apply(location=True, rotation=True, scale=True)
    bpy.ops.object.select_all(action="DESELECT")
    for o in objs:
        o.select_set(True)
    bpy.context.view_layer.objects.active = objs[0]
    bpy.ops.object.join()
    j = bpy.context.object
    j.name = name
    return j


def cleanup_materials(objs=None):
    """Remove unused empty material slots."""
    for o in (objs or bpy.data.objects):
        if o.type == "MESH":
            _activate(o)
            bpy.ops.object.material_slot_remove_unused()


# ----------------------------------------------------------------------------
# Baking real PBR texture maps with Cycles (CPU, headless)
# ----------------------------------------------------------------------------
def bake_pbr(obj, prefix, size=1024, do_normal=True, samples=4):
    """Bake DIFFUSE colour, ROUGHNESS and NORMAL from the object's procedural node material.

    The object's material is replaced by a new Principled material driven by the baked maps,
    which are embedded into the exported GLB.
    """
    log("baking PBR maps for", obj.name, "→", prefix, f"{size}px")
    uv_unwrap(obj, 66.0, 0.015)
    _activate(obj)
    material = obj.data.materials[0]
    nt = material.node_tree
    nodes, links = nt.nodes, nt.links
    out = next(n for n in nodes if n.type == "OUTPUT_MATERIAL")
    bsdf = next(n for n in nodes if n.type == "BSDF_PRINCIPLED")

    scene = bpy.context.scene
    scene.render.engine = "CYCLES"
    scene.cycles.device = "CPU"
    scene.cycles.samples = samples
    scene.cycles.use_adaptive_sampling = False
    scene.cycles.use_denoising = False
    scene.render.bake.margin = max(4, size // 128)
    scene.render.bake.use_clear = True
    scene.render.bake.use_selected_to_active = False

    maps = [("BaseColor", "DIFFUSE", "sRGB", True)]
    maps.append(("Roughness", "ROUGHNESS", "Non-Color", False))
    if do_normal:
        maps.append(("Normal", "NORMAL", "Non-Color", False))

    saved = {}
    img_nodes = {}
    for suffix, btype, colorspace, _ in maps:
        img = bpy.data.images.new(f"{prefix}_{suffix}", width=size, height=size, alpha=False)
        img.colorspace_settings.name = colorspace
        img.generated_color = (0.5, 0.5, 1.0, 1.0) if suffix == "Normal" else (0.2, 0.2, 0.2, 1.0)
        node = nodes.new("ShaderNodeTexImage")
        node.name = f"BAKE_{suffix}"
        node.label = f"BAKE_{suffix}"
        node.image = img
        node.location = (-700, 600 - 280 * len(img_nodes))
        img_nodes[suffix] = (img, node)
        saved[suffix] = (img, colorspace, btype)

    for suffix, (img, node) in img_nodes.items():
        for n in nodes:
            n.select = False
        node.select = True
        nodes.active = node
        btype = saved[suffix][2]
        try:
            if btype == "DIFFUSE":
                bpy.ops.object.bake(type="DIFFUSE", pass_filter={"COLOR"}, margin=scene.render.bake.margin)
            elif btype == "NORMAL":
                bpy.ops.object.bake(type="NORMAL", normal_space="TANGENT", margin=scene.render.bake.margin)
            else:
                bpy.ops.object.bake(type=btype, margin=scene.render.bake.margin)
            path = os.path.join(TEXTURES, f"{prefix}_{suffix}.png")
            img.filepath_raw = path
            img.file_format = "PNG"
            img.save()
            log("  baked", os.path.basename(path))
        except Exception as e:
            log("  BAKE FAILED", suffix, e)
            raise
        # disconnect bake target before switching to keep the material valid
        for l in list(node.outputs[0].links):
            links.remove(l)

    # Build clean baked material
    new_mat = bpy.data.materials.new(f"{prefix}_Baked")
    new_mat.use_nodes = True
    nnt = new_mat.node_tree
    for n in list(nnt.nodes):
        nnt.nodes.remove(n)
    nout = nnt.nodes.new("ShaderNodeOutputMaterial")
    nout.location = (500, 0)
    nbsdf = nnt.nodes.new("ShaderNodeBsdfPrincipled")
    nbsdf.location = (180, 0)
    nbsdf.inputs["Metallic"].default_value = 0.0
    nnt.links.new(nbsdf.outputs["BSDF"], nout.inputs["Surface"])

    def add_tex(suffix, cs, loc, non_color=False):
        img, _ = img_nodes[suffix]
        img.colorspace_settings.name = cs
        tn = nnt.nodes.new("ShaderNodeTexImage")
        tn.image = img
        tn.location = loc
        return tn

    bc = add_tex("BaseColor", "sRGB", (-560, 260))
    nnt.links.new(bc.outputs["Color"], nbsdf.inputs["Base Color"])
    rg = add_tex("Roughness", "Non-Color", (-560, -20))
    nnt.links.new(rg.outputs["Color"], nbsdf.inputs["Roughness"])
    if do_normal and "Normal" in img_nodes:
        nm = add_tex("Normal", "Non-Color", (-560, -300))
        nmap = nnt.nodes.new("ShaderNodeNormalMap")
        nmap.location = (-240, -300)
        nnt.links.new(nm.outputs["Color"], nmap.inputs["Color"])
        nnt.links.new(nmap.outputs["Normal"], nbsdf.inputs["Normal"])
    obj.data.materials.clear()
    obj.data.materials.append(new_mat)
    return new_mat


# ----------------------------------------------------------------------------
# Rigging & animation
# ----------------------------------------------------------------------------
def make_armature(name, bone_defs):
    """bone_defs: list of (name, head, tail, parent_name_or_None)."""
    arm_data = bpy.data.armatures.new(name + "_Data")
    arm = bpy.data.objects.new(name, arm_data)
    bpy.context.collection.objects.link(arm)
    _activate(arm)
    bpy.ops.object.mode_set(mode="EDIT")
    eb = arm_data.edit_bones
    created = {}
    for bname, head, tail, parent in bone_defs:
        b = eb.new(bname)
        b.head = Vector(head)
        b.tail = Vector(tail)
        if parent:
            b.parent = created[parent]
            b.use_connect = False
        created[bname] = b
    bpy.ops.object.mode_set(mode="OBJECT")
    return arm


def bind_parts(arm, part_bones, mesh_name="Mesh"):
    """Rigid-skin world-space part objects to bones and join them into one skinned mesh."""
    parts = []
    for obj, bone in part_bones:
        if obj is None:
            continue
        _activate(obj)
        bpy.ops.object.transform_apply(location=True, rotation=True, scale=True)
        vg = obj.vertex_groups.get(bone) or obj.vertex_groups.new(name=bone)
        vg.add(list(range(len(obj.data.vertices))), 1.0, "REPLACE")
        parts.append(obj)
    mesh = join_objects(parts, mesh_name)
    _activate(mesh)
    bpy.ops.object.transform_apply(location=True, rotation=True, scale=True)
    mod = mesh.modifiers.new("Armature", "ARMATURE")
    mod.object = arm
    mesh.parent = arm
    return mesh


def add_action(arm, name, keys, length, loop=True):
    """keys: list of (frame, bone_name, dict(rot=(rx,ry,rz) degrees, loc=(x,y,z), scale=(x,y,z)))."""
    _activate(arm)
    if arm.animation_data is None:
        arm.animation_data_create()
    action = bpy.data.actions.new(name)
    action.use_fake_user = True
    arm.animation_data.action = action
    # reset pose bones first
    for pb in arm.pose.bones:
        pb.rotation_mode = "XYZ"
    # group keys
    by_frame = {}
    for frame, bone, vals in keys:
        by_frame.setdefault(frame, []).append((bone, vals))
    # Determine every bone touched, key it on every listed frame? Only key touched bones per frame;
    # for clean sampling, we key each touched bone at its listed frames plus ends.
    touched = sorted({b for _, b, _ in keys})
    frames = sorted(by_frame.keys())
    # ensure first and last frames exist for looping or duration
    if 1 not in frames:
        frames = [1] + frames
    if length not in frames:
        frames = frames + [length]
    for frame in frames:
        for bone in touched:
            pb = arm.pose.bones.get(bone)
            if pb is None:
                log("WARN missing bone", bone, "in", name)
                continue
            vals = None
            for b, v in by_frame.get(frame, []):
                if b == bone:
                    vals = v
                    break
            if vals is None:
                # carry forward from previous explicit key if any, else rest
                prev = None
                for f in sorted(by_frame.keys()):
                    if f > frame:
                        break
                    for b, v in by_frame[f]:
                        if b == bone:
                            prev = v
                vals = prev or {}
            rot = vals.get("rot")
            if rot is not None:
                pb.rotation_euler = Euler([math.radians(a) for a in rot], "XYZ")
                pb.keyframe_insert("rotation_euler", frame=frame)
            loc = vals.get("loc")
            if loc is not None:
                pb.location = Vector(loc)
                pb.keyframe_insert("location", frame=frame)
            sc = vals.get("scale")
            if sc is not None:
                pb.scale = Vector(sc)
                pb.keyframe_insert("scale", frame=frame)
    # interpolation
    try:
        for fc in action.fcurves:
            for kp in fc.keyframe_points:
                kp.interpolation = "BEZIER"
                kp.handle_left_type = "AUTO_CLAMPED"
                kp.handle_right_type = "AUTO_CLAMPED"
    except Exception as e:
        log("fcurve interpolation warning", e)
    log(f"  action {name}: {length} frames, {len(touched)} bones")
    return action


def push_nla(arm, actions):
    """Push each action onto its own NLA track, then clear active action."""
    ad = arm.animation_data
    ad.action = None
    for act, start in actions:
        track = ad.nla_tracks.new()
        track.name = act.name
        strip = track.strips.new(act.name, int(start), act)
        strip.name = act.name
        strip.action_frame_start = act.frame_range[0]
        strip.action_frame_end = act.frame_range[1]
        strip.frame_start = start
        strip.frame_end = start + (act.frame_range[1] - act.frame_range[0])
        track.mute = False


def export_glb(filename, objects=None, animations=False, mode="NLA_TRACKS"):
    path = os.path.join(MODELS, filename)
    if objects is not None:
        bpy.ops.object.select_all(action="DESELECT")
        for o in objects:
            o.select_set(True)
        bpy.context.view_layer.objects.active = objects[0]
    kwargs = dict(
        filepath=path,
        export_format="GLB",
        use_selection=objects is not None,
        export_apply=True,
        export_yup=True,
        export_texcoords=True,
        export_normals=True,
        export_materials="EXPORT",
        export_cameras=False,
        export_lights=False,
        export_animations=animations,
    )
    if animations:
        kwargs["export_animation_mode"] = mode
        kwargs["export_force_sampling"] = True
        kwargs["export_optimize_animation_size"] = False
    try:
        bpy.ops.export_scene.gltf(**kwargs)
    except TypeError as e:
        log("gltf export arg issue, retrying minimal:", e)
        bpy.ops.export_scene.gltf(filepath=path, export_format="GLB", use_selection=objects is not None, export_animations=animations)
    log("exported", filename, f"{os.path.getsize(path)/1024:.1f} KB")
    return path
