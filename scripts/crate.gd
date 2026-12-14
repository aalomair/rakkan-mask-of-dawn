class_name Crate
extends StaticBody3D
## Breakable / solid crate logic: stomp, spin, body-slam, TNT fuses, Nitro, switch cleanup, golden crate.

enum Kind { STANDARD, MULTIBOUNCE, MYSTERY, CHECKPOINT, TNT, NITRO, IRON }

const MODEL_NAMES := {
	Kind.STANDARD: "crate_standard",
	Kind.MULTIBOUNCE: "crate_multibounce",
	Kind.MYSTERY: "crate_mystery",
	Kind.CHECKPOINT: "crate_checkpoint",
	Kind.TNT: "crate_tnt",
	Kind.NITRO: "crate_nitro",
	Kind.IRON: "crate_iron",
}
const TNT_RADIUS := 4.3
const NITRO_RADIUS := 3.6

var kind: int = Kind.STANDARD
var stage: Node = null
var s := 0.0
var lateral := 0.0
var base_y := 0.0
var golden := false
var broken := false
var bounce_count := 0
var fuse := -1.0
var fuse_total := 3.0
var _last_tick := -1
var model: Node3D = null
var _label: Label3D = null
var _tag: Label3D = null
var _halo: MeshInstance3D = null
var _orbits: Array[MeshInstance3D] = []
var _t := 0.0
var _shape: CollisionShape3D = null


func setup(stage_ref: Node, kind_ref: int, s_val: float, lat: float, extra: Dictionary = {}) -> void:
	stage = stage_ref
	kind = kind_ref
	s = s_val
	lateral = lat
	base_y = float(extra.get("y", 0.0))
	golden = bool(extra.get("golden", false))
	name = "Crate_%s_%d_%d" % [Kind.keys()[kind], int(s), int(round(lat * 10.0))]
	position = Rail.to_world(s, lateral, base_y)
	rotation.y = Rail.yaw(s)
	collision_layer = 2
	collision_mask = 0
	_shape = CollisionShape3D.new()
	var bs := BoxShape3D.new()
	bs.size = Vector3(1.04, 0.98, 1.04)
	_shape.shape = bs
	_shape.position = Vector3(0, 0.49, 0)
	add_child(_shape)
	model = Assets.spawn(str(MODEL_NAMES[kind]), Vector3.ZERO, 0.0, 1.0, self)
	add_to_group("crate")
	if kind == Kind.MULTIBOUNCE:
		_make_label(Color("ffe27a"), 82, 0.0062, Vector3(0, 1.52, 0))
		_label.text = "3"
		_label.visible = true
	elif kind == Kind.TNT:
		_make_label(Color("ffe27a"), 96, 0.0072, Vector3(0, 1.52, 0))
		_label.visible = false
	if golden:
		_setup_golden_fx()
	if kind == Kind.NITRO:
		_make_glow(Color("9cff4a"), 1.0, 1.9)
		set_process(true)
	elif golden or kind == Kind.TNT:
		set_process(true)


func _make_label(col: Color, px: int, pixel: float, lpos: Vector3) -> void:
	_label = Label3D.new()
	_label.font = UIKit.body_font(900)
	_label.font_size = px
	_label.pixel_size = pixel
	_label.modulate = col
	_label.outline_size = 26
	_label.outline_modulate = Color("1a0b04")
	_label.billboard = BaseMaterial3D.BILLBOARD_ENABLED
	_label.no_depth_test = false
	_label.position = lpos
	_label.shaded = false
	_label.double_sided = true
	add_child(_label)


func _make_glow(col: Color, energy: float, size: float) -> MeshInstance3D:
	var mi := MeshInstance3D.new()
	var q := QuadMesh.new()
	q.size = Vector2(size, size)
	mi.mesh = q
	mi.material_override = Assets.make_glow_texture(col, energy, 2.0)
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	mi.position = Vector3(0, 0.55, 0)
	add_child(mi)
	return mi


func _setup_golden_fx() -> void:
	_halo = _make_glow(Color("ffd257"), 2.2, 2.4)
	_tag = Label3D.new()
	_tag.font = UIKit.body_font(900)
	_tag.font_size = 64
	_tag.pixel_size = 0.0058
	_tag.modulate = Color("ffe27a")
	_tag.outline_size = 22
	_tag.outline_modulate = Color("3d2000")
	_tag.billboard = BaseMaterial3D.BILLBOARD_ENABLED
	_tag.position = Vector3(0, 1.72, 0)
	_tag.text = Loc.t("golden_tag")
	_tag.double_sided = true
	add_child(_tag)
	for i in 4:
		var mi := MeshInstance3D.new()
		var sm := SphereMesh.new()
		sm.radius = 0.07
		sm.height = 0.14
		mi.mesh = sm
		var m := StandardMaterial3D.new()
		m.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
		m.albedo_color = Color("ffe27a")
		mi.material_override = m
		mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		add_child(mi)
		_orbits.append(mi)


func refresh_language() -> void:
	if _tag:
		_tag.text = Loc.t("golden_tag")


func _process(delta: float) -> void:
	_t += delta
	if golden and not broken:
		for i in _orbits.size():
			var a := _t * 2.2 + float(i) * TAU / 4.0
			_orbits[i].position = Vector3(cos(a) * 0.95, 0.65 + sin(a * 2.0) * 0.28, sin(a) * 0.95)
		if _halo:
			_halo.scale = Vector3.ONE * (1.0 + 0.06 * sin(_t * 4.0))
	if kind == Kind.NITRO and not broken:
		var scl := 1.0 + 0.05 * sin(_t * 5.0)
		if _halo:
			_halo.scale = Vector3.ONE * scl
	if kind == Kind.TNT and fuse >= 0.0 and not broken:
		fuse -= delta
		var n := int(ceil(fuse))
		if n != _last_tick and n >= 0:
			_last_tick = n
			_label.text = str(n)
			Audio.play_sfx("tnt_tick", 1.0 + float(3 - n) * 0.12, -2.0)
		if fuse <= 0.0:
			_explode_tnt()


func _disable() -> void:
	collision_layer = 0
	collision_mask = 0
	if _shape:
		_shape.set_deferred("disabled", true)
	if model:
		model.visible = false
	if _label:
		_label.visible = false
	if _tag:
		_tag.visible = false
	if _halo:
		_halo.visible = false
	for o in _orbits:
		o.visible = false


func _break(reward: bool = true) -> void:
	if broken:
		return
	broken = true
	var pos := global_position + Vector3(0, 0.55, 0)
	_disable()
	stage.vfx.splinters(pos, 20 if not golden else 28, Color(0.86, 0.62, 0.38))
	stage.vfx.spark_burst(pos, Color("ffe27a"), 10, 6.0, 180.0, 0.45, 0.2, -6.0)
	Audio.play_sfx("crate_break", 1.0, 0.0, 0.05)
	stage.camera_shake(0.16)
	if reward:
		match kind:
			Kind.STANDARD:
				stage.award_fruits(2, pos, 2)
			Kind.MULTIBOUNCE:
				stage.award_fruits(4, pos, 4)
				stage.vfx.spark_burst(pos, Color("62f0b4"), 12, 7.0, 180.0, 0.5, 0.22, -5.0)
			Kind.MYSTERY:
				if golden:
					player_ref().activate_golden()
				else:
					stage.toast("toast_mystery")
					player_ref().refill_shield(true)
					stage.award_fruits(5, pos, 5)
					Audio.play_sfx("shield_refill", 1.0, -3.0)
			Kind.CHECKPOINT:
				stage.activate_checkpoint(self)
	stage.on_crate_broken(self, pos)


func player_ref() -> Node:
	return stage.player


# ------------------------------------------------------------------ attack entry points
func on_player_stomped(pl: Node) -> float:
	if broken:
		return 0.0
	match kind:
		Kind.IRON:
			Audio.play_sfx("crate_clank", 0.8, -3.0)
			stage.vfx.spark_burst(global_position + Vector3(0, 1.0, 0), Color("fff2c2"), 8, 4.5, 160.0, 0.35, 0.16, -6.0)
			return 9.0
		Kind.MULTIBOUNCE:
			bounce_count += 1
			Audio.play_sfx("spring_bounce", 1.0 + 0.08 * bounce_count, 0.0)
			stage.vfx.shockwave(global_position + Vector3(0, 1.0, 0), Color("ffe27a"), 1.2, 0.25)
			stage.camera_shake(0.12)
			if bounce_count >= 3:
				_break(true)
				return 10.2
			_label.text = str(3 - bounce_count)
			_pulse_model()
			return 9.8
		Kind.STANDARD, Kind.MYSTERY, Kind.CHECKPOINT:
			_break(true)
			return 9.8
		Kind.TNT:
			if fuse < 0.0:
				_ignite(3.0)
			return 9.2
		Kind.NITRO:
			stage.trigger_nitro(self, pl)
			return 8.6
	return 8.8


func on_spin(pl: Node) -> void:
	if broken:
		return
	match kind:
		Kind.IRON:
			_clank()
		Kind.MULTIBOUNCE:
			_clank()
			Audio.play_sfx("spring_bounce", 1.15, -4.0)
			_pulse_model()
		Kind.TNT:
			if fuse < 0.0:
				_ignite(3.0)
			else:
				_clank()
		Kind.NITRO:
			stage.trigger_nitro(self, pl)
		_:
			_break(true)


func on_slam(pl: Node) -> void:
	if broken:
		return
	match kind:
		Kind.IRON:
			_clank()
		Kind.MULTIBOUNCE:
			bounce_count += 1
			Audio.play_sfx("spring_bounce", 1.0 + 0.08 * bounce_count, -2.0)
			if bounce_count >= 3:
				_break(true)
			else:
				_label.text = str(3 - bounce_count)
				_pulse_model()
		Kind.TNT:
			if fuse < 0.0:
				_ignite(3.0)
		Kind.NITRO:
			stage.trigger_nitro(self, pl)
		_:
			_break(true)


func on_invincible_touch(pl: Node) -> void:
	if broken:
		return
	if kind == Kind.NITRO:
		stage.trigger_nitro(self, pl)
	elif kind == Kind.MULTIBOUNCE:
		bounce_count = 3
		_break(true)
	elif kind == Kind.TNT:
		_ignite(0.6)
	elif kind != Kind.IRON:
		_break(true)


func on_blast(pl: Node, _origin: Vector3) -> void:
	## Called when a nearby TNT/Nitro explosion reaches this crate.
	if broken:
		return
	match kind:
		Kind.IRON:
			_clank()
		Kind.NITRO:
			stage.trigger_nitro(self, pl)
		Kind.TNT:
			if fuse < 0.0 or fuse > 0.45:
				_ignite(0.35)
		Kind.MULTIBOUNCE:
			bounce_count = 3
			_break(true)
		_:
			_break(true)


func _clank() -> void:
	Audio.play_sfx("crate_clank", 1.0, -2.0, 0.06)
	stage.vfx.spark_burst(global_position + Vector3(0, 0.65, 0), Color("ffe9c0"), 9, 5.0, 170.0, 0.32, 0.16, -7.0)
	_pulse_model()


func _pulse_model() -> void:
	if model == null:
		return
	var tw := create_tween()
	tw.tween_property(model, "scale", Vector3(1.08, 0.92, 1.08), 0.07)
	tw.tween_property(model, "scale", Vector3.ONE, 0.12).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)


# ------------------------------------------------------------------ TNT / Nitro
func _ignite(seconds: float) -> void:
	if broken:
		return
	fuse = seconds
	fuse_total = seconds
	_last_tick = -1
	_label.visible = true
	Audio.play_sfx("tnt_tick", 1.05, 0.0)


func _explode_tnt() -> void:
	if broken:
		return
	broken = true
	var pos := global_position + Vector3(0, 0.55, 0)
	_disable()
	stage.on_crate_broken(self, pos)
	stage.tnt_exploded(self, pos, TNT_RADIUS)


func on_switch_cleared() -> void:
	## Nitro crates vanish harmlessly once the Nitro Switch is thrown.
	if broken:
		return
	broken = true
	var pos := global_position + Vector3(0, 0.55, 0)
	_disable()
	stage.vfx.portal_boom(pos, 2.4)
	stage.vfx.spark_burst(pos, Color("a6ff5a"), 10, 6.0, 180.0, 0.5, 0.22, -3.0)
	Audio.play_sfx("nitro_hiss", 1.2, -6.0, 0.1)
	stage.on_crate_broken(self, pos, false)


func is_breakable() -> bool:
	return kind != Kind.IRON
