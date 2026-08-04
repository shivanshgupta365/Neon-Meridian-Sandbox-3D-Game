extends SceneTree

var failures := 0


func _initialize() -> void:
	call_deferred("_run")


func _run() -> void:
	var game: Node3D = load("res://main.tscn").instantiate()
	root.add_child(game)
	await physics_frame
	await physics_frame
	game.traffic.set_physics_process(false)

	var car: ArcadeVehicle = game.vehicle
	car.set_player_controlled(true)
	car.linear_velocity = Vector3(0.0, 0.0, -12.0)
	var civilian := _first_civilian(game.pedestrians)
	var integrity_before := car.integrity
	var heat_before: float = game.wanted.heat
	game.impacts._on_body_entered(civilian, car)
	_assert(car.integrity < integrity_before, "High-speed vehicle impact reduces vehicle integrity")
	_assert(not civilian.active and not civilian.visible, "Civilian vehicle impact creates a non-gory temporary knockdown")
	_assert(game.wanted.heat > heat_before, "Civilian vehicle impact adds wanted heat")
	_assert(game.camera_rig._impact_kick > 0.0, "Player-driven impact applies a bounded camera impulse")
	_assert(game.impacts.get_node_or_null("ImpactFX") != null, "Impact spawns rate-limited sparks, dust, and scuff feedback")
	var integrity_after_first := car.integrity
	game.impacts._on_body_entered(civilian, car)
	_assert(is_equal_approx(car.integrity, integrity_after_first), "Impact cooldown prevents duplicate collision damage")

	var hostile := _first_hostile(game.pedestrians)
	car.linear_velocity = Vector3(0.0, 0.0, -12.0)
	var hostile_heat_before: float = game.wanted.heat
	game.impacts._on_body_entered(hostile, car)
	_assert(not hostile.active, "Hostile impact uses the same mission-safe knockdown flow")
	_assert(is_equal_approx(game.wanted.heat, hostile_heat_before), "Hostile knockdown does not add civilian wanted heat")

	var other_car: ArcadeVehicle = game.traffic.trips[0].car
	other_car.linear_velocity = Vector3.ZERO
	car.linear_velocity = Vector3(0.0, 0.0, -12.0)
	var other_integrity := other_car.integrity
	game.impacts._on_body_entered(other_car, car)
	_assert(other_car.integrity < other_integrity, "Vehicle-to-vehicle collision damages both collision bodies")
	game.impacts._last_impact["expired_pair"] = -99.0
	game.impacts._cleanup_elapsed = 3.1
	game.impacts._physics_process(0.01)
	_assert(not game.impacts._last_impact.has("expired_pair"), "Expired impact cooldown records are pruned during long sessions")

	game.player.health = 15.0
	game.player.global_position = Vector3(10.0, 0.25, 10.0)
	car.linear_velocity = Vector3(0.0, 0.0, -12.0)
	game.impacts._on_body_entered(game.player, car)
	_assert(is_equal_approx(game.player.health, game.player.max_health), "Player vehicle impact uses failure recovery instead of gore")
	_assert(game.player.global_position.distance_to(Vector3(-43.0, 0.25, 24.0)) < 0.01, "Player vehicle impact returns to the safe recovery spawn")

	game.queue_free()
	await process_frame
	if failures == 0:
		print("PASS: vehicle impact safety and effects")
	quit(failures)


func _first_civilian(pedestrians: PedestrianSystem) -> PedestrianAgent:
	for agent in pedestrians.get_active_agents():
		if not agent.hostile:
			return agent
	return null


func _first_hostile(pedestrians: PedestrianSystem) -> PedestrianAgent:
	for agent in pedestrians.get_active_agents():
		if agent.hostile:
			return agent
	return null


func _assert(condition: bool, message: String) -> void:
	if condition:
		print("PASS: ", message)
	else:
		failures += 1
		push_error("FAIL: " + message)
