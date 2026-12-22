shader_type spatial;
render_mode unshaded;

void fragment() {
	vec2 p = UV;
	vec3 color = mix(vec3(0.025, 0.08, 0.13), vec3(0.40, 0.32, 0.31), smoothstep(0.05, 0.65, p.y));
	float sun = 1.0 - smoothstep(0.034, 0.039, length((p - vec2(0.68, 0.38)) * vec2(1.7, 1.0)));
	color += vec3(0.32, 0.22, 0.13) * sun;
	float far_ridge = 0.48 + 0.075 * sin(p.x * 12.0) + 0.04 * cos(p.x * 29.0);
	float near_ridge = 0.64 + 0.092 * sin(p.x * 8.0 + 1.0) + 0.054 * cos(p.x * 32.0);
	color = mix(color, vec3(0.055, 0.10, 0.145), smoothstep(far_ridge - 0.005, far_ridge, p.y));
	color = mix(color, vec3(0.02, 0.048, 0.065), smoothstep(near_ridge - 0.005, near_ridge, p.y));
	ALBEDO = color * 0.59;
}
