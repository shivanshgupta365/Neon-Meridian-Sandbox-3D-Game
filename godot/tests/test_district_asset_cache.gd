extends SceneTree

var failures := 0


func _initialize() -> void:
	call_deferred("_run")


func _run() -> void:
	var district := BenchmarkDistrict.new()
	var first_path: String = BenchmarkDistrict.SKYLINE_LODS[0]
	var first_scene := district._get_skyline_scene(first_path)
	var repeated_scene := district._get_skyline_scene(first_path)
	_assert(first_scene != null, "Skyline source loads into the district cache")
	_assert(first_scene == repeated_scene, "Repeated skyline lookup reuses the cached PackedScene")
	_assert(district._skyline_scene_cache.size() == 1, "Repeated lookup does not add a duplicate cache entry")

	district._build_distant_skyline()
	_assert(district.get_child_count() == 16, "Skyline layout still instantiates sixteen towers")
	_assert(district._skyline_scene_cache.size() == BenchmarkDistrict.SKYLINE_LODS.size(), "Six source scenes serve all sixteen skyline towers")

	district.queue_free()
	await process_frame
	if failures == 0:
		print("PASS: district skyline asset cache")
	quit(failures)


func _assert(condition: bool, message: String) -> void:
	if condition:
		print("PASS: ", message)
	else:
		failures += 1
		push_error("FAIL: " + message)
