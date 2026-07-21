extends SceneTree

var failures := 0


func _initialize() -> void:
	call_deferred("_run")


func _run() -> void:
	var game: Node = load("res://main.tscn").instantiate()
	root.add_child(game)
	await physics_frame
	await physics_frame
	var traffic: TrafficSystem = game.traffic
	var seized: ArcadeVehicle = traffic.trips[0].car
	game.player.global_position = seized.global_position + Vector3.RIGHT
	game._enter_vehicle(seized)
	_assert(seized.is_in_group(TrafficSystem.ENTERABLE_VEHICLE_GROUP), "Released traffic car remains in the enterable registry")
	_assert(not _has_trip_for_car(traffic, seized), "Released traffic car detaches from AI trips")

	seized.linear_velocity = AxisConventions.planar_forward(seized.global_transform.basis) * (game.MAX_EXIT_SPEED + 1.0)
	_assert(not game._exit_vehicle(), "Unsafe-speed vehicle exit is blocked")
	_assert(game.current_vehicle == seized and seized.player_controlled, "Blocked exit keeps the player in control of the car")

	seized.linear_velocity = Vector3.ZERO
	_assert(game._exit_vehicle(), "Safe-speed vehicle exit succeeds")
	_assert(game._nearest_enterable_vehicle() == seized, "Released traffic car can be re-entered after exit")

	var observer_trip: TrafficSystem.TrafficTrip = traffic.trips[0]
	var controlled_car: ArcadeVehicle = traffic.trips[1].car
	traffic.release_vehicle(controlled_car)
	controlled_car.set_player_controlled(true)
	var observer := observer_trip.car
	var forward := AxisConventions.planar_forward(observer.global_transform.basis)
	controlled_car.global_position = observer.global_position + forward * 6.0
	_assert(traffic._obstacle_distance(observer_trip) <= 6.1, "Traffic detects a player-controlled vehicle ahead")

	var respawning_trip: TrafficSystem.TrafficTrip = traffic.trips[0]
	respawning_trip.car.global_position = Vector3(320.0, TrafficSystem.RECOVERY_HEIGHT, 320.0)
	var blockers: Array[ArcadeVehicle] = []
	for candidate in traffic.get_enterable_vehicles():
		if candidate != respawning_trip.car:
			blockers.append(candidate)
	while blockers.size() < traffic.graph.spawn_nodes.size():
		var blocker := ArcadeVehicle.new()
		game.add_child(blocker)
		traffic.register_enterable_vehicle(blocker)
		blockers.append(blocker)
	for index in range(traffic.graph.spawn_nodes.size()):
		blockers[index].global_position = traffic.graph.position_of(traffic.graph.spawn_nodes[index]) + Vector3.UP * TrafficSystem.RECOVERY_HEIGHT
	var original_position := respawning_trip.car.global_position
	_assert(not traffic._respawn_trip(respawning_trip), "Traffic refuses an occupied respawn point")
	_assert(respawning_trip.car.global_position.distance_to(original_position) < 0.01, "Occupied respawn leaves the active car in place")

	for index in range(blockers.size()):
		blockers[index].global_position = Vector3(260.0 + index * 8.0, TrafficSystem.RECOVERY_HEIGHT, 260.0)
	_assert(traffic._respawn_trip(respawning_trip), "Traffic respawns once clear entry points are available")
	var expected_yaw := traffic._path_yaw(respawning_trip.path, 0)
	_assert(absf(angle_difference(respawning_trip.car.rotation.y, expected_yaw)) < 0.01, "Respawn aligns vehicle yaw to its route")
	respawning_trip.path_index = 1
	traffic._recover_trip(respawning_trip)
	var recovery_yaw := traffic._path_yaw(respawning_trip.path, respawning_trip.path_index)
	_assert(absf(angle_difference(respawning_trip.car.rotation.y, recovery_yaw)) < 0.01, "Recovery aligns vehicle yaw to its next route segment")

	game.queue_free()
	await process_frame
	if failures == 0:
		print("PASS: vehicle interaction registry")
	quit(failures)


func _assert(condition: bool, message: String) -> void:
	if condition:
		print("PASS: ", message)
	else:
		failures += 1
		push_error("FAIL: " + message)


func _has_trip_for_car(traffic: TrafficSystem, car: ArcadeVehicle) -> bool:
	for trip in traffic.trips:
		if trip.car == car:
			return true
	return false
