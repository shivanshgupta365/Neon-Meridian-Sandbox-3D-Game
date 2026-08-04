extends SceneTree

var failures := 0


func _initialize() -> void:
	call_deferred("_run")


func _run() -> void:
	var game: Node3D = load("res://main.tscn").instantiate()
	root.add_child(game)
	await physics_frame
	await physics_frame

	var specs := VehicleCatalog.all_specs()
	_assert(specs.size() == 12, "Vehicle catalog exposes twelve gameplay classes")
	var spawned_specs: Dictionary = {}
	var traffic_colors: Dictionary = {}
	for vehicle in game.traffic.get_enterable_vehicles():
		spawned_specs[vehicle.spec_id] = true
		if vehicle.traffic_controlled:
			traffic_colors[vehicle.body_color.to_html(false)] = true
		_assert(vehicle.spec.collider_size.z >= 4.0 and vehicle.spec.collider_size.z > vehicle.spec.collider_size.x, "Vehicle class has road-realistic length and width")
		_assert(vehicle.spec != null and vehicle.spec.collider_size.x > 0.0, "Every spawned ground vehicle has a calibrated spec and collider")
		if vehicle.spec_id != &"sedan":
			_assert(is_equal_approx(vehicle.spec.visual_yaw, PI) and vehicle.spec.visual_scale > 1.0, "Imported vehicle visual is calibrated from +Z art to -Z physics")
	_assert(spawned_specs.size() == 12, "Every catalog vehicle class has an active enterable spawn path")
	_assert(traffic_colors.size() >= 6, "Traffic uses varied vehicle paints rather than a monotone fleet")
	var fleet_save: Array = game._snapshot_vehicle_fleet()
	var first_saved: Variant = fleet_save[0] if not fleet_save.is_empty() else {}
	_assert(first_saved is Dictionary and (first_saved as Dictionary).get("transform") is Dictionary, "Vehicle saves persist instance transforms while retaining migration fields")
	_assert(game.traffic.trips.size() == 8, "Traffic budget uses eight mixed-class vehicles")
	_assert(game.pedestrians.get_active_agents().size() == 34, "Pedestrian budget uses thirty-two civilians and two hostiles")
	_assert(is_instance_valid(game.airport) and game.airport.get_node_or_null("MeridianRegional") != null, "Airport includes the original static regional aircraft")
	_assert(game.airport.find_child("HarborHelicopter", true, false) != null, "Airport includes the original static helicopter")
	_assert(AirportDistrict.CARGO_BAY_POSITION.x > 185.0 and AirportDistrict.CARGO_BAY_POSITION.x < 455.0, "Airport cargo bay remains inside the authored east district")
	_assert(_airport_bays_are_clear(game), "Parked airport vehicles are outside terminal, cargo, and hangar collision volumes")

	game.queue_free()
	await process_frame
	if failures == 0:
		print("PASS: vehicle fleet and airport district")
	quit(failures)


func _assert(condition: bool, message: String) -> void:
	if condition:
		print("PASS: ", message)
	else:
		failures += 1
		push_error("FAIL: " + message)


func _airport_bays_are_clear(game: Node3D) -> bool:
	var blocked := [
		[Vector3(244, 0, 52), Vector3(54, 14, 34)],
		[Vector3(252, 0, -50), Vector3(46, 18, 38)],
		[AirportDistrict.CARGO_BAY_POSITION, Vector3(22, 5, 18)],
	]
	for vehicle_id in [&"airport_truck", &"airport_flatbed", &"airport_ambulance"]:
		var candidate: ArcadeVehicle
		for vehicle in game.traffic.get_enterable_vehicles():
			if vehicle.vehicle_id == vehicle_id:
				candidate = vehicle
				break
		if not is_instance_valid(candidate):
			return false
		for volume in blocked:
			var center := volume[0] as Vector3
			var size := volume[1] as Vector3
			var overlaps_x := absf(candidate.global_position.x - center.x) < (candidate.spec.collider_size.x + size.x) * 0.5
			var overlaps_z := absf(candidate.global_position.z - center.z) < (candidate.spec.collider_size.z + size.z) * 0.5
			if overlaps_x and overlaps_z:
				return false
	return true
