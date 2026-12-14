shader_type spatial;
render_mode unshaded, blend_mix, cull_disabled, depth_draw_never, shadows_disabled;

uniform float opacity = 0.58;

void fragment() {
	vec2 p = UV * 2.0 - 1.0;
	float d = length(p);
	float falloff = smoothstep(1.0, 0.15, d);
	falloff = pow(falloff, 1.35);
	ALBEDO = vec3(0.01, 0.03, 0.06);
	ALPHA = falloff * opacity;
}
