extends SceneTree

var failures := 0


func _initialize() -> void:
	call_deferred("_run")


func _run() -> void:
	var scene := load("res://main.tscn") as PackedScene
	var game := scene.instantiate()
	root.add_child(game)
	await physics_frame
	await physics_frame

	var map_system: MapSystem = game.map_system
	var minimap := map_system.minimap
	var full_map := map_system.full_map
	_assert(minimap.clip_contents and (minimap.get_parent() as Control).clip_contents, "Minimap view and frame explicitly clip content")
	_assert(full_map.clip_contents and (full_map.get_parent() as Control).clip_contents, "Full-map view and overlay explicitly clip content")
	_assert(minimap.size == MapSystem.MINIMAP_VIEW_SIZE, "Minimap uses the configured radar geometry")
	_assert(full_map.size == MapSystem.FULL_MAP_SIZE, "Full map uses the configured viewport geometry")
	_assert(minimap.heading_up and minimap.world_range == MapSystem.MINIMAP_WORLD_RANGE, "Minimap remains local and heading-up")
	_assert(not full_map.heading_up and full_map.show_labels, "Full map is a labeled north-up city overview")

	var road_width := 14.0 / full_map.world_range * minf(full_map.size.x, full_map.size.y) * 0.5
	var segments := full_map._road_segments([Vector3(-105, 0, 8), Vector3(105, 0, 8)], road_width)
	var road_bounds := full_map._map_bounds().grow(-(road_width + MeridianMapView.ROAD_CASING_WIDTH) * 0.5)
	_assert(segments.size() == 1, "A crossing road produces one visible segment")
	if segments.size() == 1:
		_assert(_point_inside(segments[0][0], road_bounds) and _point_inside(segments[0][1], road_bounds), "Road stroke endpoints remain inside map bounds")
	var hidden_segment := full_map._clip_segment_to_rect(Vector2(-20, -20), Vector2(-10, -10), full_map._map_bounds())
	_assert(hidden_segment.is_empty(), "Road segments outside the viewport are rejected")
	var clipped_block := full_map._clip_polygon_to_rect(PackedVector2Array([Vector2(-20, 80), Vector2(80, 80), Vector2(80, 160), Vector2(-20, 160)]), full_map._map_bounds())
	_assert(clipped_block.size() >= 3 and _polygon_inside(clipped_block, full_map._map_bounds()), "District blocks are clipped to the map bounds")

	var icon_margin := 6.0 + MeridianMapView.ICON_HALO_WIDTH
	var icon_bounds := minimap._map_bounds().grow(-icon_margin)
	var clamped_icon := minimap._icon_map_position(Vector3(1000, 0, -1000), 6.0)
	_assert(_point_inside(clamped_icon, icon_bounds), "Offscreen icons clamp inside the radar bounds")
	var clamped_player := full_map._clamp_point_to_map(Vector2(-500, 1200), MeridianMapView.PLAYER_MARKER_EXTENT)
	var player_bounds := full_map._map_bounds().grow(-MeridianMapView.PLAYER_MARKER_EXTENT)
	_assert(_point_inside(clamped_player, player_bounds), "Player marker clamps inside the full-map bounds")

	var expected_road_point := full_map._world_to_map(Vector3(-48, 0, -105))
	_assert(expected_road_point.is_finite() and _point_inside(expected_road_point, full_map._map_bounds()), "Expanded map preserves city-road coordinates")
	var airport_point := full_map._world_to_map(Vector3(355, 0, 0))
	_assert(airport_point.is_finite() and _point_inside(airport_point, full_map._map_bounds()), "Expanded map includes the airport runway")
	for city in CityManager.city_definitions():
		var half_extent := city.extent * 0.5
		var city_min := full_map._world_to_map(city.center - Vector3(half_extent.x, 0.0, half_extent.y))
		var city_max := full_map._world_to_map(city.center + Vector3(half_extent.x, 0.0, half_extent.y))
		var landing_zone := full_map._world_to_map(city.landing_zone)
		_assert(_point_inside(city_min, full_map._map_bounds()) and _point_inside(city_max, full_map._map_bounds()), "%s city blocks fit the default full-map extent" % city.display_name)
		_assert(_point_inside(landing_zone, full_map._map_bounds()), "%s landing zone is visible on the full map" % city.display_name)
		if city.id != &"neon_strand":
			var city_road_width := MeridianMapView.CITY_ROAD_WIDTH / full_map.world_range * minf(full_map.size.x, full_map.size.y) * 0.5
			var city_road := full_map._road_segments([Vector3(city.center.x, 0, city.center.z - half_extent.y + 4.0), Vector3(city.center.x, 0, city.center.z + half_extent.y - 4.0)], city_road_width)
			_assert(city_road.size() == 1 and _point_inside(city_road[0][0], full_map._map_bounds()) and _point_inside(city_road[0][1], full_map._map_bounds()), "%s city-grid roads are clipped to the full-map bounds" % city.display_name)

	game.queue_free()
	await process_frame
	if failures == 0:
		print("PASS: map geometry, clipping, and marker bounds")
	quit(failures)


func _point_inside(point: Vector2, bounds: Rect2) -> bool:
	return point.x >= bounds.position.x - 0.001 \
		and point.y >= bounds.position.y - 0.001 \
		and point.x <= bounds.end.x + 0.001 \
		and point.y <= bounds.end.y + 0.001


func _polygon_inside(polygon: PackedVector2Array, bounds: Rect2) -> bool:
	for point in polygon:
		if not _point_inside(point, bounds):
			return false
	return true


func _assert(condition: bool, message: String) -> void:
	if condition:
		print("PASS: ", message)
	else:
		failures += 1
		push_error("FAIL: " + message)
