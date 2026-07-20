extends SceneTree

var failures := 0


func _initialize() -> void:
	_test_camera_relative_controls()
	_test_vehicle_forward_axis()
	_test_vehicle_steering_direction()
	if failures == 0:
		print("PASS: all Neon Meridian direction tests")
		quit(0)
	else:
		push_error("FAIL: %d direction assertions" % failures)
		quit(1)


func _test_camera_relative_controls() -> void:
	for degrees in [0.0, 90.0, 180.0, 270.0]:
		var basis := Basis(Vector3.UP, deg_to_rad(degrees))
		var expected_forward := AxisConventions.planar_forward(basis)
		var expected_right := AxisConventions.planar_right(basis)
		_assert_vector(AxisConventions.camera_relative_direction(Vector2(0, 1), basis), expected_forward, "W follows camera at %d degrees" % int(degrees))
		_assert_vector(AxisConventions.camera_relative_direction(Vector2(0, -1), basis), -expected_forward, "S opposes camera at %d degrees" % int(degrees))
		_assert_vector(AxisConventions.camera_relative_direction(Vector2(-1, 0), basis), -expected_right, "A is camera-left at %d degrees" % int(degrees))
		_assert_vector(AxisConventions.camera_relative_direction(Vector2(1, 0), basis), expected_right, "D is camera-right at %d degrees" % int(degrees))


func _test_vehicle_forward_axis() -> void:
	for degrees in [0.0, 90.0, 180.0, 270.0]:
		var basis := Basis(Vector3.UP, deg_to_rad(degrees))
		var forward := AxisConventions.planar_forward(basis)
		_assert_true(forward.dot(-basis.z.normalized()) > 0.999, "Vehicle visible -Z is physical forward at %d degrees" % int(degrees))


func _test_vehicle_steering_direction() -> void:
	_assert_true(AxisConventions.steering_yaw_sign(1.0, 8.0) > 0.0, "A turns left while moving forward")
	_assert_true(AxisConventions.steering_yaw_sign(-1.0, 8.0) < 0.0, "D turns right while moving forward")
	_assert_true(AxisConventions.steering_yaw_sign(1.0, -4.0) < 0.0, "Reverse steering follows travel direction")
	_assert_true(AxisConventions.steering_yaw_sign(-1.0, -4.0) > 0.0, "Reverse right steering follows travel direction")


func _assert_vector(actual: Vector3, expected: Vector3, message: String) -> void:
	_assert_true(actual.distance_to(expected) < 0.001, message + " actual=%s expected=%s" % [actual, expected])


func _assert_true(condition: bool, message: String) -> void:
	if condition:
		print("PASS: ", message)
	else:
		failures += 1
		push_error("FAIL: " + message)
