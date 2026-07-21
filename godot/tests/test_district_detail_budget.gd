extends SceneTree

var failures := 0


func _initialize() -> void:
	call_deferred("_run")


func _run() -> void:
	var world := Node3D.new()
	root.add_child(world)
	var district := BenchmarkDistrict.new()
	world.add_child(district)
	var anchor := Node3D.new()
	world.add_child(anchor)
	await process_frame
	var details := get_nodes_in_group("district_detail")
	_assert(not details.is_empty(), "District exposes a cullable detail budget")
	anchor.global_position = Vector3(1000.0, 0.0, 1000.0)
	district.set_detail_anchor(anchor)
	var hidden_count := 0
	for node in details:
		if node is Node3D and not (node as Node3D).visible:
			hidden_count += 1
	_assert(hidden_count == details.size(), "Far district detail is culled before map scale increases")
	anchor.global_position = Vector3.ZERO
	district.set_detail_anchor(anchor)
	var visible_count := 0
	for node in details:
		if node is Node3D and (node as Node3D).visible:
			visible_count += 1
	_assert(visible_count > 0, "Nearby district detail returns within the visibility budget")

	world.queue_free()
	await process_frame
	if failures == 0:
		print("PASS: district detail visibility budget")
	quit(failures)


func _assert(condition: bool, message: String) -> void:
	if condition:
		print("PASS: ", message)
	else:
		failures += 1
		push_error("FAIL: " + message)
