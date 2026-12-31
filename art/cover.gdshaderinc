// Eine feste Schwelle pro Bildpunkt hält alle Schichten eines Aufbaus
// zusammen. Auch im Mobile-Renderer bleibt der Tiefentest erhalten.
instance uniform float fade_out = 0.0;

bool faded_pixel(vec2 pixel) {
	return fade_out > 0.0 && fade_out > fract(52.982 * fract(dot(floor(pixel), vec2(0.06711, 0.00584))));
}
