class_name MapSystem
extends CanvasLayer

const MINIMAP_FRAME_POSITION := Vector2(-222.0, 104.0)
const MINIMAP_FRAME_SIZE := Vector2(194.0, 194.0)
const MINIMAP_VIEW_MARGIN := Vector2(7.0, 7.0)
const MINIMAP_VIEW_SIZE := Vector2(180.0, 180.0)
const MINIMAP_WORLD_RANGE := 70.0
const FULL_MAP_SIZE := Vector2(960.0, 660.0)
const FULL_MAP_DEFAULT_WORLD_RANGE := 760.0
const FULL_MAP_MIN_WORLD_RANGE := 65.0
const FULL_MAP_MAX_WORLD_RANGE := 1000.0
const FULL_MAP_ZOOM_STEP := 10.0
const FULL_MAP_PAN_MIN := Vector2(-560.0, -500.0)
const FULL_MAP_PAN_MAX := Vector2(900.0, 460.0)

var map_open := false
var minimap: MeridianMapView
var full_map: MeridianMapView
var _overlay: Control
var _active_target: Node3D
var _active_target_provider: Callable
var _paused_before_map := false
var _mouse_mode_before_map := Input.MOUSE_MODE_CAPTURED
var _map_drag_active := false


func setup(player: RookController, mission: MissionSystem, wanted: WantedSystem, interactions: WorldInteractionSystem) -> void:
	layer = 20
	process_mode = Node.PROCESS_MODE_ALWAYS
	_build_minimap(player, mission, wanted, interactions)
	_build_full_map(player, mission, wanted, interactions)


func _unhandled_input(event: InputEvent) -> void:
	if event.is_action_pressed("map_toggle", false, false):
		set_map_open(not map_open)
		get_viewport().set_input_as_handled()
	elif map_open and event.is_action_pressed("pause_cursor", false, false):
		set_map_open(false)
		get_viewport().set_input_as_handled()
	elif map_open and event is InputEventMouseButton:
		if event.button_index == MOUSE_BUTTON_WHEEL_UP and event.pressed:
			full_map.world_range = maxf(full_map.world_range - FULL_MAP_ZOOM_STEP, FULL_MAP_MIN_WORLD_RANGE)
			get_viewport().set_input_as_handled()
		elif event.button_index == MOUSE_BUTTON_WHEEL_DOWN and event.pressed:
			full_map.world_range = minf(full_map.world_range + FULL_MAP_ZOOM_STEP, FULL_MAP_MAX_WORLD_RANGE)
			get_viewport().set_input_as_handled()
		elif event.button_index == MOUSE_BUTTON_LEFT:
			_map_drag_active = event.pressed
			get_viewport().set_input_as_handled()
	elif map_open and event is InputEventMouseMotion and _map_drag_active:
		_pan_full_map(event.relative)
		get_viewport().set_input_as_handled()


func set_active_target(target: Node3D) -> void:
	_active_target = target
	_active_target_provider = Callable()


func set_active_target_provider(provider: Callable) -> void:
	_active_target_provider = provider


func _get_active_map_target() -> Node3D:
	if _active_target_provider.is_valid():
		var provided_target: Variant = _active_target_provider.call()
		if provided_target is Node3D and is_instance_valid(provided_target):
			return provided_target
	if is_instance_valid(_active_target):
		return _active_target
	# Main owns this value; read it opportunistically so map tracking stays correct without coupling setup to main.
	var current_vehicle: Variant = get_parent().get("current_vehicle")
	if current_vehicle is Node3D and is_instance_valid(current_vehicle) and current_vehicle.get("player_controlled"):
		return current_vehicle
	return minimap.player if is_instance_valid(minimap) else null


func set_map_open(active: bool) -> void:
	if map_open == active:
		return
	if active:
		_paused_before_map = get_tree().paused
		_mouse_mode_before_map = Input.mouse_mode
	map_open = active
	if not active:
		_map_drag_active = false
	_overlay.visible = active
	minimap.visible = not active
	get_tree().paused = true if active else _paused_before_map
	Input.mouse_mode = Input.MOUSE_MODE_VISIBLE if active else _mouse_mode_before_map


func _pan_full_map(screen_delta: Vector2) -> void:
	var smallest_dimension := maxf(minf(full_map.size.x, full_map.size.y), 1.0)
	var meters_per_pixel := full_map.world_range * 2.0 / smallest_dimension
	full_map.center_world.x = clampf(full_map.center_world.x - screen_delta.x * meters_per_pixel, FULL_MAP_PAN_MIN.x, FULL_MAP_PAN_MAX.x)
	full_map.center_world.z = clampf(full_map.center_world.z - screen_delta.y * meters_per_pixel, FULL_MAP_PAN_MIN.y, FULL_MAP_PAN_MAX.y)


func _build_minimap(player: RookController, mission: MissionSystem, wanted: WantedSystem, interactions: WorldInteractionSystem) -> void:
	var panel := Panel.new()
	panel.name = "MinimapFrame"
	panel.set_anchors_preset(Control.PRESET_TOP_RIGHT)
	panel.position = MINIMAP_FRAME_POSITION
	panel.size = MINIMAP_FRAME_SIZE
	panel.clip_contents = true
	panel.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var style := StyleBoxFlat.new()
	style.bg_color = Color(0.015, 0.025, 0.055, 0.9)
	style.border_color = Color(0.17, 0.63, 0.68, 0.8)
	style.set_border_width_all(2)
	style.set_corner_radius_all(16)
	panel.add_theme_stylebox_override("panel", style)
	add_child(panel)
	minimap = MeridianMapView.new()
	minimap.name = "MinimapView"
	minimap.position = MINIMAP_VIEW_MARGIN
	minimap.size = MINIMAP_VIEW_SIZE
	minimap.clip_contents = true
	minimap.heading_up = true
	minimap.world_range = MINIMAP_WORLD_RANGE
	minimap.setup(player, mission, wanted, interactions)
	minimap.set_target_provider(_get_active_map_target)
	panel.add_child(minimap)


func _build_full_map(player: RookController, mission: MissionSystem, wanted: WantedSystem, interactions: WorldInteractionSystem) -> void:
	_overlay = Control.new()
	_overlay.name = "FullCityMap"
	_overlay.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_overlay.clip_contents = true
	_overlay.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_overlay.process_mode = Node.PROCESS_MODE_ALWAYS
	_overlay.visible = false
	add_child(_overlay)
	var background := ColorRect.new()
	background.name = "FullMapBackdrop"
	background.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	background.color = Color(0.005, 0.01, 0.025, 0.97)
	background.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_overlay.add_child(background)
	full_map = MeridianMapView.new()
	full_map.name = "FullMapView"
	full_map.set_anchors_preset(Control.PRESET_CENTER)
	full_map.position = -FULL_MAP_SIZE * 0.5
	full_map.size = FULL_MAP_SIZE
	full_map.clip_contents = true
	full_map.heading_up = false
	full_map.show_labels = true
	full_map.world_range = FULL_MAP_DEFAULT_WORLD_RANGE
	full_map.setup(player, mission, wanted, interactions)
	full_map.set_target_provider(_get_active_map_target)
	_overlay.add_child(full_map)
	var hint := Label.new()
	hint.set_anchors_preset(Control.PRESET_CENTER_BOTTOM)
	hint.position = Vector2(-300, -52)
	hint.size = Vector2(600, 28)
	hint.text = "M / ESC  CLOSE MAP     MOUSE WHEEL  ZOOM"
	hint.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	hint.add_theme_font_size_override("font_size", 16)
	hint.add_theme_color_override("font_color", Color("bed3e5"))
	_overlay.add_child(hint)
