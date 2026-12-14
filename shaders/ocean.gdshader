shader_type spatial;
render_mode unshaded, cull_disabled, depth_draw_opaque;

uniform vec3 deep_color : source_color = vec3(0.015, 0.27, 0.43);
uniform vec3 shallow_color : source_color = vec3(0.04, 0.62, 0.68);
uniform vec3 foam_color : source_color = vec3(0.9, 1.0, 0.95);
uniform float wave_speed = 0.85;
uniform float wave_height = 0.11;
uniform vec3 horizon_color : source_color = vec3(0.96, 0.82, 0.62);

varying vec3 world_pos;

void vertex() {
	vec3 w = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
	float t = TIME * wave_speed;
	float h = sin(w.x * 0.31 + t * 1.25) * 0.5 + sin(w.z * 0.27 - t * 1.05) * 0.35 + sin((w.x + w.z) * 0.57 + t * 1.8) * 0.15;
	VERTEX.y += h * wave_height;
	world_pos = w;
}

void fragment() {
	float t = TIME * wave_speed;
	vec3 w = world_pos;
	float n1 = sin(w.x * 0.52 + t * 1.4 + sin(w.z * 0.19) * 1.3);
	float n2 = sin(w.z * 0.70 - t * 1.1 + sin(w.x * 0.16) * 1.6);
	float n3 = sin((w.x + w.z) * 0.30 + t * 0.7);
	float wave = (n1 + n2 + n3) / 3.0;
	vec3 col = mix(deep_color, shallow_color, smoothstep(-0.4, 0.55, wave));
	float foam = smoothstep(0.70, 0.92, wave * 0.5 + 0.5 + 0.2 * sin((w.x - w.z) * 1.55 + t * 2.0));
	float streak = smoothstep(0.84, 0.99, sin(w.x * 0.12 + w.z * 0.35 + t * 0.85) * 0.5 + 0.5) * smoothstep(0.15, 0.6, n1 * 0.5 + 0.5);
	col = mix(col, foam_color, clamp(foam * 0.62 + streak * 0.35, 0.0, 1.0));
	// Blend distant water into the horizon haze so the sea meets the sky softly.
	vec3 cam_pos = INV_VIEW_MATRIX[3].xyz;
	float dist = length(world_pos - cam_pos);
	col = mix(col, horizon_color, smoothstep(48.0, 155.0, dist));
	ALBEDO = col;
}
