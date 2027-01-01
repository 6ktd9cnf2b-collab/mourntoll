shader_type spatial;

uniform sampler2D grain : repeat_enable, filter_linear_mipmap;
uniform sampler2D surfaces : repeat_disable, filter_linear_mipmap;
varying vec2 world;
varying vec2 cut;
varying vec2 local;

void vertex() {
	world = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xz;
	local = VERTEX.xz;
	cut = world + fract(MODEL_MATRIX[3].xz * vec2(0.73, 0.39)) * 3.4;
}

void fragment() {
	// Die Adern folgen dem einzelnen Stein. Der nasse Film überspannt die Fugen.
	float rain = texture(grain, world * 0.077).r;
	float grit = texture(grain, cut * 0.75).r;
	vec2 uv = abs(fract(cut * 0.23) * 2.0 - 1.0);
	vec3 slate = texture(surfaces, vec2(0.017) + uv * 0.466).rgb;
	float rim = max(abs(local.x), abs(local.y));
	float bevel = smoothstep(0.398, 0.49, rim + (grit - 0.5) * 0.033);
	float wet = smoothstep(0.46, 0.64, rain + 0.18 * (grit - 0.5)) * (1.0 - bevel);
	float relief = 0.49 * grit + 0.73 * slate.g;
	vec2 slope = clamp(vec2(dFdx(relief), dFdy(relief)), vec2(-0.15), vec2(0.15));
	NORMAL = normalize(NORMAL - vec3(slope, 0.0) * (0.73 - wet * 0.33));
	vec3 stone = pow(COLOR.rgb, vec3(2.2)) * (vec3(0.36, 0.43, 0.51) + 1.38 * slate);
	ALBEDO = stone * (0.63 + 0.48 * grit) * (1.0 - 0.46 * bevel - 0.36 * wet);
	ROUGHNESS = 0.83 - 0.48 * wet - 0.15 * grit;
	SPECULAR = 0.24 + 0.31 * wet;
}
