shader_type spatial;
render_mode depth_prepass_alpha;
varying float width;

void vertex() {
	width = VERTEX.x;
}

void fragment() {
	float phase = width * 396.0;
	float weight = 1.0 - smoothstep(1.2, 3.0, fwidth(phase));
	float reed = (0.5 + 0.5 * cos(phase)) * weight;
	float edge = pow(1.0 - abs(dot(NORMAL,VIEW)), 2.0);
	vec3 side = normalize((VIEW_MATRIX * MODEL_MATRIX * vec4(1,0,0,0)).xyz);
	NORMAL = normalize(NORMAL + side * sin(phase) * weight * 0.49);
	ALBEDO = mix(vec3(0.107,0.062,0.031),vec3(0.59,0.41,0.203),reed);
	ROUGHNESS = 0.23;
	SPECULAR = 0.75;
	ALPHA = 0.33 + 0.31*reed + 0.2*edge;
}
