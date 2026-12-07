shader_type spatial;
render_mode cull_disabled, diffuse_burley, specular_schlick_ggx;

// Complete RPG-Maker-style 3D Landscape Shader (v5).
// - 15 ground biomes with seamless world-space blending
// - Recessed animated water (shallow, deep, lily pond, directional stream channel)
// - Seamless radius-1.0 45-degree diagonals & rounded corners
// - Auto-biome matching for slope corners, half-terraces, streams, walls, fences & cliffs
// - Smooth rock-to-water waterfall blending, solid stone masonry, weathered timber, lily pads
// - Exact hover-cursor rotation preview via MODEL_MATRIX

uniform sampler2D terrain_ids : filter_nearest, repeat_disable;
uniform sampler2D tex_grass : source_color, filter_linear_mipmap, repeat_enable;
uniform sampler2D tex_forest : source_color, filter_linear_mipmap, repeat_enable;
uniform sampler2D tex_cobble : source_color, filter_linear_mipmap, repeat_enable;
uniform sampler2D tex_rock_albedo : source_color, filter_linear_mipmap, repeat_enable;
uniform sampler2D tex_rock_normal : hint_normal, filter_linear_mipmap, repeat_enable;
uniform sampler2D tex_rock_roughness : filter_linear_mipmap, repeat_enable;

uniform vec2 map_origin = vec2(-14.0, -14.0);
uniform float cell_size = 2.0;
uniform float elevation_step = 1.0;
uniform float uv_scale = 0.0833333;
uniform float blend_width = 0.14;
uniform float bevel_radius = 0.22;
uniform float cliff_uv_scale = 0.5;

varying vec3 v_world;
varying vec3 v_world_normal;
varying vec2 v_tex_wpos;
varying float v_cliff_bevel;
varying flat ivec2 v_self_cell;
varying flat int v_mesh_id;
varying flat int v_part_id;
varying flat int v_inst_rot;
varying vec2 v_mesh_uv;

// Tile ID constants (must match tiles/ground_grid.gd v5)
const int ID_GRASS = 0;
const int ID_MEADOW = 1;
const int ID_FOREST = 2;
const int ID_DIRT = 3;
const int ID_COBBLE = 4;
const int ID_FLAGSTONE = 5;
const int ID_BRICK = 6;
const int ID_SAND = 7;
const int ID_GRAVEL = 8;
const int ID_MUD = 9;
const int ID_DARK_MOSS = 10;
const int ID_FARMLAND = 11;
const int ID_AUTUMN = 12;
const int ID_RED_CLAY = 13;
const int ID_SNOW = 14;

const int ID_SHALLOW_WATER = 15;
const int ID_DEEP_WATER = 16;
const int ID_LILY_POND = 17;
const int ID_STREAM_CHANNEL = 18;

const int ID_COBBLE_DIAG = 19;
const int ID_COBBLE_CORNER = 20;
const int ID_DIRT_DIAG = 21;
const int ID_DIRT_CORNER = 22;
const int ID_SAND_DIAG = 23;
const int ID_SAND_CORNER = 24;

const int ID_GRASS_SLOPE = 25;
const int ID_FOREST_SLOPE = 26;
const int ID_DIRT_SLOPE = 27;
const int ID_COBBLE_SLOPE = 28;
const int ID_SAND_SLOPE = 29;
const int ID_SNOW_SLOPE = 30;
const int ID_ROCKY_RAMP = 31;
const int ID_SLOPE_OUTER = 32;
const int ID_SLOPE_INNER = 33;
const int ID_HALF_TERRACE = 34;
const int ID_HALF_SLOPE = 35;

const int ID_STONE_STAIRS = 36;
const int ID_WOOD_STAIRS = 37;
const int ID_WOOD_BRIDGE = 38;
const int ID_STONE_BRIDGE = 39;
const int ID_WOOD_DOCK = 40;
const int ID_STONE_WALL = 41;
const int ID_STONE_WALL_CORNER = 42;
const int ID_WOOD_FENCE = 43;

const int ID_CLIFF_STRAIGHT = 44;
const int ID_CLIFF_CURVED_OUTER = 45;
const int ID_CLIFF_CURVED_INNER = 46;
const int ID_CLIFF_WATERFALL = 47;

// Returns ivec4(tile_id, height_y, rot_steps, cliff_mask)
ivec4 fetch_cell(ivec2 c) {
	ivec2 sz = textureSize(terrain_ids, 0);
	if (c.x < 0 || c.y < 0 || c.x >= sz.x || c.y >= sz.y) {
		return ivec4(255, -999, 0, 0);
	}
	vec4 pix = texelFetch(terrain_ids, c, 0);
	int id = int(pix.r * 255.0 + 0.5);
	if (id == 255) {
		return ivec4(255, -999, 0, 0);
	}
	int hy = int(pix.g * 255.0 + 0.5) - 128;
	int rot = int(pix.b * 255.0 + 0.5) & 3;
	int mask = int(pix.a * 255.0 + 0.5);
	return ivec4(id, hy, rot, mask);
}

vec2 unrotate_uv(vec2 local, int rot) {
	int r = rot & 3;
	if (r == 1) {
		return vec2(local.y, 1.0 - local.x);
	} else if (r == 2) {
		return vec2(1.0 - local.x, 1.0 - local.y);
	} else if (r == 3) {
		return vec2(1.0 - local.y, local.x);
	}
	return local;
}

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

float fbm2(vec2 p) {
	float v = 0.0;
	v += 0.60 * vnoise(p);
	v += 0.30 * vnoise(p * 2.07 + vec2(17.3, 9.1));
	v += 0.10 * vnoise(p * 4.31 + vec2(3.7, 29.4));
	return v;
}

struct SurfSample {
	vec3 albedo;
	float roughness;
	float specular;
	float water;
	vec3 world_norm;
};

SurfSample make_surf(vec3 alb, float rough, float spec, float wat, vec3 n) {
	SurfSample s;
	s.albedo = alb;
	s.roughness = rough;
	s.specular = spec;
	s.water = wat;
	s.world_norm = n;
	return s;
}

SurfSample mix_surf(SurfSample a, SurfSample b, float t) {
	SurfSample s;
	s.albedo = mix(a.albedo, b.albedo, t);
	s.roughness = mix(a.roughness, b.roughness, t);
	s.specular = mix(a.specular, b.specular, t);
	s.water = mix(a.water, b.water, t);
	s.world_norm = normalize(mix(a.world_norm, b.world_norm, t));
	return s;
}

// --- 15 Biome Material Functions ---

SurfSample mat_grass(vec2 uv, vec2 wpos, vec3 base_n) {
	vec3 c1 = texture(tex_grass, uv).rgb;
	vec3 c2 = texture(tex_grass, uv * 0.37 + vec2(0.41, 0.19)).rgb;
	float macro = fbm2(wpos * 0.22);
	vec3 col = mix(c1, c2, 0.35);
	col *= mix(vec3(0.90, 0.96, 0.86), vec3(1.08, 1.05, 0.92), macro);
	return make_surf(col, 0.88, 0.15, 0.0, base_n);
}

SurfSample mat_meadow(vec2 uv, vec2 wpos, vec3 base_n) {
	SurfSample g = mat_grass(uv, wpos, base_n);
	float patch_mask = smoothstep(0.40, 0.68, fbm2(wpos * 0.65 + vec2(5.2, 8.7)));
	vec2 cell_p = wpos * 5.5;
	vec2 cid = floor(cell_p);
	vec2 cf = fract(cell_p) - 0.5;
	float h = hash21(cid);
	vec2 offset = (vec2(hash21(cid + 1.3), hash21(cid + 7.1)) - 0.5) * 0.48;
	float d = length(cf - offset);
	float flower = (1.0 - smoothstep(0.10, 0.24, d)) * step(0.44, h) * patch_mask;

	vec3 fcol = vec3(1.0, 0.85, 0.18);
	if (h > 0.84) {
		fcol = vec3(0.96, 0.96, 0.98);
		if (d < 0.08) fcol = vec3(0.98, 0.75, 0.15);
	} else if (h > 0.72) {
		fcol = vec3(0.48, 0.62, 0.98);
	} else if (h > 0.60) {
		fcol = vec3(0.88, 0.46, 0.88);
	}
	vec3 base_col = mix(g.albedo, g.albedo * vec3(0.82, 1.06, 0.78), patch_mask * 0.5);
	g.albedo = mix(base_col, fcol, flower * 0.9);
	return g;
}

SurfSample mat_forest(vec2 uv, vec2 wpos, vec3 base_n) {
	vec3 c1 = texture(tex_forest, uv).rgb * 1.10;
	vec3 c2 = texture(tex_grass, uv * 0.8).rgb * vec3(0.65, 0.78, 0.55);
	float moss = smoothstep(0.48, 0.72, fbm2(wpos * 0.45 + vec2(11.0, 3.0)));
	vec3 col = mix(c1, c2, moss * 0.42);
	return make_surf(col, 0.92, 0.12, 0.0, base_n);
}

SurfSample mat_dirt(vec2 uv, vec2 wpos, vec3 base_n) {
	vec3 f = texture(tex_forest, uv * 1.25).rgb;
	vec3 r = texture(tex_rock_albedo, uv * 1.6).rgb;
	float n = fbm2(wpos * 0.8);
	vec3 dirt = mix(f * vec3(1.22, 0.98, 0.76), r * vec3(0.78, 0.60, 0.42), 0.52);
	dirt *= mix(0.88, 1.10, n);
	vec3 rn = texture(tex_rock_normal, uv * 1.8).rgb * 2.0 - 1.0;
	vec3 wn = normalize(base_n + vec3(rn.x, 0.0, rn.y) * 0.18);
	return make_surf(dirt, 0.86, 0.16, 0.0, wn);
}

SurfSample mat_cobble(vec2 uv, vec2 wpos, vec3 base_n) {
	vec3 c = texture(tex_cobble, uv * 1.15).rgb;
	vec3 r_norm = texture(tex_rock_normal, uv * 1.15).rgb * 2.0 - 1.0;
	float wear = fbm2(wpos * 0.5);
	c *= mix(vec3(0.90, 0.89, 0.86), vec3(1.05, 1.02, 0.97), wear);
	vec3 wn = normalize(base_n + vec3(r_norm.x, 0.0, r_norm.y) * 0.22);
	return make_surf(c, 0.62, 0.35, 0.0, wn);
}

SurfSample mat_flagstone(vec2 uv, vec2 wpos, vec3 base_n) {
	// Ashlar flagstone plaza slabs with mossy mortar joints
	vec2 gp = wpos * 1.05;
	float row = floor(gp.y);
	gp.x += mod(row, 2.0) * 0.5;
	vec2 cell_id = floor(gp);
	vec2 f = fract(gp);
	float edge = min(min(f.x, 1.0 - f.x), min(f.y, 1.0 - f.y));
	float joint = 1.0 - smoothstep(0.03, 0.085, edge);

	float tile_var = hash21(cell_id);
	vec3 stone = mix(
		texture(tex_rock_albedo, uv * 1.4 + vec2(tile_var * 0.3)).rgb * vec3(0.95, 0.96, 0.98),
		texture(tex_cobble, uv * 0.7).rgb * vec3(0.92, 0.93, 0.90),
		0.35
	);
	stone *= mix(0.84, 1.10, tile_var);
	// Subtle weathered moss creeping from joints
	float moss_n = fbm2(wpos * 1.3 + vec2(4.1, 8.9));
	float moss_mask = clamp(joint * 0.9 + smoothstep(0.56, 0.78, moss_n) * (1.0 - smoothstep(0.0, 0.28, edge)) * 0.75, 0.0, 1.0);
	vec3 moss_col = texture(tex_grass, uv * 1.2).rgb * vec3(0.68, 0.88, 0.58);
	vec3 col = mix(stone, moss_col, moss_mask);
	col *= mix(1.0, 0.68, joint * 0.65);

	vec3 rn = texture(tex_rock_normal, uv * 1.4).rgb * 2.0 - 1.0;
	vec3 wn = normalize(base_n + vec3(rn.x, 0.0, rn.y) * 0.24);
	return make_surf(col, mix(0.58, 0.90, moss_mask), mix(0.36, 0.14, moss_mask), 0.0, wn);
}

SurfSample mat_brick(vec2 uv, vec2 wpos, vec3 base_n) {
	// Warm running-bond courtyard terracotta brick pavers
	vec2 bp = vec2(wpos.x * 2.2, wpos.y * 4.4);
	float row = floor(bp.y);
	bp.x += mod(row, 2.0) * 0.5;
	vec2 bid = floor(bp);
	vec2 bf = fract(bp);
	float gap_x = smoothstep(0.0, 0.06, bf.x) * (1.0 - smoothstep(0.94, 1.0, bf.x));
	float gap_y = smoothstep(0.0, 0.11, bf.y) * (1.0 - smoothstep(0.89, 1.0, bf.y));
	float brick_mask = gap_x * gap_y;

	float bvar = hash21(bid);
	vec3 clay_a = vec3(0.64, 0.31, 0.21);
	vec3 clay_b = vec3(0.76, 0.42, 0.26);
	vec3 clay_c = vec3(0.52, 0.26, 0.19);
	vec3 bcol = mix(clay_a, clay_b, bvar);
	if (bvar > 0.78) bcol = mix(bcol, clay_c, 0.6);
	float grain = fbm2(wpos * 4.0);
	bcol *= mix(0.88, 1.12, grain);
	vec3 mortar = vec3(0.56, 0.53, 0.48) * mix(0.85, 1.05, grain);
	vec3 col = mix(mortar, bcol, brick_mask);

	vec3 rn = texture(tex_rock_normal, uv * 2.0).rgb * 2.0 - 1.0;
	vec3 wn = normalize(base_n + vec3(rn.x, 0.0, rn.y) * 0.20);
	return make_surf(col, mix(0.88, 0.66, brick_mask), mix(0.15, 0.30, brick_mask), 0.0, wn);
}

SurfSample mat_sand(vec2 uv, vec2 wpos, vec3 base_n) {
	vec3 r = texture(tex_rock_albedo, uv * 1.4).rgb;
	float grain = vnoise(wpos * 18.0);
	float ripple = sin(wpos.x * 5.5 + wpos.y * 2.2 + vnoise(wpos * 1.5) * 2.5) * 0.5 + 0.5;
	vec3 sand_base = mix(vec3(0.84, 0.75, 0.55), vec3(0.93, 0.85, 0.66), ripple * 0.6 + grain * 0.25);
	vec3 col = mix(sand_base, r * vec3(1.12, 1.00, 0.76), 0.28);
	float rip_dx = cos(wpos.x * 5.5 + wpos.y * 2.2) * 0.10;
	vec3 wn = normalize(base_n + vec3(rip_dx, 0.0, rip_dx * 0.4));
	return make_surf(col, 0.72, 0.30, 0.0, wn);
}

SurfSample mat_gravel(vec2 uv, vec2 wpos, vec3 base_n) {
	vec3 r = texture(tex_rock_albedo, uv * 1.5).rgb;
	vec3 c = texture(tex_cobble, uv * 2.1).rgb;
	vec3 col = mix(r * vec3(0.88, 0.90, 0.93), c * vec3(0.75, 0.77, 0.80), 0.45);
	vec3 rn = texture(tex_rock_normal, uv * 2.0).rgb * 2.0 - 1.0;
	vec3 wn = normalize(base_n + vec3(rn.x, 0.0, rn.y) * 0.35);
	return make_surf(col, 0.78, 0.25, 0.0, wn);
}

SurfSample mat_mud(vec2 uv, vec2 wpos, vec3 base_n) {
	vec3 f = texture(tex_forest, uv * 1.1).rgb;
	vec3 r = texture(tex_rock_albedo, uv * 1.3).rgb;
	vec3 mud_col = mix(f, r, 0.4) * vec3(0.55, 0.46, 0.38);
	float puddle = smoothstep(0.52, 0.66, fbm2(wpos * 0.75 + vec2(3.1, 7.4)));
	vec3 puddle_col = mud_col * vec3(0.58, 0.65, 0.70);
	vec3 rn = texture(tex_rock_normal, uv * 1.4).rgb * 2.0 - 1.0;
	vec3 mud_n = normalize(base_n + vec3(rn.x, 0.0, rn.y) * 0.22);
	vec3 final_n = normalize(mix(mud_n, vec3(0.0, 1.0, 0.0), puddle * 0.85));
	return make_surf(
		mix(mud_col, puddle_col, puddle),
		mix(0.68, 0.08, puddle),
		mix(0.25, 0.85, puddle),
		puddle * 0.3,
		final_n
	);
}

SurfSample mat_dark_moss(vec2 uv, vec2 wpos, vec3 base_n) {
	// Deep emerald/teal bog moss with velvety micro-tufts and damp patches
	vec3 g = texture(tex_grass, uv * 1.1).rgb;
	vec3 f = texture(tex_forest, uv * 0.9).rgb;
	float m1 = fbm2(wpos * 0.95 + vec2(2.3, 6.1));
	float m2 = vnoise(wpos * 6.5);
	vec3 deep_moss = g * vec3(0.42, 0.72, 0.56);
	vec3 bright_tuft = g * vec3(0.58, 0.86, 0.52);
	vec3 bog_soil = f * vec3(0.48, 0.44, 0.36);
	vec3 col = mix(deep_moss, bright_tuft, smoothstep(0.45, 0.78, m1) * 0.75 + m2 * 0.15);
	float damp = smoothstep(0.58, 0.76, fbm2(wpos * 0.55 + vec2(14.0, 2.0)));
	col = mix(col, bog_soil * 0.8, damp * 0.38);
	return make_surf(col, mix(0.86, 0.36, damp), mix(0.14, 0.45, damp), damp * 0.12, base_n);
}

SurfSample mat_farmland(vec2 uv, vec2 wpos, vec3 base_n) {
	// Rich dark tilled garden/crop soil furrows running parallel to Z
	float furrow_phase = wpos.x * 9.5 + (vnoise(wpos * 1.4) - 0.5) * 0.8;
	float ridge = sin(furrow_phase) * 0.5 + 0.5;
	float slope_x = cos(furrow_phase) * 0.34;
	vec3 soil_base = texture(tex_forest, uv * 1.5).rgb * vec3(0.76, 0.56, 0.40);
	float clod = vnoise(wpos * 14.0);
	vec3 col = soil_base * mix(0.62, 1.14, ridge) * mix(0.88, 1.10, clod);
	vec3 wn = normalize(base_n + vec3(-slope_x, 0.0, 0.0));
	return make_surf(col, mix(0.76, 0.92, ridge), 0.18, 0.0, wn);
}

SurfSample mat_autumn(vec2 uv, vec2 wpos, vec3 base_n) {
	// Fallen autumn maple & oak leaf carpet
	vec3 floor_col = texture(tex_forest, uv).rgb * vec3(0.95, 0.72, 0.46);
	float patch_n = fbm2(wpos * 0.55 + vec2(7.3, 1.9));
	vec3 amber = vec3(0.86, 0.46, 0.14);
	vec3 crimson = vec3(0.74, 0.22, 0.14);
	vec3 gold = vec3(0.92, 0.72, 0.20);
	vec3 tint = mix(amber, crimson, smoothstep(0.35, 0.70, fbm2(wpos * 1.1 + vec2(2.0, 9.0))));
	tint = mix(tint, gold, smoothstep(0.55, 0.82, patch_n) * 0.65);

	// Scatter individual crisp leaf flecks
	vec2 lp = wpos * 5.0;
	vec2 lid = floor(lp);
	vec2 lf = fract(lp) - 0.5;
	float lh = hash21(lid);
	vec2 loff = (vec2(hash21(lid + 3.1), hash21(lid + 9.7)) - 0.5) * 0.45;
	float leaf = (1.0 - smoothstep(0.14, 0.30, length(lf - loff))) * step(0.30, lh);
	vec3 lcol = (lh > 0.76) ? gold : ((lh > 0.52) ? amber : crimson);

	vec3 col = mix(floor_col, tint * 0.88, 0.55);
	col = mix(col, lcol, leaf * 0.68);
	return make_surf(col, 0.84, 0.18, 0.0, base_n);
}

SurfSample mat_red_clay(vec2 uv, vec2 wpos, vec3 base_n) {
	// Warm terracotta / ochre canyon earth with dusty strata
	vec3 r = texture(tex_rock_albedo, uv * 1.35).rgb;
	float strata = sin(wpos.x * 1.4 + wpos.y * 0.9 + fbm2(wpos * 0.6) * 4.0) * 0.5 + 0.5;
	vec3 clay_a = vec3(0.76, 0.36, 0.22);
	vec3 clay_b = vec3(0.86, 0.54, 0.32);
	vec3 col = mix(clay_a, clay_b, strata * 0.65) * mix(vec3(0.85), r * 1.25, 0.50);
	vec3 rn = texture(tex_rock_normal, uv * 1.5).rgb * 2.0 - 1.0;
	vec3 wn = normalize(base_n + vec3(rn.x, 0.0, rn.y) * 0.26);
	return make_surf(col, 0.80, 0.20, 0.0, wn);
}

SurfSample mat_snow(vec2 uv, vec2 wpos, vec3 base_n) {
	// Crisp sunlit snow with soft frosty blue drifts & micro-sparkle
	float drift = fbm2(wpos * 0.42 + vec2(3.4, 8.2));
	float ice_patch = smoothstep(0.64, 0.82, fbm2(wpos * 0.75 + vec2(12.1, 4.7)));
	vec3 snow_hi = vec3(0.94, 0.97, 1.0);
	vec3 snow_sh = vec3(0.76, 0.86, 0.96);
	vec3 ice_col = vec3(0.68, 0.84, 0.95);
	vec3 col = mix(snow_sh, snow_hi, smoothstep(0.25, 0.75, drift));
	col = mix(col, ice_col, ice_patch * 0.48);

	// Subtle snow sparkle glints
	float sp = step(0.965, hash21(floor(wpos * 18.0)));
	col += vec3(0.18, 0.20, 0.24) * sp;

	float dx = (vnoise(wpos * 1.1 + vec2(0.1, 0.0)) - vnoise(wpos * 1.1)) * 0.45;
	float dz = (vnoise(wpos * 1.1 + vec2(0.0, 0.1)) - vnoise(wpos * 1.1)) * 0.45;
	vec3 wn = normalize(base_n + vec3(-dx, 0.0, -dz));
	return make_surf(col, mix(0.62, 0.18, ice_patch), mix(0.32, 0.75, ice_patch), 0.0, wn);
}

SurfSample mat_water(vec2 uv, vec2 wpos, bool is_deep, vec2 flow_dir) {
	float t = TIME;
	vec2 fdir = (length(flow_dir) > 0.01) ? flow_dir : vec2(0.35, 0.22);
	vec2 w1 = wpos * 1.6 - fdir * t;
	vec2 w2 = wpos * 2.7 + vec2(-fdir.y * 0.7, fdir.x * 0.7) * t - fdir * (t * 0.65);
	float n1 = vnoise(w1);
	float n2 = vnoise(w2);
	float waves = (n1 + n2) * 0.5;

	float eps = 0.08;
	float hx = (vnoise(w1 + vec2(eps, 0.0)) - n1) + (vnoise(w2 + vec2(eps, 0.0)) - n2);
	float hz = (vnoise(w1 + vec2(0.0, eps)) - n1) + (vnoise(w2 + vec2(0.0, eps)) - n2);
	float wave_amp = is_deep ? 1.30 : 0.90;
	vec3 water_n = normalize(vec3(-hx * wave_amp, 1.0, -hz * wave_amp));

	vec2 refract_wpos = wpos + water_n.xz * (is_deep ? 0.24 : 0.14);
	vec3 bed = texture(tex_rock_albedo, refract_wpos * 0.14).rgb * vec3(0.88, 0.80, 0.62);
	float c_a = vnoise(refract_wpos * 3.8 - fdir * (t * 1.4));
	float c_b = vnoise(refract_wpos * 4.1 + vec2(-0.5, 0.55) * t);
	float caustics = smoothstep(0.58, 0.88, (c_a + c_b) * 0.5);
	bed += vec3(0.32, 0.45, 0.48) * caustics * (is_deep ? 0.32 : 0.85);

	vec3 shallow_col = vec3(0.10, 0.55, 0.62);
	vec3 deep_col = vec3(0.04, 0.21, 0.39);
	vec3 water_tint = is_deep ? mix(shallow_col, deep_col, 0.78) : shallow_col;
	float absorption = is_deep ? 0.85 : 0.54;
	vec3 col = mix(bed, water_tint, absorption);
	col += vec3(0.12, 0.19, 0.23) * smoothstep(0.68, 0.88, waves);

	return make_surf(col, 0.06, 0.92, is_deep ? 1.0 : 0.85, water_n);
}

SurfSample apply_shore_foam(SurfSample land, SurfSample wat, float w_mask, vec2 wpos) {
	SurfSample res = mix_surf(land, wat, w_mask);
	float wet_band = smoothstep(0.02, 0.35, w_mask) * (1.0 - smoothstep(0.35, 0.65, w_mask));
	res.albedo *= mix(1.0, 0.76, wet_band);
	res.roughness = mix(res.roughness, 0.22, wet_band * 0.7);

	float wave_phase = sin(wpos.x * 2.5 + wpos.y * 2.5 + TIME * 2.6) * 0.04;
	float edge_band = 1.0 - abs(w_mask - (0.48 + wave_phase)) / 0.18;
	float foam_noise = fbm2(wpos * 3.5 + vec2(TIME * 0.25, -TIME * 0.2));
	float foam = clamp(edge_band, 0.0, 1.0) * smoothstep(0.32, 0.68, foam_noise);
	res.albedo = mix(res.albedo, vec3(0.92, 0.96, 0.98), foam * 0.78);
	res.roughness = mix(res.roughness, 0.35, foam * 0.6);
	return res;
}

// Map any explicit biome/slope ID to its canonical biome ID (0..14), or -1 if auto-biome/water
int explicit_biome_of(int id) {
	if (id >= 0 && id <= 14) return id;
	if (id == ID_GRASS_SLOPE) return ID_GRASS;
	if (id == ID_FOREST_SLOPE) return ID_FOREST;
	if (id == ID_DIRT_SLOPE) return ID_DIRT;
	if (id == ID_COBBLE_SLOPE || id == ID_STONE_STAIRS) return ID_COBBLE;
	if (id == ID_SAND_SLOPE) return ID_SAND;
	if (id == ID_SNOW_SLOPE) return ID_SNOW;
	if (id == ID_ROCKY_RAMP) return ID_GRAVEL;
	if (id == ID_COBBLE_DIAG || id == ID_COBBLE_CORNER) return ID_COBBLE;
	if (id == ID_DIRT_DIAG || id == ID_DIRT_CORNER) return ID_DIRT;
	if (id == ID_SAND_DIAG || id == ID_SAND_CORNER) return ID_SAND;
	return -1;
}

// Resolve biome for auto-biome tiles (slope corners, half-terraces, stream banks, walls, cliffs)
int resolve_neighbor_biome(ivec2 cell_c, int self_y) {
	int best_biome = ID_GRASS;
	int best_prio = -9999;

	ivec4 n0 = fetch_cell(cell_c + ivec2(0, -1));
	if (n0.x != 255) {
		int b = explicit_biome_of(n0.x);
		if (b >= 0) {
			int prio = (n0.y >= self_y) ? (100 + n0.y) : n0.y;
			if (prio > best_prio) { best_prio = prio; best_biome = b; }
		}
	}
	ivec4 n1 = fetch_cell(cell_c + ivec2(-1, 0));
	if (n1.x != 255) {
		int b = explicit_biome_of(n1.x);
		if (b >= 0) {
			int prio = (n1.y >= self_y) ? (100 + n1.y) : n1.y;
			if (prio > best_prio) { best_prio = prio; best_biome = b; }
		}
	}
	ivec4 n2 = fetch_cell(cell_c + ivec2(1, 0));
	if (n2.x != 255) {
		int b = explicit_biome_of(n2.x);
		if (b >= 0) {
			int prio = (n2.y >= self_y) ? (100 + n2.y) : n2.y;
			if (prio > best_prio) { best_prio = prio; best_biome = b; }
		}
	}
	ivec4 n3 = fetch_cell(cell_c + ivec2(0, 1));
	if (n3.x != 255) {
		int b = explicit_biome_of(n3.x);
		if (b >= 0) {
			int prio = (n3.y >= self_y) ? (100 + n3.y) : n3.y;
			if (prio > best_prio) { best_prio = prio; best_biome = b; }
		}
	}
	return best_biome;
}

SurfSample sample_biome(int biome_id, vec2 uv, vec2 wpos, vec3 base_n) {
	if (biome_id == ID_GRASS) return mat_grass(uv, wpos, base_n);
	if (biome_id == ID_MEADOW) return mat_meadow(uv, wpos, base_n);
	if (biome_id == ID_FOREST) return mat_forest(uv, wpos, base_n);
	if (biome_id == ID_DIRT) return mat_dirt(uv, wpos, base_n);
	if (biome_id == ID_COBBLE) return mat_cobble(uv, wpos, base_n);
	if (biome_id == ID_FLAGSTONE) return mat_flagstone(uv, wpos, base_n);
	if (biome_id == ID_BRICK) return mat_brick(uv, wpos, base_n);
	if (biome_id == ID_SAND) return mat_sand(uv, wpos, base_n);
	if (biome_id == ID_GRAVEL) return mat_gravel(uv, wpos, base_n);
	if (biome_id == ID_MUD) return mat_mud(uv, wpos, base_n);
	if (biome_id == ID_DARK_MOSS) return mat_dark_moss(uv, wpos, base_n);
	if (biome_id == ID_FARMLAND) return mat_farmland(uv, wpos, base_n);
	if (biome_id == ID_AUTUMN) return mat_autumn(uv, wpos, base_n);
	if (biome_id == ID_RED_CLAY) return mat_red_clay(uv, wpos, base_n);
	if (biome_id == ID_SNOW) return mat_snow(uv, wpos, base_n);
	return mat_grass(uv, wpos, base_n);
}

vec2 rotate_flow(vec2 dir, int rot) {
	int r = rot & 3;
	if (r == 1) return vec2(-dir.y, dir.x);
	if (r == 2) return vec2(-dir.x, -dir.y);
	if (r == 3) return vec2(dir.y, -dir.x);
	return dir;
}

SurfSample cell_sample(ivec2 cell_c, int self_y, int id, int rot, vec2 uv, vec2 local_world, vec2 wpos, vec3 base_n) {
	vec2 local = unrotate_uv(local_world, rot);
	float edge_n = (fbm2(wpos * 1.8) - 0.5) * 0.14;

	// Direct ground biomes (0..14)
	if (id >= 0 && id <= 14) {
		return sample_biome(id, uv, wpos, base_n);
	}

	// Water & waterways (15..18)
	if (id == ID_SHALLOW_WATER || id == ID_WOOD_DOCK || id == ID_WOOD_BRIDGE || id == ID_STONE_BRIDGE) {
		return mat_water(uv, wpos, false, vec2(0.32, 0.20));
	}
	if (id == ID_DEEP_WATER) {
		return mat_water(uv, wpos, true, vec2(0.26, 0.18));
	}
	if (id == ID_LILY_POND) {
		SurfSample w = mat_water(uv, wpos, false, vec2(0.08, 0.06));
		// Slightly greener tranquil pond tint
		w.albedo = mix(w.albedo, vec3(0.08, 0.42, 0.38), 0.25);
		return w;
	}
	if (id == ID_STREAM_CHANNEL) {
		int bank_b = resolve_neighbor_biome(cell_c, self_y);
		SurfSample bank = sample_biome(bank_b, uv, wpos, base_n);
		// Add wet pebbled bank edging right next to stream
		SurfSample peb = mat_gravel(uv, wpos, base_n);
		float dist_c = abs(local.x - 0.5);
		float peb_mask = (1.0 - smoothstep(0.34, 0.46, dist_c + edge_n * 0.25)) * smoothstep(0.20, 0.32, dist_c);
		bank = mix_surf(bank, peb, peb_mask * 0.55);

		vec2 fdir = rotate_flow(vec2(0.0, 1.35), rot);
		SurfSample wat = mat_water(uv, wpos, false, fdir);
		// Flowing whitewater riffles down center
		float stream_m = 1.0 - smoothstep(0.24, 0.36, dist_c + edge_n * 0.22);
		float riffle = smoothstep(0.55, 0.85, fbm2(vec2(local.x * 7.0, local.y * 3.5 - TIME * 1.9)));
		wat.albedo = mix(wat.albedo, vec3(0.88, 0.96, 0.99), riffle * 0.26);
		return apply_shore_foam(bank, wat, stream_m, wpos);
	}

	// Seamless 45-degree diagonals & true radius-1.0 rounded corners (19..24)
	// Path fills North & East edges, Grass fills West & South edges -> aligns seamlessly!
	float diag = smoothstep(-0.07, 0.07, (local.x - local.y) * 0.7071 + edge_n * 0.55);
	float corner_dist = length(local - vec2(1.0, 0.0)) + edge_n * 0.42;
	float corner_r1 = 1.0 - smoothstep(0.90, 1.06, corner_dist);

	if (id == ID_COBBLE_DIAG || id == ID_COBBLE_CORNER) {
		return mix_surf(mat_grass(uv, wpos, base_n), mat_cobble(uv, wpos, base_n), (id == ID_COBBLE_DIAG) ? diag : corner_r1);
	}
	if (id == ID_DIRT_DIAG || id == ID_DIRT_CORNER) {
		return mix_surf(mat_grass(uv, wpos, base_n), mat_dirt(uv, wpos, base_n), (id == ID_DIRT_DIAG) ? diag : corner_r1);
	}
	if (id == ID_SAND_DIAG || id == ID_SAND_CORNER) {
		return mix_surf(mat_grass(uv, wpos, base_n), mat_sand(uv, wpos, base_n), (id == ID_SAND_DIAG) ? diag : corner_r1);
	}

	// Explicit biome slopes (25..31)
	if (id == ID_GRASS_SLOPE) return mat_grass(uv, wpos, base_n);
	if (id == ID_FOREST_SLOPE) return mat_forest(uv, wpos, base_n);
	if (id == ID_DIRT_SLOPE) return mat_dirt(uv, wpos, base_n);
	if (id == ID_COBBLE_SLOPE || id == ID_STONE_STAIRS) return mat_cobble(uv, wpos, base_n);
	if (id == ID_SAND_SLOPE) return mat_sand(uv, wpos, base_n);
	if (id == ID_SNOW_SLOPE) return mat_snow(uv, wpos, base_n);
	if (id == ID_ROCKY_RAMP) {
		SurfSample gr = mat_gravel(uv, wpos, base_n);
		// Subtle stone step-tread accents along the rocky mountain trail
		float tread = smoothstep(0.76, 0.94, fract(local.y * 4.0));
		gr.albedo *= mix(1.0, 0.86, tread * 0.45);
		return gr;
	}

	// Auto-biome slopes, half-terraces, walls, fences & sculpted cliff tops
	if (id == ID_SLOPE_OUTER || id == ID_SLOPE_INNER || id == ID_HALF_TERRACE || id == ID_HALF_SLOPE
		|| id == ID_STONE_WALL || id == ID_STONE_WALL_CORNER || id == ID_WOOD_FENCE
		|| id == ID_CLIFF_STRAIGHT || id == ID_CLIFF_CURVED_OUTER || id == ID_CLIFF_CURVED_INNER) {
		int b = resolve_neighbor_biome(cell_c, self_y);
		return sample_biome(b, uv, wpos, base_n);
	}

	// Waterfall cliff top & base stream (47)
	if (id == ID_CLIFF_WATERFALL) {
		int b = resolve_neighbor_biome(cell_c, self_y);
		SurfSample land = sample_biome(b, uv, wpos, base_n);
		vec2 fdir = rotate_flow(vec2(0.0, 1.55), rot);
		SurfSample wat = mat_water(uv, wpos, false, fdir);
		float stream_m = 1.0 - smoothstep(0.24, 0.36, abs(local.x - 0.5) + edge_n * 0.25);
		return apply_shore_foam(land, wat, stream_m, wpos);
	}

	return mat_grass(uv, wpos, base_n);
}

void vertex() {
	v_mesh_id = int(round(COLOR.r * 255.0));
	v_part_id = int(round(COLOR.g * 255.0));
	v_mesh_uv = COLOR.ba;

	vec3 mx = normalize((MODEL_MATRIX * vec4(1.0, 0.0, 0.0, 0.0)).xyz);
	if (abs(mx.x) >= abs(mx.z)) {
		v_inst_rot = (mx.x >= 0.0) ? 0 : 2;
	} else {
		v_inst_rot = (mx.z >= 0.0) ? 1 : 3;
	}

	vec3 world_pos = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
	vec3 world_norm = normalize((MODEL_MATRIX * vec4(NORMAL, 0.0)).xyz);
	vec2 tex_wpos = world_pos.xz;
	float cliff_bevel = 0.0;

	vec3 cell_center_world = (MODEL_MATRIX * vec4(0.0, 0.0, 0.0, 1.0)).xyz;
	vec2 center_xz = (v_part_id == 6)
		? (world_pos.xz - (v_mesh_uv - vec2(0.5)) * cell_size)
		: cell_center_world.xz;
	vec2 p_center = (center_xz - map_origin) / max(cell_size, 0.001);
	ivec2 self_c = ivec2(round(p_center - vec2(0.5)));
	v_self_cell = self_c;

	// Apply rounded cliff-top / shoreline bank bevel on flat ground tiles (0..14, 19..24, 41..43)
	bool can_bevel = (v_part_id == 0) && (
		(v_mesh_id >= 0 && v_mesh_id <= 14)
		|| (v_mesh_id >= 19 && v_mesh_id <= 24)
		|| (v_mesh_id >= 41 && v_mesh_id <= 43)
	);
	if (can_bevel) {
		ivec4 self = fetch_cell(self_c);

		if (self.x != 255 && self.w > 0) {
			float b = clamp(bevel_radius / max(cell_size, 0.001), 0.01, 0.45);
			vec2 u = clamp((world_pos.xz - cell_center_world.xz) / max(cell_size, 0.001) + vec2(0.5), vec2(0.0), vec2(1.0));

			bool cliff_w = (self.w & 1) != 0;
			bool cliff_e = (self.w & 2) != 0;
			bool cliff_n = (self.w & 4) != 0;
			bool cliff_s = (self.w & 8) != 0;

			float x_min = cliff_w ? b : 0.0;
			float x_max = cliff_e ? (1.0 - b) : 1.0;
			float z_min = cliff_n ? b : 0.0;
			float z_max = cliff_s ? (1.0 - b) : 1.0;

			vec2 q = vec2(clamp(u.x, x_min, x_max), clamp(u.y, z_min, z_max));
			vec2 delta = u - q;
			float dist = length(delta);

			if (dist > 0.0001) {
				vec2 dir = delta / dist;
				float t = clamp(dist / b, 0.0, 1.0);

				// Taper bevel drop smoothly to 0 at concave L-corners where a same-height
				// neighbor does not bevel the shared edge (eliminates 22cm L-corner tears!)
				ivec4 nb_w = fetch_cell(self_c + ivec2(-1, 0));
				ivec4 nb_e = fetch_cell(self_c + ivec2(1, 0));
				ivec4 nb_n = fetch_cell(self_c + ivec2(0, -1));
				ivec4 nb_s = fetch_cell(self_c + ivec2(0, 1));

				float span = max(b * 1.4, 0.001);
				float taper = 1.0;
				if (delta.y < -0.0001) {
					if (!cliff_w && !(nb_w.x != 255 && nb_w.y == self.y && (nb_w.w & 4) != 0)) {
						taper *= smoothstep(0.0, span, u.x);
					}
					if (!cliff_e && !(nb_e.x != 255 && nb_e.y == self.y && (nb_e.w & 4) != 0)) {
						taper *= smoothstep(0.0, span, 1.0 - u.x);
					}
				}
				if (delta.y > 0.0001) {
					if (!cliff_w && !(nb_w.x != 255 && nb_w.y == self.y && (nb_w.w & 8) != 0)) {
						taper *= smoothstep(0.0, span, u.x);
					}
					if (!cliff_e && !(nb_e.x != 255 && nb_e.y == self.y && (nb_e.w & 8) != 0)) {
						taper *= smoothstep(0.0, span, 1.0 - u.x);
					}
				}
				if (delta.x < -0.0001) {
					if (!cliff_n && !(nb_n.x != 255 && nb_n.y == self.y && (nb_n.w & 1) != 0)) {
						taper *= smoothstep(0.0, span, u.y);
					}
					if (!cliff_s && !(nb_s.x != 255 && nb_s.y == self.y && (nb_s.w & 1) != 0)) {
						taper *= smoothstep(0.0, span, 1.0 - u.y);
					}
				}
				if (delta.x > 0.0001) {
					if (!cliff_n && !(nb_n.x != 255 && nb_n.y == self.y && (nb_n.w & 2) != 0)) {
						taper *= smoothstep(0.0, span, u.y);
					}
					if (!cliff_s && !(nb_s.x != 255 && nb_s.y == self.y && (nb_s.w & 2) != 0)) {
						taper *= smoothstep(0.0, span, 1.0 - u.y);
					}
				}

				float y_drop = bevel_radius * (1.0 - sqrt(max(0.0, 1.0 - t * t))) * taper;
				world_pos.y -= y_drop;
				VERTEX = (inverse(MODEL_MATRIX) * vec4(world_pos, 1.0)).xyz;

				// Unfold texture coordinates by true circular arc length so top textures
				// wrap smoothly over curved bevel lips with zero planar UV stretching!
				vec2 q_world = cell_center_world.xz + (q - vec2(0.5)) * cell_size;
				float arc_len = mix(dist * cell_size, bevel_radius * asin(clamp(t, 0.0, 1.0)), taper);
				tex_wpos = q_world + dir * arc_len;

				// Flag cliff-wall bevels (dropping >= 1 floor, not gentle same-floor water banks)
				bool is_cliff_drop = false;
				if (delta.x < -0.0001 && (nb_w.x == 255 || nb_w.y < self.y)) is_cliff_drop = true;
				if (delta.x > 0.0001 && (nb_e.x == 255 || nb_e.y < self.y)) is_cliff_drop = true;
				if (delta.y < -0.0001 && (nb_n.x == 255 || nb_n.y < self.y)) is_cliff_drop = true;
				if (delta.y > 0.0001 && (nb_s.x == 255 || nb_s.y < self.y)) is_cliff_drop = true;
				if (is_cliff_drop) {
					cliff_bevel = t * taper;
				}

				float eff_t = t * taper;
				float sin_a = eff_t;
				float cos_a = sqrt(max(0.0, 1.0 - eff_t * eff_t));
				world_norm = normalize(vec3(dir.x * sin_a, cos_a, dir.y * sin_a));
				NORMAL = normalize((inverse(MODEL_MATRIX) * vec4(world_norm, 0.0)).xyz);
			}
		}
	}

	v_world = world_pos;
	v_world_normal = world_norm;
	v_tex_wpos = tex_wpos;
	v_cliff_bevel = cliff_bevel;
}

// Helper for Triplanar Cliff Rock (shared by Part 1 and Part 4 Waterfall sides)
void eval_cliff_rock(vec3 wpos3, vec3 wn, vec2 ground_uv, float local_h, out vec3 out_alb, out vec3 out_n, out float out_rough) {
	vec3 n = abs(wn);
	vec3 weights = pow(n, vec3(4.0));
	weights /= max(weights.x + weights.y + weights.z, 0.0001);

	vec2 uv_x = vec2(wpos3.z, -wpos3.y) * cliff_uv_scale;
	vec2 uv_z = vec2(wpos3.x, -wpos3.y) * cliff_uv_scale;
	vec2 uv_y = wpos3.xz * cliff_uv_scale;

	vec3 alb = texture(tex_rock_albedo, uv_x).rgb * weights.x
			 + texture(tex_rock_albedo, uv_y).rgb * weights.y
			 + texture(tex_rock_albedo, uv_z).rgb * weights.z;
	float strata = sin(wpos3.y * 9.0 + fbm2(wpos3.xz * 2.0) * 2.5) * 0.08;
	alb *= vec3(0.94 + strata, 0.92 + strata, 0.89 + strata);

	vec3 norm_x = texture(tex_rock_normal, uv_x).rgb * 2.0 - 1.0;
	vec3 norm_z = texture(tex_rock_normal, uv_z).rgb * 2.0 - 1.0;
	float sx = wn.x >= 0.0 ? 1.0 : -1.0;
	float sz = wn.z >= 0.0 ? 1.0 : -1.0;
	vec3 wn_x = vec3(norm_x.z * sx, -norm_x.y, norm_x.x * sx);
	vec3 wn_z = vec3(norm_z.x * sz, -norm_z.y, norm_z.z * sz);
	out_n = normalize(mix(wn, normalize(wn_x * weights.x + wn_z * weights.z + wn * weights.y), 0.65));

	float rough = texture(tex_rock_roughness, uv_x).r * weights.x
				+ texture(tex_rock_roughness, uv_z).r * weights.z
				+ 0.8 * weights.y;

	float moss = smoothstep(0.76, 0.98, local_h) * 0.55 + smoothstep(0.55, 0.88, wn.y) * 0.65;
	moss = clamp(moss, 0.0, 0.85);
	vec3 grass_c = texture(tex_grass, ground_uv).rgb * vec3(0.85, 0.96, 0.80);

	out_alb = mix(alb, grass_c, moss);
	out_rough = mix(clamp(rough, 0.45, 0.95), 0.88, moss);
}

void fragment() {
	vec2 wpos = v_world.xz;
	vec2 mat_wpos = v_tex_wpos;
	vec2 uv = mat_wpos * uv_scale;

	// Part 1: Triplanar Sculpted Cliff Rock
	if (v_part_id == 1) {
		vec3 rock_alb;
		vec3 rock_n;
		float rock_rough;
		eval_cliff_rock(v_world, v_world_normal, uv, v_mesh_uv.y, rock_alb, rock_n, rock_rough);
		ALBEDO = rock_alb;
		NORMAL = (VIEW_MATRIX * vec4(rock_n, 0.0)).xyz;
		ROUGHNESS = rock_rough;
		SPECULAR = 0.25;
		METALLIC = 0.0;
	}
	// Part 2: Carved Stone Masonry (Stone Stairs, Stone Bridge, Stone Walls & Curbs)
	else if (v_part_id == 2) {
		// Triplanar-style continuous masonry texture (no per-face UV stripes!)
		vec2 st_uv = (abs(v_world_normal.y) > 0.6)
			? v_world.xz * 0.34
			: vec2(v_world.x + v_world.z, -v_world.y) * 0.40;
		vec3 cob = texture(tex_cobble, st_uv).rgb;
		vec3 rk = texture(tex_rock_albedo, st_uv * 1.15).rgb;
		vec3 col = mix(cob, rk, 0.36) * vec3(0.95, 0.94, 0.91);
		// Subtle warm top-edge highlight + mossy weathering in low crevices
		float top_hl = smoothstep(0.65, 0.98, v_world_normal.y) * 0.08;
		float moss_n = smoothstep(0.62, 0.82, fbm2(v_world.xz * 1.8 + vec2(v_world.y * 2.0)));
		vec3 moss_c = texture(tex_grass, uv).rgb * vec3(0.72, 0.88, 0.62);
		col = mix(col * (1.0 + top_hl), moss_c, moss_n * 0.28);

		vec3 rn = texture(tex_rock_normal, st_uv * 1.2).rgb * 2.0 - 1.0;
		vec3 wn = normalize(v_world_normal + vec3(rn.x, 0.0, rn.y) * 0.16);
		ALBEDO = col;
		NORMAL = (VIEW_MATRIX * vec4(wn, 0.0)).xyz;
		ROUGHNESS = mix(0.62, 0.88, moss_n * 0.28);
		SPECULAR = 0.34;
		METALLIC = 0.0;
	}
	// Part 3: Weathered Timber (Wooden Bridge, Stairs, Dock, Fence)
	else if (v_part_id == 3) {
		float grain = fbm2(vec2(v_mesh_uv.x * 22.0 + v_world.x * 3.0, v_mesh_uv.y * 5.0 + v_world.z * 3.0));
		float plank_idx = floor((v_world.x + v_world.z) * 4.5);
		float plank_var = hash21(vec2(plank_idx, 3.7));
		vec3 wood_a = vec3(0.40, 0.25, 0.14);
		vec3 wood_b = vec3(0.56, 0.37, 0.21);
		vec3 wood = mix(wood_a, wood_b, grain * 0.65 + plank_var * 0.35);
		// Slight bevel darkening on vertical faces
		wood *= mix(0.86, 1.04, smoothstep(0.0, 0.9, abs(v_world_normal.y)));
		ALBEDO = wood;
		NORMAL = (VIEW_MATRIX * vec4(v_world_normal, 0.0)).xyz;
		ROUGHNESS = 0.70;
		SPECULAR = 0.24;
		METALLIC = 0.0;
	}
	// Part 4: Smoothly Blended Waterfall + Cliff Rock Face (zero hard quad seam!)
	else if (v_part_id == 4) {
		vec3 rock_alb;
		vec3 rock_n;
		float rock_rough;
		eval_cliff_rock(v_world, v_world_normal, uv, v_mesh_uv.y, rock_alb, rock_n, rock_rough);

		float t = TIME;
		float edge_wobble = (fbm2(vec2(v_mesh_uv.x * 6.0, v_mesh_uv.y * 4.0 + t * 0.6)) - 0.5) * 0.08;
		float dist_center = abs(v_mesh_uv.x - 0.5) + edge_wobble;
		float wf_mask = 1.0 - smoothstep(0.22, 0.34, dist_center);
		// Darken wet rock edges bordering the waterfall
		float wet_rock = (1.0 - smoothstep(0.28, 0.44, dist_center)) * (1.0 - wf_mask);
		rock_alb *= mix(1.0, 0.58, wet_rock);
		rock_rough = mix(rock_rough, 0.18, wet_rock);

		vec2 wf_uv1 = vec2(v_mesh_uv.x * 4.8, v_mesh_uv.y * 3.2 + t * 2.9);
		vec2 wf_uv2 = vec2(v_mesh_uv.x * 8.5 + 1.7, v_mesh_uv.y * 4.8 + t * 4.1);
		float f1 = fbm2(wf_uv1);
		float f2 = vnoise(wf_uv2);
		float streaks = smoothstep(0.36, 0.76, f1 * 0.65 + f2 * 0.35);
		float crest_splash = smoothstep(0.76, 1.0, v_mesh_uv.y) + (1.0 - smoothstep(0.0, 0.28, v_mesh_uv.y));
		float foam = clamp(streaks * 0.75 + crest_splash * 0.65, 0.0, 1.0);

		vec3 water_base = vec3(0.12, 0.56, 0.66);
		vec3 foam_col = vec3(0.94, 0.98, 1.0);
		vec3 wf_alb = mix(water_base, foam_col, foam);
		vec3 wf_n = normalize(v_world_normal + vec3((f1 - 0.5) * 0.35, 0.0, (f2 - 0.5) * 0.35));
		float wf_rough = mix(0.06, 0.28, foam);

		ALBEDO = mix(rock_alb, wf_alb, wf_mask);
		NORMAL = (VIEW_MATRIX * vec4(normalize(mix(rock_n, wf_n, wf_mask)), 0.0)).xyz;
		ROUGHNESS = mix(rock_rough, wf_rough, wf_mask);
		SPECULAR = mix(0.28, 0.92, wf_mask);
		METALLIC = 0.0;
	}
	// Part 5: 3D Water Lily Pads & Lotus Blossoms
	else if (v_part_id == 5) {
		float kind = v_mesh_uv.x;
		float rad = v_mesh_uv.y;
		vec3 col;
		float rough = 0.42;
		if (kind < 0.25) {
			// Lush green lily pad with subtle radial vein shading
			col = mix(vec3(0.16, 0.44, 0.17), vec3(0.26, 0.58, 0.22), smoothstep(0.0, 0.9, rad));
			rough = 0.36;
		} else if (kind < 0.75) {
			// Pink/white lotus petals
			col = mix(vec3(0.94, 0.56, 0.70), vec3(0.99, 0.91, 0.95), smoothstep(0.1, 0.95, rad));
			rough = 0.48;
		} else {
			// Golden lotus center
			col = vec3(0.98, 0.80, 0.18);
			rough = 0.52;
		}
		ALBEDO = col;
		NORMAL = (VIEW_MATRIX * vec4(v_world_normal, 0.0)).xyz;
		ROUGHNESS = rough;
		SPECULAR = 0.35;
		METALLIC = 0.0;
	}
	// Part 0 & 6: Ground Biomes, Water, Path Accents, Slopes, Half-Terraces & Cliff Tops
	else {
		vec2 p = (wpos - map_origin) / max(cell_size, 0.001);
		vec2 grid = p - vec2(0.5);
		vec2 c0 = floor(grid);
		vec2 f = fract(grid);
		float border_noise = (vnoise(mat_wpos * 2.4) - 0.5) * 0.08;
		float w = clamp(blend_width, 0.02, 0.48);
		vec2 b = smoothstep(vec2(0.5 - w), vec2(0.5 + w), clamp(f + border_noise, vec2(0.0), vec2(1.0)));

		ivec2 self_c = v_self_cell;
		ivec4 self = fetch_cell(self_c);

		// Detect editor hover preview (empty cell, different tile ID, OR different preview rotation!)
		bool is_bridge_water = (v_part_id == 6) || ((v_mesh_id == ID_SHALLOW_WATER) && (self.x == ID_WOOD_BRIDGE || self.x == ID_STONE_BRIDGE || self.x == ID_WOOD_DOCK));
		bool is_preview = !is_bridge_water && (self.x == 255 || self.x != v_mesh_id || self.z != v_inst_rot);
		int self_y = (self.x != 255) ? self.y : int(round(v_world.y / max(elevation_step, 0.001)));
		bool self_is_water = is_bridge_water || (v_mesh_id >= ID_SHALLOW_WATER && v_mesh_id <= ID_LILY_POND);

		SurfSample t_self;
		if (is_preview) {
			t_self = cell_sample(self_c, self_y, v_mesh_id, 0, uv, v_mesh_uv, mat_wpos, v_world_normal);
		} else {
			vec2 local_self = clamp(p - vec2(self_c), vec2(0.0), vec2(1.0));
			int sample_id = is_bridge_water ? ID_SHALLOW_WATER : self.x;
			t_self = cell_sample(self_c, self.y, sample_id, self.z, uv, local_self, mat_wpos, v_world_normal);
		}

		ivec2 i00 = ivec2(c0);
		ivec2 i10 = i00 + ivec2(1, 0);
		ivec2 i01 = i00 + ivec2(0, 1);
		ivec2 i11 = i00 + ivec2(1, 1);

		ivec4 c00 = fetch_cell(i00);
		ivec4 c10 = fetch_cell(i10);
		ivec4 c01 = fetch_cell(i01);
		ivec4 c11 = fetch_cell(i11);

		SurfSample t00 = t_self;
		SurfSample t10 = t_self;
		SurfSample t01 = t_self;
		SurfSample t11 = t_self;

		if (!is_preview) {
			bool w00 = (c00.x >= ID_SHALLOW_WATER && c00.x <= ID_LILY_POND) || (c00.x >= ID_WOOD_BRIDGE && c00.x <= ID_WOOD_DOCK);
			bool w10 = (c10.x >= ID_SHALLOW_WATER && c10.x <= ID_LILY_POND) || (c10.x >= ID_WOOD_BRIDGE && c10.x <= ID_WOOD_DOCK);
			bool w01 = (c01.x >= ID_SHALLOW_WATER && c01.x <= ID_LILY_POND) || (c01.x >= ID_WOOD_BRIDGE && c01.x <= ID_WOOD_DOCK);
			bool w11 = (c11.x >= ID_SHALLOW_WATER && c11.x <= ID_LILY_POND) || (c11.x >= ID_WOOD_BRIDGE && c11.x <= ID_WOOD_DOCK);

			// Do not smear flat animated water/foam up onto dry-land shoreline bevels!
			if (c00.x != 255 && (self_is_water || !w00) && (c00.y == self.y || abs(v_world.y - float(c00.y) * elevation_step) < 0.35)) {
				t00 = cell_sample(i00, c00.y, c00.x, c00.z, uv, clamp(p - vec2(i00), vec2(0.0), vec2(1.0)), mat_wpos, v_world_normal);
			}
			if (c10.x != 255 && (self_is_water || !w10) && (c10.y == self.y || abs(v_world.y - float(c10.y) * elevation_step) < 0.35)) {
				t10 = cell_sample(i10, c10.y, c10.x, c10.z, uv, clamp(p - vec2(i10), vec2(0.0), vec2(1.0)), mat_wpos, v_world_normal);
			}
			if (c01.x != 255 && (self_is_water || !w01) && (c01.y == self.y || abs(v_world.y - float(c01.y) * elevation_step) < 0.35)) {
				t01 = cell_sample(i01, c01.y, c01.x, c01.z, uv, clamp(p - vec2(i01), vec2(0.0), vec2(1.0)), mat_wpos, v_world_normal);
			}
			if (c11.x != 255 && (self_is_water || !w11) && (c11.y == self.y || abs(v_world.y - float(c11.y) * elevation_step) < 0.35)) {
				t11 = cell_sample(i11, c11.y, c11.x, c11.z, uv, clamp(p - vec2(i11), vec2(0.0), vec2(1.0)), mat_wpos, v_world_normal);
			}
		}

		SurfSample s0 = mix_surf(t00, t10, b.x);
		SurfSample s1 = mix_surf(t01, t11, b.x);
		SurfSample s = mix_surf(s0, s1, b.y);

		// Subtle damp shoreline darkening right where a dry-land bank dips down to meet water (-0.18m)
		if (!self_is_water) {
			float top_h = float(self_y) * elevation_step;
			float bank_submerge = smoothstep(top_h - 0.11, top_h - 0.20, v_world.y) * (1.0 - step(0.05, v_cliff_bevel));
			if (bank_submerge > 0.001) {
				s.albedo *= mix(1.0, 0.74, bank_submerge);
				s.roughness = mix(s.roughness, 0.28, bank_submerge * 0.65);
			}
		}

		// Smoothly transition steep cliff-wall bevel lips into triplanar cliff rock so plateau
		// bevels flow seamlessly into _Cliffs (cliff_rock.gdshader) with zero hard material line!
		if (v_cliff_bevel > 0.35) {
			float rock_blend = smoothstep(0.38, 1.0, v_cliff_bevel) * 0.66;
			vec3 rock_alb;
			vec3 rock_n;
			float rock_rough;
			eval_cliff_rock(v_world, v_world_normal, uv, 1.0 - v_cliff_bevel * 0.28, rock_alb, rock_n, rock_rough);
			s.albedo = mix(s.albedo, rock_alb, rock_blend);
			s.world_norm = normalize(mix(s.world_norm, rock_n, rock_blend));
			s.roughness = mix(s.roughness, rock_rough, rock_blend);
		}

		// Automatic wet shore band + lapping surf foam on water surfaces meeting dry land
		if (s.water > 0.08 && s.water < 0.78) {
			float wet = smoothstep(0.05, 0.32, s.water) * (1.0 - smoothstep(0.32, 0.65, s.water));
			s.albedo *= mix(1.0, 0.80, wet);
			float wave_p = sin(wpos.x * 2.5 + wpos.y * 2.5 + TIME * 2.6) * 0.04;
			float band = 1.0 - abs(s.water - (0.45 + wave_p)) / 0.22;
			float f_noise = fbm2(wpos * 3.5 + vec2(TIME * 0.25, -TIME * 0.2));
			float foam = clamp(band, 0.0, 1.0) * smoothstep(0.32, 0.68, f_noise);
			s.albedo = mix(s.albedo, vec3(0.92, 0.96, 0.98), foam * 0.75);
		}

		ALBEDO = s.albedo;
		NORMAL = (VIEW_MATRIX * vec4(s.world_norm, 0.0)).xyz;
		ROUGHNESS = s.roughness;
		SPECULAR = s.specular;
		METALLIC = 0.0;
	}
}
