extends Node3D
## Puka the cat: a skinned flat-faceted mesh on a bone skeleton, animated fully procedurally
## (spring-smoothed channels + two-bone leg IK). Port of the three.js rig by the original author.
## Cat space: +Y up, -Z forward, +X her right, metres. Call update(dt, state) every frame.
##
## state: { speed (m/s), yawRate (rad/s), vy, grounded, mode: stand|sit|lie|sleep, crouch 0..1,
##          look: [yaw, pitch] (optional), swim (optional), pupil / lid / tilt (optional) }

const MESH_PATH := "res://characters/puka/puka_skin.res"
const SHADER_PATH := "res://characters/puka/puka_skin.gdshader"

# ---- skeleton dimensions -------------------------------------------------------------------------
const BODY_Y := 0.345
const FA := 0.13
const FB := 0.16
const HA := 0.135
const HB := 0.14
const HOCK := 0.095
const HOCK_LEAN := 0.2
const W := 0.04
const SHOULDER := Vector3(0.058, -0.035, -0.17)
const HIP := Vector3(0.058, -0.02, 0.16)
const TAIL_SEG := 0.075

# ---- channel indices ---------------------------------------------------------------------------
const BY := 0
const BZ := 1
const PITCH := 2
const ROLL := 3
const CHEST := 4
const REAR := 5
const HP := 6
const HY := 7
const HR := 8
const JAW := 9
const EAR_L := 10
const EAR_R := 11
const EYE := 12
const PUPIL := 13
const MOVE := 14
const AIR := 15
const GALLOP := 16
const CYAW := 17
const FLAT := 18
const FEET := 19
const TP := 31
const TY := 37
const N := 43
const LF := 0
const RF := 1
const LH := 2
const RH := 3

const EA := 0.027
const EB := 0.0235

var REST_FEET: Array[Vector3] = [
	Vector3(-0.064, W, -0.125), Vector3(0.064, W, -0.125),
	Vector3(-0.064, W, 0.19), Vector3(0.064, W, 0.19)]
var POSES: Dictionary = {}
var AIRPOSE: Dictionary = {}

var skel: Skeleton3D
var bone_idx: Dictionary = {}
var bone_pos: Dictionary = {}
var legs: Array = []
var eyes: Array[Node3D] = []
var mouth: Node3D
var skin_mat: ShaderMaterial
var chest_i: int
var rear_i: int

# animation state (members, so nothing aliases)
var c := PackedFloat32Array()   # current
var vl := PackedFloat32Array()  # velocity
var g := PackedFloat32Array()   # target
var st := PackedFloat32Array()  # spring smoothing time
var t := 0.0
var phase := 0.0
var freq := 2.0
var cur_mode := "stand"
var calm := false
var timers := {"meow": -1.0, "swat": -1.0, "shake": -1.0, "stretch": -1.0, "groom": -1.0}
var blink_at := 1.5
var blink := -1.0
var look_at := 2.0
var look := [0.0, 0.0]
var twitch_at := 3.0
var twitch := [-1.0, -1.0]
var foot: Array[Vector3] = [Vector3.ZERO, Vector3.ZERO, Vector3.ZERO, Vector3.ZERO]
var big_pupil := false
var _last_state: Dictionary = {"speed": 0.0, "yawRate": 0.0}


func _ready() -> void:
	_make_poses()
	_build_skeleton()
	_build_skin()
	_build_face()
	c.resize(N); vl.resize(N); g.resize(N); st.resize(N)
	st.fill(0.12)
	var s0 := {"speed": 0.0, "yawRate": 0.0, "vy": 0.0, "grounded": true, "mode": "stand", "crouch": 0.0}
	_targets(s0, 0.0)
	c = g.duplicate()
	_apply(s0)


# ---- one-shot actions ---------------------------------------------------------------------------
func meow() -> void:
	if timers.meow < 0.0: timers.meow = 0.0
func swat() -> void:
	if timers.swat < 0.0: timers.swat = 0.0
func shake() -> void:
	timers.shake = 0.0
func stretch() -> void:
	if timers.stretch < 0.0: timers.stretch = 0.0
func groom() -> void:
	if timers.groom < 0.0: timers.groom = 0.0
func land(strength: float = 1.0) -> void:
	vl[BY] -= 1.5 * strength
	vl[PITCH] -= 1.2 * strength
func set_coat_colors(coat: Color, marking: Color) -> void:
	if skin_mat:
		skin_mat.set_shader_parameter("coat_color", coat)
		skin_mat.set_shader_parameter("marking_color", marking)
func is_busy() -> bool:
	return timers.stretch >= 0.0 or timers.groom >= 0.0


func update(dt: float, s: Dictionary) -> void:
	t += dt
	var dur := {"meow": 0.8, "swat": 0.45, "shake": 0.9, "stretch": 1.3, "groom": 2.8}
	for k in timers:
		if timers[k] >= 0.0:
			timers[k] += dt
			if timers[k] > dur[k]: timers[k] = -1.0
	if s.get("mode", "stand") != "sit": timers.groom = -1.0
	_targets(s, dt)
	# critically damped springs on every channel
	for i in N:
		var om := 2.0 / st[i]
		var x := om * dt
		var e := 1.0 / (1.0 + x + 0.48 * x * x + 0.235 * x * x * x)
		var ch := c[i] - g[i]
		var tmp := (vl[i] + om * ch) * dt
		vl[i] = (vl[i] - om * tmp) * e
		c[i] = g[i] + (ch + tmp) * e
	_apply(s)


# ======================================================================================================
#  construction
# ======================================================================================================
func _make_poses() -> void:
	POSES = {
		"stand": {"by": BODY_Y, "bz": 0.0, "pitch": 0.0, "chest": 0.0, "rear": 0.0, "hp": 0.05, "feet": REST_FEET,
			"tp": [-0.75, -0.25, -0.1, 0.0, 0.12, 0.22], "ty": [0.0, 0.0, 0.0, 0.0, 0.0, 0.0]},
		"sit": {"by": 0.255, "bz": 0.03, "pitch": 0.6, "chest": 0.1, "rear": 0.0, "hp": -0.6,
			"feet": [Vector3(-0.06, W, -0.105), Vector3(0.06, W, -0.105), Vector3(-0.105, W, 0.06), Vector3(0.105, W, 0.06)],
			"tp": [-0.1, -0.5, 0.0, 0.0, 0.0, 0.0], "ty": [0.35, 0.5, 0.55, 0.5, 0.45, 0.4]},
		"lie": {"by": 0.15, "bz": 0.0, "pitch": 0.18, "chest": 0.0, "rear": -0.05, "hp": -0.12,
			"feet": [Vector3(-0.07, W, -0.205), Vector3(0.07, W, -0.205), Vector3(-0.115, W, 0.085), Vector3(0.115, W, 0.085)],
			"tp": [0.4, -0.5, 0.0, 0.0, 0.0, 0.0], "ty": [0.3, 0.45, 0.5, 0.5, 0.45, 0.35]},
	}
	var sl: Dictionary = POSES["lie"].duplicate()
	sl["by"] = 0.14; sl["pitch"] = 0.1; sl["hp"] = -0.7
	POSES["sleep"] = sl
	AIRPOSE = {
		"up": {"pitch": 0.5, "feet": [Vector3(-0.06, 0.15, -0.36), Vector3(0.06, 0.15, -0.36), Vector3(-0.07, -0.02, 0.44), Vector3(0.07, -0.02, 0.44)]},
		"top": {"pitch": 0.0, "feet": [Vector3(-0.06, 0.13, -0.24), Vector3(0.06, 0.13, -0.24), Vector3(-0.07, 0.12, 0.16), Vector3(0.07, 0.12, 0.16)]},
		"down": {"pitch": -0.4, "feet": [Vector3(-0.065, -0.03, -0.33), Vector3(0.065, -0.03, -0.33), Vector3(-0.07, 0.1, 0.26), Vector3(0.07, 0.1, 0.26)]},
	}


func _bone_defs() -> Array:
	var b: Array = []
	b.append(["body", "", Vector3(0, BODY_Y, 0)])
	b.append(["chest", "body", Vector3.ZERO])
	b.append(["rear", "body", Vector3.ZERO])
	b.append(["head", "chest", Vector3(0, 0.065, -0.205)])
	b.append(["earL", "head", Vector3(-0.052, 0.1, -0.064)])
	b.append(["earR", "head", Vector3(0.052, 0.1, -0.064)])
	b.append(["jaw", "head", Vector3(0, 0.008, -0.11)])
	for n in ["L", "R"]:
		var sg := 1.0 if n == "R" else -1.0
		b.append(["fu" + n, "chest", Vector3(sg * SHOULDER.x, SHOULDER.y, SHOULDER.z)])
		b.append(["fl" + n, "fu" + n, Vector3(0, -FA, 0)])
		b.append(["fp" + n, "fl" + n, Vector3(0, -FB, 0)])
		b.append(["hu" + n, "rear", Vector3(sg * HIP.x, HIP.y, HIP.z)])
		b.append(["hl" + n, "hu" + n, Vector3(0, -HA, 0)])
		b.append(["hk" + n, "hl" + n, Vector3(0, -HB, 0)])
		b.append(["hp" + n, "hk" + n, Vector3(0, -HOCK, 0)])
	b.append(["tail0", "rear", Vector3(0, 0.03, 0.238)])
	for i in range(1, 6):
		b.append(["tail" + str(i), "tail" + str(i - 1), Vector3(0, 0, TAIL_SEG)])
	return b


func _build_skeleton() -> void:
	skel = Skeleton3D.new()
	skel.name = "Skeleton"
	add_child(skel)
	var defs := _bone_defs()
	for d in defs:
		var i := skel.add_bone(d[0])
		bone_idx[d[0]] = i
		bone_pos[d[0]] = d[2]
		if d[1] != "":
			skel.set_bone_parent(i, bone_idx[d[1]])
		skel.set_bone_rest(i, Transform3D(Basis(), d[2]))
		skel.set_bone_pose_position(i, d[2])
	chest_i = bone_idx["chest"]
	rear_i = bone_idx["rear"]
	for n in ["L", "R"]:
		legs.append({"front": true, "a": FA, "b": FB, "up": bone_idx["fu" + n], "lo": bone_idx["fl" + n],
			"hock": -1, "paw": bone_idx["fp" + n], "pawPitch": 0.0, "parent": chest_i})
	for n in ["L", "R"]:
		legs.append({"front": false, "a": HA, "b": HB, "up": bone_idx["hu" + n], "lo": bone_idx["hl" + n],
			"hock": bone_idx["hk" + n], "paw": bone_idx["hp" + n], "pawPitch": 0.0, "parent": rear_i})


func _build_skin() -> void:
	# the skin was modelled around the standing skeleton, so stand her up before binding it
	for i in 4:
		_ik(legs[i], REST_FEET[i], 0.0, 0.0)
	var skin := Skin.new()
	for i in skel.get_bone_count():
		skin.add_named_bind(skel.get_bone_name(i), skel.get_bone_global_pose(i).affine_inverse())
	var mat := ShaderMaterial.new()
	mat.shader = load(SHADER_PATH)
	skin_mat = mat
	var mi := MeshInstance3D.new()
	mi.name = "Body"
	mi.mesh = load(MESH_PATH)
	mi.skin = skin
	mi.set_surface_override_material(0, mat)
	mi.extra_cull_margin = 2.0
	skel.add_child(mi)
	mi.skeleton = NodePath("..")


# ---- face: flat paper-cut eyes, mouth and whiskers on the head joint ------------------------------
func _poly(pts: Array) -> ArrayMesh:
	var v := PackedVector3Array()
	var nrm := PackedVector3Array()
	for i in range(1, pts.size() - 1):
		for p in [pts[0], pts[i], pts[i + 1]]:
			v.append(Vector3(p.x, p.y, 0.0))
			nrm.append(Vector3(0, 0, 1))
	var arr := []
	arr.resize(Mesh.ARRAY_MAX)
	arr[Mesh.ARRAY_VERTEX] = v
	arr[Mesh.ARRAY_NORMAL] = nrm
	var m := ArrayMesh.new()
	m.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arr)
	return m


func _ring(n: int, rx: float, ry: float) -> Array:
	var out := []
	for i in n:
		var a := float(i) / n * TAU
		out.append(Vector2(cos(a) * rx, sin(a) * ry))
	return out


func _eye_shape(s: float, k: float = 1.0) -> Array:
	var raw := [[-1, -0.06], [-0.74, 0.6], [-0.22, 0.98], [0.4, 0.95], [0.86, 0.58], [1, 0.1], [0.8, -0.54], [0.28, -0.96], [-0.38, -0.92], [-0.84, -0.54]]
	var out := []
	for p in raw:
		out.append(Vector2(s * p[0] * k * EA, p[1] * k * EB))
	return out


func _flat_mat(color: Color, emission: Color = Color.BLACK) -> StandardMaterial3D:
	var m := StandardMaterial3D.new()
	m.albedo_color = color
	m.cull_mode = BaseMaterial3D.CULL_DISABLED
	m.roughness = 1.0
	m.metallic_specular = 0.0
	if emission != Color.BLACK:
		m.emission_enabled = true
		m.emission = emission
	return m


func _unshaded_mat(color: Color) -> StandardMaterial3D:
	var m := StandardMaterial3D.new()
	m.albedo_color = color
	m.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	m.cull_mode = BaseMaterial3D.CULL_DISABLED
	return m


func _add_mesh(mesh: Mesh, mat: Material, parent: Node3D, z: float = 0.0) -> MeshInstance3D:
	var mi := MeshInstance3D.new()
	mi.mesh = mesh
	mi.material_override = mat
	mi.position.z = z
	mi.extra_cull_margin = 1.0
	parent.add_child(mi)
	return mi


func _frame(p: Vector3, nrm: Vector3, lift: float, parent: Node3D) -> Node3D:
	# a frame lying on the facet: local -Z points out of the face, X stays level
	var n := nrm.normalized()
	var z := -n
	var x := Vector3.UP.cross(z).normalized()
	var y := z.cross(x)
	var f := Node3D.new()
	f.transform = Transform3D(Basis(x, y, z), p + n * lift)
	parent.add_child(f)
	return f


func _build_face() -> void:
	var att := BoneAttachment3D.new()
	att.name = "HeadAttachment"
	att.bone_name = "head"
	skel.add_child(att)

	var m_rim := _flat_mat(Color(0.071, 0.071, 0.086))
	var m_iris := _flat_mat(Color(0.8, 0.85, 0.31), Color(0.29, 0.30, 0.08))
	var m_pupil := _unshaded_mat(Color(0.043, 0.043, 0.059))
	var m_glint := _unshaded_mat(Color.WHITE)
	var m_mouth := _flat_mat(Color(0.49, 0.165, 0.235))
	var m_tongue := _flat_mat(Color(0.91, 0.54, 0.6))
	var m_fang := _flat_mat(Color(0.98, 0.97, 0.94))
	var m_whisker := _unshaded_mat(Color(0.957, 0.945, 0.91))

	var pupil_mesh := _poly(_ring(10, 0.0118, 0.0185))
	var glint1 := _poly([Vector2(-0.0035, 0.0035), Vector2(0.0035, 0.0035), Vector2(0.0035, -0.0035), Vector2(-0.0035, -0.0035)])
	var glint2 := _poly([Vector2(-0.0016, 0.0016), Vector2(0.0016, 0.0016), Vector2(0.0016, -0.0016), Vector2(-0.0016, -0.0016)])

	for side in [-1.0, 1.0]:
		var e := _frame(Vector3(side * 0.05, 0.067, -0.13990109890109895),
			Vector3(side * 0.4007621728818844, 0.09017148889842398, -0.911733943306287), 0.0012, att)
		_add_mesh(_poly(_eye_shape(side, 1.13)), m_rim, e, 0.0004)
		_add_mesh(_poly(_eye_shape(side)), m_iris, e)
		var pupil := Node3D.new()
		pupil.position = Vector3(-side * 0.0045, 0.0005, -0.0004)  # a little toward the nose, so she looks ahead
		e.add_child(pupil)
		_add_mesh(pupil_mesh, m_pupil, pupil)
		var g1 := _add_mesh(glint1, m_glint, e, -0.0008)
		var g2 := _add_mesh(glint2, m_glint, e, -0.0008)
		g1.position.x = -side * 0.0045 - 0.0065; g1.position.y = 0.0085
		g2.position.x = -side * 0.0045 + 0.006; g2.position.y = -0.007
		e.set_meta("pupil", pupil)
		eyes.append(e)

	mouth = _frame(Vector3(0, 0.005, -0.158), Vector3(0, 0, -1), 0.0, att)
	_add_mesh(_poly([Vector2(-0.016, 0), Vector2(0.016, 0), Vector2(0.013, -0.7), Vector2(0.006, -1), Vector2(-0.006, -1), Vector2(-0.013, -0.7)]), m_mouth, mouth)
	_add_mesh(_poly([Vector2(-0.008, -0.5), Vector2(0.008, -0.5), Vector2(0.007, -0.86), Vector2(0, -1), Vector2(-0.007, -0.86)]), m_tongue, mouth, -0.0005)
	for sg in [-1.0, 1.0]:
		_add_mesh(_poly([Vector2(sg * 0.0075, 0), Vector2(sg * 0.0125, 0), Vector2(sg * 0.01, -0.5)]), m_fang, mouth, -0.0008)

	var whisker := CylinderMesh.new()
	whisker.top_radius = 0.0011
	whisker.bottom_radius = 0.0004
	whisker.height = 0.11
	whisker.radial_segments = 5
	whisker.rings = 1
	for side in [-1.0, 1.0]:
		for wp in [[0.22, 0.2], [0.03, 0.3], [-0.17, 0.22]]:
			var up: float = wp[0]
			var back: float = wp[1]
			var w := Node3D.new()
			w.position = Vector3(side * 0.04, 0.022 + up * 0.02, -0.156)
			w.basis = Basis.from_euler(Vector3(0, (0.0 if side > 0.0 else PI) - side * back, side * up), EULER_ORDER_YZX)
			att.add_child(w)
			var mi := MeshInstance3D.new()
			mi.mesh = whisker
			mi.material_override = m_whisker
			mi.transform = Transform3D(Basis(Vector3(0, 0, 1), PI / 2.0), Vector3(0.055, 0, 0))
			mi.extra_cull_margin = 1.0
			w.add_child(mi)


# ======================================================================================================
#  helpers
# ======================================================================================================
static func sstep(a: float, b: float, v: float) -> float:
	var x := clampf((v - a) / (b - a), 0.0, 1.0)
	return x * x * (3.0 - 2.0 * x)


static func frac(v: float) -> float:
	return v - floorf(v)


## Two-bone IK in the leg's own plane. Returns Vector3(roll, th1, th2).
static func solve_leg(front: bool, a: float, b: float, vx: float, vy: float, vz: float) -> Vector3:
	var roll := clampf(atan2(vx, maxf(0.05, -vy)), -0.6, 0.6)
	var d := vx * sin(roll) - vy * cos(roll)
	var fwd := -vz
	var l := clampf(sqrt(d * d + fwd * fwd), absf(a - b) + 0.012, a + b - 0.002)
	var alpha := atan2(fwd, d)
	var beta := acos(clampf((a * a + l * l - b * b) / (2.0 * a * l), -1.0, 1.0))
	var bend := PI - acos(clampf((a * a + b * b - l * l) / (2.0 * a * b), -1.0, 1.0))
	return Vector3(roll, alpha - beta if front else alpha + beta, bend if front else -bend)


func _rot(i: int, e: Vector3, order: int = EULER_ORDER_XYZ) -> void:
	skel.set_bone_pose_rotation(i, Basis.from_euler(e, order).get_rotation_quaternion())


func _rotb(name: String, e: Vector3, order: int = EULER_ORDER_XYZ) -> void:
	_rot(bone_idx[name], e, order)


# ======================================================================================================
#  targets (what each channel is heading for)
# ======================================================================================================
func _targets(s: Dictionary, dt: float) -> void:
	var mode: String = s.get("mode", "stand")
	var speed: float = s.get("speed", 0.0)
	var yaw_rate: float = s.get("yawRate", 0.0)
	var vy: float = s.get("vy", 0.0)
	var grounded: bool = s.get("grounded", true)
	var crouch: float = s.get("crouch", 0.0)
	var swim: bool = s.get("swim", false)
	var P: Dictionary = POSES.get(mode, POSES["stand"])
	var moving := grounded and speed > 0.12 and mode == "stand"
	cur_mode = mode
	g[MOVE] = 1.0 if moving else 0.0; st[MOVE] = 0.09
	g[AIR] = 0.0 if grounded else 1.0; st[AIR] = 0.07
	g[GALLOP] = sstep(2.6, 4.6, speed); st[GALLOP] = 0.12
	g[FLAT] = 1.0 if (grounded and mode != "stand") else 0.0; st[FLAT] = 0.16  # sitting and lying rest on the whole hock
	var gal := c[GALLOP]
	var mv := c[MOVE]
	var air := c[AIR]
	# gait clock advances with distance travelled, so the feet do not slide
	freq = lerpf(1.7 + 0.45 * speed, 2.2 + 0.17 * speed, gal)
	if grounded:
		phase += dt * freq * minf(1.0, speed / 0.3)
	var ph := phase * TAU

	# body
	var u := clampf(vy / 5.0, -1.0, 1.0)
	var A: Dictionary = AIRPOSE["up"] if u > 0.0 else AIRPOSE["down"]
	var k := absf(u)
	var breath := sin(t * (1.1 if mode == "sleep" else 1.8))
	g[BY] = P.by + breath * 0.004 + mv * (lerpf(0.006 * sin(ph * 2.0), 0.045 * sin(ph + 1.9), gal) - 0.03 * gal) - crouch * 0.085
	g[BZ] = P.bz + crouch * 0.02
	g[PITCH] = lerpf(P.pitch + mv * gal * (0.13 * sin(ph + 0.3) - 0.05) - crouch * 0.14, lerpf(AIRPOSE["top"].pitch, A.pitch, k), air)
	g[ROLL] = clampf(yaw_rate * speed * 0.014, -0.28, 0.28) * mv
	g[CYAW] = mv * (1.0 - gal) * 0.06 * sin(ph)
	var flex := mv * gal * 0.3 * sin(ph + 3.4)
	g[CHEST] = P.chest + flex + air * u * 0.15
	g[REAR] = P.rear - flex - air * u * 0.2
	for i in [BY, BZ, PITCH, CHEST, REAR]:
		st[i] = 0.09 if air > 0.5 else (0.05 if mv > 0.5 else 0.2)
	st[ROLL] = 0.15

	# feet (pose targets; the gait is layered on in _apply)
	for i in 4:
		for a in 3:
			var stand: float = P.feet[i][a] + (-crouch * 0.05 if (a == 2 and i > 1) else 0.0)
			g[FEET + i * 3 + a] = lerpf(stand, lerpf(AIRPOSE["top"].feet[i][a], A.feet[i][a], k), air)
			st[FEET + i * 3 + a] = 0.07 if air > 0.5 else 0.14

	# head: keeps level, leads the turns, looks around when idle
	if calm:
		look_at = INF; blink_at = INF; twitch_at = INF; look = [0.0, 0.0]
	if t > look_at:
		look_at = t + 2.0 + randf() * 4.0
		look = [0.0, 0.0] if moving else [(randf() - 0.5) * 1.3, (randf() - 0.4) * 0.3]
	var still := 1.0 - mv
	var T := timers
	g[HP] = P.hp - (g[PITCH] - P.pitch) * 0.7 + look[1] * still + mv * gal * 0.06 * sin(ph + 2.2) + air * u * -0.1
	g[HY] = clampf(yaw_rate * 0.11, -0.6, 0.6) + look[0] * still * (0.0 if mode == "sleep" else 1.0) + (0.45 if mode == "sleep" else 0.0)
	g[HR] = (0.25 if mode == "sleep" else 0.0) + look[0] * 0.12 * still
	st[HP] = 0.16; st[HY] = 0.16; st[HR] = 0.16
	if s.has("look") and s["look"] != null:
		var lk: Array = s["look"]
		g[HY] = clampf(g[HY] + lk[0] * (1.0 - 0.5 * mv), -1.25, 1.25)
		g[HP] += clampf(lk[1], -0.5, 0.6)
		st[HY] = 0.1; st[HP] = 0.1
	if swim:
		g[HP] += 0.42; g[PITCH] -= 0.16
	g[JAW] = 0.0; st[JAW] = 0.05
	g[EAR_L] = gal * mv * 0.45 + air * 0.5 + (0.3 if mode == "sleep" else 0.0)
	g[EAR_R] = g[EAR_L]
	st[EAR_L] = 0.1; st[EAR_R] = 0.1
	# blinking
	if t > blink_at:
		blink = 0.0
		blink_at = t + 1.8 + randf() * 4.0
	if blink >= 0.0:
		blink += dt
		if blink > 0.16: blink = -1.0
	if mode == "sleep": g[EYE] = 0.04
	elif blink >= 0.0: g[EYE] = 0.05
	elif mode == "lie": g[EYE] = 0.8
	else: g[EYE] = 1.0
	st[EYE] = 0.3 if mode == "sleep" else 0.035
	g[PUPIL] = 1.0 + air * 0.3 + gal * mv * 0.15; st[PUPIL] = 0.15

	# tail
	var run := mv * gal
	var walk := mv * (1.0 - gal)
	var WALK := [-1.15, -0.2, -0.05, 0.05, 0.3, 0.45]
	var RUN := [-0.2, 0.06, 0.04, 0.02, 0.0, -0.05]
	for i in 6:
		var w := (i + 1) / 6.0
		var p: float = lerpf(lerpf(P.tp[i], RUN[i] if swim else WALK[i], walk), RUN[i], run)
		var y: float = P.ty[i]
		p += run * 0.16 * sin(ph - i * 0.7) + air * (-0.5 - u * 0.5 if i == 0 else -0.08)
		if mode == "stand":
			y += (0.1 + 0.08 * walk) * w * sin(t * 1.4 - i * 0.55)
		else:
			y += (0.22 * pow(maxf(0.0, sin(t * 0.9)), 6.0) * sin(t * 9.0) if i > 3 else 0.0)  # tip flicks while resting
		y += clampf(-yaw_rate * 0.045 * (i + 1), -0.5, 0.5) * (1.0 if mode == "stand" else 0.0)
		g[TP + i] = p; g[TY + i] = y
		st[TP + i] = 0.1 + i * 0.035; st[TY + i] = 0.1 + i * 0.035

	# ---- one-shot overlays ----
	if T.meow >= 0.0:
		var e := pow(_env(T.meow, 0.8), 0.6)
		g[JAW] = -0.62 * e; g[HP] += 0.28 * e; g[PUPIL] = 1.3; g[EAR_L] -= 0.15 * e; g[EAR_R] -= 0.15 * e; st[HP] = 0.07
	if T.shake >= 0.0:
		var d: float = 1.0 - T.shake / 0.9
		var w: float = sin(T.shake * 42.0) * d
		g[ROLL] += 0.3 * w; g[HR] -= 0.5 * w; st[ROLL] = 0.02; st[HR] = 0.02; g[EYE] = 0.1
		g[TY + 2] += w; g[TY + 4] -= w; g[EAR_L] += 0.4; g[EAR_R] += 0.4
	if T.stretch >= 0.0:
		var e := _env(T.stretch, 1.3)
		g[FEET + 2] -= 0.2 * e; g[FEET + 5] -= 0.2 * e; g[CHEST] -= 0.5 * e; g[REAR] -= 0.18 * e; g[BY] -= 0.04 * e; g[HP] += 0.45 * e
		g[JAW] = -0.55 * _env(T.stretch - 0.15, 0.8); g[EYE] = 1.0 - 0.9 * _env(T.stretch - 0.1, 0.9); g[TP] -= 0.5 * e
		st[CHEST] = 0.12; st[REAR] = 0.12
	if T.groom >= 0.0:
		var e := sstep(0.0, 0.4, T.groom) * (1.0 - sstep(2.4, 2.8, T.groom))
		var lick := sin(T.groom * 11.0)
		var f := FEET + RF * 3
		g[f] = lerpf(g[f], 0.03, e); g[f + 1] = lerpf(g[f + 1], 0.38 + 0.012 * lick, e); g[f + 2] = lerpf(g[f + 2], -0.275, e)
		g[HP] += (-0.42 + 0.07 * lick) * e; g[HY] = -0.2 * e; g[HR] = 0.15 * e; g[JAW] = -0.16 * e * (0.5 + 0.5 * lick); g[EYE] = lerpf(g[EYE], 0.45, e)
		st[f] = 0.1; st[f + 1] = 0.1; st[f + 2] = 0.1; st[HP] = 0.06
	if T.swat >= 0.0:  # right front paw: lift, swipe forward, return
		var x: float = T.swat / 0.45
		var f := FEET + RF * 3
		var up := sstep(0.0, 0.35, x)
		var hit := sstep(0.3, 0.55, x)
		var back := sstep(0.6, 1.0, x)
		var px := lerpf(lerpf(REST_FEET[RF].x, 0.07, up), -0.02, hit)
		var py := lerpf(lerpf(W, 0.26, up), 0.15, hit)
		var pz := lerpf(lerpf(REST_FEET[RF].z, -0.28, up), -0.47, hit)
		g[f] = lerpf(px, g[f], back); g[f + 1] = lerpf(py, g[f + 1], back); g[f + 2] = lerpf(pz, g[f + 2], back)
		st[f] = 0.035; st[f + 1] = 0.035; st[f + 2] = 0.035; g[ROLL] += 0.07 * (1.0 - back); g[HP] -= 0.12 * (1.0 - back)
	# ear twitches
	if t > twitch_at:
		twitch_at = t + 1.5 + randf() * 5.0
		twitch[0 if randf() < 0.5 else 1] = 0.0
	for i in 2:
		if twitch[i] >= 0.0:
			twitch[i] += dt
			g[EAR_L + i] += 0.45 * sin((twitch[i] / 0.22) * PI)
			if twitch[i] > 0.22: twitch[i] = -1.0
			st[EAR_L + i] = 0.03
	# optional extras: pupil width, eye-lid cap, head tilt
	big_pupil = s.has("pupil")
	if big_pupil:
		g[PUPIL] = s["pupil"]; st[PUPIL] = 0.25
	if s.has("lid"): g[EYE] = minf(g[EYE], s["lid"])
	if s.has("tilt"):
		g[HR] += s["tilt"]; st[HR] = 0.12


func _env(x: float, d: float) -> float:
	return sin(PI * clampf(x / d, 0.0, 1.0))


# ======================================================================================================
#  apply the smoothed channels to the skeleton
# ======================================================================================================
func _apply(s: Dictionary) -> void:
	var speed: float = s.get("speed", 0.0)
	var mv := c[MOVE]
	var gal := c[GALLOP]
	var air := c[AIR]
	skel.set_bone_pose_position(bone_idx["body"], Vector3(0, c[BY], c[BZ]))
	_rotb("body", Vector3(c[PITCH], c[CYAW], c[ROLL]))
	_rot(chest_i, Vector3(c[CHEST], 0, 0))
	_rot(rear_i, Vector3(c[REAR], 0, 0))
	_rotb("head", Vector3(c[HP], c[HY], c[HR]), EULER_ORDER_YXZ)
	var open := clampf(-c[JAW] / 0.6, 0.0, 1.0)  # the chin drops on the jaw joint; the dark inside of the mouth fills the gap
	_rotb("jaw", Vector3(-open * 0.5, 0, 0))
	mouth.visible = open > 0.03
	mouth.scale = Vector3(1, maxf(0.001, open * 0.024), 1)
	_rotb("earL", Vector3(c[EAR_L] * 0.9, 0, c[EAR_L] * 0.55))
	_rotb("earR", Vector3(c[EAR_R] * 0.9, 0, -c[EAR_R] * 0.55))
	for e in eyes:
		e.scale = Vector3(1, maxf(0.03, c[EYE]), 1)
		var p := c[PUPIL]
		var pup: Node3D = e.get_meta("pupil")
		var sx := minf(2.05, 1.15 + (p - 1.0) * 1.6) if big_pupil else 1.15 + (p - 1.0) * 1.6
		var sy := clampf(1.0 + (p - 1.3) * 0.6, 1.0, 1.2) if big_pupil else 1.0
		pup.scale = Vector3(sx, sy, 1)
	var br := 1.0 + sin(t * (1.1 if cur_mode == "sleep" else 1.8)) * (0.03 if cur_mode == "sleep" else 0.012)
	skel.set_bone_pose_scale(chest_i, Vector3(br, br, 1))
	for i in 6:
		_rotb("tail" + str(i), Vector3(c[TP + i], c[TY + i], 0), EULER_ORDER_YXZ)

	# feet: pose targets blended with the running gait
	var duty := lerpf(0.62, 0.3, gal)
	var lift := lerpf(0.055, 0.11, gal)
	var stride := speed / maxf(0.5, freq)
	var ls := minf(stride * duty, lerpf(0.34, 0.5, gal))
	var OFF := [lerpf(0.25, 0.45, gal), lerpf(0.75, 0.55, gal), 0.0, lerpf(0.5, 0.1, gal)]
	for i in 4:
		var leg: Dictionary = legs[i]
		var f := Vector3(c[FEET + i * 3], c[FEET + i * 3 + 1], c[FEET + i * 3 + 2])
		leg["pawPitch"] = air * (-0.5 if i < 2 else -0.9)
		if mv > 0.001:
			var ph := frac(phase + OFF[i])
			var x := (1.0 if i % 2 == 1 else -1.0) * lerpf(0.062, 0.045, gal)
			var z0 := REST_FEET[i].z + (-0.02 if i < 2 else 0.0) * gal
			var z: float
			var y := W
			var pp := 0.0
			if ph < duty:
				z = z0 - ls / 2.0 + (ph / duty) * ls
			else:
				var q := (ph - duty) / (1.0 - duty)
				var e := q * q * (3.0 - 2.0 * q)
				z = z0 + ls / 2.0 - e * ls
				y += lift * sin(PI * q)
				pp = -0.9 * sin(PI * q) * (1.0 - q * 0.5)
			f.x = lerpf(f.x, x, mv); f.y = lerpf(f.y, y, mv); f.z = lerpf(f.z, z, mv)
			leg["pawPitch"] += pp * mv
		foot[i] = f
	for i in 4:
		_ik(legs[i], foot[i], c[PITCH] + (c[CHEST] if i < 2 else c[REAR]), c[FLAT])


## two-bone IK in the leg's own plane; target is a skeleton-space point for the wrist / paw joint
func _ik(leg: Dictionary, target: Vector3, parent_pitch: float, flat: float) -> void:
	var v := target
	var lean := lerpf(HOCK_LEAN, 1.32, flat)  # how far the hock is laid down
	var front: bool = leg.front
	if not front:
		v.y += HOCK * cos(lean)
		v.z += HOCK * sin(lean)  # solve to the ankle
	var parent_global := skel.get_bone_global_pose(leg.parent)
	v = parent_global.affine_inverse() * v
	v -= bone_pos[skel.get_bone_name(leg.up)]
	var r := solve_leg(front, leg.a, leg.b, v.x, v.y, v.z)
	_rot(leg.up, Vector3(r.y, 0, r.x), EULER_ORDER_ZXY)
	_rot(leg.lo, Vector3(r.z, 0, 0))
	var level := -(r.y + r.z) - parent_pitch
	if front:
		_rot(leg.paw, Vector3(level + leg.pawPitch, 0, 0))
	else:
		_rot(leg.hock, Vector3(level + lean + leg.pawPitch * 0.6, 0, 0))
		_rot(leg.paw, Vector3(-lean + leg.pawPitch * 0.4, 0, 0))
