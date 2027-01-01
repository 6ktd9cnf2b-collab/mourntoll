shader_type spatial;
render_mode unshaded, blend_add, depth_draw_never, shadows_disabled;

uniform sampler2D grain : repeat_enable, filter_linear_mipmap;
instance uniform float fade_out = 0.0;
uniform vec4 landing = vec4(0.0);
varying vec2 world;

void vertex() {
	world = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xz;
}

void fragment() {
	vec2 view = vec2(world.x - world.y, world.x + world.y);
	float ripple = texture(grain, view * vec2(0.135, 0.58)).r;
	float grit = texture(grain, world * 0.97).r;
	vec2 p = UV * 2.0 - 1.0;
	p.x += (ripple - 0.5) * 0.62;
	float crest = smoothstep(0.42, 0.69, ripple * 0.58 + grit * 0.42);
	float beam = exp2(-14.0 * p.x * p.x - 6.0 * p.y * p.y);
	ALBEDO = COLOR.rgb * (0.14 + 4.26 * crest * crest);
	if (landing.z > landing.x) {
		vec2 gap = min(world - landing.xy, landing.zw - world);
		beam *= smoothstep(0.0, 0.055, min(gap.x, gap.y));
	}
	ALPHA = beam * COLOR.a * (1.0 - fade_out);
}
