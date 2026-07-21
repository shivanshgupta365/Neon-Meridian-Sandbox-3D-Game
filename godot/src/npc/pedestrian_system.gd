class_name PedestrianSystem
extends Node

var agents: Array[PedestrianAgent] = []
var world_root: Node3D
var player: RookController
var time_provider: Callable


func setup(root_value: Node3D, player_value: RookController) -> void:
	world_root = root_value
	player = player_value
	_spawn_benchmark_population()


func get_active_agents() -> Array[PedestrianAgent]:
	prune_invalid_agents()
	var result: Array[PedestrianAgent] = []
	for agent in agents:
		if is_instance_valid(agent) and agent.active:
			result.append(agent)
	return result


func hostile_count() -> int:
	prune_invalid_agents()
	var count := 0
	for agent in agents:
		if is_instance_valid(agent) and agent.active and agent.hostile:
			count += 1
	return count


func broadcast_gunshot(origin: Vector3) -> void:
	prune_invalid_agents()
	for agent in agents:
		if is_instance_valid(agent) and agent.active:
			agent.hear_gunshot(origin)


func set_time_provider(provider: Callable) -> void:
	time_provider = provider


func _physics_process(_delta: float) -> void:
	if not time_provider.is_valid():
		return
	var minutes: Variant = time_provider.call()
	if not (minutes is float or minutes is int):
		return
	for agent in get_active_agents():
		agent.set_schedule_for_minutes(float(minutes))


func react_to_wanted(level: int, _heat := 0.0) -> void:
	for agent in get_active_agents():
		if agent.is_in_group("police"):
			agent.alerted = level > 0
		elif not agent.hostile and level > 0:
			agent.panic_time = maxf(agent.panic_time, 3.0 + level)


func prune_invalid_agents() -> void:
	for index in range(agents.size() - 1, -1, -1):
		if not is_instance_valid(agents[index]):
			agents.remove_at(index)


func _spawn_benchmark_population() -> void:
	var routes: Array[Array] = [
		[Vector3(-58.5, 0.25, -82), Vector3(-58.5, 0.25, 78)],
		[Vector3(-36.5, 0.25, 76), Vector3(-36.5, 0.25, -76)],
		[Vector3(7.5, 0.25, -82), Vector3(7.5, 0.25, 76)],
		[Vector3(29.8, 0.25, 78), Vector3(29.8, 0.25, -76)],
		[Vector3(-32, 0.25, -2.5), Vector3(76, 0.25, -2.5)],
		[Vector3(76, 0.25, 18.5), Vector3(-32, 0.25, 18.5)],
	]
	for index in range(8):
		var route_source: Array = routes[index % routes.size()]
		var route: Array[Vector3] = [route_source[0] as Vector3, route_source[1] as Vector3]
		if index >= routes.size():
			route.reverse()
		_spawn_agent(index, false, route)

	_spawn_agent(8, true, [Vector3(37.0, 0.25, -42.0), Vector3(37.0, 0.25, -8.0)])
	_spawn_agent(9, true, [Vector3(69.0, 0.25, -8.0), Vector3(69.0, 0.25, -42.0)])


func _spawn_agent(profile_index: int, hostile: bool, route: Array[Vector3]) -> void:
	var agent := PedestrianAgent.new()
	agent.configure(profile_index, hostile, player, route)
	world_root.add_child(agent)
	agents.append(agent)
