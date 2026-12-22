shader_type spatial;

uniform float daylight = 0.0;
varying vec4 finish;

void vertex() {
	finish = INSTANCE_CUSTOM;
}

void fragment() {
	ALBEDO = finish.rgb;
	ROUGHNESS = 0.29;
	METALLIC = 0.19;
	EMISSION = finish.rgb * (0.080 + finish.a * (1.0 - daylight));
}
