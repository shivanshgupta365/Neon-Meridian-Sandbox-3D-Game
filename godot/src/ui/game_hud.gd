class_name GameHUD
extends CanvasLayer

var player: RookController
var vehicle: ArcadeVehicle
var day_night: DayNightSystem
var camera_rig: ThirdPersonCamera
var combat: CombatSystem
var pedestrians: PedestrianSystem
var mode_label: Label
var speed_label: Label
var clock_label: Label
var prompt_label: Label
var debug_label: Label
var health_label: Label
var ammo_label: Label
var crosshair: Label


func setup(player_value: RookController, vehicle_value: ArcadeVehicle, day_night_value: DayNightSystem, camera_value: ThirdPersonCamera, combat_value: CombatSystem, pedestrian_value: PedestrianSystem) -> void:
	player = player_value
	vehicle = vehicle_value
	day_night = day_night_value
	camera_rig = camera_value
	combat = combat_value
	pedestrians = pedestrian_value
	_build_ui()


func _process(_delta: float) -> void:
	if not mode_label:
		return
	var driving := vehicle.player_controlled
	mode_label.text = "DRIVING" if driving else "ON FOOT"
	speed_label.text = "%03d km/h" % int(abs(vehicle.forward_speed()) * 3.6) if driving else ""
	clock_label.text = "%s  //  %s" % [day_night.formatted_time(), day_night.phase_name()]
	health_label.text = "HEALTH  %03d" % int(player.health)
	ammo_label.text = combat.ammo_text()
	ammo_label.visible = not driving
	crosshair.visible = combat.aiming and not driving
	var target_position := vehicle.global_position if driving else player.global_position
	debug_label.text = "POSITION  %6.1f  %5.1f  %6.1f\nFORWARD AXIS  -Z  //  NPC %02d\nPHYSICS  60 HZ / JOLT" % [target_position.x, target_position.y, target_position.z, pedestrians.get_active_agents().size()]
	if driving:
		prompt_label.text = "E  EXIT VEHICLE"
	else:
		var distance := player.global_position.distance_to(vehicle.global_position)
		prompt_label.text = "E  ENTER NEON SEDAN" if distance < 4.2 else "EXPLORE NEON STRAND"


func _build_ui() -> void:
	var title_panel := _panel(Vector2(28, 26), Vector2(390, 112), Color(0.025, 0.04, 0.09, 0.9))
	add_child(title_panel)
	var title := _label("NEON MERIDIAN", 30, Color("ffcf70"))
	title.position = Vector2(22, 14)
	title_panel.add_child(title)
	mode_label = _label("ON FOOT", 15, Color("71e7ed"))
	mode_label.position = Vector2(24, 58)
	title_panel.add_child(mode_label)
	speed_label = _label("", 18, Color.WHITE)
	speed_label.position = Vector2(170, 56)
	title_panel.add_child(speed_label)
	health_label = _label("HEALTH  100", 14, Color("7ef0bd"))
	health_label.position = Vector2(270, 58)
	health_label.size = Vector2(96, 24)
	health_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	title_panel.add_child(health_label)

	var clock_panel := _panel(Vector2(-300, 26), Vector2(272, 62), Color(0.025, 0.04, 0.09, 0.88), true)
	add_child(clock_panel)
	clock_label = _label("19:15 // SUNSET", 17, Color("ff9ccf"))
	clock_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	clock_label.position = Vector2(12, 18)
	clock_label.size = Vector2(248, 30)
	clock_panel.add_child(clock_label)

	var controls := _panel(Vector2(28, -154), Vector2(330, 126), Color(0.025, 0.04, 0.09, 0.84), false, true)
	add_child(controls)
	var controls_label := _label("WASD   MOVE / DRIVE\nRMB AIM   LMB FIRE   R RELOAD   Q MELEE\nSHIFT  SPRINT      SPACE  JUMP / BRAKE\nE      ENTER / EXIT      ESC  CURSOR", 14, Color("dbe6f4"))
	controls_label.position = Vector2(18, 15)
	controls.add_child(controls_label)

	prompt_label = _label("EXPLORE NEON STRAND", 17, Color.WHITE)
	prompt_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	prompt_label.set_anchors_preset(Control.PRESET_CENTER_BOTTOM)
	prompt_label.position = Vector2(-220, -72)
	prompt_label.size = Vector2(440, 38)
	add_child(prompt_label)

	ammo_label = _label("12 / 48", 19, Color("ffcf70"))
	ammo_label.set_anchors_preset(Control.PRESET_BOTTOM_RIGHT)
	ammo_label.position = Vector2(-150, -68)
	ammo_label.size = Vector2(120, 34)
	ammo_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	add_child(ammo_label)

	crosshair = _label("+", 30, Color.WHITE)
	crosshair.set_anchors_preset(Control.PRESET_CENTER)
	crosshair.position = Vector2(-14, -24)
	crosshair.size = Vector2(28, 48)
	crosshair.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	crosshair.visible = false
	add_child(crosshair)

	debug_label = _label("", 12, Color("76f0bf"))
	debug_label.set_anchors_preset(Control.PRESET_BOTTOM_RIGHT)
	debug_label.position = Vector2(-260, -116)
	debug_label.size = Vector2(232, 88)
	debug_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	add_child(debug_label)


func _panel(pos: Vector2, panel_size: Vector2, color: Color, right_anchor := false, bottom_anchor := false) -> Panel:
	var panel := Panel.new()
	if right_anchor:
		panel.set_anchors_preset(Control.PRESET_TOP_RIGHT)
	elif bottom_anchor:
		panel.set_anchors_preset(Control.PRESET_BOTTOM_LEFT)
	panel.position = pos
	panel.size = panel_size
	var style := StyleBoxFlat.new()
	style.bg_color = color
	style.border_color = Color(0.18, 0.66, 0.7, 0.55)
	style.set_border_width_all(1)
	style.corner_radius_top_left = 14
	style.corner_radius_top_right = 14
	style.corner_radius_bottom_left = 14
	style.corner_radius_bottom_right = 14
	panel.add_theme_stylebox_override("panel", style)
	return panel


func _label(text_value: String, font_size: int, color: Color) -> Label:
	var label := Label.new()
	label.text = text_value
	label.add_theme_font_size_override("font_size", font_size)
	label.add_theme_color_override("font_color", color)
	label.add_theme_color_override("font_shadow_color", Color(0, 0, 0, 0.8))
	label.add_theme_constant_override("shadow_offset_x", 2)
	label.add_theme_constant_override("shadow_offset_y", 2)
	return label
