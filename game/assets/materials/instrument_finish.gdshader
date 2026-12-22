shader_type spatial;

// Nickel hardware, black lacquer, walnut shells, maple fingerboard and drum rug.
uniform int finish = 0;
varying vec3 point;

void vertex() {
	point = VERTEX;
}

float fleck(vec2 xy) {
	vec3 p = fract(xy.xyx * vec3(0.1031, 0.11369, 0.13787));
	p += dot(p, p.yzx + 19.19);
	return fract((p.x + p.y) * p.z);
}

float grain(vec2 p) {
	vec2 q = floor(p);
	vec2 t = smoothstep(vec2(0.0), vec2(1.0), fract(p));
	return mix(mix(fleck(q), fleck(q + vec2(1, 0)), t.x),
	           mix(fleck(q + vec2(0, 1)), fleck(q + vec2(1)), t.x), t.y);
}

void fragment() {
	if (finish < 3) {
		// Broad grazing highlights keep the thin curved rims readable at a distance.
		vec3 r = mat3(INV_VIEW_MATRIX) * reflect(-VIEW, NORMAL);
		float fresnel = pow(1.0 - clamp(dot(NORMAL, VIEW), 0.0, 1.0), 3.0);
		float strip = smoothstep(0.64, 0.98, abs(r.x * 0.82 + r.z * 0.57));
		vec3 sheen = vec3(0.15, 0.21, 0.29) * smoothstep(-0.12, 0.13, r.y) * strip;
		sheen += vec3(0.58, 0.34, 0.15) * exp(-abs(r.y - 0.44) * 12.0) * (0.45 + 0.55 * r.z);
		if (finish == 0) {
			ALBEDO = vec3(0.68, 0.67, 0.62);
			METALLIC = 0.74;
			ROUGHNESS = 0.21;
			EMISSION = sheen * 0.74 + 0.014;
		} else {
			float figure = grain(point.xy * vec2(96.0, 18.0) + point.z * 71.0);
			ALBEDO = finish == 1 ? vec3(0.013, 0.016, 0.021) : vec3(0.274, 0.056, 0.026) * (0.58 + figure * 0.75);
			METALLIC = 0.12;
			CLEARCOAT = 0.9;
			CLEARCOAT_ROUGHNESS = 0.16;
			ROUGHNESS = 0.25;
			EMISSION = sheen * (0.055 + 0.47 * fresnel);
		}
	} else if (finish == 3) {
		float fiber = grain(vec2(point.x * 357.0 + sin(point.y * 22.0), point.y * 15.0));
		ALBEDO = vec3(0.75, 0.482, 0.202) * (0.85 + 0.31 * fiber);
		ROUGHNESS = 0.41;
	} else {
		vec2 p = point.xz;
		float edge = min(1.01 - abs(p.x), 0.87 - abs(p.y));
		float band = smoothstep(0.038, 0.043, edge) - smoothstep(0.128, 0.133, edge);
		float thread = abs(edge - 0.085);
		float weave = grain(p * 220.0);
		float diamond = abs(fract((p.x + p.y) * 6.0) - 0.5) + abs(fract((p.x - p.y) * 6.0) - 0.5);
		float pattern = smoothstep(0.32, 0.39, diamond) - smoothstep(0.48, 0.55, diamond);
		vec3 cloth = mix(vec3(0.074, 0.056, 0.049), vec3(0.28, 0.068, 0.037), band + 0.18 * pattern);
		vec3 gold = vec3(0.59, 0.355, 0.132);
		cloth = mix(cloth, gold, max(pattern * band, 1.0 - smoothstep(0.001, 0.005, abs(thread - 0.054))));
		vec2 q = p * vec2(1.0, 1.16);
		float angle = atan(q.y,q.x);
		float radial = length(q);
		float rosette = radial + 0.048*cos(8.0*angle) + 0.013*cos(24.0*angle);
		float hem = 1.0 - smoothstep(0.004,0.011,abs(edge-0.173));
		float centre = smoothstep(0.30,0.32,rosette) - smoothstep(0.48,0.50,rosette);
		float ring = 1.0 - smoothstep(0.007,0.014,abs(rosette-0.53));
		cloth = mix(cloth,vec3(0.34,0.117,0.044),0.45*centre+0.24*pattern);
		cloth = mix(cloth,gold,0.53*max(hem,ring));
		ALBEDO = cloth * (0.69 + 0.49 * weave);
		ROUGHNESS = 0.97;
	}
}
