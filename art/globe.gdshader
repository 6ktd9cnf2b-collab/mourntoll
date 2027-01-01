shader_type canvas_item;
render_mode unshaded;

// Graviertes Glockenmetall, Glas und ein waagerechter Flüssigkeitsspiegel.
uniform sampler2D grain : repeat_enable, filter_linear_mipmap;
uniform vec3 pigment : source_color;
uniform float level : hint_range(0.0, 1.0) = 1.0;

float glint(vec2 p, vec2 center, vec2 scale) {
	vec2 d = (p - center) / scale;
	return exp(-dot(d, d));
}

void fragment() {
	vec2 p = (UV - 0.5) * 2.06;
	float r = length(p);
	float edge = max(0.001, fwidth(r));
	float patina = texture(grain, p * 0.37).r;
	float scratches = texture(grain, p * 2.5).r;
	float angle = atan(p.y, p.x + 0.00001);
	float light = dot(p, vec2(-0.49, -0.78));
	// Zwei unterschiedlich geneigte Fassungen mit Nieten im äußeren Reif.
	float band = 0.16 + 0.22 * patina + 0.31 * scratches;
	band += light * (0.34 * sin((r - 0.85) * 76.0) + 0.16);
	band += 0.28 * smoothstep(0.86, 0.995, cos(48.0 * angle)) * smoothstep(0.93, 0.96, r);
	band *= 1.0 - 0.75 * smoothstep(0.52, 0.99, cos((r - 0.92) * 106.0));
	vec3 metal = vec3(0.79, 0.64, 0.46) * band;
	vec2 rivet = vec2((r - 0.914), sin(6.0 * angle) * 0.15);
	metal *= smoothstep(0.027, 0.045, length(rivet));
	metal += vec3(0.97, 0.81, 0.56) * glint(rivet, vec2(-0.006, -0.009), vec2(0.022));

	vec2 q = p / 0.838;
	float rr = dot(q, q);
	float depth = sqrt(max(0.0, 1.0 - rr));
	float y = 1.0 - 2.0 * level;
	float lip = 0.04 * (1.0 - y * y) * (1.0 - q.x * q.x);
	float fill = smoothstep(y - edge, y + edge, q.y + lip);
	float cloud = texture(grain, q * 0.065 + depth * 0.046).r;
	float density = (0.48 + 0.4 * cloud + 0.22 * patina) * (0.56 + 0.5 * depth);
	vec3 wine = pigment * density * (0.8 + 0.45 * q.y);
	wine += pigment * glint(q, vec2(0.19, 0.59), vec2(0.53, 0.29)) * 0.49;
	vec3 glass = mix(vec3(0.043, 0.054, 0.078) * (0.6 + depth), wine, fill);
	float meniscus = 1.0 - smoothstep(0.0, 0.014 + edge, abs(q.y + lip - y));
	glass += (pigment + vec3(0.57)) * meniscus * depth * 0.52;
	glass *= smoothstep(0.0, 0.44, depth);
	glass += (vec3(0.26, 0.24, 0.23) + pigment * 0.24) * pow(1.0 - depth, 1.65);
	float reflection = glint(q, vec2(-0.38, -0.56), vec2(0.27, 0.16));
	reflection += glint(q, vec2(-0.41, -0.59), vec2(0.084, 0.055)) * 1.75;
	reflection += smoothstep(0.51, 0.82, light) * (1.0 - smoothstep(0.0, 0.061, abs(rr - 0.79)));
	reflection += 0.34 * glint(q, vec2(0.51, 0.44), vec2(0.07, 0.045));
	glass += vec3(1.0, 0.94, 0.84) * reflection * 0.43;
	vec3 result = mix(glass, metal, smoothstep(0.838 - edge, 0.838 + edge, r));
	COLOR = vec4(result, 1.0 - smoothstep(1.0 - edge, 1.0, r));
}
