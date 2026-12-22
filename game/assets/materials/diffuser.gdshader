shader_type spatial;
uniform vec4 tint : source_color = vec4(1.0, 0.74, 0.45, 1.0);
uniform float power = 1.0;
uniform bool pleated = false;
varying vec3 local;

void vertex() {
	local = VERTEX;
}

void fragment() {
	float core = pow(abs(dot(NORMAL, VIEW)), 1.65);
	float profile = 0.68 + core * 1.53;
	if (pleated) {
		float pleat = atan(local.z, local.x) * 84.0;
		float ribs = cos(pleat) * (1.0 - smoothstep(1.6, 3.15, fwidth(pleat)));
		profile = (0.72 + 1.16 * exp(-local.y * local.y * 187.0)) * (1.0 + ribs * 0.15);
	}
	ALBEDO = vec3(0.49, 0.39, 0.27) * (1.0 - power);
	SPECULAR = 0.08;
	ROUGHNESS = 0.83;
	EMISSION = tint.rgb * power * profile;
}
