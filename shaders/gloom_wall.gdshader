shader_type spatial;
render_mode unshaded, cull_back;

uniform vec3 base_color : source_color = vec3(0.055, 0.02, 0.11);
uniform vec3 vein_color : source_color = vec3(0.72, 0.25, 1.0);
uniform vec3 hot_color : source_color = vec3(1.0, 0.45, 0.18);
uniform float speed = 1.0;
uniform float dissolve = 0.0;

varying vec3 local_pos;
varying vec3 local_normal;

void vertex() {
	local_pos = VERTEX;
	local_normal = NORMAL;
	float wob = sin(VERTEX.y * 2.3 + TIME * 1.9) * 0.07 + sin(VERTEX.x * 1.7 + TIME * 1.4) * 0.06 + sin(VERTEX.z * 2.0 - TIME * 1.1) * 0.05;
	VERTEX += NORMAL * wob;
}

void fragment() {
	vec3 p = local_pos * 2.7;
	float t = TIME * speed;
	float n1 = sin(p.x * 1.25 + sin(p.y * 1.6 + t) * 1.5 + t);
	float n2 = sin(p.z * 1.35 - sin(p.y * 1.1 - t * 0.8) * 1.3 - t * 0.7);
	float n3 = sin(p.y * 2.2 + p.x * 0.6 - t * 1.6) * sin(p.z * 2.0 + t * 1.2);
	float v = n1 * n2 * 0.7 + n3 * 0.3;
	float vein = smoothstep(0.42, 0.86, abs(v));
	float vein2 = smoothstep(0.72, 0.95, abs(v));
	float pulse = 0.62 + 0.38 * sin(t * 2.6 + p.y * 2.2);
	vec3 col = mix(base_color, vein_color, vein * pulse);
	col = mix(col, hot_color, vein2 * pulse * 0.55);
	// soft rim light facing the viewer
	vec3 view_dir = normalize(VIEW);
	float ndv = clamp(abs(dot(normalize(NORMAL), view_dir)), 0.0, 1.0);
	float rim = pow(1.0 - ndv, 2.2);
	col += vec3(0.42, 0.16, 0.72) * rim * 0.92;
	// dissolve when the Nitro Switch is thrown
	float dn = sin(p.x * 2.3 + t * 2.0) * sin(p.y * 2.7 - t * 1.4) * sin(p.z * 2.1 + t * 1.8);
	float cut = smoothstep(dissolve * 1.35 - 0.35, dissolve * 1.35 + 0.05, dn * 0.5 + 0.5);
	if (cut > 0.98 && dissolve > 0.01) {
		discard;
	}
	col += vec3(1.0, 0.8, 0.4) * cut * dissolve * 0.9;
	ALBEDO = col;
}
