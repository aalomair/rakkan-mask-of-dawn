class_name GameIcon
extends Control
## Small vector-drawn icons used by HUD and tally (no external textures, crisp at any size).

@export var kind := "fruit"
@export var color := Color("ffc857")
@export var accent := Color("ff8a2a")

const COL_FRUIT := Color("ff9a1f")
const COL_FRUIT_HI := Color("ffd75a")
const COL_LEAF := Color("3fb36a")
const COL_WOOD := Color("b97a45")
const COL_WOOD_D := Color("7a4a2a")
const COL_MASK := Color("14a6a6")
const COL_GOLD := Color("ffc857")
const COL_CREAM := Color("fff3da")
const COL_DARK := Color("0b1b2e")


func _init(icon_kind: String = "fruit", px: float = 34.0) -> void:
	kind = icon_kind
	custom_minimum_size = Vector2(px, px)
	size = Vector2(px, px)
	mouse_filter = Control.MOUSE_FILTER_IGNORE


func _ready() -> void:
	mouse_filter = Control.MOUSE_FILTER_IGNORE


func set_kind(k: String) -> void:
	kind = k
	queue_redraw()


func _draw() -> void:
	var s := minf(size.x, size.y)
	if s <= 0.0:
		return
	var c := Vector2(size.x * 0.5, size.y * 0.5)
	match kind:
		"fruit":
			# sunfruit: glowing orange orb with golden ridge and two leaves
			draw_circle(c + Vector2(0, s * 0.06), s * 0.36, Color(1.0, 0.55, 0.1, 0.22))
			draw_circle(c + Vector2(0, s * 0.05), s * 0.32, COL_FRUIT)
			draw_circle(c + Vector2(-s * 0.10, s * 0.0), s * 0.13, COL_FRUIT_HI)
			draw_arc(c + Vector2(0, s * 0.05), s * 0.25, 0.2, 2.7, 12, COL_FRUIT_HI, s * 0.055)
			draw_line(c + Vector2(0, -s * 0.25), c + Vector2(s * 0.02, -s * 0.36), COL_WOOD_D, s * 0.07)
			draw_colored_polygon(PackedVector2Array([c + Vector2(0, -s * 0.30), c + Vector2(-s * 0.28, -s * 0.44), c + Vector2(-s * 0.06, -s * 0.22)]), COL_LEAF)
			draw_colored_polygon(PackedVector2Array([c + Vector2(s * 0.03, -s * 0.31), c + Vector2(s * 0.30, -s * 0.42), c + Vector2(s * 0.10, -s * 0.20)]), COL_LEAF.darkened(0.12))
		"crate":
			var r := s * 0.34
			draw_rect(Rect2(c - Vector2(r, r), Vector2(r * 2, r * 2)), COL_WOOD)
			draw_rect(Rect2(c - Vector2(r, r), Vector2(r * 2, r * 2)), COL_WOOD_D, false, s * 0.055)
			draw_line(c - Vector2(r, -r), c + Vector2(r, r), COL_WOOD_D, s * 0.055)
			draw_line(c + Vector2(-r, -r), c + Vector2(r, r), COL_WOOD_D, s * 0.055)
			draw_circle(c, s * 0.12, COL_GOLD)
			draw_circle(c, s * 0.055, COL_FRUIT)
		"mask":
			var rx := s * 0.27
			var ry := s * 0.36
			draw_colored_polygon(PackedVector2Array([c + Vector2(s * 0.0, -ry), c + Vector2(-rx, -ry * 0.55), c + Vector2(-rx * 0.75, ry * 0.45), c + Vector2(0, ry), c + Vector2(rx * 0.75, ry * 0.45), c + Vector2(rx, -ry * 0.55)]), COL_MASK)
			draw_colored_polygon(PackedVector2Array([c + Vector2(0, -ry), c + Vector2(-rx, -ry * 0.55), c + Vector2(-rx * 0.78, -ry * 0.25), c + Vector2(0, -ry * 0.5), c + Vector2(rx * 0.78, -ry * 0.25), c + Vector2(rx, -ry * 0.55)]), COL_GOLD)
			draw_circle(c + Vector2(-s * 0.11, -s * 0.02), s * 0.075, COL_DARK)
			draw_circle(c + Vector2(s * 0.11, -s * 0.02), s * 0.075, COL_DARK)
			draw_circle(c + Vector2(-s * 0.10, -s * 0.02), s * 0.032, Color("7df7ff"))
			draw_circle(c + Vector2(s * 0.12, -s * 0.02), s * 0.032, Color("7df7ff"))
			draw_rect(Rect2(c + Vector2(-s * 0.14, s * 0.13), Vector2(s * 0.28, s * 0.09)), COL_CREAM)
			draw_line(c + Vector2(0, -s * 0.31), c + Vector2(0, -s * 0.40), COL_GOLD, s * 0.06)
			draw_line(c + Vector2(-s * 0.12, -s * 0.34), c + Vector2(-s * 0.22, -s * 0.42), COL_GOLD, s * 0.05)
			draw_line(c + Vector2(s * 0.12, -s * 0.34), c + Vector2(s * 0.22, -s * 0.42), COL_GOLD, s * 0.05)
		"clock":
			draw_circle(c, s * 0.38, Color(1, 1, 1, 0.08))
			draw_arc(c, s * 0.35, 0.0, TAU, 32, COL_GOLD, s * 0.075)
			draw_line(c, c + Vector2(0, -s * 0.22), COL_CREAM, s * 0.065)
			draw_line(c, c + Vector2(s * 0.16, s * 0.06), COL_CREAM, s * 0.06)
			draw_circle(c, s * 0.05, COL_GOLD)
		"gem":
			draw_colored_polygon(PackedVector2Array([c + Vector2(0, -s * 0.42), c + Vector2(s * 0.30, -s * 0.08), c + Vector2(s * 0.16, s * 0.36), c + Vector2(0, s * 0.45), c + Vector2(-s * 0.16, s * 0.36), c + Vector2(-s * 0.30, -s * 0.08)]), Color("35efd2"))
			draw_colored_polygon(PackedVector2Array([c + Vector2(0, -s * 0.42), c + Vector2(-s * 0.30, -s * 0.08), c + Vector2(0, s * 0.06), c + Vector2(s * 0.30, -s * 0.08)]), Color("9dfff0"))
			draw_colored_polygon(PackedVector2Array([c + Vector2(-s * 0.30, -s * 0.08), c + Vector2(0, s * 0.06), c + Vector2(0, s * 0.45), c + Vector2(-s * 0.16, s * 0.36)]), Color("20bfa8"))
			draw_polyline(PackedVector2Array([c + Vector2(0, -s * 0.42), c + Vector2(s * 0.30, -s * 0.08), c + Vector2(s * 0.16, s * 0.36), c + Vector2(0, s * 0.45), c + Vector2(-s * 0.16, s * 0.36), c + Vector2(-s * 0.30, -s * 0.08), c + Vector2(0, -s * 0.42)]), COL_GOLD, s * 0.045)
		"life":
			# miniature Rakkan head icon
			draw_circle(c + Vector2(0, s * 0.05), s * 0.29, Color("c97b4a"))
			draw_colored_polygon(PackedVector2Array([c + Vector2(-s * 0.31, -s * 0.10), c + Vector2(-s * 0.15, -s * 0.42), c + Vector2(-s * 0.02, -s * 0.16), c + Vector2(s * 0.05, -s * 0.45), c + Vector2(s * 0.18, -s * 0.17), c + Vector2(s * 0.32, -s * 0.34), c + Vector2(s * 0.27, -s * 0.04)]), Color("2a1a15"))
			draw_rect(Rect2(c + Vector2(-s * 0.30, -s * 0.16), Vector2(s * 0.60, s * 0.10)), Color("f26b1d"))
			draw_circle(c + Vector2(-s * 0.10, s * 0.04), s * 0.07, COL_CREAM)
			draw_circle(c + Vector2(s * 0.10, s * 0.04), s * 0.07, COL_CREAM)
			draw_circle(c + Vector2(-s * 0.09, s * 0.05), s * 0.032, COLOR_GREEN)
			draw_circle(c + Vector2(s * 0.11, s * 0.05), s * 0.032, COLOR_GREEN)
			draw_rect(Rect2(c + Vector2(-s * 0.11, s * 0.17), Vector2(s * 0.22, s * 0.055)), COL_CREAM)
		"check":
			draw_circle(c, s * 0.36, Color(0.25, 0.9, 0.65, 0.22))
			draw_polyline(PackedVector2Array([c + Vector2(-s * 0.19, s * 0.01), c + Vector2(-s * 0.05, s * 0.16), c + Vector2(s * 0.21, -s * 0.15)]), Color("62f0b4"), s * 0.10, true)
		"cross":
			draw_circle(c, s * 0.36, Color(1.0, 0.35, 0.3, 0.18))
			draw_line(c + Vector2(-s * 0.17, -s * 0.17), c + Vector2(s * 0.17, s * 0.17), Color("ff7a6e"), s * 0.10, true)
			draw_line(c + Vector2(s * 0.17, -s * 0.17), c + Vector2(-s * 0.17, s * 0.17), Color("ff7a6e"), s * 0.10, true)
		_:
			draw_circle(c, s * 0.3, color)


const COLOR_GREEN := Color("1c8c86")
