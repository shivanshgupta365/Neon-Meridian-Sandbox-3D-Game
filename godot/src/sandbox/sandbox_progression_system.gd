class_name SandboxProgressionSystem
extends Node3D

signal notification_requested(message: String)
signal progression_changed()

const DISTRICTS := ["Neon Strand", "Meridian Centro", "Sol Mercado", "Iron Harbor", "Cypress Reach", "Suncrest", "Meridian Airport", "Vice Bay", "Ironworks"]
const CONTACTS := [
	{"name": "MARA VALE", "role": "COURIER NETWORK", "contract": "courier"},
	{"name": "NIA SATO", "role": "TAXI UNION", "contract": "taxi"},
	{"name": "AXEL REED", "role": "STREET CIRCUIT", "contract": "race"},
	{"name": "IRIS VENN", "role": "CITY INTEL", "contract": "investigation"},
	{"name": "DAX MERROW", "role": "HARBOR RUNNERS", "contract": "chase"},
	{"name": "ROSA CALDER", "role": "COMMUNITY WATCH", "contract": "defense"},
	{"name": "ELI VOSS", "role": "AIRPORT LOGISTICS", "contract": "airport_relay"},
	{"name": "LYRA QUILL", "role": "STARLIGHT ATELIER", "contract": "bay_relay"},
	{"name": "TORR VALE", "role": "IRON HOLDOUT", "contract": "iron_holdout"},
]
const CONTRACTS := {
	"courier": {"title": "NIGHT COURIER", "district": "Neon Strand", "requires_vehicle": true, "reward": 140, "reputation": 12, "waypoints": [Vector3(-43, 0.25, 73), Vector3(25, 0.25, 70)]},
	"taxi": {"title": "LATE FARE", "district": "Sol Mercado", "requires_vehicle": true, "reward": 165, "reputation": 14, "waypoints": [Vector3(-48, 0.25, -52), Vector3(18, 0.25, 64), Vector3(-48, 0.25, 54)]},
	"race": {"title": "NEON CIRCUIT", "district": "Meridian Centro", "requires_vehicle": true, "reward": 230, "reputation": 20, "time_limit": 80.0, "waypoints": [Vector3(18, 0.25, -72), Vector3(-48, 0.25, -72), Vector3(-48, 0.25, 72), Vector3(18, 0.25, 72)]},
	"investigation": {"title": "SIGNAL TRACE", "district": "Neon Strand", "requires_vehicle": false, "reward": 110, "reputation": 10, "waypoints": [Vector3(-66, 0.25, -28), Vector3(47, 0.25, -28)]},
	"chase": {"title": "HARBOR PURSUIT", "district": "Iron Harbor", "requires_vehicle": true, "reward": 260, "reputation": 22, "time_limit": 75.0, "waypoints": [Vector3(18, 0.25, -76), Vector3(-48, 0.25, 8), Vector3(18, 0.25, 76)]},
	"defense": {"title": "KEEP THE LIGHTS ON", "district": "Neon Strand", "requires_vehicle": false, "reward": 190, "reputation": 18, "hold_seconds": 14.0, "waypoints": [Vector3(52, 0.25, -25)]},
	"airport_relay": {"title": "AIRPORT RELAY", "district": "Meridian Airport", "requires_vehicle": true, "reward": 320, "reputation": 24, "time_limit": 140.0, "waypoints": [Vector3(-43, 0.25, 73), AirportDistrict.CARGO_BAY_POSITION, Vector3(-15, 0.25, 47)]},
	"bay_relay": {"title": "BAYLIGHT RUN", "district": "Vice Bay", "requires_vehicle": false, "reward": 180, "reputation": 18, "waypoints": [Vector3(-390, 0.25, -170), Vector3(-345, 0.25, -290), Vector3(-250, 0.25, -185)]},
	"iron_holdout": {"title": "FOUNDRY HOLDOUT", "district": "Ironworks", "requires_vehicle": false, "reward": 240, "reputation": 22, "hold_seconds": 18.0, "waypoints": [Vector3(565, 0.25, 55)]},
}
const COLLECTIBLE_POSITIONS := [
	Vector3(-68, 0.4, -72), Vector3(-68, 0.4, 58), Vector3(-32, 0.4, -64), Vector3(-32, 0.4, 72),
	Vector3(6, 0.4, -58), Vector3(30, 0.4, 64), Vector3(64, 0.4, 44), Vector3(62, 0.4, -54),
]

var player: RookController
var actor_provider: Callable
var interactions: WorldInteractionSystem
var reputation: Dictionary = {}
var completed_contracts: Dictionary = {}
var collected_ids: Dictionary = {}
var selected_contact_index := 0
var phone_open := false
var active_contract_id := StringName()
var contract_checkpoint := 0
var contract_elapsed := 0.0
var _contract_marker: Node3D
var _collectibles: Array[Node3D] = []


func setup(player_value: RookController, actor_provider_value: Callable, interactions_value: WorldInteractionSystem) -> void:
	player = player_value
	actor_provider = actor_provider_value
	interactions = interactions_value
	for district in DISTRICTS:
		reputation[district] = 0
	_build_contract_marker()
	_build_collectibles()


func _unhandled_input(event: InputEvent) -> void:
	if event.is_action_pressed("phone_toggle"):
		phone_open = not phone_open
		notification_requested.emit(phone_summary())
		progression_changed.emit()
		get_viewport().set_input_as_handled()
	elif phone_open and event.is_action_pressed("phone_next"):
		selected_contact_index = (selected_contact_index + 1) % CONTACTS.size()
		notification_requested.emit(phone_summary())
		progression_changed.emit()
		get_viewport().set_input_as_handled()
	elif phone_open and event.is_action_pressed("contract_accept"):
		start_selected_contract()
		get_viewport().set_input_as_handled()


func _physics_process(delta: float) -> void:
	_collect_nearby_tokens()
	_update_active_contract(delta)


func phone_summary() -> String:
	var contact: Dictionary = CONTACTS[selected_contact_index]
	var contract: Dictionary = CONTRACTS[contact["contract"]]
	return "PHONE  //  %s  //  %s  //  ENTER ACCEPT" % [contact["name"], contract["title"]]


func phone_detail() -> String:
	var contact: Dictionary = CONTACTS[selected_contact_index]
	var contract: Dictionary = CONTRACTS[contact["contract"]]
	var state := "ACTIVE: %s" % contract_objective() if not active_contract_id.is_empty() else "ENTER ACCEPTS SELECTED CONTRACT"
	return "%s // %s\n%s\n%s" % [contact["name"], contact["role"], contract["title"], state]


func contract_objective() -> String:
	if active_contract_id.is_empty():
		return "No contract active. P opens contacts."
	var contract: Dictionary = CONTRACTS[active_contract_id]
	var waypoint_count: int = (contract["waypoints"] as Array).size()
	if active_contract_id == &"defense":
		return "%s // hold %.0fs" % [contract["title"], maxf(float(contract["hold_seconds"]) - contract_elapsed, 0.0)]
	var timer_text := " // %.0fs" % maxf(float(contract["time_limit"]) - contract_elapsed, 0.0) if contract.has("time_limit") else ""
	return "%s // checkpoint %d/%d%s" % [contract["title"], contract_checkpoint + 1, waypoint_count, timer_text]


func reputation_summary() -> String:
	return "STRAND REP %02d  //  MERIDIAN %02d" % [int(reputation.get("Neon Strand", 0)), int(reputation.get("Meridian Centro", 0))]


func start_selected_contract() -> bool:
	var contact: Dictionary = CONTACTS[selected_contact_index]
	return start_contract(StringName(contact["contract"]))


func start_contract(contract_id: StringName) -> bool:
	if not CONTRACTS.has(contract_id):
		return false
	active_contract_id = contract_id
	contract_checkpoint = 0
	contract_elapsed = 0.0
	_update_contract_marker()
	var contract: Dictionary = CONTRACTS[active_contract_id]
	notification_requested.emit("CONTRACT ACCEPTED  //  %s" % contract["title"])
	progression_changed.emit()
	return true


func fail_active_contract(reason: String) -> void:
	if active_contract_id.is_empty():
		return
	var contract: Dictionary = CONTRACTS[active_contract_id]
	notification_requested.emit("CONTRACT FAILED  //  %s  //  P TO RETRY" % reason)
	active_contract_id = StringName()
	_contract_marker.visible = false
	progression_changed.emit()


func _update_active_contract(delta: float) -> void:
	if active_contract_id.is_empty():
		return
	var contract: Dictionary = CONTRACTS[active_contract_id]
	var actor := _active_actor()
	if not is_instance_valid(actor):
		return
	if bool(contract.get("requires_vehicle", false)) and not actor is ArcadeVehicle:
		return
	contract_elapsed += delta
	if contract.has("time_limit") and contract_elapsed > float(contract["time_limit"]):
		fail_active_contract("TIME EXPIRED")
		return
	var waypoints: Array = contract["waypoints"] as Array
	var target: Vector3 = waypoints[contract_checkpoint] as Vector3
	var reach_distance := 8.0 if actor is ArcadeVehicle else 4.0
	if actor.global_position.distance_to(target) > reach_distance:
		return
	if active_contract_id == &"defense":
		if contract_elapsed < float(contract["hold_seconds"]):
			return
		_complete_active_contract()
		return
	contract_checkpoint += 1
	if contract_checkpoint >= waypoints.size():
		_complete_active_contract()
	else:
		_update_contract_marker()
		notification_requested.emit("CONTRACT CHECKPOINT %d/%d" % [contract_checkpoint, waypoints.size()])
		progression_changed.emit()


func _complete_active_contract() -> void:
	var contract: Dictionary = CONTRACTS[active_contract_id]
	var district_name: String = contract["district"]
	completed_contracts[active_contract_id] = int(completed_contracts.get(active_contract_id, 0)) + 1
	reputation[district_name] = int(reputation.get(district_name, 0)) + int(contract["reputation"])
	if is_instance_valid(interactions):
		interactions.money += int(contract["reward"])
	notification_requested.emit("CONTRACT COMPLETE  +$%d  +%d %s REP" % [int(contract["reward"]), int(contract["reputation"]), district_name.to_upper()])
	active_contract_id = StringName()
	_contract_marker.visible = false
	progression_changed.emit()


func _collect_nearby_tokens() -> void:
	var actor := _active_actor()
	if not is_instance_valid(actor):
		return
	for index in range(_collectibles.size()):
		if collected_ids.has(index):
			continue
		var token := _collectibles[index]
		if actor.global_position.distance_to(token.global_position) > 2.0:
			continue
		collected_ids[index] = true
		token.visible = false
		if is_instance_valid(interactions):
			interactions.money += 25
		reputation["Neon Strand"] = int(reputation.get("Neon Strand", 0)) + 2
		notification_requested.emit("INTEL CACHE FOUND  +$25  +2 NEON STRAND REP")
		progression_changed.emit()


func _active_actor() -> Node3D:
	if actor_provider.is_valid():
		var actor: Variant = actor_provider.call()
		if actor is Node3D and is_instance_valid(actor):
			return actor
	return player


func serialize() -> Dictionary:
	return {
		"reputation": reputation.duplicate(true),
		"completed_contracts": completed_contracts.duplicate(true),
		"collected_ids": collected_ids.keys(),
		"selected_contact_index": selected_contact_index,
		"active_contract_id": str(active_contract_id),
		"contract_checkpoint": contract_checkpoint,
		"contract_elapsed": contract_elapsed,
	}


func apply_save(data: Dictionary) -> void:
	if data.get("reputation") is Dictionary:
		for district in DISTRICTS:
			reputation[district] = maxi(int((data["reputation"] as Dictionary).get(district, reputation.get(district, 0))), 0)
	if data.get("completed_contracts") is Dictionary:
		completed_contracts = (data["completed_contracts"] as Dictionary).duplicate(true)
	selected_contact_index = clampi(int(data.get("selected_contact_index", selected_contact_index)), 0, CONTACTS.size() - 1)
	var saved_contract_id := StringName(str(data.get("active_contract_id", "")))
	active_contract_id = saved_contract_id if CONTRACTS.has(saved_contract_id) else StringName()
	contract_checkpoint = 0
	contract_elapsed = 0.0
	if not active_contract_id.is_empty():
		var contract: Dictionary = CONTRACTS[active_contract_id]
		contract_checkpoint = clampi(int(data.get("contract_checkpoint", 0)), 0, (contract["waypoints"] as Array).size() - 1)
		contract_elapsed = maxf(float(data.get("contract_elapsed", 0.0)), 0.0)
	collected_ids.clear()
	for id_value in data.get("collected_ids", []) as Array:
		var id := int(id_value)
		if id >= 0 and id < _collectibles.size():
			collected_ids[id] = true
			_collectibles[id].visible = false
	_update_contract_marker()
	progression_changed.emit()


func _build_contract_marker() -> void:
	_contract_marker = Node3D.new()
	_contract_marker.name = "ContractTarget"
	add_child(_contract_marker)
	var ring := MeshInstance3D.new()
	var torus := TorusMesh.new()
	torus.inner_radius = 1.3
	torus.outer_radius = 1.5
	torus.rings = 18
	torus.ring_segments = 10
	var material := StandardMaterial3D.new()
	material.albedo_color = Color("4fe6ed")
	material.emission_enabled = true
	material.emission = Color("39dbe8")
	material.emission_energy_multiplier = 3.0
	torus.material = material
	ring.mesh = torus
	ring.rotation.x = PI * 0.5
	_contract_marker.add_child(ring)
	_contract_marker.visible = false


func _update_contract_marker() -> void:
	if active_contract_id.is_empty():
		_contract_marker.visible = false
		return
	var contract: Dictionary = CONTRACTS[active_contract_id]
	var target: Vector3 = (contract["waypoints"] as Array)[contract_checkpoint] as Vector3
	_contract_marker.global_position = target
	_contract_marker.visible = true


func _build_collectibles() -> void:
	for index in range(COLLECTIBLE_POSITIONS.size()):
		var root := Node3D.new()
		root.name = "IntelCache_%02d" % index
		root.position = COLLECTIBLE_POSITIONS[index]
		add_child(root)
		var mesh := MeshInstance3D.new()
		var box := BoxMesh.new()
		box.size = Vector3(0.5, 0.5, 0.5)
		var material := StandardMaterial3D.new()
		material.albedo_color = Color("ffcf70")
		material.emission_enabled = true
		material.emission = Color("ff9f43")
		material.emission_energy_multiplier = 2.8
		box.material = material
		mesh.mesh = box
		root.add_child(mesh)
		_collectibles.append(root)
