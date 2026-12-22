shader_type spatial;
render_mode diffuse_lambert;

uniform float wetness = 0.0;
uniform float daylight = 0.0;
varying vec2 street;

void vertex() {
	street = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xz;
}

float hash(vec2 id) {
	vec3 p = fract(id.xyx * vec3(0.1031, 0.11369, 0.13787));
	p += dot(p, p.yzx + 19.19);
	return fract((p.x + p.y) * p.z);
}

void fragment() {
	float grain = hash(floor(street * vec2(21.0, 47.0)));
	float film = wetness * (0.50 + grain * 0.50);
	vec2 ray = street - CAMERA_POSITION_WORLD.xz;
	// Street lamps lie 0.81 above the asphalt. The reflected image intersects
	// the road a little closer than the lamp, depending on the viewing angle.
	vec2 reflected = street + ray * (0.81 / max(0.5, CAMERA_POSITION_WORLD.y + 8.6));
	vec2 lamp = vec2(round(reflected.x / 3.64) * 3.64, -13.32);
	float skip = step(2.0, abs(lamp.x - 4.5));
	vec2 delta = reflected - lamp + (grain - 0.5) * vec2(0.14, 0.41);
	vec2 along = normalize(ray + vec2(0.001));
	vec2 axis = vec2(dot(delta, along), dot(delta, vec2(-along.y, along.x)));
	float mirror = exp(-length(axis * vec2(2.21, 8.0))) * skip;
	ALBEDO = vec3(0.048, 0.056, 0.072) * (0.79 + 0.32 * grain - 0.42 * film);
	ROUGHNESS = 0.94 - 0.75 * film;
	EMISSION = vec3(0.006, 0.009, 0.017) * (0.65 + 1.4 * film);
	EMISSION += vec3(1.0, 0.58, 0.23) * mirror * film * (1.0 - daylight);
}
