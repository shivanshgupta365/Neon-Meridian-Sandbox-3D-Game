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

	_test_accessibility_and_mac_quality_shortcut(game)
	_test_settings_and_camera_bindings(game)
	_test_garage_ownership_and_customization(game)
	await _test_contracts_and_collectibles(game)
	_test_wanted_search_feedback(game)
	_test_controller_bindings()

	game.queue_free()
	await process_frame
	if failures == 0:
		print("PASS: sandbox progression, garage, accessibility, and wanted feedback")
	quit(failures)


func _test_accessibility_and_mac_quality_shortcut(game: Node3D) -> void:
	var initial_quality: int = game.day_night.render_quality
	var mac_shortcut := InputEventKey.new()
	mac_shortcut.pressed = true
	mac_shortcut.physical_keycode = KEY_TAB
	mac_shortcut.shift_pressed = true
	mac_shortcut.meta_pressed = true
	game.hud._unhandled_input(mac_shortcut)
	_assert(game.day_night.render_quality != initial_quality, "Cmd+Shift+Tab toggles Mac graphics quality")
	var initial_assist: bool = game.accessibility.aim_assist_enabled
	game.accessibility._unhandled_input(_pressed_key(KEY_BRACKETLEFT))
	_assert(game.accessibility.aim_assist_enabled != initial_assist, "Accessibility action toggles aim assist")
	var initial_sensitivity: int = game.accessibility.sensitivity_index
	game.accessibility._unhandled_input(_pressed_key(KEY_BRACKETRIGHT))
	_assert(game.accessibility.sensitivity_index != initial_sensitivity, "Accessibility action cycles camera sensitivity")


func _test_settings_and_camera_bindings(game: Node3D) -> void:
	_assert(InputMap.has_action("cycle_camera_view"), "V camera-view action is registered")
	var view_event := _pressed_key(KEY_V)
	game._unhandled_input(view_event)
	_assert(game.camera_rig.view_name() == "WIDE", "V advances the visible camera preset")
	game.hud.toggle_settings()
	_assert(game.hud.settings_open and paused, "Esc settings panel pauses the simulation")
	_assert("QUALITY" in game.hud._settings_text() and "AIM ASSIST" in game.hud._settings_text(), "Settings exposes display and accessibility controls")
	_assert("ON FOOT" in game.hud._controls_text(false) and "DRIVING" in game.hud._controls_text(true), "HUD uses contextual organized control groups")
	game.hud.toggle_settings()


func _test_garage_ownership_and_customization(game: Node3D) -> void:
	game._enter_vehicle(game.vehicle)
	game.vehicle.global_position = WorldInteractionSystem.GARAGE_POSITION
	_assert(game.interactions.interact_nearest() == &"garage", "Garage interaction resolves from a vehicle")
	_assert(game.vehicle.owned and game.interactions.owned_vehicle_ids.has(game.vehicle.vehicle_id), "Garage registers an owned vehicle")
	var initial_paint: int = game.vehicle.paint_index
	_assert(game.interactions.garage_paint(), "Garage applies a paint preset")
	_assert(game.vehicle.paint_index != initial_paint, "Garage paint changes vehicle appearance state")
	var initial_handling: int = game.vehicle.handling_index
	_assert(game.interactions.garage_handling(), "Garage applies a handling preset")
	_assert(game.vehicle.handling_index != initial_handling, "Garage handling changes vehicle setup")
	_assert("ROOK SEDAN" in game.interactions.garage_roster(), "Garage roster lists owned vehicle")


func _test_contracts_and_collectibles(game: Node3D) -> void:
	var money_before: int = game.interactions.money
	_assert(game.sandbox.start_contract(&"courier"), "Phone contact starts a courier contract")
	var courier: Dictionary = SandboxProgressionSystem.CONTRACTS["courier"]
	for waypoint in courier["waypoints"] as Array:
		game.vehicle.global_position = waypoint as Vector3
		await physics_frame
	_assert(game.sandbox.active_contract_id.is_empty(), "Courier contract completes through ordered checkpoints")
	_assert(game.interactions.money > money_before and int(game.sandbox.reputation["Neon Strand"]) > 0, "Contracts award money and district reputation")

	game.vehicle.linear_velocity = Vector3.ZERO
	game._exit_vehicle()
	game.player.global_position = SandboxProgressionSystem.COLLECTIBLE_POSITIONS[0]
	await physics_frame
	_assert(game.sandbox.collected_ids.has(0), "Exploration collectible is awarded on proximity")

	game.sandbox.start_contract(&"race")
	game.sandbox.contract_checkpoint = 2
	game.sandbox.contract_elapsed = 13.5
	var sandbox_save: Dictionary = game.sandbox.serialize()
	game.sandbox.active_contract_id = StringName()
	game.sandbox.apply_save(sandbox_save)
	_assert(game.sandbox.active_contract_id == &"race" and game.sandbox.contract_checkpoint == 2 and is_equal_approx(game.sandbox.contract_elapsed, 13.5), "Active phone contract survives save restoration")

	var ownership_save: Dictionary = game.interactions.serialize()
	game.vehicle.owned = false
	game.interactions.owned_vehicle_ids.clear()
	game.interactions.apply_save(ownership_save)
	_assert(game.vehicle.owned, "Garage ownership is reapplied to the registered vehicle after loading")

	game._enter_vehicle(game.vehicle)
	var airport_money_before: int = game.interactions.money
	_assert(game.sandbox.start_contract(&"airport_relay"), "Airport Relay contract starts")
	var relay: Dictionary = SandboxProgressionSystem.CONTRACTS["airport_relay"]
	for waypoint in relay["waypoints"] as Array:
		game.vehicle.global_position = waypoint as Vector3
		await physics_frame
	_assert(game.sandbox.active_contract_id.is_empty(), "Airport Relay completes through cargo-bay delivery")
	_assert(game.interactions.money > airport_money_before and int(game.sandbox.reputation["Meridian Airport"]) > 0, "Airport Relay awards airport reputation")


func _test_wanted_search_feedback(game: Node3D) -> void:
	game.wanted.add_heat(220.0, Vector3(12.0, 0.3, 8.0))
	game.wanted._physics_process(0.1)
	_assert(game.wanted.roadblock_active, "Higher wanted levels telegraph a roadblock")
	_assert(not game.wanted.search_feedback().is_empty(), "Wanted HUD exposes search or sight feedback")


func _test_controller_bindings() -> void:
	_assert(_has_joy_axis("move_forward", JOY_AXIS_LEFT_Y, -1.0), "Controller left stick drives forward movement")
	_assert(_has_joy_axis("look_right", JOY_AXIS_RIGHT_X, 1.0), "Controller right stick drives camera look")
	_assert(_has_joy_button("enter_exit_vehicle", JOY_BUTTON_Y), "Controller button enters and exits vehicles")


func _pressed_key(keycode: Key) -> InputEventKey:
	var event := InputEventKey.new()
	event.pressed = true
	event.physical_keycode = keycode
	return event


func _has_joy_axis(action: StringName, axis: JoyAxis, axis_value: float) -> bool:
	for event in InputMap.action_get_events(action):
		if event is InputEventJoypadMotion and event.axis == axis and is_equal_approx(event.axis_value, axis_value):
			return true
	return false


func _has_joy_button(action: StringName, button_index: JoyButton) -> bool:
	for event in InputMap.action_get_events(action):
		if event is InputEventJoypadButton and event.button_index == button_index:
			return true
	return false


func _assert(condition: bool, message: String) -> void:
	if condition:
		print("PASS: ", message)
	else:
		failures += 1
		push_error("FAIL: " + message)
