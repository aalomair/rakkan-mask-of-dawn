class_name Vfx
extends Node3D
## Lightweight pooled/one-shot particle & arc VFX built on CPUParticles3D and additive quads.
## Works in the GL Compatibility (WebGL 2.0) renderer without compute shaders.

var _arcs: Array = []
var _mat_cache := {}
var _ring_shader: Shader = preload("res://shaders/fx_ring.gdshader")
var _fruit_mesh: SphereMesh
var _fruit_mat: StandardMaterial3D


func _ready() -> void:
	_fruit_mesh = SphereMesh.new()
	_fruit_mesh.radius = 0.115
	_fruit_mesh.height = 0.23
	_fruit_mesh.radial_segments = 12
	_fruit_mesh.rings = 6
	_fruit_mat = StandardMaterial3D.new()
	_fruit_mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	_fruit_mat.albedo_color = Color("ffc13d")
	_fruit_mat.emission_enabled = true
	_fruit_mat.emission = Color("ff9a1f")
	_fruit_mat.emission_energy_multiplier = 1.8


func _process(delta: float) -> void:
	if _arcs.is_empty():
		return
	var keep: Array = []
	for a in _arcs:
		var node: Node3D = a["node"]
		if not is_instance_valid(node):
			continue
		a["t"] += delta
		var t: float = a["t"]
		var vel: Vector3 = a["vel"]
		vel.y -= 15.0 * delta
		a["vel"] = vel
		node.position += vel * delta
		node.rotation.y += 9.0 * delta
		node.rotation.x += 4.0 * delta
		var life: float = a["life"]
		if t > life * 0.55:
			var k: float = clampf(1.0 - (t - life * 0.55) / (life * 0.45), 0.01, 1.0)
			node.scale = Vector3.ONE * k
		if t >= life:
			node.queue_free()
		else:
			keep.append(a)
	_arcs = keep


# ------------------------------------------------------------------ materials
func _add_material(color: Color) -> StandardMaterial3D:
	var key := "add_" + color.to_html()
	if _mat_cache.has(key):
		return _mat_cache[key]
	var m := StandardMaterial3D.new()
	m.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	m.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	m.blend_mode = BaseMaterial3D.BLEND_MODE_ADD
	m.billboard_mode = BaseMaterial3D.BILLBOARD_ENABLED
	m.billboard_keep_scale = true
	m.vertex_color_use_as_albedo = true
	m.albedo_color = Color.WHITE
	m.albedo_texture = Assets.soft_tex()
	m.no_depth_test = false
	m.disable_receive_shadows = true
	_mat_cache[key] = m
	return m


func _alpha_material() -> StandardMaterial3D:
	if _mat_cache.has("alpha_quad"):
		return _mat_cache["alpha_quad"]
	var m := StandardMaterial3D.new()
	m.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	m.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	m.billboard_mode = BaseMaterial3D.BILLBOARD_ENABLED
	m.billboard_keep_scale = true
	m.vertex_color_use_as_albedo = true
	m.albedo_color = Color.WHITE
	m.albedo_texture = Assets.soft_tex()
	_mat_cache["alpha_quad"] = m
	return m


func _wood_material() -> StandardMaterial3D:
	if _mat_cache.has("wood_particle"):
		return _mat_cache["wood_particle"]
	var m := StandardMaterial3D.new()
	m.albedo_color = Color(0.86, 0.62, 0.38)
	m.roughness = 0.85
	m.vertex_color_use_as_albedo = true
	_mat_cache["wood_particle"] = m
	return m


func _cleanup_later(p: Node, seconds: float) -> void:
	var id := p.get_instance_id()
	var t := get_tree().create_timer(seconds, true)
	t.timeout.connect(func() -> void:
		if not is_instance_valid(self):
			return
		var n := instance_from_id(id)
		if n != null and is_instance_valid(n) and not n.is_queued_for_deletion():
			n.queue_free()
	)


# ------------------------------------------------------------------ primitives
func spark_burst(pos: Vector3, color: Color = Color("ffc857"), amount: int = 14, speed: float = 8.0, spread: float = 180.0, life: float = 0.55, size: float = 0.26, gravity: float = -8.0) -> void:
	var p := CPUParticles3D.new()
	p.one_shot = true
	p.amount = amount
	p.lifetime = life
	p.explosiveness = 0.92
	p.randomness = 0.45
	p.direction = Vector3.UP
	p.spread = spread
	p.initial_velocity_min = speed * 0.4
	p.initial_velocity_max = speed
	p.gravity = Vector3(0, gravity, 0)
	p.damping_min = 1.0
	p.damping_max = 2.5
	p.scale_amount_min = 0.55
	p.scale_amount_max = 1.25
	p.color = color
	var q := QuadMesh.new()
	q.size = Vector2(size, size)
	p.mesh = q
	p.material_override = _add_material(color)
	p.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	p.position = pos
	add_child(p)
	p.emitting = true
	_cleanup_later(p, life + 0.5)


func splinters(pos: Vector3, amount: int = 20, tint: Color = Color(0.86, 0.62, 0.38)) -> void:
	var p := CPUParticles3D.new()
	p.one_shot = true
	p.amount = amount
	p.lifetime = 0.95
	p.explosiveness = 0.95
	p.randomness = 0.5
	p.direction = Vector3.UP
	p.spread = 72.0
	p.initial_velocity_min = 4.0
	p.initial_velocity_max = 9.0
	p.gravity = Vector3(0, -19.0, 0)
	p.angular_velocity_min = -420.0
	p.angular_velocity_max = 420.0
	p.scale_amount_min = 0.6
	p.scale_amount_max = 1.45
	p.color = tint
	var bm := BoxMesh.new()
	bm.size = Vector3(0.14, 0.045, 0.07)
	p.mesh = bm
	p.material_override = _wood_material()
	p.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	p.position = pos
	add_child(p)
	p.emitting = true
	_cleanup_later(p, 1.6)


func smoke(pos: Vector3, amount: int = 10, tint: Color = Color(0.34, 0.32, 0.42, 0.55), speed: float = 3.2, life: float = 1.2) -> void:
	var p := CPUParticles3D.new()
	p.one_shot = true
	p.amount = amount
	p.lifetime = life
	p.explosiveness = 0.78
	p.randomness = 0.6
	p.direction = Vector3.UP
	p.spread = 65.0
	p.initial_velocity_min = speed * 0.4
	p.initial_velocity_max = speed
	p.gravity = Vector3(0, 1.2, 0)
	p.damping_min = 0.6
	p.damping_max = 1.4
	p.scale_amount_min = 1.2
	p.scale_amount_max = 2.8
	p.color = tint
	var q := QuadMesh.new()
	q.size = Vector2(0.55, 0.55)
	p.mesh = q
	p.material_override = _alpha_material()
	p.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	p.position = pos
	add_child(p)
	p.emitting = true
	_cleanup_later(p, life + 1.2)


func dust(pos: Vector3, amount: int = 6, scale_mul: float = 1.0) -> void:
	var p := CPUParticles3D.new()
	p.one_shot = true
	p.amount = amount
	p.lifetime = 0.5
	p.explosiveness = 0.85
	p.direction = Vector3.UP
	p.spread = 80.0
	p.initial_velocity_min = 1.0
	p.initial_velocity_max = 2.6
	p.gravity = Vector3(0, -1.0, 0)
	p.damping_min = 2.0
	p.damping_max = 3.0
	p.scale_amount_min = 0.7 * scale_mul
	p.scale_amount_max = 1.6 * scale_mul
	p.color = Color(0.93, 0.8, 0.58, 0.5)
	var q := QuadMesh.new()
	q.size = Vector2(0.36, 0.36)
	p.mesh = q
	p.material_override = _alpha_material()
	p.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	p.position = pos
	add_child(p)
	p.emitting = true
	_cleanup_later(p, 1.1)


func shockwave(pos: Vector3, color: Color = Color("7df7ff"), radius: float = 2.2, duration: float = 0.4) -> void:
	var mi := MeshInstance3D.new()
	var q := QuadMesh.new()
	q.size = Vector2(radius * 2.0, radius * 2.0)
	mi.mesh = q
	var mat := ShaderMaterial.new()
	mat.shader = _ring_shader
	mat.set_shader_parameter("tint", color)
	mat.set_shader_parameter("progress", 0.0)
	mat.set_shader_parameter("power", 2.0)
	mi.material_override = mat
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	mi.position = pos + Vector3(0, 0.07, 0)
	mi.rotation.x = -PI * 0.5
	add_child(mi)
	# Bind the tween to the effect node so freeing the node (e.g. Vfx.clear_all) kills the tween cleanly.
	var tw := mi.create_tween()
	var mat_id := mat.get_instance_id()
	var set_progress := func(v: float) -> void:
		var m = instance_from_id(mat_id)
		if m != null:
			m.set_shader_parameter("progress", v)
	tw.tween_method(set_progress, 0.0, 1.0, duration).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
	tw.tween_callback(mi.queue_free)


func glow_flash(pos: Vector3, color: Color = Color("ffb347"), start_size: float = 2.0, end_size: float = 8.0, duration: float = 0.38) -> void:
	var mi := MeshInstance3D.new()
	var q := QuadMesh.new()
	q.size = Vector2(start_size, start_size)
	mi.mesh = q
	var mat := Assets.make_glow_texture(color, 2.2, 1.8)
	mi.material_override = mat
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	mi.position = pos
	add_child(mi)
	var tw := mi.create_tween().set_parallel(true)
	tw.tween_property(mi, "scale", Vector3.ONE * (end_size / start_size), duration).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
	var mat_id := mat.get_instance_id()
	var set_energy := func(e: float) -> void:
		var m = instance_from_id(mat_id)
		if m != null:
			m.set_shader_parameter("energy", e)
	tw.tween_method(set_energy, 2.2, 0.0, duration)
	tw.chain().tween_callback(mi.queue_free)


func explosion(pos: Vector3, radius: float = 4.0) -> void:
	glow_flash(pos + Vector3(0, 0.6, 0), Color("ffb347"), 1.8, radius * 2.7, 0.42)
	glow_flash(pos + Vector3(0, 0.6, 0), Color("fff2c2"), 1.0, radius * 1.3, 0.26)
	shockwave(pos, Color("ffb347"), radius * 0.95, 0.48)
	shockwave(pos, Color("ff5a3a"), radius * 0.65, 0.36)
	spark_burst(pos + Vector3(0, 0.5, 0), Color("ffc857"), 26, 13.0, 180.0, 0.75, 0.34, -13.0)
	spark_burst(pos + Vector3(0, 0.4, 0), Color("ff6a3a"), 18, 9.0, 180.0, 0.65, 0.28, -10.0)
	splinters(pos + Vector3(0, 0.5, 0), 24, Color(0.62, 0.36, 0.22))
	smoke(pos + Vector3(0, 0.7, 0), 12, Color(0.22, 0.2, 0.28, 0.6), 4.5, 1.5)
	var light := OmniLight3D.new()
	light.light_color = Color("ff9a45")
	light.light_energy = 7.0
	light.omni_range = radius * 3.2
	light.omni_attenuation = 1.4
	light.shadow_enabled = false
	light.position = pos + Vector3(0, 1.2, 0)
	add_child(light)
	var tw := light.create_tween()
	tw.tween_property(light, "light_energy", 0.0, 0.45).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_IN)
	tw.tween_callback(light.queue_free)


func portal_boom(pos: Vector3, radius: float = 3.2) -> void:
	glow_flash(pos + Vector3(0, 0.7, 0), Color("8dff7a"), 1.2, radius * 1.8, 0.4)
	spark_burst(pos + Vector3(0, 0.5, 0), Color("a6ff5a"), 14, 7.5, 180.0, 0.6, 0.26, -4.0)
	smoke(pos + Vector3(0, 0.6, 0), 6, Color(0.45, 0.75, 0.35, 0.45), 2.6, 1.1)


func splash(pos: Vector3) -> void:
	spark_burst(pos, Color("aef7ff"), 16, 7.0, 70.0, 0.65, 0.24, -16.0)
	smoke(pos, 6, Color(0.78, 0.93, 1.0, 0.5), 2.8, 0.8)
	shockwave(pos, Color("9fe9ff"), 1.6, 0.5)


func fruit_arc(pos: Vector3, count: int = 5, power: float = 5.2) -> void:
	for i in count:
		var mi := MeshInstance3D.new()
		mi.mesh = _fruit_mesh
		mi.material_override = _fruit_mat
		mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		mi.position = pos + Vector3(randf_range(-0.2, 0.2), randf_range(0.0, 0.3), randf_range(-0.2, 0.2))
		mi.scale = Vector3.ONE * 1.15
		add_child(mi)
		var ang := TAU * float(i) / float(maxi(1, count)) + randf_range(-0.3, 0.3)
		var vel := Vector3(cos(ang) * randf_range(0.8, 2.2), randf_range(0.75, 1.1) * power, sin(ang) * randf_range(0.8, 2.2))
		vel -= (pos - global_position) * 0.0
		_arcs.append({"node": mi, "vel": vel, "t": 0.0, "life": randf_range(0.62, 0.95)})


func gem_sparkle(pos: Vector3) -> void:
	spark_burst(pos, Color("8dfff0"), 22, 7.0, 180.0, 0.8, 0.3, -5.0)
	glow_flash(pos, Color("62f0d8"), 1.0, 4.5, 0.6)


func confetti(origin: Vector3, amount: int = 160) -> void:
	var p := CPUParticles3D.new()
	p.amount = amount
	p.lifetime = 5.0
	p.one_shot = false
	p.preprocess = 0.0
	p.explosiveness = 0.35
	p.randomness = 0.6
	p.emission_shape = CPUParticles3D.EMISSION_SHAPE_BOX
	p.emission_box_extents = Vector3(9.0, 0.4, 5.0)
	p.direction = Vector3.UP
	p.spread = 38.0
	p.initial_velocity_min = 5.0
	p.initial_velocity_max = 10.5
	p.gravity = Vector3(0, -5.5, 0)
	p.angular_velocity_min = -360.0
	p.angular_velocity_max = 360.0
	p.scale_amount_min = 0.6
	p.scale_amount_max = 1.35
	p.color = Color.WHITE
	p.hue_variation_min = 0.0
	p.hue_variation_max = 0.14
	p.rotation_min = 0.0
	p.rotation_max = 360.0
	var bm := BoxMesh.new()
	bm.size = Vector3(0.16, 0.025, 0.10)
	p.mesh = bm
	var m := StandardMaterial3D.new()
	m.vertex_color_use_as_albedo = true
	m.roughness = 0.5
	m.emission_enabled = true
	m.emission = Color(0.3, 0.25, 0.1)
	p.material_override = m
	p.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	p.position = origin
	add_child(p)
	p.emitting = true
	_cleanup_later(p, 14.0)


func clear_all() -> void:
	for c in get_children():
		c.queue_free()
	_arcs.clear()
