@tool
class_name AnimeCharacter
extends Node3D

## Modular anime base character controller (@tool).
## Supports masculine & feminine body/face styles, modular hairstyles, outfits, and accessories.

const CEL_SHADER := preload("res://characters/anime_base/anime_cel.gdshader")
const FACE_SHADER := preload("res://characters/anime_base/anime_face.gdshader")
const MeshBuilder := preload("res://characters/anime_base/anime_mesh_builder.gd")
const AnimBuilder := preload("res://characters/anime_base/anime_animation_builder.gd")
const SwordBuilder := preload("res://characters/anime_base/sword_builder.gd")

## Where the sword sits when held (RightHand bone space) and when sheathed on the back (Chest).
const SWORD_HAND_POS := Vector3(0.0, 0.0, 0.0)
const SWORD_HAND_ROT_DEG := Vector3(100.0, 0.0, 0.0)
const SWORD_BACK_POS := Vector3(0.03, 0.02, -0.12)
const SWORD_BACK_ROT_DEG := Vector3(0.0, 0.0, -35.0)
## Fraction of the "draw" animation at which the sword jumps between back and hand.
const DRAW_SWAP_FRACTION := 0.45

enum CharacterPreset {
	CUSTOM = 0,
	SKY_ADVENTURER = 1,
	HANA_FLORIST = 2,
	SAKURA_STUDENT = 3,
	FOREST_RANGER = 4,
	COZY_STREETWEAR = 5,
	STARLIGHT_WITCH = 6,
	TOWN_SCHOLAR = 7,
	OLD_KING = 8,
}

@export var preset: CharacterPreset = CharacterPreset.SKY_ADVENTURER:
	set(v):
		preset = v
		if v != CharacterPreset.CUSTOM:
			_apply_preset_values(v)
			notify_property_list_changed()
		_queue_rebuild()

@export_group("Wardrobe, Body & Hair")
@export var body_type: MeshBuilder.BodyType = MeshBuilder.BodyType.MASCULINE:
	set(v):
		body_type = v
		_queue_rebuild()

@export var hair_style: MeshBuilder.HairStyle = MeshBuilder.HairStyle.SPIKY_LAYERED:
	set(v):
		hair_style = v
		_queue_rebuild()

@export var top_style: MeshBuilder.TopStyle = MeshBuilder.TopStyle.TUNIC_BELTED:
	set(v):
		top_style = v
		_queue_rebuild()

@export var bottom_style: MeshBuilder.BottomStyle = MeshBuilder.BottomStyle.ADVENTURER_SHORTS:
	set(v):
		bottom_style = v
		_queue_rebuild()

@export var shoe_style: MeshBuilder.ShoeStyle = MeshBuilder.ShoeStyle.ADVENTURER_BOOTS:
	set(v):
		shoe_style = v
		_queue_rebuild()

@export var accessory_style: MeshBuilder.AccessoryStyle = MeshBuilder.AccessoryStyle.ADVENTURER_BACKPACK:
	set(v):
		accessory_style = v
		_queue_rebuild()

@export_group("Body & Face")
@export var skin_color: Color = Color(0.99, 0.87, 0.80, 1.0):
	set(v):
		skin_color = v
		_update_materials()

@export var eye_color: Color = Color(0.20, 0.56, 0.90, 1.0):
	set(v):
		eye_color = v
		_update_materials()

@export_range(0.0, 1.0, 0.01) var blush_strength: float = 0.34:
	set(v):
		blush_strength = v
		_update_materials()

@export_range(0.80, 1.20, 0.01) var eye_scale: float = 1.0:
	set(v):
		eye_scale = v
		_update_materials()

@export_group("Hair Colors")
@export var hair_color: Color = Color(0.34, 0.21, 0.16, 1.0):
	set(v):
		hair_color = v
		_update_materials()

@export var hair_tip_color: Color = Color(0.54, 0.35, 0.24, 1.0):
	set(v):
		hair_tip_color = v
		_update_materials()

@export var hair_accessory_color: Color = Color(0.90, 0.32, 0.36, 1.0):
	set(v):
		hair_accessory_color = v
		_update_materials()

@export_group("Outfit Colors")
@export var top_primary_color: Color = Color(0.23, 0.45, 0.78, 1.0):
	set(v):
		top_primary_color = v
		_update_materials()

@export var top_secondary_color: Color = Color(0.95, 0.94, 0.90, 1.0):
	set(v):
		top_secondary_color = v
		_update_materials()

@export var top_detail_color: Color = Color(0.88, 0.70, 0.26, 1.0):
	set(v):
		top_detail_color = v
		_update_materials()

@export var bottom_primary_color: Color = Color(0.22, 0.26, 0.35, 1.0):
	set(v):
		bottom_primary_color = v
		_update_materials()

@export var bottom_secondary_color: Color = Color(0.86, 0.84, 0.78, 1.0):
	set(v):
		bottom_secondary_color = v
		_update_materials()

@export var shoe_primary_color: Color = Color(0.38, 0.23, 0.15, 1.0):
	set(v):
		shoe_primary_color = v
		_update_materials()

@export var shoe_secondary_color: Color = Color(0.88, 0.84, 0.76, 1.0):
	set(v):
		shoe_secondary_color = v
		_update_materials()

@export var shoe_detail_color: Color = Color(0.88, 0.72, 0.28, 1.0):
	set(v):
		shoe_detail_color = v
		_update_materials()

@export_group("Accessory Colors")
@export var accessory_primary_color: Color = Color(0.46, 0.28, 0.17, 1.0):
	set(v):
		accessory_primary_color = v
		_update_materials()

@export var accessory_secondary_color: Color = Color(0.66, 0.44, 0.26, 1.0):
	set(v):
		accessory_secondary_color = v
		_update_materials()

@export var accessory_detail_color: Color = Color(0.92, 0.76, 0.28, 1.0):
	set(v):
		accessory_detail_color = v
		_update_materials()

@export_group("Animation & Expression")
@export var auto_blink: bool = true
@export_enum("idle", "walk", "run", "jump", "fall", "wave", "roll", "slide", "backflip", "draw", "attack1", "attack2", "attack3") var editor_preview_anim: String = "idle":
	set(v):
		editor_preview_anim = v
		if Engine.is_editor_hint() and _anim_player and _anim_player.has_animation(v):
			_anim_player.play(v)

var _skeleton: Skeleton3D
var _skin: Skin
var _head_mi: MeshInstance3D
var _body_mi: MeshInstance3D
var _hair_mi: MeshInstance3D
var _top_mi: MeshInstance3D
var _bottom_mi: MeshInstance3D
var _shoes_mi: MeshInstance3D
var _acc_mi: MeshInstance3D
var _anim_player: AnimationPlayer

var _face_mat: ShaderMaterial
var _body_mat: ShaderMaterial
var _hair_mat: ShaderMaterial
var _top_mat: ShaderMaterial
var _bottom_mat: ShaderMaterial
var _shoes_mat: ShaderMaterial
var _acc_mat: ShaderMaterial

var _rebuild_pending: bool = false
var _blink_timer: float = 2.8
var _blink_phase: float = -1.0
var _blink_duration: float = 0.14
var _happy_timer: float = 0.0
var _is_waving: bool = false
var _action: String = ""
var _action_left: float = 0.0
var _sword: Node3D
var _sword_hand: BoneAttachment3D
var _sword_back: BoneAttachment3D
var _sword_equipped: bool = false
var _sword_swap_left: float = -1.0
var _sword_swap_to_hand: bool = false


func _ready() -> void:
	if preset != CharacterPreset.CUSTOM:
		_apply_preset_values(preset)
	_rebuild_now()
	if _anim_player:
		var start_anim := editor_preview_anim if Engine.is_editor_hint() else "idle"
		if _anim_player.has_animation(start_anim):
			_anim_player.play(start_anim)


func _process(delta: float) -> void:
	if _rebuild_pending:
		_rebuild_now()

	_update_face_animation(delta)

	if _is_waving and _anim_player:
		if not _anim_player.is_playing() or _anim_player.current_animation != "wave":
			_is_waving = false

	if _action != "":
		_action_left -= delta
		if _action_left <= 0.0:
			_action = ""
	if _sword_swap_left >= 0.0:
		_sword_swap_left -= delta
		if _sword_swap_left < 0.0:
			_attach_sword(_sword_swap_to_hand)


# ─── Public Animation & Emote API ────────────────────────────────────────────

func get_animation_player() -> AnimationPlayer:
	return _anim_player


func is_playing_action() -> bool:
	return _is_waving or _action != ""


## Plays a one-shot action animation ("roll", "slide", "backflip", "attack1"...). Locomotion
## animations stay suppressed until it finishes or end_action() is called.
func play_action(anim_name: String, speed: float = 1.0, backwards: bool = false, blend: float = 0.08) -> void:
	if _anim_player == null or not _anim_player.has_animation(anim_name):
		return
	_is_waving = false
	_action = anim_name
	_action_left = _anim_player.get_animation(anim_name).length / maxf(speed, 0.01)
	_anim_player.speed_scale = speed
	if backwards:
		_anim_player.play_backwards(anim_name, blend)
	else:
		_anim_player.play(anim_name, blend)


func end_action() -> void:
	_action = ""
	_action_left = 0.0


func get_action_length(anim_name: String) -> float:
	if _anim_player == null or not _anim_player.has_animation(anim_name):
		return 0.0
	return _anim_player.get_animation(anim_name).length


# ─── Sword ───────────────────────────────────────────────────────────────────

func is_sword_equipped() -> bool:
	return _sword_equipped


## Draws (on=true) or sheathes the sword, with the draw animation when animate is set.
## Returns the time the action takes.
func set_sword_equipped(on: bool, animate: bool = true) -> float:
	if _sword == null or on == _sword_equipped:
		return 0.0
	_sword_equipped = on
	if animate and _anim_player and _anim_player.has_animation("draw"):
		var len := get_action_length("draw")
		play_action("draw", 1.0, not on, 0.1)
		_sword_swap_to_hand = on
		_sword_swap_left = len * (DRAW_SWAP_FRACTION if on else 1.0 - DRAW_SWAP_FRACTION)
		return len
	_attach_sword(on)
	return 0.0


func _attach_sword(to_hand: bool) -> void:
	_sword_swap_left = -1.0
	var slot: BoneAttachment3D = _sword_hand if to_hand else _sword_back
	if _sword == null or slot == null:
		return
	if _sword.get_parent() != slot:
		if _sword.get_parent():
			_sword.get_parent().remove_child(_sword)
		slot.add_child(_sword)
	if to_hand:
		_sword.position = SWORD_HAND_POS
		_sword.rotation_degrees = SWORD_HAND_ROT_DEG
	else:
		_sword.position = SWORD_BACK_POS
		_sword.rotation_degrees = SWORD_BACK_ROT_DEG


func _setup_sword() -> void:
	for n in [_sword_hand, _sword_back]:
		if is_instance_valid(n):
			n.free()
	if is_instance_valid(_sword) and _sword.get_parent() == null:
		_sword.free()
	_sword_hand = BoneAttachment3D.new()
	_sword_hand.name = "SwordHand"
	_sword_hand.bone_name = "RightHand"
	_skeleton.add_child(_sword_hand)
	_sword_back = BoneAttachment3D.new()
	_sword_back.name = "SwordBack"
	_sword_back.bone_name = "Chest"
	_skeleton.add_child(_sword_back)
	_sword = SwordBuilder.build_sword()
	_attach_sword(_sword_equipped)


func play_wave() -> void:
	if _anim_player == null or not _anim_player.has_animation("wave"):
		return
	_is_waving = true
	_happy_timer = 1.45
	_anim_player.speed_scale = 1.0
	_anim_player.play("wave", 0.16)


func set_cheerful(duration: float = 1.6) -> void:
	_happy_timer = maxf(_happy_timer, duration)


func update_locomotion(planar_speed: float, on_floor: bool, vel_y: float, walk_ref: float = 3.2, run_threshold: float = 4.6) -> void:
	if _anim_player == null:
		return

	if _action != "":
		return

	if _is_waving:
		if planar_speed > 0.35 or not on_floor:
			_is_waving = false
			_happy_timer = 0.0
		else:
			return

	if not on_floor:
		_anim_player.speed_scale = 1.0
		if vel_y > 0.8:
			if _anim_player.current_animation != "jump":
				_anim_player.play("jump", 0.12)
		else:
			if _anim_player.current_animation != "fall":
				_anim_player.play("fall", 0.20)
		return

	if planar_speed > run_threshold:
		var run_scale := clampf(planar_speed / 6.0, 0.80, 1.35)
		if _anim_player.current_animation != "run":
			_anim_player.play("run", 0.16)
		_anim_player.speed_scale = run_scale
	elif planar_speed > 0.28:
		var walk_scale := clampf(planar_speed / maxf(walk_ref, 0.1), 0.65, 1.40)
		if _anim_player.current_animation != "walk":
			_anim_player.play("walk", 0.18)
		_anim_player.speed_scale = walk_scale
	else:
		if _anim_player.current_animation != "idle":
			_anim_player.play("idle", 0.22)
		_anim_player.speed_scale = 1.0


# ─── Blinking & Expression Logic ─────────────────────────────────────────────

func _update_face_animation(delta: float) -> void:
	if _face_mat == null:
		return

	if _happy_timer > 0.0:
		_happy_timer = maxf(0.0, _happy_timer - delta)
		var happy_w := smoothstep(0.0, 0.18, _happy_timer)
		_face_mat.set_shader_parameter("happy_eyes", 1.0 if _happy_timer > 0.2 else 0.0)
		_face_mat.set_shader_parameter("smile", lerpf(0.25, 0.92, happy_w))
		_face_mat.set_shader_parameter("blink", 0.0)
		return
	else:
		_face_mat.set_shader_parameter("happy_eyes", 0.0)
		_face_mat.set_shader_parameter("smile", 0.25)

	if not auto_blink:
		_face_mat.set_shader_parameter("blink", 0.0)
		return

	if _blink_phase >= 0.0:
		_blink_phase += delta / _blink_duration
		if _blink_phase >= 1.0:
			_blink_phase = -1.0
			_face_mat.set_shader_parameter("blink", 0.0)
			_blink_timer = 0.16 if randf() < 0.18 else randf_range(2.4, 5.0)
		else:
			var b := sin(_blink_phase * PI)
			_face_mat.set_shader_parameter("blink", clampf(b * 1.12, 0.0, 1.0))
	else:
		_blink_timer -= delta
		if _blink_timer <= 0.0:
			_blink_phase = 0.0


# ─── Node Setup, Mesh Building & Materials ───────────────────────────────────

func _queue_rebuild() -> void:
	_rebuild_pending = true
	if is_inside_tree():
		call_deferred("_deferred_rebuild")


func _deferred_rebuild() -> void:
	if _rebuild_pending:
		_rebuild_now()


func _rebuild_now() -> void:
	_rebuild_pending = false
	_ensure_nodes()
	_ensure_materials()

	MeshBuilder.populate_skeleton(_skeleton)
	_skin = _skeleton.create_skin_from_rest_transforms()

	_head_mi.mesh = MeshBuilder.build_head_mesh()
	_body_mi.mesh = MeshBuilder.build_body_mesh_filtered(top_style, bottom_style, shoe_style, body_type)
	_hair_mi.mesh = MeshBuilder.build_hair_mesh(hair_style)
	_top_mi.mesh = MeshBuilder.build_top_mesh(top_style, body_type)
	_bottom_mi.mesh = MeshBuilder.build_bottom_mesh(bottom_style)
	_shoes_mi.mesh = MeshBuilder.build_shoes_mesh(shoe_style)
	_acc_mi.mesh = MeshBuilder.build_accessory_mesh(accessory_style)

	for mi in [_head_mi, _body_mi, _hair_mi, _top_mi, _bottom_mi, _shoes_mi, _acc_mi]:
		mi.skin = _skin
		mi.skeleton = mi.get_path_to(_skeleton)
		mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_ON

	_head_mi.material_override = _face_mat
	_body_mi.material_override = _body_mat
	_hair_mi.material_override = _hair_mat
	_top_mi.material_override = _top_mat
	_bottom_mi.material_override = _bottom_mat
	_shoes_mi.material_override = _shoes_mat
	_acc_mi.material_override = _acc_mat

	_update_materials()
	_rebuild_animations()
	_setup_sword()


func _ensure_nodes() -> void:
	_skeleton = _get_or_make_node("GeneralSkeleton", "Skeleton3D") as Skeleton3D
	_body_mi = _get_or_make_node("BodyMesh", "MeshInstance3D") as MeshInstance3D
	_head_mi = _get_or_make_node("HeadMesh", "MeshInstance3D") as MeshInstance3D
	_hair_mi = _get_or_make_node("HairMesh", "MeshInstance3D") as MeshInstance3D
	_top_mi = _get_or_make_node("TopMesh", "MeshInstance3D") as MeshInstance3D
	_bottom_mi = _get_or_make_node("BottomMesh", "MeshInstance3D") as MeshInstance3D
	_shoes_mi = _get_or_make_node("ShoesMesh", "MeshInstance3D") as MeshInstance3D
	_acc_mi = _get_or_make_node("AccessoryMesh", "MeshInstance3D") as MeshInstance3D
	_anim_player = _get_or_make_node("AnimationPlayer", "AnimationPlayer") as AnimationPlayer


func _get_or_make_node(node_name: String, type_name: String) -> Node:
	var existing := get_node_or_null(node_name)
	if existing != null:
		return existing
	var n: Node
	match type_name:
		"Skeleton3D":
			n = Skeleton3D.new()
		"MeshInstance3D":
			n = MeshInstance3D.new()
		"AnimationPlayer":
			n = AnimationPlayer.new()
		_:
			n = Node3D.new()
	n.name = node_name
	add_child(n)
	return n


func _ensure_materials() -> void:
	if _face_mat == null:
		_face_mat = ShaderMaterial.new()
		_face_mat.shader = FACE_SHADER
	if _body_mat == null:
		_body_mat = ShaderMaterial.new()
		_body_mat.shader = CEL_SHADER
	if _hair_mat == null:
		_hair_mat = ShaderMaterial.new()
		_hair_mat.shader = CEL_SHADER
	if _top_mat == null:
		_top_mat = ShaderMaterial.new()
		_top_mat.shader = CEL_SHADER
	if _bottom_mat == null:
		_bottom_mat = ShaderMaterial.new()
		_bottom_mat.shader = CEL_SHADER
	if _shoes_mat == null:
		_shoes_mat = ShaderMaterial.new()
		_shoes_mat.shader = CEL_SHADER
	if _acc_mat == null:
		_acc_mat = ShaderMaterial.new()
		_acc_mat.shader = CEL_SHADER


func _update_materials() -> void:
	if _face_mat == null:
		return

	var fem_val := 1.0 if body_type == MeshBuilder.BodyType.FEMININE else 0.0
	var skin_shadow := Color(0.88, 0.65, 0.62, 1.0)
	_face_mat.set_shader_parameter("skin_color", skin_color)
	_face_mat.set_shader_parameter("skin_shadow_tint", skin_shadow)
	_face_mat.set_shader_parameter("eye_color", eye_color)
	_face_mat.set_shader_parameter("brow_color", hair_color.darkened(0.22))
	_face_mat.set_shader_parameter("blush_strength", blush_strength)
	_face_mat.set_shader_parameter("eye_scale", eye_scale)
	_face_mat.set_shader_parameter("feminine_face", fem_val)

	_body_mat.set_shader_parameter("primary_color", skin_color)
	_body_mat.set_shader_parameter("secondary_color", skin_color)
	_body_mat.set_shader_parameter("detail_color", skin_color)
	_body_mat.set_shader_parameter("shadow_tint", skin_shadow)
	_body_mat.set_shader_parameter("hair_sheen", 0.0)
	_body_mat.set_shader_parameter("rim_strength", 0.16)

	_hair_mat.set_shader_parameter("primary_color", hair_color)
	_hair_mat.set_shader_parameter("secondary_color", hair_tip_color)
	_hair_mat.set_shader_parameter("detail_color", hair_accessory_color)
	_hair_mat.set_shader_parameter("shadow_tint", Color(0.68, 0.62, 0.80, 1.0))
	_hair_mat.set_shader_parameter("hair_sheen", 0.42)
	_hair_mat.set_shader_parameter("rim_strength", 0.25)

	_top_mat.set_shader_parameter("primary_color", top_primary_color)
	_top_mat.set_shader_parameter("secondary_color", top_secondary_color)
	_top_mat.set_shader_parameter("detail_color", top_detail_color)
	_top_mat.set_shader_parameter("shadow_tint", Color(0.68, 0.65, 0.82, 1.0))
	_top_mat.set_shader_parameter("hair_sheen", 0.0)

	_bottom_mat.set_shader_parameter("primary_color", bottom_primary_color)
	_bottom_mat.set_shader_parameter("secondary_color", bottom_secondary_color)
	_bottom_mat.set_shader_parameter("detail_color", top_detail_color)
	_bottom_mat.set_shader_parameter("shadow_tint", Color(0.66, 0.64, 0.80, 1.0))
	_bottom_mat.set_shader_parameter("hair_sheen", 0.0)

	_shoes_mat.set_shader_parameter("primary_color", shoe_primary_color)
	_shoes_mat.set_shader_parameter("secondary_color", shoe_secondary_color)
	_shoes_mat.set_shader_parameter("detail_color", shoe_detail_color)
	_shoes_mat.set_shader_parameter("shadow_tint", Color(0.66, 0.64, 0.78, 1.0))
	_shoes_mat.set_shader_parameter("hair_sheen", 0.08)

	_acc_mat.set_shader_parameter("primary_color", accessory_primary_color)
	_acc_mat.set_shader_parameter("secondary_color", accessory_secondary_color)
	_acc_mat.set_shader_parameter("detail_color", accessory_detail_color)
	_acc_mat.set_shader_parameter("shadow_tint", Color(0.66, 0.63, 0.78, 1.0))
	_acc_mat.set_shader_parameter("hair_sheen", 0.05)


func _rebuild_animations() -> void:
	if _anim_player == null:
		return
	_anim_player.root_node = _anim_player.get_path_to(self)
	var cur := _anim_player.current_animation
	if _anim_player.has_animation_library(""):
		_anim_player.remove_animation_library("")
	var lib: AnimationLibrary = AnimBuilder.build_library("GeneralSkeleton")
	_anim_player.add_animation_library("", lib)
	if cur != "" and _anim_player.has_animation(cur):
		_anim_player.play(cur)
	elif _anim_player.has_animation("idle"):
		_anim_player.play("idle")


# ─── Built-in Anime Character Presets ────────────────────────────────────────

func _apply_preset_values(p: CharacterPreset) -> void:
	eye_scale = 1.0
	match p:
		CharacterPreset.SKY_ADVENTURER:
			body_type = MeshBuilder.BodyType.MASCULINE
			hair_style = MeshBuilder.HairStyle.SPIKY_LAYERED
			top_style = MeshBuilder.TopStyle.TUNIC_BELTED
			bottom_style = MeshBuilder.BottomStyle.ADVENTURER_SHORTS
			shoe_style = MeshBuilder.ShoeStyle.ADVENTURER_BOOTS
			accessory_style = MeshBuilder.AccessoryStyle.ADVENTURER_BACKPACK
			skin_color = Color(0.99, 0.87, 0.80)
			eye_color = Color(0.20, 0.56, 0.90)
			blush_strength = 0.26
			hair_color = Color(0.35, 0.22, 0.16)
			hair_tip_color = Color(0.55, 0.36, 0.24)
			hair_accessory_color = Color(0.88, 0.32, 0.32)
			top_primary_color = Color(0.23, 0.45, 0.78)
			top_secondary_color = Color(0.95, 0.94, 0.90)
			top_detail_color = Color(0.88, 0.70, 0.26)
			bottom_primary_color = Color(0.22, 0.26, 0.35)
			bottom_secondary_color = Color(0.88, 0.85, 0.78)
			shoe_primary_color = Color(0.38, 0.23, 0.15)
			shoe_secondary_color = Color(0.88, 0.84, 0.76)
			shoe_detail_color = Color(0.88, 0.72, 0.28)
			accessory_primary_color = Color(0.48, 0.29, 0.17)
			accessory_secondary_color = Color(0.68, 0.46, 0.26)
			accessory_detail_color = Color(0.92, 0.76, 0.28)

		CharacterPreset.HANA_FLORIST:
			body_type = MeshBuilder.BodyType.FEMININE
			hair_style = MeshBuilder.HairStyle.LONG_FLOWING
			top_style = MeshBuilder.TopStyle.PUFF_BLOUSE
			bottom_style = MeshBuilder.BottomStyle.LONG_SKIRT
			shoe_style = MeshBuilder.ShoeStyle.LOAFERS_SOCKS
			accessory_style = MeshBuilder.AccessoryStyle.BERET_HAT
			skin_color = Color(1.0, 0.89, 0.84)
			eye_color = Color(0.32, 0.74, 0.52)
			blush_strength = 0.42
			hair_color = Color(0.76, 0.44, 0.34)
			hair_tip_color = Color(0.92, 0.64, 0.48)
			hair_accessory_color = Color(0.96, 0.92, 0.82)
			top_primary_color = Color(0.84, 0.36, 0.46)
			top_secondary_color = Color(0.98, 0.95, 0.90)
			top_detail_color = Color(0.92, 0.76, 0.34)
			bottom_primary_color = Color(0.32, 0.48, 0.38)
			bottom_secondary_color = Color(0.96, 0.92, 0.82)
			shoe_primary_color = Color(0.36, 0.22, 0.18)
			shoe_secondary_color = Color(0.98, 0.96, 0.92)
			shoe_detail_color = Color(0.22, 0.14, 0.12)
			accessory_primary_color = Color(0.84, 0.36, 0.46)
			accessory_secondary_color = Color(0.96, 0.92, 0.82)
			accessory_detail_color = Color(0.94, 0.80, 0.36)

		CharacterPreset.SAKURA_STUDENT:
			body_type = MeshBuilder.BodyType.FEMININE
			hair_style = MeshBuilder.HairStyle.BOB_CUT
			top_style = MeshBuilder.TopStyle.SAILOR_BLOUSE
			bottom_style = MeshBuilder.BottomStyle.PLEATED_SKIRT
			shoe_style = MeshBuilder.ShoeStyle.LOAFERS_SOCKS
			accessory_style = MeshBuilder.AccessoryStyle.NONE
			skin_color = Color(1.0, 0.89, 0.84)
			eye_color = Color(0.76, 0.34, 0.58)
			blush_strength = 0.40
			hair_color = Color(0.94, 0.62, 0.70)
			hair_tip_color = Color(0.99, 0.78, 0.84)
			hair_accessory_color = Color(0.92, 0.25, 0.38)
			top_primary_color = Color(0.96, 0.96, 0.98)
			top_secondary_color = Color(0.18, 0.25, 0.42)
			top_detail_color = Color(0.88, 0.24, 0.32)
			bottom_primary_color = Color(0.18, 0.25, 0.42)
			bottom_secondary_color = Color(0.95, 0.95, 0.98)
			shoe_primary_color = Color(0.28, 0.18, 0.15)
			shoe_secondary_color = Color(0.96, 0.96, 0.98)
			shoe_detail_color = Color(0.16, 0.12, 0.10)

		CharacterPreset.FOREST_RANGER:
			body_type = MeshBuilder.BodyType.FEMININE
			hair_style = MeshBuilder.HairStyle.LONG_PONYTAIL
			top_style = MeshBuilder.TopStyle.TUNIC_BELTED
			bottom_style = MeshBuilder.BottomStyle.TAPERED_PANTS
			shoe_style = MeshBuilder.ShoeStyle.ADVENTURER_BOOTS
			accessory_style = MeshBuilder.AccessoryStyle.TRAVELER_CAPE
			skin_color = Color(0.97, 0.84, 0.76)
			eye_color = Color(0.22, 0.72, 0.46)
			blush_strength = 0.32
			hair_color = Color(0.88, 0.72, 0.38)
			hair_tip_color = Color(0.96, 0.86, 0.58)
			hair_accessory_color = Color(0.22, 0.62, 0.40)
			top_primary_color = Color(0.24, 0.52, 0.34)
			top_secondary_color = Color(0.92, 0.88, 0.76)
			top_detail_color = Color(0.78, 0.56, 0.24)
			bottom_primary_color = Color(0.32, 0.27, 0.22)
			bottom_secondary_color = Color(0.74, 0.68, 0.56)
			shoe_primary_color = Color(0.30, 0.20, 0.14)
			shoe_secondary_color = Color(0.78, 0.72, 0.58)
			shoe_detail_color = Color(0.82, 0.66, 0.26)
			accessory_primary_color = Color(0.19, 0.38, 0.26)
			accessory_secondary_color = Color(0.88, 0.76, 0.42)
			accessory_detail_color = Color(0.28, 0.86, 0.62)

		CharacterPreset.COZY_STREETWEAR:
			body_type = MeshBuilder.BodyType.FEMININE
			hair_style = MeshBuilder.HairStyle.TWIN_BUNS
			top_style = MeshBuilder.TopStyle.HOODIE_JACKET
			bottom_style = MeshBuilder.BottomStyle.PLEATED_SKIRT
			shoe_style = MeshBuilder.ShoeStyle.SNEAKERS
			accessory_style = MeshBuilder.AccessoryStyle.COZY_SCARF
			skin_color = Color(0.99, 0.88, 0.82)
			eye_color = Color(0.22, 0.74, 0.78)
			blush_strength = 0.42
			hair_color = Color(0.24, 0.26, 0.38)
			hair_tip_color = Color(0.42, 0.68, 0.82)
			hair_accessory_color = Color(0.96, 0.46, 0.52)
			top_primary_color = Color(0.68, 0.58, 0.88)
			top_secondary_color = Color(0.97, 0.96, 0.99)
			top_detail_color = Color(0.98, 0.82, 0.38)
			bottom_primary_color = Color(0.22, 0.22, 0.28)
			bottom_secondary_color = Color(0.68, 0.58, 0.88)
			shoe_primary_color = Color(0.94, 0.44, 0.52)
			shoe_secondary_color = Color(0.97, 0.97, 0.99)
			shoe_detail_color = Color(0.97, 0.97, 0.99)
			accessory_primary_color = Color(0.96, 0.46, 0.52)
			accessory_secondary_color = Color(0.98, 0.95, 0.90)
			accessory_detail_color = Color(0.98, 0.80, 0.35)

		CharacterPreset.STARLIGHT_WITCH:
			body_type = MeshBuilder.BodyType.FEMININE
			hair_style = MeshBuilder.HairStyle.LONG_FLOWING
			top_style = MeshBuilder.TopStyle.PUFF_BLOUSE
			bottom_style = MeshBuilder.BottomStyle.LONG_SKIRT
			shoe_style = MeshBuilder.ShoeStyle.ADVENTURER_BOOTS
			accessory_style = MeshBuilder.AccessoryStyle.WITCH_HAT
			skin_color = Color(0.98, 0.87, 0.83)
			eye_color = Color(0.94, 0.58, 0.20)
			blush_strength = 0.38
			hair_color = Color(0.88, 0.88, 0.95)
			hair_tip_color = Color(0.70, 0.66, 0.94)
			hair_accessory_color = Color(0.92, 0.72, 0.26)
			top_primary_color = Color(0.28, 0.18, 0.44)
			top_secondary_color = Color(0.95, 0.92, 0.86)
			top_detail_color = Color(0.94, 0.74, 0.28)
			bottom_primary_color = Color(0.22, 0.14, 0.36)
			bottom_secondary_color = Color(0.92, 0.74, 0.32)
			shoe_primary_color = Color(0.22, 0.15, 0.26)
			shoe_secondary_color = Color(0.88, 0.74, 0.42)
			shoe_detail_color = Color(0.94, 0.78, 0.30)
			accessory_primary_color = Color(0.24, 0.15, 0.38)
			accessory_secondary_color = Color(0.92, 0.74, 0.28)
			accessory_detail_color = Color(0.98, 0.86, 0.38)

		CharacterPreset.TOWN_SCHOLAR:
			body_type = MeshBuilder.BodyType.MASCULINE
			hair_style = MeshBuilder.HairStyle.BOB_CUT
			top_style = MeshBuilder.TopStyle.VEST_SHIRT
			bottom_style = MeshBuilder.BottomStyle.TAPERED_PANTS
			shoe_style = MeshBuilder.ShoeStyle.LOAFERS_SOCKS
			accessory_style = MeshBuilder.AccessoryStyle.COZY_SCARF
			skin_color = Color(0.97, 0.85, 0.78)
			eye_color = Color(0.36, 0.48, 0.78)
			blush_strength = 0.20
			hair_color = Color(0.18, 0.20, 0.28)
			hair_tip_color = Color(0.30, 0.34, 0.46)
			hair_accessory_color = Color(0.68, 0.52, 0.26)
			top_primary_color = Color(0.46, 0.28, 0.22)
			top_secondary_color = Color(0.96, 0.94, 0.88)
			top_detail_color = Color(0.90, 0.74, 0.30)
			bottom_primary_color = Color(0.24, 0.22, 0.20)
			bottom_secondary_color = Color(0.55, 0.48, 0.40)
			shoe_primary_color = Color(0.26, 0.17, 0.13)
			shoe_secondary_color = Color(0.32, 0.28, 0.25)
			shoe_detail_color = Color(0.16, 0.12, 0.10)
			accessory_primary_color = Color(0.24, 0.46, 0.58)
			accessory_secondary_color = Color(0.92, 0.86, 0.72)
			accessory_detail_color = Color(0.88, 0.68, 0.28)

		CharacterPreset.OLD_KING:
			body_type = MeshBuilder.BodyType.MASCULINE
			hair_style = MeshBuilder.HairStyle.ROYAL_BEARD
			top_style = MeshBuilder.TopStyle.ROYAL_ROBE
			bottom_style = MeshBuilder.BottomStyle.TAPERED_PANTS
			shoe_style = MeshBuilder.ShoeStyle.ADVENTURER_BOOTS
			accessory_style = MeshBuilder.AccessoryStyle.ROYAL_CROWN_CAPE
			skin_color = Color(0.95, 0.82, 0.74)
			eye_color = Color(0.32, 0.48, 0.72)
			blush_strength = 0.10
			eye_scale = 0.88
			hair_color = Color(0.93, 0.93, 0.96)
			hair_tip_color = Color(0.76, 0.78, 0.86)
			hair_accessory_color = Color(0.94, 0.76, 0.24)
			top_primary_color = Color(0.18, 0.24, 0.52)
			top_secondary_color = Color(0.96, 0.95, 0.90)
			top_detail_color = Color(0.94, 0.76, 0.24)
			bottom_primary_color = Color(0.16, 0.15, 0.22)
			bottom_secondary_color = Color(0.76, 0.62, 0.26)
			shoe_primary_color = Color(0.26, 0.16, 0.12)
			shoe_secondary_color = Color(0.88, 0.74, 0.30)
			shoe_detail_color = Color(0.95, 0.80, 0.28)
			accessory_primary_color = Color(0.66, 0.12, 0.18)
			accessory_secondary_color = Color(0.97, 0.96, 0.92)
			accessory_detail_color = Color(0.96, 0.78, 0.22)
