shader_type spatial;
render_mode unshaded, blend_add, depth_draw_never, cull_disabled, shadows_disabled;

uniform sampler2D grain : repeat_enable, filter_linear_mipmap;
uniform bool cold;
varying float phase;

void vertex() {
	phase = dot(MODEL_MATRIX[3].xz, vec2(0.13, 0.47));
}

void fragment() {
	// Zwei unterschiedlich schnell aufsteigende Schichten formen die Flammenzungen.
	vec2 p = vec2(UV.x - 0.5, 0.61 - UV.y);
	vec2 wind = vec2(phase, TIME * 0.31);
	float plume = texture(grain, p * vec2(0.35, 0.21) - wind).r;
	float flicker = texture(grain, p * vec2(0.84, 0.46) - wind * 1.7).r;
	float x = p.x + (plume - 0.5) * (0.11 + 0.53 * p.y);
	float height = p.y * (0.96 + 1.22 * (flicker - 0.5));
	float radius = length(vec2(x * (1.0 + 1.6 * p.y), height * 0.53));
	float flame = 1.0 - smoothstep(0.025, 0.12 + (plume - 0.5) * 0.17, radius);
	flame *= smoothstep(-0.09, -0.02, p.y);
	vec3 glow = cold ? vec3(0.04, 0.65, 1.0) : vec3(1.0, 0.23, 0.018);
	vec3 core = cold ? vec3(0.49, 0.91, 1.0) : vec3(1.0, 0.83, 0.32);
	float halo = pow(max(0.0, 1.0 - 2.0 * length(p)), 3.0);
	ALBEDO = mix(glow, core, flame) * flame * 5.2 + glow * halo * (0.7 + plume);
	ALPHA = 1.0;
}
