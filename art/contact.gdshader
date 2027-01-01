shader_type spatial;
render_mode unshaded, shadows_disabled, depth_draw_never;

void fragment() {
	vec2 p = 2.0 * UV - 1.0;
	float d = dot(p, p);
	ALBEDO = vec3(0.001, 0.0007, 0.002);
	ALPHA = 0.69 * (1.0 - smoothstep(0.04, 0.91, d)) * (1.0 - 0.7 * d);
}
