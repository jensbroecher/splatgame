shader_type spatial;
render_mode depth_draw_opaque, cull_back, ambient_light_disabled;

// 100% opaque procedural anime face & skin cel shader.
// Renders crisp SDF anime eyes, dual catchlights, blush, eyebrows, and mouth
// directly onto the sculpted head mesh ALBEDO — zero alpha blending, zero
// depth-sorting issues with the Gaussian Splatting compositor!
uniform vec4 skin_color : source_color = vec4(0.99, 0.87, 0.80, 1.0);
uniform vec4 skin_shadow_tint : source_color = vec4(0.90, 0.66, 0.62, 1.0);
uniform vec4 eye_color : source_color = vec4(0.20, 0.54, 0.86, 1.0);
uniform vec4 brow_color : source_color = vec4(0.26, 0.18, 0.16, 1.0);
uniform vec4 blush_color : source_color = vec4(0.98, 0.48, 0.50, 1.0);

uniform float blush_strength : hint_range(0.0, 1.0) = 0.38;
uniform float blink : hint_range(0.0, 1.0) = 0.0;
uniform float happy_eyes : hint_range(0.0, 1.0) = 0.0;
uniform float smile : hint_range(0.0, 1.0) = 0.25;
uniform float eye_scale : hint_range(0.75, 1.25) = 1.0;
uniform float feminine_face : hint_range(0.0, 1.0) = 0.0;

uniform float shadow_threshold : hint_range(-0.5, 0.5) = -0.08;
uniform float cel_softness : hint_range(0.01, 0.25) = 0.08;
uniform float rim_strength : hint_range(0.0, 1.0) = 0.16;

float sd_capsule(vec2 p, vec2 a, vec2 b, float r) {
	vec2 pa = p - a;
	vec2 ba = b - a;
	float h = clamp(dot(pa, ba) / max(dot(ba, ba), 0.00001), 0.0, 1.0);
	return length(pa - ba * h) - r;
}

void fragment() {
	float ao = mix(0.82, 1.0, clamp(COLOR.r, 0.0, 1.0));
	vec3 col = skin_color.rgb * ao;

	float front_mask = smoothstep(0.18, 0.48, COLOR.a);

	if (front_mask > 0.001) {
		vec2 uv = UV;
		float aa = max(fwidth(uv.x) * 1.15, 0.0025);

		float side = uv.x >= 0.5 ? 1.0 : -1.0;
		float mx = abs(uv.x - 0.5);

		// 1. Soft anime cheek blush ovals
		vec2 blush_p = (vec2(mx, uv.y) - vec2(0.245, 0.285)) / vec2(0.095, 0.044);
		float blush_d = length(blush_p);
		float blush_m = (1.0 - smoothstep(0.20, 1.0, blush_d)) * blush_strength;
		col = mix(col, blush_color.rgb, blush_m * front_mask);

		// 2. Subtle anime nose shadow accent
		float nose_d = length((uv - vec2(0.506, 0.270)) / vec2(0.013, 0.020));
		float nose_m = 1.0 - smoothstep(0.45, 1.0, nose_d);
		col = mix(col, skin_color.rgb * skin_shadow_tint.rgb * 0.82, nose_m * 0.55 * front_mask);

		// 3. Cute anime mouth
		float mouth_x = uv.x - 0.5;
		float mouth_curve = 0.168 + (mouth_x * mouth_x) * (2.8 + smile * 1.8);
		float mouth_hw = 0.046 + smile * 0.018;
		if (smile > 0.55) {
			float open_amt = (smile - 0.55) / 0.45;
			float top_y = 0.184 - (mouth_x * mouth_x) * 0.5;
			float bot_y = top_y - (0.028 + 0.026 * open_amt) * max(0.0, 1.0 - (mouth_x / mouth_hw) * (mouth_x / mouth_hw));
			float in_x = 1.0 - smoothstep(mouth_hw - aa, mouth_hw + aa, abs(mouth_x));
			float in_mouth = in_x * smoothstep(bot_y - aa, bot_y + aa, uv.y) * (1.0 - smoothstep(top_y - aa, top_y + aa, uv.y));
			vec3 inner_mouth = mix(vec3(0.62, 0.18, 0.24), vec3(0.94, 0.45, 0.50), smoothstep(top_y, bot_y, uv.y));
			col = mix(col, inner_mouth, in_mouth * front_mask);
			float lip_line = sd_capsule(vec2(abs(mouth_x), uv.y), vec2(0.0, top_y), vec2(mouth_hw, top_y - 0.002), 0.0045);
			col = mix(col, vec3(0.28, 0.14, 0.14), (1.0 - smoothstep(0.0, aa, lip_line)) * front_mask);
		} else {
			float m_dist = abs(uv.y - mouth_curve);
			float m_in_x = 1.0 - smoothstep(mouth_hw - aa * 1.5, mouth_hw + aa * 1.5, abs(mouth_x));
			float m_line = (1.0 - smoothstep(0.0045, 0.0045 + aa, m_dist)) * m_in_x;
			vec3 lip_tint = mix(vec3(0.42, 0.20, 0.20), vec3(0.74, 0.28, 0.34), feminine_face * 0.65);
			col = mix(col, lip_tint, m_line * 0.90 * front_mask);
		}

		// 4. Expressive Big Anime Eyes (centered at mx = 0.190, v = 0.405)
		vec2 eye_c = vec2(0.190, 0.405);
		vec2 ep = (vec2(mx, uv.y) - eye_c) / max(eye_scale, 0.5);
		float ew = 0.112;
		float eh = 0.100;

		if (happy_eyes > 0.5) {
			float arch_y = -0.006 + 0.042 * (1.0 - (ep.x / ew) * (ep.x / ew));
			float arch_d = abs(ep.y - arch_y);
			float arch_x = 1.0 - smoothstep(ew - aa, ew + aa, abs(ep.x));
			float arch_m = (1.0 - smoothstep(0.012, 0.012 + aa, arch_d)) * arch_x;
			col = mix(col, vec3(0.12, 0.08, 0.10), arch_m * front_mask);
		} else {
			float x_norm = clamp(ep.x / ew, -1.2, 1.2);
			float open_top = eh * (0.94 - 0.26 * x_norm * x_norm - 0.05 * x_norm);
			float closed_top = -eh * 0.30 + eh * 0.16 * (1.0 - x_norm * x_norm);
			float cur_top = mix(open_top, closed_top, clamp(blink, 0.0, 1.0));
			float cur_bot = -eh * (0.78 - 0.34 * x_norm * x_norm);

			float in_w = 1.0 - smoothstep(ew - aa, ew + aa, abs(ep.x));
			float below_top = 1.0 - smoothstep(cur_top - aa, cur_top + aa, ep.y);
			float above_bot = smoothstep(cur_bot - aa, cur_bot + aa, ep.y);
			float open_vis = 1.0 - smoothstep(0.82, 0.96, blink);
			float eye_open_mask = in_w * below_top * above_bot * open_vis;

			if (eye_open_mask > 0.001) {
				float lid_shade = smoothstep(cur_top - 0.038, cur_top, ep.y);
				vec3 sclera = mix(vec3(0.99, 0.99, 1.0), vec3(0.76, 0.80, 0.88), lid_shade * 0.70);

				vec2 ip = (ep - vec2(-0.008, -0.004)) / vec2(0.082, 0.092);
				float ir_d = length(ip);
				float iris_mask = 1.0 - smoothstep(0.95, 1.02, ir_d);

				float ir_grad = clamp((ip.y + 1.0) * 0.5, 0.0, 1.0);
				vec3 iris_dark = eye_color.rgb * 0.26;
				vec3 iris_mid = eye_color.rgb;
				vec3 iris_bright = mix(eye_color.rgb * 1.40, vec3(0.96, 0.99, 1.0), 0.42);
				vec3 iris_col = mix(iris_bright, iris_mid, smoothstep(0.12, 0.55, ir_grad));
				iris_col = mix(iris_col, iris_dark, smoothstep(0.55, 0.95, ir_grad));

				float limbal = smoothstep(0.75, 0.96, ir_d);
				iris_col = mix(iris_col, iris_dark * 0.55, limbal * 0.90);

				float pupil_d = length(ip / vec2(0.42, 0.46));
				float pupil_m = 1.0 - smoothstep(0.86, 1.0, pupil_d);
				iris_col = mix(iris_col, iris_dark * 0.35, pupil_m);

				float cresc_d = length((ip - vec2(0.0, -0.45)) / vec2(0.54, 0.28));
				float cresc_m = (1.0 - smoothstep(0.55, 1.0, cresc_d)) * (1.0 - pupil_m);
				iris_col = mix(iris_col, iris_bright, cresc_m * 0.65);

				vec3 eye_interior = mix(sclera, iris_col, iris_mask);

				vec2 spec_p = vec2((uv.x - (0.5 + side * eye_c.x)) / eye_scale, ep.y);
				float hl1 = 1.0 - smoothstep(0.023, 0.023 + aa, length(spec_p - vec2(-0.030, 0.030)));
				float hl2 = 1.0 - smoothstep(0.011, 0.011 + aa, length(spec_p - vec2(0.028, -0.030)));
				eye_interior = mix(eye_interior, vec3(1.0), clamp(hl1 + hl2, 0.0, 1.0));

				col = mix(col, eye_interior, eye_open_mask * front_mask);
			}

			// Thick crisp dark upper eyelash + cute wing tip (extra outer wing flick for feminine_face)
			float wing_flick = feminine_face * 0.016 * smoothstep(0.55, 1.18, x_norm);
			float lash_thick = mix(0.012, 0.016 + feminine_face * 0.003, smoothstep(-0.6, 0.8, x_norm));
			float lash_w = ew * (1.14 + feminine_face * 0.10);
			float lash_in_x = 1.0 - smoothstep(lash_w - aa, lash_w + aa, abs(ep.x - 0.008));
			float lash_d = abs(ep.y - (cur_top + lash_thick * 0.35 + wing_flick));
			float upper_lash = (1.0 - smoothstep(lash_thick, lash_thick + aa, lash_d)) * lash_in_x;

			float lower_in_x = smoothstep(0.0, 0.30, x_norm) * (1.0 - smoothstep(0.85, 1.02, abs(x_norm)));
			float lower_d = abs(ep.y - cur_bot);
			float lower_lash = (1.0 - smoothstep(0.0042, 0.0042 + aa, lower_d)) * lower_in_x * open_vis * 0.70;

			vec3 lash_col = vec3(0.08, 0.06, 0.08);
			col = mix(col, lash_col, clamp(upper_lash + lower_lash, 0.0, 1.0) * front_mask);
		}

		// 5. Expressive Eyebrows (softer slender arch when feminine_face > 0.5)
		float brow_lift = happy_eyes * 0.020 + smile * 0.008 - blink * 0.006 + feminine_face * 0.008;
		float bx = ep.x;
		float brow_y = (0.145 + brow_lift) + 0.015 * (1.0 - (bx / 0.11) * (bx / 0.11)) - 0.010 * (bx / 0.11);
		float brow_in_x = 1.0 - smoothstep(0.102, 0.116, abs(bx - 0.005));
		float base_bt = mix(0.0088, 0.0062, feminine_face);
		float brow_thick = mix(base_bt, 0.0040, clamp((bx + 0.10) / 0.21, 0.0, 1.0));
		float brow_m = (1.0 - smoothstep(brow_thick, brow_thick + aa, abs(ep.y - brow_y))) * brow_in_x;
		col = mix(col, mix(brow_color.rgb, vec3(0.15, 0.10, 0.10), 0.35), brow_m * 0.95 * front_mask);
	}

	ALBEDO = col;
	ROUGHNESS = 0.88;
	METALLIC = 0.0;
	SPECULAR = 0.10;
}

void light() {
	vec3 soft_n = normalize(mix(NORMAL, VIEW, 0.32));
	float ndotl = dot(soft_n, LIGHT);
	float cel = smoothstep(shadow_threshold - cel_softness, shadow_threshold + cel_softness, ndotl);
	float lit = cel * ATTENUATION;

	vec3 light_col = clamp(LIGHT_COLOR / PI, vec3(0.0), vec3(1.35));
	vec3 ramp = mix(skin_shadow_tint.rgb * 0.74, vec3(0.95), lit);
	DIFFUSE_LIGHT += ALBEDO * light_col * ramp * 0.86;

	float ndotv = clamp(dot(NORMAL, VIEW), 0.0, 1.0);
	float rim = smoothstep(0.75, 1.0, 1.0 - ndotv) * smoothstep(-0.1, 0.35, ndotl) * ATTENUATION;
	SPECULAR_LIGHT += mix(ALBEDO, vec3(1.0), 0.3) * light_col * rim * rim_strength * 0.45;
}
