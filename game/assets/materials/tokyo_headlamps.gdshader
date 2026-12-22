shader_type spatial;
render_mode unshaded, blend_add, depth_draw_never, shadows_disabled;

uniform float wetness = 0.0;
uniform float daylight = 0.0;

void fragment() {
	vec2 p = (UV - 0.5) * vec2(3.55, 1.42);
	float headlights = length(vec2(p.x - 0.31, (abs(p.y) - 0.132) * 2.6));
	float brakes = length(vec2(p.x + 0.94, (abs(p.y) - 0.132) * 1.9));
	float edge = 1.0 - smoothstep(0.33, 0.50, max(abs(UV.x - 0.5), abs(UV.y - 0.5)));
	ALBEDO = vec3(1.0, 0.75, 0.46) * exp(-3.2 * headlights) + vec3(0.68, 0.016, 0.006) * exp(-5.8 * brakes);
	ALPHA = (1.0 - daylight) * edge * (0.43 + wetness * 0.40);
}
