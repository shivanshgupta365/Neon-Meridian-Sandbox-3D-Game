extends SceneTree

var failures := 0


func _initialize() -> void:
	call_deferred("_run")


func _run() -> void:
	var world := Node3D.new()
	root.add_child(world)
	var district := BenchmarkDistrict.new()
	world.add_child(district)
	var skyline := get_nodes_in_group("skyline_lod")
	var reflection_probes := get_nodes_in_group("district_reflection_probes")
	var road_mesh := district.find_child("OceanDrive", true, false) as MeshInstance3D
	var road_material := road_mesh.get_active_material(0) as StandardMaterial3D if road_mesh else null
	_assert(skyline.size() == 16, "Distant skyline uses sixteen authored LOD proxies")
	_assert(reflection_probes.size() == 2, "District contains two local reflection probes")
	_assert(road_mesh != null and road_material != null and road_material.albedo_texture != null and road_material.normal_texture != null, "Road surface uses albedo and normal PBR maps")
	var player := RookController.new()
	player.position = Vector3.ZERO
	world.add_child(player)
	player.set_physics_process(false)
	var camera_rig := ThirdPersonCamera.new()
	world.add_child(camera_rig)
	player.camera_rig = camera_rig
	camera_rig.set_target(player, 1.48, false)

	var pedestrians := PedestrianSystem.new()
	world.add_child(pedestrians)
	pedestrians.setup(world, player)
	_assert(pedestrians.agents.size() == 34, "Benchmark population contains thirty-two civilians and two hostiles")
	_assert(pedestrians.hostile_count() == 2, "Benchmark population contains two hostiles")

	var club := district.find_child("MirageClub", true, false)
	_assert(club != null, "Mirage Club exists")
	_assert(club.find_child("InteriorFloor", true, false) != null, "Mirage Club has a walk-in interior")
	_assert(club.find_child("ClubFrontLeft", true, false) != null and club.find_child("ClubFrontRight", true, false) != null, "Mirage Club facade leaves a doorway gap")

	var target := pedestrians.agents[8]
	target.global_position = Vector3(0, 0.25, -6)
	var combat := CombatSystem.new()
	world.add_child(combat)
	combat.setup(player, camera_rig, pedestrians)
	combat.set_process(false)
	_assert(player.get_weapon_mount().find_child("MeridianSidearm", true, false) != null, "Original sidearm GLB is attached to Rook")
	await physics_frame
	await physics_frame
	var hit := combat.fire_ray(Vector3(0, 1.0, 0), Vector3(0, 0, -1), true)
	_assert(hit == target, "Hitscan reaches a hostile on the crosshair ray")
	_assert(is_equal_approx(target.health, 66.0), "Sidearm applies configured damage")
	_assert(combat.magazine == 11, "Shot consumes one cartridge")

	var blocker := StaticBody3D.new()
	blocker.set_collision_layer_value(1, true)
	var blocker_shape := CollisionShape3D.new()
	var box := BoxShape3D.new()
	box.size = Vector3(3, 3, 0.5)
	blocker_shape.shape = box
	blocker.add_child(blocker_shape)
	blocker.position = Vector3(0, 1.2, -3)
	world.add_child(blocker)
	await physics_frame
	combat._cooldown = 0.0
	var health_before := target.health
	var blocked_hit := combat.fire_ray(Vector3(0, 1.0, 0), Vector3(0, 0, -1), false)
	_assert(blocked_hit == blocker, "Building collision occludes firearm ray")
	_assert(is_equal_approx(target.health, health_before), "Occluded hostile takes no damage")

	world.queue_free()
	await process_frame
	if failures == 0:
		print("PASS: benchmark district, population, interior, and combat")
	quit(failures)


func _assert(condition: bool, message: String) -> void:
	if condition:
		print("PASS: ", message)
	else:
		failures += 1
		push_error("FAIL: " + message)
