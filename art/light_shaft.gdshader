shader_type spatial;
render_mode unshaded, blend_add, depth_draw_never, cull_disabled, shadows_disabled;
#include "res://art/cover.gdshaderinc"

instance uniform vec4 beam : source_color;
varying float drift;

void vertex() {
	drift = dot(MODEL_MATRIX[3].xz, vec2(0.13, 0.21));
}

float seed(vec2 tile) {
	return fract(52.982 * fract(dot(tile, vec2(0.06711, 0.00584))));
}

void fragment() {
	// Die Lichtfächer öffnen sich zum Boden hin. Vor den Stufen klingt das Licht aus.
	float t = UV.y;
	float u = (UV.x - 0.5) * 2.0;
	float width = 0.13 + 0.84 * t;
	float ray = u / width;
	float vignette = smoothstep(0.0, 0.09, t) * (1.0 - smoothstep(0.57, 1.0, t));
	float cone = vignette * (1.0 - smoothstep(0.07, 1.0, abs(ray)));
	float ribs = 0.73 + 0.18 * cos(ray * 15.0) + 0.09 * cos(ray * 39.0 + drift);
	float falloff = 0.08 + 0.27 * exp(-4.3 * t);
	float halo = exp(-12.0 * length(vec2(u, t - 0.095)));

	// Körner sinken im Licht und schwingen quer zur Zugrichtung. Kleine
	// Punkte in der Übersicht verschwinden weich unter einem Bildpunkt.
	vec2 dust = vec2(u * 7.0 + 0.24 * sin(t * 11.0 + TIME * 0.7 + drift), t * 9.0 - TIME * 0.35);
	vec2 cell = floor(dust);
	float id = seed(cell);
	vec2 dot_pos = 0.19 + 0.62 * vec2(id, seed(cell.yx + 0.85));
	float particle = length(fract(dust) - dot_pos);
	float pixel = max(fwidth(dust.x), 0.022);
	float glow = (1.0 - smoothstep(0.0, pixel + 0.038, particle)) * min(1.0, 0.044 / pixel);
	float motes = glow * (0.51 + 0.48 * sin(TIME * 2.0 + 42.0 * id));
	ALBEDO = beam.rgb;
	ALPHA = beam.a * (1.0 - fade_out) * (0.72 * halo + cone * (falloff * ribs + motes));
}
