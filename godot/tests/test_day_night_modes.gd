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
	_assert(_action_uses_key("cycle_time_mode", KEY_T), "T is bound to the time-mode action")
	_assert(day_night.time_mode == DayNightSystem.TimeMode.AUTO, "Time mode starts in AUTO")
	_assert(game.hud.clock_label.text.begins_with("TIME AUTO"), "HUD exposes AUTO mode")
	var automatic_minutes := day_night.minutes

	await _toggle_time_mode(game)
	_assert(day_night.time_mode == DayNightSystem.TimeMode.DAY, "T cycles AUTO to DAY")
	_assert(is_equal_approx(day_night.minutes, DayNightSystem.DAY_PRESET_MINUTES), "DAY uses the noon preset")
	_assert(game.hud.clock_label.text.begins_with("TIME DAY"), "HUD exposes DAY mode")
	var forced_minutes := day_night.minutes
	await _wait_frames(3)
	_assert(is_equal_approx(day_night.minutes, forced_minutes), "Forced time remains frozen")

	await _toggle_time_mode(game)
	_assert(day_night.time_mode == DayNightSystem.TimeMode.SUNSET, "T cycles DAY to SUNSET")
	_assert(is_equal_approx(day_night.minutes, DayNightSystem.SUNSET_PRESET_MINUTES), "SUNSET uses the 18:30 preset")
	_assert(game.hud.clock_label.text.begins_with("TIME SUNSET"), "HUD exposes SUNSET mode")

	await _toggle_time_mode(game)
	_assert(day_night.time_mode == DayNightSystem.TimeMode.NIGHT, "T cycles SUNSET to NIGHT")
	_assert(is_equal_approx(day_night.minutes, DayNightSystem.NIGHT_PRESET_MINUTES), "NIGHT uses the 23:00 preset")
	_assert(game.hud.clock_label.text.begins_with("TIME NIGHT"), "HUD exposes NIGHT mode")

	await _toggle_time_mode(game)
	_assert(day_night.time_mode == DayNightSystem.TimeMode.AUTO, "T cycles NIGHT to AUTO")
	_assert(absf(day_night.minutes - automatic_minutes) < 0.1, "AUTO resumes from its saved clock position")
	_assert(game.hud.clock_label.text.begins_with("TIME AUTO"), "HUD returns to AUTO mode")
	var resumed_minutes := day_night.minutes
	await _wait_frames(3)
	_assert(day_night.minutes > resumed_minutes, "Automatic clock advances after resuming")

	game.queue_free()
	await process_frame
	if failures == 0:
		print("PASS: day/night time modes, HUD, and automatic resume")
	quit(failures)


func _toggle_time_mode(game: Node3D) -> void:
	var event := InputEventAction.new()
	event.action = &"cycle_time_mode"
	event.pressed = true
	game._unhandled_input(event)
	await process_frame
	await process_frame


func _wait_frames(count: int) -> void:
	for _index in range(count):
		await process_frame


func _action_uses_key(action: StringName, keycode: Key) -> bool:
	for event in InputMap.action_get_events(action):
		if event is InputEventKey and event.physical_keycode == keycode:
			return true
	return false


func _assert(condition: bool, message: String) -> void:
	if condition:
		print("PASS: ", message)
	else:
		failures += 1
		push_error("FAIL: " + message)
