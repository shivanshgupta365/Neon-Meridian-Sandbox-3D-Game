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
	await _test_vehicle_forward_and_reverse()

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


func _test_vehicle_forward_and_reverse() -> void:
	player.set_control_active(false)
	vehicle.set_player_controlled(true)
	vehicle.global_transform = Transform3D(Basis.IDENTITY, Vector3(-48, 1.15, 10))
	vehicle.linear_velocity = Vector3.ZERO
	vehicle.angular_velocity = Vector3.ZERO
	await _settle(45)
	var forward := AxisConventions.planar_forward(vehicle.global_transform.basis)
	var start := vehicle.global_position
	Input.action_press("vehicle_forward")
	await _settle(90)
	Input.action_release("vehicle_forward")
	var forward_displacement := vehicle.global_position - start
	_assert_true(forward_displacement.dot(forward) > 1.0, "W drives toward visible front displacement=%s" % forward_displacement)
	_assert_true(vehicle.forward_speed() > 0.0, "W creates positive -Z forward speed")

	vehicle.global_transform = Transform3D(Basis.IDENTITY, Vector3(-48, 1.15, 10))
	vehicle.linear_velocity = Vector3.ZERO
	vehicle.angular_velocity = Vector3.ZERO
	await _settle(45)
	start = vehicle.global_position
	Input.action_press("vehicle_back")
	await _settle(90)
	Input.action_release("vehicle_back")
	var reverse_displacement := vehicle.global_position - start
	_assert_true(reverse_displacement.dot(forward) < -0.5, "S reverses away from visible front displacement=%s" % reverse_displacement)
	_assert_true(vehicle.forward_speed() < 0.0, "S creates negative forward speed")


func _settle(frames: int) -> void:
	for _index in range(frames):
		await physics_frame


func _assert_true(condition: bool, message: String) -> void:
	if condition:
		print("PASS: ", message)
	else:
		failures += 1
		push_error("FAIL: " + message)
