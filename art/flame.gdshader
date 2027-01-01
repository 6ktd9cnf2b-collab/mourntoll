shader_type spatial;
render_mode unshaded, blend_add, depth_draw_never, cull_disabled, shadows_disabled;

uniform sampler2D grain : repeat_enable, filter_linear_mipmap;
uniform bool cold;
uniform bool spell_fire;
varying vec2 animation;
instance uniform float fade_out = 0.0;
varying float phase;

void vertex() {
	animation = spell_fire ? INSTANCE_CUSTOM.xy : vec2(TIME, 1.0 - fade_out);
	phase = dot(MODEL_MATRIX[3].xz, vec2(0.13, 0.47));
	if (spell_fire) {
		// Jedes Flammenbüschel hat einen eigenen Aufwind.
		phase += float(INSTANCE_ID) * 0.381;
	}
}

void fragment() {
	// Zwei unterschiedlich schnell aufsteigende Schichten formen die Flammenzungen.
	vec2 p = vec2(UV.x - 0.5, 0.61 - UV.y);
	vec2 wind = vec2(phase, animation.x * 0.31);
	float plume = texture(grain, p * vec2(0.35, 0.21) - wind).r;
	float flicker = texture(grain, p * vec2(0.84, 0.46) - wind * 1.7).r;
	float x = p.x + (plume - 0.5) * (0.11 + 0.53 * p.y);
	x += 0.085 * p.y * sin(phase * 14.0 + p.y * 11.0 - animation.x * 6.0);
	float height = p.y * (0.96 + 1.22 * (flicker - 0.5));
	float radius = length(vec2(x * (1.0 + 1.6 * p.y), height * 0.53));
	float flame = 1.0 - smoothstep(0.025, 0.12 + (plume - 0.5) * 0.17, radius);
	float tongues = abs(x + 0.053 * sin(phase * 12.0 + p.y * 8.0)) + 0.17 * p.y;
	flame += (1.0 - smoothstep(0.016, 0.091, tongues)) * 0.67 * smoothstep(0.32, 0.71, flicker);
	flame *= smoothstep(-0.09, -0.02, p.y);
	vec3 glow = cold ? vec3(0.06, 0.43, 0.75) : vec3(1.0, 0.13, 0.009);
	vec3 core = cold ? vec3(0.66, 0.94, 1.0) : vec3(1.0, 0.74, 0.25);
	float halo = pow(max(0.0, 1.0 - 2.0 * length(p)), 3.0) * smoothstep(-0.2, 0.08, p.y);
	// Funken steigen im Luftzug auf, erkalten und treiben seitlich davon.
	float sparks = 0.0;
	for (int i = 0; i < 5; i++) {
		float seed = phase + float(i) * 0.381;
		float t = fract(seed + animation.x * (0.68 + 0.25 * sin(seed * 19.0)));
		vec2 trail = vec2(0.12 * sin(seed * 61.0 + t * 5.0) + 0.035 * t, 0.08 + 0.47 * t);
		float ember = length((p - trail) * vec2(1.0, 0.48));
		sparks += (1.0 - smoothstep(0.001, 0.009, ember)) * (1.0 - t);
	}
	float white = smoothstep(0.45, 0.97, flame - p.y + flicker * 0.21);
	ALBEDO = mix(glow, core, white) * flame * 5.2 + glow * (halo * (0.39 + plume) + 2.6 * sparks);
	ALPHA = animation.y;
}
