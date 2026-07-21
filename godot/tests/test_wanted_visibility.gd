extends SceneTree

var failures := 0
var world: Node3D
var player: RookController
var pedestrians: PedestrianSystem
var wanted: WantedSystem


func _initialize() -> void:
	call_deferred("_run")


func _run() -> void:
	world = Node3D.new()
	player = RookController.new()
	pedestrians = PedestrianSystem.new()
	wanted = WantedSystem.new()
	root.add_child(world)
	world.add_child(player)
	world.add_child(pedestrians)
	world.add_child(wanted)
	player.global_position = Vector3(-10.0, 0.3, 0.0)
	player.set_physics_process(false)
	wanted.world_root = world
	wanted.player = player
	wanted.pedestrians = pedestrians
	wanted.set_physics_process(false)

	var responder := _spawn_responder(Vector3(10.0, 0.3, 0.0))
	var obstruction := _spawn_obstruction()
	await physics_frame
	_assert_true(not wanted._responder_has_sight(responder), "Nearby police behind a solid obstacle cannot maintain sight")

	obstruction.queue_free()
	await physics_frame
	_assert_true(wanted._responder_has_sight(responder), "Nearby police maintain sight when the obstacle is removed")

	wanted.add_heat(100.0, player.global_position)
	var tracked_responder := wanted.responders[0]
	tracked_responder.queue_free()
	await process_frame
	wanted._sync_responders()
	_assert_true(wanted.responders.size() == 1 and is_instance_valid(wanted.responders[0]), "Wanted level replaces a freed responder")
	_assert_true(pedestrians.agents.size() == 1, "Pedestrian registry removes freed responders before replacement")

	world.queue_free()
	await process_frame
	if failures == 0:
		print("PASS: wanted visibility and responder lifecycle")
	quit(failures)


func _spawn_responder(position: Vector3) -> PedestrianAgent:
	var responder := PedestrianAgent.new()
	responder.configure(30, false, player, [])
	responder._gravity = 0.0
	world.add_child(responder)
	responder.global_position = position
	wanted.responders.append(responder)
	pedestrians.agents.append(responder)
	return responder


func _spawn_obstruction() -> StaticBody3D:
	var obstruction := StaticBody3D.new()
	obstruction.set_collision_layer_value(1, true)
	var shape_node := CollisionShape3D.new()
	var shape := BoxShape3D.new()
	shape.size = Vector3(0.5, 4.0, 4.0)
	shape_node.shape = shape
	obstruction.add_child(shape_node)
	obstruction.position = Vector3(0.0, 2.0, 0.0)
	world.add_child(obstruction)
	return obstruction


func _assert_true(condition: bool, message: String) -> void:
	if condition:
		print("PASS: ", message)
	else:
		failures += 1
		push_error("FAIL: " + message)
