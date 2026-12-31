shader_type spatial;
render_mode unshaded, shadows_disabled;

uniform sampler2D grain : repeat_enable, filter_linear_mipmap;
uniform vec3 deep : source_color = vec3(0.018, 0.095, 0.139);
uniform vec3 shallow : source_color = vec3(0.21, 0.55, 0.54);
uniform float flow = 1.0;
uniform vec2 shore = vec2(0.0);
uniform bool frozen = false;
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
	if (shore.x > 0.0) {
		// In der Ferne verschwimmen die Umrisse im Nebel, bis über den
		// Rand der Übersichtskamera hinaus. Im Eis glimmt die Kluft.
		vec2 beyond = max(abs(p) - shore, vec2(0.0));
		float distance_out = length(beyond);
		float fog = texture(grain, p * vec2(0.023, 0.057) + vec2(t * 0.007, 0.0)).r;
		float fade = smoothstep(0.0, 10.0, distance_out + fog * 3.0);
		vec3 mist = frozen ? vec3(0.063, 0.087, 0.187) : vec3(0.044, 0.098, 0.082);
		if (frozen) {
			float gleam = pow(max(0.0, 1.0 - abs(refraction - 0.45) * 2.0), 5.0);
			ALBEDO = ALBEDO * 0.28 + vec3(0.021, 0.09, 0.24) * gleam * (0.25 + 0.52 * swell);
		}
		vec3 veil = mist * pow(fog, 2.0) * (1.0 - smoothstep(9.0, 21.0, distance_out));
		ALBEDO = mix(ALBEDO, vec3(0.002, 0.004, 0.009) + veil, fade);
	}
}
