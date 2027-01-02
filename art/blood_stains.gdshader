shader_type spatial;
#include "res://art/hit_trajectory.gdshaderinc"

uniform float elapsed;
uniform float dry_seconds;
uniform float light_gain = 1.0;
uniform sampler2D grain : repeat_enable, filter_linear_mipmap;
varying flat float dryness;
varying vec2 world;
varying vec2 local;

void vertex() {
	float age = elapsed - INSTANCE_CUSTOM.x;
	float height = INSTANCE_CUSTOM.y;
	float power = INSTANCE_CUSTOM.z;
	float radius = UV2.y * power;
	local = VERTEX.xz;
	if (radius > 0.0) {
		vec3 v = hit_velocity(vec3(UV.x, UV2.x, UV.y), MODEL_MATRIX[3].xz, INSTANCE_CUSTOM.x, height, power);
		float landing = landing_time(v.y, height);
		age -= landing;
		float spread = smoothstep(0.0, 0.055, age);
		vec2 axis = normalize(v.xz);
		VERTEX.x *= 1.0 + length(v.xz) * 0.24 * spread;
		VERTEX.xz = v.xz * (landing + 0.018 * spread)
			+ mat2(axis, vec2(-axis.y, axis.x)) * VERTEX.xz * radius * (1.0 + 1.6 * spread) * step(0.0, age);
	} else {
		// Nur beim tödlichen Treffer läuft zusätzlich Blut direkt unter der Figur zusammen.
		radius = 0.035;
		VERTEX.xz *= vec2(0.37, 0.28) * INSTANCE_CUSTOM.w * smoothstep(0.0, 0.65, age);
	}
	float density = clamp(radius * 29.0 + 0.24 * (COLOR.r - 0.5), 0.0, 1.0);
	dryness = smoothstep(0.0, dry_seconds * mix(0.4, 1.0, density), age);
	VERTEX.y = 0.018 + 0.006 * COLOR.g - 0.008 * dryness;
	world = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xz;
	vec3 fresh = mix(vec3(0.32, 0.004, 0.008), vec3(0.105, 0.001, 0.003), density);
	COLOR.rgb = mix(fresh, vec3(0.046, 0.008, 0.004) * (1.2 - 0.45 * density), dryness);
}

void fragment() {
	float grit = texture(grain, world * 0.82).r;
	float rim = dot(local, local) + (grit - 0.5) * 0.85;
	if (rim > 0.75) {
		discard;
	}
	ALBEDO = COLOR.rgb * (0.62 + 0.8 * grit + 0.18 * rim);
	SPECULAR = mix(0.23, 0.06, dryness);
	ROUGHNESS = mix(0.39 + 0.32 * grit, 0.96, dryness);
	EMISSION = ALBEDO * mix(0.28, 0.10, dryness) * light_gain;
}
