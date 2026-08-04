class_name PedestrianAgent
extends CharacterBody3D

signal downed(agent: PedestrianAgent)

enum SimulationTier {
	FULL,
	REDUCED,
	DORMANT,
}

const REDUCED_SIMULATION_INTERVAL := 0.2

@export var movement_speed := 2.2
@export var hostile := false

var player: RookController
var waypoints: Array[Vector3] = []
var waypoint_index := 0
var health := 100.0
var active := true
var alerted := false
var panic_time := 0.0
var simulation_tier: SimulationTier = SimulationTier.FULL
var mission_resolved := false
var _gravity: float = ProjectSettings.get_setting("physics/3d/default_gravity", 9.8)
var _attack_cooldown := 0.0
var _respawn_time := 0.0
var _reduced_simulation_time := 0.0
var _spawn_position := Vector3.ZERO
var mission_identity := StringName()
var faction_name := "CIVIC"
var schedule_phase := "DAY SHIFT"
var _visual: Node3D
var _left_arm: Node3D
var _right_arm: Node3D
var _left_leg: Node3D
var _right_leg: Node3D
var _shirt_material: StandardMaterial3D
var _stride_time := 0.0


func configure(profile_index: int, hostile_value: bool, player_value: RookController, route: Array[Vector3]) -> void:
	hostile = hostile_value
	mission_resolved = false
	mission_identity = StringName("viper_%d" % profile_index) if hostile else StringName()
	faction_name = "MERIDIAN VIPERS" if hostile else ["BEACH CREW", "MARKET REGULAR", "OFFICE SHIFT", "NIGHT WALKER"][profile_index % 4]
	player = player_value
	waypoints = route
	if not waypoints.is_empty():
		position = waypoints[0]
		_face_direction(_initial_route_direction())
	_spawn_position = position
	set_meta("profile_index", profile_index)


func _ready() -> void:
	name = "Hostile" if hostile else "Civilian"
	set_collision_layer_value(1, false)
	set_collision_layer_value(2, true)
	set_collision_mask_value(1, true)
	_build_collision()
	_build_visual(int(get_meta("profile_index", 0)))
	add_to_group("pedestrians")
	if hostile:
		add_to_group("hostiles")
	set_simulation_tier(simulation_tier)


func _physics_process(delta: float) -> void:
	if mission_resolved:
		velocity = Vector3.ZERO
		return
	if not active:
		_respawn_time -= delta
		if _respawn_time <= 0.0:
			_respawn()
		return
	if simulation_tier == SimulationTier.DORMANT:
		velocity = Vector3.ZERO
		return
	if simulation_tier == SimulationTier.REDUCED:
		_reduced_simulation_time += delta
		if _reduced_simulation_time < REDUCED_SIMULATION_INTERVAL:
			return
		delta = _reduced_simulation_time
		_reduced_simulation_time = 0.0
	else:
		_reduced_simulation_time = 0.0

	_attack_cooldown = maxf(_attack_cooldown - delta, 0.0)
	panic_time = maxf(panic_time - delta, 0.0)
	if not is_on_floor():
		velocity.y -= _gravity * delta

	var target := _route_target()
	var speed := movement_speed
	if hostile and alerted and is_instance_valid(player) and player.control_enabled:
		var player_distance := global_position.distance_to(player.global_position)
		if player_distance < 24.0:
			target = player.global_position
			speed = 3.35
			if player_distance < 1.55:
				velocity.x = move_toward(velocity.x, 0.0, 18.0 * delta)
				velocity.z = move_toward(velocity.z, 0.0, 18.0 * delta)
				_attack_player()
				move_and_slide()
				_face_direction(velocity)
				_update_animation(delta, 0.0)
				return
	elif panic_time > 0.0:
		speed = 4.4

	var direction := target - global_position
	direction.y = 0.0
	if direction.length() < 0.7 and not waypoints.is_empty():
		waypoint_index = (waypoint_index + 1) % waypoints.size()
		direction = waypoints[waypoint_index] - global_position
		direction.y = 0.0
	var desired := direction.normalized() * speed if direction.length_squared() > 0.01 else Vector3.ZERO
	velocity.x = move_toward(velocity.x, desired.x, 9.0 * delta)
	velocity.z = move_toward(velocity.z, desired.z, 9.0 * delta)
	move_and_slide()
	_face_direction(velocity)
	_update_animation(delta, Vector2(velocity.x, velocity.z).length())


func hear_gunshot(origin: Vector3) -> void:
	if global_position.distance_to(origin) > 34.0:
		return
	if hostile:
		alerted = true
	else:
		panic_time = 5.0
		waypoint_index = (waypoint_index + maxi(1, waypoints.size() / 2)) % maxi(waypoints.size(), 1)


func apply_damage(amount: float, hit_direction := Vector3.ZERO) -> void:
	if not active or mission_resolved:
		return
	health -= amount
	alerted = true
	panic_time = 3.5
	if hit_direction.length_squared() > 0.01:
		velocity += hit_direction.normalized() * 2.3
	_flash_hit()
	if health <= 0.0:
		active = false
		visible = false
		velocity = Vector3.ZERO
		_respawn_time = 8.0
		set_collision_layer_value(2, false)
		downed.emit(self)


func set_simulation_tier(tier_value: SimulationTier) -> void:
	simulation_tier = SimulationTier.FULL if hostile else tier_value
	if mission_resolved or not active:
		velocity = Vector3.ZERO
		set_collision_layer_value(2, false)
		return
	if simulation_tier == SimulationTier.FULL:
		set_collision_layer_value(2, true)
		return
	velocity = Vector3.ZERO
	set_collision_layer_value(2, false)


func set_mission_resolved(resolved: bool) -> void:
	if not hostile:
		return
	mission_resolved = resolved
	_attack_cooldown = 0.0
	_respawn_time = 0.0
	_reduced_simulation_time = 0.0
	velocity = Vector3.ZERO
	if resolved:
		active = false
		alerted = false
		panic_time = 0.0
		visible = false
		set_collision_layer_value(2, false)
		return
	health = 100.0
	active = true
	alerted = false
	panic_time = 0.0
	waypoint_index = 0
	position = _spawn_position
	visible = true
	set_simulation_tier(simulation_tier)


func set_role_color(color: Color) -> void:
	if _shirt_material:
		_shirt_material.albedo_color = color


func set_schedule_for_minutes(minutes: float) -> void:
	if hostile:
		schedule_phase = "WATCHING THE STREETS"
		return
	var hour := minutes / 60.0
	if hour >= 22.0 or hour < 6.0:
		schedule_phase = "NIGHT SHIFT"
		movement_speed = 1.55
	elif hour >= 17.0:
		schedule_phase = "EVENING WALK"
		movement_speed = 2.0
	else:
		schedule_phase = "DAY SHIFT"
		movement_speed = 2.2


func ambient_line() -> String:
	if hostile:
		return "VIPERS CONTROL THIS BLOCK" if not alerted else "MOVE, NOW."
	if panic_time > 0.0:
		return "POLICE! GET OUT OF HERE!"
	return "%s // %s" % [faction_name, schedule_phase]


func _route_target() -> Vector3:
	if waypoints.is_empty():
		return global_position
	return waypoints[waypoint_index]


func _initial_route_direction() -> Vector3:
	if waypoints.size() < 2:
		return Vector3.ZERO
	for index in range(1, waypoints.size()):
		var direction := waypoints[index] - waypoints[0]
		direction.y = 0.0
		if direction.length_squared() > 0.0001:
			return direction
	return Vector3.ZERO


func _face_direction(direction: Vector3) -> void:
	var planar_direction := Vector3(direction.x, 0.0, direction.z)
	if planar_direction.length_squared() > 0.0001:
		rotation.y = AxisConventions.yaw_for_forward(planar_direction)


func _attack_player() -> void:
	if _attack_cooldown > 0.0 or not is_instance_valid(player):
		return
	_attack_cooldown = 1.15
	player.apply_damage(8.0)
	_right_arm.rotation.x = 1.0


func _respawn() -> void:
	if mission_resolved:
		return
	health = 100.0
	active = true
	alerted = false
	panic_time = 0.0
	global_position = _spawn_position
	visible = true
	set_simulation_tier(simulation_tier)


func _flash_hit() -> void:
	if not _shirt_material:
		return
	var original := _shirt_material.albedo_color
	_shirt_material.albedo_color = Color.WHITE
	var tween := create_tween()
	tween.tween_property(_shirt_material, "albedo_color", original, 0.14)


func _build_collision() -> void:
	var shape_node := CollisionShape3D.new()
	var capsule := CapsuleShape3D.new()
	capsule.radius = 0.3
	capsule.height = 1.72
	shape_node.shape = capsule
	shape_node.position.y = 0.86
	add_child(shape_node)


func _build_visual(profile_index: int) -> void:
	_visual = Node3D.new()
	_visual.name = "PedestrianVisual"
	add_child(_visual)
	var skin_colors := [Color("8d5039"), Color("c9835c"), Color("6c3c2d"), Color("d9a078")]
	var shirt_colors := [Color("e6a531"), Color("2d91a7"), Color("6f58a8"), Color("d4627d"), Color("40845f")]
	var skin := _material(skin_colors[profile_index % skin_colors.size()], 0.78)
	_shirt_material = _material(Color("7b1724") if hostile else shirt_colors[profile_index % shirt_colors.size()], 0.7)
	var pants := _material(Color("17243b") if profile_index % 2 == 0 else Color("4b4038"), 0.85)
	var hair := _material(Color("17100e"), 0.92)
	_add_capsule(_visual, Vector3(0, 1.12, 0), Vector3(0.4, 0.64, 0.25), _shirt_material)
	_add_sphere(_visual, Vector3(0, 1.65, 0), Vector3(0.27, 0.31, 0.27), skin)
	_add_capsule(_visual, Vector3(0, 1.86, 0.02), Vector3(0.28, 0.15, 0.28), hair)
	_left_arm = _limb("LeftArm", Vector3(-0.31, 1.38, 0), skin, _shirt_material, false)
	_right_arm = _limb("RightArm", Vector3(0.31, 1.38, 0), skin, _shirt_material, false)
	_left_leg = _limb("LeftLeg", Vector3(-0.14, 0.84, 0), pants, pants, true)
	_right_leg = _limb("RightLeg", Vector3(0.14, 0.84, 0), pants, pants, true)


func _limb(node_name: String, pos: Vector3, end_material: Material, primary: Material, leg: bool) -> Node3D:
	var pivot := Node3D.new()
	pivot.name = node_name
	pivot.position = pos
	_visual.add_child(pivot)
	var length := 0.72 if leg else 0.61
	_add_capsule(pivot, Vector3(0, -length * 0.5, 0), Vector3(0.13, length, 0.13), primary)
	if leg:
		_add_box(pivot, Vector3(0, -length, -0.08), Vector3(0.17, 0.12, 0.28), end_material)
	else:
		_add_sphere(pivot, Vector3(0, -length, 0), Vector3.ONE * 0.12, end_material)
	return pivot


func _update_animation(delta: float, speed: float) -> void:
	_stride_time += delta * (5.0 + speed)
	var stride := sin(_stride_time) * minf(speed / 4.0, 1.0) * 0.62
	_left_arm.rotation.x = lerp(_left_arm.rotation.x, -stride, 1.0 - exp(-10.0 * delta))
	_right_arm.rotation.x = lerp(_right_arm.rotation.x, stride, 1.0 - exp(-10.0 * delta))
	_left_leg.rotation.x = lerp(_left_leg.rotation.x, stride, 1.0 - exp(-10.0 * delta))
	_right_leg.rotation.x = lerp(_right_leg.rotation.x, -stride, 1.0 - exp(-10.0 * delta))


func _material(color: Color, roughness: float) -> StandardMaterial3D:
	var material := StandardMaterial3D.new()
	material.albedo_color = color
	material.roughness = roughness
	return material


func _add_box(parent: Node3D, pos: Vector3, size: Vector3, material: Material) -> void:
	var node := MeshInstance3D.new()
	var mesh := BoxMesh.new()
	mesh.size = size
	mesh.material = material
	node.mesh = mesh
	node.position = pos
	parent.add_child(node)


func _add_capsule(parent: Node3D, pos: Vector3, size: Vector3, material: Material) -> void:
	var node := MeshInstance3D.new()
	var mesh := CapsuleMesh.new()
	mesh.radius = size.x
	mesh.height = size.y
	mesh.material = material
	node.mesh = mesh
	node.position = pos
	node.scale.z = size.z / maxf(size.x, 0.001)
	parent.add_child(node)


func _add_sphere(parent: Node3D, pos: Vector3, size: Vector3, material: Material) -> void:
	var node := MeshInstance3D.new()
	var mesh := SphereMesh.new()
	mesh.radius = 1.0
	mesh.height = 2.0
	mesh.material = material
	node.mesh = mesh
	node.position = pos
	node.scale = size
	parent.add_child(node)
