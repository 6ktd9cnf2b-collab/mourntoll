shader_type spatial;
render_mode unshaded, blend_add, depth_draw_never, cull_disabled, shadows_disabled;
#include "res://art/cover.gdshaderinc"

uniform sampler2D grain : repeat_enable, filter_linear_mipmap;
uniform bool chimney = false;
varying float phase;

void vertex() {
	phase = dot(MODEL_MATRIX[3].xz, vec2(0.47, 0.73));
}

void fragment() {
	float t = TIME + phase;
	float h = 1.0 - UV.y;
	vec2 wind = vec2(0.17 * h * sin(t * 1.37 + h * 5.2), 0.0);
	vec2 uv = UV - wind;
	float core = (uv.x - 0.5) / (0.32 + h * 0.28);
	float falloff = smoothstep(0.0, 0.1, h) * (1.0 - smoothstep(0.26, 1.0, h));
	float edge = 1.0 - smoothstep(0.0, 1.0, abs(core));
	vec2 curl = vec2(uv.x, uv.y + t * 0.28);
	float smoke = texture(grain, curl * 0.32).r;
	smoke += 0.42 * texture(grain, curl * 0.81 + t * 0.036).r;
	float cloud = smoothstep(0.54, 0.93, smoke);
	// Die Glut wird aufwärts getragen, die einzelnen Körner kühlen auf dem Weg ab.
	vec2 cell = vec2(uv.x * 9.0, uv.y * 6.0 + t * 2.65);
	vec2 id = floor(cell);
	vec2 pos = fract(vec2(dot(id, vec2(0.319, 0.713)), dot(id, vec2(0.177, 0.453))) + phase);
	vec2 local = (fract(cell) - 0.18 - pos * 0.64) * vec2(1.0, 1.21);
	float radius = clamp(fwidth(cell.x), 0.024, 0.19);
	float fire = (1.0 - smoothstep(0.0, radius + 0.053, length(local))) * min(1.0, 0.075 / radius);
	float twinkle = 0.58 + 0.42 * cos(t * 5.0 + id.x + id.y);
	vec3 heat = mix(vec3(1.0, 0.24, 0.052), vec3(0.5, 0.39, 0.33), smoothstep(0.0, 0.51, h));
	ALBEDO = heat * (cloud * 0.18 + 0.76 * exp(-7.3 * h)) + vec3(3.2, 1.03, 0.18) * fire * twinkle;
	if (chimney) {
		ALBEDO = vec3(0.17, 0.21, 0.28) * cloud;
	}
	ALPHA = (1.0 - fade_out) * falloff * edge;
}
