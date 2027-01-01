shader_type spatial;
render_mode unshaded, shadows_disabled, blend_add, depth_draw_never;

uniform sampler2D grain : repeat_enable, filter_linear_mipmap;
varying vec2 river;

void vertex() {
	// Beide Flächen liegen parallel zum gedrehten Steg.
	vec3 origin = MODEL_MATRIX[3].xyz;
	river = VERTEX.xz + vec2(dot(origin, MODEL_MATRIX[0].xyz), dot(origin, MODEL_MATRIX[2].xyz));
}

void fragment() {
	// Das Glas spiegelt sich an zwei Orten. Dieselben Wellen ziehen durch beide Bilder.
	vec2 p = UV * 2.0 - 1.0;
	float swell = texture(grain, river * vec2(0.11, 0.32) + vec2(0.03 * TIME, 0.0)).r;
	float crest = texture(grain, river * vec2(0.23, 0.74) + vec2(-0.06 * TIME, 0.27 * swell)).r;
	p.x += (crest - 0.5) * 0.63 + (swell - 0.5) * 0.21;
	float trail = 1.0 - smoothstep(0.1, 0.98, abs(p.y));
	float glow = trail * (1.0 - smoothstep(0.0, 0.68, abs(p.x)));
	float wave = sin(river.y * 38.0 + crest * 8.1 + swell * 3.2 + 2.4 * TIME);
	float glitter = smoothstep(0.49, 0.73, crest + 0.18 * wave);
	float flame = 1.0 - smoothstep(0.0, 0.46, length(p * vec2(1.0, 1.65)));
	ALBEDO = vec3(1.0, 0.48, 0.12) * glow * (0.14 + 1.22 * glitter)
		+ vec3(1.0, 0.79, 0.33) * flame * (0.59 + 1.76 * glitter);
	ALPHA = 1.0;
}
