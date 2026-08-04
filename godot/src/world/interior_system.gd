class_name InteriorSystem
extends Node3D

signal interior_changed(interior_id: StringName)
signal notification_requested(message: String)

const EXIT_MARKER_ID := &"exit_interior"

var player: RookController
var transitions: CityTransitionSystem
var interactions: WorldInteractionSystem
var active_interior_id := StringName()
var return_position := Vector3.ZERO
var _definitions: Dictionary = {}


func setup(player_value: RookController, transition_value: CityTransitionSystem, interaction_value: WorldInteractionSystem) -> void:
	player = player_value
	transitions = transition_value
	interactions = interaction_value
	_definitions = {
		&"mirage_backroom": {"label": "MIRAGE BACKROOM", "entry": Vector3(52.0, 0.25, -25.0), "spawn": Vector3(-520.0, 40.25, 340.0), "accent": Color("ff70bd"), "purpose": "MISSION CONTACT"},
		&"starlight_atelier": {"label": "STARLIGHT ATELIER", "entry": Vector3(-345.0, 0.25, -290.0), "spawn": Vector3(-560.0, 40.25, 340.0), "accent": Color("8f9dff"), "purpose": "SHOP + INTEL"},
		&"iron_holdout": {"label": "IRON HOLDOUT", "entry": Vector3(565.0, 0.25, 55.0), "spawn": Vector3(-600.0, 40.25, 340.0), "accent": Color("ffb65d"), "purpose": "MISSION HOLDOUT"},
	}
	for id_value in _definitions:
		var id := id_value as StringName
		var definition := _definitions[id] as Dictionary
		_build_interior(id, definition)
		interactions.register_marker(&"enter_" + id, definition["entry"] as Vector3, definition["accent"] as Color, str(definition["label"]), "F  ENTER  //  %s" % definition["purpose"])
	interactions.register_marker(EXIT_MARKER_ID, Vector3(-520.0, 40.25, 336.0), Color("dceaf4"), "EXIT", "F  EXIT BUILDING")
	interactions.set_marker_visible(EXIT_MARKER_ID, false)


func request_enter(interaction_id: StringName) -> bool:
	var interior_id := StringName(str(interaction_id).trim_prefix("enter_"))
	if not _definitions.has(interior_id) or not is_instance_valid(transitions) or transitions.transition_active:
		return false
	var definition := _definitions[interior_id] as Dictionary
	return_position = player.global_position
	return transitions.request_relocation("ENTERING  //  %s" % definition["label"], definition["spawn"] as Vector3, Callable(self, "_finish_enter").bind(interior_id))


func request_exit() -> bool:
	if active_interior_id.is_empty() or not is_instance_valid(transitions) or transitions.transition_active:
		return false
	return transitions.request_relocation("RETURNING TO CITY", return_position, Callable(self, "_finish_exit"))


func is_inside() -> bool:
	return not active_interior_id.is_empty()


func _finish_enter(interior_id: StringName) -> void:
	active_interior_id = interior_id
	var spawn := (_definitions[interior_id] as Dictionary)["spawn"] as Vector3
	interactions.set_marker_position(EXIT_MARKER_ID, spawn + Vector3(0.0, 0.0, -3.0))
	interactions.set_marker_visible(EXIT_MARKER_ID, true)
	interior_changed.emit(interior_id)
	notification_requested.emit("%s  //  TALK, SHOP, OR TAKE A CONTRACT" % (_definitions[interior_id] as Dictionary)["label"])


func _finish_exit() -> void:
	interactions.set_marker_visible(EXIT_MARKER_ID, false)
	active_interior_id = StringName()
	interior_changed.emit(active_interior_id)


func _build_interior(id: StringName, definition: Dictionary) -> void:
	var root := Node3D.new()
	root.name = String(id).to_pascal_case()
	root.position = (definition["spawn"] as Vector3) - Vector3(0.0, 0.25, 0.0)
	add_child(root)
	var accent := definition["accent"] as Color
	var dark := _material(Color("101729"), 0.68, 0.16)
	var wall := _material(accent.darkened(0.46), 0.55, 0.22)
	var glow := _material(accent, 0.2, 0.35, accent)
	_add_room_box(root, "Floor", Vector3(0.0, -0.25, 0.0), Vector3(18.0, 0.5, 16.0), dark, true)
	_add_room_box(root, "Roof", Vector3(0.0, 6.0, 0.0), Vector3(18.0, 0.35, 16.0), wall, true)
	_add_room_box(root, "BackWall", Vector3(0.0, 3.0, 7.8), Vector3(18.0, 6.0, 0.4), wall, true)
	_add_room_box(root, "LeftWall", Vector3(-8.8, 3.0, 0.0), Vector3(0.4, 6.0, 16.0), wall, true)
	_add_room_box(root, "RightWall", Vector3(8.8, 3.0, 0.0), Vector3(0.4, 6.0, 16.0), wall, true)
	_add_room_box(root, "FrontLeft", Vector3(-5.8, 3.0, -7.8), Vector3(6.0, 6.0, 0.4), wall, true)
	_add_room_box(root, "FrontRight", Vector3(5.8, 3.0, -7.8), Vector3(6.0, 6.0, 0.4), wall, true)
	_add_room_box(root, "Counter", Vector3(4.8, 1.15, 3.8), Vector3(3.4, 2.3, 7.4), wall, true)
	for x in [-6.0, -2.0, 2.0, 6.0]:
		_add_room_box(root, "CeilingLight", Vector3(x, 5.55, 0.0), Vector3(0.22, 0.18, 11.0), glow, false)
	var sign := Label3D.new()
	sign.text = "%s  //  %s" % [definition["label"], definition["purpose"]]
	sign.position = Vector3(0.0, 4.25, 7.5)
	sign.font_size = 52
	sign.pixel_size = 0.008
	sign.modulate = accent.lightened(0.24)
	sign.outline_size = 7
	root.add_child(sign)
	var crystal := MeshInstance3D.new()
	var crystal_mesh := CylinderMesh.new()
	crystal_mesh.top_radius = 0.18
	crystal_mesh.bottom_radius = 0.74
	crystal_mesh.height = 2.8
	crystal_mesh.radial_segments = 6
	crystal_mesh.material = glow
	crystal.mesh = crystal_mesh
	crystal.position = Vector3(-4.2, 1.45, 2.2)
	root.add_child(crystal)


func _add_room_box(parent: Node3D, node_name: String, position_value: Vector3, size_value: Vector3, material: Material, collision: bool) -> void:
	var mesh := MeshInstance3D.new()
	mesh.name = node_name
	var box := BoxMesh.new()
	box.size = size_value
	box.material = material
	mesh.mesh = box
	mesh.position = position_value
	parent.add_child(mesh)
	if not collision:
		return
	var body := StaticBody3D.new()
	body.name = "%sCollision" % node_name
	body.position = position_value
	body.set_collision_layer_value(1, true)
	var collider := CollisionShape3D.new()
	var shape := BoxShape3D.new()
	shape.size = size_value
	collider.shape = shape
	body.add_child(collider)
	parent.add_child(body)


func _material(color: Color, roughness: float, metallic: float, emission := Color.TRANSPARENT) -> StandardMaterial3D:
	var material := StandardMaterial3D.new()
	material.albedo_color = color
	material.roughness = roughness
	material.metallic = metallic
	if emission.a > 0.0:
		material.emission_enabled = true
		material.emission = emission
		material.emission_energy_multiplier = 2.2
	return material
