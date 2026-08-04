extends SceneTree

var failures := 0


func _initialize() -> void:
	call_deferred("_run")


func _run() -> void:
	var scene := load("res://main.tscn") as PackedScene
	var game := scene.instantiate()
	root.add_child(game)
	await physics_frame
	await physics_frame

	_assert(game.missions.stage == 0, "Campaign starts at Blackout Arrival")
	_assert(game.map_system.minimap != null and game.map_system.full_map != null, "Minimap and full map are initialized")
	_assert(game.map_system.layer > game.hud.layer, "Full map renders above the gameplay HUD")
	_assert(game.interactions.nearest_interaction().is_empty(), "No remote interaction activates")

	game.player.global_position = MissionSystem.CLUB_ENTRANCE
	await physics_frame
	_assert(game.missions.stage == 1, "Club arrival advances to courier pickup")
	game.player.global_position = WorldInteractionSystem.SHOP_POSITION
	game.interactions.interact_nearest()
	_assert(game.missions.stage == 2, "Night Market interaction acquires courier case")

	game._enter_vehicle(game.vehicle)
	await physics_frame
	_assert(game.missions.stage == 3, "Entering a vehicle starts the delivery route")
	game.vehicle.freeze = true
	for checkpoint in MissionSystem.CHECKPOINTS:
		game.vehicle.global_position = checkpoint
		await physics_frame
	_assert(game.missions.stage == 4, "Three ordered checkpoints start Viper's Toll")

	var hostile_agents: Array = game.pedestrians.get_active_agents().filter(func(agent: PedestrianAgent) -> bool: return agent.hostile)
	_assert(hostile_agents.size() == 2, "Vertical slice exposes two hostile mission targets")
	(hostile_agents[0] as PedestrianAgent).apply_damage(200.0)
	(hostile_agents[1] as PedestrianAgent).apply_damage(200.0)
	_assert(game.missions.stage == 5, "Defeating two Vipers starts Clean Exit")
	_assert(game.wanted.level >= 1 and not game.wanted.responders.is_empty(), "Story crime creates wanted heat and police response")
	game.wanted.clear_heat()
	await physics_frame
	_assert(game.missions.stage == 6, "Losing wanted heat completes the four-mission slice")

	game.map_system.set_map_open(true)
	_assert(game.map_system.map_open and paused, "Opening the full map pauses simulation")
	game.map_system.set_map_open(false)
	_assert(not game.map_system.map_open and not paused, "Closing the full map resumes simulation")

	game._exit_vehicle()
	game.player.global_position = Vector3(12, 0.3, -17)
	game.combat.magazine = 7
	game.interactions.money = 875
	var snapshot: Dictionary = game.save_system.snapshot()
	game.player.global_position = Vector3.ZERO
	game.combat.magazine = 1
	game.interactions.money = 0
	game.missions.stage = 0
	_assert(game.save_system.apply_snapshot(snapshot), "SaveGameV1 snapshot loads")
	_assert(game.player.global_position.distance_to(Vector3(12, 0.3, -17)) < 0.01, "Save restores player position")
	_assert(game.combat.magazine == 7 and game.interactions.money == 875, "Save restores inventory and economy without duplicate rewards")
	_assert(game.missions.stage == 6, "Save restores campaign progress")

	game.queue_free()
	await process_frame
	if failures == 0:
		print("PASS: four-mission vertical slice, map, wanted system, and save state")
	quit(failures)


func _assert(condition: bool, message: String) -> void:
	if condition:
		print("PASS: ", message)
	else:
		failures += 1
		push_error("FAIL: " + message)
