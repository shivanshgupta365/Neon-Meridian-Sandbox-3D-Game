extends SceneTree

var failures := 0
var world: Node3D


func _initialize() -> void:
	call_deferred("_run")


func _run() -> void:
	world = Node3D.new()
	root.add_child(world)

	for direction in [Vector3.FORWARD, Vector3.BACK, Vector3.LEFT, Vector3.RIGHT]:
		await _test_cardinal_route(direction)
	await _test_route_reversal()

	world.queue_free()
	await process_frame
	if failures == 0:
		print("PASS: pedestrian visuals face their movement direction")
	quit(failures)


func _test_cardinal_route(direction: Vector3) -> void:
	var agent := _spawn_agent(direction)
	_assert_alignment(agent, direction, "Initial route facing %s" % direction)
	await physics_frame
	await physics_frame
	_assert_velocity_alignment(agent, "Moving route facing %s" % direction)
	agent.queue_free()
	await process_frame


func _test_route_reversal() -> void:
	var agent := _spawn_agent(Vector3.RIGHT)
	for _frame in range(18):
		await physics_frame

	var reversal_target := agent.global_position + Vector3.LEFT * 20.0
	agent.waypoints = [reversal_target]
	agent.waypoint_index = 0
	var minimum_alignment := 1.0
	var saw_forward_motion := false
	var saw_reverse_motion := false
	for _frame in range(40):
		await physics_frame
		var movement := Vector3(agent.velocity.x, 0.0, agent.velocity.z)
		if movement.length_squared() <= 0.0001:
			continue
		var forward := AxisConventions.planar_forward(agent.global_transform.basis)
		minimum_alignment = minf(minimum_alignment, forward.dot(movement.normalized()))
		saw_forward_motion = saw_forward_motion or movement.x > 0.01
		saw_reverse_motion = saw_reverse_motion or movement.x < -0.01

	_assert_true(saw_forward_motion and saw_reverse_motion, "Route reversal crosses both movement directions")
	_assert_true(minimum_alignment > 0.999, "Visual follows actual velocity throughout reversal alignment=%.4f" % minimum_alignment)
	agent.queue_free()
	await process_frame


func _spawn_agent(direction: Vector3) -> PedestrianAgent:
	var route: Array[Vector3] = [Vector3.ZERO, direction * 20.0]
	var agent := PedestrianAgent.new()
	agent.configure(0, false, null, route)
	agent._gravity = 0.0
	world.add_child(agent)
	return agent


func _assert_velocity_alignment(agent: PedestrianAgent, message: String) -> void:
	var movement := Vector3(agent.velocity.x, 0.0, agent.velocity.z)
	_assert_true(movement.length_squared() > 0.0001, message + " has planar movement")
	if movement.length_squared() > 0.0001:
		_assert_alignment(agent, movement.normalized(), message)


func _assert_alignment(agent: PedestrianAgent, expected: Vector3, message: String) -> void:
	var forward := AxisConventions.planar_forward(agent.global_transform.basis)
	_assert_true(forward.dot(expected.normalized()) > 0.999, message + " actual=%s expected=%s" % [forward, expected])


func _assert_true(condition: bool, message: String) -> void:
	if condition:
		print("PASS: ", message)
	else:
		failures += 1
		push_error("FAIL: " + message)
