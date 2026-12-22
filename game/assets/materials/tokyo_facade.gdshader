shader_type spatial;
render_mode diffuse_lambert, specular_disabled;

// One shared material. Bay counts and floor heights follow each physical shell,
// including its side walls. The actual balcony slabs use the same pitch.
uniform float daylight = 0.0;
instance uniform vec4 envelope = vec4(3.0, 8.0, 3.0, 0.45);
instance uniform vec4 finish = vec4(0.1, 0.1, 0.1, 0.0);
varying vec3 wall;
varying vec3 axis;
varying vec3 location;

void vertex() {
	wall = VERTEX;
	axis = NORMAL;
	location = MODEL_MATRIX[3].xyz;
}

vec3 hash3(vec2 p) {
	vec3 q = fract(p.xyx * vec3(0.1031, 0.1030, 0.0973));
	q += dot(q, q.yzx + 33.33);
	return fract((q.xxy + q.yzz) * q.zyx);
}

float cover(float x, float half_width, float aa) {
	return 1.0 - smoothstep(half_width - aa, half_width + aa, abs(x));
}

void fragment() {
	float range = length(location.xz);
	float haze = smoothstep(15.0, 130.0, range);
	float night = 1.0 - daylight;
	float side = abs(axis.x);
	float span = mix(envelope.x, envelope.z, side);
	float x = mix(wall.x, wall.z, side);
	float down = envelope.y * 0.5 - wall.y;
	vec2 seed = floor(location.xz * 17.0) + side * 17.0;
	vec3 block = hash3(seed);
	bool office = finish.w == 1.0;
	bool flats = finish.w == 2.0;
	bool ribbon = finish.w == 3.0;
	float bays = max(3.0, round(span / mix(0.27, 0.48, block.x)));
	float pitch = envelope.w;
	vec2 grid = vec2((x / span + 0.5) * bays, down / pitch);
	vec2 cell = floor(grid);
	vec2 uv = fract(grid) - 0.5;
	vec2 aa = clamp(fwidth(grid) * 0.56, vec2(0.007), vec2(0.7));
	vec3 pane = hash3(cell + seed);
	vec3 row = hash3(vec2(cell.y, 45.0) + seed);
	vec3 pair = hash3(vec2(floor(cell.x * 0.5), cell.y) + seed + 18.0);
	float v = (location.y + wall.y + 8.5);
	float sunlit = 0.67 + 0.33 * smoothstep(0.0, 6.0, v);
	float bay = office ? 0.421 : (ribbon ? 0.345 : (flats ? 0.29 : 0.208 + block.y * 0.065));
	float height = office ? 0.249 : (flats ? 0.256 : 0.18);
	float housing = (1.0 - step(0.5, abs(axis.y))) * step(0.22, v) * step(0.10, down);
	float glass = cover(uv.x, bay, aa.x) * cover(uv.y, height, aa.y) * housing;
	float frame = cover(uv.x, bay + 0.055, aa.x) * cover(uv.y, height + 0.05, aa.y) * housing;
	float seam = cover(uv.y + 0.41, 0.040, aa.y);
	// Night light from the cool skyline, warmer towards the street and the tower.
	vec3 indirect = vec3(0.003, 0.006, 0.012) * (0.30 + 0.70 * sunlit);
	indirect += vec3(0.063, 0.026, 0.009) * exp(-v * 0.84) * (0.25 + 0.75 * block.z);
	indirect += vec3(0.027, 0.009, 0.002) * exp(-0.18 * distance(location.xz + wall.xz, vec2(4.38, -34.0)));
	float relief = (1.0 - 0.44 * side) * (0.91 + 0.09 * row.x) * (1.0 - seam * 0.43);
	float wash = mix(0.44, 1.0, daylight);
	vec3 body = finish.rgb * mix(1.0, 0.36, frame) * wash * sunlit;
	vec3 bounce = indirect * mix(1.0, 0.50, frame);
	// Angle-dependent sky reflections and glimpses of ceiling, blinds and jambs.
	vec3 ray = normalize(CAMERA_POSITION_WORLD - location - wall);
	float reflection = smoothstep(-0.25, 0.28, -ray.y + 0.09 * (pane.b - 0.5));
	vec3 mirror = mix(vec3(0.008, 0.014, 0.026), vec3(0.060, 0.107, 0.173), reflection);
	body = mix(body, mirror * (0.55 + 0.55 * pane.r), glass);
	bounce = mix(bounce, mirror * (0.18 + 0.75 * daylight) * (0.62 + 0.55 * pane.g), glass);
	vec2 back = uv + vec2(mix(-ray.x, -ray.z, side), ray.y) * 0.23;
	float blind = smoothstep(-0.22, 0.36, back.y + (pane.g - 0.50) * 0.64);
	float sash = cover(uv.x, 0.024, aa.x) * (1.0 - smoothstep(0.11, 0.34, aa.x));
	float recess = 0.55 + 0.45 * cover(back.x, bay, aa.x);
	float brightness = mix(0.92, 0.32, blind) * (1.0 - 0.85 * sash) * recess;
	brightness += 0.33 * cover(back.y + 0.07, 0.045, aa.y) * pane.g;
	// Some units have a curtain drawn part way across one pane.
	float curtain = smoothstep(0.32, 0.60, pair.r) * smoothstep(0.0, 0.08, back.x + pane.b * 0.4 - 0.2);
	brightness *= 1.0 - 0.72 * curtain;
	// Offices light whole stretches of a floor. Apartments vary individually.
	float occupied = office ? 0.52 * row.g + 0.26 * pair.x + 0.22 * pane.r : 0.73 * pane.r + 0.27 * pair.x;
	float lit = smoothstep(0.47, 0.53, occupied - 0.17 * block.y);
	float warmth = office ? 0.65 * row.b + 0.23 * pane.b : 0.45 * pair.g + 0.55 * pane.b;
	vec3 light = mix(vec3(0.42, 0.72, 1.0), vec3(1.0, 0.93, 0.76), smoothstep(0.1, 0.57, warmth));
	light = mix(light, vec3(1.0, 0.41, 0.13), smoothstep(0.52, 0.87, warmth));
	float energy = (0.086 + 2.52 * pane.g * pane.g + 0.32 * row.x) * (0.65 + 0.58 * block.z);
	float electric = energy * lit * (0.035 + 0.965 * night * night);
	float spill = exp(-dot(uv, uv) * 6.0) * housing * (1.0 - glass) * 0.056;
	ALBEDO = body * relief;
	EMISSION = bounce * relief + light * electric * (glass * brightness + spill) * (1.0 - 0.57 * haze);
	EMISSION += mix(vec3(0.018, 0.031, 0.056), vec3(0.184, 0.235, 0.30), daylight) * haze;
	ROUGHNESS = mix(0.93, 0.35, glass);
}
