#include "res://art/gilding.gdshaderinc"
// Der Atlas wird als relatives Farb- und Höhenmuster gelesen. Die Grundfarbe
// jedes Bauteils kommt in linearem Farbraum aus dem Netz.
uniform sampler2D grain : repeat_enable, filter_linear_mipmap;
uniform sampler2D surfaces : repeat_disable, filter_linear_mipmap;
#ifdef VILLAGE
// Im Dorf stehen Tiefe, Material und Lichtgrenzen beim Kompilieren fest.
const int depth = -1;
const bool ashlar = false;
const bool wet_vault = false;
const bool carved = false;
const bool wellhead = false;
const vec2 half_room = vec2(8.0, 7.0);
#else
#include "res://art/decay.gdshaderinc"
uniform bool decay;
uniform vec4 sockets;
instance uniform bool ashlar = false;
instance uniform bool carved = false;
instance uniform bool wellhead = false;
uniform int depth;
uniform vec3 bounce_tint;
uniform float polish_energy;
uniform bool graded;
uniform bool wet_vault;
uniform bool cooled;
uniform vec3 tones[3];
uniform vec2 half_room = vec2(8.0, 7.0);
#endif
uniform vec3 feet[13];
uniform int actor_count;
uniform vec4 blocks[3];
uniform vec2 shift;
varying vec3 world;
varying vec3 local;
varying vec3 dimensions;
varying vec3 face;
varying vec2 pattern;
varying flat vec2 cell;

void vertex() {
	dimensions = vec3(length(MODEL_MATRIX[0].xyz), length(MODEL_MATRIX[1].xyz), length(MODEL_MATRIX[2].xyz));
	face = abs(NORMAL);
	if (ashlar) {
		// Sämtliche Steine teilen sich das Netz. Die Fase bleibt auch bei
		// unterschiedlich langen Kanten auf höchstens 18 Millimeter begrenzt.
		float radius = min(0.018, 0.14 * min(dimensions.x, min(dimensions.y, dimensions.z)));
#ifndef VILLAGE
		if (decay && MODEL_MATRIX[3].y > 0.1) {
			float chip = fract(dot(MODEL_MATRIX[3].xyz, vec3(3.43, 2.78, 4.12))
				+ dot(sign(VERTEX), vec3(0.21, 0.33, 0.43)));
			radius += min(0.087, 0.23 * min(dimensions.x, min(dimensions.y, dimensions.z))) * chip * chip;
		}
#endif
		VERTEX = sign(VERTEX) * (0.5 - (1.0 - face) * radius / dimensions);
	}
	local = VERTEX;
	world = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
	// Die Farben der Blender-Modelle sind wie bei den Figuren in sRGB hinterlegt.
	if (carved) {
		COLOR.rgb = pow(COLOR.rgb, vec3(2.2));
	}
	vec3 tint = COLOR.rgb;
	bool wood = (depth == 1 || depth < 0) && tint.r > tint.g * 1.45 && tint.b < tint.g * 0.67;
	cell = depth <= 0 ? vec2(0.0) : (depth == 1 ? vec2(1.0, 0.0) : vec2(0.0, 1.0));
	// In der Mine läuft die Maserung längs der Bohlen und Stützen.
	if (wood) {
		cell = vec2(1.0);
		vec3 p = VERTEX * dimensions;
		pattern = (depth < 0 || dimensions.y > dimensions.x) ? vec2(p.y, p.x + p.z) : vec2(p.x, p.y + p.z);
	} else {
		pattern = world.xz + world.y * vec2(0.76, 0.93);
	}
	// Benachbarte Platten wurden aus verschiedenen Stellen gebrochen.
	pattern += fract(MODEL_MATRIX[3].xz * vec2(0.383, 0.655)) * 2.37;
}

float footing_distance_squared(vec4 block) {
	vec2 d = max(abs(world.xz - block.xy) - block.zw, vec2(0.0));
	return dot(d, d);
}

void fragment() {
	vec2 plane = world.xz + world.y * vec2(0.51, 0.83) + shift;
	float strata = texture(grain, plane * 0.16).r;
	float grit = texture(grain, plane * 0.85).r;
	float dirt = texture(grain, plane * 0.052).r;
	// Gespiegelte Wiederholung mit Sicherheitsrand für die Mipmap-Stufen.
	vec2 uv = abs(fract(pattern * 0.139 + strata * 0.012) * 2.0 - 1.0);
	vec3 scan = texture(surfaces, cell * 0.5 + 0.017 + uv * 0.466).rgb;
	vec3 average = mix(vec3(0.59, 0.53, 0.46), vec3(0.39), cell.x);
	average = mix(average, mix(vec3(0.30, 0.27, 0.26), vec3(0.35, 0.27, 0.20), cell.x), cell.y);
	vec3 relief = clamp(scan / average, vec3(0.12), vec3(1.9));
	vec3 distances = (0.5 - abs(local)) * dimensions + face;
	float edge = min(distances.x, min(distances.y, distances.z));
	float bevel = ashlar ? 1.0 - smoothstep(0.0, 0.015 + 0.045 * grit, edge) : 0.0;
	vec3 tint = COLOR.rgb;
	float hot = step(0.88, tint.r) * (1.0 - step(0.33, tint.g));
	float salt = float(depth == 1) * smoothstep(0.18, 0.54, tint.g);
	float iron = float(depth == 2);
	vec2 gap = half_room - abs(world.xz);
	float wall = 1.0 - smoothstep(0.0, 1.4, min(gap.x, gap.y));
	float path = 1.0 - smoothstep(0.2, 1.25, min(abs(world.x), abs(world.z)));
	float traffic = (0.10 * path - 0.16 * wall) * (1.0 - smoothstep(0.0, 0.45, world.y));
	float wear = smoothstep(0.34, 0.68, dirt + 0.18 * (grit - 0.5) + traffic);
	vec3 surface = tint * relief * relief * (0.56 + 0.53 * strata + 0.35 * grit);
	// Ausgewaschene Fugen fangen seitliches Licht. Die äußerste Kante
	// bleibt dunkel, auch wenn die Kamera bis zur Hallenübersicht zurückgeht.
	if (depth == 0 && ashlar) {
		float worn_edge = 0.016 + 0.026 * grit;
		float joint = smoothstep(0.002, worn_edge, edge + 0.013 * (strata - 0.5));
		surface *= 0.45 + 0.55 * joint;
		bevel *= joint;
	}
	surface *= mix(0.51, 1.09, wear);
	surface += bevel * (0.013 + tint * 0.25) * smoothstep(0.26, 0.72, grit);
	float height = 0.55 * relief.g + 0.29 * grit - 0.33 * bevel;
	vec2 slope = clamp(vec2(dFdx(height), dFdy(height)), vec2(-0.31), vec2(0.31));
	NORMAL = normalize(NORMAL + vec3(-slope, 0.0));
	if (depth == 1) {
		// Salzkrusten am Fuß der Brüche.
		surface += vec3(0.051, 0.067, 0.066) * (1.0 - wear) * (bevel + wall * grit);
	} else if (depth == 2) {
		// Ruß und Oxid in Vertiefungen, blank geriebene Kanten.
		surface *= 0.63 + 0.41 * wear - 0.34 * wall * smoothstep(1.3, 3.2, world.y);
		surface += vec3(0.031, 0.013, 0.004) * (1.0 - wear) * grit;
		surface += vec3(0.038) * bevel * wear;
	}
	float shade = 0.0;
	float film = 0.0;
	if (wellhead) {
		// In Griffhöhe polieren Hände den Stein. Unter der Kante trocknet
		// Sole an, an der Gussform sitzen Ruß und blanke Scheuerstellen.
		float lip = 1.0 - smoothstep(0.04, 0.16, abs(world.y - 1.02));
		if (depth == 0) {
			film = lip * (0.32 + 0.52 * wear);
			surface += vec3(0.13, 0.11, 0.08) * film;
		} else if (depth == 1) {
			float crust = smoothstep(0.46, 0.67, strata + 0.26 * (grit - 0.5));
			surface += vec3(0.32, 0.59, 0.68) * crust * (lip + bevel * salt);
			film = salt * (0.1 + 0.58 * bevel);
		} else {
			float soot = smoothstep(1.72, 3.32, world.y) * (1.0 - wear * bevel);
			surface *= 1.0 - 0.74 * soot;
			film = bevel * wear * 0.78;
			surface += vec3(0.095) * (film + lip * grit);
		}
	}
	if (depth >= 0 && world.y < 1.0 && face.y > 0.5) {
		// Beide Schattenanteile nehmen mit der Entfernung ab. Nur der
		// nächste Kontakt bestimmt daher die Stärke an diesem Bildpunkt.
		float d = 1.0;
		for (int i = 0; i < actor_count; i++) {
			vec3 offset = (world - feet[i]) * vec3(1.28, 2.8, 1.51);
			d = min(d, dot(offset, offset));
		}
		shade = 1.0 - 0.58 * smoothstep(0.0, 0.19, d) - 0.42 * smoothstep(0.0, 1.0, d);
	}
	if (depth >= 0 && world.y < 0.35 && !(carved && wet_vault)) {
		float nearest = min(footing_distance_squared(blocks[0]),
			min(footing_distance_squared(blocks[1]), footing_distance_squared(blocks[2])));
		float occlusion = 1.0 - smoothstep(0.0, 0.51, sqrt(nearest));
		surface *= 1.0 - max(occlusion, wall * 0.65) * 0.76;
		// Unter dem Grabmal lagern sich Rotwachs und Schmutz ab, in den
		// Werkstätten bleiben helle Salzränder bzw. schwarze Ölflecken.
		vec2 spill = world.xz - blocks[0].xy;
		float pools = min(length((spill - vec2(-0.74, 1.66)) * vec2(0.66, 1.1)),
			length((spill - vec2(2.28, -1.32)) * vec2(1.0, 0.58)));
		float stain = 0.49 - pools + 1.34 * (strata - 0.5) + 1.03 * (grit - 0.5);
		film = smoothstep(-0.28, 0.23, stain) * (1.0 - smoothstep(0.0, 0.027, world.y));
		vec3 residue = depth == 0 ? vec3(0.48, 0.066, 0.071) : vec3(0.095, 0.096, 0.11);
		if (depth == 1) {
			residue = vec3(1.54, 2.03, 2.15);
		}
		surface *= mix(vec3(1.0), residue, film);
	}
	// Nur die kamerafernen Mauern fangen oben noch Fackellicht ein.
	float rear = smoothstep(-1.5, 0.34, min(world.x + half_room.x, world.z + half_room.y));
	float front = smoothstep(-0.65, 1.82, min(half_room.x - world.x, half_room.y - world.z));
	front = max(front, 0.68 * smoothstep(0.25, 0.8, world.y));
	float rim = rear * front;
	float focus = 1.0 - smoothstep(1.7, 7.6, distance(world.xz, feet[0].xz));
	rim = max(rim, focus * 0.79 * smoothstep(-0.2, 0.37, min(gap.x, gap.y)));
	// Entfernte Flächen erhalten kaum Umgebungslicht. Sie müssen für
	// Streiflicht von Fackeln und vorbeiziehenden Zaubern reflektierend bleiben.
	float light = (0.42 + 0.48 * focus) * mix(0.015, 1.0, rim);
	if (half_room.x > 8.0) {
		// Feuchter Schiefer und kalte Schatten zwischen den Lichtinseln.
		float pools = smoothstep(0.51, 0.67, dirt + 0.12 * (strata - 0.5));
		float wet = pools * (1.0 - smoothstep(0.02, 0.19, world.y));
		surface *= mix(vec3(0.74, 0.84, 0.98), vec3(1.0), focus);
		surface *= 1.0 - 0.43 * wet;
		film = max(film, wet);
	}
	if (depth < 0) {
		light = 0.66 * (1.0 - 0.70 * smoothstep(5.0, 10.0, length(world.xz)));
	}
	float damp = max(film * 0.91, smoothstep(0.58, 0.75, dirt + 0.1 * strata - 0.04 * grit));
	ALBEDO = surface * light * (1.0 - shade * 0.85);
	METALLIC = iron * (0.29 + 0.25 * wear);
	ROUGHNESS = clamp(0.94 - 0.14 * wear - 0.38 * damp - 0.33 * salt - 0.15 * iron - 0.12 * bevel, 0.27, 1.0);
	SPECULAR = light * (0.38 + 0.3 * damp) * (1.0 - shade * 0.75);
	vec3 emission = tint * (hot * 2.65 + salt * 0.06);
#ifndef VILLAGE
	if (wet_vault && ashlar) {
		// In der Halle sind die flachen Bänder und Rauten aus Messing.
		if (dimensions.y < 0.008) {
			emission += tint * (0.096 + 0.19 * grit);
		} else {
			float crest = smoothstep(0.28, 0.69, grit + 0.27 * (relief.g - 1.0));
			emission += (surface * 0.056 + bevel * (0.021 + 0.22 * crest)) * vec3(0.72, 0.81, 1.0);
		}
	}
	// Indirektes Licht der Seitenschiffe. Der obere Teil eines Bogens hebt
	// sich gegen die Tiefe ab, unter den Simsen bleibt der Schlagschatten.
	float sky = clamp((mat3(INV_VIEW_MATRIX) * NORMAL).y * 0.46 + 0.54, 0.0, 1.0);
	float height_light = smoothstep(0.28, 3.8, world.y);
	vec3 ambient = bounce_tint;
	// Lichtfarbe nur im Stein verändern. Pilgerlicht, Figuren, Warnungen und
	// das Eigenleuchten der Glut bleiben vom Materialprofil unabhängig.
	if (graded && hot == 0.0) {
		float gray = dot(surface, vec3(0.2126, 0.7152, 0.0722));
		vec3 low = mix(tones[0], tones[1], smoothstep(0.0144, 0.117, gray));
		vec3 grade = mix(low, tones[2], smoothstep(0.117, 0.434, gray));
		ALBEDO = mix(ALBEDO, dot(ALBEDO, vec3(0.2126, 0.7152, 0.0722)) * grade, 0.73);
		ambient = dot(ambient, vec3(0.2126, 0.7152, 0.0722)) * grade;
	}
	// Dunkle Gussplatten reflektieren am Rand noch Streiflicht. Schiefer und
	// Salz im zweiten Schacht sind dagegen stumpfer als unter dem Dorf.
	// Bei der orthogonalen Kamera entspricht die zweite Diagonale 2 / Bildhöhe.
	float overview = 1.0 - smoothstep(0.042, 0.13, abs(PROJECTION_MATRIX[1][1]));
	float distant = (1.0 - focus) * rim * sky * overview;
	if (depth == 2) {
		ALBEDO += vec3(0.012, 0.016, 0.019) * distant;
	} else if (graded) {
		ALBEDO *= 1.0 - 0.49 * distant;
	}
	float bounce = (0.18 + height_light * 0.51) * (0.39 + 0.61 * sky);
	// An den gegossenen Bodenplatten bleibt ein kalter Grat zwischen den Fugen.
	emission += (mix(surface, tint, 0.18) * bounce + 0.12 * iron * bevel * sky) * ambient * (1.0 - shade);
	if (carved) {
		// In den Modellen trägt die zweite UV-Komponente den Metallanteil.
		float metal = UV.y;
		float polish = metal * (0.63 + 0.37 * wear);
		float grazing = pow(1.0 - clamp(dot(NORMAL, VIEW), 0.0, 1.0), 3.0);
		ALBEDO = mix(ALBEDO, tint * light, 0.58 * metal);
		METALLIC = max(METALLIC, 0.65 * polish);
		ROUGHNESS = mix(ROUGHNESS, UV.x, polish);
		emission += polish * (tint * (0.14 + 0.19 * sky) * polish_energy + ambient * grazing * 0.58);
		if (wet_vault) {
			emission += gilding(tint, metal, sky, grit - 0.5);
			emission += hot * vec3(3.2, 1.42, 0.4);
			// Licht an Steinflanken, Stufen und Sockeln, auch außerhalb der Fackelkegel.
			float flecks = smoothstep(0.35, 0.81, grit + 0.43 * (relief.g - 1.0));
			vec3 silver = vec3(0.59, 0.76, 1.0);
			emission += surface * silver * (0.075 + 0.098 * sky) * (1.0 - metal);
			float slope_light = 1.0 - smoothstep(0.01, 0.09, abs(sky - 0.85));
			emission += silver * (0.016 + 0.24 * flecks * flecks) * (grazing + 0.18 * sky + slope_light * 0.79);
		}
		// Lichtdurchlässige Einsätze tragen in Blender die Rauheit von Glas.
		float glass = 1.0 - smoothstep(0.004, 0.014, abs(UV.x - 0.29));
		emission += glass * tint * (1.15 + 0.39 * strata);
	}
#endif
	if (depth == 2 && hot > 0.0) {
		// In der Schmelze treiben dunkle Schlackenfilme über dem heißen Kern.
		vec2 flow = plane * 0.36 + TIME * vec2(0.064, 0.119);
		float heat = smoothstep(0.27, 0.77, texture(grain, flow).r + (grit - 0.5) * 0.34);
		emission = mix(vec3(0.27, 0.009, 0.0), vec3(5.1, 1.12, 0.089), heat * heat);
		if (world.y < 0.02) {
			emission *= 0.47 * (1.0 - smoothstep(half_room.y - 2.4, half_room.y - 0.04, abs(world.z)));
		}
	}
#ifndef VILLAGE
	if (decay && hot == 0.0) {
		// Feuchtigkeit zieht über Fugen und unter Beschlägen in langen Bahnen nach unten.
		vec2 trail = world.xz + shift + world.y * vec2(0.014, 0.038);
		float streaks = texture(grain, trail * 0.19).r;
		float patches = texture(grain, plane * 0.018).r;
		float base = 1.0 - smoothstep(0.06, 1.1, world.y);
		float stain = mix(patches, mix(streaks, dirt, face.y), 0.47);
		vec3 marks = deposits(plane, stain, grit, wall * 0.65 + base * 0.23 + bevel * 0.4);
		if (carved) {
			// Die Gesteinsrisse enden an Schienen, Beschlägen und Geräten.
			marks *= vec3(0.21, 0.77, 0.51);
		}
		vec3 silt = vec3(0.055, 0.031, 0.014);
		vec3 crust = vec3(0.095, 0.122, 0.04);
		if (depth == 1) {
			silt = vec3(0.049, 0.027, 0.017);
			crust = vec3(0.21, 0.26, 0.23);
		} else if (depth == 2) {
			silt = vec3(0.024, 0.013, 0.011);
			crust = vec3(0.23, 0.054, 0.011);
		}
		vec3 residue = (silt * marks.y + crust * marks.z) * grit * (0.24 + 1.21 * strata) * relief;
		float cover = clamp(max(marks.y, marks.z), 0.0, 1.0);
		float cavity = 1.0 - 0.96 * marks.x;
#ifndef FADE_OUT
		// Alte Rußfahnen bleiben auch über längst erloschenen Feuern stehen.
		vec2 rear_wall = world.xz + half_room;
		vec2 delta = min(abs(world.xz - sockets.xz), abs(world.xz - sockets.yw));
		vec2 soot = delta + 1.4 * max(rear_wall.yx - 0.16, vec2(0.0));
		float smoke = min(soot.x, soot.y) + 0.71 * (strata - 0.5) + 0.26 * (grit - 0.5);
		float plume = 1.0 - smoothstep(0.07, 0.23 + 0.18 * max(0.0, world.y), smoke);
		cavity *= 1.0 - 0.9 * plume * smoothstep(1.38, 2.15, world.y);
#endif
		ALBEDO = (ALBEDO * (1.0 - 0.87 * cover) + residue * light * (1.0 - shade)) * cavity;
		emission = (emission * (1.0 - 0.86 * cover) + residue * (0.01 + 0.05 * sky) * light) * cavity;
		ROUGHNESS = mix(ROUGHNESS, 0.96, cover);
		METALLIC *= 1.0 - cover;
		SPECULAR *= cavity * (1.0 - 0.83 * cover);
	}
	if (cooled && hot > 0.0) {
		emission = bounce_tint * 0.017;
		ALBEDO *= 0.11;
	}
#endif
	EMISSION = emission * rim;
#ifdef FADE_OUT
	if (faded_pixel(FRAGCOORD.xy)) {
		discard;
	}
#endif
}
