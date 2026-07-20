class_name ArcadeVehicle
extends RigidBody3D

@export var engine_acceleration := 13.0
@export var reverse_acceleration := 8.0
@export var brake_acceleration := 22.0
@export var maximum_speed := 32.0
@export var maximum_reverse_speed := 11.0
@export var steering_response := 3.2
@export var lateral_grip := 8.5
@export var suspension_rest := 0.62
@export var suspension_strength := 82.0
@export var suspension_damping := 18.0
@export var suspension_force_limit := 32.0
@export var upright_strength := 4.8
@export var upright_damping := 2.6

var player_controlled := false
var traffic_controlled := false
var ai_throttle := 0.0
var ai_steer_left := 0.0
var steering_visual := 0.0
var _wheels: Array[Node3D] = []
var _front_wheels: Array[Node3D] = []
var _rays: Array[RayCast3D] = []


func _ready() -> void:
	name = "NeonSedan"
	mass = 1180.0
	continuous_cd = true
	can_sleep = true
	linear_damp = 0.12
	angular_damp = 2.8
	set_collision_layer_value(1, false)
	set_collision_layer_value(3, true)
	set_collision_mask_value(1, true)
	set_collision_mask_value(2, true)
	set_collision_mask_value(3, true)
	_build_collision()
	_build_original_visual()
	_build_suspension()


func _integrate_forces(state: PhysicsDirectBodyState3D) -> void:
	var delta := state.step
	var basis := state.transform.basis.orthonormalized()
	var forward := AxisConventions.planar_forward(basis)
	var right := AxisConventions.planar_right(basis)
	var velocity_value := state.linear_velocity
	var forward_speed := velocity_value.dot(forward)
	var lateral_speed := velocity_value.dot(right)
	var grounded := _apply_suspension(state)

	var throttle := 0.0
	var left_steer := 0.0
	var handbrake := false
	if player_controlled:
		throttle = Input.get_action_strength("vehicle_forward") - Input.get_action_strength("vehicle_back")
		left_steer = Input.get_action_strength("vehicle_left") - Input.get_action_strength("vehicle_right")
		handbrake = Input.is_action_pressed("jump_handbrake")
	elif traffic_controlled:
		throttle = ai_throttle
		left_steer = ai_steer_left

	if grounded > 0:
		var planar_speed := Vector2(velocity_value.x, velocity_value.z).length()
		if throttle > 0.0 and forward_speed < maximum_speed:
			state.linear_velocity += forward * engine_acceleration * throttle * delta
		elif throttle < 0.0:
			if forward_speed > 1.0:
				state.linear_velocity -= forward * min(brake_acceleration * -throttle * delta, forward_speed)
			elif forward_speed > -maximum_reverse_speed:
				state.linear_velocity -= forward * reverse_acceleration * -throttle * delta

		var grip: float = 2.0 if handbrake else lateral_grip
		state.linear_velocity -= right * lateral_speed * min(grip * delta, 0.92)
		var speed_ratio: float = clampf(absf(forward_speed) / maximum_speed, 0.0, 1.0)
		var steering_limit: float = lerpf(1.15, 0.42, speed_ratio)
		var yaw_target: float = AxisConventions.steering_yaw_sign(left_steer, forward_speed) * steering_response * steering_limit
		if planar_speed < 0.6:
			yaw_target = 0.0
		state.angular_velocity.y = move_toward(state.angular_velocity.y, yaw_target, 5.5 * delta)
		steering_visual = move_toward(steering_visual, left_steer * 0.48, 3.2 * delta)
	else:
		steering_visual = move_toward(steering_visual, 0.0, 2.0 * delta)

	var max_planar := maximum_speed * 1.08
	var planar := Vector3(state.linear_velocity.x, 0.0, state.linear_velocity.z)
	if planar.length() > max_planar:
		planar = planar.normalized() * max_planar
		state.linear_velocity.x = planar.x
		state.linear_velocity.z = planar.z
	_update_wheel_visuals(forward_speed, delta)


func set_player_controlled(active: bool) -> void:
	player_controlled = active
	if active:
		traffic_controlled = false
		ai_throttle = 0.0
		ai_steer_left = 0.0
		sleeping = false


func set_traffic_controlled(active: bool) -> void:
	traffic_controlled = active
	if active:
		player_controlled = false
		sleeping = false
	else:
		ai_throttle = 0.0
		ai_steer_left = 0.0


func set_ai_input(throttle_value: float, steer_left_value: float) -> void:
	ai_throttle = clampf(throttle_value, -1.0, 1.0)
	ai_steer_left = clampf(steer_left_value, -1.0, 1.0)


func set_body_color(color: Color) -> void:
	for mesh_name in ["LowerBody", "Hood", "Roof"]:
		var mesh_node := find_child(mesh_name, true, false) as MeshInstance3D
		if not mesh_node or mesh_node.get_surface_override_material_count() == 0 and mesh_node.mesh.get_surface_count() == 0:
			continue
		var source := mesh_node.get_active_material(0) as StandardMaterial3D
		if source:
			var copy := source.duplicate() as StandardMaterial3D
			copy.albedo_color = color
			mesh_node.set_surface_override_material(0, copy)


func forward_speed() -> float:
	return linear_velocity.dot(AxisConventions.planar_forward(global_transform.basis))


func exit_position() -> Vector3:
	return global_position + AxisConventions.planar_right(global_transform.basis) * 2.0 + Vector3.UP * 0.25


func _apply_suspension(state: PhysicsDirectBodyState3D) -> int:
	var grounded := 0
	var suspension_up := state.transform.basis.y.normalized()
	for ray in _rays:
		ray.force_raycast_update()
		if not ray.is_colliding():
			continue
		grounded += 1
		var hit_distance := ray.global_position.distance_to(ray.get_collision_point())
		var compression: float = clampf(suspension_rest - hit_distance, 0.0, suspension_rest)
		var point_velocity: Vector3 = state.get_velocity_at_local_position(ray.position)
		var suspension_velocity := point_velocity.dot(suspension_up)
		var spring_force: float = compression * suspension_strength - suspension_velocity * suspension_damping
		spring_force = clampf(spring_force, 0.0, suspension_force_limit)
		var world_offset := ray.global_position - state.transform.origin
		state.apply_force(suspension_up * spring_force * mass * 0.25, world_offset)
	if grounded >= 2:
		# Ray suspension needs a small critically damped upright correction; without
		# it, paired wheel contacts amplify pitch oscillation on a perfectly flat road.
		var tilt_axis := state.transform.basis.y.cross(Vector3.UP)
		var correction := tilt_axis * upright_strength - Vector3(state.angular_velocity.x, 0.0, state.angular_velocity.z) * upright_damping
		state.apply_torque(correction * mass)
	return grounded


func _build_collision() -> void:
	var collision := CollisionShape3D.new()
	collision.name = "VehicleCollider"
	var shape := BoxShape3D.new()
	shape.size = Vector3(1.82, 0.72, 4.35)
	collision.shape = shape
	collision.position.y = 0.2
	add_child(collision)


func _build_suspension() -> void:
	for data in [Vector3(-0.72, 0.15, -1.38), Vector3(0.72, 0.15, -1.38), Vector3(-0.72, 0.15, 1.38), Vector3(0.72, 0.15, 1.38)]:
		var ray := RayCast3D.new()
		ray.position = data
		ray.target_position = Vector3(0, -0.95, 0)
		ray.collision_mask = 1
		ray.enabled = true
		add_child(ray)
		_rays.append(ray)


func _build_original_visual() -> void:
	var authored_scene := load("res://assets/models/neon_sedan.glb") as PackedScene
	if authored_scene:
		var authored_visual := authored_scene.instantiate() as Node3D
		authored_visual.name = "VehicleVisualMinusZForward"
		add_child(authored_visual)
		for wheel_name in ["WheelFL", "WheelFR", "WheelRL", "WheelRR"]:
			var wheel_root := authored_visual.find_child(wheel_name + "Root", true, false) as Node3D
			var wheel_mesh := authored_visual.find_child(wheel_name, true, false) as Node3D
			if wheel_mesh:
				_wheels.append(wheel_mesh)
			if wheel_root and wheel_name in ["WheelFL", "WheelFR"]:
				_front_wheels.append(wheel_root)
		return

	# Guarded fallback keeps the controller testable if an authored GLB is missing.
	var visual := Node3D.new()
	visual.name = "VehicleVisualMinusZForward"
	add_child(visual)
	var body_mat := _material(Color("d43173"), 0.28, 0.55)
	var dark_mat := _material(Color("121826"), 0.38, 0.25)
	var glass_mat := _material(Color("274f6d"), 0.08, 0.25)
	var chrome_mat := _material(Color("cbd5df"), 0.12, 0.82)
	var tire_mat := _material(Color("090a0d"), 0.86)
	var headlight_mat := _emissive(Color("fff1be"), 4.0)
	var tail_mat := _emissive(Color("ff214f"), 3.0)

	_add_box(visual, "LowerBody", Vector3(0, 0.18, 0), Vector3(1.88, 0.58, 4.45), body_mat)
	_add_box(visual, "Hood", Vector3(0, 0.56, -1.34), Vector3(1.74, 0.22, 1.36), body_mat)
	_add_box(visual, "Cabin", Vector3(0, 0.8, 0.26), Vector3(1.55, 0.72, 1.92), glass_mat)
	_add_box(visual, "Roof", Vector3(0, 1.2, 0.28), Vector3(1.48, 0.1, 1.5), body_mat)
	_add_box(visual, "FrontBumper", Vector3(0, 0.13, -2.27), Vector3(1.9, 0.18, 0.15), chrome_mat)
	_add_box(visual, "RearBumper", Vector3(0, 0.13, 2.27), Vector3(1.9, 0.18, 0.15), chrome_mat)
	_add_box(visual, "Grille", Vector3(0, 0.38, -2.235), Vector3(0.84, 0.19, 0.05), dark_mat)
	for x in [-0.62, 0.62]:
		_add_box(visual, "Headlight", Vector3(x, 0.52, -2.24), Vector3(0.4, 0.2, 0.06), headlight_mat)
		_add_box(visual, "TailLight", Vector3(x, 0.48, 2.24), Vector3(0.38, 0.17, 0.06), tail_mat)
	for index in range(4):
		var x := -0.94 if index % 2 == 0 else 0.94
		var z := -1.43 if index < 2 else 1.43
		var wheel_root := Node3D.new()
		wheel_root.name = "Wheel%d" % index
		wheel_root.position = Vector3(x, 0.06, z)
		visual.add_child(wheel_root)
		var wheel := MeshInstance3D.new()
		var cylinder := CylinderMesh.new()
		cylinder.top_radius = 0.38
		cylinder.bottom_radius = 0.38
		cylinder.height = 0.24
		cylinder.radial_segments = 16
		cylinder.material = tire_mat
		wheel.mesh = cylinder
		wheel.rotation.z = PI * 0.5
		wheel_root.add_child(wheel)
		_wheels.append(wheel)
		if index < 2:
			_front_wheels.append(wheel_root)


func _update_wheel_visuals(speed: float, delta: float) -> void:
	for wheel in _wheels:
		wheel.rotation.x += speed * delta / 0.38
	for root in _front_wheels:
		root.rotation.y = steering_visual


func _material(color: Color, roughness: float, metallic: float = 0.0) -> StandardMaterial3D:
	var material := StandardMaterial3D.new()
	material.albedo_color = color
	material.roughness = roughness
	material.metallic = metallic
	return material


func _emissive(color: Color, energy: float) -> StandardMaterial3D:
	var material := _material(color, 0.2)
	material.emission_enabled = true
	material.emission = color
	material.emission_energy_multiplier = energy
	return material


func _add_box(parent: Node3D, node_name: String, pos: Vector3, size: Vector3, material: Material) -> MeshInstance3D:
	var node := MeshInstance3D.new()
	node.name = node_name
	var box := BoxMesh.new()
	box.size = size
	box.material = material
	node.mesh = box
	node.position = pos
	parent.add_child(node)
	return node
