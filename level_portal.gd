extends Area3D

## Walk-through level passage. Place one at each side of a link and give
## them matching spawn_tag / target_spawn values.

@export_file("*.tscn") var target_scene: String = ""
@export var spawn_tag: StringName = &""
@export var target_spawn: StringName = &""
@export var arrival_offset: Vector3 = Vector3(0.0, 0.2, 2.4)
@export var portal_title: String = "Passage"
@export var portal_color: Color = Color(0.20, 0.90, 0.75)
@export var reentry_delay: float = 0.9

static var pending_spawn: StringName = &""
static var _changing := false

var _armed := false

@onready var _title: Label3D = $Title
@onready var _light: OmniLight3D = $Light


func _ready() -> void:
	_changing = false
	body_entered.connect(_on_body_entered)
	if _title != null:
		_title.text = portal_title
	if _light != null:
		_light.light_color = portal_color

	if spawn_tag != &"" and pending_spawn == spawn_tag:
		pending_spawn = &""
		call_deferred("_arrive")

	# Warm the destination in the background while the stage is being played,
	# so stepping through the gate is a short black screen instead of a long one.
	SceneTransition.prefetch(target_scene)

	await get_tree().create_timer(reentry_delay).timeout
	_armed = true


func _arrive() -> void:
	_place_player()


func _place_player() -> void:
	var player := get_tree().get_first_node_in_group("player") as Node3D
	if player == null:
		return
	player.global_position = global_transform * arrival_offset
	if player is CharacterBody3D:
		player.velocity = Vector3.ZERO
	var cam := get_viewport().get_camera_3d()
	if cam != null and cam.has_method("_snap_to_target"):
		cam.call("_snap_to_target")


func _on_body_entered(body: Node3D) -> void:
	if not _armed or _changing:
		return
	if SceneTransition.is_busy():
		return
	if not body.is_in_group("player"):
		return
	if target_scene.is_empty() or not ResourceLoader.exists(target_scene):
		push_warning("LevelPortal: target scene not found: %s" % target_scene)
		return
	_changing = true
	pending_spawn = target_spawn
	# The stage keeps simulating while the screen fades out; don't let the
	# player walk on (and re-trigger anything) after leaving through the gate.
	if body is CharacterBody3D:
		(body as CharacterBody3D).velocity = Vector3.ZERO
	body.set_physics_process(false)
	SceneTransition.change_scene(target_scene, 0.35, 0.55)