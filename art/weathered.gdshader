shader_type spatial;

uniform sampler2D surfaces : repeat_disable, filter_linear_mipmap;
uniform sampler2D grain : repeat_enable, filter_linear_mipmap;
varying vec3 world;
varying vec2 uv_meter;
varying flat vec2 cell;

void vertex() {
	vec3 size = vec3(length(MODEL_MATRIX[0].xyz), length(MODEL_MATRIX[1].xyz), length(MODEL_MATRIX[2].xyz));
	vec3 side = abs(NORMAL);
	float chip = fract(dot(MODEL_MATRIX[3].xyz, vec3(3.43, 2.78, 4.12)) + dot(sign(VERTEX), vec3(0.21, 0.33, 0.43)));
	float bevel = min(COLOR.a > 0.8 ? 0.024 + 0.058 * chip : 0.033, 0.27 * min(size.x, min(size.y, size.z)));
	VERTEX = sign(VERTEX) * (0.5 - (1.0 - side) * bevel / size);
	world = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
	vec3 p = VERTEX * size;
	// Im Alphakanal des Bauteils stehen Holz, Schiefer oder Bruchstein.
	bool timber = COLOR.a < 0.4;
	cell = timber ? vec2(1.0) : vec2(float(COLOR.a < 0.8), 0.0);
	if (timber) {
		uv_meter = size.y > size.z ? vec2(p.y, p.x + p.z) : vec2(p.z, p.x + p.y);
		uv_meter *= vec2(0.58, 1.77);
	} else {
		uv_meter = p.xz + p.y * vec2(0.49, 0.92);
	}
	uv_meter += fract(MODEL_MATRIX[3].xz * vec2(1.43, 2.71)) * 3.8;
}

void fragment() {
	vec2 plane = world.xz + world.y * vec2(0.56, 0.71);
	float rain = texture(grain, plane * 0.15).r;
	float grit = texture(grain, plane * 1.17).r;
	vec2 uv = abs(fract(uv_meter * 0.192 + 0.007 * rain) * 2.0 - 1.0);
	vec3 scan = texture(surfaces, cell * 0.5 + 0.017 + uv * 0.466).rgb;
	float pattern = scan.g / mix(0.53, mix(0.39, 0.27, cell.y), cell.x);
	float weather = clamp(0.81 * pattern + grit * 0.81 + rain * 0.52 - 0.41, 0.22, 1.74);
	float foot = smoothstep(0.0, 0.73, world.y + 0.36 * (rain - 0.5));
	vec2 slope = clamp(vec2(dFdx(weather), dFdy(weather)), vec2(-0.18), vec2(0.18));
	NORMAL = normalize(NORMAL - vec3(slope, 0.0));
	float sky = max(0.0, (mat3(INV_VIEW_MATRIX) * NORMAL).y);
	float film = smoothstep(0.32, 0.75, rain + 0.18 * grit) * sky;
	ALBEDO = COLOR.rgb * weather * (0.52 + foot * 0.48);
	float moss = (1.0 - cell.x) * smoothstep(0.68, 0.82, rain + 0.29 * (grit - 0.5));
	ALBEDO *= mix(vec3(1.0), vec3(0.56, 0.67, 0.38), moss);
	ROUGHNESS = 0.87 - 0.59 * film;
	SPECULAR = 0.36 + 0.33 * film;
	EMISSION = vec3(0.05, 0.061, 0.08) * film * (0.27 + grit);
}
