class_name Stage
extends Node3D
## STAGE 1 — "Shore of the First Dawn"
## Builds the 3D corridor world, hazards, crates, enemies, fruits, props, camera rail, lighting & game logic.

signal stats_changed
signal act_banner_requested(act: int)
signal toast_requested(key: String)
signal hint_requested(key: String, seconds: float)
signal boss_changed(active: bool, hp: int, max_hp: int)

const CHASE_SPEED := 5.4
const BRIDGE_S0 := 204.0
const BRIDGE_S1 := 228.0
const GAP_STARTS := [36.0, 72.0, 108.0, 152.0, 264.0, 300.0, 316.0, 348.0, 368.0, 388.0]
const ACT_PALETTES := {
	1: {
		"sky_top": Color("125aad"), "sky_horizon": Color("ffc97d"), "ground_horizon": Color("ffc97d"), "ground_bottom": Color("0b3b5e"),
		"fog": Color("ffcf8c"), "fog_density": 0.0042, "sun_color": Color("ffedc4"), "sun_energy": 1.22, "ambient": 0.47,
		"ocean_deep": Color(0.015, 0.25, 0.44), "ocean_shallow": Color(0.035, 0.58, 0.70), "ocean_foam": Color(0.95, 1.0, 0.97),
		"post_tint": Color(1.0, 0.86, 0.68), "post_tint_strength": 0.04, "post_grain": 0.018, "post_vig": 0.35, "post_edge": Color(1.0, 0.72, 0.32),
	},
	2: {
		"sky_top": Color("15468f"), "sky_horizon": Color("ffb968"), "ground_horizon": Color("ffb968"), "ground_bottom": Color("103457"),
		"fog": Color("f7bd7e"), "fog_density": 0.0052, "sun_color": Color("ffd396"), "sun_energy": 1.14, "ambient": 0.45,
		"ocean_deep": Color(0.025, 0.21, 0.38), "ocean_shallow": Color(0.07, 0.52, 0.60), "ocean_foam": Color(1.0, 0.94, 0.84),
		"post_tint": Color(1.0, 0.82, 0.62), "post_tint_strength": 0.05, "post_grain": 0.022, "post_vig": 0.39, "post_edge": Color(1.0, 0.68, 0.28),
	},
	3: {
		"sky_top": Color("18104a"), "sky_horizon": Color("ff6f4c"), "ground_horizon": Color("ff7f5a"), "ground_bottom": Color("191333"),
		"fog": Color("6e3f72"), "fog_density": 0.0074, "sun_color": Color("ffa172"), "sun_energy": 0.98, "ambient": 0.40,
		"ocean_deep": Color(0.06, 0.05, 0.22), "ocean_shallow": Color(0.24, 0.14, 0.42), "ocean_foam": Color(1.0, 0.66, 0.48),
		"post_tint": Color(0.82, 0.76, 1.0), "post_tint_strength": 0.055, "post_grain": 0.026, "post_vig": 0.44, "post_edge": Color(0.78, 0.42, 1.0),
	},
}

var game: Node = null
var player: Player = null
var vfx: Vfx = null
var world_root: Node3D
var ground_body: StaticBody3D
var camera: Camera3D
var world_env: WorldEnvironment
var env: Environment
var sky_mat: ProceduralSkyMaterial
var sun_light: DirectionalLight3D
var fill_light: DirectionalLight3D
var ocean_mat: ShaderMaterial
var foam_mat: ShaderMaterial

var crates: Array[Crate] = []
var enemies: Array[Enemy] = []
var projectiles: Array = []
var plank_tiles: Array[Dictionary] = []
var _sway_crowns: Array[Dictionary] = []
var _sway_bushes: Array[Dictionary] = []
var _torch_glows: Array[Dictionary] = []
var _clouds: Array[Dictionary] = []
var _birds: Array[Dictionary] = []
var _banners: Array[Dictionary] = []
var _islands: Array[Dictionary] = []
var _ambient_pollen: CPUParticles3D
var _ambient_leaves: CPUParticles3D
var _ambient_embers: CPUParticles3D

var box_total := 0
var box_broken := 0
var fruits_total := 0
var _next_life_at := 100
var lives := 3
var deaths := 0
var hits_taken := 0
var run_time := 0.0
var finished := false
var respawning := false
var time_trial := false
var _t := 0.0
var _hints := {}
var _last_locked_toast := -10.0
var _new_record := false
var _final_stats := {}

# checkpoints
var cp_index := -1
var respawn_s := 3.0
var respawn_lat := 0.0
var respawn_tier := 1
var cp_positions: Array[Vector2] = []

# switch / portal / chase
var switched := false
var boss: Boss = null
var boss_defeated := false
var portal_energy := 0.0
var portal_node: Node3D
var portal_mat: ShaderMaterial
var portal_glow: MeshInstance3D
var portal_label: Label3D
var portal_particles: CPUParticles3D
var switch_node: Node3D
var lever_node: Node3D
var switch_lamp: MeshInstance3D
var switch_glow: MeshInstance3D
var switch_label: Label3D
var _lamp_off_mat: StandardMaterial3D
var _lamp_on_mat: StandardMaterial3D
var _switch_glow_off_mat: ShaderMaterial
var _switch_glow_on_mat: ShaderMaterial

var chase_active := false
var wall_s := -99.0
var wall_node: Node3D
var wall_mat: ShaderMaterial
var wall_dissolve := 0.0
var wall_positions: Array = []

# camera state
var _cam_behind := 6.4
var _cam_lateral := 0.0
var _cam_height := 3.25
var _cam_fov := 58.0
var _cam_ahead := 5.8
var _cam_lat_blend := 0.42
var _cam_look_y := 1.15
var _cam_pos := Vector3(0, 3.2, 10)
var _cam_look := Vector3(0, 1.2, -3)
var _shake_amp := 0.0
var _cam_kick := 0.0
var _cam_dip := 0.0
var _cam_roll := 0.0
var _sun_halo: MeshInstance3D
var _sun_core: MeshInstance3D

# fruits
var _fruits: Array[Dictionary] = []
var _fruit_mm: MultiMesh
var _fruit_mmi: MultiMeshInstance3D
var _tile_meshes := {}
var _env_cur := {}
var _env_snap := true
var _act := 1
var _end_sent := false


# ============================================================================
# BUILD
# ============================================================================
func _ready() -> void:
	vfx = game.vfx
	time_trial = bool(SaveData.time_trial)
	world_root = Node3D.new()
	world_root.name = "World"
	add_child(world_root)
	cp_positions = [Vector2(3.0, 0.0), Vector2(168.5, 0.0), Vector2(268.5, 0.0), Vector2(320.5, 0.0)]
	_build_environment()
	_build_ground()
	_build_planks()
	_build_landmarks()
	_build_props()
	_build_decor()
	_build_crates()
	_build_enemies()
	_build_fruits()
	_build_player()
	_build_ambient_fx()
	_build_camera()
	_act = act_for_s(player.s)
	_apply_env(0.0, true)
	Audio.play_music("stage", 0.8)
	if time_trial:
		call_deferred("_deferred_intro_hints")


func _deferred_intro_hints() -> void:
	hint_requested.emit("hint_move", 4.8)
	if time_trial:
		toast_requested.emit("hint_trial")


func _unhandled_input(event: InputEvent) -> void:
	pass


func act_for_s(s_val: float) -> int:
	if s_val >= Rail.ACT3_START:
		return 3
	if s_val >= Rail.ACT2_START:
		return 2
	return 1


# ------------------------------------------------------------------ environment
func _build_environment() -> void:
	env = Environment.new()
	env.background_mode = Environment.BG_SKY
	var sky := Sky.new()
	sky_mat = ProceduralSkyMaterial.new()
	sky_mat.sky_curve = 0.12
	sky_mat.ground_curve = 0.08
	sky_mat.sun_angle_max = 12.0
	sky_mat.sun_curve = 0.08
	sky_mat.sky_energy_multiplier = 1.0
	sky_mat.ground_energy_multiplier = 0.9
	sky.sky_material = sky_mat
	env.sky = sky
	env.ambient_light_source = Environment.AMBIENT_SOURCE_SKY
	env.ambient_light_sky_contribution = 1.0
	env.reflected_light_source = Environment.REFLECTION_SOURCE_SKY
	env.tonemap_mode = Environment.TONE_MAPPER_FILMIC
	env.tonemap_exposure = 0.98
	env.tonemap_white = 1.12
	env.adjustment_enabled = true
	env.adjustment_saturation = 1.08
	env.adjustment_contrast = 1.04
	env.adjustment_brightness = 1.0
	env.fog_enabled = true
	env.fog_light_energy = 0.9
	env.fog_sun_scatter = 0.25
	env.fog_sky_affect = 0.32
	env.fog_aerial_perspective = 0.4
	env.fog_height = 0.0
	env.fog_height_density = 0.0
	world_env = WorldEnvironment.new()
	world_env.environment = env
	add_child(world_env)

	sun_light = DirectionalLight3D.new()
	sun_light.name = "Sun"
	sun_light.rotation_degrees = Vector3(-50.0, -34.0, 0.0)
	sun_light.shadow_enabled = bool(SaveData.shadows)
	sun_light.directional_shadow_mode = DirectionalLight3D.SHADOW_PARALLEL_2_SPLITS
	sun_light.directional_shadow_max_distance = 46.0
	sun_light.directional_shadow_split_1 = 0.28
	sun_light.shadow_bias = 0.045
	sun_light.shadow_normal_bias = 1.4
	sun_light.shadow_blur = 1.6
	sun_light.light_angular_distance = 1.1
	sun_light.shadow_opacity = 0.82
	add_child(sun_light)

	fill_light = DirectionalLight3D.new()
	fill_light.name = "FillLight"
	fill_light.rotation_degrees = Vector3(-28.0, 140.0, 0.0)
	fill_light.light_color = Color(0.55, 0.72, 1.0)
	fill_light.light_energy = 0.32
	fill_light.shadow_enabled = false
	add_child(fill_light)

	# Stylised ocean plane
	var ocean := MeshInstance3D.new()
	ocean.name = "Ocean"
	var pm := PlaneMesh.new()
	pm.size = Vector2(280.0, 640.0)
	pm.subdivide_width = 44
	pm.subdivide_depth = 78
	ocean.mesh = pm
	ocean_mat = ShaderMaterial.new()
	ocean_mat.shader = load("res://shaders/ocean.gdshader")
	ocean.material_override = ocean_mat
	ocean.position = Vector3(0, -1.25, -195.0)
	ocean.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	world_root.add_child(ocean)

	_env_cur = ACT_PALETTES[1].duplicate()
	_build_sky_life()


# ------------------------------------------------------------------ ground / tiles
func _tile_mesh(style: String) -> Mesh:
	if _tile_meshes.has(style):
		return _tile_meshes[style]
	var tmp := Assets.scene("ground_" + style).instantiate()
	var m := Assets.first_mesh(tmp)
	_tile_meshes[style] = m
	tmp.free()
	return m


func _skipped_ground(s0: float) -> bool:
	if s0 >= BRIDGE_S0 and s0 < BRIDGE_S1:
		return true
	for g in GAP_STARTS:
		if is_equal_approx(s0, g):
			return true
	return false


func _ground_exists_at(s_val: float) -> bool:
	if s_val < 0.0 or s_val >= Rail.STAGE_LENGTH:
		return false
	var s0 := floorf(s_val / 4.0) * 4.0
	return not _skipped_ground(s0)


func _build_ground() -> void:
	ground_body = StaticBody3D.new()
	ground_body.name = "GroundCollision"
	ground_body.collision_layer = 1
	ground_body.collision_mask = 0
	world_root.add_child(ground_body)

	var beach_xf: Array[Transform3D] = []
	var ruins_xf: Array[Transform3D] = []
	var tile_i := 0
	while tile_i * 4 < int(Rail.STAGE_LENGTH):
		var s0 := float(tile_i * 4)
		if not _skipped_ground(s0):
			var mid := s0 + 2.0
			var style := "beach" if s0 < Rail.ACT2_START else "ruins"
			var xf := Transform3D(Rail.basis(mid), Rail.to_world(mid, 0.0, 0.0))
			if style == "beach":
				beach_xf.append(xf)
			else:
				ruins_xf.append(xf)
			_add_box_collider(Vector3(7.8, 0.6, 4.0), Rail.to_world(mid, 0.0, -0.3), Rail.basis(mid))
		tile_i += 1
	_ground_multimesh("beach", beach_xf, true)
	_ground_multimesh("ruins", ruins_xf, true)

	# Side banks (visual only): lush strips across a narrow water channel
	var runs := [
		[0.0, 36.0, "beach"], [40.0, 72.0, "beach"], [76.0, 108.0, "beach"], [112.0, 128.0, "beach"],
		[128.0, 152.0, "ruins"], [156.0, 204.0, "ruins"], [228.0, 264.0, "ruins"], [268.0, 284.0, "ruins"],
		[284.0, 300.0, "ruins"], [304.0, 316.0, "ruins"], [320.0, 348.0, "ruins"], [352.0, 368.0, "ruins"],
		[372.0, 388.0, "ruins"], [392.0, 420.0, "ruins"],
	]
	var bank_beach: Array[Transform3D] = []
	var bank_ruins: Array[Transform3D] = []
	for r in runs:
		var a: float = r[0]
		var b: float = r[1]
		var style: String = r[2]
		var seg_len := 12.0
		var n := int(floor((b - a) / seg_len))
		for k in n:
			var mid := a + k * seg_len + seg_len * 0.5
			for sidei in [-1.0, 1.0]:
				var pos := Rail.to_world(mid, sidei * 13.75, -0.38)
				var bas := Rail.basis(mid).scaled(Vector3(1.85, 1.0, 3.0))
				var xf := Transform3D(bas, pos)
				if style == "beach":
					bank_beach.append(xf)
				else:
					bank_ruins.append(xf)
	_ground_multimesh("beach", bank_beach, false)
	_ground_multimesh("ruins", bank_ruins, false)
	_build_shore_foam()

	# Raised side platforms (secret nook + ruin high routes)
	_add_platform(56.0, 64.0, 5.95, 3.2, 0.65, "beach")
	_add_platform(136.0, 144.0, -2.2, 2.6, 1.15, "ruins")
	_add_platform(292.0, 300.0, 2.2, 2.6, 1.15, "ruins")


func _add_platform(s0: float, s1: float, lat_c: float, width: float, top_y: float, style: String) -> void:
	var mesh := _tile_mesh(style)
	var ss := s0 + 2.0
	while ss <= s1 - 2.0 + 0.01:
		var mi := MeshInstance3D.new()
		mi.mesh = mesh
		var bas := Rail.basis(ss).scaled(Vector3(width / 7.8, 1.0, 1.0))
		mi.transform = Transform3D(bas, Rail.to_world(ss, lat_c, top_y))
		world_root.add_child(mi)
		ss += 4.0
	var cs := CollisionShape3D.new()
	var bs := BoxShape3D.new()
	bs.size = Vector3(width, 0.6, s1 - s0)
	cs.shape = bs
	var mid := (s0 + s1) * 0.5
	cs.transform = Transform3D(Rail.basis(mid), Rail.to_world(mid, lat_c, top_y - 0.3))
	ground_body.add_child(cs)


func _add_box_collider(size: Vector3, pos: Vector3, bas: Basis) -> void:
	var cs := CollisionShape3D.new()
	var bs := BoxShape3D.new()
	bs.size = size
	cs.shape = bs
	cs.transform = Transform3D(bas, pos)
	ground_body.add_child(cs)


func _build_shore_foam() -> void:
	# Animated foam strips floating on the water channel beside the corridor (one draw call).
	var mat := ShaderMaterial.new()
	mat.shader = load("res://shaders/shore_foam.gdshader")
	foam_mat = mat
	var quad := QuadMesh.new()
	quad.size = Vector2(0.66, 4.06)
	var xforms: Array = []
	var tile_i := 0
	while tile_i * 4 < int(Rail.STAGE_LENGTH):
		var s0 := float(tile_i * 4)
		tile_i += 1
		if _skipped_ground(s0):
			continue
		var mid := s0 + 2.0
		for side in [-1.0, 1.0]:
			var bas := Rail.basis(mid) * Basis(Vector3.RIGHT, -PI * 0.5)
			xforms.append(Transform3D(bas, Rail.to_world(mid, side * 6.08, -1.22)))
	_scatter_multimesh(quad, mat, xforms, "ShoreFoam")


func _ground_multimesh(style: String, xforms: Array, shadows: bool) -> void:
	if xforms.is_empty():
		return
	var mm := MultiMesh.new()
	mm.transform_format = MultiMesh.TRANSFORM_3D
	mm.mesh = _tile_mesh(style)
	mm.instance_count = xforms.size()
	for i in xforms.size():
		mm.set_instance_transform(i, xforms[i])
	var mmi := MultiMeshInstance3D.new()
	mmi.multimesh = mm
	mmi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	mmi.name = "Tiles_%s_%s" % [style, "main" if shadows else "banks"]
	world_root.add_child(mmi)


# ------------------------------------------------------------------ collapsing bridge
func _build_planks() -> void:
	var s0 := BRIDGE_S0
	while s0 < BRIDGE_S1:
		var mid := s0 + 2.0
		var visual := Assets.spawn("plank_tile", Rail.to_world(mid, 0.0, 0.0), Rail.yaw(mid), 1.0, world_root)
		var body := StaticBody3D.new()
		body.collision_layer = 1
		body.collision_mask = 0
		body.transform = Transform3D(Rail.basis(mid), Rail.to_world(mid, 0.0, 0.0))
		var cs := CollisionShape3D.new()
		var bs := BoxShape3D.new()
		bs.size = Vector3(7.8, 0.22, 4.0)
		cs.shape = bs
		cs.position = Vector3(0, -0.11, 0)
		body.add_child(cs)
		world_root.add_child(body)
		var base_pos := Rail.to_world(mid, 0.0, 0.0)
		plank_tiles.append({"s0": s0, "s1": s0 + 4.0, "mid": mid, "visual": visual, "body": body, "cs": cs, "state": "idle", "timer": 0.0, "base": base_pos, "vy": 0.0})
		s0 += 4.0


func _reset_planks() -> void:
	for p in plank_tiles:
		p["state"] = "idle"
		p["timer"] = 0.0
		p["vy"] = 0.0
		var vis: Node3D = p["visual"]
		vis.visible = true
		vis.position = p["base"]
		var body: StaticBody3D = p["body"]
		body.collision_layer = 1
		(body.get_child(0) as CollisionShape3D).set_deferred("disabled", false)


func _update_planks(delta: float) -> void:
	for p in plank_tiles:
		var vis: Node3D = p["visual"]
		match str(p["state"]):
			"idle":
				if not player.dead and player.s >= float(p["s0"]) - 0.15 and player.s <= float(p["s1"]) + 0.25 and absf(player.global_position.y - Player.FEET_OFFSET) < 0.32:
					p["state"] = "shaking"
					p["timer"] = 0.0
					Audio.play_sfx("collapse", 1.0 + randf_range(-0.15, 0.2), -7.0, 0.05)
			"shaking":
				p["timer"] += delta
				var tt: float = p["timer"]
				var bp: Vector3 = p["base"]
				vis.position = bp + Vector3(sin(tt * 64.0) * 0.035, 0.0, cos(tt * 51.0) * 0.022)
				if tt >= 0.5:
					p["state"] = "falling"
					p["vy"] = 0.0
					p["timer"] = 0.0
					var body: StaticBody3D = p["body"]
					body.collision_layer = 0
					(body.get_child(0) as CollisionShape3D).set_deferred("disabled", true)
					stage_sfx_collapse(p["mid"])
			"falling":
				p["timer"] += delta
				var vy: float = p["vy"] + 16.0 * delta
				p["vy"] = vy
				vis.position.y -= vy * delta
				vis.rotation.z += delta * 0.35
				if p["timer"] > 1.6:
					vis.visible = false
					p["state"] = "gone"


func stage_sfx_collapse(mid: float) -> void:
	# Splash below when a plank hits the water.
	vfx.splash(Rail.to_world(mid, 0.0, -1.05))


# ------------------------------------------------------------------ landmarks: portal, switch, wall
func _build_landmarks() -> void:
	# --- Warp Portal
	var p_pos := Rail.to_world(Rail.PORTAL_S, 0.0, 0.0)
	portal_node = Assets.spawn("warp_portal", p_pos, Rail.yaw(Rail.PORTAL_S), 1.0, world_root)
	var disc := MeshInstance3D.new()
	var dq := QuadMesh.new()
	dq.size = Vector2(2.82, 2.82)
	disc.mesh = dq
	portal_mat = ShaderMaterial.new()
	portal_mat.shader = load("res://shaders/portal.gdshader")
	portal_mat.set_shader_parameter("color_a", Color(0.2, 0.22, 0.6))
	portal_mat.set_shader_parameter("color_b", Color(0.45, 0.22, 0.66))
	portal_mat.set_shader_parameter("color_c", Color(0.62, 0.58, 0.95))
	portal_mat.set_shader_parameter("energy", 0.12)
	portal_mat.set_shader_parameter("spin_speed", 0.55)
	disc.material_override = portal_mat
	disc.position = Vector3(0, 2.16, 0.02)
	disc.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	portal_node.add_child(disc)

	portal_glow = MeshInstance3D.new()
	var gq := QuadMesh.new()
	gq.size = Vector2(5.4, 5.4)
	portal_glow.mesh = gq
	var pgm := Assets.make_glow_texture(Color(0.35, 0.95, 0.85, 0.8), 0.0, 2.0)
	portal_glow.material_override = pgm
	portal_glow.position = Vector3(0, 2.16, 0.45)
	portal_glow.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	portal_glow.visible = false
	portal_node.add_child(portal_glow)

	portal_label = Label3D.new()
	portal_label.font = UIKit.body_font(900)
	portal_label.font_size = 76
	portal_label.pixel_size = 0.0068
	portal_label.modulate = Color("ffd27a")
	portal_label.outline_size = 26
	portal_label.outline_modulate = Color("1a0b20")
	portal_label.billboard = BaseMaterial3D.BILLBOARD_ENABLED
	portal_label.position = Vector3(0, 5.05, 0)
	portal_label.text = Loc.t("portal_sealed")
	portal_label.double_sided = true
	portal_node.add_child(portal_label)

	portal_particles = CPUParticles3D.new()
	portal_particles.amount = 26
	portal_particles.lifetime = 1.7
	portal_particles.preprocess = 0.2
	portal_particles.randomness = 0.8
	portal_particles.emission_shape = CPUParticles3D.EMISSION_SHAPE_SPHERE
	portal_particles.emission_sphere_radius = 1.25
	portal_particles.direction = Vector3.UP
	portal_particles.spread = 180.0
	portal_particles.initial_velocity_min = 0.3
	portal_particles.initial_velocity_max = 1.4
	portal_particles.gravity = Vector3(0, 0.7, 0)
	portal_particles.angular_velocity_min = -180.0
	portal_particles.angular_velocity_max = 180.0
	portal_particles.scale_amount_min = 0.45
	portal_particles.scale_amount_max = 1.1
	portal_particles.color = Color(0.55, 0.97, 0.92, 0.9)
	var pq := QuadMesh.new()
	pq.size = Vector2(0.24, 0.24)
	portal_particles.mesh = pq
	portal_particles.material_override = _make_particle_add_mat()
	portal_particles.position = Vector3(0, 2.16, 0.25)
	portal_particles.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	portal_particles.emitting = false
	portal_node.add_child(portal_particles)

	# --- Nitro Switch
	switch_node = Assets.spawn("nitro_switch", Rail.to_world(Rail.SWITCH_S, 2.25, 0.0), Rail.yaw(Rail.SWITCH_S), 1.0, world_root)
	lever_node = Assets.find_node(switch_node, "Lever") as Node3D
	switch_lamp = Assets.find_node(switch_node, "Lamp") as MeshInstance3D
	_lamp_off_mat = _emissive_mat(Color("ff4a33"), Color("ff2a1a"), 3.0)
	_lamp_on_mat = _emissive_mat(Color("86ff9a"), Color("3dff6e"), 3.2)
	if switch_lamp:
		switch_lamp.material_override = _lamp_off_mat
	switch_glow = MeshInstance3D.new()
	var sgq := QuadMesh.new()
	sgq.size = Vector2(2.4, 2.4)
	switch_glow.mesh = sgq
	_switch_glow_off_mat = Assets.make_glow_texture(Color(1.0, 0.32, 0.22, 0.6), 0.42, 2.0)
	_switch_glow_on_mat = Assets.make_glow_texture(Color(0.4, 1.0, 0.55, 0.85), 0.62, 2.0)
	switch_glow.material_override = _switch_glow_off_mat
	switch_glow.position = Vector3(0, 1.45, 0)
	switch_glow.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	switch_node.add_child(switch_glow)
	switch_label = Label3D.new()
	switch_label.font = UIKit.body_font(900)
	switch_label.font_size = 64
	switch_label.pixel_size = 0.0062
	switch_label.modulate = Color("ffd27a")
	switch_label.outline_size = 24
	switch_label.outline_modulate = Color("1a0b20")
	switch_label.billboard = BaseMaterial3D.BILLBOARD_ENABLED
	switch_label.position = Vector3(0, 2.75, 0)
	switch_label.text = Loc.t("switch_tag")
	switch_label.double_sided = true
	switch_node.add_child(switch_label)

	# --- The Gloom Wall (chase hazard)
	wall_node = Node3D.new()
	wall_node.visible = false
	world_root.add_child(wall_node)
	wall_mat = ShaderMaterial.new()
	wall_mat.shader = load("res://shaders/gloom_wall.gdshader")
	wall_mat.set_shader_parameter("dissolve", 0.0)
	var wsm := SphereMesh.new()
	wsm.radius = 1.0
	wsm.height = 2.0
	wsm.radial_segments = 28
	wsm.rings = 14
	for i in 3:
		var mi := MeshInstance3D.new()
		mi.mesh = wsm
		mi.material_override = wall_mat
		mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		if i == 0:
			mi.position = Vector3(0, 2.45, 0)
			mi.scale = Vector3(7.8, 5.6, 4.7)
		elif i == 1:
			mi.position = Vector3(3.2, 4.6, 1.6)
			mi.scale = Vector3(4.2, 3.4, 3.6)
		else:
			mi.position = Vector3(-3.6, 3.4, 2.0)
			mi.scale = Vector3(3.6, 3.0, 3.2)
		wall_node.add_child(mi)
	var wglow := MeshInstance3D.new()
	var wgq := QuadMesh.new()
	wgq.size = Vector2(16.0, 13.0)
	wglow.mesh = wgq
	wglow.material_override = Assets.make_glow_texture(Color(0.6, 0.25, 1.0, 0.45), 0.55, 2.4)
	wglow.position = Vector3(0, 3.0, 2.2)
	wglow.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	wall_node.add_child(wglow)
	var wp := CPUParticles3D.new()
	wp.amount = 40
	wp.lifetime = 1.15
	wp.preprocess = 0.6
	wp.randomness = 0.7
	wp.emission_shape = CPUParticles3D.EMISSION_SHAPE_BOX
	wp.emission_box_extents = Vector3(5.5, 3.0, 2.5)
	wp.direction = Vector3(0, 0.25, 1.0)
	wp.spread = 32.0
	wp.initial_velocity_min = 2.5
	wp.initial_velocity_max = 6.0
	wp.gravity = Vector3(0, 0.6, 0)
	wp.scale_amount_min = 0.35
	wp.scale_amount_max = 1.0
	wp.color = Color(0.72, 0.4, 1.0, 0.85)
	wp.hue_variation_min = -0.08
	wp.hue_variation_max = 0.12
	var wpq := QuadMesh.new()
	wpq.size = Vector2(0.28, 0.28)
	wp.mesh = wpq
	wp.material_override = _make_particle_add_mat()
	wp.position = Vector3(0, 2.8, 0.5)
	wp.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	wall_node.add_child(wp)


func _make_particle_add_mat() -> StandardMaterial3D:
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


func _emissive_mat(albedo: Color, emission: Color, energy: float) -> StandardMaterial3D:
	var m := StandardMaterial3D.new()
	m.albedo_color = albedo
	m.emission_enabled = true
	m.emission = emission
	m.emission_energy_multiplier = energy
	m.roughness = 0.25
	return m


# ------------------------------------------------------------------ props
func _spawn_prop(asset: String, s_val: float, lat: float, y: float, scale_f: float = 1.0, rot_deg: float = 0.0) -> Node3D:
	var n := Assets.spawn(asset, Rail.to_world(s_val, lat, y), Rail.yaw(s_val) + deg_to_rad(rot_deg), scale_f, world_root)
	return n


func _add_palm(s_val: float, lat: float, y: float, scale_f: float = 1.0, rot_deg: float = 0.0) -> void:
	var palm := Assets.spawn("palm", Rail.to_world(s_val, lat, y), Rail.yaw(s_val) + deg_to_rad(rot_deg), scale_f, world_root)
	if palm == null:
		return
	var crown := Assets.find_node(palm, "Crown") as Node3D
	if crown:
		_sway_crowns.append({"node": crown, "phase": randf_range(0.0, TAU), "speed": randf_range(0.85, 1.2), "base_y": crown.position.y})


func _add_bush(s_val: float, lat: float, y: float, scale_f: float = 1.0) -> void:
	var b := Assets.spawn("bush", Rail.to_world(s_val, lat, y), Rail.yaw(s_val) + randf_range(0.0, TAU), scale_f, world_root)
	if b:
		_sway_bushes.append({"node": b, "phase": randf_range(0.0, TAU), "speed": randf_range(1.2, 1.9)})


func _add_rock(asset: String, s_val: float, lat: float, y: float, scale_f: float = 1.0, rot_deg: float = 0.0) -> void:
	_spawn_prop(asset, s_val, lat, y, scale_f, rot_deg)


func _add_torch(s_val: float, lat: float, y: float = 0.0, scale_f: float = 1.0) -> void:
	var t := Assets.spawn("torch", Rail.to_world(s_val, lat, y), Rail.yaw(s_val), scale_f, world_root)
	if t == null:
		return
	_add_flame(t, Vector3(0, 1.95 * scale_f, 0))


func _add_flame(parent: Node3D, local_pos: Vector3) -> void:
	var p := CPUParticles3D.new()
	p.amount = 12
	p.lifetime = 0.55
	p.preprocess = 0.45
	p.randomness = 0.5
	p.emission_shape = CPUParticles3D.EMISSION_SHAPE_SPHERE
	p.emission_sphere_radius = 0.11
	p.direction = Vector3.UP
	p.spread = 16.0
	p.initial_velocity_min = 0.7
	p.initial_velocity_max = 1.8
	p.gravity = Vector3(0, 1.1, 0)
	p.scale_amount_min = 0.5
	p.scale_amount_max = 1.15
	p.color = Color(1.0, 0.6, 0.22, 0.9)
	p.hue_variation_min = -0.04
	p.hue_variation_max = 0.04
	var q := QuadMesh.new()
	q.size = Vector2(0.3, 0.3)
	p.mesh = q
	p.material_override = _make_particle_add_mat()
	p.position = local_pos
	p.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	parent.add_child(p)
	var halo := MeshInstance3D.new()
	var hq := QuadMesh.new()
	hq.size = Vector2(1.8, 1.8)
	halo.mesh = hq
	halo.material_override = Assets.make_glow_texture(Color(1.0, 0.58, 0.22, 0.65), 0.42, 2.1)
	halo.position = local_pos + Vector3(0, 0.12, 0)
	halo.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	parent.add_child(halo)
	_torch_glows.append({"node": halo, "phase": randf_range(0.0, TAU)})


func _build_props() -> void:
	# --- landmarks: arches, totems, portal framed by totems
	for a in [134.0, 188.0, 236.0, 286.0, 334.0, 380.0]:
		_spawn_prop("arch_ruin", a, 0.0, 0.0, 1.0, 0.0)
	for t in [[2.0, 9.6, -0.38, 1.15], [230.0, 8.8, -0.38, 1.25], [230.0, -8.8, -0.38, 1.25], [310.0, 8.8, -0.38, 1.2], [328.0, -8.8, -0.38, 1.2], [407.5, 8.2, -0.38, 1.3], [407.5, -8.2, -0.38, 1.3]]:
		_spawn_prop("totem", t[0], t[1], t[2], t[3], 0.0)

	# --- palms
	var palms := [
		# Act 1
		[5.0, 9.0, -0.38, 1.05], [12.0, 12.0, -0.38, 1.2], [21.0, 8.5, -0.38, 0.95], [28.0, 11.5, -0.38, 1.1],
		[45.0, 9.0, -0.38, 1.05], [52.0, 13.0, -0.38, 1.25], [64.0, 13.5, -0.38, 1.1], [69.0, 9.2, -0.38, 0.95],
		[80.0, 8.4, -0.38, 1.05], [88.0, 12.0, -0.38, 1.25], [98.0, 9.0, -0.38, 1.1], [105.0, 14.0, -0.38, 1.2],
		[118.0, 9.5, -0.38, 1.0], [124.0, 13.0, -0.38, 1.15],
		[8.0, -10.5, -0.38, 1.15], [16.0, -8.6, -0.38, 0.95], [25.0, -13.0, -0.38, 1.2], [33.0, -9.0, -0.38, 1.0],
		[43.0, -12.5, -0.38, 1.2], [50.0, -8.6, -0.38, 0.95], [66.0, -13.5, -0.38, 1.2], [71.0, -9.0, -0.38, 1.0],
		[83.0, -12.0, -0.38, 1.15], [90.0, -8.4, -0.38, 1.0], [100.0, -12.5, -0.38, 1.2], [107.0, -9.2, -0.38, 1.0],
		[116.0, -12.0, -0.38, 1.1], [122.0, -8.8, -0.38, 0.95],
		# secret nook hiding palms
		[54.6, 3.35, 0.0, 1.02], [63.4, 7.0, 0.65, 1.0], [60.5, 8.6, -0.38, 1.12],
		# Act 2
		[131.0, 9.2, -0.38, 1.05], [138.0, 12.8, -0.38, 1.15], [147.0, 8.6, -0.38, 0.95], [158.0, 12.2, -0.38, 1.1],
		[165.0, 8.8, -0.38, 1.0], [173.0, 13.0, -0.38, 1.15], [185.0, 9.5, -0.38, 1.0], [192.0, 13.6, -0.38, 1.2],
		[210.0, 9.0, -0.38, 1.0], [222.0, 13.2, -0.38, 1.15], [234.0, 8.8, -0.38, 1.0], [242.0, 12.8, -0.38, 1.1],
		[252.0, 9.0, -0.38, 1.0], [260.0, 13.0, -0.38, 1.15], [271.0, 9.4, -0.38, 1.0], [279.0, 12.8, -0.38, 1.1],
		[134.0, -9.0, -0.38, 1.0], [143.0, -12.6, -0.38, 1.15], [160.0, -8.8, -0.38, 1.0], [169.0, -12.8, -0.38, 1.15],
		[180.0, -9.5, -0.38, 1.0], [189.0, -13.0, -0.38, 1.1], [214.0, -9.0, -0.38, 1.0], [226.0, -12.8, -0.38, 1.12],
		[237.0, -8.8, -0.38, 1.0], [246.0, -13.0, -0.38, 1.15], [256.0, -9.2, -0.38, 1.0], [262.0, -12.5, -0.38, 1.1],
		[275.0, -9.0, -0.38, 1.0],
		# Act 3
		[287.0, 9.0, -0.38, 1.05], [297.0, 12.8, -0.38, 1.1], [307.0, 9.2, -0.38, 1.0], [314.0, 12.4, -0.38, 1.15],
		[322.0, 9.0, -0.38, 1.0], [330.0, 12.6, -0.38, 1.1], [340.0, 9.3, -0.38, 1.0], [346.0, 12.8, -0.38, 1.1],
		[356.0, 9.2, -0.38, 1.0], [365.0, 12.6, -0.38, 1.1], [375.0, 9.0, -0.38, 1.0], [386.0, 12.4, -0.38, 1.1],
		[396.0, 9.4, -0.38, 1.0], [408.0, 12.8, -0.38, 1.15], [416.0, 9.2, -0.38, 1.05],
		[290.0, -9.0, -0.38, 1.0], [297.0, -12.5, -0.38, 1.1], [309.0, -9.2, -0.38, 1.0], [313.0, -12.0, -0.38, 1.05],
		[323.0, -9.0, -0.38, 1.0], [335.0, -12.6, -0.38, 1.1], [343.0, -9.2, -0.38, 1.0], [356.0, -12.8, -0.38, 1.1],
		[364.0, -9.2, -0.38, 1.0], [376.0, -12.5, -0.38, 1.1], [384.0, -9.0, -0.38, 1.0], [396.0, -12.8, -0.38, 1.1],
		[406.0, -9.2, -0.38, 1.0], [415.0, -12.4, -0.38, 1.1],
	]
	for p in palms:
		_add_palm(p[0], p[1], p[2], p[3], randf_range(0.0, 360.0))

	# --- bushes (banks + a few corridor corners)
	var rng := RandomNumberGenerator.new()
	rng.seed = 20261214
	for s_val in [3.0, 11.0, 19.0, 27.0, 44.0, 55.0, 70.0, 84.0, 96.0, 104.0, 119.0, 130.0, 140.0, 150.0, 164.0, 176.0, 190.0, 200.0, 231.0, 240.0, 250.0, 261.0, 272.0, 279.0, 289.0, 303.0, 312.0, 325.0, 338.0, 350.0, 362.0, 374.0, 384.0, 398.0, 412.0]:
		if not _ground_exists_at(s_val):
			continue
		for sidei in [-1.0, 1.0]:
			_add_bush(s_val + rng.randf_range(-2.2, 2.2), sidei * rng.randf_range(7.0, 8.4), -0.38, rng.randf_range(0.85, 1.3))
	for c in [[6.0, 3.45, 0.0], [31.0, -3.4, 0.0], [67.0, -3.45, 0.0], [78.0, 3.4, 0.0], [100.0, -3.45, 0.0], [126.0, 3.4, 0.0], [156.5, 3.4, 0.0], [174.5, -3.4, 0.0], [229.0, -3.4, 0.0], [267.0, 3.4, 0.0], [285.0, 3.4, 0.0], [305.0, 3.4, 0.0], [321.0, -3.35, 0.0], [336.0, 3.4, 0.0], [354.0, -3.4, 0.0], [393.5, 3.45, 0.0]]:
		if _ground_exists_at(c[0]):
			_add_bush(c[0], c[1], c[2], 0.72)

	# --- rocks on banks
	for k in 24:
		var s_val := 4.0 + k * 17.3 + rng.randf_range(-3.0, 3.0)
		if not _ground_exists_at(s_val):
			continue
		for sidei in [-1.0, 1.0]:
			if rng.randf() < 0.25:
				continue
			var asset: String = ["rock_a", "rock_b", "rock_c"][rng.randi() % 3]
			_add_rock(asset, s_val + rng.randf_range(-2.0, 2.0), sidei * rng.randf_range(8.2, 15.5), -0.38, rng.randf_range(0.8, 2.2), rng.randf_range(0.0, 360.0))
	# distant sea stacks for depth & fog layering
	for k in 12:
		var s_val := 20.0 + k * 35.0
		var sidei := 1.0 if k % 2 == 0 else -1.0
		_add_rock(["rock_c", "rock_a"][k % 2], s_val, sidei * (30.0 + 6.0 * (k % 3)), -1.8, 4.2 + 1.4 * (k % 3), rng.randf_range(0.0, 360.0))

	# --- ruin pillars
	var pillars := [
		[130.0, 8.8, 1.1], [134.5, 12.5, 1.3], [142.5, 8.4, 1.0], [158.0, 9.0, 1.1], [163.0, 13.0, 1.25], [174.0, 8.8, 1.0], [183.0, 12.6, 1.15], [190.0, 8.6, 1.0],
		[210.0, 9.0, 1.0], [219.0, 12.4, 1.2], [231.0, 9.0, 1.05], [246.0, 12.8, 1.2], [258.0, 8.6, 1.0], [270.0, 9.0, 1.05], [278.0, 12.4, 1.1],
		[136.0, -9.0, 1.05], [148.0, -12.3, 1.15], [166.0, -8.8, 1.0], [176.0, -12.5, 1.15], [186.0, -8.8, 1.0], [198.0, -12.2, 1.1], [212.0, -9.0, 1.0],
		[221.0, -12.8, 1.15], [240.0, -8.8, 1.0], [252.0, -12.6, 1.15], [261.0, -8.8, 1.0], [275.0, -12.4, 1.1],
		[288.5, -8.8, 1.05], [296.0, -12.2, 1.15], [306.0, 9.0, 1.0], [313.5, -12.4, 1.1], [322.0, -8.8, 1.0], [330.0, -12.4, 1.1], [338.0, 9.0, 1.0],
		[344.0, 12.4, 1.1], [356.0, -12.4, 1.1], [362.0, 9.0, 1.0], [374.0, 12.4, 1.1], [384.0, -9.0, 1.0], [394.0, -12.4, 1.1], [399.0, 8.8, 1.05], [410.0, 12.4, 1.1],
	]
	for p in pillars:
		_spawn_prop("pillar", p[0], p[1], -0.38, p[2], 0.0)

	# --- torches & barrels
	for t in [[6.5, -3.5, 0.0], [30.0, 3.5, 0.0], [64.5, 3.45, 0.0], [90.0, -3.5, 0.0], [121.0, 3.45, 0.0], [143.8, -3.5, 0.0], [170.0, 3.5, 0.0], [200.0, -3.5, 0.0], [232.0, 3.45, 0.0], [260.0, -3.5, 0.0], [287.2, -3.5, 0.0], [322.0, 3.5, 0.0], [340.0, -3.5, 0.0], [353.0, 3.5, 0.0], [394.5, -3.5, 0.0], [418.0, 3.3, 0.0], [418.0, -3.3, 0.0]]:
		_add_torch(t[0], t[1], t[2], 1.0)
	for b in [[22.0, 3.55, 0.0], [69.0, -3.55, 0.0], [141.0, 3.5, 0.0], [231.0, -3.5, 0.0], [270.5, 3.5, 0.0], [306.0, -3.5, 0.0], [338.0, -3.5, 0.0], [366.0, -3.4, 0.0], [393.5, 3.5, 0.0]]:
		if _ground_exists_at(b[0]):
			_spawn_prop("barrel", b[0], b[1], b[2], 1.0, 0.0)


# ------------------------------------------------------------------ crates
func _add_crate(kind_str: String, s_val: float, lat: float, extra: Dictionary = {}) -> void:
	var kind: int = Crate.Kind.STANDARD
	match kind_str:
		"std": kind = Crate.Kind.STANDARD
		"multi": kind = Crate.Kind.MULTIBOUNCE
		"mystery": kind = Crate.Kind.MYSTERY
		"checkpoint": kind = Crate.Kind.CHECKPOINT
		"tnt": kind = Crate.Kind.TNT
		"nitro": kind = Crate.Kind.NITRO
		"iron": kind = Crate.Kind.IRON
	var c := Crate.new()
	world_root.add_child(c)
	c.setup(self, kind, s_val, lat, extra)
	crates.append(c)
	if c.is_breakable():
		box_total += 1


func _build_crates() -> void:
	var Y := {"y": 0.65}
	var YR := {"y": 1.15}
	var G := {"golden": true}
	var data := [
		# ---------------- ACT I
		["std", 9.0, 0.0, {}], ["std", 13.0, 1.7, {}], ["multi", 17.0, -1.5, {}],
		["std", 48.0, -1.7, {}], ["std", 48.0, 0.0, {}], ["std", 48.0, 1.7, {}],
		["mystery", 58.0, 2.4, {}],
		["std", 57.0, 5.2, Y], ["std", 59.6, 6.6, Y], ["mystery", 62.0, 5.4, Y],
		["std", 83.0, -2.2, {}], ["std", 93.0, 2.2, {}], ["multi", 102.0, 0.0, {}],
		["std", 121.0, -2.2, {}], ["mystery", 123.5, 2.2, {}],
		# ---------------- ACT II
		["std", 132.0, -2.0, {}], ["std", 133.5, 0.0, {}], ["std", 135.0, 2.0, {}],
		["std", 140.0, -2.2, YR], ["mystery", 142.0, -2.6, YR],
		["iron", 160.0, -3.0, {}], ["iron", 160.0, 3.0, {}], ["tnt", 162.0, 0.0, {}], ["std", 164.0, -1.5, {}], ["std", 164.0, 1.5, {}],
		["std", 168.0, 2.4, {}], ["checkpoint", 172.0, 0.0, {}],
		["std", 214.0, 0.0, {}],
		["mystery", 232.0, 2.6, {}], ["std", 236.0, -2.6, {}], ["std", 246.0, 2.6, {}],
		["nitro", 256.0, -2.4, {}], ["nitro", 256.0, 2.4, {}], ["std", 258.0, 0.0, {}],
		["std", 270.0, -2.2, {}], ["checkpoint", 272.0, 0.0, {}], ["multi", 274.5, 2.2, {}], ["tnt", 278.5, 0.0, {}],
		# ---------------- ACT III
		["mystery", 288.0, 0.0, G], ["std", 292.0, -2.2, {}], ["std", 294.0, -2.2, {}], ["std", 296.0, 2.2, YR],
		["std", 308.0, -2.2, {}], ["tnt", 312.0, 0.0, {}], ["checkpoint", 324.0, 0.0, {}], ["std", 328.0, -2.0, {}],
		["nitro", 342.0, -2.5, {}], ["nitro", 342.0, 2.5, {}], ["std", 344.0, 0.0, {}],
		["std", 358.0, 2.4, {}], ["mystery", 360.0, -2.4, {}], ["std", 378.0, -2.2, {}], ["std", 380.0, 2.2, {}],
		["std", 394.0, 0.0, {}], ["nitro", 397.0, -2.4, {}], ["nitro", 397.0, 0.0, {}], ["nitro", 397.0, 2.4, {}],
		["std", 405.4, -1.6, {}],
	]
	for d in data:
		_add_crate(d[0], d[1], d[2], d[3])


# ------------------------------------------------------------------ enemies
func _build_enemies() -> void:
	var data := [
		["scuttle", 86.0, 0.0, {"amp": 2.2, "phase": 0.0}],
		["scuttle", 95.0, -1.6, {"amp": 1.2, "phase": 2.0}],
		["spike", 118.5, 0.0, {}],
		["hound", 146.0, 1.5, {}],
		["scuttle", 166.0, -2.2, {"amp": 1.0, "phase": 1.0}],
		["spike", 238.0, -1.7, {}],
		["scuttle", 243.0, 0.0, {"amp": 2.1, "phase": 0.6}],
		["spike", 248.0, 1.7, {}],
		["hound", 252.0, 0.0, {}],
		["hound", 284.8, -1.8, {}],
		["scuttle", 307.5, 0.2, {"amp": 1.6, "phase": 0.4}],
		["spike", 329.0, 2.2, {}],
		["hound", 356.0, -1.5, {}],
		["scuttle", 376.0, 1.2, {"amp": 1.4, "phase": 1.3}],
		["hound", 401.5, -1.6, {}],
	]
	for d in data:
		var e := Enemy.new()
		world_root.add_child(e)
		e.setup(self, d[0], d[1], d[2], d[3])
		enemies.append(e)


# ------------------------------------------------------------------ fruits
func _add_fruit(s_val: float, lat: float, y: float = 0.95) -> void:
	_fruits.append({"s": s_val, "lat": lat, "y": y, "taken": false, "phase": randf_range(0.0, TAU)})


func _fruit_line(s0: float, s1: float, lat: float, count: int, y: float = 0.95) -> void:
	if count <= 0:
		return
	for i in count:
		var u := 0.5 if count == 1 else float(i) / float(count - 1)
		_add_fruit(lerpf(s0, s1, u), lat, y)


func _fruit_arc(s_c: float, lat: float, span: float, height: float, count: int, y_base: float = 0.95) -> void:
	if count <= 0:
		return
	for i in count:
		var u := 0.5 if count == 1 else float(i) / float(count - 1)
		var sv := s_c - span * 0.5 + span * u
		var yv := y_base + height * (1.0 - pow(2.0 * u - 1.0, 2.0))
		_add_fruit(sv, lat, yv)


func _build_fruits() -> void:
	# --- Act I
	_fruit_line(5.0, 19.0, 2.5, 5)
	_fruit_line(7.0, 21.0, -2.5, 5)
	_fruit_arc(17.0, -1.5, 4.0, 1.7, 5)
	_fruit_arc(38.0, 0.0, 5.4, 1.8, 6)
	_fruit_line(42.0, 70.0, 2.6, 8)
	_fruit_line(44.0, 70.0, -2.6, 8)
	_fruit_arc(48.0, 0.0, 5.2, 1.5, 6)
	_fruit_line(56.5, 62.5, 6.1, 5, 1.6)
	_fruit_arc(74.0, 0.0, 5.4, 1.8, 6)
	_fruit_line(77.0, 106.0, -2.5, 7)
	_fruit_line(80.0, 100.0, 2.5, 6)
	_fruit_arc(102.0, 0.0, 4.4, 1.7, 5)
	_fruit_arc(110.0, 0.0, 5.4, 1.8, 6)
	_fruit_line(113.0, 125.0, 2.5, 4)
	_fruit_line(114.0, 124.0, -2.5, 4)
	# --- Act II
	_fruit_line(129.0, 150.0, 2.5, 6)
	_fruit_line(146.0, 150.0, -2.5, 2)
	_fruit_line(137.0, 143.0, -2.2, 3, 2.08)
	_fruit_arc(154.0, 0.0, 5.4, 1.8, 6)
	_fruit_line(157.0, 176.0, 2.6, 5)
	_fruit_line(157.0, 159.0, -2.6, 2)
	_fruit_arc(162.0, 0.0, 4.6, 2.1, 6)
	_fruit_line(166.0, 180.0, -2.6, 4)
	_fruit_line(205.0, 227.0, -1.9, 6, 1.05)
	_fruit_line(207.0, 227.0, 1.9, 6, 1.05)
	_fruit_arc(214.0, 0.0, 4.0, 1.8, 5, 1.05)
	_fruit_line(229.0, 250.0, 2.45, 5)
	_fruit_line(229.0, 250.0, -2.45, 5)
	_fruit_line(252.0, 263.0, 1.4, 3)
	_fruit_arc(266.0, 0.0, 5.4, 1.8, 6)
	_fruit_line(269.0, 283.0, 2.5, 4)
	_fruit_line(270.0, 282.0, -2.5, 4)
	_fruit_arc(274.5, 2.2, 3.4, 1.8, 4)
	_fruit_arc(278.5, 0.0, 3.8, 1.9, 5)
	# --- Act III
	_fruit_line(285.0, 299.0, -2.5, 4)
	_fruit_line(285.0, 291.0, 2.5, 3)
	_fruit_line(293.0, 299.0, 2.2, 3, 2.08)
	_fruit_arc(288.0, 0.0, 3.4, 1.5, 3, 1.2)
	_fruit_arc(302.0, 0.0, 5.4, 1.8, 6)
	_fruit_line(305.0, 315.0, 2.4, 3)
	_fruit_arc(318.0, 0.0, 5.4, 1.8, 6)
	_fruit_line(321.0, 346.0, -2.4, 6)
	_fruit_line(332.0, 344.0, 2.4, 4)
	_fruit_arc(350.0, 0.0, 5.4, 1.8, 6)
	_fruit_line(354.0, 366.0, 2.4, 4)
	_fruit_arc(370.0, 0.0, 5.4, 1.8, 6)
	_fruit_line(373.0, 387.0, -2.3, 4)
	_fruit_arc(390.0, 0.0, 5.4, 1.8, 6)
	_fruit_line(393.0, 409.0, -1.8, 5)

	# Remove fruits that would sit inside crate meshes
	var filtered: Array[Dictionary] = []
	for f in _fruits:
		var ok := true
		for c in crates:
			if absf(f["s"] - c.s) < 0.82 and absf(f["lat"] - c.lateral) < 0.82 and absf(f["y"] - (c.base_y + 0.7)) < 1.0:
				ok = false
				break
		if ok:
			filtered.append(f)
	_fruits = filtered

	var tmp := Assets.scene("fruit").instantiate()
	var fm := Assets.first_mesh(tmp)
	tmp.free()
	var mm := MultiMesh.new()
	mm.transform_format = MultiMesh.TRANSFORM_3D
	mm.mesh = fm
	mm.instance_count = _fruits.size()
	_fruit_mm = mm
	_fruit_mmi = MultiMeshInstance3D.new()
	_fruit_mmi.multimesh = mm
	_fruit_mmi.name = "SunfruitField"
	_fruit_mmi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	world_root.add_child(_fruit_mmi)
	_update_fruits(0.0)


func _update_fruits(_delta: float) -> void:
	if _fruit_mm == null:
		return
	var scl := Vector3.ONE * 0.82
	for i in _fruits.size():
		var f: Dictionary = _fruits[i]
		if f["taken"]:
			_fruit_mm.set_instance_transform(i, Transform3D(Basis().scaled(Vector3.ZERO), Vector3.ZERO))
			continue
		var bob := sin(_t * 2.6 + float(f["phase"])) * 0.085
		var bas := Basis(Vector3.UP, _t * 1.9 + float(f["phase"])).scaled(scl)
		_fruit_mm.set_instance_transform(i, Transform3D(bas, Rail.to_world(f["s"], f["lat"], float(f["y"]) + bob)))


func _collect_fruits() -> void:
	if player == null or player.dead:
		return
	var pc := player.global_position
	for i in _fruits.size():
		var f: Dictionary = _fruits[i]
		if f["taken"]:
			continue
		if absf(float(f["s"]) - player.s) > 1.25:
			continue
		if absf(float(f["lat"]) - player.lateral) > 1.15:
			continue
		var fy: float = float(f["y"])
		if absf(pc.y - fy) > 1.35:
			continue
		f["taken"] = true
		var wpos := Rail.to_world(f["s"], f["lat"], fy)
		_fruit_mm.set_instance_transform(i, Transform3D(Basis().scaled(Vector3.ZERO), Vector3.ZERO))
		Audio.play_sfx("fruit", 1.0, -5.0, 0.05)
		vfx.spark_burst(wpos, Color("ffd257"), 5, 3.2, 140.0, 0.32, 0.16, -2.0)
		award_fruits(1, wpos, 0)


# ------------------------------------------------------------------ player & camera
func _build_player() -> void:
	player = Player.new()
	player.setup(self)
	player.name = "Rakkan"
	world_root.add_child(player)
	player.place_at(3.0, 0.0, 0.0)
	player.stats_changed.connect(_on_player_stats_changed)


func _build_camera() -> void:
	camera = Camera3D.new()
	camera.name = "StageCamera"
	camera.fov = 58.0
	camera.near = 0.1
	camera.far = 560.0
	camera.current = true
	add_child(camera)
	_sun_halo = MeshInstance3D.new()
	var hq := QuadMesh.new()
	hq.size = Vector2(100.0, 100.0)
	_sun_halo.mesh = hq
	_sun_halo.material_override = Assets.make_glow_texture(Color(1.0, 0.62, 0.28, 0.7), 0.45, 2.6)
	_sun_halo.position = Vector3(-150.0, 88.0, -390.0)
	_sun_halo.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	_sun_halo.extra_cull_margin = 220.0
	camera.add_child(_sun_halo)
	_sun_core = MeshInstance3D.new()
	var cq := QuadMesh.new()
	cq.size = Vector2(30.0, 30.0)
	_sun_core.mesh = cq
	_sun_core.material_override = Assets.make_glow_texture(Color(1.0, 0.9, 0.68, 0.95), 0.78, 1.7)
	_sun_core.position = Vector3(-150.0, 88.0, -389.0)
	_sun_core.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	_sun_core.extra_cull_margin = 220.0
	camera.add_child(_sun_core)
	_cam_snap()


func _camera_target_params() -> Dictionary:
	var s := player.s
	var p := {"behind": 6.4, "lateral": 0.0, "height": 3.25, "fov": 58.0, "ahead": 5.8, "lat_blend": 0.42, "look_y": 1.15}
	if s >= 80.0 and s <= 114.0 and not chase_active:
		# Act I jungle: side-scroll angle from the left
		p = {"behind": 4.4, "lateral": -5.6, "height": 2.75, "fov": 50.0, "ahead": 2.4, "lat_blend": 0.72, "look_y": 1.15}
	elif s >= 201.0 and s <= 231.0 and not chase_active:
		# Act II collapsing bridge: side-scroll angle from the right
		p = {"behind": 4.6, "lateral": 5.6, "height": 2.9, "fov": 50.0, "ahead": 2.4, "lat_blend": 0.72, "look_y": 1.15}
	elif chase_active and not switched:
		p = {"behind": 11.2, "lateral": 7.2, "height": 3.95, "fov": 66.0, "ahead": 5.2, "lat_blend": 0.4, "look_y": 1.2}
	return p


func _cam_snap() -> void:
	if player == null or camera == null:
		return
	var p := _camera_target_params()
	_cam_behind = p["behind"]; _cam_lateral = p["lateral"]; _cam_height = p["height"]; _cam_fov = p["fov"]
	_cam_ahead = p["ahead"]; _cam_lat_blend = p["lat_blend"]; _cam_look_y = p["look_y"]
	_cam_kick = 0.0
	_cam_dip = 0.0
	_cam_roll = 0.0
	_cam_pos = Rail.to_world(player.s - _cam_behind, _cam_lateral + player.lateral * 0.12, _cam_height)
	_cam_look = Rail.to_world(player.s + _cam_ahead, player.lateral * _cam_lat_blend, _cam_look_y)
	_apply_camera(0.0)


func _apply_camera(_delta: float) -> void:
	var dirv := _cam_look - _cam_pos
	if dirv.length() < 0.05:
		dirv = Rail.tangent(player.s)
	var sh := Vector3.ZERO
	if _shake_amp > 0.0005 and SaveData.screen_shake:
		sh = Vector3(randf_range(-1.0, 1.0), randf_range(-1.0, 1.0), randf_range(-0.6, 0.6)) * _shake_amp
	camera.fov = clampf(_cam_fov + _cam_kick, 40.0, 84.0)
	camera.look_at_from_position(_cam_pos + sh, _cam_look + sh * 0.4, Vector3.UP)
	if absf(_cam_roll) > 0.0001:
		camera.rotate_object_local(Vector3(0, 0, 1), _cam_roll)


func camera_shake(amount: float) -> void:
	_shake_amp = maxf(_shake_amp, amount)


func camera_kick(amount: float) -> void:
	_cam_kick = clampf(_cam_kick + amount, -2.0, 10.0)


func camera_dip(amount: float) -> void:
	_cam_dip = clampf(_cam_dip + amount, 0.0, 0.6)


func _update_camera(delta: float) -> void:
	if player == null or camera == null:
		return
	var p := _camera_target_params()
	var k := 1.0 - exp(-3.6 * delta)
	_cam_behind = lerpf(_cam_behind, p["behind"], k)
	_cam_lateral = lerpf(_cam_lateral, p["lateral"], k)
	_cam_height = lerpf(_cam_height, p["height"], k)
	_cam_fov = lerpf(_cam_fov, p["fov"], k)
	_cam_ahead = lerpf(_cam_ahead, p["ahead"], k)
	_cam_lat_blend = lerpf(_cam_lat_blend, p["lat_blend"], k)
	_cam_look_y = lerpf(_cam_look_y, p["look_y"], k)

	var desired_pos := Rail.to_world(player.s - _cam_behind, _cam_lateral + player.lateral * 0.12, _cam_height)
	desired_pos.y -= _cam_dip
	var desired_look := Rail.to_world(player.s + _cam_ahead, player.lateral * _cam_lat_blend, _cam_look_y)
	var kp := 1.0 - exp(-7.5 * delta)
	_cam_pos = _cam_pos.lerp(desired_pos, kp)
	_cam_look = _cam_look.lerp(desired_look, 1.0 - exp(-9.0 * delta))
	_shake_amp *= exp(-6.5 * delta)
	_cam_kick = lerpf(_cam_kick, 0.0, 1.0 - exp(-5.5 * delta))
	_cam_dip = lerpf(_cam_dip, 0.0, 1.0 - exp(-7.5 * delta))
	var lat_v := player.velocity.dot(Rail.right(player.s))
	var roll_target := clampf(-lat_v * 0.0065, -0.034, 0.034)
	if chase_active and not switched:
		roll_target += sin(_t * 1.7) * 0.008
	_cam_roll = lerpf(_cam_roll, roll_target, 1.0 - exp(-6.0 * delta))
	_apply_camera(delta)


# ------------------------------------------------------------------ main loop
func _process(delta: float) -> void:
	_t += delta
	if not finished:
		run_time += delta
	_update_camera(delta)
	_apply_env(delta, false)
	_update_sky_life(delta)
	_update_decor(delta)
	_update_ambient(delta)
	_update_fruits(delta)
	_update_foliage(delta)
	_update_portal_fx(delta)
	_animate_torches()
	_update_post_fx()
	if finished:
		return
	_check_hints()
	_update_planks(delta)
	_collect_fruits()
	if not player.dead:
		_check_switch_trigger()
		_check_portal_zone(delta)
		if switched and not boss_defeated and boss == null and not respawning and player.s > 399.6:
			_start_boss()


func _physics_process(delta: float) -> void:
	if finished or player == null:
		return
	# Projectiles
	_update_projectiles(delta)
	# Chase wall logic
	_update_chase(delta)


func _update_foliage(delta: float) -> void:
	for c in _sway_crowns:
		var n: Node3D = c["node"]
		if not is_instance_valid(n):
			continue
		var ph: float = c["phase"]
		var sp: float = c["speed"]
		n.rotation.x = sin(_t * 1.15 * sp + ph) * 0.055 + sin(_t * 2.1 * sp + ph * 1.7) * 0.018
		n.rotation.z = sin(_t * 0.9 * sp + ph * 1.3) * 0.065
		n.rotation.y = sin(_t * 0.55 * sp + ph) * 0.04
	for b in _sway_bushes:
		var bn: Node3D = b["node"]
		if not is_instance_valid(bn):
			continue
		var ph2: float = b["phase"]
		var sp2: float = b["speed"]
		bn.rotation.z = sin(_t * sp2 + ph2) * 0.055
		bn.rotation.x = sin(_t * sp2 * 0.77 + ph2 * 1.4) * 0.032


func _animate_torches() -> void:
	for g in _torch_glows:
		var n: MeshInstance3D = g["node"]
		if is_instance_valid(n):
			var ph: float = g["phase"]
			var sc := 1.0 + 0.1 * sin(_t * 8.5 + ph) + 0.04 * sin(_t * 17.0 + ph)
			n.scale = Vector3(sc, sc, sc)


func _update_post_fx() -> void:
	if game == null or game.post_fx == null or _env_cur.is_empty():
		return
	var tint: Color = _env_cur.get("post_tint", Color(1.0, 0.86, 0.68))
	var ts: float = float(_env_cur.get("post_tint_strength", 0.045))
	var vig: float = float(_env_cur.get("post_vig", 0.4))
	var grain: float = float(_env_cur.get("post_grain", 0.02))
	var edge: Color = _env_cur.get("post_edge", Color(1.0, 0.72, 0.32))
	var es := 0.0
	var pulse := 0.55
	var add := Color(0, 0, 0)
	var add_s := 0.0
	if player and player.golden_active():
		add = Color("ffc63d")
		add_s = 0.72 + 0.2 * sin(_t * 5.2)
	elif switched and not boss_defeated:
		add = Color("b56bff")
		add_s = 0.48 + 0.16 * sin(_t * 4.4)
	elif chase_active and not switched and player:
		var gap := clampf((player.s - (wall_s + 4.7)) / 12.0, 0.0, 1.0)
		add = Color("ff4f76")
		add_s = 0.18 + (1.0 - gap) * 0.62 + 0.08 * sin(_t * 8.0)
	if add_s > es:
		edge = add
		es = add_s
	game.post_fx.set_style(tint, ts, vig, grain, edge, es, pulse)


func _update_portal_fx(delta: float) -> void:
	if portal_mat == null:
		return
	if is_portal_open() and portal_energy < 1.0:
		portal_energy = minf(1.0, portal_energy + delta * 0.85)
		portal_mat.set_shader_parameter("energy", portal_energy)
		portal_mat.set_shader_parameter("spin_speed", 1.0 + portal_energy * 1.35)
		if portal_energy > 0.05:
			portal_glow.visible = true
			var gm: ShaderMaterial = portal_glow.material_override
			gm.set_shader_parameter("energy", 0.2 + portal_energy * 0.62 + 0.08 * sin(_t * 4.0))
	if portal_glow and portal_glow.visible:
		var gm2: ShaderMaterial = portal_glow.material_override
		gm2.set_shader_parameter("energy", 0.18 + portal_energy * 0.58 + 0.06 * sin(_t * 4.0))


# ------------------------------------------------------------------ env blend
func _apply_env(delta: float, snap: bool) -> void:
	var pal: Dictionary = ACT_PALETTES.get(_act, ACT_PALETTES[1])
	if snap or _env_snap:
		_env_cur = pal.duplicate()
		_env_snap = false
	else:
		var k := 1.0 - exp(-0.85 * delta)
		for key in pal.keys():
			if pal[key] is Color:
				_env_cur[key] = (_env_cur[key] as Color).lerp(pal[key], k)
			else:
				_env_cur[key] = lerpf(float(_env_cur[key]), float(pal[key]), k)
	sky_mat.sky_top_color = _env_cur["sky_top"]
	sky_mat.sky_horizon_color = _env_cur["sky_horizon"]
	sky_mat.ground_horizon_color = _env_cur["ground_horizon"]
	sky_mat.ground_bottom_color = _env_cur["ground_bottom"]
	env.fog_light_color = _env_cur["fog"]
	env.fog_density = _env_cur["fog_density"]
	env.ambient_light_energy = _env_cur["ambient"]
	sun_light.light_color = _env_cur["sun_color"]
	sun_light.light_energy = _env_cur["sun_energy"]
	if ocean_mat:
		ocean_mat.set_shader_parameter("deep_color", _env_cur["ocean_deep"])
		ocean_mat.set_shader_parameter("shallow_color", _env_cur["ocean_shallow"])
		ocean_mat.set_shader_parameter("foam_color", _env_cur["ocean_foam"])
		ocean_mat.set_shader_parameter("horizon_color", _env_cur["fog"])
	if foam_mat:
		foam_mat.set_shader_parameter("foam_color", _env_cur["ocean_foam"])


func _set_act(new_act: int) -> void:
	if new_act == _act:
		return
	_act = new_act
	act_banner_requested.emit(_act)


# ------------------------------------------------------------------ gameplay events
func _on_player_stats_changed() -> void:
	stats_changed.emit()


func _emit_stats() -> void:
	stats_changed.emit()


func toast(key: String) -> void:
	toast_requested.emit(key)


func award_fruits(n: int, pos: Vector3, visual_count: int = 0) -> void:
	fruits_total += n
	if visual_count > 0:
		vfx.fruit_arc(pos + Vector3(0, 0.25, 0), visual_count, 5.0 + minf(2.0, float(visual_count) * 0.12))
	var got_life := false
	while fruits_total >= _next_life_at:
		_next_life_at += 100
		lives += 1
		got_life = true
	if got_life:
		Audio.play_sfx("fruit_big", 1.0, -1.0)
		toast("toast_extra_life")
		vfx.spark_burst(player.global_position + Vector3(0, 0.8, 0), Color("ffe27a"), 26, 9.0, 180.0, 0.7, 0.3, -5.0)
		vfx.glow_flash(player.global_position + Vector3(0, 0.6, 0), Color("ffd257"), 1.4, 5.0, 0.45)
	_emit_stats()


func on_crate_broken(crate: Crate, pos: Vector3, _play_fx: bool = true) -> void:
	if crate.is_breakable():
		box_broken += 1
	_emit_stats()


func activate_checkpoint(crate_ref: Crate) -> void:
	var idx := -1
	for i in [172.0, 272.0, 324.0].size():
		if is_equal_approx(crate_ref.s, [172.0, 272.0, 324.0][i]):
			idx = i
	if idx >= 0 and idx > cp_index:
		cp_index = idx
		respawn_s = cp_positions[idx + 1].x
		respawn_lat = cp_positions[idx + 1].y
	respawn_tier = 2
	var pl := player
	var first_tier2 := pl.base_tier < 2
	pl.upgrade_to_tier2(true)
	Audio.play_sfx("checkpoint", 1.0, -2.0)
	var p := Rail.to_world(crate_ref.s, crate_ref.lateral, 1.0)
	vfx.shockwave(Rail.to_world(crate_ref.s, crate_ref.lateral, 0.08), Color("7df7ff"), 3.4, 0.55)
	vfx.spark_burst(p, Color("ffe27a"), 26, 10.0, 180.0, 0.8, 0.3, -4.0)
	vfx.glow_flash(p, Color("7df7ff"), 1.6, 6.5, 0.55)
	camera_shake(0.24)
	if first_tier2:
		toast("toast_tier2")
	else:
		toast("toast_checkpoint")
	_emit_stats()


func on_enemy_defeated(_enemy: Enemy, _pos: Vector3, _cause: String) -> void:
	pass


func on_golden_end() -> void:
	pass


# ------------------------------------------------------------------ combat hooks
func spin_attack(player_pos: Vector3, pl: Node) -> void:
	for c in crates:
		if c.broken:
			continue
		var delta := c.global_position - player_pos
		var dxz := Vector2(delta.x, delta.z).length()
		if dxz < 1.82 and absf(delta.y) < 1.75:
			c.on_spin(pl)
	for e in enemies:
		if not e.alive:
			continue
		var de := e.global_position - player_pos
		var dxz2 := Vector2(de.x, de.z).length()
		if dxz2 < 1.9 and absf(de.y) < 1.85:
			e.on_spin(pl)
	for pr in projectiles:
		if pr["dead"]:
			continue
		var dp: Vector3 = pr["pos"] - (player_pos + Vector3(0, 0.1, 0))
		if dp.length() < 1.9:
			pr["dead"] = true
			vfx.spark_burst(pr["pos"], Color("ffb347"), 12, 7.0, 180.0, 0.4, 0.2, -3.0)
			Audio.play_sfx("crate_clank", 1.3, -6.0)
			_remove_projectile(pr)
	# Gloom Engine boss
	if boss != null and is_instance_valid(boss) and boss.can_hit():
		var bc: Vector3 = boss.get_center_world()
		var bd := bc - player_pos
		var bdxz := Vector2(bd.x, bd.z).length()
		if bdxz < 3.05 and absf(bd.y) < 4.3:
			boss.take_hit(pl)


func on_player_slam_impact(player_pos: Vector3, radius: float) -> void:
	if boss != null and is_instance_valid(boss) and boss.is_active():
		var bc: Vector3 = boss.get_center_world()
		var d := Vector2(bc.x - player_pos.x, bc.z - player_pos.z).length()
		if d < radius + 1.35 and absf(bc.y - player_pos.y) < 4.8:
			boss.take_hit(player)


func slam_attack(player_pos: Vector3, radius: float, pl: Node) -> void:
	var foot_y := player_pos.y - Player.FEET_OFFSET
	var center := Vector3(player_pos.x, foot_y + 0.5, player_pos.z)
	for c in crates:
		if c.broken:
			continue
		var dc := c.global_position - Vector3(player_pos.x, c.global_position.y, player_pos.z)
		# use horizontal distance + base height proximity
		var ds := absf(c.s - pl.s)
		var dl := absf(c.lateral - pl.lateral)
		if sqrt(ds * ds + dl * dl) <= radius + 0.35 and absf((c.base_y + 0.5) - foot_y) < 1.7:
			c.on_slam(pl)
	for e in enemies:
		if e.alive:
			e.on_slam(pl, center, radius)
	_emit_stats()


func tnt_exploded(source: Crate, pos: Vector3, radius: float) -> void:
	Audio.play_sfx("explosion", 1.0, 0.0)
	vfx.explosion(pos, radius)
	camera_shake(0.6)
	# Damage player by proximity
	if player and not player.dead:
		var dp := Vector2(player.global_position.x - pos.x, player.global_position.z - pos.z).length()
		if dp < radius - 0.7:
			player.take_hit(pos, "explosion")
	# Chain to other crates & enemies
	_blast_others(source, pos, radius)
	for e in enemies:
		if e.alive and e.global_position.distance_to(pos) < radius + 0.6:
			e._die("explosion")
	_emit_stats()


func trigger_nitro(crate_ref: Crate, by_player: Node) -> void:
	if crate_ref.broken:
		return
	var pos := crate_ref.global_position + Vector3(0, 0.55, 0)
	crate_ref.broken = true
	crate_ref._disable()
	# Count it, even though it explodes violently
	on_crate_broken(crate_ref, pos)
	Audio.play_sfx("explosion", 1.15, -1.0)
	Audio.play_sfx("nitro_hiss", 1.0, -3.0)
	vfx.explosion(pos, Crate.NITRO_RADIUS)
	vfx.glow_flash(pos + Vector3(0, 0.4, 0), Color("9cff4a"), 1.6, 8.0, 0.45)
	camera_shake(0.62)
	# Player damage (Golden Noon ignores it)
	if player and not player.dead:
		var dp := Vector2(player.global_position.x - pos.x, player.global_position.z - pos.z).length()
		if dp < Crate.NITRO_RADIUS - 0.5:
			player.take_hit(pos, "nitro")
	# Chain
	_blast_others(crate_ref, pos, Crate.NITRO_RADIUS)
	for e in enemies:
		if e.alive and e.global_position.distance_to(pos) < Crate.NITRO_RADIUS + 0.5:
			e._die("nitro")
	_emit_stats()


func _blast_others(source: Crate, pos: Vector3, radius: float) -> void:
	for c in crates:
		if c == source or c.broken:
			continue
		var d := Vector2(c.global_position.x - pos.x, c.global_position.z - pos.z).length()
		if d <= radius:
			c.on_blast(player, pos)


# ------------------------------------------------------------------ projectiles
func spawn_projectile(origin: Vector3, velocity: Vector3, _owner_enemy: Node, color: Color = Color("ff9a3d"), size_f: float = 1.0) -> void:
	var node := Node3D.new()
	world_root.add_child(node)
	node.global_position = origin
	var core := MeshInstance3D.new()
	var sm := SphereMesh.new()
	sm.radius = 0.17 * size_f
	sm.height = 0.34 * size_f
	sm.radial_segments = 14
	sm.rings = 8
	core.mesh = sm
	var cm := StandardMaterial3D.new()
	cm.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	cm.albedo_color = color
	core.material_override = cm
	core.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	node.add_child(core)
	var halo := MeshInstance3D.new()
	var hq := QuadMesh.new()
	hq.size = Vector2(1.3 * size_f, 1.3 * size_f)
	halo.mesh = hq
	var gc := Color(minf(1.0, color.r * 1.1 + 0.08), minf(1.0, color.g * 0.85 + 0.04), minf(1.0, color.b), 0.85)
	halo.material_override = Assets.make_glow_texture(gc, 1.5, 2.0)
	halo.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	node.add_child(halo)
	projectiles.append({"node": node, "pos": origin, "vel": velocity, "life": 3.4, "dead": false, "core": core, "size": size_f})


func _remove_projectile(pr: Dictionary) -> void:
	pr["dead"] = true
	if is_instance_valid(pr["node"]):
		pr["node"].queue_free()


func _update_projectiles(delta: float) -> void:
	if projectiles.is_empty():
		return
	var pl := player
	for pr in projectiles:
		if pr["dead"]:
			continue
		pr["life"] -= delta
		if pr["life"] <= 0.0:
			_remove_projectile(pr)
			continue
		pr["pos"] += pr["vel"] * delta
		var node: Node3D = pr["node"]
		node.global_position = pr["pos"]
		var sc := 1.0 + 0.15 * sin(_t * 18.0 + pr["life"] * 5.0)
		pr["core"].scale = Vector3(sc, sc, sc)
		if pl != null and not pl.dead:
			var ppos: Vector3 = pr["pos"]
			var d: float = ppos.distance_to(pl.global_position)
			var psize: float = float(pr.get("size", 1.0))
			if d < 0.68 * psize:
				if pl.spin_active() or pl.golden_active():
					vfx.spark_burst(pr["pos"], Color("ffd27a"), 12, 7.0, 180.0, 0.4, 0.2, -3.0)
					Audio.play_sfx("crate_clank", 1.3, -5.0)
				else:
					pl.take_hit(pr["pos"], "projectile")
				_remove_projectile(pr)
				continue
		if pr["pos"].y < -0.9:
			vfx.splash(Vector3(pr["pos"].x, -1.1, pr["pos"].z))
			_remove_projectile(pr)
	# compact
	var keep: Array = []
	for pr in projectiles:
		if not pr["dead"]:
			keep.append(pr)
	projectiles = keep


# ------------------------------------------------------------------ chase wall
func _update_chase(delta: float) -> void:
	if switched:
		if wall_node.visible:
			wall_dissolve = minf(1.0, wall_dissolve + delta * 0.8)
			wall_mat.set_shader_parameter("dissolve", wall_dissolve)
			wall_node.position.y -= delta * 1.2
			if wall_dissolve >= 1.0:
				wall_node.visible = false
				chase_active = false
		return
	if respawning or player.dead or finished:
		return
	if not chase_active and player.s >= Rail.CHASE_START:
		chase_active = true
		wall_s = player.s - 14.4
		wall_dissolve = 0.0
		wall_mat.set_shader_parameter("dissolve", 0.0)
		wall_node.visible = true
		wall_node.position.y = 0.0
		camera_shake(0.3)
		Audio.play_sfx("collapse", 0.55, -2.0)
		hint_requested.emit("hint_chase", 4.5)
	if chase_active:
		wall_s = minf(wall_s + CHASE_SPEED * delta, 398.2)
		wall_node.global_position = Rail.to_world(wall_s, 0.0, 0.0)
		wall_node.rotation.y = Rail.yaw(wall_s)
		var gap := player.s - (wall_s + 4.7)
		if gap < 8.0 and SaveData.screen_shake:
			_shake_amp = maxf(_shake_amp, 0.022 + clampf(1.0 - gap / 9.0, 0.0, 1.0) * 0.075)
		if player.s < wall_s + 6.6 and not player.golden_active():
			player.take_hit(Rail.to_world(wall_s, 0.0, 2.2), "gloom")


# ------------------------------------------------------------------ switch & portal
func _check_switch_trigger() -> void:
	if switched:
		return
	var sw_pos := Rail.to_world(Rail.SWITCH_S, 2.25, 0.0)
	var d := player.global_position - sw_pos
	if Vector2(d.x, d.z).length() < 1.85 and absf((player.global_position.y - Player.FEET_OFFSET)) < 1.8:
		_activate_switch()


func _activate_switch() -> void:
	if switched:
		return
	switched = true
	Audio.play_sfx("switch", 1.0, 0.0)
	if switch_lamp:
		switch_lamp.material_override = _lamp_on_mat
	if switch_glow:
		switch_glow.material_override = _switch_glow_on_mat
	if lever_node:
		var tw := create_tween()
		tw.tween_property(lever_node, "rotation:x", deg_to_rad(72.0), 0.32).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	if switch_label:
		switch_label.text = Loc.t("switch_active_tag")
		switch_label.modulate = Color("8cffa0")
	if portal_label:
		portal_label.text = Loc.t("portal_guarded")
		portal_label.modulate = Color("ffb27a")
	if portal_particles:
		portal_particles.emitting = false
	camera_shake(0.45)
	chase_active = false
	vfx.portal_boom(switch_node.global_position + Vector3(0, 0.3, 0), 3.8)
	vfx.glow_flash(switch_node.global_position + Vector3(0, 1.2, 0), Color("8dff8a"), 1.6, 7.0, 0.5)
	# Clear every Nitro crate harmlessly
	var cleared := 0
	for c in crates:
		if c.kind == Crate.Kind.NITRO and not c.broken:
			c.on_switch_cleared()
			cleared += 1
	Audio.play_sfx("nitro_clear", 1.0, -3.0)
	toast("toast_switch")
	if cleared > 0:
		call_deferred("_delayed_toast", "toast_nitro_cleared", 2.0)
	# The Gloom Engine wakes up to guard the Warp Portal.
	_start_boss()
	_emit_stats()


func is_portal_open() -> bool:
	return switched and boss_defeated


func boss_state() -> Dictionary:
	var alive := boss != null and is_instance_valid(boss) and boss.is_active()
	var hp_val := 0
	if boss != null and is_instance_valid(boss):
		hp_val = boss.hp
	return {"active": alive, "hp": hp_val, "max_hp": Boss.MAX_HP, "defeated": boss_defeated}


func _start_boss() -> void:
	if boss_defeated or finished or respawning:
		return
	if boss != null and is_instance_valid(boss):
		return
	boss = Boss.new()
	boss.name = "GloomEngine"
	world_root.add_child(boss)
	boss.setup(self, Boss.S_POS)
	boss_changed.emit(true, boss.hp, boss.max_hp)
	Audio.play_sfx("boss_roar", 1.0, 0.0)
	camera_shake(0.48)
	var cw := boss.get_center_world()
	vfx.glow_flash(cw, Color("c17dff"), 2.6, 11.0, 0.75)
	vfx.shockwave(cw, Color("c17dff"), 5.2, 0.65)
	hint_requested.emit("hint_boss", 5.4)


func on_boss_defeated() -> void:
	if boss_defeated:
		return
	boss_defeated = true
	boss_changed.emit(false, 0, Boss.MAX_HP)
	_open_portal()


func _open_portal() -> void:
	Audio.play_sfx("portal", 1.05, 0.0)
	if portal_label:
		portal_label.text = Loc.t("portal_open")
		portal_label.modulate = Color("8cffa0")
	portal_mat.set_shader_parameter("color_a", Color(0.18, 0.92, 0.86))
	portal_mat.set_shader_parameter("color_b", Color(1.0, 0.78, 0.3))
	portal_mat.set_shader_parameter("color_c", Color(0.98, 0.99, 1.0))
	if portal_particles:
		portal_particles.emitting = true
	if portal_node and is_instance_valid(portal_node):
		vfx.portal_boom(portal_node.global_position + Vector3(0, 0.4, 0), 4.6)
		vfx.glow_flash(portal_node.global_position + Vector3(0, 2.2, 0), Color("7df7ff"), 2.0, 12.0, 0.85)
	camera_shake(0.55)
	toast("toast_boss_down")
	hint_requested.emit("hint_portal", 5.4)


func _delayed_toast(key: String, delay: float) -> void:
	var t := get_tree().create_timer(delay, false)
	t.timeout.connect(func() -> void:
		if not finished:
			toast(key)
	)


func _check_portal_zone(delta: float) -> void:
	if finished:
		return
	var pd := player.s - Rail.PORTAL_S
	if is_portal_open():
		if absf(pd) < 1.9 and absf(player.lateral) < 1.5 and absf(player.global_position.y - Player.FEET_OFFSET) < 1.9:
			_finish_stage()
		return
	# sealed gate acts as a soft barrier (guarded by the Gloom Engine after the switch)
	if player.s > Rail.PORTAL_S - 1.45 and absf(player.lateral) < 1.8:
		var over := player.s - (Rail.PORTAL_S - 1.45)
		player.global_position -= Rail.tangent(player.s) * over
		player.s = -player.global_position.z
		player.lateral = (player.global_position - Rail.point(player.s)).dot(Rail.right(player.s))
		if _t - _last_locked_toast > 2.8:
			_last_locked_toast = _t
			toast("toast_boss_blocks" if switched else "toast_portal_locked")


func on_player_died(cause: String) -> void:
	if respawning or finished:
		return
	respawning = true
	deaths += 1
	if cause == "fall":
		vfx.splash(Vector3(player.global_position.x, -1.05, player.global_position.z))
	lives -= 1
	_emit_stats()
	if lives <= 0:
		_emit_stats()
		await get_tree().create_timer(1.0, false).timeout
		if finished:
			return
		if is_instance_valid(game):
			game.on_game_over_requested()
		return
	await get_tree().create_timer(0.6, false).timeout
	if finished or not is_instance_valid(self):
		return
	_respawn_player()


func _respawn_player() -> void:
	respawning = false
	for p in plank_tiles:
		pass
	for t in [0.0]:
		pass
	# Reset planks, projectiles, wall
	_reset_planks()
	for pr in projectiles:
		_remove_projectile(pr)
	projectiles.clear()
	chase_active = false
	wall_s = -99.0
	wall_node.visible = false
	wall_dissolve = 0.0
	wall_mat.set_shader_parameter("dissolve", 0.0)
	# If the player fell while fighting the Gloom Engine, it resets and re-forms on re-entry.
	if boss != null and is_instance_valid(boss):
		boss.queue_free()
	boss = null
	if switched and not boss_defeated:
		boss_changed.emit(false, 0, Boss.MAX_HP)
	player.respawn_at(respawn_s, respawn_lat, respawn_tier)
	_act = act_for_s(respawn_s)
	_emit_stats.call_deferred()
	_cam_snap()
	hint_requested.emit("toast_checkpoint", 1.8)


func _finish_stage() -> void:
	if finished or _end_sent:
		return
	_end_sent = true
	finished = true
	player.dead = true
	player.velocity = Vector3.ZERO
	Audio.play_sfx("portal", 1.1, 0.0)
	vfx.glow_flash(player.global_position + Vector3(0, 0.6, 0), Color("7df7ff"), 2.0, 11.0, 0.7)
	vfx.spark_burst(player.global_position + Vector3(0, 0.6, 0), Color("ffe27a"), 34, 11.0, 180.0, 0.9, 0.3, -3.0)
	_final_stats = get_stats()
	_save_records()
	var t := get_tree().create_timer(0.55, false)
	t.timeout.connect(func() -> void:
		if is_instance_valid(game):
			game.on_stage_clear_requested(_final_stats)
	)


func _save_records() -> void:
	var gem := bool(_final_stats.get("box_gem", false))
	SaveData.box_gem = SaveData.box_gem or gem
	SaveData.best_fruits = maxi(SaveData.best_fruits, int(_final_stats.get("fruits", 0)))
	if time_trial:
		var prev := SaveData.best_time
		if prev <= 0.0 or run_time < prev:
			_new_record = true
			SaveData.best_time = run_time
			_final_stats["new_record"] = true
		_final_stats["best_time"] = SaveData.best_time
	else:
		_final_stats["best_time"] = SaveData.best_time
	_final_stats["new_record"] = _new_record
	SaveData.save_settings()


func get_stats() -> Dictionary:
	var pct := 0.0
	if box_total > 0:
		pct = 100.0 * float(box_broken) / float(box_total)
	return {
		"fruits": fruits_total,
		"crates_broken": box_broken,
		"crates_total": box_total,
		"crates_pct": pct,
		"box_gem": box_broken >= box_total and box_total > 0,
		"time": run_time,
		"best_time": SaveData.best_time,
		"new_record": _new_record,
		"deaths": deaths,
		"trial": time_trial,
		"lives": lives,
		"crates_remaining": box_total - box_broken,
	}


# ------------------------------------------------------------------ hints
func _check_hints() -> void:
	if player == null:
		return
	var s := player.s
	var table := [
		[3.4, "hint_move"], [6.8, "hint_spin"], [14.6, "hint_spring"], [52.4, "toast_secret"], [97.0, "hint_slam"],
		[115.0, "hint_spiketotem"], [140.5, "hint_hound"], [157.0, "hint_tnt"], [167.5, "hint_cp"], [198.5, "hint_bridge"],
		[251.0, "hint_nitro"], [285.8, "hint_golden"], [399.0, "hint_switch"],
	]
	for h in table:
		var th: float = h[0]
		var key: String = h[1]
		if _hints.has(key):
			continue
		if s >= th:
			_hints[key] = true
			if key.begins_with("hint_"):
				hint_requested.emit(key, 4.6)
			else:
				toast_requested.emit(key)
	# act progression
	var new_act := act_for_s(s)
	if new_act != _act:
		_set_act(new_act)


# ------------------------------------------------------------------ language refresh
func refresh_language() -> void:
	if portal_label:
		var ptext := "portal_sealed"
		var pcol := Color("ffd27a")
		if is_portal_open():
			ptext = "portal_open"
			pcol = Color("8cffa0")
		elif switched:
			ptext = "portal_guarded"
			pcol = Color("ffb27a")
		portal_label.text = Loc.t(ptext)
		portal_label.modulate = pcol
	if switch_label:
		switch_label.text = Loc.t("switch_active_tag" if switched else "switch_tag")
	for c in crates:
		c.refresh_language()


func apply_shadows(enabled: bool) -> void:
	if sun_light:
		sun_light.shadow_enabled = enabled


# ------------------------------------------------------------------ QA / debug helpers
func debug_teleport(s_val: float, lat: float = 0.0, ground_y: float = 0.0) -> void:
	s_val = clampf(s_val, 1.0, Rail.STAGE_LENGTH - 2.0)
	player.dead = false
	player.teleport_to(s_val, lat)
	if ground_y > 0.01:
		player.global_position.y = ground_y + Player.FEET_OFFSET + 0.05
	s_val = -player.global_position.z
	respawning = false
	# move enemy harmlessly ahead? keep logic
	_act = act_for_s(s_val)
	_env_snap = true
	_apply_env(0.0, true)
	_cam_snap()
	_emit_stats()


func debug_clear_all_crates() -> void:
	for c in crates:
		if c.broken:
			continue
		if c.kind == Crate.Kind.IRON:
			continue
		if c.kind == Crate.Kind.NITRO:
			if not switched:
				c.on_switch_cleared()
			elif not c.broken:
				c.on_switch_cleared()
		else:
			c._break(true)
	_emit_stats()


func debug_activate_switch() -> void:
	_activate_switch()


func debug_defeat_boss() -> void:
	if not switched:
		_activate_switch()
	if boss != null and is_instance_valid(boss) and boss.is_active():
		boss.force_defeat()
	boss_defeated = true


func debug_kill(cause: String = "fall") -> void:
	if player and is_instance_valid(player):
		player.die(cause)


func debug_set_lives(n: int) -> void:
	lives = maxi(1, n)
	_emit_stats()

# ============================================================================
# v2.0 POLISH PASS — sky life, landmark, festive decor, ambient particles
# ============================================================================
const DECOR_GRASS_1 := Color(0.40, 0.66, 0.33)
const DECOR_GRASS_2 := Color(0.25, 0.52, 0.31)
const DECOR_GRASS_3 := Color(0.72, 0.63, 0.34)


func _make_cyl(parent: Node3D, top_r: float, bot_r: float, h: float, pos: Vector3, mat: Material, segs: int = 8) -> MeshInstance3D:
	var mi := MeshInstance3D.new()
	var cm := CylinderMesh.new()
	cm.top_radius = top_r
	cm.bottom_radius = bot_r
	cm.height = h
	cm.radial_segments = segs
	cm.rings = 1
	mi.mesh = cm
	mi.material_override = mat
	mi.position = pos
	parent.add_child(mi)
	return mi


func _flat_mat(col: Color, rough: float = 0.95, unshaded: bool = false) -> StandardMaterial3D:
	var m := StandardMaterial3D.new()
	m.albedo_color = col
	m.roughness = rough
	if unshaded:
		m.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	return m


func _build_sky_life() -> void:
	var tex_a: Texture2D = load("res://assets/textures/cloud_a.png")
	var tex_b: Texture2D = load("res://assets/textures/cloud_b.png")
	var rng := RandomNumberGenerator.new()
	rng.seed = 9471
	var tints := [Color(1.0, 0.95, 0.88), Color(1.0, 0.86, 0.78), Color(0.92, 0.9, 1.0), Color(1.0, 0.9, 0.72)]
	for i in 24:
		var sp := Sprite3D.new()
		sp.texture = tex_a if i % 2 == 0 else tex_b
		sp.billboard = BaseMaterial3D.BILLBOARD_ENABLED
		sp.shaded = false
		sp.double_sided = true
		sp.alpha_cut = SpriteBase3D.ALPHA_CUT_DISABLED
		sp.pixel_size = 0.03
		var s_c := -12.0 + float(i) * 21.0 + rng.randf_range(-6.0, 6.0)
		var lat_c := (1.0 if i % 2 == 0 else -1.0) * rng.randf_range(18.0, 56.0)
		var y_c := rng.randf_range(10.0, 25.0)
		var sc := rng.randf_range(0.7, 1.5)
		sp.position = Rail.to_world(s_c, lat_c, y_c)
		sp.scale = Vector3.ONE * sc
		sp.modulate = tints[i % tints.size()]
		sp.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		world_root.add_child(sp)
		_clouds.append({"node": sp, "base": sp.position, "phase": rng.randf() * TAU, "drift": rng.randf_range(0.3, 0.75)})
	_build_sunspire()
	_build_floating_island(Rail.to_world(88.0, -31.0, 13.2), 0.9, 11)
	_build_floating_island(Rail.to_world(190.0, 28.0, 16.4), 1.05, 23)
	_build_floating_island(Rail.to_world(346.0, -26.0, 14.2), 0.95, 37)
	var bird_specs := [[42.0, -22.0, 13.0, 9.0, 7.0], [58.0, -16.0, 15.0, 12.0, 8.5], [150.0, 20.0, 12.5, 8.0, 6.2], [258.0, -19.0, 14.5, 10.0, 7.4], [366.0, 18.0, 13.5, 9.0, 6.8]]
	for i in bird_specs.size():
		var bs: Array = bird_specs[i]
		var b := Node3D.new()
		b.position = Rail.to_world(bs[0] + bs[3], bs[1], bs[2])
		var wmat := _flat_mat(Color("fff6e6"), 1.0, true)
		var wings: Array = []
		for side in [-1.0, 1.0]:
			var w := MeshInstance3D.new()
			var wm := BoxMesh.new()
			wm.size = Vector3(0.85, 0.035, 0.22)
			w.mesh = wm
			w.material_override = wmat
			w.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
			w.position = Vector3(side * 0.42, 0, 0)
			b.add_child(w)
			wings.append(w)
		world_root.add_child(b)
		_birds.append({"node": b, "center": Rail.to_world(bs[0], bs[1], bs[2]), "radius": bs[3], "speed": bs[4] * 0.09, "phase": float(i) * 1.37, "wings": wings})


func _build_sunspire() -> void:
	var root3 := Node3D.new()
	root3.name = "Sunspire"
	root3.position = Rail.to_world(486.0, 26.0, -4.0)
	root3.rotation.y = Rail.yaw(440.0)
	root3.scale = Vector3.ONE * 1.0
	world_root.add_child(root3)
	var dark := _flat_mat(Color("1b2040"))
	var mid := _flat_mat(Color("2e2a58"))
	var gold := _flat_mat(Color("b9873a"), 0.5)
	gold.metallic = 0.55
	_make_cyl(root3, 11.5, 7.2, 16.0, Vector3(0, 5.0, 0), dark, 7)
	_make_cyl(root3, 8.0, 5.2, 3.0, Vector3(0, 14.2, 0), mid, 9)
	_make_cyl(root3, 3.4, 2.2, 30.0, Vector3(0, 30.5, 0), mid, 10)
	_make_cyl(root3, 4.8, 4.8, 0.9, Vector3(0, 20.0, 0), gold, 12)
	_make_cyl(root3, 4.2, 4.2, 0.8, Vector3(0, 34.0, 0), gold, 12)
	_make_cyl(root3, 3.6, 3.6, 0.8, Vector3(0, 44.0, 0), gold, 12)
	_make_cyl(root3, 3.2, 0.05, 9.0, Vector3(0, 50.0, 0), dark, 8)
	for i in 4:
		var ang := float(i) * TAU / 4.0 + 0.4
		_make_cyl(root3, 0.35, 0.12, 8.0, Vector3(cos(ang) * 3.4, 48.0, sin(ang) * 3.4), gold, 5)
	for i in 10:
		var ang2 := float(i) * TAU / 10.0
		var yw := 18.0 + float(i % 5) * 5.4
		var rad := lerpf(3.5, 2.4, float(i % 5) / 4.0)
		var wm := BoxMesh.new()
		wm.size = Vector3(0.55, 1.9, 0.55)
		var w := MeshInstance3D.new()
		w.mesh = wm
		w.material_override = _flat_mat(Color("ffc14a") if i % 3 != 0 else Color("6ff2c8"), 1.0, true)
		w.position = Vector3(cos(ang2) * rad, yw, sin(ang2) * rad)
		w.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		root3.add_child(w)
	for spec in [[Vector3(0, 24.5, 4.6), Color(0.3, 0.95, 0.65), 10.0], [Vector3(0, 40.0, 4.2), Color(1.0, 0.82, 0.32), 12.0]]:
		var orb := MeshInstance3D.new()
		var sm := SphereMesh.new()
		sm.radius = 1.1
		sm.height = 2.2
		sm.radial_segments = 16
		sm.rings = 8
		orb.mesh = sm
		orb.material_override = _flat_mat(spec[1], 1.0, true)
		orb.position = spec[0]
		orb.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		root3.add_child(orb)
		var halo := MeshInstance3D.new()
		var hq := QuadMesh.new()
		hq.size = Vector2(spec[2], spec[2])
		halo.mesh = hq
		var hc: Color = spec[1]
		halo.material_override = Assets.make_glow_texture(Color(hc.r, hc.g, hc.b, 0.75), 1.1, 2.2)
		halo.position = spec[0] + Vector3(0, 0, 0.4)
		halo.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		root3.add_child(halo)


func _build_floating_island(pos: Vector3, sc: float, seed_v: int) -> void:
	var root3 := Node3D.new()
	root3.name = "FloatingIsle"
	root3.position = pos
	root3.rotation.y = float(seed_v)
	root3.scale = Vector3.ONE * sc
	world_root.add_child(root3)
	var rock := _flat_mat(Color("4b4658"))
	var rock2 := _flat_mat(Color("383348"))
	var grass := _flat_mat(Color("4c9a57"))
	_make_cyl(root3, 5.4, 0.6, 7.0, Vector3(0, -3.4, 0), rock, 7)
	_make_cyl(root3, 3.2, 5.5, 4.5, Vector3(0.6, -1.8, 0.4), rock2, 6)
	_make_cyl(root3, 5.3, 5.5, 0.7, Vector3(0, 0.3, 0), grass, 9).cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	if Assets.scene("palm") != null:
		var palm := Assets.spawn("palm", Vector3(-1.6, 0.62, 0.6), 0.7, 0.62, root3)
		_sway_crowns.append({"node": palm, "phase": float(seed_v) * 0.31, "speed": 0.9})
	for i in 3:
		_make_cyl(root3, 0.25, 0.55, 0.6, Vector3(-3.0 + i * 2.6, 0.6, -1.8 + i * 1.4), rock, 6)
	# waterfall stream
	var fx := CPUParticles3D.new()
	fx.amount = 30
	fx.lifetime = 2.2
	fx.preprocess = 1.6
	fx.local_coords = false
	fx.emission_shape = CPUParticles3D.EMISSION_SHAPE_BOX
	fx.emission_box_extents = Vector3(0.55, 0.15, 0.55)
	fx.direction = Vector3(0, -1, 0)
	fx.spread = 5.0
	fx.gravity = Vector3(0, -7.5, 0)
	fx.initial_velocity_min = 0.5
	fx.initial_velocity_max = 1.3
	fx.scale_amount_min = 0.55
	fx.scale_amount_max = 1.2
	fx.color = Color(0.82, 0.96, 1.0, 0.85)
	var wm := StandardMaterial3D.new()
	wm.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	wm.albedo_texture = Assets.soft_tex()
	wm.albedo_color = Color(1, 1, 1, 1)
	wm.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	wm.blend_mode = BaseMaterial3D.BLEND_MODE_ADD
	wm.billboard_mode = BaseMaterial3D.BILLBOARD_PARTICLES
	wm.vertex_color_use_as_albedo = true
	var q := QuadMesh.new()
	q.size = Vector2(0.55, 1.6)
	q.material = wm
	fx.mesh = q
	fx.position = Vector3(3.2, 0.4, 1.6)
	root3.add_child(fx)
	var mist := MeshInstance3D.new()
	var mq := QuadMesh.new()
	mq.size = Vector2(5.5, 3.2)
	mist.mesh = mq
	mist.material_override = Assets.make_glow_texture(Color(0.7, 0.92, 1.0, 0.42), 0.7, 2.2)
	mist.position = Vector3(3.4, -2.8, 1.8)
	mist.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	root3.add_child(mist)
	_islands.append({"node": root3, "base": pos, "phase": float(seed_v) * 0.5})


func _make_tuft_mesh() -> ArrayMesh:
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var blades := [
		[Vector3(-0.09, 0.0, 0.0), Vector3(0.09, 0.0, 0.0), Vector3(-0.05, 0.5, 0.03)],
		[Vector3(0.0, 0.0, -0.08), Vector3(0.0, 0.0, 0.08), Vector3(0.04, 0.44, -0.06)],
		[Vector3(-0.07, 0.0, -0.04), Vector3(0.03, 0.0, 0.07), Vector3(-0.16, 0.36, 0.08)],
		[Vector3(-0.02, 0.0, 0.07), Vector3(0.08, 0.0, -0.03), Vector3(0.16, 0.4, -0.08)],
		[Vector3(-0.05, 0.0, 0.04), Vector3(0.05, 0.0, 0.0), Vector3(0.02, 0.56, 0.06)],
	]
	for b in blades:
		for v in b:
			st.set_normal(Vector3(0.0, 0.8, 0.35).normalized())
			st.add_vertex(v)
	return st.commit()


func _apply_mesh_material(mesh: Mesh, mat: Material) -> void:
	if mesh is PrimitiveMesh:
		(mesh as PrimitiveMesh).material = mat
	elif mesh is ArrayMesh:
		(mesh as ArrayMesh).surface_set_material(0, mat)


func _scatter_multimesh(mesh: Mesh, mat: Material, xforms: Array, node_name: String) -> void:
	if xforms.is_empty():
		return
	_apply_mesh_material(mesh, mat)
	var mm := MultiMesh.new()
	mm.transform_format = MultiMesh.TRANSFORM_3D
	mm.mesh = mesh
	mm.instance_count = xforms.size()
	for i in xforms.size():
		mm.set_instance_transform(i, xforms[i])
	var mmi := MultiMeshInstance3D.new()
	mmi.name = node_name
	mmi.multimesh = mm
	mmi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	world_root.add_child(mmi)


func _grass_mat(col: Color) -> StandardMaterial3D:
	var m := _flat_mat(col, 1.0)
	m.cull_mode = BaseMaterial3D.CULL_DISABLED
	return m


func _build_decor() -> void:
	var rng := RandomNumberGenerator.new()
	rng.seed = 20261215
	# ---- grass tufts along corridor edges and banks
	var grass_buckets: Array = [[], [], []]
	var s_i := 0
	while s_i < 312:
		var sv := float(s_i) * 1.34 + rng.randf_range(-0.45, 0.45)
		s_i += 1
		if sv < 0.6 or sv > Rail.STAGE_LENGTH - 2.0 or not _ground_exists_at(sv):
			continue
		for k in 2:
			var side := -1.0 if rng.randf() < 0.5 else 1.0
			var lat_g := 0.0
			var yg := 0.0
			if rng.randf() < 0.5:
				lat_g = side * rng.randf_range(3.28, 3.78)
				yg = 0.0
			else:
				lat_g = side * rng.randf_range(7.0, 12.8)
				yg = -0.38
			var sc := rng.randf_range(0.65, 1.3)
			var rot := rng.randf_range(0.0, TAU)
			var bx := Basis(Vector3.UP, rot).scaled(Vector3(sc, sc * rng.randf_range(0.8, 1.25), sc))
			grass_buckets[rng.randi_range(0, 2)].append(Transform3D(bx, Rail.to_world(sv + rng.randf_range(-0.5, 0.5), lat_g, yg - 0.02)))
	for b in 3:
		var mcol: Color = [DECOR_GRASS_1, DECOR_GRASS_2, DECOR_GRASS_3][b]
		_scatter_multimesh(_make_tuft_mesh(), _grass_mat(mcol), grass_buckets[b], "GrassTufts%d" % b)
	# ---- flowers (tiny colored blossoms)
	var flower_buckets: Array = [[], [], []]
	var fcount := 0
	while fcount < 170:
		fcount += 1
		var sf := rng.randf_range(2.0, Rail.STAGE_LENGTH - 3.0)
		if not _ground_exists_at(sf):
			continue
		var sidef := -1.0 if rng.randf() < 0.5 else 1.0
		var latf := 0.0
		var yf := 0.0
		if rng.randf() < 0.45:
			latf = sidef * rng.randf_range(3.3, 3.74)
			yf = 0.0
		else:
			latf = sidef * rng.randf_range(7.0, 11.8)
			yf = -0.38
		var scf := rng.randf_range(0.75, 1.35)
		var bf := Basis(Vector3.UP, rng.randf_range(0.0, TAU)).scaled(Vector3.ONE * scf)
		flower_buckets[rng.randi_range(0, 2)].append(Transform3D(bf, Rail.to_world(sf, latf, yf + 0.15)))
	for fb in 3:
		var fmesh := SphereMesh.new()
		fmesh.radius = 0.075
		fmesh.height = 0.13
		fmesh.radial_segments = 6
		fmesh.rings = 3
		var fcol: Color = [Color("ff8a5c"), Color("ffe27a"), Color("ffd6e7")][fb]
		_scatter_multimesh(fmesh, _flat_mat(fcol, 0.9, true), flower_buckets[fb], "Flowers%d" % fb)
	# ---- shells on the beaches
	var shell_xf: Array = []
	for i in 34:
		var ss := rng.randf_range(2.0, Rail.STAGE_LENGTH - 3.0)
		if not _ground_exists_at(ss):
			continue
		var sides := -1.0 if rng.randf() < 0.5 else 1.0
		var lats := sides * rng.randf_range(7.1, 11.0)
		var bsh := Basis(Vector3.UP, rng.randf_range(0.0, TAU)).scaled(Vector3(rng.randf_range(0.8, 1.35), 1.0, rng.randf_range(0.8, 1.35)))
		shell_xf.append(Transform3D(bsh, Rail.to_world(ss, lats, -0.37)))
	var shm := CylinderMesh.new()
	shm.top_radius = 0.12
	shm.bottom_radius = 0.09
	shm.height = 0.06
	shm.radial_segments = 8
	_scatter_multimesh(shm, _flat_mat(Color("ffc7b0"), 0.85), shell_xf, "Shells")
	# ---- banners
	_make_banner(400.2, 3.66, Color("ffc13b"), 4.1, 0.4)
	_make_banner(400.2, -3.66, Color("19b3ab"), 4.1, 1.7)
	_make_banner(410.6, 3.70, Color("19b3ab"), 4.0, 2.2)
	_make_banner(410.6, -3.70, Color("ffc13b"), 4.0, 0.9)
	_make_banner(126.2, 3.7, Color("19b3ab"), 3.8, 0.2)
	_make_banner(126.2, -3.7, Color("ffc13b"), 3.8, 1.5)
	_make_banner(282.2, 3.7, Color("ffc13b"), 3.8, 2.6)
	_make_banner(282.2, -3.7, Color("b56bff"), 3.8, 0.8)
	_make_banner(168.6, -3.62, Color("f2782e"), 3.6, 1.1)
	_make_banner(268.6, -3.62, Color("f2782e"), 3.6, 2.0)
	_make_banner(320.6, 3.62, Color("f2782e"), 3.6, 0.5)
	_make_banner(214.0, 3.64, Color("19b3ab"), 3.6, 1.3)
	_make_banner(214.0, -3.64, Color("ffc13b"), 3.6, 2.4)
	_make_banner(18.0, 3.62, Color("ffc13b"), 3.6, 0.7)
	_make_banner(54.0, -3.62, Color("19b3ab"), 3.6, 1.9)
	_make_start_gate()
	# ---- rune stones (ruins & gauntlet)
	var teal := Color("5ff5e0")
	var violet := Color("b07aff")
	var rune2 := [136.0, 148.0, 162.0, 182.0, 194.0, 238.0, 252.0, 264.0, 278.0]
	var rune3 := [292.0, 306.0, 322.0, 336.0, 360.0, 374.0, 384.0, 394.0]
	for i in rune2.size():
		_make_runestone(rune2[i], 3.62 if i % 2 == 0 else -3.62, teal, 0.25 + float(i) * 0.13)
	for i in rune3.size():
		_make_runestone(rune3[i], 3.62 if i % 2 == 1 else -3.62, violet, 0.5 + float(i) * 0.17)
	# ---- checkpoint beacons
	for i in 3:
		var cps: float = [166.4, 266.4, 318.4][i]
		var cpl: float = [-3.2, -3.2, 3.2][i]
		_make_checkpoint_beacon(cps, cpl)


func _make_banner(sv: float, lat: float, col: Color, height: float, phase: float) -> void:
	var rootb := Node3D.new()
	rootb.name = "Banner"
	rootb.position = Rail.to_world(sv, lat, 0.0)
	rootb.rotation.y = Rail.yaw(sv)
	world_root.add_child(rootb)
	var wood := _flat_mat(Color("5a3a26"), 0.85)
	_make_cyl(rootb, 0.055, 0.08, height, Vector3(0, height * 0.5, 0), wood, 6)
	var capm := _flat_mat(Color("ffc13b"), 0.35)
	capm.metallic = 0.5
	var cap := MeshInstance3D.new()
	var cs := SphereMesh.new()
	cs.radius = 0.13
	cs.height = 0.26
	cs.radial_segments = 10
	cs.rings = 5
	cap.mesh = cs
	cap.material_override = capm
	cap.position = Vector3(0, height + 0.05, 0)
	rootb.add_child(cap)
	var inward := -signf(lat)
	var arm_h := absf(inward) * 0.95
	var arm := _make_cyl(rootb, 0.035, 0.035, maxf(arm_h, 0.4), Vector3(inward * maxf(arm_h, 0.4) * 0.5, height - 0.22, 0), wood, 6)
	arm.rotation.z = PI * 0.5
	var piv := Node3D.new()
	piv.position = Vector3(inward * 0.70, height - 0.26, 0.0)
	rootb.add_child(piv)
	var cm := _flat_mat(col, 0.92)
	cm.cull_mode = BaseMaterial3D.CULL_DISABLED
	var cloth := MeshInstance3D.new()
	var cq := QuadMesh.new()
	cq.size = Vector2(0.82, 1.75)
	cloth.mesh = cq
	cloth.material_override = cm
	cloth.position = Vector3(0, -0.9, 0)
	cloth.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	piv.add_child(cloth)
	var tm := _flat_mat(Color("ffd257"), 0.5)
	tm.metallic = 0.3
	tm.cull_mode = BaseMaterial3D.CULL_DISABLED
	var trim := MeshInstance3D.new()
	var tq := QuadMesh.new()
	tq.size = Vector2(0.86, 0.13)
	trim.mesh = tq
	trim.material_override = tm
	trim.position = Vector3(0, -0.1, 0.01)
	trim.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	piv.add_child(trim)
	var em := _flat_mat(Color("ffe6a6"), 0.6)
	em.cull_mode = BaseMaterial3D.CULL_DISABLED
	var emb := MeshInstance3D.new()
	var eq := QuadMesh.new()
	eq.size = Vector2(0.26, 0.26)
	emb.mesh = eq
	emb.material_override = em
	emb.position = Vector3(0, -0.74, 0.012)
	emb.rotation.z = PI * 0.25
	emb.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	piv.add_child(emb)
	_banners.append({"pivot": piv, "phase": phase, "amp": 0.1})


func _make_start_gate() -> void:
	var rootg := Node3D.new()
	rootg.name = "StartGate"
	rootg.position = Rail.to_world(5.8, 0.0, 0.0)
	rootg.rotation.y = Rail.yaw(5.8)
	world_root.add_child(rootg)
	var wood := _flat_mat(Color("5a3a26"), 0.85)
	var gold := _flat_mat(Color("ffc13b"), 0.4)
	gold.metallic = 0.4
	for side in [-1.0, 1.0]:
		_make_cyl(rootg, 0.075, 0.11, 4.5, Vector3(side * 3.72, 2.25, 0), wood, 7)
		var cap := MeshInstance3D.new()
		var cs := SphereMesh.new()
		cs.radius = 0.17
		cs.height = 0.34
		cap.mesh = cs
		cap.material_override = gold
		cap.position = Vector3(side * 3.72, 4.58, 0)
		rootg.add_child(cap)
	var rope := _make_cyl(rootg, 0.024, 0.024, 7.55, Vector3(0, 4.22, 0), gold, 6)
	rope.rotation.z = PI * 0.5
	var cols := [Color("19b3ab"), Color("ffc13b"), Color("f2782e")]
	for i in 8:
		var xf := -3.15 + float(i) * 0.9
		var piv := Node3D.new()
		piv.position = Vector3(xf, 4.2, 0.02)
		rootg.add_child(piv)
		var fm := _flat_mat(cols[i % 3], 0.9)
		fm.cull_mode = BaseMaterial3D.CULL_DISABLED
		var fl := MeshInstance3D.new()
		var fq := QuadMesh.new()
		fq.size = Vector2(0.42, 0.56)
		fl.mesh = fq
		fl.material_override = fm
		fl.position = Vector3(0, -0.30, 0)
		fl.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		piv.add_child(fl)
		_banners.append({"pivot": piv, "phase": float(i) * 0.8, "amp": 0.16})


func _make_runestone(sv: float, lat: float, glow_col: Color, phase: float) -> void:
	if not _ground_exists_at(sv):
		return
	var rootr := Node3D.new()
	rootr.position = Rail.to_world(sv, lat, 0.0)
	rootr.rotation.y = Rail.yaw(sv)
	world_root.add_child(rootr)
	var stone := _flat_mat(Color("3c3852"))
	var body := _make_cyl(rootr, 0.16, 0.3, 1.55, Vector3(0, 0.77, 0), stone, 4)
	body.rotation.y = PI * 0.25
	_make_cyl(rootr, 0.36, 0.44, 0.2, Vector3(0, 0.1, 0), _flat_mat(Color("2c2a40")), 6)
	var strip := MeshInstance3D.new()
	var sm := BoxMesh.new()
	sm.size = Vector3(0.085, 0.82, 0.035)
	strip.mesh = sm
	strip.material_override = _flat_mat(glow_col, 1.0, true)
	strip.position = Vector3(0, 0.86, 0.245)
	strip.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	rootr.add_child(strip)
	var dot := MeshInstance3D.new()
	var dm := BoxMesh.new()
	dm.size = Vector3(0.28, 0.075, 0.035)
	dot.mesh = dm
	dot.material_override = _flat_mat(glow_col, 1.0, true)
	dot.position = Vector3(0, 1.2, 0.215)
	dot.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	rootr.add_child(dot)
	var halo := MeshInstance3D.new()
	var hq := QuadMesh.new()
	hq.size = Vector2(1.5, 1.5)
	halo.mesh = hq
	halo.material_override = Assets.make_glow_texture(Color(glow_col.r, glow_col.g, glow_col.b, 0.55), 0.75, 2.1)
	halo.position = Vector3(0, 0.95, 0.3)
	halo.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	rootr.add_child(halo)
	_torch_glows.append({"node": halo, "phase": phase, "base": Vector3(1.5, 1.5, 1.5)})


func _make_checkpoint_beacon(sv: float, lat: float) -> void:
	if not _ground_exists_at(sv):
		return
	var rootc := Node3D.new()
	rootc.name = "DawnBeacon"
	rootc.position = Rail.to_world(sv, lat, 0.0)
	rootc.rotation.y = Rail.yaw(sv)
	world_root.add_child(rootc)
	_make_cyl(rootc, 0.42, 0.56, 0.28, Vector3(0, 0.14, 0), _flat_mat(Color("6a5a48"), 0.95), 8)
	_make_cyl(rootc, 0.25, 0.36, 0.3, Vector3(0, 0.42, 0), _flat_mat(Color("7c6954"), 0.95), 8)
	var cry := MeshInstance3D.new()
	var cm := SphereMesh.new()
	cm.radius = 0.2
	cm.height = 0.8
	cm.radial_segments = 6
	cm.rings = 4
	cry.mesh = cm
	cry.material_override = _flat_mat(Color("9dffef"), 1.0, true)
	cry.position = Vector3(0, 1.12, 0)
	cry.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	rootc.add_child(cry)
	var halo := MeshInstance3D.new()
	var hq := QuadMesh.new()
	hq.size = Vector2(2.0, 2.0)
	halo.mesh = hq
	halo.material_override = Assets.make_glow_texture(Color(0.45, 0.95, 0.9, 0.62), 0.95, 2.1)
	halo.position = Vector3(0, 1.15, 0.2)
	halo.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	rootc.add_child(halo)
	_torch_glows.append({"node": halo, "phase": sv * 0.21, "base": Vector3(2.0, 2.0, 2.0)})


func _build_ambient_fx() -> void:
	_ambient_pollen = _make_ambient_emitter(34, 6.5, Vector3(11, 2.6, 13), Color(1.0, 0.92, 0.68, 0.95), 0.13, Vector3(0.0, 0.12, 0.0), 0.05, 0.25, 1.6)
	_ambient_leaves = _make_ambient_emitter(20, 7.5, Vector3(10, 4.0, 12), Color(1.0, 0.6, 0.26, 0.95), 0.16, Vector3(0.45, -0.95, 0.15), 0.15, 0.55, 2.2)
	_ambient_embers = _make_ambient_emitter(26, 5.5, Vector3(9, 2.2, 12), Color(0.85, 0.55, 1.0, 0.95), 0.12, Vector3(0.0, 0.85, 0.0), 0.2, 0.85, 1.7)


func _make_ambient_emitter(amount: int, lifetime: float, extents: Vector3, col: Color, size: float, grav: Vector3, vmin: float, vmax: float, spread: float) -> CPUParticles3D:
	var p := CPUParticles3D.new()
	p.amount = amount
	p.lifetime = lifetime
	p.preprocess = lifetime * 0.6
	p.local_coords = false
	p.emission_shape = CPUParticles3D.EMISSION_SHAPE_BOX
	p.emission_box_extents = extents
	p.direction = Vector3(0, 1, 0)
	p.spread = 180.0
	p.gravity = grav
	p.initial_velocity_min = vmin
	p.initial_velocity_max = vmax
	p.scale_amount_min = 0.55
	p.scale_amount_max = 1.25
	p.color = col
	p.emitting = false
	var mat := StandardMaterial3D.new()
	mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	mat.billboard_mode = BaseMaterial3D.BILLBOARD_PARTICLES
	mat.vertex_color_use_as_albedo = true
	mat.albedo_texture = Assets.soft_tex()
	mat.albedo_color = Color(1, 1, 1, 1)
	mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	mat.blend_mode = BaseMaterial3D.BLEND_MODE_ADD
	var q := QuadMesh.new()
	q.size = Vector2(size, size)
	q.material = mat
	p.mesh = q
	var gr := Gradient.new()
	gr.set_color(0, Color(1, 1, 1, 0.0))
	gr.set_color(1, Color(1, 1, 1, 0.0))
	gr.add_point(0.18, Color(1, 1, 1, 1.0))
	gr.add_point(0.72, Color(1, 1, 1, 0.8))
	p.color_ramp = gr
	p.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	world_root.add_child(p)
	return p


func _update_sky_life(_delta: float) -> void:
	for c in _clouds:
		var n: Sprite3D = c["node"]
		if not is_instance_valid(n):
			continue
		var b: Vector3 = c["base"]
		var ph: float = c["phase"]
		var dr: float = c["drift"]
		n.position = b + Vector3(sin(_t * 0.11 * dr + ph) * 5.0, sin(_t * 0.35 + ph) * 0.5, 0.0)
	for isl in _islands:
		var n3: Node3D = isl["node"]
		if not is_instance_valid(n3):
			continue
		var base: Vector3 = isl["base"]
		var ph3: float = isl["phase"]
		n3.position.y = base.y + sin(_t * 0.42 + ph3) * 0.7
	for bd in _birds:
		var bn: Node3D = bd["node"]
		if not is_instance_valid(bn):
			continue
		var phase: float = bd["phase"]
		var ang: float = phase + _t * float(bd["speed"])
		var ctr: Vector3 = bd["center"]
		var rad: float = bd["radius"]
		bn.position = ctr + Vector3(cos(ang) * rad, sin(ang * 2.0 + phase) * 0.9, sin(ang) * rad * 0.72)
		bn.rotation.y = -ang + PI * 0.5
		var wings: Array = bd["wings"]
		for wi in wings.size():
			var w: MeshInstance3D = wings[wi]
			if is_instance_valid(w):
				var sd := -1.0 if wi == 0 else 1.0
				w.rotation.z = sd * (0.28 + 0.42 * sin(_t * 8.0 + phase))


func _update_decor(_delta: float) -> void:
	for b in _banners:
		var piv: Node3D = b["pivot"]
		if not is_instance_valid(piv):
			continue
		var ph: float = b["phase"]
		var amp: float = b["amp"]
		piv.rotation.z = sin(_t * 1.9 + ph) * amp + sin(_t * 3.3 + ph * 1.7) * amp * 0.3
		piv.rotation.x = sin(_t * 1.4 + ph * 0.7) * 0.06


func _update_ambient(_delta: float) -> void:
	if player == null or _ambient_pollen == null:
		return
	var center := player.global_position + Rail.tangent(player.s) * 5.0 + Vector3(0, 2.0, 0)
	_ambient_pollen.global_position = center
	_ambient_leaves.global_position = center
	_ambient_embers.global_position = center
	_ambient_pollen.emitting = _act == 1
	_ambient_leaves.emitting = _act <= 2
	_ambient_embers.emitting = _act >= 3
