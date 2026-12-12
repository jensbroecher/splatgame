shader_type spatial;
render_mode cull_disabled, diffuse_burley, specular_schlick_ggx;

uniform sampler2D tex_rock_albedo : source_color, filter_linear_mipmap, repeat_enable;
uniform sampler2D tex_rock_normal : hint_normal, filter_linear_mipmap, repeat_enable;
uniform sampler2D tex_rock_roughness : filter_linear_mipmap, repeat_enable;
uniform sampler2D tex_grass : source_color, filter_linear_mipmap, repeat_enable;

uniform float uv_scale = 0.5;
uniform float normal_depth = 1.35;
uniform float roughness_scale = 1.0;
uniform vec4 rock_tint : source_color = vec4(0.95, 0.93, 0.90, 1.0);
uniform float top_blend_height = 0.26;
uniform float top_blend_strength = 0.42;

varying vec3 v_world_pos;
varying vec3 v_world_normal;
varying float v_top_dist;
varying float v_bot_dist;
varying vec3 v_top_tint;
varying float v_bank;
varying float v_bank_grass;

void vertex() {
	v_world_pos = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
	v_world_normal = normalize((MODEL_MATRIX * vec4(NORMAL, 0.0)).xyz);
	v_top_dist = UV2.x;
	v_bot_dist = UV2.y;
	// Optional per-vertex top rim color (defaults to mossy grass green when alpha == 0)
	v_top_tint = (COLOR.a > 0.05) ? COLOR.rgb : vec3(0.36, 0.56, 0.28);
	v_bank = (COLOR.a > 0.05 && COLOR.a < 0.9) ? 1.0 : 0.0;
	v_bank_grass = (COLOR.a > 0.05 && COLOR.a < 0.38) ? 1.0 : 0.0;
}

void fragment() {
	vec3 n = abs(v_world_normal);
	vec3 weights = pow(n, vec3(4.0));
	float w_sum = weights.x + weights.y + weights.z;
	if (w_sum > 0.0001) {
		weights /= w_sum;
	} else {
		weights = vec3(0.0, 1.0, 0.0);
	}

	vec2 uv_x = vec2(v_world_pos.z, -v_world_pos.y) * uv_scale;
	vec2 uv_z = vec2(v_world_pos.x, -v_world_pos.y) * uv_scale;

	vec4 alb_x = texture(tex_rock_albedo, uv_x);
	vec4 alb_z = texture(tex_rock_albedo, uv_z);
	float wall_weight = max(weights.x + weights.z, 0.001);
	vec3 rock_alb = (alb_x.rgb * weights.x + alb_z.rgb * weights.z) / wall_weight;

	// Geological strata & horizontal weathering lines
	float strata = sin(v_world_pos.y * 9.0 + sin(v_world_pos.x * 1.7 + v_world_pos.z * 1.9) * 1.5) * 0.075;
	rock_alb *= rock_tint.rgb * (0.95 + strata);

	vec3 norm_x = texture(tex_rock_normal, uv_x).rgb * 2.0 - 1.0;
	vec3 norm_z = texture(tex_rock_normal, uv_z).rgb * 2.0 - 1.0;
	float sx = v_world_normal.x >= 0.0 ? 1.0 : -1.0;
	float sz = v_world_normal.z >= 0.0 ? 1.0 : -1.0;
	vec3 w_norm_x = vec3(norm_x.z * sx, -norm_x.y, norm_x.x * sx);
	vec3 w_norm_z = vec3(norm_z.x * sz, -norm_z.y, norm_z.z * sz);
	vec3 world_rock_norm = normalize(w_norm_x * weights.x + w_norm_z * weights.z);
	world_rock_norm = normalize(mix(v_world_normal, world_rock_norm, clamp(normal_depth * 0.5, 0.0, 1.0)));

	float rough_x = texture(tex_rock_roughness, uv_x).r;
	float rough_z = texture(tex_rock_roughness, uv_z).r;
	float rock_rough = (rough_x * weights.x + rough_z * weights.z) / wall_weight;
	rock_rough *= roughness_scale;

	// Biome-matched top overhang rim (snow on snowy cliffs, sand on desert cliffs, moss on grass cliffs!)
	float top_wobble = sin(v_world_pos.x * 3.1 + v_world_pos.z * 2.7) * 0.05;
	float top_factor = 1.0 - smoothstep(0.0, max(top_blend_height + top_wobble, 0.05), v_top_dist);
	top_factor *= top_blend_strength;

	// Bottom contact AO & mossy damp base
	float base_ao = smoothstep(0.0, 0.24, v_bot_dist);
	float base_moss = (1.0 - base_ao) * 0.30;

	vec2 uv_grass = v_world_pos.xz * 0.12;
	vec3 tex_g = texture(tex_grass, uv_grass).rgb;
	vec3 rim_col = mix(tex_g * vec3(0.85, 0.95, 0.80), v_top_tint * (0.75 + dot(tex_g, vec3(0.33)) * 0.55), 0.72);
	vec3 base_moss_col = tex_g * vec3(0.75, 0.88, 0.70);

	vec3 final_albedo = mix(rock_alb, rim_col, clamp(top_factor, 0.0, 0.88));
	final_albedo = mix(final_albedo, base_moss_col, clamp(base_moss * (1.0 - top_factor), 0.0, 0.45));
	final_albedo *= mix(0.72, 1.0, base_ao);

	// Thin shore-bank walls: smooth ground-matched tint (no rock texture, moss, or rocky specular)
	float bank_damp = mix(0.78, 0.98, smoothstep(0.0, 0.16, v_bot_dist));
	vec3 bank_grass_alb = texture(tex_grass, v_world_pos.xz * 0.0833333).rgb;
	vec3 bank_alb = mix(v_top_tint, bank_grass_alb, v_bank_grass) * bank_damp;
	final_albedo = mix(final_albedo, bank_alb, v_bank);
	vec3 bank_norm = normalize(mix(v_world_normal, vec3(0.0, 1.0, 0.0), 0.85));
	vec3 final_norm = normalize(mix(world_rock_norm, bank_norm, v_bank));
	ALBEDO = final_albedo;
	NORMAL = (VIEW_MATRIX * vec4(final_norm, 0.0)).xyz;
	ROUGHNESS = mix(mix(clamp(rock_rough, 0.42, 0.96), 0.84, top_factor), 0.90, v_bank);
	SPECULAR = mix(0.25, 0.08, v_bank);
	METALLIC = 0.0;
}
