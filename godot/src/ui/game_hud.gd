class_name GameHUD
extends CanvasLayer

var player: RookController
var vehicle: ArcadeVehicle
var aircraft: FlyableAircraft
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
var controls_label: Label
var settings_panel: Panel
var settings_label: Label
var settings_open := false
var settings_tab := 0
var _notification_time := 0.0
var show_debug_telemetry := false

const SETTINGS_TABS := ["DISPLAY", "CAMERA", "ACCESSIBILITY", "TIME", "CONTROLS"]


func setup(player_value: RookController, vehicle_value: ArcadeVehicle, aircraft_value: FlyableAircraft, day_night_value: DayNightSystem, camera_value: ThirdPersonCamera, combat_value: CombatSystem, pedestrian_value: PedestrianSystem) -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	player = player_value
	vehicle = vehicle_value
	aircraft = aircraft_value
	day_night = day_night_value
	camera_rig = camera_value
	combat = combat_value
	pedestrians = pedestrian_value
	_build_ui()


func _process(_delta: float) -> void:
	if not mode_label:
		return
	var driving := is_instance_valid(vehicle) and vehicle.player_controlled
	var flying := is_instance_valid(aircraft) and aircraft.player_controlled
	mode_label.text = "FLYING" if flying else ("DRIVING" if driving else "ON FOOT")
	speed_label.text = "%03d km/h" % int((aircraft.forward_speed() if flying else abs(vehicle.forward_speed())) * 3.6) if driving or flying else ""
	clock_label.text = "TIME %s  //  %s  //  %s" % [day_night.mode_name(), day_night.formatted_time(), day_night.phase_name()]
	quality_label.text = "QUALITY %s  //  ESC SETTINGS" % day_night.render_quality_name()
	if accessibility:
		accessibility_label.text = "ACCESS  %s" % accessibility.summary()
	health_label.text = "HEALTH  %03d" % int(player.health)
	ammo_label.text = combat.ammo_text()
	ammo_label.visible = not driving and not flying
	crosshair.visible = combat.aiming and not driving and not flying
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
	var target_position := aircraft.global_position if flying else (vehicle.global_position if driving else player.global_position)
	debug_label.visible = show_debug_telemetry
	if show_debug_telemetry:
		debug_label.text = "POSITION  %6.1f  %5.1f  %6.1f\nFORWARD AXIS  -Z  //  NPC %02d\nPHYSICS  60 HZ / JOLT" % [target_position.x, target_position.y, target_position.z, pedestrians.get_active_agents().size()]
	if sandbox and sandbox.phone_open:
		prompt_label.text = "TAB SELECT CONTACT   ENTER ACCEPT   P CLOSE PHONE"
	elif flying:
		prompt_label.text = "W THROTTLE   S BRAKE   A / D TURN   SPACE LIFT   CTRL DESCEND   E LAND / EXIT"
	elif driving:
		prompt_label.text = "E  EXIT VEHICLE"
	else:
		var interaction_prompt := interactions.prompt_text() if interactions else ""
		if not interaction_prompt.is_empty():
			prompt_label.text = interaction_prompt
		else:
			var distance := player.global_position.distance_to(vehicle.global_position)
			var plane_distance := player.global_position.distance_to(aircraft.global_position) if is_instance_valid(aircraft) else INF
			if plane_distance < 8.0:
				prompt_label.text = "E  BOARD %s" % aircraft.display_label
			else:
				prompt_label.text = "E  ENTER %s" % vehicle.display_name() if distance < 4.2 else "EXPLORE THREE CITIES"
	if controls_label:
		controls_label.text = _controls_text(driving, flying)
	if settings_label:
		settings_label.text = _settings_text()


func bind_progression(mission_value: MissionSystem, wanted_value: WantedSystem, interaction_value: WorldInteractionSystem) -> void:
	missions = mission_value
	wanted = wanted_value
	interactions = interaction_value


func bind_sandbox(sandbox_value: SandboxProgressionSystem, accessibility_value: AccessibilitySystem) -> void:
	sandbox = sandbox_value
	accessibility = accessibility_value


func _unhandled_input(event: InputEvent) -> void:
	if event.is_action_pressed("pause_cursor"):
		# The full map owns Esc while it is visible; do not reopen settings under it.
		var map_owner := _map_system_sibling()
		if is_instance_valid(map_owner) and map_owner.map_open:
			return
		toggle_settings()
		get_viewport().set_input_as_handled()
		return
	if settings_open and event is InputEventKey and event.pressed and not event.echo:
		match event.physical_keycode:
			KEY_1:
				settings_tab = 0
			KEY_2:
				settings_tab = 1
			KEY_3:
				settings_tab = 2
			KEY_4:
				settings_tab = 3
			KEY_5:
				settings_tab = 4
			KEY_LEFT:
				settings_tab = posmod(settings_tab - 1, SETTINGS_TABS.size())
			KEY_RIGHT, KEY_TAB:
				settings_tab = posmod(settings_tab + 1, SETTINGS_TABS.size())
			KEY_ENTER, KEY_SPACE:
				_adjust_selected_setting()
			KEY_A:
				if settings_tab == 2 and accessibility:
					accessibility.toggle_aim_assist()
		get_viewport().set_input_as_handled()
		return
	if event is InputEventKey and event.pressed and not event.echo and (event.physical_keycode == KEY_F2 or (event.physical_keycode == KEY_TAB and event.shift_pressed and (event.meta_pressed or event.ctrl_pressed))):
		day_night.cycle_render_quality()
		get_viewport().set_input_as_handled()


func toggle_settings() -> void:
	settings_open = not settings_open
	if settings_panel:
		settings_panel.visible = settings_open
	get_tree().paused = settings_open
	Input.mouse_mode = Input.MOUSE_MODE_VISIBLE if settings_open else Input.MOUSE_MODE_CAPTURED


func _settings_text() -> String:
	var view := camera_rig.view_name() if camera_rig else "STANDARD"
	var access := accessibility.summary() if accessibility else "CAM STANDARD  //  AIM ON"
	var tabs := ""
	for index in range(SETTINGS_TABS.size()):
		var marker := ">" if index == settings_tab else " "
		tabs += "%s[%d %s] " % [marker, index + 1, SETTINGS_TABS[index]]
	var content := ""
	match settings_tab:
		0:
			content = "DISPLAY\nQUALITY  %s\nENTER / SPACE  CHANGE QUALITY\nF2 OR CMD+SHIFT+TAB  QUICK CHANGE" % day_night.render_quality_name()
		1:
			content = "CAMERA\nVIEW  %s\nENTER / SPACE  CYCLE CLOSE / STANDARD / WIDE\nV ALSO CYCLES THE ACTIVE MODE" % view
		2:
			content = "ACCESSIBILITY\n%s\nENTER / SPACE  CAMERA SENSITIVITY\nA  TOGGLE AIM ASSIST" % access
		3:
			content = "TIME\nMODE  %s\nENTER / SPACE  AUTO / DAY / SUNSET / NIGHT" % day_night.mode_name()
		_:
			content = "CONTROLS\nON FOOT: WASD, SHIFT, RMB/LMB, R, Q, E, F\nDRIVING: WASD, SPACE, E, V\nFLIGHT: W/S, A/D, SPACE, CTRL, E, V\nMAP: M   PHONE: P   PAUSE: ESC"
	return "SETTINGS\n%s\n\n%s\n\nQUALITY %s  //  AIM ASSIST %s\nLEFT / RIGHT OR 1-5 SELECT TAB  //  ESC CLOSE" % [tabs, content, day_night.render_quality_name(), "ON" if accessibility and accessibility.aim_assist_enabled else "OFF"]


func _adjust_selected_setting() -> void:
	match settings_tab:
		0:
			day_night.cycle_render_quality()
		1:
			if camera_rig:
				show_notification("CAMERA %s" % camera_rig.cycle_view())
		2:
			if accessibility:
				accessibility.cycle_camera_sensitivity()
		3:
			day_night.cycle_time_mode()


func _map_system_sibling() -> MapSystem:
	var root := get_parent()
	if not is_instance_valid(root):
		return null
	for sibling in root.get_children():
		if sibling is MapSystem:
			return sibling as MapSystem
	return null


func _controls_text(driving: bool, flying := false) -> String:
	if flying:
		return "FLIGHT\nW / S  THROTTLE / BRAKE     A / D  TURN\nSPACE  LIFT     CTRL  DESCEND\nE  EXIT AFTER LANDING   V  CAMERA VIEW\nM  MAP            ESC  SETTINGS"
	if driving:
		return "DRIVING\nW / S  THROTTLE / BRAKE / REVERSE\nA / D  STEER     SPACE  HANDBRAKE\nE  EXIT VEHICLE   V  CAMERA VIEW\nM  MAP            ESC  SETTINGS"
	return "ON FOOT\nWASD / ARROWS  MOVE     SHIFT  SPRINT\nRMB AIM   LMB FIRE   R RELOAD   Q MELEE\nE VEHICLE   F INTERACT   V CAMERA\nM MAP   P PHONE   ESC SETTINGS"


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
	quality_label = _label("QUALITY STANDARD  //  ESC SETTINGS", 13, Color("71e7ed"))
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

	var controls := _panel(Vector2(28, -182), Vector2(420, 154), Color(0.025, 0.04, 0.09, 0.84), false, true)
	add_child(controls)
	controls_label = _label("ON FOOT", 13, Color("dbe6f4"))
	controls_label.position = Vector2(18, 15)
	controls.add_child(controls_label)

	settings_panel = _panel(Vector2(-290, -236), Vector2(580, 472), Color(0.015, 0.03, 0.075, 0.97), false, false)
	settings_panel.set_anchors_preset(Control.PRESET_CENTER)
	settings_panel.visible = false
	settings_panel.process_mode = Node.PROCESS_MODE_ALWAYS
	add_child(settings_panel)
	settings_label = _label("SETTINGS", 18, Color("e7f5ff"))
	settings_label.position = Vector2(34, 28)
	settings_label.size = Vector2(512, 400)
	settings_panel.add_child(settings_label)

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
