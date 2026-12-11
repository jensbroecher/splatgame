extends CanvasLayer

## Lightweight native anime RPG dialogue system (Autoload: DialogueSystem).
## Supports simple string arrays AND branching conversations with choices & Callables.

signal dialogue_started
signal dialogue_ended

const CHARS_PER_SEC := 52.0

var _active: bool = false
var _speaker_name: String = ""
var _accent_color: Color = Color(0.45, 0.72, 0.98)
var _branches: Dictionary = {}
var _current_branch: Array = []
var _step_index: int = 0

var _typing: bool = false
var _char_progress: float = 0.0
var _total_chars: int = 0
var _waiting_for_choice: bool = false
var _open_frame: int = -1
var _indicator_time: float = 0.0

var _root_ctrl: Control
var _box_holder: Control
var _panel: PanelContainer
var _panel_style: StyleBoxFlat
var _badge_panel: PanelContainer
var _badge_style: StyleBoxFlat
var _speaker_label: Label
var _text_label: RichTextLabel
var _next_indicator: Label
var _choices_box: VBoxContainer
var _choice_buttons: Array[Button] = []
var _current_choices: Array = []
var _selected_choice: int = 0
var _stick_nav_dir: int = 0


func _ready() -> void:
	layer = 40
	process_mode = Node.PROCESS_MODE_ALWAYS
	_build_ui()
	_root_ctrl.visible = false


func is_active() -> bool:
	return _active


## Start a simple linear sequence of lines.
func start_simple(speaker: String, lines: Array, accent: Color = Color(0.45, 0.72, 0.98)) -> void:
	if lines.is_empty():
		return
	start_conversation(speaker, {"start": lines}, accent, "start")


## Start a branching conversation dictionary.
## Each branch is an Array of:
##   - String: spoken line
##   - Dictionary:
##       {"text": "...", "speaker": optional, "action": optional Callable, "next": optional branch_key}
##       OR {"prompt": "...", "choices": [{"label": "...", "next": "branch_key", "action": optional Callable}]}
func start_conversation(
	speaker: String,
	branches: Dictionary,
	accent: Color = Color(0.45, 0.72, 0.98),
	start_key: String = "start"
) -> void:
	if not branches.has(start_key):
		return

	_speaker_name = speaker
	_accent_color = accent
	_branches = branches
	_active = true
	_open_frame = Engine.get_process_frames()

	_apply_accent(accent)
	_speaker_label.text = speaker
	_badge_panel.visible = not speaker.is_empty()
	_root_ctrl.visible = true

	_box_holder.modulate = Color(1, 1, 1, 0)
	_box_holder.scale = Vector2(0.96, 0.96)
	var tw := create_tween().set_parallel(true)
	tw.tween_property(_box_holder, "modulate:a", 1.0, 0.14).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
	tw.tween_property(_box_holder, "scale", Vector2.ONE, 0.16).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)

	dialogue_started.emit()
	_enter_branch(start_key)


func close_dialogue() -> void:
	if not _active:
		return
	_active = false
	_typing = false
	_waiting_for_choice = false
	_stick_nav_dir = 0
	_clear_choices()
	_root_ctrl.visible = false
	dialogue_ended.emit()


func _process(delta: float) -> void:
	if not _active:
		return

	_indicator_time += delta
	if _next_indicator.visible:
		_next_indicator.position.y = sin(_indicator_time * 7.0) * 3.0

	if _typing:
		_char_progress += CHARS_PER_SEC * delta
		var shown := int(_char_progress)
		_text_label.visible_characters = shown
		if shown >= _total_chars:
			_finish_typing()


func _input(event: InputEvent) -> void:
	if not _active:
		return
	if Engine.get_process_frames() == _open_frame:
		return

	if _waiting_for_choice and not _choice_buttons.is_empty():
		if event is InputEventKey and event.pressed and not event.echo:
			var ke := event as InputEventKey
			if ke.physical_keycode == KEY_W or ke.physical_keycode == KEY_UP or event.is_action_pressed("ui_up"):
				_select_choice((_selected_choice - 1 + _choice_buttons.size()) % _choice_buttons.size())
				get_viewport().set_input_as_handled()
				return
			elif ke.physical_keycode == KEY_S or ke.physical_keycode == KEY_DOWN or event.is_action_pressed("ui_down"):
				_select_choice((_selected_choice + 1) % _choice_buttons.size())
				get_viewport().set_input_as_handled()
				return
			elif ke.physical_keycode in [KEY_E, KEY_SPACE, KEY_ENTER] or event.is_action_pressed("interact") or event.is_action_pressed("ui_accept"):
				get_viewport().set_input_as_handled()
				_activate_choice(_selected_choice)
				return
			elif ke.physical_keycode == KEY_ESCAPE or event.is_action_pressed("ui_cancel"):
				get_viewport().set_input_as_handled()
				close_dialogue()
				return
		elif event is InputEventJoypadButton and event.pressed:
			var jb := event as InputEventJoypadButton
			if jb.button_index == JOY_BUTTON_DPAD_UP:
				_select_choice((_selected_choice - 1 + _choice_buttons.size()) % _choice_buttons.size())
				get_viewport().set_input_as_handled()
				return
			elif jb.button_index == JOY_BUTTON_DPAD_DOWN:
				_select_choice((_selected_choice + 1) % _choice_buttons.size())
				get_viewport().set_input_as_handled()
				return
			elif jb.button_index == JOY_BUTTON_A or jb.button_index == JOY_BUTTON_X:
				get_viewport().set_input_as_handled()
				_activate_choice(_selected_choice)
				return
			elif jb.button_index == JOY_BUTTON_B:
				get_viewport().set_input_as_handled()
				close_dialogue()
				return
		elif event is InputEventJoypadMotion:
			var jm := event as InputEventJoypadMotion
			if jm.axis == JOY_AXIS_LEFT_Y:
				if jm.axis_value < -0.55 and _stick_nav_dir != -1:
					_stick_nav_dir = -1
					_select_choice((_selected_choice - 1 + _choice_buttons.size()) % _choice_buttons.size())
					get_viewport().set_input_as_handled()
				elif jm.axis_value > 0.55 and _stick_nav_dir != 1:
					_stick_nav_dir = 1
					_select_choice((_selected_choice + 1) % _choice_buttons.size())
					get_viewport().set_input_as_handled()
				elif absf(jm.axis_value) < 0.25:
					_stick_nav_dir = 0
				return
		return

	var advance := false
	if event.is_action_pressed("interact") or event.is_action_pressed("ui_accept"):
		advance = true
	elif event is InputEventKey:
		var ke := event as InputEventKey
		if ke.pressed and not ke.echo:
			if ke.physical_keycode in [KEY_E, KEY_SPACE, KEY_ENTER]:
				advance = true
			elif ke.physical_keycode == KEY_ESCAPE:
				get_viewport().set_input_as_handled()
				close_dialogue()
				return
	elif event is InputEventJoypadButton:
		var jb := event as InputEventJoypadButton
		if jb.pressed:
			if jb.button_index == JOY_BUTTON_A or jb.button_index == JOY_BUTTON_X:
				advance = true
			elif jb.button_index == JOY_BUTTON_B:
				get_viewport().set_input_as_handled()
				close_dialogue()
				return
	elif event is InputEventMouseButton:
		var mb := event as InputEventMouseButton
		if mb.pressed and mb.button_index == MOUSE_BUTTON_LEFT:
			advance = true

	if advance:
		get_viewport().set_input_as_handled()
		if _typing:
			_finish_typing()
		else:
			_advance_step()


# ─── Branch & Step Execution ─────────────────────────────────────────────────

func _enter_branch(key: String) -> void:
	if key == "" or key == "END" or not _branches.has(key):
		close_dialogue()
		return
	_current_branch = _branches[key]
	_step_index = 0
	_show_current_step()


func _advance_step() -> void:
	_step_index += 1
	_show_current_step()


func _show_current_step() -> void:
	_clear_choices()
	_waiting_for_choice = false

	while _step_index < _current_branch.size():
		var item = _current_branch[_step_index]

		if item is String:
			_present_line(_speaker_name, item)
			return

		elif item is Dictionary:
			var d: Dictionary = item
			if d.has("action") and d["action"] is Callable:
				var cb: Callable = d["action"]
				if cb.is_valid():
					cb.call()

			# Pure jump/action node without text
			if not d.has("text") and not d.has("prompt") and not d.has("choices"):
				if d.has("next"):
					_enter_branch(String(d["next"]))
					return
				_step_index += 1
				continue

			var spk := String(d.get("speaker", _speaker_name))
			var line := String(d.get("text", d.get("prompt", "")))
			_present_line(spk, line)

			if d.has("choices") and d["choices"] is Array:
				_pending_choices = d["choices"]
			elif d.has("next"):
				_pending_jump = String(d["next"])
			return

		_step_index += 1

	if _pending_jump != "":
		var j := _pending_jump
		_pending_jump = ""
		_enter_branch(j)
	else:
		close_dialogue()


var _pending_choices: Array = []
var _pending_jump: String = ""


func _present_line(speaker: String, text: String) -> void:
	_pending_choices = []
	_pending_jump = ""
	_speaker_label.text = speaker
	_badge_panel.visible = not speaker.is_empty()

	_text_label.text = text
	_total_chars = _text_label.get_total_character_count()
	if _total_chars <= 0:
		_total_chars = text.length()
	_char_progress = 0.0
	_text_label.visible_characters = 0
	_typing = true
	_next_indicator.visible = false


func _finish_typing() -> void:
	_typing = false
	_text_label.visible_characters = -1

	if not _pending_choices.is_empty():
		_waiting_for_choice = true
		_next_indicator.visible = false
		_populate_choices(_pending_choices)
		_pending_choices = []
	else:
		_next_indicator.visible = true
		if _pending_jump != "":
			# Jump triggers when player presses advance on this line!
			var target := _pending_jump
			_pending_jump = ""
			_current_branch = _current_branch.slice(0, _step_index + 1) + [{"next": target}]


func _populate_choices(choices: Array) -> void:
	_clear_choices()
	_current_choices = choices.duplicate()
	for i in range(_current_choices.size()):
		var c: Dictionary = _current_choices[i]
		var btn := Button.new()
		btn.text = "  ▸  " + String(c.get("label", "..."))
		btn.alignment = HORIZONTAL_ALIGNMENT_LEFT
		btn.custom_minimum_size = Vector2(360, 40)
		btn.add_theme_font_size_override("font_size", 18)
		btn.add_theme_color_override("font_color", Color(0.94, 0.95, 0.99))
		btn.add_theme_color_override("font_hover_color", Color(1.0, 0.96, 0.78))
		btn.add_theme_color_override("font_focus_color", Color(1.0, 0.96, 0.78))

		var normal_sb := StyleBoxFlat.new()
		normal_sb.bg_color = Color(0.11, 0.14, 0.22, 0.94)
		normal_sb.border_color = _accent_color.darkened(0.25)
		normal_sb.set_border_width_all(2)
		normal_sb.set_corner_radius_all(10)
		normal_sb.content_margin_left = 14
		normal_sb.content_margin_right = 18
		normal_sb.content_margin_top = 7
		normal_sb.content_margin_bottom = 7

		var focus_sb := normal_sb.duplicate() as StyleBoxFlat
		focus_sb.bg_color = _accent_color.darkened(0.42)
		focus_sb.bg_color.a = 0.97
		focus_sb.border_color = _accent_color.lightened(0.28)

		btn.add_theme_stylebox_override("normal", normal_sb)
		btn.add_theme_stylebox_override("hover", focus_sb)
		btn.add_theme_stylebox_override("focus", focus_sb)
		btn.add_theme_stylebox_override("pressed", focus_sb)

		btn.mouse_entered.connect(_select_choice.bind(i))
		btn.focus_entered.connect(_on_choice_focused.bind(i))
		btn.pressed.connect(_activate_choice.bind(i))
		_choices_box.add_child(btn)
		_choice_buttons.append(btn)

	if not _choice_buttons.is_empty():
		_select_choice(0)


func _on_choice_focused(idx: int) -> void:
	if idx >= 0 and idx < _choice_buttons.size():
		_selected_choice = idx


func _activate_choice(idx: int) -> void:
	if not _waiting_for_choice or idx < 0 or idx >= _current_choices.size():
		return
	var c: Dictionary = _current_choices[idx]
	var next_key := String(c.get("next", "END"))
	var cb = c.get("action", null)
	_waiting_for_choice = false
	_clear_choices()
	if cb is Callable and cb.is_valid():
		cb.call()
	_enter_branch(next_key)


func _select_choice(idx: int) -> void:
	if _choice_buttons.is_empty():
		return
	_selected_choice = clampi(idx, 0, _choice_buttons.size() - 1)
	_choice_buttons[_selected_choice].grab_focus()


func _clear_choices() -> void:
	_choice_buttons.clear()
	_current_choices.clear()
	if _choices_box:
		for c in _choices_box.get_children():
			c.queue_free()


# ─── UI Construction ─────────────────────────────────────────────────────────

func _build_ui() -> void:
	_root_ctrl = Control.new()
	_root_ctrl.name = "DialogueRoot"
	_root_ctrl.set_anchors_preset(Control.PRESET_FULL_RECT)
	_root_ctrl.mouse_filter = Control.MOUSE_FILTER_PASS
	add_child(_root_ctrl)

	_box_holder = Control.new()
	_box_holder.anchor_left = 0.5
	_box_holder.anchor_right = 0.5
	_box_holder.anchor_top = 1.0
	_box_holder.anchor_bottom = 1.0
	_box_holder.offset_left = -390
	_box_holder.offset_right = 390
	_box_holder.offset_top = -205
	_box_holder.offset_bottom = -32
	_box_holder.pivot_offset = Vector2(390, 90)
	_root_ctrl.add_child(_box_holder)

	# Choices container floating neatly above right side of dialogue card
	_choices_box = VBoxContainer.new()
	_choices_box.anchor_left = 1.0
	_choices_box.anchor_right = 1.0
	_choices_box.anchor_top = 0.0
	_choices_box.anchor_bottom = 0.0
	_choices_box.offset_left = -390
	_choices_box.offset_right = 0
	_choices_box.offset_bottom = -14
	_choices_box.grow_vertical = Control.GROW_DIRECTION_BEGIN
	_choices_box.add_theme_constant_override("separation", 8)
	_box_holder.add_child(_choices_box)

	# Main Dialogue Card
	_panel = PanelContainer.new()
	_panel.set_anchors_preset(Control.PRESET_FULL_RECT)
	_panel_style = StyleBoxFlat.new()
	_panel_style.bg_color = Color(0.08, 0.10, 0.16, 0.93)
	_panel_style.border_color = Color(0.45, 0.72, 0.98, 0.90)
	_panel_style.set_border_width_all(2)
	_panel_style.set_corner_radius_all(16)
	_panel_style.shadow_color = Color(0, 0, 0, 0.38)
	_panel_style.shadow_size = 12
	_panel_style.content_margin_left = 28
	_panel_style.content_margin_right = 28
	_panel_style.content_margin_top = 28
	_panel_style.content_margin_bottom = 22
	_panel.add_theme_stylebox_override("panel", _panel_style)
	_box_holder.add_child(_panel)

	_text_label = RichTextLabel.new()
	_text_label.bbcode_enabled = true
	_text_label.fit_content = false
	_text_label.scroll_active = false
	_text_label.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_text_label.add_theme_font_size_override("normal_font_size", 21)
	_text_label.add_theme_color_override("default_color", Color(0.95, 0.96, 0.99))
	_panel.add_child(_text_label)

	# Speaker Name Pill Badge
	_badge_panel = PanelContainer.new()
	_badge_panel.position = Vector2(24, -18)
	_badge_style = StyleBoxFlat.new()
	_badge_style.bg_color = Color(0.22, 0.44, 0.78, 1.0)
	_badge_style.border_color = Color(0.95, 0.97, 1.0, 0.85)
	_badge_style.set_border_width_all(2)
	_badge_style.set_corner_radius_all(11)
	_badge_style.content_margin_left = 16
	_badge_style.content_margin_right = 16
	_badge_style.content_margin_top = 4
	_badge_style.content_margin_bottom = 4
	_badge_panel.add_theme_stylebox_override("panel", _badge_style)
	_box_holder.add_child(_badge_panel)

	_speaker_label = Label.new()
	_speaker_label.add_theme_font_size_override("font_size", 17)
	_speaker_label.add_theme_color_override("font_color", Color(1.0, 1.0, 1.0))
	_badge_panel.add_child(_speaker_label)

	# Continue Prompt Arrow
	var ind_holder := Control.new()
	ind_holder.anchor_left = 1.0
	ind_holder.anchor_right = 1.0
	ind_holder.anchor_top = 1.0
	ind_holder.anchor_bottom = 1.0
	ind_holder.offset_left = -42
	ind_holder.offset_top = -34
	_box_holder.add_child(ind_holder)

	_next_indicator = Label.new()
	_next_indicator.text = "▼"
	_next_indicator.add_theme_font_size_override("font_size", 18)
	_next_indicator.add_theme_color_override("font_color", Color(0.96, 0.86, 0.45))
	ind_holder.add_child(_next_indicator)


func _apply_accent(accent: Color) -> void:
	_panel_style.border_color = accent.lightened(0.18)
	_panel_style.border_color.a = 0.90
	_badge_style.bg_color = accent.darkened(0.22)
	_badge_style.bg_color.a = 1.0
	_next_indicator.add_theme_color_override("font_color", accent.lightened(0.35))
