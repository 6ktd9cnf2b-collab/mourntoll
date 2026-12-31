shader_type spatial;
render_mode unshaded, shadows_disabled, cull_disabled;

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
	float hatch = step(0.52, x) * step(0.5, fract((point.y + 0.74 * x) / 0.41));
	float border = step(0.493, max(abs(UV.x - 0.5), abs(UV.y - 0.5)));
	float rim = max(chevron, border);
	bool warning = charge >= 0.0;
	float front = warning ? 1.0 - smoothstep(0.0, 0.018, abs(UV.y - charge)) : 0.0;
	float mark = max(max(rim, front), warning ? hatch * 0.65 : 0.0);
	vec3 ember = mix(vec3(0.85, 0.07, 0.012), vec3(1.0, 0.78, 0.36), front);
	vec3 ink = warning ? ember : vec3(0.16, 0.085, 0.03);
	ALBEDO = mix(mix(ink, vec3(1.0, 0.82, 0.55), mark), ember + 0.27 * hatch, heat);
	ALPHA = warning ? mix(0.35, 0.92, mark) : max(heat, rim * (ready ? 0.63 : 0.13));
}
