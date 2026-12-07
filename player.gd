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

	if Engine.has_singleton("DialogueManager"):
		var dm: Node = Engine.get_singleton("DialogueManager")
		dm.dialogue_started.connect(_on_dialogue_started)
		dm.dialogue_ended.connect(_on_dialogue_ended)
	elif has_node("/root/DialogueManager"):
		var dm: Node = get_node("/root/DialogueManager")
		dm.dialogue_started.connect(_on_dialogue_started)
		dm.dialogue_ended.connect(_on_dialogue_ended)


func _unhandled_input(event: InputEvent) -> void:
	if is_in_dialogue:
		return
	if event is InputEventKey:
		var ke := event as InputEventKey
		if ke.pressed and not ke.echo and (ke.physical_keycode == KEY_F or ke.physical_keycode == KEY_E):
			if is_on_floor() and anime_character:
				anime_character.play_wave()


func _physics_process(delta: float) -> void:
	if not is_on_floor():
		velocity.y -= gravity * delta

	var jump_pressed := false
	if not is_in_dialogue:
		jump_pressed = Input.is_key_pressed(KEY_SPACE) or Input.is_action_just_pressed("ui_accept")
	if is_on_floor() and jump_pressed:
		velocity.y = jump_velocity

	var input_x: float = 0.0
	var input_z: float = 0.0
	if not is_in_dialogue:
		if Input.is_key_pressed(KEY_D) or Input.is_key_pressed(KEY_RIGHT) or Input.is_action_pressed("ui_right"):
			input_x += 1.0
		if Input.is_key_pressed(KEY_A) or Input.is_key_pressed(KEY_LEFT) or Input.is_action_pressed("ui_left"):
			input_x -= 1.0
		if Input.is_key_pressed(KEY_S) or Input.is_key_pressed(KEY_DOWN) or Input.is_action_pressed("ui_down"):
			input_z += 1.0
		if Input.is_key_pressed(KEY_W) or Input.is_key_pressed(KEY_UP) or Input.is_action_pressed("ui_up"):
			input_z -= 1.0

	var input_dir := Vector2(input_x, input_z).normalized()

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

	# Hold Shift or Ctrl to walk gently; default WASD runs briskly
	var desired_max_speed := walk_speed if Input.is_key_pressed(KEY_CTRL) else speed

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


func _on_dialogue_started(_resource) -> void:
	is_in_dialogue = true
	if anime_character and is_on_floor():
		anime_character.play_wave()


func _on_dialogue_ended(_resource) -> void:
	is_in_dialogue = false
