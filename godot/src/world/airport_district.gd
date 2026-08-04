class_name AirportDistrict
extends Node3D

const AIRPORT_CENTER := Vector3(322.0, 0.0, 0.0)
const TERMINAL_POSITION := Vector3(244.0, 0.3, 52.0)
const CARGO_BAY_POSITION := Vector3(258.0, 0.3, -48.0)
const ACTIVATION_ENTER_DISTANCE := 290.0
const ACTIVATION_EXIT_DISTANCE := 360.0
const PRELOAD_DISTANCE := 420.0

var _detail_anchor: Node3D
var _elapsed := 0.0
var _activation_root: Node3D
var _district_active := true
var _activation_enter_distance := ACTIVATION_ENTER_DISTANCE
var _activation_exit_distance := ACTIVATION_EXIT_DISTANCE
var _preload_distance := PRELOAD_DISTANCE
var _collision_state: Dictionary = {}
var _flyable_plane_collision_state: Dictionary = {}
var _asphalt: StandardMaterial3D
var _concrete: StandardMaterial3D
var _marking: StandardMaterial3D
var _terminal: StandardMaterial3D
var _glass: StandardMaterial3D
var _warning: StandardMaterial3D
var flyable_plane: FlyableAircraft


func _ready() -> void:
	name = "MeridianAirport"
	_activation_root = Node3D.new()
	_activation_root.name = "DistrictActivation"
	add_child(_activation_root)
	_build_materials()
	_build_ground_and_highway()
	_build_runway_and_apron()
	_build_terminal_and_hangar()
	_build_perimeter()
	_build_showcase_aircraft()
	if is_instance_valid(_detail_anchor):
		refresh_activation()
	_apply_activation_state()


func set_detail_anchor(anchor: Node3D) -> void:
	if not is_instance_valid(anchor):
		return
	_detail_anchor = anchor
	if is_inside_tree():
		refresh_activation()


func set_activation_anchor(anchor: Node3D) -> void:
	set_detail_anchor(anchor)


func refresh_activation() -> bool:
	if not is_inside_tree() or not is_instance_valid(_detail_anchor):
		return _district_active
	var distance := AIRPORT_CENTER.distance_to(_detail_anchor.global_position)
	var range := _activation_exit_distance if _district_active else _activation_enter_distance
	_set_district_active(distance <= range)
	return _district_active


func preload_for_anchor(anchor: Node3D) -> bool:
	if not is_instance_valid(anchor):
		return false
	return preload_for_position(anchor.global_position)


func preload_for_position(world_position: Vector3) -> bool:
	if not is_inside_tree() or AIRPORT_CENTER.distance_to(world_position) > _preload_distance:
		return false
	_set_district_active(true)
	return true


func configure_activation_ranges(enter_distance: float, exit_distance: float, preload_distance: float) -> bool:
	if enter_distance <= 0.0 or exit_distance < enter_distance or preload_distance < enter_distance:
		push_warning("AirportDistrict activation ranges must satisfy 0 < enter <= exit and enter <= preload.")
		return false
	_activation_enter_distance = enter_distance
	_activation_exit_distance = exit_distance
	_preload_distance = preload_distance
	refresh_activation()
	return true


func is_district_active() -> bool:
	return _district_active


func get_activation_root() -> Node3D:
	return _activation_root


func get_flyable_aircraft() -> FlyableAircraft:
	return flyable_plane


func _physics_process(delta: float) -> void:
	_elapsed += delta
	if _elapsed < 0.35 or not is_instance_valid(_detail_anchor):
		return
	_elapsed = 0.0
	refresh_activation()


func _build_materials() -> void:
	_asphalt = _material(Color("202939"), 0.85, 0.08)
	_concrete = _material(Color("778294"), 0.72, 0.18)
	_marking = _material(Color("e7e1c7"), 0.48, 0.12)
	_terminal = _material(Color("d7e4ee"), 0.56, 0.22)
	_glass = _material(Color("173f62"), 0.12, 0.45)
	_warning = _material(Color("ffbf58"), 0.38, 0.15, Color("ffb547"))


func _build_ground_and_highway() -> void:
	_add_static_box("AirportGround", Vector3(290, -0.55, 0), Vector3(360, 1, 230), _concrete)
	_add_static_box("AirportCauseway", Vector3(149, 0.03, 8), Vector3(90, 0.14, 18), _asphalt)
	# The terminal access road is deliberately outside the apron and runway. It is
	# the only airport branch exposed to the civilian lane graph.
	_add_static_box("TerminalAccessRoad", Vector3(186, 0.03, 37), Vector3(14, 0.14, 72), _asphalt)
	_add_static_box("TerminalLoopRoad", Vector3(190, 0.03, 66), Vector3(24, 0.14, 14), _asphalt)
	for x in range(112, 194, 8):
		_add_box("CausewayMark", Vector3(float(x), 0.12, 8), Vector3(3.4, 0.025, 0.18), _marking)
	for x in [124.0, 150.0, 176.0]:
		_add_box("CausewaySupport", Vector3(x, -0.35, 0), Vector3(1.0, 0.8, 13.0), _terminal)


func _build_runway_and_apron() -> void:
	_add_static_box("Runway", Vector3(355, 0.02, 0), Vector3(78, 0.12, 220), _asphalt)
	_add_static_box("Apron", Vector3(274, 0.02, 18), Vector3(82, 0.12, 132), _concrete)
	for z in range(-96, 98, 12):
		_add_box("RunwayDash", Vector3(355, 0.11, float(z)), Vector3(0.8, 0.025, 5.5), _marking)
	for z in [-102.0, 102.0]:
		_add_box("RunwayNumber", Vector3(355, 0.11, z), Vector3(18, 0.025, 2.2), _marking)
	_build_runway_lights()


func _build_runway_lights() -> void:
	var mesh := SphereMesh.new()
	mesh.radius = 0.14
	mesh.height = 0.22
	mesh.material = _warning
	var positions: Array[Vector3] = []
	for z in range(-102, 104, 8):
		for x in [316.5, 393.5]:
			positions.append(Vector3(x, 0.2, float(z)))
	var multi := MultiMesh.new()
	multi.transform_format = MultiMesh.TRANSFORM_3D
	multi.instance_count = positions.size()
	multi.mesh = mesh
	for index in range(positions.size()):
		multi.set_instance_transform(index, Transform3D(Basis.IDENTITY, positions[index]))
	var instance := MultiMeshInstance3D.new()
	instance.name = "RunwayLights"
	instance.multimesh = multi
	_activation_root.add_child(instance)


func _build_terminal_and_hangar() -> void:
	_add_static_box("Terminal", TERMINAL_POSITION + Vector3(0, 7, 0), Vector3(54, 14, 34), _terminal)
	_add_box("TerminalGlass", TERMINAL_POSITION + Vector3(0, 5.2, -17.2), Vector3(42, 6.8, 0.16), _glass)
	_add_box("TerminalCanopy", TERMINAL_POSITION + Vector3(-28, 4.4, -7), Vector3(20, 0.45, 12), _warning)
	_add_static_box("Hangar", Vector3(252, 9, -50), Vector3(46, 18, 38), _terminal)
	_add_box("HangarDoor", Vector3(252, 7, -69.1), Vector3(30, 13, 0.18), _glass)
	_add_static_box("CargoBay", CARGO_BAY_POSITION + Vector3(0, 2.5, 0), Vector3(22, 5, 18), _terminal)
	for index in range(14):
		_add_box("ApronBarrier", Vector3(222 + index * 7.0, 0.42, 75), Vector3(0.16, 0.84, 1.7), _warning)


func _build_perimeter() -> void:
	for z in range(-104, 105, 10):
		_add_fence_post(Vector3(207, 0.7, float(z)))
		_add_fence_post(Vector3(402, 0.7, float(z)))
	for x in range(212, 400, 10):
		_add_fence_post(Vector3(float(x), 0.7, -108))
		_add_fence_post(Vector3(float(x), 0.7, 108))


func _build_showcase_aircraft() -> void:
	# The original regional model now has a real lightweight flight controller.
	# It starts on the runway facing canonical -Z and remains available at all times.
	flyable_plane = FlyableAircraft.new()
	flyable_plane.setup(&"regional_aircraft", "Meridian Regional", "res://assets/models/airport/meridian_regional.glb")
	flyable_plane.position = Vector3(355, 0.02, 78)
	flyable_plane.rotation.y = 0.0
	add_child(flyable_plane)
	var helicopter := AirportShowcaseVehicle.new()
	helicopter.setup(&"harbor_helicopter", "Harbor Helicopter", "res://assets/models/airport/harbor_helicopter.glb")
	helicopter.position = Vector3(235, 0.16, -30)
	_activation_root.add_child(helicopter)


func _add_fence_post(position_value: Vector3) -> void:
	_add_box("FencePost", position_value, Vector3(0.12, 1.4, 0.12), _terminal)


func _add_static_box(node_name: String, position_value: Vector3, size_value: Vector3, material: Material) -> Node3D:
	var root := _add_box(node_name, position_value, size_value, material)
	var body := StaticBody3D.new()
	body.name = "%sCollision" % node_name
	body.set_collision_layer_value(1, true)
	var shape := CollisionShape3D.new()
	var box := BoxShape3D.new()
	box.size = size_value
	shape.shape = box
	body.add_child(shape)
	body.position = position_value
	_activation_root.add_child(body)
	return root


func _add_box(node_name: String, position_value: Vector3, size_value: Vector3, material: Material) -> MeshInstance3D:
	var mesh := MeshInstance3D.new()
	mesh.name = node_name
	var box := BoxMesh.new()
	box.size = size_value
	box.material = material
	mesh.mesh = box
	mesh.position = position_value
	_activation_root.add_child(mesh)
	return mesh


func _set_district_active(active: bool) -> void:
	if _district_active == active:
		_set_flyable_plane_active(active)
		return
	_district_active = active
	_apply_activation_state()


func _apply_activation_state() -> void:
	if is_instance_valid(_activation_root):
		_activation_root.visible = _district_active
		_activation_root.process_mode = Node.PROCESS_MODE_INHERIT if _district_active else Node.PROCESS_MODE_DISABLED
		_set_collisions_active(_activation_root, _district_active, _collision_state)
	_set_flyable_plane_active(_district_active)


func _set_flyable_plane_active(active: bool) -> void:
	if not is_instance_valid(flyable_plane):
		return
	# A piloted plane is gameplay state, not cullable scenery. Keeping it live avoids
	# disabling its controller when its own anchor flies beyond the airport bounds.
	if not active and flyable_plane.player_controlled:
		return
	flyable_plane.visible = active
	flyable_plane.process_mode = Node.PROCESS_MODE_INHERIT if active else Node.PROCESS_MODE_DISABLED
	_set_collisions_active(flyable_plane, active, _flyable_plane_collision_state)


func _set_collisions_active(root: Node, active: bool, state_store: Dictionary) -> void:
	var collision_nodes: Array[Node] = root.find_children("*", "CollisionObject3D", true, false)
	if root is CollisionObject3D:
		collision_nodes.append(root)
	for node in collision_nodes:
		var collision_object := node as CollisionObject3D
		var instance_id := collision_object.get_instance_id()
		if not state_store.has(instance_id):
			state_store[instance_id] = {"layer": collision_object.collision_layer, "mask": collision_object.collision_mask}
		if active:
			var state: Dictionary = state_store[instance_id]
			collision_object.collision_layer = int(state["layer"])
			collision_object.collision_mask = int(state["mask"])
		else:
			collision_object.collision_layer = 0
			collision_object.collision_mask = 0


func _material(color: Color, roughness: float, metallic: float, emission := Color.TRANSPARENT) -> StandardMaterial3D:
	var material := StandardMaterial3D.new()
	material.albedo_color = color
	material.roughness = roughness
	material.metallic = metallic
	if emission.a > 0.0:
		material.emission_enabled = true
		material.emission = emission
		material.emission_energy_multiplier = 2.0
	return material
