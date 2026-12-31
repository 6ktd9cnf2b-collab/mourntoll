shader_type spatial;
render_mode unshaded, shadows_disabled, cull_disabled;

uniform bool cask;
uniform bool bright;
uniform float phase;

void fragment() {
	vec2 p = UV * 2.0 - 1.0;
	float edge = cask ? length(p) : max(abs(p.x), abs(p.y));
	if (edge > 1.0) {
		discard;
	}
	float bands = cask ? 9.0 : 3.0;
	float stripe = smoothstep(0.39, 0.48, fract((UV.x + UV.y) * bands - phase));
	float rim = step(0.93, edge);
	float front = cask ? 1.0 - smoothstep(0.035, 0.07, abs(edge - phase)) : 0.0;
	float ink = max(max(front, rim), stripe * 0.67);
	if (phase < 0.0) {
		ALBEDO = mix(vec3(0.023, 0.014, 0.012), vec3(0.52, 0.36, 0.12), ink * 0.53);
		ALPHA = 0.86;
	} else {
		ALBEDO = mix(vec3(0.47, 0.05, 0.013), vec3(1.0, 0.86, 0.48), ink);
		ALPHA = mix(0.32, 0.95, ink);
		if (bright) {
			EMISSION = vec3(0.7, 0.21, 0.01) * ink;
		}
	}
}
