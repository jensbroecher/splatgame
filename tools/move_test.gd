extends SceneTree
## Dev helper: drives the player through every move and prints state. Run:
##   Godot --headless --path . --script res://tools/move_test.gd

var player: CharacterBody3D
var f := 0
var log_hits := 0


func _init() -> void:
	var floor_body := StaticBody3D.new()
	var cs := CollisionShape3D.new()
	var bs := BoxShape3D.new()
	bs.size = Vector3(60, 1, 60)
	cs.shape = bs
	floor_body.add_child(cs)
	floor_body.position.y = -0.5
	root.add_child(floor_body)
	var dummy := StaticBody3D.new()
	var dcs := CollisionShape3D.new()
	var db := BoxShape3D.new()
	db.size = Vector3(1, 1, 1)
	dcs.shape = db
	dummy.add_child(dcs)
	dummy.position = Vector3(5, 0.5, 5.0)
	dummy.name = "StaticBody3D2"
	dummy.set_script(load("res://tools/move_test_dummy.gd"))
	root.add_child(dummy)
	player = load("res://player.tscn").instantiate()
	root.add_child(player)
	player.sword_hit.connect(func(b, s): print("  HIT ", b.name, " step ", s))


func _act() -> String:
	return str(player._act)


func _physics_process(_d: float) -> bool:
	f += 1
	match f:
		10: player._try_roll(); print("roll -> ", _act())
		70: print("after roll: ", _act(), " pos ", player.global_position.snapped(Vector3.ONE * 0.01))
		75: player._try_slide(); print("slide -> ", _act())
		150: print("after slide: ", _act())
		155: player._try_backflip(); print("backflip -> ", _act())
		200: print("backflip mid: ", _act(), " y ", player.global_position.y)
		301: root.get_node("StaticBody3D2").position = Vector3(0, 0.5, player.global_position.z + 1.1)
		300: print("after backflip: ", _act(), " pos ", player.global_position.snapped(Vector3.ONE * 0.01))
		305: player._try_toggle_sword(); print("draw -> ", _act(), " equipped ", player.anime_character.is_sword_equipped())
		370: print("after draw: ", _act())
		372: player._try_attack(); print("attack1 -> ", _act())
		390: player._try_attack()  # queue combo
		470: print("combo now ", player._combo, " act ", _act())
		475: player._try_attack()
		600: print("end: ", _act(), " combo ", player._combo)
		601: player._try_toggle_sword()
		680: print("sheathed: ", player.anime_character.is_sword_equipped(), _act()); quit()
	return false
