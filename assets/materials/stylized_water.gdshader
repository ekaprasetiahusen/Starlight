shader_type spatial;
render_mode blend_mix, depth_draw_opaque, cull_disabled, diffuse_burley;

uniform vec3 shallow_color : source_color = vec3(0.24, 0.82, 0.98);
uniform vec3 deep_color : source_color = vec3(0.12, 0.52, 0.82);
uniform vec3 foam_color : source_color = vec3(0.92, 0.98, 1.0);
uniform float wave_speed = 0.85;
uniform float wave_scale = 0.45;
uniform float alpha_val : hint_range(0.3, 1.0) = 0.86;

varying vec3 v_world_pos;

void vertex() {
	vec3 wp = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
	float w = sin(wp.x * 0.7 + TIME * wave_speed * 2.0) * 0.045
			+ cos(wp.z * 0.85 - TIME * wave_speed * 1.6) * 0.04;
	VERTEX.y += w;
	v_world_pos = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
}

void fragment() {
	vec2 uv = v_world_pos.xz * wave_scale;
	float r1 = sin(uv.x * 2.3 + TIME * wave_speed * 1.5) * cos(uv.y * 2.1 - TIME * wave_speed * 1.2);
	float r2 = sin((uv.x + uv.y) * 3.1 - TIME * wave_speed * 2.1);
	float ripple = (r1 + r2) * 0.5;
	float sparkle = smoothstep(0.72, 0.95, ripple);

	vec3 col = mix(deep_color, shallow_color, clamp(0.55 + ripple * 0.35, 0.0, 1.0));
	col = mix(col, foam_color, sparkle * 0.55);

	ALBEDO = col;
	ROUGHNESS = 0.14;
	METALLIC = 0.05;
	SPECULAR = 0.85;
	ALPHA = alpha_val;
}
