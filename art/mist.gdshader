shader_type spatial;
render_mode unshaded, shadows_disabled, depth_draw_never;

uniform sampler2D grain : repeat_enable, filter_linear_mipmap;
uniform bool hot;
varying vec2 world;

void vertex() {
	world = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xz;
}

void fragment() {
	vec2 wind = TIME * vec2(-0.002, 0.001);
	vec2 drift = world * vec2(0.008, 0.022) + wind;
	float cloud = textureLod(grain, drift, 3.0).r;
	float wisps = textureLod(grain, drift * 2.2 - wind * 2.6, 2.0).r;
	vec2 edge = smoothstep(vec2(0.0), vec2(0.09), min(UV, 1.0 - UV));
	ALBEDO = hot ? vec3(0.16, 0.086, 0.055) : vec3(0.073, 0.128, 0.17);
	ALPHA = 0.12 * edge.x * edge.y * smoothstep(0.38, 0.86, cloud + 0.24 * (wisps - 0.5));
}
