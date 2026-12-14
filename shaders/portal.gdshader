shader_type spatial;
render_mode unshaded, blend_mix, cull_disabled, depth_draw_never, shadows_disabled;

uniform vec3 color_a : source_color = vec3(0.1, 0.9, 0.85);
uniform vec3 color_b : source_color = vec3(1.0, 0.78, 0.3);
uniform vec3 color_c : source_color = vec3(0.95, 0.98, 1.0);
uniform float energy = 0.25;
uniform float spin_speed = 1.0;

void fragment() {
	vec2 p = UV * 2.0 - 1.0;
	float r = length(p);
	if (r > 0.985) {
		discard;
	}
	float a = atan(p.y, p.x);
	float t = TIME * spin_speed;
	float swirl = sin(r * 15.0 - t * 3.4 + a * 3.0 + energy * 3.0);
	float swirl2 = sin(r * 7.5 + t * 1.7 - a * 5.0 + 1.3);
	float swirl3 = sin(r * 26.0 - t * 5.2 + a * 7.0);
	float v = 0.5 + 0.28 * swirl + 0.16 * swirl2 + 0.08 * swirl3;
	vec3 col = mix(color_a, color_b, smoothstep(0.15, 0.85, v));
	col = mix(col, color_c, smoothstep(0.62, 0.96, v) * 0.75);
	float edge = smoothstep(1.0, 0.78, r);
	float core = pow(1.0 - r, 0.45);
	float lum = (0.28 + 1.0 * energy) * (0.72 + 0.45 * core) * (0.82 + 0.33 * v);
	ALBEDO = col * lum;
	ALPHA = edge * clamp(0.42 + 0.58 * energy, 0.0, 1.0);
}
