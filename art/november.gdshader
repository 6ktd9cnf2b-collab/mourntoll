shader_type spatial;

uniform sampler2D grain : repeat_enable, filter_linear_mipmap;
uniform sampler2D surfaces : repeat_disable, filter_linear_mipmap;
uniform vec2 pilgrim;
varying vec2 soil;

void vertex() {
	soil = VERTEX.xz;
}

// Die Spiegelung der kahlen Zweige verschiebt sich mit der Blickrichtung.
float branches(vec2 p) {
	float x = p.x + 0.28 * sin(1.92 * p.y + floor(p.x * 0.33)) + 0.024 * sin(11.1 * p.y);
	float stem = abs(fract(x * 0.53) - 0.5) / 0.53;
	float fork = fract((p.y + 0.48 * floor(x * 0.53)) * 0.59);
	float twig = abs(stem - fork * (0.53 + 0.13 * sin(p.y * 5.2)));
	float thin = abs(stem + 0.32 * fork - 0.52);
	float silhouette = min(stem - 0.021, min(twig - 0.011, thin - 0.005));
	return 1.0 - smoothstep(-0.006, 0.029, silhouette);
}

void fragment() {
	vec2 p = soil;
	float earth = texture(grain, p * 0.044).r;
	float lump = texture(grain, p * 0.136 + earth * 0.019).r;
	float grit = texture(grain, p * 0.42 + lump * 0.015).r;
	vec2 uv = abs(fract(p * 0.13 + 0.033 * lump) * 2.0 - 1.0);
	float scan = texture(surfaces, vec2(0.018, 0.518) + uv * 0.464).g;
	float clod = (lump - 0.5) + 0.48 * (grit - 0.5) + 0.46 * (scan - 0.38);
	// In der ersten Koordinate steckt der Abstand zur nächsten Radspur,
	// in der zweiten der Rand der ausgefahrenen, mit Wasser gefüllten Mulden.
	float rut = UV.x + clod * 0.115;
	float trail = 1.0 - smoothstep(0.51, 1.25, rut);
	float groove = 1.0 - smoothstep(0.048, 0.17, rut);
	float ridge = 1.0 - smoothstep(0.0, 0.12, abs(rut - 0.213));
	float lip = 1.0 - smoothstep(0.0, 0.05, abs(rut - 0.148));
	float hollow = UV.y + clod * 0.73 + 0.38 * (earth - 0.51);
	float puddle = 1.0 - smoothstep(0.96, 1.02, hollow);
	float soak = 1.0 - smoothstep(0.94, 1.37, hollow);
	float trickle = (1.0 - smoothstep(0.031, 0.084, rut)) * (1.0 - smoothstep(0.32, 0.41, earth + clod * 0.31));
	float pool = max(puddle, trickle);
	float value = clamp(0.48 + 1.39 * clod + 0.58 * (earth - 0.5), 0.0, 1.0);
	vec3 mud = mix(vec3(0.054, 0.041, 0.038), vec3(0.19, 0.139, 0.113), value);
	mud *= 0.88 + 0.29 * ridge - 0.39 * groove - 0.22 * lip - 0.44 * soak;
	mud = mix(mud * vec3(0.69, 0.68, 0.63), mud, trail);
	float height = clod * 0.58 + 0.18 * ridge - 0.29 * groove - 0.17 * soak;
	vec2 slope = clamp(vec2(dFdx(height), dFdy(height)), vec2(-0.18), vec2(0.18));
	NORMAL = normalize(NORMAL - vec3(slope, 0.0) * (2.51 - pool * 2.45));
	float glint = smoothstep(0.036, 0.13, slope.y + 0.41 * slope.x) * (0.22 + 0.78 * trail);
	vec3 look = transpose(mat3(MODEL_MATRIX)) * (mat3(INV_VIEW_MATRIX) * VIEW);
	vec2 mirror = p - 6.0 * look.xz / max(look.y, 0.2) + vec2(0.058, 0.016) * clod;
	float reflection = (0.08 + 0.79 * earth) * (1.0 - branches(mirror) * 0.74);
	reflection *= 1.0 - smoothstep(0.79, 1.1, hollow) * puddle * 0.67;
	float contact = 1.0 - 0.81 * (1.0 - smoothstep(0.07, 0.62, distance(p, pilgrim)));
	ALBEDO = mix(mud, vec3(0.03, 0.032, 0.04), pool) * contact;
	EMISSION = mix(vec3(0.079, 0.082, 0.1) * glint, vec3(0.27, 0.30, 0.37) * reflection, pool) * contact;
	ROUGHNESS = mix(0.87 - 0.39 * trail, 0.13, pool);
	SPECULAR = 0.31 + pool * 0.48;
}
