shader_type spatial;
render_mode unshaded, shadows_disabled, cull_disabled, depth_draw_never, blend_add;

// Die Schaufeln werfen links Wasser aus dem Gerinne. Beim Eintauchen
// rechts entstehen kürzere Spritzer. Die Flugbahn folgt der Schwerkraft.
uniform float elapsed;
varying float strength;

void vertex() {
	float t = fract(INSTANCE_CUSTOM.x + elapsed * (1.3 + INSTANCE_CUSTOM.y));
	float lift = INSTANCE_CUSTOM.z > 0.5 ? 2.19 : 1.42;
	float impulse = lift * (0.53 + 0.47 * INSTANCE_CUSTOM.y);
	float age = t * impulse / 4.905;
	vec3 offset = vec3(-0.49 * age, age * (impulse - 4.905 * age), age * INSTANCE_CUSTOM.w);
	vec4 view = MODELVIEW_MATRIX * vec4(offset, 1.0);
	view.xy += VERTEX.xy * (0.032 + 0.041 * INSTANCE_CUSTOM.x) * (1.0 - t * 0.34);
	POSITION = PROJECTION_MATRIX * view;
	strength = 0.42 * smoothstep(0.0, 0.16, t) * (1.0 - smoothstep(0.65, 1.0, t));
}

void fragment() {
	vec2 p = UV * 2.0 - 1.0;
	ALBEDO = vec3(0.54, 0.89, 0.95);
	ALPHA = strength * (1.0 - smoothstep(0.01, 1.0, dot(p, p)));
}
