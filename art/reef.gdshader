shader_type spatial;
render_mode unshaded, shadows_disabled;

uniform sampler2D grain : repeat_enable, filter_linear_mipmap;
uniform float tide;
varying vec3 world;
varying float light;

void vertex() {
	world = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
	vec3 normal = normalize(MODEL_NORMAL_MATRIX * NORMAL);
	light = 0.14 + 0.79 * max(0.0, dot(normal, vec3(-0.49, 0.85, 0.19)));
}

void fragment() {
	vec2 plane = world.xz + world.y * vec2(0.43, -1.2);
	float rock = texture(grain, plane * 0.34).r;
	float wave = texture(grain, plane * vec2(0.1, 0.24) + TIME * vec2(0.03, -0.07)).r;
	float height = world.y - tide;
	float wet = smoothstep(0.0, 0.27, height - 0.1 * (wave - 0.5));
	float foam = 1.0 - smoothstep(0.0, 0.081, abs(height - 0.064 * wave));
	ALBEDO = COLOR.rgb * ((0.15 + 1.16 * rock) * light * (0.32 + 0.68 * wet)
		+ 1.82 * foam * smoothstep(0.31, 0.76, wave));
}
