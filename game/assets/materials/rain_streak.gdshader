shader_type spatial;
render_mode unshaded, depth_draw_never, cull_disabled;

void fragment() {
	vec2 tip = abs(UV - 0.5) * 2.0;
	float falloff = (1.0 - smoothstep(0.0, 1.0, tip.x)) * (1.0 - tip.y * tip.y);
	ALBEDO = vec3(0.43, 0.57, 0.73);
	ALPHA = 0.22 * falloff;
}
