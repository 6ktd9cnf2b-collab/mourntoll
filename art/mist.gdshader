shader_type spatial;
render_mode shadows_disabled, depth_draw_never, specular_disabled;

uniform sampler2D grain : repeat_enable, filter_linear_mipmap;
uniform bool soot;
uniform bool steam;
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
	ALBEDO = soot ? vec3(0.044, 0.064, 0.093) : vec3(0.11, 0.15, 0.19);
	float steam_bank = steam ? smoothstep(7.0, 17.0, -min(world.x, world.y)) : 0.0;
	ALPHA = (0.15 + 0.51 * steam_bank) * edge.x * edge.y * smoothstep(0.38, 0.86, cloud + 0.24 * (wisps - 0.5));
}
