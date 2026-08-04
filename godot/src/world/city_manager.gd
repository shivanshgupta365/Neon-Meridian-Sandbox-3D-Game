class_name CityManager
extends Node3D

var definitions: Array[CityDefinition] = []
var generated_districts: Dictionary = {}
var _detail_anchor: Node3D
var _elapsed := 0.0
var current_city_id: StringName = &"neon_strand"

const ACTIVATION_REFRESH_INTERVAL := 0.25


func _ready() -> void:
	name = "ThreeCityManager"
	definitions = city_definitions()
	for definition in definitions:
		var district := CityDistrict.new()
		# Neon Strand is authored by BenchmarkDistrict and registered here without
		# duplicating its roads or colliders. The other two entries build geometry.
		district.configure(definition, definition.id != &"neon_strand")
		add_child(district)
		generated_districts[definition.id] = district
	if is_instance_valid(_detail_anchor):
		set_detail_anchor(_detail_anchor)


func set_detail_anchor(anchor: Node3D) -> void:
	if not is_instance_valid(anchor):
		return
	_detail_anchor = anchor
	for district in generated_districts.values():
		if district is CityDistrict:
			(district as CityDistrict).set_detail_anchor(anchor)
	refresh_district_activation()


func set_activation_anchor(anchor: Node3D) -> void:
	set_detail_anchor(anchor)


func refresh_district_activation() -> void:
	for district in generated_districts.values():
		if district is CityDistrict:
			(district as CityDistrict).refresh_activation()


func preload_districts_for_anchor(anchor: Node3D) -> int:
	if not is_instance_valid(anchor):
		return 0
	return preload_districts_for_position(anchor.global_position)


func preload_districts_for_position(world_position: Vector3) -> int:
	var preloaded := 0
	for district in generated_districts.values():
		if district is CityDistrict and (district as CityDistrict).preload_for_position(world_position):
			preloaded += 1
	return preloaded


func _process(delta: float) -> void:
	_elapsed += delta
	if _elapsed < ACTIVATION_REFRESH_INTERVAL or not is_instance_valid(_detail_anchor):
		return
	_elapsed = 0.0
	refresh_district_activation()


func city_count() -> int:
	return definitions.size()


func get_definition(id: StringName) -> CityDefinition:
	for definition in definitions:
		if definition.id == id:
			return definition
	return null


func get_current_city() -> CityDefinition:
	return get_definition(current_city_id)


func set_current_city(id: StringName) -> bool:
	if not get_definition(id):
		return false
	current_city_id = id
	return true


func next_city_id(from_id: StringName) -> StringName:
	var index := 0
	for definition in definitions:
		if definition.id == from_id:
			return definitions[(index + 1) % definitions.size()].id
		index += 1
	return definitions[0].id if not definitions.is_empty() else StringName()


func city_for_position(world_position: Vector3) -> CityDefinition:
	var nearest: CityDefinition
	var nearest_distance := INF
	for definition in definitions:
		var distance := Vector2(world_position.x - definition.center.x, world_position.z - definition.center.z).length_squared()
		if distance < nearest_distance:
			nearest_distance = distance
			nearest = definition
	return nearest


static func city_definitions() -> Array[CityDefinition]:
	return [
		CityDefinition.new({
			"id": "neon_strand", "display_name": "NEON STRAND", "center": Vector3(0, 0, 0),
			"extent": Vector2(220, 220), "accent": Color("4edee2"), "landmark": Vector3(-18, 0, -36), "landing_zone": Vector3(355, 0, 48),
			"arrival_spawn": Vector3(-43, 0.25, 24), "travel_terminal": Vector3(75, 0.25, 88), "city_style": "neon_coast",
		}),
		CityDefinition.new({
			"id": "vice_bay", "display_name": "VICE BAY", "center": Vector3(-300, 0, -255),
			"extent": Vector2(220, 210), "accent": Color("ff6f9e"), "landmark": Vector3(-300, 0, -255), "landing_zone": Vector3(-300, 0, -178),
			"arrival_spawn": Vector3(-300, 0.25, -170), "travel_terminal": Vector3(-390, 0.25, -170), "city_style": "old_town_bay",
		}),
		CityDefinition.new({
			"id": "ironworks", "display_name": "IRONWORKS", "center": Vector3(620, 0, 105),
			"extent": Vector2(250, 220), "accent": Color("f5ab57"), "landmark": Vector3(620, 0, 105), "landing_zone": Vector3(620, 0, 28),
			"arrival_spawn": Vector3(620, 0.25, 28), "travel_terminal": Vector3(720, 0.25, 28), "city_style": "industrial_lake",
		}),
	]
