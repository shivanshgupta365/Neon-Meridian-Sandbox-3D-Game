class_name SaveSystem
extends Node

signal notification_requested(message: String)

const SAVE_VERSION := 1
const DEFAULT_PATH := "user://neon_meridian_save_v1.json"

var save_path := DEFAULT_PATH
var player: RookController
var day_night: DayNightSystem
var combat: CombatSystem
var interactions: WorldInteractionSystem
var wanted: WantedSystem
var mission: MissionSystem
var driving_state_provider: Callable
var driving_state_restorer: Callable
var driving_state_validator: Callable
var sandbox: SandboxProgressionSystem
var accessibility: AccessibilitySystem


func setup(player_value: RookController, day_night_value: DayNightSystem, combat_value: CombatSystem, interaction_value: WorldInteractionSystem, wanted_value: WantedSystem, mission_value: MissionSystem, driving_state_provider_value: Callable = Callable(), driving_state_restorer_value: Callable = Callable(), driving_state_validator_value: Callable = Callable(), sandbox_value: SandboxProgressionSystem = null, accessibility_value: AccessibilitySystem = null) -> void:
	player = player_value
	day_night = day_night_value
	combat = combat_value
	interactions = interaction_value
	wanted = wanted_value
	mission = mission_value
	driving_state_provider = driving_state_provider_value
	driving_state_restorer = driving_state_restorer_value
	driving_state_validator = driving_state_validator_value
	sandbox = sandbox_value
	accessibility = accessibility_value


func _unhandled_input(event: InputEvent) -> void:
	if event.is_action_pressed("quick_save"):
		save_game()
	elif event.is_action_pressed("quick_load"):
		load_game()


func snapshot() -> Dictionary:
	var data := {
		"version": SAVE_VERSION,
		"city": "neon_strand_benchmark",
		"player": {
			"position": [player.global_position.x, player.global_position.y, player.global_position.z],
			"yaw": player.rotation.y,
			"health": player.health,
		},
		"time_minutes": day_night.minutes,
		"combat": {"magazine": combat.magazine, "reserve_ammo": combat.reserve_ammo},
		"economy": interactions.serialize(),
		"wanted": wanted.serialize(),
		"mission": mission.serialize(),
	}
	if is_instance_valid(sandbox):
		data["sandbox"] = sandbox.serialize()
	if is_instance_valid(accessibility):
		data["accessibility"] = accessibility.serialize()
	if driving_state_provider.is_valid():
		data["driving"] = driving_state_provider.call()
	return data


func apply_snapshot(data: Dictionary) -> bool:
	if not _is_valid_snapshot(data):
		return false
	var player_data := data.get("player", {}) as Dictionary
	var position_data := player_data.get("position", []) as Array
	if position_data.size() == 3:
		player.global_position = Vector3(float(position_data[0]), float(position_data[1]), float(position_data[2]))
	player.rotation.y = float(player_data.get("yaw", player.rotation.y))
	player.health = clampf(float(player_data.get("health", player.max_health)), 1.0, player.max_health)
	day_night.minutes = fposmod(float(data.get("time_minutes", day_night.minutes)), 1440.0)
	var combat_data := data.get("combat", {}) as Dictionary
	combat.magazine = clampi(int(combat_data.get("magazine", combat.magazine)), 0, CombatSystem.MAGAZINE_SIZE)
	combat.reserve_ammo = maxi(int(combat_data.get("reserve_ammo", combat.reserve_ammo)), 0)
	interactions.apply_save(data.get("economy", {}) as Dictionary)
	wanted.apply_save(data.get("wanted", {}) as Dictionary)
	mission.apply_save(data.get("mission", {}) as Dictionary)
	if is_instance_valid(sandbox):
		sandbox.apply_save(data.get("sandbox", {}) as Dictionary)
	if is_instance_valid(accessibility):
		accessibility.apply_save(data.get("accessibility", {}) as Dictionary)
	# SaveGameV1 files predate the optional driving section and remain valid on-foot saves.
	var driving_data: Variant = data.get("driving", {})
	if driving_state_restorer.is_valid():
		if not driving_data is Dictionary or not bool(driving_state_restorer.call(driving_data as Dictionary)):
			return false
	return true


func _is_valid_snapshot(data: Dictionary) -> bool:
	if int(data.get("version", 0)) != SAVE_VERSION:
		return false
	var player_data: Variant = data.get("player", {})
	if not player_data is Dictionary:
		return false
	var position_data: Variant = (player_data as Dictionary).get("position", [])
	if not position_data is Array or (position_data as Array).size() != 3:
		return false
	for component in position_data as Array:
		if not _is_finite_number(component):
			return false
	if not _is_finite_number((player_data as Dictionary).get("yaw", 0.0)) or not _is_finite_number((player_data as Dictionary).get("health", 0.0)):
		return false
	if not _is_finite_number(data.get("time_minutes", 0.0)):
		return false
	for key in ["combat", "economy", "wanted", "mission", "sandbox", "accessibility"]:
		if data.has(key) and not data[key] is Dictionary:
			return false
	var driving_data: Variant = data.get("driving", {})
	if not driving_data is Dictionary:
		return false
	if driving_state_validator.is_valid() and not driving_state_validator.call(driving_data as Dictionary):
		return false
	return true


func _is_finite_number(value: Variant) -> bool:
	return (value is float or value is int) and is_finite(float(value))


func save_game() -> bool:
	var file := FileAccess.open(save_path, FileAccess.WRITE)
	if not file:
		notification_requested.emit("SAVE FAILED")
		return false
	file.store_string(JSON.stringify(snapshot(), "  "))
	file.close()
	notification_requested.emit("GAME SAVED")
	return true


func load_game() -> bool:
	if not FileAccess.file_exists(save_path):
		notification_requested.emit("NO SAVE FOUND")
		return false
	var file := FileAccess.open(save_path, FileAccess.READ)
	if not file:
		notification_requested.emit("LOAD FAILED")
		return false
	var parsed: Variant = JSON.parse_string(file.get_as_text())
	file.close()
	if not parsed is Dictionary or not apply_snapshot(parsed as Dictionary):
		notification_requested.emit("SAVE IS INVALID OR INCOMPATIBLE")
		return false
	notification_requested.emit("GAME LOADED")
	return true
