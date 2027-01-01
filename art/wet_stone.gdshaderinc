// Ortsfeste Nässe über mehrere Platten, pro Stein ein eigener Schieferschnitt.
// Das vorhandene Korn liefert zugleich den gebrochenen Spiegel des Himmels.
uniform sampler2D grain : repeat_enable, filter_linear_mipmap;
uniform sampler2D surfaces : repeat_disable, filter_linear_mipmap;
varying vec2 world;
varying vec2 cut;
varying vec2 local;
varying flat vec2 size_m;

void vertex() {
	world = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xz;
	size_m = vec2(length(MODEL_MATRIX[0].xyz), length(MODEL_MATRIX[2].xyz));
	local = VERTEX.xz;
	cut = world + fract(MODEL_MATRIX[3].xz * vec2(0.73, 0.39)) * 3.4;
}

#ifdef CRYPT
#include "res://art/decay.gdshaderinc"
uniform vec2 shift;
uniform vec2 half_room;
uniform vec4 blocks[3];
uniform vec3 feet[13];
uniform int actor_count;
// Ältere Räume besitzen weder eine Halle noch ein Oberlicht.
uniform vec2 skylight = vec2(-100.0);

float shade_under(vec4 block) {
	vec2 d = max(abs(world - block.xy) - block.zw, vec2(0.0));
	return dot(d, d);
}

float contact() {
	float nearest = min(shade_under(blocks[0]), min(shade_under(blocks[1]), shade_under(blocks[2])));
	float d = 1.0;
	for (int i = 0; i < actor_count; i++) {
		vec3 foot = (vec3(world.x, 0.0, world.y) - feet[i]) * vec3(1.28, 2.8, 1.51);
		d = min(d, dot(foot, foot));
	}
	float shadow = 0.58 * smoothstep(0.0, 0.19, d) + 0.42 * smoothstep(0.0, 1.0, d);
	return (0.22 + 0.78 * shadow) * (0.25 + 0.75 * smoothstep(0.0, 0.21, nearest));
}
#else
const vec2 shift = vec2(0.0);
#endif

varying float film;

void fragment() {
	vec2 field = world + shift;
	float rain = texture(grain, field * 0.064).r;
	float grit = texture(grain, cut * 0.84).r;
	vec2 view_plane = vec2(field.x - field.y, field.x + field.y);
	float ripple = texture(grain, view_plane * vec2(0.135, 0.58)).r;
	vec2 uv = abs(fract(cut * 0.27) * 2.0 - 1.0);
	float slate = texture(surfaces, vec2(0.517, 0.017) + uv * 0.466).g;
	vec2 lip = (0.5 - abs(local)) * size_m;
	float edge = min(lip.x, lip.y) + (grit - 0.5) * 0.022;
#ifdef CRYPT
	vec2 gap = half_room - abs(world);
	float shade = contact() * smoothstep(-0.3, 1.2, min(gap.x, gap.y));
	// Ausgeplatzte Ecken und eingesunkene Platten lassen Erde zwischen den Steinen frei.
	float chipped = smoothstep(0.52, 0.76, grit + 0.36 * (rain - 0.5));
	edge = min(edge - 0.047 * chipped, length(lip) - 0.13 * chipped);
	float worn = 1.0 - smoothstep(0.092, 0.128, COLOR.r);
	float soil = texture(grain, field * 0.018).r;
	float wall = 1.0 - smoothstep(0.0, 2.8, min(gap.x, gap.y));
	vec3 marks = deposits(field, mix(soil, rain, 0.35), grit, wall + 0.6 * worn + 0.36 * chipped);
#endif
	float seam = smoothstep(0.002, 0.015, edge);
	float bevel = (1.0 - smoothstep(0.008, 0.021, edge)) * seam;
	float water = smoothstep(0.31, 0.69, rain * 0.64 + ripple * 0.25 + grit * 0.11);
	float height = 0.38 * grit + 0.48 * slate + ripple * 0.22 + 0.14 * seam;
#ifdef CRYPT
	height += 0.13 * marks.z - 0.32 * marks.x - 0.18 * worn;
#endif
	vec2 slope = clamp(vec2(dFdx(height), dFdy(height)), vec2(-0.15), vec2(0.15));
	NORMAL = normalize(NORMAL - vec3(slope, 0.0) * (1.19 - water * 0.58));
	float glints = smoothstep(0.39, 0.77, 0.61 * ripple + 0.38 * grit + 0.34 * (slate - 0.39));
	vec3 base = vec3(0.32, 0.44, 0.62) * (0.24 + slate * 1.8) * (0.49 + grit);
#ifdef CRYPT
	vec2 ray = world - skylight;
	// Licht aus der Öffnung wird in Blickrichtung auf dem nassen Boden gestreckt.
	vec2 streak = vec2((ray.x - ray.y) * 0.54, (ray.x + ray.y - 3.0) * 0.086);
	// Die Streben über der Treppe teilen das Licht in zwei Reflexe.
	float crossbar = abs(streak.x + 0.34 + 0.32 * (rain - 0.5)) - 1.77;
	float sky = exp(-4.2 * crossbar * crossbar - streak.y * streak.y);
	float cold = 0.009 + (0.12 + 3.16 * smoothstep(0.37, 0.69, rain)) * sky;
	vec3 stone = COLOR.rgb * base * vec3(1.02, 0.96, 0.98);
	float mud = max(marks.y, 0.71 * worn);
	vec3 moss = mix(vec3(0.048, 0.031, 0.021), vec3(0.10, 0.118, 0.038), marks.z);
	stone = mix(stone, moss * (0.12 + 1.86 * slate) * (0.19 + 1.45 * grit), mud);
	stone += vec3(0.096, 0.09, 0.066) * marks.z * grit;
	shade *= 1.0 - 0.96 * marks.x;
	water *= 1.0 - 0.88 * mud;
#else
	float shade = 1.0;
	// Zwischen den Giebeln und dem Brunnendach bleibt der Nachthimmel offen.
	float lane = abs(view_plane.x) * 0.707107 - 3.06 + 0.41 * (rain - 0.5);
	float cold = 0.022 + (0.082 + 1.15 * water) * exp(-9.8 * lane * lane);
	vec3 stone = pow(COLOR.rgb, vec3(2.2)) * base * 1.61;
#endif
	float sparkle = glints * glints * (0.53 + 1.16 * glints);
	film = shade * seam * (0.11 + 0.89 * water) * (0.025 + 1.64 * sparkle);
#ifdef CRYPT
	film *= 1.0 - 0.91 * mud;
#endif
	ALBEDO = shade * (stone * (1.01 - water * 0.32) * (0.058 + seam * 0.94) + 0.032 * bevel);
	ROUGHNESS = 0.66 - water * 0.34;
	EMISSION = vec3(0.48, 0.68, 1.0) * (cold * film + shade * bevel * (0.002 + 0.072 * sparkle));
	EMISSION += stone * shade * seam * 0.069;
}

// Die Rinnen brechen das Spiegelbild einer Lichtquelle längs der Blickachse.
// Schatten und Abstand kommen auch im Reflex vom jeweiligen Licht.
void light() {
	float incidence = max(dot(NORMAL, LIGHT), 0.0);
	vec3 flux = LIGHT_COLOR * ATTENUATION / PI;
	DIFFUSE_LIGHT += flux * incidence * 0.63;
	if (!LIGHT_IS_DIRECTIONAL) {
		vec3 half_vector = normalize(LIGHT + VIEW);
		vec2 delta = (half_vector.xy - NORMAL.xy) * vec2(14.0, 3.25);
		float shine = exp2(-dot(delta, delta));
#ifdef CRYPT
		// Der breite, kalte Kegel am Pilger blendet auf Nässe weniger als die kleinen Flammen.
		shine *= LIGHT_COLOR.r < LIGHT_COLOR.b ? 0.49 : 1.0;
#endif
		SPECULAR_LIGHT += flux * film * (0.067 + 5.18 * shine);
	}
}
