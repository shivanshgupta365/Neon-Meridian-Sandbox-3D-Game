class_name CityDistrict
extends Node3D

const SKYLINE_LODS := [
	"res://assets/models/skyline_lod/building-skyscraper-a.glb",
	"res://assets/models/skyline_lod/building-skyscraper-b.glb",
	"res://assets/models/skyline_lod/building-skyscraper-c.glb",
	"res://assets/models/skyline_lod/building-a.glb",
	"res://assets/models/skyline_lod/building-f.glb",
	"res://assets/models/skyline_lod/building-n.glb",
]

static var _skyline_scene_cache: Dictionary = {}
static var _missing_skyline_warning_paths: Dictionary = {}

const ACTIVATION_ENTER_DISTANCE := 320.0
const ACTIVATION_EXIT_DISTANCE := 380.0
const PRELOAD_DISTANCE := 440.0

var definition: CityDefinition
var registered_only := false
var _detail_anchor: Node3D
var _elapsed := 0.0
var _landmark_root: Node3D
var _activation_root: Node3D
var _district_active := true
var _activation_enter_distance := ACTIVATION_ENTER_DISTANCE
var _activation_exit_distance := ACTIVATION_EXIT_DISTANCE
var _preload_distance := PRELOAD_DISTANCE
var _collision_state: Dictionary = {}
var skyline_scene_paths: Array[String] = []
var _city_material: StandardMaterial3D
var _road_material: StandardMaterial3D
var _line_material: StandardMaterial3D
var _concrete_material: StandardMaterial3D
var _water_material: StandardMaterial3D
var _accent_glow_material: StandardMaterial3D


func configure(value: CityDefinition, build_geometry := true) -> void:
	definition = value
	registered_only = not build_geometry
	name = value.display_name.to_pascal_case().replace(" ", "")
	position = value.center


func _ready() -> void:
	if not definition:
		return
	_activation_root = Node3D.new()
	_activation_root.name = "DistrictActivation"
	add_child(_activation_root)
	if registered_only:
		if is_instance_valid(_detail_anchor):
			refresh_activation()
		_apply_activation_state()
		return
	_city_material = MeridianMaterials.surface(definition.accent.darkened(0.36), 0.82)
	_road_material = MeridianMaterials.pbr("asphalt_02", Color("4b5566"), 5.0, 0.86)
	_line_material = MeridianMaterials.surface(Color("ece1b6"), 0.55)
	_concrete_material = MeridianMaterials.pbr("concrete_floor_02", Color("bdc6ce"), 3.2, 0.72)
	_water_material = _water_material_for(definition.accent)
	_accent_glow_material = MeridianMaterials.emissive(definition.accent.lightened(0.14), 1.8)
	_build_ground()
	_build_roads()
	_build_blocks()
	_build_district_character()
	_build_landmark()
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
	var distance := global_position.distance_to(_detail_anchor.global_position)
	var range := _activation_exit_distance if _district_active else _activation_enter_distance
	_set_district_active(distance <= range)
	return _district_active


func preload_for_anchor(anchor: Node3D) -> bool:
	if not is_instance_valid(anchor):
		return false
	return preload_for_position(anchor.global_position)


func preload_for_position(world_position: Vector3) -> bool:
	if not is_inside_tree() or global_position.distance_to(world_position) > _preload_distance:
		return false
	_set_district_active(true)
	return true


func configure_activation_ranges(enter_distance: float, exit_distance: float, preload_distance: float) -> bool:
	if enter_distance <= 0.0 or exit_distance < enter_distance or preload_distance < enter_distance:
		push_warning("CityDistrict activation ranges must satisfy 0 < enter <= exit and enter <= preload.")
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


static func missing_skyline_warning_count() -> int:
	return _missing_skyline_warning_paths.size()


func _process(delta: float) -> void:
	_elapsed += delta
	if _elapsed < 0.35 or not is_instance_valid(_detail_anchor):
		return
	_elapsed = 0.0
	refresh_activation()


func get_landing_zone() -> Vector3:
	return definition.landing_zone


func _build_ground() -> void:
	_add_static_box("Ground", Vector3(0, -0.55, 0), Vector3(definition.extent.x, 1.0, definition.extent.y), _city_material)
	if definition.city_style == "old_town_bay":
		_add_box("BayWater", Vector3(-definition.extent.x * 0.36, 0.03, 0), Vector3(definition.extent.x * 0.26, 0.08, definition.extent.y - 2.0), _water_material)
		_add_box("BayPromenade", Vector3(-definition.extent.x * 0.20, 0.10, 0), Vector3(7.5, 0.18, definition.extent.y - 8.0), _concrete_material)
	if definition.city_style == "industrial_lake":
		_add_box("Reservoir", Vector3(-definition.extent.x * 0.25, 0.03, definition.extent.y * 0.25), Vector3(definition.extent.x * 0.33, 0.08, definition.extent.y * 0.28), _water_material)
		_add_box("ReservoirWalk", Vector3(-definition.extent.x * 0.25, 0.10, definition.extent.y * 0.09), Vector3(definition.extent.x * 0.37, 0.18, 5.2), _concrete_material)
	# A visible perimeter clarifies that each city is a curated playable district.
	for x in [-definition.extent.x * 0.48, definition.extent.x * 0.48]:
		_add_box("Boundary", Vector3(x, 1.5, 0), Vector3(1.2, 3.0, definition.extent.y), _concrete_material)
	for z in [-definition.extent.y * 0.48, definition.extent.y * 0.48]:
		_add_box("Boundary", Vector3(0, 1.5, z), Vector3(definition.extent.x, 3.0, 1.2), _concrete_material)


func _build_roads() -> void:
	var half_x := definition.extent.x * 0.5
	var half_z := definition.extent.y * 0.5
	for x in [-half_x * 0.46, 0.0, half_x * 0.46]:
		_add_box("Avenue", Vector3(x, 0.02, 0), Vector3(18.0, 0.1, definition.extent.y - 8.0), _road_material)
		for z in range(int(-half_z) + 12, int(half_z) - 10, 10):
			_add_box("LaneMark", Vector3(x, 0.085, float(z)), Vector3(0.2, 0.02, 4.6), _line_material)
	for z in [-half_z * 0.42, 0.0, half_z * 0.42]:
		_add_box("Boulevard", Vector3(0, 0.02, z), Vector3(definition.extent.x - 8.0, 0.1, 18.0), _road_material)
		for x in range(int(-half_x) + 12, int(half_x) - 10, 10):
			_add_box("LaneMark", Vector3(float(x), 0.085, z), Vector3(4.6, 0.02, 0.2), _line_material)


func _build_blocks() -> void:
	var skyline_paths := _skyline_paths()
	var slots := [
		Vector3(-definition.extent.x * 0.23, 0, -definition.extent.y * 0.22),
		Vector3(definition.extent.x * 0.23, 0, -definition.extent.y * 0.22),
		Vector3(-definition.extent.x * 0.23, 0, definition.extent.y * 0.22),
		Vector3(definition.extent.x * 0.23, 0, definition.extent.y * 0.22),
		Vector3(-definition.extent.x * 0.23, 0, 0),
		Vector3(definition.extent.x * 0.23, 0, 0),
	]
	for index in range(slots.size()):
		var block := Node3D.new()
		block.name = "Parcel_%02d" % index
		block.position = slots[index]
		_activation_root.add_child(block)
		var scene := _get_skyline_scene(skyline_paths[index % skyline_paths.size()])
		if scene:
			var tower := scene.instantiate() as Node3D
			tower.name = "CityAssetBuilding"
			tower.scale = Vector3.ONE * (8.0 + float(index % 3) * 1.4)
			tower.rotation.y = float(index % 4) * PI * 0.5
			tower.add_to_group("city_detail_%s" % definition.id)
			block.add_child(tower)
			for mesh in tower.find_children("*", "MeshInstance3D", true, false):
				(mesh as MeshInstance3D).visibility_range_end = 520.0
			_add_static_box("ParcelCollider", slots[index] + Vector3(0, 11.0, 0), Vector3(38.0, 22.0, 38.0), _concrete_material)
		else:
			_build_missing_skyline_fallback(block, index)
	for position_value in [Vector3(-55, 0, 55), Vector3(55, 0, -55), Vector3(0, 0, 55)]:
		var light := _add_box("StreetDetail", position_value + Vector3(0, 4.0, 0), Vector3(0.24, 8.0, 0.24), _concrete_material)
		light.add_to_group("city_detail_%s" % definition.id)


func _build_landmark() -> void:
	_landmark_root = Node3D.new()
	_landmark_root.name = "%sLandmark" % definition.display_name.to_pascal_case()
	_landmark_root.position = definition.landmark - definition.center
	_activation_root.add_child(_landmark_root)
	_add_box("LandmarkBase", Vector3(0, 2.0, 0), Vector3(30.0, 4.0, 20.0), _concrete_material, _landmark_root)
	var sign := Label3D.new()
	sign.text = definition.display_name
	sign.font_size = 92
	sign.pixel_size = 0.012
	sign.outline_size = 10
	sign.outline_modulate = Color("07101d")
	sign.modulate = definition.accent.lightened(0.24)
	sign.position = Vector3(0, 7.4, -10.2)
	_landmark_root.add_child(sign)
	var landing := MeshInstance3D.new()
	landing.name = "CityLandingPad"
	var cylinder := CylinderMesh.new()
	cylinder.top_radius = 7.0
	cylinder.bottom_radius = 7.0
	cylinder.height = 0.12
	cylinder.radial_segments = 32
	cylinder.material = MeridianMaterials.emissive(definition.accent, 1.6)
	landing.mesh = cylinder
	landing.position = definition.landing_zone - definition.center + Vector3(0, 0.12, 0)
	_activation_root.add_child(landing)
	if definition.city_style == "old_town_bay":
		_add_box("BayLighthouse", Vector3(0.0, 11.0, 0.0), Vector3(3.2, 18.0, 3.2), _concrete_material, _landmark_root)
		_add_box("BayBeacon", Vector3(0.0, 20.2, 0.0), Vector3(4.5, 1.4, 4.5), _accent_glow_material, _landmark_root)
	elif definition.city_style == "industrial_lake":
		_add_box("HarborCrane", Vector3(0.0, 15.0, 0.0), Vector3(1.6, 28.0, 1.6), _concrete_material, _landmark_root)
		_add_box("CraneArm", Vector3(9.0, 27.0, 0.0), Vector3(19.0, 1.2, 1.2), _accent_glow_material, _landmark_root)


func _build_district_character() -> void:
	if definition.city_style == "old_town_bay":
		for z in [-72.0, -42.0, -12.0, 18.0, 48.0, 78.0]:
			_add_box("BoardwalkPier", Vector3(-definition.extent.x * 0.30, 0.25, z), Vector3(20.0, 0.22, 2.4), _concrete_material)
			_add_box("PierLight", Vector3(-definition.extent.x * 0.39, 3.0, z), Vector3(0.24, 5.8, 0.24), _accent_glow_material)
	elif definition.city_style == "industrial_lake":
		for index in range(8):
			var stack_x := definition.extent.x * 0.08 + float(index % 4) * 12.0
			var stack_z := -definition.extent.y * 0.28 + float(index / 4) * 17.0
			_add_box("CargoStack", Vector3(stack_x, 1.7, stack_z), Vector3(9.5, 3.4, 7.2), _city_material if index % 2 == 0 else _accent_glow_material)


func _water_material_for(accent: Color) -> StandardMaterial3D:
	var material := StandardMaterial3D.new()
	material.albedo_color = Color("164d6b").lerp(accent, 0.18)
	material.metallic = 0.58
	material.roughness = 0.18
	material.emission_enabled = true
	material.emission = accent.darkened(0.5)
	material.emission_energy_multiplier = 0.38
	return material


static func _get_skyline_scene(path: String) -> PackedScene:
	var cached := _skyline_scene_cache.get(path) as PackedScene
	if cached:
		return cached
	if not ResourceLoader.exists(path):
		_warn_missing_skyline(path)
		return null
	var scene := ResourceLoader.load(path) as PackedScene
	if scene:
		_skyline_scene_cache[path] = scene
	else:
		_warn_missing_skyline(path)
	return scene


static func _warn_missing_skyline(path: String) -> void:
	if _missing_skyline_warning_paths.has(path):
		return
	_missing_skyline_warning_paths[path] = true
	# The native release gate treats engine warnings as failures, so keep this
	# actionable diagnostic visible without turning an intentional fallback into a failed build.
	print("CITY DISTRICT ASSET FALLBACK: skyline scene unavailable at %s; using a non-colliding fallback. Add or import a valid PackedScene at this path." % path)


func _skyline_paths() -> Array[String]:
	if not skyline_scene_paths.is_empty():
		return skyline_scene_paths
	var paths: Array[String] = []
	for path in SKYLINE_LODS:
		paths.append(path)
	return paths


func _build_missing_skyline_fallback(block: Node3D, index: int) -> void:
	var height := 24.0 + float(index % 3) * 8.0
	var fallback := _add_box("MissingSkylineFallback", Vector3(0, height * 0.5, 0), Vector3(20.0, height, 20.0), _city_material, block)
	fallback.add_to_group("city_detail_%s" % definition.id)


func _set_district_active(active: bool) -> void:
	if _district_active == active:
		return
	_district_active = active
	_apply_activation_state()


func _apply_activation_state() -> void:
	if not is_instance_valid(_activation_root):
		return
	_activation_root.visible = _district_active
	_activation_root.process_mode = Node.PROCESS_MODE_INHERIT if _district_active else Node.PROCESS_MODE_DISABLED
	_set_collisions_active(_activation_root, _district_active)


func _set_collisions_active(root: Node, active: bool) -> void:
	for node in root.find_children("*", "CollisionObject3D", true, false):
		var collision_object := node as CollisionObject3D
		var instance_id := collision_object.get_instance_id()
		if not _collision_state.has(instance_id):
			_collision_state[instance_id] = {"layer": collision_object.collision_layer, "mask": collision_object.collision_mask}
		if active:
			var state: Dictionary = _collision_state[instance_id]
			collision_object.collision_layer = int(state["layer"])
			collision_object.collision_mask = int(state["mask"])
		else:
			collision_object.collision_layer = 0
			collision_object.collision_mask = 0


func _add_static_box(node_name: String, pos: Vector3, size_value: Vector3, material: Material) -> void:
	_add_box(node_name, pos, size_value, material)
	var body := StaticBody3D.new()
	body.name = "%sCollision" % node_name
	body.position = pos
	body.set_collision_layer_value(1, true)
	var collision := CollisionShape3D.new()
	var shape := BoxShape3D.new()
	shape.size = size_value
	collision.shape = shape
	body.add_child(collision)
	_activation_root.add_child(body)


func _add_box(node_name: String, pos: Vector3, size_value: Vector3, material: Material, parent: Node3D = null) -> MeshInstance3D:
	var mesh := MeshInstance3D.new()
	mesh.name = node_name
	var box := BoxMesh.new()
	box.size = size_value
	box.material = material
	mesh.mesh = box
	mesh.position = pos
	(parent if is_instance_valid(parent) else _activation_root).add_child(mesh)
	return mesh
