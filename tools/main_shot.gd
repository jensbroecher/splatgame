extends Node
## Dev helper: loads main.tscn, lets Puka settle, teleports the player away, then saves screenshots.

var main: Node
var frames := 0
var outdir := "/tmp"


func _ready() -> void:
	var args := OS.get_cmdline_user_args()
	if args.size() > 0:
		outdir = args[0]
	main = load("res://main.tscn").instantiate()
	add_child(main)


func _process(_d: float) -> void:
	frames += 1
	var puka := main.get_node("Puka")
	var player := main.get_node("Player")
	if frames == 180:
		get_viewport().get_texture().get_image().save_png(outdir + "/main_a.png")
		print("puka at ", puka.global_position, " mode ", puka.mode)
		player.global_position += Vector3(14, 0, 0)
	if frames == 330:
		get_viewport().get_texture().get_image().save_png(outdir + "/main_b.png")
		print("player ", player.global_position, " puka ", puka.global_position)
		get_tree().quit()
	