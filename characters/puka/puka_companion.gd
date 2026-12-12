extends CharacterBody3D
## Puka, a cat companion. Wanders near the player, trots or gallops to catch up when left behind,
## and idles with sitting, grooming, stretching, napping and the odd meow.

@export var model_scale: float = 1.15     ## visual size multiplier (the cat is ~0.35 m tall at 1.0)
@export var coat_color: Color = Color(0.84, 0.43, 0.16)     ## main fur colour (warm ginger)
@export var marking_color: Color = Color(0.96, 0.91, 0.82)  ## bib, paws and muzzle markings
@export var trot_speed: float = 2.2       ## world m/s
@export var gallop_speed: float = 6.5     ## world m/s
@export var jump_velocity: float = 6.2    ## max upward jump impulse over obstacles
@export var max_jump_height: float = 1.65 ## tallest obstacle Puka will try to leap over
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
var _jump_cooldown := 0.0
var _was_on_floor := true
var _air_min_vy := 0.0


func _ready() -> void:
	cat = $Cat
	cat.scale = Vector3.ONE * model_scale
	cat.set_coat_colors(coat_color, marking_color)
	await get_tree().process_frame
	player = get_tree().get_first_node_in_group("player")
	if player is CollisionObject3D:
		add_collision_exception_with(player)


func _physics_process(delta: float) -> void:
	var on_floor := is_on_floor()
	if not on_floor:
		velocity.y -= gravity * delta
		_air_min_vy = minf(_air_min_vy, velocity.y)
	else:
		if not _was_on_floor and _air_min_vy < -1.5:
			cat.land(clampf(-_air_min_vy / 6.0, 0.35, 1.1))
			_jump_cooldown = 0.28
		_air_min_vy = 0.0
	_was_on_floor = on_floor
	if _jump_cooldown > 0.0:
		_jump_cooldown = maxf(0.0, _jump_cooldown - delta)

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

	# obstacle jumping: leap cleanly over walls, fences, boxes, rocks, and 1m ledges
	if on_floor and _jump_cooldown <= 0.0 and want_dir.length_squared() > 0.01 and want_speed > 0.1:
		var jump_vy := _check_obstacle_jump(want_dir, want_speed)
		if jump_vy > 0.0:
			velocity.y = jump_vy
			want_speed = maxf(want_speed, trot_speed * 1.25)
			_set_mode("stand")
			_jump_cooldown = 0.35

	# movement
	var target_vel := want_dir * want_speed
	var accel := 18.0 if on_floor else 12.0
	velocity.x = move_toward(velocity.x, target_vel.x, accel * delta)
	velocity.z = move_toward(velocity.z, target_vel.z, accel * delta)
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


func _check_obstacle_jump(dir: Vector3, speed: float) -> float:
	var space := get_world_3d().direct_space_state
	var exclude: Array[RID] = [get_rid()]
	if player is CollisionObject3D:
		exclude.append(player.get_rid())

	var look_dist := clampf(0.55 + speed * 0.14, 0.6, 1.35)
	var hit := {}
	# Probe at shin and chest height so low curbs, rocks, fences, boxes and ledges are all caught
	for h in [0.22, 0.55]:
		var from := global_position + Vector3(0.0, h, 0.0)
		var q := PhysicsRayQueryParameters3D.create(from, from + dir * look_dist)
		q.exclude = exclude
		var res := space.intersect_ray(q)
		if not res.is_empty():
			var n: Vector3 = res["normal"]
			# Ignore walkable slopes; only jump steep faces/obstacles
			if n.y < 0.65:
				hit = res
				break

	if hit.is_empty():
		if is_on_wall():
			return clampf(jump_velocity * 0.82, 4.2, jump_velocity)
		return 0.0

	# Verify overhead clearance so Puka doesn't jump into an impassable tall wall
	var high_from := global_position + Vector3(0.0, max_jump_height + 0.15, 0.0)
	var high_q := PhysicsRayQueryParameters3D.create(high_from, high_from + dir * (look_dist + 0.25))
	high_q.exclude = exclude
	if not space.intersect_ray(high_q).is_empty():
		return 0.0

	# Measure obstacle top height just past the hit point to pick a natural jump arc
	var hit_pos: Vector3 = hit["position"]
	var top_from := Vector3(hit_pos.x, global_position.y + max_jump_height + 0.25, hit_pos.z) + dir * 0.28
	var top_to := Vector3(top_from.x, global_position.y, top_from.z)
	var top_q := PhysicsRayQueryParameters3D.create(top_from, top_to)
	top_q.exclude = exclude
	var top_res := space.intersect_ray(top_q)
	var obs_h := 0.85
	if not top_res.is_empty():
		obs_h = clampf(top_res["position"].y - global_position.y, 0.25, max_jump_height)

	var needed_h := obs_h + 0.38
	return clampf(sqrt(2.0 * gravity * needed_h), 4.4, jump_velocity)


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
