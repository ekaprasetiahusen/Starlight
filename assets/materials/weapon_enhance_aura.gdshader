shader_type spatial;
render_mode blend_mix, depth_draw_opaque, cull_back, diffuse_toon, specular_toon;

// Starlight Tales SDD v3.0 — Weapon & Armor Enhancement Glow Shader (+1 .. +7 / +10)
// enhance_level:
//   0      = no glow
//   1..3   = subtle white-blue metallic sheen
//   4      = Starlight Blue Glow (#38D4FF)
//   5      = Violet Astral Flame (#A855F7)
//   6      = Golden Radiance (#FFD859)
//   7..10  = Celestial Crimson-Gold / Cosmic Rainbow Aura
uniform int enhance_level : hint_range(0, 10) = 0;
uniform vec4 base_albedo : source_color = vec4(1.0, 1.0, 1.0, 1.0);
uniform sampler2D albedo_tex : source_color, hint_default_white;
uniform float pulse_speed : hint_range(0.5, 8.0) = 2.6;

vec3 get_tier_color(int lv, float t) {
	if (lv <= 0) {
		return vec3(0.0);
	} else if (lv <= 3) {
		return vec3(0.76, 0.90, 1.0);
	} else if (lv == 4) {
		return vec3(0.22, 0.83, 1.0);
	} else if (lv == 5) {
		return vec3(0.66, 0.33, 0.97);
	} else if (lv == 6) {
		return vec3(1.0, 0.85, 0.35);
	} else if (lv == 7) {
		float w = 0.5 + 0.5 * sin(t * 2.5);
		return mix(vec3(1.0, 0.28, 0.22), vec3(1.0, 0.84, 0.26), w);
	} else {
		// +8..+10 Cosmic Rainbow Starlight
		return vec3(
			0.55 + 0.45 * sin(t * 2.2),
			0.55 + 0.45 * sin(t * 2.2 + 2.094),
			0.55 + 0.45 * sin(t * 2.2 + 4.188)
		);
	}
}

float get_tier_energy(int lv) {
	if (lv <= 0) return 0.0;
	if (lv == 1) return 0.35;
	if (lv == 2) return 0.65;
	if (lv == 3) return 1.0;
	if (lv == 4) return 1.8;
	if (lv == 5) return 2.4;
	if (lv == 6) return 3.0;
	if (lv == 7) return 3.8;
	return 4.6;
}

void fragment() {
	vec4 tex = texture(albedo_tex, UV);
	ALBEDO = tex.rgb * base_albedo.rgb;
	ROUGHNESS = max(0.15, 0.55 - float(enhance_level) * 0.04);
	METALLIC = clamp(0.15 + float(enhance_level) * 0.07, 0.0, 0.85);

	float fresnel = pow(1.0 - clamp(dot(NORMAL, VIEW), 0.0, 1.0), 2.2);
	float wave = 0.72 + 0.28 * sin(TIME * pulse_speed + UV.y * 10.0);
	vec3 glow_col = get_tier_color(enhance_level, TIME);
	float energy = get_tier_energy(enhance_level);
	EMISSION = glow_col * energy * (0.28 + 0.95 * fresnel) * wave;
}
