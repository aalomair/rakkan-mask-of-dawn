shader_type spatial;
render_mode unshaded, blend_add, cull_disabled, depth_draw_never, shadows_disabled;

uniform vec4 tint : source_color = vec4(1.0, 0.75, 0.35, 1.0);
uniform float progress = 0.0;
uniform float power = 1.0;

void fragment() {
	vec2 p = UV * 2.0 - 1.0;
	float d = length(p);
	float r = mix(0.08, 0.96, clamp(progress, 0.0, 1.0));
	float band = smoothstep(r - 0.16, r - 0.02, d) * (1.0 - smoothstep(r, r + 0.07, d));
	float inner = smoothstep(r - 0.42, r - 0.1, d) * (1.0 - smoothstep(r - 0.05, r, d)) * 0.25;
	float fade = 1.0 - clamp(progress, 0.0, 1.0);
	ALBEDO = tint.rgb * power;
	ALPHA = (band + inner) * fade * tint.a;
}
