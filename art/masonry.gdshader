shader_type spatial;

// Körnung im Raum, Abrieb an den tatsächlichen Kanten jedes Bauteils.
uniform sampler2D grain : repeat_enable, filter_linear_mipmap;
uniform int depth;
uniform vec2 feet[3];
varying vec3 world;
varying vec3 local;
varying vec3 dimensions;
varying vec3 face;

void vertex() {
	world = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
	local = VERTEX;
	dimensions = vec3(length(MODEL_MATRIX[0].xyz), length(MODEL_MATRIX[1].xyz), length(MODEL_MATRIX[2].xyz));
	face = abs(NORMAL);
}

float contact(vec2 at) {
	vec2 offset = (world.xz - at) * vec2(1.7, 2.0);
	return 1.0 - smoothstep(0.0, 1.0, dot(offset, offset));
}

void fragment() {
	vec2 plane = world.xz + world.y * vec2(0.51, 0.83);
	float strata = texture(grain, plane * 0.16).r;
	float grit = texture(grain, plane * 0.85).r;
	float dirt = texture(grain, plane * 0.052).r;
	vec3 distances = (0.5 - abs(local)) * dimensions + face;
	float edge = min(distances.x, min(distances.y, distances.z));
	float bevel = 1.0 - smoothstep(0.0, 0.014 + 0.058 * grit, edge);
	float raw = 0.54 + 0.51 * strata + 0.44 * grit;
	vec3 tint = COLOR.rgb;
	float hot = step(0.88, tint.r) * (1.0 - step(0.33, tint.g));
	float salt = float(depth == 1) * smoothstep(0.18, 0.54, tint.g);
	float iron = float(depth == 2);
	// Beläge am Wandfuß, abgetretene Flächen entlang der Durchgänge.
	vec2 gap = vec2(8.0, 7.0) - abs(world.xz);
	float wall = 1.0 - smoothstep(0.0, 1.3, min(gap.x, gap.y));
	float path = 1.0 - smoothstep(0.2, 1.25, min(abs(world.x), abs(world.z)));
	float traffic = (0.10 * path - 0.16 * wall) * (1.0 - smoothstep(0.0, 0.45, world.y));
	float wear = smoothstep(0.34, 0.68, dirt + 0.18 * (grit - 0.5) + traffic);
	vec3 surface = tint * raw * mix(0.60, 1.03, wear);
	surface += bevel * (0.026 + tint * 0.18) * smoothstep(0.19, 0.68, grit);
	if (depth == 1) {
		// Feine Salzsäume an Brüchen und am Fuß der Terrassen.
		float vein = 1.0 - smoothstep(0.007, 0.042, abs(strata + 0.06 * grit - 0.54));
		surface += vec3(0.06, 0.13, 0.14) * vein * (salt + 0.15);
		surface += vec3(0.042, 0.065, 0.065) * (1.0 - wear) * (bevel + wall * grit);
	} else if (depth == 2) {
		// Ruß und Oxid in Vertiefungen, blank geriebene Kanten.
		surface *= 0.58 + 0.46 * wear - 0.34 * wall * smoothstep(1.3, 3.2, world.y);
		surface += vec3(0.054, 0.016, 0.004) * (1.0 - wear) * grit;
		surface += vec3(0.06) * bevel * wear;
	}
	float shade = 0.0;
	if (world.y < 0.35) {
		shade = max(contact(feet[0]), max(contact(feet[1]), contact(feet[2])));
	}
	ALBEDO = surface * (1.0 - shade * 0.64);
	METALLIC = iron * (0.33 + 0.28 * wear);
	ROUGHNESS = clamp(0.88 - 0.2 * wear - 0.38 * salt - 0.26 * iron - 0.16 * bevel, 0.16, 1.0);
	EMISSION = tint * (hot * 2.7 + salt * 0.17);
}
