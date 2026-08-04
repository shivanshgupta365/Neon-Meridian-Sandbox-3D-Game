extends SceneTree

var failures := 0


func _initialize() -> void:
	call_deferred("_run")


func _run() -> void:
	var game: Node3D = load("res://main.tscn").instantiate()
	root.add_child(game)
	await physics_frame
	await physics_frame

	game.player.global_position = MissionSystem.CLUB_ENTRANCE
	await physics_frame
	game.player.global_position = WorldInteractionSystem.SHOP_POSITION
	game.interactions.interact_nearest()
	game._enter_vehicle(game.vehicle)
	await physics_frame
	var checkpoint_position: Vector3 = game.vehicle.global_position
	var checkpoint_yaw: float = game.vehicle.rotation.y
	_assert(game.missions.stage == 3, "Delivery mission captures a vehicle checkpoint")
	game.vehicle.global_position = Vector3(80.0, 0.0, -80.0)
	game.vehicle.rotation.y = 1.8
	game.player.health = 7.0
	game.wanted.add_heat(220.0, game.player.global_position)
	game.missions.restart_from_checkpoint("MANUAL RETRY")
	_assert(is_equal_approx(game.player.health, game.player.max_health), "Manual retry restores checkpoint health")
	_assert(game.wanted.level == 0, "Manual retry restores checkpoint wanted state")
	_assert(absf(angle_difference(game.vehicle.rotation.y, checkpoint_yaw)) < 0.01, "Manual retry restores checkpoint vehicle heading")
	game.player.apply_damage(999.0)
	_assert(game.missions.stage == 3, "Player incapacitation restarts the current mission checkpoint")
	_assert(game.vehicle.global_position.distance_to(checkpoint_position) < 0.01, "Mission restart restores the saved vehicle checkpoint")
	_assert(game.missions.last_failure_reason == "ROOK WAS DOWNED", "Mission restart records a clear failure reason")

	game.queue_free()
	await process_frame
	if failures == 0:
		print("PASS: mission checkpoint restart recovery")
	quit(failures)


func _assert(condition: bool, message: String) -> void:
	if condition:
		print("PASS: ", message)
	else:
		failures += 1
		push_error("FAIL: " + message)
