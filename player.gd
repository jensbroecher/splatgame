extends CharacterBody3D

@export var speed: float = 5.8
@export var walk_speed: float = 3.0
@export var run_threshold: float = 4.2
@export var acceleration: float = 24.0
@export var friction: float = 20.0
@export var jump_velocity: float = 5.5
@export var rotation_speed: float = 12.0
@export_group("Moves")
@export var roll_speed: float = 8.5
@export var slide_speed: float = 9.5
@export var backflip_jump: float = 5.2
@export var backflip_distance_speed: float = 4.6
@export var attack_lunge: float = 3.2
@export var attack_damage: int = 1

signal sword_hit(body: Node3D, combo_step: int)

enum Act { NONE, ROLL, SLIDE, BACKFLIP, DRAW, ATTACK }

## Normalised [start, end] of each attack animation during which the blade can hurt things.
const HIT_WINDOWS := {1: Vector2(0.40, 0.58), 2: Vector2(0.40, 0.58), 3: Vector2(0.50, 0.66)}
## Fraction of an attack after which the next combo hit (or a dodge) may interrupt it.
const CHAIN_FRACTION := 0.70
const CANCEL_FRACTION := 0.55

@onready var visual_node: Node3D = $Visual
@onready var anime_character: Node3D = $Visual/AnimeCharacter

var gravity: float = ProjectSettings.get_setting("physics/3d/default_gravity", 9.8)
var is_in_dialogue: bool = false
var _block_jump_until_release: bool = false
var _post_dialogue_jump_cooldown: float = 0.0
var _model_forward_sign: float = 1.0

var _act: Act = Act.NONE
var _act_time: float = 0.0
var _act_len: float = 0.0
var _act_dir: Vector3 = Vector3.ZERO
var _combo: int = 0
var _combo_queued: bool = false
var _combo_reset: float = 0.0
var _hit_done: bool = false
var _last_input_dir: Vector3 = Vector3.ZERO
var _rt_down: bool = false
var _hitbox: Area3D


func _ready() -> void:
	add_to_group("player")

	# Dynamically detect child model's local forward orientation (+Z vs -Z)
	var child_visual: Node3D = null
	for child in visual_node.get_children():
		if child is Node3D:
			child_visual = child
			break
	if child_visual:
		_model_forward_sign = -1.0 if child_visual.transform.basis.z.z < 0.0 else 1.0

	_build_hitbox()

	if has_node("/root/DialogueSystem"):
		var ds: Node = get_node("/root/DialogueSystem")
		ds.dialogue_started.connect(_on_dialogue_started)
		ds.dialogue_ended.connect(_on_dialogue_ended)


func _unhandled_input(event: InputEvent) -> void:
	if is_in_dialogue:
		return
	var wave_pressed := false
	if event is InputEventKey:
		var ke := event as InputEventKey
		if ke.pressed and not ke.echo:
			match ke.physical_keycode:
				KEY_F: wave_pressed = true
				KEY_SHIFT: _try_roll()
				KEY_C: _try_slide()
				KEY_Z: _try_backflip()
				KEY_R: _try_toggle_sword()
				KEY_J: _try_attack()
	elif event is InputEventJoypadButton:
		var jb := event as InputEventJoypadButton
		if jb.pressed:
			match jb.button_index:
				JOY_BUTTON_Y: wave_pressed = true
				JOY_BUTTON_B: _try_roll()
				JOY_BUTTON_RIGHT_SHOULDER: _try_slide()
				JOY_BUTTON_LEFT_STICK: _try_backflip()
				JOY_BUTTON_BACK: _try_toggle_sword()
	elif event is InputEventJoypadMotion:
		var jm := event as InputEventJoypadMotion
		if jm.axis == JOY_AXIS_TRIGGER_RIGHT:
			var down := jm.axis_value > 0.5
			if down and not _rt_down:
				_try_attack()
			_rt_down = down
	if wave_pressed and is_on_floor() and anime_character and _act == Act.NONE:
		anime_character.play_wave()


func _physics_process(delta: float) -> void:
	if not is_on_floor():
		velocity.y -= gravity * delta

	if _post_dialogue_jump_cooldown > 0.0:
		_post_dialogue_jump_cooldown = maxf(0.0, _post_dialogue_jump_cooldown - delta)

	var jump_held := Input.is_key_pressed(KEY_SPACE) or Input.is_action_pressed("ui_accept") or _is_joy_button_pressed(JOY_BUTTON_A)
	if _block_jump_until_release and not jump_held:
		_block_jump_until_release = false

	var jump_pressed := false
	if not is_in_dialogue and not _block_jump_until_release and _post_dialogue_jump_cooldown <= 0.0:
		jump_pressed = Input.is_key_pressed(KEY_SPACE) or Input.is_action_just_pressed("ui_accept") or _is_joy_button_pressed(JOY_BUTTON_A)
	if is_on_floor() and jump_pressed and _act == Act.NONE:
		velocity.y = jump_velocity

	var input_vec := Vector2.ZERO
	if not is_in_dialogue:
		var digital := Vector2.ZERO
		if Input.is_key_pressed(KEY_D) or Input.is_key_pressed(KEY_RIGHT) or Input.is_action_pressed("ui_right") or _is_joy_button_pressed(JOY_BUTTON_DPAD_RIGHT):
			digital.x += 1.0
		if Input.is_key_pressed(KEY_A) or Input.is_key_pressed(KEY_LEFT) or Input.is_action_pressed("ui_left") or _is_joy_button_pressed(JOY_BUTTON_DPAD_LEFT):
			digital.x -= 1.0
		if Input.is_key_pressed(KEY_S) or Input.is_key_pressed(KEY_DOWN) or Input.is_action_pressed("ui_down") or _is_joy_button_pressed(JOY_BUTTON_DPAD_DOWN):
			digital.y += 1.0
		if Input.is_key_pressed(KEY_W) or Input.is_key_pressed(KEY_UP) or Input.is_action_pressed("ui_up") or _is_joy_button_pressed(JOY_BUTTON_DPAD_UP):
			digital.y -= 1.0

		if digital.length_squared() > 0.01:
			input_vec = digital.normalized()
		else:
			input_vec = _get_joy_left_stick()

	var move_strength := clampf(input_vec.length(), 0.0, 1.0)
	var input_dir := input_vec.normalized() if move_strength > 0.01 else Vector2.ZERO

	var move_dir := Vector3.ZERO
	var cam := get_viewport().get_camera_3d()
	if cam:
		var cam_forward := -cam.global_transform.basis.z
		cam_forward.y = 0.0
		cam_forward = cam_forward.normalized()
		var cam_right := cam.global_transform.basis.x
		cam_right.y = 0.0
		cam_right = cam_right.normalized()
		move_dir = (cam_right * input_dir.x + cam_forward * -input_dir.y).normalized()
	else:
		move_dir = Vector3(input_dir.x, 0.0, input_dir.y).normalized()

	# Hold Ctrl or LB/L1 to walk gently; analog stick tilt also smoothly scales speed!
	var slow_walk := Input.is_key_pressed(KEY_CTRL) or _is_joy_button_pressed(JOY_BUTTON_LEFT_SHOULDER)
	var desired_max_speed := (walk_speed if slow_walk else speed) * move_strength

	_last_input_dir = move_dir if move_strength > 0.01 else Vector3.ZERO

	if _act != Act.NONE:
		_update_action(delta)
	elif move_dir.length_squared() > 0.01:
		var target_vel := move_dir * desired_max_speed
		velocity.x = move_toward(velocity.x, target_vel.x, acceleration * delta)
		velocity.z = move_toward(velocity.z, target_vel.z, acceleration * delta)
		if visual_node:
			var target_angle := atan2(_model_forward_sign * move_dir.x, _model_forward_sign * move_dir.z)
			visual_node.rotation.y = lerp_angle(visual_node.rotation.y, target_angle, rotation_speed * delta)
	else:
		velocity.x = move_toward(velocity.x, 0.0, friction * delta)
		velocity.z = move_toward(velocity.z, 0.0, friction * delta)

	if _act == Act.NONE and _combo > 0:
		_combo_reset -= delta
		if _combo_reset <= 0.0:
			_combo = 0

	move_and_slide()

	var planar := Vector2(velocity.x, velocity.z).length()
	if anime_character:
		anime_character.update_locomotion(planar, is_on_floor(), velocity.y, walk_speed, run_threshold)


# ─── Moves: roll / slide / backflip / sword ─────────────────────────────────

func _facing() -> Vector3:
	var yaw := visual_node.rotation.y if visual_node else 0.0
	return Vector3(sin(yaw), 0.0, cos(yaw)) * _model_forward_sign


func _face(dir: Vector3) -> void:
	if visual_node and dir.length_squared() > 0.01:
		visual_node.rotation.y = atan2(_model_forward_sign * dir.x, _model_forward_sign * dir.z)


## Dodges may interrupt a late attack/draw, but not each other.
func _can_start_move() -> bool:
	if is_in_dialogue or anime_character == null:
		return false
	if _act == Act.NONE:
		return true
	if _act == Act.ATTACK:
		return _act_time >= _act_len * CANCEL_FRACTION
	return false


func _begin(act: Act, anim: String, speed: float = 1.0) -> void:
	_act = act
	_act_time = 0.0
	_act_len = anime_character.get_action_length(anim) / speed
	anime_character.play_action(anim, speed)


func _try_roll() -> void:
	if not is_on_floor() or not _can_start_move():
		return
	_act_dir = _last_input_dir if _last_input_dir != Vector3.ZERO else _facing()
	_face(_act_dir)
	_combo = 0
	_begin(Act.ROLL, "roll")


func _try_slide() -> void:
	if not is_on_floor() or not _can_start_move():
		return
	_act_dir = _last_input_dir if _last_input_dir != Vector3.ZERO else _facing()
	_face(_act_dir)
	_combo = 0
	_begin(Act.SLIDE, "slide")


func _try_backflip() -> void:
	if not is_on_floor() or not _can_start_move():
		return
	_act_dir = -_facing()  # hop away from where we are looking
	_combo = 0
	_begin(Act.BACKFLIP, "backflip")
	velocity.y = backflip_jump
	velocity.x = _act_dir.x * backflip_distance_speed
	velocity.z = _act_dir.z * backflip_distance_speed


func _try_toggle_sword() -> void:
	if not is_on_floor() or _act != Act.NONE or is_in_dialogue or anime_character == null:
		return
	var len: float = anime_character.set_sword_equipped(not anime_character.is_sword_equipped())
	if len > 0.0:
		_act = Act.DRAW
		_act_time = 0.0
		_act_len = len
	_combo = 0


func _try_attack() -> void:
	if is_in_dialogue or anime_character == null or not is_on_floor():
		return
	if not anime_character.is_sword_equipped():
		if _act == Act.NONE:
			_try_toggle_sword()  # swinging with no sword in hand: draw it first
		return
	if _act == Act.ATTACK:
		_combo_queued = true  # chains once the current swing is far enough along
		return
	if _act != Act.NONE:
		return
	_start_attack(1)


func _start_attack(step: int) -> void:
	_combo = step
	_combo_queued = false
	_hit_done = false
	_combo_reset = 0.55
	if _last_input_dir != Vector3.ZERO:
		_face(_last_input_dir)
	_act_dir = _facing()
	_begin(Act.ATTACK, "attack%d" % step)


func _update_action(delta: float) -> void:
	_act_time += delta
	var u := _act_time / maxf(_act_len, 0.001)
	var planar := Vector3(velocity.x, 0.0, velocity.z)
	match _act:
		Act.ROLL:
			var s := roll_speed * lerpf(1.0, 0.45, smoothstep(0.55, 1.0, u))
			velocity.x = _act_dir.x * s
			velocity.z = _act_dir.z * s
		Act.SLIDE:
			var s := slide_speed * pow(maxf(1.0 - u, 0.0), 1.1) + 1.2
			velocity.x = _act_dir.x * s
			velocity.z = _act_dir.z * s
		Act.BACKFLIP:
			if is_on_floor() and _act_time > 0.25:
				planar = planar.move_toward(Vector3.ZERO, friction * 2.0 * delta)
				velocity.x = planar.x
				velocity.z = planar.z
		Act.DRAW:
			planar = planar.move_toward(Vector3.ZERO, friction * delta)
			velocity.x = planar.x
			velocity.z = planar.z
		Act.ATTACK:
			var lunge_t := 0.22 if _combo < 3 else 0.32
			var k := clampf(1.0 - _act_time / lunge_t, 0.0, 1.0)
			var s := attack_lunge * (1.6 if _combo == 3 else 1.0) * k
			if k > 0.0:
				velocity.x = _act_dir.x * s
				velocity.z = _act_dir.z * s
			else:
				planar = planar.move_toward(Vector3.ZERO, friction * delta)
				velocity.x = planar.x
				velocity.z = planar.z
			var win: Vector2 = HIT_WINDOWS[_combo]
			if not _hit_done and u >= win.x and u <= win.y:
				_hit_done = _strike()
			if _combo_queued and _combo < 3 and u >= CHAIN_FRACTION:
				_start_attack(_combo + 1)
				return

	var finished := u >= 1.0
	if _act == Act.BACKFLIP:
		finished = (is_on_floor() and _act_time > 0.3) or _act_time > _act_len + 0.5
	if finished:
		_end_action()


func _end_action() -> void:
	_act = Act.NONE
	if anime_character:
		anime_character.end_action()


func _build_hitbox() -> void:
	_hitbox = Area3D.new()
	_hitbox.name = "SwordHitbox"
	_hitbox.monitoring = true
	_hitbox.monitorable = false
	var shape := CollisionShape3D.new()
	var box := BoxShape3D.new()
	box.size = Vector3(1.5, 1.2, 1.3)
	shape.shape = box
	_hitbox.add_child(shape)
	_hitbox.position = Vector3(0.0, 0.8, 0.75 * _model_forward_sign)
	visual_node.add_child(_hitbox)


## Hits everything in front. Bodies can react by implementing take_hit(damage, from_dir).
## Returns true once something was actually struck so one swing hits once.
func _strike() -> bool:
	var hit_any := false
	for body in _hitbox.get_overlapping_bodies():
		if body == self or not (body is Node3D):
			continue
		if body.has_method("take_hit"):
			body.take_hit(attack_damage * (2 if _combo == 3 else 1), _facing())
		sword_hit.emit(body, _combo)
		hit_any = true
	return hit_any


func _on_dialogue_started() -> void:
	is_in_dialogue = true
	if anime_character and is_on_floor():
		anime_character.play_wave()


func _on_dialogue_ended() -> void:
	is_in_dialogue = false
	_block_jump_until_release = true
	_post_dialogue_jump_cooldown = 0.12


func _is_joy_button_pressed(button: JoyButton) -> bool:
	for dev in Input.get_connected_joypads():
		if Input.is_joy_button_pressed(dev, button):
			return true
	return false


func _get_joy_left_stick(deadzone: float = 0.18) -> Vector2:
	var best := Vector2.ZERO
	for dev in Input.get_connected_joypads():
		var v := Vector2(
			Input.get_joy_axis(dev, JOY_AXIS_LEFT_X),
			Input.get_joy_axis(dev, JOY_AXIS_LEFT_Y)
		)
		var mag := v.length()
		if mag > deadzone:
			var scaled := clampf((mag - deadzone) / (1.0 - deadzone), 0.0, 1.0)
			var candidate := v.normalized() * scaled
			if candidate.length_squared() > best.length_squared():
				best = candidate
	return best
