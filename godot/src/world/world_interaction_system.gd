class_name WorldInteractionSystem
extends Node3D

signal interacted(interaction_id: StringName)
signal notification_requested(message: String)

const SHOP_POSITION := Vector3(-15.0, 0.3, 33.0)
const GARAGE_POSITION := Vector3(34.0, 0.3, 68.0)

var player: RookController
var combat: CombatSystem
var vehicle_provider: Callable
var money := 250
var _markers: Dictionary = {}
var owned_vehicle_ids: Dictionary = {}


func setup(player_value: RookController, combat_value: CombatSystem, vehicle_provider_value: Callable) -> void:
	player = player_value
	combat = combat_value
	vehicle_provider = vehicle_provider_value
	_build_marker(&"shop", SHOP_POSITION, Color("ffcf70"), "NIGHT MARKET")
	_build_marker(&"garage", GARAGE_POSITION, Color("58e3d6"), "MERIDIAN MOTORS")


func _unhandled_input(event: InputEvent) -> void:
	if event.is_action_pressed("interact"):
		interact_nearest()
	elif event.is_action_pressed("garage_paint"):
		garage_paint()
	elif event.is_action_pressed("garage_handling"):
		garage_handling()


func interact_nearest() -> StringName:
	var id := nearest_interaction()
	if id.is_empty():
		return StringName()
	if id == &"shop":
		if money >= 50 and combat.reserve_ammo < 96:
			money -= 50
			combat.reserve_ammo = mini(combat.reserve_ammo + 24, 96)
			notification_requested.emit("AMMUNITION RESTOCKED  -$50")
		else:
			notification_requested.emit("NIGHT MARKET: AMMO FULL OR NOT ENOUGH CASH")
	elif id == &"garage":
		var current_vehicle := vehicle_provider.call() as ArcadeVehicle
		if current_vehicle:
			if not current_vehicle.owned:
				current_vehicle.claim_ownership()
				owned_vehicle_ids[current_vehicle.vehicle_id] = true
				notification_requested.emit("VEHICLE REGISTERED  //  %s" % current_vehicle.vehicle_id.to_upper())
			else:
				current_vehicle.repair()
				notification_requested.emit("VEHICLE REPAIRED  //  %s" % current_vehicle.garage_summary())
		else:
			notification_requested.emit("BRING A VEHICLE INTO THE GARAGE")
	interacted.emit(id)
	return id


func garage_paint() -> bool:
	if nearest_interaction() != &"garage":
		return false
	var current_vehicle := vehicle_provider.call() as ArcadeVehicle
	if not current_vehicle:
		notification_requested.emit("BRING A VEHICLE INTO THE GARAGE")
		return false
	if not current_vehicle.owned:
		current_vehicle.claim_ownership()
		owned_vehicle_ids[current_vehicle.vehicle_id] = true
	var paint_name := current_vehicle.cycle_paint()
	notification_requested.emit("PAINT APPLIED  //  %s" % paint_name)
	return true


func garage_handling() -> bool:
	if nearest_interaction() != &"garage":
		return false
	var current_vehicle := vehicle_provider.call() as ArcadeVehicle
	if not current_vehicle:
		notification_requested.emit("BRING A VEHICLE INTO THE GARAGE")
		return false
	if not current_vehicle.owned:
		current_vehicle.claim_ownership()
		owned_vehicle_ids[current_vehicle.vehicle_id] = true
	var preset := current_vehicle.cycle_handling()
	notification_requested.emit("HANDLING PRESET  //  %s" % preset)
	return true


func nearest_interaction() -> StringName:
	var origin := player.global_position
	var current_vehicle := vehicle_provider.call() as ArcadeVehicle
	if current_vehicle:
		origin = current_vehicle.global_position
	var nearest := StringName()
	var nearest_distance := 4.5
	for id in _markers:
		var marker := _markers[id] as Node3D
		var distance := origin.distance_to(marker.global_position)
		if distance < nearest_distance:
			nearest = id as StringName
			nearest_distance = distance
	return nearest


func prompt_text() -> String:
	var id := nearest_interaction()
	if id == &"shop":
		return "F  NIGHT MARKET  //  AMMO $50"
	if id == &"garage":
		return "F REGISTER / REPAIR   G PAINT   H HANDLING"
	var npc_line := _nearest_npc_line()
	if not npc_line.is_empty():
		return "F  TALK  //  %s" % npc_line
	return ""


func serialize() -> Dictionary:
	return {"money": money, "owned_vehicle_ids": owned_vehicle_ids.keys()}


func apply_save(data: Dictionary) -> void:
	money = int(data.get("money", money))
	owned_vehicle_ids.clear()
	for vehicle_id in data.get("owned_vehicle_ids", []) as Array:
		owned_vehicle_ids[str(vehicle_id)] = true
	for node in get_tree().get_nodes_in_group("enterable_vehicle"):
		var vehicle := node as ArcadeVehicle
		if is_instance_valid(vehicle):
			vehicle.owned = owned_vehicle_ids.has(vehicle.vehicle_id)


func garage_roster() -> String:
	if owned_vehicle_ids.is_empty():
		return "NO OWNED VEHICLES"
	var ids: Array[String] = []
	for vehicle_id in owned_vehicle_ids:
		ids.append(str(vehicle_id).replace("_", " ").to_upper())
	return "GARAGE: " + ", ".join(ids)


func _nearest_npc_line() -> String:
	var nearest: PedestrianAgent
	var nearest_distance := 3.2
	for node in get_tree().get_nodes_in_group("pedestrians"):
		var agent := node as PedestrianAgent
		if not is_instance_valid(agent) or not agent.active:
			continue
		var distance := player.global_position.distance_to(agent.global_position)
		if distance < nearest_distance:
			nearest = agent
			nearest_distance = distance
	return nearest.ambient_line() if nearest else ""


func _build_marker(id: StringName, pos: Vector3, color: Color, label_text: String) -> void:
	var root := Node3D.new()
	root.name = String(id).to_pascal_case() + "Interaction"
	root.position = pos
	add_child(root)
	var ring := MeshInstance3D.new()
	var torus := TorusMesh.new()
	torus.inner_radius = 1.0
	torus.outer_radius = 1.16
	torus.rings = 20
	torus.ring_segments = 10
	var material := StandardMaterial3D.new()
	material.albedo_color = color
	material.emission_enabled = true
	material.emission = color
	material.emission_energy_multiplier = 2.5
	torus.material = material
	ring.mesh = torus
	ring.rotation.x = PI * 0.5
	root.add_child(ring)
	var label := Label3D.new()
	label.text = label_text
	label.position.y = 2.35
	label.font_size = 48
	label.pixel_size = 0.008
	label.modulate = color
	label.outline_size = 8
	root.add_child(label)
	_markers[id] = root
