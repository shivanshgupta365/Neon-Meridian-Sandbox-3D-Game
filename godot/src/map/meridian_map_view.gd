class_name MeridianMapView
extends Control

const MAP_EDGE_INSET := 8.0
const FRAME_INSET := 5.0
const FRAME_WIDTH := 2.0
const ROAD_CASING_WIDTH := 4.0
const ICON_HALO_WIDTH := 2.0
const PLAYER_MARKER_EXTENT := 8.0
const LABEL_PADDING := Vector2(5.0, 3.0)
const CITY_ROAD_WIDTH := 18.0
const LANDING_ZONE_RADIUS := 7.0

var player: RookController
var mission: MissionSystem
var wanted: WantedSystem
var interactions: WorldInteractionSystem
var heading_up := true
var world_range := 70.0
var show_labels := false
var center_world := Vector3.ZERO
var _target_provider: Callable


func setup(player_value: RookController, mission_value: MissionSystem, wanted_value: WantedSystem, interaction_value: WorldInteractionSystem) -> void:
	player = player_value
	mission = mission_value
	wanted = wanted_value
	interactions = interaction_value
	clip_contents = true
	mouse_filter = Control.MOUSE_FILTER_IGNORE


func set_target_provider(provider: Callable) -> void:
	_target_provider = provider


func _process(_delta: float) -> void:
	if not _should_queue_redraw():
		return
	queue_redraw()


func _should_queue_redraw() -> bool:
	return is_visible_in_tree()


func _draw() -> void:
	draw_rect(Rect2(Vector2.ZERO, size), Color(0.015, 0.025, 0.055, 0.94), true)
	if not is_instance_valid(_map_target()):
		_draw_frame()
		return
	_draw_district_blocks()
	_draw_city_roads()
	_draw_airport_roads()
	if show_labels:
		_draw_landing_zones()
		_draw_labels()
	_draw_interaction_markers()
	if is_instance_valid(mission) and mission.stage < 6:
		_draw_icon(mission.current_target_position(), Color("ffd84e"), 6.0)
	if is_instance_valid(wanted):
		for responder in wanted.responders:
			if is_instance_valid(responder):
				_draw_icon(responder.global_position, Color("4f8fff"), 4.0)
		if wanted.roadblock_active:
			_draw_icon(wanted.roadblock_position, Color("ff784f"), 5.0)
	_draw_player()
	_draw_frame()


func _draw_interaction_markers() -> void:
	if not is_instance_valid(interactions):
		return
	for marker in interactions.get_map_markers():
		var marker_position: Variant = marker.get("position", Vector3.ZERO)
		var marker_color: Variant = marker.get("color", Color.WHITE)
		if marker_position is Vector3 and marker_color is Color:
			_draw_icon(marker_position as Vector3, marker_color as Color, 5.0)
			if show_labels and str(marker.get("id", "")).begins_with("travel_to_"):
				_draw_world_label(ThemeDB.fallback_font, marker_position as Vector3, str(marker.get("label", "TRANSIT")), 11, marker_color as Color)


func _draw_road(points_3d: Array[Vector3], width_meters: float) -> void:
	var width_pixels := maxf(width_meters / world_range * minf(size.x, size.y) * 0.5, 2.0)
	for segment in _road_segments(points_3d, width_pixels):
		if segment[0].distance_to(segment[1]) <= 0.001:
			continue
		draw_polyline(segment, Color("18243a"), width_pixels + ROAD_CASING_WIDTH, true)
		draw_polyline(segment, Color("52627c"), width_pixels, true)
		draw_polyline(segment, Color("c6cfdb"), 1.0, true)


func _road_segments(points_3d: Array[Vector3], width_pixels: float) -> Array[PackedVector2Array]:
	var segments: Array[PackedVector2Array] = []
	if points_3d.size() < 2:
		return segments
	var stroke_bounds := _map_bounds().grow(-(width_pixels + ROAD_CASING_WIDTH) * 0.5)
	for index in range(points_3d.size() - 1):
		var clipped := _clip_segment_to_rect(
			_world_to_map(points_3d[index]),
			_world_to_map(points_3d[index + 1]),
			stroke_bounds
		)
		if clipped.size() == 2:
			segments.append(clipped)
	return segments


func _clip_segment_to_rect(from: Vector2, to: Vector2, bounds: Rect2) -> PackedVector2Array:
	var delta := to - from
	var entry := 0.0
	var exit := 1.0
	var denominators := PackedFloat64Array([-delta.x, delta.x, -delta.y, delta.y])
	var distances := PackedFloat64Array([
		from.x - bounds.position.x,
		bounds.end.x - from.x,
		from.y - bounds.position.y,
		bounds.end.y - from.y,
	])
	for index in range(denominators.size()):
		var denominator := denominators[index]
		var distance := distances[index]
		if is_zero_approx(denominator):
			if distance < 0.0:
				return PackedVector2Array()
			continue
		var ratio := distance / denominator
		if denominator < 0.0:
			entry = maxf(entry, ratio)
		else:
			exit = minf(exit, ratio)
		if entry > exit:
			return PackedVector2Array()
	return PackedVector2Array([from + delta * entry, from + delta * exit])


func _clip_polygon_to_rect(polygon: PackedVector2Array, bounds: Rect2) -> PackedVector2Array:
	var clipped: PackedVector2Array = polygon
	clipped = _clip_polygon_axis(clipped, bounds.position.x, 0, true)
	clipped = _clip_polygon_axis(clipped, bounds.end.x, 0, false)
	clipped = _clip_polygon_axis(clipped, bounds.position.y, 1, true)
	return _clip_polygon_axis(clipped, bounds.end.y, 1, false)


func _clip_polygon_axis(polygon: PackedVector2Array, boundary: float, axis: int, keep_greater: bool) -> PackedVector2Array:
	var clipped := PackedVector2Array()
	if polygon.is_empty():
		return clipped
	var previous := polygon[polygon.size() - 1]
	var previous_inside := previous[axis] >= boundary if keep_greater else previous[axis] <= boundary
	for current in polygon:
		var current_inside := current[axis] >= boundary if keep_greater else current[axis] <= boundary
		if current_inside != previous_inside:
			var delta := current - previous
			var denominator := delta[axis]
			if not is_zero_approx(denominator):
				clipped.append(previous + delta * ((boundary - previous[axis]) / denominator))
		if current_inside:
			clipped.append(current)
		previous = current
		previous_inside = current_inside
	return clipped


func _draw_district_blocks() -> void:
	for city in CityManager.city_definitions():
		_draw_city_footprint(city)
		if city.id == &"neon_strand":
			_draw_neon_strand_blocks()
		else:
			_draw_city_block_grid(city)
	_draw_airport_blocks()


func _draw_city_footprint(city: CityDefinition) -> void:
	var half_extent := city.extent * 0.5
	var from := city.center - Vector3(half_extent.x, 0.0, half_extent.y)
	var to := city.center + Vector3(half_extent.x, 0.0, half_extent.y)
	_draw_district_block(from, to, city.accent.darkened(0.45), 0.32)


func _draw_neon_strand_blocks() -> void:
	var blocks := [
		[Vector3(-33, 0, -50), Vector3(-3, 0, -22), Color("db5f70")],
		[Vector3(36, 0, -41), Vector3(70, 0, -10), Color("702b78")],
		[Vector3(-31, 0, 34), Vector3(1, 0, 60), Color("dfb550")],
		[Vector3(39, 0, 35), Vector3(73, 0, 65), Color("d8d5ce")],
	]
	for block in blocks:
		_draw_district_block(block[0] as Vector3, block[1] as Vector3, block[2] as Color)


func _draw_city_block_grid(city: CityDefinition) -> void:
	var parcel_size := Vector2(city.extent.x * 0.2, city.extent.y * 0.15)
	for x_ratio in [-0.23, 0.23]:
		for z_ratio in [-0.22, 0.0, 0.22]:
			var parcel_center := city.center + Vector3(city.extent.x * x_ratio, 0.0, city.extent.y * z_ratio)
			var parcel_from := parcel_center - Vector3(parcel_size.x * 0.5, 0.0, parcel_size.y * 0.5)
			var parcel_to := parcel_center + Vector3(parcel_size.x * 0.5, 0.0, parcel_size.y * 0.5)
			var block_color := city.accent.lightened(0.08) if is_zero_approx(z_ratio) else city.accent
			_draw_district_block(parcel_from, parcel_to, block_color)


func _draw_airport_blocks() -> void:
	_draw_district_block(Vector3(110, 0, -115), Vector3(470, 0, 115), Color("405d78"), 0.48)
	_draw_district_block(Vector3(233, 0, -48), Vector3(315, 0, 84), Color("6d8ca6"))
	_draw_district_block(Vector3(217, 0, 35), Vector3(271, 0, 69), Color("b9d7e9"))
	_draw_district_block(Vector3(229, 0, -69), Vector3(275, 0, -31), Color("9baebf"))


func _draw_district_block(from: Vector3, to: Vector3, color: Color, alpha := 0.72) -> void:
	var polygon := PackedVector2Array([
		_world_to_map(Vector3(from.x, 0.0, from.z)),
		_world_to_map(Vector3(to.x, 0.0, from.z)),
		_world_to_map(Vector3(to.x, 0.0, to.z)),
		_world_to_map(Vector3(from.x, 0.0, to.z)),
	])
	polygon = _clip_polygon_to_rect(polygon, _map_bounds())
	if polygon.size() < 3:
		return
	draw_colored_polygon(polygon, Color(color, alpha))
	polygon.append(polygon[0])
	draw_polyline(polygon, color.lightened(0.18), 1.5, true)


func _draw_city_roads() -> void:
	for city in CityManager.city_definitions():
		if city.id == &"neon_strand":
			_draw_road([Vector3(-48, 0, -105), Vector3(-48, 0, 105)], 14.0)
			_draw_road([Vector3(18, 0, -105), Vector3(18, 0, 105)], 14.0)
			_draw_road([Vector3(-105, 0, 8), Vector3(105, 0, 8)], 14.0)
			continue
		var half_extent := city.extent * 0.5
		for x_ratio in [-0.46, 0.0, 0.46]:
			var x: float = city.center.x + city.extent.x * float(x_ratio)
			_draw_road([Vector3(x, 0, city.center.z - half_extent.y + 4.0), Vector3(x, 0, city.center.z + half_extent.y - 4.0)], CITY_ROAD_WIDTH)
		for z_ratio in [-0.42, 0.0, 0.42]:
			var z: float = city.center.z + city.extent.y * float(z_ratio)
			_draw_road([Vector3(city.center.x - half_extent.x + 4.0, 0, z), Vector3(city.center.x + half_extent.x - 4.0, 0, z)], CITY_ROAD_WIDTH)


func _draw_airport_roads() -> void:
	_draw_road([Vector3(105, 0, 8), Vector3(245, 0, 8)], CITY_ROAD_WIDTH)
	_draw_road([Vector3(190, 0, 8), Vector3(190, 0, 66)], 14.0)
	_draw_road([Vector3(355, 0, -105), Vector3(355, 0, 105)], 78.0)


func _draw_player() -> void:
	var map_target := _map_target()
	var raw_center := size * 0.5 if heading_up else _world_to_map(map_target.global_position)
	var center := _clamp_point_to_map(raw_center, PLAYER_MARKER_EXTENT)
	var direction := Vector2(0, -1) if heading_up else Vector2(-sin(map_target.rotation.y), -cos(map_target.rotation.y))
	var side := Vector2(-direction.y, direction.x)
	var triangle := PackedVector2Array([center + direction * 8.0, center - direction * 5.0 + side * 5.0, center - direction * 5.0 - side * 5.0])
	draw_colored_polygon(triangle, Color.WHITE)


func _draw_icon(world_position: Vector3, color: Color, radius: float) -> void:
	var point := _icon_map_position(world_position, radius)
	draw_circle(point, radius, color)
	draw_circle(point, radius + ICON_HALO_WIDTH, Color(color, 0.45), false, 1.5)


func _icon_map_position(world_position: Vector3, radius: float) -> Vector2:
	return _clamp_point_to_map(_world_to_map(world_position), radius + ICON_HALO_WIDTH)


func _draw_landing_zones() -> void:
	for city in CityManager.city_definitions():
		_draw_landing_zone(city.landing_zone, city.accent)


func _draw_landing_zone(world_position: Vector3, color: Color) -> void:
	var point := _world_to_map(world_position)
	var bounds := _map_bounds().grow(-LANDING_ZONE_RADIUS - ICON_HALO_WIDTH)
	if not bounds.has_point(point):
		return
	var diamond := PackedVector2Array([
		point + Vector2(0.0, -LANDING_ZONE_RADIUS),
		point + Vector2(LANDING_ZONE_RADIUS, 0.0),
		point + Vector2(0.0, LANDING_ZONE_RADIUS),
		point + Vector2(-LANDING_ZONE_RADIUS, 0.0),
		point + Vector2(0.0, -LANDING_ZONE_RADIUS),
	])
	draw_polyline(diamond, color.lightened(0.2), 2.0, true)
	draw_circle(point, 2.5, color)


func _draw_labels() -> void:
	var font := ThemeDB.fallback_font
	for city in CityManager.city_definitions():
		_draw_world_label(font, city.center, city.display_name, 19, city.accent.lightened(0.18))
		_draw_world_label(font, city.landing_zone + Vector3(0, 0, 18), "LANDING ZONE", 12, city.accent.lightened(0.28))
	_draw_world_label(font, Vector3(-17, 0, -35), "MARINER HOTEL", 15, Color.WHITE)
	_draw_world_label(font, Vector3(52, 0, -25), "MIRAGE CLUB", 15, Color("ff8dcc"))
	_draw_world_label(font, AirportDistrict.TERMINAL_POSITION, "MERIDIAN AIRPORT", 17, Color("75d8ff"))
	draw_rect(Rect2(Vector2(16, 16), Vector2(486, 30)), Color(0.01, 0.02, 0.045, 0.88), true)
	draw_line(Vector2(16, 46), Vector2(502, 46), Color("2c8a93"), 1.0)
	draw_string(font, Vector2(24, 36), "NEON MERIDIAN  //  THREE-CITY NETWORK", HORIZONTAL_ALIGNMENT_LEFT, -1, 19, Color("ffcf70"))


func _draw_world_label(font: Font, world_position: Vector3, text: String, font_size: int, color: Color) -> void:
	var text_size := font.get_string_size(text, HORIZONTAL_ALIGNMENT_LEFT, -1, font_size)
	var point := _world_to_map(world_position)
	var bounds := _map_bounds()
	if not bounds.has_point(point):
		return
	var baseline := Vector2(
		clampf(point.x - text_size.x * 0.5, bounds.position.x, maxf(bounds.position.x, bounds.end.x - text_size.x)),
		clampf(point.y + text_size.y * 0.35, bounds.position.y + text_size.y, bounds.end.y)
	)
	# A dark chip keeps district names readable over bright low-poly blocks and roads.
	draw_rect(Rect2(baseline - Vector2(0.0, text_size.y) - LABEL_PADDING, text_size + LABEL_PADDING * 2.0), Color(0.01, 0.02, 0.045, 0.78), true)
	draw_string(font, baseline + Vector2.ONE, text, HORIZONTAL_ALIGNMENT_LEFT, -1, font_size, Color(0.0, 0.0, 0.0, 0.8))
	draw_string(font, baseline, text, HORIZONTAL_ALIGNMENT_LEFT, -1, font_size, color)


func _draw_frame() -> void:
	draw_rect(Rect2(Vector2(FRAME_INSET, FRAME_INSET), size - Vector2(FRAME_INSET * 2.0, FRAME_INSET * 2.0)), Color("2c8a93"), false, FRAME_WIDTH)


func _map_bounds() -> Rect2:
	return Rect2(
		Vector2(MAP_EDGE_INSET, MAP_EDGE_INSET),
		Vector2(maxf(size.x - MAP_EDGE_INSET * 2.0, 0.0), maxf(size.y - MAP_EDGE_INSET * 2.0, 0.0))
	)


func _clamp_point_to_map(point: Vector2, margin: float) -> Vector2:
	var safe_bounds := _map_bounds().grow(-margin)
	return Vector2(
		clampf(point.x, safe_bounds.position.x, safe_bounds.end.x),
		clampf(point.y, safe_bounds.position.y, safe_bounds.end.y)
	)


func _world_to_map(world_position: Vector3) -> Vector2:
	var map_target := _map_target()
	var view_center := map_target.global_position if heading_up else center_world
	var relative := Vector2(world_position.x - view_center.x, world_position.z - view_center.z)
	if heading_up:
		relative = relative.rotated(map_target.rotation.y)
	var scale_value := minf(size.x, size.y) * 0.5 / world_range
	return size * 0.5 + relative * scale_value


func _map_target() -> Node3D:
	if _target_provider.is_valid():
		var provided_target: Variant = _target_provider.call()
		if provided_target is Node3D and is_instance_valid(provided_target):
			return provided_target
	return player
