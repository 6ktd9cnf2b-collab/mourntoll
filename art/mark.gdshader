shader_type spatial;
render_mode unshaded, shadows_disabled, cull_disabled;

#include "res://art/stairs.gdshaderinc"

uniform vec4 ink : source_color;
uniform float charge = -1.0;
uniform float width = 0.04;
uniform bool pilgrim = false;

void vertex() {
	VERTEX.y += floor_offset((MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz);
}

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
	if (pilgrim) {
		// Im ruhigen Lichthof sind die Füße sichtbar, auch auf hellem Salz.
		float angle = atan(p.y, p.x + 0.0001);
		float glint = pow(abs(cos(angle - 0.35)), 12.0);
		float inner = smoothstep(0.39, 0.94, r) * (1.0 - smoothstep(0.94, 1.0, r));
		ALBEDO = mix(ink.rgb, vec3(1.3, 0.94, 0.52), glint) * (0.45 + 1.4 * rim);
		ALPHA = ink.a * (0.66 * rim + 0.29 * inner);
	}
}
