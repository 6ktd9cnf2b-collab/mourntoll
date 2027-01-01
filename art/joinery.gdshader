shader_type spatial;
#include "res://art/gilding.gdshaderinc"

uniform bool worn = false;
uniform sampler2D grain : repeat_enable, filter_linear_mipmap;
uniform sampler2D surfaces : repeat_disable, filter_linear_mipmap;
instance uniform float bridge_side = 0.0;
instance uniform bool coals = false;
varying vec3 local;
varying vec2 pattern;
varying flat vec2 cell;

void vertex() {
	local = VERTEX;
	vec3 dye = COLOR.rgb;
	bool timber = UV.y < 0.1 && UV.x < 0.61 && dye.r > dye.b * 1.3;
	bool slate = UV.y > 0.5 && dye.b > dye.r;
	cell = timber ? vec2(1.0) : vec2(float(slate), float(UV.y > 0.5 && !slate));
	// Die Adern folgen den Balken und Planken im lokalen Modellraum.
	vec2 upright = vec2(VERTEX.y, VERTEX.x + VERTEX.z);
	vec2 level = VERTEX.zx;
	pattern = (abs(NORMAL.y) > 0.65 ? level : upright) * (timber ? vec2(0.26, 0.43) : vec2(0.32));
	COLOR.rgb = pow(dye, vec3(2.2));
}

void fragment() {
	vec2 plane = local.xz + local.y * vec2(0.64, 0.87);
	float rain = texture(grain, plane * 0.27).r;
	float grit = texture(grain, plane * 1.93).r;
	vec2 uv = abs(fract(pattern + 0.014 * rain) * 2.0 - 1.0);
	vec3 scan = texture(surfaces, cell * 0.5 + 0.017 + uv * 0.466).rgb;
	float mean = mix(mix(0.53, 0.39, cell.x), 0.27, cell.y);
	float texture_value = clamp(scan.g / mean, 0.19, 1.72);
	float wear = (grit - 0.5) * 0.41 + (rain - 0.5) * 0.45;
	float h = 0.56 * scan.g + wear;
	vec2 slope = clamp(vec2(dFdx(h), dFdy(h)), vec2(-0.15), vec2(0.15));
	NORMAL = normalize(NORMAL - vec3(slope, 0.0));
	float tilt = (mat3(INV_VIEW_MATRIX) * NORMAL).y;
	float sky = clamp(tilt, 0.0, 1.0);
	float wet = smoothstep(0.18, 0.69, rain + wear) * sky;
	float metal = UV.y;
	float cloth = smoothstep(0.75, 0.86, UV.x);
	float glass = 1.0 - smoothstep(0.0, 0.01, abs(UV.x - 0.29));
	vec3 dye = COLOR.rgb;
	if (worn) {
		float grey = dot(dye, vec3(0.32, 0.54, 0.14));
		dye = mix(vec3(grey) * vec3(0.97, 0.85, 0.72), dye, 0.23);
		if (local.y > 1.85 && local.z > 0.0) {
			dye = vec3(0.44, 0.38, 0.29) * (0.65 + wear + grey * 0.36);
		}
	}
	float relief = mix(0.04 + 0.9 * texture_value, 0.6 + 0.4 * texture_value, max(glass, cloth));
	ALBEDO = dye * relief * max(0.24, 0.59 + wear - 0.17 * wet);
	ROUGHNESS = clamp(UV.x - 0.26 * wet - wear * 0.32, 0.19, 0.91);
	SPECULAR = 0.35 + glass * 0.45 + 0.22 * wet;
	METALLIC = metal * 0.82;
	float glitter = smoothstep(0.49, 0.84, grit + 0.15 * (texture_value - 1.0));
	float rim = pow(1.0 - clamp(dot(NORMAL, VIEW), 0.0, 1.0), 3.0);
	vec3 reflected = vec3(0.39, 0.62, 0.97) * (0.009 + 0.46 * glitter * glitter) * (wet + rim * 0.55);
	// Offener Himmel über den nassen Bohlen, Streiflicht an den Schieferkanten.
	if (bridge_side != 0.0) {
		float gap = local.x - 0.72 + 0.24 * wear;
		float grain_light = (0.11 + wet) * (0.15 + 2.59 * glitter) * sky * cell.x * cell.y;
		reflected += vec3(0.44, 0.63, 1.0) * exp2(-21.0 * gap * gap) * grain_light;
		// Am Weststeg fällt nur durch das Werkstattfenster warmes Licht.
		if (bridge_side < 0.0) {
			float pane = local.x - 1.52 + wear * 0.36;
			reflected += vec3(1.0, 0.37, 0.081) * exp2(-16.0 * pane * pane) * grain_light * 1.39;
		}
	} else {
		float slate = cell.x * (1.0 - cell.y);
		float edge = smoothstep(0.24, 0.67, sky) * (1.0 - smoothstep(0.69, 0.95, sky));
		float flash = smoothstep(0.4, 0.76, rain + 0.23 * grit);
		reflected += vec3(0.47, 0.68, 0.99) * slate * (0.39 * edge + 0.21 * wet) * (0.098 + glitter) * flash;
	}
	EMISSION = reflected + gilding(dye, metal, 0.54 + 0.46 * tilt, wear)
		+ dye * (0.039 + 0.18 * cloth + 0.23 * glass + metal * 0.15) * (0.45 + 0.55 * sky);
	if (coals) {
		float heat = smoothstep(0.31, 0.77, grit + 0.42 * wear + 0.09 * sin(3.1 * TIME + rain * 21.0));
		EMISSION = dye * vec3(3.9, 1.49, 0.48) * heat * heat + vec3(0.15, 0.011, 0.0);
		if (worn) { EMISSION *= 0.39; }
	}
}
