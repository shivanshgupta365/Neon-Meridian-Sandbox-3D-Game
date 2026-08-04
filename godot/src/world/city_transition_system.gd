class_name CityTransitionSystem
extends CanvasLayer

signal travel_started(destination_id: StringName)
signal travel_finished(destination_id: StringName)
signal relocation_finished(label_text: String)
signal notification_requested(message: String)

const FADE_OUT_SECONDS := 0.32
const HOLD_SECONDS := 0.12
const FADE_IN_SECONDS := 0.42

var player: RookController
var city_manager: CityManager
var prepare_transition: Callable
var anchor_updated: Callable
var transition_active := false
var _fade: ColorRect
var _caption: Label


func setup(player_value: RookController, manager_value: CityManager, prepare_value: Callable = Callable(), anchor_value: Callable = Callable()) -> void:
	player = player_value
	city_manager = manager_value
	prepare_transition = prepare_value
	anchor_updated = anchor_value
	_build_overlay()


func request_city_travel(destination_id: StringName) -> bool:
	if transition_active or not is_instance_valid(city_manager):
		return false
	var destination := city_manager.get_definition(destination_id)
	if not destination or destination.id == city_manager.current_city_id:
		return false
	_transition_flow(destination, "%s  //  INBOUND" % destination.display_name)
	return true


func request_relocation(label_text: String, destination: Vector3, completion: Callable = Callable()) -> bool:
	if transition_active:
		return false
	_relocation_flow(label_text, destination, completion)
	return true


func _transition_flow(destination: CityDefinition, label_text: String) -> void:
	if prepare_transition.is_valid() and not bool(prepare_transition.call()):
		return
	transition_active = true
	player.set_control_active(false)
	travel_started.emit(destination.id)
	notification_requested.emit("TRAVEL ROUTE  //  %s" % destination.display_name)
	await _fade_to(label_text, 1.0, FADE_OUT_SECONDS)
	city_manager.preload_districts_for_position(destination.arrival_spawn)
	player.global_position = destination.arrival_spawn
	player.velocity = Vector3.ZERO
	city_manager.set_current_city(destination.id)
	city_manager.set_detail_anchor(player)
	if anchor_updated.is_valid():
		anchor_updated.call(player)
	await get_tree().create_timer(HOLD_SECONDS).timeout
	await _fade_to(label_text, 0.0, FADE_IN_SECONDS)
	player.set_control_active(true)
	transition_active = false
	travel_finished.emit(destination.id)
	notification_requested.emit("ARRIVED  //  %s" % destination.display_name)


func _relocation_flow(label_text: String, destination: Vector3, completion: Callable) -> void:
	if prepare_transition.is_valid() and not bool(prepare_transition.call()):
		return
	transition_active = true
	player.set_control_active(false)
	await _fade_to(label_text, 1.0, FADE_OUT_SECONDS)
	player.global_position = destination
	player.velocity = Vector3.ZERO
	if anchor_updated.is_valid():
		anchor_updated.call(player)
	if completion.is_valid():
		completion.call()
	await get_tree().create_timer(HOLD_SECONDS).timeout
	await _fade_to(label_text, 0.0, FADE_IN_SECONDS)
	player.set_control_active(true)
	transition_active = false
	relocation_finished.emit(label_text)


func _fade_to(label_text: String, alpha: float, seconds: float) -> void:
	_fade.visible = true
	_caption.text = label_text
	_caption.visible = alpha > 0.0
	var tween := create_tween()
	tween.tween_property(_fade, "color:a", alpha, seconds).set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_IN_OUT)
	await tween.finished
	if alpha <= 0.0:
		_fade.visible = false
		_caption.visible = false


func _build_overlay() -> void:
	layer = 70
	process_mode = Node.PROCESS_MODE_ALWAYS
	_fade = ColorRect.new()
	_fade.name = "CityTravelFade"
	_fade.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_fade.color = Color(0.01, 0.015, 0.035, 0.0)
	_fade.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_fade.visible = false
	add_child(_fade)
	_caption = Label.new()
	_caption.name = "TravelCaption"
	_caption.set_anchors_preset(Control.PRESET_CENTER)
	_caption.position = Vector2(-280.0, -26.0)
	_caption.size = Vector2(560.0, 52.0)
	_caption.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_caption.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	_caption.add_theme_font_size_override("font_size", 25)
	_caption.add_theme_color_override("font_color", Color("f4d67c"))
	_caption.add_theme_color_override("font_outline_color", Color("07101d"))
	_caption.add_theme_constant_override("outline_size", 9)
	_caption.visible = false
	_fade.add_child(_caption)
