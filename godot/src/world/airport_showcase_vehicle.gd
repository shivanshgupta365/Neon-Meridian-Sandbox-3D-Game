class_name AirportShowcaseVehicle
extends Node3D

var showcase_id: StringName
var inspection_label := ""
var non_drivable := true


func setup(id_value: StringName, label: String, model_path: String) -> void:
	showcase_id = id_value
	inspection_label = label
	name = label.replace(" ", "")
	add_to_group("airport_showcase")
	var scene := load(model_path) as PackedScene
	if scene:
		add_child(scene.instantiate())
	var body := StaticBody3D.new()
	body.name = "InspectionCollider"
	body.set_meta("inspection_label", inspection_label)
	var collider := CollisionShape3D.new()
	var shape := BoxShape3D.new()
	shape.size = Vector3(13.0, 3.5, 11.0) if showcase_id == &"regional_aircraft" else Vector3(6.5, 4.0, 7.5)
	collider.shape = shape
	collider.position.y = shape.size.y * 0.5
	body.add_child(collider)
	add_child(body)
