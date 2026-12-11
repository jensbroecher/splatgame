extends SceneTree
## Dev helper: renders Puka in several poses to PNGs.
## Run:  Godot --path . --script res://tools/puka_shot.gd -- <outdir>

var cat: Node3D
var frame := 0
var plan := [
	{"mode": "stand", "speed": 0.0, "frames": 90, "name": "stand"},
	{"mode": "stand", "speed": 1.4, "frames": 90, "name": "walk"},
	{"mode": "stand", "speed": 4.2, "frames": 90, "name": "gallop"},
	{"mode": "sit", "speed": 0.0, "frames": 90, "name": "sit"},
	{"mode": "lie", "speed": 0.0, "frames": 90, "name": "lie"},
]
var step := 0
var step_frame := 0
var outdir := "/tmp"


func _init() -> void:
	var args := OS.get_cmdline_user_args()
	if args.size() > 0:
		outdir = args[0]
	root.size = Vector2i(900, 600)
	var env := WorldEnvironment.new()
	var e := Environment.new()
	e.background_mode = Environment.BG_COLOR
	e.background_color = Color(0.45, 0.55, 0.65)
	e.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	e.ambient_light_color = Color(0.65, 0.7, 0.78)
	env.environment = e
	root.add_child(env)
	var light := DirectionalLight3D.new()
	light.rotation_degrees = Vector3(-50, -30, 0)
	root.add_child(light)
	var cam := Camera3D.new()
	root.add_child(cam)
	cam.look_at_from_position(Vector3(1.0, 0.5, -1.3), Vector3(0, 0.25, 0))  # front-right (she faces -Z)
	var floor_mesh := MeshInstance3D.new()
	var pm := PlaneMesh.new()
	pm.size = Vector2(6, 6)
	floor_mesh.mesh = pm
	root.add_child(floor_mesh)
	cat = load("res://characters/puka/puka_cat.gd").new()
	root.add_child(cat)
	cat.calm = true


func _process(delta: float) -> bool:
	var p: Dictionary = plan[step]
	cat.update(1.0 / 60.0, {"speed": p.speed, "yawRate": 0.0, "vy": 0.0, "grounded": true, "mode": p.mode, "crouch": 0.0})
	step_frame += 1
	if step_frame == p.frames:
		var img := root.get_texture().get_image()
		img.save_png("%s/puka_%s.png" % [outdir, p.name])
		print("saved ", p.name)
		step += 1
		step_frame = 0
		if step >= plan.size():
			quit()
	return false
