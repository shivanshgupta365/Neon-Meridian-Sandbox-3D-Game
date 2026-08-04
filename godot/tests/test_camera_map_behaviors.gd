extends SceneTree

var failures := 0


func _initialize() -> void:
	call_deferred("_run")


func _run() -> void:
	var game := (load("res://main.tscn") as PackedScene).instantiate()
	root.add_child(game)
	await physics_frame
	await physics_frame

	_test_camera_initialization(game.camera_rig)
	_test_missing_controller_actions_are_safe(game.camera_rig)
	_test_persistent_camera_zoom(game.camera_rig, game.player)
	_test_independent_camera_zoom_modes(game.camera_rig, game.player, game.vehicle)
	_test_camera_view_presets(game.camera_rig, game.player, game.vehicle)
	_test_camera_recenter(game.camera_rig, game.vehicle)
	await _test_camera_blocks_vehicle_layer(game.camera_rig, game)
	_test_map_wheel_consumption(game.map_system)
	_test_full_map_drag_pan(game.map_system)
	_test_map_repeat_and_state_safety(game.map_system)
	_test_map_esc_priority(game.map_system, game.hud)
	_test_map_visibility_redraw_guard(game.map_system)
	_test_active_vehicle_map_target(game.map_system, game)
	_test_map_clipping(game.map_system.full_map)

	game.queue_free()
	await process_frame
	if failures == 0:
		print("PASS: camera zoom and map target behavior")
	quit(failures)


func _test_camera_initialization(camera: ThirdPersonCamera) -> void:
	var spring := camera.get_node_or_null("PitchPivot/CameraCollisionProbe") as SpringArm3D
	_assert(is_instance_valid(spring) and is_instance_valid(camera.camera), "Camera rig constructs its spring arm and gameplay camera")
	if is_instance_valid(spring):
		_assert((spring.collision_mask & (1 << 2)) != 0, "Camera spring arm scans vehicle collision layer")


func _test_missing_controller_actions_are_safe(camera: ThirdPersonCamera) -> void:
	for action in [&"look_left", &"look_right", &"look_up", &"look_down"]:
		InputMap.erase_action(action)
	_assert(camera.get_controller_look() == Vector2.ZERO, "Camera ignores unavailable controller look actions without runtime errors")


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


func _test_independent_camera_zoom_modes(camera: ThirdPersonCamera, player: Node3D, vehicle: Node3D) -> void:
	camera.on_foot_zoom_offset = 0.0
	camera.driving_zoom_offset = 0.0
	camera.flight_zoom_offset = 0.0
	camera.set_target(player, 1.48, false)
	var wheel_down := InputEventMouseButton.new()
	wheel_down.pressed = true
	wheel_down.button_index = MOUSE_BUTTON_WHEEL_DOWN
	camera._unhandled_input(wheel_down)
	var on_foot_distance := camera.desired_distance
	camera.set_target(vehicle, 1.15, true)
	_assert(is_equal_approx(camera.desired_distance, camera.driving_distance), "Driving camera starts from its own zoom preference")
	camera._unhandled_input(wheel_down)
	var driving_distance := camera.desired_distance
	camera.set_target(vehicle, 3.0, true, true)
	_assert(is_equal_approx(camera.desired_distance, 17.0), "Flight camera starts from its own zoom preference")
	camera._unhandled_input(wheel_down)
	var flight_distance := camera.desired_distance
	var saved := camera.serialize_views()
	camera.on_foot_zoom_offset = 0.0
	camera.driving_zoom_offset = 0.0
	camera.flight_zoom_offset = 0.0
	camera.apply_views(saved)
	camera.set_target(player, 1.48, false)
	_assert(is_equal_approx(camera.desired_distance, on_foot_distance), "On-foot wheel zoom persists after target changes and save restore")
	camera.set_target(vehicle, 1.15, true)
	_assert(is_equal_approx(camera.desired_distance, driving_distance), "Driving wheel zoom persists independently")
	camera.set_target(vehicle, 3.0, true, true)
	_assert(is_equal_approx(camera.desired_distance, flight_distance), "Flight wheel zoom persists independently")


func _test_camera_view_presets(camera: ThirdPersonCamera, player: Node3D, vehicle: Node3D) -> void:
	camera.set_target(player, 1.48, false)
	camera.on_foot_view_index = 1
	_assert(camera.cycle_view() == "WIDE" and camera.on_foot_view_index == 2, "V camera cycle advances on-foot view to WIDE")
	camera.set_target(vehicle, 1.15, true)
	camera.driving_view_index = 1
	_assert(camera.cycle_view() == "WIDE" and camera.driving_view_index == 2, "V camera cycle advances driving view independently")
	var saved := camera.serialize_views()
	camera.on_foot_view_index = 0
	camera.driving_view_index = 0
	camera.apply_views(saved)
	_assert(camera.on_foot_view_index == 2 and camera.driving_view_index == 2, "Camera view presets serialize independently")


func _test_camera_blocks_vehicle_layer(camera: ThirdPersonCamera, game: Node3D) -> void:
	var vehicle := game.vehicle as Node3D
	vehicle.global_transform = Transform3D(Basis.IDENTITY, Vector3(18.0, 0.0, 72.0))
	camera.set_target(vehicle, 1.15, true)
	camera.yaw = 0.0
	camera.pitch = 0.0
	var blocker := StaticBody3D.new()
	blocker.name = "CameraVehicleLayerBlocker"
	blocker.set_collision_layer_value(3, true)
	var collision := CollisionShape3D.new()
	var shape := BoxShape3D.new()
	shape.size = Vector3(2.0, 2.0, 0.5)
	collision.shape = shape
	blocker.add_child(collision)
	game.add_child(blocker)
	blocker.global_position = vehicle.global_position + Vector3(0.0, 1.15, 2.0)
	await physics_frame
	await physics_frame
	var spring := camera.get_node("PitchPivot/CameraCollisionProbe") as SpringArm3D
	var hit_length := spring.get_hit_length()
	_assert(hit_length > 0.5 and hit_length < camera.current_distance - 0.1, "Camera blocks vehicle-layer obstacles without colliding with its target hit_length=%.3f" % hit_length)
	blocker.queue_free()
	camera.set_target(game.player, 1.48, false)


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


func _test_full_map_drag_pan(map_system: MapSystem) -> void:
	map_system.set_map_open(true)
	map_system.full_map.center_world = Vector3.ZERO
	var press := InputEventMouseButton.new()
	press.pressed = true
	press.button_index = MOUSE_BUTTON_LEFT
	map_system._unhandled_input(press)
	var drag := InputEventMouseMotion.new()
	drag.relative = Vector2(100.0, -50.0)
	map_system._unhandled_input(drag)
	_assert(map_system.full_map.center_world.x < -1.0 and map_system.full_map.center_world.z > 1.0, "Full-map drag pans the world view in screen direction")
	var release := InputEventMouseButton.new()
	release.pressed = false
	release.button_index = MOUSE_BUTTON_LEFT
	map_system._unhandled_input(release)
	var center_after_release: Vector3 = map_system.full_map.center_world
	map_system._unhandled_input(drag)
	_assert(map_system.full_map.center_world.distance_to(center_after_release) < 0.001, "Releasing map drag stops panning")
	map_system.set_map_open(false)


func _test_map_repeat_and_state_safety(map_system: MapSystem) -> void:
	Input.mouse_mode = Input.MOUSE_MODE_VISIBLE
	paused = false
	var held_map_key := InputEventKey.new()
	held_map_key.pressed = true
	held_map_key.echo = true
	held_map_key.keycode = KEY_M
	map_system._unhandled_input(held_map_key)
	_assert(not map_system.map_open, "Repeated map key events do not toggle the map")
	map_system.set_map_open(true)
	_assert(paused and Input.mouse_mode == Input.MOUSE_MODE_VISIBLE, "Opening the map pauses gameplay without changing an already-visible cursor")
	map_system.set_map_open(false)
	_assert(not paused and Input.mouse_mode == Input.MOUSE_MODE_VISIBLE, "Closing the map restores prior pause and cursor state")
	Input.mouse_mode = Input.MOUSE_MODE_CAPTURED


func _test_map_esc_priority(map_system: MapSystem, hud: GameHUD) -> void:
	hud.settings_open = false
	map_system.set_map_open(true)
	var esc := InputEventAction.new()
	esc.action = &"pause_cursor"
	esc.pressed = true
	hud._unhandled_input(esc)
	_assert(not hud.settings_open and map_system.map_open, "HUD leaves Esc to the open map instead of opening settings")
	map_system._unhandled_input(esc)
	_assert(not map_system.map_open, "Esc closes the open map after HUD yields input")


func _test_map_visibility_redraw_guard(map_system: MapSystem) -> void:
	_assert(not map_system.full_map._should_queue_redraw(), "Hidden full map is excluded from redraw scheduling")
	map_system.set_map_open(true)
	_assert(map_system.full_map._should_queue_redraw() and not map_system.minimap._should_queue_redraw(), "Only the visible map schedules redraws")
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
	var relative_to_map_center := vehicle.global_position - map_system.full_map.center_world
	var expected := map_system.full_map.size * 0.5 + Vector2(relative_to_map_center.x, relative_to_map_center.z) * (minf(map_system.full_map.size.x, map_system.full_map.size.y) * 0.5 / map_system.full_map.world_range)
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
