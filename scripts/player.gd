class_name Player
extends CharacterBody3D
## RAKKAN — tight corridor platforming with coyote time (0.12 s), jump buffering (0.14 s),
## double jump, Spin Attack, Body Slam, three-tier mask companion, blob drop-shadow and VFX hooks.

const GRAVITY := 32.0
const RUN_FWD := 7.6
const RUN_LAT := 7.15
const JUMP_V := 11.7
const DOUBLE_JUMP_V := 10.9
const COYOTE := 0.12
const BUFFER := 0.14
const SPIN_TIME := 0.44
const SPIN_ACTIVE_WINDOW := 0.34
const SPIN_COOLDOWN := 0.14
const SLAM_SPEED := 27.0
const GOLDEN_TIME := 12.0
const CAPSULE_R := 0.38
const CAPSULE_H := 1.36
const FEET_OFFSET := CAPSULE_H * 0.5

var stage: Node = null
signal stats_changed

# --- logical / physical state
var s := 3.0
var lateral := 0.0
var dead := false
var _t := 0.0
var _was_on_floor := false
var _air_time := 0.0
var _facing_target := 0.0
var _coyote := 0.0
var _buffer := 0.0
var _air_jumps := 1
var slam_count := 0
var _spin_timer := 0.0
var _spin_cd := 0.0
var _spin_angle := 0.0
var _slamming := false
var _invuln := 0.0
var _anim_key := ""

# --- mask companion
var mask_tier := 1
var base_tier := 1
var shield := 1
var max_shield := 1
var golden_timer := 0.0

# --- nodes
var visual_pivot: Node3D
var model_holder: Node3D
var hero: Node3D
var _anim: AnimationPlayer
var _spin_fx: MeshInstance3D
var _spin_mat: ShaderMaterial
var _shadow_root: Node3D
var _shadow_mesh: MeshInstance3D
var _shadow_mat: ShaderMaterial
var _hero_aura: MeshInstance3D
var _hero_aura_mat: ShaderMaterial
var _mask_root: Node3D
var _mask_scene: Node3D
var _mask_anim: AnimationPlayer
var _mask_crown: Node3D
var _mask_feathers: Node3D
var _mask_halo: MeshInstance3D
var _mask_halo_mat: ShaderMaterial
var _mask_meshes: Array = []
var _mask_idle_delay := 0.0
var _gold_overlay: StandardMaterial3D
var _gold_sparks: Array[MeshInstance3D] = []
var _gold_particles: CPUParticles3D
var _hero_light: OmniLight3D
var _trail_mi: MeshInstance3D
var _trail_im: ImmediateMesh
var _trail_pts: Array[Vector3] = []
var _squash := 0.0
var _lean_z := 0.0
var _lean_x := 0.0
var _step_timer := 0.0
var _step_idx := 0


func _ready() -> void:
	_build_visuals()


func setup(stage_ref: Node) -> void:
	stage = stage_ref


func _build_visuals() -> void:
	collision_layer = 4
	collision_mask = 3
	floor_snap_length = 0.28
	floor_max_angle = deg_to_rad(48.0)
	safe_margin = 0.02
	var cs := CollisionShape3D.new()
	var cap := CapsuleShape3D.new()
	cap.radius = CAPSULE_R
	cap.height = CAPSULE_H
	cs.shape = cap
	add_child(cs)

	visual_pivot = Node3D.new()
	visual_pivot.name = "VisualPivot"
	add_child(visual_pivot)
	model_holder = Node3D.new()
	model_holder.name = "ModelHolder"
	visual_pivot.add_child(model_holder)
	hero = Assets.spawn("hero", Vector3(0, -FEET_OFFSET, 0), 0.0, 0.84, model_holder)
	_anim = Assets.anim_player(hero)
	_mark_no_shadow(hero)

	# Spin vortex (additive torus shader)
	var torus := TorusMesh.new()
	torus.inner_radius = 0.5
	torus.outer_radius = 1.5
	torus.rings = 30
	torus.ring_segments = 12
	_spin_fx = MeshInstance3D.new()
	_spin_fx.mesh = torus
	_spin_mat = ShaderMaterial.new()
	_spin_mat.shader = load("res://shaders/spin_vortex.gdshader")
	_spin_mat.set_shader_parameter("power", 0.0)
	_spin_fx.material_override = _spin_mat
	_spin_fx.scale = Vector3(1.0, 0.28, 1.0)
	_spin_fx.position = Vector3(0, -0.08, 0)
	_spin_fx.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	_spin_fx.visible = false
	add_child(_spin_fx)

	# Golden Noon aura
	_hero_aura = MeshInstance3D.new()
	var aq := QuadMesh.new()
	aq.size = Vector2(2.9, 2.9)
	_hero_aura.mesh = aq
	_hero_aura_mat = Assets.make_glow_texture(Color("ffc63d"), 1.4, 2.0)
	_hero_aura.material_override = _hero_aura_mat
	_hero_aura.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	_hero_aura.position = Vector3(0, 0.1, 0)
	_hero_aura.visible = false
	add_child(_hero_aura)
	_build_gold_particles()
	_build_scarf_trail()
	# Soft warm key light so the hero always separates from the bright sand.
	_hero_light = OmniLight3D.new()
	_hero_light.light_color = Color(1.0, 0.82, 0.62)
	_hero_light.light_energy = 0.38
	_hero_light.omni_range = 4.6
	_hero_light.omni_attenuation = 1.6
	_hero_light.shadow_enabled = false
	_hero_light.position = Vector3(0, 0.25, 0.55)
	add_child(_hero_light)
	for i in 3:
		var sp := MeshInstance3D.new()
		var sm := SphereMesh.new()
		sm.radius = 0.075
		sm.height = 0.15
		sp.mesh = sm
		var gm := StandardMaterial3D.new()
		gm.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
		gm.albedo_color = Color("ffe27a")
		sp.material_override = gm
		sp.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		sp.visible = false
		add_child(sp)
		_gold_sparks.append(sp)

	# Projected drop-shadow blob (always under the player, independent of light shadows)
	_shadow_root = Node3D.new()
	_shadow_root.top_level = true
	add_child(_shadow_root)
	_shadow_mesh = MeshInstance3D.new()
	var sq := QuadMesh.new()
	sq.size = Vector2(1.55, 1.55)
	_shadow_mesh.mesh = sq
	_shadow_mat = ShaderMaterial.new()
	_shadow_mat.shader = load("res://shaders/blob_shadow.gdshader")
	_shadow_mat.set_shader_parameter("opacity", 0.62)
	_shadow_mesh.material_override = _shadow_mat
	_shadow_mesh.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	_shadow_mesh.rotation.x = -PI * 0.5
	_shadow_root.add_child(_shadow_mesh)

	# Mask companion
	_mask_root = Node3D.new()
	_mask_root.top_level = true
	add_child(_mask_root)
	_mask_scene = Assets.spawn("mask", Vector3.ZERO, 0.0, 0.66, _mask_root)
	_mark_no_shadow(_mask_scene)
	_mask_anim = Assets.anim_player(_mask_scene)
	_mask_crown = Assets.find_node(_mask_scene, "MaskCrown")
	_mask_feathers = Assets.find_node(_mask_scene, "MaskFeathers")
	_mask_meshes = Assets.find_all(_mask_scene, "MeshInstance3D")
	_mask_halo = MeshInstance3D.new()
	var hq := QuadMesh.new()
	hq.size = Vector2(1.55, 1.55)
	_mask_halo.mesh = hq
	_mask_halo_mat = Assets.make_glow_texture(Color(0.3, 0.95, 0.92, 0.6), 0.9, 2.1)
	_mask_halo.material_override = _mask_halo_mat
	_mask_halo.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	_mask_halo.position = Vector3(0, 0.05, -0.1)
	_mask_root.add_child(_mask_halo)
	_gold_overlay = StandardMaterial3D.new()
	_gold_overlay.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	_gold_overlay.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	_gold_overlay.blend_mode = BaseMaterial3D.BLEND_MODE_ADD
	_gold_overlay.albedo_color = Color(1.0, 0.74, 0.24, 0.5)
	_gold_overlay.no_depth_test = false
	mask_tier = 1
	base_tier = 1
	shield = 1
	max_shield = 1
	_apply_mask_tier(false)


func _mark_no_shadow(root: Node) -> void:
	for m in Assets.find_all(root, "MeshInstance3D"):
		# Keep hero / mask directional shadows ON (they are characters) — only disable receive on glows.
		pass


# ------------------------------------------------------------------ spawning / state
func place_at(s_val: float, lat: float, ground_y: float = 0.0) -> void:
	s = s_val
	lateral = lat
	global_position = Rail.to_world(s_val, lat, ground_y + FEET_OFFSET + 0.06)
	velocity = Vector3.ZERO
	_was_on_floor = false
	_air_time = 0.0
	_facing_target = 0.0
	_facing_snap()
	_snap_mask()
	_update_shadow()
	_play_state_anim("Idle", true, 1.0, 0.0, true)


func _facing_snap() -> void:
	if visual_pivot:
		visual_pivot.rotation.y = 0.0


func respawn_at(s_val: float, lat: float, tier: int) -> void:
	dead = false
	_slamming = false
	_spin_timer = 0.0
	_spin_cd = 0.0
	_spin_angle = 0.0
	golden_timer = 0.0
	_invuln = 1.25
	base_tier = clampi(tier, 1, 2)
	mask_tier = base_tier
	max_shield = base_tier
	shield = base_tier
	_buffer = 0.0
	_coyote = 0.0
	_air_jumps = 1
	model_holder.rotation.y = 0.0
	_trail_pts.clear()
	_gold_particles.emitting = false
	_hero_aura.visible = false
	for sp in _gold_sparks:
		sp.visible = false
	_gold_particles.emitting = false
	place_at(s_val, lat, 0.0)
	_trail_pts.clear()
	_squash = 0.0
	_gold_particles.emitting = false
	_apply_mask_tier(false)
	_play_mask("Idle", true, 1.0, 0.0, true)
	Audio.play_music("stage", 0.7)
	stats_changed.emit()


func teleport_to(s_val: float, lat: float) -> void:
	dead = false
	_slamming = false
	_spin_timer = 0.0
	golden_timer = 0.0
	velocity = Vector3.ZERO
	_trail_pts.clear()
	_gold_particles.emitting = false
	_hero_aura.visible = false
	for sp in _gold_sparks:
		sp.visible = false
	place_at(s_val, lat, 0.0)


func spin_active() -> bool:
	return _spin_timer > (SPIN_TIME - SPIN_ACTIVE_WINDOW)


func golden_active() -> bool:
	return golden_timer > 0.0


func invulnerable() -> bool:
	return _invuln > 0.0 or golden_active() or dead


# ------------------------------------------------------------------ main physics step
func _physics_process(delta: float) -> void:
	if stage == null:
		return
	_t += delta
	_update_mask(delta)
	if dead:
		velocity.x = move_toward(velocity.x, 0.0, 18.0 * delta)
		velocity.z = move_toward(velocity.z, 0.0, 18.0 * delta)
		velocity.y -= GRAVITY * delta
		if global_position.y > -7.0:
			move_and_slide()
		_update_shadow()
		return

	_invuln = maxf(0.0, _invuln - delta)
	_spin_cd = maxf(0.0, _spin_cd - delta)
	_buffer = maxf(0.0, _buffer - delta)
	if golden_timer > 0.0:
		golden_timer -= delta
		if golden_timer <= 0.0:
			_end_golden()

	var on_floor := is_on_floor()
	if on_floor:
		# Refresh the air-jump allowance every grounded frame so double jump works after every landing.
		_coyote = COYOTE
		_air_jumps = 1
	else:
		_coyote = maxf(0.0, _coyote - delta)

	if Input.is_action_just_pressed("jump"):
		_buffer = BUFFER
	if Input.is_action_just_pressed("spin"):
		start_spin()
	if Input.is_action_just_pressed("slam") and not on_floor and not _slamming:
		start_slam()

	if _buffer > 0.0 and not _slamming:
		if on_floor or _coyote > 0.0:
			_do_jump(false)
			on_floor = false
		elif _air_jumps > 0:
			_do_jump(true)
			on_floor = false

	# Input → rail-space movement (W/S along the rail, A/D lateral)
	var ix := Input.get_axis("mv_left", "mv_right")
	var iz := Input.get_axis("mv_back", "mv_fwd")
	var inp := Vector2(ix, iz)
	if inp.length() > 1.0:
		inp = inp.normalized()
	if inp.length() > 0.12:
		_update_facing(inp)

	var fwd := Rail.tangent(s)
	var rgt := Rail.right(s)
	var target := fwd * inp.y * RUN_FWD + rgt * inp.x * RUN_LAT
	if target.length() > RUN_FWD:
		target = target.normalized() * RUN_FWD * 0.97
	if _slamming:
		target *= 0.10
	elif not on_floor:
		target *= 0.93
	elif spin_active():
		target *= 0.86

	var accel := 62.0
	if not on_floor:
		accel = 27.0
	elif inp.length() < 0.05:
		accel = 75.0
	velocity.x = move_toward(velocity.x, target.x, accel * delta)
	velocity.z = move_toward(velocity.z, target.z, accel * delta)

	if not on_floor:
		var g_now := GRAVITY
		if not _slamming and absf(velocity.y) < 2.3:
			g_now *= 0.72
		if Input.is_action_just_released("jump") and velocity.y > 2.0:
			velocity.y *= 0.54
		velocity.y = maxf(velocity.y - g_now * delta, -SLAM_SPEED if _slamming else -27.0)
	elif velocity.y < 0.0:
		velocity.y = -0.4

	var pre_vy := velocity.y
	move_and_slide()

	s = -global_position.z
	lateral = (global_position - Rail.point(s)).dot(Rail.right(s))

	# Stomp crates / invincible contact
	var bounced := false
	if pre_vy <= -1.5:
		for i in get_slide_collision_count():
			var col := get_slide_collision(i)
			var body := col.get_collider()
			if body != null and col.get_normal().y > 0.45 and body.has_method("on_player_stomped"):
				var power: float = body.on_player_stomped(self)
				if power > 0.0:
					velocity.y = power
					bounced = true
					_was_on_floor = false
					_air_jumps = 1
					_air_time = 0.0
					_slamming = false
					_anim_key = ""
					_play_state_anim("Jump", false, 0.9, 0.06, true)
					Audio.play_sfx("stomp", 1.05, -7.0, 0.05)
					break
	if golden_active() and not bounced:
		for i in get_slide_collision_count():
			var c2 := get_slide_collision(i)
			var b2 := c2.get_collider()
			if b2 != null and b2.has_method("on_invincible_touch") and not bool(b2.get("broken")):
				b2.on_invincible_touch(self)

	if bounced:
		_update_spin_fx(delta)
		_update_visuals(delta)
		_update_shadow()
		return

	var landed := is_on_floor() and not on_floor
	if landed:
		_on_landed(pre_vy)

	# Spin window
	if _spin_timer > 0.0:
		_spin_timer = maxf(0.0, _spin_timer - delta)
		if _spin_timer > (SPIN_TIME - SPIN_ACTIVE_WINDOW):
			stage.spin_attack(global_position, self)
		if _spin_timer > 0.0:
			_spin_angle += delta * (24.0 + 12.0 * (_spin_timer / SPIN_TIME))
			model_holder.rotation.y = _spin_angle
		else:
			_spin_angle = 0.0
			model_holder.rotation.y = 0.0
	else:
		model_holder.rotation.y = 0.0
	_update_spin_fx(delta)

	if global_position.y < -4.2 and not dead:
		dead = true
		velocity = Vector3.ZERO
		Audio.play_sfx("hurt", 0.9, -2.0)
		stage.on_player_died("fall")
		return

	_was_on_floor = is_on_floor()
	_air_time = 0.0 if _was_on_floor else _air_time + delta
	_update_visuals(delta)
	_update_shadow()


func _update_facing(inp: Vector2) -> void:
	var fwd := Rail.tangent(s)
	var rgt := Rail.right(s)
	var dir := fwd * inp.y * RUN_FWD + rgt * inp.x * RUN_LAT
	if dir.length() < 0.01:
		_facing_target = 0.0
		return
	var yaw_world := atan2(-dir.x, -dir.z)
	_facing_target = wrapf(yaw_world - Rail.yaw(s), -PI, PI)


func _do_jump(is_double: bool) -> void:
	_buffer = 0.0
	_coyote = 0.0
	_slamming = false
	_air_time = 0.0
	_anim_key = ""
	if is_double:
		_air_jumps -= 1
		velocity.y = DOUBLE_JUMP_V
		_squash = 0.11
		stage.camera_kick(2.2)
		Audio.play_sfx("double_jump", 1.0, 0.0, 0.03)
		stage.vfx.shockwave(global_position - Vector3(0, FEET_OFFSET - 0.1, 0), Color("7df7ff"), 1.4, 0.3)
		stage.vfx.spark_burst(global_position - Vector3(0, FEET_OFFSET, 0), Color("9af7ff"), 8, 4.0, 80.0, 0.35, 0.18, -2.0)
		_play_state_anim("Jump", false, 1.08, 0.04, true)
	else:
		velocity.y = JUMP_V
		_air_jumps = 1
		_squash = 0.12
		stage.camera_kick(1.2)
		Audio.play_sfx("jump", 1.0, -1.0, 0.04)
		stage.vfx.dust(global_position - Vector3(0, FEET_OFFSET, 0), 5, 0.8)
		_play_state_anim("Jump", false, 1.0, 0.05, true)


func start_spin() -> void:
	if _spin_cd > 0.0 or _slamming or dead:
		return
	_spin_timer = SPIN_TIME
	_spin_cd = SPIN_TIME + SPIN_COOLDOWN
	_spin_angle = 0.0
	Audio.play_sfx("spin", 1.0, 0.0, 0.04)
	stage.camera_shake(0.07)
	stage.camera_kick(2.6)
	_anim_key = ""
	_play_state_anim("Spin", false, 1.25, 0.04, true)


func start_slam() -> void:
	if is_on_floor() or _slamming:
		return
	_slamming = true
	slam_count += 1
	velocity.y = -SLAM_SPEED
	velocity.x *= 0.25
	velocity.z *= 0.25
	_anim_key = ""
	stage.camera_kick(3.2)
	Audio.play_sfx("slam_start", 1.0, -1.0)
	_play_state_anim("Slam", false, 1.15, 0.05, true)


func _on_landed(pre_vy: float) -> void:
	var feet := global_position - Vector3(0, FEET_OFFSET, 0)
	if _slamming:
		_slamming = false
		velocity.x *= 0.2
		velocity.z *= 0.2
		_squash = -0.2
		Audio.play_sfx("slam_hit", 1.0, 0.0)
		stage.camera_shake(0.42)
		stage.camera_kick(1.8)
		stage.camera_dip(0.22)
		if stage.has_method("on_player_slam_impact"):
			stage.on_player_slam_impact(global_position, 2.3)
		stage.vfx.shockwave(feet, Color("ffd27a"), 2.6, 0.42)
		stage.vfx.shockwave(feet, Color("7df7ff"), 1.9, 0.34)
		stage.vfx.dust(feet, 14, 1.5)
		stage.vfx.splinters(feet + Vector3(0, 0.15, 0), 8, Color(0.9, 0.8, 0.6))
		stage.slam_attack(global_position, 2.3, self)
	else:
		if pre_vy < -3.0:
			_squash = clampf(pre_vy * 0.014, -0.2, -0.06)
			stage.camera_dip(clampf(-pre_vy * 0.007, 0.02, 0.13))
		if pre_vy < -7.0:
			Audio.play_sfx("land", 1.0, -5.0, 0.06)
			stage.vfx.dust(feet, 7, 1.0)
			stage.camera_shake(0.07)
		elif pre_vy < -3.0:
			stage.vfx.dust(feet, 3, 0.65)


# ------------------------------------------------------------------ polish: scarf ribbon, sparks
func _build_gold_particles() -> void:
	var p := CPUParticles3D.new()
	p.amount = 28
	p.lifetime = 0.95
	p.emitting = false
	p.local_coords = true
	p.randomness = 0.7
	var mat := StandardMaterial3D.new()
	mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	mat.billboard_mode = BaseMaterial3D.BILLBOARD_PARTICLES
	mat.vertex_color_use_as_albedo = true
	mat.albedo_texture = Assets.soft_tex()
	mat.albedo_color = Color("ffe27a")
	mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	mat.blend_mode = BaseMaterial3D.BLEND_MODE_ADD
	var q := QuadMesh.new()
	q.size = Vector2(0.17, 0.17)
	q.material = mat
	p.mesh = q
	p.position = Vector3(0, 0.12, 0)
	p.emission_shape = CPUParticles3D.EMISSION_SHAPE_SPHERE
	p.emission_sphere_radius = 0.55
	p.direction = Vector3(0, 1, 0)
	p.spread = 78.0
	p.gravity = Vector3(0, 0.6, 0)
	p.initial_velocity_min = 0.3
	p.initial_velocity_max = 1.25
	p.scale_amount_min = 0.45
	p.scale_amount_max = 1.25
	var grad := Gradient.new()
	grad.set_color(0, Color(1.0, 0.93, 0.62, 1.0))
	grad.set_color(1, Color(1.0, 0.55, 0.15, 0.0))
	p.color_initial_ramp = grad
	add_child(p)
	_gold_particles = p


func _build_scarf_trail() -> void:
	_trail_im = ImmediateMesh.new()
	_trail_mi = MeshInstance3D.new()
	_trail_mi.mesh = _trail_im
	_trail_mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	_trail_mi.extra_cull_margin = 4.0
	var m := StandardMaterial3D.new()
	m.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	m.vertex_color_use_as_albedo = true
	m.cull_mode = BaseMaterial3D.CULL_DISABLED
	m.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	m.albedo_color = Color(1, 1, 1, 1)
	_trail_mi.material_override = m
	add_child(_trail_mi)
	_trail_mi.top_level = true
	_trail_mi.global_transform = Transform3D.IDENTITY


func _process(_delta: float) -> void:
	_update_trail()


func _update_trail() -> void:
	if _trail_mi == null or model_holder == null:
		return
	if dead or not is_inside_tree():
		_trail_mi.visible = false
		return
	var anchor := global_position + Vector3(0, 0.5, 0) + model_holder.global_transform.basis.z * 0.24
	if _trail_pts.is_empty():
		for i in 16:
			_trail_pts.append(anchor)
	else:
		var prev := _trail_pts[0]
		var dist := prev.distance_to(anchor)
		if dist > 0.006:
			var steps := clampi(int(ceil(dist / 0.15)), 1, 10)
			for k in steps:
				var f := float(k + 1) / float(steps)
				_trail_pts.insert(0, prev.lerp(anchor, f))
			while _trail_pts.size() > 16:
				_trail_pts.pop_back()
		else:
			_trail_pts[0] = anchor
	var cam := get_viewport().get_camera_3d()
	if cam == null:
		_trail_mi.visible = false
		return
	_trail_mi.visible = true
	var cam_pos := cam.global_position
	var n := _trail_pts.size()
	var base_col := Color(1.0, 0.76, 0.3, 0.95) if golden_active() else Color(0.06, 0.72, 0.68, 0.95)
	var tip_col := Color(1.0, 0.95, 0.78, 0.0) if golden_active() else Color(0.72, 1.0, 0.96, 0.0)
	var spin_boost := 1.38 if _spin_timer > 0.0 else 1.0
	_trail_im.clear_surfaces()
	_trail_im.surface_begin(Mesh.PRIMITIVE_TRIANGLE_STRIP)
	for i in n:
		var p := _trail_pts[i]
		var t := float(i) / float(n - 1)
		var width := lerpf(0.17, 0.012, t) * spin_boost
		var other := _trail_pts[i + 1] if i < n - 1 else _trail_pts[i - 1]
		var tangent := p - other
		if tangent.length_squared() < 0.00001:
			tangent = Vector3(0, 0, 1)
		var side := tangent.cross(cam_pos - p)
		if side.length_squared() < 0.00001:
			side = Vector3.RIGHT
		side = side.normalized() * width
		var c := base_col.lerp(tip_col, pow(t, 0.72))
		_trail_im.surface_set_color(c)
		_trail_im.surface_add_vertex(p + side)
		_trail_im.surface_set_color(c)
		_trail_im.surface_add_vertex(p - side)
	_trail_im.surface_end()


# ------------------------------------------------------------------ damage / mask
func take_hit(source_pos: Vector3, _cause: String = "hit") -> bool:
	if dead or _invuln > 0.0 or golden_active():
		return false
	_invuln = 1.25
	if shield > 0:
		shield -= 1
		Audio.play_sfx("shield_hit", 1.0, 0.0)
		stage.camera_shake(0.3)
		stage.vfx.spark_burst(global_position + Vector3(0, 0.2, 0), Color("62f0e6"), 18, 8.0, 180.0, 0.55, 0.26, -5.0)
		stage.vfx.shockwave(global_position - Vector3(0, FEET_OFFSET - 0.1, 0), Color("7df7ff"), 1.8, 0.32)
		var away := global_position - source_pos
		away.y = 0.0
		if away.length() < 0.1:
			away = -Rail.tangent(s)
		away = away.normalized()
		velocity = away * 5.2 + Vector3(0, 5.2, 0)
		_slamming = false
		_spin_timer = 0.0
		if shield == 0:
			stage.toast("toast_shield_lost")
			_play_mask("Droop", true, 1.0, 0.1, true)
			_mask_idle_delay = 1.0
		stats_changed.emit()
		return false
	die(_cause)
	return true


func die(cause: String) -> void:
	if dead:
		return
	dead = true
	_spin_timer = 0.0
	_slamming = false
	golden_timer = 0.0
	_anim_key = ""
	_hero_aura.visible = false
	for sp in _gold_sparks:
		sp.visible = false
	velocity = Vector3(0, 5.0 if cause != "fall" else 0.0, 0)
	_play_state_anim("Hit", false, 1.0, 0.04, true)
	Audio.play_sfx("hurt", 1.0, 0.0)
	stage.on_player_died(cause)


func refill_shield(play_sound: bool = false) -> void:
	if golden_active():
		return
	var changed := shield < max_shield
	shield = max_shield
	if play_sound and changed:
		stage.vfx.shockwave(global_position - Vector3(0, FEET_OFFSET - 0.1, 0), Color("7df7ff"), 1.6, 0.35)
	stats_changed.emit()


func upgrade_to_tier2(play_fx: bool = true) -> void:
	base_tier = 2
	if golden_active():
		return
	mask_tier = 2
	max_shield = 2
	shield = 2
	_apply_mask_tier(true)
	if play_fx:
		Audio.play_sfx("tier_up", 1.0, -1.0)
		stage.vfx.shockwave(global_position - Vector3(0, FEET_OFFSET - 0.1, 0), Color("ffd257"), 2.6, 0.5)
		stage.vfx.spark_burst(global_position + Vector3(0, 0.8, 0), Color("ffe27a"), 22, 9.0, 180.0, 0.75, 0.28, -4.0)
	stats_changed.emit()


func activate_golden() -> void:
	if dead:
		return
	if not golden_active():
		base_tier = clampi(maxi(base_tier, mask_tier if mask_tier < 3 else 2), 1, 2)
	mask_tier = 3
	max_shield = 2
	shield = 2
	golden_timer = GOLDEN_TIME
	_invuln = maxf(_invuln, 0.2)
	_apply_mask_tier(true)
	_hero_aura.visible = true
	for sp in _gold_sparks:
		sp.visible = true
	if _gold_particles:
		_gold_particles.emitting = true
	Audio.play_sfx("golden_start", 1.0, 0.0)
	Audio.play_music("invincible", 0.25)
	stage.vfx.shockwave(global_position - Vector3(0, FEET_OFFSET - 0.1, 0), Color("ffd257"), 4.5, 0.6)
	stage.vfx.shockwave(global_position - Vector3(0, FEET_OFFSET - 0.1, 0), Color("fff6d0"), 3.0, 0.45)
	stage.vfx.spark_burst(global_position + Vector3(0, 0.6, 0), Color("ffe27a"), 36, 12.0, 180.0, 0.9, 0.34, -5.0)
	stage.vfx.glow_flash(global_position + Vector3(0, 0.5, 0), Color("ffd257"), 2.0, 8.0, 0.5)
	stage.camera_shake(0.35)
	stage.toast("toast_golden")
	stats_changed.emit()


func _end_golden() -> void:
	golden_timer = 0.0
	mask_tier = base_tier
	max_shield = base_tier
	shield = base_tier
	_apply_mask_tier(false)
	_hero_aura.visible = false
	for sp in _gold_sparks:
		sp.visible = false
	if _gold_particles:
		_gold_particles.emitting = false
	Audio.play_sfx("golden_end", 1.0, -2.0)
	Audio.play_music("stage", 0.55)
	stage.toast("toast_golden_end")
	stage.on_golden_end()
	stats_changed.emit()


func _apply_mask_tier(celebrate: bool = false) -> void:
	if _mask_feathers:
		_mask_feathers.visible = mask_tier >= 2
	if _mask_crown:
		_mask_crown.visible = mask_tier >= 2
	var overlay: Material = _gold_overlay if mask_tier >= 3 else null
	for m in _mask_meshes:
		if m is MeshInstance3D and m != _mask_halo:
			m.material_overlay = overlay
	var halo_size := 1.55
	if mask_tier == 1:
		_mask_halo_mat.set_shader_parameter("tint", Color(0.3, 0.95, 0.92, 0.55))
		_mask_halo_mat.set_shader_parameter("energy", 0.8)
		halo_size = 1.35
	elif mask_tier == 2:
		_mask_halo_mat.set_shader_parameter("tint", Color(0.36, 0.95, 1.0, 0.75))
		_mask_halo_mat.set_shader_parameter("energy", 1.25)
		halo_size = 1.75
	else:
		_mask_halo_mat.set_shader_parameter("tint", Color(1.0, 0.78, 0.28, 0.95))
		_mask_halo_mat.set_shader_parameter("energy", 2.2)
		halo_size = 2.5
	var hq: QuadMesh = _mask_halo.mesh
	if hq:
		hq.size = Vector2(halo_size, halo_size)
	if celebrate:
		_play_mask("Surge", false, 1.1, 0.08, true)
		_mask_idle_delay = 0.95
	else:
		_play_mask("Idle", true, 1.0, 0.15, true)


func _play_mask(key: String, loop: bool, speed: float, blend: float, force: bool = false) -> void:
	if _mask_anim:
		Assets.play_anim(_mask_anim, key, loop, speed, blend, force)


func _update_mask(delta: float) -> void:
	if _mask_root == null:
		return
	var t := _t
	var base := Rail.to_world(s, lateral + 1.02, 0.0) - Rail.tangent(s) * 0.12
	var feet_y := maxf(global_position.y - FEET_OFFSET, -2.0)
	var target := base + Vector3(0, feet_y + 1.54 + sin(t * 2.6) * 0.09, 0)
	if golden_active():
		target += Vector3(0, 0.12 + sin(t * 6.0) * 0.04, 0)
	if _mask_root.global_position.distance_to(target) > 9.0:
		_mask_root.global_position = target
	else:
		_mask_root.global_position = _mask_root.global_position.lerp(target, 1.0 - exp(-9.5 * delta))
	_mask_root.rotation.y = Rail.yaw(s) + PI + sin(t * 1.7) * 0.16
	_mask_root.rotation.z = sin(t * 2.3) * 0.055
	if _mask_halo_mat:
		_mask_halo_mat.set_shader_parameter("energy", float(_mask_halo_mat.get_shader_parameter("energy")))
	if _mask_idle_delay > 0.0:
		_mask_idle_delay -= delta
		if _mask_idle_delay <= 0.0:
			_play_mask("Idle", true, 1.0, 0.18, false)
	# golden sparks orbit
	if golden_active():
		for i in _gold_sparks.size():
			var a := t * 3.6 + float(i) * TAU / float(_gold_sparks.size())
			_gold_sparks[i].position = Vector3(cos(a) * 1.05, 0.35 + sin(a * 1.7) * 0.55, sin(a) * 1.05)
			_gold_sparks[i].scale = Vector3.ONE * (0.9 + 0.25 * sin(t * 8.0 + i))
		_hero_aura_mat.set_shader_parameter("energy", 1.25 + 0.35 * sin(t * 7.0))


func _snap_mask() -> void:
	if _mask_root == null:
		return
	var base := Rail.to_world(s, lateral + 1.02, 0.0) - Rail.tangent(s) * 0.12
	var feet_y := maxf(global_position.y - FEET_OFFSET, -2.0)
	_mask_root.global_position = base + Vector3(0, feet_y + 1.54, 0)


# ------------------------------------------------------------------ visuals / helpers
func _play_state_anim(key: String, loop: bool, speed: float, blend: float, force: bool = false) -> void:
	if not force and key == _anim_key:
		if _anim:
			_anim.speed_scale = speed
		return
	_anim_key = key
	Assets.play_anim(_anim, key, loop, speed, blend, true)


func _update_visuals(delta: float) -> void:
	if visual_pivot:
		visual_pivot.rotation.y = lerp_angle(visual_pivot.rotation.y, _facing_target, 1.0 - exp(-14.0 * delta))
	if _spin_timer > (SPIN_TIME - 0.14):
		_play_state_anim("Spin", false, 1.3, 0.04)
	elif _slamming:
		_play_state_anim("Slam", false, 1.15, 0.05)
	elif not is_on_floor():
		if _air_time < 0.34 and velocity.y > -2.2:
			_play_state_anim("Jump", false, 1.0, 0.07)
		else:
			_play_state_anim("Fall", true, 1.0 + clampf(-velocity.y * 0.008, 0.0, 0.5), 0.14)
	else:
		var ix := Input.get_axis("mv_left", "mv_right")
		var iz := Input.get_axis("mv_back", "mv_fwd")
		var mag := Vector2(ix, iz).length()
		if mag > 0.12:
			var hsp := Vector2(velocity.x, velocity.z).length()
			_play_state_anim("Run", true, clampf(hsp / RUN_FWD * 1.08, 0.72, 1.32), 0.11)
		else:
			_play_state_anim("Idle", true, 1.0, 0.16)
	# squash & stretch (landing compresses, jumping stretches)
	_squash = lerpf(_squash, 0.0, 1.0 - exp(-12.5 * delta))
	if visual_pivot:
		visual_pivot.scale = Vector3(1.0 - _squash * 0.45, 1.0 + _squash, 1.0 - _squash * 0.45)
	# lean into motion and bank with lateral velocity
	if model_holder:
		var lat_v := velocity.dot(Rail.right(s))
		var fwd_v := velocity.dot(Rail.tangent(s))
		var tz := clampf(-lat_v * 0.022, -0.17, 0.17)
		var tx := -clampf(fwd_v * 0.011, 0.0, 0.13)
		if dead:
			tx = 0.0
			tz = 0.0
		var lk := 1.0 - exp(-10.0 * delta)
		_lean_z = lerpf(_lean_z, tz, lk)
		_lean_x = lerpf(_lean_x, tx, lk)
		model_holder.rotation.z = _lean_z
		model_holder.rotation.x = _lean_x
	# sand footsteps + tiny dust kicks
	if is_on_floor() and not dead and Vector2(velocity.x, velocity.z).length() > 2.2 and _spin_timer <= 0.0:
		_step_timer -= delta
		if _step_timer <= 0.0:
			_step_timer = 0.25 + randf() * 0.045
			_step_idx = (_step_idx + 1) % 3
			Audio.play_sfx("step_%d" % (_step_idx + 1), 0.9 + randf_range(-0.05, 0.08), -15.0, 0.05)
			stage.vfx.dust(global_position - Vector3(0, FEET_OFFSET - 0.02, 0), 1, 0.42)
			if golden_active():
				stage.vfx.spark_burst(global_position - Vector3(0, FEET_OFFSET, 0), Color("ffe27a"), 2, 1.4, 65.0, 0.25, 0.1, -1.0)
	elif not is_on_floor():
		_step_timer = minf(_step_timer, 0.06)


func _update_spin_fx(delta: float) -> void:
	var k := clampf(_spin_timer / 0.16, 0.0, 1.0)
	if k > 0.0:
		_spin_fx.visible = true
		_spin_mat.set_shader_parameter("power", k)
		_spin_fx.rotate_y(delta * 30.0)
		if golden_active():
			_spin_mat.set_shader_parameter("tint_a", Color(1.0, 0.85, 0.35, 1.0))
			_spin_mat.set_shader_parameter("tint_b", Color(1.0, 0.45, 0.15, 1.0))
		else:
			_spin_mat.set_shader_parameter("tint_a", Color(0.2, 0.94, 0.9, 1.0))
			_spin_mat.set_shader_parameter("tint_b", Color(1.0, 0.66, 0.24, 1.0))
		var sc := 1.0 + 0.12 * sin(_t * 26.0)
		_spin_fx.scale = Vector3(sc, 0.28, sc)
	else:
		_spin_fx.visible = false


func _update_shadow() -> void:
	if _shadow_root == null or not is_inside_tree():
		return
	var space := get_world_3d().direct_space_state
	if space == null:
		_shadow_root.visible = false
		return
	var from := global_position + Vector3(0, 0.4, 0)
	var to := global_position + Vector3(0, -12.0, 0)
	var query := PhysicsRayQueryParameters3D.create(from, to, 3, [get_rid()])
	var hit := space.intersect_ray(query)
	if hit.is_empty():
		_shadow_root.visible = false
		return
	_shadow_root.visible = true
	var hp: Vector3 = hit["position"]
	_shadow_root.global_position = hp + Vector3(0, 0.045, 0)
	var feet_y := global_position.y - FEET_OFFSET
	var height := maxf(0.0, feet_y - hp.y)
	var sc := clampf(1.0 - height * 0.075, 0.5, 1.0)
	_shadow_root.scale = Vector3(sc, 1.0, sc)
	_shadow_mat.set_shader_parameter("opacity", clampf(0.62 - height * 0.045, 0.24, 0.62))
