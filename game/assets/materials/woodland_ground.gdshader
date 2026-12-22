shader_type spatial;

varying vec3 ground_position;

void vertex() {
	ground_position = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
}

void fragment() {
	vec2 p = ground_position.xz;
	float trail = 1.0 - smoothstep(0.91, 1.52, abs(p.x - sin(p.y * 0.19) * 0.83));
	float variation = sin(p.x * 4.8 + p.y * 2.1) * cos(p.y * 5.3 - p.x * 2.7);
	float flecks = fract(sin(dot(floor(p * 28.0), vec2(12.99, 78.23))) * 43758.54);
	vec3 soil = mix(vec3(0.18, 0.15, 0.071), vec3(0.31, 0.215, 0.109), trail);
	ALBEDO = soil * (0.86 + variation * 0.12 + flecks * 0.23);
	ROUGHNESS = 0.94;
}
