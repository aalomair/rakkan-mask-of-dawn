class_name VolumeBar
extends Control
## Accessible segmented volume control (click / drag / arrow keys), styled to match the UI.

signal value_changed(value: float)

var value := 0.8:
	set(v):
		value = clampf(v, 0.0, 1.0)
		queue_redraw()
var segments := 10
var accent := Color("ffc857")
var fill := Color("2fe0d0")
var empty := Color("1a3a55")
var _dragging := false


func _init(v: float = 0.8) -> void:
	value = v
	custom_minimum_size = Vector2(250, 34)
	focus_mode = Control.FOCUS_ALL
	mouse_filter = Control.MOUSE_FILTER_STOP
	mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND


func _ready() -> void:
	focus_entered.connect(queue_redraw)
	focus_exited.connect(queue_redraw)


func _draw() -> void:
	var gap := 5.0
	var w := (size.x - gap * (segments - 1)) / segments
	var h := size.y - 10.0
	var top := 5.0
	var active := int(round(value * segments))
	for i in segments:
		var r := Rect2(i * (w + gap), top, w, h)
		var col: Color = fill if i < active else empty
		if i == 0 and active <= 0:
			col = empty
		# rounded segment
		var rad := 5.0
		var pts := _round_rect(r, rad)
		draw_colored_polygon(pts, col)
		if i < active:
			draw_line(r.position + Vector2(rad, 2.0), r.position + Vector2(w - rad, 2.0), Color(1, 1, 1, 0.25), 2.0)
	if has_focus():
		draw_rect(Rect2(0, 0, size.x, size.y), accent, false, 2.0)


func _round_rect(r: Rect2, rad: float) -> PackedVector2Array:
	var p := PackedVector2Array()
	var steps := 3
	# corners clockwise
	for c in [[r.position + Vector2(r.size.x - rad, rad), -PI * 0.5], [r.position + Vector2(r.size.x - rad, r.size.y - rad), 0.0], [r.position + Vector2(rad, r.size.y - rad), PI * 0.5], [r.position + Vector2(rad, rad), PI]]:
		var center: Vector2 = c[0]
		var a0: float = c[1]
		for s in range(steps + 1):
			var a := a0 + (PI * 0.5) * float(s) / steps
			p.append(center + Vector2(cos(a), sin(a)) * rad)
	return p


func _gui_input(event: InputEvent) -> void:
	if event is InputEventMouseButton:
		if event.button_index == MOUSE_BUTTON_LEFT:
			_dragging = event.pressed
			if event.pressed:
				grab_focus()
				_set_from_x(event.position.x)
		elif event.button_index == MOUSE_BUTTON_WHEEL_UP:
			_step(0.1)
		elif event.button_index == MOUSE_BUTTON_WHEEL_DOWN:
			_step(-0.1)
	elif event is InputEventMouseMotion and _dragging:
		_set_from_x(event.position.x)
	elif event is InputEventKey and event.pressed:
		if event.keycode == KEY_LEFT or event.keycode == KEY_DOWN:
			_step(-0.1)
			accept_event()
		elif event.keycode == KEY_RIGHT or event.keycode == KEY_UP:
			_step(0.1)
			accept_event()


func _set_from_x(x: float) -> void:
	var v := clampf(x / maxf(1.0, size.x), 0.0, 1.0)
	v = round(v * segments) / segments
	if not is_equal_approx(v, value):
		value = v
		value_changed.emit(value)
	else:
		queue_redraw()


func _step(delta: float) -> void:
	var v := clampf(round((value + delta) * segments) / segments, 0.0, 1.0)
	if not is_equal_approx(v, value):
		value = v
		value_changed.emit(value)
		Audio.play_sfx("ui_move", 1.0, -10.0)
