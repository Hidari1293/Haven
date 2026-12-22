shader_type spatial;
render_mode cull_disabled;

uniform vec4 tint : source_color = vec4(0.77, 0.51, 0.24, 1.0);
uniform bool bronze = true;
varying vec2 instrument_surface;

float grain_at(vec2 cell) {
	return fract(sin(dot(cell, vec2(127.1, 311.7))) * 43758.5453);
}

float varied_grain(vec2 point) {
	vec2 cell = floor(point);
	vec2 mix_weight = fract(point);
	mix_weight = mix_weight * mix_weight * (3.0 - 2.0 * mix_weight);
	return mix(mix(grain_at(cell), grain_at(cell + vec2(1.0, 0.0)), mix_weight.x),
		mix(grain_at(cell + vec2(0.0, 1.0)), grain_at(cell + vec2(1.0)), mix_weight.x), mix_weight.y);
}

void vertex() {
	instrument_surface = VERTEX.xz;
}

void fragment() {
	float radius = length(instrument_surface);
	float grain = varied_grain(instrument_surface * 520.0);
	float grooves = sin(radius * 1900.0) * (1.0 - smoothstep(0.3, 1.6, fwidth(radius * 1900.0)));
	float hammer = varied_grain(instrument_surface * 175.0) * 2.0 - 1.0;
	vec2 strike = (instrument_surface - vec2(0.016, -0.023)) * vec2(1.0, 1.35);
	float wear = exp(-dot(strike, strike) * 57.0) * (0.29 + varied_grain(instrument_surface * 95.0) * 0.71);
	ALBEDO = tint.rgb * (bronze ? 0.94 + grooves * 0.075 + hammer * 0.12 : 0.98 + grain * 0.13 - wear * 0.18);
	METALLIC = bronze ? 0.54 : 0.0;
	ROUGHNESS = bronze ? 0.32 + grooves * 0.075 + hammer * 0.055 : 0.74 + grain * 0.13;
}
