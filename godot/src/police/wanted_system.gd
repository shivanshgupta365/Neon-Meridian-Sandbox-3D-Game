class_name WantedSystem
extends Node

signal heat_changed(level: int, heat: float)

var heat := 0.0
var level := 0
var last_witnessed_position := Vector3.ZERO
var player: RookController
var world_root: Node3D
var pedestrians: PedestrianSystem
var responders: Array[PedestrianAgent] = []
var searching := false
var search_radius := 0.0
var roadblock_active := false
var roadblock_position := Vector3.ZERO
var _time_since_crime := 999.0
var _last_level := 0
var _roadblock_visual: Node3D


func setup(root_value: Node3D, player_value: RookController, pedestrian_value: PedestrianSystem, combat: CombatSystem) -> void:
	world_root = root_value
	player = player_value
	pedestrians = pedestrian_value
	combat.weapon_fired.connect(_on_weapon_fired)
	combat.target_damaged.connect(_on_target_damaged)
	heat_changed.connect(pedestrians.react_to_wanted)


func _physics_process(delta: float) -> void:
	_time_since_crime += delta
	var police_has_sight := false
	for responder in responders:
		if _responder_has_sight(responder):
			police_has_sight = true
			last_witnessed_position = player.global_position
			break
	if heat > 0.0 and _time_since_crime > 7.0 and not police_has_sight:
		heat = maxf(heat - 9.0 * delta, 0.0)
	searching = heat > 0.0 and not police_has_sight
	search_radius = clampf(32.0 + level * 18.0 + minf(_time_since_crime, 20.0) * 1.5, 32.0, 115.0) if searching else 0.0
	_update_level()
	_sync_roadblock()


func add_heat(amount: float, witnessed_position: Vector3) -> void:
	heat = clampf(heat + amount, 0.0, 500.0)
	last_witnessed_position = witnessed_position
	_time_since_crime = 0.0
	_update_level()


func clear_heat() -> void:
	heat = 0.0
	_update_level()
	searching = false
	search_radius = 0.0
	_sync_roadblock()


func serialize() -> Dictionary:
	return {"heat": heat, "last_witnessed": [last_witnessed_position.x, last_witnessed_position.y, last_witnessed_position.z]}


func apply_save(data: Dictionary) -> void:
	heat = clampf(float(data.get("heat", 0.0)), 0.0, 500.0)
	var position_data: Array = data.get("last_witnessed", []) as Array
	if position_data.size() == 3:
		last_witnessed_position = Vector3(float(position_data[0]), float(position_data[1]), float(position_data[2]))
	_update_level()


func _on_weapon_fired(origin: Vector3) -> void:
	var witnessed := false
	for agent in pedestrians.get_active_agents():
		if not agent.hostile and agent.global_position.distance_to(origin) < 32.0:
			witnessed = true
			break
	if witnessed:
		add_heat(70.0, origin)


func _on_target_damaged(target: Object) -> void:
	if not target is PedestrianAgent:
		return
	var agent := target as PedestrianAgent
	if agent.is_in_group("police"):
		add_heat(180.0, agent.global_position)
	elif not agent.hostile:
		add_heat(120.0, agent.global_position)


func _update_level() -> void:
	level = ceili(heat / 100.0) if heat > 0.0 else 0
	if level != _last_level:
		_last_level = level
		_sync_responders()
	heat_changed.emit(level, heat)


func _sync_responders() -> void:
	pedestrians.prune_invalid_agents()
	for index in range(responders.size() - 1, -1, -1):
		if not is_instance_valid(responders[index]):
			responders.remove_at(index)
	var desired := mini(level, 3)
	while responders.size() < desired:
		_spawn_responder(responders.size())
	while responders.size() > desired:
		var responder: PedestrianAgent = responders.pop_back() as PedestrianAgent
		pedestrians.agents.erase(responder)
		if is_instance_valid(responder):
			responder.queue_free()


func _spawn_responder(index: int) -> void:
	var spawn_points: Array[Vector3] = [Vector3(-36.5, 0.3, -78), Vector3(29.8, 0.3, 76), Vector3(-58.5, 0.3, 68)]
	var spawn: Vector3 = spawn_points[index % spawn_points.size()]
	var responder := PedestrianAgent.new()
	var patrol_route: Array[Vector3] = [spawn, spawn + Vector3(0, 0, 8)]
	responder.configure(20 + index, true, player, patrol_route)
	world_root.add_child(responder)
	responder.name = "MeridianPoliceResponder"
	responder.add_to_group("police")
	responder.set_role_color(Color("244f8f"))
	responder.alerted = true
	responders.append(responder)
	pedestrians.agents.append(responder)


func _responder_has_sight(responder: PedestrianAgent) -> bool:
	if not is_instance_valid(responder) or not responder.active or not is_instance_valid(player):
		return false
	if responder.global_position.distance_to(player.global_position) >= 30.0:
		return false
	var origin := responder.global_position + Vector3.UP * 1.35
	var target := player.global_position + Vector3.UP
	var query := PhysicsRayQueryParameters3D.create(origin, target, 1)
	query.collide_with_areas = false
	return responder.get_world_3d().direct_space_state.intersect_ray(query).is_empty()


func search_feedback() -> String:
	if level <= 0:
		return "CLEAR"
	if searching:
		return "SEARCH ZONE %.0fm" % search_radius
	return "POLICE HAVE SIGHT"


func _sync_roadblock() -> void:
	roadblock_active = level >= 2
	if not roadblock_active:
		if is_instance_valid(_roadblock_visual):
			_roadblock_visual.visible = false
		return
	roadblock_position = last_witnessed_position + Vector3(0.0, 0.15, 14.0)
	if not is_instance_valid(_roadblock_visual):
		_build_roadblock_visual()
	_roadblock_visual.global_position = roadblock_position
	_roadblock_visual.visible = true


func _build_roadblock_visual() -> void:
	_roadblock_visual = Node3D.new()
	_roadblock_visual.name = "PoliceRoadblockTelegraph"
	world_root.add_child(_roadblock_visual)
	for x in [-2.0, 0.0, 2.0]:
		var barrier := MeshInstance3D.new()
		var box := BoxMesh.new()
		box.size = Vector3(1.65, 0.75, 0.22)
		var material := StandardMaterial3D.new()
		material.albedo_color = Color("f1c94f")
		material.emission_enabled = true
		material.emission = Color("ff6a4a")
		material.emission_energy_multiplier = 1.8
		box.material = material
		barrier.mesh = box
		barrier.position = Vector3(x, 0.38, 0.0)
		_roadblock_visual.add_child(barrier)
