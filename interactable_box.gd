extends StaticBody3D

@onready var box_mesh: MeshInstance3D = $BoxMeshInstance
@onready var prompt_pivot: Node3D = $PromptPivot
@onready var interaction_area: Area3D = $InteractionArea

var player_in_range: bool = false
var is_talking: bool = false
var prompt_tween: Tween
var box_tween: Tween

const COLOR_PALETTE: Array[Color] = [
	Color(0.85, 0.55, 0.22), # Warm golden amber
	Color(0.25, 0.75, 0.65), # Turquoise / Emerald
	Color(0.72, 0.32, 0.82), # Royal Purple
	Color(0.92, 0.35, 0.35), # Crimson Coral
	Color(0.28, 0.62, 0.95), # Sky Azure
	Color(0.95, 0.82, 0.25), # Sunshine Gold
]
var color_index: int = 0


func _ready() -> void:
	if box_mesh and box_mesh.get_surface_override_material(0):
		box_mesh.set_surface_override_material(0, box_mesh.get_surface_override_material(0).duplicate())
	elif box_mesh and box_mesh.material_override:
		box_mesh.material_override = box_mesh.material_override.duplicate()
	else:
		var mat := StandardMaterial3D.new()
		mat.albedo_color = COLOR_PALETTE[0]
		mat.roughness = 0.4
		mat.metallic = 0.1
		box_mesh.material_override = mat

	interaction_area.body_entered.connect(_on_body_entered)
	interaction_area.body_exited.connect(_on_body_exited)

	if has_node("/root/DialogueSystem"):
		get_node("/root/DialogueSystem").dialogue_ended.connect(_on_dialogue_ended)

	if prompt_pivot:
		prompt_pivot.visible = false
		prompt_pivot.scale = Vector3.ZERO


func _process(_delta: float) -> void:
	if prompt_pivot and prompt_pivot.visible:
		prompt_pivot.position.y = 1.3 + sin(Time.get_ticks_msec() * 0.005) * 0.06


func _unhandled_input(event: InputEvent) -> void:
	if not player_in_range or is_talking:
		return
	if has_node("/root/DialogueSystem") and get_node("/root/DialogueSystem").is_active():
		return

	var is_interact: bool = event.is_action_pressed("interact")
	if not is_interact and event is InputEventKey:
		var key_event: InputEventKey = event as InputEventKey
		is_interact = key_event.pressed and not key_event.echo and key_event.physical_keycode == KEY_E
	elif not is_interact and event is InputEventJoypadButton:
		var jb := event as InputEventJoypadButton
		is_interact = jb.pressed and jb.button_index == JOY_BUTTON_X

	if is_interact:
		get_viewport().set_input_as_handled()
		start_dialogue()


func start_dialogue() -> void:
	if not has_node("/root/DialogueSystem"):
		return
	is_talking = true
	_animate_bounce()
	_show_prompt(false)

	var ds := get_node("/root/DialogueSystem")
	var branches := {
		"start": [
			"Greetings, traveler! I'm the Mysterious Box of this garden.",
			{
				"prompt": "What would you like me to do?",
				"choices": [
					{"label": "Change your color!", "next": "recolor", "action": change_color},
					{"label": "Tell me about this world.", "next": "secret"},
					{"label": "Goodbye!", "next": "bye"},
				]
			}
		],
		"recolor": [
			"Ta-da! A fresh coat of paint just for you!",
			{"next": "more"}
		],
		"secret": [
			"The trees, flowers, and stone arches around us are rendered with 3D Gaussian Splats!",
			"Meanwhile, you and the villagers are crisp cel-shaded 3D meshes right inside the same depth buffer.",
			{"next": "more"}
		],
		"more": [
			{
				"prompt": "Anything else?",
				"choices": [
					{"label": "Another color please!", "next": "recolor", "action": change_color},
					{"label": "That's all, thanks!", "next": "bye"},
				]
			}
		],
		"bye": [
			"Have a lovely stroll! Go say hi to the villagers nearby too!"
		]
	}
	ds.start_conversation("Mysterious Box", branches, COLOR_PALETTE[color_index])


func change_color() -> void:
	color_index = (color_index + 1) % COLOR_PALETTE.size()
	var next_color: Color = COLOR_PALETTE[color_index]

	var mat: StandardMaterial3D = null
	if box_mesh.material_override is StandardMaterial3D:
		mat = box_mesh.material_override as StandardMaterial3D
	elif box_mesh.get_surface_override_material(0) is StandardMaterial3D:
		mat = box_mesh.get_surface_override_material(0) as StandardMaterial3D

	if mat:
		var tween := create_tween().set_parallel(true)
		tween.tween_property(mat, "albedo_color", next_color, 0.4).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)

	_animate_bounce()


func _animate_bounce() -> void:
	if box_tween and box_tween.is_valid():
		box_tween.kill()
	box_tween = create_tween()
	box_tween.tween_property(box_mesh, "scale", Vector3(1.2, 0.75, 1.2), 0.1).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
	box_tween.tween_property(box_mesh, "scale", Vector3(0.9, 1.25, 0.9), 0.15).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
	box_tween.tween_property(box_mesh, "scale", Vector3(1.0, 1.0, 1.0), 0.2).set_trans(Tween.TRANS_ELASTIC).set_ease(Tween.EASE_OUT)


func _show_prompt(show_it: bool) -> void:
	if prompt_tween and prompt_tween.is_valid():
		prompt_tween.kill()
	prompt_tween = create_tween()
	if show_it:
		prompt_pivot.visible = true
		prompt_tween.tween_property(prompt_pivot, "scale", Vector3.ONE, 0.2).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	else:
		prompt_tween.tween_property(prompt_pivot, "scale", Vector3.ZERO, 0.15).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_IN)
		prompt_tween.tween_callback(func():
			if not player_in_range or is_talking:
				prompt_pivot.visible = false
		)


func _on_body_entered(body: Node3D) -> void:
	if body.is_in_group("player") or body.name == "Player":
		player_in_range = true
		if not is_talking:
			_show_prompt(true)


func _on_body_exited(body: Node3D) -> void:
	if body.is_in_group("player") or body.name == "Player":
		player_in_range = false
		_show_prompt(false)


func _on_dialogue_ended() -> void:
	if is_talking:
		is_talking = false
		if player_in_range:
			_show_prompt(true)
