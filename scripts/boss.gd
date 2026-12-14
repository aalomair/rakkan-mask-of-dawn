class_name Boss
extends Node3D
## The Gloom Engine — finale guardian that appears when the Nitro Switch is flipped.
## Three orbiting Dawn Jars (amber, emerald, gold) are its health; Spin or Body Slam the
## machine to shatter them while dodging slow gloom orbs. Defeating it opens the Warp Portal.

signal hp_changed(hp: int, max_hp: int)

const MAX_HP := 3
const S_POS := 407.0
const ENGINE_SCALE := 0.84
const ENGINE_Y := 1.25
const CENTER_Y := 2.62
const FIRE_BASE := 2.35

var stage: Node = null
var s_pos := S_POS
var hp := MAX_HP
var max_hp := MAX_HP
var defeated := false
var hit_cd := 0.0
var _t := 0.0
var _fire_t := 1.7
var _flash := 0.0
var _bob := 0.0
var engine: Node3D
var _gear_big: Node3D
var _gear_small: Node3D
var _jars: Array = []

const JAR_COLORS := [Color(1.0, 0.70, 0.28), Color(0.30, 0.94, 0.62), Color(1.0, 0.86, 0.36)]


func setup(stage_ref: Node, s_start: float = S_POS) -> void:
	stage = stage_ref
	s_pos = s_start
	_place(0.0)


func _ready() -> void:
	_build()


func _build() -> void:
	engine = Assets.spawn("gloom_engine", Vector3(0, ENGINE_Y, 0), PI, ENGINE_SCALE, self)
	_gear_big = Assets.find_node(engine, "GearBig") as Node3D
	_gear_small = Assets.find_node(engine, "GearSmall") as Node3D
	# violet boss key light + aura so the Gloom Engine pops off the sunset ruins
	var bl := OmniLight3D.new()
	bl.light_color = Color(0.74, 0.46, 1.0)
	bl.light_energy = 1.7
	bl.omni_range = 9.5
	bl.omni_attenuation = 1.5
	bl.shadow_enabled = false
	bl.position = Vector3(0, 2.2, 1.2)
	add_child(bl)
	var aura := MeshInstance3D.new()
	var aq := QuadMesh.new()
	aq.size = Vector2(8.5, 8.5)
	aura.mesh = aq
	var amat := Assets.make_glow_texture(Color(0.62, 0.34, 1.0, 0.6), 0.55, 2.4)
	aura.material_override = amat
	aura.position = Vector3(0, CENTER_Y, 0.25)
	aura.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(aura)
	# dim the model's built-in orbs slightly so the orbiting Dawn Jars read as the targets
	for nm in ["OrbAmber", "OrbEmerald", "OrbGold"]:
		var onode := Assets.find_node(engine, nm) as Node3D
		if onode:
			onode.scale = Vector3.ONE * 0.72
	# orbiting Dawn Jars
	for i in 3:
		var col: Color = JAR_COLORS[i]
		var jar := Node3D.new()
		jar.name = "DawnJar%d" % i
		add_child(jar)
		var orb := MeshInstance3D.new()
		var sm := SphereMesh.new()
		sm.radius = 0.25
		sm.height = 0.5
		sm.radial_segments = 18
		sm.rings = 10
		orb.mesh = sm
		var om := StandardMaterial3D.new()
		om.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
		om.albedo_color = col.lerp(Color.WHITE, 0.25)
		orb.material_override = om
		orb.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		jar.add_child(orb)
		var glass := MeshInstance3D.new()
		var gm := SphereMesh.new()
		gm.radius = 0.37
		gm.height = 0.74
		gm.radial_segments = 18
		gm.rings = 10
		glass.mesh = gm
		var gmat := StandardMaterial3D.new()
		gmat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
		gmat.albedo_color = Color(col.r, col.g, col.b, 0.16)
		gmat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
		gmat.cull_mode = BaseMaterial3D.CULL_DISABLED
		glass.material_override = gmat
		glass.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		jar.add_child(glass)
		var halo := MeshInstance3D.new()
		var hq := QuadMesh.new()
		hq.size = Vector2(1.55, 1.55)
		halo.mesh = hq
		halo.material_override = Assets.make_glow_texture(col, 1.35, 2.1)
		halo.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		halo.position = Vector3(0, 0, 0.12)
		jar.add_child(halo)
		_jars.append({"node": jar, "orb": orb, "halo": halo, "alive": true, "color": col, "i": i})


func _place(bob: float) -> void:
	if not is_inside_tree():
		return
	var lat := sin(_t * 0.62) * 1.02
	global_position = Rail.to_world(s_pos, lat, 0.0 + bob)
	rotation.y = Rail.yaw(s_pos)
	_bob = bob


func get_center_world() -> Vector3:
	return global_position + Vector3(0, CENTER_Y, 0)


func is_active() -> bool:
	return not defeated


func can_hit() -> bool:
	return not defeated and hit_cd <= 0.0


func take_hit(pl: Node = null) -> bool:
	if defeated or hit_cd > 0.0:
		return false
	var before := hp
	hp = maxi(0, hp - 1)
	hit_cd = 0.9
	_flash = 1.0
	_break_jar(max_hp - hp - 1)
	hp_changed.emit(hp, max_hp)
	Audio.play_sfx("glass_break", 0.95, -3.0, 0.04)
	Audio.play_sfx("boss_hit", 1.0, -1.0, 0.03)
	if stage and is_instance_valid(stage):
		stage.camera_shake(0.5)
		stage.camera_kick(4.0)
		var cw := get_center_world()
		stage.vfx.shockwave(cw, Color("ffd27a"), 3.4, 0.45)
		stage.vfx.shockwave(cw, Color("9c7dff"), 2.6, 0.38)
		stage.vfx.spark_burst(cw, Color("ffe27a"), 26, 10.0, 180.0, 0.8, 0.3, -4.0)
		if hp > 0:
			stage.toast("toast_jar")
	if pl != null and is_instance_valid(pl):
		pl.velocity.y = maxf(pl.velocity.y, 6.4)
	if hp <= 0:
		_defeat()
	return before > hp


func force_defeat() -> void:
	if defeated:
		return
	for j in _jars:
		if j["alive"]:
			j["alive"] = false
			j["node"].visible = false
	hp = 0
	hp_changed.emit(0, max_hp)
	_defeat()


func _break_jar(idx: int) -> void:
	if idx < 0 or idx >= _jars.size():
		return
	var j: Dictionary = _jars[idx]
	if not j["alive"]:
		return
	j["alive"] = false
	var n: Node3D = j["node"]
	if stage and is_instance_valid(stage) and is_instance_valid(n):
		stage.vfx.spark_burst(n.global_position, j["color"], 22, 8.0, 180.0, 0.7, 0.24, -5.0)
		stage.vfx.glow_flash(n.global_position, j["color"], 1.0, 4.5, 0.35)
	if is_instance_valid(n):
		n.visible = false


func _defeat() -> void:
	if defeated:
		return
	defeated = true
	hit_cd = 99.0
	Audio.play_sfx("boss_down", 1.0, 0.0)
	if stage and is_instance_valid(stage):
		stage.camera_shake(0.95)
		stage.camera_kick(5.0)
		var cw := get_center_world()
		stage.vfx.explosion(cw, 5.2)
		stage.vfx.glow_flash(cw, Color("ffd27a"), 2.0, 14.0, 0.9)
		stage.vfx.glow_flash(cw, Color("7df7ff"), 2.5, 16.0, 1.1)
		stage.vfx.spark_burst(cw, Color("ffe27a"), 54, 13.0, 180.0, 1.2, 0.34, -2.5)
		stage.vfx.shockwave(cw, Color("ffd27a"), 5.5, 0.8)
		if stage.has_method("on_boss_defeated"):
			stage.on_boss_defeated()
	if engine and is_instance_valid(engine):
		var tw := create_tween()
		tw.set_parallel(true)
		tw.tween_property(engine, "rotation:z", 2.6, 0.85).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_IN)
		tw.tween_property(engine, "scale", Vector3.ONE * 0.05, 0.85).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_IN)
		tw.tween_property(engine, "position:y", ENGINE_Y - 1.0, 0.85).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_IN)
		tw.chain().tween_callback(queue_free)


func _process(delta: float) -> void:
	if stage == null or not is_inside_tree():
		return
	_t += delta
	hit_cd = maxf(0.0, hit_cd - delta)
	_flash = maxf(0.0, _flash - delta * 2.6)
	if defeated:
		return
	var bob := sin(_t * 1.7) * 0.16
	_place(bob)
	if engine and is_instance_valid(engine):
		engine.rotation.z = sin(_t * 1.3) * 0.045 + _flash * 0.16
		engine.rotation.x = sin(_t * 1.1 + 0.8) * 0.025
		var gspeed := 1.0 + float(max_hp - hp) * 0.7 + _flash * 3.0
		if _gear_big and is_instance_valid(_gear_big):
			_gear_big.rotate_z(delta * 0.75 * gspeed)
		if _gear_small and is_instance_valid(_gear_small):
			_gear_small.rotate_z(-delta * 1.15 * gspeed)
	# orbit jars
	var orbit_speed := 0.95 + float(max_hp - hp) * 0.32
	for j in _jars:
		if not j["alive"]:
			continue
		var i: int = j["i"]
		var ang := _t * orbit_speed + float(i) * TAU / 3.0
		var jar: Node3D = j["node"]
		jar.position = Vector3(cos(ang) * 1.82, CENTER_Y + 0.12 + sin(_t * 2.1 + float(i) * 2.1) * 0.34 + float(i - 1) * 0.26, sin(ang) * 1.46 + 0.15)
		jar.rotation.y = -ang * 0.5
		jar.scale = Vector3.ONE * (1.0 + 0.09 * sin(_t * 5.0 + float(i)))
	# fire gloom orbs when the player is in the arena
	var pl: Node = stage.player
	if pl == null or not is_instance_valid(pl):
		return
	var cw := get_center_world()
	if pl.dead or pl.s < 394.0 or pl.s > 411.5 or stage.finished:
		return
	if stage.respawning:
		return
	_fire_t -= delta
	if _fire_t <= 0.0:
		_fire_t = maxf(1.15, FIRE_BASE - float(max_hp - hp) * 0.42)
		var target: Vector3 = pl.global_position + Vector3(0, 0.35, 0)
		var dir := (target - cw).normalized()
		var speed := 5.1 + float(max_hp - hp) * 0.45
		stage.spawn_projectile(cw, dir * speed, self, Color("c17dff"), 1.12)
		Audio.play_sfx("projectile", 0.8, -8.0, 0.08)
		if hp <= 1:
			# final phase: fan of two extra slow shots
			for side in [-1.0, 1.0]:
				var d2 := dir.rotated(Vector3.UP, side * 0.36)
				stage.spawn_projectile(cw, d2 * (speed * 0.85), self, Color("c17dff"), 0.92)
