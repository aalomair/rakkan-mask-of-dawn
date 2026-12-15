shader_type canvas_item;

// Slow diagonal light sweep across the painted title lockup.
uniform vec3 shine : source_color = vec3(1.0, 0.95, 0.78);
uniform float sweep_speed = 0.14;
uniform float band_width = 0.14;

void fragment() {
	vec4 tex = texture(TEXTURE, UV);
	float phase = fract(TIME * sweep_speed) * 1.45 - 0.2;
	float band = smoothstep(band_width, 0.0, abs((UV.x + UV.y * 0.32) - phase));
	vec3 lit = tex.rgb + shine * band * 0.55 * tex.a;
	COLOR = vec4(lit, tex.a) * COLOR;
}
