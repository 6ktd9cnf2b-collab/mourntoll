shader_type canvas_item;
render_mode unshaded;

uniform sampler2D orbs : source_color, filter_linear_mipmap;
uniform bool mana;
uniform float level : hint_range(0.0, 1.0) = 1.0;

void fragment() {
	vec2 p = (UV - 0.5) * 2.0;
	vec2 uv = vec2(mana ? 0.75 : 0.25, 0.5) + p * vec2(0.226, 0.456);
	vec4 orb = texture(orbs, uv);
	float r = length(p);
	float edge = max(fwidth(p.y), 0.001);
	float y = 1.0 - 2.0 * level;
	float lip = 0.04 * (1.0 - y * y) * (1.0 - p.x * p.x);
	float distance_to_surface = p.y + lip - y;
	float fill = smoothstep(-edge, edge, distance_to_surface);
	// Dunkles leeres Glas erhält Glanzlicht und Silberrand.
	float glint = min(orb.r, orb.b);
	vec3 empty = vec3(0.035, 0.067, 0.09) + vec3(glint * 0.58);
	float rim = smoothstep(0.90, 0.95, r);
	vec3 glass = mix(empty, orb.rgb, max(fill, rim));
	glass += (1.0 - smoothstep(0.0, edge * 1.6, abs(distance_to_surface))) * (1.0 - rim) * 0.65;
	COLOR = vec4(glass, orb.a);
}
