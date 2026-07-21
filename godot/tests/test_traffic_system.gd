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
	_assert_true(traffic.trips.size() == 4, "Four benchmark traffic trips spawned")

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
		_assert_true(absf(trip.car.global_position.x) < 112.0 and absf(trip.car.global_position.z) < 112.0, "Traffic car remains inside road boundary")
		_assert_true(absf(trip.car.global_position.y) < 0.15, "Traffic car remains planted on the road y=%.3f" % trip.car.global_position.y)
		var vertical_range: float = maximum_heights[car_id] - minimum_heights[car_id]
		_assert_true(vertical_range < 0.14, "Traffic suspension does not hop on level roads vertical_range=%.3f" % vertical_range)
		_assert_true(maximum_tilts[car_id] < 0.1, "Traffic chassis remains level max_tilt=%.3f" % maximum_tilts[car_id])
		if trip.car.linear_velocity.length() > 1.0:
			var forward := AxisConventions.planar_forward(trip.car.global_transform.basis)
			_assert_true(trip.car.linear_velocity.normalized().dot(forward) > 0.25, "Traffic car travels toward its visible front")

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


func _assert_true(condition: bool, message: String) -> void:
	if condition:
		print("PASS: ", message)
	else:
		failures += 1
		push_error("FAIL: " + message)
