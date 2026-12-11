extends CharacterBody3D
## Puka, a cat companion. Wanders near the player, trots or gallops to catch up when left behind,
## and idles with sitting, grooming, stretching, napping and the odd meow.

@export var model_scale: float = 1.6      ## visual size multiplier (the cat is ~0.35 m tall at 1.0)
@export var trot_speed: float = 2.2       ## world m/s
@export var gallop_speed: float = 6.5     ## world m/s
@export var comfort_radius: float = 3.0   ## idles when closer than this to the player
@export var catchup_radius: float = 9.0   ## gallops when farther than this
@export var turn_speed: float = 8.0

var cat: Node3D
var player: Node3D
var gravity: float = ProjectSettings.get_setting("physics/3d/default_gravity", 9.8)
var yaw_rate := 0.0
var mode := "stand"
var idle_timer := 2.0
var wander_target := Vector3.ZERO
var has_wander := false
var _wander_time := 0.0


func _ready() -> void:
	cat = $Cat
	cat.scale = Vector3.ONE * model_scale
	await get_tree().process_frame
	player = get_tree().get_first_node_in_group("player")
	if player is CollisionObject3D:
		add_collision_exception_with(player)


func _physics_process(delta: float) -> void:
	if not is_on_floor():
		velocity.y -= gravity * delta

	var want_dir := Vector3.ZERO
	var want_speed := 0.0
	var look := Vector2.ZERO
	var to_player := Vector3.ZERO
	var dist := 0.0
	if player:
		to_player = player.global_position - global_position
		to_player.y = 0.0
		dist = to_player.length()

	if player and dist > catchup_radius:
		want_dir = to_player / dist
		want_speed = gallop_speed
		_set_mode("stand")
		has_wander = false
	elif player and dist > comfort_radius * 1.6:
		want_dir = to_player / dist
		want_speed = trot_speed
		_set_mode("stand")
		has_wander = false
	else:
		# settled near the player: wander a little now and then, otherwise idle
		if has_wander:
			var to_t := wander_target - global_position
			to_t.y = 0.0
			_wander_time += delta
			if to_t.length() < 0.25 or _wander_time > 6.0:
				has_wander = false
			else:
				want_dir = to_t.normalized()
				want_speed = trot_speed * 0.55
		else:
			idle_timer -= delta
			if idle_timer <= 0.0:
				_pick_idle()
			if player and dist > 0.01:
				var local := global_transform.basis.inverse() * (to_player / dist)
				look = Vector2(clampf(atan2(-local.x, -local.z), -1.2, 1.2), 0.0)

	# movement
	var target_vel := want_dir * want_speed
	velocity.x = move_toward(velocity.x, target_vel.x, 18.0 * delta)
	velocity.z = move_toward(velocity.z, target_vel.z, 18.0 * delta)
	move_and_slide()

	# turning (the cat faces -Z)
	var old_yaw := rotation.y
	if want_dir.length_squared() > 0.01:
		rotation.y = lerp_angle(rotation.y, atan2(-want_dir.x, -want_dir.z), turn_speed * delta)
	yaw_rate = wrapf(rotation.y - old_yaw, -PI, PI) / maxf(delta, 0.0001)

	var planar := Vector2(velocity.x, velocity.z).length()
	var state := {
		"speed": planar / model_scale,       # the gait is in cat-model metres
		"yawRate": yaw_rate,
		"vy": velocity.y / model_scale,
		"grounded": is_on_floor(),
		"mode": mode,
		"crouch": 0.0,
	}
	if look != Vector2.ZERO:
		state["look"] = [look.x, look.y]
	cat.update(delta, state)


func _set_mode(m: String) -> void:
	mode = m


func _pick_idle() -> void:
	var r := randf()
	if mode == "stand":
		if r < 0.25:
			_set_mode("sit"); idle_timer = randf_range(4.0, 9.0)
		elif r < 0.4:
			_set_mode("lie"); idle_timer = randf_range(5.0, 10.0)
		elif r < 0.6:
			_start_wander(); idle_timer = randf_range(1.0, 2.5)
		elif r < 0.72:
			cat.meow(); idle_timer = randf_range(2.0, 4.0)
		elif r < 0.84:
			cat.stretch(); idle_timer = randf_range(2.0, 4.0)
		elif r < 0.92:
			cat.swat(); idle_timer = randf_range(2.0, 4.0)
		else:
			idle_timer = randf_range(2.0, 5.0)
	elif mode == "sit":
		if r < 0.4:
			cat.groom(); idle_timer = randf_range(3.5, 5.0)
		elif r < 0.55:
			cat.meow(); idle_timer = randf_range(3.0, 6.0)
		elif r < 0.8:
			_set_mode("stand"); idle_timer = randf_range(1.5, 3.0)
		else:
			_set_mode("lie"); idle_timer = randf_range(5.0, 10.0)
	elif mode == "lie":
		if r < 0.45:
			_set_mode("sleep"); idle_timer = randf_range(8.0, 16.0)
		elif r < 0.75:
			_set_mode("sit"); idle_timer = randf_range(3.0, 6.0)
		else:
			_set_mode("stand"); idle_timer = randf_range(1.5, 3.0)
	else:  # sleep
		_set_mode("lie")
		idle_timer = randf_range(2.0, 4.0)


func _start_wander() -> void:
	var a := randf() * TAU
	wander_target = global_position + Vector3(cos(a), 0, sin(a)) * randf_range(1.0, 2.5)
	has_wander = true
	_wander_time = 0.0
