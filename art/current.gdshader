shader_type spatial;
render_mode unshaded, shadows_disabled;

uniform sampler2D grain : repeat_enable, filter_linear_mipmap;
uniform vec3 deep : source_color = vec3(0.018, 0.095, 0.139);
uniform vec3 shallow : source_color = vec3(0.21, 0.55, 0.54);
uniform float flow = 1.0;
uniform vec2 shore = vec2(0.0);
uniform bool frozen = false;
uniform vec4 reflections = vec4(0.0);
uniform vec3 shore_light : source_color;
uniform vec3 boat_light : source_color;
uniform bool millrace = false;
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
	if (reflections.w > 0.0 && p.y > 0.5) {
		// In der zerrissenen Lichtspur wechseln sich kurze Kämme und
		// längere dunkle Wellentäler ab. Die beiden inneren Lichter
		// gehören zur Fähre, die äußeren zu den Pfosten am Kai.
		vec4 d = vec4(p.y) - vec4(0.53, 1.37, 1.37, 0.53);
		vec4 across = abs(vec4(p.x) - reflections + (light - 0.5) * (0.38 + d * 0.32));
		vec4 beam = 1.0 - smoothstep(vec4(0.), 0.36 + d * 0.15, across);
		beam *= smoothstep(vec4(-0.15), vec4(0.15), d) * (1. - smoothstep(vec4(0.), vec4(4.6), d));
		float flash = 0.028 + 0.5 * smoothstep(0.42, 0.78, light) * smoothstep(0.4, 0.71, swell);
		ALBEDO += flash * (shore_light * (beam.x + beam.w) + boat_light * (beam.y + beam.z));
		// Kleine Wellen laufen beim Schaukeln vom Rumpf weg.
		vec2 hull = vec2(p.x - 0.5 * (reflections.y + reflections.z), d.y);
		float radius = length(hull * vec2(0.32, 1.0));
		float wake = sin(17.0 * radius - 2.94 * TIME + 3.8 * swell + 1.9 * light);
		float ring = smoothstep(0.67, 1.0, wake) * (1.0 - smoothstep(0.61, 1.34, radius));
		ALBEDO += boat_light * ring * (0.016 + 0.14 * smoothstep(0.32, 0.74, light));
	}
	if (reflections.w > 0.0) {
		// Nur die beiden Dorfflüsse tragen die Kaileuchten. Ihre Ränder liegen im Dunkeln.
		vec2 edge = smoothstep(vec2(0.73, 0.41), vec2(0.98), abs(UV * 2.0 - 1.0));
		// Unter dem Steg spiegeln sich nur die höchsten Wellenkämme.
		float bank = smoothstep(10.0, 13.2, abs(p.x));
		float crest = smoothstep(0.59, 0.81, light + 0.21 * (swell - 0.5));
		vec3 moon = vec3(0.29, 0.56, 0.92) * crest * (0.28 + swell);
		ALBEDO = mix(ALBEDO, ALBEDO * 0.37 + moon, bank);
		ALBEDO *= (1.0 - edge.x * edge.x) * (1.0 - edge.y);
	}
	if (millrace) {
		vec2 foot = vec2(abs(p.x) - 0.65, p.y - 0.37);
		float foam = 1. - smoothstep(0.14, 0.85, length(foot * vec2(1.47, 0.92)));
		ALBEDO += vec3(0.28, 0.59, 0.59) * foam * smoothstep(0.34, 0.75, light + 0.17 * swell);
	}
	if (shore.x > 0.0) {
		// In der Ferne ziehen breite Nebelbänke über das Wasser. Die kurze
		// Dünung bricht das Mondlicht quer zur Blickrichtung der Kamera.
		float distance_out = length(max(abs(p) - shore, vec2(0.0)));
		vec2 view = vec2(p.x - p.y, p.x + p.y) * 0.707107;
		float fog = textureLod(grain, p * vec2(0.005, 0.013) + vec2(t * 0.004, 0.0), 3.0).r;
		float haze = smoothstep(0.32, 0.74, fog);
		vec2 waves = view * vec2(0.034, 0.21) + vec2(0.01, 0.054) * t;
		float crest = texture(grain, waves + vec2(0.0, swell * 0.073)).r;
		float glint = smoothstep(0.48, 0.86, crest) * (0.32 + light * light);
		float beam = (view.x + shore.x * 0.81 + 3.2 * (swell - 0.5)) / 3.9;
		float moon = exp(-beam * beam) * smoothstep(0.0, 3.5, distance_out);
		vec3 mist = vec3(0.021, 0.088, 0.079);
		if (frozen) {
			float gleam = pow(max(0.0, 1.0 - abs(refraction - 0.45) * 2.0), 5.0);
			ALBEDO = ALBEDO * 0.28 + vec3(0.021, 0.09, 0.24) * gleam * (0.25 + 0.52 * swell);
			mist = vec3(0.033, 0.065, 0.149);
		}
		vec3 sky = frozen ? vec3(0.22, 0.55, 1.0) : vec3(0.56, 0.88, 0.67);
		float veil = smoothstep(0.0, 7.0, distance_out + haze * 1.1);
		vec3 reflection = mist * (0.087 + 0.58 * haze + 0.72 * glint);
		reflection += sky * (0.043 + 1.53 * glint * glint) * moon;
		vec3 water = mix(ALBEDO, reflection, veil);
		ALBEDO = mix(water, vec3(0.002, 0.004, 0.009), smoothstep(8.0, 21.0, distance_out + fog * 6.0));
	}
}
