extends Node3D

var district: BenchmarkDistrict
var airport: AirportDistrict
var city_manager: CityManager
var city_transitions: CityTransitionSystem
var interiors: InteriorSystem
var player: RookController
var vehicle: ArcadeVehicle
var aircraft: FlyableAircraft
var camera_rig: ThirdPersonCamera
var day_night: DayNightSystem
var hud: GameHUD
var traffic: TrafficSystem
var pedestrians: PedestrianSystem
var combat: CombatSystem
var interactions: WorldInteractionSystem
var wanted: WantedSystem
var missions: MissionSystem
var map_system: MapSystem
var save_system: SaveSystem
var sandbox: SandboxProgressionSystem
var accessibility: AccessibilitySystem
var impacts: VehicleImpactSystem
var current_vehicle: ArcadeVehicle
var current_aircraft: FlyableAircraft

const MAX_EXIT_SPEED := 3.0


func _ready() -> void:
	_configure_input_map()
	district = BenchmarkDistrict.new()
	add_child(district)
	airport = AirportDistrict.new()
	add_child(airport)
	city_manager = CityManager.new()
	add_child(city_manager)

	day_night = DayNightSystem.new()
	add_child(day_night)
	day_night.setup(self)

	player = RookController.new()
	player.position = Vector3(-43.0, 0.25, 24.0)
	add_child(player)
	district.set_detail_anchor(player)
	airport.set_detail_anchor(player)
	city_manager.set_detail_anchor(player)
	aircraft = airport.get_flyable_aircraft()

	pedestrians = PedestrianSystem.new()
	add_child(pedestrians)
	pedestrians.setup(self, player)
	pedestrians.set_time_provider(_get_city_minutes)

	vehicle = VehicleFactory.spawn(&"sedan", {"vehicle_id": "rook_sedan"})
	# Keep the first enterable sedan in a marked bay, not in the opening camera lane.
	vehicle.position = Vector3(-56.0, 0.0, 34.0)
	vehicle.rotation.y = 0.0
	add_child(vehicle)

	traffic = TrafficSystem.new()
	add_child(traffic)
	traffic.setup(self, player, pedestrians)
	traffic.register_enterable_vehicle(vehicle)
	_spawn_parked_fleet()
	day_night.render_quality_changed.connect(_apply_simulation_quality)
	_apply_simulation_quality(day_night.render_quality)

	camera_rig = ThirdPersonCamera.new()
	add_child(camera_rig)
	player.camera_rig = camera_rig
	camera_rig.set_target(player, 1.48, false)
	camera_rig.recenter_to_target_forward(player)

	combat = CombatSystem.new()
	add_child(combat)
	combat.setup(player, camera_rig, pedestrians)

	interactions = WorldInteractionSystem.new()
	add_child(interactions)
	interactions.setup(player, combat, _get_current_vehicle, city_manager)
	interactions.interacted.connect(_on_world_interacted)

	city_transitions = CityTransitionSystem.new()
	add_child(city_transitions)
	city_transitions.setup(player, city_manager, Callable(self, "_prepare_city_transition"), Callable(self, "_update_world_detail_anchor"))
	interiors = InteriorSystem.new()
	add_child(interiors)
	interiors.setup(player, city_transitions, interactions)

	sandbox = SandboxProgressionSystem.new()
	add_child(sandbox)
	sandbox.setup(player, _get_active_actor, interactions)

	accessibility = AccessibilitySystem.new()
	add_child(accessibility)
	accessibility.setup(camera_rig, combat)

	wanted = WantedSystem.new()
	add_child(wanted)
	wanted.setup(self, player, pedestrians, combat)

	impacts = VehicleImpactSystem.new()
	add_child(impacts)
	impacts.setup(player, wanted, camera_rig)
	for parked_vehicle in traffic.get_enterable_vehicles():
		impacts.register_vehicle(parked_vehicle)

	missions = MissionSystem.new()
	add_child(missions)
	missions.setup(player, pedestrians, interactions, wanted, _get_current_vehicle)

	map_system = MapSystem.new()
	add_child(map_system)
	map_system.setup(player, missions, wanted, interactions)
	_bind_map_active_actor_provider()

	hud = GameHUD.new()
	add_child(hud)
	hud.setup(player, vehicle, aircraft, day_night, camera_rig, combat, pedestrians)
	hud.bind_progression(missions, wanted, interactions)
	hud.bind_sandbox(sandbox, accessibility)
	combat.hud = hud
	interactions.notification_requested.connect(hud.show_notification)
	city_transitions.notification_requested.connect(hud.show_notification)
	interiors.notification_requested.connect(hud.show_notification)
	missions.notification_requested.connect(hud.show_notification)
	sandbox.notification_requested.connect(hud.show_notification)
	accessibility.settings_changed.connect(hud.show_notification)

	save_system = SaveSystem.new()
	add_child(save_system)
	save_system.setup(player, day_night, combat, interactions, wanted, missions, _snapshot_driving_state, _restore_driving_state, _can_restore_driving_state, sandbox, accessibility, _snapshot_vehicle_fleet, _restore_vehicle_fleet, _is_flying, _snapshot_aircraft_state, _restore_aircraft_state, _can_restore_aircraft_state)
	save_system.notification_requested.connect(hud.show_notification)


func _apply_simulation_quality(quality: DayNightSystem.RenderQuality) -> void:
	var low_quality := quality == DayNightSystem.RenderQuality.LOW
	if is_instance_valid(traffic):
		traffic.set_low_simulation_budget(low_quality)
	if is_instance_valid(pedestrians):
		pedestrians.set_low_simulation_budget(low_quality)


func _unhandled_input(event: InputEvent) -> void:
	if event.is_action_pressed("cycle_camera_view"):
		if is_instance_valid(camera_rig):
			hud.show_notification("CAMERA %s" % camera_rig.cycle_view())
		get_viewport().set_input_as_handled()
		return
	if event.is_action_pressed("cycle_time_mode"):
		day_night.cycle_time_mode()
	if event.is_action_pressed("restart_mission"):
		missions.restart_from_checkpoint("MANUAL RETRY")
	if event.is_action_pressed("enter_exit_vehicle"):
		if current_aircraft and current_aircraft.player_controlled:
			_exit_aircraft()
		elif current_vehicle and current_vehicle.player_controlled:
			_exit_vehicle()
		else:
			var nearest := _nearest_enterable_vehicle()
			if nearest:
				_enter_vehicle(nearest)
			else:
				var nearest_aircraft := _nearest_enterable_aircraft()
				if nearest_aircraft:
					_enter_aircraft(nearest_aircraft)


func _spawn_parked_fleet() -> void:
	var spawns := [
		# Clear apron bays: do not spawn vehicle colliders inside the cargo, hangar,
		# or terminal volumes.
		{ "spec": &"truck", "id": "airport_truck", "position": Vector3(210, 0.0, -48), "yaw": PI * 0.5, "paint_index": 4 },
		{ "spec": &"flatbed", "id": "airport_flatbed", "position": Vector3(210, 0.0, -28), "yaw": PI * 0.5, "paint_index": 3 },
		{ "spec": &"garbage", "id": "strand_sanitation", "position": Vector3(59, 0.0, 72), "yaw": PI, "paint_index": 1 },
		{ "spec": &"ambulance", "id": "airport_ambulance", "position": Vector3(205, 0.0, 78), "yaw": 0.0, "paint_index": 2 },
	]
	for spawn_data in spawns:
		var parked := VehicleFactory.spawn(spawn_data["spec"] as StringName, {
			"vehicle_id": spawn_data["id"], "position": spawn_data["position"], "yaw": spawn_data["yaw"], "paint_index": spawn_data["paint_index"],
		})
		add_child(parked)
		traffic.register_enterable_vehicle(parked)


func _on_world_interacted(interaction_id: StringName) -> void:
	var id := String(interaction_id)
	if id.begins_with("travel_to_"):
		city_transitions.request_city_travel(StringName(id.trim_prefix("travel_to_")))
	elif id.begins_with("enter_"):
		interiors.request_enter(interaction_id)
	elif interaction_id == InteriorSystem.EXIT_MARKER_ID:
		interiors.request_exit()


func _prepare_city_transition() -> bool:
	if is_instance_valid(current_vehicle) and current_vehicle.player_controlled:
		hud.show_notification("EXIT THE VEHICLE BEFORE USING TRANSIT")
		return false
	if is_instance_valid(current_aircraft) and current_aircraft.player_controlled:
		hud.show_notification("LAND AND EXIT THE AIRCRAFT BEFORE USING TRANSIT")
		return false
	return true


func _enter_vehicle(target_vehicle: ArcadeVehicle) -> void:
	if is_instance_valid(current_aircraft):
		current_aircraft.set_player_controlled(false)
		current_aircraft = null
	current_vehicle = target_vehicle
	traffic.release_vehicle(target_vehicle)
	player.set_control_active(false)
	combat.set_enabled(false)
	target_vehicle.set_player_controlled(true)
	camera_rig.set_target(target_vehicle, 1.15, true)
	_recenter_camera()
	_update_world_detail_anchor(target_vehicle)
	hud.vehicle = target_vehicle
	hud.aircraft = aircraft


func _exit_vehicle() -> bool:
	if not is_instance_valid(current_vehicle):
		return false
	if current_vehicle.linear_velocity.length() > MAX_EXIT_SPEED:
		if is_instance_valid(hud):
			hud.show_notification("SLOW DOWN BEFORE EXITING")
		return false
	var exiting_vehicle := current_vehicle
	exiting_vehicle.set_player_controlled(false)
	exiting_vehicle.linear_velocity = Vector3.ZERO
	exiting_vehicle.angular_velocity = Vector3.ZERO
	exiting_vehicle.sleeping = true
	player.global_position = exiting_vehicle.exit_position()
	player.rotation.y = exiting_vehicle.rotation.y
	player.set_control_active(true)
	combat.set_enabled(true)
	camera_rig.set_target(player, 1.48, false)
	_recenter_camera()
	current_vehicle = null
	hud.vehicle = vehicle
	hud.aircraft = aircraft
	_update_world_detail_anchor(player)
	return true


func _enter_aircraft(target_aircraft: FlyableAircraft) -> void:
	if not is_instance_valid(target_aircraft):
		return
	if is_instance_valid(current_vehicle):
		current_vehicle.set_player_controlled(false)
		current_vehicle = null
	current_aircraft = target_aircraft
	player.set_control_active(false)
	combat.set_enabled(false)
	target_aircraft.set_player_controlled(true)
	camera_rig.set_target(target_aircraft, 3.0, true, true)
	_recenter_camera()
	_update_world_detail_anchor(target_aircraft)
	hud.vehicle = vehicle
	hud.aircraft = target_aircraft
	hud.show_notification("REGIONAL FLIGHT ACTIVE  //  W THROTTLE  SPACE LIFT")


func _exit_aircraft() -> bool:
	if not is_instance_valid(current_aircraft):
		return false
	if not current_aircraft.can_exit():
		hud.show_notification("LAND AND STOP BEFORE EXITING")
		return false
	var exiting_aircraft := current_aircraft
	exiting_aircraft.set_player_controlled(false)
	player.global_position = exiting_aircraft.exit_position()
	player.rotation.y = exiting_aircraft.rotation.y
	player.set_control_active(true)
	combat.set_enabled(true)
	camera_rig.set_target(player, 1.48, false)
	_recenter_camera()
	current_aircraft = null
	hud.aircraft = aircraft
	_update_world_detail_anchor(player)
	return true


func _nearest_enterable_vehicle() -> ArcadeVehicle:
	var nearest: ArcadeVehicle
	var nearest_distance := 4.2
	for candidate in traffic.get_enterable_vehicles():
		if candidate.player_controlled:
			continue
		var distance := player.global_position.distance_to(candidate.global_position)
		if distance < nearest_distance:
			nearest = candidate
			nearest_distance = distance
	return nearest


func _nearest_enterable_aircraft() -> FlyableAircraft:
	var nearest: FlyableAircraft
	var nearest_distance := 8.0
	for node in get_tree().get_nodes_in_group("enterable_aircraft"):
		var candidate := node as FlyableAircraft
		if not is_instance_valid(candidate) or candidate.player_controlled:
			continue
		var distance := player.global_position.distance_to(candidate.global_position)
		if distance < nearest_distance:
			nearest = candidate
			nearest_distance = distance
	return nearest


func _get_current_vehicle() -> ArcadeVehicle:
	return current_vehicle


func _snapshot_driving_state() -> Dictionary:
	if not is_instance_valid(current_vehicle) or not current_vehicle.player_controlled:
		return {"active": false}
	var vehicle_index := traffic.get_enterable_vehicles().find(current_vehicle)
	if vehicle_index < 0:
		return {"active": false}
	return {
		"active": true,
		"vehicle_id": str(current_vehicle.vehicle_id),
		"spec_id": str(current_vehicle.spec_id),
		"vehicle_index": vehicle_index,
		"position": _vector_to_save(current_vehicle.global_position),
		"yaw": current_vehicle.rotation.y,
		"linear_velocity": _vector_to_save(current_vehicle.linear_velocity),
		"angular_velocity": _vector_to_save(current_vehicle.angular_velocity),
	}


func _snapshot_vehicle_fleet() -> Array:
	var saved: Array = []
	for candidate in traffic.get_enterable_vehicles():
		saved.append({
			"vehicle_id": str(candidate.vehicle_id), "spec_id": str(candidate.spec_id), "owned": candidate.owned,
			"paint_index": candidate.paint_index, "handling_index": candidate.handling_index, "integrity": candidate.integrity,
			"transform": {"position": _vector_to_save(candidate.global_position), "yaw": candidate.rotation.y},
			# Legacy fields remain until SaveGameV1 files are no longer supported.
			"position": _vector_to_save(candidate.global_position), "yaw": candidate.rotation.y,
		})
	return saved


func _restore_vehicle_fleet(data: Array) -> void:
	for saved_value in data:
		if not saved_value is Dictionary:
			continue
		var saved := saved_value as Dictionary
		var target := _vehicle_from_snapshot(saved)
		if not is_instance_valid(target):
			continue
		var transform_data: Variant = saved.get("transform", {})
		var position_data: Variant = saved.get("position", [])
		var yaw_value := float(saved.get("yaw", target.rotation.y))
		if transform_data is Dictionary:
			position_data = (transform_data as Dictionary).get("position", position_data)
			yaw_value = float((transform_data as Dictionary).get("yaw", yaw_value))
		var position := _vector_from_save(position_data)
		if position.is_finite():
			target.global_position = position
			target.rotation.y = yaw_value
		target.owned = bool(saved.get("owned", target.owned))
		target.set_paint_preset(int(saved.get("paint_index", target.paint_index)))
		target.apply_handling_preset(int(saved.get("handling_index", target.handling_index)))
		target.integrity = clampf(float(saved.get("integrity", target.integrity)), 0.0, 100.0)


func _snapshot_aircraft_state() -> Dictionary:
	if not is_instance_valid(aircraft):
		return {}
	return {
		"aircraft_id": str(aircraft.aircraft_id),
		"position": _vector_to_save(aircraft.global_position),
		"rotation": _vector_to_save(aircraft.rotation),
		"velocity": _vector_to_save(aircraft.velocity),
		"airspeed": aircraft.airspeed,
		"throttle": aircraft.throttle,
		"integrity": aircraft.integrity,
	}


func _can_restore_aircraft_state(data: Dictionary) -> bool:
	if data.is_empty():
		return true
	if not is_instance_valid(aircraft) or StringName(str(data.get("aircraft_id", ""))) != aircraft.aircraft_id:
		return false
	for key in [&"position", &"rotation", &"velocity"]:
		var vector := _vector_from_save(data.get(key, []))
		if not vector.is_finite():
			return false
	for key in [&"airspeed", &"throttle", &"integrity"]:
		var value: Variant = data.get(key, null)
		if not (value is float or value is int) or not is_finite(float(value)):
			return false
	return true


func _restore_aircraft_state(data: Dictionary) -> bool:
	if data.is_empty():
		return true
	if not _can_restore_aircraft_state(data):
		return false
	aircraft.set_player_controlled(false)
	if current_aircraft == aircraft:
		current_aircraft = null
	aircraft.global_position = _vector_from_save(data.get("position", []))
	aircraft.rotation = _vector_from_save(data.get("rotation", []))
	aircraft.velocity = _vector_from_save(data.get("velocity", []))
	aircraft.airspeed = clampf(float(data.get("airspeed", 0.0)), 0.0, FlyableAircraft.MAX_AIRSPEED)
	aircraft.throttle = clampf(float(data.get("throttle", 0.0)), 0.0, 1.0)
	aircraft.integrity = clampf(float(data.get("integrity", 100.0)), 0.0, 100.0)
	return true


func _restore_driving_state(data: Dictionary) -> bool:
	if not bool(data.get("active", false)):
		_restore_on_foot_state()
		return true
	var target_vehicle := _vehicle_from_snapshot(data)
	if not is_instance_valid(target_vehicle):
		return false
	var position: Vector3 = _vector_from_save(data.get("position", []))
	var linear_velocity: Vector3 = _vector_from_save(data.get("linear_velocity", []))
	var angular_velocity: Vector3 = _vector_from_save(data.get("angular_velocity", []))
	if not is_instance_valid(target_vehicle) or not position.is_finite() or not linear_velocity.is_finite() or not angular_velocity.is_finite():
		return false
	if is_instance_valid(current_vehicle) and current_vehicle != target_vehicle:
		current_vehicle.set_player_controlled(false)
		current_vehicle.linear_velocity = Vector3.ZERO
		current_vehicle.angular_velocity = Vector3.ZERO
		current_vehicle.sleeping = true
	_enter_vehicle(target_vehicle)
	target_vehicle.global_position = position
	target_vehicle.rotation.y = float(data.get("yaw", target_vehicle.rotation.y))
	target_vehicle.linear_velocity = linear_velocity
	target_vehicle.angular_velocity = angular_velocity
	target_vehicle.sleeping = false
	# Keep the hidden player anchored to the vehicle so exiting resumes at the saved location.
	player.global_position = position
	player.rotation.y = target_vehicle.rotation.y
	return true


func _can_restore_driving_state(data: Dictionary) -> bool:
	if not bool(data.get("active", false)):
		return true
	if not is_instance_valid(_vehicle_from_snapshot(data)):
		return false
	var position: Vector3 = _vector_from_save(data.get("position", []))
	var linear_velocity: Vector3 = _vector_from_save(data.get("linear_velocity", []))
	var angular_velocity: Vector3 = _vector_from_save(data.get("angular_velocity", []))
	return position.is_finite() and linear_velocity.is_finite() and angular_velocity.is_finite()


func _restore_on_foot_state() -> void:
	if is_instance_valid(current_aircraft):
		current_aircraft.set_player_controlled(false)
	current_aircraft = null
	if is_instance_valid(current_vehicle):
		current_vehicle.set_player_controlled(false)
		current_vehicle.linear_velocity = Vector3.ZERO
		current_vehicle.angular_velocity = Vector3.ZERO
		current_vehicle.sleeping = true
	current_vehicle = null
	player.set_control_active(true)
	combat.set_enabled(true)
	camera_rig.set_target(player, 1.48, false)
	_recenter_camera()
	hud.vehicle = vehicle
	hud.aircraft = aircraft
	_update_world_detail_anchor(player)


func _vector_to_save(value: Vector3) -> Array[float]:
	return [value.x, value.y, value.z]


func _vector_from_save(value: Variant) -> Vector3:
	if not value is Array or value.size() != 3:
		return Vector3.INF
	return Vector3(float(value[0]), float(value[1]), float(value[2]))


func _get_active_actor() -> Node3D:
	if is_instance_valid(current_aircraft) and current_aircraft.player_controlled:
		return current_aircraft
	if is_instance_valid(current_vehicle) and current_vehicle.player_controlled:
		return current_vehicle
	return player


func _is_flying() -> bool:
	return is_instance_valid(current_aircraft) and current_aircraft.player_controlled


func _vehicle_from_snapshot(data: Dictionary) -> ArcadeVehicle:
	var saved_id := StringName(str(data.get("vehicle_id", "")))
	if not saved_id.is_empty():
		for candidate in traffic.get_enterable_vehicles():
			if candidate.vehicle_id == saved_id:
				return candidate
	var vehicle_index := int(data.get("vehicle_index", -1))
	var vehicles := traffic.get_enterable_vehicles()
	return vehicles[vehicle_index] if vehicle_index >= 0 and vehicle_index < vehicles.size() else null


func _get_city_minutes() -> float:
	return day_night.minutes if is_instance_valid(day_night) else 720.0


func _bind_map_active_actor_provider() -> void:
	map_system.set_active_target_provider(Callable(self, "_get_active_actor"))


func _recenter_camera() -> void:
	camera_rig.recenter_to_target_forward()


func _update_world_detail_anchor(anchor: Node3D) -> void:
	if not is_instance_valid(anchor):
		return
	district.set_detail_anchor(anchor)
	airport.set_detail_anchor(anchor)
	city_manager.set_detail_anchor(anchor)


func _configure_input_map() -> void:
	_add_key_action("move_forward", KEY_W)
	_add_key_action("move_back", KEY_S)
	_add_key_action("move_left", KEY_A)
	_add_key_action("move_right", KEY_D)
	_add_key_action("move_forward", KEY_UP)
	_add_key_action("move_back", KEY_DOWN)
	_add_key_action("move_left", KEY_LEFT)
	_add_key_action("move_right", KEY_RIGHT)
	_add_key_action("vehicle_forward", KEY_W)
	_add_key_action("vehicle_back", KEY_S)
	_add_key_action("vehicle_left", KEY_A)
	_add_key_action("vehicle_right", KEY_D)
	_add_key_action("sprint", KEY_SHIFT)
	_add_key_action("jump_handbrake", KEY_SPACE)
	_add_key_action("flight_descend", KEY_CTRL)
	_add_key_action("enter_exit_vehicle", KEY_E)
	_add_key_action("interact", KEY_F)
	_add_key_action("reload", KEY_R)
	_add_key_action("melee", KEY_Q)
	_add_key_action("map_toggle", KEY_M)
	_add_key_action("cycle_time_mode", KEY_T)
	_add_key_action("phone_toggle", KEY_P)
	_add_key_action("phone_next", KEY_TAB)
	_add_key_action("contract_accept", KEY_ENTER)
	_add_key_action("restart_mission", KEY_BACKSPACE)
	_add_key_action("accessibility_cycle_camera", KEY_BRACKETRIGHT)
	_add_key_action("accessibility_toggle_aim_assist", KEY_BRACKETLEFT)
	_add_key_action("garage_paint", KEY_G)
	_add_key_action("garage_handling", KEY_H)
	_add_key_action("quality_toggle", KEY_F2)
	_add_key_action("cycle_camera_view", KEY_V)
	_add_key_action("quick_save", KEY_F5)
	_add_key_action("quick_load", KEY_F9)
	_add_key_action("pause_cursor", KEY_ESCAPE)
	_add_mouse_action("aim", MOUSE_BUTTON_RIGHT)
	_add_mouse_action("fire", MOUSE_BUTTON_LEFT)
	_add_joy_axis_action("move_left", JOY_AXIS_LEFT_X, -1.0)
	_add_joy_axis_action("move_right", JOY_AXIS_LEFT_X, 1.0)
	_add_joy_axis_action("move_forward", JOY_AXIS_LEFT_Y, -1.0)
	_add_joy_axis_action("move_back", JOY_AXIS_LEFT_Y, 1.0)
	_add_joy_axis_action("vehicle_left", JOY_AXIS_LEFT_X, -1.0)
	_add_joy_axis_action("vehicle_right", JOY_AXIS_LEFT_X, 1.0)
	_add_joy_axis_action("vehicle_forward", JOY_AXIS_LEFT_Y, -1.0)
	_add_joy_axis_action("vehicle_back", JOY_AXIS_LEFT_Y, 1.0)
	_add_joy_axis_action("look_left", JOY_AXIS_RIGHT_X, -1.0)
	_add_joy_axis_action("look_right", JOY_AXIS_RIGHT_X, 1.0)
	_add_joy_axis_action("look_up", JOY_AXIS_RIGHT_Y, -1.0)
	_add_joy_axis_action("look_down", JOY_AXIS_RIGHT_Y, 1.0)
	_add_joy_button_action("jump_handbrake", JOY_BUTTON_A)
	_add_joy_button_action("flight_descend", JOY_BUTTON_RIGHT_STICK)
	_add_joy_button_action("interact", JOY_BUTTON_X)
	_add_joy_button_action("enter_exit_vehicle", JOY_BUTTON_Y)
	_add_joy_button_action("melee", JOY_BUTTON_B)
	_add_joy_button_action("map_toggle", JOY_BUTTON_BACK)
	_add_joy_button_action("phone_toggle", JOY_BUTTON_DPAD_UP)
	_add_joy_button_action("reload", JOY_BUTTON_DPAD_RIGHT)
	_add_joy_button_action("aim", JOY_BUTTON_LEFT_SHOULDER)
	_add_joy_button_action("fire", JOY_BUTTON_RIGHT_SHOULDER)


func _add_key_action(action: StringName, keycode: Key) -> void:
	if not InputMap.has_action(action):
		InputMap.add_action(action)
	for existing in InputMap.action_get_events(action):
		if existing is InputEventKey and existing.physical_keycode == keycode:
			return
	var key := InputEventKey.new()
	key.physical_keycode = keycode
	InputMap.action_add_event(action, key)


func _add_mouse_action(action: StringName, button_index: MouseButton) -> void:
	if not InputMap.has_action(action):
		InputMap.add_action(action)
	for existing in InputMap.action_get_events(action):
		if existing is InputEventMouseButton and existing.button_index == button_index:
			return
	var button := InputEventMouseButton.new()
	button.button_index = button_index
	InputMap.action_add_event(action, button)


func _add_joy_axis_action(action: StringName, axis: JoyAxis, axis_value: float) -> void:
	if not InputMap.has_action(action):
		InputMap.add_action(action)
	for existing in InputMap.action_get_events(action):
		if existing is InputEventJoypadMotion and existing.axis == axis and is_equal_approx(existing.axis_value, axis_value):
			return
	var motion := InputEventJoypadMotion.new()
	motion.axis = axis
	motion.axis_value = axis_value
	InputMap.action_add_event(action, motion)


func _add_joy_button_action(action: StringName, button_index: JoyButton) -> void:
	if not InputMap.has_action(action):
		InputMap.add_action(action)
	for existing in InputMap.action_get_events(action):
		if existing is InputEventJoypadButton and existing.button_index == button_index:
			return
	var button := InputEventJoypadButton.new()
	button.button_index = button_index
	InputMap.action_add_event(action, button)
