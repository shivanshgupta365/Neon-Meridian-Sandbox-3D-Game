extends SceneTree

var failures := 0
var anchor_position := Vector3.ZERO
var world: Node3D


func _initialize() -> void:
	call_deferred("_run")


func _run() -> void:
	world = Node3D.new()
	root.add_child(world)
	var pedestrians := PedestrianSystem.new()
	world.add_child(pedestrians)
	pedestrians.set_physics_process(false)
	var near_civilian := _make_agent(false, Vector3(20.0, 0.0, 0.0))
	var reduced_civilian := _make_agent(false, Vector3(80.0, 0.0, 0.0))
	var distant_civilian := _make_agent(false, Vector3(150.0, 0.0, 0.0))
	var hostile := _make_agent(true, Vector3(180.0, 0.0, 0.0))
	world.add_child(near_civilian)
	near_civilian.set_physics_process(false)
	world.add_child(reduced_civilian)
	reduced_civilian.set_physics_process(false)
	world.add_child(distant_civilian)
	distant_civilian.set_physics_process(false)
	world.add_child(hostile)
	hostile.set_physics_process(false)
	pedestrians.agents.append(near_civilian)
	pedestrians.agents.append(reduced_civilian)
	pedestrians.agents.append(distant_civilian)
	pedestrians.agents.append(hostile)
	pedestrians.set_simulation_anchor_provider(_anchor_provider)
	pedestrians.refresh_simulation_tiers()

	_assert_true(near_civilian.simulation_tier == PedestrianAgent.SimulationTier.FULL, "Near civilian uses full simulation")
	_assert_true(near_civilian.get_collision_layer_value(2), "Near civilian keeps collision enabled")
	_assert_true(reduced_civilian.simulation_tier == PedestrianAgent.SimulationTier.REDUCED, "Mid-distance civilian uses reduced simulation")
	_assert_true(not reduced_civilian.get_collision_layer_value(2), "Reduced civilian releases collision work outside the near tier")
	distant_civilian.velocity = Vector3.ONE
	pedestrians.refresh_simulation_tiers()
	_assert_true(distant_civilian.simulation_tier == PedestrianAgent.SimulationTier.DORMANT, "Distant civilian uses dormant simulation")
	_assert_true(distant_civilian.velocity.is_zero_approx() and not distant_civilian.get_collision_layer_value(2), "Dormant civilian is stationary and non-colliding")
	_assert_true(hostile.simulation_tier == PedestrianAgent.SimulationTier.FULL and hostile.get_collision_layer_value(2), "Mission hostile remains fully simulated at any distance")

	anchor_position = distant_civilian.global_position
	pedestrians.refresh_simulation_tiers()
	_assert_true(distant_civilian.simulation_tier == PedestrianAgent.SimulationTier.FULL, "Anchor movement restores full simulation before nearby interaction")
	_assert_true(distant_civilian.get_collision_layer_value(2), "Returning to the near tier restores collision")

	var player := RookController.new()
	player.position = reduced_civilian.global_position
	world.add_child(player)
	player.set_physics_process(false)
	pedestrians.player = player
	pedestrians.set_simulation_anchor_provider(Callable())
	pedestrians.refresh_simulation_tiers()
	_assert_true(reduced_civilian.simulation_tier == PedestrianAgent.SimulationTier.FULL, "Player remains the default simulation anchor")
	pedestrians.set_simulation_anchor_provider(_anchor_provider)
	anchor_position = Vector3.ZERO
	pedestrians.set_low_simulation_budget(true)
	_assert_true(pedestrians.low_simulation_budget and pedestrians.full_simulation_distance == PedestrianSystem.LOW_FULL_SIMULATION_DISTANCE, "Low quality reduces pedestrian full-simulation radius")
	_assert_true(reduced_civilian.simulation_tier == PedestrianAgent.SimulationTier.REDUCED, "Low quality moves distant civilians into the reduced simulation tier")
	pedestrians.set_low_simulation_budget(false)
	_assert_true(not pedestrians.low_simulation_budget and pedestrians.full_simulation_distance == PedestrianSystem.FULL_SIMULATION_DISTANCE, "Standard quality restores pedestrian simulation radius")

	hostile.health = 4.0
	hostile.alerted = true
	hostile.panic_time = 3.0
	hostile.set_mission_resolved(true)
	hostile._physics_process(10.0)
	_assert_true(hostile.mission_resolved and not hostile.active and not hostile.visible, "Resolved hostile stays hidden and inactive")
	_assert_true(not hostile.get_collision_layer_value(2), "Resolved hostile remains non-colliding")
	hostile.set_mission_resolved(false)
	_assert_true(not hostile.mission_resolved and hostile.active and hostile.visible, "Unresolved mission hostile restores to active state")
	_assert_true(is_equal_approx(hostile.health, 100.0) and not hostile.alerted and is_zero_approx(hostile.panic_time), "Unresolved mission hostile restores clean combat state")
	_assert_true(hostile.get_collision_layer_value(2), "Unresolved mission hostile restores collision")

	world.queue_free()
	await process_frame
	if failures == 0:
		print("PASS: pedestrian simulation tiers and mission resolution")
		quit(0)
	else:
		push_error("FAIL: %d pedestrian tier assertions" % failures)
		quit(1)


func _make_agent(hostile: bool, position_value: Vector3) -> PedestrianAgent:
	var agent := PedestrianAgent.new()
	var route: Array[Vector3] = [position_value, position_value + Vector3.FORWARD]
	agent.configure(0, hostile, null, route)
	agent._gravity = 0.0
	return agent


func _anchor_provider() -> Vector3:
	return anchor_position


func _assert_true(condition: bool, message: String) -> void:
	if condition:
		print("PASS: ", message)
		return
	failures += 1
	push_error("FAIL: " + message)
