class_name VehicleSpec
extends RefCounted

var id: StringName = &"sedan"
var display_name: String = "SEDAN"
var vehicle_class: String = "sedan"
var model_path: String = ""
var collider_size: Vector3 = Vector3(1.82, 0.38, 4.08)
var visual_scale: float = 1.0
var visual_yaw: float = 0.0
var traffic_eligible: bool = false
var parked_roles: PackedStringArray = PackedStringArray()
var handling: Dictionary = {}


func _init(data: Dictionary = {}) -> void:
	id = StringName(str(data.get("id", "sedan")))
	display_name = str(data.get("display_name", "SEDAN"))
	vehicle_class = str(data.get("class_name", "sedan"))
	model_path = str(data.get("model_path", ""))
	var raw_collider: Variant = data.get("collider_size", collider_size)
	if raw_collider is Vector3:
		collider_size = raw_collider
	visual_scale = float(data.get("visual_scale", 1.0))
	visual_yaw = float(data.get("visual_yaw", 0.0))
	traffic_eligible = bool(data.get("traffic_eligible", false))
	var raw_roles: Variant = data.get("parked_roles", [])
	if raw_roles is Array:
		parked_roles = PackedStringArray(raw_roles)
	var raw_handling: Variant = data.get("handling", {})
	if raw_handling is Dictionary:
		handling = raw_handling.duplicate(true)
