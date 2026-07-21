class_name TrafficSystem
extends Node

const ENTERABLE_VEHICLE_GROUP := &"enterable_vehicle"
const SPAWN_OCCUPANCY_RADIUS := 6.0
const RECOVERY_HEIGHT := 0.0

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
	graph.clear()
	_build_benchmark_graph()
	_spawn_initial_traffic()


func _physics_process(delta: float) -> void:
	# Snapshot group membership once: obstacle checks run for every active trip.
	var enterable_vehicles := get_enterable_vehicles()
	for index in range(trips.size() - 1, -1, -1):
		var trip := trips[index]
		if not is_instance_valid(trip.car) or not trip.car.traffic_controlled:
			trips.remove_at(index)
			continue
		_update_trip(trip, delta, enterable_vehicles)


func get_vehicles() -> Array[ArcadeVehicle]:
	var vehicles: Array[ArcadeVehicle] = []
	for trip in trips:
		if is_instance_valid(trip.car):
			vehicles.append(trip.car)
	return vehicles


func get_enterable_vehicles() -> Array[ArcadeVehicle]:
	var vehicles: Array[ArcadeVehicle] = []
	if not is_instance_valid(world_root):
		return vehicles
	for node in world_root.get_tree().get_nodes_in_group(ENTERABLE_VEHICLE_GROUP):
		var car := node as ArcadeVehicle
		if is_instance_valid(car):
			vehicles.append(car)
	return vehicles


func register_enterable_vehicle(car: ArcadeVehicle) -> void:
	if is_instance_valid(car) and not car.is_in_group(ENTERABLE_VEHICLE_GROUP):
		car.add_to_group(ENTERABLE_VEHICLE_GROUP)


func release_vehicle(car: ArcadeVehicle) -> void:
	register_enterable_vehicle(car)
	for trip in trips.duplicate():
		if trip.car == car:
			trips.erase(trip)
			break
	car.set_traffic_controlled(false)


func _update_trip(trip: TrafficTrip, delta: float, enterable_vehicles: Array[ArcadeVehicle] = []) -> void:
	if trip.path.is_empty() or trip.path_index >= trip.path.size():
		if not _respawn_trip(trip):
			_hold_trip(trip)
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
	var obstacle_distance := _obstacle_distance(trip, enterable_vehicles)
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
		_recover_trip(trip)


func _obstacle_distance(trip: TrafficTrip, enterable_vehicles: Array[ArcadeVehicle] = []) -> float:
	var car := trip.car
	var forward := AxisConventions.planar_forward(car.global_transform.basis)
	var nearest := 999.0
	if is_instance_valid(player) and player.visible:
		var to_player := player.global_position - car.global_position
		to_player.y = 0.0
		var player_distance := to_player.length()
		if player_distance < 10.0 and player_distance > 0.01 and to_player.normalized().dot(forward) > 0.72:
			nearest = player_distance
	if is_instance_valid(pedestrians):
		for pedestrian in pedestrians.get_active_agents():
			var to_pedestrian := pedestrian.global_position - car.global_position
			to_pedestrian.y = 0.0
			var pedestrian_distance := to_pedestrian.length()
			if pedestrian_distance < 9.0 and pedestrian_distance > 0.01 and to_pedestrian.normalized().dot(forward) > 0.72:
				nearest = minf(nearest, pedestrian_distance)
	var vehicles := enterable_vehicles if not enterable_vehicles.is_empty() else get_enterable_vehicles()
	for other_car in vehicles:
		if other_car == car:
			continue
		var to_other := other_car.global_position - car.global_position
		to_other.y = 0.0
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
	if path.size() < 2 or not is_instance_valid(world_root):
		return
	var spawn_position := graph.position_of(start_id)
	if _spawn_position_occupied(spawn_position):
		return
	var car := ArcadeVehicle.new()
	car.name = "Traffic_%s" % start_id
	car.vehicle_id = "traffic_%s" % start_id
	car.position = spawn_position + Vector3.UP * RECOVERY_HEIGHT
	world_root.add_child(car)
	register_enterable_vehicle(car)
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


func _respawn_trip(trip: TrafficTrip) -> bool:
	if graph.spawn_nodes.is_empty() or graph.exit_nodes.is_empty():
		return false
	var start_count := graph.spawn_nodes.size()
	var exit_count := graph.exit_nodes.size()
	var start_offset := _rng.randi_range(0, start_count - 1)
	var exit_offset := _rng.randi_range(0, exit_count - 1)
	for start_step in range(start_count):
		var start_id := graph.spawn_nodes[(start_offset + start_step) % start_count]
		var spawn_position := graph.position_of(start_id)
		if _spawn_position_occupied(spawn_position, trip.car):
			continue
		for exit_step in range(exit_count):
			var destination_id := graph.exit_nodes[(exit_offset + exit_step) % exit_count]
			var path := graph.shortest_path(start_id, destination_id)
			if path.size() < 2:
				continue
			trip.path = path
			trip.path_index = 1
			trip.car.global_position = spawn_position + Vector3.UP * RECOVERY_HEIGHT
			trip.car.linear_velocity = Vector3.ZERO
			trip.car.angular_velocity = Vector3.ZERO
			trip.car.sleeping = false
			trip.car.rotation.y = _path_yaw(path, 0)
			trip.last_position = trip.car.global_position
			trip.stuck_time = 0.0
			return true
	return false


func _recover_trip(trip: TrafficTrip) -> void:
	var recovery_index := mini(trip.path_index + 1, trip.path.size() - 1)
	if recovery_index >= trip.path.size() - 1:
		if not _respawn_trip(trip):
			_hold_trip(trip)
		return
	var recovery_position := graph.position_of(trip.path[recovery_index])
	if _spawn_position_occupied(recovery_position, trip.car):
		if not _respawn_trip(trip):
			_hold_trip(trip)
		return
	trip.path_index = recovery_index
	trip.car.global_position = recovery_position + Vector3.UP * RECOVERY_HEIGHT
	trip.car.linear_velocity = Vector3.ZERO
	trip.car.angular_velocity = Vector3.ZERO
	trip.car.sleeping = false
	trip.car.rotation.y = _path_yaw(trip.path, recovery_index)
	trip.last_position = trip.car.global_position
	trip.stuck_time = 0.0


func _hold_trip(trip: TrafficTrip) -> void:
	trip.car.set_ai_input(0.0, 0.0)
	trip.car.linear_velocity = Vector3.ZERO
	trip.car.angular_velocity = Vector3.ZERO
	trip.last_position = trip.car.global_position
	trip.stuck_time = 0.0


func _spawn_position_occupied(position: Vector3, ignored_car: ArcadeVehicle = null) -> bool:
	for car in get_enterable_vehicles():
		if car == ignored_car:
			continue
		var offset := car.global_position - position
		offset.y = 0.0
		if offset.length() < SPAWN_OCCUPANCY_RADIUS:
			return true
	if is_instance_valid(player):
		var player_offset := player.global_position - position
		player_offset.y = 0.0
		if player_offset.length() < SPAWN_OCCUPANCY_RADIUS:
			return true
	if is_instance_valid(pedestrians):
		for pedestrian in pedestrians.get_active_agents():
			var pedestrian_offset := pedestrian.global_position - position
			pedestrian_offset.y = 0.0
			if pedestrian_offset.length() < SPAWN_OCCUPANCY_RADIUS:
				return true
	return false


func _path_yaw(path: PackedStringArray, index: int) -> float:
	if path.is_empty():
		return 0.0
	var from_index := clampi(index, 0, path.size() - 1)
	var to_index := mini(from_index + 1, path.size() - 1)
	if to_index == from_index:
		from_index = maxi(from_index - 1, 0)
	return AxisConventions.yaw_for_forward(graph.position_of(path[to_index]) - graph.position_of(path[from_index]))


func _build_benchmark_graph() -> void:
	# Keep vehicle centers clear of the collision-backed curb edges at the intersections.
	_add_corridor(&"ocean_n", [Vector3(-44.8, 0, 96), Vector3(-44.8, 0, 14), Vector3(-44.8, 0, 2), Vector3(-44.8, 0, -96)], true)
	_add_corridor(&"ocean_s", [Vector3(-51.2, 0, -96), Vector3(-51.2, 0, 2), Vector3(-51.2, 0, 14), Vector3(-51.2, 0, 96)], true)
	_add_corridor(&"meridian_n", [Vector3(21.2, 0, 96), Vector3(21.2, 0, 14), Vector3(21.2, 0, 2), Vector3(21.2, 0, -96)], true)
	_add_corridor(&"meridian_s", [Vector3(14.8, 0, -96), Vector3(14.8, 0, 2), Vector3(14.8, 0, 14), Vector3(14.8, 0, 96)], true)
	_add_corridor(&"east", [Vector3(-96, 0, 11.2), Vector3(-54, 0, 11.2), Vector3(-42, 0, 11.2), Vector3(5, 0, 11.2), Vector3(23, 0, 11.2), Vector3(96, 0, 11.2)], true)
	_add_corridor(&"west", [Vector3(96, 0, 4.8), Vector3(24, 0, 4.8), Vector3(12, 0, 4.8), Vector3(-42, 0, 4.8), Vector3(-54, 0, 4.8), Vector3(-96, 0, 4.8)], true)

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
