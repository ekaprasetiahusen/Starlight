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

vec2 hash22(vec2 p) {
	vec3 p3 = fract(vec3(p.xyx) * vec3(0.1031, 0.1030, 0.0973));
	p3 += dot(p3, p3.yzx + 33.33);
	return fract((p3.xx + p3.yz) * p3.zy);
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
	for (int i = 0; i < 4; i++) {
		v += amp * value_noise(p);
		p *= 2.04;
		amp *= 0.5;
	}
	return v;
}

// Organic Voronoi rounded cobblestones (zero stiff square grid!)
// Returns vec2(edge_distance_to_mortar, cell_random_id)
vec2 voronoi_stones(vec2 x) {
	vec2 n = floor(x);
	vec2 f = fract(x);
	float md1 = 8.0;
	float md2 = 8.0;
	float cid = 0.0;
	for (int j = -1; j <= 1; j++) {
		for (int i = -1; i <= 1; i++) {
			vec2 g = vec2(float(i), float(j));
			vec2 o = hash22(n + g) * 0.72 + 0.14;
			vec2 r = g + o - f;
			float d = dot(r, r);
			if (d < md1) {
				md2 = md1;
				md1 = d;
				cid = hash21(n + g);
			} else if (d < md2) {
				md2 = d;
			}
		}
	}
	float edge_d = sqrt(md2) - sqrt(md1);
	return vec2(edge_d, cid);
}

void vertex() {
	v_world_pos = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
}

void fragment() {
	vec2 wp = v_world_pos.xz;
	float macro_n = fbm(wp * detail_scale * 0.30);
	float mid_n   = fbm(wp * detail_scale * 1.15);
	float micro_n = value_noise(wp * detail_scale * 4.2);

	// 3-tone painterly sunlit meadow / biome terrain blend
	vec3 grass_sun = min(vec3(1.0), grass_color_b * 1.10);
	vec3 base_col = mix(grass_color_a, grass_color_b, smoothstep(0.22, 0.74, macro_n));
	base_col = mix(base_col, grass_sun, smoothstep(0.55, 0.88, mid_n) * 0.42);
	base_col = mix(base_col, hill_color, clamp(COLOR.g * 0.82, 0.0, 1.0));
	base_col = mix(base_col, bank_color, clamp(COLOR.b, 0.0, 1.0));
	base_col *= (0.93 + 0.14 * micro_n);

	// Organic feathered road edge (soft natural grass/soil transition, zero harsh stripes!)
	float edge_jitter = (macro_n - 0.5) * 0.24 + (mid_n - 0.5) * 0.12;
	float road_mask = smoothstep(0.16, 0.74, COLOR.r + edge_jitter);
	float inner_road = smoothstep(0.45, 0.85, COLOR.r + edge_jitter * 0.5);

	// Natural dirt trail OR organic rounded Voronoi cobblestones with mossy outer edges
	vec3 road_col = mix(road_color_b, road_color_a, smoothstep(0.25, 0.82, mid_n * 0.7 + micro_n * 0.3));
	road_col *= (0.94 + 0.12 * micro_n);

	if (road_is_cobble > 0.5) {
		vec2 st = voronoi_stones(wp * 0.92 + vec2(macro_n * 0.18));
		float stone_mask = smoothstep(0.055, 0.145, st.x);
		float shade_var = 0.88 + st.y * 0.24;
		vec3 stone_tint = mix(road_color_a * shade_var, road_color_b * (0.96 + st.y * 0.14), 0.28);
		// Subtle warm mortar in center, soft grassy moss creeping into mortar near road edges!
		vec3 mortar_col = mix(base_col * 0.78, road_color_b * 0.68, inner_road);
		road_col = mix(mortar_col, stone_tint, stone_mask);
	}

	vec3 final_col = mix(base_col, road_col, road_mask);
	ALBEDO = final_col;
	ROUGHNESS = mix(0.88, road_is_cobble > 0.5 ? 0.72 : 0.84, road_mask);
	METALLIC = 0.0;
}
