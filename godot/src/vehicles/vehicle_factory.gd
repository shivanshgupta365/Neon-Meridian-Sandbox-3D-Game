class_name VehicleFactory
extends RefCounted

static func spawn(spec_id: StringName, spawn_data: Dictionary = {}) -> ArcadeVehicle:
	var spec: VehicleSpec = VehicleCatalog.get_spec(spec_id)
	var vehicle := ArcadeVehicle.new()
	vehicle.configure_spec(spec)
	vehicle.vehicle_id = StringName(str(spawn_data.get("vehicle_id", spec_id)))
	var raw_position: Variant = spawn_data.get("position", Vector3.ZERO)
	if raw_position is Vector3:
		vehicle.position = raw_position
	vehicle.rotation.y = float(spawn_data.get("yaw", 0.0))
	vehicle.owned = bool(spawn_data.get("owned", false))
	vehicle.paint_index = int(spawn_data.get("paint_index", 0))
	vehicle.handling_index = int(spawn_data.get("handling_index", 0))
	return vehicle
