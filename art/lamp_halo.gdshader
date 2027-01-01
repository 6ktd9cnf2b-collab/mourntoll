shader_type spatial;
render_mode unshaded, shadows_disabled, blend_add, depth_draw_never, cull_disabled;

varying float strength;
instance uniform float fade_out = 0.0;
instance uniform bool candle = false;

void vertex() {
	// Nur der Lichtsaum liegt vor dem Lampenglas. Mauern und Dächer verdecken ihn.
	vec4 center = MODELVIEW_MATRIX[3];
	float size = length(MODEL_MATRIX[0].xyz);
	center.xyz += vec3(VERTEX.xy, 0.135) * size;
	POSITION = PROJECTION_MATRIX * center;
	float phase = dot(MODEL_MATRIX[3].xz, vec2(3.43, 2.71));
	strength = 0.93 + 0.047 * sin(TIME * 3.2 + phase) + 0.023 * sin(TIME * 8.3 + phase);
}

void fragment() {
	vec2 p = UV * 2.0 - 1.0;
	float r2 = dot(p, p);
	ALBEDO = COLOR.rgb;
	float glow = 0.27 * exp(-5.3 * r2) + 0.52 * exp(-28.0 * r2);
	if (candle) {
		// Die Lichtfahne ist am Docht weiß und läuft am Kerzenfuß warm aus.
		float core = exp(-128.0 * p.x * p.x - 42.0 * r2);
		ALBEDO += vec3(1.7, 0.69, 0.14) * core;
		glow += 0.19 * exp(-4.3 * dot(p - vec2(0.0, 0.38), p - vec2(0.0, 0.38)));
	}
	ALPHA = COLOR.a * strength * (1.0 - fade_out) * glow;
}
