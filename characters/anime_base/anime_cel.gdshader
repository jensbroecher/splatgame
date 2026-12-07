shader_type spatial;
render_mode depth_draw_opaque, cull_disabled, ambient_light_disabled;

// Primary, secondary (trim/cuffs/collar/tips), and detail (buttons/belts/bands) colors.
// Driven via vertex COLOR channels:
//   COLOR.r = baked AO / root-to-tip gradient multiplier (0..1, default 1.0)
//   COLOR.g = secondary_color blend weight (0..1)
//   COLOR.b = detail_color blend weight (0..1)
uniform vec4 primary_color : source_color = vec4(0.28, 0.44, 0.76, 1.0);
uniform vec4 secondary_color : source_color = vec4(0.94, 0.94, 0.96, 1.0);
uniform vec4 detail_color : source_color = vec4(0.88, 0.72, 0.28, 1.0);
uniform vec4 shadow_tint : source_color = vec4(0.70, 0.66, 0.84, 1.0);

uniform float shadow_threshold : hint_range(-0.5, 0.5) = 0.02;
uniform float cel_softness : hint_range(0.005, 0.25) = 0.04;
uniform float shadow_strength : hint_range(0.0, 1.0) = 0.36;
uniform float rim_strength : hint_range(0.0, 1.0) = 0.22;
uniform float rim_width : hint_range(0.05, 0.8) = 0.28;
uniform float hair_sheen : hint_range(0.0, 1.0) = 0.0;
uniform float roughness_val : hint_range(0.0, 1.0) = 0.85;

void fragment() {
	if (!FRONT_FACING) {
		NORMAL = -NORMAL;
	}

	vec3 base = primary_color.rgb;
	base = mix(base, secondary_color.rgb, clamp(COLOR.g, 0.0, 1.0));
	base = mix(base, detail_color.rgb, clamp(COLOR.b, 0.0, 1.0));

	float ao = mix(0.74, 1.0, clamp(COLOR.r, 0.0, 1.0));
	ALBEDO = base * ao;
	ROUGHNESS = roughness_val;
	METALLIC = 0.0;
	SPECULAR = 0.12;
}

void light() {
	float ndotl = dot(NORMAL, LIGHT);
	float cel = smoothstep(shadow_threshold - cel_softness, shadow_threshold + cel_softness, ndotl);
	float lit = cel * ATTENUATION;

	// True anime 2-tone cel ramp: preserves exact color saturation without overexposure!
	vec3 light_col = clamp(LIGHT_COLOR / PI, vec3(0.0), vec3(1.35));
	vec3 shadow_col = mix(vec3(1.0), shadow_tint.rgb * 0.72, shadow_strength);
	vec3 ramp = mix(shadow_col * 0.74, vec3(0.96), lit);
	DIFFUSE_LIGHT += ALBEDO * light_col * ramp * 0.86;

	// Subtle directional Fresnel rim light on the lit side
	float ndotv = clamp(dot(NORMAL, VIEW), 0.0, 1.0);
	float rim = smoothstep(1.0 - rim_width, 1.0, 1.0 - ndotv);
	float rim_mask = smoothstep(-0.1, 0.35, ndotl) * ATTENUATION;
	SPECULAR_LIGHT += mix(ALBEDO, vec3(1.0), 0.35) * light_col * rim * rim_mask * rim_strength * 0.55;

	// Smooth anime hair sheen highlight (broad soft gloss instead of tight tube rings)
	if (hair_sheen > 0.001) {
		vec3 h = normalize(LIGHT + VIEW);
		float ndoth = clamp(dot(NORMAL, h), 0.0, 1.0);
		float gloss = smoothstep(0.72, 0.96, ndoth);
		SPECULAR_LIGHT += mix(ALBEDO, vec3(1.0), 0.45) * light_col * gloss * lit * hair_sheen * 0.28;
	}
}
