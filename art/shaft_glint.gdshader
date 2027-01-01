shader_type spatial;
render_mode unshaded, blend_add, depth_draw_never, shadows_disabled, cull_disabled;

uniform sampler2D grain : repeat_enable, filter_linear_mipmap;
uniform int floor_no;
uniform vec3 tint : source_color;
uniform float energy;
uniform vec4 exits;

varying vec2 world;

void vertex() {
	world = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xz;
}

// Zwei offene, ruhende Handflächen. Der angreifende Abdruck hat seine
// eigene Bewegung und bleibt unabhängig von den Abdrücken im Boden.
float handprint(vec2 p) {
	p.x = abs(p.x) - 0.39;
	float palm = length((p - vec2(0.0, 0.16)) * vec2(1.0, 0.85)) - 0.21;
	float thumb = length(vec2(p.x + 0.2 - p.y * 0.54, p.y * 0.37)) - 0.073;
	float fingers = 1.0;
	for (int i = 0; i < 4; i++) {
		float offset = float(i) * 0.114 - 0.17;
		float y = clamp(p.y, -0.5 + abs(offset) * 0.76, 0.09);
		fingers = min(fingers, distance(p, vec2(offset * (1.0 - y * 0.4), y)) - 0.042);
	}
	return min(palm, min(thumb, fingers));
}

void fragment() {
	vec2 p = UV * 2.0 - 1.0;
	float ripple = texture(grain, p * vec2(0.31, 1.12) + TIME * vec2(0.015, 0.089)).r;
	float grainy = texture(grain, p * vec2(0.63, 2.2)).r;
	vec2 q = p + (ripple - 0.5) * vec2(0.14, 0.08);
	float streak = 0.0;
	float r = length(p);
	if (floor_no <= 3) {
		// Ein schmales Sprossenfenster spiegelt sich zwischen den Bohlen.
		q.x += q.y * 0.22;
		float panes = smoothstep(0.004, 0.032, min(abs(q.x), abs(q.y)));
		streak = panes * (1.0 - smoothstep(0.27, 0.31, abs(q.x)))
				* (1.0 - smoothstep(0.55, 0.68, abs(q.y)));
		streak *= smoothstep(0.29, 0.7, ripple) * (floor_no == 3 ? 0.09 : 0.35);
	} else if (floor_no == 4) {
		// Unter dem Riegel liegt nur noch ein schmaler Lichtsaum.
		streak = (1.0 - smoothstep(0.007, 0.026, abs(p.y))) * (1.0 - smoothstep(0.51, 0.59, abs(p.x)));
	} else if (floor_no == 5) {
		// Fahle Strohhälme im Staub der Rinne.
		vec2 straw = fract(vec2(p.x * 17.0 + p.y * 1.8, p.y * 2.8 + p.x)) - 0.5;
		streak = float(abs(straw.x) < 0.11 && abs(straw.y) < 0.34) * smoothstep(0.39, 0.73, grainy) * 0.34;
	} else if (floor_no == 6) {
		vec2 sieve = abs(fract(p * 7.0) - 0.5);
		streak = 0.22 * (1.0 - smoothstep(0.02, 0.14, min(sieve.x, sieve.y)));
	} else if (floor_no == 7) {
		float ropes = smoothstep(0.032, 0.051, abs(abs(p.x) - 0.29));
		streak = ropes * (1.0 - smoothstep(0.06, 0.23, abs(p.y + p.x * 0.52))) * 0.38;
	} else if (floor_no == 8) {
		float pan = length(vec2(abs(p.x) - 0.41, p.y));
		streak = 0.41 * (1.0 - smoothstep(0.006, 0.022, abs(pan - 0.32)));
	} else if (floor_no == 9) {
		// Sägeschnitte über dem Schiefer.
		streak = float(abs(p.x) < 0.58 && abs(p.y) < 0.56) * pow(abs(sin(p.y * 19.0 + p.x * 11.0)), 42.0) * 0.19;
	} else if (floor_no == 10) {
		float rim = abs(r - 0.43 - 0.04 * sin(atan(p.y, p.x) * 12.0));
		streak = 0.45 * (1.0 - smoothstep(0.012, 0.039, rim));
	} else if (floor_no == 11) {
		streak = float(abs(p.y) < 0.6 && abs(p.x) < 0.5) * pow(abs(sin(p.x * 18.0)), 26.0) * 0.085;
	} else if (floor_no == 12 || floor_no == 37) {
		// Der kalte Grat an der abgezogenen Welle.
		float line = p.y + sin(p.x * 13.0 + TIME * 1.5) * 0.036;
		streak = float(abs(p.x) < 0.83) * (1.0 - smoothstep(0.006, 0.025, abs(line))) * 0.72;
	} else if (floor_no == 13) {
		// Fischritzung im Bärensiegel, silbern auf dem Rücken.
		float back = abs(abs(p.y) - 0.21 * cos(4.0 * p.x));
		streak = float(abs(p.x) < 0.6) * (1.0 - smoothstep(0.01, 0.025, back)) * (0.25 - p.y);
	} else if (floor_no == 14) {
		vec2 hammer = abs(vec2(abs(p.x) - 0.34, p.y));
		streak = float(hammer.x < 0.12 && hammer.y < 0.33) * grainy * 0.053;
	} else if (floor_no == 15) {
		// Glatte Halbmonde auf der Hörwand, ohne Pfeil oder Schraffur.
		float wave = fract(r * 3.3 - TIME * 0.36);
		streak = smoothstep(0.08, 0.26, p.y) * smoothstep(0.7, 0.94, wave) * 0.54;
	} else if (floor_no == 16) {
		streak = 0.025 * grainy * grainy;
	} else if (floor_no == 17) {
		float step_edge = fract(p.y * 3.0);
		streak = float(abs(p.x) < 0.49 && abs(p.y) < 0.71) * smoothstep(0.905, 0.99, step_edge) * 0.38;
	} else if (floor_no == 18) {
		streak = pow(abs(cos(atan(p.y, p.x) * 4.0)), 42.0) * (1.0 - r) * 0.085;
	} else if (floor_no == 19) {
		streak = (1.0 - smoothstep(0.048, 0.12, abs(abs(p.x) - 0.36))) * grainy * 0.14;
	} else if (floor_no == 20) {
		streak = (1.0 - smoothstep(-0.02, 0.012, handprint(p))) * (0.15 + grainy * 0.29);
	} else if (floor_no == 21) {
		// Unter dem Kiel spiegeln sich die Spanten im Wasser.
		float rib = abs(fract(q.y * 3.0) - 0.5);
		streak = float(abs(q.x) < 0.68) * (1.0 - smoothstep(0.06, 0.15, rib)) * ripple * 0.58;
	} else if (floor_no == 22) {
		float hole = length(vec2(fract(3.0 * q.x) - 0.5, q.y * 1.8));
		streak = (1.0 - smoothstep(0.21, 0.32, hole)) * 0.51;
	} else if (floor_no == 23) {
		streak = pow(abs(cos(q.y * 9.42478)), 32.0) * 0.03;
	} else if (floor_no == 24) {
		float grate = abs(fract(p.x * 4.0) - 0.5);
		streak = float(abs(p.x) < 0.52 && abs(p.y) < 0.47) * (1.0 - smoothstep(0.022, 0.089, grate)) * 0.47;
	} else if (floor_no == 25) {
		streak = (1.0 - smoothstep(0.013, 0.042, abs(r - 0.38))) * 0.57;
	} else if (floor_no == 26) {
		// Kohleabrieb und vereinzelte Fasern auf der Rückseite.
		vec2 fibre = fract(p * vec2(3.0, 28.0) + vec2(0.0, p.x)) - 0.5;
		streak = float(abs(fibre.y) < 0.16 && abs(fibre.x) < 0.34) * smoothstep(0.43, 0.81, grainy) * 0.5;
	} else if (floor_no == 27) {
		streak = smoothstep(0.39, 0.73, ripple) * 0.048;
	} else if (floor_no == 28) {
		float stem = abs(fract(4.0 * p.x) - 0.5);
		float serif = abs(abs(p.y) - 0.127);
		float edge = min(stem, max(serif * 4.0, stem - 0.24));
		streak = float(abs(p.x) < 0.51 && abs(p.y) < 0.14) * (1.0 - smoothstep(0.03, 0.082, edge)) * 0.61;
	} else if (floor_no == 29) {
		float linen = sin(p.y * 19.0 + 1.4 * cos(p.x * 6.0));
		streak = float(abs(p.x) < 0.59 && abs(p.y) < 0.41) * (0.12 + linen * 0.12) * grainy;
	} else if (floor_no == 30) {
		vec2 sole = vec2(abs(p.x) - 0.157, p.y + sign(p.x) * 0.227);
		float boot = min(length(sole * vec2(1.0, 0.57)), length(sole - vec2(0.0, 0.26)) + 0.011);
		streak = (1.0 - smoothstep(0.061, 0.099, boot)) * (0.5 + p.x) * grainy * 0.67;
	} else if (floor_no == 31) {
		streak = (1.0 - smoothstep(0.007, 0.024, abs(handprint(p)))) * (0.58 + grainy * 0.33);
	} else if (floor_no == 33) {
		float cut = abs(fract(4.0 * p.x) - 0.5);
		streak = float(abs(p.x) < 0.48 && abs(p.y) < 0.08) * (1.0 - smoothstep(0.026, 0.069, cut)) * 0.53;
	} else if (floor_no == 34) {
		streak = (1.0 - smoothstep(0.012, 0.04, abs(q.y + q.x * 0.21))) * grainy * 0.59;
	} else if (floor_no == 35) {
		streak = (1.0 - smoothstep(0.011, 0.067, abs(q.y))) * ripple * 0.89;
	} else if (floor_no == 36) {
		// Nur der nasse Rand des Hochsteins glänzt.
		float edge = max(abs(p.x) - 0.45, abs(p.y) - 0.34);
		streak = (1.0 - smoothstep(0.012, 0.045, abs(edge))) * ripple * 0.53;
	} else if (floor_no == 38) {
		// Kerze, Kelle, Zange und Kette lassen vier dunkle Aussparungen.
		vec2 h = vec2(fract(3.0 * p.x) - 0.5, p.y);
		float cut = abs(h.x) - 0.113;
		if (p.x > 0.333) {
			cut = abs(length(h * vec2(0.52, 1.49)) - 0.17) - 0.048;
		} else if (p.x > 0.0) {
			cut = abs(abs(h.x) - abs(0.92 * h.y)) - 0.057;
		} else if (p.x > -0.333) {
			cut = min(abs(h.x) - 0.06, length(h * vec2(0.53, 1.0) + vec2(0.0, 0.147)) - 0.17);
		}
		float tools = smoothstep(0.0, 0.03, cut) + smoothstep(0.22, 0.24, abs(h.y));
		streak = float(abs(p.x) < 0.66 && abs(p.y) < 0.29) * min(1.0, tools) * grainy * 0.73;
	} else if (floor_no == 39) {
		vec2 ways = vec2(world.x > 0.0 ? exits.x : exits.y, world.y > 0.0 ? exits.z : exits.w);
		float dirt = texture(grain, world * vec2(0.41, 1.32)).r;
		// In die Salzplatten neben den Schienen geritzt.
		vec2 nick = max(vec2(0.0), 0.19 - mod(abs(world), 1.56));
		vec2 line = abs(abs(world.yx) - 0.91 - nick * 0.82);
		vec2 marks = 1.0 - smoothstep(vec2(0.011), vec2(0.049), line);
		streak = min(1.0, dot(ways * smoothstep(vec2(0.18), vec2(0.84), abs(world)), marks)) * (0.32 + dirt);
		grainy = dirt;
	} else if (floor_no == 40) {
		float edge = abs(abs(p.x) - 0.39);
		streak = (1.0 - smoothstep(0.01, 0.04, edge)) * smoothstep(0.38, 0.76, grainy) * 0.35;
	}
	ALBEDO = tint * energy * streak * (0.25 + 0.58 * grainy);
	ALPHA = 1.0 - smoothstep(0.66, 1.0, r);
}
