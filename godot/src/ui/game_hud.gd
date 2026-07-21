class_name GameHUD
extends CanvasLayer

var player: RookController
var vehicle: ArcadeVehicle
var day_night: DayNightSystem
var camera_rig: ThirdPersonCamera
var combat: CombatSystem
var pedestrians: PedestrianSystem
var missions: MissionSystem
var wanted: WantedSystem
var interactions: WorldInteractionSystem
var sandbox: SandboxProgressionSystem
var accessibility: AccessibilitySystem
var mode_label: Label
var speed_label: Label
var clock_label: Label
var quality_label: Label
var accessibility_label: Label
var prompt_label: Label
var debug_label: Label
var health_label: Label
var ammo_label: Label
var crosshair: Label
var mission_title_label: Label
var objective_label: Label
var wanted_label: Label
var money_label: Label
var notification_label: Label
var notification_backdrop: Panel
var phone_panel: Panel
var phone_label: Label
var _notification_time := 0.0
var show_debug_telemetry := false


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
	clock_label.text = "TIME %s  //  %s  //  %s" % [day_night.mode_name(), day_night.formatted_time(), day_night.phase_name()]
	quality_label.text = "QUALITY %s  //  CMD+SHIFT+TAB" % day_night.render_quality_name()
	if accessibility:
		accessibility_label.text = "ACCESS  %s" % accessibility.summary()
	health_label.text = "HEALTH  %03d" % int(player.health)
	ammo_label.text = combat.ammo_text()
	ammo_label.visible = not driving
	crosshair.visible = combat.aiming and not driving
	if missions:
		mission_title_label.text = missions.title()
		objective_label.text = missions.objective()
	if wanted:
		wanted_label.text = "WANTED  %s  //  %s" % ["*".repeat(wanted.level) if wanted.level > 0 else "CLEAR", wanted.search_feedback()]
		wanted_label.add_theme_color_override("font_color", Color("ff626d") if wanted.level > 0 else Color("77dcb2"))
	if interactions:
		money_label.text = "$%05d" % interactions.money
	if sandbox:
		phone_panel.visible = sandbox.phone_open
		phone_label.text = sandbox.phone_detail()
	_notification_time = maxf(_notification_time - _delta, 0.0)
	notification_label.visible = _notification_time > 0.0
	notification_backdrop.visible = notification_label.visible
	var target_position := vehicle.global_position if driving else player.global_position
	debug_label.visible = show_debug_telemetry
	if show_debug_telemetry:
		debug_label.text = "POSITION  %6.1f  %5.1f  %6.1f\nFORWARD AXIS  -Z  //  NPC %02d\nPHYSICS  60 HZ / JOLT" % [target_position.x, target_position.y, target_position.z, pedestrians.get_active_agents().size()]
	if sandbox and sandbox.phone_open:
		prompt_label.text = "TAB SELECT CONTACT   ENTER ACCEPT   P CLOSE PHONE"
	elif driving:
		prompt_label.text = "E  EXIT VEHICLE"
	else:
		var interaction_prompt := interactions.prompt_text() if interactions else ""
		if not interaction_prompt.is_empty():
			prompt_label.text = interaction_prompt
		else:
			var distance := player.global_position.distance_to(vehicle.global_position)
			prompt_label.text = "E  ENTER NEON SEDAN" if distance < 4.2 else "EXPLORE NEON STRAND"


func bind_progression(mission_value: MissionSystem, wanted_value: WantedSystem, interaction_value: WorldInteractionSystem) -> void:
	missions = mission_value
	wanted = wanted_value
	interactions = interaction_value


func bind_sandbox(sandbox_value: SandboxProgressionSystem, accessibility_value: AccessibilitySystem) -> void:
	sandbox = sandbox_value
	accessibility = accessibility_value


func _unhandled_input(event: InputEvent) -> void:
	if event is InputEventKey and event.pressed and not event.echo and (event.physical_keycode == KEY_F2 or (event.physical_keycode == KEY_TAB and event.shift_pressed and (event.meta_pressed or event.ctrl_pressed))):
		day_night.cycle_render_quality()
		get_viewport().set_input_as_handled()


func show_notification(message: String) -> void:
	if not notification_label:
		return
	notification_label.text = message
	notification_label.visible = true
	_notification_time = 3.2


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

	var clock_panel := _panel(Vector2(-408, 26), Vector2(380, 82), Color(0.025, 0.04, 0.09, 0.88), true)
	add_child(clock_panel)
	clock_label = _label("TIME AUTO  //  16:35  //  DAY", 16, Color("ff9ccf"))
	clock_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	clock_label.position = Vector2(12, 12)
	clock_label.size = Vector2(356, 30)
	clock_panel.add_child(clock_label)
	quality_label = _label("QUALITY STANDARD  //  CMD+SHIFT+TAB", 13, Color("71e7ed"))
	quality_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	quality_label.position = Vector2(12, 43)
	quality_label.size = Vector2(356, 24)
	clock_panel.add_child(quality_label)
	accessibility_label = _label("ACCESS  CAM STANDARD  //  AIM ON", 12, Color("bed3e5"))
	accessibility_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	accessibility_label.position = Vector2(12, 65)
	accessibility_label.size = Vector2(356, 20)
	clock_panel.add_child(accessibility_label)
	clock_panel.size.y = 102

	var mission_panel := _panel(Vector2(28, 150), Vector2(430, 94), Color(0.025, 0.04, 0.09, 0.86))
	add_child(mission_panel)
	mission_title_label = _label("MISSION 01  //  BLACKOUT ARRIVAL", 15, Color("ffcf70"))
	mission_title_label.position = Vector2(18, 13)
	mission_panel.add_child(mission_title_label)
	objective_label = _label("Reach the Mirage Club to meet your contact.", 16, Color("edf3fa"))
	objective_label.position = Vector2(18, 44)
	objective_label.size = Vector2(394, 40)
	objective_label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	mission_panel.add_child(objective_label)

	var status_backdrop := _panel(Vector2(-310, 302), Vector2(282, 82), Color(0.025, 0.04, 0.09, 0.84), true)
	add_child(status_backdrop)
	wanted_label = _label("WANTED  CLEAR", 15, Color("77dcb2"))
	wanted_label.set_anchors_preset(Control.PRESET_TOP_RIGHT)
	wanted_label.position = Vector2(-300, 314)
	wanted_label.size = Vector2(272, 28)
	wanted_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	add_child(wanted_label)
	money_label = _label("$00250", 18, Color("ffcf70"))
	money_label.set_anchors_preset(Control.PRESET_TOP_RIGHT)
	money_label.position = Vector2(-300, 344)
	money_label.size = Vector2(272, 28)
	money_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	add_child(money_label)

	var controls := _panel(Vector2(28, -206), Vector2(420, 178), Color(0.025, 0.04, 0.09, 0.84), false, true)
	add_child(controls)
	var controls_label := _label("WASD / LEFT STICK MOVE   RMB / LB AIM   LMB / RB FIRE\nR RELOAD   Q MELEE   F INTERACT   M MAP   P PHONE\nSHIFT SPRINT   SPACE / A JUMP OR BRAKE   E / Y ENTER\nF5 SAVE   F9 LOAD   BACKSPACE RETRY MISSION\nT TIME   CMD+SHIFT+TAB QUALITY   ] CAMERA   [ AIM ASSIST", 13, Color("dbe6f4"))
	controls_label.position = Vector2(18, 15)
	controls.add_child(controls_label)

	phone_panel = _panel(Vector2(-300, -164), Vector2(600, 132), Color(0.015, 0.03, 0.075, 0.94), false, true)
	phone_panel.set_anchors_preset(Control.PRESET_CENTER_BOTTOM)
	phone_panel.visible = false
	add_child(phone_panel)
	phone_label = _label("PHONE", 16, Color("71e7ed"))
	phone_label.position = Vector2(20, 18)
	phone_label.size = Vector2(560, 94)
	phone_label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	phone_panel.add_child(phone_label)

	var prompt_backdrop := _panel(Vector2(-236, -82), Vector2(472, 50), Color(0.025, 0.04, 0.09, 0.82), false, true)
	add_child(prompt_backdrop)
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

	notification_backdrop = _panel(Vector2(-292, 24), Vector2(584, 50), Color(0.025, 0.04, 0.09, 0.84))
	notification_backdrop.set_anchors_preset(Control.PRESET_CENTER_TOP)
	notification_backdrop.visible = false
	add_child(notification_backdrop)
	notification_label = _label("", 19, Color("ffcf70"))
	notification_label.set_anchors_preset(Control.PRESET_CENTER_TOP)
	notification_label.position = Vector2(-280, 28)
	notification_label.size = Vector2(560, 42)
	notification_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	notification_label.visible = false
	add_child(notification_label)

	debug_label = _label("", 12, Color("76f0bf"))
	debug_label.set_anchors_preset(Control.PRESET_BOTTOM_RIGHT)
	debug_label.position = Vector2(-260, -116)
	debug_label.size = Vector2(232, 88)
	debug_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	debug_label.visible = false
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
