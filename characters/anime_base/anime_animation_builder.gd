@tool
class_name AnimeAnimationBuilder
extends RefCounted

## Builds procedural anime locomotion, emote, evasion & sword-combat animations
## (idle, walk, run, jump, fall, wave, roll, slide, backflip, draw, attack1-3)
## for the AnimeMeshBuilder skeleton. All bones use Basis.IDENTITY rest poses:
##   +X = Character Left, +Y = Up, +Z = Forward (face direction).
##   Leg rotation around -X swings leg forward; +X swings leg backward / bends knee.
##   Left arm rotation around -Z tucks arm down toward body; +Z raises arm up!
##   Right arm rotation around +Z tucks arm down toward body; -Z raises arm up!

const SKEL_PATH := "GeneralSkeleton"
const HIPS_REST_POS := Vector3(0.0, 0.63, 0.0)


static func build_library(skel_path: String = SKEL_PATH) -> AnimationLibrary:
	var lib := AnimationLibrary.new()
	lib.add_animation("idle", _build_idle(skel_path))
	lib.add_animation("walk", _build_walk(skel_path))
	lib.add_animation("run", _build_run(skel_path))
	lib.add_animation("jump", _build_jump(skel_path))
	lib.add_animation("fall", _build_fall(skel_path))
	lib.add_animation("wave", _build_wave(skel_path))
	lib.add_animation("roll", _build_roll(skel_path))
	lib.add_animation("slide", _build_slide(skel_path))
	lib.add_animation("backflip", _build_backflip(skel_path))
	lib.add_animation("draw", _build_draw(skel_path))
	lib.add_animation("attack1", _build_attack1(skel_path))
	lib.add_animation("attack2", _build_attack2(skel_path))
	lib.add_animation("attack3", _build_attack3(skel_path))
	return lib


# ─── 1. IDLE (Gentle anime breathing, relaxed stance, subtle hair sway) ──────

static func _build_idle(sp: String) -> Animation:
	var anim := Animation.new()
	var dur := 2.4
	var frames := 36
	anim.length = dur
	anim.loop_mode = Animation.LOOP_LINEAR

	var tr := _create_standard_tracks(anim, sp)

	for i in range(frames + 1):
		var time := (float(i) / float(frames)) * dur
		var t := (float(i) / float(frames)) * TAU
		var breathe := sin(t)
		var sway := sin(t + 0.6)

		anim.position_track_insert_key(tr["hips_p"], time, HIPS_REST_POS + Vector3(sway * 0.004, breathe * 0.008, 0.0))
		anim.rotation_track_insert_key(tr["hips_r"], time, _quat_yxz(sway * 0.02, 0.0, sway * 0.012))
		anim.rotation_track_insert_key(tr["spine"], time, _quat_yxz(0.0, -breathe * 0.022, -sway * 0.01))
		anim.rotation_track_insert_key(tr["chest"], time, _quat_yxz(-sway * 0.02, -0.025 - breathe * 0.03, 0.0))
		anim.rotation_track_insert_key(tr["neck"], time, _quat_yxz(0.0, breathe * 0.015, 0.0))
		anim.rotation_track_insert_key(tr["head"], time, _quat_yxz(sway * 0.035, 0.02 + breathe * 0.02, sin(t * 0.5) * 0.018))
		anim.rotation_track_insert_key(tr["hair"], time, _quat_yxz(0.0, 0.05 + sin(t - 0.5) * 0.04, sway * 0.03))

		# Tuck arms down from 51° A-pose by ~14° (0.24 rad) into relaxed anime silhouette
		anim.rotation_track_insert_key(tr["l_sh"], time, _quat_yxz(0.0, 0.0, -0.04 + breathe * 0.015))
		anim.rotation_track_insert_key(tr["r_sh"], time, _quat_yxz(0.0, 0.0, 0.04 - breathe * 0.015))
		anim.rotation_track_insert_key(tr["l_ua"], time, _quat_yxz(0.0, -0.04 + sin(t - 0.3) * 0.02, -0.24 + breathe * 0.025))
		anim.rotation_track_insert_key(tr["r_ua"], time, _quat_yxz(0.0, -0.04 - sin(t - 0.3) * 0.02, 0.24 - breathe * 0.025))
		anim.rotation_track_insert_key(tr["l_la"], time, _quat_yxz(0.0, -0.18 - breathe * 0.02, -0.05))
		anim.rotation_track_insert_key(tr["r_la"], time, _quat_yxz(0.0, -0.18 - breathe * 0.02, 0.05))
		anim.rotation_track_insert_key(tr["l_ha"], time, Quaternion.IDENTITY)
		anim.rotation_track_insert_key(tr["r_ha"], time, Quaternion.IDENTITY)

		# Subtle relaxed leg stance
		anim.rotation_track_insert_key(tr["l_ul"], time, _quat_yxz(0.03, -0.03, 0.02))
		anim.rotation_track_insert_key(tr["l_ll"], time, _quat_yxz(0.0, 0.06, 0.0))
		anim.rotation_track_insert_key(tr["l_ft"], time, _quat_yxz(0.0, -0.03, -0.02))
		anim.rotation_track_insert_key(tr["r_ul"], time, _quat_yxz(-0.03, -0.03, -0.02))
		anim.rotation_track_insert_key(tr["r_ll"], time, _quat_yxz(0.0, 0.06, 0.0))
		anim.rotation_track_insert_key(tr["r_ft"], time, _quat_yxz(0.0, -0.03, 0.02))

	return anim


# ─── 2. WALK (Cheerful diorama anime walk cycle) ─────────────────────────────

static func _build_walk(sp: String) -> Animation:
	var anim := Animation.new()
	var dur := 0.92
	var frames := 48
	anim.length = dur
	anim.loop_mode = Animation.LOOP_LINEAR

	var tr := _create_standard_tracks(anim, sp)

	for i in range(frames + 1):
		var time := (float(i) / float(frames)) * dur
		var t := (float(i) / float(frames)) * TAU

		var l_phase := sin(t)        # +1: left leg swings forward, right leg swings back
		var r_phase := sin(t + PI)
		var l_lift := maxf(0.0, cos(t))       # peaks while left leg swings forward
		var r_lift := maxf(0.0, cos(t + PI))

		var bob := -cos(2.0 * t) * 0.022
		var sway := sin(t) * 0.016

		anim.position_track_insert_key(tr["hips_p"], time, HIPS_REST_POS + Vector3(sway, bob - 0.012, 0.0))
		anim.rotation_track_insert_key(tr["hips_r"], time, _quat_yxz(-l_phase * 0.07, 0.03, sway * 1.4))
		anim.rotation_track_insert_key(tr["spine"], time, _quat_yxz(l_phase * 0.06, 0.03, -sway * 0.8))
		anim.rotation_track_insert_key(tr["chest"], time, _quat_yxz(l_phase * 0.08, 0.02, 0.0))
		anim.rotation_track_insert_key(tr["neck"], time, _quat_yxz(-l_phase * 0.04, -0.02, 0.0))
		anim.rotation_track_insert_key(tr["head"], time, _quat_yxz(-l_phase * 0.05, -0.03 + sin(2.0 * t) * 0.02, sin(t) * 0.025))
		anim.rotation_track_insert_key(tr["hair"], time, _quat_yxz(l_phase * 0.06, 0.12 + sin(2.0 * t - 0.6) * 0.10, -sway * 1.5))

		# Counter-swinging arms (when left leg goes forward, right arm swings forward!)
		var l_arm_fwd := r_phase * 0.36
		var r_arm_fwd := l_phase * 0.36
		anim.rotation_track_insert_key(tr["l_sh"], time, _quat_yxz(0.0, 0.0, -0.03))
		anim.rotation_track_insert_key(tr["r_sh"], time, _quat_yxz(0.0, 0.0, 0.03))
		anim.rotation_track_insert_key(tr["l_ua"], time, _quat_yxz(0.0, -l_arm_fwd, -0.20))
		anim.rotation_track_insert_key(tr["r_ua"], time, _quat_yxz(0.0, -r_arm_fwd, 0.20))
		anim.rotation_track_insert_key(tr["l_la"], time, _quat_yxz(0.0, -0.26 - maxf(0.0, l_arm_fwd) * 0.28, -0.05))
		anim.rotation_track_insert_key(tr["r_la"], time, _quat_yxz(0.0, -0.26 - maxf(0.0, r_arm_fwd) * 0.28, 0.05))
		anim.rotation_track_insert_key(tr["l_ha"], time, Quaternion.IDENTITY)
		anim.rotation_track_insert_key(tr["r_ha"], time, Quaternion.IDENTITY)

		# Legs: -X = swing forward, +X = swing back / knee bend
		var l_hip_x := -l_phase * 0.48 - l_lift * 0.08
		var r_hip_x := -r_phase * 0.48 - r_lift * 0.08
		var l_knee_x := 0.08 + l_lift * 0.56 + maxf(0.0, -l_phase) * 0.12
		var r_knee_x := 0.08 + r_lift * 0.56 + maxf(0.0, -r_phase) * 0.12
		var l_foot_x := -(l_hip_x + l_knee_x) * 0.55 + l_lift * 0.12
		var r_foot_x := -(r_hip_x + r_knee_x) * 0.55 + r_lift * 0.12

		anim.rotation_track_insert_key(tr["l_ul"], time, _quat_yxz(0.0, l_hip_x, 0.0))
		anim.rotation_track_insert_key(tr["l_ll"], time, _quat_yxz(0.0, l_knee_x, 0.0))
		anim.rotation_track_insert_key(tr["l_ft"], time, _quat_yxz(0.0, l_foot_x, 0.0))

		anim.rotation_track_insert_key(tr["r_ul"], time, _quat_yxz(0.0, r_hip_x, 0.0))
		anim.rotation_track_insert_key(tr["r_ll"], time, _quat_yxz(0.0, r_knee_x, 0.0))
		anim.rotation_track_insert_key(tr["r_ft"], time, _quat_yxz(0.0, r_foot_x, 0.0))

	return anim


# ─── 3. RUN (Energetic JRPG anime dash/run) ──────────────────────────────────

static func _build_run(sp: String) -> Animation:
	var anim := Animation.new()
	var dur := 0.62
	var frames := 40
	anim.length = dur
	anim.loop_mode = Animation.LOOP_LINEAR

	var tr := _create_standard_tracks(anim, sp)

	for i in range(frames + 1):
		var time := (float(i) / float(frames)) * dur
		var t := (float(i) / float(frames)) * TAU

		var l_phase := sin(t)
		var r_phase := sin(t + PI)
		var l_lift := maxf(0.0, cos(t))
		var r_lift := maxf(0.0, cos(t + PI))

		var bob := -cos(2.0 * t) * 0.044
		var sway := sin(t) * 0.020

		anim.position_track_insert_key(tr["hips_p"], time, HIPS_REST_POS + Vector3(sway, bob - 0.028, 0.0))
		anim.rotation_track_insert_key(tr["hips_r"], time, _quat_yxz(-l_phase * 0.12, 0.10, sway * 1.6))
		anim.rotation_track_insert_key(tr["spine"], time, _quat_yxz(l_phase * 0.10, 0.10, -sway))
		anim.rotation_track_insert_key(tr["chest"], time, _quat_yxz(l_phase * 0.14, 0.08, 0.0))
		anim.rotation_track_insert_key(tr["neck"], time, _quat_yxz(-l_phase * 0.06, -0.08, 0.0))
		anim.rotation_track_insert_key(tr["head"], time, _quat_yxz(-l_phase * 0.08, -0.14 + sin(2.0 * t) * 0.03, sin(t) * 0.03))
		anim.rotation_track_insert_key(tr["hair"], time, _quat_yxz(l_phase * 0.10, 0.34 + sin(2.0 * t - 0.7) * 0.18, -sway * 2.0))

		# Bent energetic anime running arms
		var l_arm_fwd := r_phase * 0.68
		var r_arm_fwd := l_phase * 0.68
		anim.rotation_track_insert_key(tr["l_sh"], time, _quat_yxz(0.0, 0.0, -0.02))
		anim.rotation_track_insert_key(tr["r_sh"], time, _quat_yxz(0.0, 0.0, 0.02))
		anim.rotation_track_insert_key(tr["l_ua"], time, _quat_yxz(0.0, -l_arm_fwd + 0.08, -0.14))
		anim.rotation_track_insert_key(tr["r_ua"], time, _quat_yxz(0.0, -r_arm_fwd + 0.08, 0.14))
		anim.rotation_track_insert_key(tr["l_la"], time, _quat_yxz(0.0, -1.05 - maxf(0.0, l_arm_fwd) * 0.25, -0.12))
		anim.rotation_track_insert_key(tr["r_la"], time, _quat_yxz(0.0, -1.05 - maxf(0.0, r_arm_fwd) * 0.25, 0.12))
		anim.rotation_track_insert_key(tr["l_ha"], time, Quaternion.IDENTITY)
		anim.rotation_track_insert_key(tr["r_ha"], time, Quaternion.IDENTITY)

		var l_hip_x := -l_phase * 0.78 - l_lift * 0.16
		var r_hip_x := -r_phase * 0.78 - r_lift * 0.16
		var l_knee_x := 0.14 + l_lift * 0.92 + maxf(0.0, -l_phase) * 0.32
		var r_knee_x := 0.14 + r_lift * 0.92 + maxf(0.0, -r_phase) * 0.32
		var l_foot_x := -(l_hip_x + l_knee_x) * 0.42 + 0.15
		var r_foot_x := -(r_hip_x + r_knee_x) * 0.42 + 0.15

		anim.rotation_track_insert_key(tr["l_ul"], time, _quat_yxz(0.0, l_hip_x, 0.0))
		anim.rotation_track_insert_key(tr["l_ll"], time, _quat_yxz(0.0, l_knee_x, 0.0))
		anim.rotation_track_insert_key(tr["l_ft"], time, _quat_yxz(0.0, l_foot_x, 0.0))

		anim.rotation_track_insert_key(tr["r_ul"], time, _quat_yxz(0.0, r_hip_x, 0.0))
		anim.rotation_track_insert_key(tr["r_ll"], time, _quat_yxz(0.0, r_knee_x, 0.0))
		anim.rotation_track_insert_key(tr["r_ft"], time, _quat_yxz(0.0, r_foot_x, 0.0))

	return anim


# ─── 4. JUMP (Buoyant asymmetric anime hop takeoff) ──────────────────────────

static func _build_jump(sp: String) -> Animation:
	var anim := Animation.new()
	var dur := 0.42
	var frames := 18
	anim.length = dur
	anim.loop_mode = Animation.LOOP_NONE

	var tr := _create_standard_tracks(anim, sp)

	for i in range(frames + 1):
		var u := float(i) / float(frames)
		var time := u * dur
		var ease_u := 1.0 - pow(1.0 - u, 2.5)

		anim.position_track_insert_key(tr["hips_p"], time, HIPS_REST_POS + Vector3(0.0, 0.03 * ease_u, 0.0))
		anim.rotation_track_insert_key(tr["hips_r"], time, _quat_yxz(0.06 * ease_u, -0.05 * ease_u, 0.0))
		anim.rotation_track_insert_key(tr["spine"], time, _quat_yxz(0.0, -0.06 * ease_u, 0.0))
		anim.rotation_track_insert_key(tr["chest"], time, _quat_yxz(0.0, -0.08 * ease_u, 0.0))
		anim.rotation_track_insert_key(tr["neck"], time, _quat_yxz(0.0, -0.04 * ease_u, 0.0))
		anim.rotation_track_insert_key(tr["head"], time, _quat_yxz(0.0, -0.08 * ease_u, 0.03 * ease_u))
		anim.rotation_track_insert_key(tr["hair"], time, _quat_yxz(0.0, 0.35 * ease_u, 0.0))

		# Cheerful dynamic anime hop arms (bent elbows, one arm higher!)
		anim.rotation_track_insert_key(tr["l_sh"], time, _quat_yxz(0.0, 0.0, 0.05 * ease_u))
		anim.rotation_track_insert_key(tr["r_sh"], time, _quat_yxz(0.0, 0.0, -0.10 * ease_u))
		anim.rotation_track_insert_key(tr["l_ua"], time, _quat_yxz(0.0, 0.32 * ease_u, 0.12 * ease_u))
		anim.rotation_track_insert_key(tr["r_ua"], time, _quat_yxz(0.0, -0.58 * ease_u, -0.25 * ease_u))
		anim.rotation_track_insert_key(tr["l_la"], time, _quat_yxz(0.0, -0.92 * ease_u, -0.10 * ease_u))
		anim.rotation_track_insert_key(tr["r_la"], time, _quat_yxz(0.0, -1.05 * ease_u, 0.12 * ease_u))
		anim.rotation_track_insert_key(tr["l_ha"], time, Quaternion.IDENTITY)
		anim.rotation_track_insert_key(tr["r_ha"], time, Quaternion.IDENTITY)

		# Classic anime jump pose: left knee tucked high, right leg trailing slightly
		anim.rotation_track_insert_key(tr["l_ul"], time, _quat_yxz(0.0, -0.68 * ease_u, 0.04))
		anim.rotation_track_insert_key(tr["l_ll"], time, _quat_yxz(0.0, 1.05 * ease_u, 0.0))
		anim.rotation_track_insert_key(tr["l_ft"], time, _quat_yxz(0.0, 0.25 * ease_u, 0.0))

		anim.rotation_track_insert_key(tr["r_ul"], time, _quat_yxz(0.0, 0.22 * ease_u, -0.04))
		anim.rotation_track_insert_key(tr["r_ll"], time, _quat_yxz(0.0, 0.48 * ease_u, 0.0))
		anim.rotation_track_insert_key(tr["r_ft"], time, _quat_yxz(0.0, 0.30 * ease_u, 0.0))

	return anim


# ─── 5. FALL (Airborne floating loop) ────────────────────────────────────────

static func _build_fall(sp: String) -> Animation:
	var anim := Animation.new()
	var dur := 0.72
	var frames := 24
	anim.length = dur
	anim.loop_mode = Animation.LOOP_LINEAR

	var tr := _create_standard_tracks(anim, sp)

	for i in range(frames + 1):
		var time := (float(i) / float(frames)) * dur
		var t := (float(i) / float(frames)) * TAU
		var w := sin(t)

		anim.position_track_insert_key(tr["hips_p"], time, HIPS_REST_POS + Vector3(0.0, 0.02 + w * 0.01, 0.0))
		anim.rotation_track_insert_key(tr["hips_r"], time, _quat_yxz(w * 0.04, 0.04, 0.0))
		anim.rotation_track_insert_key(tr["spine"], time, _quat_yxz(0.0, 0.05, 0.0))
		anim.rotation_track_insert_key(tr["chest"], time, _quat_yxz(0.0, 0.04, 0.0))
		anim.rotation_track_insert_key(tr["neck"], time, _quat_yxz(0.0, 0.03, 0.0))
		anim.rotation_track_insert_key(tr["head"], time, _quat_yxz(0.0, 0.06, w * 0.03))
		anim.rotation_track_insert_key(tr["hair"], time, _quat_yxz(0.0, -0.32 + w * 0.08, w * 0.05))

		anim.rotation_track_insert_key(tr["l_sh"], time, _quat_yxz(0.0, 0.0, 0.16))
		anim.rotation_track_insert_key(tr["r_sh"], time, _quat_yxz(0.0, 0.0, -0.16))
		anim.rotation_track_insert_key(tr["l_ua"], time, _quat_yxz(0.0, -0.20 + w * 0.08, 0.55 + w * 0.06))
		anim.rotation_track_insert_key(tr["r_ua"], time, _quat_yxz(0.0, -0.20 - w * 0.08, -0.55 + w * 0.06))
		anim.rotation_track_insert_key(tr["l_la"], time, _quat_yxz(0.0, -0.45, 0.0))
		anim.rotation_track_insert_key(tr["r_la"], time, _quat_yxz(0.0, -0.45, 0.0))
		anim.rotation_track_insert_key(tr["l_ha"], time, Quaternion.IDENTITY)
		anim.rotation_track_insert_key(tr["r_ha"], time, Quaternion.IDENTITY)

		anim.rotation_track_insert_key(tr["l_ul"], time, _quat_yxz(0.0, -0.42 + w * 0.12, 0.05))
		anim.rotation_track_insert_key(tr["l_ll"], time, _quat_yxz(0.0, 0.78, 0.0))
		anim.rotation_track_insert_key(tr["l_ft"], time, _quat_yxz(0.0, 0.22, 0.0))

		anim.rotation_track_insert_key(tr["r_ul"], time, _quat_yxz(0.0, -0.12 - w * 0.12, -0.05))
		anim.rotation_track_insert_key(tr["r_ll"], time, _quat_yxz(0.0, 0.58, 0.0))
		anim.rotation_track_insert_key(tr["r_ft"], time, _quat_yxz(0.0, 0.22, 0.0))

	return anim


# ─── 6. WAVE / INTERACT (Cheerful anime greeting wave + cute head tilt!) ─────

static func _build_wave(sp: String) -> Animation:
	var anim := Animation.new()
	var dur := 1.45
	var frames := 44
	anim.length = dur
	anim.loop_mode = Animation.LOOP_NONE

	var tr := _create_standard_tracks(anim, sp)

	for i in range(frames + 1):
		var u := float(i) / float(frames)
		var time := u * dur
		# Envelope: smooth raise 0..0.22, hold & wave 0.22..0.78, smooth lower 0.78..1.0
		var env := smoothstep(0.0, 0.22, u) * (1.0 - smoothstep(0.76, 1.0, u))
		var wave_osc := sin(u * TAU * 3.0) * env

		anim.position_track_insert_key(tr["hips_p"], time, HIPS_REST_POS + Vector3(0.015 * env, 0.008 * absf(wave_osc), 0.0))
		anim.rotation_track_insert_key(tr["hips_r"], time, _quat_yxz(0.05 * env, 0.0, 0.04 * env))
		anim.rotation_track_insert_key(tr["spine"], time, _quat_yxz(0.0, -0.03 * env, -0.05 * env))
		anim.rotation_track_insert_key(tr["chest"], time, _quat_yxz(0.06 * env, -0.04 * env, -0.04 * env))
		anim.rotation_track_insert_key(tr["neck"], time, _quat_yxz(0.0, 0.0, 0.04 * env))
		anim.rotation_track_insert_key(tr["head"], time, _quat_yxz(-0.04 * env, -0.02 * env, 0.14 * env + wave_osc * 0.03))
		anim.rotation_track_insert_key(tr["hair"], time, _quat_yxz(0.0, 0.06, -0.10 * env - wave_osc * 0.05))

		# Left arm stays relaxed on hip/side
		anim.rotation_track_insert_key(tr["l_sh"], time, _quat_yxz(0.0, 0.0, -0.04))
		anim.rotation_track_insert_key(tr["l_ua"], time, _quat_yxz(0.0, -0.06, -0.22))
		anim.rotation_track_insert_key(tr["l_la"], time, _quat_yxz(0.0, -0.22, -0.05))
		anim.rotation_track_insert_key(tr["l_ha"], time, Quaternion.IDENTITY)

		# Right arm raises high (-Z lifts RightUpperArm up!) and forearm waves!
		anim.rotation_track_insert_key(tr["r_sh"], time, _quat_yxz(0.0, 0.0, -0.22 * env))
		anim.rotation_track_insert_key(tr["r_ua"], time, _quat_yxz(0.15 * env, -0.28 * env, lerpf(0.24, -1.62, env) + wave_osc * 0.10))
		anim.rotation_track_insert_key(tr["r_la"], time, _quat_yxz(0.0, lerpf(-0.18, -0.52, env), wave_osc * 0.34))
		anim.rotation_track_insert_key(tr["r_ha"], time, _quat_yxz(0.0, 0.0, wave_osc * 0.18))

		anim.rotation_track_insert_key(tr["l_ul"], time, _quat_yxz(0.03, -0.03, 0.02))
		anim.rotation_track_insert_key(tr["l_ll"], time, _quat_yxz(0.0, 0.06, 0.0))
		anim.rotation_track_insert_key(tr["l_ft"], time, _quat_yxz(0.0, -0.03, -0.02))
		anim.rotation_track_insert_key(tr["r_ul"], time, _quat_yxz(-0.03, -0.03, -0.02))
		anim.rotation_track_insert_key(tr["r_ll"], time, _quat_yxz(0.0, 0.06, 0.0))
		anim.rotation_track_insert_key(tr["r_ft"], time, _quat_yxz(0.0, -0.03, 0.02))

	return anim



# ─── Pose helpers (used by the action / combat animations below) ─────────────
# A pose is a Dictionary keyed like the standard tracks ("spine", "r_ua", ...) holding
# Quaternions, plus "hips_off" (Vector3 offset from HIPS_REST_POS). Missing keys fall
# back to the relaxed idle stance so key poses only need to list what they change.

static func _q(pitch: float, yaw: float = 0.0, roll: float = 0.0) -> Quaternion:
	return _quat_yxz(yaw, pitch, roll)


static func _rest_pose() -> Dictionary:
	return {
		"hips_off": Vector3.ZERO,
		"hips_r": Quaternion.IDENTITY, "spine": Quaternion.IDENTITY, "chest": Quaternion.IDENTITY,
		"neck": Quaternion.IDENTITY, "head": Quaternion.IDENTITY, "hair": _q(0.0, 0.05),
		"l_sh": _q(0.0, 0.0, -0.04), "r_sh": _q(0.0, 0.0, 0.04),
		"l_ua": _q(-0.04, 0.0, -0.24), "r_ua": _q(-0.04, 0.0, 0.24),
		"l_la": _q(-0.18, 0.0, -0.05), "r_la": _q(-0.18, 0.0, 0.05),
		"l_ha": Quaternion.IDENTITY, "r_ha": Quaternion.IDENTITY,
		"l_ul": _q(-0.03), "l_ll": _q(0.06), "l_ft": _q(-0.03),
		"r_ul": _q(-0.03), "r_ll": _q(0.06), "r_ft": _q(-0.03),
	}


static func _full(p: Dictionary) -> Dictionary:
	var out := _rest_pose()
	for k in p:
		out[k] = p[k]
	return out


static func _mix(a: Dictionary, b: Dictionary, w: float) -> Dictionary:
	var out := {}
	for k in a:
		if a[k] is Quaternion:
			out[k] = (a[k] as Quaternion).slerp(b[k], w)
		else:
			out[k] = (a[k] as Vector3).lerp(b[k], w)
	return out


## keys: Array of [u, partial_pose, ease]. ease 1 = smooth, >1 = slow start / fast finish
## (snappy strikes), <1 = fast start / soft finish.
static func _sample(keys: Array, u: float) -> Dictionary:
	if u <= keys[0][0]:
		return keys[0][1]
	for i in range(1, keys.size()):
		if u <= keys[i][0]:
			var a: Array = keys[i - 1]
			var b: Array = keys[i]
			var w := inverse_lerp(a[0], b[0], u)
			var e: float = b[2]
			w = smoothstep(0.0, 1.0, w) if is_equal_approx(e, 1.0) else pow(w, e)
			return _mix(a[1], b[1], w)
	return keys[keys.size() - 1][1]


static func _key(anim: Animation, tr: Dictionary, time: float, pose: Dictionary) -> void:
	anim.position_track_insert_key(tr["hips_p"], time, HIPS_REST_POS + (pose["hips_off"] as Vector3))
	for k in pose:
		if k != "hips_off":
			anim.rotation_track_insert_key(tr[k], time, pose[k])


static func _bake_keys(sp: String, dur: float, frames: int, keys: Array) -> Animation:
	var full_keys: Array = []
	for k in keys:
		full_keys.append([k[0], _full(k[1]), k[2] if k.size() > 2 else 1.0])
	var anim := Animation.new()
	anim.length = dur
	anim.loop_mode = Animation.LOOP_NONE
	var tr := _create_standard_tracks(anim, sp)
	for i in range(frames + 1):
		var u := float(i) / float(frames)
		_key(anim, tr, u * dur, _sample(full_keys, u))
	return anim


# ─── 7. ROLL (forward tumble: tuck, full somersault, pop back up) ────────────

static func _build_roll(sp: String) -> Animation:
	var anim := Animation.new()
	var dur := 0.62
	var frames := 40
	anim.length = dur
	anim.loop_mode = Animation.LOOP_NONE
	var tr := _create_standard_tracks(anim, sp)

	for i in range(frames + 1):
		var u := float(i) / float(frames)
		var c := smoothstep(0.0, 0.16, u) * (1.0 - smoothstep(0.84, 1.0, u))  # tuck amount
		var spin := smoothstep(0.10, 0.88, u) * TAU
		var p := {
			"hips_off": Vector3(0.0, -0.27 * c, 0.0),
			"hips_r": _q(spin),
			"spine": _q(0.85 * c),
			"chest": _q(0.55 * c),
			"neck": _q(0.35 * c),
			"head": _q(0.45 * c),
			"l_sh": _q(0.0, 0.0, 0.10 * c - 0.04),
			"r_sh": _q(0.0, 0.0, 0.04 - 0.10 * c),
			"l_ua": _q(-1.15 * c - 0.04, 0.35 * c, -0.24 - 0.2 * c),
			"r_ua": _q(-1.15 * c - 0.04, -0.35 * c, 0.24 + 0.2 * c),
			"l_la": _q(-1.7 * c - 0.18),
			"r_la": _q(-1.7 * c - 0.18),
			"l_ul": _q(-1.65 * c - 0.03),
			"r_ul": _q(-1.65 * c - 0.03),
			"l_ll": _q(2.2 * c + 0.06),
			"r_ll": _q(2.2 * c + 0.06),
			"l_ft": _q(0.5 * c - 0.03),
			"r_ft": _q(0.5 * c - 0.03),
		}
		_key(anim, tr, u * dur, _full(p))
	return anim


# ─── 8. SLIDE (low sliding skid: lean back, lead leg out, arms balancing) ────

static func _build_slide(sp: String) -> Animation:
	var anim := Animation.new()
	var dur := 0.8
	var frames := 32
	anim.length = dur
	anim.loop_mode = Animation.LOOP_NONE
	var tr := _create_standard_tracks(anim, sp)

	for i in range(frames + 1):
		var u := float(i) / float(frames)
		var c := smoothstep(0.0, 0.16, u) * (1.0 - smoothstep(0.76, 1.0, u))
		var wob := sin(u * TAU * 2.0) * c
		var p := {
			"hips_off": Vector3(0.0, -0.36 * c, -0.05 * c),
			"hips_r": _q(-0.95 * c, 0.0, wob * 0.03),
			"spine": _q(0.30 * c),
			"chest": _q(0.22 * c, 0.15 * c),
			"neck": _q(0.30 * c),
			"head": _q(0.35 * c, -0.10 * c),
			"hair": _q(0.2 * c, 0.05 + 0.35 * c),
			"l_sh": _q(0.0, 0.0, 0.25 * c - 0.04),
			"r_sh": _q(0.0, 0.0, 0.04 - 0.25 * c),
			"l_ua": _q(0.55 * c - 0.04, 0.0, -0.24 + 0.85 * c),
			"r_ua": _q(-0.30 * c - 0.04, 0.0, 0.24 - 1.05 * c),
			"l_la": _q(-0.35 * c - 0.18),
			"r_la": _q(-0.5 * c - 0.18),
			# lead (left) leg straight out, trailing (right) leg bent underneath
			"l_ul": _q(-0.50 * c - 0.03, 0.0, 0.05 * c),
			"l_ll": _q(0.12 * c + 0.06),
			"l_ft": _q(-0.35 * c - 0.03),
			"r_ul": _q(-0.80 * c - 0.03, 0.0, -0.10 * c),
			"r_ll": _q(1.55 * c + 0.06),
			"r_ft": _q(0.30 * c - 0.03),
		}
		_key(anim, tr, u * dur, _full(p))
	return anim


# ─── 9. BACKFLIP (crouch, spring backwards, tuck, full back-somersault) ──────

static func _build_backflip(sp: String) -> Animation:
	var anim := Animation.new()
	var dur := 1.0
	var frames := 50
	anim.length = dur
	anim.loop_mode = Animation.LOOP_NONE
	var tr := _create_standard_tracks(anim, sp)

	for i in range(frames + 1):
		var u := float(i) / float(frames)
		var crouch := smoothstep(0.0, 0.09, u) * (1.0 - smoothstep(0.09, 0.2, u))
		var spin := -smoothstep(0.13, 0.80, u) * TAU
		var tuck := sin(PI * smoothstep(0.22, 0.80, u))
		var land := smoothstep(0.84, 0.93, u) * (1.0 - smoothstep(0.93, 1.0, u))
		var cl := crouch + land * 0.8
		var p := {
			"hips_off": Vector3(0.0, -0.17 * cl, 0.0),
			"hips_r": _q(spin),
			"spine": _q(0.35 * cl - 0.25 * tuck),
			"chest": _q(0.25 * cl),
			"head": _q(0.25 * cl - 0.2 * tuck),
			"hair": _q(0.0, 0.05, 0.0),
			"l_sh": _q(0.0, 0.0, -0.04 + 0.1 * tuck),
			"r_sh": _q(0.0, 0.0, 0.04 - 0.1 * tuck),
			"l_ua": _q(-0.04 + 0.9 * crouch - 1.5 * tuck, 0.0, -0.24 + 0.9 * tuck + 0.5 * land),
			"r_ua": _q(-0.04 + 0.9 * crouch - 1.5 * tuck, 0.0, 0.24 - 0.9 * tuck - 0.5 * land),
			"l_la": _q(-0.18 - 0.9 * tuck),
			"r_la": _q(-0.18 - 0.9 * tuck),
			"l_ul": _q(-0.03 - 0.75 * cl - 1.25 * tuck),
			"r_ul": _q(-0.03 - 0.75 * cl - 1.25 * tuck),
			"l_ll": _q(0.06 + 1.5 * cl + 1.9 * tuck),
			"r_ll": _q(0.06 + 1.5 * cl + 1.9 * tuck),
			"l_ft": _q(-0.03 + 0.4 * tuck),
			"r_ft": _q(-0.03 + 0.4 * tuck),
		}
		_key(anim, tr, u * dur, _full(p))
	return anim


# ─── 10. DRAW (reach over the shoulder, pull the sword free, ready stance) ───
# The sword is swapped from the back slot to the hand at ~45% (see anime_character.gd).

static func _build_draw(sp: String) -> Animation:
	return _bake_keys(sp, 0.6, 30, [
		[0.0, {}, 1.0],
		[0.35, {
			"hips_off": Vector3(0.0, -0.02, 0.0),
			"chest": _q(-0.12, 0.0, 0.0),
			"r_sh": _q(0.0, 0.0, -0.25),
			"r_ua": _q(0.35, 0.3, -2.0),
			"r_la": _q(-1.25, 0.0, 0.0),
			"head": _q(-0.08, 0.15),
		}, 1.0],
		[0.62, {
			"hips_off": Vector3(0.0, -0.05, 0.0),
			"spine": _q(0.1, 0.1),
			"chest": _q(0.05, 0.25),
			"r_sh": _q(0.0, 0.0, -0.1),
			"r_ua": _q(-1.0, 0.6, 0.0),
			"r_la": _q(-0.9),
			"l_ua": _q(-0.3, 0.0, -0.1),
			"l_la": _q(-0.9),
			"l_ul": _q(-0.35),
			"l_ll": _q(0.45),
			"r_ul": _q(0.2),
			"r_ll": _q(0.25),
		}, 0.8],
		[1.0, {
			"hips_off": Vector3(0.0, -0.04, 0.0),
			"spine": _q(0.06, 0.05),
			"chest": _q(0.04, 0.12),
			"r_ua": _q(-0.9, 0.55, 0.05),
			"r_la": _q(-0.8),
			"l_ua": _q(-0.25, 0.0, -0.1),
			"l_la": _q(-0.8),
			"l_ul": _q(-0.3),
			"l_ll": _q(0.4),
			"r_ul": _q(0.18),
			"r_ll": _q(0.22),
		}, 1.0],
	])


# ─── 11–13. SWORD ATTACKS (3-hit combo; hit windows are set in player.gd) ────

static func _attack1_end() -> Dictionary:
	# Pose at the end of the right-to-left horizontal slash (attack2 starts from here).
	return {
		"hips_off": Vector3(0.0, -0.07, 0.04),
		"hips_r": _q(0.0, 0.40),
		"spine": _q(0.08, 0.30),
		"chest": _q(0.06, 0.55),
		"head": _q(0.0, -0.45),
		"r_sh": _q(0.0, 0.0, -0.20),
		"r_ua": _q(-0.35, 2.05, -0.95),
		"r_la": _q(-0.30),
		"l_sh": _q(0.0, 0.0, 0.2),
		"l_ua": _q(0.3, 0.0, -0.9),
		"l_la": _q(-0.5),
		"l_ul": _q(-0.55, 0.15),
		"l_ll": _q(0.75),
		"r_ul": _q(0.35),
		"r_ll": _q(0.3),
	}


static func _build_attack1(sp: String) -> Animation:
	# Horizontal slash, right to left.
	return _bake_keys(sp, 0.55, 33, [
		[0.0, {}, 1.0],
		[0.28, {
			"hips_off": Vector3(0.0, -0.06, -0.02),
			"hips_r": _q(0.0, -0.35),
			"spine": _q(0.05, -0.25),
			"chest": _q(0.0, -0.55),
			"head": _q(0.0, 0.45),
			"r_sh": _q(0.0, 0.0, -0.2),
			"r_ua": _q(0.3, -0.85, -0.95),
			"r_la": _q(-0.7),
			"l_ua": _q(-0.5, 0.0, -0.2),
			"l_la": _q(-0.9),
			"l_ul": _q(-0.45, -0.1),
			"l_ll": _q(0.6),
			"r_ul": _q(0.35),
			"r_ll": _q(0.35),
		}, 1.0],
		[0.52, _attack1_end(), 1.7],
		[0.72, _attack1_end(), 1.0],
		[1.0, {}, 1.0],
	])


static func _build_attack2(sp: String) -> Animation:
	# Backhand slash, left to right (starts where attack1 finished).
	return _bake_keys(sp, 0.55, 33, [
		[0.0, _attack1_end(), 1.0],
		[0.26, {
			"hips_off": Vector3(0.0, -0.06, 0.03),
			"hips_r": _q(0.0, 0.45),
			"spine": _q(0.0, 0.35),
			"chest": _q(0.0, 0.7),
			"head": _q(0.0, -0.55),
			"r_sh": _q(0.0, 0.0, -0.2),
			"r_ua": _q(-0.3, 2.35, -1.0),
			"r_la": _q(-0.5),
			"l_ua": _q(0.2, 0.0, -0.4),
			"l_ul": _q(-0.5),
			"l_ll": _q(0.7),
			"r_ul": _q(0.35),
			"r_ll": _q(0.3),
		}, 1.0],
		[0.50, {
			"hips_off": Vector3(0.0, -0.07, 0.05),
			"hips_r": _q(0.0, -0.40),
			"spine": _q(0.06, -0.30),
			"chest": _q(0.04, -0.65),
			"head": _q(0.0, 0.55),
			"r_sh": _q(0.0, 0.0, -0.1),
			"r_ua": _q(-0.25, -0.55, -0.85),
			"r_la": _q(-0.25),
			"l_ua": _q(-0.3, 0.0, -0.8),
			"l_la": _q(-0.4),
			"l_ul": _q(0.3),
			"l_ll": _q(0.35),
			"r_ul": _q(-0.55),
			"r_ll": _q(0.7),
		}, 1.7],
		[0.72, {
			"hips_off": Vector3(0.0, -0.07, 0.05),
			"hips_r": _q(0.0, -0.40),
			"chest": _q(0.04, -0.65),
			"r_ua": _q(-0.25, -0.55, -0.85),
			"r_ul": _q(-0.55),
			"r_ll": _q(0.7),
			"l_ul": _q(0.3),
			"l_ll": _q(0.35),
		}, 1.0],
		[1.0, {}, 1.0],
	])


static func _build_attack3(sp: String) -> Animation:
	# Heavy overhead chop with a lunge.
	return _bake_keys(sp, 0.8, 48, [
		[0.0, {}, 1.0],
		[0.38, {
			"hips_off": Vector3(0.0, 0.02, -0.04),
			"hips_r": _q(-0.12),
			"spine": _q(-0.28),
			"chest": _q(-0.25, -0.10),
			"head": _q(-0.15),
			"r_sh": _q(0.0, 0.0, -0.3),
			"r_ua": _q(0.2, 0.0, -2.35),
			"r_la": _q(-1.2),
			"l_sh": _q(0.0, 0.0, 0.2),
			"l_ua": _q(-0.2, 0.0, -2.0),
			"l_la": _q(-1.0),
			"l_ul": _q(-0.15),
			"r_ul": _q(0.30),
			"r_ll": _q(0.45),
		}, 1.0],
		[0.56, {
			"hips_off": Vector3(0.0, -0.17, 0.12),
			"hips_r": _q(0.22),
			"spine": _q(0.5),
			"chest": _q(0.35),
			"head": _q(0.15),
			"r_sh": _q(0.0, 0.0, -0.1),
			"r_ua": _q(-1.85, 0.2, 0.05),
			"r_la": _q(-0.25),
			"l_ua": _q(-1.6, 0.0, -0.3),
			"l_la": _q(-0.35),
			"l_ul": _q(-0.95),
			"l_ll": _q(1.1),
			"l_ft": _q(0.0),
			"r_ul": _q(0.65),
			"r_ll": _q(0.55),
		}, 2.0],
		[0.80, {
			"hips_off": Vector3(0.0, -0.17, 0.12),
			"hips_r": _q(0.22),
			"spine": _q(0.5),
			"chest": _q(0.35),
			"r_ua": _q(-1.85, 0.2, 0.05),
			"r_la": _q(-0.25),
			"l_ul": _q(-0.95),
			"l_ll": _q(1.1),
			"r_ul": _q(0.65),
			"r_ll": _q(0.55),
		}, 1.0],
		[1.0, {}, 1.0],
	])


# ─── Track & Quaternion Helpers ──────────────────────────────────────────────

static func _create_standard_tracks(anim: Animation, sp: String) -> Dictionary:
	return {
		"hips_p": _pos_track(anim, sp, "Hips"),
		"hips_r": _rot_track(anim, sp, "Hips"),
		"spine": _rot_track(anim, sp, "Spine"),
		"chest": _rot_track(anim, sp, "Chest"),
		"neck": _rot_track(anim, sp, "Neck"),
		"head": _rot_track(anim, sp, "Head"),
		"hair": _rot_track(anim, sp, "HairBack"),
		"l_sh": _rot_track(anim, sp, "LeftShoulder"),
		"l_ua": _rot_track(anim, sp, "LeftUpperArm"),
		"l_la": _rot_track(anim, sp, "LeftLowerArm"),
		"l_ha": _rot_track(anim, sp, "LeftHand"),
		"r_sh": _rot_track(anim, sp, "RightShoulder"),
		"r_ua": _rot_track(anim, sp, "RightUpperArm"),
		"r_la": _rot_track(anim, sp, "RightLowerArm"),
		"r_ha": _rot_track(anim, sp, "RightHand"),
		"l_ul": _rot_track(anim, sp, "LeftUpperLeg"),
		"l_ll": _rot_track(anim, sp, "LeftLowerLeg"),
		"l_ft": _rot_track(anim, sp, "LeftFoot"),
		"r_ul": _rot_track(anim, sp, "RightUpperLeg"),
		"r_ll": _rot_track(anim, sp, "RightLowerLeg"),
		"r_ft": _rot_track(anim, sp, "RightFoot"),
	}


static func _rot_track(anim: Animation, sp: String, bone: String) -> int:
	var idx := anim.add_track(Animation.TYPE_ROTATION_3D)
	anim.track_set_path(idx, NodePath("%s:%s" % [sp, bone]))
	anim.track_set_interpolation_type(idx, Animation.INTERPOLATION_LINEAR)
	return idx


static func _pos_track(anim: Animation, sp: String, bone: String) -> int:
	var idx := anim.add_track(Animation.TYPE_POSITION_3D)
	anim.track_set_path(idx, NodePath("%s:%s" % [sp, bone]))
	anim.track_set_interpolation_type(idx, Animation.INTERPOLATION_LINEAR)
	return idx


static func _quat_yxz(yaw_y: float, pitch_x: float, roll_z: float) -> Quaternion:
	return Basis.from_euler(Vector3(pitch_x, yaw_y, roll_z), EULER_ORDER_YXZ).get_rotation_quaternion()
