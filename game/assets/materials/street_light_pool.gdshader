shader_type spatial;
render_mode unshaded, blend_add, depth_draw_never, shadows_disabled, fog_disabled;

uniform float strength : hint_range(0.0, 1.0) = 1.0;

void fragment() {
	float falloff = 1.0 - smoothstep(0.03, 0.5, length(UV - vec2(0.5)));
	ALBEDO = vec3(0.54, 0.32, 0.13);
	ALPHA = falloff * falloff * 0.33 * strength;
}
