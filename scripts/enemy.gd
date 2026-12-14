class_name Enemy
extends Node3D
## Logical rail-space enemies: Scuttlebot (patrol), Spiketotem (spiky, spin-only), Spark Hound (charger / shooter).

var stage: Node = null
var kind := "scuttle"
var anchor_s := 0.0
var anchor_lat := 0.0
var s := 0.0
var lateral := 0.0
var base_y := 0.0
var alive := true
var amp := 2.0
var dir := 1.0
var model: Node3D = null
var anim: AnimationPlayer = null
var _t := 0.0
var _phase := 0.0
var _yaw := 0.0
var _state := "idle"
var _state_t := 0.0
var _shoot_cd := 1.2
var _charge_cd := 0.6
var _charge_dir := Vector2.ZERO
var _base_scale := 1.0
var _hit_radius := 0.66


func setup(stage_ref: Node, enemy_kind: String, s_val: float, lat: float, extra: Dictionary = {}) -> void:
	stage = stage_ref
	kind = enemy_kind
	anchor_s = s_val
	anchor_lat = lat
	s = s_val
	lateral = lat
	base_y = float(extra.get("y", 0.0))
	amp = float(extra.get("amp", 2.0))
	_t = float(extra.get("phase", 0.0))
	_yaw = Rail.yaw(s) + PI
	match kind:
		"scuttle":
			model = Assets.spawn("scuttlebot", Vector3.ZERO, 0.0, 0.95, self)
			_base_scale = 0.95
			_hit_radius = 0.75
			Assets.play_anim(Assets.anim_player(model), "Walk", true, 1.0, 0.0, true)
		"spike":
			model = Assets.spawn("spiketotem", Vector3.ZERO, 0.0, 0.92, self)
			_base_scale = 0.92
			_hit_radius = 0.75
			Assets.play_anim(Assets.anim_player(model), "Idle", true, 1.0, 0.0, true)
		"hound":
			model = Assets.spawn("hound", Vector3.ZERO, 0.0, 0.82, self)
			_base_scale = 0.82
			_hit_radius = 0.82
			Assets.play_anim(Assets.anim_player(model), "Idle", true, 1.0, 0.0, true)
	anim = Assets.anim_player(model)
	rotation.y = _yaw
	position = Rail.to_world(s, lateral, base_y)
	name = "Enemy_%s_%d" % [kind, int(s)]


func _physics_process(delta: float) -> void:
	if not alive or stage == null:
		return
	_t += delta
	var pl: Player = stage.player
	var ds := pl.s - s
	var dl := pl.lateral - lateral
	var horiz := sqrt(ds * ds + dl * dl)
	var feet_y := pl.global_position.y - Player.FEET_OFFSET
	_face_player(delta, pl, horiz)

	match kind:
		"scuttle":
			_phase += delta * 1.7
			lateral = anchor_lat + sin(_phase) * amp
			dir = signf(cos(_phase))
			position = Rail.to_world(s, lateral, base_y)
		"spike":
			var hop := absf(sin(_t * 3.4)) * 0.18
			position = Rail.to_world(s, lateral, base_y + hop)
		"hound":
			_update_hound(delta, pl, ds, dl, horiz)

	if not alive:
		return
	if stage.player == null or pl.dead:
		return

	# Contact & stomping rules
	if horiz < _hit_radius and feet_y < base_y + 1.45 and feet_y > base_y - 0.55:
		if pl.golden_active():
			_die("golden")
			return
		var pl_vy := pl.velocity.y
		var above := feet_y > base_y + 0.48 and pl_vy < -2.0
		if above:
			if kind == "spike":
				pl.take_hit(global_position + Vector3(0, 0.4, 0), "spikes")
				pl.velocity.y = 6.5
			else:
				_die("stomp")
				pl.velocity.y = 9.8
				pl._air_jumps = 1
				pl._slamming = false
				pl._was_on_floor = false
				pl._anim_key = ""
				Audio.play_sfx("stomp", 1.0, -2.0)
				stage.vfx.dust(global_position + Vector3(0, 0.3, 0), 5, 1.0)
				return
		if horiz < 0.62 and feet_y < base_y + 1.1:
			pl.take_hit(global_position + Vector3(0, 0.4, 0), kind)


func _face_player(delta: float, pl: Player, horiz: float) -> void:
	var target_yaw := _yaw
	if horiz < 34.0 and pl != null:
		var to_p := pl.global_position - global_position
		to_p.y = 0.0
		if to_p.length() > 0.15:
			target_yaw = atan2(-to_p.x, -to_p.z)
	if kind == "spike":
		rotation.y = lerp_angle(rotation.y, target_yaw, 1.0 - exp(-3.5 * delta))
	else:
		rotation.y = lerp_angle(rotation.y, target_yaw, 1.0 - exp(-6.5 * delta))


func _update_hound(delta: float, pl: Player, ds: float, dl: float, horiz: float) -> void:
	_shoot_cd = maxf(0.0, _shoot_cd - delta)
	_charge_cd = maxf(0.0, _charge_cd - delta)
	_state_t -= delta
	match _state:
		"idle":
			position = Rail.to_world(s, lateral, base_y)
			if pl.dead:
				Assets.play_anim(anim, "Idle", true, 1.0, 0.2)
				return
			var dlat_abs := absf(dl)
			if horiz < 3.9 and _charge_cd <= 0.0 and _state_t <= 0.0:
				_state = "windup_charge"
				_state_t = 0.38
				_charge_dir = Vector2(ds, dl).normalized() if horiz > 0.05 else Vector2(0, 1)
				_play_anim("Charge", false, 1.3, 1.0)
				stage.vfx.spark_burst(global_position + Vector3(0, 0.9, 0), Color("ff7a2a"), 8, 4.0, 140.0, 0.35, 0.2, 2.0)
			elif horiz > 3.4 and horiz < 16.0 and _shoot_cd <= 0.0:
				_state = "windup_shoot"
				_state_t = 0.40
				_play_anim("Shoot", false, 1.2, 1.0)
			elif (absf(s - anchor_s) > 0.05 or absf(lateral - anchor_lat) > 0.05):
				var back := (Rail.to_world(anchor_s, anchor_lat, base_y) - global_position)
				back.y = 0.0
				if back.length() > 0.05:
					var step := minf(back.length(), 2.4 * delta)
					var np := global_position + back.normalized() * step
					var rc := Vector2(-np.z, 0.0).x
					s = -np.z
					lateral = (Rail.point(s) - np).dot(Rail.right(s)) * -1.0
					# keep exact rail-space mapping
					lateral = (np - Rail.point(s)).dot(Rail.right(s))
				_play_anim("Run", true, 1.0, 0.25)
			else:
				_play_anim("Idle", true, 1.0, 0.2)
		"windup_charge":
			if _state_t <= 0.0:
				_state = "charge"
				_state_t = 0.52
				_play_anim("Run", true, 1.55, 1.0)
		"charge":
			var speed := 5.0
			s += _charge_dir.x * speed * delta
			lateral += _charge_dir.y * speed * delta
			s = clampf(s, anchor_s - 3.0, anchor_s + 3.0)
			lateral = clampf(lateral, -3.25, 3.25)
			position = Rail.to_world(s, lateral, base_y + absf(sin(_t * 16.0)) * 0.05)
			if _state_t <= 0.0:
				_state = "recover"
				_state_t = 0.55
				_charge_cd = 1.9
				_play_anim("Idle", true, 1.0, 1.0)
		"recover":
			position = Rail.to_world(s, lateral, base_y)
			if _state_t <= 0.0:
				_state = "idle"
				_state_t = 0.0
		"windup_shoot":
			position = Rail.to_world(s, lateral, base_y)
			if _state_t <= 0.0:
				_shoot(pl)
				_state = "idle"
				_state_t = 0.25
				_shoot_cd = maxf(_shoot_cd, 1.9)
				_play_anim("Idle", true, 1.0, 0.8)


func _shoot(pl: Player) -> void:
	var origin := global_position + Vector3(0, 1.0, 0)
	var target := pl.global_position + Vector3(0, 0.15, 0)
	var d := target - origin
	if d.length() < 0.3:
		return
	stage.spawn_projectile(origin, d.normalized() * 7.4, self)
	Audio.play_sfx("projectile", 1.0, -3.0, 0.08)
	stage.vfx.glow_flash(origin, Color("ff7a2a"), 0.8, 2.4, 0.22)
	stage.vfx.spark_burst(origin, Color("ffb347"), 8, 5.0, 50.0, 0.35, 0.18, -2.0)
	# small recoil
	model.position.z += 0.0


func _play_anim(key: String, loop: bool, speed: float, blend: float) -> void:
	if anim:
		Assets.play_anim(anim, key, loop, speed, blend, false)


func on_spin(_pl: Node) -> void:
	if not alive:
		return
	_die("spin")


func on_slam(pl: Node, impact_pos: Vector3, radius: float) -> void:
	if not alive:
		return
	var d := global_position.distance_to(impact_pos)
	if d > radius + 0.4:
		return
	if kind == "spike":
		if d < 1.25 and absf(pl.global_position.y - 0.68 - base_y) < 1.8:
			pl.take_hit(global_position + Vector3(0, 0.4, 0), "spikes")
		# thorn totems shrug off body slams — only the spin breaks them
		model.scale = Vector3.ONE * _base_scale * 1.1
		var tw := create_tween()
		tw.tween_property(model, "scale", Vector3.ONE * _base_scale, 0.18)
		return
	_die("slam")


func on_invincible_touch(_pl: Node) -> void:
	if alive:
		_die("golden")


func _die(cause: String) -> void:
	if not alive:
		return
	alive = false
	var pos := global_position + Vector3(0, 0.55, 0)
	stage.vfx.spark_burst(pos, Color("ffb347"), 20, 9.0, 180.0, 0.6, 0.28, -8.0)
	stage.vfx.spark_burst(pos, Color("7df7ff"), 10, 6.0, 180.0, 0.5, 0.2, -5.0)
	stage.vfx.smoke(pos, 5, Color(0.3, 0.3, 0.36, 0.45), 2.2, 0.8)
	stage.vfx.splinters(pos, 10, Color(0.55, 0.58, 0.64))
	stage.vfx.shockwave(global_position + Vector3(0, 0.1, 0), Color("ffd27a"), 1.7, 0.3)
	Audio.play_sfx("enemy_hit", 1.0, -1.0, 0.06)
	stage.camera_shake(0.16)
	if kind == "hound" and _state == "windup_shoot":
		pass
	if model:
		var tw := create_tween().set_parallel(true)
		tw.tween_property(model, "scale", Vector3.ONE * 0.01, 0.22).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_IN)
		tw.tween_property(model, "position:y", 0.6, 0.22)
		tw.chain().tween_callback(func() -> void:
			if is_instance_valid(model):
				model.visible = false
		)
	stage.on_enemy_defeated(self, pos, cause)
