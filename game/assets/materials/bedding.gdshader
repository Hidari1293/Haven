shader_type spatial;
render_mode cull_disabled;

uniform vec4 cloth : source_color = vec4(0.8, 0.7, 0.6, 1.0);
uniform vec3 box_size = vec3(1.0);
uniform float check_pattern = 0.0;
uniform bool washed_linen = false;
uniform bool chunky=false;
uniform int weave = 0;
varying vec2 fabric;

void vertex() {
	fabric = (weave == 0) ? vec2(VERTEX.x, VERTEX.y + VERTEX.z) : (UV - 0.5) * box_size.xz;
}

void fragment() {
	vec2 pixel = fwidth(fabric);
	float footprint = max(pixel.x, pixel.y);
	float detail = 1.0 - smoothstep(0.0015, 0.005, footprint);
	float fine = (1.0 - smoothstep(0.0005, 0.0022, footprint));
	float grain = sin(fabric.x * 1300.0) * sin(fabric.y * 1380.0) * fine;
	float lint = fract(sin(dot(floor(fabric * 615.0), vec2(47.3, 121.1))) * 4172.5);
	float tone = 0.976 + grain * 0.071 + (lint - 0.5) * fine * 0.10;
	if (weave != 0) {
		vec2 edge = (0.5 - abs(UV - 0.5)) * box_size.xz;
		float hem = min(edge.x, edge.y);
		float band = 1.0 - smoothstep(0.001, 0.003 + footprint, abs(hem - 0.013));
		tone *= 1.0 - 0.17 * band * (1.0 - smoothstep(0.005, 0.013, footprint));
	}
	if (weave == 2) {
		// Broken twill changes direction at the crest of each chevron.
		float chevron = abs(fract(fabric.y * 16.0) - 0.5);
		float twill = sin(fabric.x * 580.0 + 29.0 * chevron);
		tone += 0.26 * twill * detail + 0.07 * cos(chevron * 6.28);
		if(chunky){
			float wale = sin(fabric.x*225.+5.*sin(fabric.y*105.));
			float yarn = sin(fabric.x*326.+sin(fabric.y*99.)*4.)*cos(fabric.y*181.+wale);
			tone += (.13*wale+.17*yarn+.38*(lint-.5))*detail;
			tone += .095*sin(fabric.y*96.+2.1*sin(fabric.x*82.));
			tone *= .86+.14*cos(fabric.x*72.+sin(fabric.y*17.));
		}
		float border = abs(fabric.x) - 1.173;
		tone += 0.40 * (1.0 - smoothstep(0.010, 0.014, abs(border)));
		tone += 0.25 * (1.0 - smoothstep(0.002, 0.005, abs(abs(border) - 0.028)));
	} else {
		vec2 yarn = sin(fabric * (weave == 3 ? 360.0 : 174.0));
		vec2 check = smoothstep(vec2(-0.35), vec2(0.35), yarn);
		float fade = 1.0 - smoothstep(0.003, 0.010, footprint);
		tone -= check_pattern * (check.x + check.y - 1.0) * fade;
		if (weave == 3) {
			tone += (0.5 - abs(check.x - check.y)) * 0.58 * fade;
		}
	}
	if(washed_linen){
		vec2 slub = fabric*vec2(147.,229.);
		float fleck = fract(sin(dot(floor(slub),vec2(71.21,42.19)))*36458.);
		tone += .132*(fleck-.5)*(1.-smoothstep(.003,.012,footprint));
		tone += .024*sin(41.*fabric.x+3.*sin(17.*fabric.y))*cos(30.*fabric.y);
		float flange = min(min(UV.x,1.-UV.x),min(UV.y,1.-UV.y));
		tone *= 1.-.145*(1.-smoothstep(.001,.002+footprint,abs(flange-.033)));
	}
	ALBEDO = cloth.rgb * tone;
	ROUGHNESS = 0.93 + grain * 0.025;
	SPECULAR = 0.23;
	RIM = 0.10;
	RIM_TINT = 1.0;
}
