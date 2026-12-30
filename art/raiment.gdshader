shader_type spatial;

uniform sampler2D weave : repeat_enable, filter_linear_mipmap;
uniform vec3 glow : source_color = vec3(1., 0.675, 0.45);
uniform float flash = 0.0;

varying vec3 local;
varying vec3 axis;

void vertex() {
	local = VERTEX;
	axis = NORMAL;
}

float noise_at(vec3 p, vec3 weight) {
	return dot(weight, vec3(texture(weave, p.yz).r, texture(weave, p.zx).r, texture(weave, p.xy).r)) - 0.5;
}

void fragment() {
	vec3 weight = axis * axis;
	weight /= max(0.001, dot(weight, vec3(1.0)));
	float grain = noise_at(local * 3.7, weight);
	float stain = noise_at(local * 0.36, weight);
	float metal = UV.y;
	float cloth = smoothstep(0.75, 0.86, UV.x);
	vec3 dye = pow(COLOR.rgb, vec3(2.2));
	float wear = grain * (0.83 + metal) + stain * 0.14;
	vec2 slope = clamp(vec2(dFdx(wear), dFdy(wear)), vec2(-0.17), vec2(0.17));
	NORMAL = normalize(NORMAL - vec3(slope, 0.0) * (0.43 + 0.32 * metal));
	float grazing = pow(1.0 - clamp(dot(NORMAL, VIEW), 0.0, 1.0), 3.0);
	float faded = smoothstep(-0.26, 0.31, stain);
	vec3 grime = mix(vec3(0.65, 0.59, 0.57), vec3(0.92, 0.95, 0.96), faded);
	ALBEDO = dye * grime * max(0.3, 0.93 + wear);
	ROUGHNESS = clamp(UV.x - wear * 0.29, 0.24, 1.0);
	METALLIC = metal;
	SPECULAR = 0.23 + metal * 0.25;
	// Heller Saum am Stahl und weiches Streiflicht auf dem Stoffflor.
	EMISSION = glow * flash + grazing * (metal * vec3(0.16, 0.19, 0.25) + cloth * dye * 0.32);
}
