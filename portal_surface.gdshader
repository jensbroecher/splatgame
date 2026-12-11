shader_type spatial;
render_mode unshaded, blend_mix, cull_disabled, depth_draw_never;

uniform vec4 edge_color : source_color = vec4(0.02, 0.45, 0.38, 1.0);
uniform vec4 core_color : source_color = vec4(0.70, 0.55, 0.25, 1.0);
uniform float speed = 1.0;

float hash21(vec2 p) {
	p = fract(p * vec2(123.34, 456.21));
	p += dot(p, p + 45.32);
	return fract(p.x * p.y);
}

float vnoise(vec2 p) {
	vec2 i = floor(p);
	vec2 f = fract(p);
	f = f * f * (3.0 - 2.0 * f);
	float a = hash21(i);
	float b = hash21(i + vec2(1.0, 0.0));
	float c = hash21(i + vec2(0.0, 1.0));
	float d = hash21(i + vec2(1.0, 1.0));
	return mix(mix(a, b, f.x), mix(c, d, f.x), f.y);
}

void fragment() {
	vec2 p = UV * 2.0 - 1.0;
	float r = length(p);
	float ang = atan(p.y, p.x);
	float swirl = vnoise(vec2(ang * 2.3 + r * 4.0 - TIME * speed, r * 5.5 + TIME * 0.25));
	float grain = vnoise(p * 4.0 + vec2(TIME * 0.25, -TIME * 0.18));
	float mask = smoothstep(1.0, 0.55, r);
	float pulse = 0.8 + 0.2 * sin(TIME * 1.4);
	vec3 col = mix(edge_color.rgb, core_color.rgb, smoothstep(0.25, 0.82, swirl * 0.72 + grain * 0.28));
	ALBEDO = col;
	EMISSION = col * 0.9 * pulse;
	ALPHA = mask * (0.38 + 0.35 * smoothstep(0.15, 0.9, swirl + grain * 0.35));
}