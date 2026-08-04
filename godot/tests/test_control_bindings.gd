extends SceneTree

var failures := 0


func _initialize() -> void:
	call_deferred("_run")


func _run() -> void:
	var game: Node3D = load("res://main.tscn").instantiate()
	root.add_child(game)
	await physics_frame

	var on_foot_actions: Array[StringName] = [
		&"move_forward", &"move_back", &"move_left", &"move_right", &"sprint",
		&"aim", &"fire", &"reload", &"melee", &"enter_exit_vehicle", &"interact",
		&"cycle_camera_view", &"map_toggle", &"phone_toggle", &"pause_cursor",
	]
	var driving_actions: Array[StringName] = [
		&"vehicle_forward", &"vehicle_back", &"vehicle_left", &"vehicle_right",
		&"jump_handbrake", &"enter_exit_vehicle", &"cycle_camera_view", &"map_toggle", &"pause_cursor",
	]
	for action in on_foot_actions:
		_assert(InputMap.has_action(action), "On-foot HUD action is assigned: %s" % action)
	for action in driving_actions:
		_assert(InputMap.has_action(action), "Driving HUD action is assigned: %s" % action)
	_assert("WASD / ARROWS" in game.hud._controls_text(false), "On-foot controls describe camera-relative movement")
	_assert("THROTTLE / BRAKE / REVERSE" in game.hud._controls_text(true), "Driving controls describe the forward/reverse sequence")
	_assert(_has_key(&"cycle_camera_view", KEY_V), "V is bound to three-mode camera cycling")
	_assert(_has_key(&"quality_toggle", KEY_F2), "F2 remains bound to graphics quality")

	game.queue_free()
	await process_frame
	if failures == 0:
		print("PASS: displayed control bindings")
	quit(failures)


func _has_key(action: StringName, keycode: Key) -> bool:
	for event in InputMap.action_get_events(action):
		if event is InputEventKey and event.physical_keycode == keycode:
			return true
	return false


func _assert(condition: bool, message: String) -> void:
	if condition:
		print("PASS: ", message)
	else:
		failures += 1
		push_error("FAIL: " + message)
