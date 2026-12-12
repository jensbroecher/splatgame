shader_type spatial;
render_mode diffuse_lambert, specular_disabled;

uniform vec3 coat_color : source_color = vec3(0.84, 0.43, 0.16);
uniform vec3 marking_color : source_color = vec3(0.96, 0.91, 0.82);

// Flat-faceted vertex-coloured coat. Remaps the dark coat and cream markings while
// keeping the pink nose/ears untouched and preserving the subtle per-facet shading.
void fragment() {
	vec3 col = COLOR.rgb;
	float luma = dot(col, vec3(0.299, 0.587, 0.114));
	float red_excess = col.r - col.b;

	if (luma < 0.12 && red_excess < 0.05) {
		// Original main coat cluster (~0.03..0.045)
		float facet = mix(0.88, 1.12, clamp((luma - 0.025) / 0.025, 0.0, 1.0));
		col = coat_color * facet;
	} else if (luma > 0.75 && red_excess < 0.18) {
		// Original bib / paws / muzzle markings (~0.85..0.92)
		float facet = mix(0.94, 1.04, clamp((luma - 0.84) / 0.08, 0.0, 1.0));
		col = marking_color * facet;
	}

	ALBEDO = col;
	EMISSION = col * 0.2;
	ROUGHNESS = 1.0;
}
