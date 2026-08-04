extends SceneTree

# 30 simulated minutes at the project's fixed 60 Hz physics step.
const DEFAULT_SOAK_TICKS := 108000
const SAMPLE_INTERVAL_TICKS := 300
const WARMUP_TICKS := 120
const MAX_NODE_DRIFT := 4
const MAX_OBJECT_DRIFT := 256
const MAX_STATIC_MEMORY_DRIFT_BYTES := 8 * 1024 * 1024

var failures := 0
var invalid_state_events := 0
var target_ticks := DEFAULT_SOAK_TICKS
var baseline_metrics: Dictionary = {}
var node_min := 0
var node_max := 0
var object_min := 0
var object_max := 0
var static_memory_min := 0
var static_memory_max := 0
var static_memory_tracking := false


func _initialize() -> void:
	if not _read_target_ticks():
		quit(1)
		return
	call_deferred("_run")


func _run() -> void:
	var game: Node3D = load("res://main.tscn").instantiate()
	root.add_child(game)
	for _tick in range(WARMUP_TICKS):
		await physics_frame
	var traffic: TrafficSystem = game.traffic
	_assert(traffic != null and is_instance_valid(traffic), "Traffic system is available after warmup")
	if failures == 0:
		_capture_baseline()
		_validate_traffic(traffic)

	var elapsed_ticks := 0
	while elapsed_ticks < target_ticks and failures == 0:
		await physics_frame
		elapsed_ticks += 1
		if elapsed_ticks % SAMPLE_INTERVAL_TICKS == 0:
			_record_sample(elapsed_ticks)
			_validate_traffic(traffic)

	if failures == 0:
		if elapsed_ticks % SAMPLE_INTERVAL_TICKS != 0:
			_record_sample(elapsed_ticks)
		_validate_traffic(traffic)
		_assert(elapsed_ticks == target_ticks, "Soak completes exactly %d requested physics ticks" % target_ticks)
		_assert(invalid_state_events == 0, "Soak observes no invalid traffic state")

	_print_summary(elapsed_ticks)
	game.queue_free()
	await process_frame
	if failures == 0:
		print("PASS: traffic soak diagnostics")
	quit(failures)


func _read_target_ticks() -> bool:
	for argument in OS.get_cmdline_user_args():
		if not argument.begins_with("--ticks="):
			continue
		var parsed_ticks := argument.trim_prefix("--ticks=").to_int()
		if parsed_ticks <= 0:
			push_error("FAIL: --ticks must be a positive integer")
			return false
		target_ticks = parsed_ticks
	return true


func _capture_baseline() -> void:
	baseline_metrics = _read_metrics()
	node_min = int(baseline_metrics["nodes"])
	node_max = node_min
	object_min = int(baseline_metrics["objects"])
	object_max = object_min
	static_memory_min = int(baseline_metrics["static_memory"])
	static_memory_max = static_memory_min
	static_memory_tracking = static_memory_min > 0
	print("SOAK_BASELINE ticks=%d physics_hz=%d nodes=%d objects=%d static_memory_bytes=%d static_memory_tracking=%s" % [target_ticks, Engine.physics_ticks_per_second, node_min, object_min, static_memory_min, str(static_memory_tracking)])


func _record_sample(elapsed_ticks: int) -> void:
	var metrics := _read_metrics()
	var nodes := int(metrics["nodes"])
	var objects := int(metrics["objects"])
	var static_memory := int(metrics["static_memory"])
	node_min = mini(node_min, nodes)
	node_max = maxi(node_max, nodes)
	object_min = mini(object_min, objects)
	object_max = maxi(object_max, objects)
	static_memory_min = mini(static_memory_min, static_memory)
	static_memory_max = maxi(static_memory_max, static_memory)

	_assert(abs(nodes - int(baseline_metrics["nodes"])) <= MAX_NODE_DRIFT, "Node count remains within %d of baseline baseline=%d current=%d tick=%d" % [MAX_NODE_DRIFT, int(baseline_metrics["nodes"]), nodes, elapsed_ticks])
	_assert(abs(objects - int(baseline_metrics["objects"])) <= MAX_OBJECT_DRIFT, "Object count remains within %d of baseline baseline=%d current=%d tick=%d" % [MAX_OBJECT_DRIFT, int(baseline_metrics["objects"]), objects, elapsed_ticks])
	if static_memory_tracking:
		_assert(static_memory - int(baseline_metrics["static_memory"]) <= MAX_STATIC_MEMORY_DRIFT_BYTES, "Static memory remains within %d bytes of baseline baseline=%d current=%d tick=%d" % [MAX_STATIC_MEMORY_DRIFT_BYTES, int(baseline_metrics["static_memory"]), static_memory, elapsed_ticks])
	print("SOAK_SAMPLE tick=%d simulated_seconds=%.2f nodes=%d node_drift=%d objects=%d object_drift=%d static_memory_bytes=%d static_memory_drift_bytes=%d invalid_state_events=%d" % [elapsed_ticks, _simulated_seconds(elapsed_ticks), nodes, nodes - int(baseline_metrics["nodes"]), objects, objects - int(baseline_metrics["objects"]), static_memory, static_memory - int(baseline_metrics["static_memory"]), invalid_state_events])


func _read_metrics() -> Dictionary:
	return {
		"nodes": int(Performance.get_monitor(Performance.OBJECT_NODE_COUNT)),
		"objects": int(Performance.get_monitor(Performance.OBJECT_COUNT)),
		"static_memory": int(Performance.get_monitor(Performance.MEMORY_STATIC)),
	}


func _validate_traffic(traffic: TrafficSystem) -> void:
	_assert(traffic.trips.size() == 8, "Traffic retains its eight active trips during soak")
	for trip in traffic.trips:
		if not is_instance_valid(trip.car):
			_invalid_state(false, "Traffic trip keeps a live vehicle")
			continue
		var position_value := trip.car.global_position
		var linear_velocity := trip.car.linear_velocity
		var angular_velocity := trip.car.angular_velocity
		var forward_axis := trip.car.global_transform.basis.z
		_invalid_state(position_value.is_finite(), "Traffic vehicle position remains finite")
		_invalid_state(linear_velocity.is_finite(), "Traffic vehicle linear velocity remains finite")
		_invalid_state(angular_velocity.is_finite(), "Traffic vehicle angular velocity remains finite")
		_invalid_state(forward_axis.is_finite() and forward_axis.length_squared() > 0.01, "Traffic vehicle transform remains valid")
		_invalid_state(trip.path.size() >= 2 and trip.path_index >= 0 and trip.path_index < trip.path.size(), "Traffic trip retains a valid path index")
		if not position_value.is_finite() or not linear_velocity.is_finite() or not forward_axis.is_finite():
			continue
		_assert(_is_public_traffic_space(position_value), "Traffic remains in public city or airport lanes")
		_assert(absf(position_value.x - 355.0) > 48.0, "Traffic never enters the runway during soak")
		if linear_velocity.length() > 1.0:
			var forward := AxisConventions.planar_forward(trip.car.global_transform.basis)
			_assert(linear_velocity.normalized().dot(forward) > 0.2, "Traffic visual forward matches physical movement during soak")


func _invalid_state(condition: bool, message: String) -> void:
	if condition:
		return
	invalid_state_events += 1
	_assert(false, message)


func _simulated_seconds(elapsed_ticks: int) -> float:
	return float(elapsed_ticks) / float(Engine.physics_ticks_per_second)


func _print_summary(elapsed_ticks: int) -> void:
	var baseline_nodes := int(baseline_metrics.get("nodes", 0))
	var baseline_objects := int(baseline_metrics.get("objects", 0))
	var baseline_static_memory := int(baseline_metrics.get("static_memory", 0))
	print("SOAK_SUMMARY requested_ticks=%d completed_ticks=%d physics_hz=%d simulated_seconds=%.2f node_baseline=%d node_min=%d node_max=%d node_drift=%d object_baseline=%d object_min=%d object_max=%d object_drift=%d static_memory_tracking=%s static_memory_baseline_bytes=%d static_memory_min_bytes=%d static_memory_max_bytes=%d static_memory_drift_bytes=%d invalid_state_events=%d failures=%d" % [target_ticks, elapsed_ticks, Engine.physics_ticks_per_second, _simulated_seconds(elapsed_ticks), baseline_nodes, node_min, node_max, node_max - baseline_nodes, baseline_objects, object_min, object_max, object_max - baseline_objects, str(static_memory_tracking), baseline_static_memory, static_memory_min, static_memory_max, static_memory_max - baseline_static_memory, invalid_state_events, failures])


func _is_public_traffic_space(position_value: Vector3) -> bool:
	if absf(position_value.x) <= 112.0 and absf(position_value.z) <= 112.0:
		return true
	if position_value.x >= 108.0 and position_value.x <= 250.0 and absf(position_value.z - 8.0) <= 12.0:
		return true
	return position_value.x >= 174.0 and position_value.x <= 198.0 and position_value.z >= 0.0 and position_value.z <= 72.0


func _assert(condition: bool, message: String) -> void:
	if condition:
		return
	failures += 1
	push_error("FAIL: " + message)
