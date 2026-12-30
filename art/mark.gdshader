shader_type spatial;
render_mode unshaded, shadows_disabled, cull_disabled;

uniform vec4 ink : source_color;
uniform float charge = -1.0;
uniform float width = 0.04;

void fragment() {
	vec2 p = (UV - 0.5) * 2.0;
	float r = length(p);
	float edge = max(fwidth(r), 0.001);
	float rim = 1.0 - smoothstep(width, width + edge, abs(r - 0.94));
	float fill = 0.0;
	if (charge >= 0.0) {
		fill = step(r, 0.94) * (0.12 + 0.25 * step(r, charge));
		rim += 0.7 * (1.0 - smoothstep(width, width + edge, abs(r - charge * 0.94)));
	}
	ALBEDO = ink.rgb;
	ALPHA = ink.a * clamp(rim + fill, 0.0, 1.0);
}
