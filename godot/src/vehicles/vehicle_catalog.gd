class_name VehicleCatalog
extends RefCounted

static var _specs: Dictionary = {}


static func get_spec(spec_id: StringName) -> VehicleSpec:
	if _specs.is_empty():
		_build()
	return _specs.get(spec_id, _specs[&"sedan"]) as VehicleSpec


static func all_specs() -> Array[VehicleSpec]:
	if _specs.is_empty():
		_build()
	var result: Array[VehicleSpec] = []
	for spec in _specs.values():
		result.append(spec as VehicleSpec)
	return result


static func traffic_spec_ids() -> PackedStringArray:
	var ids := PackedStringArray()
	for spec in all_specs():
		if spec.traffic_eligible:
			ids.append(spec.id)
	return ids


static func _build() -> void:
	_add("sedan", "NEON SEDAN", "sedan", "res://assets/models/neon_sedan.glb", Vector3(1.82, 0.38, 4.08), true, _handling(13.0, 32.0, 10.5, 22.0, 3.2, 8.5, 1180.0), ["player", "garage", "parked"], 1.0, 0.0)
	# Kenney car-kit meshes point +Z. The visual child receives one calibrated
	# half-turn while every root stays canonical -Z for driving and traffic AI.
	_add("sports_sedan", "SPORT SEDAN", "sports", "res://assets/models/vehicles/sedan-sports.glb", Vector3(2.22, 0.42, 4.35), true, _handling(16.5, 38.0, 12.0, 27.0, 3.8, 10.2, 1260.0), ["traffic", "garage"], 1.706, PI)
	_add("sports_hatch", "SPORT HATCH", "sports", "res://assets/models/vehicles/hatchback-sports.glb", Vector3(1.85, 0.42, 4.05), true, _handling(16.0, 37.0, 12.0, 26.0, 3.9, 9.9, 1090.0), ["traffic", "garage"], 1.421, PI)
	_add("suv", "COAST SUV", "suv", "res://assets/models/vehicles/suv-luxury.glb", Vector3(2.45, 0.52, 4.65), true, _handling(14.2, 33.0, 10.0, 24.0, 2.85, 8.7, 1710.0), ["traffic", "garage", "airport"], 1.632, PI)
	_add("taxi", "CITY TAXI", "taxi", "res://assets/models/vehicles/taxi.glb", Vector3(2.32, 0.42, 4.25), true, _handling(12.6, 30.0, 10.0, 23.0, 3.0, 8.8, 1370.0), ["traffic", "taxi"], 1.545, PI)
	_add("van", "PASSENGER VAN", "van", "res://assets/models/vehicles/van.glb", Vector3(2.65, 0.55, 4.85), true, _handling(11.5, 27.0, 9.0, 22.0, 2.5, 8.4, 1830.0), ["traffic", "airport"], 1.764, PI)
	_add("delivery_van", "DELIVERY VAN", "delivery", "res://assets/models/vehicles/delivery.glb", Vector3(2.35, 0.58, 5.10), true, _handling(11.2, 26.0, 8.6, 22.0, 2.45, 8.2, 1950.0), ["traffic", "contract", "airport"], 1.569, PI)
	_add("truck", "UTILITY TRUCK", "truck", "res://assets/models/vehicles/truck.glb", Vector3(2.97, 0.66, 5.85), false, _handling(10.0, 24.0, 7.5, 21.0, 2.05, 8.9, 3150.0), ["service", "airport"], 1.983, PI)
	_add("flatbed", "FLATBED", "truck", "res://assets/models/vehicles/truck-flat.glb", Vector3(3.25, 0.66, 5.95), false, _handling(10.0, 24.0, 7.5, 21.0, 1.95, 8.7, 3320.0), ["service", "airport"], 2.168, PI)
	_add("garbage", "SANITATION TRUCK", "truck", "res://assets/models/vehicles/garbage-truck.glb", Vector3(2.88, 0.72, 6.20), false, _handling(9.2, 22.0, 7.0, 20.0, 1.75, 9.2, 3560.0), ["service"], 1.797, PI)
	_add("ambulance", "AMBULANCE", "emergency", "res://assets/models/vehicles/ambulance.glb", Vector3(2.47, 0.62, 5.35), false, _handling(14.8, 34.0, 10.8, 25.0, 2.8, 9.1, 1920.0), ["emergency", "airport"], 1.646, PI)
	_add("police", "POLICE CRUISER", "emergency", "res://assets/models/vehicles/police.glb", Vector3(2.07, 0.44, 4.32), true, _handling(15.0, 35.0, 11.0, 26.0, 3.35, 9.6, 1420.0), ["traffic", "police"], 1.382, PI)


static func _handling(acceleration: float, top_speed: float, reverse: float, brake: float, steering: float, grip: float, vehicle_mass: float) -> Dictionary:
	return {
		"engine_acceleration": acceleration, "maximum_speed": top_speed, "reverse_acceleration": reverse,
		"brake_acceleration": brake, "steering_response": steering, "lateral_grip": grip, "mass": vehicle_mass,
	}


static func _add(id: String, display_name: String, vehicle_class: String, model_path: String, collider: Vector3, traffic: bool, handling: Dictionary, roles: Array, visual_scale: float, visual_yaw: float) -> void:
	_specs[StringName(id)] = VehicleSpec.new({
		"id": id, "display_name": display_name, "class_name": vehicle_class,
		"model_path": model_path, "collider_size": collider, "traffic_eligible": traffic,
		"parked_roles": roles, "visual_scale": visual_scale, "visual_yaw": visual_yaw,
		"handling": handling,
	})
