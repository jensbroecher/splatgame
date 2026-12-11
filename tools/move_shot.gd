extends SceneTree
## Dev helper: renders contact sheets of the roll/slide/backflip/draw/attack animations.
## Run:  Godot --path . --script res://tools/move_shot.gd -- <outdir> [anim ...]

const ANIMS := ["roll", "slide", "backflip", "draw", "attack1", "attack2", "attack3"]
const COLS := 6

var ch: Node3D
var ap: AnimationPlayer
var outdir := "/tmp"
var anims: Array = []
var ai := 0
var fi := -1
var tiles: Array[Image] = []
var wait := 0


func _init() -> void:
	var args := OS.get_cmdline_user_args()
	if args.size() > 0:
		outdir = args[0]
	anims = ANIMS if args.size() < 2 else Array(args.slice(1))
	root.size = Vector2i(480, 560)
	var env := WorldEnvironment.new()
	var e := Environment.new()
	e.background_mode = Environment.BG_COLOR
	e.background_color = Color(0.5, 0.6, 0.7)
	e.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	e.ambient_light_color = Color(0.7, 0.72, 0.8)
	env.environment = e
	root.add_child(env)
	var light := DirectionalLight3D.new()
	light.rotation_degrees = Vector3(-50, 30, 0)
	root.add_child(light)
	var cam := Camera3D.new()
	cam.fov = 45.0
	root.add_child(cam)
	cam.look_at_from_position(Vector3(2.0, 1.2, 2.5), Vector3(0, 0.6, 0))
	ch = load("res://characters/anime_base/anime_character.tscn").instantiate()
	root.add_child(ch)


func _process(_d: float) -> bool:
	if ap == null:
		ap = ch.get_animation_player()
		if ap == null:
			return false
		ch.set_sword_equipped(true, false)
	if wait > 0:
		wait -= 1
		return false
	if fi >= 0:
		tiles.append(root.get_texture().get_image())
	fi += 1
	if fi >= COLS:
		_save_sheet()
		ai += 1
		fi = 0
		tiles.clear()
		if ai >= anims.size():
			quit()
			return false
	var a: String = anims[ai]
	ch.end_action()
	ap.play(a)
	ap.seek(ap.get_animation(a).length * float(fi) / float(COLS - 1), true)
	ap.pause()
	wait = 3
	return false


func _save_sheet() -> void:
	var w := 480
	var h := 560
	var sheet := Image.create(w * 3, h * 2, false, Image.FORMAT_RGBA8)
	for i in tiles.size():
		var t: Image = tiles[i]
		t.convert(Image.FORMAT_RGBA8)
		t.resize(w, h, Image.INTERPOLATE_BILINEAR)
		sheet.blit_rect(t, Rect2i(0, 0, w, h), Vector2i((i % 3) * w, (i / 3) * h))
	sheet.save_png("%s/%s.png" % [outdir, anims[ai]])
	print("saved ", anims[ai])
