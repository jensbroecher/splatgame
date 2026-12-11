@tool
class_name AnimeMeshBuilder
extends RefCounted

## Procedural rig & modular skinned ArrayMesh builder for semi-chibi / diorama anime characters.
## All geometry is authored in skeleton rest space (~1.52m tall, feet at y = 0, facing +Z)
## and bound via Skeleton3D.create_skin_from_rest_transforms() with 100% opaque materials.

enum BodyType {
	MASCULINE = 0,
	FEMININE = 1,
}

enum HairStyle {
	SPIKY_LAYERED = 0,
	BOB_CUT = 1,
	LONG_PONYTAIL = 2,
	TWIN_TAILS = 3,
	LONG_FLOWING = 4,
	TWIN_BUNS = 5,
	NONE = 6,
	ROYAL_BEARD = 7,
}

enum TopStyle {
	TUNIC_BELTED = 0,
	HOODIE_JACKET = 1,
	SAILOR_BLOUSE = 2,
	TSHIRT_CASUAL = 3,
	PUFF_BLOUSE = 4,
	VEST_SHIRT = 5,
	ROYAL_ROBE = 6,
}

enum BottomStyle {
	PLEATED_SKIRT = 0,
	ADVENTURER_SHORTS = 1,
	TAPERED_PANTS = 2,
	LONG_SKIRT = 3,
}

enum ShoeStyle {
	ADVENTURER_BOOTS = 0,
	SNEAKERS = 1,
	LOAFERS_SOCKS = 2,
}

enum AccessoryStyle {
	NONE = 0,
	ADVENTURER_BACKPACK = 1,
	TRAVELER_CAPE = 2,
	BERET_HAT = 3,
	WITCH_HAT = 4,
	COZY_SCARF = 5,
	ROYAL_CROWN_CAPE = 6,
}

# Bone indices (guaranteed parent-before-child ordering)
const B_ROOT := 0
const B_HIPS := 1
const B_SPINE := 2
const B_CHEST := 3
const B_NECK := 4
const B_HEAD := 5
const B_HAIR_BACK := 6
const B_L_SHOULDER := 7
const B_L_UPPER_ARM := 8
const B_L_LOWER_ARM := 9
const B_L_HAND := 10
const B_R_SHOULDER := 11
const B_R_UPPER_ARM := 12
const B_R_LOWER_ARM := 13
const B_R_HAND := 14
const B_L_UPPER_LEG := 15
const B_L_LOWER_LEG := 16
const B_L_FOOT := 17
const B_R_UPPER_LEG := 18
const B_R_LOWER_LEG := 19
const B_R_FOOT := 20

const BONE_DEFS: Array[Dictionary] = [
	{"name": "Root", "parent": -1, "pos": Vector3(0.0, 0.0, 0.0)},
	{"name": "Hips", "parent": B_ROOT, "pos": Vector3(0.0, 0.63, 0.0)},
	{"name": "Spine", "parent": B_HIPS, "pos": Vector3(0.0, 0.11, 0.0)},
	{"name": "Chest", "parent": B_SPINE, "pos": Vector3(0.0, 0.14, 0.0)},
	{"name": "Neck", "parent": B_CHEST, "pos": Vector3(0.0, 0.17, 0.0)},
	{"name": "Head", "parent": B_NECK, "pos": Vector3(0.0, 0.08, 0.0)},
	{"name": "HairBack", "parent": B_HEAD, "pos": Vector3(0.0, 0.22, -0.10)},
	{"name": "LeftShoulder", "parent": B_CHEST, "pos": Vector3(0.068, 0.135, 0.0)},
	{"name": "LeftUpperArm", "parent": B_L_SHOULDER, "pos": Vector3(0.072, -0.01, 0.0)},
	{"name": "LeftLowerArm", "parent": B_L_UPPER_ARM, "pos": Vector3(0.115, -0.145, 0.008)},
	{"name": "LeftHand", "parent": B_L_LOWER_ARM, "pos": Vector3(0.095, -0.125, 0.018)},
	{"name": "RightShoulder", "parent": B_CHEST, "pos": Vector3(-0.068, 0.135, 0.0)},
	{"name": "RightUpperArm", "parent": B_R_SHOULDER, "pos": Vector3(-0.072, -0.01, 0.0)},
	{"name": "RightLowerArm", "parent": B_R_UPPER_ARM, "pos": Vector3(-0.115, -0.145, 0.008)},
	{"name": "RightHand", "parent": B_R_LOWER_ARM, "pos": Vector3(-0.095, -0.125, 0.018)},
	{"name": "LeftUpperLeg", "parent": B_HIPS, "pos": Vector3(0.088, -0.02, 0.0)},
	{"name": "LeftLowerLeg", "parent": B_L_UPPER_LEG, "pos": Vector3(0.0, -0.26, 0.01)},
	{"name": "LeftFoot", "parent": B_L_LOWER_LEG, "pos": Vector3(0.0, -0.26, -0.01)},
	{"name": "RightUpperLeg", "parent": B_HIPS, "pos": Vector3(-0.088, -0.02, 0.0)},
	{"name": "RightLowerLeg", "parent": B_R_UPPER_LEG, "pos": Vector3(0.0, -0.26, 0.01)},
	{"name": "RightFoot", "parent": B_R_LOWER_LEG, "pos": Vector3(0.0, -0.26, -0.01)},
]


static func populate_skeleton(skel: Skeleton3D) -> void:
	skel.clear_bones()
	for i in range(BONE_DEFS.size()):
		var def: Dictionary = BONE_DEFS[i]
		skel.add_bone(def["name"])
		if def["parent"] >= 0:
			skel.set_bone_parent(i, def["parent"])
		skel.set_bone_rest(i, Transform3D(Basis.IDENTITY, def["pos"]))
	skel.reset_bone_poses()


static func get_bone_global_rest_pos(bone_idx: int) -> Vector3:
	var p := Vector3.ZERO
	var cur := bone_idx
	while cur >= 0:
		p += BONE_DEFS[cur]["pos"]
		cur = BONE_DEFS[cur]["parent"]
	return p


# ─── Sculpted Head Mesh (uses anime_face.gdshader) ───────────────────────────

static func build_head_mesh() -> ArrayMesh:
	var st := _new_st()
	var head_piv := get_bone_global_rest_pos(B_HEAD) # (0, 1.13, 0)
	var center := head_piv + Vector3(0.0, 0.17, 0.005) # (0, 1.30, 0.005)
	var segs := 32
	var stacks := 22

	var grid_pos: Array = []
	var grid_uv: Array = []
	var grid_col: Array = []
	var grid_w: Array = []

	for iy in range(stacks + 1):
		var v_frac := float(iy) / float(stacks) # 0 = chin/bottom, 1 = crown/top
		var phi := (v_frac - 0.5) * PI # -PI/2 .. +PI/2
		var cos_p := cos(phi)
		var sin_p := sin(phi)

		var row_pos: Array[Vector3] = []
		var row_uv: Array[Vector2] = []
		var row_col: Array[Color] = []
		var row_w: Array[Dictionary] = []

		for ix in range(segs + 1):
			var u_frac := float(ix) / float(segs)
			# theta = 0 at -Z (back), PI at +Z (front) -> seamless seam on back of head!
			var theta := (u_frac * TAU) - PI # -PI .. +PI, 0 = +Z front!
			var sin_t := sin(theta)
			var cos_t := cos(theta) # +1 at front (+Z), -1 at back (-Z)

			var rx := 0.142
			var ry := 0.172
			var rz := 0.136

			var px := rx * cos_p * sin_t
			var py := ry * sin_p
			var pz := rz * cos_p * cos_t

			# Anime facial silhouette sculpting on the front half
			var frontness := clampf(cos_t, 0.0, 1.0)
			var lower := clampf(1.0 - v_frac * 1.85, 0.0, 1.0)

			# Taper jaw & cheeks cleanly toward a delicate anime chin
			var jaw_narrow := 1.0 - 0.30 * lower * lower * (0.45 + 0.55 * frontness)
			px *= jaw_narrow

			# Gentle anime cheek fullness around v = 0.28..0.42
			var cheek_band := exp(-pow((v_frac - 0.33) / 0.13, 2.0))
			px *= 1.0 + 0.055 * cheek_band * frontness
			pz += 0.008 * cheek_band * frontness

			# Chin forward point at bottom-front
			var chin_push := exp(-pow((v_frac - 0.09) / 0.10, 2.0)) * pow(frontness, 3.0)
			pz += 0.012 * chin_push
			py -= 0.008 * chin_push

			# Subtle Flatten face plane slightly so eyes sit cleanly for diorama camera
			var eye_plane := exp(-pow((v_frac - 0.44) / 0.18, 2.0)) * pow(frontness, 2.0)
			pz = lerpf(pz, rz * 0.94, 0.24 * eye_plane)

			# Cute 3D anime nose tip at center front
			var nose_u := exp(-pow(sin_t / 0.11, 2.0))
			var nose_v := exp(-pow((v_frac - 0.29) / 0.065, 2.0))
			if cos_t > 0.5:
				pz += 0.017 * nose_u * nose_v

			var world_p := center + Vector3(px, py, pz)

			# Planar front-projection UVs for crisp undistorted SDF eyes/mouth
			var face_u := clampf(world_p.x / 0.138 * 0.5 + 0.5, 0.0, 1.0)
			var face_v := clampf((world_p.y - 1.135) / 0.335, 0.0, 1.0)
			var front_alpha := smoothstep(0.22, 0.52, cos_t)
			var ao := lerpf(0.84, 1.0, smoothstep(0.0, 0.25, v_frac))

			var neck_blend := clampf((0.08 - v_frac) / 0.08, 0.0, 0.35)
			var w := {B_HEAD: 1.0 - neck_blend, B_NECK: neck_blend}

			row_pos.append(world_p)
			row_uv.append(Vector2(face_u, face_v))
			row_col.append(Color(ao, 0.0, 0.0, front_alpha))
			row_w.append(w)

		grid_pos.append(row_pos)
		grid_uv.append(row_uv)
		grid_col.append(row_col)
		grid_w.append(row_w)

	_emit_grid(st, grid_pos, grid_uv, grid_col, grid_w, false)

	# Cute sculpted anime ears on +X and -X (COLOR.a = 0 so face shader renders pure skin)
	for side_sign: float in [-1.0, 1.0]:
		_add_ear(st, Vector3(side_sign * 0.136, 1.265, -0.005), side_sign)

	return _finish_st(st)


static func _add_ear(st: SurfaceTool, base_pos: Vector3, side_sign: float) -> void:
	var rings: Array[Dictionary] = []
	var steps := 5
	for i in range(steps):
		var t := float(i) / float(steps - 1)
		var profile := sin(t * PI)
		var r_y := 0.028 * profile + 0.004
		var r_z := 0.015 * profile + 0.003
		var c := base_pos + Vector3(side_sign * (0.024 * sin(t * PI * 0.85)), (t - 0.45) * 0.022, -0.008 * t)
		rings.append({
			"center": c,
			"right": Vector3(0.0, 1.0, 0.0),
			"forward": Vector3(0.0, 0.0, 1.0),
			"rx": r_y,
			"rz": r_z,
			"color": Color(0.92, 0.0, 0.0, 0.0),
			"weights": {B_HEAD: 1.0},
		})
	_add_loft(st, rings, 10, true, true)


# ─── Base Body Mesh (Neck, Torso, Arms, Hands, Legs, Feet) ───────────────────

static func build_body_mesh() -> ArrayMesh:
	return build_body_mesh_filtered(TopStyle.TUNIC_BELTED, BottomStyle.ADVENTURER_SHORTS, ShoeStyle.ADVENTURER_BOOTS, BodyType.MASCULINE)


static func build_body_mesh_filtered(
	top: TopStyle,
	bottom: BottomStyle,
	shoe: ShoeStyle,
	body_type: BodyType = BodyType.MASCULINE
) -> ArrayMesh:
	var st := _new_st()
	var fem := (body_type == BodyType.FEMININE)
	var neck_s := 0.90 if fem else 1.0

	# 1. Slender anime neck (shaded slightly darker at top for chin AO)
	var neck_rings: Array[Dictionary] = [
		_y_ring(Vector3(0, 1.00, 0.0), 0.056 * neck_s, 0.050 * neck_s, Color(0.96, 0, 0, 1), {B_CHEST: 0.7, B_NECK: 0.3}),
		_y_ring(Vector3(0, 1.06, 0.0), 0.046 * neck_s, 0.044 * neck_s, Color(0.92, 0, 0, 1), {B_NECK: 0.85, B_CHEST: 0.15}),
		_y_ring(Vector3(0, 1.11, 0.002), 0.045 * neck_s, 0.043 * neck_s, Color(0.76, 0, 0, 1), {B_NECK: 0.55, B_HEAD: 0.45}),
		_y_ring(Vector3(0, 1.16, 0.004), 0.048 * neck_s, 0.046 * neck_s, Color(0.72, 0, 0, 1), {B_HEAD: 0.9, B_NECK: 0.1}),
	]
	_add_loft(st, neck_rings, 16, true, true)

	# 2. Left & Right Arms + Stylized Anime Hands (trimmed inside sleeve cuffs so elbows never poke)
	var long_sleeves := (top == TopStyle.HOODIE_JACKET or top == TopStyle.VEST_SHIRT or top == TopStyle.ROYAL_ROBE)
	var arm_scale := 0.91 if fem else 1.0
	_add_arm(st, 1.0, B_L_SHOULDER, B_L_UPPER_ARM, B_L_LOWER_ARM, B_L_HAND, long_sleeves, arm_scale)
	_add_arm(st, -1.0, B_R_SHOULDER, B_R_UPPER_ARM, B_R_LOWER_ARM, B_R_HAND, long_sleeves, arm_scale)

	# 3. Left & Right Exposed Legs (trimmed inside pants/skirt/shoe cuffs so knees & feet never poke)
	var full_pants := (bottom == BottomStyle.TAPERED_PANTS)
	var long_skirt := (bottom == BottomStyle.LONG_SKIRT)
	var tall_footwear := (shoe == ShoeStyle.ADVENTURER_BOOTS or shoe == ShoeStyle.LOAFERS_SOCKS)
	if not (full_pants and tall_footwear):
		_add_leg(st, 1.0, B_L_UPPER_LEG, B_L_LOWER_LEG, B_L_FOOT, full_pants, long_skirt, tall_footwear)
		_add_leg(st, -1.0, B_R_UPPER_LEG, B_R_LOWER_LEG, B_R_FOOT, full_pants, long_skirt, tall_footwear)

	return _finish_st(st)


static func _add_arm(st: SurfaceTool, side: float, _b_sh: int, b_ua: int, b_la: int, b_ha: int, long_sleeves: bool, arm_s: float = 1.0) -> void:
	var p_ua := get_bone_global_rest_pos(b_ua)
	var p_la := get_bone_global_rest_pos(b_la)
	var p_ha := get_bone_global_rest_pos(b_ha)
	var dir_lower := (p_ha - p_la).normalized()
	var p_tip := p_ha + dir_lower * 0.085

	var pts: Array[Vector3]
	var radii_x: Array[float]
	var radii_z: Array[float]
	var weights_list: Array[Dictionary]

	if long_sleeves:
		pts = [
			p_la.lerp(p_ha, 0.76),
			p_ha,
			p_ha + dir_lower * 0.042,
			p_tip,
		]
		radii_x = [0.027 * arm_s, 0.027 * arm_s, 0.033 * arm_s, 0.016 * arm_s]
		radii_z = [0.025 * arm_s, 0.025 * arm_s, 0.023 * arm_s, 0.013 * arm_s]
		weights_list = [
			{b_la: 0.70, b_ha: 0.30},
			{b_la: 0.35, b_ha: 0.65},
			{b_ha: 1.0},
			{b_ha: 1.0},
		]
	else:
		pts = [
			p_ua.lerp(p_la, 0.36),
			p_la,
			p_la.lerp(p_ha, 0.55),
			p_ha,
			p_ha + dir_lower * 0.042,
			p_tip,
		]
		radii_x = [0.037 * arm_s, 0.034 * arm_s, 0.032 * arm_s, 0.027 * arm_s, 0.033 * arm_s, 0.016 * arm_s]
		radii_z = [0.037 * arm_s, 0.034 * arm_s, 0.032 * arm_s, 0.025 * arm_s, 0.023 * arm_s, 0.013 * arm_s]
		weights_list = [
			{b_ua: 0.90, b_la: 0.10},
			{b_ua: 0.45, b_la: 0.55},
			{b_la: 0.90, b_ha: 0.10},
			{b_la: 0.35, b_ha: 0.65},
			{b_ha: 1.0},
			{b_ha: 1.0},
		]
	_add_swept_chain(st, pts, radii_x, radii_z, Color(1, 0, 0, 1), weights_list, 14, true, true)

	# Cute anime thumb nub on inner-front side of hand
	var thumb_base := p_ha + dir_lower * 0.022 + Vector3(-side * 0.014, 0.004, 0.018)
	var thumb_tip := thumb_base + (dir_lower * 0.6 + Vector3(-side * 0.35, 0.0, 0.65)).normalized() * 0.032
	_add_swept_chain(
		st,
		[thumb_base, thumb_base.lerp(thumb_tip, 0.5), thumb_tip],
		[0.012, 0.010, 0.006],
		[0.012, 0.010, 0.006],
		Color(0.98, 0, 0, 1),
		[{b_ha: 1.0}, {b_ha: 1.0}, {b_ha: 1.0}],
		8,
		true,
		true
	)


static func _add_leg(st: SurfaceTool, _side: float, b_ul: int, b_ll: int, b_ft: int, full_pants: bool, long_skirt: bool, tall_footwear: bool) -> void:
	var p_ul := get_bone_global_rest_pos(b_ul) # (x, 0.61, 0)
	var p_ll := get_bone_global_rest_pos(b_ll) # (x, 0.35, 0.01)
	var p_ft := get_bone_global_rest_pos(b_ft) # (x, 0.09, 0.0)

	var leg_rings: Array[Dictionary] = []
	if full_pants:
		leg_rings = [
			_y_ring(Vector3(p_ft.x, 0.17, 0.004), 0.036, 0.038, Color(0.96, 0, 0, 1), {b_ll: 0.85, b_ft: 0.15}),
			_y_ring(Vector3(p_ft.x, 0.10, 0.002), 0.034, 0.036, Color(0.96, 0, 0, 1), {b_ll: 0.45, b_ft: 0.55}),
		]
	elif long_skirt:
		var low_y := 0.20 if tall_footwear else 0.09
		leg_rings = [
			_y_ring(Vector3(p_ft.x, 0.30, 0.006), 0.044, 0.045, Color(0.94, 0, 0, 1), {b_ll: 0.95, b_ul: 0.05}),
			_y_ring(Vector3(p_ft.x, (0.30 + low_y) * 0.5, 0.003), 0.040, 0.042, Color(0.98, 0, 0, 1), {b_ll: 0.85, b_ft: 0.15}),
			_y_ring(Vector3(p_ft.x, low_y, 0.001), 0.035, 0.037, Color(0.96, 0, 0, 1), {b_ll: 0.55, b_ft: 0.45}),
		]
	elif tall_footwear:
		leg_rings = [
			_y_ring(p_ul.lerp(p_ll, 0.22), 0.059, 0.059, Color(0.96, 0, 0, 1), {b_ul: 0.95, B_HIPS: 0.05}),
			_y_ring(p_ul.lerp(p_ll, 0.72), 0.050, 0.050, Color(1.0, 0, 0, 1), {b_ul: 0.75, b_ll: 0.25}),
			_y_ring(p_ll, 0.045, 0.046, Color(0.98, 0, 0, 1), {b_ul: 0.45, b_ll: 0.55}),
			_y_ring(p_ll.lerp(p_ft, 0.35) + Vector3(0, 0, -0.006), 0.047, 0.049, Color(1.0, 0, 0, 1), {b_ll: 0.95, b_ul: 0.05}),
			_y_ring(p_ll.lerp(p_ft, 0.58), 0.041, 0.042, Color(0.96, 0, 0, 1), {b_ll: 0.92, b_ft: 0.08}),
		]
	else:
		leg_rings = [
			_y_ring(p_ul.lerp(p_ll, 0.22), 0.059, 0.059, Color(0.96, 0, 0, 1), {b_ul: 0.95, B_HIPS: 0.05}),
			_y_ring(p_ul.lerp(p_ll, 0.72), 0.050, 0.050, Color(1.0, 0, 0, 1), {b_ul: 0.75, b_ll: 0.25}),
			_y_ring(p_ll, 0.045, 0.046, Color(0.98, 0, 0, 1), {b_ul: 0.45, b_ll: 0.55}),
			_y_ring(p_ll.lerp(p_ft, 0.35) + Vector3(0, 0, -0.006), 0.048, 0.050, Color(1.0, 0, 0, 1), {b_ll: 0.95, b_ul: 0.05}),
			_y_ring(p_ll.lerp(p_ft, 0.80), 0.036, 0.038, Color(1.0, 0, 0, 1), {b_ll: 0.80, b_ft: 0.20}),
			_y_ring(p_ft, 0.034, 0.036, Color(0.96, 0, 0, 1), {b_ll: 0.30, b_ft: 0.70}),
		]
	_add_loft(st, leg_rings, 14, true, true)


# ─── Modular Hairstyles ──────────────────────────────────────────────────────

static func build_hair_mesh(style: HairStyle) -> ArrayMesh:
	var st := _new_st()
	if style == HairStyle.NONE:
		return ArrayMesh.new()

	# Base hair volume cap snugly wrapping top & back of cranium
	_add_hair_cap(st, style == HairStyle.BOB_CUT)

	match style:
		HairStyle.SPIKY_LAYERED:
			_build_hair_spiky(st)
		HairStyle.BOB_CUT:
			_build_hair_bob(st)
		HairStyle.LONG_PONYTAIL:
			_build_hair_ponytail(st)
		HairStyle.TWIN_TAILS:
			_build_hair_twintails(st)
		HairStyle.LONG_FLOWING:
			_build_hair_long_flowing(st)
		HairStyle.TWIN_BUNS:
			_build_hair_twin_buns(st)
		HairStyle.ROYAL_BEARD:
			_build_hair_royal_beard(st)

	return _finish_st(st)


static func _add_hair_cap(st: SurfaceTool, lower_nape: bool) -> void:
	var center := Vector3(0.0, 1.305, 0.002)
	var segs := 28
	var stacks := 16
	var grid_pos: Array = []
	var grid_uv: Array = []
	var grid_col: Array = []
	var grid_w: Array = []

	for iy in range(stacks + 1):
		var v := float(iy) / float(stacks) # 0 = lower nape/hairline, 1 = crown
		var row_pos: Array[Vector3] = []
		var row_uv: Array[Vector2] = []
		var row_col: Array[Color] = []
		var row_w: Array[Dictionary] = []

		for ix in range(segs + 1):
			var u := float(ix) / float(segs)
			var theta := u * TAU - PI # 0 = +Z front, +-PI = -Z back
			var sin_t := sin(theta)
			var cos_t := cos(theta)

			# Hairline sits higher on the front (+Z) so the face & eyes stay completely open!
			var front_lift := smoothstep(-0.10, 0.72, cos_t)
			var min_phi := lerpf(-0.34 * PI if lower_nape else -0.26 * PI, 0.18 * PI, front_lift)
			var phi := lerpf(min_phi, 0.5 * PI, v)

			var rx := 0.153
			var ry := 0.184
			var rz := 0.148

			# Slight extra anime crown puff
			var puff := sin(v * PI) * 0.010
			var p := center + Vector3(
				(rx + puff) * cos(phi) * sin_t,
				(ry + puff) * sin(phi),
				(rz + puff) * cos(phi) * cos_t
			)
			var shade := lerpf(0.84, 1.0, v)
			row_pos.append(p)
			row_uv.append(Vector2(u, v))
			row_col.append(Color(shade, 0.0, 0.0, 1.0))
			row_w.append({B_HEAD: 1.0})

		grid_pos.append(row_pos)
		grid_uv.append(row_uv)
		grid_col.append(row_col)
		grid_w.append(row_w)

	_emit_grid(st, grid_pos, grid_uv, grid_col, grid_w, false)


static func _add_front_bangs(st: SurfaceTool, blunt: bool) -> void:
	if blunt:
		# Neat flat anime fringe ribbons ending cleanly above the eyes + cheek-framing hime sidelocks!
		var specs := [
			{"a": -0.66, "y_end": 1.175, "w": 0.032, "dx": -0.004, "tip": 0.22},
			{"a": -0.35, "y_end": 1.335, "w": 0.036, "dx": -0.006, "tip": 0.08},
			{"a": -0.12, "y_end": 1.344, "w": 0.036, "dx": -0.004, "tip": 0.08},
			{"a": 0.12, "y_end": 1.344, "w": 0.036, "dx": 0.004, "tip": 0.08},
			{"a": 0.35, "y_end": 1.335, "w": 0.036, "dx": 0.006, "tip": 0.08},
			{"a": 0.66, "y_end": 1.175, "w": 0.032, "dx": 0.004, "tip": 0.22},
		]
		for s in specs:
			var a: float = s["a"]
			var y_end: float = s["y_end"]
			var is_side := absf(a) > 0.50
			var root := Vector3(sin(a) * 0.115, 1.445, cos(a) * 0.112)
			var mid := Vector3(sin(a) * (0.152 if is_side else 0.143), lerpf(1.42, y_end, 0.45), cos(a) * 0.144)
			var tip := Vector3(sin(a) * (0.146 if is_side else 0.135) + float(s["dx"]), y_end, cos(a) * (0.134 if is_side else 0.140))
			_add_hair_lock(st, [root, mid, tip], s["w"], 0.008 if not is_side else 0.013, {B_HEAD: 1.0}, s["tip"])
	else:
		# Parted flat swept anime bangs above the brow + long cheek-framing temple locks!
		var specs := [
			{"a": -0.68, "y_end": 1.170, "w": 0.032, "curve": -0.010, "tip": 0.25},
			{"a": -0.38, "y_end": 1.328, "w": 0.035, "curve": -0.016, "tip": 0.12},
			{"a": -0.14, "y_end": 1.340, "w": 0.035, "curve": -0.016, "tip": 0.12},
			{"a": 0.16, "y_end": 1.344, "w": 0.035, "curve": 0.016, "tip": 0.12},
			{"a": 0.38, "y_end": 1.330, "w": 0.035, "curve": 0.014, "tip": 0.12},
			{"a": 0.68, "y_end": 1.170, "w": 0.032, "curve": 0.010, "tip": 0.25},
		]
		for s in specs:
			var a: float = s["a"]
			var y_end: float = s["y_end"]
			var is_side := absf(a) > 0.50
			var root := Vector3(sin(a) * 0.112, 1.450, cos(a) * 0.108)
			var mid := Vector3(sin(a) * (0.152 if is_side else 0.143) + float(s["curve"]) * 0.4, lerpf(1.425, y_end, 0.45), cos(a) * 0.145)
			var tip := Vector3(sin(a) * (0.146 if is_side else 0.135) + float(s["curve"]), y_end, cos(a) * (0.134 if is_side else 0.139))
			_add_hair_lock(st, [root, mid, tip], s["w"], 0.008 if not is_side else 0.013, {B_HEAD: 1.0}, s["tip"])


static func _build_hair_spiky(st: SurfaceTool) -> void:
	_add_front_bangs(st, false)
	# Feathered spiky anime tufts fanning around back & sides
	var count := 11
	for i in range(count):
		var frac := float(i) / float(count - 1)
		var theta := lerpf(-PI * 1.25, -PI * 0.75 + PI * 1.5, frac) # around sides & back
		if cos(theta) > 0.45:
			continue
		var lift := 0.035 if (i % 2 == 0) else 0.010
		var root := Vector3(sin(theta) * 0.11, 1.39, cos(theta) * 0.11)
		var mid := Vector3(sin(theta) * 0.175, 1.31 + lift, cos(theta) * 0.175)
		var tip := Vector3(sin(theta) * 0.205, 1.20 + lift * 1.2, cos(theta) * 0.205)
		_add_hair_lock(st, [root, mid, tip], 0.042, 0.022, {B_HEAD: 1.0}, 0.25)

	# Upper crown spikes + energetic ahoge
	for s in [
		[Vector3(0.0, 1.46, -0.02), Vector3(0.03, 1.53, -0.08), Vector3(0.05, 1.56, -0.15)],
		[Vector3(-0.04, 1.45, -0.03), Vector3(-0.09, 1.50, -0.10), Vector3(-0.13, 1.49, -0.17)],
		[Vector3(0.02, 1.47, 0.02), Vector3(0.05, 1.55, 0.04), Vector3(0.02, 1.59, 0.01)],
	]:
		_add_hair_lock(st, [s[0], s[1], s[2]], 0.028, 0.016, {B_HEAD: 1.0}, 0.35)


static func _build_hair_bob(st: SurfaceTool) -> void:
	_add_front_bangs(st, true)
	# Sleek curved bob locks wrapping sides & back down to jawline
	var count := 14
	for i in range(count):
		var frac := float(i) / float(count - 1)
		var theta := lerpf(0.62, TAU - 0.62, frac)
		var root := Vector3(sin(theta) * 0.125, 1.40, cos(theta) * 0.120)
		var mid := Vector3(sin(theta) * 0.168, 1.26, cos(theta) * 0.162)
		var tip := Vector3(sin(theta) * 0.142, 1.12, cos(theta) * 0.138)
		_add_hair_lock(st, [root, mid, tip], 0.044, 0.022, {B_HEAD: 1.0}, 0.12)

	# Cute anime hair clip on left temple (uses detail_color via COLOR.b = 1.0!)
	var clip_rings: Array[Dictionary] = [
		{
			"center": Vector3(0.132, 1.335, 0.088),
			"right": Vector3(0, 1, 0),
			"forward": Vector3(0.8, 0, 0.6).normalized(),
			"rx": 0.008, "rz": 0.006,
			"color": Color(1.0, 0.0, 1.0, 1.0),
			"weights": {B_HEAD: 1.0},
		},
		{
			"center": Vector3(0.148, 1.345, 0.062),
			"right": Vector3(0, 1, 0),
			"forward": Vector3(0.8, 0, 0.6).normalized(),
			"rx": 0.009, "rz": 0.006,
			"color": Color(1.0, 0.0, 1.0, 1.0),
			"weights": {B_HEAD: 1.0},
		},
	]
	_add_loft(st, clip_rings, 8, true, true)

	# Cute curved ahoge tuft on crown
	_add_hair_lock(
		st,
		[Vector3(0.0, 1.47, 0.01), Vector3(0.035, 1.545, 0.02), Vector3(-0.01, 1.575, 0.0)],
		0.018, 0.010, {B_HEAD: 1.0}, 0.30
	)


static func _build_hair_ponytail(st: SurfaceTool) -> void:
	_add_front_bangs(st, false)

	# Scrunchie / hair ribbon at high-back crown (detail_color via COLOR.b = 1)
	var tie_pos := Vector3(0.0, 1.37, -0.145)
	var tie_rings: Array[Dictionary] = []
	for i in range(4):
		var t := float(i) / 3.0
		var r := 0.036 + sin(t * PI) * 0.012
		tie_rings.append({
			"center": tie_pos + Vector3(0.0, 0.0, -0.028 * t),
			"right": Vector3(1, 0, 0),
			"forward": Vector3(0, 1, 0),
			"rx": r, "rz": r * 0.88,
			"color": Color(1.0, 0.0, 1.0, 1.0),
			"weights": {B_HEAD: 0.7, B_HAIR_BACK: 0.3},
		})
	_add_loft(st, tie_rings, 12, true, true)

	# Voluminous main ponytail + 2 flanking sub-locks skinned to HairBack for bounce!
	var tail_pts: Array[Vector3] = [
		Vector3(0.0, 1.37, -0.16),
		Vector3(0.0, 1.40, -0.24),
		Vector3(0.0, 1.30, -0.30),
		Vector3(0.0, 1.13, -0.31),
		Vector3(0.0, 0.96, -0.27),
		Vector3(0.0, 0.84, -0.24),
	]
	var tail_rx: Array[float] = [0.034, 0.062, 0.072, 0.064, 0.042, 0.010]
	var tail_rz: Array[float] = [0.032, 0.052, 0.058, 0.050, 0.032, 0.008]
	var tail_w: Array[Dictionary] = [
		{B_HEAD: 0.65, B_HAIR_BACK: 0.35},
		{B_HEAD: 0.25, B_HAIR_BACK: 0.75},
		{B_HAIR_BACK: 1.0},
		{B_HAIR_BACK: 1.0},
		{B_HAIR_BACK: 1.0},
		{B_HAIR_BACK: 1.0},
	]
	_add_swept_chain_gradient(st, tail_pts, tail_rx, tail_rz, tail_w, 14, 0.45)

	for sx: float in [-1.0, 1.0]:
		var sub_pts: Array[Vector3] = [
			Vector3(sx * 0.02, 1.37, -0.16),
			Vector3(sx * 0.055, 1.36, -0.25),
			Vector3(sx * 0.068, 1.18, -0.29),
			Vector3(sx * 0.048, 0.94, -0.25),
		]
		_add_swept_chain_gradient(
			st,
			sub_pts,
			[0.022, 0.036, 0.032, 0.008],
			[0.018, 0.026, 0.024, 0.006],
			[{B_HEAD: 0.5, B_HAIR_BACK: 0.5}, {B_HAIR_BACK: 1.0}, {B_HAIR_BACK: 1.0}, {B_HAIR_BACK: 1.0}],
			10,
			0.55
		)


static func _build_hair_twintails(st: SurfaceTool) -> void:
	_add_front_bangs(st, true)

	for sx: float in [-1.0, 1.0]:
		# Side hair ribbon tie
		var tie_c := Vector3(sx * 0.145, 1.36, -0.055)
		var tie_rings: Array[Dictionary] = []
		for i in range(4):
			var t := float(i) / 3.0
			var r := 0.028 + sin(t * PI) * 0.010
			tie_rings.append({
				"center": tie_c + Vector3(sx * 0.024 * t, 0.005 * t, -0.008 * t),
				"right": Vector3(0, 1, 0),
				"forward": Vector3(0, 0, 1),
				"rx": r, "rz": r,
				"color": Color(1.0, 0.0, 1.0, 1.0),
				"weights": {B_HEAD: 0.8, B_HAIR_BACK: 0.2},
			})
		_add_loft(st, tie_rings, 10, true, true)

		# Flowing curved twin-tail
		var pts: Array[Vector3] = [
			Vector3(sx * 0.155, 1.36, -0.06),
			Vector3(sx * 0.225, 1.35, -0.09),
			Vector3(sx * 0.255, 1.20, -0.12),
			Vector3(sx * 0.245, 1.00, -0.13),
			Vector3(sx * 0.220, 0.83, -0.10),
		]
		var w_arr: Array[Dictionary] = [
			{B_HEAD: 0.75, B_HAIR_BACK: 0.25},
			{B_HEAD: 0.40, B_HAIR_BACK: 0.60},
			{B_HEAD: 0.15, B_HAIR_BACK: 0.85},
			{B_HAIR_BACK: 1.0},
			{B_HAIR_BACK: 1.0},
		]
		_add_swept_chain_gradient(
			st,
			pts,
			[0.026, 0.048, 0.054, 0.040, 0.010],
			[0.026, 0.044, 0.048, 0.036, 0.008],
			w_arr,
			12,
			0.50
		)


static func _build_hair_long_flowing(st: SurfaceTool) -> void:
	_add_front_bangs(st, true)

	# Decorative Alice headband across crown (detail_color via COLOR.b = 1)
	var band_pts: Array[Vector3] = []
	var band_rx: Array[float] = []
	var band_w: Array[Dictionary] = []
	for i in range(9):
		var t := float(i) / 8.0
		var ang := lerpf(-0.42 * PI, 0.42 * PI, t)
		band_pts.append(Vector3(sin(ang) * 0.156, 1.32 + cos(ang) * 0.166, 0.02 - (1.0 - cos(ang)) * 0.02))
		band_rx.append(0.010)
		band_w.append({B_HEAD: 1.0})
	_add_swept_chain(st, band_pts, band_rx, band_rx, Color(1.0, 0.0, 1.0, 1.0), band_w, 8, true, true)

	# Lush cascading back & shoulder hair locks flowing down to waist!
	var count := 9
	for i in range(count):
		var frac := float(i) / float(count - 1)
		var theta := lerpf(0.72 * PI, 1.28 * PI, frac) # across back (-Z) & shoulders
		var sx := sin(theta)
		var cz := cos(theta)
		var pts: Array[Vector3] = [
			Vector3(sx * 0.135, 1.39, cz * 0.132),
			Vector3(sx * 0.172, 1.24, cz * 0.168),
			Vector3(sx * 0.188, 1.06, cz * 0.176 - 0.02),
			Vector3(sx * 0.195, 0.89, cz * 0.170 - 0.03),
			Vector3(sx * 0.178, 0.77, cz * 0.155 - 0.02),
		]
		var w_arr: Array[Dictionary] = [
			{B_HEAD: 1.0},
			{B_HEAD: 0.70, B_HAIR_BACK: 0.30},
			{B_HEAD: 0.25, B_HAIR_BACK: 0.55, B_CHEST: 0.20},
			{B_HAIR_BACK: 0.65, B_CHEST: 0.35},
			{B_HAIR_BACK: 0.65, B_CHEST: 0.35},
		]
		_add_swept_chain_gradient(
			st,
			pts,
			[0.036, 0.048, 0.052, 0.044, 0.012],
			[0.020, 0.026, 0.028, 0.022, 0.008],
			w_arr,
			10,
			0.45
		)


static func _build_hair_twin_buns(st: SurfaceTool) -> void:
	_add_front_bangs(st, false)

	# Nape bob trim at back
	for i in range(9):
		var frac := float(i) / 8.0
		var theta := lerpf(0.68 * PI, 1.32 * PI, frac)
		var root := Vector3(sin(theta) * 0.125, 1.36, cos(theta) * 0.125)
		var mid := Vector3(sin(theta) * 0.158, 1.25, cos(theta) * 0.158)
		var tip := Vector3(sin(theta) * 0.145, 1.15, cos(theta) * 0.145)
		_add_hair_lock(st, [root, mid, tip], 0.040, 0.018, {B_HEAD: 1.0}, 0.15)

	# Cute anime double odango buns + trailing ribbons on upper sides!
	for sx: float in [-1.0, 1.0]:
		var bun_base := Vector3(sx * 0.128, 1.435, -0.025)
		var dir := Vector3(sx * 0.72, 0.68, -0.14).normalized()

		# Ribbon scrunchie wrap
		var tie_rings: Array[Dictionary] = []
		for k in range(3):
			var tk := float(k) / 2.0
			tie_rings.append({
				"center": bun_base + dir * (0.018 * tk),
				"right": Vector3(0, 0, 1),
				"forward": dir.cross(Vector3(0, 0, 1)).normalized(),
				"rx": 0.036, "rz": 0.036,
				"color": Color(1.0, 0.0, 1.0, 1.0),
				"weights": {B_HEAD: 1.0},
			})
		_add_loft(st, tie_rings, 12, true, true)

		# Round odango hair bun
		var bun_rings: Array[Dictionary] = []
		for k in range(6):
			var tk := float(k) / 5.0
			var r := sin(tk * PI) * 0.056 + 0.008
			bun_rings.append({
				"center": bun_base + dir * (0.014 + tk * 0.088),
				"right": Vector3(0, 0, 1),
				"forward": dir.cross(Vector3(0, 0, 1)).normalized(),
				"rx": r, "rz": r,
				"color": Color(lerpf(0.88, 1.0, tk), tk * 0.35, 0.0, 1.0),
				"weights": {B_HEAD: 1.0},
			})
		_add_loft(st, bun_rings, 14, true, true)

		# Hanging ribbon tail under bun
		_add_swept_chain(
			st,
			[bun_base + Vector3(sx * 0.018, -0.01, -0.01), bun_base + Vector3(sx * 0.045, -0.09, -0.02), bun_base + Vector3(sx * 0.052, -0.16, -0.02)],
			[0.010, 0.014, 0.006],
			[0.006, 0.006, 0.004],
			Color(1.0, 0.0, 1.0, 1.0),
			[{B_HEAD: 1.0}, {B_HEAD: 1.0}, {B_HEAD: 1.0}],
			8, true, true
		)


static func _build_hair_royal_beard(st: SurfaceTool) -> void:
	# Noble swept-back silver hair (open forehead for the royal crown) + shoulder-length regal locks
	var back_count := 11
	for i in range(back_count):
		var frac := float(i) / float(back_count - 1)
		var theta := lerpf(-PI * 1.32, -PI * 0.68 + PI * 1.36, frac)
		if cos(theta) > 0.30:
			continue
		var is_side := absf(sin(theta)) > 0.72
		var end_y := 1.09 if is_side else 1.04
		var root := Vector3(sin(theta) * 0.125, 1.385, cos(theta) * 0.125)
		var mid := Vector3(sin(theta) * 0.172, 1.245, cos(theta) * 0.166)
		var tip := Vector3(sin(theta) * 0.164, end_y, cos(theta) * 0.154 - (0.018 if not is_side else 0.0))
		_add_hair_lock(st, [root, mid, tip], 0.044, 0.020, {B_HEAD: 0.85, B_NECK: 0.15}, 0.30)

	# Swept-back temple waves framing the face cleanly below the crown
	for sx: float in [-1.0, 1.0]:
		_add_hair_lock(
			st,
			[
				Vector3(sx * 0.095, 1.385, 0.105),
				Vector3(sx * 0.152, 1.320, 0.058),
				Vector3(sx * 0.154, 1.185, 0.020),
			],
			0.032, 0.016, {B_HEAD: 1.0}, 0.25
		)
		# Fluffy sideburns connecting temples into the royal beard
		_add_hair_lock(
			st,
			[
				Vector3(sx * 0.132, 1.255, 0.048),
				Vector3(sx * 0.126, 1.185, 0.088),
				Vector3(sx * 0.082, 1.115, 0.122),
			],
			0.030, 0.018, {B_HEAD: 1.0}, 0.20
		)

	# Expressive bushy silver eyebrows perched cleanly above the eyes
	for sx: float in [-1.0, 1.0]:
		_add_swept_chain(
			st,
			[
				Vector3(sx * 0.018, 1.318, 0.136),
				Vector3(sx * 0.054, 1.328, 0.132),
				Vector3(sx * 0.088, 1.314, 0.114),
			],
			[0.011, 0.014, 0.008],
			[0.010, 0.012, 0.007],
			Color(1.0, 0.0, 0.0, 1.0),
			[{B_HEAD: 1.0}, {B_HEAD: 1.0}, {B_HEAD: 1.0}],
			8, true, true,
		)

	# Lush royal handlebar / walrus mustache below the nose
	for sx: float in [-1.0, 1.0]:
		_add_swept_chain_gradient(
			st,
			[
				Vector3(sx * 0.006, 1.204, 0.146),
				Vector3(sx * 0.048, 1.198, 0.148),
				Vector3(sx * 0.092, 1.180, 0.132),
				Vector3(sx * 0.116, 1.164, 0.106),
			],
			[0.018, 0.024, 0.019, 0.008],
			[0.015, 0.019, 0.015, 0.007],
			[{B_HEAD: 1.0}, {B_HEAD: 1.0}, {B_HEAD: 1.0}, {B_HEAD: 1.0}],
			10, 0.35
		)

	# Main sculpted flowing royal beard cascading down from chin over upper chest
	var beard_rings: Array[Dictionary] = [
		_y_ring(Vector3(0.0, 1.175, 0.112), 0.088, 0.042, Color(0.96, 0.0, 0.0, 1.0), {B_HEAD: 1.0}),
		_y_ring(Vector3(0.0, 1.125, 0.136), 0.092, 0.048, Color(1.00, 0.0, 0.0, 1.0), {B_HEAD: 0.95, B_NECK: 0.05}),
		_y_ring(Vector3(0.0, 1.055, 0.148), 0.078, 0.044, Color(0.98, 0.15, 0.0, 1.0), {B_HEAD: 0.85, B_CHEST: 0.15}),
		_y_ring(Vector3(0.0, 0.985, 0.150), 0.056, 0.034, Color(0.94, 0.35, 0.0, 1.0), {B_HEAD: 0.72, B_CHEST: 0.28}),
		_y_ring(Vector3(0.0, 0.925, 0.144), 0.024, 0.018, Color(0.90, 0.55, 0.0, 1.0), {B_HEAD: 0.65, B_CHEST: 0.35}),
	]
	_add_loft(st, beard_rings, 14, true, true)

	# Flanking layered beard curls for rich 3/4 silhouette
	for sx: float in [-1.0, 1.0]:
		_add_swept_chain_gradient(
			st,
			[
				Vector3(sx * 0.074, 1.168, 0.104),
				Vector3(sx * 0.070, 1.085, 0.134),
				Vector3(sx * 0.044, 0.995, 0.144),
				Vector3(sx * 0.018, 0.942, 0.140),
			],
			[0.032, 0.034, 0.024, 0.010],
			[0.024, 0.026, 0.018, 0.008],
			[{B_HEAD: 1.0}, {B_HEAD: 0.90, B_NECK: 0.10}, {B_HEAD: 0.75, B_CHEST: 0.25}, {B_HEAD: 0.68, B_CHEST: 0.32}],
			10, 0.50
		)


static func _add_hair_lock(
	st: SurfaceTool,
	pts: Array,
	width: float,
	thickness: float,
	weights: Dictionary,
	tip_secondary: float
) -> void:
	# Subdivide 3-point Quadratic Bezier into 6 smooth steps for curved anime hair locks
	var p0: Vector3 = pts[0]
	var p1: Vector3 = pts[1]
	var p2: Vector3 = pts[2]
	var steps := 6
	var sub_pts: Array[Vector3] = []
	var rx_arr: Array[float] = []
	var rz_arr: Array[float] = []
	var w_arr: Array[Dictionary] = []

	for i in range(steps + 1):
		var t := float(i) / float(steps)
		var omt := 1.0 - t
		var p := omt * omt * p0 + 2.0 * omt * t * p1 + t * t * p2
		var profile := sin(clampf(t * 0.88 + 0.12, 0.0, 1.0) * PI)
		sub_pts.append(p)
		rx_arr.append(maxf(width * profile, 0.003))
		rz_arr.append(maxf(thickness * profile, 0.0025))
		w_arr.append(weights)

	_add_swept_chain_gradient(st, sub_pts, rx_arr, rz_arr, w_arr, 8, tip_secondary)


# ─── Modular Tops ────────────────────────────────────────────────────────────

static func build_top_mesh(style: TopStyle, body_type: BodyType = BodyType.MASCULINE) -> ArrayMesh:
	var st := _new_st()
	var fem := (body_type == BodyType.FEMININE)
	match style:
		TopStyle.TUNIC_BELTED:
			_build_top_tunic(st, fem)
		TopStyle.HOODIE_JACKET:
			_build_top_hoodie(st, fem)
		TopStyle.SAILOR_BLOUSE:
			_build_top_sailor(st, fem)
		TopStyle.TSHIRT_CASUAL:
			_build_top_tshirt(st, fem)
		TopStyle.PUFF_BLOUSE:
			_build_top_puff_blouse(st, fem)
		TopStyle.VEST_SHIRT:
			_build_top_vest_shirt(st, fem)
		TopStyle.ROYAL_ROBE:
			_build_top_royal_robe(st, fem)
	return _finish_st(st)


static func _shape_torso_rings(rings: Array[Dictionary], fem: bool) -> Array[Dictionary]:
	if not fem:
		return rings
	for r in rings:
		var c: Vector3 = r["center"]
		var y := c.y
		# Cinched feminine waist around y = 0.72..0.78
		var waist_w := exp(-pow((y - 0.74) / 0.065, 2.0))
		# Subtle feminine bust contour around y = 0.87..0.95
		var bust_w := exp(-pow((y - 0.905) / 0.055, 2.0))
		# Narrower softer shoulders around y = 0.99..1.05
		var sh_w := smoothstep(0.95, 1.04, y)

		r["rx"] = float(r["rx"]) * (1.0 - 0.11 * waist_w - 0.06 * sh_w + 0.02 * bust_w)
		r["rz"] = float(r["rz"]) * (1.0 - 0.08 * waist_w) + 0.015 * bust_w
		r["center"] = c + Vector3(0.0, 0.0, 0.012 * bust_w)
	return rings


static func _build_top_tunic(st: SurfaceTool, fem: bool = false) -> void:
	# Belted RPG adventurer tunic with flared peplum hem & collar trim
	var rings: Array[Dictionary] = [
		_y_ring(Vector3(0, 0.59, 0.0), 0.176, 0.138, Color(0.95, 1.0, 0.0, 1), {B_HIPS: 0.70, B_L_UPPER_LEG: 0.15, B_R_UPPER_LEG: 0.15}),
		_y_ring(Vector3(0, 0.615, 0.0), 0.166, 0.130, Color(0.98, 0.0, 0.0, 1), {B_HIPS: 0.85, B_L_UPPER_LEG: 0.075, B_R_UPPER_LEG: 0.075}),
		_y_ring(Vector3(0, 0.71, 0.0), 0.106, 0.082, Color(0.92, 0.0, 0.0, 1), {B_HIPS: 0.35, B_SPINE: 0.65}),
		_y_ring(Vector3(0, 0.73, 0.0), 0.112, 0.088, Color(1.00, 0.0, 1.0, 1), {B_SPINE: 0.85, B_HIPS: 0.15}), # Belt!
		_y_ring(Vector3(0, 0.76, 0.0), 0.112, 0.088, Color(1.00, 0.0, 1.0, 1), {B_SPINE: 0.90, B_CHEST: 0.10}), # Belt!
		_y_ring(Vector3(0, 0.78, 0.0), 0.108, 0.084, Color(0.95, 0.0, 0.0, 1), {B_SPINE: 0.75, B_CHEST: 0.25}),
		_y_ring(Vector3(0, 0.90, 0.008), 0.132, 0.098, Color(1.00, 0.0, 0.0, 1), {B_CHEST: 0.90, B_SPINE: 0.10}),
		_y_ring(Vector3(0, 1.01, 0.002), 0.138, 0.088, Color(1.00, 0.0, 0.0, 1), {B_CHEST: 0.90, B_NECK: 0.10}),
		_y_ring(Vector3(0, 1.045, 0.0), 0.078, 0.066, Color(1.00, 1.0, 0.0, 1), {B_CHEST: 0.60, B_NECK: 0.40}), # Collar trim!
	]
	_add_loft(st, _shape_torso_rings(rings, fem), 22, false, false)

	_add_sleeve(st, 1.0, 0.55, true)
	_add_sleeve(st, -1.0, 0.55, true)


static func _build_top_hoodie(st: SurfaceTool, fem: bool = false) -> void:
	var body_rings: Array[Dictionary] = [
		_y_ring(Vector3(0, 0.63, 0.0), 0.134, 0.102, Color(0.95, 1.0, 0.0, 1), {B_HIPS: 0.85, B_SPINE: 0.15}),
		_y_ring(Vector3(0, 0.66, 0.0), 0.146, 0.112, Color(0.96, 0.0, 0.0, 1), {B_HIPS: 0.70, B_SPINE: 0.30}),
		_y_ring(Vector3(0, 0.78, 0.004), 0.140, 0.108, Color(1.00, 0.0, 0.0, 1), {B_SPINE: 0.65, B_CHEST: 0.35}),
		_y_ring(Vector3(0, 0.91, 0.010), 0.148, 0.112, Color(1.00, 0.0, 0.0, 1), {B_CHEST: 0.90, B_SPINE: 0.10}),
		_y_ring(Vector3(0, 1.02, 0.002), 0.146, 0.098, Color(1.00, 0.0, 0.0, 1), {B_CHEST: 0.85, B_NECK: 0.15}),
		_y_ring(Vector3(0, 1.05, 0.0), 0.082, 0.072, Color(0.95, 1.0, 0.0, 1), {B_CHEST: 0.55, B_NECK: 0.45}),
	]
	_add_loft(st, _shape_torso_rings(body_rings, fem), 22, false, false)

	var hood_rings: Array[Dictionary] = [
		_y_ring(Vector3(0, 1.01, -0.055), 0.115, 0.068, Color(0.90, 0.0, 0.0, 1), {B_CHEST: 0.85, B_NECK: 0.15}),
		_y_ring(Vector3(0, 1.06, -0.075), 0.132, 0.082, Color(0.98, 0.0, 0.0, 1), {B_CHEST: 0.65, B_NECK: 0.35}),
		_y_ring(Vector3(0, 1.11, -0.070), 0.108, 0.065, Color(1.00, 0.35, 0.0, 1), {B_CHEST: 0.50, B_NECK: 0.50}),
	]
	_add_loft(st, hood_rings, 16, true, true)

	for sx: float in [-0.026, 0.026]:
		_add_swept_chain(
			st,
			[Vector3(sx, 1.03, 0.072), Vector3(sx * 1.1, 0.94, 0.122 if fem else 0.112), Vector3(sx * 1.15, 0.86, 0.120 if fem else 0.112)],
			[0.006, 0.006, 0.008],
			[0.006, 0.006, 0.008],
			Color(1.0, 0.0, 1.0, 1.0),
			[{B_CHEST: 1.0}, {B_CHEST: 1.0}, {B_CHEST: 0.8, B_SPINE: 0.2}],
			6, true, true
		)

	_add_long_sleeve(st, 1.0, 0.0)
	_add_long_sleeve(st, -1.0, 0.0)


static func _build_top_sailor(st: SurfaceTool, fem: bool = false) -> void:
	var rings: Array[Dictionary] = [
		_y_ring(Vector3(0, 0.67, 0.0), 0.126, 0.095, Color(0.96, 0.0, 0.0, 1), {B_HIPS: 0.65, B_SPINE: 0.35}),
		_y_ring(Vector3(0, 0.76, 0.0), 0.112, 0.084, Color(1.00, 0.0, 0.0, 1), {B_SPINE: 0.80, B_CHEST: 0.20}),
		_y_ring(Vector3(0, 0.90, 0.008), 0.132, 0.098, Color(1.00, 0.0, 0.0, 1), {B_CHEST: 0.90, B_SPINE: 0.10}),
		_y_ring(Vector3(0, 1.01, 0.002), 0.138, 0.088, Color(1.00, 0.0, 0.0, 1), {B_CHEST: 0.90, B_NECK: 0.10}),
		_y_ring(Vector3(0, 1.04, 0.0), 0.072, 0.062, Color(0.95, 1.0, 0.0, 1), {B_CHEST: 0.60, B_NECK: 0.40}),
	]
	_add_loft(st, _shape_torso_rings(rings, fem), 20, false, false)

	var collar_rings: Array[Dictionary] = [
		_y_ring(Vector3(0, 0.91, -0.022), 0.145, 0.092, Color(0.98, 1.0, 0.0, 1), {B_CHEST: 1.0}),
		_y_ring(Vector3(0, 0.99, -0.008), 0.162, 0.102, Color(1.00, 1.0, 0.0, 1), {B_CHEST: 0.95, B_NECK: 0.05}),
		_y_ring(Vector3(0, 1.045, 0.0), 0.082, 0.068, Color(1.00, 1.0, 0.0, 1), {B_CHEST: 0.65, B_NECK: 0.35}),
	]
	_add_loft(st, collar_rings, 18, false, false)

	var bow_z := 0.118 if fem else 0.098
	for sx: float in [-1.0, 1.0]:
		_add_swept_chain(
			st,
			[Vector3(0.0, 0.935, bow_z), Vector3(sx * 0.042, 0.948, bow_z + 0.010), Vector3(sx * 0.056, 0.920, bow_z + 0.004)],
			[0.012, 0.022, 0.008],
			[0.010, 0.012, 0.006],
			Color(1.0, 0.0, 1.0, 1.0),
			[{B_CHEST: 1.0}, {B_CHEST: 1.0}, {B_CHEST: 1.0}],
			8, true, true
		)
		_add_swept_chain(
			st,
			[Vector3(0.0, 0.930, bow_z), Vector3(sx * 0.024, 0.875, bow_z + 0.008), Vector3(sx * 0.032, 0.825, bow_z + 0.002)],
			[0.010, 0.013, 0.006],
			[0.008, 0.008, 0.005],
			Color(1.0, 0.0, 1.0, 1.0),
			[{B_CHEST: 1.0}, {B_CHEST: 0.9, B_SPINE: 0.1}, {B_CHEST: 0.7, B_SPINE: 0.3}],
			8, true, true
		)

	_add_sleeve(st, 1.0, 0.62, true)
	_add_sleeve(st, -1.0, 0.62, true)


static func _build_top_tshirt(st: SurfaceTool, fem: bool = false) -> void:
	var rings: Array[Dictionary] = [
		_y_ring(Vector3(0, 0.66, 0.0), 0.124, 0.092, Color(0.96, 0.0, 0.0, 1), {B_HIPS: 0.70, B_SPINE: 0.30}),
		_y_ring(Vector3(0, 0.76, 0.0), 0.106, 0.078, Color(1.00, 0.0, 0.0, 1), {B_SPINE: 0.85, B_CHEST: 0.15}),
		_y_ring(Vector3(0, 0.86, 0.006), 0.126, 0.092, Color(1.00, 0.0, 1.0, 1), {B_CHEST: 0.85, B_SPINE: 0.15}),
		_y_ring(Vector3(0, 0.91, 0.008), 0.130, 0.094, Color(1.00, 0.0, 1.0, 1), {B_CHEST: 0.92, B_SPINE: 0.08}),
		_y_ring(Vector3(0, 0.94, 0.006), 0.132, 0.092, Color(1.00, 0.0, 0.0, 1), {B_CHEST: 0.95, B_NECK: 0.05}),
		_y_ring(Vector3(0, 1.01, 0.002), 0.136, 0.086, Color(1.00, 0.0, 0.0, 1), {B_CHEST: 0.90, B_NECK: 0.10}),
		_y_ring(Vector3(0, 1.04, 0.0), 0.072, 0.060, Color(1.00, 1.0, 0.0, 1), {B_CHEST: 0.60, B_NECK: 0.40}),
	]
	_add_loft(st, _shape_torso_rings(rings, fem), 20, false, false)
	_add_sleeve(st, 1.0, 0.48, true)
	_add_sleeve(st, -1.0, 0.48, true)


static func _build_top_puff_blouse(st: SurfaceTool, fem: bool = true) -> void:
	# Cottagecore / Fantasy villager blouse: corset bodice (primary) + cream upper yoke/collar (secondary) + puff sleeves + front bow!
	var rings: Array[Dictionary] = [
		_y_ring(Vector3(0, 0.61, 0.0), 0.162, 0.126, Color(0.96, 1.0, 0.0, 1), {B_HIPS: 0.75, B_SPINE: 0.25}), # Ruffled peplum edge
		_y_ring(Vector3(0, 0.64, 0.0), 0.148, 0.114, Color(0.98, 0.0, 0.0, 1), {B_HIPS: 0.70, B_SPINE: 0.30}),
		_y_ring(Vector3(0, 0.73, 0.0), 0.104, 0.080, Color(0.94, 0.0, 0.0, 1), {B_SPINE: 0.85, B_HIPS: 0.15}), # Cinched corset waist
		_y_ring(Vector3(0, 0.85, 0.008), 0.126, 0.094, Color(1.00, 0.0, 0.0, 1), {B_CHEST: 0.85, B_SPINE: 0.15}),
		_y_ring(Vector3(0, 0.92, 0.010), 0.130, 0.098, Color(1.00, 0.0, 1.0, 1), {B_CHEST: 0.92, B_SPINE: 0.08}), # Bodice trim border
		_y_ring(Vector3(0, 0.94, 0.008), 0.130, 0.094, Color(1.00, 1.0, 0.0, 1), {B_CHEST: 0.95, B_NECK: 0.05}), # Cream blouse yoke!
		_y_ring(Vector3(0, 1.01, 0.002), 0.132, 0.084, Color(1.00, 1.0, 0.0, 1), {B_CHEST: 0.90, B_NECK: 0.10}),
		_y_ring(Vector3(0, 1.045, 0.0), 0.068, 0.058, Color(0.96, 1.0, 0.0, 1), {B_CHEST: 0.55, B_NECK: 0.45}),
	]
	_add_loft(st, _shape_torso_rings(rings, fem), 22, false, false)

	# Rounded gathered puff sleeves in secondary_color with ribbon cuff!
	for side: float in [1.0, -1.0]:
		var b_sh := B_L_SHOULDER if side > 0.0 else B_R_SHOULDER
		var b_ua := B_L_UPPER_ARM if side > 0.0 else B_R_UPPER_ARM
		var b_la := B_L_LOWER_ARM if side > 0.0 else B_R_LOWER_ARM
		var p_sh := get_bone_global_rest_pos(b_sh)
		var p_ua := get_bone_global_rest_pos(b_ua)
		var p_la := get_bone_global_rest_pos(b_la)
		var pts: Array[Vector3] = [
			p_sh.lerp(p_ua, 0.20),
			p_ua.lerp(p_la, 0.15),
			p_ua.lerp(p_la, 0.42),
			p_ua.lerp(p_la, 0.62),
			p_ua.lerp(p_la, 0.68),
		]
		var rx: Array[float] = [0.050, 0.072, 0.074, 0.044, 0.046]
		var cols: Array[Color] = [
			Color(0.96, 1.0, 0.0, 1),
			Color(1.00, 1.0, 0.0, 1),
			Color(1.00, 1.0, 0.0, 1),
			Color(0.95, 0.0, 1.0, 1), # Ribbon cuff!
			Color(0.98, 1.0, 0.0, 1),
		]
		var w: Array[Dictionary] = [
			{B_CHEST: 0.35, b_sh: 0.45, b_ua: 0.20},
			{b_sh: 0.20, b_ua: 0.80},
			{b_ua: 0.92, b_la: 0.08},
			{b_ua: 0.85, b_la: 0.15},
			{b_ua: 0.80, b_la: 0.20},
		]
		_add_swept_chain_colored(st, pts, rx, rx, cols, w, 14, true, false)


static func _build_top_vest_shirt(st: SurfaceTool, fem: bool = false) -> void:
	# Tailored town waistcoat/vest (primary) over crisp collared long-sleeve shirt (secondary) + brass buttons (detail)!
	var rings: Array[Dictionary] = [
		_y_ring(Vector3(0, 0.64, 0.0), 0.128, 0.096, Color(0.96, 1.0, 0.0, 1), {B_HIPS: 0.75, B_SPINE: 0.25}), # Shirt tail peek
		_y_ring(Vector3(0, 0.67, 0.0), 0.134, 0.100, Color(0.98, 0.0, 0.0, 1), {B_HIPS: 0.65, B_SPINE: 0.35}),
		_y_ring(Vector3(0, 0.76, 0.0), 0.114, 0.086, Color(1.00, 0.0, 0.0, 1), {B_SPINE: 0.85, B_CHEST: 0.15}),
		_y_ring(Vector3(0, 0.90, 0.008), 0.134, 0.100, Color(1.00, 0.0, 0.0, 1), {B_CHEST: 0.90, B_SPINE: 0.10}),
		_y_ring(Vector3(0, 0.98, 0.004), 0.138, 0.090, Color(1.00, 0.0, 0.0, 1), {B_CHEST: 0.90, B_NECK: 0.10}),
		_y_ring(Vector3(0, 1.02, 0.002), 0.134, 0.084, Color(1.00, 1.0, 0.0, 1), {B_CHEST: 0.85, B_NECK: 0.15}), # White shirt collar
		_y_ring(Vector3(0, 1.055, 0.0), 0.074, 0.064, Color(1.00, 1.0, 0.0, 1), {B_CHEST: 0.55, B_NECK: 0.45}),
	]
	_add_loft(st, _shape_torso_rings(rings, fem), 20, false, false)

	# Front vest button strip
	var bz := 0.114 if fem else 0.102
	_add_swept_chain(
		st,
		[Vector3(0, 0.95, bz), Vector3(0, 0.82, bz), Vector3(0, 0.70, bz - 0.008)],
		[0.009, 0.009, 0.008],
		[0.006, 0.006, 0.006],
		Color(1.0, 0.0, 1.0, 1.0),
		[{B_CHEST: 1.0}, {B_CHEST: 0.5, B_SPINE: 0.5}, {B_SPINE: 0.7, B_HIPS: 0.3}],
		8, true, true
	)

	# Full secondary_color shirt sleeves!
	_add_long_sleeve(st, 1.0, 1.0)
	_add_long_sleeve(st, -1.0, 1.0)


static func _build_top_royal_robe(st: SurfaceTool, fem: bool = false) -> void:
	# Regal long royal surcoat/robe with gold waist sash, ivory hem trim, and embroidered front placket
	var rings: Array[Dictionary] = [
		_y_ring(Vector3(0, 0.44, 0.0), 0.205, 0.160, Color(0.96, 1.0, 0.0, 1), {B_HIPS: 0.55, B_L_UPPER_LEG: 0.225, B_R_UPPER_LEG: 0.225}), # Ivory fur/hem trim
		_y_ring(Vector3(0, 0.475, 0.0), 0.198, 0.154, Color(0.96, 0.0, 1.0, 1), {B_HIPS: 0.60, B_L_UPPER_LEG: 0.20, B_R_UPPER_LEG: 0.20}), # Gold trim band
		_y_ring(Vector3(0, 0.56, 0.0), 0.175, 0.136, Color(0.95, 0.0, 0.0, 1), {B_HIPS: 0.78, B_L_UPPER_LEG: 0.11, B_R_UPPER_LEG: 0.11}),
		_y_ring(Vector3(0, 0.69, 0.0), 0.126, 0.098, Color(0.94, 0.0, 0.0, 1), {B_HIPS: 0.40, B_SPINE: 0.60}),
		_y_ring(Vector3(0, 0.725, 0.0), 0.134, 0.106, Color(1.00, 0.0, 1.0, 1), {B_SPINE: 0.85, B_HIPS: 0.15}), # Wide gold royal belt
		_y_ring(Vector3(0, 0.768, 0.0), 0.134, 0.106, Color(1.00, 0.0, 1.0, 1), {B_SPINE: 0.90, B_CHEST: 0.10}),
		_y_ring(Vector3(0, 0.80, 0.004), 0.132, 0.102, Color(0.98, 0.0, 0.0, 1), {B_SPINE: 0.60, B_CHEST: 0.40}),
		_y_ring(Vector3(0, 0.92, 0.010), 0.146, 0.110, Color(1.00, 0.0, 0.0, 1), {B_CHEST: 0.92, B_SPINE: 0.08}),
		_y_ring(Vector3(0, 1.02, 0.004), 0.150, 0.098, Color(1.00, 0.0, 0.0, 1), {B_CHEST: 0.88, B_NECK: 0.12}),
		_y_ring(Vector3(0, 1.055, 0.0), 0.086, 0.074, Color(1.00, 1.0, 0.0, 1), {B_CHEST: 0.55, B_NECK: 0.45}),
	]
	_add_loft(st, _shape_torso_rings(rings, fem), 24, false, false)

	# Vertical gold-embroidered front royal sash/placket
	_add_swept_chain(
		st,
		[
			Vector3(0.0, 1.02, 0.102),
			Vector3(0.0, 0.88, 0.116),
			Vector3(0.0, 0.74, 0.114),
			Vector3(0.0, 0.58, 0.142),
			Vector3(0.0, 0.46, 0.162),
		],
		[0.022, 0.024, 0.026, 0.028, 0.030],
		[0.008, 0.008, 0.009, 0.009, 0.009],
		Color(1.0, 0.0, 1.0, 1.0),
		[
			{B_CHEST: 1.0},
			{B_CHEST: 0.9, B_SPINE: 0.1},
			{B_SPINE: 0.85, B_HIPS: 0.15},
			{B_HIPS: 0.85, B_SPINE: 0.15},
			{B_HIPS: 0.65, B_L_UPPER_LEG: 0.175, B_R_UPPER_LEG: 0.175},
		],
		8, true, true,
	)

	# Long royal sleeves in primary robe color with ivory/gold cuffs
	_add_long_sleeve(st, 1.0, 0.0)
	_add_long_sleeve(st, -1.0, 0.0)


static func _add_sleeve(st: SurfaceTool, side: float, reach: float, cuffed: bool) -> void:
	var b_sh := B_L_SHOULDER if side > 0.0 else B_R_SHOULDER
	var b_ua := B_L_UPPER_ARM if side > 0.0 else B_R_UPPER_ARM
	var b_la := B_L_LOWER_ARM if side > 0.0 else B_R_LOWER_ARM
	var p_sh := get_bone_global_rest_pos(b_sh)
	var p_ua := get_bone_global_rest_pos(b_ua)
	var p_la := get_bone_global_rest_pos(b_la)
	var p_end := p_ua.lerp(p_la, reach)

	var pts: Array[Vector3] = [
		p_sh.lerp(p_ua, 0.25),
		p_ua,
		p_ua.lerp(p_end, 0.72),
		p_end,
	]
	var rx: Array[float] = [0.054, 0.052, 0.050, 0.052 if cuffed else 0.048]
	var w: Array[Dictionary] = [
		{B_CHEST: 0.35, b_sh: 0.45, b_ua: 0.20},
		{b_sh: 0.25, b_ua: 0.75},
		{b_ua: 0.92, b_la: 0.08},
		{b_ua: 0.85, b_la: 0.15},
	]
	var cols: Array[Color] = [
		Color(0.98, 0.0, 0.0, 1),
		Color(1.00, 0.0, 0.0, 1),
		Color(1.00, 0.0, 0.0, 1),
		Color(1.00, 1.0 if cuffed else 0.0, 0.0, 1),
	]
	_add_swept_chain_colored(st, pts, rx, rx, cols, w, 14, true, false)


static func _add_long_sleeve(st: SurfaceTool, side: float, sec_body: float = 0.0) -> void:
	var b_sh := B_L_SHOULDER if side > 0.0 else B_R_SHOULDER
	var b_ua := B_L_UPPER_ARM if side > 0.0 else B_R_UPPER_ARM
	var b_la := B_L_LOWER_ARM if side > 0.0 else B_R_LOWER_ARM
	var b_ha := B_L_HAND if side > 0.0 else B_R_HAND
	var p_sh := get_bone_global_rest_pos(b_sh)
	var p_ua := get_bone_global_rest_pos(b_ua)
	var p_la := get_bone_global_rest_pos(b_la)
	var p_ha := get_bone_global_rest_pos(b_ha)

	var pts: Array[Vector3] = [
		p_sh.lerp(p_ua, 0.25),
		p_ua,
		p_ua.lerp(p_la, 0.55),
		p_la,
		p_la.lerp(p_ha, 0.72),
		p_la.lerp(p_ha, 0.90),
	]
	var rx: Array[float] = [0.056, 0.054, 0.050, 0.048, 0.046, 0.038]
	var cols: Array[Color] = [
		Color(0.98, sec_body, 0, 1),
		Color(1.00, sec_body, 0, 1),
		Color(1.00, sec_body, 0, 1),
		Color(1.00, sec_body, 0, 1),
		Color(0.98, sec_body, 0, 1),
		Color(0.96, 1.0, 0 if sec_body < 0.5 else 0.5, 1),
	]
	var w: Array[Dictionary] = [
		{B_CHEST: 0.30, b_sh: 0.45, b_ua: 0.25},
		{b_sh: 0.20, b_ua: 0.80},
		{b_ua: 0.88, b_la: 0.12},
		{b_ua: 0.45, b_la: 0.55},
		{b_la: 0.85, b_ha: 0.15},
		{b_la: 0.65, b_ha: 0.35},
	]
	_add_swept_chain_colored(st, pts, rx, rx, cols, w, 14, true, false)


# ─── Modular Bottoms ─────────────────────────────────────────────────────────

static func build_bottom_mesh(style: BottomStyle) -> ArrayMesh:
	var st := _new_st()
	match style:
		BottomStyle.PLEATED_SKIRT:
			_build_skirt(st, 0.46, 0.225, 0.175, 16, true)
		BottomStyle.LONG_SKIRT:
			_build_skirt(st, 0.27, 0.255, 0.205, 12, false)
		BottomStyle.ADVENTURER_SHORTS:
			_build_pants(st, 0.43, true)
		BottomStyle.TAPERED_PANTS:
			_build_pants(st, 0.13, true)
	return _finish_st(st)


static func _build_skirt(
	st: SurfaceTool,
	bottom_y: float,
	bottom_rx: float,
	bottom_rz: float,
	pleats: int,
	short_skirt: bool
) -> void:
	var segs := 48
	var stacks := 8
	var top_y := 0.70
	var top_rx := 0.114
	var top_rz := 0.088

	var grid_pos: Array = []
	var grid_uv: Array = []
	var grid_col: Array = []
	var grid_w: Array = []

	for iy in range(stacks + 1):
		var v := float(iy) / float(stacks) # 0 = hem, 1 = waist
		var y := lerpf(bottom_y, top_y, v)
		var flare := pow(1.0 - v, 0.85)
		var base_rx := lerpf(top_rx, bottom_rx, flare)
		var base_rz := lerpf(top_rz, bottom_rz, flare)

		var row_pos: Array[Vector3] = []
		var row_uv: Array[Vector2] = []
		var row_col: Array[Color] = []
		var row_w: Array[Dictionary] = []

		for ix in range(segs + 1):
			var u := float(ix) / float(segs)
			var theta := u * TAU
			var sin_t := sin(theta)
			var cos_t := cos(theta)

			# Crisp anime pleat flutes increasing toward hem
			var pleat_wave := sin(theta * float(pleats)) * 0.009 * (1.0 - v)
			var rx := base_rx + pleat_wave
			var rz := base_rz + pleat_wave

			var p := Vector3(rx * sin_t, y, rz * cos_t)

			# Waistband & hem trim in secondary_color (COLOR.g)
			var sec := 0.0
			if v > 0.86 or (v > 0.06 and v < 0.16):
				sec = 1.0
			var ao := lerpf(0.92, 1.0, 0.5 + 0.5 * sin(theta * float(pleats)))

			# Skinning: blend smoothly between Hips and Left/Right legs so legs never clip!
			var leg_follow := (1.0 - v) * (0.72 if short_skirt else 0.86)
			var left_ratio := clampf(sin_t * 1.15 * 0.5 + 0.5, 0.0, 1.0)
			var lower_follow := clampf((0.38 - y) / 0.20, 0.0, 0.55) * leg_follow

			var w := {
				B_HIPS: 1.0 - leg_follow,
				B_L_UPPER_LEG: (leg_follow - lower_follow) * left_ratio,
				B_R_UPPER_LEG: (leg_follow - lower_follow) * (1.0 - left_ratio),
				B_L_LOWER_LEG: lower_follow * left_ratio,
				B_R_LOWER_LEG: lower_follow * (1.0 - left_ratio),
			}

			row_pos.append(p)
			row_uv.append(Vector2(u, v))
			row_col.append(Color(ao, sec, 0.0, 1.0))
			row_w.append(w)

		grid_pos.append(row_pos)
		grid_uv.append(row_uv)
		grid_col.append(row_col)
		grid_w.append(row_w)

	_emit_grid(st, grid_pos, grid_uv, grid_col, grid_w, false)


static func _build_pants(st: SurfaceTool, end_y: float, cuffed: bool) -> void:
	# Pelvis / waist block
	var pelvis_rings: Array[Dictionary] = [
		_y_ring(Vector3(0, 0.57, 0.0), 0.126, 0.090, Color(0.92, 0, 0, 1), {B_HIPS: 0.70, B_L_UPPER_LEG: 0.15, B_R_UPPER_LEG: 0.15}),
		_y_ring(Vector3(0, 0.64, 0.0), 0.126, 0.094, Color(0.98, 0, 0, 1), {B_HIPS: 0.92, B_SPINE: 0.08}),
		_y_ring(Vector3(0, 0.69, 0.0), 0.114, 0.086, Color(1.00, 1.0, 0, 1), {B_HIPS: 0.70, B_SPINE: 0.30}),
	]
	_add_loft(st, pelvis_rings, 18, true, true)

	# Left & Right trouser legs
	for side: float in [1.0, -1.0]:
		var b_ul := B_L_UPPER_LEG if side > 0.0 else B_R_UPPER_LEG
		var b_ll := B_L_LOWER_LEG if side > 0.0 else B_R_LOWER_LEG
		var b_ft := B_L_FOOT if side > 0.0 else B_R_FOOT
		var x: float = side * 0.088

		var rings: Array[Dictionary] = []
		var y_vals: Array[float] = [
			end_y,
			end_y + 0.032,
			end_y + 0.036,
			lerpf(end_y, 0.62, 0.35),
			lerpf(end_y, 0.62, 0.60),
			lerpf(end_y, 0.62, 0.82),
			0.62,
		]
		for i in range(y_vals.size()):
			var y: float = y_vals[i]
			var t := clampf((y - end_y) / maxf(0.62 - end_y, 0.05), 0.0, 1.0)
			var z_off := 0.01 * exp(-pow((y - 0.35) / 0.12, 2.0))
			var base_r := lerpf(0.054 if end_y < 0.25 else 0.068, 0.073, t)
			var is_cuff := cuffed and i <= 1
			if is_cuff:
				base_r += 0.005

			var w: Dictionary
			if y > 0.42:
				var hip_m := clampf((y - 0.56) / 0.10, 0.0, 0.45)
				w = {b_ul: 1.0 - hip_m, B_HIPS: hip_m}
			elif y > 0.28:
				var k := clampf((y - 0.28) / 0.14, 0.0, 1.0)
				w = {b_ul: k, b_ll: 1.0 - k}
			else:
				var f := clampf((0.16 - y) / 0.10, 0.0, 0.25)
				w = {b_ll: 1.0 - f, b_ft: f}

			rings.append(_y_ring(
				Vector3(x, y, z_off),
				base_r,
				base_r * 1.02,
				Color(0.98, 1.0 if is_cuff else 0.0, 0.0, 1.0),
				w
			))
		_add_loft(st, rings, 14, false, true)


# ─── Modular Shoes ───────────────────────────────────────────────────────────

static func build_shoes_mesh(style: ShoeStyle) -> ArrayMesh:
	var st := _new_st()
	for side: float in [1.0, -1.0]:
		var b_ll := B_L_LOWER_LEG if side > 0.0 else B_R_LOWER_LEG
		var b_ft := B_L_FOOT if side > 0.0 else B_R_FOOT
		var x: float = side * 0.088

		match style:
			ShoeStyle.ADVENTURER_BOOTS:
				_build_boot_single(st, x, b_ll, b_ft)
			ShoeStyle.SNEAKERS:
				_build_sneaker_single(st, x, b_ll, b_ft)
			ShoeStyle.LOAFERS_SOCKS:
				_build_loafer_sock_single(st, x, b_ll, b_ft)

	return _finish_st(st)


static func _build_boot_single(st: SurfaceTool, x: float, b_ll: int, b_ft: int) -> void:
	# Sturdy stylized adventurer boot with sole, buckle strap & folded top cuff
	var shoe_rings: Array[Dictionary] = [
		_y_ring(Vector3(x, 0.002, 0.032), 0.052, 0.088, Color(0.88, 1.0, 0.0, 1), {b_ft: 1.0}), # Sole
		_y_ring(Vector3(x, 0.026, 0.032), 0.054, 0.090, Color(0.95, 1.0, 0.0, 1), {b_ft: 1.0}), # Sole top
		_y_ring(Vector3(x, 0.032, 0.030), 0.050, 0.084, Color(0.96, 0.0, 0.0, 1), {b_ft: 1.0}),
		_y_ring(Vector3(x, 0.075, 0.014), 0.048, 0.068, Color(1.00, 0.0, 0.0, 1), {b_ft: 0.85, b_ll: 0.15}),
		_y_ring(Vector3(x, 0.105, 0.002), 0.048, 0.052, Color(1.00, 0.0, 1.0, 1), {b_ft: 0.55, b_ll: 0.45}), # Buckle strap!
		_y_ring(Vector3(x, 0.125, 0.002), 0.047, 0.050, Color(0.98, 0.0, 0.0, 1), {b_ft: 0.30, b_ll: 0.70}),
		_y_ring(Vector3(x, 0.205, 0.003), 0.052, 0.054, Color(1.00, 0.0, 0.0, 1), {b_ll: 0.95, b_ft: 0.05}),
		_y_ring(Vector3(x, 0.215, 0.003), 0.058, 0.060, Color(1.00, 1.0, 0.0, 1), {b_ll: 1.0}), # Folded cuff
		_y_ring(Vector3(x, 0.245, 0.004), 0.056, 0.058, Color(1.00, 1.0, 0.0, 1), {b_ll: 1.0}),
	]
	_add_loft(st, shoe_rings, 14, true, true)


static func _build_sneaker_single(st: SurfaceTool, x: float, b_ll: int, b_ft: int) -> void:
	var rings: Array[Dictionary] = [
		_y_ring(Vector3(x, 0.002, 0.034), 0.055, 0.092, Color(0.92, 1.0, 0.0, 1), {b_ft: 1.0}), # Chunky white sole
		_y_ring(Vector3(x, 0.032, 0.034), 0.056, 0.094, Color(1.00, 1.0, 0.0, 1), {b_ft: 1.0}),
		_y_ring(Vector3(x, 0.038, 0.030), 0.052, 0.086, Color(0.98, 0.0, 0.0, 1), {b_ft: 1.0}),
		_y_ring(Vector3(x, 0.078, 0.015), 0.049, 0.068, Color(1.00, 0.0, 1.0, 1), {b_ft: 0.85, b_ll: 0.15}), # Laces accent
		_y_ring(Vector3(x, 0.115, 0.002), 0.048, 0.052, Color(1.00, 0.0, 0.0, 1), {b_ft: 0.55, b_ll: 0.45}),
		_y_ring(Vector3(x, 0.130, 0.002), 0.045, 0.048, Color(0.96, 1.0, 0.0, 1), {b_ft: 0.40, b_ll: 0.60}),
	]
	_add_loft(st, rings, 14, true, true)


static func _build_loafer_sock_single(st: SurfaceTool, x: float, b_ll: int, b_ft: int) -> void:
	# Anime loafer + crew/knee-high sock (secondary_color)
	var rings: Array[Dictionary] = [
		_y_ring(Vector3(x, 0.002, 0.030), 0.049, 0.084, Color(0.88, 0.0, 1.0, 1), {b_ft: 1.0}), # Sole (detail)
		_y_ring(Vector3(x, 0.022, 0.030), 0.050, 0.086, Color(0.96, 0.0, 0.0, 1), {b_ft: 1.0}),
		_y_ring(Vector3(x, 0.068, 0.014), 0.046, 0.064, Color(1.00, 0.0, 0.0, 1), {b_ft: 0.90, b_ll: 0.10}),
		_y_ring(Vector3(x, 0.082, 0.002), 0.041, 0.044, Color(0.98, 1.0, 0.0, 1), {b_ft: 0.70, b_ll: 0.30}), # Sock begins!
		_y_ring(Vector3(x, 0.180, 0.004), 0.046, 0.048, Color(1.00, 1.0, 0.0, 1), {b_ll: 0.90, b_ft: 0.10}),
		_y_ring(Vector3(x, 0.275, 0.006), 0.052, 0.054, Color(1.00, 1.0, 0.0, 1), {b_ll: 1.0}),
	]
	_add_loft(st, rings, 14, true, true)


# ─── Modular Accessories (Hats, Backpacks, Capes, Scarves) ───────────────────

static func build_accessory_mesh(style: AccessoryStyle) -> ArrayMesh:
	if style == AccessoryStyle.NONE:
		return ArrayMesh.new()

	var st := _new_st()
	match style:
		AccessoryStyle.ADVENTURER_BACKPACK:
			_build_acc_backpack(st)
		AccessoryStyle.TRAVELER_CAPE:
			_build_acc_cape(st)
		AccessoryStyle.BERET_HAT:
			_build_acc_beret(st)
		AccessoryStyle.WITCH_HAT:
			_build_acc_witch_hat(st)
		AccessoryStyle.COZY_SCARF:
			_build_acc_scarf(st)
		AccessoryStyle.ROYAL_CROWN_CAPE:
			_build_acc_royal_crown_cape(st)
	return _finish_st(st)


static func _build_acc_backpack(st: SurfaceTool) -> void:
	# Rounded RPG leather pack on back of Chest + top flap + buckle + shoulder straps!
	var pack_rings: Array[Dictionary] = [
		_y_ring(Vector3(0, 0.73, -0.155), 0.115, 0.068, Color(0.88, 0.0, 0.0, 1), {B_CHEST: 0.75, B_SPINE: 0.25}),
		_y_ring(Vector3(0, 0.79, -0.165), 0.125, 0.076, Color(0.96, 0.0, 0.0, 1), {B_CHEST: 0.90, B_SPINE: 0.10}),
		_y_ring(Vector3(0, 0.91, -0.165), 0.122, 0.076, Color(1.00, 0.0, 0.0, 1), {B_CHEST: 1.0}),
		_y_ring(Vector3(0, 0.93, -0.165), 0.126, 0.080, Color(1.00, 1.0, 0.0, 1), {B_CHEST: 1.0}), # Top flap!
		_y_ring(Vector3(0, 0.99, -0.155), 0.105, 0.064, Color(0.98, 1.0, 0.0, 1), {B_CHEST: 1.0}),
	]
	_add_loft(st, pack_rings, 18, true, true)

	# Brass vertical buckle strap on pack back
	for sx: float in [-0.052, 0.052]:
		_add_swept_chain(
			st,
			[Vector3(sx, 0.97, -0.222), Vector3(sx, 0.88, -0.242), Vector3(sx, 0.79, -0.236)],
			[0.012, 0.014, 0.012],
			[0.008, 0.010, 0.008],
			Color(1.0, 0.0, 1.0, 1.0),
			[{B_CHEST: 1.0}, {B_CHEST: 1.0}, {B_CHEST: 1.0}],
			8, true, true
		)

	# Shoulder straps wrapping neatly over left & right shoulders
	for sx: float in [-1.0, 1.0]:
		var x := sx * 0.095
		_add_swept_chain(
			st,
			[
				Vector3(x * 0.85, 0.97, -0.115),
				Vector3(x, 1.045, -0.02),
				Vector3(x * 1.05, 0.98, 0.092),
				Vector3(x * 0.95, 0.83, 0.102),
				Vector3(x * 0.88, 0.78, -0.105),
			],
			[0.016, 0.018, 0.016, 0.015, 0.014],
			[0.010, 0.010, 0.010, 0.010, 0.010],
			Color(0.95, 1.0, 0.0, 1.0),
			[{B_CHEST: 1.0}, {B_CHEST: 1.0}, {B_CHEST: 1.0}, {B_CHEST: 0.8, B_SPINE: 0.2}, {B_CHEST: 0.8, B_SPINE: 0.2}],
			8, true, true
		)


static func _build_acc_cape(st: SurfaceTool) -> void:
	# Heroic / Traveler anime shoulder capelet + front brooch clasp!
	var segs := 28
	var stacks := 7
	var grid_pos: Array = []
	var grid_uv: Array = []
	var grid_col: Array = []
	var grid_w: Array = []

	for iy in range(stacks + 1):
		var v := float(iy) / float(stacks) # 0 = lower cape hem, 1 = neck/shoulder collar
		var row_pos: Array[Vector3] = []
		var row_uv: Array[Vector2] = []
		var row_col: Array[Color] = []
		var row_w: Array[Dictionary] = []

		for ix in range(segs + 1):
			var u := float(ix) / float(segs)
			# Wrap full 360 around neck at top, opening slightly in front below chest!
			var theta := u * TAU - PI # 0 = +Z front, +-PI = -Z back
			var cos_t := cos(theta)
			var sin_t := sin(theta)

			# Front stays shorter (collar mantle y=0.92), back sweeps gracefully down to y=0.55!
			var backness := 0.5 - 0.5 * cos_t
			var low_y := lerpf(0.91, 0.54, pow(backness, 0.75))
			var y := lerpf(low_y, 1.05, v)

			var flare := (1.0 - v)
			var wave := sin(theta * 7.0) * 0.010 * flare * backness
			var rx := lerpf(0.088, 0.245, pow(1.0 - v * 0.82, 0.85)) + wave
			var rz := lerpf(0.076, 0.205, pow(1.0 - v * 0.82, 0.85)) + wave
			var z_shift := -0.045 * flare * backness

			var sec := 1.0 if (v < 0.14 or v > 0.86) else 0.0
			var w: Dictionary
			if y > 0.86:
				w = {B_CHEST: 0.88, B_NECK: 0.12}
			elif y > 0.70:
				w = {B_CHEST: 0.55, B_SPINE: 0.45}
			else:
				w = {B_SPINE: 0.45, B_HIPS: 0.55}

			row_pos.append(Vector3(rx * sin_t, y, rz * cos_t + z_shift))
			row_uv.append(Vector2(u, v))
			row_col.append(Color(lerpf(0.92, 1.0, v), sec, 0.0, 1.0))
			row_w.append(w)

		grid_pos.append(row_pos)
		grid_uv.append(row_uv)
		grid_col.append(row_col)
		grid_w.append(row_w)

	_emit_grid(st, grid_pos, grid_uv, grid_col, grid_w, false)

	# Front gem brooch clasp!
	var brooch_rings: Array[Dictionary] = [
		_y_ring(Vector3(0, 0.96, 0.112), 0.022, 0.014, Color(1.0, 0.0, 1.0, 1), {B_CHEST: 1.0}),
		_y_ring(Vector3(0, 0.99, 0.114), 0.024, 0.015, Color(1.0, 0.0, 1.0, 1), {B_CHEST: 1.0}),
	]
	_add_loft(st, brooch_rings, 10, true, true)


static func _build_acc_beret(st: SurfaceTool) -> void:
	# Cute tilted anime artist/villager beret perched on Head!
	var tilt := Basis(Vector3(0, 0, 1), -0.24) * Basis(Vector3(1, 0, 0), -0.12)
	var base_c := Vector3(0.022, 1.445, -0.012)
	var right_v := (tilt * Vector3.RIGHT).normalized()
	var up_v := (tilt * Vector3.UP).normalized()
	var fwd_v := (tilt * Vector3.BACK).normalized()

	var profiles := [
		{"h": -0.015, "r": 0.142, "sec": 1.0, "det": 0.0},
		{"h": 0.005, "r": 0.146, "sec": 1.0, "det": 0.0},
		{"h": 0.022, "r": 0.192, "sec": 0.0, "det": 0.0},
		{"h": 0.052, "r": 0.205, "sec": 0.0, "det": 0.0},
		{"h": 0.078, "r": 0.155, "sec": 0.0, "det": 0.0},
		{"h": 0.092, "r": 0.032, "sec": 0.0, "det": 0.0},
		{"h": 0.116, "r": 0.009, "sec": 0.0, "det": 1.0}, # Little beret stem!
	]
	var rings: Array[Dictionary] = []
	for p in profiles:
		rings.append({
			"center": base_c + up_v * float(p["h"]),
			"right": right_v,
			"forward": fwd_v,
			"rx": float(p["r"]),
			"rz": float(p["r"]) * 0.96,
			"color": Color(0.98, float(p["sec"]), float(p["det"]), 1.0),
			"weights": {B_HEAD: 1.0},
		})
	_add_loft(st, rings, 22, false, true)


static func _build_acc_witch_hat(st: SurfaceTool) -> void:
	# Wide-brim curved-cone anime witch/mage hat with ribbon band!
	var tilt := Basis(Vector3(1, 0, 0), -0.10) * Basis(Vector3(0, 0, 1), 0.06)
	var base_c := Vector3(0.0, 1.435, -0.010)
	var right_v := (tilt * Vector3.RIGHT).normalized()
	var up_v := (tilt * Vector3.UP).normalized()
	var fwd_v := (tilt * Vector3.BACK).normalized()

	var specs := [
		{"off": Vector3(0, -0.012, 0), "r": 0.305, "sec": 1.0, "det": 0.0}, # Outer brim edge
		{"off": Vector3(0, 0.006, 0), "r": 0.295, "sec": 0.0, "det": 0.0},
		{"off": Vector3(0, 0.020, 0), "r": 0.165, "sec": 0.0, "det": 0.0},
		{"off": Vector3(0, 0.025, 0), "r": 0.158, "sec": 1.0, "det": 0.0}, # Hatband!
		{"off": Vector3(0, 0.058, 0), "r": 0.148, "sec": 1.0, "det": 0.0}, # Hatband!
		{"off": Vector3(0, 0.065, 0), "r": 0.142, "sec": 0.0, "det": 0.0},
		{"off": Vector3(0, 0.155, -0.018), "r": 0.095, "sec": 0.0, "det": 0.0},
		{"off": Vector3(0.018, 0.245, -0.065), "r": 0.048, "sec": 0.0, "det": 0.0},
		{"off": Vector3(0.045, 0.295, -0.135), "r": 0.012, "sec": 0.0, "det": 1.0}, # Curved tip star/bell!
	]
	var rings: Array[Dictionary] = []
	for s in specs:
		var local_off: Vector3 = s["off"]
		rings.append({
			"center": base_c + right_v * local_off.x + up_v * local_off.y + fwd_v * local_off.z,
			"right": right_v,
			"forward": fwd_v,
			"rx": float(s["r"]),
			"rz": float(s["r"]) * 0.96,
			"color": Color(0.98, float(s["sec"]), float(s["det"]), 1.0),
			"weights": {B_HEAD: 1.0},
		})
	_add_loft(st, rings, 24, true, true)


static func _build_acc_scarf(st: SurfaceTool) -> void:
	# Chunky cozy anime wrapped neck scarf + hanging striped tail!
	var wrap_rings: Array[Dictionary] = [
		_y_ring(Vector3(0, 1.015, 0.005), 0.112, 0.098, Color(0.92, 0.0, 0.0, 1), {B_CHEST: 0.70, B_NECK: 0.30}),
		_y_ring(Vector3(0, 1.055, 0.008), 0.122, 0.108, Color(1.00, 0.0, 0.0, 1), {B_CHEST: 0.45, B_NECK: 0.55}),
		_y_ring(Vector3(0, 1.095, 0.006), 0.116, 0.102, Color(1.00, 1.0, 0.0, 1), {B_NECK: 0.75, B_HEAD: 0.25}),
		_y_ring(Vector3(0, 1.120, 0.004), 0.095, 0.085, Color(0.95, 0.0, 0.0, 1), {B_NECK: 0.70, B_HEAD: 0.30}),
	]
	_add_loft(st, wrap_rings, 18, true, true)

	# Hanging scarf tail over front-left chest
	var tail_pts: Array[Vector3] = [
		Vector3(0.042, 1.03, 0.095),
		Vector3(0.052, 0.93, 0.122),
		Vector3(0.058, 0.83, 0.124),
		Vector3(0.055, 0.76, 0.118),
	]
	var tail_cols: Array[Color] = [
		Color(0.96, 0.0, 0.0, 1),
		Color(1.00, 0.0, 0.0, 1),
		Color(1.00, 1.0, 0.0, 1),
		Color(1.00, 0.0, 1.0, 1),
	]
	_add_swept_chain_colored(
		st,
		tail_pts,
		[0.032, 0.038, 0.040, 0.036],
		[0.016, 0.016, 0.015, 0.012],
		tail_cols,
		[{B_CHEST: 1.0}, {B_CHEST: 1.0}, {B_CHEST: 0.75, B_SPINE: 0.25}, {B_CHEST: 0.5, B_SPINE: 0.5}],
		10, true, true
	)


static func _build_acc_royal_crown_cape(st: SurfaceTool) -> void:
	# 1. Golden Royal Crown perched cleanly on Head!
	# Color channels: primary = crimson velvet cap, secondary = white ermine fur, detail = gleaming royal gold!
	var crown_base := Vector3(0.0, 1.430, 0.002)
	var crown_segs := 24
	var crown_stacks := 5
	var c_pos: Array = []
	var c_uv: Array = []
	var c_col: Array = []
	var c_w: Array = []

	for iy in range(crown_stacks + 1):
		var v := float(iy) / float(crown_stacks)
		var row_p: Array[Vector3] = []
		var row_u: Array[Vector2] = []
		var row_c: Array[Color] = []
		var row_w: Array[Dictionary] = []

		for ix in range(crown_segs + 1):
			var u := float(ix) / float(crown_segs)
			var theta := u * TAU
			# 6 regal triangular crown points around the circlet
			var spire := pow(0.5 + 0.5 * cos(theta * 6.0), 1.6)
			var top_h := 0.068 + 0.068 * spire
			var h := lerpf(0.0, top_h, v)
			var flare := lerpf(1.0, 1.15, v)
			var rx := 0.146 * flare
			var rz := 0.142 * flare
			var p := crown_base + Vector3(rx * sin(theta), h, rz * cos(theta))
			var shade := lerpf(0.90, 1.0, v)
			row_p.append(p)
			row_u.append(Vector2(u, v))
			row_c.append(Color(shade, 0.0, 1.0, 1.0)) # Pure gold (detail_color)
			row_w.append({B_HEAD: 1.0})

		c_pos.append(row_p)
		c_uv.append(row_u)
		c_col.append(row_c)
		c_w.append(row_w)

	_emit_grid(st, c_pos, c_uv, c_col, c_w, false)

	# Thick lower gold circlet rim for solid regal silhouette
	var rim_rings: Array[Dictionary] = [
		_y_ring(crown_base + Vector3(0.0, -0.008, 0.0), 0.150, 0.146, Color(0.94, 0.0, 1.0, 1.0), {B_HEAD: 1.0}),
		_y_ring(crown_base + Vector3(0.0, 0.018, 0.0), 0.154, 0.150, Color(1.00, 0.0, 1.0, 1.0), {B_HEAD: 1.0}),
		_y_ring(crown_base + Vector3(0.0, 0.032, 0.0), 0.148, 0.144, Color(0.96, 0.0, 1.0, 1.0), {B_HEAD: 1.0}),
	]
	_add_loft(st, rim_rings, 24, true, true)

	# Plush crimson velvet dome tucked inside the golden crown
	var dome_rings: Array[Dictionary] = [
		_y_ring(crown_base + Vector3(0.0, 0.020, 0.0), 0.136, 0.132, Color(0.90, 0.0, 0.0, 1.0), {B_HEAD: 1.0}),
		_y_ring(crown_base + Vector3(0.0, 0.075, 0.0), 0.132, 0.128, Color(0.98, 0.0, 0.0, 1.0), {B_HEAD: 1.0}),
		_y_ring(crown_base + Vector3(0.0, 0.112, 0.0), 0.088, 0.085, Color(1.00, 0.0, 0.0, 1.0), {B_HEAD: 1.0}),
		_y_ring(crown_base + Vector3(0.0, 0.128, 0.0), 0.022, 0.022, Color(1.00, 0.0, 1.0, 1.0), {B_HEAD: 1.0}),
	]
	_add_loft(st, dome_rings, 18, false, true)

	# Golden pearl finials atop each of the 6 crown points
	for k in range(6):
		var a := float(k) * (TAU / 6.0)
		var tip_c := crown_base + Vector3(0.168 * sin(a), 0.140, 0.164 * cos(a))
		var orb_rings: Array[Dictionary] = [
			_y_ring(tip_c + Vector3(0.0, -0.012, 0.0), 0.011, 0.011, Color(0.94, 0.0, 1.0, 1.0), {B_HEAD: 1.0}),
			_y_ring(tip_c, 0.016, 0.016, Color(1.00, 0.0, 1.0, 1.0), {B_HEAD: 1.0}),
			_y_ring(tip_c + Vector3(0.0, 0.012, 0.0), 0.010, 0.010, Color(1.00, 0.0, 1.0, 1.0), {B_HEAD: 1.0}),
		]
		_add_loft(st, orb_rings, 8, true, true)

	# Crimson ruby jewel centered on the front of the crown band
	var gem_c := crown_base + Vector3(0.0, 0.022, 0.156)
	var gem_rings: Array[Dictionary] = [
		_y_ring(gem_c + Vector3(0.0, -0.014, 0.0), 0.016, 0.010, Color(0.92, 0.0, 0.0, 1.0), {B_HEAD: 1.0}),
		_y_ring(gem_c, 0.022, 0.013, Color(1.00, 0.0, 0.0, 1.0), {B_HEAD: 1.0}),
		_y_ring(gem_c + Vector3(0.0, 0.014, 0.0), 0.015, 0.009, Color(1.00, 0.0, 0.0, 1.0), {B_HEAD: 1.0}),
	]
	_add_loft(st, gem_rings, 8, true, true)

	# 2. Long Royal Crimson Mantle / Cape with Plush White Ermine Fur Collar & Hem!
	var segs := 30
	var stacks := 9
	var grid_pos: Array = []
	var grid_uv: Array = []
	var grid_col: Array = []
	var grid_w: Array = []

	for iy in range(stacks + 1):
		var v := float(iy) / float(stacks) # 0 = lower cape hem, 1 = shoulder/collar
		var row_pos: Array[Vector3] = []
		var row_uv: Array[Vector2] = []
		var row_col: Array[Color] = []
		var row_w: Array[Dictionary] = []

		for ix in range(segs + 1):
			var u := float(ix) / float(segs)
			var theta := u * TAU - PI # 0 = +Z front, +-PI = -Z back
			var cos_t := cos(theta)
			var sin_t := sin(theta)

			var backness := 0.5 - 0.5 * cos_t
			# Front opens cleanly at the chest to show the beard & robe; back sweeps grandly down to y = 0.24!
			var low_y := lerpf(0.96, 0.24, pow(backness, 0.65))
			var y := lerpf(low_y, 1.065, v)

			var flare := (1.0 - v)
			var wave := sin(theta * 8.0) * 0.014 * flare * backness
			var rx := lerpf(0.118, 0.305, pow(1.0 - v * 0.78, 0.85)) + wave
			var rz := lerpf(0.098, 0.245, pow(1.0 - v * 0.78, 0.85)) + wave
			var z_shift := -0.068 * flare * backness

			# Plush white ermine trim at both top mantle and bottom hem
			var is_ermine := (v < 0.14 or v > 0.84)
			var sec := 1.0 if is_ermine else 0.0
			var w: Dictionary
			if y > 0.86:
				w = {B_CHEST: 0.88, B_NECK: 0.12}
			elif y > 0.66:
				w = {B_CHEST: 0.55, B_SPINE: 0.45}
			else:
				w = {B_SPINE: 0.35, B_HIPS: 0.65}

			row_pos.append(Vector3(rx * sin_t, y, rz * cos_t + z_shift))
			row_uv.append(Vector2(u, v))
			row_col.append(Color(lerpf(0.92, 1.0, v), sec, 0.0, 1.0))
			row_w.append(w)

		grid_pos.append(row_pos)
		grid_uv.append(row_uv)
		grid_col.append(row_col)
		grid_w.append(row_w)

	_emit_grid(st, grid_pos, grid_uv, grid_col, grid_w, false)

	# Plush puffy white ermine fur shoulder collar ring!
	var fur_rings: Array[Dictionary] = [
		_y_ring(Vector3(0.0, 0.995, -0.008), 0.188, 0.140, Color(0.94, 1.0, 0.0, 1.0), {B_CHEST: 0.90, B_NECK: 0.10}),
		_y_ring(Vector3(0.0, 1.035, -0.008), 0.202, 0.150, Color(1.00, 1.0, 0.0, 1.0), {B_CHEST: 0.80, B_NECK: 0.20}),
		_y_ring(Vector3(0.0, 1.072, -0.006), 0.172, 0.132, Color(0.98, 1.0, 0.0, 1.0), {B_CHEST: 0.65, B_NECK: 0.35}),
		_y_ring(Vector3(0.0, 1.090, -0.004), 0.118, 0.098, Color(0.94, 1.0, 0.0, 1.0), {B_NECK: 0.60, B_CHEST: 0.40}),
	]
	_add_loft(st, fur_rings, 22, true, true)

	# Twin golden shoulder clasps + draped golden royal chain across the collar
	for sx: float in [-1.0, 1.0]:
		var clasp_c := Vector3(sx * 0.108, 1.010, 0.118)
		var clasp_rings: Array[Dictionary] = [
			_y_ring(clasp_c + Vector3(0.0, -0.015, 0.0), 0.022, 0.016, Color(0.95, 0.0, 1.0, 1.0), {B_CHEST: 1.0}),
			_y_ring(clasp_c + Vector3(0.0, 0.015, 0.0), 0.022, 0.016, Color(1.00, 0.0, 1.0, 1.0), {B_CHEST: 1.0}),
		]
		_add_loft(st, clasp_rings, 10, true, true)

	_add_swept_chain(
		st,
		[
			Vector3(-0.102, 1.010, 0.122),
			Vector3(-0.048, 0.982, 0.134),
			Vector3(0.0, 0.974, 0.138),
			Vector3(0.048, 0.982, 0.134),
			Vector3(0.102, 1.010, 0.122),
		],
		[0.010, 0.010, 0.011, 0.010, 0.010],
		[0.008, 0.008, 0.009, 0.008, 0.008],
		Color(1.0, 0.0, 1.0, 1.0),
		[{B_CHEST: 1.0}, {B_CHEST: 1.0}, {B_CHEST: 1.0}, {B_CHEST: 1.0}, {B_CHEST: 1.0}],
		8, true, true,
	)


# ─── Low-Level Loft / Sweep / Skinning Geometry Helpers ──────────────────────

static func _new_st() -> SurfaceTool:
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	return st


static func _finish_st(st: SurfaceTool) -> ArrayMesh:
	st.generate_normals()
	return st.commit()


static func _y_ring(center: Vector3, rx: float, rz: float, color: Color, weights: Dictionary) -> Dictionary:
	return {
		"center": center,
		"right": Vector3.RIGHT,
		"forward": Vector3.BACK, # (0, 0, 1) -> +Z!
		"rx": rx,
		"rz": rz,
		"color": color,
		"weights": weights,
	}


static func _add_swept_chain(
	st: SurfaceTool,
	pts: Array[Vector3],
	rx_arr: Array[float],
	rz_arr: Array[float],
	col: Color,
	weights_arr: Array[Dictionary],
	segs: int,
	cap_start: bool,
	cap_end: bool
) -> void:
	var cols: Array[Color] = []
	for _i in range(pts.size()):
		cols.append(col)
	_add_swept_chain_colored(st, pts, rx_arr, rz_arr, cols, weights_arr, segs, cap_start, cap_end)


static func _add_swept_chain_gradient(
	st: SurfaceTool,
	pts: Array[Vector3],
	rx_arr: Array[float],
	rz_arr: Array[float],
	weights_arr: Array[Dictionary],
	segs: int,
	tip_secondary: float
) -> void:
	var cols: Array[Color] = []
	var n := maxf(float(pts.size() - 1), 1.0)
	for i in range(pts.size()):
		var t := float(i) / n
		var ao := lerpf(0.84, 1.0, sin(t * PI * 0.75 + 0.2))
		var sec := smoothstep(0.55, 1.0, t) * tip_secondary
		cols.append(Color(ao, sec, 0.0, 1.0))
	_add_swept_chain_colored(st, pts, rx_arr, rz_arr, cols, weights_arr, segs, true, true)


static func _add_swept_chain_colored(
	st: SurfaceTool,
	pts: Array[Vector3],
	rx_arr: Array[float],
	rz_arr: Array[float],
	cols: Array[Color],
	weights_arr: Array[Dictionary],
	segs: int,
	cap_start: bool,
	cap_end: bool
) -> void:
	var rings: Array[Dictionary] = []
	var prev_forward := Vector3(0, 0, 1)

	for i in range(pts.size()):
		var tangent: Vector3
		if i == 0:
			tangent = (pts[1] - pts[0]).normalized()
		elif i == pts.size() - 1:
			tangent = (pts[i] - pts[i - 1]).normalized()
		else:
			tangent = (pts[i + 1] - pts[i - 1]).normalized()

		var fwd := (prev_forward - tangent * prev_forward.dot(tangent))
		if fwd.length_squared() < 0.0001:
			fwd = Vector3.UP.cross(tangent)
			if fwd.length_squared() < 0.0001:
				fwd = Vector3.RIGHT.cross(tangent)
		fwd = fwd.normalized()
		prev_forward = fwd
		# Ensure right, tangent, fwd has positive determinant (+1) matching (RIGHT, UP, BACK)
		var right := tangent.cross(fwd).normalized()

		rings.append({
			"center": pts[i],
			"right": right,
			"forward": fwd,
			"rx": rx_arr[i],
			"rz": rz_arr[i],
			"color": cols[i],
			"weights": weights_arr[i],
		})

	_add_loft(st, rings, segs, cap_start, cap_end)


static func _add_loft(
	st: SurfaceTool,
	rings: Array[Dictionary],
	segs: int,
	cap_start: bool,
	cap_end: bool
) -> void:
	if rings.size() < 2:
		return

	# Check orientation of ring progression relative to ring plane normal (right x forward)
	var d_axis: Vector3 = rings[rings.size() - 1]["center"] - rings[0]["center"]
	var r0_right: Vector3 = rings[0]["right"]
	var r0_fwd: Vector3 = rings[0]["forward"]
	# For _y_ring: right = +X, fwd = +Z => fwd.cross(right) = +Y!
	var up_ref := r0_fwd.cross(r0_right)
	var flip_winding := d_axis.dot(up_ref) < 0.0

	var grid_pos: Array = []
	var grid_uv: Array = []
	var grid_col: Array = []
	var grid_w: Array = []

	for ir in range(rings.size()):
		var r: Dictionary = rings[ir]
		var v := float(ir) / float(rings.size() - 1)
		var c: Vector3 = r["center"]
		var right: Vector3 = r["right"]
		var fwd: Vector3 = r["forward"]
		var rx: float = r["rx"]
		var rz: float = r["rz"]
		var col: Color = r["color"]
		var w: Dictionary = r["weights"]

		var row_pos: Array[Vector3] = []
		var row_uv: Array[Vector2] = []
		var row_col: Array[Color] = []
		var row_w: Array[Dictionary] = []

		for iseg in range(segs + 1):
			var u := float(iseg) / float(segs)
			var theta := u * TAU
			var p := c + right * (rx * sin(theta)) + fwd * (rz * cos(theta))
			row_pos.append(p)
			row_uv.append(Vector2(u, v))
			row_col.append(col)
			row_w.append(w)

		grid_pos.append(row_pos)
		grid_uv.append(row_uv)
		grid_col.append(row_col)
		grid_w.append(row_w)

	_emit_grid(st, grid_pos, grid_uv, grid_col, grid_w, flip_winding)

	if cap_start:
		_emit_cap(st, grid_pos[0], rings[0]["center"], rings[0]["color"], rings[0]["weights"], not flip_winding)
	if cap_end:
		var last := rings.size() - 1
		_emit_cap(st, grid_pos[last], rings[last]["center"], rings[last]["color"], rings[last]["weights"], flip_winding)


static func _emit_grid(
	st: SurfaceTool,
	grid_pos: Array,
	grid_uv: Array,
	grid_col: Array,
	grid_w: Array,
	flip: bool
) -> void:
	var rows := grid_pos.size() - 1
	var cols: int = grid_pos[0].size() - 1

	for iy in range(rows):
		for ix in range(cols):
			var p00: Vector3 = grid_pos[iy][ix]
			var p10: Vector3 = grid_pos[iy][ix + 1]
			var p01: Vector3 = grid_pos[iy + 1][ix]
			var p11: Vector3 = grid_pos[iy + 1][ix + 1]

			var uv00: Vector2 = grid_uv[iy][ix]
			var uv10: Vector2 = grid_uv[iy][ix + 1]
			var uv01: Vector2 = grid_uv[iy + 1][ix]
			var uv11: Vector2 = grid_uv[iy + 1][ix + 1]

			var c00: Color = grid_col[iy][ix]
			var c10: Color = grid_col[iy][ix + 1]
			var c01: Color = grid_col[iy + 1][ix]
			var c11: Color = grid_col[iy + 1][ix + 1]

			var w00: Dictionary = grid_w[iy][ix]
			var w10: Dictionary = grid_w[iy][ix + 1]
			var w01: Dictionary = grid_w[iy + 1][ix]
			var w11: Dictionary = grid_w[iy + 1][ix + 1]

			# Godot clockwise front-face winding when viewed from outside (+Z at theta=0, +X at theta=PI/2, +Y increasing iy):
			# p00 = (0, 0), p01 = (0, 1), p10 = (1, 0) -> clockwise!
			if not flip:
				_put_vert(st, p00, uv00, c00, w00)
				_put_vert(st, p01, uv01, c01, w01)
				_put_vert(st, p11, uv11, c11, w11)

				_put_vert(st, p00, uv00, c00, w00)
				_put_vert(st, p11, uv11, c11, w11)
				_put_vert(st, p10, uv10, c10, w10)
			else:
				_put_vert(st, p00, uv00, c00, w00)
				_put_vert(st, p11, uv11, c11, w11)
				_put_vert(st, p01, uv01, c01, w01)

				_put_vert(st, p00, uv00, c00, w00)
				_put_vert(st, p10, uv10, c10, w10)
				_put_vert(st, p11, uv11, c11, w11)


static func _emit_cap(
	st: SurfaceTool,
	ring_pts: Array,
	center: Vector3,
	col: Color,
	weights: Dictionary,
	reverse: bool
) -> void:
	var n := ring_pts.size() - 1
	for i in range(n):
		var a: Vector3 = ring_pts[i]
		var b: Vector3 = ring_pts[i + 1]
		if not reverse:
			_put_vert(st, center, Vector2(0.5, 0.5), col, weights)
			_put_vert(st, a, Vector2(0.5, 0.5), col, weights)
			_put_vert(st, b, Vector2(0.5, 0.5), col, weights)
		else:
			_put_vert(st, center, Vector2(0.5, 0.5), col, weights)
			_put_vert(st, b, Vector2(0.5, 0.5), col, weights)
			_put_vert(st, a, Vector2(0.5, 0.5), col, weights)


static func _put_vert(
	st: SurfaceTool,
	pos: Vector3,
	uv: Vector2,
	col: Color,
	weights_dict: Dictionary
) -> void:
	# Pack up to 4 normalized bone weights
	var pairs: Array = []
	for b in weights_dict.keys():
		var w_val: float = float(weights_dict[b])
		if w_val > 0.0001:
			pairs.append([int(b), w_val])
	pairs.sort_custom(func(a, b): return a[1] > b[1])

	var bones := PackedInt32Array([0, 0, 0, 0])
	var weights := PackedFloat32Array([0.0, 0.0, 0.0, 0.0])
	var sum_w := 0.0
	var count := mini(pairs.size(), 4)
	for i in range(count):
		bones[i] = pairs[i][0]
		weights[i] = pairs[i][1]
		sum_w += pairs[i][1]
	if sum_w > 0.0001:
		for i in range(count):
			weights[i] /= sum_w
	else:
		bones[0] = B_ROOT
		weights[0] = 1.0

	st.set_uv(uv)
	st.set_color(col)
	st.set_bones(bones)
	st.set_weights(weights)
	st.add_vertex(pos)
