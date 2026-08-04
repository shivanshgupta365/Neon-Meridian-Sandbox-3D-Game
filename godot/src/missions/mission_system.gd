class_name MissionSystem
extends Node3D

signal mission_changed(title: String, objective: String)
signal notification_requested(message: String)
signal mission_failed(reason: String)

const CLUB_ENTRANCE := Vector3(53.0, 0.3, -42.0)
const CHECKPOINTS: Array[Vector3] = [
	Vector3(18.0, 0.3, 76.0),
	Vector3(-48.0, 0.3, 8.0),
	Vector3(-48.0, 0.3, -68.0),
]

var stage := 0
var checkpoint_index := 0
var hostile_defeats := 0
var defeated_hostile_ids: Dictionary = {}
var player: RookController
var pedestrians: PedestrianSystem
var interactions: WorldInteractionSystem
var wanted: WantedSystem
var vehicle_provider: Callable
var _marker: Node3D
var checkpoint_stage := 0
var recovery_checkpoint_index := 0
var checkpoint_position := Vector3(-43.0, 0.25, 24.0)
var checkpoint_vehicle_yaw := 0.0
var checkpoint_player_health := 100.0
var checkpoint_player_velocity := Vector3.ZERO
var checkpoint_wanted_state: Dictionary = {}
var checkpoint_defeated_hostile_ids: Dictionary = {}
var last_failure_reason := ""


func setup(player_value: RookController, pedestrian_value: PedestrianSystem, interaction_value: WorldInteractionSystem, wanted_value: WantedSystem, vehicle_provider_value: Callable) -> void:
	player = player_value
	pedestrians = pedestrian_value
	interactions = interaction_value
	wanted = wanted_value
	vehicle_provider = vehicle_provider_value
	_build_marker()
	interactions.interacted.connect(_on_interacted)
	player.incapacitated.connect(_on_player_incapacitated)
	for agent in pedestrians.agents:
		agent.downed.connect(_on_agent_downed)
	_set_stage(stage, false)


func _physics_process(_delta: float) -> void:
	match stage:
		0:
			if player.global_position.distance_to(CLUB_ENTRANCE) < 4.5:
				_set_stage(1)
		2:
			if _current_vehicle():
				_set_stage(3)
		3:
			var current_vehicle := _current_vehicle()
			if current_vehicle and current_vehicle.global_position.distance_to(CHECKPOINTS[checkpoint_index]) < 5.5:
				checkpoint_index += 1
				if checkpoint_index >= CHECKPOINTS.size():
					_set_stage(4)
				else:
					_update_marker(CHECKPOINTS[checkpoint_index], true)
					notification_requested.emit("CHECKPOINT %d / %d" % [checkpoint_index, CHECKPOINTS.size()])
		5:
			if wanted.level == 0:
				_set_stage(6)


func title() -> String:
	match stage:
		0, 1:
			return "MISSION 01  //  BLACKOUT ARRIVAL"
		2, 3:
			return "MISSION 02  //  DEAD DROP DRIVE"
		4:
			return "MISSION 03  //  VIPER'S TOLL"
		5:
			return "MISSION 04  //  CLEAN EXIT"
		_:
			return "VERTICAL SLICE COMPLETE"


func objective() -> String:
	match stage:
		0:
			return "Reach the Mirage Club to meet your contact."
		1:
			return "Collect the encrypted courier case at the Night Market."
		2:
			return "Take a vehicle."
		3:
			return "Deliver the case: checkpoint %d of %d." % [checkpoint_index + 1, CHECKPOINTS.size()]
		4:
			return "Neutralize the two Meridian Vipers at the Mirage Club."
		5:
			return "Break police sight and lose the wanted heat."
		_:
			return "The first Meridian Bay lead is secured. Free roam unlocked."


func current_target_position() -> Vector3:
	match stage:
		0, 4:
			return CLUB_ENTRANCE
		1:
			return WorldInteractionSystem.SHOP_POSITION
		3:
			return CHECKPOINTS[checkpoint_index]
		_:
			return player.global_position


func serialize() -> Dictionary:
	return {
		"stage": stage,
		"checkpoint_index": checkpoint_index,
		"hostile_defeats": hostile_defeats,
		"defeated_hostile_ids": _hostile_ids_to_array(defeated_hostile_ids),
		"recovery_checkpoint_stage": checkpoint_stage,
		"recovery_checkpoint_index": recovery_checkpoint_index,
		"recovery_checkpoint_position": [checkpoint_position.x, checkpoint_position.y, checkpoint_position.z],
		"recovery_checkpoint_vehicle_yaw": checkpoint_vehicle_yaw,
		"recovery_checkpoint_player_health": checkpoint_player_health,
		"recovery_checkpoint_player_velocity": [checkpoint_player_velocity.x, checkpoint_player_velocity.y, checkpoint_player_velocity.z],
		"recovery_checkpoint_wanted": checkpoint_wanted_state.duplicate(true),
		"recovery_checkpoint_defeated_hostile_ids": _hostile_ids_to_array(checkpoint_defeated_hostile_ids),
	}


func apply_save(data: Dictionary) -> void:
	stage = clampi(int(data.get("stage", 0)), 0, 6)
	checkpoint_index = clampi(int(data.get("checkpoint_index", 0)), 0, CHECKPOINTS.size() - 1)
	hostile_defeats = maxi(int(data.get("hostile_defeats", 0)), 0)
	defeated_hostile_ids = _hostile_ids_from_save(data.get("defeated_hostile_ids", []) as Array)
	var saved_ids: Array = data.get("defeated_hostile_ids", []) as Array
	if saved_ids.is_empty() and hostile_defeats > 0:
		_restore_legacy_defeated_hostiles()
	hostile_defeats = max(hostile_defeats, defeated_hostile_ids.size())
	checkpoint_stage = clampi(int(data.get("recovery_checkpoint_stage", stage)), 0, 6)
	recovery_checkpoint_index = clampi(int(data.get("recovery_checkpoint_index", checkpoint_index)), 0, CHECKPOINTS.size() - 1)
	var saved_checkpoint: Array = data.get("recovery_checkpoint_position", []) as Array
	var has_saved_checkpoint := saved_checkpoint.size() == 3
	if has_saved_checkpoint:
		checkpoint_position = Vector3(float(saved_checkpoint[0]), float(saved_checkpoint[1]), float(saved_checkpoint[2]))
	checkpoint_vehicle_yaw = float(data.get("recovery_checkpoint_vehicle_yaw", checkpoint_vehicle_yaw))
	checkpoint_player_health = clampf(float(data.get("recovery_checkpoint_player_health", player.max_health)), 1.0, player.max_health)
	checkpoint_player_velocity = _vector_from_save(data.get("recovery_checkpoint_player_velocity", []))
	if not checkpoint_player_velocity.is_finite():
		checkpoint_player_velocity = Vector3.ZERO
	var saved_wanted: Variant = data.get("recovery_checkpoint_wanted", {})
	checkpoint_wanted_state = (saved_wanted as Dictionary).duplicate(true) if saved_wanted is Dictionary else {}
	var saved_checkpoint_ids: Variant = data.get("recovery_checkpoint_defeated_hostile_ids", [])
	checkpoint_defeated_hostile_ids = _hostile_ids_from_save(saved_checkpoint_ids as Array) if saved_checkpoint_ids is Array else defeated_hostile_ids.duplicate()
	if not data.has("recovery_checkpoint_defeated_hostile_ids"):
		checkpoint_defeated_hostile_ids = defeated_hostile_ids.duplicate()
	_set_stage(stage, false, not has_saved_checkpoint)
	_reconcile_mission_hostiles()


func _on_interacted(interaction_id: StringName) -> void:
	if stage == 1 and interaction_id == &"shop":
		notification_requested.emit("ENCRYPTED CASE ACQUIRED")
		_set_stage(2)


func _on_agent_downed(agent: PedestrianAgent) -> void:
	if stage != 4 or not agent.hostile or agent.is_in_group("police"):
		return
	if agent.mission_identity.is_empty() or defeated_hostile_ids.has(agent.mission_identity):
		return
	defeated_hostile_ids[agent.mission_identity] = true
	hostile_defeats += 1
	if hostile_defeats >= 2:
		wanted.add_heat(140.0, player.global_position)
		_set_stage(5)
	else:
		notification_requested.emit("VIPERS %d / 2" % hostile_defeats)


func _on_player_incapacitated() -> void:
	restart_from_checkpoint("ROOK WAS DOWNED")


func restart_from_checkpoint(reason: String) -> void:
	if stage >= 6:
		return
	last_failure_reason = reason
	stage = checkpoint_stage
	checkpoint_index = clampi(recovery_checkpoint_index, 0, CHECKPOINTS.size() - 1)
	defeated_hostile_ids = checkpoint_defeated_hostile_ids.duplicate()
	hostile_defeats = defeated_hostile_ids.size()
	var current_vehicle := _current_vehicle()
	if current_vehicle and checkpoint_stage >= 3:
		current_vehicle.global_position = checkpoint_position
		current_vehicle.rotation.y = checkpoint_vehicle_yaw
		current_vehicle.linear_velocity = Vector3.ZERO
		current_vehicle.angular_velocity = Vector3.ZERO
		current_vehicle.sleeping = false
		player.global_position = checkpoint_position
		player.rotation.y = checkpoint_vehicle_yaw
		player.velocity = Vector3.ZERO
	else:
		player.global_position = checkpoint_position
		player.velocity = checkpoint_player_velocity
	player.health = clampf(checkpoint_player_health, 1.0, player.max_health)
	if not checkpoint_wanted_state.is_empty():
		wanted.apply_save(checkpoint_wanted_state)
	elif checkpoint_stage < 5:
		wanted.clear_heat()
	_set_stage(stage, false)
	_reconcile_mission_hostiles()
	mission_failed.emit(reason)
	notification_requested.emit("MISSION RESTARTED  //  %s" % reason)


func _restore_legacy_defeated_hostiles() -> void:
	var remaining := hostile_defeats
	for agent in pedestrians.agents:
		if remaining <= 0:
			break
		if not agent.hostile or agent.is_in_group("police") or agent.mission_identity.is_empty():
			continue
		defeated_hostile_ids[agent.mission_identity] = true
		remaining -= 1


func _hostile_ids_from_save(saved_ids: Array) -> Dictionary:
	var restored: Dictionary = {}
	for saved_id in saved_ids:
		var hostile_id := StringName(str(saved_id))
		if not hostile_id.is_empty():
			restored[hostile_id] = true
	return restored


func _hostile_ids_to_array(ids: Dictionary) -> Array[String]:
	var serialized: Array[String] = []
	for hostile_id in ids:
		serialized.append(str(hostile_id))
	return serialized


func _vector_from_save(value: Variant) -> Vector3:
	if not value is Array or value.size() != 3:
		return Vector3.INF
	return Vector3(float(value[0]), float(value[1]), float(value[2]))


func _reconcile_mission_hostiles() -> void:
	if not is_instance_valid(pedestrians):
		return
	for agent in pedestrians.agents:
		if not is_instance_valid(agent) or not agent.hostile or agent.is_in_group("police") or agent.mission_identity.is_empty():
			continue
		var resolved := defeated_hostile_ids.has(agent.mission_identity) or stage >= 5
		agent.set_mission_resolved(resolved)


func _set_stage(value: int, grant_rewards := true, capture_checkpoint := true) -> void:
	stage = value
	if capture_checkpoint:
		_capture_checkpoint()
	match stage:
		0:
			_update_marker(CLUB_ENTRANCE, false)
		1:
			_update_marker(WorldInteractionSystem.SHOP_POSITION, false)
		2, 5, 6:
			_marker.visible = false
		3:
			checkpoint_index = clampi(checkpoint_index, 0, CHECKPOINTS.size() - 1)
			_update_marker(CHECKPOINTS[checkpoint_index], true)
		4:
			_update_marker(CLUB_ENTRANCE, false)
	mission_changed.emit(title(), objective())
	if stage == 4:
		notification_requested.emit("THE VIPERS ARE WAITING AT MIRAGE")
	elif stage == 6 and grant_rewards:
		notification_requested.emit("VERTICAL SLICE COMPLETE  +$500")
		interactions.money += 500


func _capture_checkpoint() -> void:
	checkpoint_stage = stage
	recovery_checkpoint_index = checkpoint_index
	var current_vehicle := _current_vehicle()
	if current_vehicle and stage >= 3:
		checkpoint_position = current_vehicle.global_position
		checkpoint_vehicle_yaw = current_vehicle.rotation.y
	else:
		checkpoint_position = player.global_position
		checkpoint_vehicle_yaw = player.rotation.y
	checkpoint_player_health = player.health
	checkpoint_player_velocity = player.velocity
	checkpoint_wanted_state = wanted.serialize() if is_instance_valid(wanted) else {}
	checkpoint_defeated_hostile_ids = defeated_hostile_ids.duplicate()


func _current_vehicle() -> ArcadeVehicle:
	return vehicle_provider.call() as ArcadeVehicle if vehicle_provider.is_valid() else null


func _build_marker() -> void:
	_marker = Node3D.new()
	_marker.name = "MissionMarker"
	add_child(_marker)
	var ring := MeshInstance3D.new()
	var torus := TorusMesh.new()
	torus.inner_radius = 1.45
	torus.outer_radius = 1.68
	torus.rings = 24
	torus.ring_segments = 12
	var material := StandardMaterial3D.new()
	material.albedo_color = Color("ffd85e")
	material.emission_enabled = true
	material.emission = Color("ffb52d")
	material.emission_energy_multiplier = 4.0
	torus.material = material
	ring.mesh = torus
	ring.rotation.x = PI * 0.5
	_marker.add_child(ring)
	var beacon := MeshInstance3D.new()
	var cylinder := CylinderMesh.new()
	cylinder.top_radius = 0.13
	cylinder.bottom_radius = 0.7
	cylinder.height = 5.0
	cylinder.material = material
	beacon.mesh = cylinder
	beacon.position.y = 2.5
	_marker.add_child(beacon)


func _update_marker(position_value: Vector3, checkpoint: bool) -> void:
	_marker.global_position = position_value
	_marker.visible = true
	_marker.scale = Vector3.ONE * (1.25 if checkpoint else 1.0)
