shader_type spatial;
render_mode unshaded, shadows_disabled;

uniform sampler2D grain : repeat_enable, filter_linear_mipmap;
uniform vec3 deep : source_color = vec3(0.018, 0.095, 0.139);
uniform vec3 shallow : source_color = vec3(0.21, 0.55, 0.54);
uniform float flow = 1.0;
varying vec2 river;

void vertex() {
	river = VERTEX.xz;
}

void fragment() {
	vec2 p = river;
	float t = TIME * flow;
	vec2 current = vec2(p.x * 0.058 + 0.029 * t, p.y * 0.27);
	float swell = texture(grain, current).r;
	vec2 ripple = vec2(p.x * 0.26 - 0.067 * t, p.y * 1.15 + swell * 0.51);
	float light = texture(grain, ripple).r;
	float glitter = smoothstep(0.63, 0.85, light) * smoothstep(0.38, 0.74, swell);
	float refraction = texture(grain, current * 2.4 + vec2(0., light * 0.17)).r;
	ALBEDO = mix(deep, shallow, 0.26 * swell * refraction + glitter * 0.78);
	ALBEDO += vec3(0.27, 0.58, 0.69) * pow(glitter, 3.0);
}
