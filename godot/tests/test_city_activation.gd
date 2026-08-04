extends SceneTree

var failures := 0


func _initialize() -> void:
	call_deferred("_run")


func _run() -> void:
	var world := Node3D.new()
	root.add_child(world)
	var manager := CityManager.new()
	world.add_child(manager)
	var anchor := Node3D.new()
	world.add_child(anchor)
	await process_frame

	_assert(manager.city_count() == 3, "CityManager preserves the three-city contract")
	var vice_bay := manager.generated_districts[&"vice_bay"] as CityDistrict
	anchor.global_position = vice_bay.global_position
	manager.set_detail_anchor(anchor)
	var activation_root := vice_bay.get_activation_root()
	var ground_collision := activation_root.get_node("GroundCollision") as StaticBody3D
	_assert(vice_bay.is_district_active(), "Nearby city activates immediately when the detail anchor changes")
	_assert(activation_root.visible and activation_root.process_mode == Node.PROCESS_MODE_INHERIT, "Active city keeps its visuals and inherited processing enabled")
	_assert(ground_collision.collision_layer != 0, "Active city restores its collision layer")

	var hysteresis_position := vice_bay.global_position + Vector3((CityDistrict.ACTIVATION_ENTER_DISTANCE + CityDistrict.ACTIVATION_EXIT_DISTANCE) * 0.5, 0.0, 0.0)
	anchor.global_position = hysteresis_position
	manager.set_detail_anchor(anchor)
	_assert(vice_bay.is_district_active(), "City remains active inside its hysteresis exit range")
	anchor.global_position = vice_bay.global_position + Vector3(CityDistrict.ACTIVATION_EXIT_DISTANCE + 1.0, 0.0, 0.0)
	manager.set_detail_anchor(anchor)
	_assert(not vice_bay.is_district_active(), "City deactivates immediately beyond its exit range")
	_assert(not activation_root.visible and activation_root.process_mode == Node.PROCESS_MODE_DISABLED, "Off-range city disables visual and inherited processing work")
	_assert(ground_collision.collision_layer == 0 and ground_collision.collision_mask == 0, "Off-range city is non-colliding")

	_assert(manager.preload_districts_for_position(vice_bay.global_position) > 0, "Preload API activates a nearby future city without changing the current anchor")
	_assert(vice_bay.is_district_active(), "Preload API restores city content safely")
	await _test_pre_tree_anchor(world, anchor)

	world.queue_free()
	await process_frame
	if failures == 0:
		print("PASS: city district activation")
	quit(failures)


func _test_pre_tree_anchor(world: Node3D, anchor: Node3D) -> void:
	var manager := CityManager.new()
	var vice_bay_definition := CityManager.city_definitions()[1]
	anchor.global_position = vice_bay_definition.center + Vector3(CityDistrict.ACTIVATION_EXIT_DISTANCE + 1.0, 0.0, 0.0)
	manager.set_detail_anchor(anchor)
	world.add_child(manager)
	await process_frame
	var district := manager.generated_districts[&"vice_bay"] as CityDistrict
	_assert(not district.is_district_active(), "Pre-tree anchor evaluation preserves the off-range district state")
	_assert(district.get_activation_root().process_mode == Node.PROCESS_MODE_DISABLED, "Pre-tree manager anchor disables generated district processing after construction")
	manager.queue_free()
	await process_frame


func _assert(condition: bool, message: String) -> void:
	if condition:
		print("PASS: ", message)
	else:
		failures += 1
		push_error("FAIL: " + message)
