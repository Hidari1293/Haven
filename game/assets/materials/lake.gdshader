shader_type spatial;
render_mode cull_disabled;

uniform float daylight = 0.4;
varying vec3 water_position;

void vertex() {
	water_position = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
}

void fragment() {
	vec2 p = water_position.xz;
	float pattern = sin(p.x * 2.2 + p.y * 6.9 + TIME * 1.27) * 0.55;
	pattern += 0.29 * sin(-p.x * 3.4 + p.y * 9.3 - TIME * 1.65);
	float distance_fade = 1.0 - smoothstep(7.0, 86.0, length(VERTEX));
	float grazing = 1.0 - abs(dot(normalize(NORMAL), normalize(VIEW)));
	vec3 moon = mix(vec3(0.024, 0.058, 0.071), vec3(0.10, 0.26, 0.29), daylight);
	ALBEDO = moon * (0.88 + pattern * 0.14 * distance_fade + grazing * 0.25);
	EMISSION = vec3(0.04, 0.097, 0.12) * (0.34 + grazing * 0.42) * (0.40 + daylight * 0.60);
	ROUGHNESS = 0.27 + pattern * 0.07;
	SPECULAR = 0.49;
}
