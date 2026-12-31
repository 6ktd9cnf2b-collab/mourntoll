shader_type spatial;
render_mode unshaded, shadows_disabled, cull_disabled;

uniform sampler2D grain : repeat_enable, filter_linear_mipmap;
uniform bool ready;
uniform float charge;
uniform float heat;
varying vec2 point;

void vertex() {
	point = VERTEX.xz;
}

void fragment() {
	// Große Pfeile und engere Schraffur heben die Rinne vom Blutkreis ab.
	float x = abs(point.x);
	float arrow = abs(fract((point.y + 0.74 * x) / 1.65) - 0.5);
	float chevron = (1.0 - smoothstep(0.045, 0.075, arrow)) * (1.0 - smoothstep(0.46, 0.51, x));
	float stripe = abs(fract((point.y + 0.74 * x) / 0.41) - 0.5);
	float hatch = step(0.52, x) * smoothstep(0.18, 0.32, stripe);
	float border = step(0.493, max(abs(UV.x - 0.5), abs(UV.y - 0.5)));
	float rim = max(chevron, border);
	bool warning = charge >= 0.0;
	float front = warning ? 1.0 - smoothstep(0.0, 0.018, abs(UV.y - charge)) : 0.0;
	float mark = max(max(rim, front), warning ? hatch * 0.65 : 0.0);
	// Das Schmelzbad kühlt von den Rändern ab. Die Spielzeit steht in der Pause still.
	vec2 flow = point * vec2(0.36, 0.11) + vec2(0.0, heat * 0.31);
	float streak = texture(grain, flow).r + 0.42 * texture(grain, 2.4 * flow).r;
	float lava = smoothstep(0.38, 1.04, streak - 0.11 * x + 0.2 * (heat - 1.0));
	vec3 melt = mix(vec3(0.23, 0.014, 0.005), vec3(1.4, 0.43, 0.01), lava);
	melt += smoothstep(0.76, 1.0, lava) * vec3(0.28, 0.48, 0.39);
	vec3 ember = mix(vec3(0.54, 0.043, 0.008), vec3(1.0, 0.78, 0.36), front);
	vec3 ink = warning ? ember : vec3(0.16, 0.085, 0.03);
	ALBEDO = mix(mix(ink, vec3(1.0, 0.82, 0.55), mark), melt, heat);
	ALPHA = warning ? mix(0.35, 0.92, mark) : max(heat, rim * (ready ? 0.63 : 0.13));
}
