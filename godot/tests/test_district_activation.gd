extends SceneTree

var failures := 0


func _initialize() -> void:
	call_deferred("_run")


func _run() -> void:
	var world := Node3D.new()
	root.add_child(world)
	var airport := AirportDistrict.new()
	world.add_child(airport)
	var anchor := Node3D.new()
	world.add_child(anchor)
	await physics_frame

	anchor.global_position = AirportDistrict.AIRPORT_CENTER
	airport.set_detail_anchor(anchor)
	var activation_root := airport.get_activation_root()
	var runway_collision := activation_root.get_node("RunwayCollision") as StaticBody3D
	_assert(airport.is_district_active(), "Nearby airport activates immediately when the detail anchor changes")
	_assert(activation_root.visible and activation_root.process_mode == Node.PROCESS_MODE_INHERIT, "Active airport keeps visuals and inherited processing enabled")
	_assert(runway_collision.collision_layer != 0, "Active airport restores runway collision")

	anchor.global_position = AirportDistrict.AIRPORT_CENTER + Vector3((AirportDistrict.ACTIVATION_ENTER_DISTANCE + AirportDistrict.ACTIVATION_EXIT_DISTANCE) * 0.5, 0.0, 0.0)
	airport.set_detail_anchor(anchor)
	_assert(airport.is_district_active(), "Airport remains active inside its hysteresis exit range")
	anchor.global_position = AirportDistrict.AIRPORT_CENTER + Vector3(AirportDistrict.ACTIVATION_EXIT_DISTANCE + 1.0, 0.0, 0.0)
	airport.set_detail_anchor(anchor)
	_assert(not airport.is_district_active(), "Airport deactivates immediately beyond its exit range")
	_assert(not activation_root.visible and activation_root.process_mode == Node.PROCESS_MODE_DISABLED, "Off-range airport disables visual and inherited processing work")
	_assert(runway_collision.collision_layer == 0 and runway_collision.collision_mask == 0, "Off-range airport is non-colliding")

	_assert(airport.preload_for_position(AirportDistrict.AIRPORT_CENTER), "Airport preload API activates nearby future content")
	_assert(airport.is_district_active(), "Airport preload API restores content safely")
	airport.flyable_plane.player_controlled = true
	anchor.global_position = AirportDistrict.AIRPORT_CENTER + Vector3(AirportDistrict.ACTIVATION_EXIT_DISTANCE + 1.0, 0.0, 0.0)
	airport.set_detail_anchor(anchor)
	_assert(airport.flyable_plane.visible and airport.flyable_plane.process_mode == Node.PROCESS_MODE_INHERIT, "Piloted aircraft remains live after its airport scenery culls")
	airport.flyable_plane.player_controlled = false
	airport.refresh_activation()
	_assert(airport.flyable_plane.process_mode == Node.PROCESS_MODE_DISABLED and airport.flyable_plane.collision_layer == 0, "Unpiloted aircraft disables on the next off-range refresh")
	await _test_pre_tree_anchor(world, anchor)
	await _test_missing_skyline_fallback(world)

	world.queue_free()
	await process_frame
	if failures == 0:
		print("PASS: district activation")
	quit(failures)


func _test_pre_tree_anchor(world: Node3D, anchor: Node3D) -> void:
	var airport := AirportDistrict.new()
	anchor.global_position = AirportDistrict.AIRPORT_CENTER + Vector3(AirportDistrict.ACTIVATION_EXIT_DISTANCE + 1.0, 0.0, 0.0)
	airport.set_detail_anchor(anchor)
	world.add_child(airport)
	await physics_frame
	_assert(not airport.is_district_active(), "Pre-tree airport anchor preserves the off-range district state")
	_assert(airport.get_activation_root().process_mode == Node.PROCESS_MODE_DISABLED, "Pre-tree airport anchor disables generated district processing after construction")
	airport.queue_free()
	await process_frame


func _test_missing_skyline_fallback(world: Node3D) -> void:
	var district := CityDistrict.new()
	district.skyline_scene_paths = ["res://assets/models/skyline_lod/activation_test_missing.glb"]
	district.configure(CityManager.city_definitions()[1])
	var warnings_before := CityDistrict.missing_skyline_warning_count()
	world.add_child(district)
	await process_frame
	var warnings_after_build := CityDistrict.missing_skyline_warning_count()
	CityDistrict._get_skyline_scene("res://assets/models/skyline_lod/activation_test_missing.glb")
	CityDistrict._get_skyline_scene("res://assets/models/skyline_lod/activation_test_missing.glb")
	_assert(district.find_children("MissingSkylineFallback", "MeshInstance3D", true, false).size() == 6, "Missing skyline scenes produce visible procedural fallbacks")
	_assert(district.find_children("ParcelColliderCollision", "StaticBody3D", true, false).is_empty(), "Missing skyline fallbacks remain non-colliding")
	_assert(warnings_after_build == warnings_before + 1 and CityDistrict.missing_skyline_warning_count() == warnings_after_build, "Missing skyline warning is emitted only once per path")
	district.queue_free()
	await process_frame


func _assert(condition: bool, message: String) -> void:
	if condition:
		print("PASS: ", message)
	else:
		failures += 1
		push_error("FAIL: " + message)
