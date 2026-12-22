shader_type spatial;
uniform int plate = 0;

float ink(vec2 p) {
	vec3 a = fract(p.xyx * vec3(0.1031, 0.11369, 0.13787));
	a += dot(a, a.yzx + 19.19);
	return fract((a.x + a.y) * a.z);
}

void fragment() {
	vec2 p = UV;
	float offset = float(plate) * 1.4;
	float paper = ink(floor(p * 500.0));
	vec3 sky = mix(vec3(0.75, 0.43, 0.21), vec3(0.88, 0.74, 0.49), p.y);
	if (plate == 1) {
		sky = mix(vec3(0.034, 0.105, 0.141), vec3(0.70, 0.68, 0.53), p.y);
	}
	float sun = length((p - vec2(0.29 + float(plate) * 0.20, 0.32)) * vec2(1.0, 1.38));
	vec3 c = mix(plate == 1 ? vec3(0.96, 0.81, 0.50) : vec3(0.72, 0.125, 0.046), sky, smoothstep(0.194, 0.2, sun));
	for (int i = 0; i < 5; i++) {
		float t = float(i);
		float x = p.x + offset + t * 0.72;
		float ridge = 0.47 + t * 0.106 + sin(x * 4.0) * 0.093 + sin(x * 14.0) * 0.021 + sin(x * 32.5) * 0.008 + paper * 0.012;
		vec3 tone = mix(vec3(0.31, 0.42, 0.39), vec3(0.013, 0.038, 0.044), sqrt(t * 0.25));
		c = mix(c, tone, smoothstep(ridge, ridge + 0.005, p.y));
	}
	ALBEDO = c * (0.93 + 0.13 * paper);
	ROUGHNESS = 0.96;
}
