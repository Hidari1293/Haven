shader_type spatial;

uniform vec4 foliage : source_color = vec4(0.64, 0.41, 0.17, 1.0);
varying vec3 leaf_position;

void vertex() {
	vec3 source = VERTEX;
	float edges = sin(source.x * 23.0 + source.y * 11.0) * cos(source.z * 24.0 - source.y * 17.0);
	VERTEX *= 1.0 + edges * 0.19 + sin(source.z * 20.0 + source.y * 29.0) * 0.09;
	VERTEX.x += sin(TIME * 0.82 + float(INSTANCE_ID) * 0.27) * (0.016 + source.y * 0.024);
	leaf_position = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
}

void fragment() {
	vec3 p = leaf_position;
	float patches = sin(p.x * 18.0 + sin(p.z * 15.0)) * cos(p.y * 22.0 - p.z * 9.0);
	float speck = fract(sin(dot(floor(p * 37.0), vec3(23.1, 52.7, 61.3))) * 15731.23);
	ALBEDO = foliage.rgb * (0.79 + 0.19 * patches + 0.25 * speck);
	ROUGHNESS = 0.91;
	SPECULAR = 0.21;
}
