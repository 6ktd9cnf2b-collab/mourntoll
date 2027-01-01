shader_type spatial;
render_mode unshaded, shadows_disabled, depth_draw_never;

uniform sampler2D grain : repeat_enable, filter_linear_mipmap;
varying vec2 point;

void vertex() {
	point = VERTEX.xz;
}

void fragment() {
	// Aus den Fugen unter den beiden abgebrochenen Steinen läuft Wasser aufs Pflaster.
	vec2 p = point;
	float grit = texture(grain, p * 0.24).r;
	float swell = texture(grain, p * vec2(0.17, 0.52) - vec2(0.0, 0.17 * TIME)).r;
	vec2 from_stone = vec2(abs(p.x) - 1.08, p.y - 0.37 + 0.13 * p.x);
	float edge = min(length(vec2(p.x, max(p.y + 0.49, 0.0))), length(from_stone));
	edge += (grit - 0.5) * 0.55 + (swell - 0.5) * 0.12;
	if (edge > 0.91) {
		discard;
	}
	float radius = length(vec2(abs(p.x) - 1.02, p.y + 0.02)) + 0.11 * p.x;
	float swell_line = sin(29.0 * radius - 4.1 * TIME + 3.9 * swell);
	float foam = smoothstep(0.8, 1.0, swell_line) * smoothstep(0.36, 0.71, swell);
	float rim = smoothstep(0.8, 0.91, edge);
	vec3 water = mix(vec3(0.003, 0.057, 0.077), vec3(0.06, 0.47, 0.5), swell * grit * 1.65)
		+ vec3(0.39, 0.8, 0.8) * (foam * 0.67 + rim * 0.32);
	ALBEDO = mix(vec3(dot(water, vec3(0.28, 0.55, 0.17))), water, 0.13) * (0.14 + 0.86 * smoothstep(-1.26, 0.0, p.y));
	// Durch das flache Wasser sieht man noch die goldenen Vorderkanten der Stufen.
	float steps = (1.0 - smoothstep(0.53, 0.76, abs(p.x))) * smoothstep(-0.48, -0.1, p.y);
	ALPHA = (0.87 - 0.66 * steps) * (1.0 - smoothstep(0.87, 0.91, edge));
}
