class_name BenchmarkDistrict
extends Node3D

const SKYLINE_LODS := [
	"res://assets/models/skyline_lod/building-skyscraper-a.glb",
	"res://assets/models/skyline_lod/building-skyscraper-b.glb",
	"res://assets/models/skyline_lod/building-skyscraper-c.glb",
	"res://assets/models/skyline_lod/building-a.glb",
	"res://assets/models/skyline_lod/building-f.glb",
	"res://assets/models/skyline_lod/building-n.glb",
]

var _materials: Dictionary = {}
var _skyline_scene_cache: Dictionary = {}
var _detail_anchor: Node3D
var _detail_cull_elapsed := 0.0
var detail_cull_distance := 118.0


func _ready() -> void:
	name = "NeonStrandBenchmark"
	_build_materials()
	_build_ground_and_roads()
	_build_blocks()
	_build_street_detail()
	_build_distant_skyline()


func set_detail_anchor(anchor: Node3D) -> void:
	_detail_anchor = anchor
	_update_detail_budget()


func _process(delta: float) -> void:
	if not is_instance_valid(_detail_anchor):
		return
	_detail_cull_elapsed += delta
	if _detail_cull_elapsed < 0.28:
		return
	_detail_cull_elapsed = 0.0
	_update_detail_budget()


func _update_detail_budget() -> void:
	if not is_instance_valid(_detail_anchor):
		return
	for node in get_tree().get_nodes_in_group("district_detail"):
		if node is Node3D and is_ancestor_of(node):
			(node as Node3D).visible = (node as Node3D).global_position.distance_to(_detail_anchor.global_position) <= detail_cull_distance


func _build_materials() -> void:
	_materials.asphalt = MeridianMaterials.pbr("asphalt_02", Color("6c7480"), 5.0, 0.82)
	_materials.sidewalk = MeridianMaterials.pbr("concrete_floor_02", Color("b9b9b3"), 3.5, 0.7)
	_materials.sand = MeridianMaterials.pbr("coast_sand_01", Color("e1bd82"), 4.5, 0.72)
	_materials.white = MeridianMaterials.pbr("white_plaster_02", Color("e8e0d2"), 3.2, 0.78)
	_materials.coral = MeridianMaterials.pbr("white_plaster_02", Color("d86b69"), 3.2, 0.7)
	_materials.teal = MeridianMaterials.pbr("white_plaster_02", Color("2faaa4"), 3.2, 0.72)
	_materials.navy = MeridianMaterials.pbr("white_plaster_02", Color("23344d"), 3.2, 0.75)
	_materials.ocean = MeridianMaterials.ocean()
	_materials.terrain = MeridianMaterials.surface(Color("253e37"), 0.94)
	_materials.gold = MeridianMaterials.surface(Color("c89a48"), 0.31, 0.58)
	_materials.chrome = MeridianMaterials.surface(Color("b9c6cd"), 0.16, 0.82)
	_materials.dark = MeridianMaterials.surface(Color("111722"), 0.54, 0.32)
	_materials.trunk = MeridianMaterials.surface(Color("6f432d"), 0.91)
	_materials.palm = MeridianMaterials.surface(Color("176a47"), 0.84)
	_materials.road_line = MeridianMaterials.surface(Color("e8d28c"), 0.64)
	_materials.window_blue = MeridianMaterials.glass(Color("174a62"), 0.34)
	_materials.window_lit = MeridianMaterials.glass(Color("d99558"), 0.95)
	_materials.window_pink = MeridianMaterials.emissive(Color("ff3f9f"), 3.8)
	_materials.neon_blue = MeridianMaterials.emissive(Color("39dbe8"), 3.5)
	_materials.wood = MeridianMaterials.surface(Color("563b2b"), 0.76)
	_materials.foam = MeridianMaterials.emissive(Color("bfeef0"), 0.45)


func _build_ground_and_roads() -> void:
	_add_static_box("GroundCollision", Vector3(0, -0.55, 0), Vector3(220, 1, 220), _materials.terrain, self, true)
	_add_mesh_box("Ocean", Vector3(-128, -0.28, 0), Vector3(70, 0.28, 220), _materials.ocean, self)
	_add_mesh_box("Beach", Vector3(-84, -0.10, 0), Vector3(25, 0.22, 220), _materials.sand, self)
	_add_mesh_box("CityBase", Vector3(22, -0.18, 0), Vector3(188, 0.25, 220), _materials.terrain, self)
	_add_mesh_box("Promenade", Vector3(-68.5, 0.01, 0), Vector3(6.5, 0.16, 220), _materials.sidewalk, self)
	_add_mesh_box("SeaWall", Vector3(-72.1, 0.38, 0), Vector3(0.4, 0.9, 220), _materials.sidewalk, self)
	_add_mesh_box("ShoreFoam", Vector3(-96.1, -0.015, 0), Vector3(0.35, 0.035, 220), _materials.foam, self)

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
	for x in [-60.15, -35.85, 5.85, 30.15]:
		_add_mesh_box("Curb", Vector3(x, 0.24, -55.5), Vector3(0.28, 0.38, 89), _materials.sidewalk, self)
		_add_mesh_box("Curb", Vector3(x, 0.24, 63.5), Vector3(0.28, 0.38, 93), _materials.sidewalk, self)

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
	for z in [-74.0, -30.0, 46.0, 82.0]:
		_add_road_service_detail(Vector3(-48, 0.09, z))
		_add_road_service_detail(Vector3(18, 0.09, z + 7.0))
	for z in range(-92, 96, 12):
		if abs(z - 8) > 15:
			_add_mesh_box("ParkingTick", Vector3(-56.0, 0.085, z), Vector3(3.0, 0.018, 0.12), _materials.white, self)
			_add_mesh_box("ParkingTick", Vector3(26.0, 0.085, z), Vector3(3.0, 0.018, 0.12), _materials.white, self)


func _build_blocks() -> void:
	_build_art_deco_hotel(Vector3(-18, 0.25, -36))
	_build_night_club(Vector3(53, 0.25, -25))
	_build_corner_shops(Vector3(-15, 0.25, 47))
	_build_apartment(Vector3(56, 0.25, 50))
	_build_beach_pavilion(Vector3(-79, 0.0, -30))
	_build_service_station(Vector3(58, 0.2, 79))
	_add_reflection_probe(Vector3(-19, 7, -33), Vector3(72, 28, 76))
	_add_reflection_probe(Vector3(52, 6, 35), Vector3(74, 24, 96))


func _build_art_deco_hotel(origin: Vector3) -> void:
	var root := Node3D.new()
	root.name = "MarinerHotel"
	root.position = origin
	add_child(root)
	_add_static_box("HotelPodium", Vector3(0, 3.7, -1), Vector3(32, 7.4, 30), _materials.white, root, true)
	_add_static_box("HotelMain", Vector3(0, 12.2, 1), Vector3(29, 17, 26), _materials.white, root, true)
	_add_static_box("HotelTower", Vector3(0, 24.0, 4), Vector3(17, 23, 18), _materials.coral, root, true)
	_add_mesh_box("HotelCrown", Vector3(0, 36.0, 4), Vector3(12, 1.5, 13), _materials.gold, root)
	_add_mesh_box("CrownCap", Vector3(0, 37.0, 4), Vector3(8, 0.5, 9), _materials.dark, root)
	_add_mesh_box("HotelAwning", Vector3(0, 3.4, -16.5), Vector3(12, 0.38, 3.6), _materials.teal, root)
	_add_mesh_box("LobbyGlass", Vector3(0, 2.15, -16.05), Vector3(8.2, 3.8, 0.14), _materials.window_blue, root)
	for x in [-4.2, 0.0, 4.2]:
		_add_cylinder(root, Vector3(x, 1.65, -17.35), 0.11, 3.3, _materials.chrome)
	for x in [-14.4, -9.6, 9.6, 14.4]:
		_add_mesh_box("Pilaster", Vector3(x, 10.0, -14.2), Vector3(0.45, 19.5, 0.65), _materials.coral, root)
	for y in [7.5, 14.8, 20.7]:
		_add_mesh_box("FacadeBand", Vector3(0, y, -14.35 if y < 19 else -5.2), Vector3(30 if y < 19 else 18, 0.42, 0.6), _materials.gold, root)
	for floor in range(5, 34, 4):
		var face_z: float = -14.1 if floor < 21 else -5.15
		var extent: int = 12 if floor < 21 else 6
		for x in range(-extent, extent + 1, 4):
			var glass: Material = _materials.window_lit if (floor + x) % 3 == 0 else _materials.window_blue
			_add_framed_window(root, Vector3(x, floor, face_z), Vector2(2.25, 1.65), glass)
	for floor in range(5, 20, 4):
		for z in [-9.0, -3.0, 3.0, 9.0]:
			var glass: Material = _materials.window_lit if (floor + int(z)) % 3 == 0 else _materials.window_blue
			_add_framed_window(root, Vector3(-14.55, floor, z), Vector2(2.2, 1.6), glass, Vector3(0, PI * 0.5, 0))
	for floor in [2.5, 5.7]:
		for z in [-10.0, -5.0, 0.0, 5.0, 10.0]:
			_add_framed_window(root, Vector3(-16.06, floor, z), Vector2(2.4, 1.55), _materials.window_blue, Vector3(0, PI * 0.5, 0))
	for z in [-12.5, 12.5]:
		_add_mesh_box("SidePilaster", Vector3(-16.22, 3.7, z), Vector3(0.48, 7.2, 0.55), _materials.coral, root)
	for floor in range(22, 34, 4):
		for z in [0.0, 5.0, 10.0]:
			_add_framed_window(root, Vector3(-8.55, floor, z), Vector2(2.0, 1.5), _materials.window_blue, Vector3(0, PI * 0.5, 0))
	for x in [-5.5, 0.0, 5.5]:
		_add_rooftop_unit(root, Vector3(x, 37.6, 4))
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
	_add_mesh_box("ClubTrim", Vector3(0, 8.5, -15.7), Vector3(28, 0.42, 0.45), _materials.window_pink, root)
	_add_mesh_box("EntryAwning", Vector3(0, 4.2, -16.2), Vector3(9, 0.35, 2.8), _materials.window_pink, root)
	_add_mesh_box("DanceFloor", Vector3(0, 0.14, 4), Vector3(15, 0.12, 12), _materials.window_blue, root)
	_add_static_box("Bar", Vector3(11.8, 1.1, 5), Vector3(3.5, 2.2, 13), _materials.coral, root, true)
	_add_mesh_box("BackBarGlass", Vector3(13.55, 4.0, 5), Vector3(0.12, 4.0, 10), _materials.window_lit, root)
	for z in [0.0, 4.0, 8.0]:
		_add_cylinder(root, Vector3(-10.5, 0.65, z), 0.38, 0.75, _materials.coral)
		_add_mesh_box("LoungeTable", Vector3(-10.5, 1.1, z), Vector3(1.5, 0.12, 1.5), _materials.gold, root)
	for index in range(6):
		var color: Material = _materials.window_pink if index % 2 == 0 else _materials.window_blue
		_add_mesh_box("CeilingNeon", Vector3(-10 + index * 4, 9.9, 3), Vector3(0.18, 0.18, 18), color, root)
	for x in [-12, -8, 8, 12]:
		_add_framed_window(root, Vector3(x, 5.5, -15.6), Vector2(2.4, 3.3), _materials.window_blue)
	for x in [-3.2, 3.2]:
		_add_mesh_box("GlassDoor", Vector3(x, 2.1, -15.45), Vector3(2.8, 4.1, 0.12), _materials.window_blue, root)
		_add_mesh_box("DoorHandle", Vector3(x + (-0.8 if x < 0 else 0.8), 2.1, -15.7), Vector3(0.05, 1.0, 0.05), _materials.chrome, root)
	for x in [-15.5, 15.5]:
		_add_mesh_box("NeonFin", Vector3(x, 6.0, -15.65), Vector3(0.2, 8.5, 0.28), _materials.neon_blue, root)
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
		_add_mesh_box("Parapet", Vector3(x, 7.5, 0), Vector3(9.9, 0.55, 25.4), color, root)
		_add_mesh_box("Awning", Vector3(x, 3.0, -13.0), Vector3(8.0, 0.35, 2.2), color, root)
		_add_framed_window(root, Vector3(x - 1.0, 2.2, -12.56), Vector2(5.2, 2.7), _materials.window_lit)
		_add_mesh_box("ShopDoor", Vector3(x + 3.0, 1.7, -12.65), Vector3(1.45, 3.3, 0.13), _materials.window_blue, root)
		_add_shop_sign(root, Vector3(x, 5.0, -12.85), ["CUBANO", "VINYL", "BOTANICA"][index], color)


func _build_apartment(origin: Vector3) -> void:
	var root := Node3D.new()
	root.name = "SunsetApartments"
	root.position = origin
	add_child(root)
	_add_static_box("Apartment", Vector3(0, 11, 0), Vector3(34, 22, 30), _materials.white, root, true)
	_add_mesh_box("RoofDeck", Vector3(0, 22.5, 0), Vector3(30, 1, 26), _materials.teal, root)
	for floor in range(3, 21, 4):
		for x in range(-13, 14, 6):
			var glass: Material = _materials.window_lit if (floor + x) % 4 == 0 else _materials.window_blue
			_add_framed_window(root, Vector3(x, floor, -15.05), Vector2(2.6, 1.8), glass)
			_add_mesh_box("Balcony", Vector3(x, floor - 0.9, -16.0), Vector3(4.4, 0.16, 1.8), _materials.coral, root)
			_add_mesh_box("BalconyRail", Vector3(x, floor - 0.25, -16.82), Vector3(4.2, 0.78, 0.08), _materials.chrome, root)
	for floor in range(3, 21, 4):
		for z in [-10.0, -3.5, 3.5, 10.0]:
			_add_framed_window(root, Vector3(-17.05, floor, z), Vector2(2.2, 1.7), _materials.window_blue, Vector3(0, PI * 0.5, 0))
	_add_rooftop_unit(root, Vector3(-8, 23.6, 3))
	_add_rooftop_unit(root, Vector3(7, 23.6, -4))
	_add_cylinder(root, Vector3(0, 25.0, 0), 1.4, 2.4, _materials.chrome)


func _build_beach_pavilion(origin: Vector3) -> void:
	var root := Node3D.new()
	root.name = "BeachPavilion"
	root.position = origin
	add_child(root)
	_add_static_box("PavilionCore", Vector3(0, 2.0, 2.0), Vector3(10, 4, 14), _materials.white, root, true)
	_add_mesh_box("Roof", Vector3(0, 4.5, 0), Vector3(16, 0.55, 23), _materials.teal, root)
	_add_framed_window(root, Vector3(0, 2.1, -5.08), Vector2(7.0, 2.8), _materials.window_lit)
	for x in [-6.5, 6.5]:
		for z in [-9.0, 9.0]:
			_add_cylinder(root, Vector3(x, 2.15, z), 0.18, 4.3, _materials.white)
	_add_neon_sign(root, Vector3(0, 3.0, -10.35), "TIDE")


func _build_street_detail() -> void:
	for z in range(-88, 96, 18):
		for x in [-59.5, -36.5, 6.2, 29.8]:
			_add_streetlight(Vector3(x, 0.2, z), x < -40.0 or x > 20.0)
	for z in [-86, -62, -38, -14, 34, 58, 82]:
		_add_palm(Vector3(-68, 0.0, z), 1.0 + fmod(abs(z), 7.0) * 0.02)
	for z in [-72, -20, 35, 73]:
		_add_palm(Vector3(-91, 0.0, z), 1.15)
	for position_value in [Vector3(-34, 0.2, -68), Vector3(34, 0.2, -62), Vector3(47, 0.2, 78), Vector3(-16, 0.2, 80)]:
		_add_bench(position_value)
	for position_value in [Vector3(-65.7, 0.2, -64), Vector3(-65.7, 0.2, -18), Vector3(-65.7, 0.2, 42), Vector3(-65.7, 0.2, 76)]:
		_add_planter(position_value)
	for position_value in [Vector3(-60.0, 0.22, -24), Vector3(6.0, 0.22, 42), Vector3(30.0, 0.22, -48)]:
		_add_fire_hydrant(position_value)
	_add_bus_shelter(Vector3(30.0, 0.24, 28.0))
	_add_bus_shelter(Vector3(-59.0, 0.24, 54.0), PI)
	for z in range(-96, 97, 16):
		_add_boardwalk_bollard(Vector3(-71.0, 0.18, z))


func _build_distant_skyline() -> void:
	for index in range(16):
		var x: float = 104.0 + (index % 4) * 22.0
		var z: float = -92.0 + (index / 4) * 55.0
		var scene := _get_skyline_scene(SKYLINE_LODS[index % SKYLINE_LODS.size()])
		if not scene:
			continue
		var tower := scene.instantiate() as Node3D
		tower.name = "SkylineLOD"
		tower.position = Vector3(x, 0, z)
		tower.rotation.y = (index % 4) * PI * 0.5
		var scale_value: float = 10.0 + (index % 3) * 1.7
		tower.scale = Vector3.ONE * scale_value
		tower.add_to_group("skyline_lod")
		add_child(tower)
		for mesh in tower.find_children("*", "MeshInstance3D", true, false):
			(mesh as MeshInstance3D).cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_ON
			(mesh as MeshInstance3D).visibility_range_end = 340.0


func _get_skyline_scene(path: String) -> PackedScene:
	var cached_scene := _skyline_scene_cache.get(path) as PackedScene
	if cached_scene:
		return cached_scene
	var scene := load(path) as PackedScene
	if scene:
		_skyline_scene_cache[path] = scene
	return scene


func _add_streetlight(pos: Vector3, warm: bool) -> void:
	var root := Node3D.new()
	root.name = "Streetlight"
	root.add_to_group("district_detail")
	root.position = pos
	add_child(root)
	_add_cylinder(root, Vector3(0, 3.6, 0), 0.08, 7.2, _materials.dark)
	_add_cylinder(root, Vector3(0, 0.16, 0), 0.24, 0.32, _materials.dark)
	_add_mesh_box("LampArm", Vector3(0.45, 7.05, 0), Vector3(0.9, 0.08, 0.08), _materials.dark, root)
	var lamp_material: Material = _materials.window_lit if warm else _materials.neon_blue
	_add_mesh_box("Lamp", Vector3(0.86, 6.92, 0), Vector3(0.42, 0.15, 0.34), lamp_material, root)
	var light := NightLight.new()
	light.position = Vector3(0.8, 6.75, 0)
	light.warm = warm
	root.add_child(light)


func _add_palm(pos: Vector3, scale_value: float) -> void:
	var root := Node3D.new()
	root.name = "Palm"
	root.add_to_group("district_detail")
	root.position = pos
	root.scale = Vector3.ONE * scale_value
	add_child(root)
	for segment in range(5):
		var segment_y := 0.7 + segment * 1.25
		var segment_x := sin(segment * 0.7) * 0.12
		_add_cylinder(root, Vector3(segment_x, segment_y, 0), 0.25 - segment * 0.018, 1.38, _materials.trunk)
	for index in range(9):
		_add_palm_frond(root, index * TAU / 9.0, 6.55 + sin(index * 1.7) * 0.08)
	for index in range(3):
		var coconut := MeshInstance3D.new()
		var coconut_mesh := SphereMesh.new()
		coconut_mesh.radius = 0.16
		coconut_mesh.height = 0.3
		coconut_mesh.material = _materials.trunk
		coconut.mesh = coconut_mesh
		coconut.position = Vector3(cos(index * TAU / 3.0) * 0.22, 6.28, sin(index * TAU / 3.0) * 0.22)
		root.add_child(coconut)


func _add_bench(pos: Vector3) -> void:
	var root := Node3D.new()
	root.name = "Bench"
	root.add_to_group("district_detail")
	root.position = pos
	add_child(root)
	_add_mesh_box("Seat", Vector3(0, 0.58, 0), Vector3(2.2, 0.16, 0.65), _materials.wood, root)
	_add_mesh_box("Back", Vector3(0, 1.0, 0.28), Vector3(2.2, 0.7, 0.12), _materials.wood, root)
	for x in [-0.8, 0.8]:
		_add_mesh_box("Leg", Vector3(x, 0.28, 0), Vector3(0.12, 0.58, 0.5), _materials.dark, root)


func _build_service_station(origin: Vector3) -> void:
	var root := Node3D.new()
	root.name = "MeridianMotors"
	root.position = origin
	add_child(root)
	_add_static_box("ServiceBuilding", Vector3(0, 3.4, 0), Vector3(26, 6.8, 20), _materials.navy, root, true)
	_add_mesh_box("ServiceCanopy", Vector3(-15, 4.6, -3), Vector3(16, 0.55, 13), _materials.teal, root)
	for x in [-21.0, -9.0]:
		for z in [-8.0, 2.0]:
			_add_cylinder(root, Vector3(x, 2.3, z), 0.16, 4.6, _materials.chrome)
	for x in [-7.0, 0.0, 7.0]:
		_add_framed_window(root, Vector3(x, 3.0, -10.05), Vector2(4.8, 3.8), _materials.window_blue)
	_add_shop_sign(root, Vector3(0, 6.1, -10.35), "MERIDIAN MOTORS", _materials.neon_blue)
	for x in [-18.0, -12.0]:
		_add_mesh_box("FuelIsland", Vector3(x, 0.35, -3), Vector3(2.3, 0.28, 6.0), _materials.sidewalk, root)
		_add_mesh_box("FuelPump", Vector3(x, 1.3, -3), Vector3(0.8, 1.8, 0.72), _materials.coral, root)
		_add_mesh_box("PumpDisplay", Vector3(x, 1.55, -3.38), Vector3(0.46, 0.45, 0.05), _materials.window_blue, root)


func _add_framed_window(parent: Node3D, pos: Vector3, size: Vector2, glass: Material, rotation_value := Vector3.ZERO) -> void:
	var root := Node3D.new()
	root.name = "FramedWindow"
	root.position = pos
	root.rotation = rotation_value
	parent.add_child(root)
	_add_mesh_box("Glass", Vector3.ZERO, Vector3(size.x, size.y, 0.11), glass, root)
	var frame := 0.085
	_add_mesh_box("FrameTop", Vector3(0, size.y * 0.5, -0.05), Vector3(size.x + 0.22, frame, 0.18), _materials.chrome, root)
	_add_mesh_box("FrameBottom", Vector3(0, -size.y * 0.5, -0.05), Vector3(size.x + 0.22, frame, 0.18), _materials.chrome, root)
	_add_mesh_box("FrameLeft", Vector3(-size.x * 0.5, 0, -0.05), Vector3(frame, size.y, 0.18), _materials.chrome, root)
	_add_mesh_box("FrameRight", Vector3(size.x * 0.5, 0, -0.05), Vector3(frame, size.y, 0.18), _materials.chrome, root)
	_add_mesh_box("Mullion", Vector3(0, 0, -0.06), Vector3(frame * 0.8, size.y, 0.19), _materials.chrome, root)


func _add_rooftop_unit(parent: Node3D, pos: Vector3) -> void:
	var root := Node3D.new()
	root.name = "RooftopMechanical"
	root.position = pos
	parent.add_child(root)
	_add_mesh_box("Housing", Vector3.ZERO, Vector3(2.8, 1.5, 2.2), _materials.dark, root)
	for x in [-0.75, 0.0, 0.75]:
		_add_mesh_box("Vent", Vector3(x, 0.1, -1.13), Vector3(0.4, 0.55, 0.05), _materials.chrome, root)
	_add_cylinder(root, Vector3(0, 1.25, 0), 0.42, 0.65, _materials.chrome)


func _add_shop_sign(parent: Node3D, pos: Vector3, text_value: String, material: Material) -> void:
	_add_mesh_box("SignBacking", pos, Vector3(7.8, 1.15, 0.18), _materials.dark, parent)
	var label := Label3D.new()
	label.name = "StorefrontSign"
	label.text = text_value
	label.font_size = 54
	label.pixel_size = 0.008
	label.modulate = (material as StandardMaterial3D).albedo_color if material is StandardMaterial3D else Color.WHITE
	label.outline_modulate = Color("0b1019")
	label.outline_size = 9
	label.position = pos + Vector3(0, 0, -0.13)
	parent.add_child(label)


func _add_road_service_detail(pos: Vector3) -> void:
	var manhole := MeshInstance3D.new()
	manhole.name = "Manhole"
	var mesh := CylinderMesh.new()
	mesh.top_radius = 0.64
	mesh.bottom_radius = 0.64
	mesh.height = 0.025
	mesh.radial_segments = 24
	mesh.material = _materials.dark
	manhole.mesh = mesh
	manhole.position = pos
	add_child(manhole)
	for offset in [-0.32, 0.0, 0.32]:
		_add_mesh_box("ManholeGroove", pos + Vector3(offset, 0.025, 0), Vector3(0.06, 0.018, 0.95), _materials.chrome, self)


func _add_planter(pos: Vector3) -> void:
	var root := Node3D.new()
	root.name = "PromenadePlanter"
	root.add_to_group("district_detail")
	root.position = pos
	add_child(root)
	_add_mesh_box("Planter", Vector3(0, 0.42, 0), Vector3(2.1, 0.82, 1.2), _materials.sidewalk, root)
	for index in range(5):
		var shrub := MeshInstance3D.new()
		var mesh := SphereMesh.new()
		mesh.radius = 0.38
		mesh.height = 0.62
		mesh.radial_segments = 10
		mesh.rings = 6
		mesh.material = _materials.palm
		shrub.mesh = mesh
		shrub.position = Vector3(-0.72 + index * 0.36, 0.93 + sin(index) * 0.08, 0)
		root.add_child(shrub)


func _add_fire_hydrant(pos: Vector3) -> void:
	var root := Node3D.new()
	root.name = "FireHydrant"
	root.add_to_group("district_detail")
	root.position = pos
	add_child(root)
	_add_cylinder(root, Vector3(0, 0.42, 0), 0.18, 0.72, _materials.coral)
	_add_cylinder(root, Vector3(0, 0.82, 0), 0.25, 0.15, _materials.coral)
	_add_mesh_box("Valve", Vector3(0.25, 0.48, 0), Vector3(0.28, 0.2, 0.2), _materials.gold, root)


func _add_bus_shelter(pos: Vector3, yaw := 0.0) -> void:
	var root := Node3D.new()
	root.name = "BusShelter"
	root.add_to_group("district_detail")
	root.position = pos
	root.rotation.y = yaw
	add_child(root)
	_add_mesh_box("BackGlass", Vector3(0, 1.45, 0.5), Vector3(4.8, 2.7, 0.08), _materials.window_blue, root)
	_add_mesh_box("Roof", Vector3(0, 2.9, 0), Vector3(5.4, 0.15, 1.8), _materials.teal, root)
	for x in [-2.4, 2.4]:
		_add_cylinder(root, Vector3(x, 1.42, 0.5), 0.06, 2.84, _materials.chrome)
	_add_mesh_box("Bench", Vector3(0, 0.62, 0.25), Vector3(3.8, 0.14, 0.55), _materials.wood, root)


func _add_boardwalk_bollard(pos: Vector3) -> void:
	var bollard := _add_cylinder(self, pos + Vector3(0, 0.45, 0), 0.12, 0.9, _materials.dark)
	bollard.add_to_group("district_detail")


func _add_palm_frond(parent: Node3D, yaw: float, height: float) -> void:
	var frond := MeshInstance3D.new()
	frond.name = "PalmFrond"
	var mesh := PrismMesh.new()
	mesh.size = Vector3(0.7, 0.08, 4.8)
	mesh.left_to_right = 0.06
	mesh.material = _materials.palm
	frond.mesh = mesh
	frond.position = Vector3(0, height, 0)
	frond.rotation = Vector3(-0.18, yaw, 0)
	frond.translate_object_local(Vector3(0, 0, -2.0))
	parent.add_child(frond)


func _add_reflection_probe(pos: Vector3, dimensions: Vector3) -> void:
	var probe := ReflectionProbe.new()
	probe.name = "DistrictReflectionProbe"
	probe.position = pos
	probe.size = dimensions
	probe.origin_offset = Vector3(0, -dimensions.y * 0.2, 0)
	probe.intensity = 0.72
	probe.max_distance = 150.0
	probe.update_mode = ReflectionProbe.UPDATE_ONCE
	probe.add_to_group("district_reflection_probes")
	add_child(probe)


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
	var warm := false

	func _ready() -> void:
		name = "StreetGlow"
		omni_range = 13.5
		light_energy = 2.1
		light_color = Color("ffd09a") if warm else Color("76ddff")
		shadow_enabled = false
		add_to_group("night_lights")

	func set_night_enabled(enabled_value: bool) -> void:
		visible = enabled_value
