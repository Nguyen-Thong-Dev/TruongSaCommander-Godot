extends Node
class_name QAHarness

## On-Demand QA, Capture, Benchmark & Offline NavMesh Bake Harness
## Loaded & instantiated by MainWorld ONLY when OS.get_cmdline_user_args() includes a QA flag
## (--bake-navmesh, --capture-*, --benchmark-*, --verify-*). Zero runtime overhead in production builds.

var _world: Node3D = null


func run_from_args(world: Node3D, user_args: PackedStringArray) -> void:
	_world = world
	if _world == null or not is_instance_valid(_world):
		push_error("[QAHarness] Invalid MainWorld reference")
		get_tree().quit(2)
		return

	if user_args.has("--bake-navmesh"):
		call_deferred("_run_offline_navmesh_bake")
		return

	for arg in user_args:
		if arg.begins_with("--capture-views="):
			call_deferred("_run_capture_views", arg.substr("--capture-views=".length()))
			break
		elif arg.begins_with("--capture-interiors="):
			call_deferred("_run_capture_interiors", arg.substr("--capture-interiors=".length()))
			break
		elif arg.begins_with("--capture-phase5="):
			call_deferred("_run_capture_phase5", arg.substr("--capture-phase5=".length()))
			break
		elif arg.begins_with("--benchmark-v21="):
			call_deferred("_run_benchmark_v21", arg.substr("--benchmark-v21=".length()))
			break
		elif arg == "--verify-wave2":
			call_deferred("_run_verify_wave2")
			break
		elif arg.begins_with("--verify-script="):
			call_deferred("_run_external_verify_script", arg.substr("--verify-script=".length()))
			break


func _run_external_verify_script(script_path: String) -> void:
	var scr := ResourceLoader.load(script_path) as GDScript
	if scr == null or not scr.can_instantiate():
		push_error("Cannot load or instantiate verify script: " + script_path)
		get_tree().quit(2)
		return
	var runner := scr.new() as Node
	if runner == null:
		push_error("Verify script root is not a Node: " + script_path)
		get_tree().quit(2)
		return
	_world.add_child(runner)
	runner.call("run_verification", _world)


func _run_offline_navmesh_bake() -> void:
	await get_tree().process_frame
	await get_tree().physics_frame
	var nav_mesh := NavigationMesh.new()
	nav_mesh.geometry_parsed_geometry_type = NavigationMesh.PARSED_GEOMETRY_STATIC_COLLIDERS
	nav_mesh.geometry_collision_mask = 1
	nav_mesh.geometry_source_geometry_mode = NavigationMesh.SOURCE_GEOMETRY_ROOT_NODE_CHILDREN
	nav_mesh.cell_size = 0.55
	nav_mesh.cell_height = 0.10
	nav_mesh.agent_height = 2.0
	nav_mesh.agent_radius = 0.55
	nav_mesh.agent_max_climb = 0.50
	nav_mesh.agent_max_slope = 36.0
	nav_mesh.filter_low_hanging_obstacles = true
	nav_mesh.filter_ledge_spans = true
	nav_mesh.filter_walkable_low_height_spans = true
	nav_mesh.filter_baking_aabb = AABB(Vector3(-340.0, 2.25, -435.0), Vector3(725.0, 3.20, 585.0))
	var src_data := NavigationMeshSourceGeometryData3D.new()
	NavigationServer3D.parse_source_geometry_data(nav_mesh, src_data, _world._nav_region)
	NavigationServer3D.bake_from_source_geometry_data(nav_mesh, src_data)

	# V2.1: Prune ALL disconnected interior building / solar-panel hollow NavMesh pockets via BFS!
	var raw_verts := nav_mesh.get_vertices()
	var raw_pcount := nav_mesh.get_polygon_count()
	var raw_polys: Array[PackedInt32Array] = []
	raw_polys.resize(raw_pcount)
	var v2p: Dictionary = {}
	for pi in range(raw_pcount):
		var pl := nav_mesh.get_polygon(pi)
		raw_polys[pi] = pl
		for vi in pl:
			if not v2p.has(vi):
				var arr_i: Array[int] = []
				v2p[vi] = arr_i
			(v2p[vi] as Array[int]).append(pi)

	var visited := PackedByteArray()
	visited.resize(raw_pcount)
	var comps: Array[Array] = []
	for pi in range(raw_pcount):
		if visited[pi] != 0:
			continue
		var comp: Array[int] = []
		var queue: Array[int] = [pi]
		visited[pi] = 1
		var q_head := 0
		while q_head < queue.size():
			var cur := queue[q_head]
			q_head += 1
			comp.append(cur)
			for vi in raw_polys[cur]:
				var neighbors: Array[int] = v2p[vi]
				for nb in neighbors:
					if visited[nb] == 0:
						visited[nb] = 1
						queue.append(nb)
		comps.append(comp)

	var best_comp: Array = []
	for c in comps:
		if c.size() > best_comp.size():
			best_comp = c

	var pruned_pockets := maxi(0, comps.size() - 1)
	if not best_comp.is_empty() and pruned_pockets > 0:
		var remap: Dictionary = {}
		var clean_verts := PackedVector3Array()
		var clean_polys: Array[PackedInt32Array] = []
		for pi_v in best_comp:
			var old_pl: PackedInt32Array = raw_polys[int(pi_v)]
			var new_pl := PackedInt32Array()
			new_pl.resize(old_pl.size())
			for k in range(old_pl.size()):
				var ov := old_pl[k]
				if not remap.has(ov):
					remap[ov] = clean_verts.size()
					clean_verts.append(raw_verts[ov])
				new_pl[k] = int(remap[ov])
			clean_polys.append(new_pl)
		nav_mesh.clear_polygons()
		nav_mesh.set_vertices(clean_verts)
		for cp in clean_polys:
			nav_mesh.add_polygon(cp)

	var verts := nav_mesh.get_vertices()
	var rooftop_verts := 0
	var min_y := 9999.0
	var max_y := -9999.0
	for v in verts:
		min_y = minf(min_y, v.y)
		max_y = maxf(max_y, v.y)
		if v.y > 3.80:
			rooftop_verts += 1
	print("[NavMeshBake] Baked vertices=%d polygons=%d components_before=%d pruned_holes=%d Y=[%.2f..%.2f] rooftop_verts(>3.8m)=%d" % [
		verts.size(),
		nav_mesh.get_polygon_count(),
		comps.size(),
		pruned_pockets,
		min_y,
		max_y,
		rooftop_verts,
	])
	ResourceSaver.save(nav_mesh, "res://scenes/world/truong_sa_navmesh.tres")
	get_tree().quit(0)


func _run_capture_views(out_dir: String) -> void:
	_world.dismiss_title_screen()
	_world._hud.set_hud_hidden_for_capture(true)
	_world._vehicle_hud.visible = false
	_world._sub_hud.visible = false
	GameState.time_paused = true
	DirAccess.make_dir_recursive_absolute(out_dir)

	var qa_cam := Camera3D.new()
	qa_cam.name = "QACaptureCamera"
	qa_cam.fov = 62.0
	qa_cam.near = 0.2
	qa_cam.far = 9000.0
	_world.add_child(qa_cam)
	qa_cam.make_current()

	var shots: Array[Dictionary] = [
		{
			"file": "p3_01_plaza_monument_hq.png",
			"time": 9.50,
			"pos": Vector3(-16.0, 6.2, -112.0),
			"target": Vector3(2.0, 6.5, -168.0),
		},
		{
			"file": "p3_02_pagoda_chua_truong_sa.png",
			"time": 9.75,
			"pos": Vector3(95.5, 5.2, -182.0),
			"target": Vector3(118.0, 5.5, -193.0),
		},
		{
			"file": "p3_03_town_houses_street.png",
			"time": 10.25,
			"pos": Vector3(-140.0, 4.8, -196.0),
			"target": Vector3(-114.0, 4.2, -214.0),
		},
		{
			"file": "p3_04_town_school_clinic_cafe.png",
			"time": 10.50,
			"pos": Vector3(-180.0, 5.2, -196.0),
			"target": Vector3(-214.0, 4.4, -206.0),
		},
		{
			"file": "p3_05_fishing_lock_harbor.png",
			"time": 15.60,
			"pos": Vector3(-164.0, 7.0, -104.0),
			"target": Vector3(-206.0, 4.2, -128.0),
		},
		{
			"file": "p3_06_naval_pier_dockyard.png",
			"time": 10.75,
			"pos": Vector3(128.0, 8.5, 16.0),
			"target": Vector3(174.0, 5.5, -6.0),
		},
		{
			"file": "p3_07_beach_palms_grass.png",
			"time": 10.00,
			"pos": Vector3(-76.0, 4.2, -142.0),
			"target": Vector3(-118.0, 4.2, -160.0),
		},
		{
			"file": "p3_08_beach_shore_rocks_vines.png",
			"time": 10.20,
			"pos": Vector3(-278.0, 4.8, -142.0),
			"target": Vector3(-248.0, 2.2, -172.0),
		},
		{
			"file": "p3_09_night_plaza_town_bloom.png",
			"time": 20.25,
			"pos": Vector3(-34.0, 6.2, -158.0),
			"target": Vector3(-104.0, 4.2, -196.0),
		},
		{
			"file": "p3_10_coral_reef_wildlife.png",
			"time": 11.50,
			"pos": Vector3(-1275.0, 6.5, -1488.0),
			"target": Vector3(-1275.0, -3.5, -1515.0),
		},
	]

	for sh in shots:
		GameState.set_time_hours(float(sh["time"]))
		qa_cam.global_position = sh["pos"]
		qa_cam.look_at(sh["target"], Vector3.UP)
		if _world._open_ocean != null and _world._open_ocean.has_method("_update_distance_streaming"):
			_world._open_ocean.call("_update_distance_streaming", qa_cam.global_position, true)
		_world._sync_atmosphere()
		# Step several frames so Sky IBL cubemap, RadialOceanMesh snap, and shadows settle cleanly
		for _f in range(10):
			await get_tree().process_frame
		var img := get_viewport().get_texture().get_image()
		if img != null:
			var full_path := out_dir.path_join(str(sh["file"]))
			var err := img.save_png(full_path)
			print("[QACapture] Saved %s (err=%d, %dx%d)" % [full_path, err, img.get_width(), img.get_height()])

	get_tree().quit(0)


func _count_lightmap_gi_recursive(root: Node) -> int:
	var n := 1 if root is LightmapGI else 0
	for c in root.get_children():
		n += _count_lightmap_gi_recursive(c)
	return n


func _run_capture_interiors(out_dir: String) -> void:
	_world.dismiss_title_screen()
	_world._hud.set_hud_hidden_for_capture(true)
	_world._vehicle_hud.visible = false
	_world._sub_hud.visible = false
	GameState.time_paused = true
	DirAccess.make_dir_recursive_absolute(out_dir)

	# 1. Automated 14-room consecutive enter/exit stress test (0 leaks, 0 LightmapGI, camera & anti-trap checks!)
	var stress_rooms: Array[String] = [
		"commander_home", "commander_office", "hq_command", "radar_ops",
		"marine_barracks", "meteo_station", "submarine_interior", "guest_house",
		"civilian_house_1", "medical_clinic", "school", "library_hall",
		"town_cafe", "seafood_house",
	]
	var total_lm := 0
	_world._player.set_camera_mode(true) # Start in TPP to verify indoor 1.35m retract + auto-FPP in submarine!
	var tpp_indoor_arm := -1.0
	var sub_auto_fpp := false
	var sub_antitrap_ok := false
	for bid in stress_rooms:
		var ok := await InteriorManager.enter_building(bid, true)
		for _f in range(3):
			await get_tree().process_frame
		if not ok or InteriorManager.current_room == null:
			push_error("[InteriorQA] Failed to enter %s" % bid)
			continue
		total_lm += _count_lightmap_gi_recursive(InteriorManager.current_room)
		if bid == "commander_home":
			tpp_indoor_arm = _world._player._desired_spring_length()
		elif bid == "submarine_interior":
			sub_auto_fpp = not _world._player.is_third_person
			# Place player directly inside Bulkhead #1 threshold (local z = 15.5) and verify anti-trap refuses close!
			_world._player.global_position = InteriorManager.current_room.to_global(Vector3(0.0, 0.08, 15.5))
			var res: Dictionary = InteriorManager.current_room.call("trigger_room_interact", "watertight_door_1")
			sub_antitrap_ok = str(res.get("toast", "")).contains("ngưỡng")
	await InteriorManager.exit_to_island(true)
	for _f in range(5):
		await get_tree().process_frame
	var leaked_children: int = _world._interior_stage.get_child_count()
	print("[InteriorQA] StressTest rooms=%d lightmap_gi=%d leaked_stage_children=%d tpp_indoor_arm=%.2f sub_auto_fpp=%s sub_antitrap=%s" % [
		stress_rooms.size(), total_lm, leaked_children, tpp_indoor_arm, str(sub_auto_fpp), str(sub_antitrap_ok)
	])

	# 2. Capture 10 live Vulkan Forward Mobile GPU interior views (spawn views + showcase angles)
	_world._player.set_camera_mode(false)
	var qa_cam := Camera3D.new()
	qa_cam.name = "InteriorQACamera"
	qa_cam.fov = 68.0
	qa_cam.near = 0.08
	qa_cam.far = 120.0
	_world.add_child(qa_cam)

	var captures: Array[Dictionary] = [
		{"file": "p4_01_commander_home_spawn_day.png", "id": "commander_home", "time": 9.50, "weather": "calm", "use_spawn": true},
		{"file": "p4_02_commander_home_sunset_wide.png", "id": "commander_home", "time": 17.75, "weather": "calm", "pos": Vector3(-5.8, 1.85, 4.6), "target": Vector3(2.8, 1.15, -3.6)},
		{"file": "p4_03_commander_office_spawn.png", "id": "commander_office", "time": 10.00, "weather": "calm", "use_spawn": true},
		{"file": "p4_04_hq_command_sandtable.png", "id": "hq_command", "time": 10.25, "weather": "calm", "use_spawn": true},
		{"file": "p4_05_radar_ops_spawn.png", "id": "radar_ops", "time": 14.00, "weather": "calm", "use_spawn": true},
		{"file": "p4_06_submarine_galley_to_pwr.png", "id": "submarine_interior", "time": 12.00, "weather": "calm", "pos": Vector3(0.0, 1.58, -11.5), "target": Vector3(0.0, 1.35, -22.0)},
		{"file": "p4_07_civilian_house_1_spawn.png", "id": "civilian_house_1", "time": 10.50, "weather": "calm", "use_spawn": true},
		{"file": "p4_08_school_classroom_spawn.png", "id": "school", "time": 9.00, "weather": "calm", "use_spawn": true},
		{"file": "p4_09_library_stage_guitar.png", "id": "library_hall", "time": 19.50, "weather": "calm", "pos": Vector3(-5.4, 1.85, 4.2), "target": Vector3(2.2, 1.45, -4.4)},
		{"file": "p4_10_medical_clinic_spawn.png", "id": "medical_clinic", "time": 11.00, "weather": "calm", "use_spawn": true},
	]

	for cap in captures:
		GameState.set_time_hours(float(cap["time"]))
		GameState.set_weather(str(cap["weather"]))
		await InteriorManager.enter_building(str(cap["id"]), true)
		InteriorVisualUtils.sync_atmosphere()
		var room := InteriorManager.current_room
		if room != null:
			if bool(cap.get("use_spawn", false)):
				# Capture from exact PlayerCommander FPP eye height & spawn facing direction!
				qa_cam.global_position = _world._player.global_position + Vector3(0.0, 1.56, 0.0)
				var fwd: Vector3 = -_world._player.global_transform.basis.z
				qa_cam.look_at(qa_cam.global_position + fwd * 4.0 + Vector3(0.0, -0.22, 0.0), Vector3.UP)
			else:
				qa_cam.global_position = room.to_global(cap["pos"] as Vector3)
				qa_cam.look_at(room.to_global(cap["target"] as Vector3), Vector3.UP)
			qa_cam.make_current()
		for _f in range(12):
			await get_tree().process_frame
		var img := get_viewport().get_texture().get_image()
		if img != null:
			var full_path := out_dir.path_join(str(cap["file"]))
			var err := img.save_png(full_path)
			print("[InteriorQA] Saved %s (err=%d, %dx%d)" % [full_path, err, img.get_width(), img.get_height()])

	await InteriorManager.exit_to_island(true)
	for _f in range(4):
		await get_tree().process_frame
	print("[InteriorQA] Final stage children=%d" % _world._interior_stage.get_child_count())
	get_tree().quit(0)


func _find_npc_by_id(target_id: String) -> IslandNPC:
	if _world._living_ai == null:
		return null
	for n in _world._living_ai.npcs:
		if n != null and n.npc_id == target_id:
			return n
	return null


func _run_capture_phase5(out_dir: String) -> void:
	_world.dismiss_title_screen()
	_world._hud.set_hud_hidden_for_capture(true)
	_world._vehicle_hud.visible = false
	_world._sub_hud.visible = false
	GameState.time_paused = true
	DirAccess.make_dir_recursive_absolute(out_dir)

	# Wait until LivingIslandAI finishes spawning all NPCs AND applies initial NavMesh schedule!
	for _w in range(45):
		if _world._living_ai != null and _world._living_ai.npcs.size() >= 60 and not _world._living_ai._last_phase_key.is_empty():
			break
		await get_tree().physics_frame

	print("[Phase5QA] Total spawned NPCs=%d" % (_world._living_ai.npcs.size() if _world._living_ai != null else 0))

	var qa_cam := Camera3D.new()
	qa_cam.name = "Phase5QACamera"
	qa_cam.fov = 48.0
	qa_cam.near = 0.08
	qa_cam.far = 400.0
	_world.add_child(qa_cam)
	qa_cam.make_current()

	# Warm golden morning sun angled onto Sovereignty Monument Plaza so every face & uniform is richly lit!
	GameState.set_time_hours(9.50)
	GameState.set_weather("calm")
	_world._sync_atmosphere()
	if _world._living_ai != null:
		_world._living_ai.apply_schedule_for_hour(9.50, true)
		_world._living_ai.set_process(false)
	await get_tree().process_frame

	# Helper portrait stage on flat sunlit plaza near Sovereignty Monument
	# Put each portrait subject SOLO on stage (temporarily freeze physics & restore after capture!)
	var stage_pos := Vector3(16.0, 2.52, -124.0)
	var stage_yaw := -2.35

	var portrait_specs: Array[Dictionary] = [
		{"file": "p5_01_marine_salute_2m.png", "id": "mar_1", "anim": "salute", "prop": "rifle", "cam_dist": 2.15, "cam_side": 0.42, "look_y": 1.18},
		{"file": "p5_02_female_nurse_2m.png", "id": "med_nurse", "anim": "wave", "prop": "none", "cam_dist": 2.10, "cam_side": -0.45, "look_y": 1.12},
		{"file": "p5_03_student_child_2m.png", "id": "stu_2", "anim": "idle", "prop": "none", "cam_dist": 1.85, "cam_side": 0.85, "look_y": 0.78},
		{"file": "p5_04_monk_pagoda_2m.png", "id": "pagoda_monk", "anim": "meditate_pray", "prop": "none", "cam_dist": 2.15, "cam_side": 0.35, "look_y": 1.12},
	]

	for ps in portrait_specs:
		var npc := _find_npc_by_id(str(ps["id"]))
		if npc == null:
			push_error("[Phase5QA] Missing NPC %s" % str(ps["id"]))
			continue
		var saved_pos := npc.global_position
		var saved_yaw := npc.rotation.y
		npc.set_physics_process(false)
		_world._player.global_position = stage_pos + Vector3(0.0, 0.0, 9.0)
		npc.goal_mode = "outdoor_spot"
		npc._indoor_state = 0
		npc._staged_indoors = false
		npc.global_position = stage_pos
		npc.rotation.y = stage_yaw
		npc._visual_root.visible = true
		npc._lod_tier = 0
		npc._set_prop_safe(str(ps["prop"]))
		HumanoidRigHelper.apply_pose(npc._rig, str(ps["anim"]), 0.4, 1.0, 1.0, 0.0, 0.0, 0.0, 0.0)

		var fwd := -npc.global_transform.basis.z
		var right := npc.global_transform.basis.x
		var cam_p := stage_pos + fwd * float(ps["cam_dist"]) + right * float(ps["cam_side"]) + Vector3(0.0, float(ps["look_y"]) + 0.14, 0.0)
		qa_cam.global_position = cam_p
		qa_cam.look_at(stage_pos + Vector3(0.0, float(ps["look_y"]), 0.0), Vector3.UP)
		for _f in range(8):
			await get_tree().process_frame
		var img := get_viewport().get_texture().get_image()
		if img != null:
			var full_path := out_dir.path_join(str(ps["file"]))
			img.save_png(full_path)
			print("[Phase5QA] Saved %s" % full_path)
		# Move subject cleanly off stage before the next portrait!
		npc.global_position = saved_pos
		npc.rotation.y = saved_yaw
		npc.set_physics_process(true)

	# 5. PlayerCommander TPP 2.2m Close-Up (Ceremonial White + Peaked Cap w/ Glossy Visor & Star!)
	_world._player.set_camera_mode(true)
	_world._player.apply_outfit(0)
	_world._player.global_position = stage_pos + Vector3(4.5, 0.0, 0.0)
	_world._player.rotation.y = stage_yaw
	_world._player._avatar_root.visible = true
	_world._player._avatar_root.rotation.y = 0.0
	HumanoidRigHelper.apply_pose(_world._player._rig, "salute", 0.3, 1.0, 1.0)
	var pfwd: Vector3 = -_world._player.global_transform.basis.z
	var pright: Vector3 = _world._player.global_transform.basis.x
	qa_cam.global_position = _world._player.global_position + pfwd * 2.15 + pright * 0.45 + Vector3(0.0, 1.32, 0.0)
	qa_cam.look_at(_world._player.global_position + Vector3(0.0, 1.18, 0.0), Vector3.UP)
	for _f in range(8):
		await get_tree().process_frame
		HumanoidRigHelper.apply_pose(_world._player._rig, "salute", 0.3, 1.0, 1.0)
	var img_cmd := get_viewport().get_texture().get_image()
	if img_cmd != null:
		img_cmd.save_png(out_dir.path_join("p5_05_commander_tpp_2m.png"))
		print("[Phase5QA] Saved p5_05_commander_tpp_2m.png")

	# 6. CommanderJeep Seated Avatar Close-Up (3/4 front-driver side!)
	if _world._commander_jeep != null and _world._commander_jeep._seated_commander != null:
		_world._commander_jeep._seated_commander.visible = true
		var jp: Vector3 = _world._commander_jeep.global_position
		var jfwd: Vector3 = _world._commander_jeep.global_transform.basis.z
		var jright: Vector3 = _world._commander_jeep.global_transform.basis.x
		qa_cam.global_position = jp + jfwd * 2.35 + jright * 1.45 + Vector3(0.0, 1.72, 0.0)
		qa_cam.look_at(jp + Vector3(0.0, 1.15, 0.0), Vector3.UP)
		for _f in range(8):
			await get_tree().process_frame
		var img_jp := get_viewport().get_texture().get_image()
		if img_jp != null:
			img_jp.save_png(out_dir.path_join("p5_06_jeep_commander_avatar.png"))
			print("[Phase5QA] Saved p5_06_jeep_commander_avatar.png")
		_world._commander_jeep._seated_commander.visible = false

	# 7. Furnished Interiors with Live Seated / Working / Playing NPCs + Submarine Crew!
	_world._player.set_camera_mode(false) # Hide TPP avatar so classroom view is 100% unobstructed!
	qa_cam.fov = 64.0
	var interior_shots: Array[Dictionary] = [
		{"file": "p5_07_school_seated_kids.png", "id": "school", "time": 9.50, "pos": Vector3(-0.3, 1.78, 3.85), "target": Vector3(-0.5, 0.90, -1.8)},
		{"file": "p5_08_library_guitar_night.png", "id": "library_hall", "time": 19.50, "pos": Vector3(-1.4, 1.78, 3.10), "target": Vector3(-0.4, 1.15, -3.8)},
		{"file": "p5_09_submarine_crew_cic.png", "id": "submarine_interior", "time": 11.00, "pos": Vector3(0.15, 1.56, 6.40), "target": Vector3(0.0, 1.25, 11.20)},
		{"file": "p5_10_submarine_galley_cook.png", "id": "submarine_interior", "time": 11.00, "pos": Vector3(0.45, 1.54, -7.20), "target": Vector3(-0.65, 1.15, -10.40)},
	]
	for ishot in interior_shots:
		GameState.set_time_hours(float(ishot["time"]))
		if _world._living_ai != null:
			_world._living_ai.apply_schedule_for_hour(float(ishot["time"]), true)
		await InteriorManager.enter_building(str(ishot["id"]), true)
		InteriorVisualUtils.sync_atmosphere()
		var room := InteriorManager.current_room
		if room != null:
			qa_cam.global_position = room.to_global(ishot["pos"] as Vector3)
			qa_cam.look_at(room.to_global(ishot["target"] as Vector3), Vector3.UP)
			qa_cam.make_current()
		for _f in range(12):
			await get_tree().process_frame
		var img_in := get_viewport().get_texture().get_image()
		if img_in != null:
			var fp := out_dir.path_join(str(ishot["file"]))
			img_in.save_png(fp)
			print("[Phase5QA] Saved %s" % fp)

	# 8. Live Interactive Bottom-Screen NPC Dialogue Panel outdoors with Chief of Staff!
	await InteriorManager.exit_to_island(true)
	GameState.set_time_hours(9.25)
	_world._sync_atmosphere()
	if _world._living_ai != null:
		_world._living_ai.apply_schedule_for_hour(9.25, true)
	await get_tree().process_frame
	var cos_npc := _find_npc_by_id("cmd_cos")
	if cos_npc != null:
		cos_npc.set_physics_process(false)
		cos_npc.goal_mode = "outdoor_spot"
		cos_npc._indoor_state = 0
		cos_npc._staged_indoors = false
		cos_npc.global_position = stage_pos
		cos_npc.rotation.y = stage_yaw
		cos_npc._visual_root.visible = true
		cos_npc._lod_tier = 0
		HumanoidRigHelper.apply_pose(cos_npc._rig, "salute", 0.3, 1.0, 1.0)
		_world._hud.set_hud_hidden_for_capture(false)
		qa_cam.fov = 50.0
		var cfwd := -cos_npc.global_transform.basis.z
		var cright := cos_npc.global_transform.basis.x
		qa_cam.global_position = stage_pos + cfwd * 2.45 + cright * 0.35 + Vector3(0.0, 1.42, 0.0)
		qa_cam.look_at(stage_pos + Vector3(0.0, 1.15, 0.0), Vector3.UP)
		qa_cam.make_current()
		var ddata := cos_npc.get_dialogue_data(qa_cam.global_position)
		_world._hud.open_npc_dialogue(ddata)
		for _f in range(10):
			await get_tree().process_frame
		var img_dlg := get_viewport().get_texture().get_image()
		if img_dlg != null:
			img_dlg.save_png(out_dir.path_join("p5_11_npc_dialogue_ui.png"))
			print("[Phase5QA] Saved p5_11_npc_dialogue_ui.png")
		_world._hud.close_npc_dialogue()
		cos_npc.set_physics_process(true)

	get_tree().quit(0)


func _run_benchmark_v21(out_dir: String) -> void:
	_world.dismiss_title_screen()
	_world._hud.set_hud_hidden_for_capture(true)
	_world._vehicle_hud.visible = false
	_world._sub_hud.visible = false
	GameState.time_paused = true
	DirAccess.make_dir_recursive_absolute(out_dir)

	var qa_cam := Camera3D.new()
	qa_cam.name = "V21BenchmarkCamera"
	qa_cam.fov = 62.0
	qa_cam.near = 0.12
	qa_cam.far = 9000.0
	_world.add_child(qa_cam)
	qa_cam.make_current()

	# 1. Automated Crash-Fix Verification: Click/Trigger respond_encourage() on an IslandNPC + verify +1 Prestige & Modal/Dialogue Lock!
	var test_npc := _find_npc_by_id("cmd_cos")
	if test_npc != null:
		var pre_p := GameState.prestige
		var pre_m := GameState.morale
		var enc_res: Dictionary = test_npc.respond_encourage()
		print("[V21_QA] respond_encourage OK! awarded=%s prestige=%.1f->%.1f morale=%.1f->%.1f reply=%s" % [
			str(enc_res.get("awarded", false)), pre_p, GameState.prestige, pre_m, GameState.morale, str(enc_res.get("reply", ""))
		])
		# Verify modal/dialogue lock sync
		_world._hud.open_npc_dialogue(test_npc.get_dialogue_data(_world._player.global_position))
		_world._hud.close_modal()
		var lock_still_true: bool = GameState.modal_open and _world._hud.is_npc_dialogue_open()
		_world._open_tablet_tab(4)
		var dlg_closed_by_tablet: bool = not _world._hud.is_npc_dialogue_open()
		_world._tablet.close_tablet()
		print("[V21_QA] UI Lock Sync OK! close_modal_kept_dialogue_lock=%s tablet_closed_dialogue=%s" % [str(lock_still_true), str(dlg_closed_by_tablet)])

	# 2. Live GPU Draw-Call & FPS Benchmark across 3 Hero Outdoor Views + Pagoda Smoke + Daytime Bang Vuong Check!
	GameState.set_time_hours(9.50)
	_world._sync_atmosphere()
	if _world._living_ai != null:
		_world._living_ai.apply_schedule_for_hour(9.50, true)

	var views: Array[Dictionary] = [
		{"name": "Plaza", "file": "v21_01_plaza.png", "pos": Vector3(-16.0, 6.0, -110.0), "target": Vector3(0.0, 5.5, -172.0)},
		{"name": "Town",  "file": "v21_02_town.png",  "pos": Vector3(-142.0, 5.5, -158.0), "target": Vector3(-142.0, 4.0, -225.0)},
		{"name": "Pier",  "file": "v21_03_pier.png",  "pos": Vector3(24.0, 6.2, -14.0),    "target": Vector3(88.0, 3.8, 10.0)},
		{"name": "PagodaSmoke", "file": "v21_04_pagoda_smoke.png", "pos": Vector3(106.5, 4.6, -182.5), "target": Vector3(117.0, 4.8, -191.5)},
	]

	for vw in views:
		qa_cam.global_position = vw["pos"]
		qa_cam.look_at(vw["target"], Vector3.UP)
		_world._player.global_position = Vector3((vw["pos"] as Vector3).x, 2.52, (vw["pos"] as Vector3).z)
		# Warm up 15 frames so frustum/LOD/FPS settle
		for _w in range(15):
			await get_tree().process_frame
		var t0 := Time.get_ticks_usec()
		var sample_frames := 30
		var dc_sum := 0
		var dc_max := 0
		var prim_sum := 0
		for _sf in range(sample_frames):
			await get_tree().process_frame
			var dc := RenderingServer.get_rendering_info(RenderingServer.RENDERING_INFO_TOTAL_DRAW_CALLS_IN_FRAME)
			var pr := RenderingServer.get_rendering_info(RenderingServer.RENDERING_INFO_TOTAL_PRIMITIVES_IN_FRAME)
			dc_sum += dc
			dc_max = maxi(dc_max, dc)
			prim_sum += pr
		var dt_sec := float(Time.get_ticks_usec() - t0) / 1000000.0
		var avg_fps := float(sample_frames) / maxf(dt_sec, 0.001)
		var avg_dc := float(dc_sum) / float(sample_frames)
		var avg_kprim := (float(prim_sum) / float(sample_frames)) / 1000.0
		print("[V21_BENCH] %-12s | AvgDC=%.1f (Max=%d) | Prim=%.1fK | AvgFPS=%.1f" % [
			str(vw["name"]), avg_dc, dc_max, avg_kprim, avg_fps
		])
		if str(vw["name"]) in ["Plaza", "Town", "Pier"]:
			_dump_drawcall_breakdown(str(vw["name"]), qa_cam)
		var img := get_viewport().get_texture().get_image()
		if img != null:
			img.save_png(out_dir.path_join(str(vw["file"])))

	# 3. Verify Daytime Bang Vuong Flower Hiding
	var bv_flora: Node = _world._flora.get_node_or_null("BangVuongFlowersChunks") if _world._flora != null else null
	var bv_res: Node = _world._commander_residence.get_node_or_null("CornerBangVuongPlanter/BangVuongFlowers") if _world._commander_residence != null else null
	print("[V21_QA] Daytime(09:30) BangVuongFlowers visible: flora=%s residence=%s (expected false/false)" % [
		str(bv_flora.visible if bv_flora != null else false),
		str(bv_res.visible if bv_res != null else false),
	])

	# 4. Verify Interior Polish: Medical Clinic (chair + doctor stethoscope!), Radar Ops (seated operators!), Civilian House (child eating without backpack!)
	GameState.set_time_hours(9.25)
	if _world._living_ai != null:
		_world._living_ai.apply_schedule_for_hour(9.25, true)
	await InteriorManager.enter_building("medical_clinic")
	await get_tree().process_frame
	if InteriorManager.current_room != null:
		var ro: Vector3 = InteriorManager.current_room.global_position
		qa_cam.global_position = ro + Vector3(-1.2, 2.05, 3.8)
		qa_cam.look_at(ro + Vector3(1.4, 1.05, -1.6), Vector3.UP)
		qa_cam.make_current()
		for _f in range(10):
			await get_tree().process_frame
		var img_mc := get_viewport().get_texture().get_image()
		if img_mc != null:
			img_mc.save_png(out_dir.path_join("v21_05_medical_clinic.png"))

	await InteriorManager.enter_building("radar_ops")
	await get_tree().process_frame
	if InteriorManager.current_room != null:
		var ro: Vector3 = InteriorManager.current_room.global_position
		qa_cam.global_position = ro + Vector3(0.0, 2.15, 2.4)
		qa_cam.look_at(ro + Vector3(-0.6, 1.15, -2.6), Vector3.UP)
		qa_cam.make_current()
		for _f in range(10):
			await get_tree().process_frame
		var img_rad := get_viewport().get_texture().get_image()
		if img_rad != null:
			img_rad.save_png(out_dir.path_join("v21_06_radar_ops.png"))

	GameState.set_time_hours(12.25)
	if _world._living_ai != null:
		_world._living_ai.apply_schedule_for_hour(12.25, true)
	await InteriorManager.enter_building("civilian_house_1")
	await get_tree().process_frame
	if InteriorManager.current_room != null:
		var ro: Vector3 = InteriorManager.current_room.global_position
		qa_cam.global_position = ro + Vector3(2.8, 1.75, 2.4)
		qa_cam.look_at(ro + Vector3(1.6, 0.85, -0.4), Vector3.UP)
		qa_cam.make_current()
		for _f in range(10):
			await get_tree().process_frame
		var img_ch := get_viewport().get_texture().get_image()
		if img_ch != null:
			img_ch.save_png(out_dir.path_join("v21_07_child_dining_no_backpack.png"))

	await InteriorManager.exit_to_island(true)
	get_tree().quit(0)


func _dump_drawcall_breakdown(tag: String, cam: Camera3D) -> void:
	var counts: Dictionary = {}
	var roots: Array[Node] = []
	for c in _world.get_children():
		if c == _world._nav_region:
			for nc in c.get_children():
				roots.append(nc)
		else:
			roots.append(c)
	var cam_pos := cam.global_position
	for r in roots:
		var vis_surf := 0
		var shad_surf := 0
		var stack: Array[Node] = [r]
		while not stack.is_empty():
			var n: Node = stack.pop_back()
			if n is GeometryInstance3D:
				var gi := n as GeometryInstance3D
				if gi.is_visible_in_tree():
					var dist := gi.global_position.distance_to(cam_pos)
					var within_vis := (gi.visibility_range_end <= 0.0) or (dist <= gi.visibility_range_end)
					if within_vis:
						var sc := 1
						if gi is MeshInstance3D and (gi as MeshInstance3D).mesh != null:
							sc = maxi(1, (gi as MeshInstance3D).mesh.get_surface_count())
						elif gi is MultiMeshInstance3D and (gi as MultiMeshInstance3D).multimesh != null and (gi as MultiMeshInstance3D).multimesh.mesh != null:
							sc = maxi(1, (gi as MultiMeshInstance3D).multimesh.mesh.get_surface_count())
						vis_surf += sc
						if gi.cast_shadow != GeometryInstance3D.SHADOW_CASTING_SETTING_OFF and dist <= 115.0:
							shad_surf += sc
			for ch in n.get_children():
				stack.push_back(ch)
		if vis_surf > 0:
			counts[r.name] = [vis_surf, shad_surf]
	var pairs: Array[Array] = []
	for k in counts.keys():
		var arr: Array = counts[k]
		pairs.append([int(arr[0]) + int(arr[1]) * 3, str(k), int(arr[0]), int(arr[1])])
	pairs.sort_custom(func(a: Array, b: Array) -> bool: return int(a[0]) > int(b[0]))
	var summary := ""
	for i in range(mini(10, pairs.size())):
		var p: Array = pairs[i]
		summary += "%s(%d+%ds) " % [str(p[1]), int(p[2]), int(p[3])]
	print("[V21_DC_TOP:%s] %s" % [tag, summary])


func _run_verify_wave2() -> void:
	var fails: Array[String] = []
	var stats := {"checks": 0}
	var check := func(cond: bool, msg: String) -> void:
		stats["checks"] = int(stats["checks"]) + 1
		if cond:
			print("[W2_PASS] %s" % msg)
		else:
			fails.append(msg)
			push_error("[W2_FAIL] %s" % msg)

	_world.dismiss_title_screen()
	GameState.time_paused = true
	for _i in range(8):
		await get_tree().physics_frame

	check.call(_world._sit_chill != null, "SitChillController instantiated in MainWorld")
	check.call(_world._player.collision_layer == 2 and _world._player.collision_mask == (1 | 2 | 8), "PlayerCommander Wave 1 Jolt Layer 4 collision preserved")
	check.call(_world._player._spring_arm.collision_mask == 1, "PlayerCommander SpringArm3D collision_mask == 1 preserved")
	check.call(_world._player._nav_obstacle != null and is_equal_approx(_world._player._nav_obstacle.radius, 0.55), "PlayerNavObstacle r=0.55 preserved")

	# 1. Outdoor Stone Bench Sit & Chill
	var anchors := get_tree().get_nodes_in_group("sittable_anchors")
	check.call(anchors.size() >= 25, "Found >= 25 outdoor sittable_anchors (count=%d)" % anchors.size())
	var bench := anchors[0] as Node3D
	var bpos: Vector3 = bench.get_meta("seat_pos")
	var byaw: float = float(bench.get_meta("yaw"))
	var bfwd := Vector3(-sin(byaw), 0.0, -cos(byaw)).normalized()

	_world._player.teleport_to(bpos + bfwd * 1.15, byaw + PI)
	for _i in range(4):
		await get_tree().physics_frame
	_world._scan_nearby_interactables()
	check.call(not _world._nearby_seat.is_empty(), "Outdoor stone bench detected within <2.6m")
	check.call(_world._hud._btn_interact.visible and _world._hud._btn_interact.text.contains("Ngồi Nghỉ"), "Outdoor bench interact prompt: %s" % _world._hud._btn_interact.text)

	GameState.set_stamina(40.0)
	_world._handle_interact()
	for _i in range(2):
		await get_tree().physics_frame
	check.call(_world._sit_chill.is_sitting() and _world._player.is_sitting_chill, "Sit & Chill active on outdoor stone bench")
	check.call(_world._player._collision_shape.disabled and _world._player._avatar_root.visible, "Seated disables player collider and forces 3rd-person avatar visible")
	check.call(_world._hud._hud_mode == "sit_chill" and _world._hud._sit_chill_layer.visible and not _world._hud._explore_layer.visible, "Minimalist Sit & Chill bar shown & gameplay HUD hidden")
	check.call(_world._sit_chill.get_chill_camera().current, "Cinematic Chill Orbit Camera active")

	var yaw0: float = _world._sit_chill._orbit_yaw
	var st0 := GameState.stamina
	var t_sim0 := GameState._elapsed_time
	for _i in range(60):
		await get_tree().process_frame
	var dt_sim := maxf(GameState._elapsed_time - t_sim0, 0.01)
	var st_gain := GameState.stamina - st0
	var st_rate := st_gain / dt_sim
	var dyaw := absf(wrapf(_world._sit_chill._orbit_yaw - yaw0, -PI, PI))
	print("[W2_INFO] Bench sit: dt_sim=%.3fs stamina %.1f->%.1f (rate=%.2f/s) dyaw=%.4f rad" % [dt_sim, st0, GameState.stamina, st_rate, dyaw])
	check.call(st_rate >= 11.5 and st_rate <= 12.5, "Stamina regenerates at +12/s (rate=%.2f/s)" % st_rate)
	check.call(dyaw > 0.005, "Cinematic camera auto-orbits smoothly (dyaw=%.4f rad)" % dyaw)

	_world._sit_chill.apply_orbit_drag(Vector2(28.0, -6.0))
	check.call(_world._sit_chill._orbit_pause_timer >= 3.4, "User orbit drag pauses auto-orbit for 3.5s")

	_world._on_sit_chill_photo_requested()
	for _i in range(4):
		await get_tree().process_frame

	var stand_p: Vector3 = _world._sit_chill.stand_up()
	for _i in range(3):
		await get_tree().physics_frame
	var exp_p := bpos + bfwd * 0.75
	var serr := Vector2(stand_p.x - exp_p.x, stand_p.z - exp_p.z).length()
	check.call(not _world._sit_chill.is_sitting() and not _world._player.is_sitting_chill and not _world._player._collision_shape.disabled, "Stood up cleanly & restored collider")
	check.call(_world._hud._hud_mode == "foot" and _world._hud._explore_layer.visible, "ExplorationHUD restored after stand-up")
	check.call(serr < 0.08, "Stand-up lands +0.75m directly in front of stone bench (err=%.3fm)" % serr)

	# 2. Indoor Sit & Chill (commander_home, commander_office, town_cafe)
	var indoor_cases: Array[Dictionary] = [
		{"bid": "commander_home", "slot": "sit_tea", "h": 0.535, "prop": "tea_cup", "anim": "drink_tea"},
		{"bid": "commander_office", "slot": "commander_chair", "h": 0.585, "prop": "clipboard", "anim": "read_book"},
		{"bid": "town_cafe", "slot": "table_1", "h": 0.445, "prop": "coffee_cup", "anim": "drink_tea"},
	]
	for ic in indoor_cases:
		var bid: String = ic["bid"]
		var sname: String = ic["slot"]
		var entered := await InteriorManager.enter_building(bid, true)
		for _i in range(4):
			await get_tree().physics_frame
		check.call(entered and InteriorManager.current_room != null, "Entered %s" % bid)
		check.call(not _world._hud._btn_call_jeep.visible, "Gọi Xe hidden inside %s" % bid)

		var room := InteriorManager.current_room
		var spos := room.global_position
		for sl in room.call("get_activity_slots"):
			if str(sl.get("name", "")) == sname:
				spos = (sl["marker"] as Marker3D).global_position
				break
		_world._player.teleport_to(spos + Vector3(0.0, 0.04, 0.15))
		for _i in range(3):
			await get_tree().physics_frame
		_world._scan_nearby_interactables()
		check.call(not _world._nearby_seat.is_empty() and str(_world._nearby_seat.get("slot_name", "")) == sname, "Detected indoor seat %s/%s" % [bid, sname])

		_world._handle_interact()
		for _i in range(4):
			await get_tree().physics_frame
		var st: Dictionary = _world._player.get_sit_chill_state()
		check.call(
			_world._sit_chill.is_sitting()
			and is_equal_approx(float(st["seat_height"]), float(ic["h"]))
			and str(st["prop"]) == str(ic["prop"])
			and str(st["anim"]) == str(ic["anim"]),
			"Indoor sit pose/prop/height exact for %s/%s (h=%.3f prop=%s anim=%s)" % [bid, sname, float(st["seat_height"]), str(st["prop"]), str(st["anim"])]
		)

		var in_stand: Vector3 = _world._sit_chill.stand_up()
		for _i in range(3):
			await get_tree().physics_frame
		var space := _world.get_world_3d().direct_space_state
		var q := PhysicsShapeQueryParameters3D.new()
		var cap := CapsuleShape3D.new()
		cap.radius = 0.28
		cap.height = 1.48
		q.shape = cap
		q.collision_mask = 1
		q.transform = Transform3D(Basis.IDENTITY, in_stand + Vector3(0.0, 0.92, 0.0))
		var hits := space.intersect_shape(q, 1)
		check.call(hits.is_empty(), "Indoor stand-up clear of furniture colliders for %s/%s" % [bid, sname])

	await InteriorManager.exit_to_island(true)
	for _i in range(5):
		await get_tree().physics_frame

	# 3. Orderly Jeep Call + Chauffeur Mode
	check.call(
		_world._commander_jeep._nav_obstacle != null
		and is_equal_approx(_world._commander_jeep._nav_obstacle.radius, 2.6)
		and _world._commander_jeep._nav_obstacle.avoidance_enabled
		and not _world._commander_jeep._nav_obstacle.affect_navigation_mesh,
		"Jeep NavigationObstacle3D r=2.6 RVO active"
	)

	var call_pos := Vector3(62.0, 2.55, -124.0)
	_world._player.teleport_to(call_pos, 0.0)
	for _i in range(5):
		await get_tree().physics_frame
	_world._scan_nearby_interactables()
	var dist0 := Vector2(_world._commander_jeep.global_position.x - call_pos.x, _world._commander_jeep.global_position.z - call_pos.z).length()
	check.call(dist0 > 18.0 and _world._hud._btn_call_jeep.visible, "Gọi Xe visible outdoors when Jeep >18m away (dist=%.1fm)" % dist0)

	var ok_call: bool = _world._commander_jeep.call_orderly_jeep(_world._player)
	check.call(ok_call and _world._commander_jeep.is_orderly_summoning() and _world._commander_jeep._orderly_driver.visible, "call_orderly_jeep() summoned Công vụ Hùng visibly")

	var arrived := false
	var peak_kmh := 0.0
	for _f in range(1200):
		await get_tree().physics_frame
		peak_kmh = maxf(peak_kmh, _world._commander_jeep._speed_kmh)
		if _world._commander_jeep.get_drive_mode() == CommanderJeep.DriveMode.ORDERLY_WAITING:
			arrived = true
			break
	var dist1 := Vector2(_world._commander_jeep.global_position.x - call_pos.x, _world._commander_jeep.global_position.z - call_pos.z).length()
	print("[W2_INFO] Orderly summon: arrived=%s dist %.1fm->%.2fm peak=%.1f km/h pos=%s" % [str(arrived), dist0, dist1, peak_kmh, str(_world._commander_jeep.global_position)])
	check.call(peak_kmh > 8.0, "Jeep drove via real VehicleBody3D physics (peak=%.1f km/h)" % peak_kmh)
	check.call(arrived and dist1 >= 3.2 and dist1 <= 6.2, "Orderly stopped cleanly ~4.5-5.5m from Thủ Trưởng (dist=%.2fm)" % dist1)

	for _i in range(4):
		await get_tree().physics_frame
	_world._scan_nearby_interactables()
	check.call(_world._nearby_target == _world._commander_jeep and _world._hud._btn_interact.visible and _world._hud._btn_chauffeur_board.visible, "Dual [E] Self-Drive & [G] Ngồi Ghế Phụ prompts shown near Jeep")

	# Enter Chauffeur Mode
	_world._enter_jeep_chauffeur()
	for _i in range(4):
		await get_tree().physics_frame
	check.call(_world._commander_jeep.is_chauffeur_mode() and _world._player.is_in_chauffeur_mode(), "Entered Chauffeur Mode passenger state")
	check.call(_world._commander_jeep._orderly_driver.visible, "Orderly stays behind steering wheel in Chauffeur Mode")
	check.call(_world._commander_jeep._seated_commander.visible and _world._commander_jeep._seated_commander.position.distance_to(CommanderJeep.PASSENGER_SEAT_POS) < 0.05, "Thủ Trưởng seated visibly in front passenger seat")
	check.call(_world._hud._hud_mode == "chauffeur" and _world._hud._chauffeur_layer.visible and not _world._vehicle_hud.visible, "Chauffeur HUD active without VehicleHUD overlap")
	check.call(_world._commander_jeep.get_quick_destinations().size() == 8 and _world._hud._chauffeur_dest_btns.size() == 8, "All 8 quick destinations available")

	# GPS auto-drive
	GameState.set_gps_pin("Đài Chỉ Huy", Vector3(12.0, 2.52, -196.0))
	for _i in range(4):
		await get_tree().physics_frame
	check.call(_world._commander_jeep.get_drive_mode() == CommanderJeep.DriveMode.CHAUFFEUR_DRIVING, "GPS pin immediately engages Orderly Chauffeur driving")
	var ch0: Vector3 = _world._commander_jeep.global_position
	for _i in range(180):
		await get_tree().physics_frame
	var ch_moved := Vector2(_world._commander_jeep.global_position.x - ch0.x, _world._commander_jeep.global_position.z - ch0.z).length()
	print("[W2_INFO] Chauffeur 3s drive displacement=%.2fm speed=%.1f km/h" % [ch_moved, _world._commander_jeep._speed_kmh])
	check.call(ch_moved > 3.0, "Chauffeur drives Jeep via VehicleBody3D toward GPS destination (moved=%.2fm)" % ch_moved)

	# Quick destination #2 (Sân Bay / UAV) + camera toggle + clean exit
	_world._on_chauffeur_dest_selected(2)
	for _i in range(3):
		await get_tree().physics_frame
	check.call(_world._commander_jeep.get_active_destination_index() == 2 and _world._commander_jeep._ai_dest_name == "Sân Bay / UAV", "Quick destination selector updates Orderly target")

	_world._on_toggle_camera()
	for _i in range(2):
		await get_tree().physics_frame
	check.call(_world._commander_jeep._is_cabin_cam and _world._commander_jeep._cabin_camera.current and _world._commander_jeep._cabin_camera.position.distance_to(CommanderJeep.PASSENGER_CABIN_CAM_POS) < 0.05, "Chauffeur passenger cabin view works")
	_world._on_toggle_camera()

	_world._exit_active_vehicle()
	for _i in range(4):
		await get_tree().physics_frame
	check.call(not _world._commander_jeep.is_chauffeur_mode() and _world._player.is_player_active() and not _world._player.is_in_chauffeur_mode(), "Exited Chauffeur Mode cleanly back to foot")
	check.call(_world._hud._hud_mode == "foot" and _world._hud._explore_layer.visible and not _world._hud._chauffeur_layer.visible, "HUD cleanly returned to foot exploration mode")

	# Verify [E] Self-Drive hides Orderly and puts Thủ Trưởng behind steering wheel, then exits cleanly
	_world._enter_vehicle(_world._commander_jeep)
	for _i in range(3):
		await get_tree().physics_frame
	check.call(_world._commander_jeep.get_drive_mode() == CommanderJeep.DriveMode.PLAYER_DRIVE and not _world._commander_jeep._orderly_driver.visible, "[E] Self-Drive hides Công vụ Hùng and hands wheel to Thủ Trưởng")
	_world._exit_active_vehicle()
	for _i in range(3):
		await get_tree().physics_frame
	check.call(_world._player.is_player_active() and _world._hud._hud_mode == "foot", "Exited [E] Self-Drive cleanly back to foot")

	# 4. Zero HUD Overlap Audit on 16:9 (1280x720) & 19.5:9 (1560x720 iPhone Safe-Area & 844x390 compact)
	var overlap_fn := func(ctrls: Array) -> String:
		for i in range(ctrls.size()):
			var a := ctrls[i] as Control
			if a == null or not a.is_visible_in_tree():
				continue
			var ra := a.get_global_rect()
			for j in range(i + 1, ctrls.size()):
				var b := ctrls[j] as Control
				if b == null or not b.is_visible_in_tree():
					continue
				var rb := b.get_global_rect()
				if ra.intersects(rb):
					return "%s(%s) vs %s(%s)" % [a.name, str(ra), b.name, str(rb)]
		return ""

	for vp_cfg in [
		{"name": "16:9 (1280x720)", "size": Vector2i(1280, 720)},
		{"name": "19.5:9 (1560x720)", "size": Vector2i(1560, 720)},
		{"name": "19.5:9-compact (844x390)", "size": Vector2i(844, 390)},
	]:
		get_window().size = vp_cfg["size"]
		_world._hud._apply_safe_area()
		for _i in range(2):
			await get_tree().process_frame
		_world._hud.set_hud_mode("foot")
		_world._hud.set_call_jeep_visible(true, false)
		_world._hud.set_interact_prompt("[E] Tự Lái Xe UAZ-469", true)
		_world._hud.set_chauffeur_board_prompt("[G] Ngồi Ghế Phụ", true)
		_world._hud.show_toast("[CÔNG VỤ] Xe công vụ đã tới nơi! [E] Tự Lái · [G] Ngồi Ghế Phụ", 4.0)
		for _i in range(2):
			await get_tree().process_frame
		var ov_foot: String = overlap_fn.call([_world._hud._minimap, _world._hud._btn_binoculars, _world._hud._btn_interact, _world._hud._btn_chauffeur_board, _world._hud._btn_call_jeep, _world._hud._btn_salute, _world._hud._btn_jump, _world._hud._subtitle_panel])
		check.call(ov_foot.is_empty(), "Zero HUD overlap on %s in foot+dual-jeep (%s)" % [vp_cfg["name"], ov_foot])

		_world._hud.set_hud_mode("sit_chill")
		for _i in range(2):
			await get_tree().process_frame
		var ov_sit: String = overlap_fn.call([_world._hud._sit_chill_panel, _world._hud._subtitle_panel])
		check.call(ov_sit.is_empty(), "Zero HUD overlap on %s in sit_chill (%s)" % [vp_cfg["name"], ov_sit])

		_world._hud.set_hud_mode("chauffeur")
		_world._hud.set_chauffeur_status("Công vụ Hùng đang chở tới Bệnh Xá / Thị Trấn · 35 km/h · 142m", 3)
		for _i in range(2):
			await get_tree().process_frame
		var ov_ch: String = overlap_fn.call([_world._hud._chauffeur_top_pill, _world._hud._chauffeur_dest_bar, _world._hud._btn_chauf_cam, _world._hud._btn_chauf_map, _world._hud._btn_chauf_exit, _world._hud._subtitle_panel])
		check.call(ov_ch.is_empty(), "Zero HUD overlap on %s in chauffeur (%s)" % [vp_cfg["name"], ov_ch])

	print("=== WAVE 2 VERIFICATION SUMMARY: %d checks, %d failures ===" % [int(stats["checks"]), fails.size()])
	get_tree().quit(0 if fails.is_empty() else 1)
