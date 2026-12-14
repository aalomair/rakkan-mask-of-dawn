class_name Hud
extends CanvasLayer
## Auto-hiding HUD, act banners, tutorial hints and transient toasts. Rebuilt on language change.

var main: Node = null
var root: Control
var top_bar: Control
var _built_lang := ""
var _play_active := false
var _hud_timer := 0.0
var _alpha := 0.0
var _banner: Control
var _banner_tween: Tween
var _banner_life := 0.0
var _banner_showing := false
var _hint_panel: PanelContainer
var _hint_label: Label
var _hint_tween: Tween
var _toast_panel: PanelContainer
var _toast_label: Label
var _toast_tween: Tween

var _lives_label: Label
var _fruit_label: Label
var _fruit_fill: ColorRect
var _crate_label: Label
var _crate_fill: ColorRect
var _mask_title: Label
var _mask_status: Label
var _mask_bar: Control
var _mask_fill: ColorRect
var _pip1: Panel
var _pip2: Panel
var _time_row: Control
var _time_label: Label
var _trial_tag: Label
var _boss_panel: PanelContainer
var _boss_name: Label
var _boss_sub: Label
var _boss_pips: Array[Panel] = []
var _boss_active := false
var _boss_sig := ""


func setup(main_ref: Node) -> void:
	main = main_ref
	layer = 5
	process_mode = Node.PROCESS_MODE_ALWAYS
	build()


func build() -> void:
	if root:
		root.queue_free()
	for tw in [_banner_tween, _hint_tween, _toast_tween]:
		if tw and tw.is_valid():
			tw.kill()
	_banner_tween = null
	_hint_tween = null
	_toast_tween = null
	_built_lang = Loc.lang
	root = Control.new()
	root.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	root.layout_direction = Loc.dir()
	root.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(root)

	_build_top_bar()
	_build_boss()
	_build_banner()
	_build_hint()
	_build_toast()
	_boss_sig = ""
	_boss_active = false
	_apply_visibility()
	if _play_active and main and main.stage:
		refresh()


func _build_top_bar() -> void:
	top_bar = Control.new()
	top_bar.set_anchors_and_offsets_preset(Control.PRESET_TOP_WIDE)
	top_bar.custom_minimum_size = Vector2(0, 96)
	top_bar.offset_bottom = 98
	top_bar.mouse_filter = Control.MOUSE_FILTER_IGNORE
	top_bar.modulate.a = _alpha
	root.add_child(top_bar)

	var margin := MarginContainer.new()
	margin.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	margin.add_theme_constant_override("margin_left", 22)
	margin.add_theme_constant_override("margin_right", 22)
	margin.add_theme_constant_override("margin_top", 14)
	margin.mouse_filter = Control.MOUSE_FILTER_IGNORE
	top_bar.add_child(margin)

	var row := HBoxContainer.new()
	row.layout_direction = Loc.dir()
	row.add_theme_constant_override("separation", 14)
	row.mouse_filter = Control.MOUSE_FILTER_IGNORE
	margin.add_child(row)

	# ---------- left cluster: lives, sunfruit, crates
	var left_panel := PanelContainer.new()
	left_panel.add_theme_stylebox_override("panel", UIKit.flat(Color(0.025, 0.075, 0.13, 0.82), 18, Color(1, 0.78, 0.34, 0.38), 2, 18, 9, 8))
	left_panel.mouse_filter = Control.MOUSE_FILTER_IGNORE
	row.add_child(left_panel)
	var left_box := HBoxContainer.new()
	left_box.layout_direction = Loc.dir()
	left_box.add_theme_constant_override("separation", 22)
	left_panel.add_child(left_box)

	# lives
	var lives_box := HBoxContainer.new()
	lives_box.layout_direction = Loc.dir()
	lives_box.add_theme_constant_override("separation", 8)
	lives_box.add_child(UIKit.icon_row("life", 36))
	var lv := VBoxContainer.new()
	lv.add_theme_constant_override("separation", -2)
	_lives_label = UIKit.label("× 3", 30, UIKit.CREAM, 900)
	_lives_label.text_direction = Control.TEXT_DIRECTION_LTR
	_lives_label.layout_direction = Control.LAYOUT_DIRECTION_LTR
	lv.add_child(_lives_label)
	lv.add_child(UIKit.label(Loc.t("hud_lives"), 13, UIKit.MUTED, 700))
	lives_box.add_child(lv)
	left_box.add_child(lives_box)

	# sunfruit with next-life bar
	var fruit_box := HBoxContainer.new()
	fruit_box.layout_direction = Loc.dir()
	fruit_box.add_theme_constant_override("separation", 8)
	fruit_box.add_child(UIKit.icon_row("fruit", 38))
	var fv := VBoxContainer.new()
	fv.add_theme_constant_override("separation", -1)
	_fruit_label = UIKit.label("0 / 100", 27, UIKit.CREAM, 900)
	_fruit_label.text_direction = Control.TEXT_DIRECTION_LTR
	_fruit_label.layout_direction = Control.LAYOUT_DIRECTION_LTR
	fv.add_child(_fruit_label)
	var fbar := _make_bar(UIKit.GOLD, 118)
	_fruit_fill = fbar["fill"]
	fv.add_child(fbar["root"])
	fv.add_child(UIKit.label(Loc.t("hud_fruits"), 13, UIKit.MUTED, 700))
	fruit_box.add_child(fv)
	left_box.add_child(fruit_box)

	# crates
	var crate_box := HBoxContainer.new()
	crate_box.layout_direction = Loc.dir()
	crate_box.add_theme_constant_override("separation", 8)
	crate_box.add_child(UIKit.icon_row("crate", 36))
	var cv := VBoxContainer.new()
	cv.add_theme_constant_override("separation", -1)
	_crate_label = UIKit.label("0 / 0", 27, UIKit.CREAM, 900)
	_crate_label.text_direction = Control.TEXT_DIRECTION_LTR
	_crate_label.layout_direction = Control.LAYOUT_DIRECTION_LTR
	cv.add_child(_crate_label)
	var cbar := _make_bar(UIKit.TEAL, 104)
	_crate_fill = cbar["fill"]
	cv.add_child(cbar["root"])
	cv.add_child(UIKit.label(Loc.t("hud_crates"), 13, UIKit.MUTED, 700))
	crate_box.add_child(cv)
	left_box.add_child(crate_box)

	var sp := UIKit.spacer(0, 0)
	sp.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	row.add_child(sp)

	# ---------- right cluster: Wahij + timer
	var right_panel := PanelContainer.new()
	right_panel.add_theme_stylebox_override("panel", UIKit.flat(Color(0.025, 0.075, 0.13, 0.82), 18, Color(1, 0.78, 0.34, 0.38), 2, 18, 9, 8))
	right_panel.mouse_filter = Control.MOUSE_FILTER_IGNORE
	row.add_child(right_panel)
	var right_box := VBoxContainer.new()
	right_box.add_theme_constant_override("separation", 2)
	right_panel.add_child(right_box)
	var mask_row := HBoxContainer.new()
	mask_row.layout_direction = Loc.dir()
	mask_row.add_theme_constant_override("separation", 9)
	mask_row.add_child(UIKit.icon_row("mask", 40))
	var mv := VBoxContainer.new()
	mv.add_theme_constant_override("separation", -3)
	_mask_title = UIKit.label(Loc.t("mask_t1"), 20, UIKit.CREAM, 800)
	mv.add_child(_mask_title)
	var status_row := HBoxContainer.new()
	status_row.layout_direction = Loc.dir()
	status_row.add_theme_constant_override("separation", 6)
	_pip1 = _make_pip()
	_pip2 = _make_pip()
	status_row.add_child(_pip1)
	status_row.add_child(_pip2)
	_mask_status = UIKit.label("", 17, UIKit.TEAL, 800)
	_mask_status.text_direction = Control.TEXT_DIRECTION_LTR
	_mask_status.layout_direction = Control.LAYOUT_DIRECTION_LTR
	status_row.add_child(_mask_status)
	mv.add_child(status_row)
	mask_row.add_child(mv)
	right_box.add_child(mask_row)
	var mbar := _make_bar(UIKit.TEAL, 210)
	_mask_bar = mbar["root"]
	_mask_fill = mbar["fill"]
	_mask_bar.visible = false
	right_box.add_child(_mask_bar)
	_time_row = HBoxContainer.new()
	_time_row.layout_direction = Loc.dir()
	_time_row.add_theme_constant_override("separation", 7)
	_time_row.add_child(UIKit.icon_row("clock", 26))
	_time_label = UIKit.label("00:00.00", 24, UIKit.GOLD, 900)
	_time_label.text_direction = Control.TEXT_DIRECTION_LTR
	_time_label.layout_direction = Control.LAYOUT_DIRECTION_LTR
	_time_row.add_child(_time_label)
	_trial_tag = UIKit.label("TIME TRIAL", 13, UIKit.MUTED, 700)
	_time_row.add_child(_trial_tag)
	right_box.add_child(_time_row)


func _build_boss() -> void:
	_boss_pips.clear()
	_boss_panel = PanelContainer.new()
	_boss_panel.name = "BossPanel"
	_boss_panel.anchor_left = 0.5
	_boss_panel.anchor_right = 0.5
	_boss_panel.offset_left = -250.0
	_boss_panel.offset_right = 250.0
	_boss_panel.offset_top = 96.0
	_boss_panel.offset_bottom = 182.0
	_boss_panel.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_boss_panel.add_theme_stylebox_override("panel", UIKit.flat(Color(0.065, 0.028, 0.13, 0.88), 16, Color(0.78, 0.45, 1.0, 0.62), 2, 16, 6, 6))
	_boss_panel.visible = false
	root.add_child(_boss_panel)
	var vb := VBoxContainer.new()
	vb.layout_direction = Loc.dir()
	vb.add_theme_constant_override("separation", 2)
	vb.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_boss_panel.add_child(vb)
	_boss_name = UIKit.label("", 21, Color("f3d8ff"), 900)
	_boss_name.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	vb.add_child(_boss_name)
	var row := HBoxContainer.new()
	row.alignment = BoxContainer.ALIGNMENT_CENTER
	row.add_theme_constant_override("separation", 10)
	row.mouse_filter = Control.MOUSE_FILTER_IGNORE
	vb.add_child(row)
	for i in Boss.MAX_HP:
		var pip := Panel.new()
		pip.custom_minimum_size = Vector2(96, 11)
		pip.mouse_filter = Control.MOUSE_FILTER_IGNORE
		pip.add_theme_stylebox_override("panel", UIKit.flat(Boss.JAR_COLORS[i], 6, Color(1, 1, 1, 0.55), 2, 6, 0, 0))
		row.add_child(pip)
		_boss_pips.append(pip)
	_boss_sub = UIKit.label("", 13, Color("cdbde0"), 700)
	_boss_sub.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	vb.add_child(_boss_sub)


func _refresh_boss() -> void:
	if main == null or main.stage == null:
		return
	var st: Stage = main.stage
	var bs: Dictionary = st.boss_state()
	var active: bool = bool(bs.get("active", false))
	var hp_now: int = int(bs.get("hp", 0))
	_boss_active = active
	if _boss_panel == null:
		return
	var sig := "%s|%d|%s|%d" % [str(active), hp_now, Loc.lang, 1]
	if sig == _boss_sig:
		return
	_boss_sig = sig
	_boss_panel.visible = active
	if not active:
		return
	if _banner_life > 0.0 or _banner_showing:
		hide_banner()
	if _toast_panel and _toast_panel.visible:
		_toast_panel.offset_top = 204.0
		_toast_panel.offset_bottom = 252.0
	_boss_name.text = Loc.t("boss_name")
	_boss_sub.text = Loc.t("boss_sub")
	var is_rtl := Loc.is_rtl()
	for i in _boss_pips.size():
		var p: Panel = _boss_pips[i]
		var on := i < hp_now
		var col: Color = Boss.JAR_COLORS[i]
		var bg := col if on else Color(0.13, 0.10, 0.2, 0.95)
		var border := Color(1, 1, 1, 0.6) if on else Color(1, 1, 1, 0.12)
		p.add_theme_stylebox_override("panel", UIKit.flat(bg, 7, border, 2, 7, 0, 0))
		p.modulate = Color(1, 1, 1, 1.0) if on else Color(1, 1, 1, 0.5)
	# In RTL, mirror the row so broken jars still empty from the reading start.
	if _boss_pips.size() > 0 and _boss_pips[0].get_parent() is HBoxContainer:
		(_boss_pips[0].get_parent() as HBoxContainer).layout_direction = Control.LAYOUT_DIRECTION_RTL if is_rtl else Control.LAYOUT_DIRECTION_LTR


func _make_bar(col: Color, width: float) -> Dictionary:
	var holder := Control.new()
	holder.custom_minimum_size = Vector2(width, 9)
	holder.size_flags_horizontal = Control.SIZE_SHRINK_BEGIN
	holder.layout_direction = Control.LAYOUT_DIRECTION_LTR
	holder.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var bg := ColorRect.new()
	bg.color = Color(1, 1, 1, 0.14)
	bg.size = Vector2(width, 7)
	bg.position = Vector2(0, 1)
	bg.mouse_filter = Control.MOUSE_FILTER_IGNORE
	holder.add_child(bg)
	var fill := ColorRect.new()
	fill.color = col
	fill.size = Vector2(width * 0.5, 7)
	fill.position = Vector2(0, 1)
	fill.mouse_filter = Control.MOUSE_FILTER_IGNORE
	holder.add_child(fill)
	holder.set_meta("w", width)
	return {"root": holder, "fill": fill}


func _make_pip() -> Panel:
	var p := Panel.new()
	p.custom_minimum_size = Vector2(14, 14)
	p.mouse_filter = Control.MOUSE_FILTER_IGNORE
	p.add_theme_stylebox_override("panel", UIKit.flat(UIKit.TEAL, 7, Color(1, 1, 1, 0.25), 1, 0, 0))
	return p


func _set_pip(p: Panel, on: bool, col: Color) -> void:
	p.add_theme_stylebox_override("panel", UIKit.flat(col if on else Color(1, 1, 1, 0.13), 7, Color(1, 1, 1, 0.25 if on else 0.12), 1, 0, 0))


func _build_banner() -> void:
	_banner = VBoxContainer.new()
	_banner.set_anchors_and_offsets_preset(Control.PRESET_CENTER_TOP)
	_banner.anchor_left = 0.0
	_banner.anchor_right = 1.0
	_banner.offset_top = 106
	_banner.offset_bottom = 250
	_banner.alignment = BoxContainer.ALIGNMENT_CENTER
	_banner.add_theme_constant_override("separation", -4)
	_banner.layout_direction = Loc.dir()
	_banner.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_banner.modulate.a = 0.0
	root.add_child(_banner)


func _build_hint() -> void:
	_hint_panel = PanelContainer.new()
	_hint_panel.add_theme_stylebox_override("panel", UIKit.flat(Color(0.03, 0.085, 0.145, 0.9), 20, Color(0.2, 0.88, 0.82, 0.55), 2, 26, 12, 10))
	_hint_panel.set_anchors_and_offsets_preset(Control.PRESET_CENTER_BOTTOM)
	_hint_panel.anchor_left = 0.11
	_hint_panel.anchor_right = 0.89
	_hint_panel.anchor_top = 1.0
	_hint_panel.anchor_bottom = 1.0
	_hint_panel.offset_left = 0
	_hint_panel.offset_right = 0
	_hint_panel.offset_top = -108
	_hint_panel.offset_bottom = -34
	_hint_panel.grow_horizontal = Control.GROW_DIRECTION_BOTH
	_hint_panel.grow_vertical = Control.GROW_DIRECTION_BEGIN
	_hint_panel.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_hint_panel.modulate.a = 0.0
	_hint_panel.visible = false
	root.add_child(_hint_panel)
	_hint_label = UIKit.label("", 23, UIKit.CREAM, 700, false, HORIZONTAL_ALIGNMENT_CENTER, 0, UIKit.INK, true)
	_hint_label.layout_direction = Loc.dir()
	_hint_panel.add_child(_hint_label)


func _build_toast() -> void:
	_toast_panel = PanelContainer.new()
	_toast_panel.add_theme_stylebox_override("panel", UIKit.flat(Color(0.03, 0.07, 0.12, 0.88), 18, Color(1, 0.78, 0.34, 0.5), 2, 24, 9, 8))
	_toast_panel.set_anchors_and_offsets_preset(Control.PRESET_CENTER_TOP)
	_toast_panel.anchor_left = 0.5
	_toast_panel.anchor_right = 0.5
	_toast_panel.anchor_top = 0.0
	_toast_panel.anchor_bottom = 0.0
	_toast_panel.offset_left = -360
	_toast_panel.offset_right = 360
	_toast_panel.offset_top = 100
	_toast_panel.offset_bottom = 148
	_toast_panel.grow_horizontal = Control.GROW_DIRECTION_BOTH
	_toast_panel.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_toast_panel.modulate.a = 0.0
	_toast_panel.visible = false
	root.add_child(_toast_panel)
	_toast_label = UIKit.label("", 21, UIKit.GOLD, 800, false, HORIZONTAL_ALIGNMENT_CENTER, 0, UIKit.INK, true)
	_toast_panel.add_child(_toast_label)


# ------------------------------------------------------------------ public API
func set_play_active(active: bool) -> void:
	_play_active = active
	if active:
		reveal(4.6)
	else:
		_hud_timer = 0.0
		_alpha = 0.0
		hide_hint()
		hide_toast()
		hide_banner()
	_apply_visibility()


func _apply_visibility() -> void:
	if top_bar:
		top_bar.visible = _play_active
		top_bar.modulate.a = _alpha
	if not _play_active:
		if _banner:
			_banner.visible = false
		if _hint_panel:
			_hint_panel.visible = false
		if _toast_panel:
			_toast_panel.visible = false
	else:
		if _banner:
			_banner.visible = true


func reveal(seconds: float = 2.8) -> void:
	if not _play_active:
		return
	_hud_timer = maxf(_hud_timer, seconds)
	_alpha = 1.0
	if top_bar:
		top_bar.modulate.a = 1.0


func refresh() -> void:
	if not _play_active or main == null or main.stage == null:
		return
	var st: Stage = main.stage
	var pl: Player = st.player
	if pl == null:
		return
	if _lives_label:
		_lives_label.text = "× %d" % st.lives
	if _fruit_label:
		var mod := st.fruits_total % 100
		# A fruit count that just reached a multiple of 100 resets the progress bar cleanly.
		_fruit_label.text = "%d / 100" % mod
		if _fruit_fill:
			_fruit_fill.size.x = float(_fruit_fill.get_parent().get_meta("w")) * clampf(float(mod) / 100.0, 0.0, 1.0)
	if _crate_label:
		_crate_label.text = "%d / %d" % [st.box_broken, st.box_total]
		if _crate_fill:
			_crate_fill.size.x = float(_crate_fill.get_parent().get_meta("w")) * clampf(float(st.box_broken) / float(maxi(1, st.box_total)), 0.0, 1.0)
	var tier := pl.mask_tier
	if _mask_title:
		_mask_title.text = Loc.t("mask_t3" if tier >= 3 else ("mask_t2" if tier == 2 else "mask_t1"))
		_mask_title.add_theme_color_override("font_color", UIKit.GOLD if tier >= 3 else UIKit.CREAM)
	if tier >= 3:
		_set_pip(_pip1, true, UIKit.GOLD)
		_set_pip(_pip2, true, UIKit.GOLD)
		_mask_status.text = "%s  %.1fs" % [Loc.t("on") if false else "Golden Noon", maxf(0.0, pl.golden_timer)]
		_mask_status.add_theme_color_override("font_color", UIKit.GOLD)
		_mask_bar.visible = true
		_mask_fill.color = UIKit.GOLD
		var w := float(_mask_bar.get_meta("w"))
		_mask_fill.size.x = w * clampf(pl.golden_timer / Player.GOLDEN_TIME, 0.0, 1.0)
	else:
		_set_pip(_pip1, pl.shield >= 1, UIKit.TEAL)
		_set_pip(_pip2, pl.shield >= 2, UIKit.TEAL)
		_mask_status.text = "%d / %d" % [pl.shield, maxi(1, pl.max_shield)]
		_mask_status.add_theme_color_override("font_color", UIKit.RED if pl.shield <= 0 else UIKit.TEAL)
		_mask_bar.visible = false
	if _time_row:
		_time_row.visible = st.time_trial
		if st.time_trial and _time_label:
			_time_label.text = SaveData.fmt_time(st.run_time)
		if _trial_tag:
			_trial_tag.text = Loc.t("trial_on").to_upper()


func show_act_banner(act: int) -> void:
	if not _play_active or _banner == null:
		return
	for c in _banner.get_children():
		c.queue_free()
	var num := Loc.t("act%d_num" % act)
	var title := Loc.t("act%d_name" % act)
	var sub := Loc.t("act%d_sub" % act)
	var l0 := UIKit.label(num, 22, UIKit.GOLD, 800, false, HORIZONTAL_ALIGNMENT_CENTER, 8, UIKit.INK)
	var l1 := UIKit.label(title, 48 if not Loc.is_rtl() else 50, UIKit.CREAM, 900, true, HORIZONTAL_ALIGNMENT_CENTER, 12, Color(0.02, 0.05, 0.1))
	var l2 := UIKit.label(sub, 20, UIKit.TEAL, 700, false, HORIZONTAL_ALIGNMENT_CENTER, 8, UIKit.INK)
	_banner.add_child(l0)
	_banner.add_child(l1)
	_banner.add_child(l2)
	_banner_life = 2.5
	_banner.visible = true
	_banner_showing = true
	# A toast that fires while the act banner is on screen (e.g. Time Trial intro) sits below it.
	if _toast_panel and _toast_panel.visible:
		_toast_panel.offset_top = 268
		_toast_panel.offset_bottom = 316
	if _banner_tween and _banner_tween.is_valid():
		_banner_tween.kill()
	_banner.modulate.a = 0.0
	_banner.position.y = -18.0
	_banner_tween = create_tween()
	_banner_tween.set_parallel(true)
	_banner_tween.tween_property(_banner, "modulate:a", 1.0, 0.35)
	_banner_tween.tween_property(_banner, "position:y", 0.0, 0.4).set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_OUT)
	_banner_tween.chain().tween_interval(1.8)
	_banner_tween.chain().tween_property(_banner, "modulate:a", 0.0, 0.45)


func hide_banner() -> void:
	if _banner_tween and _banner_tween.is_valid():
		_banner_tween.kill()
	_banner_life = 0.0
	_banner_showing = false
	if _banner:
		_banner.modulate.a = 0.0
		_banner.visible = false


func show_hint(key: String, seconds: float = 4.6) -> void:
	if not _play_active or _hint_panel == null:
		return
	_hint_label.text = Loc.t(key)
	_hint_panel.visible = true
	# Keep the hint line clear of the act banner, which is also on screen for the first seconds.
	if _hint_tween and _hint_tween.is_valid():
		_hint_tween.kill()
	_hint_panel.modulate.a = 0.0
	_hint_tween = create_tween()
	_hint_tween.tween_property(_hint_panel, "modulate:a", 1.0, 0.25)
	_hint_tween.tween_interval(seconds)
	_hint_tween.tween_property(_hint_panel, "modulate:a", 0.0, 0.4)
	_hint_tween.tween_callback(func() -> void: _hint_panel.visible = false)
	reveal(seconds + 1.0)


func hide_hint() -> void:
	if _hint_tween and _hint_tween.is_valid():
		_hint_tween.kill()
	if _hint_panel:
		_hint_panel.visible = false
		_hint_panel.modulate.a = 0.0


func show_toast(key: String, seconds: float = 2.6) -> void:
	if not _play_active or _toast_panel == null:
		return
	_refresh_boss()
	_toast_label.text = Loc.t(key)
	# Under the auto-hiding HUD bar normally; below the act banner or boss bar when showing.
	var ty := 268.0 if _banner_life > 0.0 or _banner_showing else (204.0 if _boss_active else 108.0)
	_toast_panel.offset_top = ty
	_toast_panel.offset_bottom = ty + 48.0
	_toast_panel.visible = true
	_toast_panel.modulate.a = 0.0
	if _toast_tween and _toast_tween.is_valid():
		_toast_tween.kill()
	_toast_tween = create_tween()
	_toast_tween.tween_property(_toast_panel, "modulate:a", 1.0, 0.18)
	_toast_tween.tween_interval(seconds)
	_toast_tween.tween_property(_toast_panel, "modulate:a", 0.0, 0.35)
	_toast_tween.tween_callback(func() -> void: _toast_panel.visible = false)
	reveal(seconds + 1.2)


func hide_toast() -> void:
	if _toast_tween and _toast_tween.is_valid():
		_toast_tween.kill()
	if _toast_panel:
		_toast_panel.visible = false
		_toast_panel.modulate.a = 0.0


func _process(delta: float) -> void:
	if not _play_active:
		return
	if _banner_life > 0.0:
		_banner_life = maxf(0.0, _banner_life - delta)
		if _banner_life <= 0.0:
			_banner_showing = false
	if _play_active and _hud_timer > 0.0:
		_hud_timer -= delta
		if _hud_timer <= 0.0:
			_hud_timer = 0.0
	if _hud_timer > 0.0:
		_alpha = minf(1.0, _alpha + delta * 6.0)
	else:
		_alpha = maxf(0.0, _alpha - delta * 2.4)
	if top_bar:
		top_bar.modulate.a = _alpha
	# Live values (timer, golden countdown, shield pips)
	_refresh_boss()
	if _alpha > 0.01 or (main and main.stage and main.stage.time_trial):
		refresh()
