shader_type spatial;
render_mode unshaded, shadows_disabled;

uniform sampler2D grain : repeat_enable, filter_linear_mipmap;
uniform vec2 shore;
varying vec2 world;

void vertex() {
	world = VERTEX.xz;
}

void fragment() {
	vec2 p = world;
	float t = TIME * 0.036;
	float curl = texture(grain, p * 0.041 - vec2(t * 0.21, 0.0)).r;
	float cloud = texture(grain, p * 0.11 + vec2(curl * 0.46, t * 0.38)).r;
	float dust = texture(grain, p * 0.28 + vec2(0.17 * cloud, 0.22 * curl) - t).r;
	float light = smoothstep(0.46, 0.86, 0.58 * cloud + 0.42 * dust);
	vec3 fog = mix(vec3(0.031, 0.004, 0.056), vec3(0.19, 0.023, 0.071), curl * cloud);
	fog += vec3(0.43, 0.089, 0.026) * light * light;
	float far_away = length(max(abs(p) - shore, vec2(0.0)));
	float fade = smoothstep(0.0, 15.0, far_away + curl * 4.1);
	ALBEDO = mix(fog, vec3(0.004, 0.002, 0.009), fade);
}
