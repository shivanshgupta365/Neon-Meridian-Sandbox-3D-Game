extends SceneTree

var failures := 0


func _initialize() -> void:
	call_deferred("_run")


func _run() -> void:
	var game: Node3D = load("res://main.tscn").instantiate()
	root.add_child(game)
	await physics_frame
	await physics_frame
	game.traffic.set_physics_process(false)

	var saved_position := Vector3(18.0, 0.0, 72.0)
	var saved_yaw := 0.63
	var saved_linear_velocity := Vector3(4.0, 0.0, -2.0)
	var saved_angular_velocity := Vector3(0.0, 0.7, 0.0)
	game.vehicle.freeze = true
	game._enter_vehicle(game.vehicle)
	game.vehicle.global_position = saved_position
	game.vehicle.rotation.y = saved_yaw
	game.vehicle.linear_velocity = saved_linear_velocity
	game.vehicle.angular_velocity = saved_angular_velocity
	game.vehicle.integrity = 46.0
	var driving_save: Dictionary = game.save_system.snapshot()
	var driving_data := driving_save.get("driving", {}) as Dictionary
	_assert(bool(driving_data.get("active", false)), "Driving saves include active driving state")
	_assert(int(driving_data.get("vehicle_index", -1)) >= 0, "Driving saves identify the controlled vehicle")

	game.vehicle.linear_velocity = Vector3.ZERO
	game.vehicle.angular_velocity = Vector3.ZERO
	game._exit_vehicle()
	game.player.global_position = Vector3(-80.0, 0.25, -80.0)
	_assert(game.save_system.apply_snapshot(driving_save), "Driving save loads")
	_assert(game.current_vehicle == game.vehicle and game.vehicle.player_controlled, "Load restores vehicle control")
	_assert(not game.player.control_enabled and not game.player.visible, "Load disables on-foot player control while driving")
	_assert((game.player.collision_layer & (1 << 1)) == 0, "Hidden driver no longer blocks traffic or vehicles")
	_assert(game.camera_rig.target == game.vehicle and game.camera_rig.driving_mode, "Load restores driving camera target")
	_assert(game.hud.vehicle == game.vehicle, "Load restores vehicle HUD target")
	_assert(game.vehicle.global_position.distance_to(saved_position) < 0.01, "Load restores vehicle location")
	_assert(absf(angle_difference(game.vehicle.rotation.y, saved_yaw)) < 0.01, "Load restores vehicle heading")
	_assert(game.vehicle.linear_velocity.distance_to(saved_linear_velocity) < 0.01, "Load restores vehicle velocity")
	_assert(game.player.global_position.distance_to(saved_position) < 0.01, "Hidden player stays coherent with saved driving location")
	_assert(is_equal_approx(game.vehicle.integrity, 46.0), "Fleet save restores vehicle integrity")

	var legacy_save := driving_save.duplicate(true)
	legacy_save.erase("driving")
	game.vehicle.linear_velocity = Vector3.ZERO
	game.vehicle.angular_velocity = Vector3.ZERO
	_assert(game.save_system.apply_snapshot(legacy_save), "Legacy SaveGameV1 without driving state loads")
	_assert(game.current_vehicle == null and game.player.control_enabled and game.player.visible, "Legacy save restores on-foot control")
	_assert((game.player.collision_layer & (1 << 1)) != 0, "On-foot player restores collision participation")
	_assert(game.camera_rig.target == game.player and not game.camera_rig.driving_mode, "Legacy save restores on-foot camera")

	game.player.global_position = Vector3(-12.0, 0.25, 18.0)
	game.player.velocity = Vector3(2.5, 0.0, -1.5)
	var on_foot_save: Dictionary = game.save_system.snapshot()
	game.player.global_position = Vector3(60.0, 12.0, 60.0)
	game.player.velocity = Vector3(-9.0, -7.0, 8.0)
	_assert(game.save_system.apply_snapshot(on_foot_save), "On-foot save loads")
	_assert(game.player.global_position.distance_to(Vector3(-12.0, 0.25, 18.0)) < 0.01, "On-foot load restores the saved position")
	_assert(game.player.velocity.distance_to(Vector3(2.5, 0.0, -1.5)) < 0.01, "On-foot load restores saved velocity instead of retaining pre-load momentum")

	var state_before_invalid_load: Vector3 = game.player.global_position
	var invalid_driving_save := legacy_save.duplicate(true)
	invalid_driving_save["player"]["position"] = [72.0, 0.25, -72.0]
	invalid_driving_save["driving"] = {"active": true, "vehicle_index": 999, "position": [72.0, 0.0, -72.0], "linear_velocity": [0.0, 0.0, 0.0], "angular_velocity": [0.0, 0.0, 0.0]}
	_assert(not game.save_system.apply_snapshot(invalid_driving_save), "Invalid driving save is rejected")
	_assert(game.player.global_position.distance_to(state_before_invalid_load) < 0.01, "Rejected driving save leaves live player state unchanged")

	var negative_time_save := legacy_save.duplicate(true)
	negative_time_save["time_minutes"] = -15.0
	_assert(game.save_system.apply_snapshot(negative_time_save), "Finite negative legacy clock value loads")
	_assert(is_equal_approx(game.day_night.minutes, 1425.0), "Loaded clock wraps into the valid day range")

	var checkpoint_save: Dictionary = game.missions.serialize()
	checkpoint_save["stage"] = 3
	checkpoint_save["checkpoint_index"] = 1
	checkpoint_save["recovery_checkpoint_stage"] = 3
	checkpoint_save["recovery_checkpoint_index"] = 1
	checkpoint_save["recovery_checkpoint_position"] = [31.0, 0.25, -41.0]
	game.missions.apply_save(checkpoint_save)
	_assert(game.missions.checkpoint_position.distance_to(Vector3(31.0, 0.25, -41.0)) < 0.01, "Mission save preserves the stored recovery checkpoint")

	game.queue_free()
	await process_frame
	if failures == 0:
		print("PASS: driving save state and legacy compatibility")
	quit(failures)


func _assert(condition: bool, message: String) -> void:
	if condition:
		print("PASS: ", message)
	else:
		failures += 1
		push_error("FAIL: " + message)
