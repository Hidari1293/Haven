shader_type sky;

uniform float daylight = 0.0;
uniform float twilight = 0.0;
uniform float cloud_cover = 0.0;

float lattice(vec2 p) {
	vec3 q = fract(p.xyx * vec3(0.1031, 0.1030, 0.0973));
	q += dot(q, q.yzx + 33.33);
	return fract((q.x + q.y) * q.z);
}

float mist(vec2 p) {
	vec2 i = floor(p);
	vec2 u = smoothstep(vec2(0.0), vec2(1.0), fract(p));
	return mix(mix(lattice(i), lattice(i + vec2(1, 0)), u.x),
	           mix(lattice(i + vec2(0, 1)), lattice(i + 1.0), u.x), u.y);
}

// Project the cloud deck from the direction vector, avoiding a longitude seam.
float cloud_bank(vec2 p) {
	mat2 turn = mat2(vec2(1.76, 1.09), vec2(-1.09, 1.76));
	float density = 0.0;
	float amplitude = 0.515;
	for (int i = 0; i < 5; i++) {
		density += amplitude * mist(p);
		p = turn * p + vec2(1.73, 11.4);
		amplitude *= 0.50;
	}
	return density;
}

void sky() {
	float height = max(0.0, EYEDIR.y);
	vec2 plane = EYEDIR.xz / (0.135 + height);
	float bank = cloud_bank(plane * vec2(1.46, 1.94) + vec2(28.1, 10.3));
	float streaks = mist(plane * vec2(2.8, 5.2) + bank * 1.5);
	float low = exp(-height * 7.6);
	float edge = smoothstep(0.36 - 0.18 * cloud_cover, 0.75, bank * 0.84 + streaks * 0.16);
	vec3 zenith = mix(vec3(0.002, 0.005, 0.016), vec3(0.075, 0.28, 0.66), daylight);
	vec3 horizon = mix(vec3(0.036, 0.054, 0.096), vec3(0.48, 0.64, 0.86), daylight);
	vec3 tone = mix(zenith, horizon, exp(-height * mix(5.6, 3.1, daylight)));
	tone += vec3(0.52, 0.112, 0.026) * twilight * exp(-height * 6.6);
	float scatter = mist(EYEDIR.xz * 3.8 + 41.0);
	tone += vec3(0.055, 0.016, 0.006) * (1.0 - daylight) * low * scatter;
	vec3 pools = mix(vec3(0.019, 0.022, 0.040), vec3(0.031, 0.072, 0.155), cloud_cover);
	vec3 cloud = mix(pools * (0.56 + low), vec3(0.77, 0.81, 0.89) * (1.0 - cloud_cover * 0.45), daylight);
	cloud += vec3(0.46, 0.155, 0.068) * twilight * (0.32 + low);
	cloud *= 0.49 + 0.48 * bank + 0.20 * streaks;
	COLOR = mix(tone, cloud, (0.64 + 0.28 * cloud_cover) * edge + 0.08 * cloud_cover);
}
