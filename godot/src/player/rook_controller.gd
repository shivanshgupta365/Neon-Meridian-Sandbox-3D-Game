class_name RookController
extends CharacterBody3D

signal incapacitated

@export var walk_speed := 5.0
@export var run_speed := 8.5
@export var acceleration := 24.0
@export var air_control := 6.0
@export var jump_velocity := 6.2

var camera_rig: ThirdPersonCamera
var control_enabled := true
var max_health := 100.0
var health := 100.0
var aiming := false
var gravity: float = ProjectSettings.get_setting("physics/3d/default_gravity", 9.8)
var _visual: Node3D
var _left_arm: Node3D
var _right_arm: Node3D
var _left_leg: Node3D
var _right_leg: Node3D
var _weapon_mount: Node3D
var _stride_time := 0.0


func _ready() -> void:
	name = "Rook"
	set_collision_layer_value(1, false)
	set_collision_layer_value(2, true)
	set_collision_mask_value(1, true)
	set_collision_mask_value(3, true)
	_build_collision()
	_build_original_visual()


func _physics_process(delta: float) -> void:
	if not control_enabled:
		velocity = Vector3.ZERO
		return

	var move_input := Vector2(
		Input.get_action_strength("move_right") - Input.get_action_strength("move_left"),
		Input.get_action_strength("move_forward") - Input.get_action_strength("move_back")
	)
	var camera_basis := camera_rig.get_movement_basis() if camera_rig else Basis.IDENTITY
	var desired_direction := AxisConventions.camera_relative_direction(move_input, camera_basis)
	var target_speed := run_speed if Input.is_action_pressed("sprint") else walk_speed
	var target_velocity := desired_direction * target_speed
	var response := acceleration if is_on_floor() else air_control
	velocity.x = move_toward(velocity.x, target_velocity.x, response * delta)
	velocity.z = move_toward(velocity.z, target_velocity.z, response * delta)

	if not is_on_floor():
		velocity.y -= gravity * delta
	elif Input.is_action_just_pressed("jump_handbrake"):
		velocity.y = jump_velocity

	if aiming and camera_rig:
		var aim_forward := AxisConventions.planar_forward(camera_rig.get_movement_basis())
		rotation.y = lerp_angle(rotation.y, AxisConventions.yaw_for_forward(aim_forward), 1.0 - exp(-18.0 * delta))
	elif desired_direction.length_squared() > 0.01:
		var target_yaw := AxisConventions.yaw_for_forward(desired_direction)
		rotation.y = lerp_angle(rotation.y, target_yaw, 1.0 - exp(-14.0 * delta))

	move_and_slide()
	_update_animation(delta, desired_direction.length())


func set_control_active(active: bool) -> void:
	control_enabled = active
	visible = active
	# A hidden driver must not remain as an invisible traffic obstacle at the
	# position where they entered the vehicle.
	set_collision_layer_value(2, active)
	set_physics_process(active)
	if not active:
		velocity = Vector3.ZERO
		set_aiming(false)


func set_aiming(active: bool) -> void:
	aiming = active and control_enabled
	if _weapon_mount:
		_weapon_mount.visible = control_enabled


func apply_damage(amount: float, _hit_direction := Vector3.ZERO) -> void:
	health = clampf(health - amount, 0.0, max_health)
	if health <= 0.0:
		health = max_health
		global_position = Vector3(-43.0, 0.25, 24.0)
		velocity = Vector3.ZERO
		incapacitated.emit()


func get_weapon_mount() -> Node3D:
	return _weapon_mount


func camera_anchor_position() -> Vector3:
	return global_position + Vector3.UP * 1.48


func _build_collision() -> void:
	var shape_node := CollisionShape3D.new()
	shape_node.name = "PlayerCollider"
	var capsule := CapsuleShape3D.new()
	capsule.radius = 0.34
	capsule.height = 1.76
	shape_node.shape = capsule
	shape_node.position.y = 0.88
	add_child(shape_node)


func _build_original_visual() -> void:
	_visual = Node3D.new()
	_visual.name = "RookVisual"
	add_child(_visual)

	var skin := _material(Color("b86d4f"), 0.75)
	var jacket := _material(Color("176f78"), 0.48)
	var shirt := _material(Color("e9bd56"), 0.66)
	var pants := _material(Color("162238"), 0.76)
	var shoe := _material(Color("0a0d12"), 0.3)
	var hair := _material(Color("241813"), 0.9)
	var metal := _material(Color("c4cbd0"), 0.18, 0.76)
	var lens := _material(Color("102b36"), 0.08, 0.42)
	var leather := _material(Color("39231d"), 0.5)

	_add_capsule(_visual, "Torso", Vector3(0, 1.19, 0), Vector3(0.39, 0.7, 0.25), jacket)
	_add_box(_visual, "ShirtInset", Vector3(0, 1.25, -0.235), Vector3(0.2, 0.42, 0.03), shirt)
	_add_box(_visual, "JacketZipper", Vector3(0, 1.21, -0.256), Vector3(0.025, 0.58, 0.025), metal)
	_add_box(_visual, "Belt", Vector3(0, 0.88, -0.01), Vector3(0.68, 0.08, 0.36), leather)
	_add_box(_visual, "BeltBuckle", Vector3(0, 0.88, -0.205), Vector3(0.13, 0.1, 0.035), metal)
	_add_cylinder(_visual, "Neck", Vector3(0, 1.59, 0), 0.115, 0.22, skin)
	_add_sphere(_visual, "Head", Vector3(0, 1.77, -0.01), Vector3(0.235, 0.285, 0.245), skin)
	_add_capsule(_visual, "Hair", Vector3(0, 1.965, 0.025), Vector3(0.245, 0.14, 0.25), hair)
	_add_sphere(_visual, "LeftEar", Vector3(-0.235, 1.78, -0.01), Vector3(0.045, 0.07, 0.035), skin)
	_add_sphere(_visual, "RightEar", Vector3(0.235, 1.78, -0.01), Vector3(0.045, 0.07, 0.035), skin)
	_add_box(_visual, "Nose", Vector3(0, 1.77, -0.245), Vector3(0.055, 0.1, 0.075), skin)
	for x in [-0.095, 0.095]:
		_add_box(_visual, "SunglassLens", Vector3(x, 1.82, -0.245), Vector3(0.145, 0.075, 0.025), lens)
	_add_box(_visual, "SunglassBridge", Vector3(0, 1.82, -0.255), Vector3(0.05, 0.018, 0.02), metal)

	_left_arm = _make_limb_pivot(_visual, "LeftArm", Vector3(-0.34, 1.45, 0), jacket, skin, false)
	_right_arm = _make_limb_pivot(_visual, "RightArm", Vector3(0.34, 1.45, 0), jacket, skin, false)
	_left_leg = _make_limb_pivot(_visual, "LeftLeg", Vector3(-0.16, 0.88, 0), pants, shoe, true)
	_right_leg = _make_limb_pivot(_visual, "RightLeg", Vector3(0.16, 0.88, 0), pants, shoe, true)
	_weapon_mount = Node3D.new()
	_weapon_mount.name = "RightHandWeaponMount"
	_weapon_mount.position = Vector3(0, -0.67, -0.04)
	_right_arm.add_child(_weapon_mount)


func _make_limb_pivot(parent: Node3D, limb_name: String, position_value: Vector3, primary: Material, end_material: Material, leg: bool) -> Node3D:
	var pivot := Node3D.new()
	pivot.name = limb_name
	pivot.position = position_value
	parent.add_child(pivot)
	var length: float = 0.78 if leg else 0.67
	_add_capsule(pivot, "Upper", Vector3(0, -length * 0.36, 0), Vector3(0.135 if leg else 0.11, length * 0.62, 0.14 if leg else 0.11), primary)
	_add_capsule(pivot, "Lower", Vector3(0, -length * 0.78, -0.015), Vector3(0.115 if leg else 0.095, length * 0.42, 0.12 if leg else 0.095), primary)
	if leg:
		_add_box(pivot, "Shoe", Vector3(0, -length, -0.12), Vector3(0.18, 0.12, 0.34), end_material)
	else:
		_add_sphere(pivot, "Hand", Vector3(0, -length, 0), Vector3(0.105, 0.13, 0.095), end_material)
	return pivot


func _update_animation(delta: float, movement_amount: float) -> void:
	var planar_speed := Vector2(velocity.x, velocity.z).length()
	if movement_amount > 0.05 and is_on_floor():
		_stride_time += delta * (7.5 + planar_speed * 0.35)
	var amplitude: float = minf(planar_speed / run_speed, 1.0) * 0.72
	var stride: float = sin(_stride_time) * amplitude
	var left_arm_target := 1.0 if aiming else -stride
	var right_arm_target := 1.32 if aiming else stride
	_left_arm.rotation.x = lerp(_left_arm.rotation.x, left_arm_target, 1.0 - exp(-16.0 * delta))
	_right_arm.rotation.x = lerp(_right_arm.rotation.x, right_arm_target, 1.0 - exp(-16.0 * delta))
	_left_leg.rotation.x = lerp(_left_leg.rotation.x, stride, 1.0 - exp(-12.0 * delta))
	_right_leg.rotation.x = lerp(_right_leg.rotation.x, -stride, 1.0 - exp(-12.0 * delta))
	_visual.position.y = abs(sin(_stride_time * 2.0)) * 0.025 * amplitude


func _material(color: Color, roughness: float, metallic: float = 0.0) -> StandardMaterial3D:
	var material := StandardMaterial3D.new()
	material.albedo_color = color
	material.roughness = roughness
	material.metallic = metallic
	return material


func _add_box(parent: Node3D, node_name: String, pos: Vector3, size: Vector3, material: Material) -> MeshInstance3D:
	var mesh_node := MeshInstance3D.new()
	mesh_node.name = node_name
	var mesh := BoxMesh.new()
	mesh.size = size
	mesh.material = material
	mesh_node.mesh = mesh
	mesh_node.position = pos
	parent.add_child(mesh_node)
	return mesh_node


func _add_capsule(parent: Node3D, node_name: String, pos: Vector3, size: Vector3, material: Material) -> MeshInstance3D:
	var mesh_node := MeshInstance3D.new()
	mesh_node.name = node_name
	var mesh := CapsuleMesh.new()
	mesh.radius = size.x
	mesh.height = size.y
	mesh.material = material
	mesh_node.mesh = mesh
	mesh_node.position = pos
	mesh_node.scale = Vector3(1.0, 1.0, size.z / max(size.x, 0.001))
	parent.add_child(mesh_node)
	return mesh_node


func _add_sphere(parent: Node3D, node_name: String, pos: Vector3, size: Vector3, material: Material) -> MeshInstance3D:
	var mesh_node := MeshInstance3D.new()
	mesh_node.name = node_name
	var mesh := SphereMesh.new()
	mesh.radius = 1.0
	mesh.height = 2.0
	mesh.material = material
	mesh_node.mesh = mesh
	mesh_node.position = pos
	mesh_node.scale = size
	parent.add_child(mesh_node)
	return mesh_node


func _add_cylinder(parent: Node3D, node_name: String, pos: Vector3, radius: float, height: float, material: Material) -> MeshInstance3D:
	var mesh_node := MeshInstance3D.new()
	mesh_node.name = node_name
	var mesh := CylinderMesh.new()
	mesh.top_radius = radius * 0.94
	mesh.bottom_radius = radius
	mesh.height = height
	mesh.radial_segments = 14
	mesh.material = material
	mesh_node.mesh = mesh
	mesh_node.position = pos
	parent.add_child(mesh_node)
	return mesh_node
