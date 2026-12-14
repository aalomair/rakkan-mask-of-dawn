class_name PostFX
extends CanvasLayer
## Screen-space mood layer that sits above the 3D world and below the HUD/menus.

var rect: ColorRect
var mat: ShaderMaterial


func _init() -> void:
	layer = 2
	rect = ColorRect.new()
	rect.name = "PostRect"
	rect.mouse_filter = Control.MOUSE_FILTER_IGNORE
	rect.color = Color(1, 1, 1, 1)
	rect.set_anchors_preset(Control.PRESET_FULL_RECT)
	mat = ShaderMaterial.new()
	mat.shader = preload("res://shaders/post_fx.gdshader")
	rect.material = mat
	add_child(rect)


func _ready() -> void:
	_apply()


func _apply() -> void:
	for p in get_property_list():
		if p.usage & PROPERTY_USAGE_SCRIPT_VARIABLE and p.name.begins_with("p_"):
			var key: String = p.name.substr(2)
			if mat.shader.code.find(key) != -1:
				mat.set_shader_parameter(key, get(p.name))


# Overlay parameters mirrored to the shader (kept as script vars so _apply can sync them).
var p_tint := Color(1.0, 0.90, 0.78)
var p_tint_strength := 0.05
var p_vignette_color := Color(0.02, 0.06, 0.13)
var p_vignette_strength := 0.42
var p_vignette_inner := 0.36
var p_vignette_outer := 0.98
var p_edge_color := Color(1.0, 0.74, 0.30)
var p_edge_strength := 0.0
var p_edge_boost := 0.55
var p_grain := 0.022


func set_style(tint: Color, tint_strength: float, vig: float, grain: float, edge: Color, edge_strength: float, edge_pulse: float = 0.55, vig_color: Color = Color(0.02, 0.06, 0.13)) -> void:
	if mat == null:
		return
	mat.set_shader_parameter("tint", tint)
	mat.set_shader_parameter("tint_strength", tint_strength)
	mat.set_shader_parameter("vignette_color", vig_color)
	mat.set_shader_parameter("vignette_strength", vig)
	mat.set_shader_parameter("grain", grain)
	mat.set_shader_parameter("edge_color", edge)
	mat.set_shader_parameter("edge_strength", edge_strength)
	mat.set_shader_parameter("edge_boost", edge_pulse)
