extends CanvasLayer

## Global black-screen transition used for loading stages.
## Fade to black first, load the next scene while the screen is black (with a
## progress label), then fade from black into the new stage.

var _fade_rect: ColorRect
var _label: Label
var _busy := false
# Scenes warming up in the background (see prefetch()). They have to be polled
# every frame or the threaded scene loader stops making progress.
var _prefetching: Array[String] = []


func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	layer = 1000
	_fade_rect = ColorRect.new()
	_fade_rect.name = "Fade"
	_fade_rect.color = Color(0.0, 0.0, 0.0, 0.0)
	_fade_rect.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_fade_rect.set_anchors_preset(Control.PRESET_FULL_RECT)
	add_child(_fade_rect)

	# Shown once the screen is black so the load has clear feedback.
	_label = Label.new()
	_label.name = "Status"
	_label.text = "Loading…"
	_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_label.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	_label.add_theme_font_size_override("font_size", 22)
	_label.add_theme_color_override("font_color", Color(0.86, 0.88, 0.82, 0.85))
	_label.modulate.a = 0.0
	_label.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_label.set_anchors_preset(Control.PRESET_FULL_RECT)
	add_child(_label)


func is_busy() -> bool:
	return _busy


## Starts loading a scene in the background and polls it each frame, so a later
## change_scene() only has the last part of the load left to do.
func prefetch(path: String) -> void:
	if path.is_empty() or not ResourceLoader.exists(path):
		return
	if _prefetching.has(path):
		return
	if ResourceLoader.load_threaded_request(path, "PackedScene") != OK:
		return
	_prefetching.append(path)


func _process(_delta: float) -> void:
	if _prefetching.is_empty():
		return
	for path in _prefetching.duplicate():
		if ResourceLoader.load_threaded_get_status(path) != ResourceLoader.THREAD_LOAD_IN_PROGRESS:
			_prefetching.erase(path)


func change_scene(path: String, fade_out: float = 0.45, fade_in: float = 0.6) -> void:
	if _busy:
		return
	_busy = true
	_fade_rect.mouse_filter = Control.MOUSE_FILTER_STOP
	_label.text = "Loading…"
	_label.modulate.a = 0.0

	await _fade_to(1.0, fade_out)
	# Snap to fully opaque: a tween can finish a hair below 1.0, and the frame
	# frozen during the load is the last *presented* one.
	_fade_rect.color.a = 1.0
	# Never start loading before that black frame is actually on screen,
	# otherwise the load freezes on whatever mid-fade frame was shown.
	await _present_frame()
	_label.modulate.a = 1.0

	var packed := await _load_async(path)
	if packed == null:
		# Loading failed: undo the black so the current stage stays playable.
		_label.modulate.a = 0.0
		_fade_rect.mouse_filter = Control.MOUSE_FILTER_IGNORE
		await _fade_to(0.0, fade_in)
		_busy = false
		return

	get_tree().change_scene_to_packed(packed)
	# Let the new scene finish entering the tree before lifting the black.
	await get_tree().process_frame
	await get_tree().process_frame
	_label.modulate.a = 0.0
	await _fade_to(0.0, fade_in)
	_fade_rect.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_busy = false


## Gives the compositor a few frames plus a short hold so the fully black
## frame is really on screen before a blocking load freezes the main loop.
## Deliberately time based: waiting on RenderingServer.frame_post_draw can
## deadlock when the window is hidden and no frames are presented.
func _present_frame() -> void:
	for i in 3:
		await get_tree().process_frame
	await get_tree().create_timer(0.1, true, false, true).timeout
	await get_tree().process_frame


## Threaded load so the loading label keeps updating instead of the game
## freezing on a mid-fade frame. Falls back to a blocking load on failure.
func _load_async(path: String) -> PackedScene:
	if path.is_empty() or not ResourceLoader.exists(path):
		push_error("SceneTransition: scene not found: %s" % path)
		return null
	var err := ResourceLoader.load_threaded_request(path, "PackedScene")
	if err != OK:
		push_warning("SceneTransition: threaded load refused for %s (error %d)" % [path, err])
		return _load_blocking(path)
	var progress: Array = []
	while true:
		var status := ResourceLoader.load_threaded_get_status(path, progress)
		if status == ResourceLoader.THREAD_LOAD_IN_PROGRESS:
			if progress.size() > 0:
				_label.text = "Loading… %d%%" % int(round(float(progress[0]) * 100.0))
			await get_tree().process_frame
		elif status == ResourceLoader.THREAD_LOAD_LOADED:
			break
		else:
			push_warning("SceneTransition: threaded load of %s failed, loading blocking" % path)
			return _load_blocking(path)
	_label.text = "Loading…"
	_prefetching.erase(path)
	return ResourceLoader.load_threaded_get(path) as PackedScene


func _load_blocking(path: String) -> PackedScene:
	_prefetching.erase(path)
	_label.text = "Loading…"
	var packed := ResourceLoader.load(path, "PackedScene") as PackedScene
	if packed == null:
		push_error("SceneTransition: could not load %s" % path)
	return packed


func _fade_to(alpha: float, duration: float) -> void:
	if duration <= 0.0:
		_fade_rect.color.a = alpha
		return
	var tween := create_tween()
	tween.set_pause_mode(Tween.TWEEN_PAUSE_PROCESS)
	tween.tween_property(_fade_rect, "color:a", alpha, duration)
	await tween.finished
