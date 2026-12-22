shader_type spatial;
render_mode cull_disabled;

void fragment() {
	vec2 p = UV * 2.0 - 1.0;
	float angle = atan(p.y, p.x);
	float shape = length(p) / (0.885 + 0.054 * sin(angle * 3.0 + 0.6) + 0.029 * cos(angle * 5.0 - 0.8));
	if (shape > 1.0) {
		discard;
	}
	float offset = sin(p.x * 3.7) * 0.26;
	float line = abs(length(vec2(p.x * 0.85, (p.y - offset) * 1.09)) - 0.68);
	float border = 1.0 - smoothstep(0.010, 0.020, line);
	float accent = 1.0 - smoothstep(0.25, 0.27, length((p - vec2(0.32, 0.28)) * vec2(1.1, 1.45)));
	vec3 dye = mix(vec3(0.75, 0.67, 0.55), vec3(0.58, 0.37, 0.13), accent * 0.66);
	dye = mix(dye, vec3(0.21, 0.14, 0.09), border * 0.87);
	float antialias = 1.0 - smoothstep(0.8, 2.4, max(fwidth(p.x), fwidth(p.y)) * 350.0);
	float pile = sin(p.x * 350.0) * sin(p.y * 378.0) * antialias;
	ALBEDO = dye * (0.97 + 0.042 * pile);
	ROUGHNESS = 0.98;
	SPECULAR = 0.22;
}
