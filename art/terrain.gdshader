shader_type spatial;

uniform sampler2D grain : repeat_enable, filter_linear_mipmap;
uniform bool frost;
uniform bool grove;
uniform vec2 shift;
uniform vec2 half_room;
uniform vec3 feet[3];
uniform int actors;
varying vec2 world;

void vertex() {
	world = VERTEX.xz;
}

// Voronoi-Kanten folgen dem Bruch zwischen benachbarten Eisschollen.
// Schmale Adern verlieren sich in den Verwehungen der Schneedecke.
float cracks(vec2 p) {
	vec2 cell = floor(p);
	vec2 local = fract(p);
	vec2 distances = vec2(8.0);
	for (int x = -1; x <= 1; x++) {
		for (int y = -1; y <= 1; y++) {
			vec2 off = vec2(float(x), float(y));
			vec2 v = fract((cell + off) * vec2(0.1031, 0.1739));
			v += dot(v, v.yx + 33.33);
			vec2 delta = off + 0.15 + 0.7 * fract(v * vec2(23.481, 37.13)) - local;
			float d = dot(delta, delta);
			distances = vec2(min(distances.x, d), min(distances.y, max(d, distances.x)));
		}
	}
	float width = max(fwidth(p.x), fwidth(p.y));
	return 1.0 - smoothstep(0.002, 0.013 + width, distances.y - distances.x);
}

void fragment() {
	vec2 p = world + shift;
	float loam = texture(grain, p * 0.045).r;
	float grainy = texture(grain, p * 0.49).r;
	float grit = texture(grain, p * 1.4).r;
	float coast = COLOR.r;
	float pools = smoothstep(0.39, 0.63, loam + grainy * 0.14 - coast * 0.17);
	float ridge = texture(grain, p * vec2(0.14, 0.21) + 0.075 * loam).r;
	float trail = 1.0 - smoothstep(0.64, 2.45, min(abs(world.x), abs(world.y)) + 0.66 * grainy);
	float rough = ridge * 0.52 + grainy * 0.32 + grit * 0.16;
	vec2 rim = half_room - abs(world);
	float shade = 0.51 + 0.49 * smoothstep(0.0, 3.2, min(rim.x, rim.y));
	if (grove) {
		// Feine Pilzfäden schimmern durch den Laubteppich am Grubenrand.
		vec2 bend = vec2(0.09 * grainy, 0.21 * ridge);
		float web = cracks(p * 0.51 + bend);
		float leaves = smoothstep(0.48, 0.69, rough + 0.28 * (ridge - 0.5) + 0.12 * coast - trail * 0.13);
		vec3 bark = mix(vec3(0.048, 0.021, 0.052), vec3(0.197, 0.085, 0.046), rough);
		vec3 bed = mix(vec3(0.11, 0.012, 0.023), vec3(0.34, 0.085, 0.029), grainy);
		ALBEDO = mix(bark, bed, leaves) * (0.32 + rough);
		EMISSION = vec3(0.29, 0.064, 0.022) * web * (0.13 + coast) * (1.0 - leaves);
		ROUGHNESS = 0.93 - 0.23 * leaves;
	} else if (frost) {
		float ice = cracks(p * 0.33 + vec2(0.033 * grainy, 0.095 * ridge));
		float snow = smoothstep(0.28, 0.68, rough * 0.9 + (ridge - 0.55) - trail * 0.32 + coast * 0.26);
		vec3 rock = mix(vec3(0.03, 0.016, 0.078), vec3(0.092, 0.246, 0.33), loam * rough * 1.84);
		ALBEDO = mix(rock, vec3(0.28, 0.37, 0.48) * (0.32 + grit), 0.77 * snow);
		ALBEDO += vec3(0.119, 0.237, 0.29) * ice * (1.0 - snow);
		EMISSION = vec3(0.011, 0.065, 0.078) * ice * pools * (1.0 - snow);
		ROUGHNESS = 0.29 + 0.55 * snow;
	} else {
		float moss = smoothstep(0.33, 0.72, ridge + 0.24 * (grainy - 0.5) + 0.14 * coast - trail * 0.29);
		vec3 peat = mix(vec3(0.054, 0.032, 0.024), vec3(0.175, 0.116, 0.074), rough);
		vec3 grass = mix(vec3(0.018, 0.052, 0.036), vec3(0.089, 0.16, 0.055), grainy);
		vec3 mud = mix(peat, grass, moss);
		ALBEDO = mix(vec3(0.024, 0.063, 0.061), mud, 0.36 + 0.64 * pools);
		ALBEDO *= 0.63 + 0.72 * smoothstep(0.2, 0.71, rough);
		ROUGHNESS = 0.36 + 0.52 * pools;
	}
	float nearest = 1.0;
	for (int i = 0; i < actors; i++) {
		vec3 foot = (vec3(world.x, 0.0, world.y) - feet[i]) * vec3(1.34, 2.8, 1.53);
		nearest = min(nearest, dot(foot, foot));
	}
	float contact = 1.0 - smoothstep(0.0, 1.0, nearest);
	float pool = 1.0 - smoothstep(2.4, 10.0, distance(world, feet[0].xz));
	ALBEDO *= shade * (1.0 - 0.67 * contact) * (0.65 + 0.35 * pool);
	vec2 relief = vec2(dFdx(rough), dFdy(rough)) * (frost ? 0.51 : 1.0);
	NORMAL = normalize(NORMAL - vec3(clamp(relief * 1.75, vec2(-0.25), vec2(0.25)), 0.0));
}
