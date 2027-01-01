shader_type spatial;

uniform sampler2D grain : repeat_enable, filter_linear_mipmap;
uniform sampler2D surfaces : repeat_disable, filter_linear_mipmap;
uniform vec2 pilgrim;
varying vec2 soil;

void vertex() {
	soil = VERTEX.xz;
}

void fragment() {
	vec2 p = soil;
	float earth = texture(grain, p * 0.046).r;
	float lump = texture(grain, p * 0.31).r;
	float grit = texture(grain, p * 1.04).r;
	vec2 uv = abs(fract(p * 0.161 + 0.01 * lump) * 2.0 - 1.0);
	vec3 scan = texture(surfaces, vec2(0.018, 0.518) + uv * 0.464).rgb;
	float rough = lump * 0.49 + grit * 0.28 + scan.g * 0.58;
	float rut = UV.x + (rough - 0.5) * 0.18;
	float trail = 1.0 - smoothstep(0.55, 1.55, rut + earth * 0.4);
	float groove = 1.0 - smoothstep(0.08, 0.24, rut);
	float ridge = 1.0 - smoothstep(0.0, 0.12, abs(rut - 0.22));
	float basin = 0.53 * earth + rough * 0.47 - 0.085 * groove - 0.041 * trail;
	float pool = (1.0 - smoothstep(0.396, 0.424, basin)) * smoothstep(0.2, 0.8, trail);
	vec3 mud = mix(vec3(0.035, 0.024, 0.017), vec3(0.205, 0.142, 0.106), smoothstep(0.33, 0.69, rough));
	mud *= 0.29 + rough + 0.41 * ridge - 0.42 * groove;
	mud = mix(mud * vec3(0.65, 0.69, 0.64), mud, trail);
	float height = rough - 0.14 * groove + 0.08 * ridge;
	vec2 slope = clamp(vec2(dFdx(height), dFdy(height)), vec2(-0.2), vec2(0.2));
	NORMAL = normalize(NORMAL - vec3(slope, 0.0) * (1.84 - pool * 1.76));
	float sky = texture(grain, p * vec2(0.082, 0.72) + 0.025 * lump).r;
	float contact = 1.0 - 0.77 * (1.0 - smoothstep(0.05, 0.63, distance(p, pilgrim)));
	ALBEDO = mix(mud, vec3(0.105, 0.112, 0.13), pool) * contact;
	EMISSION = vec3(0.155, 0.185, 0.225) * pool * (0.05 + sky * 1.42) * contact;
	ROUGHNESS = mix(0.94 - 0.36 * trail, 0.14, pool);
	SPECULAR = 0.28 + pool * 0.55;
}
