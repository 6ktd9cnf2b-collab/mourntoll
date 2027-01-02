shader_type spatial;

// Gelenkmaske aus Blender. Alle Instanzen einer Art teilen sich ein Netz.
uniform vec4 motion;
uniform vec4 brace;
uniform vec3 pivot;
uniform float height;
uniform int gait;
uniform int joint;

mat2 bend(float angle) {
	float c = cos(angle);
	float s = sin(angle);
	return mat2(vec2(c, s), vec2(-s, c));
}

void articulate(inout vec3 p, inout vec3 n, float mask) {
	float stride = motion.x;
	float swing = motion.y;
	float flap = motion.z;
	float phase = motion.w;
	vec3 q = p / height;
	float side = sign(q.x);
	float base = 1.0 - smoothstep(0.0, 0.41, q.y);
	p -= brace.xyz * base;
	p.xz += vec2(p.z, -p.x) * brace.w * (1.0 - base);
	if (gait == 1) {
		// Diagonale Beinpaare. Die Vorderpfoten setzen gegenüber den Hinterpfoten auf.
		float diagonal = side * sign(q.z);
		p.z += 0.18 * stride * diagonal * base;
		p.y += max(0.0, phase * diagonal) * 0.11 * base;
	} else if (gait == 2) {
		// Die äußeren Beine der Gliederfüßer folgen zeitversetzt.
		float step = side * sin(q.z * 11.0);
		p.z += 0.12 * stride * step * base;
		p.y += max(0.0, phase * step) * 0.14 * base;
	} else if (gait == 3) {
		p.x += (stride * sin(q.y * 6.0) + phase * cos(q.y * 6.0)) * 0.13;
	} else if (gait == 0) {
		p.z += 0.21 * stride * side * base;
		p.y += max(0.0, phase * side) * 0.10 * base;
	}
	if (mask < 0.5) {
		return;
	}
	vec3 arm = p - pivot;
	if (joint == 1) {
		mat2 wing = bend(side * flap);
		arm.xy = wing * arm.xy;
		n.xy = wing * n.xy;
	} else if (joint == 2) {
		mat2 arc = bend(swing);
		arm.xz = arc * arm.xz;
		n.xz = arc * n.xz;
	} else if (joint == 3) {
		arm.z -= max(0.0, -swing) * 2.8 * smoothstep(0.35, 1.16, -p.z);
	} else {
		mat2 tilt = bend(swing);
		arm.yz = tilt * arm.yz;
		n.yz = tilt * n.yz;
	}
	p = arm + pivot;
}

#define CREATURE
#include "res://art/raiment.gdshaderinc"
