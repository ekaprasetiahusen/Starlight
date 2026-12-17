shader_type spatial;
render_mode diffuse_burley, specular_schlick_ggx;

uniform vec3 grass_color_a : source_color = vec3(0.34, 0.68, 0.32);
uniform vec3 grass_color_b : source_color = vec3(0.50, 0.78, 0.36);
uniform vec3 hill_color : source_color = vec3(0.28, 0.56, 0.31);
uniform vec3 road_color_a : source_color = vec3(0.76, 0.63, 0.45);
uniform vec3 road_color_b : source_color = vec3(0.60, 0.48, 0.33);
uniform vec3 bank_color : source_color = vec3(0.82, 0.74, 0.54);
uniform float road_is_cobble : hint_range(0.0, 1.0) = 0.0;
uniform float detail_scale = 0.20;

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
		p *= 2.03;
		amp *= 0.5;
	}
	return v;
}

// Organic Voronoi rounded cobblestones (zero stiff square grid!)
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
	return vec2(sqrt(md2) - sqrt(md1), cid);
}

void vertex() {
	v_world_pos = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
}

void fragment() {
	vec2 wp = v_world_pos.xz;

	// Domain-warped organic noise completely hides any underlying vertex/grid orientation!
	vec2 warp = vec2(fbm(wp * 0.045 + vec2(3.1, 7.4)), fbm(wp * 0.045 + vec2(11.7, 2.3))) - 0.5;
	vec2 w_wp = wp + warp * 3.8;

	float macro_n = fbm(w_wp * 0.055);
	float mid_n   = fbm(w_wp * 0.24);
	float blade_n = value_noise(wp * 1.85) * 0.6 + value_noise(wp * 4.5) * 0.4;
	float pebble_n = value_noise(wp * 2.4 + warp * 1.2);

	// Rich painterly 4-layer grass / meadow palette (warm sunlit clover + soft emerald shade + blade grain)
	vec3 grass_warm = min(vec3(1.0), grass_color_b * vec3(1.08, 1.07, 0.94));
	vec3 grass_deep = grass_color_a * vec3(0.86, 0.92, 0.90);
	vec3 base_col = mix(grass_deep, grass_color_a, smoothstep(0.18, 0.58, macro_n));
	base_col = mix(base_col, grass_color_b, smoothstep(0.42, 0.80, macro_n * 0.65 + mid_n * 0.35));
	base_col = mix(base_col, grass_warm, smoothstep(0.58, 0.88, mid_n) * 0.45);
	// Soft hillside slope tint & sandy riverbank transition
	float hill_m = smoothstep(0.08, 0.92, COLOR.g + (macro_n - 0.5) * 0.18);
	base_col = mix(base_col, hill_color, hill_m * 0.62);
	float bank_m = smoothstep(0.12, 0.86, COLOR.b + (mid_n - 0.5) * 0.24);
	vec3 bank_tex = mix(bank_color * 0.88, bank_color * 1.05, pebble_n);
	base_col = mix(base_col, bank_tex, bank_m);
	// Fine soft painterly grass blade stipple
	base_col *= (0.93 + 0.14 * blade_n);

	// Ultra-smooth 3-zone organic road blend (grass -> earthy mossy verge -> warm trail/cobbles)
	float edge_noise = (macro_n - 0.5) * 0.34 + (mid_n - 0.5) * 0.22 + (blade_n - 0.5) * 0.08;
	float raw_r = clamp(COLOR.r + edge_noise * (1.0 - smoothstep(0.75, 1.0, COLOR.r)), 0.0, 1.0);
	float verge_mask = smoothstep(0.10, 0.52, raw_r);
	float road_mask  = smoothstep(0.32, 0.78, raw_r);

	// Soft earthy verge (blends grass naturally into dirt without ANY crisp border line!)
	vec3 verge_col = mix(base_col * 0.88, road_color_b * 0.92, 0.58);

	// Road body: rich dappled sunlit dirt trail with pebble grain OR organic Voronoi cobblestone
	vec3 road_col = mix(road_color_b, road_color_a, smoothstep(0.22, 0.80, mid_n * 0.6 + macro_n * 0.4));
	road_col = mix(road_col, road_color_a * 1.08, smoothstep(0.65, 0.92, pebble_n) * 0.35);
	road_col *= (0.94 + 0.12 * blade_n);

	if (road_is_cobble > 0.5) {
		vec2 st = voronoi_stones(wp * 0.88 + warp * 0.35);
		float stone_mask = smoothstep(0.055, 0.15, st.x);
		float shade_var = 0.88 + st.y * 0.22;
		vec3 stone_tint = mix(road_color_a * shade_var, road_color_b * (0.95 + st.y * 0.14), 0.26);
		vec3 mortar_col = mix(verge_col, road_color_b * 0.68, smoothstep(0.38, 0.82, raw_r));
		road_col = mix(mortar_col, stone_tint, stone_mask);
	}

	vec3 final_col = mix(base_col, verge_col, verge_mask * 0.65);
	final_col = mix(final_col, road_col, road_mask);

	ALBEDO = final_col;
	ROUGHNESS = mix(0.90, road_is_cobble > 0.5 ? 0.74 : 0.86, road_mask);
	METALLIC = 0.0;
	SPECULAR = 0.18;
}
