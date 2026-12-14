shader_type spatial;
render_mode unshaded, blend_add, cull_disabled, depth_draw_never, shadows_disabled;

uniform vec4 tint_a : source_color = vec4(0.2, 0.94, 0.9, 1.0);
uniform vec4 tint_b : source_color = vec4(1.0, 0.66, 0.24, 1.0);
uniform float power = 1.0;

void fragment() {
	float s = sin(UV.x * 54.0 + UV.y * 22.0 - TIME * 30.0);
	float s2 = sin(UV.x * 23.0 - TIME * 16.0 + UV.y * 11.0);
	float s3 = sin(UV.y * 9.0 + TIME * 8.0);
	float bands = smoothstep(0.2, 0.92, s * 0.6 + 0.5) * (0.5 + 0.5 * s2 * 0.8 + 0.2 * s3);
	bands = clamp(bands, 0.0, 1.0);
	vec3 col = mix(tint_a.rgb, tint_b.rgb, s2 * 0.5 + 0.5);
	ALBEDO = col * (1.2 + 1.4 * bands) * power;
	ALPHA = (0.12 + 0.88 * bands) * power;
}
