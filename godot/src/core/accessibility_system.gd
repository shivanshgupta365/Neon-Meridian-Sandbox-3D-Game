class_name AccessibilitySystem
extends Node

signal settings_changed(summary: String)

const CAMERA_SENSITIVITY_PRESETS := [0.68, 1.0, 1.34]
const CAMERA_SENSITIVITY_NAMES := ["LOW", "STANDARD", "HIGH"]

var camera_rig: ThirdPersonCamera
var combat: CombatSystem
var sensitivity_index := 1
var aim_assist_enabled := true


func setup(camera_value: ThirdPersonCamera, combat_value: CombatSystem) -> void:
	camera_rig = camera_value
	combat = combat_value
	_apply_settings()


func _unhandled_input(event: InputEvent) -> void:
	if event.is_action_pressed("accessibility_cycle_camera"):
		cycle_camera_sensitivity()
		get_viewport().set_input_as_handled()
	elif event.is_action_pressed("accessibility_toggle_aim_assist"):
		toggle_aim_assist()
		get_viewport().set_input_as_handled()


func summary() -> String:
	return "CAM %s  //  AIM %s" % [CAMERA_SENSITIVITY_NAMES[sensitivity_index], "ON" if aim_assist_enabled else "OFF"]


func cycle_camera_sensitivity() -> void:
	sensitivity_index = (sensitivity_index + 1) % CAMERA_SENSITIVITY_PRESETS.size()
	_apply_settings()


func toggle_aim_assist() -> void:
	aim_assist_enabled = not aim_assist_enabled
	_apply_settings()


func serialize() -> Dictionary:
	return {
		"sensitivity_index": sensitivity_index,
		"aim_assist_enabled": aim_assist_enabled,
		"camera_views": camera_rig.serialize_views() if is_instance_valid(camera_rig) else {}
	}


func apply_save(data: Dictionary) -> void:
	sensitivity_index = clampi(int(data.get("sensitivity_index", sensitivity_index)), 0, CAMERA_SENSITIVITY_PRESETS.size() - 1)
	aim_assist_enabled = bool(data.get("aim_assist_enabled", aim_assist_enabled))
	var views: Variant = data.get("camera_views", {})
	if views is Dictionary and is_instance_valid(camera_rig):
		camera_rig.apply_views(views)
	_apply_settings()


func _apply_settings() -> void:
	if is_instance_valid(camera_rig):
		camera_rig.accessibility_sensitivity_multiplier = CAMERA_SENSITIVITY_PRESETS[sensitivity_index]
	if is_instance_valid(combat):
		combat.aim_assist_enabled = aim_assist_enabled
	settings_changed.emit(summary())
