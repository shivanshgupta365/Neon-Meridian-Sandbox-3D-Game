class_name MissionSystem
extends Node3D

signal mission_changed(title: String, objective: String)
signal notification_requested(message: String)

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


func setup(player_value: RookController, pedestrian_value: PedestrianSystem, interaction_value: WorldInteractionSystem, wanted_value: WantedSystem, vehicle_provider_value: Callable) -> void:
	player = player_value
	pedestrians = pedestrian_value
	interactions = interaction_value
	wanted = wanted_value
	vehicle_provider = vehicle_provider_value
	_build_marker()
	interactions.interacted.connect(_on_interacted)
	for agent in pedestrians.agents:
		agent.downed.connect(_on_agent_downed)
	_set_stage(stage, false)


func _physics_process(_delta: float) -> void:
	match stage:
		0:
			if player.global_position.distance_to(CLUB_ENTRANCE) < 4.5:
				_set_stage(1)
		2:
			if vehicle_provider.call() as ArcadeVehicle:
				_set_stage(3)
		3:
			var current_vehicle := vehicle_provider.call() as ArcadeVehicle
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
	var defeated_ids: Array[String] = []
	for hostile_id in defeated_hostile_ids:
		defeated_ids.append(str(hostile_id))
	return {"stage": stage, "checkpoint_index": checkpoint_index, "hostile_defeats": hostile_defeats, "defeated_hostile_ids": defeated_ids}


func apply_save(data: Dictionary) -> void:
	stage = clampi(int(data.get("stage", 0)), 0, 6)
	checkpoint_index = clampi(int(data.get("checkpoint_index", 0)), 0, CHECKPOINTS.size() - 1)
	hostile_defeats = maxi(int(data.get("hostile_defeats", 0)), 0)
	defeated_hostile_ids.clear()
	var saved_ids: Array = data.get("defeated_hostile_ids", []) as Array
	for saved_id in saved_ids:
		var hostile_id := StringName(str(saved_id))
		if not hostile_id.is_empty():
			defeated_hostile_ids[hostile_id] = true
	if saved_ids.is_empty() and hostile_defeats > 0:
		_restore_legacy_defeated_hostiles()
	hostile_defeats = max(hostile_defeats, defeated_hostile_ids.size())
	_set_stage(stage, false)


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


func _restore_legacy_defeated_hostiles() -> void:
	var remaining := hostile_defeats
	for agent in pedestrians.agents:
		if remaining <= 0:
			break
		if not agent.hostile or agent.is_in_group("police") or agent.mission_identity.is_empty():
			continue
		defeated_hostile_ids[agent.mission_identity] = true
		remaining -= 1


func _set_stage(value: int, grant_rewards := true) -> void:
	stage = value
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
