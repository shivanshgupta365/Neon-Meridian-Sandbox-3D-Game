class_name TrafficSystem
extends Node

class TrafficTrip extends RefCounted:
	var car: ArcadeVehicle
	var path: PackedStringArray
	var path_index := 1
	var cruise_speed := 12.0
	var stuck_time := 0.0
	var last_position := Vector3.ZERO


var graph := LaneGraph.new()
var trips: Array[TrafficTrip] = []
var player: RookController
var pedestrians: PedestrianSystem
var world_root: Node3D
var _rng := RandomNumberGenerator.new()


func setup(root_value: Node3D, player_value: RookController, pedestrian_value: PedestrianSystem = null) -> void:
	world_root = root_value
	player = player_value
	pedestrians = pedestrian_value
	_rng.seed = 19870921
	_build_benchmark_graph()
	_spawn_initial_traffic()


func _physics_process(delta: float) -> void:
	for trip in trips.duplicate():
		if not is_instance_valid(trip.car) or not trip.car.traffic_controlled:
			trips.erase(trip)
			continue
		_update_trip(trip, delta)


func get_vehicles() -> Array[ArcadeVehicle]:
	var vehicles: Array[ArcadeVehicle] = []
	for trip in trips:
		if is_instance_valid(trip.car):
			vehicles.append(trip.car)
	return vehicles


func release_vehicle(car: ArcadeVehicle) -> void:
	for trip in trips.duplicate():
		if trip.car == car:
			trips.erase(trip)
			break
	car.set_traffic_controlled(false)


func _update_trip(trip: TrafficTrip, delta: float) -> void:
	if trip.path.is_empty() or trip.path_index >= trip.path.size():
		_respawn_trip(trip)
		return
	var target := graph.position_of(trip.path[trip.path_index])
	var to_target := target - trip.car.global_position
	to_target.y = 0.0
	var distance := to_target.length()
	if distance < 3.2:
		trip.path_index += 1
		if trip.path_index >= trip.path.size():
			_respawn_trip(trip)
		return
	var direction := to_target.normalized()
	var forward := AxisConventions.planar_forward(trip.car.global_transform.basis)
	var signed_angle := atan2(forward.cross(direction).y, forward.dot(direction))
	var steer_left := clampf(signed_angle * 1.85, -1.0, 1.0)
	var turn_slowdown := lerpf(1.0, 0.38, clampf(absf(signed_angle) / 1.3, 0.0, 1.0))
	var desired_speed := trip.cruise_speed * turn_slowdown
	var obstacle_distance := _obstacle_distance(trip)
	if obstacle_distance < 5.0:
		desired_speed = 0.0
	elif obstacle_distance < 11.0:
		desired_speed = minf(desired_speed, maxf(1.5, obstacle_distance - 4.5))
	var speed := trip.car.forward_speed()
	var throttle := 0.72
	if speed > desired_speed + 0.7:
		throttle = -0.85
	elif desired_speed <= 0.05:
		throttle = -1.0 if speed > 0.5 else 0.0
	trip.car.set_ai_input(throttle, steer_left)

	var moved := trip.car.global_position.distance_to(trip.last_position)
	if moved < 0.05 and desired_speed > 2.0:
		trip.stuck_time += delta
	else:
		trip.stuck_time = maxf(trip.stuck_time - delta * 2.0, 0.0)
	trip.last_position = trip.car.global_position
	if trip.stuck_time > 6.0:
		trip.car.global_position = target + Vector3.UP * 0.8
		trip.car.linear_velocity = Vector3.ZERO
		trip.car.angular_velocity = Vector3.ZERO
		trip.path_index = mini(trip.path_index + 1, trip.path.size() - 1)
		trip.stuck_time = 0.0


func _obstacle_distance(trip: TrafficTrip) -> float:
	var car := trip.car
	var forward := AxisConventions.planar_forward(car.global_transform.basis)
	var nearest := 999.0
	if is_instance_valid(player) and player.visible:
		var to_player := player.global_position - car.global_position
		var player_distance := to_player.length()
		if player_distance < 10.0 and player_distance > 0.01 and to_player.normalized().dot(forward) > 0.72:
			nearest = player_distance
	if is_instance_valid(pedestrians):
		for pedestrian in pedestrians.get_active_agents():
			var to_pedestrian := pedestrian.global_position - car.global_position
			var pedestrian_distance := to_pedestrian.length()
			if pedestrian_distance < 9.0 and pedestrian_distance > 0.01 and to_pedestrian.normalized().dot(forward) > 0.72:
				nearest = minf(nearest, pedestrian_distance)
	for other_trip in trips:
		if other_trip == trip or not is_instance_valid(other_trip.car):
			continue
		var to_other := other_trip.car.global_position - car.global_position
		var distance := to_other.length()
		if distance < 14.0 and distance > 0.01 and to_other.normalized().dot(forward) > 0.76:
			nearest = minf(nearest, distance)
	return nearest


func _spawn_initial_traffic() -> void:
	var starts: Array[StringName] = [&"ocean_n_spawn", &"meridian_s_spawn", &"east_spawn", &"west_spawn"]
	var destinations: Array[StringName] = [&"meridian_n_exit", &"ocean_s_exit", &"east_exit", &"west_exit"]
	var colors := [Color("f1c94f"), Color("20aeb4"), Color("f0ede4"), Color("416ad4")]
	for index in range(starts.size()):
		_spawn_trip(starts[index], destinations[index], colors[index], 10.0 + index * 0.7)


func _spawn_trip(start_id: StringName, destination_id: StringName, color: Color, cruise_speed: float) -> void:
	var path := graph.shortest_path(start_id, destination_id)
	if path.size() < 2:
		return
	var car := ArcadeVehicle.new()
	car.name = "Traffic_%s" % start_id
	car.position = graph.position_of(start_id) + Vector3.UP * 0.85
	world_root.add_child(car)
	car.set_body_color(color)
	car.set_traffic_controlled(true)
	var first_direction := graph.position_of(path[1]) - graph.position_of(path[0])
	car.rotation.y = AxisConventions.yaw_for_forward(first_direction)
	var trip := TrafficTrip.new()
	trip.car = car
	trip.path = path
	trip.cruise_speed = cruise_speed
	trip.last_position = car.global_position
	trips.append(trip)


func _respawn_trip(trip: TrafficTrip) -> void:
	var start_id := graph.spawn_nodes[_rng.randi_range(0, graph.spawn_nodes.size() - 1)]
	var destination_id := graph.exit_nodes[_rng.randi_range(0, graph.exit_nodes.size() - 1)]
	var path := graph.shortest_path(start_id, destination_id)
	var attempts := 0
	while path.size() < 2 and attempts < 8:
		destination_id = graph.exit_nodes[_rng.randi_range(0, graph.exit_nodes.size() - 1)]
		path = graph.shortest_path(start_id, destination_id)
		attempts += 1
	if path.size() < 2:
		return
	trip.path = path
	trip.path_index = 1
	trip.car.global_position = graph.position_of(start_id) + Vector3.UP * 0.85
	trip.car.linear_velocity = Vector3.ZERO
	trip.car.angular_velocity = Vector3.ZERO
	trip.car.rotation.y = AxisConventions.yaw_for_forward(graph.position_of(path[1]) - graph.position_of(path[0]))
	trip.last_position = trip.car.global_position


func _build_benchmark_graph() -> void:
	_add_corridor(&"ocean_n", [Vector3(-44.8, 0, 96), Vector3(-44.8, 0, 17), Vector3(-44.8, 0, -1), Vector3(-44.8, 0, -96)], true)
	_add_corridor(&"ocean_s", [Vector3(-51.2, 0, -96), Vector3(-51.2, 0, -1), Vector3(-51.2, 0, 17), Vector3(-51.2, 0, 96)], true)
	_add_corridor(&"meridian_n", [Vector3(21.2, 0, 96), Vector3(21.2, 0, 17), Vector3(21.2, 0, -1), Vector3(21.2, 0, -96)], true)
	_add_corridor(&"meridian_s", [Vector3(14.8, 0, -96), Vector3(14.8, 0, -1), Vector3(14.8, 0, 17), Vector3(14.8, 0, 96)], true)
	_add_corridor(&"east", [Vector3(-96, 0, 11.2), Vector3(-57, 0, 11.2), Vector3(-39, 0, 11.2), Vector3(7, 0, 11.2), Vector3(25, 0, 11.2), Vector3(96, 0, 11.2)], true)
	_add_corridor(&"west", [Vector3(96, 0, 4.8), Vector3(27, 0, 4.8), Vector3(9, 0, 4.8), Vector3(-39, 0, 4.8), Vector3(-57, 0, 4.8), Vector3(-96, 0, 4.8)], true)

	# Ocean Drive intersection turn connectors.
	graph.add_edge(&"ocean_n_1", &"east_2")
	graph.add_edge(&"ocean_n_1", &"west_4")
	graph.add_edge(&"ocean_s_1", &"west_4")
	graph.add_edge(&"ocean_s_1", &"east_2")
	graph.add_edge(&"east_1", &"ocean_n_2")
	graph.add_edge(&"east_1", &"ocean_s_2")
	graph.add_edge(&"west_3", &"ocean_n_2")
	graph.add_edge(&"west_3", &"ocean_s_2")

	# Meridian Avenue intersection turn connectors.
	graph.add_edge(&"meridian_n_1", &"east_4")
	graph.add_edge(&"meridian_n_1", &"west_2")
	graph.add_edge(&"meridian_s_1", &"west_2")
	graph.add_edge(&"meridian_s_1", &"east_4")
	graph.add_edge(&"east_3", &"meridian_n_2")
	graph.add_edge(&"east_3", &"meridian_s_2")
	graph.add_edge(&"west_1", &"meridian_n_2")
	graph.add_edge(&"west_1", &"meridian_s_2")


func _add_corridor(prefix: StringName, points: Array[Vector3], boundary_nodes: bool) -> void:
	for index in range(points.size()):
		var id := StringName("%s_%d" % [prefix, index])
		var is_spawn := boundary_nodes and index == 0
		var is_exit := boundary_nodes and index == points.size() - 1
		var named_id := id
		if is_spawn:
			named_id = StringName("%s_spawn" % prefix)
		elif is_exit:
			named_id = StringName("%s_exit" % prefix)
		graph.add_node(named_id, points[index], is_spawn, is_exit)
		if index > 0:
			var previous_id := StringName("%s_%d" % [prefix, index - 1])
			if index - 1 == 0:
				previous_id = StringName("%s_spawn" % prefix)
			graph.add_edge(previous_id, named_id)
