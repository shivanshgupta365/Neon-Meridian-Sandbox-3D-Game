extends SceneTree

var failures := 0


func _initialize() -> void:
	call_deferred("_run")


func _run() -> void:
	var game: Node3D = load("res://main.tscn").instantiate()
	root.add_child(game)
	await physics_frame
	await physics_frame

	_assert(game.city_transitions != null and game.interiors != null, "Main initializes city travel and interior systems")
	_assert(game.interactions.get_map_markers().size() >= 11, "Map exposes shops, terminal, interior, safehouse, and travel markers")
	_test_civilian_talk(game)
	await _travel_from_terminal(game, &"neon_strand", &"vice_bay")
	await _travel_from_terminal(game, &"vice_bay", &"ironworks")
	await _enter_and_exit_interior(game, &"iron_holdout")

	game.queue_free()
	await process_frame
	if failures == 0:
		print("PASS: city travel transitions and enterable interiors")
	quit(failures)


func _travel_from_terminal(game: Node3D, origin_id: StringName, destination_id: StringName) -> void:
	var origin := game.city_manager.get_definition(origin_id) as CityDefinition
	game.player.global_position = origin.travel_terminal
	var completed: Signal = game.city_transitions.travel_finished
	var interaction_id: StringName = game.interactions.interact_nearest()
	_assert(interaction_id == StringName("travel_to_%s" % destination_id), "%s terminal routes to %s" % [origin_id, destination_id])
	var signal_data: Variant = await completed
	var arrived_id := _signal_id(signal_data)
	var destination := game.city_manager.get_definition(destination_id) as CityDefinition
	_assert(arrived_id == destination_id and game.city_manager.current_city_id == destination_id, "Travel fade completes with the requested current city")
	_assert(game.player.global_position.distance_to(destination.arrival_spawn) < 0.02, "Travel places the player at the authored arrival spawn")
	var destination_district := game.city_manager.generated_districts[destination_id] as CityDistrict
	_assert(destination_district.is_district_active(), "Arrival preloads and activates the destination district")


func _test_civilian_talk(game: Node3D) -> void:
	var civilian: PedestrianAgent
	for node in game.get_tree().get_nodes_in_group("pedestrians"):
		var candidate := node as PedestrianAgent
		if is_instance_valid(candidate) and candidate.active and not candidate.hostile:
			civilian = candidate
			break
	_assert(is_instance_valid(civilian), "A civilian is available for neighbourhood interaction")
	if not is_instance_valid(civilian):
		return
	game.player.global_position = civilian.global_position + Vector3(0.0, 0.0, 1.0)
	_assert(game.interactions.interact_nearest() == &"npc_talk", "Civilian prompts resolve into a readable conversation")


func _enter_and_exit_interior(game: Node3D, interior_id: StringName) -> void:
	var definition: Dictionary = game.interiors._definitions[interior_id] as Dictionary
	game.player.global_position = definition["entry"] as Vector3
	var entered: Signal = game.interiors.interior_changed
	var settled: Signal = game.city_transitions.relocation_finished
	var enter_id: StringName = game.interactions.interact_nearest()
	_assert(enter_id == StringName("enter_%s" % interior_id), "Interior entrance marker resolves to the requested building")
	var enter_signal: Variant = await entered
	var active_id := _signal_id(enter_signal)
	_assert(active_id == interior_id and game.interiors.is_inside(), "Interior transition activates the playable room")
	await settled
	_assert(game.interactions.nearest_interaction() == InteriorSystem.EXIT_MARKER_ID, "Interior places an explicit exit interaction beside the player")
	var exited: Signal = game.interiors.interior_changed
	var returned: Signal = game.city_transitions.relocation_finished
	game.interactions.interact_nearest()
	var exit_signal: Variant = await exited
	var exited_id := _signal_id(exit_signal)
	_assert(exited_id.is_empty() and not game.interiors.is_inside(), "Interior exit returns to the open world cleanly")
	await returned
	_assert(game.player.global_position.distance_to(definition["entry"] as Vector3) < 0.02, "Interior exit restores the original building entrance position")


func _signal_id(value: Variant) -> StringName:
	if value is Array:
		return value[0] as StringName if not value.is_empty() else StringName()
	return value as StringName if value is StringName or value is String else StringName()


func _assert(condition: bool, message: String) -> void:
	if condition:
		print("PASS: ", message)
	else:
		failures += 1
		push_error("FAIL: " + message)
