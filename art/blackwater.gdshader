shader_type spatial;
render_mode unshaded, shadows_disabled;
#include "res://art/cover.gdshaderinc"

uniform sampler2D grain : repeat_enable, filter_linear_mipmap;

void fragment() {
	vec2 p = (UV - 0.5) * 2.0;
	float radius = length(p);
	if (radius > 1.0 || faded_pixel(FRAGCOORD.xy)) {
		discard;
	}
	// Ein Tropfen fällt von der Kette. Die Ringe laufen unter dem Steinrand aus.
	float wave = length(p - vec2(-0.24, -0.24));
	float phase = fract(TIME * 0.32);
	float crest = wave - phase * 1.85;
	float glint = texture(grain, p * vec2(0.8, 2.4) + TIME * vec2(0.027, -0.055)).r;
	float rings = pow(max(0.0, cos(crest * 51.0)), 6.0) * (1.0 - smoothstep(0.0, 0.29, abs(crest)));
	float reflection = smoothstep(0.46, 0.8, glint) * smoothstep(0.15, 0.91, radius);
	vec3 teal = vec3(0.081, 0.46, 0.43);
	ALBEDO = vec3(0.002, 0.006, 0.014) + teal * (reflection + rings * glint * (1.0 - phase));
}
