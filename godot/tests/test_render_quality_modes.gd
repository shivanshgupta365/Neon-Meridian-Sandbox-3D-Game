extends SceneTree

var failures := 0


func _initialize() -> void:
	call_deferred("_run")


func _run() -> void:
	var game: Node3D = load("res://main.tscn").instantiate()
	root.add_child(game)
	await process_frame
	await physics_frame

	var day_night: DayNightSystem = game.day_night
	_assert(day_night.render_quality == DayNightSystem.RenderQuality.STANDARD, "Rendering starts in STANDARD quality")
	_assert(day_night.render_quality_name() == "STANDARD", "STANDARD quality has a stable display name")
	_assert(day_night.environment.ssao_enabled, "STANDARD retains ambient occlusion")
	_assert(day_night.environment.ssil_enabled, "STANDARD retains indirect screen-space lighting")
	_assert(day_night.sun.directional_shadow_max_distance == DayNightSystem.STANDARD_SHADOW_DISTANCE, "STANDARD retains the authored shadow distance")
	_assert(day_night.sun.directional_shadow_mode == DirectionalLight3D.SHADOW_PARALLEL_4_SPLITS, "STANDARD retains four shadow splits")
	_assert(game.hud.quality_label.text.contains("QUALITY STANDARD"), "HUD exposes STANDARD quality")

	day_night.set_render_quality(DayNightSystem.RenderQuality.LOW)
	await process_frame
	await process_frame
	_assert(day_night.render_quality_name() == "LOW", "LOW quality has a stable display name")
	_assert(not day_night.environment.ssao_enabled, "LOW disables ambient occlusion")
	_assert(not day_night.environment.ssil_enabled, "LOW disables indirect screen-space lighting")
	_assert(day_night.sun.directional_shadow_max_distance == DayNightSystem.LOW_SHADOW_DISTANCE, "LOW shortens shadow rendering distance")
	_assert(day_night.sun.directional_shadow_mode == DirectionalLight3D.SHADOW_PARALLEL_2_SPLITS, "LOW uses two shadow splits")
	_assert(day_night.environment.glow_enabled and day_night.environment.fog_enabled, "LOW preserves glow and fog art direction")
	_assert(game.traffic.low_simulation_budget and game.traffic.simulation_update_interval == 2, "LOW reduces traffic simulation update frequency")
	_assert(game.pedestrians.low_simulation_budget, "LOW reduces pedestrian simulation radius")
	_assert(game.hud.quality_label.text.contains("QUALITY LOW"), "HUD exposes LOW quality")

	day_night.cycle_render_quality()
	await process_frame
	await process_frame
	_assert(day_night.render_quality == DayNightSystem.RenderQuality.STANDARD, "Quality cycling restores STANDARD")
	_assert(day_night.environment.ssao_enabled and day_night.environment.ssil_enabled, "Restored STANDARD re-enables screen-space lighting")
	_assert(not game.traffic.low_simulation_budget and game.traffic.simulation_update_interval == 1, "STANDARD restores full traffic simulation frequency")
	_assert(not game.pedestrians.low_simulation_budget, "STANDARD restores pedestrian simulation radius")

	game.queue_free()
	await process_frame
	if failures == 0:
		print("PASS: render quality modes and HUD indication")
	quit(failures)


func _assert(condition: bool, message: String) -> void:
	if condition:
		print("PASS: ", message)
	else:
		failures += 1
		push_error("FAIL: " + message)
