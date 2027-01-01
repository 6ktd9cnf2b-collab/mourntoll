shader_type spatial;
render_mode unshaded, blend_add, depth_draw_never, shadows_disabled, cull_disabled;

uniform sampler2D grain : repeat_enable, filter_linear_mipmap;
uniform int floor_no;
uniform vec3 tint : source_color;
uniform float energy;

void fragment() {
	vec2 p = UV * 2.0 - 1.0;
	float ripple = texture(grain, p * vec2(0.31, 1.12) + TIME * vec2(0.015, 0.089)).r;
	float grainy = texture(grain, p * vec2(0.63, 2.2)).r;
	vec2 q = p + (ripple - 0.5) * vec2(0.14, 0.08);
	float streak = 0.0;
	float r = length(p);
	if (floor_no <= 3) {
		// Ein schmales Sprossenfenster spiegelt sich zwischen den Bohlen.
		q.x += q.y * 0.22;
		float panes = smoothstep(0.004, 0.032, min(abs(q.x), abs(q.y)));
		streak = panes * (1.0 - smoothstep(0.27, 0.31, abs(q.x)))
				* (1.0 - smoothstep(0.55, 0.68, abs(q.y)));
		streak *= smoothstep(0.29, 0.7, ripple) * (floor_no == 3 ? 0.09 : 0.35);
	} else {
		// Unter dem Riegel liegt nur noch ein schmaler Lichtsaum.
		streak = (1.0 - smoothstep(0.007, 0.026, abs(p.y))) * (1.0 - smoothstep(0.51, 0.59, abs(p.x)));
	}
	ALBEDO = tint * energy * streak * (0.25 + 0.58 * grainy);
	ALPHA = 1.0 - smoothstep(0.66, 1.0, r);
}
