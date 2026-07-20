class_name BenchmarkDistrict
extends Node3D

var _materials: Dictionary = {}


func _ready() -> void:
	name = "NeonStrandBenchmark"
	_build_materials()
	_build_ground_and_roads()
	_build_blocks()
	_build_street_detail()
	_build_distant_skyline()


func _build_materials() -> void:
	_materials.asphalt = _material(Color("1a2332"), 0.72)
	_materials.sidewalk = _material(Color("b4b1aa"), 0.83)
	_materials.sand = _material(Color("d6ad72"), 0.94)
	_materials.ocean = _material(Color("087c91"), 0.18, 0.18)
	_materials.grass = _material(Color("287a5b"), 0.94)
	_materials.white = _material(Color("e4ddd1"), 0.69)
	_materials.coral = _material(Color("db5f70"), 0.56)
	_materials.teal = _material(Color("1699a1"), 0.52)
	_materials.navy = _material(Color("182a4d"), 0.62)
	_materials.gold = _material(Color("e3b64f"), 0.38, 0.35)
	_materials.dark = _material(Color("10131b"), 0.78)
	_materials.trunk = _material(Color("70452c"), 0.95)
	_materials.palm = _material(Color("17724e"), 0.88)
	_materials.road_line = _emissive(Color("f5d66f"), 0.75)
	_materials.window_blue = _emissive(Color("4bdcf2"), 2.4)
	_materials.window_pink = _emissive(Color("ff4a9d"), 2.2)


func _build_ground_and_roads() -> void:
	_add_static_box("GroundCollision", Vector3(0, -0.55, 0), Vector3(220, 1, 220), _materials.sand, self, true)
	_add_mesh_box("Ocean", Vector3(-128, -0.35, 0), Vector3(70, 0.35, 220), _materials.ocean, self)
	_add_mesh_box("Beach", Vector3(-83, -0.12, 0), Vector3(22, 0.18, 220), _materials.sand, self)
	_add_mesh_box("CityBase", Vector3(22, -0.18, 0), Vector3(188, 0.25, 220), _materials.grass, self)

	_add_mesh_box("OceanDrive", Vector3(-48, 0.015, 0), Vector3(18, 0.08, 220), _materials.asphalt, self)
	_add_mesh_box("MeridianAvenue", Vector3(18, 0.015, 0), Vector3(18, 0.08, 220), _materials.asphalt, self)
	_add_mesh_box("CrossStreet", Vector3(18, 0.025, 8), Vector3(150, 0.09, 18), _materials.asphalt, self)

	# Collision-backed curbs are segmented at intersections so traffic cannot
	# climb sidewalks and pedestrians stand on the visible surface.
	for x in [-58.5, -37.5, 7.5, 28.5]:
		_add_static_box("Sidewalk", Vector3(x, 0.13, -55.5), Vector3(3, 0.24, 89), _materials.sidewalk, self, true)
		_add_static_box("Sidewalk", Vector3(x, 0.13, 63.5), Vector3(3, 0.24, 93), _materials.sidewalk, self, true)
	for z in [-2.5, 18.5]:
		for segment in [Vector2(-66.5, 19.0), Vector2(-15.0, 48.0), Vector2(61.5, 69.0)]:
			_add_static_box("Sidewalk", Vector3(segment.x, 0.13, z), Vector3(segment.y, 0.24, 3), _materials.sidewalk, self, true)

	for z in range(-100, 105, 8):
		if abs(z - 8) > 13:
			_add_mesh_box("LaneMark", Vector3(-48, 0.075, z), Vector3(0.18, 0.025, 4.0), _materials.road_line, self)
			_add_mesh_box("LaneMark", Vector3(18, 0.075, z), Vector3(0.18, 0.025, 4.0), _materials.road_line, self)
	for x in range(-48, 92, 8):
		if abs(x + 48) > 12 and abs(x - 18) > 12:
			_add_mesh_box("LaneMark", Vector3(x, 0.08, 8), Vector3(4.0, 0.025, 0.18), _materials.road_line, self)

	for x in [-54.0, -42.0, 12.0, 24.0]:
		for offset in range(-7, 8, 2):
			_add_mesh_box("Crosswalk", Vector3(x, 0.085, 8 + offset), Vector3(0.75, 0.025, 1.1), _materials.white, self)


func _build_blocks() -> void:
	_build_art_deco_hotel(Vector3(-18, 0.25, -36))
	_build_night_club(Vector3(53, 0.25, -25))
	_build_corner_shops(Vector3(-15, 0.25, 47))
	_build_apartment(Vector3(56, 0.25, 50))
	_build_beach_pavilion(Vector3(-79, 0.0, -30))


func _build_art_deco_hotel(origin: Vector3) -> void:
	var root := Node3D.new()
	root.name = "MarinerHotel"
	root.position = origin
	add_child(root)
	_add_static_box("HotelMain", Vector3(0, 9, 0), Vector3(30, 18, 28), _materials.white, root, true)
	_add_static_box("HotelTower", Vector3(0, 20, 3), Vector3(17, 22, 17), _materials.coral, root, true)
	_add_mesh_box("HotelCrown", Vector3(0, 32, 3), Vector3(11, 2.0, 11), _materials.gold, root)
	_add_mesh_box("HotelAwning", Vector3(0, 3.0, -15.2), Vector3(12, 0.45, 3.0), _materials.teal, root)
	for floor in range(3, 29, 4):
		for x in range(-11, 12, 5):
			_add_mesh_box("Window", Vector3(x, floor, -14.05 if floor < 18 else -5.6), Vector3(2.1, 1.5, 0.12), _materials.window_blue, root)
	_add_neon_sign(root, Vector3(0, 20, -14.25), "MARINER")


func _build_night_club(origin: Vector3) -> void:
	var root := Node3D.new()
	root.name = "MirageClub"
	root.position = origin
	add_child(root)
	# The club is a real walk-in shell rather than a solid decorative block.
	_add_static_box("InteriorFloor", Vector3(0, -0.24, 0), Vector3(34, 0.1, 31), _materials.dark, root, true)
	_add_static_box("ClubRoof", Vector3(0, 10.8, 0), Vector3(34, 0.4, 31), _materials.navy, root, true)
	_add_static_box("ClubBackWall", Vector3(0, 5.5, 15.25), Vector3(34, 11, 0.5), _materials.navy, root, true)
	_add_static_box("ClubLeftWall", Vector3(-16.75, 5.5, 0), Vector3(0.5, 11, 31), _materials.navy, root, true)
	_add_static_box("ClubRightWall", Vector3(16.75, 5.5, 0), Vector3(0.5, 11, 31), _materials.navy, root, true)
	_add_static_box("ClubFrontLeft", Vector3(-10.5, 5.5, -15.25), Vector3(13, 11, 0.5), _materials.navy, root, true)
	_add_static_box("ClubFrontRight", Vector3(10.5, 5.5, -15.25), Vector3(13, 11, 0.5), _materials.navy, root, true)
	_add_mesh_box("ClubTrim", Vector3(0, 8.5, -15.7), Vector3(28, 0.6, 0.45), _materials.window_pink, root)
	_add_mesh_box("EntryAwning", Vector3(0, 4.2, -16.2), Vector3(9, 0.35, 2.8), _materials.window_pink, root)
	_add_mesh_box("DanceFloor", Vector3(0, 0.14, 4), Vector3(15, 0.12, 12), _materials.window_blue, root)
	_add_static_box("Bar", Vector3(11.8, 1.1, 5), Vector3(3.5, 2.2, 13), _materials.coral, root, true)
	for index in range(6):
		var color: Material = _materials.window_pink if index % 2 == 0 else _materials.window_blue
		_add_mesh_box("CeilingNeon", Vector3(-10 + index * 4, 9.9, 3), Vector3(0.18, 0.18, 18), color, root)
	for x in [-12, -8, 8, 12]:
		_add_mesh_box("Window", Vector3(x, 5.5, -15.6), Vector3(2.3, 3.2, 0.14), _materials.window_blue, root)
	_add_neon_sign(root, Vector3(0, 8.6, -16.0), "MIRAGE")


func _build_corner_shops(origin: Vector3) -> void:
	var root := Node3D.new()
	root.name = "SolMercadoShops"
	root.position = origin
	add_child(root)
	for index in range(3):
		var x: float = (index - 1) * 10.5
		var color: Material = [_materials.teal, _materials.coral, _materials.gold][index] as Material
		_add_static_box("Shop", Vector3(x, 3.6, 0), Vector3(9.5, 7.2, 25), _materials.white, root, true)
		_add_mesh_box("Awning", Vector3(x, 3.0, -13.0), Vector3(8.0, 0.35, 2.2), color, root)
		_add_mesh_box("Window", Vector3(x, 2.2, -12.55), Vector3(5.5, 2.6, 0.14), _materials.window_blue, root)


func _build_apartment(origin: Vector3) -> void:
	var root := Node3D.new()
	root.name = "SunsetApartments"
	root.position = origin
	add_child(root)
	_add_static_box("Apartment", Vector3(0, 11, 0), Vector3(34, 22, 30), _materials.white, root, true)
	_add_mesh_box("RoofDeck", Vector3(0, 22.5, 0), Vector3(30, 1, 26), _materials.teal, root)
	for floor in range(3, 21, 4):
		for x in range(-13, 14, 6):
			_add_mesh_box("Window", Vector3(x, floor, -15.05), Vector3(2.6, 1.8, 0.12), _materials.window_blue, root)
			_add_mesh_box("Balcony", Vector3(x, floor - 0.9, -16.0), Vector3(4.4, 0.16, 1.8), _materials.coral, root)


func _build_beach_pavilion(origin: Vector3) -> void:
	var root := Node3D.new()
	root.name = "BeachPavilion"
	root.position = origin
	add_child(root)
	_add_static_box("Pavilion", Vector3(0, 2.0, 0), Vector3(13, 4, 20), _materials.white, root, true)
	_add_mesh_box("Roof", Vector3(0, 4.5, 0), Vector3(16, 1.0, 23), _materials.teal, root)
	_add_neon_sign(root, Vector3(0, 3.0, -10.25), "TIDE")


func _build_street_detail() -> void:
	for z in range(-88, 96, 18):
		for x in [-59.5, -36.5, 6.2, 29.8]:
			_add_streetlight(Vector3(x, 0.2, z))
	for z in [-86, -62, -38, -14, 34, 58, 82]:
		_add_palm(Vector3(-68, 0.0, z), 1.0 + fmod(abs(z), 7.0) * 0.02)
	for z in [-72, -20, 35, 73]:
		_add_palm(Vector3(-91, 0.0, z), 1.15)
	for position_value in [Vector3(-34, 0.2, -68), Vector3(34, 0.2, -62), Vector3(47, 0.2, 78), Vector3(-16, 0.2, 80)]:
		_add_bench(position_value)


func _build_distant_skyline() -> void:
	for index in range(16):
		var x: float = 104.0 + (index % 4) * 22.0
		var z: float = -92.0 + (index / 4) * 55.0
		var height: float = 22.0 + (index * 13 % 38)
		var color: Material = [_materials.navy, _materials.white, _materials.coral, _materials.teal][index % 4] as Material
		_add_static_box("Skyline", Vector3(x, height * 0.5, z), Vector3(16, height, 18), color, self, true)


func _add_streetlight(pos: Vector3) -> void:
	var root := Node3D.new()
	root.name = "Streetlight"
	root.position = pos
	add_child(root)
	_add_cylinder(root, Vector3(0, 3.6, 0), 0.09, 7.2, _materials.dark)
	_add_mesh_box("LampArm", Vector3(0.42, 7.05, 0), Vector3(0.84, 0.09, 0.09), _materials.dark, root)
	_add_mesh_box("Lamp", Vector3(0.8, 6.94, 0), Vector3(0.38, 0.16, 0.32), _materials.window_blue, root)
	var light := NightLight.new()
	light.position = Vector3(0.8, 6.75, 0)
	root.add_child(light)


func _add_palm(pos: Vector3, scale_value: float) -> void:
	var root := Node3D.new()
	root.name = "Palm"
	root.position = pos
	root.scale = Vector3.ONE * scale_value
	add_child(root)
	_add_cylinder(root, Vector3(0, 3.2, 0), 0.22, 6.4, _materials.trunk)
	for index in range(7):
		var leaf := MeshInstance3D.new()
		var mesh := BoxMesh.new()
		mesh.size = Vector3(0.42, 0.12, 4.8)
		mesh.material = _materials.palm
		leaf.mesh = mesh
		leaf.position = Vector3(0, 6.45, 0)
		leaf.rotation = Vector3(-0.26, index * TAU / 7.0, 0)
		leaf.translate_object_local(Vector3(0, 0, -2.0))
		root.add_child(leaf)


func _add_bench(pos: Vector3) -> void:
	var root := Node3D.new()
	root.name = "Bench"
	root.position = pos
	add_child(root)
	_add_mesh_box("Seat", Vector3(0, 0.58, 0), Vector3(2.2, 0.16, 0.65), _materials.trunk, root)
	_add_mesh_box("Back", Vector3(0, 1.0, 0.28), Vector3(2.2, 0.7, 0.12), _materials.trunk, root)
	for x in [-0.8, 0.8]:
		_add_mesh_box("Leg", Vector3(x, 0.28, 0), Vector3(0.12, 0.58, 0.5), _materials.dark, root)


func _add_neon_sign(parent: Node3D, pos: Vector3, label_text: String) -> void:
	var sign := Label3D.new()
	sign.name = "NeonSign"
	sign.text = label_text
	sign.font_size = 72
	sign.modulate = Color("ff4fa6")
	sign.outline_modulate = Color("3d092b")
	sign.outline_size = 10
	sign.position = pos
	sign.no_depth_test = false
	sign.pixel_size = 0.01
	parent.add_child(sign)


func _add_static_box(node_name: String, pos: Vector3, size: Vector3, material: Material, parent: Node3D, collision: bool) -> Node3D:
	var root := Node3D.new()
	root.name = node_name
	root.position = pos
	parent.add_child(root)
	_add_mesh_box("Mesh", Vector3.ZERO, size, material, root)
	if collision:
		var body := StaticBody3D.new()
		body.name = "Collision"
		body.set_collision_layer_value(1, true)
		body.set_collision_mask_value(1, true)
		var shape_node := CollisionShape3D.new()
		var shape := BoxShape3D.new()
		shape.size = size
		shape_node.shape = shape
		body.add_child(shape_node)
		root.add_child(body)
	return root


func _add_mesh_box(node_name: String, pos: Vector3, size: Vector3, material: Material, parent: Node3D) -> MeshInstance3D:
	var node := MeshInstance3D.new()
	node.name = node_name
	var box := BoxMesh.new()
	box.size = size
	box.material = material
	node.mesh = box
	node.position = pos
	parent.add_child(node)
	return node


func _add_cylinder(parent: Node3D, pos: Vector3, radius: float, height: float, material: Material) -> MeshInstance3D:
	var node := MeshInstance3D.new()
	var mesh := CylinderMesh.new()
	mesh.top_radius = radius * 0.76
	mesh.bottom_radius = radius
	mesh.height = height
	mesh.radial_segments = 10
	mesh.material = material
	node.mesh = mesh
	node.position = pos
	parent.add_child(node)
	return node


func _material(color: Color, roughness: float, metallic: float = 0.0) -> StandardMaterial3D:
	var material := StandardMaterial3D.new()
	material.albedo_color = color
	material.roughness = roughness
	material.metallic = metallic
	return material


func _emissive(color: Color, energy: float) -> StandardMaterial3D:
	var material := _material(color, 0.24)
	material.emission_enabled = true
	material.emission = color
	material.emission_energy_multiplier = energy
	return material


class NightLight extends OmniLight3D:
	func _ready() -> void:
		name = "StreetGlow"
		omni_range = 12.0
		light_energy = 2.4
		light_color = Color("8be8ff")
		shadow_enabled = false
		add_to_group("night_lights")

	func set_night_enabled(enabled_value: bool) -> void:
		visible = enabled_value
