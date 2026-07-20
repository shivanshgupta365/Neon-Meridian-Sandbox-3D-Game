class_name MeridianMapView
extends Control

var player: RookController
var mission: MissionSystem
var wanted: WantedSystem
var interactions: WorldInteractionSystem
var heading_up := true
var world_range := 70.0
var show_labels := false


func setup(player_value: RookController, mission_value: MissionSystem, wanted_value: WantedSystem, interaction_value: WorldInteractionSystem) -> void:
	player = player_value
	mission = mission_value
	wanted = wanted_value
	interactions = interaction_value
	mouse_filter = Control.MOUSE_FILTER_IGNORE


func _process(_delta: float) -> void:
	queue_redraw()


func _draw() -> void:
	draw_rect(Rect2(Vector2.ZERO, size), Color(0.015, 0.025, 0.055, 0.94), true)
	draw_rect(Rect2(Vector2(5, 5), size - Vector2(10, 10)), Color("2c8a93"), false, 2.0)
	if not is_instance_valid(player):
		return
	_draw_road([Vector3(-48, 0, -105), Vector3(-48, 0, 105)], 14.0)
	_draw_road([Vector3(18, 0, -105), Vector3(18, 0, 105)], 14.0)
	_draw_road([Vector3(-105, 0, 8), Vector3(105, 0, 8)], 14.0)
	_draw_district_blocks()
	_draw_icon(WorldInteractionSystem.SHOP_POSITION, Color("ffcf70"), 4.5)
	_draw_icon(WorldInteractionSystem.GARAGE_POSITION, Color("58e3d6"), 4.5)
	if mission.stage < 6:
		_draw_icon(mission.current_target_position(), Color("ffd84e"), 6.0)
	for responder in wanted.responders:
		if is_instance_valid(responder):
			_draw_icon(responder.global_position, Color("4f8fff"), 4.0)
	_draw_player()
	if show_labels:
		_draw_labels()


func _draw_road(points_3d: Array[Vector3], width_meters: float) -> void:
	var points := PackedVector2Array()
	for point in points_3d:
		points.append(_world_to_map(point))
	var width_pixels := maxf(width_meters / world_range * minf(size.x, size.y) * 0.5, 2.0)
	draw_polyline(points, Color("42516b"), width_pixels, true)
	draw_polyline(points, Color("aab6c8"), 1.0, true)


func _draw_district_blocks() -> void:
	var blocks := [
		[Vector3(-33, 0, -50), Vector3(-3, 0, -22), Color("db5f70")],
		[Vector3(36, 0, -41), Vector3(70, 0, -10), Color("702b78")],
		[Vector3(-31, 0, 34), Vector3(1, 0, 60), Color("dfb550")],
		[Vector3(39, 0, 35), Vector3(73, 0, 65), Color("d8d5ce")],
	]
	for block in blocks:
		var a := _world_to_map(block[0] as Vector3)
		var b := _world_to_map(block[1] as Vector3)
		var rect := Rect2(Vector2(minf(a.x, b.x), minf(a.y, b.y)), Vector2(absf(b.x - a.x), absf(b.y - a.y)))
		draw_rect(rect, block[2] as Color, true)


func _draw_player() -> void:
	var center := size * 0.5 if heading_up else _world_to_map(player.global_position)
	var direction := Vector2(0, -1) if heading_up else Vector2(-sin(player.rotation.y), -cos(player.rotation.y))
	var side := Vector2(-direction.y, direction.x)
	var triangle := PackedVector2Array([center + direction * 8.0, center - direction * 5.0 + side * 5.0, center - direction * 5.0 - side * 5.0])
	draw_colored_polygon(triangle, Color.WHITE)


func _draw_icon(world_position: Vector3, color: Color, radius: float) -> void:
	var point := _world_to_map(world_position)
	if point.x < 8 or point.y < 8 or point.x > size.x - 8 or point.y > size.y - 8:
		return
	draw_circle(point, radius, color)
	draw_circle(point, radius + 2.0, Color(color, 0.45), false, 1.5)


func _draw_labels() -> void:
	var font := ThemeDB.fallback_font
	draw_string(font, _world_to_map(Vector3(-17, 0, -35)), "MARINER HOTEL", HORIZONTAL_ALIGNMENT_CENTER, -1, 15, Color.WHITE)
	draw_string(font, _world_to_map(Vector3(52, 0, -25)), "MIRAGE CLUB", HORIZONTAL_ALIGNMENT_CENTER, -1, 15, Color("ff8dcc"))
	draw_string(font, _world_to_map(Vector3(-78, 0, 0)), "NEON STRAND", HORIZONTAL_ALIGNMENT_CENTER, -1, 17, Color("7de7ed"))
	draw_string(font, Vector2(24, 36), "MERIDIAN BAY  //  BENCHMARK DISTRICT", HORIZONTAL_ALIGNMENT_LEFT, -1, 19, Color("ffcf70"))


func _world_to_map(world_position: Vector3) -> Vector2:
	var center_world := player.global_position if heading_up else Vector3.ZERO
	var relative := Vector2(world_position.x - center_world.x, world_position.z - center_world.z)
	if heading_up:
		relative = relative.rotated(player.rotation.y)
	var scale_value := minf(size.x, size.y) * 0.5 / world_range
	return size * 0.5 + relative * scale_value
