class_name AxisConventions
extends RefCounted

const LOCAL_FORWARD := Vector3(0.0, 0.0, -1.0)
const LOCAL_RIGHT := Vector3(1.0, 0.0, 0.0)


static func planar_forward(basis: Basis) -> Vector3:
	var forward := -basis.z
	forward.y = 0.0
	return forward.normalized() if forward.length_squared() > 0.0001 else LOCAL_FORWARD


static func planar_right(basis: Basis) -> Vector3:
	var right := basis.x
	right.y = 0.0
	return right.normalized() if right.length_squared() > 0.0001 else LOCAL_RIGHT


static func camera_relative_direction(input: Vector2, camera_basis: Basis) -> Vector3:
	var direction := planar_right(camera_basis) * input.x
	direction += planar_forward(camera_basis) * input.y
	return direction.normalized() if direction.length_squared() > 1.0 else direction


static func yaw_for_forward(direction: Vector3) -> float:
	var flat := Vector3(direction.x, 0.0, direction.z)
	if flat.length_squared() < 0.0001:
		return 0.0
	flat = flat.normalized()
	return atan2(-flat.x, -flat.z)


static func steering_yaw_sign(left_input: float, forward_speed: float) -> float:
	var travel_sign := 1.0 if forward_speed >= 0.0 else -1.0
	return left_input * travel_sign
