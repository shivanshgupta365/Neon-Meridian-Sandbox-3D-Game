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
var aiming_mode := false
var yaw := -0.72
var pitch := -0.22
var desired_distance := 6.5
var current_distance := 6.5
var accessibility_sensitivity_multiplier := 1.0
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
	camera.far = 420.0
	_spring.add_child(camera)
	Input.mouse_mode = Input.MOUSE_MODE_CAPTURED


func _unhandled_input(event: InputEvent) -> void:
	if event is InputEventMouseMotion and Input.mouse_mode == Input.MOUSE_MODE_CAPTURED:
		yaw -= event.relative.x * mouse_sensitivity * accessibility_sensitivity_multiplier
		pitch = clamp(pitch - event.relative.y * mouse_sensitivity * accessibility_sensitivity_multiplier, -1.05, 0.24)
	elif event is InputEventMouseButton and event.pressed:
		if event.button_index == MOUSE_BUTTON_WHEEL_UP:
			desired_distance = maxf(desired_distance - 0.55, 4.2)
		elif event.button_index == MOUSE_BUTTON_WHEEL_DOWN:
			desired_distance = minf(desired_distance + 0.55, 11.5)
	if event.is_action_pressed("pause_cursor"):
		Input.mouse_mode = Input.MOUSE_MODE_VISIBLE if Input.mouse_mode == Input.MOUSE_MODE_CAPTURED else Input.MOUSE_MODE_CAPTURED


func _physics_process(delta: float) -> void:
	if not is_instance_valid(target) or not is_instance_valid(_pivot) or not is_instance_valid(_spring) or not is_instance_valid(camera):
		return
	var controller_look := Vector2(
		Input.get_action_strength("look_right") - Input.get_action_strength("look_left"),
		Input.get_action_strength("look_down") - Input.get_action_strength("look_up")
	)
	if controller_look.length_squared() > 0.0025:
		yaw -= controller_look.x * controller_look_sensitivity * accessibility_sensitivity_multiplier * delta
		pitch = clamp(pitch - controller_look.y * controller_look_sensitivity * accessibility_sensitivity_multiplier * delta, -1.05, 0.24)
	var anchor := target.global_position + Vector3.UP * target_height
	var response := 1.0 - exp(-follow_response * delta)
	global_position = global_position.lerp(anchor, response)
	rotation.y = yaw
	_pivot.rotation.x = pitch
	current_distance = lerp(current_distance, desired_distance, 1.0 - exp(-4.0 * delta))
	_spring.spring_length = current_distance
	var target_fov := 56.0 if aiming_mode else (69.0 if driving_mode else 64.0)
	camera.fov = lerp(camera.fov, target_fov, 1.0 - exp(-5.0 * delta))
	camera.position.x = lerp(camera.position.x, 0.72 if aiming_mode else 0.0, 1.0 - exp(-8.0 * delta))


func set_target(new_target: Node3D, height: float, is_driving: bool) -> void:
	target = new_target
	_update_target_collision_exclusion()
	target_height = height
	driving_mode = is_driving
	desired_distance = driving_distance if is_driving else on_foot_distance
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
