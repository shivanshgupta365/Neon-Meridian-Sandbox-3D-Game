class_name VehicleImpactSystem
extends Node3D

const IMPACT_THRESHOLD := 4.5
const HUMAN_THRESHOLD := 5.5
const PAIR_COOLDOWN := 0.65

var player: RookController
var wanted: WantedSystem
var camera_rig: ThirdPersonCamera
var _last_impact: Dictionary = {}
var _cleanup_elapsed := 0.0


func setup(player_value: RookController, wanted_value: WantedSystem, camera_value: ThirdPersonCamera = null) -> void:
	player = player_value
	wanted = wanted_value
	camera_rig = camera_value


func register_vehicle(vehicle: ArcadeVehicle) -> void:
	if not is_instance_valid(vehicle) or vehicle.has_meta("impact_registered"):
		return
	vehicle.set_meta("impact_registered", true)
	vehicle.body_entered.connect(_on_body_entered.bind(vehicle))


func _physics_process(delta: float) -> void:
	_cleanup_elapsed += delta
	if _cleanup_elapsed < 3.0 or _last_impact.is_empty():
		return
	_cleanup_elapsed = 0.0
	var cutoff := Time.get_ticks_msec() * 0.001 - PAIR_COOLDOWN * 2.0
	for key in _last_impact.keys():
		if float(_last_impact[key]) < cutoff:
			_last_impact.erase(key)


func _on_body_entered(body: Node, vehicle: ArcadeVehicle) -> void:
	if not is_instance_valid(vehicle) or not is_instance_valid(body):
		return
	var other_velocity := Vector3.ZERO
	if body is RigidBody3D:
		other_velocity = (body as RigidBody3D).linear_velocity
	var relative_speed := (vehicle.linear_velocity - other_velocity).length()
	if relative_speed < IMPACT_THRESHOLD:
		return
	var key := "%d:%d" % [mini(vehicle.get_instance_id(), body.get_instance_id()), maxi(vehicle.get_instance_id(), body.get_instance_id())]
	var now := Time.get_ticks_msec() * 0.001
	if now - float(_last_impact.get(key, -PAIR_COOLDOWN)) < PAIR_COOLDOWN:
		return
	_last_impact[key] = now
	vehicle.apply_impact(relative_speed)
	if vehicle.player_controlled and is_instance_valid(camera_rig):
		camera_rig.add_impact_impulse(relative_speed)
	if body is ArcadeVehicle:
		(body as ArcadeVehicle).apply_impact(relative_speed)
	if body is PedestrianAgent and relative_speed >= HUMAN_THRESHOLD:
		var pedestrian := body as PedestrianAgent
		pedestrian.apply_damage(clampf(relative_speed * 9.0, 28.0, 100.0), vehicle.linear_velocity)
		if vehicle.player_controlled and not pedestrian.hostile and is_instance_valid(wanted):
			wanted.add_heat(32.0, vehicle.global_position)
	elif body == player and relative_speed >= HUMAN_THRESHOLD and player.control_enabled:
		player.apply_damage(clampf(relative_speed * 5.5, 18.0, 62.0), vehicle.linear_velocity)
	_spawn_impact_fx(vehicle.global_position, relative_speed)


func _spawn_impact_fx(position_value: Vector3, relative_speed: float) -> void:
	var root := Node3D.new()
	root.name = "ImpactFX"
	# This system lives at the world origin. Set the local transform before the
	# effect joins the tree to avoid querying a global transform too early.
	root.position = position_value + Vector3.UP * 0.35
	add_child(root)
	var mesh := MeshInstance3D.new()
	var sphere := SphereMesh.new()
	sphere.radius = clampf(relative_speed * 0.025, 0.16, 0.42)
	sphere.height = sphere.radius * 2.0
	var material := StandardMaterial3D.new()
	material.albedo_color = Color("ffba55")
	material.emission_enabled = true
	material.emission = Color("ff8e37")
	material.emission_energy_multiplier = 3.2
	material.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	sphere.material = material
	mesh.mesh = sphere
	root.add_child(mesh)
	var dust := MeshInstance3D.new()
	dust.name = "ImpactDust"
	var dust_mesh := SphereMesh.new()
	dust_mesh.radius = clampf(relative_speed * 0.035, 0.25, 0.68)
	dust_mesh.height = dust_mesh.radius * 0.72
	var dust_material := StandardMaterial3D.new()
	dust_material.albedo_color = Color(0.45, 0.5, 0.56, 0.48)
	dust_material.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	dust_material.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	dust_mesh.material = dust_material
	dust.mesh = dust_mesh
	dust.position = Vector3(0.0, -0.22, 0.0)
	root.add_child(dust)
	var scuff := MeshInstance3D.new()
	scuff.name = "ImpactScuff"
	var scuff_mesh := QuadMesh.new()
	scuff_mesh.size = Vector2(clampf(relative_speed * 0.11, 0.6, 1.8), 0.34)
	var scuff_material := StandardMaterial3D.new()
	scuff_material.albedo_color = Color(0.04, 0.05, 0.07, 0.62)
	scuff_material.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	scuff_material.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	scuff_mesh.material = scuff_material
	scuff.mesh = scuff_mesh
	scuff.rotation.x = -PI * 0.5
	scuff.position = Vector3(0.0, -0.33, 0.0)
	root.add_child(scuff)
	var tween := create_tween()
	tween.tween_property(root, "scale", Vector3.ONE * 2.5, 0.16)
	tween.parallel().tween_property(material, "albedo_color:a", 0.0, 0.16)
	tween.parallel().tween_property(dust_material, "albedo_color:a", 0.0, 0.36)
	tween.parallel().tween_property(scuff_material, "albedo_color:a", 0.0, 0.52)
	tween.tween_interval(0.36)
	tween.tween_callback(root.queue_free)
