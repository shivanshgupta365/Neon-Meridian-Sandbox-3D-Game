class_name PedestrianSystem
extends Node

const FULL_SIMULATION_DISTANCE := 56.0
const REDUCED_SIMULATION_DISTANCE := 120.0
const LOW_FULL_SIMULATION_DISTANCE := 40.0
const LOW_REDUCED_SIMULATION_DISTANCE := 86.0

var agents: Array[PedestrianAgent] = []
var world_root: Node3D
var player: RookController
var time_provider: Callable
var simulation_anchor_provider: Callable
var low_simulation_budget := false
var full_simulation_distance := FULL_SIMULATION_DISTANCE
var reduced_simulation_distance := REDUCED_SIMULATION_DISTANCE
var _last_schedule_bucket := -1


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
	_last_schedule_bucket = -1


func set_simulation_anchor_provider(provider: Callable) -> void:
	simulation_anchor_provider = provider


func set_low_simulation_budget(enabled: bool) -> void:
	low_simulation_budget = enabled
	full_simulation_distance = LOW_FULL_SIMULATION_DISTANCE if enabled else FULL_SIMULATION_DISTANCE
	reduced_simulation_distance = LOW_REDUCED_SIMULATION_DISTANCE if enabled else REDUCED_SIMULATION_DISTANCE
	refresh_simulation_tiers()


func refresh_simulation_tiers() -> void:
	var anchor_position: Variant = _simulation_anchor_position()
	for agent in get_active_agents():
		agent.set_simulation_tier(_simulation_tier_for(agent, anchor_position))


func _physics_process(_delta: float) -> void:
	var active_agents := get_active_agents()
	var anchor_position: Variant = _simulation_anchor_position()
	for agent in active_agents:
		agent.set_simulation_tier(_simulation_tier_for(agent, anchor_position))
	_apply_schedule(active_agents)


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


func _simulation_anchor_position() -> Variant:
	if simulation_anchor_provider.is_valid():
		var anchor: Variant = simulation_anchor_provider.call()
		if anchor is Node3D and is_instance_valid(anchor):
			return (anchor as Node3D).global_position
		if anchor is Vector3:
			return anchor
	if is_instance_valid(player):
		return player.global_position
	return null


func _simulation_tier_for(agent: PedestrianAgent, anchor_position: Variant) -> PedestrianAgent.SimulationTier:
	if agent.hostile or not (anchor_position is Vector3):
		return PedestrianAgent.SimulationTier.FULL
	var offset := agent.global_position - (anchor_position as Vector3)
	offset.y = 0.0
	var distance_squared := offset.length_squared()
	if distance_squared <= full_simulation_distance * full_simulation_distance:
		return PedestrianAgent.SimulationTier.FULL
	if distance_squared <= reduced_simulation_distance * reduced_simulation_distance:
		return PedestrianAgent.SimulationTier.REDUCED
	return PedestrianAgent.SimulationTier.DORMANT


func _apply_schedule(active_agents: Array[PedestrianAgent]) -> void:
	if not time_provider.is_valid():
		return
	var minutes: Variant = time_provider.call()
	if not (minutes is float or minutes is int):
		return
	var schedule_bucket := _schedule_bucket(float(minutes))
	if schedule_bucket == _last_schedule_bucket:
		return
	_last_schedule_bucket = schedule_bucket
	for agent in active_agents:
		agent.set_schedule_for_minutes(float(minutes))


func _schedule_bucket(minutes: float) -> int:
	var hour := fposmod(minutes, 1440.0) / 60.0
	if hour >= 22.0 or hour < 6.0:
		return 0
	if hour >= 17.0:
		return 1
	return 2


func _spawn_benchmark_population() -> void:
	var routes: Array[Array] = [
		[Vector3(-58.5, 0.25, -82), Vector3(-58.5, 0.25, 78)],
		[Vector3(-36.5, 0.25, 76), Vector3(-36.5, 0.25, -76)],
		[Vector3(7.5, 0.25, -82), Vector3(7.5, 0.25, 76)],
		[Vector3(29.8, 0.25, 78), Vector3(29.8, 0.25, -76)],
		[Vector3(-32, 0.25, -2.5), Vector3(76, 0.25, -2.5)],
		[Vector3(76, 0.25, 18.5), Vector3(-32, 0.25, 18.5)],
		[Vector3(-60, 0.25, -34), Vector3(-60, 0.25, 34)],
		[Vector3(42, 0.25, -70), Vector3(42, 0.25, 70)],
		[Vector3(226, 0.25, 42), Vector3(268, 0.25, 42)],
		[Vector3(228, 0.25, -62), Vector3(278, 0.25, -62)],
		[Vector3(232, 0.25, 73), Vector3(278, 0.25, 73)],
		# Vice Bay has its own waterfront and market routes after transit arrival.
		[Vector3(-385, 0.25, -325), Vector3(-220, 0.25, -325)],
		[Vector3(-385, 0.25, -255), Vector3(-220, 0.25, -255)],
		[Vector3(-385, 0.25, -185), Vector3(-220, 0.25, -185)],
		[Vector3(-350, 0.25, -345), Vector3(-350, 0.25, -170)],
		[Vector3(-250, 0.25, -345), Vector3(-250, 0.25, -170)],
		# Ironworks keeps workers around the reservoir, depot, and transit plaza.
		[Vector3(520, 0.25, 28), Vector3(725, 0.25, 28)],
		[Vector3(520, 0.25, 105), Vector3(725, 0.25, 105)],
		[Vector3(520, 0.25, 182), Vector3(725, 0.25, 182)],
		[Vector3(560, 0.25, 5), Vector3(560, 0.25, 205)],
		[Vector3(680, 0.25, 5), Vector3(680, 0.25, 205)],
	]
	for index in range(32):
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
