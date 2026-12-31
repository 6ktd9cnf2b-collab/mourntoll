shader_type spatial;

// Die Eigenhelligkeit erhält im Schatten das Siegel und die Seltenheitskrone.
void fragment() {
	vec3 dye = pow(COLOR.rgb, vec3(2.2));
	ALBEDO = dye;
	ROUGHNESS = UV.x;
	METALLIC = UV.y;
	EMISSION = dye * (0.43 + 0.19 * UV.y);
}
