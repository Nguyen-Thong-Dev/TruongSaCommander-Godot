extends Node3D

## Wave 3 Main World Orchestrator:
## - Syncs single DirectionalLight3D, Atmospheric Sky Shader & Fog with 24h GameState
## - Builds hardware ArrayOccluder3D from all Wave 1 + Wave 2 + Wave 3 buildings (incl. CommanderResidence)
## - Manages lightweight camera-attached Rain/Storm GPU particles (0 cost when calm or indoors)
## - Streams all 20 walkable building interiors via InteriorManager (single MultiMesh threshold markers, 0 dynamic lights)
## - Unifies [E] boarding/exiting across 4 vehicles, S-400/Bastion-P stations, 20 exterior doors & room interactables
## - Offline NavMesh baker (-- --bake-navmesh) verifying all 8 routes incl. Commander Residence Door

const PROXIMITY_SCAN_INTERVAL: float = 0.12
const TP_JEEP_POS := Vector3(104.0, 2.7, -135.0)
const TP_JEEP_YAW: float = -1.55
const TP_HELI_POS := Vector3(121.0, 2.75, -260.0)
const TP_HELI_YAW: float = -0.82
const TP_HOME_POS := Vector3(112.0, 2.65, -125.2)
const TP_HOME_YAW: float = -PI * 0.5
const TP_OFFICE_POS := Vector3(14.0, 2.65, -206.6)
const TP_OFFICE_YAW: float = 0.0

@onready var _world_env: WorldEnvironment = $WorldEnvironment
@onready var _sun_light: DirectionalLight3D = $SunLight
@onready var _ocean_mesh: Node3D = $OceanMesh
@onready var _nav_region: NavigationRegion3D = $IslandNavRegion
@onready var _island: TruongSaIsland = $IslandNavRegion/TruongSaIsland
@onready var _naval_dockyard: NavalDockyard = $IslandNavRegion/NavalDockyard
@onready var _mainland_port: MainlandPort = $IslandNavRegion/MainlandPort
@onready var _fishing_town: FishingLockAndTown = $IslandNavRegion/FishingLockAndTown
@onready var _marine_base: MarineBaseAndDefense = $IslandNavRegion/MarineBaseAndDefense
@onready var _commander_residence: CommanderResidence = $IslandNavRegion/CommanderResidence
@onready var _dk1_platform: DK1Platform = $DK1Platform
@onready var _commander_jeep: CommanderJeep = $CommanderJeep
@onready var _island_traffic: Node3D = $IslandTraffic
@onready var _cq_boat: CQBoat = $CQBoat
@onready var _ssn189: SSN189Submarine = $SSN189Submarine
@onready var _surface_fleet: SurfaceFleet = $SurfaceFleet
@onready var _casa212: Node3D = $Casa212Aviation
@onready var _helicopter: HelicopterEC225 = $HelicopterEC225
@onready var _flora: Node3D = $FloraMultiMesh
@onready var _occluder_inst: OccluderInstance3D = $IslandOccluder
@onready var _interior_stage: Node3D = $InteriorStage
@onready var _living_ai: LivingIslandAI = $LivingIslandAI
@onready var _player: PlayerCommander = $Player
@onready var _hud: TouchHUD = $TouchHUD

var _sky_mat: ShaderMaterial = null
var _rain_particles: GPUParticles3D = null
var _door_markers_mm: MultiMeshInstance3D = null

# Wave 2 + Wave 3 + Wave 4 unified vehicle / station / door / room / NPC interaction state
var _active_vehicle: Node = null
var _nearby_target: Node = null
var _nearby_npc: IslandNPC = null
var _nearby_door: Dictionary = {}
var _nearby_room_interactable: Dictionary = {}
var _last_prompt_text: String = ""
var _last_prompt_visible: bool = false
var _scan_timer: float = 0.0
var _touch_move_cache: Vector2 = Vector2.ZERO
var _interactable_vehicles: Array[Node] = []
var _interactable_stations: Array[Node] = []


func _ready() -> void:
	if _world_env != null and _world_env.environment != null and _world_env.environment.sky != null:
		_sky_mat = _world_env.environment.sky.sky_material as ShaderMaterial

	_build_hardware_occluder()
	_build_exterior_door_markers()
	_register_interior_context()
	_setup_rain_particles()
	_cache_interactables()
	_connect_hud_and_player()
	_connect_wave2_announcements()
	_sync_commander_order_labels()
	_sync_atmosphere()

	if OS.get_cmdline_user_args().has("--bake-navmesh"):
		call_deferred("_run_offline_navmesh_bake")


func _register_interior_context() -> void:
	var exterior_nodes: Array[Node3D] = [
		_ocean_mesh,
		_nav_region,
		_dk1_platform,
		_commander_jeep,
		_island_traffic,
		_cq_boat,
		_ssn189,
		_surface_fleet,
		_casa212,
		_helicopter,
		_flora,
		_occluder_inst,
		_door_markers_mm,
	]
	InteriorManager.register_world_context(
		self,
		_player,
		exterior_nodes,
		_world_env,
		_sun_light,
		_interior_stage
	)
	if not InteriorManager.interior_entered.is_connected(_on_interior_entered):
		InteriorManager.interior_entered.connect(_on_interior_entered)
	if not InteriorManager.interior_exited.is_connected(_on_interior_exited):
		InteriorManager.interior_exited.connect(_on_interior_exited)


func _build_exterior_door_markers() -> void:
	var doors := InteriorManager.get_exterior_doors()
	if doors.is_empty():
		return
	var plate_mesh := BoxMesh.new()
	plate_mesh.size = Vector3(1.90, 0.08, 0.95)
	var plate_mat := StandardMaterial3D.new()
	plate_mat.albedo_color = Color(0.95, 0.78, 0.28)
	plate_mat.roughness = 0.34
	plate_mat.metallic = 0.42
	plate_mat.emission_enabled = true
	plate_mat.emission = Color(1.0, 0.80, 0.26)
	plate_mat.emission_energy_multiplier = 1.65
	plate_mesh.material = plate_mat

	var xforms: Array[Transform3D] = []
	for door in doors:
		var dpos: Vector3 = door["door_pos"]
		var dyaw: float = float(door.get("return_yaw", 0.0))
		xforms.append(Transform3D(Basis(Vector3.UP, dyaw), dpos + Vector3(0.0, 0.015, 0.0)))

	_door_markers_mm = WorldBuilderUtils.create_multimesh(
		self,
		"DoorThresholdMarkers",
		plate_mesh,
		xforms,
		false,
		150.0
	)


func _on_interior_entered(_building_id: String, _room_node: Node3D, _slots: Array) -> void:
	_nearby_target = null
	_nearby_npc = null
	_nearby_door = {}
	_nearby_room_interactable = {}
	_last_prompt_visible = false
	_last_prompt_text = ""
	_hud.set_interact_prompt("", false)
	_hud.set_interior_mode(true)
	_update_rain_particles()
	_scan_timer = PROXIMITY_SCAN_INTERVAL
	_scan_nearby_interactables()


func _on_interior_exited(_building_id: String) -> void:
	_nearby_target = null
	_nearby_npc = null
	_nearby_door = {}
	_nearby_room_interactable = {}
	_last_prompt_visible = false
	_last_prompt_text = ""
	_hud.set_interact_prompt("", false)
	_hud.set_interior_mode(false)
	_sync_atmosphere()
	_update_rain_particles()
	_scan_timer = PROXIMITY_SCAN_INTERVAL
	_scan_nearby_interactables()


func _cache_interactables() -> void:
	_interactable_vehicles.clear()
	_interactable_stations.clear()
	var tree := get_tree()
	if tree == null:
		return
	for v in tree.get_nodes_in_group("interactable_vehicles"):
		if is_instance_valid(v):
			_interactable_vehicles.append(v)
	for s in tree.get_nodes_in_group("interactable_stations"):
		if is_instance_valid(s):
			_interactable_stations.append(s)


func _run_offline_navmesh_bake() -> void:
	await get_tree().process_frame
	await get_tree().physics_frame

	var nav_mesh := NavigationMesh.new()
	nav_mesh.geometry_parsed_geometry_type = NavigationMesh.PARSED_GEOMETRY_STATIC_COLLIDERS
	nav_mesh.geometry_collision_mask = 1
	nav_mesh.geometry_source_geometry_mode = NavigationMesh.SOURCE_GEOMETRY_ROOT_NODE_CHILDREN
	nav_mesh.cell_size = 0.55
	nav_mesh.cell_height = 0.25
	nav_mesh.agent_height = 2.0
	nav_mesh.agent_radius = 0.55
	nav_mesh.agent_max_climb = 0.5
	nav_mesh.agent_max_slope = 36.0
	nav_mesh.filter_baking_aabb = AABB(Vector3(-340.0, 0.35, -435.0), Vector3(680.0, 12.0, 465.0))

	var src_data := NavigationMeshSourceGeometryData3D.new()
	NavigationServer3D.parse_source_geometry_data(nav_mesh, src_data, _nav_region)
	NavigationServer3D.bake_from_source_geometry_data(nav_mesh, src_data)

	var poly_count := nav_mesh.get_polygon_count()
	var vert_count := nav_mesh.get_vertices().size()
	print("[NavBake] Baked Truong Sa NavMesh: polygons=%d, vertices=%d" % [poly_count, vert_count])
	if poly_count < 100:
		push_error("[NavBake] Unexpectedly low polygon count: %d" % poly_count)
		get_tree().quit(1)
		return

	var save_path := "res://scenes/world/truong_sa_navmesh.tres"
	var err := ResourceSaver.save(nav_mesh, save_path)
	if err != OK:
		push_error("[NavBake] Save failed: %d" % err)
		get_tree().quit(1)
		return
	print("[NavBake] Saved -> %s" % save_path)

	_nav_region.navigation_mesh = nav_mesh
	var nav_map := _nav_region.get_navigation_map()
	NavigationServer3D.map_force_update(nav_map)
	for _i in range(4):
		await get_tree().physics_frame
	var routes: Array[Array] = [
		["Naval Pier -> Sovereignty Plaza", Vector3(60, 2.85, -2), Vector3(0, 2.47, -126)],
		["Plaza -> Medical Clinic", Vector3(0, 2.47, -148), Vector3(-135, 2.44, -168)],
		["Plaza -> 1.05km Jogging Track", Vector3(0, 2.47, -195), Vector3(0, 2.495, -249.5)],
		["Plaza -> Mainland Port Terminal", Vector3(-16, 2.47, -112), Vector3(-56, 2.85, -36)],
		["Town Road -> Fishing Lock Quay", Vector3(-186, 2.44, -146), Vector3(-186, 2.65, -124)],
		["Plaza -> HQ East Wing Office", Vector3(0, 2.52, -180), Vector3(14.0, 2.52, -206.6)],
		["Plaza -> Brigade 147 Barracks", Vector3(40, 2.52, -196), Vector3(196, 2.48, -214)],
		["Plaza -> Commander Residence Door", Vector3(45, 2.52, -125), Vector3(113.2, 2.40, -125.2)],
	]

	var all_ok := true
	for r in routes:
		var label: String = r[0]
		var p_start: Vector3 = r[1]
		var p_end: Vector3 = r[2]
		var path := NavigationServer3D.map_get_path(nav_map, p_start, p_end, true)
		var end_err := path[path.size() - 1].distance_to(p_end) if path.size() > 0 else 9999.0
		print("  Route %-36s | pts=%3d | end_dist=%.2fm" % [label, path.size(), end_err])
		if path.size() < 2 or end_err > 5.0:
			push_error("[NavBake] Disconnected route: %s" % label)
			all_ok = false

	# Verify CommanderResidence door walkway (113.2, 2.40, -125.2) is cleanly on NavMesh
	var res_door_return := Vector3(113.2, 2.40, -125.2)
	var closest_res := NavigationServer3D.map_get_closest_point(nav_map, res_door_return)
	var res_nav_err := Vector2(closest_res.x - res_door_return.x, closest_res.z - res_door_return.z).length()
	var res_ok := res_nav_err < 1.5
	print("  Commander Residence Door (113.2,-125.2)| nav_err=%.2fm | status=%s" % [res_nav_err, "WALKABLE" if res_ok else "DISCONNECTED"])
	if not res_ok:
		push_error("[NavBake] Commander Residence Door return point off NavMesh (err=%.2fm)!" % res_nav_err)
		all_ok = false

	get_tree().quit(0 if all_ok else 1)


func _unhandled_key_input(event: InputEvent) -> void:
	if event is InputEventKey and event.pressed and not event.echo:
		if event.keycode == KEY_E:
			_handle_interact()
			get_viewport().set_input_as_handled()


func _process(delta: float) -> void:
	_sync_atmosphere()
	_update_rain_particles()

	if _active_vehicle == null:
		_scan_timer += delta
		if _scan_timer >= PROXIMITY_SCAN_INTERVAL:
			_scan_timer = 0.0
			_scan_nearby_interactables()


func _connect_hud_and_player() -> void:
	_hud.bind_player(_player)
	_hud.set_camera_mode_label(_player.is_third_person)
	_player.camera_mode_changed.connect(_hud.set_camera_mode_label)
	_player.commander_saluted.connect(_on_commander_saluted)

	_hud.move_changed.connect(_on_hud_move_changed)
	_hud.look_dragged.connect(_on_hud_look_dragged)
	_hud.jump_pressed.connect(_on_hud_jump_pressed)
	_hud.salute_pressed.connect(_on_hud_salute_pressed)
	_hud.reset_pier_pressed.connect(_on_reset_pier_pressed)
	_hud.camera_toggle_pressed.connect(_on_toggle_camera)
	_hud.time_advance_pressed.connect(func() -> void: GameState.advance_time_hours(2.0))
	_hud.weather_cycle_pressed.connect(func() -> void: GameState.cycle_weather())

	_hud.interact_pressed.connect(_handle_interact)
	_hud.vehicle_action_pressed.connect(_on_vehicle_action_pressed)
	_hud.commander_order_pressed.connect(_on_commander_order_pressed)
	_hud.orders_menu_opened.connect(_sync_commander_order_labels)


func _on_commander_saluted(_world_pos: Vector3) -> void:
	_hud.show_toast("Đảo Trưởng chào điều lệnh! Quân dân xung quanh nghiêm chào đáp lễ.", 3.2)


func _on_hud_salute_pressed() -> void:
	if _active_vehicle == null and _player != null:
		_player.trigger_salute()


func _connect_wave2_announcements() -> void:
	if _commander_jeep != null:
		_commander_jeep.horn_honked.connect(_on_jeep_horn_honked)
	if _cq_boat != null:
		_cq_boat.boat_announcement.connect(_hud.show_toast)
	if _ssn189 != null:
		_ssn189.submarine_announcement.connect(_on_ssn_announcement)
	if _surface_fleet != null:
		_surface_fleet.hq561_announcement.connect(_hud.show_toast)
		_surface_fleet.fleet_announcement.connect(_on_fleet_announcement)
	if _marine_base != null:
		_marine_base.combat_alert_changed.connect(_on_combat_alert_changed)
	if _helicopter != null:
		_helicopter.flight_announcement.connect(_hud.show_toast)
		_helicopter.flight_completed.connect(_on_heli_flight_completed)


func _on_jeep_horn_honked(_world_pos: Vector3, _radius: float) -> void:
	_hud.show_toast("Xe Chỉ Huy UAZ-469: Bíp còi hiệu lệnh (phạm vi 15m)!")


func _on_ssn_announcement(msg: String) -> void:
	_hud.show_toast(msg)
	_sync_commander_order_labels()


func _on_fleet_announcement(msg: String) -> void:
	_hud.show_toast(msg)
	_sync_commander_order_labels()


func _on_combat_alert_changed(active: bool, source_name: String) -> void:
	if _living_ai != null:
		_living_ai.set_combat_alert_active(active)
	if active:
		_hud.show_toast("BÁO ĐỘNG SSCĐ (%s): Nâng bệ phóng S-400 & Bastion-P 90°!" % source_name)
	else:
		_hud.show_toast("Kết thúc báo động SSCĐ · Các trận địa trở về trạng thái trực ban.")


func _on_heli_flight_completed(_pad_name: String) -> void:
	if _active_vehicle == _helicopter and _helicopter != null:
		_hud.set_vehicle_actions(_helicopter.get_action_buttons())


func _sync_commander_order_labels() -> void:
	var ssn_on := _ssn189 != null and _ssn189.is_autopilot_active()
	var hq377_on := _surface_fleet != null and _surface_fleet.is_hq377_on_patrol()
	_hud.set_commander_order_labels(ssn_on, hq377_on)


func _scan_nearby_interactables() -> void:
	if _player == null or not is_instance_valid(_player):
		return
	var player_pos := _player.global_position
	_nearby_target = null
	_nearby_npc = null
	_nearby_door = {}
	_nearby_room_interactable = {}

	# Case A: Inside a walkable building interior -> scan room interactables & indoor NPCs
	if InteriorManager.is_inside_interior:
		var best_item: Dictionary = {}
		var best_d2: float = INF
		var room := InteriorManager.current_room
		if room != null and is_instance_valid(room) and room.has_method("get_interactables"):
			var items: Array = room.call("get_interactables")
			for i in range(items.size()):
				var entry: Dictionary = items[i]
				var anchor := entry.get("node") as Node3D
				if anchor == null or not is_instance_valid(anchor):
					continue
				var rad: float = float(entry.get("radius", 2.4))
				var apos := anchor.global_position
				if absf(player_pos.y - apos.y) > 2.5:
					continue
				var dx := player_pos.x - apos.x
				var dz := player_pos.z - apos.z
				var d2 := dx * dx + dz * dz
				if d2 <= rad * rad and d2 < best_d2:
					best_d2 = d2
					best_item = entry

		if _living_ai != null:
			var near_npc := _living_ai.find_nearest_talkable_npc(player_pos, 3.0)
			if near_npc != null:
				var nd2 := player_pos.distance_squared_to(near_npc.global_position)
				if nd2 < best_d2:
					best_item = {}
					_nearby_npc = near_npc

		_nearby_room_interactable = best_item
		var show_room_btn := (_nearby_npc != null) or (not _nearby_room_interactable.is_empty())
		var room_prompt := ""
		if _nearby_npc != null:
			room_prompt = _nearby_npc.get_interact_prompt()
		elif not _nearby_room_interactable.is_empty():
			room_prompt = str(_nearby_room_interactable.get("prompt", ""))
		if show_room_btn != _last_prompt_visible or room_prompt != _last_prompt_text:
			_last_prompt_visible = show_room_btn
			_last_prompt_text = room_prompt
			_hud.set_interact_prompt(room_prompt, show_room_btn)
		return

	# Case B: Outdoors on foot -> scan vehicles, defense stations, 20 exterior doors & living NPCs
	var best_node: Node = null
	var best_dist_sq: float = INF

	for i in range(_interactable_vehicles.size()):
		var v := _interactable_vehicles[i]
		if v == null or not is_instance_valid(v):
			continue
		var vpos: Vector3 = v.call("get_interact_world_pos")
		var rad: float = float(v.call("get_interact_radius"))
		var d2 := player_pos.distance_squared_to(vpos)
		if d2 <= rad * rad and d2 < best_dist_sq:
			best_dist_sq = d2
			best_node = v

	for i in range(_interactable_stations.size()):
		var s := _interactable_stations[i]
		if s == null or not is_instance_valid(s):
			continue
		var spos: Vector3 = s.call("get_interact_world_pos")
		var rad: float = float(s.call("get_interact_radius"))
		var d2 := player_pos.distance_squared_to(spos)
		if d2 <= rad * rad and d2 < best_dist_sq:
			best_dist_sq = d2
			best_node = s

	var near_door := InteriorManager.find_nearest_door(player_pos)
	if not near_door.is_empty():
		var dpos: Vector3 = near_door["door_pos"]
		var door_d2 := player_pos.distance_squared_to(dpos)
		if door_d2 < best_dist_sq:
			best_dist_sq = door_d2
			best_node = null
			_nearby_door = near_door

	if _living_ai != null:
		var near_npc := _living_ai.find_nearest_talkable_npc(player_pos, 3.2)
		if near_npc != null:
			var npc_d2 := player_pos.distance_squared_to(near_npc.global_position)
			if npc_d2 < best_dist_sq:
				best_dist_sq = npc_d2
				best_node = null
				_nearby_door = {}
				_nearby_npc = near_npc

	_nearby_target = best_node
	var show_btn := (_nearby_npc != null) or (_nearby_target != null) or (not _nearby_door.is_empty())
	var prompt := ""
	if _nearby_npc != null:
		prompt = _nearby_npc.get_interact_prompt()
	elif not _nearby_door.is_empty():
		prompt = str(_nearby_door.get("prompt", ""))
	elif _nearby_target != null:
		prompt = str(_nearby_target.call("get_interact_prompt"))
	if show_btn != _last_prompt_visible or prompt != _last_prompt_text:
		_last_prompt_visible = show_btn
		_last_prompt_text = prompt
		_hud.set_interact_prompt(prompt, show_btn)


func _handle_interact() -> void:
	if InteriorManager.is_transitioning or _hud.is_modal_open():
		return

	# 1. Currently inside a controllable vehicle -> disembark cleanly
	if _active_vehicle != null and is_instance_valid(_active_vehicle):
		_exit_active_vehicle()
		return

	# Refresh proximity immediately so [E] always responds crisply on first frame inside radius
	_scan_nearby_interactables()

	# 1b. Talking to a nearby NPC (works seamlessly both indoors & outdoors!)
	if _nearby_npc != null and is_instance_valid(_nearby_npc):
		var reply := _nearby_npc.interact_with_commander(_player.global_position)
		_hud.show_toast(reply, 5.2)
		return

	# 2. Inside a walkable interior room -> trigger room interactable
	if InteriorManager.is_inside_interior:
		if _nearby_room_interactable.is_empty():
			return
		var room := InteriorManager.current_room
		if room == null or not is_instance_valid(room) or not room.has_method("trigger_room_interact"):
			return
		var action_id: String = str(_nearby_room_interactable.get("id", ""))
		if action_id.is_empty():
			return
		var res: Dictionary = room.call("trigger_room_interact", action_id)
		_process_room_interact_result(res, action_id)
		return

	# 3. Outdoors near one of the 20 enterable exterior doors -> enter building interior
	if not _nearby_door.is_empty():
		var door_id: String = str(_nearby_door.get("id", ""))
		if not door_id.is_empty():
			InteriorManager.enter_building(door_id)
		return

	if _nearby_target == null or not is_instance_valid(_nearby_target):
		return

	# 4. On foot near an interactable vehicle -> board vehicle
	if _nearby_target.is_in_group("interactable_vehicles"):
		_enter_vehicle(_nearby_target)
		return

	# 5. On foot near an interactable defense station (S-400 / Bastion-P) -> trigger inspection / combat alert
	if _nearby_target.is_in_group("interactable_stations"):
		var msg: String = str(_nearby_target.call("trigger_interact"))
		_hud.show_toast(msg)
		_scan_nearby_interactables()


func _process_room_interact_result(res: Dictionary, action_id: String = "") -> void:
	if res.is_empty():
		return
	var stamina_delta: float = float(res.get("stamina_delta", 0.0))
	if absf(stamina_delta) > 0.001:
		GameState.add_stamina(stamina_delta)
		if _player != null and (action_id.contains("tea") or action_id.contains("cafe") or action_id.contains("meal") or action_id.contains("cook")):
			_player.start_sit_tea(3.6)

	var buff_name: String = str(res.get("buff_name", ""))
	if not buff_name.is_empty():
		GameState.apply_buff(buff_name, 120.0)

	var toast_msg: String = str(res.get("toast", ""))
	if not toast_msg.is_empty():
		_hud.show_toast(toast_msg)

	var portal_target: String = str(res.get("portal_target", ""))
	if portal_target == "exit_to_island":
		InteriorManager.exit_to_island()
		return
	elif not portal_target.is_empty():
		InteriorManager.transfer_to_interior(portal_target)
		return

	var modal_id: String = str(res.get("modal", ""))
	if not modal_id.is_empty():
		if modal_id == "radar_scan":
			GameState.trigger_radar_long_scan(45.0)
		_hud.open_modal(modal_id, _build_ops_modal_context())


func _build_ops_modal_context() -> Dictionary:
	return {
		"ssn_patrol": _ssn189 != null and _ssn189.is_autopilot_active(),
		"hq377_patrol": _surface_fleet != null and _surface_fleet.is_hq377_on_patrol(),
		"combat_alert": _marine_base != null and _marine_base.is_combat_alert_active(),
	}


func _enter_vehicle(vehicle: Node) -> void:
	_touch_move_cache = Vector2.ZERO
	_active_vehicle = vehicle
	_nearby_target = null
	_player.set_player_active(false)
	_active_vehicle.call("enter_vehicle", _player)
	_hud.set_active_vehicle(_active_vehicle)
	var actions: Array[Dictionary] = _active_vehicle.call("get_action_buttons")
	_hud.set_vehicle_actions(actions)
	_last_prompt_visible = true
	_last_prompt_text = "Xuống [E]"
	_hud.set_interact_prompt(_last_prompt_text, true)


func _exit_active_vehicle() -> void:
	if _active_vehicle == null or not is_instance_valid(_active_vehicle):
		_active_vehicle = null
		return
	_touch_move_cache = Vector2.ZERO
	var exit_pos: Vector3 = _active_vehicle.call("exit_vehicle")
	exit_pos = _sanitize_disembark_pos(exit_pos)
	_active_vehicle = null
	_player.global_position = exit_pos
	_player.set_player_active(true)
	_hud.set_active_vehicle(null)
	_hud.clear_vehicle_actions()
	_hud.set_camera_mode_label(_player.is_third_person)
	_last_prompt_visible = false
	_last_prompt_text = ""
	_hud.set_interact_prompt("", false)
	_scan_timer = PROXIMITY_SCAN_INTERVAL
	_scan_nearby_interactables()


func _sanitize_disembark_pos(pos: Vector3) -> Vector3:
	# Guard against DK1 working deck cabin volume (world x[1545.7,1559.3], y[12.0,16.7], z[1306.8,1318.2])
	if pos.x >= 1545.5 and pos.x <= 1559.5 and pos.y >= 11.8 and pos.y <= 16.8 and pos.z >= 1306.5 and pos.z <= 1318.5:
		return Vector3(1563.5, 12.25, 1322.5)
	return pos


func _on_hud_move_changed(move_vec: Vector2) -> void:
	_touch_move_cache = move_vec
	if _active_vehicle != null and is_instance_valid(_active_vehicle):
		_active_vehicle.call("set_touch_input", _touch_move_cache, Vector2.ZERO)
	else:
		_player.set_virtual_move(_touch_move_cache)


func _on_hud_look_dragged(delta_px: Vector2) -> void:
	if _active_vehicle != null and is_instance_valid(_active_vehicle):
		_active_vehicle.call("set_touch_input", _touch_move_cache, delta_px)
	else:
		_player.apply_look_delta(delta_px)


func _on_hud_jump_pressed() -> void:
	if _active_vehicle == null:
		_player.request_jump()


func _on_reset_pier_pressed() -> void:
	if InteriorManager.is_transitioning:
		return
	if InteriorManager.is_inside_interior:
		await InteriorManager.exit_to_island(true)
	if _active_vehicle != null:
		_exit_active_vehicle()
	_player.reset_to_pier()
	_scan_nearby_interactables()


func _on_toggle_camera() -> void:
	if _active_vehicle != null and is_instance_valid(_active_vehicle):
		var cam_action := "periscope" if _active_vehicle == _ssn189 else "cam"
		_active_vehicle.call("trigger_action", cam_action)
		var actions: Array[Dictionary] = _active_vehicle.call("get_action_buttons")
		_hud.set_vehicle_actions(actions)
		return
	var is_tpp := _player.toggle_camera_mode()
	_hud.set_camera_mode_label(is_tpp)


func _on_vehicle_action_pressed(action_id: String) -> void:
	if _active_vehicle == null or not is_instance_valid(_active_vehicle):
		return
	_active_vehicle.call("trigger_action", action_id)
	var actions: Array[Dictionary] = _active_vehicle.call("get_action_buttons")
	_hud.set_vehicle_actions(actions)


func _on_commander_order_pressed(order_id: String) -> void:
	match order_id:
		"cmd_ssn_patrol":
			if _ssn189 != null:
				if _ssn189.is_autopilot_active():
					_ssn189.recall_to_berth()
				else:
					_ssn189.start_autopilot_patrol()
				_sync_commander_order_labels()
		"cmd_hq377_dk1":
			if _surface_fleet != null:
				if _surface_fleet.is_hq377_on_patrol():
					_surface_fleet.recall_hq377_to_dockyard()
				else:
					_surface_fleet.dispatch_hq377_dk1_patrol()
				_sync_commander_order_labels()
		"cmd_alert":
			if _marine_base != null:
				_marine_base.trigger_combat_alert(38.0, "Lệnh Đảo Trưởng")
		"cmd_radar_scan":
			GameState.trigger_radar_long_scan(45.0)
			_hud.show_toast("Quét Radar Tầm Xa 360° (45s): Đã khóa toàn bộ mục tiêu biển & không phận Trường Sa!")
		"cmd_tp_jeep":
			if InteriorManager.is_transitioning:
				return
			if InteriorManager.is_inside_interior:
				await InteriorManager.exit_to_island(true)
			if _active_vehicle != null:
				_exit_active_vehicle()
			_player.teleport_to(TP_JEEP_POS, TP_JEEP_YAW)
			_hud.show_toast("Đã di chuyển tới Xe Chỉ Huy UAZ-469 (104, -135)!")
			_scan_nearby_interactables()
		"cmd_tp_heli":
			if InteriorManager.is_transitioning:
				return
			if InteriorManager.is_inside_interior:
				await InteriorManager.exit_to_island(true)
			if _active_vehicle != null:
				_exit_active_vehicle()
			_player.teleport_to(TP_HELI_POS, TP_HELI_YAW)
			_hud.show_toast("Đã di chuyển tới Sân đỗ Trực thăng EC-225 (121, -260)!")
			_scan_nearby_interactables()
		"cmd_tp_home":
			if InteriorManager.is_transitioning:
				return
			if InteriorManager.is_inside_interior:
				await InteriorManager.exit_to_island(true)
			if _active_vehicle != null:
				_exit_active_vehicle()
			_player.teleport_to(TP_HOME_POS, TP_HOME_YAW)
			_hud.show_toast("Đã di chuyển tới Nhà Ở Riêng Đảo Trưởng (112, -125)!")
			_scan_nearby_interactables()
		"cmd_tp_office":
			if InteriorManager.is_transitioning:
				return
			if InteriorManager.is_inside_interior:
				await InteriorManager.exit_to_island(true)
			if _active_vehicle != null:
				_exit_active_vehicle()
			_player.teleport_to(TP_OFFICE_POS, TP_OFFICE_YAW)
			_hud.show_toast("Đã di chuyển tới Phòng Làm Việc Đảo Trưởng — Đài Chỉ Huy Cánh Đông!")
			_scan_nearby_interactables()


func _sync_atmosphere() -> void:
	if InteriorManager.is_inside_interior:
		return
	# 1. Single DirectionalLight3D tracks Sun by day, Moon by night (Rule #1)
	if _sun_light != null:
		var dir := GameState.active_light_direction
		if dir.length_squared() > 0.001:
			var up_ref := Vector3.FORWARD if absf(dir.y) > 0.97 else Vector3.UP
			_sun_light.basis = Basis.looking_at(-dir, up_ref)
		_sun_light.light_color = GameState.light_color
		_sun_light.light_energy = GameState.light_energy

	# 2. Native Godot 4 Atmospheric Sky Shader uniforms (Rayleigh/Mie + Moon + Stars + Clouds)
	if _sky_mat != null:
		_sky_mat.set_shader_parameter("u_sun_dir", GameState.sun_direction)
		_sky_mat.set_shader_parameter("u_moon_dir", GameState.moon_direction)
		_sky_mat.set_shader_parameter("u_day_factor", GameState.day_factor)
		_sky_mat.set_shader_parameter("u_sunset_factor", GameState.sunset_factor)
		_sky_mat.set_shader_parameter("u_storm_factor", GameState.storm_factor)
		_sky_mat.set_shader_parameter("u_horizon_color", GameState.horizon_color)
		_sky_mat.set_shader_parameter("u_zenith_color", GameState.zenith_color)
		_sky_mat.set_shader_parameter("u_time", OceanPhysics.ocean_time)

	# 3. Environment ambient & horizon-matched fog
	if _world_env != null and _world_env.environment != null:
		var env := _world_env.environment
		env.ambient_light_energy = GameState.ambient_energy
		env.fog_light_color = GameState.horizon_color
		env.fog_density = GameState.fog_density

	# 4. Warm building windows softly illuminate after dusk
	WorldBuilderUtils.update_night_window_glow(GameState.night_factor)


func _build_hardware_occluder() -> void:
	if _occluder_inst == null:
		return
	var verts := PackedVector3Array()
	var indices := PackedInt32Array()

	for src in [_island, _naval_dockyard, _mainland_port, _fishing_town, _marine_base, _commander_residence, _dk1_platform]:
		if src == null:
			continue
		for box: AABB in src.occluder_boxes:
			WorldBuilderUtils.append_occluder_box(verts, indices, box.get_center(), box.size)

	if verts.size() > 0:
		var occ := ArrayOccluder3D.new()
		occ.set_arrays(verts, indices)
		_occluder_inst.occluder = occ


func _setup_rain_particles() -> void:
	var p := GPUParticles3D.new()
	p.name = "RainParticles"
	p.amount = 360
	p.lifetime = 0.85
	p.emitting = false
	p.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	p.visibility_aabb = AABB(Vector3(-24, -22, -24), Vector3(48, 30, 48))

	var pmat := ParticleProcessMaterial.new()
	pmat.emission_shape = ParticleProcessMaterial.EMISSION_SHAPE_BOX
	pmat.emission_box_extents = Vector3(20.0, 1.0, 20.0)
	pmat.direction = Vector3(-0.18, -1.0, 0.12)
	pmat.spread = 3.5
	pmat.initial_velocity_min = 24.0
	pmat.initial_velocity_max = 32.0
	pmat.gravity = Vector3(0.0, -9.8, 0.0)
	p.process_material = pmat

	var drop := BoxMesh.new()
	drop.size = Vector3(0.025, 0.85, 0.025)
	var dmat := StandardMaterial3D.new()
	dmat.albedo_color = Color(0.82, 0.90, 0.98, 0.42)
	dmat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	dmat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	drop.material = dmat
	p.draw_pass_1 = drop

	add_child(p)
	_rain_particles = p


func _update_rain_particles() -> void:
	if _rain_particles == null:
		return
	var active := GameState.rain_factor > 0.08 and not InteriorManager.is_inside_interior
	_rain_particles.emitting = active
	if active:
		var cam := get_viewport().get_camera_3d()
		if cam != null:
			_rain_particles.global_position = cam.global_position + Vector3(0.0, 14.0, 0.0)
		_rain_particles.amount_ratio = clampf(GameState.rain_factor, 0.25, 1.0)
