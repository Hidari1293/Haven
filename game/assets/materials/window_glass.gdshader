shader_type spatial;
render_mode unshaded, cull_disabled, depth_draw_never, shadows_disabled, fog_disabled;

uniform sampler2D room_view : source_color, filter_linear, repeat_disable;
uniform sampler2D outside : hint_screen_texture, filter_linear_mipmap, repeat_disable;
uniform float wetness = 0.0;
uniform float daylight = 0.0;
instance uniform float pane_seed = 0.0;
varying vec2 pane;

void vertex() {
	// Keep water fixed to the sliding glass. Adjacent panes use different seeds.
	pane = vec2(VERTEX.x + pane_seed, -VERTEX.y);
}

vec3 seeds(vec2 id) {
	vec3 p = fract(id.xyx * vec3(0.1031, 0.11369, 0.13787));
	p += dot(p, p.yzx + 19.19);
	return fract((p.xxy + p.yzz) * p.zyx);
}

// xy is the radial lens slope, z its coverage, w the narrow wetted path.
vec4 lens(vec2 v, float width, float density) {
	float d = length(v);
	float mask = density * (1.0 - smoothstep(1.0 - width, 1.0 + width, d));
	return vec4(v * mask, mask, 0.0);
}

vec4 beads(vec2 p, float frequency, float pixel, float t) {
	vec2 grid = p * frequency;
	vec3 h = seeds(floor(grid));
	float phase = fract(h.x * 7.3 + t * (0.037 + 0.065 * h.z));
	float growth = smoothstep(0.0, 0.12, phase) * (1.0 - smoothstep(0.80, 1.0, phase));
	float radius = 0.047 + 0.126 * h.z * h.z;
	vec2 v = (fract(grid) - 0.21 - h.xy * 0.58) / radius;
	v.y *= 0.92 - 0.19 * h.z;
	float footprint = frequency * pixel / radius;
	float visible = smoothstep(h.y - 0.12, h.y + 0.12, wetness) * growth;
	return lens(v, clamp(footprint * 0.5, 0.09, 0.9), visible * (1.0 - smoothstep(1.2, 3.6, footprint)));
}

vec4 rivulet(vec2 p, float freq, float pixel, float t) {
	float x = p.x * freq;
	vec3 row = seeds(vec2(floor(x), 82.1));
	float flow = t * (0.07 + row.x * 0.35) + row.y * 137.3;
	flow += 0.088 * sin(flow * 5.73) + 0.021 * sin(flow * 17.0);
	vec2 grid = vec2(x, p.y * freq * 0.085 - flow);
	vec3 h = seeds(floor(grid) + 13.45);
	float track = sin(p.y * 42.0 + h.x * 21.0) * 0.021 + sin(p.y * 13.0 + h.x * 6.0) * 0.053;
	vec2 d = fract(grid) - vec2(0.28 + h.x * 0.44 + track, 0.84);
	float r = 0.044 + 0.062 * h.z;
	float aa = freq * pixel;
	float present = smoothstep(h.y * 1.08 - 0.06, h.y * 1.08 + 0.14, wetness);
	vec4 drop = lens(d * vec2(1.0, 8.8) / r, clamp(aa * 0.5 / r, 0.07, 0.90), present);
	float tail = smoothstep(-0.74, -0.10, d.y) * (1.0 - smoothstep(-0.012, 0.0, d.y));
	float residue = 0.42 + 0.15 * sin(p.y * 210.0 + h.z * 13.0) + 0.23 * sin(p.y * 135.0);
	drop.w = tail * present * (1.0 - smoothstep(0.0, r * residue + aa, abs(d.x))) * r / max(r, aa);
	drop.x += drop.w * sign(d.x) * 0.34;
	return drop;
}

void fragment() {
	vec2 uv = SCREEN_UV;
	float grazing = pow(1.0 - abs(dot(normalize(NORMAL), normalize(VIEW))), 4.0);
	float reflection = (0.066 + 0.21 * grazing) * (1.0 - 0.66 * daylight);
	vec2 reflected_uv = vec2(1.0 - uv.x, uv.y);
	vec3 mirror = texture(room_view, reflected_uv).rgb;
	vec3 energy = mirror * reflection;
	float opacity = reflection * 0.63 + 0.016;
	energy += vec3(0.012, 0.035, 0.065) * 0.018;
	if (wetness > 0.001) {
		float pixel = max(length(dFdx(pane)), length(dFdy(pane)));
		vec4 water = beads(pane, 24.5, pixel, TIME);
		water += beads(pane + 11.0, 61.0, pixel, TIME);
		water += rivulet(pane, 13.5, pixel, TIME);
		water += rivulet(pane + 4.19, 21.0, pixel, TIME * 0.47);
		float wet = smoothstep(0.0, 0.14, wetness);
		float cover = clamp(water.z + water.w * 0.63, 0.0, 1.0) * wet;
		float thickness = clamp(0.0017 / pixel, 0.045, 1.15);
		vec2 refract_uv = uv - water.xy * vec2(0.027, 0.048) * thickness;
		vec3 through = textureLod(outside, refract_uv, 0.48 + thickness * 0.95).rgb;
		float glint = pow(max(0.0, dot(water.xy, vec2(-0.38, 0.925))), 5.0);
		float haze = (0.060 + 0.046 * thickness) * wetness;
		vec3 mist = textureLod(outside, uv, 2.85 + thickness).rgb + vec3(0.006, 0.013, 0.025);
		energy += mist * haze;
		energy += (through * 0.83 + vec3(0.020, 0.041, 0.068)) * cover;
		energy += vec3(0.70, 0.86, 1.0) * min(glint, 1.0) * cover * 1.20;
		opacity += haze + cover * 0.82;
	}
	ALPHA = min(1.0, opacity);
	ALBEDO = energy / max(0.001, ALPHA);
}
