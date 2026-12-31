shader_type spatial;
render_mode cull_disabled;
#include "res://art/cover.gdshaderinc"
uniform sampler2D grain : repeat_enable, filter_linear_mipmap;
varying vec3 world;

void vertex() {
	world = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
}

void fragment() {
	vec2 plane = world.xz + vec2(world.y * 0.38, world.y * 0.92);
	float patina = texture(grain, plane * vec2(0.06, 0.34)).r;
	float bands = texture(grain, vec2(plane.x * 0.14, world.y * 0.5 + plane.x * 0.052)).r;
	float edge = pow(1.0 - abs(dot(VIEW, NORMAL)), 3.0);
	float shimmer = 0.77 + 0.23 * sin(1.12 * TIME - 1.68 * world.y + 0.71 * plane.x);
	vec3 violet = vec3(0.113, 0.034, 0.28);
	vec3 cyan = vec3(0.072, 0.387, 0.61);
	vec3 crystal = mix(violet, cyan, 0.28 * patina + 0.63 * UV.y);
	ALBEDO = crystal * (0.51 + patina * 0.81);
	ROUGHNESS = 0.136;
	METALLIC = 0.24;
	float seam = 1.0 - smoothstep(0.011, 0.04, min(UV.x, 1.0 - UV.x));
	EMISSION = crystal * (0.048 + edge * 0.56 + seam * 0.36 + pow(bands, 6.0)) * shimmer;
	EMISSION += pow(UV.y, 8.0) * vec3(0.09, 0.38, 0.54);
	if (faded_pixel(FRAGCOORD.xy)) {
		discard;
	}
}
