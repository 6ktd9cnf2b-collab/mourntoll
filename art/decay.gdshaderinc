uniform sampler2D fissures : repeat_enable, filter_linear_mipmap;

// Zusammenhängende Brüche und Schmutzränder in Metern, auch über Plattenfugen.
// In der Senke bleibt Schlamm, am trocknenden Rand setzen sich Krusten ab.
vec3 deposits(vec2 plane, float stain, float grit, float shelter) {
	float cleft = texture(fissures, plane * 0.091 + (grit - 0.5) * 0.003).r;
	float cavity = smoothstep(0.32, 0.69, cleft + 0.37 * (grit - 0.5));
	float lip = smoothstep(0.12, 0.37, cleft) * (1.0 - cavity);
	float level = stain + 0.4 * (grit - 0.5) + 0.092 * shelter + 0.06 * cleft;
	float dirt = smoothstep(0.54, 0.76, level);
	float crust = smoothstep(0.61, 0.73, level) * (1.0 - smoothstep(0.73, 0.87, level));
	return vec3(cavity, dirt, crust + 0.46 * lip);
}
