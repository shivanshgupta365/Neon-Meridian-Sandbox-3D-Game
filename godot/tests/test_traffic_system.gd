extends SceneTree

var failures := 0


func _initialize() -> void:
	call_deferred("_run")


func _run() -> void:
	var game: Node = load("res://main.tscn").instantiate()
	root.add_child(game)
	await process_frame
	await physics_frame
	var traffic: TrafficSystem = game.traffic
	_assert_true(traffic.trips.size() == 8, "Eight mixed-class traffic trips spawned")
	_assert_true(_unique_ids(traffic.graph.spawn_nodes) and _unique_ids(traffic.graph.exit_nodes), "Lane graph has unique spawn and exit markers")
	traffic._invalidate_candidate_cache()
	var cache_refreshes_before := traffic._candidate_cache_refresh_count
	var cached_vehicles := traffic._cached_enterable_vehicles()
	var cached_pedestrians := traffic._cached_pedestrian_agents()
	_assert_true(cached_vehicles.size() >= traffic.trips.size(), "Traffic candidate cache includes active traffic vehicles")
	_assert_true(cached_pedestrians.size() == traffic.pedestrians.get_active_agents().size(), "Traffic candidate cache includes active pedestrians")
	_assert_true(traffic._candidate_cache_refresh_count == cache_refreshes_before + 1, "Traffic builds one shared candidate snapshot")
	_assert_true(traffic.spatial_hash_bucket_count() > 0, "Traffic indexes cached candidates into local spatial buckets")
	traffic._cached_enterable_vehicles()
	traffic._cached_pedestrian_agents()
	_assert_true(traffic._candidate_cache_refresh_count == cache_refreshes_before + 1, "Traffic reuses candidate snapshot within one physics frame")
	var late_candidate := ArcadeVehicle.new()
	game.add_child(late_candidate)
	late_candidate.add_to_group(TrafficSystem.ENTERABLE_VEHICLE_GROUP)
	_assert_true(not traffic._cached_enterable_vehicles().has(late_candidate), "Traffic cache stays stable until the next explicit refresh")
	traffic._refresh_candidate_cache(true)
	_assert_true(traffic._cached_enterable_vehicles().has(late_candidate), "Traffic cache refresh picks up newly registered vehicle candidates")
	_assert_true(traffic._nearby_vehicle_candidates(late_candidate.global_position, 3.0).has(late_candidate), "Traffic queries nearby vehicle candidates through the spatial index")
	late_candidate.remove_from_group(TrafficSystem.ENTERABLE_VEHICLE_GROUP)
	late_candidate.queue_free()
	traffic._invalidate_candidate_cache()

	var starting_positions: Dictionary = {}
	var minimum_heights: Dictionary = {}
	var maximum_heights: Dictionary = {}
	var maximum_tilts: Dictionary = {}
	for trip in traffic.trips:
		var car_id := trip.car.get_instance_id()
		starting_positions[car_id] = trip.car.global_position
		minimum_heights[car_id] = INF
		maximum_heights[car_id] = -INF
		maximum_tilts[car_id] = 0.0
		_assert_true(trip.path.size() >= 4, "Trip uses a multi-segment lane path")
		_assert_true(_path_has_no_repeated_nodes(trip.path), "Trip path has no circular node repetition")
		_assert_true(traffic.graph.is_valid_path(trip.path), "Trip path follows declared lane edges")

	for _index in range(480):
		await physics_frame
		if _index >= 90 and _index < 240:
			for trip in traffic.trips:
				var car_id := trip.car.get_instance_id()
				minimum_heights[car_id] = minf(minimum_heights[car_id], trip.car.global_position.y)
				maximum_heights[car_id] = maxf(maximum_heights[car_id], trip.car.global_position.y)
				maximum_tilts[car_id] = maxf(maximum_tilts[car_id], maxf(absf(trip.car.rotation.x), absf(trip.car.rotation.z)))

	for trip in traffic.trips:
		var car_id := trip.car.get_instance_id()
		var start: Vector3 = starting_positions.get(car_id, trip.car.global_position) as Vector3
		var moved := trip.car.global_position.distance_to(start)
		_assert_true(moved > 2.0, "Traffic car advances along its trip moved=%.2f" % moved)
		_assert_true(_is_public_traffic_space(trip.car.global_position), "Traffic car remains on city or airport public roads")
		_assert_true(absf(trip.car.global_position.x - 355.0) > 48.0, "Traffic never enters the runway")
		_assert_true(absf(trip.car.global_position.y) < 0.15, "Traffic car remains planted on the road y=%.3f" % trip.car.global_position.y)
		var vertical_range: float = maximum_heights[car_id] - minimum_heights[car_id]
		_assert_true(vertical_range < 0.14, "Traffic suspension does not hop on level roads vertical_range=%.3f" % vertical_range)
		_assert_true(maximum_tilts[car_id] < 0.1, "Traffic chassis remains level max_tilt=%.3f" % maximum_tilts[car_id])
		if trip.car.linear_velocity.length() > 1.0:
			var forward := AxisConventions.planar_forward(trip.car.global_transform.basis)
			_assert_true(trip.car.linear_velocity.normalized().dot(forward) > 0.25, "Traffic car travels toward its visible front")

	var graph := LaneGraph.new()
	graph.add_node(&"start", Vector3.ZERO, true)
	graph.add_node(&"finish", Vector3.FORWARD, false, true)
	graph.add_edge(&"start", &"missing")
	_assert_true(graph.shortest_path(&"start", &"finish").is_empty(), "Lane graph rejects dangling edges")
	graph.add_edge(&"start", &"finish")
	_assert_true(graph.is_valid_path(graph.shortest_path(&"start", &"finish")), "Lane graph returns connected valid routes")

	var observer_trip: TrafficSystem.TrafficTrip = traffic.trips[0]
	var blocker_trip: TrafficSystem.TrafficTrip = traffic.trips[1]
	var observer := observer_trip.car
	var blocker := blocker_trip.car
	var original_blocker_position := blocker.global_position
	var observer_forward := AxisConventions.planar_forward(observer.global_transform.basis)
	var isolated_car_positions: Dictionary = {}
	for trip in traffic.trips:
		if trip.car != observer and trip.car != blocker:
			isolated_car_positions[trip.car.get_instance_id()] = trip.car.global_position
			trip.car.global_position = observer.global_position - observer_forward * 100.0
	var player_was_visible: bool = game.player.visible
	game.player.visible = false
	var pedestrian_positions: Dictionary = {}
	for pedestrian in traffic.pedestrians.get_active_agents():
		pedestrian_positions[pedestrian.get_instance_id()] = pedestrian.global_position
		pedestrian.global_position = observer.global_position - observer_forward * 100.0
	blocker.global_position = observer.global_position + observer_forward * 4.0
	_assert_true(traffic._obstacle_distance(observer_trip) < 4.1, "Traffic detects a vehicle directly ahead")
	traffic._update_trip(observer_trip, 1.0 / 60.0, traffic.get_enterable_vehicles())
	_assert_true(observer.ai_throttle <= 0.0, "Traffic does not accelerate into a close obstacle")
	blocker.global_position = observer.global_position - observer_forward * 4.0
	_assert_true(traffic._obstacle_distance(observer_trip) > 20.0, "Traffic ignores a vehicle behind its lane direction")
	blocker.global_position = original_blocker_position
	for trip in traffic.trips:
		var original_position: Variant = isolated_car_positions.get(trip.car.get_instance_id())
		if original_position is Vector3:
			trip.car.global_position = original_position
	game.player.visible = player_was_visible
	for pedestrian in traffic.pedestrians.get_active_agents():
		var original_position: Variant = pedestrian_positions.get(pedestrian.get_instance_id())
		if original_position is Vector3:
			pedestrian.global_position = original_position

	var recovery_trip: TrafficSystem.TrafficTrip = traffic.trips[2]
	var recovery_index := recovery_trip.path_index + 1
	var recovery_blocker := traffic.trips[3].car
	var original_recovery_blocker_position := recovery_blocker.global_position
	var blocked_recovery_position := traffic.graph.position_of(recovery_trip.path[recovery_index])
	recovery_blocker.global_position = blocked_recovery_position
	recovery_trip.car.global_position = traffic.graph.position_of(recovery_trip.path[recovery_trip.path_index])
	traffic._recover_trip(recovery_trip)
	_assert_true(recovery_trip.car.global_position.distance_to(blocked_recovery_position) > TrafficSystem.SPAWN_OCCUPANCY_RADIUS, "Recovery never teleports into an occupied lane point")
	recovery_blocker.global_position = original_recovery_blocker_position

	var respawning_trip: TrafficSystem.TrafficTrip = traffic.trips[3]
	var spawn_blockers: Array[ArcadeVehicle] = []
	for trip in traffic.trips:
		if trip.car != respawning_trip.car:
			spawn_blockers.append(trip.car)
	while spawn_blockers.size() < traffic.graph.spawn_nodes.size():
		var spawn_blocker := ArcadeVehicle.new()
		game.add_child(spawn_blocker)
		traffic.register_enterable_vehicle(spawn_blocker)
		spawn_blockers.append(spawn_blocker)
	for index in range(traffic.graph.spawn_nodes.size()):
		spawn_blockers[index].global_position = traffic.graph.position_of(traffic.graph.spawn_nodes[index])
	var open_start := traffic.graph.spawn_nodes[0]
	spawn_blockers[0].global_position = Vector3(300.0, 0.0, 300.0)
	_assert_true(traffic._respawn_trip(respawning_trip), "Respawn finds the only unoccupied valid entry point")
	_assert_true(respawning_trip.path[0] == open_start, "Respawn uses the available entry point rather than giving up early")
	spawn_blockers[0].global_position = traffic.graph.position_of(open_start)
	respawning_trip.path_index = respawning_trip.path.size()
	respawning_trip.car.linear_velocity = Vector3.ONE
	respawning_trip.car.angular_velocity = Vector3.UP
	traffic._update_trip(respawning_trip, 1.0 / 60.0, traffic.get_enterable_vehicles())
	_assert_true(respawning_trip.car.linear_velocity.is_zero_approx() and respawning_trip.car.angular_velocity.is_zero_approx(), "Traffic holds safely when every respawn entry is occupied")
	for spawn_blocker in spawn_blockers:
		if spawn_blocker != respawning_trip.car and spawn_blocker.get_parent() == game and spawn_blocker not in traffic.get_vehicles():
			spawn_blocker.queue_free()

	var seized: ArcadeVehicle = traffic.trips[0].car
	var before_takeover := traffic.trips.size()
	traffic.release_vehicle(seized)
	seized.set_player_controlled(true)
	_assert_true(traffic.trips.size() == before_takeover - 1, "Traffic takeover detaches AI trip")
	_assert_true(seized.player_controlled and not seized.traffic_controlled, "Seized traffic car uses player controller")

	if failures == 0:
		print("PASS: lane-graph traffic integration")
		quit(0)
	else:
		push_error("FAIL: %d traffic assertions" % failures)
		quit(1)


func _path_has_no_repeated_nodes(path: PackedStringArray) -> bool:
	var seen: Dictionary = {}
	for id in path:
		if seen.has(id):
			return false
		seen[id] = true
	return true


func _unique_ids(ids: PackedStringArray) -> bool:
	var seen: Dictionary = {}
	for id in ids:
		if seen.has(id):
			return false
		seen[id] = true
	return true


func _is_public_traffic_space(position_value: Vector3) -> bool:
	if absf(position_value.x) <= 112.0 and absf(position_value.z) <= 112.0:
		return true
	# Airport public approach and terminal access road only; runway/apron excluded.
	if position_value.x >= 108.0 and position_value.x <= 250.0 and absf(position_value.z - 8.0) <= 12.0:
		return true
	return position_value.x >= 174.0 and position_value.x <= 198.0 and position_value.z >= 0.0 and position_value.z <= 72.0


func _assert_true(condition: bool, message: String) -> void:
	if condition:
		print("PASS: ", message)
	else:
		failures += 1
		push_error("FAIL: " + message)
