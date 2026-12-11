extends CharacterBody3D

@export var speed: float = 5.8
@export var walk_speed: float = 3.0
@export var run_threshold: float = 4.2
@export var acceleration: float = 24.0
@export var friction: float = 20.0
@export var jump_velocity: float = 5.5
@export var rotation_speed: float = 12.0

@onready var visual_node: Node3D = $Visual
@onready var anime_character: Node3D = $Visual/AnimeCharacter

var gravity: float = ProjectSettings.get_setting("physics/3d/default_gravity", 9.8)
var is_in_dialogue: bool = false
var _block_jump_until_release: bool = false
var _post_dialogue_jump_cooldown: float = 0.0
var _model_forward_sign: float = 1.0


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
		wave_pressed = ke.pressed and not ke.echo and ke.physical_keycode == KEY_F
	elif event is InputEventJoypadButton:
		var jb := event as InputEventJoypadButton
		wave_pressed = jb.pressed and jb.button_index == JOY_BUTTON_Y
	if wave_pressed and is_on_floor() and anime_character:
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
	if is_on_floor() and jump_pressed:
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

	if move_dir.length_squared() > 0.01:
		var target_vel := move_dir * desired_max_speed
		velocity.x = move_toward(velocity.x, target_vel.x, acceleration * delta)
		velocity.z = move_toward(velocity.z, target_vel.z, acceleration * delta)
		if visual_node:
			var target_angle := atan2(_model_forward_sign * move_dir.x, _model_forward_sign * move_dir.z)
			visual_node.rotation.y = lerp_angle(visual_node.rotation.y, target_angle, rotation_speed * delta)
	else:
		velocity.x = move_toward(velocity.x, 0.0, friction * delta)
		velocity.z = move_toward(velocity.z, 0.0, friction * delta)

	move_and_slide()

	var planar := Vector2(velocity.x, velocity.z).length()
	if anime_character:
		anime_character.update_locomotion(planar, is_on_floor(), velocity.y, walk_speed, run_threshold)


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
