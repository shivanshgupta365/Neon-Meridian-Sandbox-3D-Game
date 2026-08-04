class_name ThirdPersonCamera
extends Node3D

@export var follow_response := 10.5
@export var on_foot_distance := 6.5
@export var driving_distance := 8.8
@export var mouse_sensitivity := 0.0028
@export var controller_look_sensitivity := 2.1

var target: Node3D
var target_height := 1.45
var driving_mode := false
var flight_mode := false
var aiming_mode := false
var yaw := -0.72
var pitch := -0.22
var desired_distance := 6.5
var current_distance := 6.5
var accessibility_sensitivity_multiplier := 1.0
var on_foot_view_index := 1
var driving_view_index := 1
var flight_view_index := 1
var on_foot_zoom_offset := 0.0
var driving_zoom_offset := 0.0
var flight_zoom_offset := 0.0
var _impact_kick := 0.0
var _pivot: Node3D
var _spring: SpringArm3D
var camera: Camera3D


func _ready() -> void:
	name = "ThirdPersonCamera"
	_pivot = Node3D.new()
	_pivot.name = "PitchPivot"
	add_child(_pivot)
	_spring = SpringArm3D.new()
	_spring.name = "CameraCollisionProbe"
	_spring.spring_length = on_foot_distance
	_spring.margin = 0.22
	_spring.collision_mask = 1
	# Vehicles share layer 3, so they must occlude the camera like world geometry.
	_spring.collision_mask |= 1 << 2
	_pivot.add_child(_spring)
	camera = Camera3D.new()
	camera.name = "GameplayCamera"
	camera.current = true
	camera.fov = 64.0
	camera.near = 0.08
	# Flight and the three-district overview need a longer far plane; district LOD
	# culling keeps this from turning into a draw-call increase at street level.
	camera.far = 1100.0
	_spring.add_child(camera)
	Input.mouse_mode = Input.MOUSE_MODE_CAPTURED


func _unhandled_input(event: InputEvent) -> void:
	if event is InputEventMouseMotion and Input.mouse_mode == Input.MOUSE_MODE_CAPTURED:
		yaw -= event.relative.x * mouse_sensitivity * accessibility_sensitivity_multiplier
		pitch = clamp(pitch - event.relative.y * mouse_sensitivity * accessibility_sensitivity_multiplier, -1.05, 0.24)
	elif event is InputEventMouseButton and event.pressed:
		if event.button_index == MOUSE_BUTTON_WHEEL_UP:
			desired_distance = _clamp_distance(desired_distance - 0.55)
			_store_current_mode_zoom()
		elif event.button_index == MOUSE_BUTTON_WHEEL_DOWN:
			desired_distance = _clamp_distance(desired_distance + 0.55)
			_store_current_mode_zoom()


func _physics_process(delta: float) -> void:
	if not is_instance_valid(target) or not is_instance_valid(_pivot) or not is_instance_valid(_spring) or not is_instance_valid(camera):
		return
	var controller_look := get_controller_look()
	if controller_look.length_squared() > 0.0025:
		yaw -= controller_look.x * controller_look_sensitivity * accessibility_sensitivity_multiplier * delta
		pitch = clamp(pitch - controller_look.y * controller_look_sensitivity * accessibility_sensitivity_multiplier * delta, -1.05, 0.24)
	var anchor := target.global_position + Vector3.UP * target_height
	var response := 1.0 - exp(-follow_response * delta)
	global_position = global_position.lerp(anchor, response)
	rotation.y = yaw
	_impact_kick = move_toward(_impact_kick, 0.0, 0.58 * delta)
	_pivot.rotation.x = pitch + _impact_kick
	current_distance = lerp(current_distance, desired_distance, 1.0 - exp(-4.0 * delta))
	_spring.spring_length = current_distance
	var target_fov := 56.0 if aiming_mode else (74.0 if flight_mode else (69.0 if driving_mode else 64.0))
	camera.fov = lerp(camera.fov, target_fov, 1.0 - exp(-5.0 * delta))
	camera.position.x = lerp(camera.position.x, 0.72 if aiming_mode else 0.0, 1.0 - exp(-8.0 * delta))


func get_controller_look() -> Vector2:
	# Isolated scenes can construct this camera before Main installs gamepad actions.
	return Vector2(
		_action_strength("look_right") - _action_strength("look_left"),
		_action_strength("look_down") - _action_strength("look_up")
	)


func _action_strength(action: StringName) -> float:
	return Input.get_action_strength(action) if InputMap.has_action(action) else 0.0


func set_target(new_target: Node3D, height: float, is_driving: bool, is_flight := false) -> void:
	target = new_target
	_update_target_collision_exclusion()
	target_height = height
	driving_mode = is_driving
	flight_mode = is_flight
	desired_distance = _view_distance()
	current_distance = desired_distance
	if is_instance_valid(target):
		global_position = target.global_position + Vector3.UP * height


func _update_target_collision_exclusion() -> void:
	if not is_instance_valid(_spring):
		return
	_spring.clear_excluded_objects()
	if target is CollisionObject3D:
		_spring.add_excluded_object((target as CollisionObject3D).get_rid())


func set_aiming(active: bool) -> void:
	aiming_mode = active and not driving_mode


func add_impact_impulse(relative_speed: float) -> void:
	# A single short kick communicates a collision without feeding camera jitter.
	_impact_kick = minf(_impact_kick + clampf(relative_speed * 0.004, 0.012, 0.05), 0.075)


func recenter_to_target_forward(forward_target: Node3D = null) -> void:
	var alignment_target: Node3D = forward_target if is_instance_valid(forward_target) else target
	if not is_instance_valid(alignment_target):
		return
	yaw = AxisConventions.yaw_for_forward(AxisConventions.planar_forward(alignment_target.global_transform.basis))
	rotation.y = yaw


func recenter(forward_target: Node3D = null) -> void:
	recenter_to_target_forward(forward_target)


func get_movement_basis() -> Basis:
	return Basis(Vector3.UP, yaw)


func cycle_view() -> String:
	if flight_mode:
		flight_view_index = (flight_view_index + 1) % 3
	elif driving_mode:
		driving_view_index = (driving_view_index + 1) % 3
	else:
		on_foot_view_index = (on_foot_view_index + 1) % 3
	desired_distance = _view_distance()
	return view_name()


func view_name() -> String:
	var index := _active_view_index()
	return ["CLOSE", "STANDARD", "WIDE"][index]


func serialize_views() -> Dictionary:
	return {
		"on_foot_view_index": on_foot_view_index,
		"driving_view_index": driving_view_index,
		"flight_view_index": flight_view_index,
		"on_foot_zoom_offset": on_foot_zoom_offset,
		"driving_zoom_offset": driving_zoom_offset,
		"flight_zoom_offset": flight_zoom_offset,
	}


func apply_views(data: Dictionary) -> void:
	on_foot_view_index = clampi(int(data.get("on_foot_view_index", on_foot_view_index)), 0, 2)
	driving_view_index = clampi(int(data.get("driving_view_index", driving_view_index)), 0, 2)
	flight_view_index = clampi(int(data.get("flight_view_index", flight_view_index)), 0, 2)
	on_foot_zoom_offset = clampf(float(data.get("on_foot_zoom_offset", on_foot_zoom_offset)), -2.0, 4.0)
	driving_zoom_offset = clampf(float(data.get("driving_zoom_offset", driving_zoom_offset)), -2.0, 4.0)
	flight_zoom_offset = clampf(float(data.get("flight_zoom_offset", flight_zoom_offset)), -3.0, 8.0)
	desired_distance = _clamp_distance(_view_distance())


func _active_view_index() -> int:
	if flight_mode:
		return flight_view_index
	return driving_view_index if driving_mode else on_foot_view_index


func _active_zoom_offset() -> float:
	if flight_mode:
		return flight_zoom_offset
	return driving_zoom_offset if driving_mode else on_foot_zoom_offset


func _store_current_mode_zoom() -> void:
	var offset := desired_distance - _base_view_distance()
	if flight_mode:
		flight_zoom_offset = clampf(offset, -3.0, 8.0)
	elif driving_mode:
		driving_zoom_offset = clampf(offset, -2.0, 4.0)
	else:
		on_foot_zoom_offset = clampf(offset, -2.0, 4.0)


func _clamp_distance(value: float) -> float:
	if flight_mode:
		return clampf(value, 11.0, 30.0)
	return clampf(value, 4.2, 13.5)


func _view_distance() -> float:
	return _base_view_distance() + _active_zoom_offset()


func _base_view_distance() -> float:
	var index := _active_view_index()
	if flight_mode:
		return [14.0, 17.0, 22.0][index]
	var distances := [on_foot_distance - 1.2, on_foot_distance, on_foot_distance + 2.1]
	if driving_mode:
		distances = [driving_distance - 1.6, driving_distance, driving_distance + 2.4]
	return float(distances[index])
