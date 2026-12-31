shader_type spatial;
render_mode unshaded, shadows_disabled, cull_disabled, depth_draw_never, blend_add;

uniform bool frost;
uniform bool grove;
varying float strength;

void vertex() {
	vec3 at = MODEL_MATRIX[3].xyz;
	float phase = INSTANCE_CUSTOM.x * 6.28318;
	float t = TIME * (0.74 + 0.31 * INSTANCE_CUSTOM.y);
	float size = 0.65 + 0.8 * INSTANCE_CUSTOM.z;
	if (grove) {
		float rise = fract(INSTANCE_CUSTOM.w + t * 0.085);
		at.y = 4.5 * rise;
		at.x += 0.74 * sin(phase + t * 0.72) + 0.21 * sin(t * 1.52);
		at.z += cos(t * 1.02 + phase) * 0.82;
		size *= 0.18;
		strength = sin(3.14159 * rise) * (0.6 + 0.38 * sin(phase + t * 2.5));
	} else if (frost) {
		float fall = fract(INSTANCE_CUSTOM.w - t * 0.106);
		at.y = 7.0 * fall;
		at.x += 1.19 * sin(phase + t * 0.62) + 0.28 * sin(t * 1.41);
		at.z += cos(t * 0.57 + phase) * 0.68;
		size *= 0.068;
		strength = smoothstep(0.0, 0.14, fall) * (1.0 - smoothstep(0.91, 1.0, fall));
	} else {
		at += vec3(sin(phase + t * 0.74), 0.5 * sin(t + phase), cos(t * 0.61 + phase)) * 0.76;
		size *= 0.24;
		strength = 0.17 + 0.83 * pow(0.5 + 0.5 * sin(phase + t * 2.1), 2.0);
	}
	vec4 view = VIEW_MATRIX * vec4(at, 1.0);
	view.xy += VERTEX.xy * size;
	POSITION = PROJECTION_MATRIX * view;
}

void fragment() {
	float r = length(UV * 2.0 - 1.0);
	float core = 1.0 - smoothstep(0.01, frost ? 0.66 : 0.21, r);
	float halo = pow(max(0.0, 1.0 - r), 3.0);
	ALBEDO = frost ? vec3(0.64, 0.79, 0.98) : vec3(0.81, 1.36, 0.29);
	if (grove) ALBEDO = vec3(1.58, 0.69, 0.19);
	ALPHA = strength * (core + (frost ? 0.36 : 0.68) * halo);
}
