extends Node3D

## Wave 5 Main World Orchestrator:
## - Single DirectionalLight3D + Atmospheric Sky + Dynamic Deep-Abyss Underwater Fog (0..250m)
## - Hardware ArrayOccluder3D across Truong Sa Island, 3 Ports, Brigade 147, Commander Residence & DK1/15
## - 20 Walkable LightmapGI Interiors via InteriorManager + 56 Living Island NPCs + 3 DK1/15 Soldiers
## - Open Ocean Archipelago (Song Tu Tay, Sinh Ton, Nam Yet, Coral Reef, 250m Abyss Wreck, Blue Whale/Dolphins/Manta/Seagulls)
## - Cleanly Separated GTA HUDs: ExplorationHUD (>90% open), VehicleHUD (Jeep/CQ-01/EC-225), SubmarineHUD (SSN-189 ONLY!)
## - 5-Tab CommanderTablet + IslandCommandManager (5 Garrison Orders + 5 Fleet/Aviation Missions) + Photo Album (user://photos/)

const PROXIMITY_SCAN_INTERVAL: float = 0.12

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
@onready var _open_ocean: OpenOceanWorld = $OpenOceanWorld
@onready var _commander_jeep: CommanderJeep = $CommanderJeep
@onready var _island_traffic: IslandTraffic = $IslandTraffic
@onready var _cq_boat: CQBoat = $CQBoat
@onready var _ssn189: SSN189Submarine = $SSN189Submarine
@onready var _surface_fleet: SurfaceFleet = $SurfaceFleet
@onready var _casa212: Casa212Aviation = $Casa212Aviation
@onready var _helicopter: HelicopterEC225 = $HelicopterEC225
@onready var _flora: Node3D = $FloraMultiMesh
@onready var _occluder_inst: OccluderInstance3D = $IslandOccluder
@onready var _interior_stage: Node3D = $InteriorStage
@onready var _living_ai: LivingIslandAI = $LivingIslandAI
@onready var _player: PlayerCommander = $Player

@onready var _hud: ExplorationHUD = $ExplorationHUD
@onready var _vehicle_hud: VehicleHUD = $VehicleHUD
@onready var _sub_hud: SubmarineHUD = $SubmarineHUD
@onready var _tablet: CommanderTablet = $CommanderTablet
@onready var _title_screen: WelcomeTitleScreen = $WelcomeTitleScreen

const OUTDOOR_LIFE_SPOTS: Array[Dictionary] = [
	{"id": "fishing_naval_pier", "pos": Vector3(48.0, 2.85, 3.0), "rad": 4.2, "prompt": "[E] 🎣 Câu Cá Thư Giãn Bên Cầu Cảng"},
	{"id": "fishing_lock_pier", "pos": Vector3(-192.0, 2.65, -120.5), "rad": 4.2, "prompt": "[E] 🎣 Câu Cá Thư Giãn Tại Âu Tàu"},
	{"id": "hq561_gift_pickup", "pos": Vector3(-56.0, 2.85, -35.0), "rad": 5.5, "prompt": "[E] 📦 Nhận 4 Kiện Quà & Thư Đất Liền Từ Tàu HQ-561"},
	{"id": "civic_solar_ro", "pos": Vector3(-242.0, 2.52, -246.0), "rad": 5.2, "prompt": "[E] ☀️ Kiểm Tra Trạm Điện Mặt Trời & Lọc RO"},
	{"id": "civic_ice_fuel", "pos": Vector3(-204.0, 2.65, -124.0), "rad": 5.2, "prompt": "[E] 🧊 Duyệt Lệnh Cấp Đá Lạnh & Dầu Diesel Âu Tàu"},
	{"id": "civic_lighthouse", "pos": Vector3(86.0, 2.55, -184.0), "rad": 5.5, "prompt": "[E] 🗼 Kiểm Tra Đèn Hải Đăng 30m Trước Đêm Giông"},
	{"id": "civic_pagoda", "pos": Vector3(114.0, 2.55, -184.0), "rad": 5.5, "prompt": "[E] 🏮 Dâng Hương Cầu Bình An Tại Chùa Trường Sa"},
	{"id": "civic_veg_garden", "pos": Vector3(-94.0, 2.50, -244.0), "rad": 5.5, "prompt": "[E] 🥬 Hái Rau Xanh & Nấu Liên Hoan Quân Dân"},
]

var _sky_mat: ShaderMaterial = null
var _rain_particles: GPUParticles3D = null
var _rainbow_mesh: MeshInstance3D = null
var _door_markers_mm: MultiMeshInstance3D = null

var _active_vehicle: Node = null
var _nearby_target: Node = null
var _nearby_npc: Node = null
var _nearby_door: Dictionary = {}
var _nearby_life_spot: Dictionary = {}
var _nearby_room_interactable: Dictionary = {}
var _last_prompt_text: String = ""
var _last_prompt_visible: bool = false
var _scan_timer: float = 0.0
var _whale_audio_cd: float = 0.0
var _touch_move_cache: Vector2 = Vector2.ZERO
var _interactable_vehicles: Array[Node] = []
var _interactable_stations: Array[Node] = []
var _capturing_photo: bool = false


func _ready() -> void:
	if _world_env != null and _world_env.environment != null and _world_env.environment.sky != null:
		_sky_mat = _world_env.environment.sky.sky_material as ShaderMaterial

	_build_hardware_occluder()
	_build_exterior_door_markers()
	_setup_post_storm_rainbow()
	_register_interior_context()
	_register_command_manager()
	_register_wave6_systems()
	_setup_rain_particles()
	_cache_interactables()
	_connect_ui_and_player()
	_connect_world_announcements()
	_sync_atmosphere()
	_setup_title_screen()

	if OS.get_cmdline_user_args().has("--bake-navmesh"):
		call_deferred("_run_offline_navmesh_bake")


func _register_interior_context() -> void:
	var exterior_nodes: Array[Node3D] = [
		_ocean_mesh,
		_nav_region,
		_dk1_platform,
		_open_ocean,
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
		_rainbow_mesh,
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


func _register_command_manager() -> void:
	IslandCommandManager.register_world_units(
		_marine_base,
		_living_ai,
		_island_traffic,
		_ssn189,
		_surface_fleet,
		_casa212,
		_helicopter
	)
	if not IslandCommandManager.command_announced.is_connected(_on_command_announced):
		IslandCommandManager.command_announced.connect(_on_command_announced)


func _on_command_announced(msg: String) -> void:
	if _hud != null:
		_hud.show_toast(msg, 4.8)


func _register_wave6_systems() -> void:
	if IslandLifeEvents != null:
		IslandLifeEvents.register_fishing_town(_fishing_town)
		if not IslandLifeEvents.life_event_announced.is_connected(_on_life_event_announced):
			IslandLifeEvents.life_event_announced.connect(_on_life_event_announced)
		if not IslandLifeEvents.rainbow_visibility_changed.is_connected(_set_rainbow_visible):
			IslandLifeEvents.rainbow_visibility_changed.connect(_set_rainbow_visible)
	if AudioManager != null:
		AudioManager.attach_spatial_sources(_commander_jeep, _helicopter, _casa212)
	if SaveManager != null:
		SaveManager.register_world_refs(_player, _commander_jeep, _cq_boat, _ssn189, _surface_fleet, _helicopter)


func _on_life_event_announced(msg: String) -> void:
	if _hud != null:
		_hud.show_toast(msg, 5.4)


func _setup_title_screen() -> void:
	if _title_screen == null:
		return
	if not _title_screen.new_game_requested.is_connected(_on_title_new_game):
		_title_screen.new_game_requested.connect(_on_title_new_game)
	if not _title_screen.continue_game_requested.is_connected(_on_title_continue_game):
		_title_screen.continue_game_requested.connect(_on_title_continue_game)
	if OS.get_cmdline_user_args().has("--skip-title"):
		dismiss_title_screen()
	else:
		_hud.set_exploration_hud_active(false)


func dismiss_title_screen() -> void:
	if _title_screen != null and _title_screen.is_open:
		_title_screen.dismiss_immediate()
	_hud.set_exploration_hud_active(true)
	if SaveManager != null:
		SaveManager.mark_gameplay_started()


func _on_title_new_game() -> void:
	_hud.set_exploration_hud_active(true)
	if SaveManager != null:
		SaveManager.mark_gameplay_started()
	if IslandLifeEvents != null:
		IslandLifeEvents.unlock_diary("d01")
	_hud.show_toast("🌅 06:45 — Chào mừng Đảo Trưởng! Phía trước hiên nhà là tàu ngầm SSN-189 Bạch Đằng neo uy nghi.", 5.5)


func _on_title_continue_game() -> void:
	_hud.set_exploration_hud_active(true)
	if SaveManager != null and SaveManager.load_game():
		_hud.show_toast("📂 Chào mừng trở lại! Đã khôi phục tiến trình Ngày %d · %s." % [GameState.day_count, GameState.get_time_string()], 4.8)
	else:
		_on_title_new_game()


func _setup_post_storm_rainbow() -> void:
	# Curved 7-band atmospheric rainbow arch above Truong Sa Lon (0 dynamic lights, additive soft shader!)
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var segs := 44
	var r_inner := 420.0
	var r_outer := 468.0
	var a_start := deg_to_rad(14.0)
	var a_end := deg_to_rad(166.0)
	for i in range(segs):
		var t0 := float(i) / float(segs)
		var t1 := float(i + 1) / float(segs)
		var a0 := lerpf(a_start, a_end, t0)
		var a1 := lerpf(a_start, a_end, t1)
		var p0i := Vector3(cos(a0) * r_inner, sin(a0) * r_inner, 0.0)
		var p0o := Vector3(cos(a0) * r_outer, sin(a0) * r_outer, 0.0)
		var p1i := Vector3(cos(a1) * r_inner, sin(a1) * r_inner, 0.0)
		var p1o := Vector3(cos(a1) * r_outer, sin(a1) * r_outer, 0.0)
		st.set_uv(Vector2(t0, 0.0)); st.add_vertex(p0i)
		st.set_uv(Vector2(t0, 1.0)); st.add_vertex(p0o)
		st.set_uv(Vector2(t1, 1.0)); st.add_vertex(p1o)
		st.set_uv(Vector2(t0, 0.0)); st.add_vertex(p0i)
		st.set_uv(Vector2(t1, 1.0)); st.add_vertex(p1o)
		st.set_uv(Vector2(t1, 0.0)); st.add_vertex(p1i)

	var shader := Shader.new()
	shader.code = """shader_type spatial;
render_mode unshaded, cull_disabled, blend_add, depth_draw_never, fog_disabled;
void fragment() {
	float v = UV.y;
	float end_fade = smoothstep(0.0, 0.16, UV.x) * smoothstep(1.0, 0.84, UV.x);
	float band_fade = smoothstep(0.0, 0.16, v) * smoothstep(1.0, 0.84, v);
	vec3 c_violet = vec3(0.42, 0.16, 0.88);
	vec3 c_blue   = vec3(0.14, 0.44, 0.98);
	vec3 c_cyan   = vec3(0.10, 0.82, 0.88);
	vec3 c_green  = vec3(0.22, 0.88, 0.34);
	vec3 c_yellow = vec3(0.98, 0.90, 0.18);
	vec3 c_orange = vec3(0.98, 0.52, 0.12);
	vec3 c_red    = vec3(0.96, 0.18, 0.16);
	vec3 col = mix(c_violet, c_blue, smoothstep(0.08, 0.24, v));
	col = mix(col, c_cyan, smoothstep(0.24, 0.38, v));
	col = mix(col, c_green, smoothstep(0.38, 0.52, v));
	col = mix(col, c_yellow, smoothstep(0.52, 0.66, v));
	col = mix(col, c_orange, smoothstep(0.66, 0.80, v));
	col = mix(col, c_red, smoothstep(0.80, 0.94, v));
	ALBEDO = col;
	ALPHA = end_fade * band_fade * 0.58;
}
"""
	var mat := ShaderMaterial.new()
	mat.shader = shader
	_rainbow_mesh = MeshInstance3D.new()
	_rainbow_mesh.name = "PostStormRainbow"
	_rainbow_mesh.mesh = st.commit()
	_rainbow_mesh.material_override = mat
	_rainbow_mesh.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	_rainbow_mesh.position = Vector3(-40.0, -90.0, 120.0)
	_rainbow_mesh.rotation.y = 0.26
	_rainbow_mesh.visible = false
	add_child(_rainbow_mesh)


func _set_rainbow_visible(active: bool) -> void:
	if _rainbow_mesh != null and is_instance_valid(_rainbow_mesh):
		_rainbow_mesh.visible = active and not InteriorManager.is_inside_interior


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


func _on_interior_entered(building_id: String, _room_node: Node3D, _slots: Array) -> void:
	_nearby_target = null
	_nearby_npc = null
	_nearby_door = {}
	_nearby_life_spot = {}
	_nearby_room_interactable = {}
	_last_prompt_visible = false
	_last_prompt_text = ""
	_hud.set_interact_prompt("", false)
	_hud.set_interior_mode(true)
	_update_rain_particles()
	_scan_timer = PROXIMITY_SCAN_INTERVAL
	_scan_nearby_interactables()

	# Organic civic task & HQ-561 gift parcel delivery on visiting key island buildings
	if building_id == "school" or building_id == "medical_clinic":
		IslandCommandManager.complete_civic_task("visit_school_clinic")
	elif building_id == "seafood_house":
		IslandCommandManager.complete_civic_task("fishermen_lock")
	if IslandLifeEvents != null and IslandLifeEvents.gift_chain_active:
		if building_id == "school":
			IslandLifeEvents.deliver_gift_parcel("school")
		elif building_id.begins_with("civilian_house_"):
			IslandLifeEvents.deliver_gift_parcel("town_families")
		elif building_id == "seafood_house":
			IslandLifeEvents.deliver_gift_parcel("fishermen_lock")


func _on_interior_exited(_building_id: String) -> void:
	_nearby_target = null
	_nearby_npc = null
	_nearby_door = {}
	_nearby_life_spot = {}
	_nearby_room_interactable = {}
	_last_prompt_visible = false
	_last_prompt_text = ""
	_hud.set_interact_prompt("", false)
	_hud.set_interior_mode(false)
	_sync_atmosphere()
	_update_rain_particles()
	if _rainbow_mesh != null and IslandLifeEvents != null:
		_rainbow_mesh.visible = (IslandLifeEvents.storm_stage == 4)
	_scan_timer = PROXIMITY_SCAN_INTERVAL
	_scan_nearby_interactables()
	if SaveManager != null:
		SaveManager.auto_save("interior_exit")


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


func _unhandled_key_input(event: InputEvent) -> void:
	if event is InputEventKey and event.pressed and not event.echo:
		if event.keycode == KEY_E:
			_handle_interact()
			get_viewport().set_input_as_handled()


func _process(delta: float) -> void:
	_sync_atmosphere()
	_update_rain_particles()

	if _whale_audio_cd > 0.0:
		_whale_audio_cd = maxf(0.0, _whale_audio_cd - delta)

	if _active_vehicle == null:
		_scan_timer += delta
		if _scan_timer >= PROXIMITY_SCAN_INTERVAL:
			_scan_timer = 0.0
			_scan_nearby_interactables()
	else:
		# Check Blue Whale harmonic song & Personal Offshore Boat Rescue when sailing!
		var vpos := (_active_vehicle as Node3D).global_position if _active_vehicle is Node3D else _player.global_position
		if _whale_audio_cd <= 0.0 and vpos.distance_to(GameState.whale_world_pos) < 220.0:
			_whale_audio_cd = 26.0
			if AudioManager != null:
				AudioManager.play_whale_song()
			if IslandLifeEvents != null:
				IslandLifeEvents.unlock_diary("d28")
		if (_active_vehicle == _cq_boat or _active_vehicle == _ssn189) and IslandLifeEvents != null:
			if vpos.distance_to(Vector3(-480.0, 0.0, 140.0)) < 115.0:
				for sit in IslandLifeEvents.civic_situations:
					if str(sit["id"]) == "boat_rescue_choice" and not bool(sit["done"]):
						IslandLifeEvents.resolve_offshore_boat_rescue(false)
						break
		if _active_vehicle == _ssn189 and _ssn189 != null:
			# Auto-discover Abyssal Shipwreck exploration civic task when SSN-189 dives near wreck!
			if _ssn189.global_position.distance_to(OpenOceanWorld.POS_ABYSS_WRECK) < 160.0:
				IslandCommandManager.complete_civic_task("explore_abyss_wreck")
				if IslandLifeEvents != null:
					IslandLifeEvents.unlock_diary("d27")


func _connect_ui_and_player() -> void:
	_hud.bind_world_refs(_player, _commander_jeep, _helicopter)
	_hud.set_camera_mode_label(_player.is_third_person)
	_tablet.bind_player(_player)

	_player.camera_mode_changed.connect(_hud.set_camera_mode_label)
	_player.commander_saluted.connect(_on_commander_saluted)

	# ExplorationHUD signals
	_hud.move_changed.connect(_on_hud_move_changed)
	_hud.look_dragged.connect(_on_hud_look_dragged)
	_hud.jump_pressed.connect(_on_hud_jump_pressed)
	_hud.salute_pressed.connect(_on_hud_salute_pressed)
	_hud.camera_toggle_pressed.connect(_on_toggle_camera)
	_hud.interact_pressed.connect(_handle_interact)
	_hud.tablet_requested.connect(_open_tablet_tab)
	_hud.commander_order_pressed.connect(_on_legacy_order_pressed)
	_hud.photo_capture_requested.connect(_on_photo_capture_requested)

	# VehicleHUD signals (Jeep / CQ-01 / EC-225)
	_vehicle_hud.exit_vehicle_pressed.connect(_exit_active_vehicle)
	_vehicle_hud.vehicle_action_pressed.connect(_on_vehicle_action_pressed)
	_vehicle_hud.camera_toggle_pressed.connect(_on_toggle_camera)
	_vehicle_hud.tablet_requested.connect(_open_tablet_tab)
	_vehicle_hud.photo_mode_requested.connect(func() -> void: _hud.open_photo_mode())

	# SubmarineHUD signals (SSN-189 ONLY!)
	_sub_hud.submarine_action_pressed.connect(_on_vehicle_action_pressed)
	_sub_hud.throttle_selected.connect(func(v: float) -> void:
		if _ssn189 != null:
			_ssn189.set_throttle_override(v)
	)
	_sub_hud.depth_preset_selected.connect(func(d: float) -> void:
		if _ssn189 != null:
			_ssn189.set_target_depth(d)
			_hud.show_toast("SSN-189 đặt mục tiêu độ sâu: -%.0fm!" % d)
	)
	_sub_hud.handover_to_xo_pressed.connect(_on_sub_handover_to_xo)
	_sub_hud.open_nautical_chart_pressed.connect(func() -> void: _open_tablet_tab(0))
	_sub_hud.exit_submarine_pressed.connect(_exit_active_vehicle)

	# CommanderTablet signals
	_tablet.tablet_closed.connect(_on_tablet_closed)
	_tablet.fast_travel_requested.connect(_on_fast_travel_requested)
	_tablet.save_requested.connect(_on_save_requested)
	_tablet.load_requested.connect(_on_load_requested)
	_tablet.outfit_modal_requested.connect(func() -> void: _hud.open_modal("outfit_picker"))


func _connect_world_announcements() -> void:
	if _commander_jeep != null:
		_commander_jeep.horn_honked.connect(func(_p: Vector3, _r: float) -> void:
			if AudioManager != null:
				AudioManager.play_jeep_horn()
			if IslandLifeEvents != null:
				IslandLifeEvents.unlock_diary("d04")
			_hud.show_toast("🚙 Xe Chỉ Huy UAZ-469: Bíp còi hiệu lệnh (quân dân <15m nghiêm chào)!")
		)
	if _cq_boat != null:
		_cq_boat.boat_announcement.connect(_hud.show_toast)
	if _ssn189 != null:
		_ssn189.submarine_announcement.connect(func(msg: String) -> void:
			if AudioManager != null and (msg.contains("còi") or msg.contains("rời bến") or msg.contains("xuất kích")):
				AudioManager.play_ship_horn()
			_hud.show_toast(msg)
		)
	if _surface_fleet != null:
		_surface_fleet.hq561_announcement.connect(func(msg: String) -> void:
			if AudioManager != null:
				AudioManager.play_ship_horn()
			_hud.show_toast(msg)
		)
		_surface_fleet.fleet_announcement.connect(_hud.show_toast)
	if _marine_base != null:
		_marine_base.combat_alert_changed.connect(_on_combat_alert_changed)
	if _helicopter != null:
		_helicopter.flight_announcement.connect(_hud.show_toast)
		_helicopter.flight_completed.connect(_on_heli_flight_completed)


func _open_tablet_tab(tab_idx: int) -> void:
	if _hud.is_photo_mode_open():
		_hud.close_photo_mode()
	_hud.close_modal()
	_hud.set_tablet_open(true)
	_tablet.open_tablet(tab_idx)


func _on_tablet_closed() -> void:
	_hud.set_tablet_open(false)


func _on_fast_travel_requested(world_pos: Vector3, yaw_rad: float, label: String) -> void:
	if InteriorManager.is_transitioning:
		return
	if InteriorManager.is_inside_interior:
		await InteriorManager.exit_to_island(true)
	if _active_vehicle != null:
		_exit_active_vehicle()
	_player.teleport_to(world_pos, yaw_rad)
	_hud.show_toast("⚡ Đã di chuyển nhanh tới: %s!" % label)
	_scan_nearby_interactables()


func _on_save_requested() -> void:
	var ok := SaveManager.save_game("manual") if SaveManager != null else GameState.save_game_state(_player.global_position, _player.rotation.y)
	_hud.show_toast("💾 Đã lưu toàn bộ tiến trình Đảo Trưởng (Tàu, Jeep, Dân Vận & Nhật Ký)!" if ok else "Không thể lưu file Save!")


func _on_load_requested() -> void:
	if _active_vehicle != null:
		_exit_active_vehicle()
	var ok := SaveManager.load_game() if SaveManager != null else not GameState.load_game_state().is_empty()
	if not ok:
		_hud.show_toast("Chưa có bản Save nào để tải.")
		return
	_tablet.close_tablet()
	_hud.show_toast("📂 Đã khôi phục toàn bộ bản Save Đảo Trưởng (Ngày %d · %s)!" % [GameState.day_count, GameState.get_time_string()])


func _on_photo_capture_requested() -> void:
	if _capturing_photo:
		return
	_capturing_photo = true
	var cam := get_viewport().get_camera_3d()
	var ref_pos := cam.global_position if cam != null else _player.global_position
	var wonder := GameState.detect_nearby_wonder(ref_pos)

	# Hide all HUD layers briefly so saved photo is pure 3D scenery!
	var prev_v := _vehicle_hud.visible
	var prev_s := _sub_hud.visible
	_hud.set_hud_hidden_for_capture(true)
	_vehicle_hud.visible = false
	_sub_hud.visible = false
	await get_tree().process_frame
	await get_tree().process_frame

	var img := get_viewport().get_texture().get_image()
	_hud.set_hud_hidden_for_capture(false)
	_vehicle_hud.visible = prev_v
	_sub_hud.visible = prev_s

	if img != null:
		var abs_dir := ProjectSettings.globalize_path(GameState.PHOTOS_DIR)
		DirAccess.make_dir_recursive_absolute(abs_dir)
		var fname := "ts_%d.png" % Time.get_ticks_msec()
		var user_path := "%s/%s" % [GameState.PHOTOS_DIR, fname]
		var err := img.save_png(user_path)
		if err == OK:
			var title := str(wonder.get("title", "Khoảnh khắc Trường Sa (%s)" % GameState.get_time_string()))
			var wid := str(wonder.get("id", ""))
			GameState.register_photo(user_path, title, wid)
			if wid == "coral_reef" or wid == "blue_whale":
				IslandCommandManager.complete_civic_task("photo_coral_whale")
			_hud.close_photo_mode()
			if not wid.is_empty():
				_hud.show_toast("📸✨ ĐÃ CHỤP KỲ QUAN: %s! (+5⭐ +4❤️ · Xem trong Tablet -> Hồ Sơ)" % title, 5.2)
			else:
				_hud.show_toast("📸 Đã lưu ảnh vào Album Đảo Trưởng (%s)!" % fname, 4.0)
	_capturing_photo = false


func _on_commander_saluted(_world_pos: Vector3) -> void:
	_hud.show_toast("🫡 Đảo Trưởng chào điều lệnh! Quân dân xung quanh nghiêm chào đáp lễ.", 3.2)


func _on_hud_salute_pressed() -> void:
	if _active_vehicle == null and _player != null:
		_player.trigger_salute()


func _on_combat_alert_changed(active: bool, source_name: String) -> void:
	if _living_ai != null:
		_living_ai.set_combat_alert_active(active)
	if active:
		if AudioManager != null:
			AudioManager.play_alert_siren()
		if IslandLifeEvents != null:
			IslandLifeEvents.unlock_diary("d25")
		_hud.show_toast("🚨 BÁO ĐỘNG SSCĐ (%s): Nâng bệ phóng S-400 & Bastion-P 90°!" % source_name)
	else:
		_hud.show_toast("Kết thúc báo động SSCĐ · Các trận địa trở về trực ban.")


func _on_heli_flight_completed(_pad_name: String) -> void:
	if _active_vehicle == _helicopter and _helicopter != null:
		_vehicle_hud.set_actions(_helicopter.get_action_buttons())


func _on_legacy_order_pressed(order_id: String) -> void:
	if order_id == "cmd_radar_scan":
		GameState.trigger_radar_long_scan(45.0)
		if AudioManager != null:
			AudioManager.play_sonar_ping()
		else:
			IslandCommandManager.play_sonar_ping()
		_hud.show_toast("📡 Quét Radar Tầm Xa 360° (45s): Đã khóa toàn bộ mục tiêu biển & không phận!")


func _scan_nearby_interactables() -> void:
	if _player == null or not is_instance_valid(_player):
		return
	var player_pos := _player.global_position
	_nearby_target = null
	_nearby_npc = null
	_nearby_door = {}
	_nearby_life_spot = {}
	_nearby_room_interactable = {}

	# Case A: Inside walkable interior room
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
			room_prompt = str(_nearby_npc.call("get_interact_prompt"))
		elif not _nearby_room_interactable.is_empty():
			room_prompt = str(_nearby_room_interactable.get("prompt", ""))
		if show_room_btn != _last_prompt_visible or room_prompt != _last_prompt_text:
			_last_prompt_visible = show_room_btn
			_last_prompt_text = room_prompt
			_hud.set_interact_prompt(room_prompt, show_room_btn)
		return

	# Case B: Outdoors -> scan vehicles, defense stations, 20 doors, island NPCs & 3 DK1 soldiers
	var best_node: Node = null
	var best_dist_sq: float = INF

	for v in _interactable_vehicles:
		if v == null or not is_instance_valid(v):
			continue
		var vpos: Vector3 = v.call("get_interact_world_pos")
		var rad: float = float(v.call("get_interact_radius"))
		var d2 := player_pos.distance_squared_to(vpos)
		if d2 <= rad * rad and d2 < best_dist_sq:
			best_dist_sq = d2
			best_node = v

	for s in _interactable_stations:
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

	# Check 3 DK1/15 Soldiers on DK1 Working Deck (1555, 12.0, 1315)
	for ds in get_tree().get_nodes_in_group("dk1_soldiers"):
		if ds is Node3D and is_instance_valid(ds) and (ds as Node3D).is_visible_in_tree():
			var dpos: Vector3 = ds.call("get_interact_world_pos")
			var drad: float = float(ds.call("get_interact_radius"))
			var dd2 := player_pos.distance_squared_to(dpos)
			if dd2 <= drad * drad and dd2 < best_dist_sq:
				best_dist_sq = dd2
				best_node = null
				_nearby_door = {}
				_nearby_npc = ds

	# Check Wave 6 Outdoor Fishing, HQ-561 Gifts & Civic Outreach Spots
	for spot in OUTDOOR_LIFE_SPOTS:
		var spos: Vector3 = spot["pos"]
		var srad: float = float(spot["rad"])
		var sd2 := player_pos.distance_squared_to(spos)
		if sd2 <= srad * srad and sd2 < best_dist_sq:
			best_dist_sq = sd2
			best_node = null
			_nearby_door = {}
			_nearby_npc = null
			_nearby_life_spot = spot

	_nearby_target = best_node
	var show_btn := (_nearby_npc != null) or (_nearby_target != null) or (not _nearby_door.is_empty()) or (not _nearby_life_spot.is_empty())
	var prompt := ""
	if _nearby_npc != null:
		prompt = str(_nearby_npc.call("get_interact_prompt"))
	elif not _nearby_life_spot.is_empty():
		prompt = str(_nearby_life_spot.get("prompt", ""))
	elif not _nearby_door.is_empty():
		prompt = str(_nearby_door.get("prompt", ""))
	elif _nearby_target != null:
		prompt = str(_nearby_target.call("get_interact_prompt"))
	if show_btn != _last_prompt_visible or prompt != _last_prompt_text:
		_last_prompt_visible = show_btn
		_last_prompt_text = prompt
		_hud.set_interact_prompt(prompt, show_btn)


func _handle_interact() -> void:
	if (_title_screen != null and _title_screen.is_open) or InteriorManager.is_transitioning or _hud.is_ui_blocking_input():
		return

	if _active_vehicle != null and is_instance_valid(_active_vehicle):
		_exit_active_vehicle()
		return

	_scan_nearby_interactables()

	if _nearby_npc != null and is_instance_valid(_nearby_npc):
		var reply := str(_nearby_npc.call("interact_with_commander", _player.global_position))
		if _nearby_npc.is_in_group("dk1_soldiers") and IslandLifeEvents != null:
			IslandLifeEvents.unlock_diary("d17")
			var g_reply := IslandLifeEvents.deliver_gift_parcel("dk1_platform")
			if not g_reply.is_empty():
				reply = g_reply
		_hud.show_toast(reply, 5.4)
		return

	if not _nearby_life_spot.is_empty() and IslandLifeEvents != null:
		var sid := str(_nearby_life_spot.get("id", ""))
		match sid:
			"fishing_naval_pier", "fishing_lock_pier":
				IslandLifeEvents.perform_pier_fishing()
			"hq561_gift_pickup":
				IslandLifeEvents.start_hq561_gift_chain()
			"civic_solar_ro":
				if not IslandLifeEvents.complete_civic_situation("solar_ro_check", "☀️ Đã kiểm tra xong dàn Pin Mặt Trời & Hệ thống Lọc Nước Ngọt RO hoạt động ổn định 100%! (+4⭐ +5❤️)"):
					_hud.show_toast("☀️ Trạm Điện Mặt Trời & Lọc RO đang vận hành ổn định, nguồn nước ngọt dồi dào.")
			"civic_ice_fuel":
				if not IslandLifeEvents.complete_civic_situation("ice_fuel_lock", "🧊 Đã duyệt lệnh cấp đá cây miễn phí & tiếp dầu diesel cho bà con ngư dân Âu Tàu! (+4⭐ +5❤️)"):
					_hud.show_toast("🧊 Trạm Đá Lạnh & Dầu Âu Tàu luôn sẵn sàng tiếp ứng ngư dân 24/24.")
			"civic_lighthouse":
				if not IslandLifeEvents.complete_civic_situation("lighthouse_check", "🗼 Đã kiểm tra xong trục xoay & nguồn điện dự phòng Hải Đăng 30m — sáng rõ suốt đêm giông! (+4⭐ +5❤️)"):
					_hud.show_toast("🗼 Ngọn Hải Đăng Trường Sa 30m vận hành tin cậy 100%.")
			"civic_pagoda":
				if not IslandLifeEvents.complete_civic_situation("pagoda_incense", "🏮 Đảo Trưởng dâng nén hương thơm tại Chùa Trường Sa Lớn cầu quốc thái dân an, sóng yên biển lặng! (+4⭐ +5❤️)"):
					_hud.show_toast("🏮 Tiếng chuông Chùa Trường Sa Lớn ngân vang thanh tịnh giữa biển trời.")
			"civic_veg_garden":
				GameState.add_inventory("fresh_veg", 2)
				if not IslandLifeEvents.complete_civic_situation("seafood_feast", "🍲 Đã thu hoạch rau xanh kết hợp hải sản Âu Tàu tổ chức bữa liên hoan quân dân đầm ấm! (+4⭐ +5❤️)"):
					_hud.show_toast("🥬 Đã hái thêm +2 Rau xanh tươi mướt từ Vườn Tăng Gia Trường Sa!")
		return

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

	if not _nearby_door.is_empty():
		var door_id: String = str(_nearby_door.get("id", ""))
		if not door_id.is_empty():
			InteriorManager.enter_building(door_id)
		return

	if _nearby_target == null or not is_instance_valid(_nearby_target):
		return

	if _nearby_target.is_in_group("interactable_vehicles"):
		_enter_vehicle(_nearby_target)
		return

	if _nearby_target.is_in_group("interactable_stations"):
		var msg: String = str(_nearby_target.call("trigger_interact"))
		IslandCommandManager.complete_civic_task("inspect_defense")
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
	# Wave 6 living-soul room hooks (Cafe wonder clues, Cultural Night guitar, Clinic fever, School story, Feast)
	if IslandLifeEvents != null:
		if action_id == "drink_cafe":
			toast_msg = IslandLifeEvents.get_next_cafe_wonder_clue()
		elif action_id == "play_guitar":
			if AudioManager != null:
				AudioManager.play_guitar_chord()
			IslandLifeEvents.unlock_diary("d21")
		elif action_id == "heal_clinic":
			IslandLifeEvents.complete_civic_situation("fever_fisherman", "🩺 Đảo Trưởng cùng Bác sĩ Phước khám và hạ sốt kịp thời cho ngư dân Quảng Ngãi tại Bệnh Xá! (+4⭐ +5❤️)")
		elif action_id == "inspect_class":
			IslandLifeEvents.complete_civic_situation("school_story", "🏫 Đảo Trưởng kể chuyện biển đảo & tàu ngầm SSN-189 cho 6 em nhỏ Trường Tiểu Học Trường Sa! (+4⭐ +5❤️)")
			IslandLifeEvents.deliver_gift_parcel("school")
		elif action_id == "cook_meal" or action_id == "family_meal":
			IslandLifeEvents.complete_civic_situation("seafood_feast", "🍲 Bữa cơm hải sản Âu Tàu & rau xanh vườn đảo gắn kết tình quân dân đầm ấm! (+4⭐ +5❤️)")
			IslandLifeEvents.deliver_gift_parcel("town_families")
		elif action_id == "inspect_seafood":
			IslandLifeEvents.deliver_gift_parcel("fishermen_lock")
		elif action_id == "tea_table" or action_id == "ops_table":
			IslandLifeEvents.unlock_diary("d03")

	if not toast_msg.is_empty():
		_hud.show_toast(toast_msg, 5.2)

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
		_hud.open_modal(modal_id)


func _enter_vehicle(vehicle: Node) -> void:
	_touch_move_cache = Vector2.ZERO
	_active_vehicle = vehicle
	_nearby_target = null
	_player.set_player_active(false)
	_active_vehicle.call("enter_vehicle", _player)

	# STRICT HUD SEPARATION: SubmarineHUD ONLY for SSN-189; VehicleHUD for Jeep/CQ-01/EC-225!
	_hud.set_exploration_hud_active(false)
	if _active_vehicle == _ssn189:
		if IslandLifeEvents != null:
			IslandLifeEvents.unlock_diary("d26")
		_vehicle_hud.hide_hud()
		_sub_hud.show_for_submarine(_ssn189)
	else:
		if _active_vehicle == _helicopter and IslandLifeEvents != null:
			IslandLifeEvents.unlock_diary("d29")
		_sub_hud.hide_hud()
		var actions: Array[Dictionary] = _active_vehicle.call("get_action_buttons")
		_vehicle_hud.show_for_vehicle(_active_vehicle, actions)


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

	_vehicle_hud.hide_hud()
	_sub_hud.hide_hud()
	_hud.set_exploration_hud_active(true)
	_hud.set_camera_mode_label(_player.is_third_person)
	_last_prompt_visible = false
	_last_prompt_text = ""
	_hud.set_interact_prompt("", false)
	_scan_timer = PROXIMITY_SCAN_INTERVAL
	_scan_nearby_interactables()


func _on_sub_handover_to_xo() -> void:
	if _active_vehicle == _ssn189 and _ssn189 != null:
		_ssn189.set_throttle_override(0.0)
		_exit_active_vehicle()
		_ssn189.start_autopilot_patrol()
		_hud.show_toast("🏝️ Đã giao quyền lái cho Thuyền Phó AI! SSN-189 tiếp tục hải trình tuần tra & tự về cầu cảng.", 5.0)


func _sanitize_disembark_pos(pos: Vector3) -> Vector3:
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


func _on_toggle_camera() -> void:
	if _active_vehicle != null and is_instance_valid(_active_vehicle):
		var cam_action := "periscope" if _active_vehicle == _ssn189 else "cam"
		_active_vehicle.call("trigger_action", cam_action)
		if _active_vehicle != _ssn189:
			_vehicle_hud.set_actions(_active_vehicle.call("get_action_buttons"))
		return
	var is_tpp := _player.toggle_camera_mode()
	_hud.set_camera_mode_label(is_tpp)


func _on_vehicle_action_pressed(action_id: String) -> void:
	if _active_vehicle == null or not is_instance_valid(_active_vehicle):
		return
	if action_id == "sonar_ping":
		if AudioManager != null:
			AudioManager.play_sonar_ping()
		else:
			IslandCommandManager.play_sonar_ping()
	_active_vehicle.call("trigger_action", action_id)
	if _active_vehicle != _ssn189:
		_vehicle_hud.set_actions(_active_vehicle.call("get_action_buttons"))


func _sync_atmosphere() -> void:
	if InteriorManager.is_inside_interior:
		return

	# Check if active camera is diving deep underwater (e.g. SSN-189 exploring 250m Abyssal Trench!)
	var cam := get_viewport().get_camera_3d()
	var underwater_depth := maxf(0.0, -(cam.global_position.y)) if cam != null else 0.0
	var is_submerged := underwater_depth > 1.8

	if _sun_light != null:
		var dir := GameState.active_light_direction
		if dir.length_squared() > 0.001:
			var up_ref := Vector3.FORWARD if absf(dir.y) > 0.97 else Vector3.UP
			_sun_light.basis = Basis.looking_at(-dir, up_ref)
		_sun_light.light_color = GameState.light_color
		var depth_atten := clampf(1.0 - underwater_depth / 120.0, 0.04, 1.0) if is_submerged else 1.0
		_sun_light.light_energy = GameState.light_energy * depth_atten

	if _sky_mat != null:
		_sky_mat.set_shader_parameter("u_sun_dir", GameState.sun_direction)
		_sky_mat.set_shader_parameter("u_moon_dir", GameState.moon_direction)
		_sky_mat.set_shader_parameter("u_day_factor", GameState.day_factor)
		_sky_mat.set_shader_parameter("u_sunset_factor", GameState.sunset_factor)
		_sky_mat.set_shader_parameter("u_storm_factor", GameState.storm_factor)
		_sky_mat.set_shader_parameter("u_horizon_color", GameState.horizon_color)
		_sky_mat.set_shader_parameter("u_zenith_color", GameState.zenith_color)
		_sky_mat.set_shader_parameter("u_time", OceanPhysics.ocean_time)

	if _world_env != null and _world_env.environment != null:
		var env := _world_env.environment
		if is_submerged:
			# Deep Ocean Trench darkening: shallow turquoise -> dark indigo -> pitch-black abyss (-182m)!
			var d_norm := clampf(underwater_depth / 170.0, 0.0, 1.0)
			var c_shallow := Color(0.04, 0.34, 0.48)
			var c_abyss := Color(0.004, 0.012, 0.024)
			env.fog_light_color = c_shallow.lerp(c_abyss, d_norm)
			env.fog_density = lerpf(0.0055, 0.0145, d_norm)
			env.fog_sky_affect = 1.0
			env.ambient_light_energy = lerpf(0.45, 0.06, d_norm)
		else:
			env.ambient_light_energy = GameState.ambient_energy
			env.fog_light_color = GameState.horizon_color
			env.fog_density = GameState.fog_density
			env.fog_sky_affect = 0.32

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
	var cam := get_viewport().get_camera_3d()
	var submerged := cam != null and cam.global_position.y < -1.0
	var active := GameState.rain_factor > 0.08 and not InteriorManager.is_inside_interior and not submerged
	_rain_particles.emitting = active
	if active and cam != null:
		_rain_particles.global_position = cam.global_position + Vector3(0.0, 14.0, 0.0)
		_rain_particles.amount_ratio = clampf(GameState.rain_factor, 0.25, 1.0)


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
	ResourceSaver.save(nav_mesh, "res://scenes/world/truong_sa_navmesh.tres")
	get_tree().quit(0)
