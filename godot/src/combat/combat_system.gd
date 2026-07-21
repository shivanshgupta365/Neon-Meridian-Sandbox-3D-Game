class_name CombatSystem
extends Node

signal weapon_fired(origin: Vector3)
signal target_damaged(target: Object)

const MAGAZINE_SIZE := 12
const MAX_RANGE := 85.0

var player: RookController
var camera_rig: ThirdPersonCamera
var pedestrians: PedestrianSystem
var hud: GameHUD
var magazine := MAGAZINE_SIZE
var reserve_ammo := 48
var aiming := false
var enabled := true
var aim_assist_enabled := true
var reloading := false
var last_hit: Object
var _cooldown := 0.0
var _reload_time := 0.0
var _muzzle_flash: OmniLight3D
var _muzzle_mesh: MeshInstance3D
var _muzzle_time := 0.0


func setup(player_value: RookController, camera_value: ThirdPersonCamera, pedestrian_value: PedestrianSystem) -> void:
	player = player_value
	camera_rig = camera_value
	pedestrians = pedestrian_value
	_attach_sidearm()


func _process(delta: float) -> void:
	_cooldown = maxf(_cooldown - delta, 0.0)
	_update_muzzle(delta)
	if reloading:
		_reload_time -= delta
		if _reload_time <= 0.0:
			_finish_reload()

	var can_fight := enabled and is_instance_valid(player) and player.control_enabled and player.health > 0.0
	aiming = can_fight and Input.is_action_pressed("aim")
	player.set_aiming(aiming)
	camera_rig.set_aiming(aiming)
	if not can_fight:
		return
	if Input.is_action_just_pressed("reload"):
		start_reload()
	if Input.is_action_just_pressed("melee"):
		_melee_attack()
	if Input.is_action_just_pressed("fire") and aiming:
		fire_from_camera()


func set_enabled(active: bool) -> void:
	enabled = active
	if not active:
		aiming = false
		player.set_aiming(false)
		camera_rig.set_aiming(false)


func fire_from_camera() -> Object:
	if not is_instance_valid(camera_rig.camera):
		return null
	var origin := camera_rig.camera.global_position
	var direction := -camera_rig.camera.global_transform.basis.z
	if aim_assist_enabled:
		direction = _assisted_direction(camera_rig.camera.global_position, direction)
	return fire_ray(origin, direction, true)


func _assisted_direction(origin: Vector3, direction: Vector3) -> Vector3:
	var best_direction := direction.normalized()
	var best_score := 0.965
	for agent in pedestrians.get_active_agents():
		if not agent.hostile:
			continue
		var offset := agent.global_position + Vector3.UP * 1.1 - origin
		var distance := offset.length()
		if distance < 0.1 or distance > MAX_RANGE:
			continue
		var candidate := offset / distance
		var score := candidate.dot(best_direction)
		if score > best_score:
			best_score = score
			best_direction = candidate
	return best_direction


func fire_ray(origin: Vector3, direction: Vector3, consume_ammo := true) -> Object:
	if reloading or _cooldown > 0.0:
		return null
	if consume_ammo:
		if magazine <= 0:
			start_reload()
			return null
		magazine -= 1
	_cooldown = 0.22
	_show_muzzle_flash()
	pedestrians.broadcast_gunshot(player.global_position)
	weapon_fired.emit(player.global_position)

	var query := PhysicsRayQueryParameters3D.create(origin, origin + direction.normalized() * MAX_RANGE, 7)
	query.exclude = [player.get_rid()]
	query.collide_with_areas = false
	var result := player.get_world_3d().direct_space_state.intersect_ray(query)
	last_hit = result.get("collider") as Object
	if last_hit and last_hit.has_method("apply_damage"):
		last_hit.call("apply_damage", 34.0, direction)
		target_damaged.emit(last_hit)
	return last_hit


func start_reload() -> void:
	if reloading or magazine >= MAGAZINE_SIZE or reserve_ammo <= 0:
		return
	reloading = true
	_reload_time = 1.25


func ammo_text() -> String:
	if reloading:
		return "RELOADING"
	return "%02d / %02d" % [magazine, reserve_ammo]


func _finish_reload() -> void:
	var needed := MAGAZINE_SIZE - magazine
	var loaded := mini(needed, reserve_ammo)
	magazine += loaded
	reserve_ammo -= loaded
	reloading = false


func _melee_attack() -> void:
	var forward := AxisConventions.planar_forward(player.global_transform.basis)
	var nearest: PedestrianAgent
	var nearest_distance := 2.2
	for agent in pedestrians.get_active_agents():
		var offset := agent.global_position - player.global_position
		var distance := offset.length()
		if distance < nearest_distance and distance > 0.01 and offset.normalized().dot(forward) > 0.2:
			nearest = agent
			nearest_distance = distance
	if nearest:
		nearest.apply_damage(30.0, forward)
		target_damaged.emit(nearest)


func _attach_sidearm() -> void:
	var mount := player.get_weapon_mount()
	if not mount:
		return
	var authored_scene := load("res://assets/models/meridian_sidearm.glb") as PackedScene
	if authored_scene:
		var visual := authored_scene.instantiate() as Node3D
		visual.name = "MeridianSidearm"
		visual.scale = Vector3.ONE * 1.2
		mount.add_child(visual)

	_muzzle_mesh = MeshInstance3D.new()
	var flash_mesh := SphereMesh.new()
	flash_mesh.radius = 0.055
	flash_mesh.height = 0.11
	var flash_material := StandardMaterial3D.new()
	flash_material.albedo_color = Color("ffd067")
	flash_material.emission_enabled = true
	flash_material.emission = Color("ff7d38")
	flash_material.emission_energy_multiplier = 8.0
	flash_mesh.material = flash_material
	_muzzle_mesh.mesh = flash_mesh
	_muzzle_mesh.position = Vector3(0, 0, -0.8)
	_muzzle_mesh.visible = false
	mount.add_child(_muzzle_mesh)
	_muzzle_flash = OmniLight3D.new()
	_muzzle_flash.position = _muzzle_mesh.position
	_muzzle_flash.light_color = Color("ff9b4f")
	_muzzle_flash.light_energy = 5.0
	_muzzle_flash.omni_range = 4.0
	_muzzle_flash.shadow_enabled = false
	_muzzle_flash.visible = false
	mount.add_child(_muzzle_flash)


func _show_muzzle_flash() -> void:
	_muzzle_time = 0.055
	if _muzzle_mesh:
		_muzzle_mesh.visible = true
	if _muzzle_flash:
		_muzzle_flash.visible = true


func _update_muzzle(delta: float) -> void:
	if _muzzle_time <= 0.0:
		return
	_muzzle_time -= delta
	if _muzzle_time <= 0.0:
		_muzzle_mesh.visible = false
		_muzzle_flash.visible = false
