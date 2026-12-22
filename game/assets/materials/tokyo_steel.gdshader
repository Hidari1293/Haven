shader_type spatial;
render_mode diffuse_lambert, specular_disabled;

uniform float daylight = 0.0;
varying vec3 point;
varying vec3 paint;
varying float light;
varying float facing;

void vertex() {
	// Instance RGB is the colour under floodlights. The alpha carries energy.
	point = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
	paint = INSTANCE_CUSTOM.rgb;
	light = INSTANCE_CUSTOM.a;
	facing = (MODEL_NORMAL_MATRIX * NORMAL).z;
}

void fragment() {
	float y = point.y + 8.6;
	float night = 1.0 - daylight;
	float wave = fract(y * 0.84 + 0.11);
	float flood = 0.58 + 0.88 * exp(-wave * 4.5) + 0.24 * smoothstep(0.71, 1.0, wave);
	float depth = 0.67 + 0.33 * smoothstep(-0.63, 0.46, point.z + 34.0);
	float relief = 0.70 + 0.30 * max(0.0, facing);
	float ivory = step(0.49, paint.g);
	vec3 colour = mix(vec3(0.68, 0.055, 0.009), vec3(0.77, 0.73, 0.64), ivory);
	if (light < 0.1) {
		colour = vec3(0.031, 0.057, 0.087);
	}
	ALBEDO = colour * (0.18 + 0.82 * daylight);
	EMISSION = paint * light * relief * depth * flood * (0.018 + night * night);
	ROUGHNESS = 0.58;
}
