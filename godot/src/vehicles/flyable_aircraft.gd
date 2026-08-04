class_name FlyableAircraft
extends CharacterBody3D

## Lightweight arcade flight controller. The root is always -Z forward, matching
## the ground-vehicle convention, while the imported visual remains a child.
const MAX_AIRSPEED := 76.0
const TAKEOFF_SPEED := 25.0
const STALL_SPEED := 16.0
const THROTTLE_RESPONSE := 18.0
const BRAKE_RESPONSE := 28.0
const GROUND_TURN_RATE := 0.92
const AIR_TURN_RATE := 0.64
const PITCH_RATE := 0.58
const MAX_PITCH := 0.46
const GRAVITY := 15.0

var aircraft_id: StringName = &"regional_aircraft"
var display_label := "MERIDIAN REGIONAL"
var player_controlled := false
var throttle := 0.0
var airspeed := 0.0
var integrity := 100.0
var _visual: Node3D


func setup(id_value: StringName, label: String, model_path: String) -> void:
	aircraft_id = id_value
	display_label = label
	name = label.replace(" ", "")
	var scene := load(model_path) as PackedScene
	if scene:
		_visual = scene.instantiate() as Node3D
		_visual.name = "AircraftVisualMinusZForward"
		add_child(_visual)
	_build_collision()
	add_to_group("enterable_aircraft")


func _ready() -> void:
	set_collision_layer_value(1, false)
	set_collision_layer_value(3, true)
	set_collision_mask_value(1, true)
	set_collision_mask_value(3, true)


func _physics_process(delta: float) -> void:
	if not player_controlled:
		velocity = Vector3.ZERO
		return
	var throttle_input := Input.get_action_strength("vehicle_forward") - Input.get_action_strength("vehicle_back")
	if throttle_input > 0.0:
		throttle = move_toward(throttle, 1.0, 0.42 * delta)
	elif throttle_input < 0.0:
		throttle = move_toward(throttle, 0.0, 0.68 * delta)
	var target_speed := throttle * MAX_AIRSPEED
	var speed_response := THROTTLE_RESPONSE if target_speed >= airspeed else BRAKE_RESPONSE
	airspeed = move_toward(airspeed, target_speed, speed_response * delta)

	var steering := Input.get_action_strength("vehicle_right") - Input.get_action_strength("vehicle_left")
	var pitch_input := Input.get_action_strength("jump_handbrake") - Input.get_action_strength("flight_descend")
	var speed_ratio := clampf(airspeed / MAX_AIRSPEED, 0.0, 1.0)
	if is_on_floor() and airspeed < TAKEOFF_SPEED:
		rotation.y += steering * GROUND_TURN_RATE * (0.25 + speed_ratio) * delta
		rotation.x = move_toward(rotation.x, 0.0, 1.6 * delta)
	else:
		rotation.y += steering * AIR_TURN_RATE * (0.25 + speed_ratio) * delta
		rotation.x = clampf(rotation.x + pitch_input * PITCH_RATE * delta, -MAX_PITCH, MAX_PITCH)

	var forward := -global_transform.basis.z.normalized()
	var horizontal_forward := Vector3(forward.x, 0.0, forward.z)
	if horizontal_forward.length_squared() < 0.001:
		horizontal_forward = Vector3.FORWARD
	horizontal_forward = horizontal_forward.normalized()
	var target_horizontal := horizontal_forward * airspeed
	velocity.x = move_toward(velocity.x, target_horizontal.x, (12.0 + airspeed * 0.22) * delta)
	velocity.z = move_toward(velocity.z, target_horizontal.z, (12.0 + airspeed * 0.22) * delta)

	var can_lift := airspeed >= TAKEOFF_SPEED and (pitch_input > 0.0 or rotation.x > 0.05)
	if can_lift:
		var lift := (airspeed - STALL_SPEED) * 0.31 + maxf(forward.y, 0.0) * airspeed * 0.72
		velocity.y = move_toward(velocity.y, lift, 9.0 * delta)
	elif not is_on_floor():
		velocity.y = move_toward(velocity.y, -GRAVITY, GRAVITY * delta)
	else:
		velocity.y = 0.0
	move_and_slide()
	if is_on_wall() and airspeed > 8.0:
		apply_impact(airspeed)


func set_player_controlled(active: bool) -> void:
	player_controlled = active
	if active:
		velocity = Vector3.ZERO


func can_exit() -> bool:
	return is_on_floor() and airspeed < 2.5 and absf(velocity.y) < 0.2


func forward_speed() -> float:
	return airspeed


func exit_position() -> Vector3:
	var right := global_transform.basis.x.normalized()
	return global_position + right * 5.4 + Vector3.UP * 0.25


func camera_anchor_position() -> Vector3:
	return global_position + Vector3.UP * 2.4


func apply_impact(relative_speed: float) -> void:
	integrity = clampf(integrity - relative_speed * 0.55, 0.0, 100.0)
	airspeed *= 0.45
	throttle = minf(throttle, 0.25)


func _build_collision() -> void:
	var collision := CollisionShape3D.new()
	collision.name = "AircraftCollider"
	var shape := BoxShape3D.new()
	shape.size = Vector3(13.5, 2.5, 18.0)
	collision.shape = shape
	collision.position.y = 1.25
	add_child(collision)
