shader_type spatial;
render_mode unshaded, shadows_disabled;

uniform sampler2D village : source_color, filter_linear_mipmap, repeat_disable;
uniform vec2 span;
varying vec2 plan;

void vertex() {
	plan = VERTEX.xz / span + 0.5;
}

void fragment() {
	// Die feste Orthoprojektion hält die Kulisse unter den Füßen der Figuren.
	// Außerhalb des Motivs läuft der Bildrand in kalten Dunst aus.
	vec2 edge = max(abs(plan - 0.5) - 0.5, vec2(0.0));
	float fade = smoothstep(0.0, 0.045, length(edge));
	vec2 uv = clamp(plan, 0.0, 1.0);
	vec3 stone = textureLod(village, uv, 6.0 * smoothstep(0.0, 0.023, length(edge))).rgb;
	ALBEDO = mix(stone, vec3(0.009, 0.012, 0.016), fade);
}
