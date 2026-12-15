shader_type spatial;
render_mode unshaded, cull_disabled, depth_draw_never, blend_mix;

// Animated surf film floating on the water channel beside the banks.
// Rides the same wave function as shaders/ocean.gdshader (offset along the
// quad's local normal, which points up) so it never clips through crests.
// One MultiMesh covers the whole stage in a single draw call.
uniform vec3 foam_color : source_color = vec3(0.93, 0.99, 1.0);
uniform float opacity = 0.85;
uniform float wave_speed = 0.85;
uniform float wave_height = 0.11;
varying vec3 wpos;

void vertex() {
	vec3 w = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
	float t = TIME * wave_speed;
	float h = sin(w.x * 0.31 + t * 1.25) * 0.5 + sin(w.z * 0.27 - t * 1.05) * 0.35 + sin((w.x + w.z) * 0.57 + t * 1.8) * 0.15;
	VERTEX.z += h * wave_height;
	wpos = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
}

void fragment() {
	// UV.x runs across the strip (shore -> open water); UV.y runs along the
	// 4 m tile. Whole TAU cycles keep the pattern seamless across tiles.
	float across = UV.x;
	float along = UV.y;
	float t = TIME * wave_speed;
	float roll = sin(along * TAU * 3.0 - t * 2.2 + sin(across * PI) * 2.0 + sin(along * TAU + t * 0.6) * 1.25 + wpos.x * 0.4 + wpos.z * 0.3);
	float lace = sin(along * TAU * 8.0 - t * 1.5 + across * 6.0 + sin(along * TAU * 2.0) * 1.4);
	float breath = smoothstep(0.30, 0.86, roll * 0.5 + 0.5);
	float core = smoothstep(0.38, 0.88, sin(along * TAU * 2.0 - t * 2.6 + sin(along * TAU * 3.0) * 0.8 + wpos.z * 0.5) * 0.5 + 0.5);
	float body = breath * (0.62 + 0.38 * (lace * 0.5 + 0.5));
	float edge = smoothstep(0.0, 0.20, across) * smoothstep(1.0, 0.74, across);
	ALBEDO = foam_color;
	ALPHA = clamp(body + core * 0.30, 0.0, 1.0) * edge * opacity;
}
