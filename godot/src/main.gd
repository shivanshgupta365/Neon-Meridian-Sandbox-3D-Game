extends Node3D

var district: BenchmarkDistrict
var player: RookController
var vehicle: ArcadeVehicle
var camera_rig: ThirdPersonCamera
var day_night: DayNightSystem
var hud: GameHUD
var traffic: TrafficSystem
var current_vehicle: ArcadeVehicle


func _ready() -> void:
	_configure_input_map()
	district = BenchmarkDistrict.new()
	add_child(district)

	day_night = DayNightSystem.new()
	add_child(day_night)
	day_night.setup(self)

	player = RookController.new()
	player.position = Vector3(-43.0, 0.25, 24.0)
	add_child(player)

	vehicle = ArcadeVehicle.new()
	vehicle.position = Vector3(-48.0, 1.2, 10.0)
	vehicle.rotation.y = 0.0
	add_child(vehicle)

	traffic = TrafficSystem.new()
	add_child(traffic)
	traffic.setup(self, player)

	camera_rig = ThirdPersonCamera.new()
	add_child(camera_rig)
	player.camera_rig = camera_rig
	camera_rig.set_target(player, 1.48, false)

	hud = GameHUD.new()
	add_child(hud)
	hud.setup(player, vehicle, day_night, camera_rig)


func _unhandled_input(event: InputEvent) -> void:
	if event.is_action_pressed("enter_exit_vehicle"):
		if current_vehicle and current_vehicle.player_controlled:
			_exit_vehicle()
		else:
			var nearest := _nearest_enterable_vehicle()
			if nearest:
				_enter_vehicle(nearest)


func _enter_vehicle(target_vehicle: ArcadeVehicle) -> void:
	current_vehicle = target_vehicle
	traffic.release_vehicle(target_vehicle)
	player.set_control_active(false)
	target_vehicle.set_player_controlled(true)
	camera_rig.set_target(target_vehicle, 1.15, true)
	hud.vehicle = target_vehicle


func _exit_vehicle() -> void:
	current_vehicle.set_player_controlled(false)
	player.global_position = current_vehicle.exit_position()
	player.rotation.y = current_vehicle.rotation.y
	player.set_control_active(true)
	camera_rig.set_target(player, 1.48, false)
	current_vehicle = null
	hud.vehicle = vehicle


func _nearest_enterable_vehicle() -> ArcadeVehicle:
	var candidates: Array[ArcadeVehicle] = [vehicle]
	candidates.append_array(traffic.get_vehicles())
	var nearest: ArcadeVehicle
	var nearest_distance := 4.2
	for candidate in candidates:
		var distance := player.global_position.distance_to(candidate.global_position)
		if distance < nearest_distance:
			nearest = candidate
			nearest_distance = distance
	return nearest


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
	_add_key_action("enter_exit_vehicle", KEY_E)
	_add_key_action("pause_cursor", KEY_ESCAPE)


func _add_key_action(action: StringName, keycode: Key) -> void:
	if not InputMap.has_action(action):
		InputMap.add_action(action)
	for existing in InputMap.action_get_events(action):
		if existing is InputEventKey and existing.physical_keycode == keycode:
			return
	var key := InputEventKey.new()
	key.physical_keycode = keycode
	InputMap.action_add_event(action, key)
