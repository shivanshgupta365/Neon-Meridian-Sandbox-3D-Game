extends SceneTree

var failures := 0


func _initialize() -> void:
	call_deferred("_run")


func _run() -> void:
	var game := (load("res://main.tscn") as PackedScene).instantiate()
	root.add_child(game)
	await physics_frame
	await physics_frame

	_test_persistent_camera_zoom(game.camera_rig, game.player)
	_test_camera_recenter(game.camera_rig, game.vehicle)
	_test_map_wheel_consumption(game.map_system)
	_test_active_vehicle_map_target(game.map_system, game)
	_test_map_clipping(game.map_system.full_map)

	game.queue_free()
	await process_frame
	if failures == 0:
		print("PASS: camera zoom and map target behavior")
	quit(failures)


func _test_persistent_camera_zoom(camera: ThirdPersonCamera, player: Node3D) -> void:
	camera.set_target(player, 1.48, false)
	var wheel_down := InputEventMouseButton.new()
	wheel_down.pressed = true
	wheel_down.button_index = MOUSE_BUTTON_WHEEL_DOWN
	camera._unhandled_input(wheel_down)
	var expected_distance := camera.on_foot_distance + 0.55
	_assert(is_equal_approx(camera.desired_distance, expected_distance), "Mouse wheel updates desired camera distance")
	camera._physics_process(0.1)
	_assert(camera.current_distance > camera.on_foot_distance and camera.current_distance < camera.desired_distance, "Current camera distance eases toward desired distance")
	for _index in range(30):
		camera._physics_process(0.1)
	_assert(is_equal_approx(camera.desired_distance, expected_distance), "Camera desired distance persists after smoothing")
	_assert(absf(camera.current_distance - expected_distance) < 0.001, "Camera converges to persistent desired distance")


func _test_camera_recenter(camera: ThirdPersonCamera, vehicle: Node3D) -> void:
	vehicle.rotation.y = 0.86
	camera.yaw = -1.4
	camera.recenter(vehicle)
	var expected_yaw := AxisConventions.yaw_for_forward(AxisConventions.planar_forward(vehicle.global_transform.basis))
	_assert(absf(angle_difference(camera.yaw, expected_yaw)) < 0.001, "Camera recenter aligns to target forward direction")


func _test_map_wheel_consumption(map_system: MapSystem) -> void:
	map_system.set_map_open(true)
	var wheel_up := InputEventMouseButton.new()
	wheel_up.pressed = true
	wheel_up.button_index = MOUSE_BUTTON_WHEEL_UP
	var before_range := map_system.full_map.world_range
	map_system._unhandled_input(wheel_up)
	_assert(map_system.full_map.world_range == before_range - MapSystem.FULL_MAP_ZOOM_STEP, "Full-map wheel input changes map zoom")
	_assert(get_root().get_viewport().is_input_handled(), "Full-map wheel input is consumed before camera input")
	map_system.set_map_open(false)


func _test_active_vehicle_map_target(map_system: MapSystem, game: Node) -> void:
	var vehicle := game.vehicle as Node3D
	vehicle.global_position = Vector3(31.0, 1.2, -46.0)
	vehicle.rotation.y = 0.86
	vehicle.set("player_controlled", true)
	game.current_vehicle = vehicle
	_assert(map_system.minimap._map_target() == vehicle, "Minimap resolves the active controlled vehicle")
	_assert(map_system.full_map._map_target() == vehicle, "Full map resolves the active controlled vehicle")
	_assert(map_system.minimap._world_to_map(vehicle.global_position).distance_to(map_system.minimap.size * 0.5) < 0.001, "Heading-up minimap centers on the active vehicle")
	var expected := map_system.full_map.size * 0.5 + Vector2(vehicle.global_position.x, vehicle.global_position.z) * (minf(map_system.full_map.size.x, map_system.full_map.size.y) * 0.5 / map_system.full_map.world_range)
	_assert(map_system.full_map._world_to_map(vehicle.global_position).distance_to(expected) < 0.001, "Full map uses active vehicle world position")


func _test_map_clipping(full_map: MeridianMapView) -> void:
	var clipped := full_map._clip_segment_to_rect(Vector2(-20, -20), Vector2(-10, -10), full_map._map_bounds())
	_assert(clipped.is_empty(), "Map clipping remains intact")


func _assert(condition: bool, message: String) -> void:
	if condition:
		print("PASS: ", message)
	else:
		failures += 1
		push_error("FAIL: " + message)
