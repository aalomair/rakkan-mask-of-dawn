extends Node
## RAKKAN & THE MASK OF DAWN — application flow, UI menus, cutscenes, pause/game-over/tally, QA bridge.

const TITLE_MUSIC := "title"
const GAME_VERSION := "2.1.0"
const LOGO_EN := preload("res://assets/ui/logo_en.png")
const LOGO_AR := preload("res://assets/ui/logo_ar.png")

var vfx: Vfx
var post_fx: PostFX
var diorama: Diorama
var hud: Hud
var ui_layer: CanvasLayer
var _ui_root: Control
var _fade: ColorRect
var _fade_layer: CanvasLayer
var stage: Stage = null

var mode := "title"          # title | intro | playing | paused | gameover | clear_cut | tally
var _panel_open := ""
var _panel_from := ""
var _audio_unlocked := false

# cutscene runtime
var _cut_scene := ""
var _cut_idx := -1
var _cut_elapsed := 0.0
var _cut_dur := 0.0
var _cut_total := 0.0
var _cut_root: Control
var _cut_speaker: Label
var _cut_text: Label
var _cut_skip_btn: Button
var _cut_hint_lbl: Label

# tally
var _last_stats := {}

# QA bridge
var _qa_callback = null
var _qa_enabled := false
var _qa_push_t := 0.0

# title references
var _title_play_btn: Button


func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	_setup_inputs()
	vfx = Vfx.new()
	vfx.name = "Vfx"
	add_child(vfx)

	post_fx = PostFX.new()
	post_fx.name = "PostFX"
	add_child(post_fx)
	_set_post_mood("title")

	ui_layer = CanvasLayer.new()
	ui_layer.layer = 10
	ui_layer.process_mode = Node.PROCESS_MODE_ALWAYS
	add_child(ui_layer)

	_fade_layer = CanvasLayer.new()
	_fade_layer.layer = 30
	add_child(_fade_layer)
	_fade = ColorRect.new()
	_fade.color = Color(0.02, 0.04, 0.08, 0.0)
	_fade.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_fade.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_fade_layer.add_child(_fade)

	hud = Hud.new()
	add_child(hud)
	hud.setup(self)

	diorama = Diorama.new()
	diorama.name = "Diorama"
	add_child(diorama)

	_show_title()
	_setup_qa_bridge.call_deferred()


# ============================================================================
# INPUT MAP
# ============================================================================
func _setup_inputs() -> void:
	_add_action("mv_left", [KEY_A, KEY_LEFT], [JOY_BUTTON_DPAD_LEFT], [[JOY_AXIS_LEFT_X, -1.0]])
	_add_action("mv_right", [KEY_D, KEY_RIGHT], [JOY_BUTTON_DPAD_RIGHT], [[JOY_AXIS_LEFT_X, 1.0]])
	_add_action("mv_fwd", [KEY_W, KEY_UP], [JOY_BUTTON_DPAD_UP], [[JOY_AXIS_LEFT_Y, -1.0]])
	_add_action("mv_back", [KEY_S, KEY_DOWN], [JOY_BUTTON_DPAD_DOWN], [[JOY_AXIS_LEFT_Y, 1.0]])
	_add_action("jump", [KEY_SPACE], [JOY_BUTTON_A], [])
	_add_action("spin", [KEY_J, KEY_X], [JOY_BUTTON_X], [])
	_add_action("slam", [KEY_C, KEY_SHIFT], [JOY_BUTTON_B], [])
	_add_action("pause", [KEY_ESCAPE, KEY_P], [JOY_BUTTON_START], [])
	_add_action("peek", [KEY_H], [], [])


func _add_action(action: String, keys: Array, buttons: Array, axes: Array) -> void:
	if InputMap.has_action(action):
		InputMap.erase_action(action)
	InputMap.add_action(action, 0.25)
	for k in keys:
		var ev := InputEventKey.new()
		ev.physical_keycode = k
		InputMap.action_add_event(action, ev)
	for b in buttons:
		var jb := InputEventJoypadButton.new()
		jb.button_index = b
		InputMap.action_add_event(action, jb)
	for a in axes:
		var jm := InputEventJoypadMotion.new()
		jm.axis = a[0]
		jm.axis_value = a[1]
		InputMap.action_add_event(action, jm)


# ============================================================================
# UI ROOT HELPERS
# ============================================================================
func _new_ui_root() -> Control:
	_clear_ui()
	var r := Control.new()
	r.name = "UIRoot"
	r.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	r.layout_direction = Loc.dir()
	r.mouse_filter = Control.MOUSE_FILTER_IGNORE
	ui_layer.add_child(r)
	_ui_root = r
	return r


func _clear_ui() -> void:
	if _ui_root and is_instance_valid(_ui_root):
		_ui_root.queue_free()
	_ui_root = null
	_panel_open = ""


func _dim_backdrop(root: Control, alpha: float = 0.72) -> ColorRect:
	var dim := ColorRect.new()
	dim.color = Color(0.012, 0.03, 0.06, alpha)
	dim.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	dim.mouse_filter = Control.MOUSE_FILTER_STOP
	root.add_child(dim)
	return dim


func _centered_panel(root: Control, min_w: float = 820.0) -> Array:
	var cc := CenterContainer.new()
	cc.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	cc.layout_direction = Loc.dir()
	root.add_child(cc)
	var panel := UIKit.panel(28, 30, 24, Color(1, 0.78, 0.34, 0.5), Color(0.03, 0.075, 0.13, 0.95))
	panel.custom_minimum_size = Vector2(min_w, 0)
	cc.add_child(panel)
	var v := VBoxContainer.new()
	v.add_theme_constant_override("separation", 12)
	v.layout_direction = Loc.dir()
	panel.add_child(v)
	return [v, panel]


func _panel_heading(v: VBoxContainer, text: String, sub: String = "") -> void:
	var l := UIKit.label(text, 48 if not Loc.is_rtl() else 52, UIKit.GOLD, 900, true, HORIZONTAL_ALIGNMENT_CENTER, 6, UIKit.INK)
	v.add_child(l)
	if sub != "":
		var s := UIKit.label(sub, 21, UIKit.MUTED, 600, false, HORIZONTAL_ALIGNMENT_CENTER, 0, UIKit.INK, true)
		v.add_child(s)
	var sep := ColorRect.new()
	sep.color = Color(1, 0.78, 0.34, 0.28)
	sep.custom_minimum_size = Vector2(0, 2)
	v.add_child(sep)


func _row(v: VBoxContainer, label_text: String, control: Control, label_w: float = 250.0, desc: String = "") -> HBoxContainer:
	var row := HBoxContainer.new()
	row.layout_direction = Loc.dir()
	row.add_theme_constant_override("separation", 14)
	var lbl := UIKit.label(label_text, 25 if not Loc.is_rtl() else 24, UIKit.CREAM, 800, false, UIKit.rtl_align(), 0, UIKit.INK)
	lbl.custom_minimum_size = Vector2(label_w, 0)
	if desc != "":
		lbl.size_flags_vertical = Control.SIZE_SHRINK_BEGIN
	row.add_child(lbl)
	control.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	row.add_child(control)
	v.add_child(row)
	if desc != "":
		var d := UIKit.label(desc, 17, UIKit.MUTED, 600, false, UIKit.rtl_align(), 0, UIKit.INK, true)
		d.custom_minimum_size = Vector2(label_w + 40, 0)
		var dm := MarginContainer.new()
		dm.layout_direction = Loc.dir()
		dm.add_theme_constant_override("margin_top", 2)
		dm.add_theme_constant_override("margin_bottom", 4)
		dm.add_child(d)
		v.add_child(dm)
	return row


func _btn_row(v: VBoxContainer, buttons: Array, sep: int = 14) -> HBoxContainer:
	var row := HBoxContainer.new()
	row.layout_direction = Loc.dir()
	row.alignment = BoxContainer.ALIGNMENT_CENTER
	row.add_theme_constant_override("separation", sep)
	for b in buttons:
		b.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		row.add_child(b)
	v.add_child(row)
	return row


# ============================================================================
# TITLE SCREEN
# ============================================================================
func _show_title() -> void:
	get_tree().paused = false
	Audio.set_paused(false)
	_clear_stage()
	mode = "title"
	_panel_open = ""
	_panel_from = ""
	if hud:
		hud.set_play_active(false)
	if vfx:
		vfx.clear_all()
	if diorama:
		diorama.set_tally_gem(false)
		diorama.configure("title")
		diorama.refresh_layout()
	if _audio_unlocked:
		Audio.play_music(TITLE_MUSIC, 0.8)
	_set_post_mood("title")
	_show_title_ui()


func _set_post_mood(kind: String) -> void:
	if post_fx == null:
		return
	match kind:
		"title":
			post_fx.set_style(Color(1.0, 0.87, 0.7), 0.035, 0.5, 0.022, Color(1.0, 0.74, 0.34), 0.0, 0.55)
		"cutscene":
			post_fx.set_style(Color(1.0, 0.86, 0.68), 0.04, 0.6, 0.028, Color(1.0, 0.74, 0.34), 0.12, 0.5)
		"tally":
			post_fx.set_style(Color(1.0, 0.9, 0.75), 0.035, 0.5, 0.02, Color(1.0, 0.8, 0.4), 0.15, 0.6)
		"gameover":
			post_fx.set_style(Color(0.72, 0.66, 0.9), 0.05, 0.62, 0.03, Color(0.6, 0.35, 0.95), 0.45, 0.55)
		"paused":
			post_fx.set_style(Color(0.82, 0.84, 1.0), 0.03, 0.5, 0.02, Color(0.4, 0.7, 1.0), 0.0, 0.5)
		_:
			post_fx.set_style(Color(1.0, 0.86, 0.68), 0.04, 0.38, 0.018, Color(1.0, 0.72, 0.32), 0.0, 0.55)


func _show_title_ui() -> void:
	var root := _new_ui_root()
	var rtl := Loc.is_rtl()
	var panel := UIKit.panel(22, 26, 18, Color(1, 0.78, 0.34, 0.42), Color(0.022, 0.06, 0.105, 0.86))
	# Keep the panel Control LTR so its own anchors never get mirrored a second time by the RTL root.
	# (The VBox inside carries Loc.dir(), so the menu content itself is RTL.)
	panel.layout_direction = Control.LAYOUT_DIRECTION_LTR
	panel.anchor_left = 0.045 if not rtl else 0.54
	panel.anchor_right = 0.46 if not rtl else 0.955
	panel.anchor_top = 0.035
	panel.anchor_bottom = 0.965
	panel.mouse_filter = Control.MOUSE_FILTER_STOP
	root.add_child(panel)
	var v := VBoxContainer.new()
	v.layout_direction = Loc.dir()
	v.add_theme_constant_override("separation", 6)
	panel.add_child(v)

	# Painted logo lockup (EN / AR variants include emblem, wordmark, subtitle and chapter line)
	var logo_tex := TextureRect.new()
	logo_tex.name = "LogoLockup"
	logo_tex.texture = LOGO_AR if rtl else LOGO_EN
	logo_tex.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	logo_tex.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	logo_tex.custom_minimum_size = Vector2(0, 170 if not rtl else 176)
	logo_tex.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	logo_tex.mouse_filter = Control.MOUSE_FILTER_IGNORE
	logo_tex.material = ShaderMaterial.new()
	logo_tex.material.shader = preload("res://shaders/logo_sheen.gdshader")
	v.add_child(logo_tex)
	var log_tw := logo_tex.create_tween().set_loops()
	log_tw.tween_property(logo_tex, "modulate", Color(1.07, 1.05, 1.0, 1.0), 2.4).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN_OUT)
	log_tw.tween_property(logo_tex, "modulate", Color(1.0, 1.0, 1.0, 1.0), 2.4).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN_OUT)
	var gold_line := ColorRect.new()
	gold_line.color = Color(1.0, 0.78, 0.34, 0.32)
	gold_line.custom_minimum_size = Vector2(0, 2)
	gold_line.mouse_filter = Control.MOUSE_FILTER_IGNORE
	v.add_child(gold_line)
	v.add_child(UIKit.spacer(0, 2))

	var tag := UIKit.label(Loc.t("game_tag"), 16 if not rtl else 15, UIKit.CREAM, 700, false, UIKit.rtl_align(), 0, UIKit.INK, true)
	tag.modulate = Color(1, 1, 1, 0.92)
	v.add_child(tag)
	v.add_child(UIKit.spacer(0, 2))

	# Menu buttons
	_title_play_btn = UIKit.button(Loc.t("play"), true, 27, 0)
	_title_play_btn.name = "PlayButton"
	_title_play_btn.pressed.connect(_on_play_pressed)
	v.add_child(_title_play_btn)

	var b_settings := UIKit.button(Loc.t("settings"), false, 23, 0)
	b_settings.name = "SettingsButton"
	b_settings.pressed.connect(func() -> void:
		Audio.play_sfx("ui_select", 1.0, -2.0)
		_open_panel("settings", "title"))
	v.add_child(b_settings)

	var b_controls := UIKit.button(Loc.t("controls"), false, 23, 0)
	b_controls.name = "ControlsButton"
	b_controls.pressed.connect(func() -> void:
		Audio.play_sfx("ui_select", 1.0, -2.0)
		_open_panel("controls", "title"))
	v.add_child(b_controls)

	var b_lang := UIKit.button(Loc.t("lang_btn"), false, 23, 0)
	b_lang.name = "LanguageButton"
	b_lang.pressed.connect(func() -> void:
		Audio.play_sfx("ui_select", 1.0, -2.0)
		_toggle_language())
	v.add_child(b_lang)

	var b_credits := UIKit.button(Loc.t("credits"), false, 23, 0)
	b_credits.name = "CreditsButton"
	b_credits.pressed.connect(func() -> void:
		Audio.play_sfx("ui_select", 1.0, -2.0)
		_open_panel("credits", "title"))
	v.add_child(b_credits)
	# Explicit focus chain so arrow keys and D-pad always cycle through the menu in any language.
	var chain: Array = [_title_play_btn, b_settings, b_controls, b_lang, b_credits]
	for i in chain.size():
		var cur: Button = chain[i]
		var nxt: Button = chain[(i + 1) % chain.size()]
		var prv: Button = chain[(i - 1 + chain.size()) % chain.size()]
		cur.focus_neighbor_bottom = cur.get_path_to(nxt)
		cur.focus_neighbor_top = cur.get_path_to(prv)
		cur.focus_next = cur.get_path_to(nxt)
		cur.focus_previous = cur.get_path_to(prv)

	var exp := UIKit.spacer(0, 0)
	exp.size_flags_vertical = Control.SIZE_EXPAND_FILL
	v.add_child(exp)

	# Footer
	var foot := VBoxContainer.new()
	foot.add_theme_constant_override("separation", 2)
	var best_txt := Loc.t("best_time_line", [SaveData.fmt_time(SaveData.best_time)]) if SaveData.best_time > 0.0 else Loc.t("version")
	var best_lbl := UIKit.label(best_txt, 17, UIKit.TEAL, 800, false, UIKit.rtl_align(), 0, UIKit.INK)
	foot.add_child(best_lbl)
	var trial_lbl := UIKit.label(Loc.t("mode_trial") + "  •  " + Loc.t("trial_on"), 15, UIKit.GOLD, 800, false, UIKit.rtl_align())
	trial_lbl.visible = SaveData.time_trial
	foot.add_child(trial_lbl)
	foot.add_child(UIKit.label(Loc.t("title_hint"), 14, UIKit.MUTED, 600, false, UIKit.rtl_align()))
	v.add_child(foot)

	_title_play_btn.call_deferred("grab_focus")


func _on_play_pressed() -> void:
	if mode != "title" or _panel_open != "":
		return
	Audio.play_sfx("ui_select", 1.0, -1.0)
	_start_cutscene("intro")


# ============================================================================
# SETTINGS / CONTROLS / CREDITS PANELS
# ============================================================================
func _open_panel(panel_name: String, from: String) -> void:
	_panel_from = from
	_panel_open = panel_name
	_clear_ui_keep_panel()
	_panel_open = panel_name
	var root := _new_ui_root()
	_panel_open = panel_name
	_dim_backdrop(root, 0.66)
	if panel_name == "settings":
		_build_settings_panel(root)
	elif panel_name == "controls":
		_build_controls_panel(root)
	else:
		_build_credits_panel(root)


func _clear_ui_keep_panel() -> void:
	if _ui_root and is_instance_valid(_ui_root):
		_ui_root.queue_free()
	_ui_root = null


func _close_panel() -> void:
	if _panel_open == "":
		return
	var from := _panel_from
	_panel_open = ""
	if from == "pause" and mode == "paused":
		_build_pause_ui()
	elif mode == "title":
		_show_title_ui()
	else:
		_clear_ui()


func _build_settings_panel(root: Control) -> void:
	var parts := _centered_panel(root, 860.0)
	var v: VBoxContainer = parts[0]
	var pan: PanelContainer = parts[1]
	pan.add_theme_stylebox_override("panel", UIKit.flat(Color(0.03, 0.075, 0.13, 0.95), 28, Color(1, 0.78, 0.34, 0.5), 2, 30, 16, 14))
	v.add_theme_constant_override("separation", 6)
	_panel_heading(v, Loc.t("settings_title"), "")

	# Music volume
	var m_wrap := HBoxContainer.new()
	m_wrap.layout_direction = Loc.dir()
	m_wrap.add_theme_constant_override("separation", 12)
	var m_bar := VolumeBar.new(SaveData.music)
	m_bar.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	var m_pct := UIKit.label("%d%%" % int(round(SaveData.music * 100.0)), 22, UIKit.GOLD, 900, false, HORIZONTAL_ALIGNMENT_RIGHT)
	m_pct.text_direction = Control.TEXT_DIRECTION_LTR
	m_pct.custom_minimum_size = Vector2(64, 0)
	m_bar.value_changed.connect(func(val: float) -> void:
		SaveData.music = val
		Audio.apply_volumes()
		SaveData.save_settings()
		m_pct.text = "%d%%" % int(round(val * 100.0)))
	m_wrap.add_child(m_bar)
	m_wrap.add_child(m_pct)
	_row(v, Loc.t("music_vol"), m_wrap, 250.0)

	# SFX volume
	var s_wrap := HBoxContainer.new()
	s_wrap.layout_direction = Loc.dir()
	s_wrap.add_theme_constant_override("separation", 12)
	var s_bar := VolumeBar.new(SaveData.sfx)
	s_bar.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	var s_pct := UIKit.label("%d%%" % int(round(SaveData.sfx * 100.0)), 22, UIKit.GOLD, 900, false, HORIZONTAL_ALIGNMENT_RIGHT)
	s_pct.text_direction = Control.TEXT_DIRECTION_LTR
	s_pct.custom_minimum_size = Vector2(64, 0)
	s_bar.value_changed.connect(func(val: float) -> void:
		SaveData.sfx = val
		Audio.apply_volumes()
		SaveData.save_settings()
		s_pct.text = "%d%%" % int(round(val * 100.0))
		Audio.play_sfx("ui_move", 1.0, -4.0))
	s_wrap.add_child(s_bar)
	s_wrap.add_child(s_pct)
	_row(v, Loc.t("sfx_vol"), s_wrap, 250.0)

	# Time Trial toggle
	var tt_btn := UIKit.toggle_button(Loc.t("on"), Loc.t("off"), SaveData.time_trial, 23, 230)
	tt_btn.toggled.connect(func() -> void: pass)
	tt_btn.pressed.connect(func() -> void:
		var now_on := UIKit.flip_toggle(tt_btn)
		SaveData.time_trial = now_on
		SaveData.save_settings()
		Audio.play_sfx("ui_select", 1.0, -3.0))
	var tt_wrap := HBoxContainer.new()
	tt_wrap.layout_direction = Loc.dir()
	tt_btn.size_flags_horizontal = Control.SIZE_SHRINK_BEGIN
	tt_wrap.add_child(tt_btn)
	_row(v, Loc.t("time_trial"), tt_wrap, 250.0, Loc.t("time_trial_desc"))

	# Screen shake + shadows side by side as two compact rows
	var sh_btn := UIKit.toggle_button(Loc.t("on"), Loc.t("off"), SaveData.screen_shake, 23, 230)
	sh_btn.pressed.connect(func() -> void:
		var now_on := UIKit.flip_toggle(sh_btn)
		SaveData.screen_shake = now_on
		SaveData.save_settings()
		Audio.play_sfx("ui_select", 1.0, -3.0))
	var sh_wrap := HBoxContainer.new()
	sh_btn.size_flags_horizontal = Control.SIZE_SHRINK_BEGIN
	sh_wrap.add_child(sh_btn)
	_row(v, Loc.t("screen_shake"), sh_wrap, 250.0)

	var shadow_btn := UIKit.toggle_button(Loc.t("on"), Loc.t("off"), SaveData.shadows, 23, 230)
	shadow_btn.pressed.connect(func() -> void:
		var now_on := UIKit.flip_toggle(shadow_btn)
		SaveData.shadows = now_on
		SaveData.save_settings()
		if stage:
			stage.apply_shadows(now_on)
		if diorama and diorama.sun_light:
			diorama.sun_light.shadow_enabled = now_on
		Audio.play_sfx("ui_select", 1.0, -3.0))
	var shadow_wrap := HBoxContainer.new()
	shadow_btn.size_flags_horizontal = Control.SIZE_SHRINK_BEGIN
	shadow_wrap.add_child(shadow_btn)
	_row(v, Loc.t("shadows"), shadow_wrap, 250.0, Loc.t("shadows_desc"))

	# Fullscreen (browser fullscreen API on web, native fullscreen on desktop)
	var fs_btn := UIKit.button(Loc.t("fullscreen_btn"), false, 21, 230)
	fs_btn.size_flags_horizontal = Control.SIZE_SHRINK_BEGIN
	fs_btn.pressed.connect(_toggle_fullscreen)
	var fs_wrap := HBoxContainer.new()
	fs_wrap.add_child(fs_btn)
	_row(v, Loc.t("fullscreen"), fs_wrap, 250.0)

	# Language
	var lang_btn := UIKit.button(Loc.t("lang_btn"), false, 21, 230)
	lang_btn.size_flags_horizontal = Control.SIZE_SHRINK_BEGIN
	lang_btn.pressed.connect(func() -> void:
		Audio.play_sfx("ui_select", 1.0, -2.0)
		_toggle_language())
	var lang_wrap := HBoxContainer.new()
	lang_wrap.add_child(lang_btn)
	_row(v, Loc.t("settings_lang"), lang_wrap, 250.0)

	var back := UIKit.button(Loc.t("back"), true, 27, 220)
	back.pressed.connect(func() -> void:
		Audio.play_sfx("ui_back", 1.0, -2.0)
		_close_panel())
	_btn_row(v, [back])
	back.call_deferred("grab_focus")


func _toggle_fullscreen() -> void:
	Audio.play_sfx("ui_select", 1.0, -3.0)
	if OS.has_feature("web"):
		JavaScriptBridge.eval("(function(){ if (document.fullscreenElement) { document.exitFullscreen(); } else { var el = document.documentElement; if (el.requestFullscreen) { el.requestFullscreen(); } else if (el.webkitRequestFullscreen) { el.webkitRequestFullscreen(); } } })();", true)
	else:
		var cur := DisplayServer.window_get_mode()
		if cur == DisplayServer.WINDOW_MODE_FULLSCREEN:
			DisplayServer.window_set_mode(DisplayServer.WINDOW_MODE_WINDOWED)
		else:
			DisplayServer.window_set_mode(DisplayServer.WINDOW_MODE_FULLSCREEN)


func _build_controls_panel(root: Control) -> void:
	var parts := _centered_panel(root, 880.0)
	var v: VBoxContainer = parts[0]
	_panel_heading(v, Loc.t("controls_title"), Loc.t("controls_intro"))
	var rows := [
		["ctrl_move", "ctrl_move_keys"], ["ctrl_jump", "ctrl_jump_keys"], ["ctrl_spin", "ctrl_spin_keys"],
		["ctrl_slam", "ctrl_slam_keys"], ["ctrl_pause", "ctrl_pause_keys"], ["ctrl_hud", "ctrl_hud_keys"],
	]
	for r in rows:
		var row := HBoxContainer.new()
		row.layout_direction = Loc.dir()
		row.add_theme_constant_override("separation", 16)
		row.add_child(UIKit.icon_row("check", 26))
		var a := UIKit.label(Loc.t(r[0]), 23, UIKit.GOLD, 800, false, UIKit.rtl_align())
		a.custom_minimum_size = Vector2(235, 36)
		row.add_child(a)
		var b := UIKit.label(Loc.t(r[1]), 22, UIKit.CREAM, 600, false, UIKit.rtl_align())
		b.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		row.add_child(b)
		v.add_child(row)
	var pad := UIKit.label(Loc.t("controls_pad"), 18, Color("b9f7ef"), 700, false, HORIZONTAL_ALIGNMENT_CENTER, 0, UIKit.INK, true)
	v.add_child(UIKit.spacer(0, 4))
	v.add_child(pad)
	var back := UIKit.button(Loc.t("back"), true, 27, 220)
	back.pressed.connect(func() -> void:
		Audio.play_sfx("ui_back", 1.0, -2.0)
		_close_panel())
	_btn_row(v, [back])
	back.call_deferred("grab_focus")


func _build_credits_panel(root: Control) -> void:
	var parts := _centered_panel(root, 900.0)
	var v: VBoxContainer = parts[0]
	_panel_heading(v, Loc.t("credits_title"), "")
	var scroll := ScrollContainer.new()
	scroll.custom_minimum_size = Vector2(0, 400)
	scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	scroll.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	var body := UIKit.label(Loc.t("credits_body"), 21, UIKit.CREAM, 600, false, UIKit.rtl_align(), 0, UIKit.INK, true)
	body.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	body.add_theme_constant_override("line_spacing", 5)
	scroll.add_child(body)
	v.add_child(scroll)
	var back := UIKit.button(Loc.t("back"), true, 27, 220)
	back.pressed.connect(func() -> void:
		Audio.play_sfx("ui_back", 1.0, -2.0)
		_close_panel())
	_btn_row(v, [back])
	back.call_deferred("grab_focus")


func _toggle_language() -> void:
	var next_lang := "ar" if Loc.lang == "en" else "en"
	SaveData.set_language(next_lang)
	SaveData.save_settings()
	_on_language_changed()


func _on_language_changed() -> void:
	if _panel_open != "":
		var keep := _panel_open
		var from := _panel_from
		_open_panel(keep, from)
		return
	match mode:
		"title":
			if diorama:
				diorama.refresh_layout()
			_show_title_ui()
		"playing":
			if stage:
				stage.refresh_language()
			if hud:
				hud.build()
				hud.refresh()
				hud.reveal(3.2)
		"paused":
			_build_pause_ui()
		"gameover":
			_build_gameover_ui()
		"tally":
			_show_tally_ui()
		"intro", "clear_cut":
			_rebuild_cutscene_ui_for_lang()


# ============================================================================
# CUTSCENES
# ============================================================================
func _start_cutscene(scene_name: String) -> void:
	_cut_scene = scene_name
	_cut_idx = -1
	_cut_elapsed = 0.0
	_cut_dur = 0.0
	mode = "intro" if scene_name == "intro" else "clear_cut"
	_set_post_mood("cutscene")
	if hud:
		hud.set_play_active(false)
	Audio.play_music("", 0.45)
	if diorama:
		diorama.configure("cutscene")
		diorama.set_tally_gem(false)
	_build_cutscene_ui()
	_play_cut_line(0)


func _build_cutscene_ui() -> void:
	var root := _new_ui_root()
	_cut_root = root
	root.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var rtl := Loc.is_rtl()
	# Letterbox bars
	for top_bar in [true, false]:
		var bar := ColorRect.new()
		bar.color = Color(0.01, 0.025, 0.05, 1.0)
		bar.anchor_left = 0.0
		bar.anchor_right = 1.0
		if top_bar:
			bar.anchor_top = 0.0
			bar.anchor_bottom = 0.0
			bar.offset_bottom = 64
		else:
			bar.anchor_top = 1.0
			bar.anchor_bottom = 1.0
			bar.offset_top = -116
		bar.mouse_filter = Control.MOUSE_FILTER_IGNORE
		root.add_child(bar)
	# Subtitle panel inside the lower letterbox
	var sub_panel := PanelContainer.new()
	sub_panel.add_theme_stylebox_override("panel", UIKit.flat(Color(0.02, 0.05, 0.09, 0.82), 18, Color(1, 0.78, 0.34, 0.35), 2, 26, 10, 8))
	sub_panel.anchor_left = 0.5
	sub_panel.anchor_right = 0.5
	sub_panel.anchor_top = 1.0
	sub_panel.anchor_bottom = 1.0
	sub_panel.offset_left = -540
	sub_panel.offset_right = 540
	sub_panel.offset_top = -112
	sub_panel.offset_bottom = -14
	sub_panel.grow_vertical = Control.GROW_DIRECTION_BEGIN
	sub_panel.grow_horizontal = Control.GROW_DIRECTION_BOTH
	sub_panel.mouse_filter = Control.MOUSE_FILTER_IGNORE
	sub_panel.layout_direction = Loc.dir()
	root.add_child(sub_panel)
	var sv := VBoxContainer.new()
	sv.layout_direction = Loc.dir()
	sv.add_theme_constant_override("separation", 0)
	sub_panel.add_child(sv)
	_cut_speaker = UIKit.label("", 20, UIKit.GOLD, 900, false, HORIZONTAL_ALIGNMENT_CENTER, 0, UIKit.INK)
	sv.add_child(_cut_speaker)
	_cut_text = UIKit.label("", 25 if not rtl else 26, UIKit.CREAM, 700, false, HORIZONTAL_ALIGNMENT_CENTER, 0, UIKit.INK, true)
	_cut_text.layout_direction = Loc.dir()
	_cut_text.custom_minimum_size = Vector2(1000, 50)
	sv.add_child(_cut_text)

	# Skip button top corner (mirrors in RTL)
	_cut_skip_btn = UIKit.button(Loc.t("skip") + "  ›" if not rtl else "‹  " + Loc.t("skip"), false, 22, 150)
	_cut_skip_btn.focus_mode = Control.FOCUS_NONE
	if rtl:
		_cut_skip_btn.anchor_left = 0.0
		_cut_skip_btn.anchor_right = 0.0
		_cut_skip_btn.offset_left = 28
		_cut_skip_btn.offset_right = 198
	else:
		_cut_skip_btn.anchor_left = 1.0
		_cut_skip_btn.anchor_right = 1.0
		_cut_skip_btn.offset_left = -198
		_cut_skip_btn.offset_right = -28
	_cut_skip_btn.anchor_top = 0.0
	_cut_skip_btn.anchor_bottom = 0.0
	_cut_skip_btn.offset_top = 10
	_cut_skip_btn.offset_bottom = 56
	_cut_skip_btn.pressed.connect(func() -> void:
		Audio.play_sfx("ui_back", 1.0, -3.0)
		_end_cutscene(true))
	root.add_child(_cut_skip_btn)
	_cut_hint_lbl = UIKit.label(Loc.t("cutscene_skip_hint"), 15, UIKit.MUTED, 600, false, HORIZONTAL_ALIGNMENT_CENTER)
	_cut_hint_lbl.anchor_left = 0.5
	_cut_hint_lbl.anchor_right = 0.5
	_cut_hint_lbl.offset_left = -220
	_cut_hint_lbl.offset_right = 220
	_cut_hint_lbl.anchor_top = 0.0
	_cut_hint_lbl.anchor_bottom = 0.0
	_cut_hint_lbl.offset_top = 18
	_cut_hint_lbl.offset_bottom = 48
	_cut_hint_lbl.modulate.a = 0.75
	root.add_child(_cut_hint_lbl)


func _rebuild_cutscene_ui_for_lang() -> void:
	if _cut_scene == "":
		return
	_build_cutscene_ui()
	if _cut_idx >= 0:
		var line := Loc.dialogue_line(_cut_scene, _cut_idx)
		if not line.is_empty():
			_cut_speaker.text = Loc.speaker_name(line.speaker)
			_cut_speaker.add_theme_color_override("font_color", _speaker_color(line.speaker))
			_cut_text.text = line.text


func _speaker_color(speaker_key: String) -> Color:
	match speaker_key:
		"qatran": return Color("b8ff86")
		"rakkan": return Color("ffb066")
		"wahij": return Color("6ff7e6")
		_: return UIKit.GOLD


func _play_cut_line(idx: int) -> void:
	var line := Loc.dialogue_line(_cut_scene, idx)
	if line.is_empty():
		_end_cutscene(false)
		return
	_cut_idx = idx
	_cut_elapsed = 0.0
	_cut_speaker.text = Loc.speaker_name(line["speaker"])
	_cut_speaker.add_theme_color_override("font_color", _speaker_color(line["speaker"]))
	_cut_text.text = line["text"]
	if diorama:
		diorama.set_cutscene_shot(_cut_scene, idx)
	var aud_len := Audio.play_voice(_cut_scene, idx, Loc.lang)
	_cut_dur = maxf(3.3, aud_len + 0.65)
	_cut_total += _cut_dur


func _end_cutscene(_skipped: bool) -> void:
	if _cut_scene == "":
		return
	Audio.stop_voice()
	var finished_scene := _cut_scene
	_cut_scene = ""
	_cut_idx = -1
	_cut_elapsed = 0.0
	_cut_root = null
	if finished_scene == "intro":
		_start_stage()
	else:
		_show_tally()


# ============================================================================
# STAGE START / RESTART / QUIT
# ============================================================================
func _clear_stage() -> void:
	if stage and is_instance_valid(stage):
		stage.queue_free()
	stage = null


func _start_stage() -> void:
	get_tree().paused = false
	Audio.set_paused(false)
	_clear_ui()
	Audio.stop_voice()
	_clear_stage()
	if diorama:
		diorama.hide_scene()
	mode = "playing"
	stage = Stage.new()
	stage.name = "Stage1"
	stage.game = self
	stage.process_mode = Node.PROCESS_MODE_PAUSABLE
	stage.stats_changed.connect(_on_stage_stats)
	stage.act_banner_requested.connect(_on_act_banner)
	stage.toast_requested.connect(_on_stage_toast)
	stage.hint_requested.connect(_on_stage_hint)
	add_child(stage)
	if vfx:
		vfx.clear_all()
	if hud:
		hud.build()
		hud.set_play_active(true)
		hud.refresh()
		hud.reveal(4.2)
	_on_act_banner(1)
	if SaveData.time_trial:
		Audio.play_sfx("ui_select", 0.8, -8.0)


func _restart_stage() -> void:
	get_tree().paused = false
	Audio.set_paused(false)
	_clear_stage()
	_start_stage()


func _quit_to_title() -> void:
	get_tree().paused = false
	Audio.set_paused(false)
	Audio.stop_voice()
	_show_title()


func _on_stage_stats() -> void:
	if hud and stage:
		hud.refresh()
		if mode == "playing":
			hud.reveal(2.8)


func _on_act_banner(act: int) -> void:
	if hud and mode == "playing":
		hud.show_act_banner(act)


func _on_stage_toast(key: String) -> void:
	if hud and mode == "playing":
		hud.show_toast(key)


func _on_stage_hint(key: String, seconds: float) -> void:
	if hud == null or mode != "playing":
		return
	if key == "toast_checkpoint" or key.begins_with("toast_"):
		hud.show_toast(key, 2.2)
	else:
		hud.show_hint(key, seconds)


# ============================================================================
# PAUSE
# ============================================================================
func _pause_game() -> void:
	if mode != "playing" or stage == null or stage.finished:
		return
	mode = "paused"
	get_tree().paused = true
	Audio.set_paused(true)
	Audio.play_sfx("ui_select", 0.9, -6.0)
	_set_post_mood("paused")
	if hud:
		hud.set_play_active(false)
	_build_pause_ui()


func _build_pause_ui() -> void:
	var root := _new_ui_root()
	_dim_backdrop(root, 0.62)
	var parts := _centered_panel(root, 520.0)
	var v: VBoxContainer = parts[0]
	_panel_heading(v, Loc.t("paused"), "")
	var resume_btn := UIKit.button(Loc.t("resume"), true, 30, 0)
	resume_btn.pressed.connect(func() -> void:
		Audio.play_sfx("ui_select", 1.0, -2.0)
		_resume_game())
	v.add_child(resume_btn)
	var restart_btn := UIKit.button(Loc.t("restart_stage"), false, 26, 0)
	restart_btn.pressed.connect(func() -> void:
		Audio.play_sfx("ui_select", 1.0, -2.0)
		_restart_stage())
	v.add_child(restart_btn)
	var settings_btn := UIKit.button(Loc.t("settings"), false, 26, 0)
	settings_btn.pressed.connect(func() -> void:
		Audio.play_sfx("ui_select", 1.0, -2.0)
		_open_panel("settings", "pause"))
	v.add_child(settings_btn)
	var controls_btn := UIKit.button(Loc.t("controls"), false, 26, 0)
	controls_btn.pressed.connect(func() -> void:
		Audio.play_sfx("ui_select", 1.0, -2.0)
		_open_panel("controls", "pause"))
	v.add_child(controls_btn)
	var quit_btn := UIKit.button(Loc.t("quit_title"), false, 26, 0)
	quit_btn.pressed.connect(func() -> void:
		Audio.play_sfx("ui_back", 1.0, -2.0)
		_quit_to_title())
	v.add_child(quit_btn)
	var hint := UIKit.label(Loc.t("paused_hint"), 17, UIKit.MUTED, 600, false, HORIZONTAL_ALIGNMENT_CENTER, 0, UIKit.INK, true)
	v.add_child(UIKit.spacer(0, 2))
	v.add_child(hint)
	resume_btn.call_deferred("grab_focus")


func _resume_game() -> void:
	if mode != "paused":
		return
	get_tree().paused = false
	Audio.set_paused(false)
	mode = "playing"
	_set_post_mood("play")
	_clear_ui()
	if hud:
		hud.set_play_active(true)
		hud.refresh()
		hud.reveal(2.8)


# ============================================================================
# GAME OVER
# ============================================================================
func on_game_over_requested() -> void:
	if mode != "playing":
		return
	mode = "gameover"
	if stage:
		stage.finished = true
	if hud:
		hud.set_play_active(false)
	Audio.stop_music(0.6)
	Audio.play_sfx("game_over", 1.0, -1.0)
	_build_gameover_ui()


func _build_gameover_ui() -> void:
	_set_post_mood("gameover")
	var root := _new_ui_root()
	_dim_backdrop(root, 0.76)
	var parts := _centered_panel(root, 660.0)
	var v: VBoxContainer = parts[0]
	var head := UIKit.label(Loc.t("game_over_title"), 46 if not Loc.is_rtl() else 50, UIKit.RED, 900, true, HORIZONTAL_ALIGNMENT_CENTER, 8, UIKit.INK, true)
	v.add_child(head)
	var sub := UIKit.label(Loc.t("game_over_sub"), 23, UIKit.CREAM, 700, false, HORIZONTAL_ALIGNMENT_CENTER, 0, UIKit.INK, true)
	v.add_child(sub)
	var sep := ColorRect.new()
	sep.color = Color(1, 0.5, 0.4, 0.35)
	sep.custom_minimum_size = Vector2(0, 2)
	v.add_child(sep)
	if stage:
		var st := stage
		var info := UIKit.label("%s: %d   •   %s: %d/%d" % [Loc.t("tally_fruits"), st.fruits_total, Loc.t("hud_crates"), st.box_broken, st.box_total], 21, UIKit.MUTED, 700, false, HORIZONTAL_ALIGNMENT_CENTER)
		info.layout_direction = Loc.dir()
		v.add_child(info)
	var retry := UIKit.button(Loc.t("try_again"), true, 30, 0)
	retry.pressed.connect(func() -> void:
		Audio.play_sfx("ui_select", 1.0, -2.0)
		_start_stage())
	v.add_child(retry)
	var title_btn := UIKit.button(Loc.t("title_screen"), false, 26, 0)
	title_btn.pressed.connect(func() -> void:
		Audio.play_sfx("ui_back", 1.0, -2.0)
		_quit_to_title())
	v.add_child(title_btn)
	retry.call_deferred("grab_focus")


# ============================================================================
# STAGE CLEAR / TALLY
# ============================================================================
func on_stage_clear_requested(stats: Dictionary) -> void:
	if mode != "playing" and mode != "clear_cut":
		return
	_last_stats = stats.duplicate(true)
	_clear_stage()
	if vfx:
		vfx.clear_all()
	if hud:
		hud.set_play_active(false)
	if diorama:
		diorama.set_tally_gem(bool(stats.get("box_gem", false)))
	_start_cutscene("clear")


func _show_tally() -> void:
	mode = "tally"
	_clear_ui()
	if hud:
		hud.set_play_active(false)
	if diorama:
		diorama.set_tally_gem(bool(_last_stats.get("box_gem", false)))
		diorama.configure("tally")
	if _audio_unlocked:
		Audio.play_music("victory", 0.35)
	_show_tally_ui()


func _show_tally_ui() -> void:
	_set_post_mood("tally")
	var root := _new_ui_root()
	# soft vignette to seat the panel
	var top_shade := ColorRect.new()
	top_shade.color = Color(0.01, 0.03, 0.06, 0.34)
	top_shade.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	top_shade.mouse_filter = Control.MOUSE_FILTER_IGNORE
	root.add_child(top_shade)
	var parts := _centered_panel(root, 880.0)
	var v: VBoxContainer = parts[0]
	var title := UIKit.label(Loc.t("tally_title"), 56 if not Loc.is_rtl() else 58, UIKit.GOLD, 900, true, HORIZONTAL_ALIGNMENT_CENTER, 10, Color(0.03, 0.06, 0.12))
	v.add_child(title)
	var sub := UIKit.label(Loc.t("tally_sub"), 23, UIKit.CREAM, 700, false, HORIZONTAL_ALIGNMENT_CENTER, 0, UIKit.INK, true)
	v.add_child(sub)
	var sep := ColorRect.new()
	sep.color = Color(1, 0.78, 0.34, 0.3)
	sep.custom_minimum_size = Vector2(0, 2)
	v.add_child(sep)

	var s := _last_stats
	var earned: bool = bool(s.get("box_gem", false))
	var content := HBoxContainer.new()
	content.layout_direction = Loc.dir()
	content.add_theme_constant_override("separation", 26)
	v.add_child(content)

	# left: Box Gem showcase
	var gem_panel := PanelContainer.new()
	gem_panel.add_theme_stylebox_override("panel", UIKit.flat(Color(0.02, 0.06, 0.11, 0.7), 20, Color(0.75, 1.0, 0.93, 0.45) if earned else Color(1, 1, 1, 0.12), 2, 18, 14))
	gem_panel.custom_minimum_size = Vector2(255, 0)
	content.add_child(gem_panel)
	var gv := VBoxContainer.new()
	gv.add_theme_constant_override("separation", 4)
	gv.alignment = BoxContainer.ALIGNMENT_CENTER
	gem_panel.add_child(gv)
	var g_icon := UIKit.icon_row("gem", 96)
	g_icon.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	if not earned:
		g_icon.modulate = Color(0.55, 0.62, 0.72, 0.65)
	gv.add_child(g_icon)
	gv.add_child(UIKit.label(Loc.t("tally_gem"), 22, UIKit.CREAM, 800, false, HORIZONTAL_ALIGNMENT_CENTER, 0, UIKit.INK))
	var status := UIKit.label(Loc.t("gem_earned") if earned else Loc.t("gem_locked"), 22 if earned else 17, UIKit.TEAL if earned else UIKit.MUTED, 800, false, HORIZONTAL_ALIGNMENT_CENTER, 0, UIKit.INK, true)
	status.custom_minimum_size = Vector2(215, 0)
	gv.add_child(status)

	# right: stats
	var sv := VBoxContainer.new()
	sv.add_theme_constant_override("separation", 8)
	sv.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	content.add_child(sv)
	var rows := [
		["fruit", Loc.t("tally_fruits"), str(int(s.get("fruits", 0)))],
		["crate", Loc.t("tally_crates"), "%d / %d  (%d%%)" % [int(s.get("crates_broken", 0)), int(s.get("crates_total", 0)), int(round(float(s.get("crates_pct", 0.0))))]],
		["clock", Loc.t("tally_time"), SaveData.fmt_time(float(s.get("time", 0.0)))],
		["clock", Loc.t("tally_best"), SaveData.fmt_time(float(s.get("best_time", 0.0))) + ("  ★" if bool(s.get("new_record", false)) else "")],
		["life", Loc.t("tally_deaths"), str(int(s.get("deaths", 0)))],
	]
	for r in rows:
		var row := HBoxContainer.new()
		row.layout_direction = Loc.dir()
		row.add_theme_constant_override("separation", 10)
		row.add_child(UIKit.icon_row(r[0], 28))
		var k := UIKit.label(r[1], 23, UIKit.CREAM, 700, false, UIKit.rtl_align())
		k.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		row.add_child(k)
		var val := UIKit.label(r[2], 24, UIKit.GOLD, 900, false, HORIZONTAL_ALIGNMENT_RIGHT)
		val.text_direction = Control.TEXT_DIRECTION_LTR
		val.layout_direction = Control.LAYOUT_DIRECTION_LTR
		row.add_child(val)
		sv.add_child(row)
	if bool(s.get("new_record", false)):
		var nr := UIKit.label(Loc.t("new_record"), 22, UIKit.TEAL, 900, false, UIKit.rtl_align())
		sv.add_child(nr)
	if bool(s.get("trial", false)):
		var tr := UIKit.label(Loc.t("trial_on"), 18, UIKit.MUTED, 700, false, UIKit.rtl_align())
		sv.add_child(tr)

	v.add_child(UIKit.spacer(0, 4))
	var again := UIKit.button(Loc.t("play_again"), true, 29, 0)
	again.pressed.connect(func() -> void:
		Audio.play_sfx("ui_select", 1.0, -2.0)
		_start_stage())
	var title_btn := UIKit.button(Loc.t("title_screen"), false, 25, 0)
	title_btn.pressed.connect(func() -> void:
		Audio.play_sfx("ui_back", 1.0, -2.0)
		_quit_to_title())
	_btn_row(v, [again, title_btn])
	again.call_deferred("grab_focus")


# ============================================================================
# PROCESS / INPUT
# ============================================================================
func _process(delta: float) -> void:
	if mode == "intro" or mode == "clear_cut":
		if _cut_scene == "":
			return
		_cut_elapsed += delta
		if _cut_elapsed >= _cut_dur:
			_play_cut_line(_cut_idx + 1)
	if _qa_enabled:
		_qa_push_t += delta
		if _qa_push_t >= 0.12:
			_qa_push_t = 0.0
			var sjson := JSON.stringify(qa_state())
			JavaScriptBridge.eval("window.rakkanStateJson = %s;" % JSON.stringify(sjson), true)


func _input(event: InputEvent) -> void:
	if not _audio_unlocked:
		var pressed := false
		if event is InputEventKey and event.pressed and not event.echo:
			pressed = true
		elif event is InputEventMouseButton and event.pressed:
			pressed = true
		elif event is InputEventJoypadButton and event.pressed:
			pressed = true
		if pressed:
			_audio_unlocked = true
			if mode == "title" and _panel_open == "":
				Audio.play_music(TITLE_MUSIC, 0.8)
			elif mode == "tally":
				Audio.play_music("victory", 0.35)


func _unhandled_input(event: InputEvent) -> void:
	if event is InputEventKey and event.pressed and not event.echo:
		var key: int = event.keycode
		if mode == "intro" or mode == "clear_cut":
			if _cut_elapsed > 0.2 and key in [KEY_ENTER, KEY_SPACE, KEY_ESCAPE]:
				Audio.play_sfx("ui_back", 1.0, -4.0)
				_end_cutscene(true)
				get_viewport().set_input_as_handled()
			return
		if _panel_open != "":
			if key == KEY_ESCAPE:
				Audio.play_sfx("ui_back", 1.0, -2.0)
				_close_panel()
				get_viewport().set_input_as_handled()
			return
		match mode:
			"title":
				# Buttons handle Enter themselves on key-up. Only act here when nothing is focused
				# (e.g. the user clicked empty space), so Enter on "Language" never also triggers Play.
				if key == KEY_ENTER or key == KEY_KP_ENTER:
					if get_viewport().gui_get_focus_owner() == null:
						_on_play_pressed()
						get_viewport().set_input_as_handled()
			"playing":
				if event.is_action_pressed("pause"):
					_pause_game()
					get_viewport().set_input_as_handled()
				elif event.is_action_pressed("peek"):
					if hud:
						hud.reveal(4.0)
						hud.refresh()
					get_viewport().set_input_as_handled()
			"paused":
				if event.is_action_pressed("pause"):
					_resume_game()
					get_viewport().set_input_as_handled()
			"gameover":
				if key == KEY_ESCAPE:
					_quit_to_title()
					get_viewport().set_input_as_handled()
			"tally":
				if key == KEY_ESCAPE:
					_quit_to_title()
					get_viewport().set_input_as_handled()
	elif event is InputEventJoypadButton and event.pressed:
		if mode == "playing" and event.is_action_pressed("pause"):
			_pause_game()
			get_viewport().set_input_as_handled()
		elif mode == "paused" and event.is_action_pressed("pause"):
			_resume_game()
			get_viewport().set_input_as_handled()


# ============================================================================
# QA BRIDGE (web only, enabled with ?qa=1) — used by automated browser verification
# ============================================================================
func _setup_qa_bridge() -> void:
	if not OS.has_feature("web"):
		return
	var search := str(JavaScriptBridge.eval("window.location.search", true))
	if not ("qa=1" in search):
		return
	_qa_enabled = true
	_qa_callback = JavaScriptBridge.create_callback(_qa_cb)
	var window = JavaScriptBridge.get_interface("window")
	window.rakkanQA = _qa_callback
	JavaScriptBridge.eval("""
window.__rakkan_result = null;
window.__qa_calls = 0;
window.rakkanDebug = {
  call: function(m, a) {
    window.__rakkan_result = null;
    try {
      window.rakkanQA(String(m), JSON.stringify(a === undefined ? null : a));
    } catch (e) {
      return JSON.stringify({error: String(e)});
    }
    return window.__rakkan_result;
  }
};
""", true)


func _qa_cb(args: Array) -> String:
	var out := "{}"
	if args.size() < 1:
		return "null"
	var method := str(args[0])
	var payload = null
	if args.size() > 1:
		var raw := str(args[1])
		if raw != "" and raw != "null":
			payload = JSON.parse_string(raw)
	var res = _qa_call(method, payload)
	out = JSON.stringify(res)
	if OS.has_feature("web"):
		JavaScriptBridge.eval("window.__rakkan_result = %s; window.__qa_calls = (window.__qa_calls || 0) + 1;" % out, true)
	return out


func _qa_call(method: String, payload) -> Variant:
	match method:
		"getState":
			return qa_state()
		"teleport":
			if stage and typeof(payload) == TYPE_DICTIONARY:
				stage.debug_teleport(float(payload.get("s", 3.0)), float(payload.get("lat", 0.0)), float(payload.get("y", 0.0)))
			return qa_state()
		"setLang":
			if typeof(payload) == TYPE_DICTIONARY or typeof(payload) == TYPE_STRING:
				var l := str(payload.get("lang", "en")) if typeof(payload) == TYPE_DICTIONARY else str(payload)
				if l != Loc.lang:
					SaveData.set_language(l)
					_on_language_changed()
			return qa_state()
		"skipCutscene":
			if mode == "intro" or mode == "clear_cut":
				_end_cutscene(true)
			return qa_state()
		"openPanel":
			var pn := str(payload.get("panel", "settings")) if typeof(payload) == TYPE_DICTIONARY else str(payload)
			if mode == "title" or mode == "paused":
				_open_panel(pn, mode)
			return qa_state()
		"closePanel":
			_close_panel()
			return qa_state()
		"pause":
			_pause_game()
			return qa_state()
		"resume":
			_resume_game()
			return qa_state()
		"startStage":
			if mode != "playing":
				_start_stage()
			return qa_state()
		"clearCrates":
			if stage:
				stage.debug_clear_all_crates()
			return qa_state()
		"activateSwitch":
			if stage:
				stage.debug_activate_switch()
			return qa_state()
		"finishStage":
			if stage:
				stage.debug_activate_switch()
				stage.debug_defeat_boss()
				stage.debug_teleport(Rail.PORTAL_S - 1.0, 0.0)
			return qa_state()
		"defeatBoss":
			if stage:
				stage.debug_defeat_boss()
			return qa_state()
		"damageBoss":
			if stage and stage.boss != null and is_instance_valid(stage.boss) and stage.boss.is_active():
				stage.boss.hit_cd = 0.0
				stage.boss.take_hit(stage.player)
			return qa_state()
		"setTimeTrial":
			var tt := false
			if typeof(payload) == TYPE_DICTIONARY:
				tt = bool(payload.get("enabled", true))
			elif typeof(payload) == TYPE_BOOL:
				tt = payload
			SaveData.time_trial = tt
			SaveData.save_settings()
			return qa_state()
		"title":
			_quit_to_title()
			return qa_state()
		"awardFruits":
			if stage and typeof(payload) == TYPE_DICTIONARY:
				stage.award_fruits(int(payload.get("n", 1)), stage.player.global_position, 0)
			return qa_state()
		"kill":
			if stage:
				stage.debug_kill("fall")
			return qa_state()
		"setLives":
			if stage and typeof(payload) == TYPE_DICTIONARY:
				stage.debug_set_lives(int(payload.get("n", 1)))
			return qa_state()
		"clearVfx":
			if vfx:
				vfx.clear_all()
			return qa_state()
		"gameOver":
			if stage:
				stage.debug_set_lives(1)
				stage.debug_kill("fall")
			return qa_state()
		"press":
			# no-op: reserved for parity
			return qa_state()
		_:
			return {"error": "unknown method " + method, "state": qa_state()}


func qa_state() -> Dictionary:
	var d := {
		"mode": mode,
		"lang": Loc.lang,
		"rtl": Loc.is_rtl(),
		"panel": _panel_open,
		"cutscene": _cut_scene,
		"cut_idx": _cut_idx,
		"cut_elapsed": snapf(_cut_elapsed),
		"cut_dur": snapf(_cut_dur),
		"focus": get_viewport().gui_get_focus_owner().name if get_viewport().gui_get_focus_owner() != null else "",
		"paused_tree": get_tree().paused,
		"audio_unlocked": _audio_unlocked,
		"version": GAME_VERSION,
		"fps": Engine.get_frames_per_second(),
	}
	if stage and is_instance_valid(stage):
		var pl := stage.player
		d["stage"] = {
			"s": snapf(pl.s), "lateral": snapf(pl.lateral), "y": snapf(pl.global_position.y),
			"dead": pl.dead, "lives": stage.lives, "fruits": stage.fruits_total,
			"crates_broken": stage.box_broken, "crates_total": stage.box_total,
			"act": stage._act, "time": snapf(stage.run_time), "time_trial": stage.time_trial,
			"spin_timer": snapf(pl._spin_timer), "spin_active": pl.spin_active(),
			"slamming": pl._slamming, "on_floor": pl.is_on_floor(), "air_jumps": pl._air_jumps, "slam_count": pl.slam_count,
			"mask_tier": pl.mask_tier, "shield": pl.shield, "golden_timer": snapf(pl.golden_timer),
			"switched": stage.switched, "chase": stage.chase_active,
			"boss": stage.boss_state(), "portal_open": stage.is_portal_open(),
			"deaths": stage.deaths,
			"enemies_alive": _enemies_alive(stage),
			"hint_shown": stage._hints.size(),
			"finished": stage.finished,
		}
	if not _last_stats.is_empty():
		d["last_stats"] = _last_stats
	if mode == "title" and _ui_root and is_instance_valid(_ui_root):
		var pb := _ui_root.find_child("PlayButton", true, false) as Button
		if pb:
			var r := pb.get_global_rect()
			d["play_rect"] = [r.position.x, r.position.y, r.size.x, r.size.y]
	return d


func _enemies_alive(st: Stage) -> int:
	var n := 0
	for e in st.enemies:
		if e.alive:
			n += 1
	return n


func snapf(v: float) -> float:
	return snappedf(v, 0.001)
