shader_type spatial;
render_mode diffuse_toon, specular_toon;

uniform vec4 albedo_color : source_color = vec4(1.0, 1.0, 1.0, 1.0);
uniform sampler2D albedo_texture : source_color, hint_default_white;
uniform vec4 rim_color : source_color = vec4(0.85, 0.94, 1.0, 1.0);
uniform float rim_amount : hint_range(0.0, 1.0) = 0.28;
uniform float rim_power : hint_range(1.0, 8.0) = 3.0;
uniform float roughness_val : hint_range(0.0, 1.0) = 0.65;

void fragment() {
	vec4 tex = texture(albedo_texture, UV);
	ALBEDO = tex.rgb * albedo_color.rgb;
	ROUGHNESS = roughness_val;

	float ndotv = clamp(dot(NORMAL, VIEW), 0.0, 1.0);
	float rim = pow(1.0 - ndotv, rim_power) * rim_amount;
	EMISSION = rim_color.rgb * rim;
}
