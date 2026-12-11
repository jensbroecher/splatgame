extends Control

## Standalone title screen. Loads immediately, without instancing the world.

signal start_requested
signal quit_requested

@export var title_text: String = "SplatGame"
@export var subtitle_text: String = "a diorama garden"

const SETTINGS_PATH := "user://settings.cfg"

const RESOLUTION_PRESETS := [
	{"label": "100% · Native", "scale": 1.0},
	{"label": "80% · High", "scale": 0.8},
	{"label": "65% · Medium", "scale": 0.65},
	{"label": "50% · Performance", "scale": 0.5},
	{"label": "35% · Low", "scale": 0.35},
]

var _closed := false
var _in_settings := false
var _title: Label
var _subtitle: Label
var _hint: Label
var _main_column: VBoxContainer
var _settings_panel: PanelContainer
var _start_button: Button
var _settings_button: Button
var _res_button: Button
var _res_detail_label: Label
var _window_button: Button
var _back_button: Button
var _res_index: int = 1
var _fullscreen: bool = true


func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	_load_settings()
	_apply_settings()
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
	_main_column = column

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
	spacer.custom_minimum_size = Vector2(0, 34)
	column.add_child(spacer)

	_start_button = _make_button("Start", Vector2(240, 54), 26, true)
	_start_button.name = "StartButton"
	_start_button.pressed.connect(_on_start_pressed)
	column.add_child(_start_button)

	_settings_button = _make_button("Settings", Vector2(240, 44), 19, false)
	_settings_button.name = "SettingsButton"
	_settings_button.pressed.connect(_open_settings)
	column.add_child(_settings_button)

	var quit_button := _make_button("Quit", Vector2(240, 44), 18, false)
	quit_button.name = "QuitButton"
	quit_button.pressed.connect(_on_quit_pressed)
	column.add_child(quit_button)

	var hint_spacer := Control.new()
	hint_spacer.custom_minimum_size = Vector2(0, 24)
	column.add_child(hint_spacer)

	_hint = Label.new()
	_hint.name = "Hint"
	_hint.text = "Enter / A to select   ·   Esc / B to quit"
	_hint.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_hint.add_theme_font_size_override("font_size", 15)
	_hint.add_theme_color_override("font_color", Color(0.68, 0.72, 0.65, 0.85))
	column.add_child(_hint)

	_build_settings_panel(center)
	_start_button.grab_focus()


func _build_settings_panel(parent_center: CenterContainer) -> void:
	_settings_panel = PanelContainer.new()
	_settings_panel.name = "SettingsPanel"
	_settings_panel.visible = false
	_settings_panel.custom_minimum_size = Vector2(460, 0)

	var panel_style := StyleBoxFlat.new()
	panel_style.bg_color = Color(0.05, 0.09, 0.08, 0.94)
	panel_style.border_color = Color(0.72, 0.62, 0.36, 0.85)
	panel_style.set_border_width_all(2)
	panel_style.set_corner_radius_all(12)
	panel_style.shadow_color = Color(0.0, 0.0, 0.0, 0.45)
	panel_style.shadow_size = 16
	panel_style.content_margin_left = 34
	panel_style.content_margin_right = 34
	panel_style.content_margin_top = 28
	panel_style.content_margin_bottom = 28
	_settings_panel.add_theme_stylebox_override("panel", panel_style)
	parent_center.add_child(_settings_panel)

	var vbox := VBoxContainer.new()
	vbox.add_theme_constant_override("separation", 16)
	_settings_panel.add_child(vbox)

	var heading := Label.new()
	heading.text = "Settings"
	heading.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	heading.add_theme_font_size_override("font_size", 36)
	heading.add_theme_color_override("font_color", Color(1.0, 0.97, 0.88))
	vbox.add_child(heading)

	var rule := ColorRect.new()
	rule.custom_minimum_size = Vector2(140, 2)
	rule.color = Color(0.78, 0.66, 0.36, 0.75)
	rule.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	vbox.add_child(rule)

	var res_label := Label.new()
	res_label.text = "3D Render Resolution"
	res_label.add_theme_font_size_override("font_size", 17)
	res_label.add_theme_color_override("font_color", Color(0.78, 0.83, 0.74))
	vbox.add_child(res_label)

	var res_row := HBoxContainer.new()
	res_row.add_theme_constant_override("separation", 10)
	vbox.add_child(res_row)

	var prev_btn := _make_button("◀", Vector2(46, 44), 18, false)
	prev_btn.pressed.connect(_step_resolution.bind(1))
	res_row.add_child(prev_btn)

	_res_button = _make_button("", Vector2(280, 44), 18, true)
	_res_button.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_res_button.pressed.connect(_step_resolution.bind(1))
	res_row.add_child(_res_button)

	var next_btn := _make_button("▶", Vector2(46, 44), 18, false)
	next_btn.pressed.connect(_step_resolution.bind(-1))
	res_row.add_child(next_btn)

	_res_detail_label = Label.new()
	_res_detail_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_res_detail_label.add_theme_font_size_override("font_size", 14)
	_res_detail_label.add_theme_color_override("font_color", Color(0.68, 0.74, 0.66))
	vbox.add_child(_res_detail_label)

	var win_label := Label.new()
	win_label.text = "Display Mode"
	win_label.add_theme_font_size_override("font_size", 17)
	win_label.add_theme_color_override("font_color", Color(0.78, 0.83, 0.74))
	vbox.add_child(win_label)

	_window_button = _make_button("Fullscreen", Vector2(0, 44), 18, false)
	_window_button.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_window_button.pressed.connect(_toggle_window_mode)
	vbox.add_child(_window_button)

	var spacer := Control.new()
	spacer.custom_minimum_size = Vector2(0, 8)
	vbox.add_child(spacer)

	_back_button = _make_button("Back", Vector2(200, 46), 20, true)
	_back_button.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	_back_button.pressed.connect(_close_settings)
	vbox.add_child(_back_button)

	var settings_hint := Label.new()
	settings_hint.text = "◀ / ▶ to adjust   ·   Esc / B to return"
	settings_hint.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	settings_hint.add_theme_font_size_override("font_size", 14)
	settings_hint.add_theme_color_override("font_color", Color(0.65, 0.70, 0.63, 0.85))
	vbox.add_child(settings_hint)

	_update_settings_labels()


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
	if _in_settings:
		if event is InputEventKey and event.pressed and not event.echo:
			var key := (event as InputEventKey).physical_keycode
			if key == KEY_ESCAPE:
				get_viewport().set_input_as_handled()
				_close_settings()
			elif key == KEY_LEFT or key == KEY_A:
				get_viewport().set_input_as_handled()
				_step_resolution(1)
			elif key == KEY_RIGHT or key == KEY_D:
				get_viewport().set_input_as_handled()
				_step_resolution(-1)
		elif event is InputEventJoypadButton and event.pressed:
			var jb := event as InputEventJoypadButton
			if jb.button_index == JOY_BUTTON_B:
				get_viewport().set_input_as_handled()
				_close_settings()
			elif jb.button_index == JOY_BUTTON_DPAD_LEFT:
				get_viewport().set_input_as_handled()
				_step_resolution(1)
			elif jb.button_index == JOY_BUTTON_DPAD_RIGHT:
				get_viewport().set_input_as_handled()
				_step_resolution(-1)
		return

	if event is InputEventKey and event.pressed and not event.echo:
		var key := (event as InputEventKey).physical_keycode
		if key == KEY_ESCAPE:
			get_viewport().set_input_as_handled()
			_on_quit_pressed()
	elif event is InputEventJoypadButton and event.pressed:
		var jb := event as InputEventJoypadButton
		if jb.button_index == JOY_BUTTON_START:
			get_viewport().set_input_as_handled()
			_on_start_pressed()
		elif jb.button_index == JOY_BUTTON_B:
			get_viewport().set_input_as_handled()
			_on_quit_pressed()


func _open_settings() -> void:
	if _closed:
		return
	_in_settings = true
	_main_column.visible = false
	_settings_panel.visible = true
	_update_settings_labels()
	_res_button.grab_focus()


func _close_settings() -> void:
	if not _in_settings:
		return
	_in_settings = false
	_settings_panel.visible = false
	_main_column.visible = true
	_settings_button.grab_focus()


func _step_resolution(delta_idx: int) -> void:
	_res_index = (_res_index + delta_idx + RESOLUTION_PRESETS.size()) % RESOLUTION_PRESETS.size()
	_apply_settings()
	_save_settings()
	_update_settings_labels()


func _toggle_window_mode() -> void:
	_fullscreen = not _fullscreen
	_apply_settings()
	_save_settings()
	_update_settings_labels()


func _update_settings_labels() -> void:
	if _res_button == null:
		return
	var preset: Dictionary = RESOLUTION_PRESETS[_res_index]
	var sc: float = float(preset["scale"])
	_res_button.text = String(preset["label"])
	var vp_size := get_viewport().get_visible_rect().size
	var rw := maxi(1, int(round(vp_size.x * sc)))
	var rh := maxi(1, int(round(vp_size.y * sc)))
	_res_detail_label.text = "Internal 3D resolution: %d × %d" % [rw, rh]
	_window_button.text = "Fullscreen" if _fullscreen else "Windowed"


func _apply_settings() -> void:
	var sc: float = float(RESOLUTION_PRESETS[_res_index]["scale"])
	if get_tree() and get_tree().root:
		get_tree().root.scaling_3d_scale = sc
	if not DisplayServer.get_name().to_lower().contains("headless"):
		var target_mode := DisplayServer.WINDOW_MODE_FULLSCREEN if _fullscreen else DisplayServer.WINDOW_MODE_WINDOWED
		if DisplayServer.window_get_mode() != target_mode:
			DisplayServer.window_set_mode(target_mode)


func _load_settings() -> void:
	var default_scale := float(ProjectSettings.get_setting("rendering/scaling_3d/scale", 0.8))
	var saved_scale := default_scale
	var cfg := ConfigFile.new()
	if cfg.load(SETTINGS_PATH) == OK:
		saved_scale = float(cfg.get_value("video", "render_scale", default_scale))
		_fullscreen = bool(cfg.get_value("video", "fullscreen", true))
	# Match closest preset
	var best_idx := 1
	var best_diff := INF
	for i in range(RESOLUTION_PRESETS.size()):
		var diff := absf(float(RESOLUTION_PRESETS[i]["scale"]) - saved_scale)
		if diff < best_diff:
			best_diff = diff
			best_idx = i
	_res_index = best_idx


func _save_settings() -> void:
	var cfg := ConfigFile.new()
	cfg.set_value("video", "render_scale", float(RESOLUTION_PRESETS[_res_index]["scale"]))
	cfg.set_value("video", "fullscreen", _fullscreen)
	cfg.save(SETTINGS_PATH)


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