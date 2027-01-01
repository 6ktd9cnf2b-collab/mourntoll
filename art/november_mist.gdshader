shader_type spatial;
render_mode unshaded, shadows_disabled, depth_draw_never;

uniform sampler2D grain : repeat_enable, filter_linear_mipmap;
uniform float elapsed;
varying float phase;
varying float density;

void vertex() {
	phase = INSTANCE_CUSTOM.x;
	density = INSTANCE_CUSTOM.y;
}

void fragment() {
	// Die breiten Schwaden und die feinen Fransen ziehen verschieden schnell.
	vec2 wind = vec2(elapsed * (0.008 + 0.004 * phase), 0.0);
	vec2 p = UV * vec2(0.64, 0.17) + phase;
	float curl = texture(grain, p - wind).r;
	float cloud = texture(grain, p * 0.52 - wind * 0.35 + vec2(0.0, curl * 0.05)).r;
	float wisp = texture(grain, p * 1.9 - wind * 1.32).r;
	vec2 d = UV * 2.0 - 1.0;
	d.y += 0.42 * (curl - 0.5);
	float veil = (1.0 - smoothstep(0.01, 1.0, dot(d, d)));
	ALBEDO = vec3(0.44, 0.49, 0.54);
	ALPHA = density * veil * smoothstep(0.25, 0.8, 0.50 * cloud + 0.32 * curl + 0.18 * wisp);
}
