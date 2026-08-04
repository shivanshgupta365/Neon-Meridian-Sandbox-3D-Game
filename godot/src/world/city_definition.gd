class_name CityDefinition
extends RefCounted

var id: StringName
var display_name: String
var center: Vector3
var extent: Vector2
var accent: Color
var landmark: Vector3
var landing_zone: Vector3
var arrival_spawn: Vector3
var travel_terminal: Vector3
var city_style := "coastal"


func _init(data: Dictionary = {}) -> void:
	id = StringName(str(data.get("id", "neon_strand")))
	display_name = str(data.get("display_name", "NEON STRAND"))
	center = data.get("center", Vector3.ZERO) as Vector3
	extent = data.get("extent", Vector2(220.0, 220.0)) as Vector2
	accent = data.get("accent", Color("4edee2")) as Color
	landmark = data.get("landmark", center) as Vector3
	landing_zone = data.get("landing_zone", center) as Vector3
	arrival_spawn = data.get("arrival_spawn", center + Vector3(0.0, 0.25, 18.0)) as Vector3
	travel_terminal = data.get("travel_terminal", center + Vector3(0.0, 0.25, -72.0)) as Vector3
	city_style = str(data.get("city_style", "coastal"))
