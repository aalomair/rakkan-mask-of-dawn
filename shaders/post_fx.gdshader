shader_type canvas_item;
render_mode unshaded;
// Final-frame mood overlay: warm grade, cinematic vignette, grain and a pulsing edge glow.
uniform vec4 tint : source_color = vec4(1.0, 0.90, 0.78, 1.0);
uniform float tint_strength = 0.05;
uniform vec4 vignette_color : source_color = vec4(0.02, 0.06, 0.13, 1.0);
uniform float vignette_strength = 0.42;
uniform float vignette_inner = 0.36;
uniform float vignette_outer = 0.98;
uniform vec4 edge_color : source_color = vec4(1.0, 0.74, 0.30, 1.0);
uniform float edge_strength = 0.0;
uniform float edge_boost = 0.55;
uniform float grain = 0.022;

float hash21(vec2 p) {
	return fract(sin(dot(p, vec2(127.1, 311.7))) * 43758.5453);
}

void fragment() {
	vec2 p = (UV - 0.5) * vec2(1.16, 1.0);
	float d = length(p);
	float vig = smoothstep(vignette_inner, vignette_outer, d);
	float edge = smoothstep(vignette_inner + 0.08, vignette_outer + 0.14, d) * edge_strength * edge_boost;
	vec3 col = mix(tint.rgb, vignette_color.rgb, clamp(vig * 1.35, 0.0, 1.0));
	col = mix(col, edge_color.rgb, clamp(edge * 1.4, 0.0, 1.0));
	float g = (hash21(FRAGCOORD.xy + vec2(TIME * 61.0, TIME * 19.0)) - 0.5) * grain;
	col = clamp(col + g, 0.0, 1.0);
	float a = clamp(vig * vignette_strength + tint_strength * (1.0 - vig * 0.55) + edge * 0.62, 0.0, 0.92);
	COLOR = vec4(col, a);
}
