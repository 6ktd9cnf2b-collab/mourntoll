shader_type spatial;

uniform vec2 shore;
varying float glow;
varying float shade;

void vertex() {
	vec3 at = MODEL_MATRIX[3].xyz;
	float dist = length(max(abs(at.xz) - shore, vec2(0.0)));
	shade = 1.0 - 0.79 * smoothstep(0.0, 5.3, dist);
	glow = 0.48 + 0.17 * sin(TIME * 1.65 + at.x * 0.57 - at.z);
}

void fragment() {
	vec3 paint = pow(COLOR.rgb, vec3(2.2));
	float rim = smoothstep(0.12, 0.51, paint.g);
	ALBEDO = paint * shade;
	EMISSION = paint * (0.12 + glow * rim) * shade * shade;
	ROUGHNESS = 0.45;
}
