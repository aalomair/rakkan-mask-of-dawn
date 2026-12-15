class_name Diorama
extends Node3D
## Animated 3D title / cutscene / tally diorama: the Oasis shore, hero, Wahij, Dr. Qatran and the Gloom Engine.

var camera: Camera3D
var hero: Node3D
var hero_anim: AnimationPlayer
var mask_scene: Node3D
var mask_anim: AnimationPlayer
var mask_halo: MeshInstance3D
var mask_halo_mat: ShaderMaterial
var mask_crown: Node3D
var mask_feathers: Node3D
var mask_root: Node3D
var villain: Node3D
var villain_anim: AnimationPlayer
var engine: Node3D
var gears: Array[Node3D] = []
var orb_nodes: Array[MeshInstance3D] = []
var orb_base_scales: Array[Vector3] = []
var gem_node: Node3D
var env: Environment
var sky_mat: ProceduralSkyMaterial
var sun_light: DirectionalLight3D
var ocean_mat: ShaderMaterial
var portal_node: Node3D
var portal_mat: ShaderMaterial
var portal_glow_mat: ShaderMaterial
var freed_glow: MeshInstance3D
var confetti_node: CPUParticles3D
var motes: CPUParticles3D
var _mode := "idle"
var _active := false
var _t := 0.0
var _shot_t := 0.0
var _cam_pos := Vector3(0, 3, 10)
var _cam_look := Vector3(0, 1.4, 0)
var _cam_fov := 44.0
var _shot_pos := Vector3(0, 3, 10)
var _shot_look := Vector3(0, 1.4, 0)
var _shot_fov := 44.0
var _cut_scene := ""
var _cut_idx := -1
var _gem_earned := false
var _glow_mat: ShaderMaterial
var _palms: Array[Node3D] = []
var _torch_glows: Array[Dictionary] = []
var _mote_mat: StandardMaterial3D
var _built := false
var _tally_angle := 0.0
var _sky_clouds: Array[Dictionary] = []
var _dbirds: Array[Dictionary] = []
var _sun_halo_mat: ShaderMaterial
var _sun_core_mat: ShaderMaterial
var _title_fun_t := 5.5
var _title_fun_state := 0
var _title_fun_dur := 0.0


func _ready() -> void:
	_build()
	configure("title")


func _mat(color: Color, rough: float = 0.85, metal: float = 0.0) -> StandardMaterial3D:
	var m := StandardMaterial3D.new()
	m.albedo_color = color
	m.roughness = rough
	m.metallic = metal
	return m


func _build() -> void:
	if _built:
		return
	_built = true
	_build_environment()
	_build_island()
	_build_title_extras()
	_build_characters()
	_build_ui_camera()
	configure("title")


# ------------------------------------------------------------------ environment
func _build_environment() -> void:
	env = Environment.new()
	env.background_mode = Environment.BG_SKY
	var sky := Sky.new()
	sky_mat = ProceduralSkyMaterial.new()
	sky_mat.sky_top_color = Color("12579b")
	sky_mat.sky_horizon_color = Color("efae68")
	sky_mat.sky_curve = 0.11
	sky_mat.ground_horizon_color = Color("efae68")
	sky_mat.ground_bottom_color = Color("0c3c5c")
	sky_mat.ground_curve = 0.09
	sky_mat.sky_energy_multiplier = 0.95
	sky_mat.ground_energy_multiplier = 0.85
	sky.sky_material = sky_mat
	env.sky = sky
	env.ambient_light_source = Environment.AMBIENT_SOURCE_SKY
	env.ambient_light_energy = 0.33
	env.ambient_light_sky_contribution = 1.0
	env.reflected_light_source = Environment.REFLECTION_SOURCE_SKY
	env.tonemap_mode = Environment.TONE_MAPPER_FILMIC
	env.tonemap_exposure = 0.94
	env.tonemap_white = 1.08
	env.adjustment_enabled = true
	env.adjustment_saturation = 1.12
	env.adjustment_contrast = 1.06
	env.adjustment_brightness = 1.0
	env.fog_enabled = true
	env.fog_light_color = Color("e8b57e")
	env.fog_light_energy = 0.8
	env.fog_density = 0.0046
	env.fog_sun_scatter = 0.28
	env.fog_sky_affect = 0.3
	env.fog_aerial_perspective = 0.4
	var we := WorldEnvironment.new()
	we.environment = env
	add_child(we)

	sun_light = DirectionalLight3D.new()
	sun_light.rotation_degrees = Vector3(-46.0, -32.0, 0.0)
	sun_light.light_color = Color("ffe0aa")
	sun_light.light_energy = 0.95
	sun_light.shadow_enabled = true
	sun_light.directional_shadow_mode = DirectionalLight3D.SHADOW_PARALLEL_2_SPLITS
	sun_light.directional_shadow_max_distance = 42.0
	sun_light.directional_shadow_split_1 = 0.3
	sun_light.shadow_bias = 0.045
	sun_light.shadow_normal_bias = 1.3
	sun_light.shadow_blur = 1.8
	sun_light.light_angular_distance = 1.2
	add_child(sun_light)
	var fill := DirectionalLight3D.new()
	fill.rotation_degrees = Vector3(-26.0, 145.0, 0.0)
	fill.light_color = Color(0.5, 0.7, 1.0)
	fill.light_energy = 0.12
	fill.shadow_enabled = false
	add_child(fill)
	var rim := DirectionalLight3D.new()
	rim.rotation_degrees = Vector3(-18.0, 25.0, 0.0)
	rim.light_color = Color(1.0, 0.75, 0.5)
	rim.light_energy = 0.1
	rim.shadow_enabled = false
	add_child(rim)

	var ocean := MeshInstance3D.new()
	var pm := PlaneMesh.new()
	pm.size = Vector2(360.0, 360.0)
	pm.subdivide_width = 52
	pm.subdivide_depth = 52
	ocean.mesh = pm
	ocean_mat = ShaderMaterial.new()
	ocean_mat.shader = load("res://shaders/ocean.gdshader")
	ocean_mat.set_shader_parameter("wave_height", 0.085)
	ocean_mat.set_shader_parameter("wave_speed", 0.9)
	ocean_mat.set_shader_parameter("deep_color", Color(0.02, 0.18, 0.34))
	ocean_mat.set_shader_parameter("shallow_color", Color(0.04, 0.44, 0.52))
	ocean_mat.set_shader_parameter("foam_color", Color(0.85, 0.95, 0.9))
	ocean_mat.set_shader_parameter("horizon_color", Color("e8b57e"))
	ocean.material_override = ocean_mat
	ocean.position = Vector3(0, -0.58, 0)
	ocean.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(ocean)

	# Engine glow + warm torch light (no shadows)
	var oml := OmniLight3D.new()
	oml.light_color = Color(0.7, 0.4, 1.0)
	oml.light_energy = 1.1
	oml.omni_range = 6.5
	oml.position = Vector3(-3.2, 2.2, 0.4)
	oml.shadow_enabled = false
	add_child(oml)
	var oml2 := OmniLight3D.new()
	oml2.light_color = Color(1.0, 0.62, 0.3)
	oml2.light_energy = 0.55
	oml2.omni_range = 5.0
	oml2.position = Vector3(1.8, 1.4, 2.8)
	oml2.shadow_enabled = false
	add_child(oml2)


func _build_island() -> void:
	var sand := _mat(Color("ad7f48"), 0.95)
	var sand_wet := _mat(Color("8c633a"), 0.82)
	var stone := _mat(Color("a47c4c"), 0.9)
	var leaf := _mat(Color("2e9453"), 0.65)
	# main island mound
	var isl := MeshInstance3D.new()
	var cyl := CylinderMesh.new()
	cyl.top_radius = 5.6
	cyl.bottom_radius = 6.7
	cyl.height = 1.45
	cyl.radial_segments = 40
	cyl.rings = 3
	isl.mesh = cyl
	isl.material_override = sand
	isl.position = Vector3(-0.2, -0.48, -0.4)
	add_child(isl)
	# gentle dune bump under hero/mask
	var dune := MeshInstance3D.new()
	var sm := SphereMesh.new()
	sm.radius = 1.0
	sm.height = 2.0
	sm.radial_segments = 28
	sm.rings = 12
	dune.mesh = sm
	dune.material_override = sand
	dune.scale = Vector3(2.6, 0.28, 2.2)
	dune.position = Vector3(1.6, 0.12, 1.25)
	add_child(dune)
	# wet shoreline ring
	var shore := MeshInstance3D.new()
	var sh := CylinderMesh.new()
	sh.top_radius = 6.75
	sh.bottom_radius = 7.1
	sh.height = 0.35
	sh.radial_segments = 40
	shore.mesh = sh
	shore.material_override = sand_wet
	shore.position = Vector3(-0.2, -0.42, -0.4)
	add_child(shore)
	# stepping stones toward the portal
	for k in 4:
		var st := MeshInstance3D.new()
		var c2 := CylinderMesh.new()
		c2.top_radius = 0.62 - k * 0.05
		c2.bottom_radius = 0.68 - k * 0.05
		c2.height = 0.10
		c2.radial_segments = 18
		st.mesh = c2
		st.material_override = stone if k % 2 == 0 else _mat(Color("d2aa70"), 0.86)
		st.position = Vector3(2.55 + k * 0.55, 0.215, 0.95 - k * 0.62)
		add_child(st)

	# portal (right background)
	portal_node = Assets.spawn("warp_portal", Vector3(3.25, 0.22, -2.85), 0.34, 0.78, self)
	if portal_node:
		var disc := MeshInstance3D.new()
		var dq := QuadMesh.new()
		dq.size = Vector2(2.82, 2.82)
		disc.mesh = dq
		portal_mat = ShaderMaterial.new()
		portal_mat.shader = load("res://shaders/portal.gdshader")
		portal_mat.set_shader_parameter("color_a", Color(0.18, 0.9, 0.86))
		portal_mat.set_shader_parameter("color_b", Color(1.0, 0.78, 0.32))
		portal_mat.set_shader_parameter("color_c", Color(0.98, 0.99, 1.0))
		portal_mat.set_shader_parameter("energy", 0.5)
		portal_mat.set_shader_parameter("spin_speed", 1.25)
		disc.material_override = portal_mat
		disc.position = Vector3(0, 2.16, 0.0)
		disc.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		portal_node.add_child(disc)
		var pglow := MeshInstance3D.new()
		var gq := QuadMesh.new()
		gq.size = Vector2(5.0, 5.0)
		pglow.mesh = gq
		portal_glow_mat = Assets.make_glow_texture(Color(0.35, 0.95, 0.85, 0.7), 0.38, 2.2)
		pglow.material_override = portal_glow_mat
		pglow.position = Vector3(0, 2.16, 0.35)
		pglow.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		portal_node.add_child(pglow)
		var pp := CPUParticles3D.new()
		pp.amount = 16
		pp.lifetime = 1.7
		pp.preprocess = 0.5
		pp.randomness = 0.8
		pp.emission_shape = CPUParticles3D.EMISSION_SHAPE_SPHERE
		pp.emission_sphere_radius = 1.15
		pp.direction = Vector3.UP
		pp.spread = 180.0
		pp.initial_velocity_min = 0.25
		pp.initial_velocity_max = 1.2
		pp.gravity = Vector3(0, 0.7, 0)
		pp.scale_amount_min = 0.4
		pp.scale_amount_max = 0.95
		pp.color = Color(0.6, 0.97, 0.92, 0.9)
		var pq := QuadMesh.new()
		pq.size = Vector2(0.2, 0.2)
		pp.mesh = pq
		pp.material_override = _additive_particle_mat()
		pp.position = Vector3(0, 2.16, 0.2)
		pp.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		portal_node.add_child(pp)

	# decorative totem + barrel
	var totem := Assets.spawn("totem", Vector3(-0.35, 0.18, -3.55), PI + 0.12, 1.05, self)
	Assets.spawn("barrel", Vector3(3.35, 0.19, 0.05), 0.4, 1.0, self)
	Assets.spawn("barrel", Vector3(3.95, 0.19, 0.62), 2.0, 0.85, self)

	# rocks around the shoreline & midground
	var rocks := [
		["rock_a", Vector3(-5.7, 0.05, 1.8), 2.0, 0.4], ["rock_c", Vector3(-4.8, 0.02, 3.8), 1.4, 2.1], ["rock_b", Vector3(5.4, 0.05, 2.8), 1.6, 0.8],
		["rock_a", Vector3(1.2, 0.02, -4.9), 1.9, 3.0], ["rock_c", Vector3(-2.0, 0.05, -4.6), 1.3, 1.2], ["rock_b", Vector3(-6.3, -0.25, -1.1), 2.4, 0.2],
		["rock_c", Vector3(6.4, -0.28, -2.9), 2.1, 1.7], ["rock_a", Vector3(4.6, 0.0, 3.9), 1.2, 0.4], ["rock_b", Vector3(-1.6, 0.05, 4.1), 1.1, 2.6],
		["rock_c", Vector3(9.5, -0.7, -8.5), 4.0, 1.0], ["rock_a", Vector3(-12.0, -0.7, -10.0), 4.5, 0.3], ["rock_c", Vector3(12.5, -0.6, 1.5), 3.2, 2.2],
	]
	for r in rocks:
		Assets.spawn(r[0], r[1], r[3], r[2], self)

	# palms
	var palm_specs := [
		[Vector3(-5.0, 0.15, -2.4), 1.05, 0.4], [Vector3(-3.9, 0.15, -4.6), 1.2, 1.6], [Vector3(5.95, 0.1, -4.1), 1.15, 2.8],
		[Vector3(3.2, 0.15, -5.2), 1.0, 0.8], [Vector3(6.8, 0.1, -4.2), 0.98, 4.2], [Vector3(-6.7, 0.1, 0.4), 0.9, 3.1],
	]
	for ps in palm_specs:
		var palm := Assets.spawn("palm", ps[0], ps[2], ps[1], self)
		if palm:
			var crown := Assets.find_node(palm, "Crown") as Node3D
			if crown:
				_palms.append(crown)
	# bushes
	for b in [[-4.2, 0.16, 1.2, 1.1], [-1.8, 0.16, 3.0, 1.0], [3.0, 0.16, 3.3, 1.05], [0.6, 0.16, -2.6, 0.9], [4.9, 0.14, 1.0, 0.85], [-5.5, 0.1, -0.6, 1.0], [2.2, 0.16, -3.2, 1.0], [-3.4, 0.15, -3.4, 1.1]]:
		Assets.spawn("bush", Vector3(b[0], b[1], b[2]), randf_range(0.0, TAU), b[3], self)

	# torches
	for t in [[Vector3(-4.9, 0.12, 2.6), 1.0], [Vector3(4.35, 0.12, 1.7), 0.95], [Vector3(1.0, 0.14, -3.4), 0.9]]:
		var torch := Assets.spawn("torch", t[0], 0.3, t[1], self)
		if torch:
			_add_flame(torch, Vector3(0, 1.95 * t[1], 0))

	# drifting golden motes
	motes = CPUParticles3D.new()
	motes.amount = 26
	motes.lifetime = 7.0
	motes.preprocess = 3.0
	motes.randomness = 0.9
	motes.emission_shape = CPUParticles3D.EMISSION_SHAPE_BOX
	motes.emission_box_extents = Vector3(6.5, 2.6, 4.5)
	motes.direction = Vector3.UP
	motes.spread = 80.0
	motes.initial_velocity_min = 0.1
	motes.initial_velocity_max = 0.5
	motes.gravity = Vector3(0, 0.12, 0)
	motes.scale_amount_min = 0.4
	motes.scale_amount_max = 1.1
	motes.color = Color(1.0, 0.82, 0.42, 0.9)
	var mq := QuadMesh.new()
	mq.size = Vector2(0.16, 0.16)
	motes.mesh = mq
	motes.material_override = _additive_particle_mat()
	motes.position = Vector3(0.0, 2.7, 0.3)
	motes.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(motes)

	# confetti (tally only)
	confetti_node = CPUParticles3D.new()
	confetti_node.amount = 170
	confetti_node.lifetime = 7.0
	confetti_node.preprocess = 0.0
	confetti_node.randomness = 0.7
	confetti_node.emission_shape = CPUParticles3D.EMISSION_SHAPE_BOX
	confetti_node.emission_box_extents = Vector3(7.0, 0.3, 4.0)
	confetti_node.direction = Vector3.UP
	confetti_node.spread = 30.0
	confetti_node.initial_velocity_min = 3.5
	confetti_node.initial_velocity_max = 7.5
	confetti_node.gravity = Vector3(0, -3.8, 0)
	confetti_node.angular_velocity_min = -360.0
	confetti_node.angular_velocity_max = 360.0
	confetti_node.scale_amount_min = 0.7
	confetti_node.scale_amount_max = 1.45
	confetti_node.color = Color.WHITE
	confetti_node.hue_variation_min = 0.0
	confetti_node.hue_variation_max = 0.14
	var cq := BoxMesh.new()
	cq.size = Vector3(0.15, 0.025, 0.09)
	confetti_node.mesh = cq
	var cm := StandardMaterial3D.new()
	cm.vertex_color_use_as_albedo = true
	cm.roughness = 0.5
	cm.emission_enabled = true
	cm.emission = Color(0.35, 0.28, 0.1)
	confetti_node.material_override = cm
	confetti_node.position = Vector3(0.5, 6.4, 1.2)
	confetti_node.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	confetti_node.emitting = false
	add_child(confetti_node)


func _additive_particle_mat() -> StandardMaterial3D:
	var m := StandardMaterial3D.new()
	m.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	m.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	m.blend_mode = BaseMaterial3D.BLEND_MODE_ADD
	m.billboard_mode = BaseMaterial3D.BILLBOARD_ENABLED
	m.billboard_keep_scale = true
	m.vertex_color_use_as_albedo = true
	m.albedo_color = Color.WHITE
	m.albedo_texture = Assets.soft_tex()
	return m


func _add_flame(parent: Node3D, pos: Vector3) -> void:
	var p := CPUParticles3D.new()
	p.amount = 12
	p.lifetime = 0.6
	p.preprocess = 0.5
	p.randomness = 0.5
	p.emission_shape = CPUParticles3D.EMISSION_SHAPE_SPHERE
	p.emission_sphere_radius = 0.11
	p.direction = Vector3.UP
	p.spread = 15.0
	p.initial_velocity_min = 0.6
	p.initial_velocity_max = 1.6
	p.gravity = Vector3(0, 1.1, 0)
	p.scale_amount_min = 0.5
	p.scale_amount_max = 1.1
	p.color = Color(1.0, 0.6, 0.22, 0.9)
	var q := QuadMesh.new()
	q.size = Vector2(0.29, 0.29)
	p.mesh = q
	p.material_override = _additive_particle_mat()
	p.position = pos
	p.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	parent.add_child(p)
	var halo := MeshInstance3D.new()
	var hq := QuadMesh.new()
	hq.size = Vector2(2.0, 2.0)
	halo.mesh = hq
	halo.material_override = Assets.make_glow_texture(Color(1.0, 0.58, 0.22, 0.65), 0.38, 2.1)
	halo.position = pos + Vector3(0, 0.12, 0)
	halo.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	parent.add_child(halo)
	_torch_glows.append({"node": halo, "phase": randf_range(0.0, TAU)})


# ------------------------------------------------------------------ characters & engine
func _build_characters() -> void:
	hero = Assets.spawn("hero", Vector3(1.5, 0.2, 1.35), PI, 0.93, self)
	hero_anim = Assets.anim_player(hero)

	mask_root = Node3D.new()
	mask_root.position = Vector3(2.5, 1.62, 1.72)
	add_child(mask_root)
	mask_scene = Assets.spawn("mask", Vector3.ZERO, PI, 0.78, mask_root)
	mask_anim = Assets.anim_player(mask_scene)
	mask_crown = Assets.find_node(mask_scene, "MaskCrown")
	mask_feathers = Assets.find_node(mask_scene, "MaskFeathers")
	mask_halo = MeshInstance3D.new()
	var hq := QuadMesh.new()
	hq.size = Vector2(2.1, 2.1)
	mask_halo.mesh = hq
	mask_halo_mat = Assets.make_glow_texture(Color(1.0, 0.8, 0.32, 0.85), 0.7, 2.15)
	mask_halo.material_override = mask_halo_mat
	mask_halo.position = Vector3(0, 0.05, -0.15)
	mask_halo.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	mask_root.add_child(mask_halo)
	if mask_crown:
		mask_crown.visible = true
	if mask_feathers:
		mask_feathers.visible = true

	villain = Assets.spawn("villain", Vector3(-1.15, 0.2, 0.45), PI - 0.28, 0.97, self)
	villain_anim = Assets.anim_player(villain)

	engine = Assets.spawn("gloom_engine", Vector3(-3.25, 0.2, -1.5), PI, 1.06, self)
	if engine:
		for gname in ["GearBig", "GearSmall"]:
			var g := Assets.find_node(engine, gname) as Node3D
			if g:
				gears.append(g)
		for oname in ["OrbAmber", "OrbEmerald", "OrbGold"]:
			var o := Assets.find_node(engine, oname) as MeshInstance3D
			if o:
				orb_nodes.append(o)
				orb_base_scales.append(o.scale)
	# freed first-dawn glow next to the amber jar
	freed_glow = MeshInstance3D.new()
	var fq := QuadMesh.new()
	fq.size = Vector2(4.2, 4.2)
	freed_glow.mesh = fq
	_glow_mat = Assets.make_glow_texture(Color(1.0, 0.72, 0.32, 0.9), 1.8, 2.0)
	freed_glow.material_override = _glow_mat
	freed_glow.position = Vector3(-2.35, 1.65, 0.85)
	freed_glow.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	freed_glow.visible = false
	add_child(freed_glow)

	gem_node = Assets.spawn("gem", Vector3(0.25, 0.95, 2.25), 0.3, 1.15, self)
	if gem_node:
		gem_node.visible = false


func _build_ui_camera() -> void:
	camera = Camera3D.new()
	camera.name = "DioramaCamera"
	camera.fov = 44.0
	camera.near = 0.1
	camera.far = 520.0
	add_child(camera)
	var halo := MeshInstance3D.new()
	var hq := QuadMesh.new()
	hq.size = Vector2(92.0, 92.0)
	halo.mesh = hq
	halo.material_override = Assets.make_glow_texture(Color(1.0, 0.62, 0.28, 0.7), 0.45, 2.6)
	halo.position = Vector3(-120.0, 72.0, -330.0)
	halo.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	halo.extra_cull_margin = 200.0
	camera.add_child(halo)
	var core := MeshInstance3D.new()
	var cq := QuadMesh.new()
	cq.size = Vector2(28.0, 28.0)
	core.mesh = cq
	core.material_override = Assets.make_glow_texture(Color(1.0, 0.9, 0.68, 0.95), 0.78, 1.7)
	core.position = Vector3(-120.0, 72.0, -329.0)
	core.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	core.extra_cull_margin = 200.0
	camera.add_child(core)


# ------------------------------------------------------------------ modes
func configure(mode: String) -> void:
	_mode = mode
	visible = true
	_active = true
	if camera:
		camera.current = true
	if mode == "title":
		if hero_anim:
			Assets.play_anim(hero_anim, "Idle", true, 1.0, 0.0, true)
		if villain_anim:
			Assets.play_anim(villain_anim, "Laugh", true, 1.0, 0.0, true)
		if mask_anim:
			Assets.play_anim(mask_anim, "Idle", true, 1.0, 0.0, true)
		if villain:
			villain.visible = true
		if engine:
			engine.visible = true
		if gem_node:
			gem_node.visible = false
		if confetti_node:
			confetti_node.emitting = false
		if freed_glow:
			freed_glow.visible = false
		if portal_mat:
			portal_mat.set_shader_parameter("energy", 0.5)
		_tally_angle = 0.0
		_title_fun_t = 5.5
		_title_fun_state = 0
		_title_fun_dur = 0.0
		# snap camera immediately
		_update_camera_snap()
	elif mode == "tally":
		if hero_anim:
			Assets.play_anim(hero_anim, "Victory", true, 1.08, 0.0, true)
		if mask_anim:
			Assets.play_anim(mask_anim, "Idle", true, 1.1, 0.0, true)
		if mask_crown:
			mask_crown.visible = true
		if mask_feathers:
			mask_feathers.visible = true
		if villain:
			villain.visible = false
		if engine:
			engine.visible = false
		if freed_glow:
			freed_glow.visible = false
		if gem_node:
			gem_node.visible = _gem_earned
		if confetti_node:
			confetti_node.restart()
			confetti_node.emitting = true
		if portal_mat:
			portal_mat.set_shader_parameter("energy", 0.85)
		_tally_angle = 0.2
		_update_camera_snap()
	elif mode == "cutscene":
		_active = true
		if villain:
			villain.visible = true
		if engine:
			engine.visible = true
		if gem_node:
			gem_node.visible = false
		if confetti_node:
			confetti_node.emitting = false


func hide_scene() -> void:
	_active = false
	visible = false
	if camera:
		camera.current = false
	if confetti_node:
		confetti_node.emitting = false


func set_tally_gem(earned: bool) -> void:
	_gem_earned = earned
	if gem_node and _mode == "tally":
		gem_node.visible = earned


func set_cutscene_shot(scene: String, idx: int) -> void:
	_mode = "cutscene"
	_active = true
	visible = true
	if camera:
		camera.current = true
	if scene == _cut_scene and idx == _cut_idx:
		return
	_cut_scene = scene
	_cut_idx = idx
	_shot_t = 0.0
	var shots := []
	if scene == "intro":
		shots = [
			[Vector3(3.0, 3.0, 10.6), Vector3(-1.5, 1.7, -0.5), 46.0],
			[Vector3(0.25, 1.95, 4.05), Vector3(-1.55, 1.72, 0.35), 42.0],
			[Vector3(2.85, 1.7, 4.75), Vector3(1.48, 1.28, 1.32), 40.0],
			[Vector3(3.7, 1.55, 4.55), Vector3(1.98, 1.4, 1.45), 42.0],
			[Vector3(-0.45, 2.05, 4.35), Vector3(-2.35, 1.85, -0.1), 44.0],
		]
	else:
		shots = [
			[Vector3(3.45, 1.6, 4.95), Vector3(1.95, 1.38, 1.4), 42.0],
			[Vector3(-0.25, 1.95, 4.1), Vector3(-1.55, 1.74, 0.35), 42.0],
			[Vector3(1.4, 2.7, 8.8), Vector3(0.9, 1.45, -0.2), 46.0],
			[Vector3(3.6, 1.55, 4.65), Vector3(1.96, 1.34, 1.45), 42.0],
		]
	var s: Array = shots[clampi(idx, 0, shots.size() - 1)]
	_shot_pos = s[0]
	_shot_look = s[1]
	_shot_fov = s[2]
	_cam_pos = _shot_pos
	_cam_look = _shot_look
	_cam_fov = _shot_fov
	_apply_cutscene_beat(scene, idx)
	_apply_cam_immediate(0.0)


func _apply_cutscene_beat(scene: String, idx: int) -> void:
	if scene == "intro":
		match idx:
			0:
				_play_hero("Idle", true); _play_villain("Idle", true); _play_mask("Idle", true)
			1:
				_play_hero("Idle", true); _play_villain("Laugh", true); _play_mask("Idle", true)
			2:
				_play_hero("Victory", true, 1.15); _play_villain("Idle", true); _play_mask("Idle", true)
			3:
				_play_hero("Idle", true); _play_villain("Idle", true); _play_mask("Surge", false)
			4:
				_play_hero("Idle", true); _play_villain("Laugh", true); _play_mask("Idle", true)
		if freed_glow:
			freed_glow.visible = false
	else:
		match idx:
			0:
				_play_hero("Victory", true, 1.1); _play_villain("Defeat", false); _play_mask("Surge", false)
			1:
				_play_hero("Idle", true); _play_villain("Taunt", true); _play_mask("Idle", true)
			2:
				_play_hero("Idle", true); _play_villain("Defeat", false); _play_mask("Surge", false)
			3:
				_play_hero("Victory", true); _play_villain("Defeat", false); _play_mask("Idle", true)
		if freed_glow:
			freed_glow.visible = true


func _play_hero(key: String, loop: bool, speed: float = 1.0) -> void:
	if hero_anim:
		Assets.play_anim(hero_anim, key, loop, speed, 0.2, true)


func _play_villain(key: String, loop: bool, speed: float = 1.0) -> void:
	if villain_anim:
		Assets.play_anim(villain_anim, key, loop, speed, 0.2, true)


func _play_mask(key: String, loop: bool, speed: float = 1.0) -> void:
	if mask_anim:
		Assets.play_anim(mask_anim, key, loop, speed, 0.2, true)


# ------------------------------------------------------------------ per-frame
func _process(delta: float) -> void:
	if not _active:
		return
	_t += delta
	_shot_t += delta
	# gears
	if engine and engine.visible:
		for i in gears.size():
			gears[i].rotate_z(delta * (0.9 if i == 0 else -1.5))
		for i in orb_nodes.size():
			var k := 1.0 + 0.07 * sin(_t * (2.6 + i * 0.5) + i * 1.4)
			orb_nodes[i].scale = orb_base_scales[i] * k
	if mask_root and mask_root.visible:
		mask_root.position.y = 1.62 + sin(_t * 1.9) * 0.085
		mask_root.rotation.z = sin(_t * 1.4) * 0.045
		mask_root.rotation.y = PI + 0.16 + sin(_t * 0.8) * 0.22
		mask_halo_mat.set_shader_parameter("energy", (0.62 if _mode == "title" else 0.82) + 0.14 * sin(_t * 3.2))
	for i in _palms.size():
		var c := _palms[i]
		c.rotation.x = sin(_t * 1.1 + i * 1.3) * 0.05
		c.rotation.z = sin(_t * 0.85 + i * 0.7) * 0.06
	for tg in _torch_glows:
		var n: MeshInstance3D = tg["node"]
		if is_instance_valid(n):
			var sc := 1.0 + 0.1 * sin(_t * 8.0 + float(tg["phase"]))
			n.scale = Vector3(sc, sc, sc)
	if gem_node and gem_node.visible:
		gem_node.rotation.y += delta * 1.2
		gem_node.position.y = 0.95 + sin(_t * 2.2) * 0.12
	if portal_mat:
		pass
	if _mode == "title":
		_title_fun_t -= delta
		if _title_fun_dur > 0.0:
			_title_fun_dur -= delta
			if _title_fun_dur <= 0.0:
				_play_hero("Idle", true, 1.0)
				_play_mask("Idle", true, 1.0)
				_play_villain("Laugh", true, 1.0)
		elif _title_fun_t <= 0.0:
			_title_fun_state = (_title_fun_state + 1) % 3
			if _title_fun_state == 0:
				_play_hero("Victory", false, 1.0)
				_title_fun_dur = 1.85
				_title_fun_t = 6.4
			elif _title_fun_state == 1:
				_play_mask("Surge", false, 1.0)
				_title_fun_dur = 1.5
				_title_fun_t = 6.8
			else:
				_play_villain("Taunt", false, 1.0)
				_title_fun_dur = 1.9
				_title_fun_t = 6.2
	for c in _sky_clouds:
		var cn: Sprite3D = c["node"]
		if is_instance_valid(cn):
			var cb: Vector3 = c["base"]
			cn.position = cb + Vector3(sin(_t * 0.06 + float(c["phase"])) * 2.2, 0.0, 0.0)
	if _sun_halo_mat:
		_sun_halo_mat.set_shader_parameter("energy", 0.5 + 0.07 * sin(_t * 0.8))
		_sun_core_mat.set_shader_parameter("energy", 0.85 + 0.08 * sin(_t * 1.3))
	for bd in _dbirds:
		var bn: Node3D = bd["node"]
		if not is_instance_valid(bn):
			continue
		var ph: float = bd["phase"]
		var ang: float = ph + _t * float(bd["speed"])
		var ctr: Vector3 = bd["center"]
		var rad: float = bd["radius"]
		bn.position = ctr + Vector3(cos(ang) * rad, sin(ang * 2.0 + ph) * 0.55, sin(ang) * rad * 0.55)
		bn.rotation.y = -ang + PI * 0.5
		var ws: Array = bd["wings"]
		for wi in ws.size():
			var w: MeshInstance3D = ws[wi]
			if is_instance_valid(w):
				var sd := -1.0 if wi == 0 else 1.0
				w.rotation.z = sd * (0.3 + 0.42 * sin(_t * 7.2 + ph))
	if _mode == "title" or _mode == "tally":
		_update_camera(delta)
	elif _mode == "cutscene":
		_update_cutscene_camera(delta)


# ------------------------------------------------------------------ title backdrop extras
func _flat_quad(pos: Vector3, size: Vector2, mat: Material, parent: Node = null) -> MeshInstance3D:
	var q := MeshInstance3D.new()
	var qm := QuadMesh.new()
	qm.size = size
	q.mesh = qm
	q.material_override = mat
	q.position = pos
	q.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	(parent if parent != null else self).add_child(q)
	return q


func _add_blob_shadow(pos: Vector3, size_v: float, opacity: float = 0.5) -> void:
	var q := MeshInstance3D.new()
	var qm := QuadMesh.new()
	qm.size = Vector2(size_v, size_v)
	q.mesh = qm
	var m := ShaderMaterial.new()
	m.shader = load("res://shaders/blob_shadow.gdshader")
	m.set_shader_parameter("opacity", opacity)
	q.material_override = m
	q.rotation_degrees = Vector3(-90, 0, 0)
	q.position = pos
	q.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(q)


func _build_title_extras() -> void:
	# --- low golden sun in the sky behind the cast
	_sun_halo_mat = Assets.make_glow_texture(Color(1.0, 0.64, 0.3, 0.65), 0.55, 2.5)
	_flat_quad(Vector3(-41.0, 15.7, -138.0), Vector2(54, 54), _sun_halo_mat)
	_sun_core_mat = Assets.make_glow_texture(Color(1.0, 0.93, 0.72, 0.97), 0.95, 1.5)
	_flat_quad(Vector3(-41.0, 15.7, -137.5), Vector2(11.5, 11.5), _sun_core_mat)
	# --- billboard clouds
	var tex_a: Texture2D = load("res://assets/textures/cloud_a.png")
	var tex_b: Texture2D = load("res://assets/textures/cloud_b.png")
	var cloud_pos := [
		[Vector3(7.8, 7.0, -54.0), 0.95, 0], [Vector3(23.4, 5.2, -76.0), 1.15, 1],
		[Vector3(36.0, 11.0, -92.0), 1.35, 0], [Vector3(-12.0, 4.2, -80.0), 0.9, 1],
		[Vector3(-42.0, 13.5, -74.0), 1.2, 0], [Vector3(-66.0, 17.0, -96.0), 1.5, 1],
		[Vector3(-30.0, 8.0, -62.0), 1.0, 1], [Vector3(58.0, 18.0, -110.0), 1.5, 0],
	]
	var tints := [Color(1.0, 0.97, 0.92), Color(1.0, 0.92, 0.86), Color(0.98, 0.95, 1.0), Color(1.0, 0.94, 0.84)]
	for i in cloud_pos.size():
		var sp := Sprite3D.new()
		sp.texture = tex_a if int(cloud_pos[i][2]) == 0 else tex_b
		sp.billboard = BaseMaterial3D.BILLBOARD_ENABLED
		sp.shaded = false
		sp.double_sided = true
		sp.alpha_cut = SpriteBase3D.ALPHA_CUT_DISABLED
		sp.pixel_size = 0.044
		sp.position = cloud_pos[i][0]
		sp.scale = Vector3.ONE * float(cloud_pos[i][1])
		sp.modulate = tints[i % tints.size()]
		sp.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		add_child(sp)
		_sky_clouds.append({"node": sp, "base": sp.position, "phase": float(i) * 1.13})
	# --- gulls gliding over the bay
	var wmat := _mat(Color("fff6e6"), 1.0)
	wmat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	var bird_specs := [[Vector3(-8, 9.5, -11), 6.5, 0.11, 0.4], [Vector3(10, 8.5, -15), 8.0, 0.085, 2.1], [Vector3(-2, 12.5, -22), 9.0, 0.07, 4.0]]
	for i in bird_specs.size():
		var b := Node3D.new()
		b.position = bird_specs[i][0]
		var wings: Array = []
		for side in [-1.0, 1.0]:
			var w := MeshInstance3D.new()
			var wm := BoxMesh.new()
			wm.size = Vector3(1.15, 0.045, 0.3)
			w.mesh = wm
			w.material_override = wmat
			w.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
			w.position = Vector3(side * 0.57, 0, 0)
			b.add_child(w)
			wings.append(w)
		add_child(b)
		_dbirds.append({"node": b, "center": bird_specs[i][0], "radius": bird_specs[i][1], "speed": bird_specs[i][2], "phase": bird_specs[i][3], "wings": wings})
	# --- hero's carved sandstone dais with golden & teal rings
	var stone := _mat(Color("9a7552"), 0.9)
	var dais := MeshInstance3D.new()
	var dcm := CylinderMesh.new()
	dcm.top_radius = 1.55
	dcm.bottom_radius = 1.78
	dcm.height = 0.18
	dcm.radial_segments = 30
	dcm.rings = 1
	dais.mesh = dcm
	dais.material_override = stone
	dais.position = Vector3(1.5, 0.12, 1.35)
	add_child(dais)
	for spec in [[1.34, 1.44, Color("ffc13b"), 0.225, true], [1.02, 1.06, Color("2fe0d0"), 0.228, false]]:
		var ring := MeshInstance3D.new()
		var tm := TorusMesh.new()
		tm.inner_radius = spec[0]
		tm.outer_radius = spec[1]
		tm.rings = 40
		tm.ring_segments = 10
		ring.mesh = tm
		var rm := _mat(spec[2], 0.35, 0.45)
		if not bool(spec[4]):
			rm.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
			rm.albedo_color = Color(0.25, 0.95, 0.88)
		ring.material_override = rm
		ring.position = Vector3(1.5, spec[3], 1.35)
		ring.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		add_child(ring)
	# --- a little playtime still-life: crates & sunfruit on the sand
	Assets.spawn("crate_standard", Vector3(4.15, 0.2, 2.55), 0.42, 0.62, self)
	Assets.spawn("crate_mystery", Vector3(4.72, 0.2, 1.78), -0.28, 0.6, self)
	Assets.spawn("fruit", Vector3(3.55, 0.26, 2.05), 0.4, 0.7, self)
	Assets.spawn("fruit", Vector3(3.86, 0.26, 2.14), 1.5, 0.62, self)
	Assets.spawn("fruit", Vector3(-0.15, 0.24, 2.35), 0.2, 0.66, self)
	# --- soft contact shadows under the main cast for extra grounding
	_add_blob_shadow(Vector3(1.5, 0.235, 1.35), 1.75, 0.52)
	_add_blob_shadow(Vector3(-1.15, 0.235, 0.45), 1.5, 0.46)
	_add_blob_shadow(Vector3(-3.25, 0.24, -1.5), 2.7, 0.42)


func _orbit_params() -> Array:
	# returns [cam_pos, look, fov]
	if _mode == "title":
		var ang := 0.32 + sin(_t * 0.065) * 0.24
		var center := Vector3(-0.35, 0.0, 0.15)
		var pos := center + Vector3(sin(ang) * 10.3, 3.05 + sin(_t * 0.11) * 0.22, cos(ang) * 10.3)
		var look := Vector3(-0.2, 1.4, 0.2)
		return [pos, look, 44.0]
	else:
		_tally_angle += 0.0
		var ang2 := 0.38 + sin(_t * 0.09) * 0.3
		var pos2 := Vector3(0.7, 0.0, 0.9) + Vector3(sin(ang2) * 9.6, 3.05 + sin(_t * 0.13) * 0.2, cos(ang2) * 9.6)
		var look2 := Vector3(0.75, 1.35, 1.05)
		return [pos2, look2, 42.0]


func _ui_shift() -> float:
	if _mode == "title":
		# Arabic UI lives on the right, so pan the camera to put the cast on the left.
		return 1.62 if Loc.is_rtl() else -1.62
	elif _mode == "tally":
		return 0.0
	return 0.0


func _update_camera_snap() -> void:
	var p := _orbit_params()
	_cam_look = p[1]
	# pan camera along its right vector so the cast sits opposite the menu
	var dirv: Vector3 = (p[1] - p[0]).normalized()
	var rightv := dirv.cross(Vector3.UP).normalized()
	_cam_pos = p[0] + rightv * _ui_shift()
	_cam_look = p[1] + rightv * _ui_shift()
	_cam_fov = p[2]
	_apply_cam_immediate(0.0)


func _update_camera(delta: float) -> void:
	var p := _orbit_params()
	var dirv: Vector3 = (p[1] - p[0]).normalized()
	var rightv := dirv.cross(Vector3.UP).normalized()
	var tp: Vector3 = p[0] + rightv * _ui_shift()
	var tl: Vector3 = p[1] + rightv * _ui_shift()
	var k := 1.0 - exp(-2.4 * delta)
	_cam_pos = _cam_pos.lerp(tp, k)
	_cam_look = _cam_look.lerp(tl, k)
	_cam_fov = lerpf(_cam_fov, float(p[2]), k)
	_apply_cam_immediate(delta)


func _update_cutscene_camera(delta: float) -> void:
	var drift := Vector3(sin(_shot_t * 0.32) * 0.16, sin(_shot_t * 0.27 + 1.0) * 0.06, 0.0)
	# drift along the camera's right vector for a gentle push/orbit feel
	var dirv := (_shot_look - _shot_pos).normalized()
	var rightv := dirv.cross(Vector3.UP).normalized()
	var tp := _shot_pos + rightv * drift.x + Vector3(0, drift.y, 0) - dirv * (0.06 * sin(_shot_t * 0.22))
	var tl := _shot_look + Vector3(0, drift.y * 0.4, 0)
	var k := 1.0 - exp(-6.0 * delta)
	_cam_pos = _cam_pos.lerp(tp, k)
	_cam_look = _cam_look.lerp(tl, k)
	_cam_fov = lerpf(_cam_fov, _shot_fov, k)
	_apply_cam_immediate(delta)


func _apply_cam_immediate(_delta: float) -> void:
	if camera == null:
		return
	camera.fov = _cam_fov
	if (_cam_look - _cam_pos).length() > 0.05:
		camera.look_at_from_position(_cam_pos, _cam_look, Vector3.UP)


func refresh_layout() -> void:
	if _mode == "title":
		_update_camera_snap()
