extends Control

## Standalone title screen. Loads immediately, without instancing the world.

signal start_requested
signal quit_requested

@export var title_text: String = "SplatGame"
@export var subtitle_text: String = "a diorama garden"

var _closed := false
var _title: Label
var _subtitle: Label
var _hint: Label
var _start_button: Button


func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	_build_background()
	_build_ui()
	# Warm the first stage in the background so pressing Start does not sit on
	# a black screen while the splats and tiles stream in.
	SceneTransition.prefetch("res://main.tscn")


func _build_background() -> void:
	var base := ColorRect.new()
	base.name = "Background"
	base.set_anchors_preset(Control.PRESET_FULL_RECT)
	base.color = Color(0.025, 0.055, 0.048)
	base.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(base)

	var gradient := Gradient.new()
	gradient.set_color(0, Color(0.025, 0.07, 0.065))
	gradient.set_color(1, Color(0.12, 0.17, 0.095))
	var texture := GradientTexture2D.new()
	texture.gradient = gradient
	texture.width = 4
	texture.height = 512
	texture.fill_from = Vector2(0.0, 0.0)
	texture.fill_to = Vector2(0.0, 1.0)
	var wash := TextureRect.new()
	wash.name = "Gradient"
	wash.texture = texture
	wash.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	wash.stretch_mode = TextureRect.STRETCH_SCALE
	wash.set_anchors_preset(Control.PRESET_FULL_RECT)
	wash.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(wash)

	# A soft vignette keeps the edges darker without hard bands.
	var vignette := TextureRect.new()
	vignette.name = "Vignette"
	var vignette_gradient := Gradient.new()
	vignette_gradient.set_color(0, Color(0.0, 0.0, 0.0, 0.0))
	vignette_gradient.set_color(1, Color(0.0, 0.0, 0.0, 0.35))
	var vignette_texture := GradientTexture2D.new()
	vignette_texture.gradient = vignette_gradient
	vignette_texture.width = 256
	vignette_texture.height = 256
	vignette_texture.fill = GradientTexture2D.FILL_RADIAL
	vignette_texture.fill_from = Vector2(0.5, 0.5)
	vignette_texture.fill_to = Vector2(1.0, 1.0)
	vignette.texture = vignette_texture
	vignette.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	vignette.stretch_mode = TextureRect.STRETCH_SCALE
	vignette.set_anchors_preset(Control.PRESET_FULL_RECT)
	vignette.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(vignette)


func _build_ui() -> void:
	var root := Control.new()
	root.name = "Root"
	root.set_anchors_preset(Control.PRESET_FULL_RECT)
	root.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(root)

	var center := CenterContainer.new()
	center.name = "Center"
	center.set_anchors_preset(Control.PRESET_FULL_RECT)
	center.mouse_filter = Control.MOUSE_FILTER_IGNORE
	root.add_child(center)

	var column := VBoxContainer.new()
	column.name = "Column"
	column.alignment = BoxContainer.ALIGNMENT_CENTER
	column.add_theme_constant_override("separation", 16)
	center.add_child(column)

	var rule := ColorRect.new()
	rule.name = "Rule"
	rule.custom_minimum_size = Vector2(170, 2)
	rule.color = Color(0.78, 0.66, 0.36, 0.8)
	rule.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	column.add_child(rule)

	_title = Label.new()
	_title.name = "Title"
	_title.text = title_text
	_title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_title.add_theme_font_size_override("font_size", 92)
	_title.add_theme_color_override("font_color", Color(1.0, 0.97, 0.88))
	_title.add_theme_color_override("font_shadow_color", Color(0.0, 0.0, 0.0, 0.6))
	_title.add_theme_constant_override("shadow_offset_x", 3)
	_title.add_theme_constant_override("shadow_offset_y", 5)
	column.add_child(_title)

	_subtitle = Label.new()
	_subtitle.name = "Subtitle"
	_subtitle.text = subtitle_text
	_subtitle.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_subtitle.add_theme_font_size_override("font_size", 22)
	_subtitle.add_theme_color_override("font_color", Color(0.76, 0.80, 0.70))
	column.add_child(_subtitle)

	var spacer := Control.new()
	spacer.custom_minimum_size = Vector2(0, 38)
	column.add_child(spacer)

	_start_button = _make_button("Start", Vector2(230, 54), 26, true)
	_start_button.name = "StartButton"
	_start_button.pressed.connect(_on_start_pressed)
	column.add_child(_start_button)

	var quit_button := _make_button("Quit", Vector2(230, 44), 18, false)
	quit_button.name = "QuitButton"
	quit_button.pressed.connect(_on_quit_pressed)
	column.add_child(quit_button)

	var hint_spacer := Control.new()
	hint_spacer.custom_minimum_size = Vector2(0, 28)
	column.add_child(hint_spacer)

	_hint = Label.new()
	_hint.name = "Hint"
	_hint.text = "Enter to start   ·   Esc to quit"
	_hint.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_hint.add_theme_font_size_override("font_size", 15)
	_hint.add_theme_color_override("font_color", Color(0.68, 0.72, 0.65, 0.85))
	column.add_child(_hint)

	_start_button.grab_focus()


func _make_button(text: String, minimum: Vector2, font_size: int, primary: bool) -> Button:
	var button := Button.new()
	button.text = text
	button.custom_minimum_size = minimum
	button.add_theme_font_size_override("font_size", font_size)
	button.add_theme_color_override("font_color", Color(0.96, 0.94, 0.86))
	button.add_theme_color_override("font_hover_color", Color(1.0, 1.0, 0.92))
	button.add_theme_stylebox_override("normal", _button_style(primary, false))
	button.add_theme_stylebox_override("hover", _button_style(primary, true))
	button.add_theme_stylebox_override("pressed", _button_style(primary, true))
	button.add_theme_stylebox_override("focus", _button_style(primary, true))
	return button


func _button_style(primary: bool, bright: bool) -> StyleBoxFlat:
	var style := StyleBoxFlat.new()
	style.bg_color = Color(0.16, 0.29, 0.22) if primary else Color(0.07, 0.12, 0.10, 0.9)
	if bright:
		style.bg_color = Color(0.23, 0.40, 0.29) if primary else Color(0.11, 0.19, 0.14, 0.95)
	style.border_color = Color(0.62, 0.56, 0.34, 0.9) if primary else Color(0.32, 0.38, 0.30, 0.8)
	style.set_border_width_all(1)
	style.set_corner_radius_all(7)
	style.content_margin_left = 18
	style.content_margin_right = 18
	style.content_margin_top = 8
	style.content_margin_bottom = 8
	return style


func _unhandled_input(event: InputEvent) -> void:
	if _closed:
		return
	if event is InputEventKey and event.pressed and not event.echo:
		var key := (event as InputEventKey).physical_keycode
		if key == KEY_ENTER or key == KEY_KP_ENTER or key == KEY_SPACE:
			get_viewport().set_input_as_handled()
			_on_start_pressed()
		elif key == KEY_ESCAPE:
			get_viewport().set_input_as_handled()
			_on_quit_pressed()
	elif event is InputEventJoypadButton and event.pressed:
		var jb := event as InputEventJoypadButton
		if jb.button_index == JOY_BUTTON_A or jb.button_index == JOY_BUTTON_START:
			get_viewport().set_input_as_handled()
			_on_start_pressed()
		elif jb.button_index == JOY_BUTTON_B:
			get_viewport().set_input_as_handled()
			_on_quit_pressed()


func _on_start_pressed() -> void:
	if _closed:
		return
	_closed = true
	start_requested.emit()
	_start_button.disabled = true
	SceneTransition.change_scene("res://main.tscn", 0.5, 0.65)


func _on_quit_pressed() -> void:
	if _closed:
		return
	_closed = true
	quit_requested.emit()
	get_tree().quit()