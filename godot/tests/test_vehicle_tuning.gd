extends SceneTree

var failures := 0


func _initialize() -> void:
	call_deferred("_run")


func _run() -> void:
	# Input bindings are intentionally installed by Main at runtime, so exercise
	# that exact path instead of assuming isolated test scenes own InputMap setup.
	var input_configurator := (load("res://main.tscn") as PackedScene).instantiate()
	input_configurator._configure_input_map()
	input_configurator.queue_free()
	var sedan := VehicleFactory.spawn(&"sedan")
	var sport := VehicleFactory.spawn(&"sports_sedan")
	var truck := VehicleFactory.spawn(&"truck")
	root.add_child(sedan)
	root.add_child(sport)
	root.add_child(truck)
	await physics_frame

	_assert(sport.engine_acceleration > sedan.engine_acceleration and sport.maximum_speed > sedan.maximum_speed, "Sports vehicles retain stronger base acceleration and top speed")
	_assert(truck.mass > sedan.mass and truck.steering_response < sedan.steering_response, "Heavy vehicles retain their mass and lower steering response")
	var sport_base_acceleration := sport.engine_acceleration
	var truck_base_acceleration := truck.engine_acceleration
	sport.apply_handling_preset(1)
	truck.apply_handling_preset(1)
	_assert(sport.engine_acceleration > sport_base_acceleration, "Street preset improves the active vehicle from its own base spec")
	_assert(truck.engine_acceleration > truck_base_acceleration and truck.engine_acceleration < sport.engine_acceleration, "Garage presets preserve class-specific tuning instead of overwriting it")
	_assert(_has_controller_descend_binding(), "Controller flight descend binding is configured")

	for node in [sedan, sport, truck]:
		node.queue_free()
	await process_frame
	if failures == 0:
		print("PASS: vehicle tuning and flight control safety")
	quit(failures)


func _has_controller_descend_binding() -> bool:
	for event in InputMap.action_get_events(&"flight_descend"):
		if event is InputEventJoypadButton and event.button_index == JOY_BUTTON_RIGHT_STICK:
			return true
	return false


func _assert(condition: bool, message: String) -> void:
	if condition:
		print("PASS: ", message)
	else:
		failures += 1
		push_error("FAIL: " + message)
