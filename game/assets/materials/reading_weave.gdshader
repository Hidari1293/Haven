shader_type spatial;
render_mode cull_disabled;
uniform bool braided = false;
varying vec2 fibers;

void vertex() {
	fibers = braided ? VERTEX.xz : UV * vec2(0.26, 1.62);
}

void fragment() {
	vec2 p = fibers;
	float tone = 1.0;
	vec3 dye = vec3(0.72, 0.51, 0.29);
	if (braided) {
		float radius = length(p);
		float cord = radius * 392.699;
		float detail = 1.0 - smoothstep(1.7, 4.0, fwidth(cord));
		float arc = atan(p.y, p.x + 0.00001) * round(radius * 490.0);
		float winding = sin(arc + sin(cord) * 1.8);
		float ridge = cos(cord);
		tone = 0.87 + detail * (0.18 * ridge + 0.077 * winding);
		float edge = smoothstep(0.734, 0.74, radius) - smoothstep(0.767, 0.771, radius);
		dye = mix(vec3(0.55, 0.391, 0.23), vec3(0.28, 0.185, 0.09), edge);
	} else {
		float yarn = sin(p.x * 722.0 + abs(fract(p.y * 44.0) - 0.5) * 11.0);
		float detail = 1.0 - smoothstep(0.001, 0.004, length(fwidth(p)));
		tone = 0.94 + 0.28 * yarn * detail + 0.062 * cos(p.x * 214.0);
		float bar = abs(p.y - 0.067);
		float stripes = 1.0 - smoothstep(0.013, 0.016, bar);
		stripes += 1.0 - smoothstep(0.003, 0.005, abs(bar - 0.030));
		dye = mix(dye, vec3(0.16, 0.21, 0.15), stripes);
	}
	ALBEDO = dye * tone;
	ROUGHNESS = 0.94;
	SPECULAR = 0.15;
	RIM = 0.11;
	RIM_TINT = 0.92;
}
