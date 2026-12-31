shader_type spatial;
render_mode unshaded;

uniform vec3 light_color : source_color;
uniform float rise;

void vertex() {
	// Ein gemeinsamer Weg, aber für jeden Würfel eine eigene Starthöhe.
	float y = mod(INSTANCE_CUSTOM.x + rise, 1.5);
	VERTEX.xy = vec2(VERTEX.x - VERTEX.y, VERTEX.x + VERTEX.y) * sqrt(0.5);
	VERTEX *= 0.004 + 0.046 * sin(y * PI / 1.5);
	VERTEX.y += y;
}

void fragment() {
	ALBEDO = light_color;
}
