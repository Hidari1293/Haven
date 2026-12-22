shader_type spatial;
render_mode unshaded, blend_add, depth_draw_never, shadows_disabled, cull_disabled;

uniform float strength = 1.0;
varying vec4 glint;

void vertex() {
	glint = INSTANCE_CUSTOM;
	// Face the camera at the emitter position. Ordinary depth testing keeps
	// these glows behind closer buildings, window frames and furniture.
	vec3 sizes = vec3(length(MODEL_MATRIX[0].xyz), length(MODEL_MATRIX[1].xyz), 1.0);
	MODELVIEW_MATRIX = VIEW_MATRIX * mat4(INV_VIEW_MATRIX[0] * sizes.x, INV_VIEW_MATRIX[1] * sizes.y,
		INV_VIEW_MATRIX[2], MODEL_MATRIX[3]);
}

void fragment() {
	vec2 xy = (UV - 0.5) * 2.0;
	float r = length(xy);
	float fringe = exp(-r * 4.8) * (1.0 - smoothstep(0.6, 1.0, r));
	ALBEDO = glint.rgb;
	ALPHA = strength * glint.a * fringe;
}
