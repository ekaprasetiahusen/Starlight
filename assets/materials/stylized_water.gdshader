shader_type spatial;
render_mode blend_mix, depth_draw_opaque, cull_disabled, diffuse_burley;

uniform vec3 shallow_color : source_color = vec3(0.24, 0.82, 0.98);
uniform vec3 deep_color : source_color = vec3(0.12, 0.52, 0.82);
uniform vec3 foam_color : source_color = vec3(0.94, 0.99, 1.0);
uniform float wave_speed = 0.85;
uniform float wave_scale = 0.26;
uniform float alpha_val : hint_range(0.3, 1.0) = 0.88;

varying vec3 v_world_pos;

float hash21(vec2 p) {
	vec3 p3 = fract(vec3(p.xyx) * 0.1031);
	p3 += dot(p3, p3.yzx + 33.33);
	return fract((p3.x + p3.y) * p3.z);
}

float vnoise(vec2 p) {
	vec2 i = floor(p);
	vec2 f = fract(p);
	vec2 u = f * f * f * (f * (f * 6.0 - 15.0) + 10.0);
	return mix(
		mix(hash21(i), hash21(i + vec2(1.0, 0.0)), u.x),
		mix(hash21(i + vec2(0.0, 1.0)), hash21(i + vec2(1.0, 1.0)), u.x),
		u.y
	);
}

float water_fbm(vec2 p) {
	mat2 rot = mat2(vec2(0.80, 0.60), vec2(-0.60, 0.80));
	float v = 0.0;
	float a = 0.5;
	for (int i = 0; i < 3; i++) {
		v += a * vnoise(p);
		p = rot * p * 2.08 + vec2(7.3, 19.1);
		a *= 0.5;
	}
	return v;
}

void vertex() {
	vec3 wp = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
	float w = (vnoise(wp.xz * 0.22 + vec2(TIME * wave_speed * 0.45, TIME * wave_speed * 0.25)) - 0.5) * 0.09;
	VERTEX.y += w;
	v_world_pos = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
}

void fragment() {
	// Organic flowing FBM caustics (ZERO grid or sin*cos repeating stripes!)
	vec2 uv1 = v_world_pos.xz * wave_scale + vec2(TIME * wave_speed * 0.28, TIME * wave_speed * 0.12);
	vec2 uv2 = v_world_pos.xz * wave_scale * 1.45 - vec2(TIME * wave_speed * 0.18, -TIME * wave_speed * 0.22);

	float n1 = water_fbm(uv1);
	float n2 = water_fbm(uv2 + vec2(n1 * 1.35));
	float caustic = smoothstep(0.62, 0.86, n2);
	float foam = smoothstep(0.76, 0.92, (n1 + n2) * 0.5);

	vec3 col = mix(deep_color, shallow_color, smoothstep(0.24, 0.78, n1 * 0.55 + n2 * 0.45));
	col = mix(col, foam_color, caustic * 0.26 + foam * 0.48);

	ALBEDO = col;
	ROUGHNESS = 0.16;
	METALLIC = 0.04;
	SPECULAR = 0.75;
	ALPHA = alpha_val;
}
