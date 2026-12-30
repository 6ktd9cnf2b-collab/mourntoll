uniform vec4 landing;
uniform float landing_height;
uniform float gradient;

// Die Markierung berührt die Vorderkanten der Stufen. Entlang der
// Ecken bestimmt die jeweils weiter entfernte Podestkante die Höhe.
float floor_offset(vec3 world) {
	if (landing_height <= 0.0) {
		return 0.0;
	}
	vec2 distance_to_edge = abs(world.xz - landing.xy) - landing.zw;
	float run = max(0.0, max(distance_to_edge.x, distance_to_edge.y));
	return max(0.0, landing_height - run * gradient) + 0.035 - world.y;
}
