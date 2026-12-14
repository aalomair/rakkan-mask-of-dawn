class_name UIKit
extends RefCounted
## Shared visual language for every menu, overlay and HUD panel.

const NAVY := Color("07182b")
const NAVY_2 := Color("0d2740")
const PANEL := Color(0.035, 0.095, 0.16, 0.9)
const PANEL_SOLID := Color(0.035, 0.085, 0.145, 0.97)
const GOLD := Color("ffc857")
const GOLD_DEEP := Color("f39a1f")
const TEAL := Color("2fe0d0")
const ORANGE := Color("ff8a2a")
const CREAM := Color("fff3da")
const MUTED := Color("a9c1d6")
const RED := Color("ff6a5a")
const GREEN := Color("62f0b4")
const INK := Color("04101d")

static var _font_cache := {}


static func body_font(weight: int = 700) -> Font:
	var key := "cairo_%d" % weight
	if _font_cache.has(key):
		return _font_cache[key]
	var fv := FontVariation.new()
	var base: Font = load(Loc.FONT_BODY)
	fv.base_font = base
	fv.variation_embolden = 0.0
	# wght axis of the Cairo variable font
	var ts := TextServerManager.get_primary_interface()
	if ts:
		fv.variation_opentype = {ts.name_to_tag("wght"): weight}
	_font_cache[key] = fv
	return fv


static func display_font() -> Font:
	var key := "display_ar" if Loc.is_rtl() else "display_en"
	if _font_cache.has(key):
		return _font_cache[key]
	var f: Font = load(Loc.FONT_DISPLAY_AR if Loc.is_rtl() else Loc.FONT_DISPLAY_EN)
	_font_cache[key] = f
	return f


static func rtl_align(center_if_rtl: bool = false) -> int:
	if center_if_rtl and Loc.is_rtl():
		return HORIZONTAL_ALIGNMENT_CENTER
	return HORIZONTAL_ALIGNMENT_RIGHT if Loc.is_rtl() else HORIZONTAL_ALIGNMENT_LEFT


static func label(text: String, size_px: int = 26, color: Color = CREAM, weight: int = 700, display: bool = false, align: int = -1, outline_px: int = 0, outline_col: Color = INK, wrap: bool = false) -> Label:
	var l := Label.new()
	l.text = text
	if display:
		l.add_theme_font_override("font", display_font())
	else:
		l.add_theme_font_override("font", body_font(weight))
	l.add_theme_font_size_override("font_size", size_px)
	l.add_theme_color_override("font_color", color)
	if outline_px > 0:
		l.add_theme_constant_override("outline_size", outline_px)
		l.add_theme_color_override("font_outline_color", outline_col)
	if align < 0:
		align = rtl_align()
	l.horizontal_alignment = align
	l.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	if wrap:
		l.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	l.layout_direction = Loc.dir()
	l.mouse_filter = Control.MOUSE_FILTER_IGNORE
	return l


static func flat(color: Color, radius: int = 18, border_col: Color = Color.TRANSPARENT, border_w: int = 0, pad_x: int = 20, pad_y: int = 12, shadow: int = 0) -> StyleBoxFlat:
	var sb := StyleBoxFlat.new()
	sb.bg_color = color
	sb.corner_radius_top_left = radius
	sb.corner_radius_top_right = radius
	sb.corner_radius_bottom_left = radius
	sb.corner_radius_bottom_right = radius
	sb.border_color = border_col
	sb.border_width_left = border_w
	sb.border_width_right = border_w
	sb.border_width_top = border_w
	sb.border_width_bottom = border_w
	sb.content_margin_left = pad_x
	sb.content_margin_right = pad_x
	sb.content_margin_top = pad_y
	sb.content_margin_bottom = pad_y
	if shadow > 0:
		sb.shadow_color = Color(0, 0, 0, 0.4)
		sb.shadow_size = shadow
		sb.shadow_offset = Vector2(0, 5)
	return sb


static func panel(radius: int = 22, pad_x: int = 26, pad_y: int = 22, border_col: Color = Color(1, 0.78, 0.34, 0.55), bg: Color = PANEL) -> PanelContainer:
	var p := PanelContainer.new()
	p.add_theme_stylebox_override("panel", flat(bg, radius, border_col, 2, pad_x, pad_y, 14))
	return p


static func button(text: String, primary: bool = false, font_size: int = 28, min_w: int = 0) -> Button:
	var b := Button.new()
	b.text = text
	b.custom_minimum_size = Vector2(min_w, 60 if font_size >= 26 else 48)
	b.focus_mode = Control.FOCUS_ALL
	b.mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
	b.layout_direction = Loc.dir()
	b.add_theme_font_override("font", body_font(800))
	b.add_theme_font_size_override("font_size", font_size)
	var bg_normal := Color(0.06, 0.2, 0.3, 0.92)
	var bg_hover := Color(0.08, 0.3, 0.42, 0.98)
	var bg_press := Color(0.04, 0.14, 0.22, 0.98)
	var border := Color(1, 0.78, 0.34, 0.35)
	var text_col := CREAM
	if primary:
		bg_normal = Color(0.96, 0.56, 0.14, 0.96)
		bg_hover = Color(1.0, 0.68, 0.22, 1.0)
		bg_press = Color(0.82, 0.42, 0.08, 1.0)
		border = Color(1.0, 0.9, 0.62, 0.9)
		text_col = Color("1c0f04")
	b.add_theme_stylebox_override("normal", flat(bg_normal, 16, border, 2, 26, 10, 5))
	b.add_theme_stylebox_override("hover", flat(bg_hover, 16, GOLD, 3, 26, 10, 7))
	b.add_theme_stylebox_override("pressed", flat(bg_press, 16, GOLD, 3, 26, 10, 2))
	b.add_theme_stylebox_override("focus", flat(Color(0, 0, 0, 0), 16, GOLD, 3, 26, 10, 0))
	b.add_theme_stylebox_override("disabled", flat(Color(0.1, 0.14, 0.2, 0.7), 16, Color(1, 1, 1, 0.15), 1, 26, 10, 0))
	b.add_theme_color_override("font_color", text_col)
	b.add_theme_color_override("font_hover_color", Color("1c0f04") if primary else Color.WHITE)
	b.add_theme_color_override("font_focus_color", Color("1c0f04") if primary else Color.WHITE)
	b.add_theme_color_override("font_pressed_color", Color("1c0f04") if primary else Color.WHITE)
	b.add_theme_color_override("font_disabled_color", Color(1, 1, 1, 0.35))
	b.mouse_entered.connect(func() -> void:
		if not b.disabled:
			b.grab_focus()
			Audio.play_sfx("ui_move", 1.0, -14.0)
	)
	b.focus_entered.connect(func() -> void:
		if not b.disabled:
			Audio.play_sfx("ui_move", 1.0, -16.0)
	)
	return b


static func toggle_button(text_on: String, text_off: String, is_on: bool, font_size: int = 24, min_w: int = 170) -> Button:
	var b := button(text_on if is_on else text_off, false, font_size, min_w)
	b.set_meta("is_on", is_on)
	b.set_meta("text_on", text_on)
	b.set_meta("text_off", text_off)
	_style_toggle(b, is_on)
	return b


static func _style_toggle(b: Button, is_on: bool) -> void:
	var bg_n := Color(0.06, 0.42, 0.36, 0.95) if is_on else Color(0.16, 0.2, 0.27, 0.9)
	var bg_h := Color(0.08, 0.52, 0.44, 1.0) if is_on else Color(0.22, 0.27, 0.35, 0.98)
	var bd := GREEN if is_on else Color(1, 1, 1, 0.3)
	var fc := Color("04150f") if is_on else CREAM
	b.add_theme_stylebox_override("normal", flat(bg_n, 14, bd, 2, 22, 8, 3))
	b.add_theme_stylebox_override("hover", flat(bg_h, 14, GOLD, 2, 22, 8, 5))
	b.add_theme_stylebox_override("pressed", flat(bg_h.darkened(0.15), 14, GOLD, 2, 22, 8, 1))
	b.add_theme_color_override("font_color", fc)
	b.add_theme_color_override("font_hover_color", fc)
	b.add_theme_color_override("font_focus_color", fc)
	b.add_theme_color_override("font_pressed_color", fc)


static func flip_toggle(b: Button) -> bool:
	var now_on: bool = not bool(b.get_meta("is_on", false))
	b.set_meta("is_on", now_on)
	b.text = str(b.get_meta("text_on")) if now_on else str(b.get_meta("text_off"))
	_style_toggle(b, now_on)
	return now_on


static func icon_row(icon_kind: String, px: float = 34.0) -> GameIcon:
	return GameIcon.new(icon_kind, px)


static func spacer(w: float = 0.0, h: float = 0.0, expand: bool = false) -> Control:
	var c := Control.new()
	c.custom_minimum_size = Vector2(w, h)
	if expand:
		c.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		c.size_flags_vertical = Control.SIZE_EXPAND_FILL
	c.mouse_filter = Control.MOUSE_FILTER_IGNORE
	return c


static func full_rect(c: Control) -> void:
	c.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	c.layout_direction = Loc.dir()
