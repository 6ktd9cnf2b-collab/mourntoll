shader_type spatial;
render_mode unshaded, shadows_disabled, cull_disabled;

uniform sampler2D grain : repeat_enable, filter_linear_mipmap;
uniform float fill = 1.0;
uniform bool basin = false;
uniform float width;
varying vec2 point;

void vertex() {
	point = VERTEX.xz;
}

void fragment() {
	float progress = point.x / width + 0.5;
	float radius = length(point) / (width * 0.5);
	float boundary = basin ? radius : progress;
	vec2 flow = point - vec2(TIME * 0.83, 0.0);
	float swell = texture(grain, flow * vec2(0.032, 0.061)).r;
	float ripple = texture(grain, flow * vec2(0.08, 0.25) + vec2(0.0, 0.094 * swell)).r;
	float front = fill + (swell - 0.5) * (basin ? 0.035 : 0.017);
	if (boundary > front || (basin && radius > 1.0)) {
		discard;
	}
	float phase = basin ? length(point + vec2(0.18, 0.0)) * 26.0 : flow.x * 8.3;
	float waves = sin(phase + swell * (basin ? 2.8 : 10.0) - (basin ? TIME * 5.6 : 0.0));
	float crest = smoothstep(0.76, 1.0, waves) * smoothstep(0.26, 0.8, ripple);
	float foam = smoothstep(0.70, 0.94, ripple) + smoothstep(front - 0.014, front, boundary);
	vec3 water = mix(vec3(0.003, 0.026, 0.074), vec3(0.05, 0.44, 0.49), swell * ripple * 1.8);
	ALBEDO = water + vec3(0.46, 0.69, 0.7) * (0.65 * crest + foam);
}
