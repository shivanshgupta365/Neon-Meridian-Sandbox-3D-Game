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
	_assert(game.missions.stage == 3, "Delivery mission captures a vehicle checkpoint")
	game.vehicle.global_position = Vector3(80.0, 0.0, -80.0)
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
