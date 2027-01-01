// Reflex des hellen Horizonts in getriebenem Messing. Der Materialcode
// grenzt die Vergoldung gegen Stahl, die Grundfarbe gegen Grünspan ab.
vec3 gilding(vec3 dye, float metal, float tilt, float flecks) {
	float gold = smoothstep(0.60, 0.64, metal) * smoothstep(0.013, 0.12, dye.r - dye.g);
	float band = 1.0 - smoothstep(0.01, 0.092, abs(tilt - 0.68 + flecks * 0.46));
	float light = (0.037 + 0.23 * tilt + 1.1 * band) * max(0.11, 1.0 + 4.65 * flecks);
	return gold * light * (dye * vec3(1.0, 0.76, 0.55) + vec3(0.17, 0.092, 0.035));
}
