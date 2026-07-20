class_name DayNightSystem
extends Node

@export var minutes_per_real_second := 2.0
var minutes := 17.0 * 60.0 + 25.0
var environment: Environment
var sun: DirectionalLight3D
var sky_material: ProceduralSkyMaterial


func setup(world_root: Node3D) -> void:
	var world_environment := WorldEnvironment.new()
	world_environment.name = "WorldEnvironment"
	environment = Environment.new()
	environment.background_mode = Environment.BG_SKY
	environment.ambient_light_source = Environment.AMBIENT_SOURCE_SKY
	environment.ambient_light_energy = 0.78
	environment.ambient_light_sky_contribution = 0.82
	environment.reflected_light_source = Environment.REFLECTION_SOURCE_SKY
	environment.tonemap_mode = Environment.TONE_MAPPER_FILMIC
	environment.fog_enabled = true
	environment.fog_density = 0.0035
	environment.fog_sky_affect = 0.55
	environment.glow_enabled = true
	var sky := Sky.new()
	sky_material = ProceduralSkyMaterial.new()
	sky.sky_material = sky_material
	environment.sky = sky
	world_environment.environment = environment
	world_root.add_child(world_environment)

	sun = DirectionalLight3D.new()
	sun.name = "Sun"
	sun.shadow_enabled = true
	sun.directional_shadow_max_distance = 230.0
	sun.light_angular_distance = 0.8
	world_root.add_child(sun)
	_apply_environment()


func _process(delta: float) -> void:
	minutes = fmod(minutes + minutes_per_real_second * delta, 1440.0)
	_apply_environment()


func formatted_time() -> String:
	var hour := int(minutes / 60.0)
	var minute := int(minutes) % 60
	return "%02d:%02d" % [hour, minute]


func phase_name() -> String:
	var hour := minutes / 60.0
	if hour >= 20.0 or hour < 5.0:
		return "NIGHT"
	if hour >= 17.5:
		return "SUNSET"
	if hour < 7.0:
		return "SUNRISE"
	return "DAY"


func _apply_environment() -> void:
	if not environment or not sun:
		return
	var hour: float = minutes / 60.0
	var sun_height: float = sin((hour - 6.0) / 24.0 * TAU)
	var daylight: float = smoothstep(-0.12, 0.32, sun_height)
	var sunset: float = clampf(1.0 - absf(hour - 18.5) / 2.2, 0.0, 1.0)
	sun.rotation_degrees = Vector3(-sun_height * 72.0 - 8.0, hour * 15.0 - 110.0, 0.0)
	sun.light_energy = lerp(0.06, 1.15, daylight)
	sun.light_color = Color("ff9a68").lerp(Color("fff1d1"), daylight)
	environment.ambient_light_energy = lerp(0.46, 0.86, daylight)
	environment.fog_light_color = Color("172449").lerp(Color("d8c3af"), daylight).lerp(Color("ff7e72"), sunset * 0.35)
	sky_material.sky_top_color = Color("071329").lerp(Color("4d88b5"), daylight)
	sky_material.sky_horizon_color = Color("2d1b46").lerp(Color("b8d3dc"), daylight).lerp(Color("f46f76"), sunset * 0.62)
	sky_material.ground_bottom_color = Color("07101f").lerp(Color("3e525a"), daylight)
	sky_material.ground_horizon_color = sky_material.sky_horizon_color.darkened(0.25)
	var night := daylight < 0.25
	get_tree().call_group("night_lights", "set_night_enabled", night)
