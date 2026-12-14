class_name Assets
extends RefCounted
## Model loading helpers: instantiate GLB assets, locate pivots and drive NLA animations.

static var _scene_cache := {}
static var _clip_cache := {}
static var _soft_tex: Texture2D = null


static func soft_tex() -> Texture2D:
	if _soft_tex != null:
		return _soft_tex
	var g := Gradient.new()
	g.offsets = PackedFloat32Array([0.0, 0.32, 0.72, 1.0])
	g.colors = PackedColorArray([Color(1, 1, 1, 1), Color(1, 1, 1, 0.78), Color(1, 1, 1, 0.22), Color(1, 1, 1, 0)])
	var t := GradientTexture2D.new()
	t.gradient = g
	t.fill = GradientTexture2D.FILL_RADIAL
	t.fill_from = Vector2(0.5, 0.5)
	t.fill_to = Vector2(0.5, 1.0)
	t.width = 64
	t.height = 64
	_soft_tex = t
	return _soft_tex


static func scene(asset_name: String) -> PackedScene:
	if _scene_cache.has(asset_name):
		return _scene_cache[asset_name]
	var path := "res://assets/models/%s.glb" % asset_name
	if not ResourceLoader.exists(path):
		push_warning("Missing model: " + path)
		return null
	var sc: PackedScene = load(path)
	_scene_cache[asset_name] = sc
	return sc


static func spawn(asset_name: String, pos: Vector3 = Vector3.ZERO, rot_y: float = 0.0, scale_f: float = 1.0, parent: Node = null) -> Node3D:
	var sc := scene(asset_name)
	if sc == null:
		return null
	var n: Node3D = sc.instantiate()
	n.position = pos
	n.rotation.y = rot_y
	n.scale = Vector3.ONE * scale_f
	if parent:
		parent.add_child(n)
	return n


static func find_node(root: Node, target_name: String) -> Node:
	if root == null:
		return null
	if root.name == target_name:
		return root
	for c in root.get_children():
		var r := find_node(c, target_name)
		if r != null:
			return r
	return null


static func find_all(root: Node, type_name: String, out: Array = []) -> Array:
	if root == null:
		return out
	if root.is_class(type_name):
		out.append(root)
	for c in root.get_children():
		find_all(c, type_name, out)
	return out


static func anim_player(root: Node) -> AnimationPlayer:
	var list := find_all(root, "AnimationPlayer")
	return list[0] if list.size() > 0 else null


static func find_clip(ap: AnimationPlayer, key: String) -> String:
	if ap == null:
		return ""
	var ck := str(ap.get_instance_id()) + "|" + key
	if _clip_cache.has(ck):
		return _clip_cache[ck]
	var names := ap.get_animation_list()
	var found := ""
	for n in names:
		if n == key:
			found = n
			break
	for n in names:
		if found == "" and n.to_lower().ends_with(key.to_lower()):
			found = n
	for n in names:
		if found == "" and n.to_lower().contains(key.to_lower()):
			found = n
	_clip_cache[ck] = found
	return found


static func play_anim(ap: AnimationPlayer, key: String, loop: bool = true, speed: float = 1.0, blend: float = 0.15, force: bool = false) -> void:
	if ap == null:
		return
	var clip := find_clip(ap, key)
	if clip == "":
		return
	if not force and ap.current_animation == clip and ap.is_playing():
		ap.speed_scale = speed
		return
	var anim := ap.get_animation(clip)
	if anim:
		anim.loop_mode = Animation.LOOP_LINEAR if loop else Animation.LOOP_NONE
	ap.play(clip, blend, speed)


static func first_mesh(root: Node) -> Mesh:
	var list := find_all(root, "MeshInstance3D")
	for m in list:
		if m.mesh != null:
			return m.mesh
	return null


static func set_shadows(root: Node, enabled: bool) -> void:
	for m in find_all(root, "GeometryInstance3D"):
		m.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_ON if enabled else GeometryInstance3D.SHADOW_CASTING_SETTING_OFF


static func make_glow_texture(color: Color, energy: float = 1.0, falloff: float = 2.3) -> ShaderMaterial:
	var m := ShaderMaterial.new()
	m.shader = load("res://shaders/glow_add.gdshader")
	m.set_shader_parameter("tint", color)
	m.set_shader_parameter("energy", energy)
	m.set_shader_parameter("falloff", falloff)
	m.set_shader_parameter("billboard", true)
	return m
