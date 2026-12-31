shader_type spatial;
render_mode unshaded, cull_disabled, shadows_disabled;

void vertex() {
	// Jede Gruppe folgt dem Wellengang um ihren eigenen Schwerpunkt.
	vec2 at = MODEL_MATRIX[3].xz;
	float phase = TIME * 1.37 + dot(at, vec2(0.76, 1.21));
	VERTEX.y += 0.013 * sin(phase) + 0.026 * VERTEX.x * cos(phase);
}

void fragment() {
	ALBEDO = COLOR.rgb;
}
