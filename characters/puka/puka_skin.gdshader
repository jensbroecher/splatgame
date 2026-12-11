shader_type spatial;
render_mode diffuse_lambert, specular_disabled;

// Flat-faceted vertex-coloured coat. A little of her own colour always shows,
// so the white bib stays white in the shade.
void fragment() {
	ALBEDO = COLOR.rgb;
	EMISSION = COLOR.rgb * 0.2;
	ROUGHNESS = 1.0;
}
