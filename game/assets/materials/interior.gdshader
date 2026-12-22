shader_type spatial;

// 0 floor, 1 oiled wood, 2 upholstery, 3 plaster, 4 woven carpet, 5 boucle.
uniform vec4 color : source_color = vec4(0.45, 0.32, 0.22, 1.0);
uniform bool chaise_fabric = false;
uniform bool chaise = false;
uniform sampler3D throw_contact : filter_linear,repeat_disable;
uniform int pattern = 0;
uniform float roughness = 0.71;
uniform float grain = 1.0;
varying vec3 position_in_room;
varying vec3 furniture_position;
varying vec3 furniture_normal;

float hash(vec2 p) {
	vec3 q = fract(p.xyx * vec3(0.1031, 0.11369, 0.13787));
	q += dot(q, q.yzx + 19.19);
	return fract((q.x + q.y) * q.z);
}

float noise(vec2 point) {
	vec2 cell = floor(point);
	vec2 u = smoothstep(0.0, 1.0, fract(point));
	return mix(mix(hash(cell), hash(cell + vec2(1, 0)), u.x),
	           mix(hash(cell + vec2(0, 1)), hash(cell + 1.0), u.x), u.y);
}

void vertex() {
	// Ease only the hanging fold and its binding over the enlarged bolster.
	if (chaise_fabric) {
		float turn = smoothstep(-.54,-.24,VERTEX.x) * smoothstep(.058,.18,VERTEX.y);
		turn *= 1.-smoothstep(-.69,-.46,VERTEX.z);
		float roll = smoothstep(.26,.449,VERTEX.y);
		VERTEX.xy += turn*vec2(.061*(1.-roll),.049*roll*(1.-smoothstep(.38,.442,VERTEX.y)));
	}
	position_in_room = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
	furniture_position = VERTEX;
	furniture_normal = NORMAL;
}

float border(float distance_to_edge, float center, float width) {
	return 1.0 - smoothstep(width, width + 0.004, abs(distance_to_edge - center));
}

void fragment() {
	vec3 n = abs(normalize(furniture_normal));
	vec3 local = furniture_position;
	vec2 p = n.y > max(n.x, n.z) ? local.xz : (n.x > n.z ? local.zy : local.xy);
	float tone = 1.0;
	float finish = roughness;
	float relief = 0.0;
	vec3 base = color.rgb;
	if (pattern < 2) {
		if (pattern == 0) {
			p = position_in_room.xz;
			vec2 board = vec2(p.x * 5.6, p.y * 0.59 + hash(vec2(floor(p.x * 5.6), 1.0)));
			float cut = hash(floor(board));
			vec2 seam = min(fract(board), 1.0 - fract(board)) / vec2(5.6, 0.59);
			float join = min(seam.x, seam.y);
			float pixel = max(0.0001, length(fwidth(p)) * 0.35);
			float groove = (1.0 - smoothstep(0.0, 0.002 + pixel, join)) / (1.0 + 180.0 * pixel);
			tone = (0.82 + 0.31 * cut) * (1.0 - 0.55 * groove);
			base *= mix(vec3(0.94, 0.98, 1.08), vec3(1.06, 1.0, 0.93), cut);
			finish += 0.074 * (cut - 0.5) + groove * 0.21;
			relief = -0.00048 * groove;
			p.x += cut * 8.0;
			p.y += hash(floor(board) + 19.0) * 4.4;
		}
		float figure = noise(p * vec2(7.6, 1.4));
		float warp = figure * 3.45 + noise(p * vec2(18.0, 2.8)) * 0.75;
		float ring = 104.0 * p.x + warp;
		float vein = noise(vec2(ring, p.y * 5.0));
		float pore = noise(vec2(ring * 2.65, p.y * 27.0));
		float ray = smoothstep(0.4, 0.94, noise(vec2(ring * 0.58, p.y * 1.3)));
		tone *= 0.76 + 0.16 * figure + 0.19 * vein + 0.15 * pore - 0.14 * ray;
		finish += (vein - 0.5) * 0.14 + (pore - 0.5) * 0.05;
		relief += (vein * 0.62 + pore * 0.35 - 0.31 * ray) * 0.00048;
	} else if (pattern == 5) {
		// Blend all three projections across the curved arm and chaise.
		vec3 w = pow(n, vec3(4.0));
		w /= max(dot(w, vec3(1.0)), 0.0001);
		vec3 q = local * 315.0;
		float loop = dot(w, vec3(noise(q.zy), noise(q.xz), noise(q.xy)));
		float nap = noise(p * 98.0);
		float detail = 1.0 - smoothstep(0.7, 2.0, length(fwidth(q)));
		float tuft = smoothstep(0.21, 0.73, loop);
		tone = 0.91 + 0.15 * nap + detail * (tuft - 0.5) * 0.19;
		relief = detail * tuft * 0.00046 + nap * 0.00038;
		RIM = 0.18;
		RIM_TINT = 0.82;
	} else if (pattern == 2 || pattern == 4 || pattern == 6) {
		vec2 stitch = p * vec2(1337.0, 1812.0) / max(1.0, grain);
		float detail = 1.0 - smoothstep(1.35, 3.1, max(fwidth(stitch.x), fwidth(stitch.y)));
		float strand = sin(stitch.x + 0.6 * sin(stitch.y * 0.5)) * cos(stitch.y);
		float fleck = noise(p * 206.0);
		tone = 0.82 + 0.23 * fleck + 0.092 * strand * detail + 0.14 * noise(p * 21.0);
		relief = (strand * detail * 0.42 + fleck * 0.5) * 0.00050;
		// Pick up the backlit pile at grazing angles.
		RIM = 0.15;
		RIM_TINT = 0.62;
		if (pattern == 4) {
			vec2 edge = vec2(2.345, 1.565) - abs(p);
			float hem = min(edge.x, edge.y);
			float thread = border(hem, 0.030, 0.004) + border(hem, 0.162, 0.009) + border(hem, 0.19, 0.002);
			vec2 cell = abs(fract((p + vec2(0.10, 0.0)) / vec2(0.24, 0.21)) - 0.5);
			float motif = border(cell.x + cell.y, 0.34, 0.024);
			float ikat = noise(p * 7.0) * 0.38 + noise(p * vec2(112.0, 66.0)) * 0.62;
			base = mix(base, vec3(0.068, 0.082, 0.068), (border(hem, 0.095, 0.050) * (0.51 - motif * 0.36) + thread * 0.68));
			tone *= 0.72 + ikat * 0.53 - motif * 0.13;
			relief += 0.0012 * ikat;
		}
	} else {
		tone = 0.93 + 0.085 * noise(p * 13.6) + 0.052 * noise(p * 183.0);
		relief = 0.00032 * noise(p * 84.0);
	}
	if (pattern >= 5) {
		vec3 occlusion = COLOR.rgb;
		if (chaise) {
			// Local space keeps the contact attached when the sofa is moved.
			vec3 uvw = (local - vec3(-1.36,-.08,-1.52))/vec3(1.60,.64,1.60);
			float touch = texture(throw_contact,uvw).r;
			float region = smoothstep(-1.36,-1.13,local.x)*(1.-smoothstep(-.44,-.17,local.z));
			region *= smoothstep(.08,.27,local.y);
			float edge = 1.-smoothstep(-.36,-.17,local.x);
			occlusion = mix(occlusion,vec3(mix(.83,1.,edge)*(1.-.66*touch)),region);
		}
		base *= occlusion * mix(0.35, 1.0, smoothstep(0.02, 0.18, local.y));
	}
	vec3 dx = dFdx(VERTEX);
	vec3 dy = dFdy(VERTEX);
	vec3 right = cross(dy, NORMAL);
	vec3 up = cross(NORMAL, dx);
	float area = dot(dx, right);
	vec3 gradient = right * dFdx(relief) + up * dFdy(relief);
	// Clamp the perturbation at texture projections and board boundaries.
	vec3 bump = gradient / (sign(area) * max(abs(area), 0.00000001) + 0.0000000001);
	NORMAL = normalize(NORMAL - clamp(bump, vec3(-0.18), vec3(0.18)));
	ALBEDO = base * mix(1.0, tone, min(grain, 1.0));
	ROUGHNESS = clamp(finish, 0.1, 1.0);
	SPECULAR = pattern < 2 ? 0.44 : 0.22;
}
