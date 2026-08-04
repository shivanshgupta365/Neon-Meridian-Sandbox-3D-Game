extends SceneTree

var failures := 0


func _initialize() -> void:
	call_deferred("_run")


func _run() -> void:
	var world := Node3D.new()
	var mission := MissionSystem.new()
	var pedestrians := PedestrianSystem.new()
	var first_viper := _spawn_viper(8)
	var second_viper := _spawn_viper(9)
	var player := RookController.new()
	root.add_child(world)
	world.add_child(mission)
	world.add_child(player)
	world.add_child(first_viper)
	world.add_child(second_viper)
	mission._build_marker()
	mission.player = player
	mission.wanted = WantedSystem.new()
	mission.wanted._last_level = 2
	mission.pedestrians = pedestrians
	_assert_true(mission._current_vehicle() == null, "Mission tolerates an absent vehicle provider in isolated scenes")
	pedestrians.agents = [first_viper, second_viper]
	first_viper.downed.connect(mission._on_agent_downed)
	second_viper.downed.connect(mission._on_agent_downed)
	mission.stage = 4

	first_viper.apply_damage(200.0)
	_assert_true(mission.hostile_defeats == 1 and mission.stage == 4, "First Viper advances the objective once")

	first_viper._respawn()
	first_viper.apply_damage(200.0)
	_assert_true(mission.hostile_defeats == 1 and mission.stage == 4, "Respawned Viper cannot advance the same objective twice")

	second_viper.apply_damage(200.0)
	_assert_true(mission.hostile_defeats == 2 and mission.stage == 5, "Second unique Viper completes the objective")

	mission.apply_save({"stage": 4, "checkpoint_index": 0, "hostile_defeats": 1, "defeated_hostile_ids": ["viper_8"]})
	_assert_true(mission.hostile_defeats == 1, "Legacy mission saves preserve hostile progress")
	_assert_true(mission.defeated_hostile_ids.size() == 1, "Legacy mission saves seed one defeated Viper identity")
	_assert_true(not first_viper.active and not first_viper.visible, "Saved defeated Viper is reconciled out of the restored encounter")
	_assert_true(second_viper.active and second_viper.visible, "Unresolved Viper remains active after encounter restore")

	mission.wanted.free()
	pedestrians.free()
	world.queue_free()
	await process_frame
	if failures == 0:
		print("PASS: Viper objectives count each hostile identity only once")
	quit(failures)


func _spawn_viper(profile_index: int) -> PedestrianAgent:
	var agent := PedestrianAgent.new()
	agent.configure(profile_index, true, null, [])
	return agent


func _assert_true(condition: bool, message: String) -> void:
	if condition:
		print("PASS: ", message)
	else:
		failures += 1
		push_error("FAIL: " + message)
