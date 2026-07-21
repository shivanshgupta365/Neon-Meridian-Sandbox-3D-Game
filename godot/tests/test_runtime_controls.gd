extends SceneTree

var failures := 0
var game: Node3D
var player: RookController
var vehicle: ArcadeVehicle
var camera_rig: ThirdPersonCamera


func _initialize() -> void:
	call_deferred("_run")


func _run() -> void:
	game = load("res://main.tscn").instantiate()
	root.add_child(game)
	await process_frame
	await physics_frame
	player = game.player
	vehicle = game.vehicle
	camera_rig = game.camera_rig

	await _test_player_forward_at_yaw(0.0, Vector3.FORWARD)
	await _test_player_forward_at_yaw(PI * 0.5, Vector3.LEFT)
	await _test_player_strafe_left()
	await _test_player_opposing_inputs_cancel()
	_test_vehicle_visual_front()
	await _test_vehicle_forward_and_reverse()
	await _test_vehicle_vertical_stability()

	if failures == 0:
		print("PASS: runtime player and vehicle controls")
		quit(0)
	else:
		push_error("FAIL: %d runtime control assertions" % failures)
		quit(1)


func _test_player_forward_at_yaw(yaw: float, expected: Vector3) -> void:
	player.set_control_active(true)
	vehicle.set_player_controlled(false)
	player.global_position = Vector3(-43, 0.25, 24)
	player.velocity = Vector3.ZERO
	camera_rig.yaw = yaw
	await _settle(5)
	var start := player.global_position
	Input.action_press("move_forward")
	await _settle(45)
	Input.action_release("move_forward")
	var displacement := player.global_position - start
	_assert_true(displacement.dot(expected) > 1.5, "W moves with camera yaw %.1f displacement=%s" % [yaw, displacement])


func _test_player_strafe_left() -> void:
	player.global_position = Vector3(-43, 0.25, 24)
	player.velocity = Vector3.ZERO
	camera_rig.yaw = 0.0
	await _settle(5)
	var start := player.global_position
	Input.action_press("move_left")
	await _settle(45)
	Input.action_release("move_left")
	var displacement := player.global_position - start
	_assert_true(displacement.x < -1.5, "A moves screen-left displacement=%s" % displacement)


func _test_player_opposing_inputs_cancel() -> void:
	player.global_position = Vector3(-43, 0.25, 24)
	player.velocity = Vector3.ZERO
	camera_rig.yaw = 0.0
	await _settle(5)
	var start := player.global_position
	Input.action_press("move_forward")
	Input.action_press("move_back")
	Input.action_press("move_left")
	Input.action_press("move_right")
	await _settle(45)
	Input.action_release("move_forward")
	Input.action_release("move_back")
	Input.action_release("move_left")
	Input.action_release("move_right")
	var displacement := player.global_position - start
	displacement.y = 0.0
	_assert_true(displacement.length() < 0.05, "Opposing movement inputs cancel displacement=%s" % displacement)


func _test_vehicle_forward_and_reverse() -> void:
	_clear_traffic_for_vehicle_tests()
	player.set_control_active(false)
	vehicle.set_player_controlled(true)
	vehicle.global_transform = Transform3D(Basis.IDENTITY, Vector3(18, 0.0, 72))
	vehicle.linear_velocity = Vector3.ZERO
	vehicle.angular_velocity = Vector3.ZERO
	vehicle.sleeping = false
	await _settle(45)
	var forward := AxisConventions.planar_forward(vehicle.global_transform.basis)
	var start := vehicle.global_position
	Input.action_press("vehicle_forward")
	await _settle(90)
	Input.action_release("vehicle_forward")
	var forward_displacement := vehicle.global_position - start
	_assert_true(forward_displacement.dot(forward) > 1.0, "W drives toward visible front displacement=%s" % forward_displacement)
	_assert_true(vehicle.forward_speed() > 0.0, "W creates positive -Z forward speed")

	vehicle.global_transform = Transform3D(Basis.IDENTITY, Vector3(18, 0.0, 72))
	vehicle.linear_velocity = Vector3.ZERO
	vehicle.angular_velocity = Vector3.ZERO
	vehicle.sleeping = false
	await _settle(45)
	var reverse_forward := AxisConventions.planar_forward(vehicle.global_transform.basis)
	start = vehicle.global_position
	Input.action_press("vehicle_back")
	# GTA-style reverse first brakes residual forward travel, then applies reverse.
	await _settle(180)
	Input.action_release("vehicle_back")
	var reverse_displacement := vehicle.global_position - start
	var reverse_progress := reverse_displacement.dot(reverse_forward)
	_assert_true(reverse_progress < -0.5, "S reverses away from visible front progress=%.3f displacement=%s forward=%s" % [reverse_progress, reverse_displacement, reverse_forward])
	_assert_true(vehicle.forward_speed() < 0.0, "S creates negative forward speed")


func _test_vehicle_visual_front() -> void:
	var headlights := vehicle.find_children("Headlight*", "Node3D", true, false)
	var taillights := vehicle.find_children("TailLight*", "Node3D", true, false)
	_assert_true(headlights.size() >= 2 and taillights.size() >= 2, "authored vehicle exposes front and rear light markers")
	if headlights.is_empty() or taillights.is_empty():
		return
	var headlight_center := Vector3.ZERO
	var taillight_center := Vector3.ZERO
	for light in headlights:
		headlight_center += vehicle.to_local((light as Node3D).global_position)
	for light in taillights:
		taillight_center += vehicle.to_local((light as Node3D).global_position)
	headlight_center /= float(headlights.size())
	taillight_center /= float(taillights.size())
	var visual_front := (headlight_center - taillight_center).normalized()
	_assert_true(visual_front.dot(Vector3.FORWARD) > 0.98, "headlights face canonical -Z visual_front=%s" % visual_front)


func _test_vehicle_vertical_stability() -> void:
	_clear_traffic_for_vehicle_tests()
	vehicle.global_transform = Transform3D(Basis.IDENTITY, Vector3(18, 0.0, 72))
	vehicle.linear_velocity = Vector3.ZERO
	vehicle.angular_velocity = Vector3.ZERO
	vehicle.sleeping = false
	await _settle(120)
	_assert_true(absf(vehicle.global_position.y) < 0.15, "vehicle rests at the road surface y=%.3f" % vehicle.global_position.y)
	var minimum_y := INF
	var maximum_y := -INF
	Input.action_press("vehicle_forward")
	for _frame in range(240):
		await physics_frame
		if _frame >= 90:
			minimum_y = minf(minimum_y, vehicle.global_position.y)
			maximum_y = maxf(maximum_y, vehicle.global_position.y)
	Input.action_release("vehicle_forward")
	_assert_true(maximum_y - minimum_y < 0.14, "straight-road suspension remains stable vertical_range=%.3f" % (maximum_y - minimum_y))
	_assert_true(absf(vehicle.rotation.x) < 0.08 and absf(vehicle.rotation.z) < 0.08, "straight-road chassis stays level rotation=%s" % vehicle.rotation)


func _settle(frames: int) -> void:
	for _index in range(frames):
		await physics_frame


func _clear_traffic_for_vehicle_tests() -> void:
	game.traffic.set_physics_process(false)
	for trip in game.traffic.trips:
		trip.car.set_traffic_controlled(false)
		trip.car.global_position = Vector3(0.0, -20.0, 0.0)
		trip.car.linear_velocity = Vector3.ZERO
		trip.car.angular_velocity = Vector3.ZERO


func _assert_true(condition: bool, message: String) -> void:
	if condition:
		print("PASS: ", message)
	else:
		failures += 1
		push_error("FAIL: " + message)
