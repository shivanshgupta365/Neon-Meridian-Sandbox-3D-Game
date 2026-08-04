extends SceneTree

var failures := 0


func _initialize() -> void:
	call_deferred("_run")


func _run() -> void:
	var has_three_districts := await _test_city_districts()
	var airport := AirportDistrict.new()
	root.add_child(airport)
	await physics_frame
	await physics_frame

	var has_aircraft_lookup := airport.has_method("get_flyable_aircraft")
	_assert(has_aircraft_lookup, "AirportDistrict exposes get_flyable_aircraft for the enterable regional aircraft")
	airport.queue_free()
	await process_frame

	var main_source := FileAccess.get_file_as_string("res://src/main.gd")
	var has_current_aircraft := "var current_aircraft" in main_source
	var routes_aircraft_to_maps := _active_actor_routes_aircraft(main_source)
	var configures_flight_descend := "_add_key_action(\"flight_descend\"" in main_source
	_assert(has_current_aircraft, "Main declares current_aircraft for flight ownership")
	_assert(routes_aircraft_to_maps, "Main routes current_aircraft through the map active-target provider")
	_assert(configures_flight_descend, "Main configures the flight_descend input action")

	if has_three_districts and has_aircraft_lookup and has_current_aircraft and routes_aircraft_to_maps and configures_flight_descend:
		var game := (load("res://main.tscn") as PackedScene).instantiate()
		root.add_child(game)
		await physics_frame
		await physics_frame
		var aircraft_value: Variant = (game.airport as AirportDistrict).call("get_flyable_aircraft")
		_assert(aircraft_value is FlyableAircraft, "Airport lookup returns a FlyableAircraft")
		if aircraft_value is FlyableAircraft:
			await _test_aircraft_entry_flight_and_map(game, aircraft_value as FlyableAircraft)
		game.queue_free()
		await process_frame
	if failures == 0:
		print("PASS: flight and three-city integration")
	quit(failures)


func _test_city_districts() -> bool:
	var manager := CityManager.new()
	root.add_child(manager)
	await physics_frame
	await physics_frame

	_assert(manager.city_count() == 3, "CityManager defines three cities")
	var expected_ids: Array[StringName] = [&"neon_strand", &"vice_bay", &"ironworks"]
	var has_each_district := true
	for city_id in expected_ids:
		_assert(manager.get_definition(city_id) != null, "CityManager defines %s" % city_id)
		var has_district := manager.generated_districts.has(city_id)
		_assert(has_district, "CityManager generates the %s district" % city_id)
		has_each_district = has_each_district and has_district
	var has_all_districts := manager.generated_districts.size() == expected_ids.size()
	_assert(has_all_districts, "CityManager generates exactly three city districts")

	manager.queue_free()
	await process_frame
	return has_all_districts and has_each_district


func _test_aircraft_entry_flight_and_map(game: Node, aircraft: FlyableAircraft) -> void:
	game.player.global_position = aircraft.global_position
	var enter_event := InputEventAction.new()
	enter_event.action = &"enter_exit_vehicle"
	enter_event.pressed = true
	game._unhandled_input(enter_event)
	await physics_frame
	await physics_frame

	_assert(aircraft.player_controlled, "Airport aircraft is enterable and player-pilotable")
	_assert(game.get(&"current_aircraft") == aircraft, "Entering the airport aircraft assigns main.current_aircraft")
	_assert(game.save_system._unsafe_save_active(), "Active flight blocks save/load instead of discarding aircraft state")
	_assert(game.map_system.minimap._map_target() == aircraft, "Minimap routes its active target to the piloted aircraft")
	_assert(game.map_system.full_map._map_target() == aircraft, "Full map routes its active target to the piloted aircraft")

	aircraft.global_position = Vector3(355.0, 0.16, 80.0)
	aircraft.rotation = Vector3.ZERO
	aircraft.velocity = Vector3.ZERO
	aircraft.airspeed = 0.0
	aircraft.throttle = 0.0
	Input.action_press(&"vehicle_forward")
	await _physics_frames(75)
	var ground_start := Vector3(355.0, 0.16, 80.0)
	_assert(aircraft.global_position.z < ground_start.z - 4.0, "Piloted aircraft advances along global -Z under throttle")

	var altitude_before_takeoff := aircraft.global_position.y
	Input.action_press(&"jump_handbrake")
	await _physics_frames(90)
	Input.action_release(&"jump_handbrake")
	Input.action_release(&"vehicle_forward")
	_assert(aircraft.global_position.y > altitude_before_takeoff + 2.0, "Takeoff input gains altitude after reaching flight speed")

	# In-flight quick save stays blocked, but a landed aircraft must persist once the player exits.
	aircraft.global_position = Vector3(343.0, 0.16, 62.0)
	aircraft.rotation = Vector3(0.0, 0.38, 0.0)
	aircraft.velocity = Vector3.ZERO
	aircraft.airspeed = 0.0
	aircraft.throttle = 0.0
	aircraft.integrity = 73.0
	await _physics_frames(20)
	_assert(aircraft.is_on_floor(), "Forced landing reaches runway collision before exit")
	var landed_position: Vector3 = aircraft.global_position
	_assert(game._exit_aircraft(), "Landed aircraft exits safely before saving")
	var landed_save: Dictionary = game.save_system.snapshot()
	aircraft.global_position = Vector3(355.0, 24.0, -80.0)
	aircraft.rotation = Vector3.ZERO
	aircraft.integrity = 5.0
	_assert(game.save_system.apply_snapshot(landed_save), "Landed aircraft save loads")
	_assert(aircraft.global_position.distance_to(landed_position) < 0.01, "Landed aircraft position persists through save/load")
	_assert(absf(angle_difference(aircraft.rotation.y, 0.38)) < 0.01 and is_equal_approx(aircraft.integrity, 73.0), "Landed aircraft orientation and integrity persist through save/load")


func _physics_frames(count: int) -> void:
	for _index in range(count):
		await physics_frame


func _active_actor_routes_aircraft(main_source: String) -> bool:
	var active_actor_start := main_source.find("func _get_active_actor")
	if active_actor_start < 0:
		return false
	var next_function := main_source.find("\nfunc ", active_actor_start + 1)
	if next_function < 0:
		next_function = main_source.length()
	var active_actor_body := main_source.substr(active_actor_start, next_function - active_actor_start)
	return "current_aircraft" in active_actor_body and "return current_aircraft" in active_actor_body


func _assert(condition: bool, message: String) -> void:
	if condition:
		print("PASS: ", message)
	else:
		failures += 1
		push_error("FAIL: " + message)
