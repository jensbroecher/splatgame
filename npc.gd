@tool
class_name WorldNPC
extends StaticBody3D

## Reusable interactive NPC with customizable AnimeCharacter appearance & native dialogue.

const AnimeCharScript := preload("res://characters/anime_base/anime_character.gd")

@export var npc_name: String = "Hana":
	set(v):
		npc_name = v
		_update_prompt_text()

@export var accent_color: Color = Color(0.92, 0.46, 0.58)

@export var character_preset: AnimeCharScript.CharacterPreset = AnimeCharScript.CharacterPreset.HANA_FLORIST:
	set(v):
		character_preset = v
		_apply_appearance()

@export_enum("custom_lines", "hana_florist", "celeste_witch", "old_king") var dialogue_topic: String = "custom_lines"

@export_multiline var dialogue_lines: Array[String] = [
	"Hello there! Lovely weather for a walk today.",
	"Feel free to explore the garden!"
]

@onready var visual_node: Node3D = $Visual
@onready var anime_character: Node3D = $Visual/AnimeCharacter
@onready var prompt_pivot: Node3D = $PromptPivot
@onready var prompt_label: Label3D = $PromptPivot/PromptLabel
@onready var interaction_area: Area3D = $InteractionArea

var _player_ref: Node3D = null
var _player_in_range: bool = false
var _is_talking: bool = false
var _prompt_tween: Tween
var _target_yaw: float = 0.0
var _has_target_yaw: bool = false


func _ready() -> void:
	_apply_appearance()
	_update_prompt_text()

	if Engine.is_editor_hint():
		return

	_target_yaw = visual_node.rotation.y

	if interaction_area:
		interaction_area.body_entered.connect(_on_body_entered)
		interaction_area.body_exited.connect(_on_body_exited)

	if has_node("/root/DialogueSystem"):
		get_node("/root/DialogueSystem").dialogue_ended.connect(_on_dialogue_ended)

	if prompt_pivot:
		prompt_pivot.visible = false
		prompt_pivot.scale = Vector3.ZERO


func _process(delta: float) -> void:
	if Engine.is_editor_hint():
		return

	if prompt_pivot and prompt_pivot.visible:
		prompt_pivot.position.y = 1.84 + sin(Time.get_ticks_msec() * 0.005) * 0.05

	if _has_target_yaw and visual_node:
		visual_node.rotation.y = lerp_angle(visual_node.rotation.y, _target_yaw, 10.0 * delta)


func _unhandled_input(event: InputEvent) -> void:
	if Engine.is_editor_hint() or not _player_in_range or _is_talking:
		return
	if has_node("/root/DialogueSystem") and get_node("/root/DialogueSystem").is_active():
		return

	var is_interact: bool = event.is_action_pressed("interact")
	if not is_interact and event is InputEventKey:
		var ke := event as InputEventKey
		is_interact = ke.pressed and not ke.echo and ke.physical_keycode == KEY_E
	elif not is_interact and event is InputEventJoypadButton:
		var jb := event as InputEventJoypadButton
		is_interact = jb.pressed and jb.button_index == JOY_BUTTON_X

	if is_interact:
		get_viewport().set_input_as_handled()
		start_dialogue()


func start_dialogue() -> void:
	if not has_node("/root/DialogueSystem"):
		return

	_is_talking = true
	_show_prompt(false)

	# Smoothly turn toward the player and wave!
	if _player_ref != null:
		var to_player := _player_ref.global_position - global_position
		if Vector2(to_player.x, to_player.z).length_squared() > 0.001:
			# Convert world direction into local space of this NPC root
			var local_dir := global_transform.basis.inverse() * to_player
			_target_yaw = atan2(local_dir.x, local_dir.z)
			_has_target_yaw = true

	if anime_character and anime_character.has_method("play_wave"):
		anime_character.play_wave()

	var ds := get_node("/root/DialogueSystem")
	match dialogue_topic:
		"hana_florist":
			ds.start_conversation(npc_name, _build_hana_dialogue(), accent_color)
		"celeste_witch":
			ds.start_conversation(npc_name, _build_celeste_dialogue(), accent_color)
		"old_king":
			ds.start_conversation(npc_name, _build_old_king_dialogue(), accent_color)
		_:
			ds.start_simple(npc_name, dialogue_lines, accent_color)


func _build_hana_dialogue() -> Dictionary:
	return {
		"start": [
			"Oh, hi there! I'm Hana — I look after the wildflowers and cherry blossoms here.",
			{
				"prompt": "Isn't the breeze so nice today?",
				"choices": [
					{"label": "I love your beret and outfit!", "next": "outfit", "action": _cheer},
					{"label": "Where does that stone arch lead?", "next": "arch"},
					{"label": "See you around, Hana!", "next": "bye"},
				]
			}
		],
		"outfit": [
			"Aww, thank you! Puff sleeves and a cozy beret keep the sun off while gardening.",
			"Did you notice everyone in town can mix and match different clothes, hair, and accessories now?",
			{"next": "bye"}
		],
		"arch": [
			"Beyond the old stone arch lies the pine grove down in the valley.",
			"Celeste over on the meadow was just studying the stars above it!",
			{"next": "bye"}
		],
		"bye": [
			"Take care! Come chat anytime you pass through the garden!"
		]
	}


func _build_celeste_dialogue() -> Dictionary:
	return {
		"start": [
			"Hmm? Ah, greetings, traveler! Name's Celeste — wandering mage at your service.",
			{
				"prompt": "Curious about my research?",
				"choices": [
					{"label": "Cool witch hat! Are you casting spells?", "next": "hat", "action": _cheer},
					{"label": "Any tips for exploring?", "next": "tips"},
					{"label": "Safe travels!", "next": "bye"},
				]
			}
		],
		"hat": [
			"Hehe, a proper mage never leaves home without a wide-brimmed hat!",
			"Right now I'm just admiring how cleanly our cel-shaded outfits blend with the Gaussian Splat trees.",
			{"next": "bye"}
		],
		"tips": [
			"Hold [Ctrl] if you want to take a slow scenic stroll, or [Space] to hop over ledges!",
			"And press [F] anytime if you feel like waving back!",
			{"next": "bye"}
		],
		"bye": [
			"May the starlight guide your steps, traveler!"
		]
	}


func _build_old_king_dialogue() -> Dictionary:
	return {
		"start": [
			"Ho ho! Well met, young traveler. I am Aldric — once sovereign of these ancient hills, now merely a keeper of its quiet stories.",
			{
				"prompt": "What brings you before an old king's gaze?",
				"choices": [
					{"label": "That's a magnificent crown and beard!", "next": "crown", "action": _cheer},
					{"label": "Tell me about the Sanctuary Arch.", "next": "sanctuary"},
					{"label": "Farewell, Your Majesty!", "next": "bye"},
				]
			}
		],
		"crown": [
			"Haha! A heavy bit of gold to carry on a stroll, I admit — though my royal cloak keeps the valley breeze at bay.",
			"As for the beard, it took sixty winters of patience to grow to such regal proportions!",
			{"next": "bye"}
		],
		"sanctuary": [
			"Climb the northern steps past the cherry trees and you will find the Sanctuary Arch.",
			"Through its shimmering gate lies the Sunken Garden — a place my ancestors built long before my reign.",
			{"next": "bye"}
		],
		"bye": [
			"Walk with courage and curiosity, traveler. The realm is yours to explore!"
		]
	}


func _cheer() -> void:
	if anime_character and anime_character.has_method("play_wave"):
		anime_character.play_wave()


func _apply_appearance() -> void:
	var ac := get_node_or_null("Visual/AnimeCharacter")
	if ac != null and character_preset != AnimeCharScript.CharacterPreset.CUSTOM:
		ac.preset = character_preset


func _update_prompt_text() -> void:
	var lbl := get_node_or_null("PromptPivot/PromptLabel") as Label3D
	if lbl:
		lbl.text = "[E] " + (npc_name if not npc_name.is_empty() else "Talk")


func _show_prompt(show_it: bool) -> void:
	if prompt_pivot == null:
		return
	if _prompt_tween and _prompt_tween.is_valid():
		_prompt_tween.kill()
	_prompt_tween = create_tween()
	if show_it:
		prompt_pivot.visible = true
		_prompt_tween.tween_property(prompt_pivot, "scale", Vector3.ONE, 0.18).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	else:
		_prompt_tween.tween_property(prompt_pivot, "scale", Vector3.ZERO, 0.14).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_IN)
		_prompt_tween.tween_callback(func():
			if not _player_in_range or _is_talking:
				prompt_pivot.visible = false
		)


func _on_body_entered(body: Node3D) -> void:
	if body.is_in_group("player") or body.name == "Player":
		_player_ref = body
		_player_in_range = true
		if not _is_talking:
			_show_prompt(true)


func _on_body_exited(body: Node3D) -> void:
	if body.is_in_group("player") or body.name == "Player":
		_player_in_range = false
		_show_prompt(false)


func _on_dialogue_ended() -> void:
	if _is_talking:
		_is_talking = false
		if _player_in_range:
			_show_prompt(true)
