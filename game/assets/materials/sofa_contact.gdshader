shader_type spatial;
render_mode unshaded, depth_draw_never;

float rounded(vec2 p, vec2 half_size, float r) {
	vec2 d = abs(p) - half_size + r;
	return length(max(d, vec2(0.0))) + min(max(d.x,d.y),0.0) - r;
}

void fragment() {
	vec2 p = (UV-0.5) * vec2(4.95,3.11);
	float rear = rounded(p-vec2(0.10,0.535),vec2(1.87,0.53),0.406);
	float chaise = rounded(p-vec2(-1.37,-0.24),vec2(0.594,0.902),0.48);
	float d = min(rear,chaise);
	ALBEDO = vec3(0.018,0.009,0.005);
	ALPHA = 0.47*(1.0-smoothstep(-0.10,0.27,d))+0.4*(1.0-smoothstep(-0.04,0.11,d));
}
