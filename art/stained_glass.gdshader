shader_type spatial;
render_mode unshaded, cull_disabled, shadows_disabled;

uniform sampler2D grain : repeat_enable, filter_linear_mipmap;
uniform bool rose;
varying vec2 pane;

void vertex() {
	// Auch in die seitlichen Fenster der Wohnhäuser fällt Licht.
	pane = vec2(VERTEX.x + (rose ? 0.0 : VERTEX.z), VERTEX.y);
}

void fragment() {
	// Ungleichmäßig starkes Glas, mit dem hellsten Licht im Kern der Rose.
	float bubbles = texture(grain, pane * 0.94).r;
	float streaks = texture(grain, pane * vec2(0.61, 0.14)).r;
	float glow = 0.6 + 0.58 * bubbles + 0.78 * streaks;
	if (rose) {
		float halo = 1.0 - smoothstep(0.0, 0.91, length(pane - vec2(0.0, 3.91)));
		ALBEDO = pow(COLOR.rgb, vec3(1.67)) * (glow + 1.12 * halo);
	} else {
		ALBEDO = pow(COLOR.rgb, vec3(1.25)) * glow * vec3(1.29, 1.03, 0.79);
	}
}
