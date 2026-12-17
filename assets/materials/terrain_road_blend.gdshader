shader_type spatial;
render_mode diffuse_burley, specular_schlick_ggx;

uniform vec3 grass_color_a : source_color = vec3(0.36, 0.72, 0.34);
uniform vec3 grass_color_b : source_color = vec3(0.48, 0.80, 0.36);
uniform vec3 hill_color : source_color = vec3(0.30, 0.58, 0.32);
uniform vec3 road_color_a : source_color = vec3(0.74, 0.60, 0.42);
uniform vec3 road_color_b : source_color = vec3(0.62, 0.48, 0.33);
uniform vec3 bank_color : source_color = vec3(0.80, 0.72, 0.52);
uniform float road_is_cobble : hint_range(0.0, 1.0) = 0.0;
uniform float detail_scale = 0.22;

varying vec3 v_world_pos;

float hash21(vec2 p) {
	p = fract(p * vec2(123.34, 456.21));
	p += dot(p, p + 45.32);
	return fract(p.x * p.y);
}

float value_noise(vec2 p) {
	vec2 i = floor(p);
	vec2 f = fract(p);
	vec2 u = f * f * (3.0 - 2.0 * f);
	float a = hash21(i);
	float b = hash21(i + vec2(1.0, 0.0));
	float c = hash21(i + vec2(0.0, 1.0));
	float d = hash21(i + vec2(1.0, 1.0));
	return mix(mix(a, b, u.x), mix(c, d, u.x), u.y);
}

float fbm(vec2 p) {
	float v = 0.0;
	float amp = 0.5;
	for (int i = 0; i < 3; i++) {
		v += amp * value_noise(p);
		p *= 2.07;
		amp *= 0.5;
	}
	return v;
}

void vertex() {
	v_world_pos = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
}

void fragment() {
	vec2 wp = v_world_pos.xz;
	float macro_n = fbm(wp * detail_scale * 0.35);
	float micro_n = value_noise(wp * detail_scale * 3.8);

	// Base terrain lush painterly blend
	vec3 base_col = mix(grass_color_a, grass_color_b, smoothstep(0.25, 0.78, macro_n));
	base_col = mix(base_col, hill_color, clamp(COLOR.g * 0.85, 0.0, 1.0));
	base_col = mix(base_col, bank_color, clamp(COLOR.b, 0.0, 1.0));
	base_col *= (0.92 + 0.16 * micro_n);

	// Road surface (dirt trail OR stylized town cobblestone flagstones)
	vec3 road_col = mix(road_color_a, road_color_b, smoothstep(0.2, 0.8, micro_n));
	if (road_is_cobble > 0.5) {
		vec2 cell = wp * 1.15;
		vec2 f = fract(cell);
		vec2 id = floor(cell);
		float jitter = hash21(id) * 0.16;
		float mortar = smoothstep(0.06, 0.12, f.x) * smoothstep(0.06, 0.12, 1.0 - f.x)
					 * smoothstep(0.06, 0.12, f.y) * smoothstep(0.06, 0.12, 1.0 - f.y);
		vec3 stone = mix(road_color_a * (0.92 + jitter), road_color_b, 0.25);
		road_col = mix(road_color_b * 0.72, stone, mortar);
	}

	float road_mask = smoothstep(0.18, 0.72, COLOR.r + (macro_n - 0.5) * 0.16);
	vec3 final_col = mix(base_col, road_col, road_mask);

	ALBEDO = final_col;
	ROUGHNESS = mix(0.88, road_is_cobble > 0.5 ? 0.68 : 0.82, road_mask);
	METALLIC = 0.0;
}
