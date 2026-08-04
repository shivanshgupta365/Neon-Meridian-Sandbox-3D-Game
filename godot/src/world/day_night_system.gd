class_name DayNightSystem
extends Node

signal render_quality_changed(quality: RenderQuality)

enum TimeMode {
	AUTO,
	DAY,
	SUNSET,
	NIGHT,
}

enum RenderQuality {
	STANDARD,
	LOW,
}

const MINUTES_PER_DAY := 1440.0
const DAY_PRESET_MINUTES := 12.0 * 60.0
const SUNSET_PRESET_MINUTES := 18.0 * 60.0 + 30.0
const NIGHT_PRESET_MINUTES := 23.0 * 60.0
const TIME_MODE_COUNT := 4
const RENDER_QUALITY_COUNT := 2

const STANDARD_SHADOW_DISTANCE := 180.0
const LOW_SHADOW_DISTANCE := 96.0

@export var minutes_per_real_second := 0.35
var minutes := 16.0 * 60.0 + 35.0
var time_mode: TimeMode = TimeMode.AUTO
var render_quality: RenderQuality = RenderQuality.STANDARD
var environment: Environment
var sun: DirectionalLight3D
var moon: DirectionalLight3D
var sky_material: ProceduralSkyMaterial
var _automatic_minutes := 16.0 * 60.0 + 35.0


func setup(world_root: Node3D) -> void:
	var world_environment := WorldEnvironment.new()
	world_environment.name = "WorldEnvironment"
	environment = Environment.new()
	environment.background_mode = Environment.BG_SKY
	environment.ambient_light_source = Environment.AMBIENT_SOURCE_SKY
	environment.ambient_light_energy = 0.68
	environment.ambient_light_sky_contribution = 0.76
	environment.reflected_light_source = Environment.REFLECTION_SOURCE_SKY
	environment.tonemap_mode = Environment.TONE_MAPPER_FILMIC
	environment.tonemap_exposure = 1.18
	environment.tonemap_white = 2.35
	environment.fog_enabled = true
	environment.fog_density = 0.00145
	environment.fog_height = 3.0
	environment.fog_height_density = 0.0075
	environment.fog_sky_affect = 0.28
	environment.glow_enabled = true
	environment.glow_intensity = 0.92
	environment.glow_strength = 0.82
	environment.glow_bloom = 0.09
	environment.ssao_enabled = true
	environment.ssao_radius = 1.7
	environment.ssao_intensity = 1.45
	environment.ssao_power = 1.25
	environment.ssil_enabled = true
	environment.ssil_radius = 3.6
	environment.ssil_intensity = 0.72
	environment.adjustment_enabled = true
	environment.adjustment_brightness = 1.02
	environment.adjustment_contrast = 1.04
	environment.adjustment_saturation = 1.08
	var sky := Sky.new()
	sky_material = ProceduralSkyMaterial.new()
	sky_material.sun_angle_max = 12.0
	sky_material.sun_curve = 0.08
	sky.sky_material = sky_material
	environment.sky = sky
	world_environment.environment = environment
	world_root.add_child(world_environment)

	sun = DirectionalLight3D.new()
	sun.name = "Sun"
	sun.shadow_enabled = true
	sun.directional_shadow_max_distance = STANDARD_SHADOW_DISTANCE
	sun.directional_shadow_mode = DirectionalLight3D.SHADOW_PARALLEL_4_SPLITS
	sun.directional_shadow_split_1 = 0.08
	sun.directional_shadow_split_2 = 0.22
	sun.directional_shadow_split_3 = 0.48
	sun.light_angular_distance = 0.62
	sun.shadow_blur = 1.35
	sun.shadow_bias = 0.035
	sun.shadow_normal_bias = 0.7
	world_root.add_child(sun)
	moon = DirectionalLight3D.new()
	moon.name = "MoonFill"
	moon.light_color = Color("7fa7d8")
	moon.light_energy = 0.0
	moon.shadow_enabled = false
	world_root.add_child(moon)
	_apply_render_quality()
	_apply_environment()


func _process(delta: float) -> void:
	if time_mode == TimeMode.AUTO:
		minutes = fposmod(minutes + minutes_per_real_second * delta, MINUTES_PER_DAY)
		_automatic_minutes = minutes
	else:
		minutes = _preset_minutes(time_mode)
	_apply_environment()


func cycle_time_mode() -> void:
	set_time_mode((time_mode + 1) % TIME_MODE_COUNT)


func cycle_render_quality() -> void:
	set_render_quality((render_quality + 1) % RENDER_QUALITY_COUNT)


func set_render_quality(quality: RenderQuality) -> void:
	render_quality = quality
	_apply_render_quality()
	render_quality_changed.emit(render_quality)


func render_quality_name() -> String:
	return "LOW" if render_quality == RenderQuality.LOW else "STANDARD"


func set_time_mode(mode: TimeMode) -> void:
	if time_mode == TimeMode.AUTO:
		_automatic_minutes = fposmod(minutes, MINUTES_PER_DAY)
	time_mode = mode
	minutes = _automatic_minutes if time_mode == TimeMode.AUTO else _preset_minutes(time_mode)
	_apply_environment()


func mode_name() -> String:
	match time_mode:
		TimeMode.DAY:
			return "DAY"
		TimeMode.SUNSET:
			return "SUNSET"
		TimeMode.NIGHT:
			return "NIGHT"
	return "AUTO"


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


func _preset_minutes(mode: TimeMode) -> float:
	match mode:
		TimeMode.DAY:
			return DAY_PRESET_MINUTES
		TimeMode.SUNSET:
			return SUNSET_PRESET_MINUTES
		TimeMode.NIGHT:
			return NIGHT_PRESET_MINUTES
	return _automatic_minutes


func _apply_render_quality() -> void:
	if not environment or not sun:
		return
	var low_quality := render_quality == RenderQuality.LOW
	# Preserve the standard art direction; low mode removes only the expensive passes.
	environment.ssao_enabled = not low_quality
	environment.ssil_enabled = not low_quality
	sun.directional_shadow_max_distance = LOW_SHADOW_DISTANCE if low_quality else STANDARD_SHADOW_DISTANCE
	sun.directional_shadow_mode = DirectionalLight3D.SHADOW_PARALLEL_2_SPLITS if low_quality else DirectionalLight3D.SHADOW_PARALLEL_4_SPLITS


func _apply_environment() -> void:
	if not environment or not sun or not moon:
		return
	var hour: float = minutes / 60.0
	var sun_height: float = sin((hour - 6.0) / 24.0 * TAU)
	var daylight: float = smoothstep(-0.12, 0.32, sun_height)
	var sunset: float = clampf(1.0 - absf(hour - 18.5) / 2.2, 0.0, 1.0)
	sun.rotation_degrees = Vector3(-sun_height * 72.0 - 8.0, hour * 15.0 - 110.0, 0.0)
	sun.light_energy = lerp(0.025, 1.38, daylight)
	sun.light_color = Color("ff875f").lerp(Color("fff2d3"), smoothstep(0.18, 0.78, daylight))
	moon.rotation_degrees = Vector3(38.0, sun.rotation_degrees.y + 180.0, 0.0)
	moon.light_energy = lerp(0.3, 0.0, daylight)
	environment.ambient_light_energy = lerp(0.42, 0.8, daylight)
	environment.fog_light_color = Color("111b37").lerp(Color("b9ccd0"), daylight).lerp(Color("e9736b"), sunset * 0.28)
	sky_material.sky_top_color = Color("040c1c").lerp(Color("2b78b8"), daylight)
	sky_material.sky_horizon_color = Color("251638").lerp(Color("8fc5d0"), daylight).lerp(Color("ef6d68"), sunset * 0.58)
	sky_material.ground_bottom_color = Color("030812").lerp(Color("35494c"), daylight)
	sky_material.ground_horizon_color = sky_material.sky_horizon_color.darkened(0.32)
	var night := daylight < 0.62
	get_tree().call_group("night_lights", "set_night_enabled", night)
