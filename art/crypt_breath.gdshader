shader_type spatial;
render_mode unshaded, shadows_disabled, depth_draw_never;

uniform sampler2D grain : repeat_enable, filter_linear_mipmap;

void fragment() {
	vec2 p = UV * 2.0 - 1.0;
	vec2 drift = vec2(0.0, TIME * 0.027);
	float billow = texture(grain, UV * vec2(0.21, 0.12) + drift).r;
	float ash = texture(grain, 0.43 * UV + 1.7 * drift + vec2(0.0, billow * 0.086)).r;
	float edge = 1.0 - smoothstep(0.22, 1.01, length(p));
	float light = max(0.0, 0.45 + 0.93 * (billow - 0.5) + 0.71 * (ash - 0.5));
	ALBEDO = vec3(0.014, 0.012, 0.022) + vec3(0.123, 0.016, 0.007) * light * light;
	ALPHA = edge * (0.55 + 0.44 * light);
}
