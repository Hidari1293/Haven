shader_type spatial;

// All turned parts share one surface. UV carries roughness and metalness.
void fragment() {
	ALBEDO = pow(max(COLOR.rgb, vec3(0.0)), vec3(2.2));
	ROUGHNESS = UV.x;
	METALLIC = UV.y;
	SPECULAR = 0.42;
}
