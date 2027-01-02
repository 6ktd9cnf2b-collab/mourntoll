shader_type spatial;

// Spielzeit statt TIME, damit auch die Tropfen im Pausenmenü stillstehen.
uniform float elapsed;
uniform float light_gain = 1.0;
varying flat float wet;
const float GRAVITY = 9.81;

void vertex() {
	float t = max(0.0, elapsed - INSTANCE_CUSTOM.x);
	float height = INSTANCE_CUSTOM.y;
	float power = INSTANCE_CUSTOM.z;
	float medium = INSTANCE_CUSTOM.w;
	bool blood = medium < 0.5;
	float seed = fract(float(INSTANCE_ID) * 0.618 + INSTANCE_CUSTOM.x * 17.31);
	vec3 v = vec3(UV.x, UV2.x, UV.y);
	v.x *= seed < 0.5 ? -1.0 : 1.0;
	v.x += (seed - 0.5) * 0.8;
	v *= power * clamp(sqrt(height / 1.25), 0.76, 1.18);
	if (!blood) {
		v += vec3(COLOR.r - 0.5, COLOR.g * 0.72, COLOR.g - 0.5) * 2.4;
	}
	float radius = UV2.y * power;
	float aspect = 1.0;
	float landing = (v.y + sqrt(v.y * v.y + 2.0 * GRAVITY * height)) / GRAVITY;
	float flight = min(t, landing);
	float ground = max(t - landing, 0.0);
	vec3 center = v * flight;
	center.y += height + 0.024 - 0.5 * GRAVITY * flight * flight;
	vec3 direction = v - vec3(0.0, GRAVITY * flight, 0.0);
	float lengthwise;
	vec3 tint;
	wet = 0.0;
	if (blood) {
		float density = clamp(radius * 29.0 + 0.24 * (COLOR.r - 0.5), 0.0, 1.0);
		tint = mix(vec3(0.67, 0.003, 0.009), vec3(0.082, 0.0004, 0.002), density);
		wet = 1.0;
		if (t < landing) {
			// Oberflächenspannung zieht den langen Faden zur Perle zusammen.
			float stretch = 1.0 - smoothstep(0.065, 0.22 + COLOR.g * 0.17, t);
			lengthwise = radius + length(direction) * min(t, 0.005 + 0.046 * stretch * (1.0 - COLOR.b));
			VERTEX.xy *= 1.0 + VERTEX.z * (0.18 + 0.5 * stretch);
			radius *= 1.0 - 0.38 * stretch;
		} else {
			float spread = smoothstep(0.0, 0.055, ground);
			center.xz += v.xz * 0.018 * spread;
			direction = vec3(0.0, 1.0, 0.0);
			radius *= 1.0 + 1.6 * spread;
			aspect += length(v.xz) * 0.24 * spread;
			VERTEX.xy *= 0.83 + 0.29 * sin(VERTEX.x * 23.0 + COLOR.g * 12.0);
			lengthwise = 0.005;
			tint *= 0.34;
			wet = 0.37;
		}
	} else {
		// Harte Bruchstücke taumeln und springen einmal vom Stein ab.
		float spin = 6.28 * COLOR.r + flight * (10.0 + 16.0 * COLOR.g);
		direction = vec3(cos(spin), sin(spin), COLOR.g - 0.5);
		aspect = 0.52;
		VERTEX.x += 0.38 * VERTEX.z;
		float bounce = min(ground, 0.18);
		center.y += 0.5 * GRAVITY * bounce * (0.18 - bounce);
		center.xz += v.xz * bounce * 0.39;
		lengthwise = radius * (1.4 + 1.9 * COLOR.g);
		tint = medium < 1.5 ? vec3(0.93, 0.74, 0.45) :
			(medium < 2.5 ? vec3(1.0, 0.46, 0.085) : vec3(0.43, 0.21, 0.065));
		tint *= 0.46 + 0.54 * COLOR.r;
	}
	vec3 z = normalize(direction);
	vec3 x = normalize(cross(abs(z.y) > 0.95 ? vec3(0, 0, 1) : vec3(0, 1, 0), z));
	if (blood && t >= landing) {
		x = normalize(vec3(v.x, 0.0, v.z));
	}
	mat3 frame = mat3(x, cross(z, x), z);
	float end = blood ? 1.7 : 1.1;
	float fade = 1.0 - smoothstep(end - 0.56 + COLOR.g * 0.22, end, t);
	vec3 size = vec3(radius * aspect, radius, lengthwise);
	VERTEX = center + frame * (VERTEX * size * fade);
	NORMAL = frame * normalize(NORMAL / size);
	COLOR.rgb = tint;
}

void fragment() {
	ALBEDO = COLOR.rgb;
	SPECULAR = mix(0.24, 0.48, wet);
	ROUGHNESS = mix(0.79, 0.23, wet);
	EMISSION = COLOR.rgb * mix(0.34, 0.21, wet) * light_gain;
}
