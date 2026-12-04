extends Node3D

## Wave 5 Main World Orchestrator:
## - Single DirectionalLight3D + Atmospheric Sky + Dynamic Deep-Abyss Underwater Fog (0..250m)
## - Hardware ArrayOccluder3D across Truong Sa Island, 3 Ports, Brigade 147, Commander Residence & DK1/15
## - 22 Walkable Isolated Interiors via InteriorManager (0 LightmapGI) + 84 Living Island NPCs + 5 DK1/15 Soldiers
## - Open Ocean Archipelago (Song Tu Tay, Sinh Ton, Nam Yet, Coral Reef, 250m Abyss Wreck, Blue Whale/Dolphins/Manta/Seagulls)
## - Cleanly Separated GTA HUDs: ExplorationHUD (>90% open), VehicleHUD (Jeep/CQ-01/EC-225), SubmarineHUD (SSN-189 ONLY!)
## - 5-Tab CommanderTablet + IslandCommandManager (5 Garrison Orders + 5 Fleet/Aviation Missions) + Photo Album (user://photos/)

const PROXIMITY_SCAN_INTERVAL: float = 0.12
const FISHING_MINIGAME_SCRIPT := preload("res://scenes/minigames/fishing_minigame.gd")
const VOLLEYBALL_MINIGAME_SCRIPT := preload("res://scenes/minigames/volleyball_minigame.gd")
const GUITAR_MINIGAME_SCRIPT := preload("res://scenes/minigames/guitar_minigame.gd")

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
@onready var _csb8002: CSB8002Vessel = $CSB8002Vessel
@onready var _casa212: Casa212Aviation = $Casa212Aviation
@onready var _helicopter: HelicopterEC225 = $HelicopterEC225
@onready var _flora: Node3D = $IslandNavRegion/FloraMultiMesh
@onready var _street_life: Node3D = $IslandNavRegion/IslandStreetLife
@onready var _airfield_uav: AirfieldSecurityAndUAV = $IslandNavRegion/AirfieldSecurityAndUAV
@onready var _occluder_inst: OccluderInstance3D = $IslandOccluder
@onready var _interior_stage: Node3D = $InteriorStage
@onready var _living_ai: LivingIslandAI = $LivingIslandAI
@onready var _player: PlayerCommander = $Player

@onready var _hud: ExplorationHUD = $ExplorationHUD
@onready var _vehicle_hud: VehicleHUD = $VehicleHUD
@onready var _sub_hud: SubmarineHUD = $SubmarineHUD
@onready var _csb8002_hud: CSB8002HUD = $CSB8002HUD
@onready var _uav_hud: UAVPilotHUD = get_node_or_null("UAVPilotHUD") as UAVPilotHUD
@onready var _tablet: CommanderTablet = $CommanderTablet
@onready var _title_screen: WelcomeTitleScreen = $WelcomeTitleScreen
@onready var _perf_analog_hud: PerfAnalogHUD = get_node_or_null("PerfAnalogHUD") as PerfAnalogHUD

const OUTDOOR_LIFE_SPOTS: Array[Dictionary] = [
	{"id": "fishing_naval_pier", "pos": Vector3(48.0, 2.85, 3.0), "rad": 4.2, "prompt": "[E] Bắt Đầu Câu Cá"},
	{"id": "fishing_lock_pier", "pos": Vector3(-192.0, 2.65, -120.5), "rad": 4.2, "prompt": "[E] Bắt Đầu Câu Cá"},
	{"id": "hq561_gift_pickup", "pos": Vector3(-56.0, 2.85, -35.0), "rad": 5.5, "prompt": "[E] Nhận 4 Kiện Quà & Thư Đất Liền Từ Tàu HQ-571"},
	{"id": "civic_solar_ro", "pos": Vector3(-242.0, 2.52, -246.0), "rad": 5.2, "prompt": "[E] Kiểm Tra Trạm Điện Mặt Trời & Lọc RO"},
	{"id": "civic_ice_fuel", "pos": Vector3(-204.0, 2.65, -124.0), "rad": 5.2, "prompt": "[E] Duyệt Lệnh Cấp Đá Lạnh & Dầu Diesel Âu Tàu"},
	{"id": "civic_lighthouse", "pos": Vector3(86.0, 2.55, -184.0), "rad": 5.5, "prompt": "[E] Kiểm Tra Đèn Hải Đăng 30m Trước Đêm Giông"},
	{"id": "civic_pagoda", "pos": Vector3(114.0, 2.55, -184.0), "rad": 5.5, "prompt": "[E] Dâng Hương Cầu Bình An Tại Chùa Trường Sa"},
	{"id": "civic_veg_garden", "pos": Vector3(-94.0, 2.50, -244.0), "rad": 5.5, "prompt": "[E] Hái Rau Xanh & Nấu Liên Hoan Quân Dân"},
	{"id": "volleyball_court", "pos": Vector3(-16.0, 2.52, -153.0), "rad": 6.5, "prompt": "[E] Đánh Bóng Chuyền 3v3"},
]

var _sky_mat: ShaderMaterial = null
var _sky_sync_accum: float = 0.5
var _last_sky_sun_dir: Vector3 = Vector3.ZERO
var _last_sky_weather: String = ""
var _last_sky_storm: float = -1.0
var _last_sky_rain: float = -1.0
var _wet_surfaces_synced_dry: bool = false
var _rain_particles: GPUParticles3D = null
var _rainbow_mesh: MeshInstance3D = null
var _surface_wetness: float = 0.0
var _door_markers_mm: Node3D = null
var _door_marker_mat: StandardMaterial3D = null

var _active_vehicle: Node = null
var _csb_rhib_cano: CSBRhibCano = null
var _missile_sim: MissileDefenseSimulator = null
var _defense_hud: DefenseFireControlHUD = null
var _defense_live_cam_active: bool = false
var _dk1_resupply_heli: DK1ResupplyHeli = null
var _commander_drone: CommanderDrone = null
var _drone_carrier_vehicle: Node = null
var _drone_csb_was_walking: bool = false
var _active_aerial_mode: String = "" # "" | "uav" | "drone"
var _uav_seat_stand_local: Vector3 = Vector3(3.15, 0.08, -1.00)
var _uav_seat_stand_yaw: float = -0.48
var _silent_drone_recall: bool = false
var _sit_chill: SitChillController = null
var _fishing_minigame: Node3D = null
var _volleyball_minigame: Node3D = null
var _guitar_minigame: Node3D = null
var _nearby_target: Node = null
var _nearby_npc: Node = null
var _nearby_door: Dictionary = {}
var _nearby_life_spot: Dictionary = {}
var _atc_console_spot: Dictionary = {
	"id": "atc_flight_report",
	"pos": Vector3(46.0, 15.32, -277.20),
	"rad": 3.4,
	"prompt": "[E] Nghe Báo Cáo Không Lưu Sân Bay",
}
var _nearby_room_interactable: Dictionary = {}
var _nearby_seat: Dictionary = {}
var _nearby_rope_ladder_csb: bool = false
var _rhib_hud_sync_accum: float = 0.0
var _last_prompt_text: String = ""
var _last_prompt_visible: bool = false
var _last_chauffeur_prompt_visible: bool = false
var _last_secondary_prompt_text: String = ""
var _chauffeur_status_accum: float = 0.0
var _scan_timer: float = 0.0
var _touch_move_cache: Vector2 = Vector2.ZERO
var _interactable_vehicles: Array[Node] = []
var _interactable_stations: Array[Node] = []
var _capturing_photo: bool = false
var _far_cull_accum: float = 0.0
var _far_island_culled: bool = false
var _tablet_3d_culled: bool = false
var _joystick_customizer: JoystickCustomizerOverlay = null
var _customizer_return_target: String = ""
var _title_scenic_cam: Camera3D = null
var _title_cam_base_yaw: float = 0.0
var _title_cam_base_pitch: float = -0.05
var _title_cam_time: float = 0.0
var _has_started_session: bool = false
var _applied_gfx_quality: int = -1
var _applied_res_3d_scale: float = -1.0
var _applied_fps_cap: int = -1
var _applied_ocean_fast: int = -1


func _ready() -> void:
	if _world_env != null and _world_env.environment != null and _world_env.environment.sky != null:
		_sky_mat = _world_env.environment.sky.sky_material as ShaderMaterial

	_build_hardware_occluder()
	WorldBuilderUtils.merge_island_static_batches(
		[_island, _naval_dockyard, _mainland_port, _fishing_town, _marine_base, _commander_residence, _airfield_uav],
		_nav_region
	)
	_build_exterior_door_markers()
	_setup_post_storm_rainbow()
	_dk1_resupply_heli = DK1ResupplyHeli.new()
	_dk1_resupply_heli.name = "DK1ResupplyHeli"
	add_child(_dk1_resupply_heli)
	_setup_csb_rhib_cano()
	_setup_missile_defense_systems()
	if _island != null and is_instance_valid(_island) and _island.has_method("get_atc_console_world_pos"):
		_atc_console_spot["pos"] = _island.get_atc_console_world_pos()
	_register_interior_context()
	_register_command_manager()
	_register_wave6_systems()
	_setup_sit_chill_controller()
	_setup_commander_drone()
	_setup_minigames()
	_setup_rain_particles()
	_cache_interactables()
	call_deferred("_cache_interactables")
	_connect_ui_and_player()
	_connect_world_announcements()
	_apply_graphics_profile()
	if not GameState.settings_changed.is_connected(_apply_graphics_profile):
		GameState.settings_changed.connect(_apply_graphics_profile)
	_sync_atmosphere(true)
	_setup_title_screen()

	if OS.get_cmdline_user_args().has("--bake-navmesh"):
		call_deferred("_run_offline_navmesh_bake")
	for arg in OS.get_cmdline_user_args():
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
		_csb8002,
		_csb_rhib_cano,
		_missile_sim,
		_casa212,
		_helicopter,
		_dk1_resupply_heli,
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
		_helicopter,
		_csb8002
	)
	if _dk1_resupply_heli != null:
		_dk1_resupply_heli.setup_world_refs(_helicopter, _dk1_platform)
		IslandCommandManager.register_dk1_resupply_heli(_dk1_resupply_heli)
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
		AudioManager.attach_spatial_sources(_commander_jeep, _helicopter, _casa212, _cq_boat, _csb8002, _ssn189)
	if SaveManager != null:
		SaveManager.register_world_refs(_player, _commander_jeep, _cq_boat, _ssn189, _surface_fleet, _helicopter, _csb8002)
	if _airfield_uav != null:
		_airfield_uav.setup_gate_targets(_player, _commander_jeep, _island_traffic)


func _setup_sit_chill_controller() -> void:
	_sit_chill = SitChillController.new()
	_sit_chill.name = "SitChillController"
	add_child(_sit_chill)
	_sit_chill.setup(_player, _hud)
	_sit_chill.sit_started.connect(_on_sit_chill_started)
	_sit_chill.sit_ended.connect(_on_sit_chill_ended)
	_sit_chill.quick_photo_requested.connect(_on_sit_chill_photo_requested)


func _setup_commander_drone() -> void:
	if _uav_hud == null:
		_uav_hud = UAVPilotHUD.new()
		_uav_hud.name = "UAVPilotHUD"
		add_child(_uav_hud)
	_commander_drone = CommanderDrone.new()
	_commander_drone.name = "CommanderDrone"
	add_child(_commander_drone)
	if not _commander_drone.drone_recalled.is_connected(_on_commander_drone_recalled):
		_commander_drone.drone_recalled.connect(_on_commander_drone_recalled)
	if not _commander_drone.drone_mode_changed.is_connected(_on_commander_drone_mode_changed):
		_commander_drone.drone_mode_changed.connect(_on_commander_drone_mode_changed)


func _setup_csb_rhib_cano() -> void:
	_csb_rhib_cano = CSBRhibCano.new()
	_csb_rhib_cano.name = "CSBRhibCano"
	add_child(_csb_rhib_cano)
	if _csb8002 != null and is_instance_valid(_csb8002):
		_csb_rhib_cano.bind_carrier(_csb8002)


func _setup_missile_defense_systems() -> void:
	_missile_sim = MissileDefenseSimulator.new()
	_missile_sim.name = "MissileDefenseSimulator"
	add_child(_missile_sim)
	if _marine_base != null and is_instance_valid(_marine_base):
		_missile_sim.bind_marine_base(_marine_base)
	_missile_sim.bind_world_aircraft_sources(
		_airfield_uav,
		_casa212,
		_helicopter,
		_dk1_resupply_heli,
		_csb8002
	)
	_defense_hud = DefenseFireControlHUD.new()
	_defense_hud.name = "DefenseFireControlHUD"
	add_child(_defense_hud)
	_defense_hud.bind_simulator(_missile_sim)
	if not _defense_hud.live_cam_entered.is_connected(_on_defense_live_cam_entered):
		_defense_hud.live_cam_entered.connect(_on_defense_live_cam_entered)
	if not _defense_hud.live_cam_exited.is_connected(_on_defense_live_cam_exited):
		_defense_hud.live_cam_exited.connect(_on_defense_live_cam_exited)
	if not _defense_hud.console_closed.is_connected(_on_defense_console_closed):
		_defense_hud.console_closed.connect(_on_defense_console_closed)
	if not _defense_hud.toast_requested.is_connected(_on_defense_toast_requested):
		_defense_hud.toast_requested.connect(_on_defense_toast_requested)


func _setup_minigames() -> void:
	_fishing_minigame = FISHING_MINIGAME_SCRIPT.new() as Node3D
	_fishing_minigame.name = "FishingMinigame"
	add_child(_fishing_minigame)
	_fishing_minigame.connect("minigame_started", _on_minigame_started)
	_fishing_minigame.connect("minigame_finished", _on_minigame_finished)

	_volleyball_minigame = VOLLEYBALL_MINIGAME_SCRIPT.new() as Node3D
	_volleyball_minigame.name = "VolleyballMinigame"
	add_child(_volleyball_minigame)
	_volleyball_minigame.connect("minigame_started", _on_minigame_started)
	_volleyball_minigame.connect("minigame_finished", _on_minigame_finished)

	_guitar_minigame = GUITAR_MINIGAME_SCRIPT.new() as Node3D
	_guitar_minigame.name = "GuitarMinigame"
	add_child(_guitar_minigame)
	_guitar_minigame.connect("minigame_started", _on_minigame_started)
	_guitar_minigame.connect("minigame_finished", _on_minigame_finished)


func is_any_minigame_active() -> bool:
	if _fishing_minigame != null and is_instance_valid(_fishing_minigame) and bool(_fishing_minigame.call("is_active")):
		return true
	if _volleyball_minigame != null and is_instance_valid(_volleyball_minigame) and bool(_volleyball_minigame.call("is_active")):
		return true
	if _guitar_minigame != null and is_instance_valid(_guitar_minigame) and bool(_guitar_minigame.call("is_active")):
		return true
	return false


func _stop_any_active_minigame() -> void:
	if _fishing_minigame != null and is_instance_valid(_fishing_minigame) and bool(_fishing_minigame.call("is_active")):
		_fishing_minigame.call("stop_minigame")
	if _volleyball_minigame != null and is_instance_valid(_volleyball_minigame) and bool(_volleyball_minigame.call("is_active")):
		_volleyball_minigame.call("stop_minigame")
	if _guitar_minigame != null and is_instance_valid(_guitar_minigame) and bool(_guitar_minigame.call("is_active")):
		_guitar_minigame.call("stop_minigame")


func _prepare_for_minigame() -> void:
	exit_active_aerial_mode(true)
	if _sit_chill != null and _sit_chill.is_sitting():
		_sit_chill.stand_up(true)
	if _active_vehicle != null and is_instance_valid(_active_vehicle):
		_exit_active_vehicle()
	if _hud != null:
		if _hud.is_photo_mode_open():
			_hud.close_photo_mode()
		_hud.close_npc_dialogue()
		_hud.close_modal()


func _start_fishing_minigame(spot_id: String, spot_pos: Vector3, sea_yaw: float = PI) -> void:
	if is_any_minigame_active() or _fishing_minigame == null:
		return
	_prepare_for_minigame()
	_fishing_minigame.call("start_minigame", _player, {
		"spot_id": spot_id,
		"spot_pos": spot_pos,
		"sea_yaw": sea_yaw,
	})


func _start_volleyball_minigame() -> void:
	if is_any_minigame_active() or _volleyball_minigame == null:
		return
	_prepare_for_minigame()
	_volleyball_minigame.call("start_minigame", _player, {
		"court_center": Vector3(-16.0, 2.52, -153.0),
		"living_ai": _living_ai,
	})


func _start_guitar_minigame(context: Dictionary) -> void:
	if is_any_minigame_active() or _guitar_minigame == null:
		return
	_prepare_for_minigame()
	var stage_pos: Vector3 = context.get("stage_world_pos", Vector3(0.0, -179.55, -3.55)) as Vector3
	var stage_yaw: float = float(context.get("stage_yaw", PI))
	var room_root: Node3D = context.get("room_root", InteriorManager.current_room) as Node3D
	_guitar_minigame.call("start_minigame", _player, {
		"stage_world_pos": stage_pos,
		"stage_yaw": stage_yaw,
		"room_root": room_root,
	})


func _on_minigame_started() -> void:
	_touch_move_cache = Vector2.ZERO
	_nearby_target = null
	_nearby_npc = null
	_nearby_door = {}
	_nearby_life_spot = {}
	_nearby_room_interactable = {}
	_nearby_seat = {}
	_last_prompt_visible = false
	_last_prompt_text = ""
	_last_chauffeur_prompt_visible = false
	GameState.has_interact_prompt = false
	if _hud != null:
		_hud.set_interact_prompt("", false)
		_hud.set_chauffeur_board_prompt("", false)
		_hud.set_call_jeep_visible(false)
		_hud.set_minigame_hidden(true)
	if _player != null and is_instance_valid(_player):
		_player.suppress_weather_hotkey_g = true


func _on_minigame_finished(summary: Dictionary) -> void:
	if _hud != null:
		_hud.set_minigame_hidden(false)
		_hud.set_hud_mode("foot")
		_hud.set_interior_mode(InteriorManager.is_inside_interior)
	if _player != null and is_instance_valid(_player):
		_player.suppress_weather_hotkey_g = false
		if _active_vehicle == null and not _player.is_player_active():
			_player.set_player_active(true)
		if _active_vehicle == null and _player._camera != null and is_instance_valid(_player._camera):
			_player._camera.current = true
			_player._camera.make_current()
		if _hud != null:
			_hud.set_camera_mode_label(_player.is_third_person)
	_last_prompt_visible = false
	_last_prompt_text = ""
	_last_chauffeur_prompt_visible = false
	GameState.has_interact_prompt = false
	_scan_timer = PROXIMITY_SCAN_INTERVAL
	_scan_nearby_interactables()

	if _hud != null and not summary.is_empty():
		var toast := str(summary.get("toast", ""))
		if not toast.is_empty():
			_hud.show_toast(toast, 5.2)
		elif str(summary.get("minigame", "")) == "fishing":
			var cnt := int(summary.get("caught_count", 0))
			if cnt > 0:
				var w_kg := float(summary.get("total_weight_kg", 0.0))
				_hud.show_toast("[CÂU CÁ] Kết thúc buổi câu: %d con (%.1fkg)! Về Bếp Nhà Riêng nấu món cá tươi nhé!" % [cnt, w_kg], 5.4)
		elif str(summary.get("minigame", "")) == "volleyball" and bool(summary.get("completed", false)):
			var sp := int(summary.get("player_score", 0))
			var so := int(summary.get("opponent_score", 0))
			_hud.show_toast("[THỂ THAO] Kết thúc trận Bóng Chuyền 3v3 (%d–%d)! Toàn đảo rộn vang tiếng cổ vũ!" % [sp, so], 4.8)


func _get_life_spot_prompt(spot: Dictionary) -> String:
	var sid := str(spot.get("id", ""))
	if sid == "volleyball_court":
		var tod := GameState.time_of_day
		if tod >= 16.0 and tod <= 17.75:
			return "[E] Đánh Bóng Chuyền 3v3 (Giờ Thể Thao!)"
		elif tod >= 6.0 and tod <= 19.0:
			return "[E] Đánh Bóng Chuyền 3v3"
		else:
			return "[E] Sân Bóng Chuyền (Mở 06:00–19:00)"
	return str(spot.get("prompt", ""))


func _on_life_event_announced(msg: String) -> void:
	if _hud != null:
		_hud.show_toast(msg, 5.4)


func _setup_title_screen() -> void:
	if _title_scenic_cam == null:
		_title_scenic_cam = Camera3D.new()
		_title_scenic_cam.name = "TitleScenicCamera"
		_title_scenic_cam.fov = 52.0
		_title_scenic_cam.near = 0.25
		_title_scenic_cam.far = 6500.0
		add_child(_title_scenic_cam)
		# Overlooks Commander's Residence harbor promenade framing Kilo 636 HQ-182, Molniya piers & CSB 8002 at 06:45 sunrise!
		_title_scenic_cam.look_at_from_position(Vector3(117.6, 6.2, -112.0), Vector3(106.0, 2.6, 28.0), Vector3.UP)
		_title_cam_base_pitch = _title_scenic_cam.rotation.x
		_title_cam_base_yaw = _title_scenic_cam.rotation.y
		_title_scenic_cam.current = false
	if _title_screen == null:
		return
	if not _title_screen.new_game_requested.is_connected(_on_title_new_game):
		_title_screen.new_game_requested.connect(_on_title_new_game)
	if not _title_screen.continue_game_requested.is_connected(_on_title_continue_game):
		_title_screen.continue_game_requested.connect(_on_title_continue_game)
	if _title_screen.has_signal("joystick_customizer_requested") and not _title_screen.joystick_customizer_requested.is_connected(_on_title_joystick_customizer_requested):
		_title_screen.joystick_customizer_requested.connect(_on_title_joystick_customizer_requested)
	if OS.get_cmdline_user_args().has("--skip-title"):
		dismiss_title_screen()
	else:
		GameState.title_screen_open = true
		GameState.release_mouse_capture()
		_hud.set_hud_mode("title")
		_activate_title_scenic_camera(true)


func _activate_title_scenic_camera(active: bool) -> void:
	if _title_scenic_cam != null and is_instance_valid(_title_scenic_cam):
		_title_scenic_cam.current = active
	if active:
		_title_cam_time = 0.0
		if _player != null and is_instance_valid(_player):
			_player.set_player_active(false)
	else:
		if _active_vehicle == null and _active_aerial_mode.is_empty() and _player != null and is_instance_valid(_player):
			_player.set_player_active(true)


func _on_title_joystick_customizer_requested() -> void:
	_open_joystick_customizer("title")


func _open_joystick_customizer(return_target: String) -> void:
	if _joystick_customizer == null:
		return
	_customizer_return_target = return_target
	if return_target == "tablet":
		if _tablet != null:
			_tablet.visible = false
		_set_tablet_background_cull(false)
	elif return_target == "title":
		if _title_screen != null and _title_screen.has_method("set_temporarily_hidden_for_customizer"):
			_title_screen.set_temporarily_hidden_for_customizer(true)
	_joystick_customizer.open_customizer()


func _on_joystick_customizer_closed() -> void:
	var target := _customizer_return_target
	_customizer_return_target = ""
	if target == "tablet":
		if _tablet != null:
			_tablet.visible = true
			_tablet.select_tab(4)
		_set_tablet_background_cull(true)
	elif target == "title":
		if _title_screen != null and _title_screen.has_method("set_temporarily_hidden_for_customizer"):
			_title_screen.set_temporarily_hidden_for_customizer(false)


func _return_to_main_menu() -> void:
	if InteriorManager.is_transitioning:
		return
	# Persist gameplay progress BEFORE tearing down vehicles/interiors, then disable background auto-save & interior-exit autosave!
	if SaveManager != null:
		SaveManager.save_game("return_main_menu")
		SaveManager.set_gameplay_started(false)
	if _tablet != null and _tablet.is_tablet_open():
		_tablet.close_tablet()
	_cleanup_v604_active_systems(false)
	_stop_any_active_minigame()
	exit_active_aerial_mode(true)
	if _commander_jeep != null and is_instance_valid(_commander_jeep):
		_commander_jeep.cancel_orderly()
	if _sit_chill != null and _sit_chill.is_sitting():
		_sit_chill.stand_up(true)
	if InteriorManager.is_inside_interior:
		InteriorManager.suppress_next_exit_autosave = true
		await InteriorManager.exit_to_island(true)
		InteriorManager.suppress_next_exit_autosave = false
	if _ssn189 != null and is_instance_valid(_ssn189):
		_ssn189.clear_interior_walk_and_throttle()
	if _active_vehicle != null:
		_exit_active_vehicle()
	_hud.close_npc_dialogue()
	_hud.close_modal()
	if _hud.is_photo_mode_open():
		_hud.close_photo_mode()
	GameState.title_screen_open = true
	GameState.release_mouse_capture()
	_hud.set_hud_mode("title")
	_activate_title_scenic_camera(true)
	_sync_atmosphere(true)
	_sync_far_island_detail_culling()
	if _title_screen != null and _title_screen.has_method("reopen_main_menu"):
		_title_screen.reopen_main_menu()


func dismiss_title_screen() -> void:
	if _title_screen != null and _title_screen.is_open:
		_title_screen.dismiss_immediate()
	GameState.title_screen_open = false
	_has_started_session = true
	_activate_title_scenic_camera(false)
	_hud.set_hud_mode("foot")
	if SaveManager != null:
		SaveManager.mark_gameplay_started()


func _reset_world_for_new_game() -> void:
	GameState.reset_session_for_new_game()
	if IslandCommandManager != null:
		for t in IslandCommandManager.civic_tasks:
			t["status"] = "active"
		IslandCommandManager._last_urgent_supply_day = -1
		IslandCommandManager.clear_garrison_order_silent()
		IslandCommandManager.civic_tasks_changed.emit()
	if IslandLifeEvents != null:
		IslandLifeEvents.import_save_dict({"unlocked_diary_ids": ["d01"]})
	if _player != null and is_instance_valid(_player):
		_player.teleport_to(Vector3(116.8, 2.95, -119.6), 2.799)
	if _commander_jeep != null and is_instance_valid(_commander_jeep):
		_commander_jeep.cancel_orderly()
		if _commander_jeep is RigidBody3D:
			(_commander_jeep as RigidBody3D).linear_velocity = Vector3.ZERO
			(_commander_jeep as RigidBody3D).angular_velocity = Vector3.ZERO
		_commander_jeep.global_position = CommanderJeep.SPAWN_POS
		_commander_jeep.rotation = Vector3(0.0, CommanderJeep.SPAWN_YAW, 0.0)
	if _cq_boat != null and is_instance_valid(_cq_boat):
		_cq_boat.global_position = CQBoat.BERTH_POS
		_cq_boat.set("_yaw", CQBoat.BERTH_YAW)
		_cq_boat.rotation = Vector3(0.0, CQBoat.BERTH_YAW, 0.0)
		_cq_boat.set("_speed_mps", 0.0)
		_cq_boat.set("_auto_docking", false)
		_cq_boat.set("_gps_autopilot", false)
		var cq_gps: Variant = _cq_boat.get("_gps_route")
		if cq_gps is Array:
			(cq_gps as Array).clear()
		var cq_dock: Variant = _cq_boat.get("_dock_route")
		if cq_dock is Array:
			(cq_dock as Array).clear()
	if _ssn189 != null and is_instance_valid(_ssn189):
		_ssn189.clear_interior_walk_and_throttle()
		_ssn189.global_position = SSN189Submarine.BERTH_POS
		_ssn189.set("_yaw", SSN189Submarine.BERTH_YAW)
		_ssn189.rotation = Vector3(0.0, SSN189Submarine.BERTH_YAW, 0.0)
		_ssn189.set("_current_depth", 0.0)
		_ssn189.set("_target_depth", 0.0)
		_ssn189.set("_speed_mps", 0.0)
		if _ssn189.has_method("restore_autopilot_state"):
			_ssn189.call("restore_autopilot_state", {
				"autopilot": false,
				"ap_phase": 0,
				"ap_wp_idx": 0,
				"ap_route_id": "patrol",
				"ap_mission_label": "Neo Quân Cảng",
			})
	if _csb8002 != null and is_instance_valid(_csb8002) and _csb8002.has_method("restore_save_state"):
		_csb8002.call("restore_save_state", {
			"moored": true,
			"autopilot": false,
			"ap_mode": "",
			"ap_phase": 0,
			"ap_label": "Neo Cầu Cảng 3",
		})
	_cleanup_v604_active_systems(true)
	if _helicopter != null and is_instance_valid(_helicopter):
		_helicopter.set("_current_pad", 0)
		_helicopter.set("_flight_mode", 0)
		_helicopter.set("_cur_speed_mps", 0.0)
		_helicopter.set("_rotor_rpm", 0.08)
		_helicopter.global_position = HelicopterEC225.PAD_TRUONG_SA
	if _surface_fleet != null and is_instance_valid(_surface_fleet):
		_surface_fleet.set("_hq561_urgent_timer", 0.0)
	if _rainbow_mesh != null:
		_rainbow_mesh.visible = false
	if _living_ai != null and _living_ai.has_method("apply_schedule_for_hour"):
		_living_ai.call("apply_schedule_for_hour", 6.75, true)
	_sync_atmosphere(true)
	_update_rain_particles()
	_sync_far_island_detail_culling()


func _on_title_new_game() -> void:
	var returning := _has_started_session
	_has_started_session = true
	GameState.title_screen_open = false
	_activate_title_scenic_camera(false)
	if returning:
		_reset_world_for_new_game()
	else:
		_cleanup_v604_active_systems(false)
	_hud.set_hud_mode("foot")
	if SaveManager != null:
		SaveManager.mark_gameplay_started()
	if IslandLifeEvents != null:
		IslandLifeEvents.unlock_diary("d01")
	if GameState.iphone_test_mode:
		_hud.show_toast("[HỆ THỐNG] Chế độ Test iPhone: Joystick Cố Định (tùy chỉnh trong Cài Đặt) · Vuốt màn hình xoay Camera · [F3] Analog FPS!", 6.0)
	else:
		_hud.show_toast("[CHỈ HUY] 06:45 — Chào mừng Thủ Trưởng! Phía trước hiên nhà là tàu ngầm Kilo 636 HQ-182 neo uy nghi.", 5.5)


func _on_title_continue_game() -> void:
	_has_started_session = true
	GameState.title_screen_open = false
	_activate_title_scenic_camera(false)
	_hud.set_hud_mode("foot")
	if SaveManager != null and SaveManager.load_game():
		if GameState.iphone_test_mode:
			_hud.show_toast("[HỆ THỐNG] Test iPhone (Ngày %d · %s): Joystick Cố Định · Vuốt màn hình xoay Camera · [F3] Đồng hồ Analog!" % [GameState.day_count, GameState.get_time_string()], 5.8)
		else:
			_hud.show_toast("[LƯU GAME] Chào mừng trở lại! Đã khôi phục tiến trình Ngày %d · %s." % [GameState.day_count, GameState.get_time_string()], 4.8)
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
		_rainbow_mesh.visible = active and (not InteriorManager.is_inside_interior or InteriorManager.is_external_uav_pilot_view_active())


func _build_exterior_door_markers() -> void:
	# V2.1: Subtle, compact proximity brass threshold ring (0 DC when > 12m from any door, never clutters skyline!)
	var ring_mesh := TorusMesh.new()
	ring_mesh.inner_radius = 0.34
	ring_mesh.outer_radius = 0.44
	ring_mesh.rings = 18
	ring_mesh.ring_segments = 8

	_door_marker_mat = StandardMaterial3D.new()
	_door_marker_mat.albedo_color = Color(0.95, 0.80, 0.34, 0.65)
	_door_marker_mat.roughness = 0.32
	_door_marker_mat.metallic = 0.55
	_door_marker_mat.emission_enabled = true
	_door_marker_mat.emission = Color(1.0, 0.82, 0.30)
	_door_marker_mat.emission_energy_multiplier = 0.85
	_door_marker_mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	ring_mesh.material = _door_marker_mat

	var mi := MeshInstance3D.new()
	mi.name = "DoorThresholdMarkers"
	mi.mesh = ring_mesh
	mi.scale = Vector3(1.0, 0.32, 1.0)
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	mi.visible = false
	add_child(mi)
	_door_markers_mm = mi


func _update_proximity_door_marker(player_pos: Vector3) -> void:
	if _door_markers_mm == null or not is_instance_valid(_door_markers_mm):
		return
	if InteriorManager.is_inside_interior:
		_door_markers_mm.visible = false
		return
	var best_dist_sq := 144.0 # 12.0m proximity threshold
	var best_pos := Vector3.ZERO
	var found := false
	for door in InteriorManager.get_exterior_doors():
		if str(door.get("id", "")) == "submarine_interior" and not _is_kilo636_at_pier_for_boarding():
			continue
		var dpos: Vector3 = door["door_pos"]
		var d2 := player_pos.distance_squared_to(dpos)
		if d2 < best_dist_sq:
			best_dist_sq = d2
			best_pos = dpos
			found = true
	_door_markers_mm.visible = found
	if found:
		_door_markers_mm.global_position = best_pos + Vector3(0.0, 0.025, 0.0)
		if _door_marker_mat != null:
			var fade := clampf(1.0 - (sqrt(best_dist_sq) / 12.0), 0.15, 1.0)
			_door_marker_mat.albedo_color.a = fade * 0.68
			_door_marker_mat.emission_energy_multiplier = fade * 0.90


func _on_interior_entered(building_id: String, _room_node: Node3D, _slots: Array) -> void:
	_far_island_culled = false
	_tablet_3d_culled = false
	if _active_aerial_mode == "drone":
		exit_active_aerial_mode(true)
	if _commander_jeep != null and is_instance_valid(_commander_jeep):
		_commander_jeep.cancel_orderly()
	if _sit_chill != null and _sit_chill.is_sitting():
		_sit_chill.stand_up(true)
	_nearby_target = null
	_nearby_npc = null
	_nearby_door = {}
	_nearby_life_spot = {}
	_nearby_room_interactable = {}
	_nearby_seat = {}
	_last_prompt_visible = false
	_last_prompt_text = ""
	_last_chauffeur_prompt_visible = false
	GameState.has_interact_prompt = false
	_hud.set_interact_prompt("", false)
	_hud.set_chauffeur_board_prompt("", false)
	_hud.set_call_jeep_visible(false)
	_hud.set_interior_mode(true)
	if _player != null:
		_player.suppress_weather_hotkey_g = false
	_update_rain_particles()
	_scan_timer = PROXIMITY_SCAN_INTERVAL
	_scan_nearby_interactables()

	# Organic civic task completion on visiting key island buildings (gifts require room interaction or talking to NPC!)
	if building_id == "school" or building_id == "medical_clinic":
		IslandCommandManager.complete_civic_task("visit_school_clinic")
	elif building_id == "seafood_house":
		IslandCommandManager.complete_civic_task("fishermen_lock")


func _is_kilo636_at_pier_for_boarding() -> bool:
	if _ssn189 == null or not is_instance_valid(_ssn189):
		return false
	if _ssn189.has_method("is_near_berth_surface"):
		return bool(_ssn189.call("is_near_berth_surface", 28.0, 1.5, 0.8))
	var d_berth := Vector2(_ssn189.global_position.x - SSN189Submarine.BERTH_POS.x, _ssn189.global_position.z - SSN189Submarine.BERTH_POS.z).length()
	var dep := float(_ssn189.get("_current_depth"))
	var spd := absf(float(_ssn189.get("_speed_mps")))
	return d_berth < 28.0 and dep < 1.5 and spd < 0.8


func _on_interior_exited(_building_id: String) -> void:
	var skip_exit_side_effects := InteriorManager.suppress_next_exit_autosave
	if _sit_chill != null and _sit_chill.is_sitting():
		_sit_chill.stand_up(true)
	if not skip_exit_side_effects and _ssn189 != null and is_instance_valid(_ssn189):
		_ssn189.clear_interior_walk_and_throttle()
	_nearby_target = null
	_nearby_npc = null
	_nearby_door = {}
	_nearby_life_spot = {}
	_nearby_room_interactable = {}
	_nearby_seat = {}
	_last_prompt_visible = false
	_last_prompt_text = ""
	_last_chauffeur_prompt_visible = false
	GameState.has_interact_prompt = false
	_hud.set_interact_prompt("", false)
	_hud.set_chauffeur_board_prompt("", false)
	_hud.set_interior_mode(false)
	if _player != null:
		_player.suppress_weather_hotkey_g = false
	_sync_atmosphere(true)
	_update_rain_particles()
	_apply_detail_cull_state()
	_sync_far_island_detail_culling()
	if _rainbow_mesh != null and IslandLifeEvents != null:
		_rainbow_mesh.visible = (IslandLifeEvents.storm_stage == 4)
	if not skip_exit_side_effects:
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
	if _csb8002 != null and is_instance_valid(_csb8002) and not _interactable_vehicles.has(_csb8002):
		_interactable_vehicles.append(_csb8002)
	if _csb_rhib_cano != null and is_instance_valid(_csb_rhib_cano) and not _interactable_vehicles.has(_csb_rhib_cano):
		_interactable_vehicles.append(_csb_rhib_cano)
	for s in tree.get_nodes_in_group("interactable_stations"):
		if is_instance_valid(s):
			_interactable_stations.append(s)


func _unhandled_key_input(event: InputEvent) -> void:
	if GameState.is_gameplay_input_blocked() or is_any_minigame_active():
		return
	if event is InputEventKey and event.pressed and not event.echo:
		if not _active_aerial_mode.is_empty():
			if event.keycode == KEY_ESCAPE:
				if _active_aerial_mode == "uav":
					_exit_uav01_pilot_mode()
				else:
					_request_exit_commander_drone()
				get_viewport().set_input_as_handled()
			elif event.keycode == KEY_F6 and _active_aerial_mode == "drone":
				_request_exit_commander_drone()
				get_viewport().set_input_as_handled()
			return
		if event.keycode == KEY_F6:
			if (_active_vehicle == null or _active_vehicle == _csb8002) and not InteriorManager.is_inside_interior and not _defense_live_cam_active and not (_sit_chill != null and _sit_chill.is_sitting()):
				_deploy_commander_drone()
				get_viewport().set_input_as_handled()
			return
		if _defense_live_cam_active:
			return
		if _sit_chill != null and _sit_chill.is_sitting():
			if event.keycode == KEY_E or event.keycode == KEY_SPACE or event.keycode == KEY_ESCAPE:
				_sit_chill.stand_up()
				get_viewport().set_input_as_handled()
			return
		if _is_active_vehicle_in_chauffeur_mode():
			if event.keycode == KEY_E or event.keycode == KEY_F:
				_exit_active_vehicle()
				get_viewport().set_input_as_handled()
				return
			elif event.keycode >= KEY_1 and event.keycode <= KEY_8:
				_on_chauffeur_dest_selected(event.keycode - KEY_1)
				get_viewport().set_input_as_handled()
				return
		if event.keycode == KEY_E:
			_handle_interact()
			get_viewport().set_input_as_handled()
		elif event.keycode == KEY_G and _active_vehicle == null and not InteriorManager.is_inside_interior:
			if _nearby_target == _commander_jeep and _commander_jeep != null:
				_enter_vehicle_as_chauffeur(_commander_jeep)
				get_viewport().set_input_as_handled()
			elif _nearby_target == _csb_rhib_cano and _csb_rhib_cano != null and _csb_rhib_cano.is_deployed():
				_enter_vehicle_as_chauffeur(_csb_rhib_cano)
				get_viewport().set_input_as_handled()
			elif not _nearby_door.is_empty() and str(_nearby_door.get("id", "")) == "submarine_interior" and _ssn189 != null:
				_enter_vehicle(_ssn189)
				get_viewport().set_input_as_handled()
		elif event.keycode == KEY_C and _active_vehicle == null and InteriorManager.is_inside_interior and InteriorManager.current_building_id == "submarine_interior" and not InteriorManager.is_transitioning:
			if _hud != null and _hud.is_photo_mode_open():
				_hud.close_photo_mode()
			_return_to_kilo636_exterior()
			get_viewport().set_input_as_handled()


func _process(delta: float) -> void:
	if GameState.title_screen_open and _title_scenic_cam != null and is_instance_valid(_title_scenic_cam) and _title_scenic_cam.current:
		_title_cam_time += delta
		var sway_rad := sin(_title_cam_time * 0.24) * deg_to_rad(3.5)
		_title_scenic_cam.rotation = Vector3(_title_cam_base_pitch, _title_cam_base_yaw + sway_rad, 0.0)
	_sync_atmosphere()
	_update_rain_particles()
	_far_cull_accum += delta
	if _far_cull_accum >= 0.35:
		_far_cull_accum = 0.0
		_sync_far_island_detail_culling()

	if _active_vehicle == null and _active_aerial_mode.is_empty() and not _defense_live_cam_active and not is_any_minigame_active():
		_scan_timer += delta
		if _scan_timer >= PROXIMITY_SCAN_INTERVAL:
			_scan_timer = 0.0
			_scan_nearby_interactables()
	elif _active_vehicle != null:
		# Keep player position & Chauffeur HUD telemetry live while Orderly / Coxswain drives Thủ Trưởng!
		if _is_active_vehicle_in_chauffeur_mode():
			if _player != null and is_instance_valid(_player) and _active_vehicle is Node3D:
				_player.global_position = (_active_vehicle as Node3D).global_position
			_chauffeur_status_accum += delta
			if _chauffeur_status_accum >= 0.15:
				_chauffeur_status_accum = 0.0
				_hud.set_chauffeur_status(
					str(_active_vehicle.call("get_orderly_status_text")),
					int(_active_vehicle.call("get_active_destination_index"))
				)
		elif _active_vehicle == _csb8002 and _active_aerial_mode.is_empty():
			_rhib_hud_sync_accum += delta
			if _rhib_hud_sync_accum >= 0.22:
				_rhib_hud_sync_accum = 0.0
				_sync_csb8002_rhib_hud_state()

		# Check Personal Offshore Boat Rescue & Abyssal Shipwreck Discovery when sailing!
		var vpos := (_active_vehicle as Node3D).global_position if _active_vehicle is Node3D else _player.global_position
		if (_active_vehicle == _cq_boat or _active_vehicle == _ssn189 or _active_vehicle == _csb8002 or _active_vehicle == _csb_rhib_cano) and IslandLifeEvents != null:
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
	if _hud.has_method("bind_submarine_ref"):
		_hud.bind_submarine_ref(_ssn189)
	_hud.set_camera_mode_label(_player.is_third_person)
	_tablet.bind_player(_player)

	_player.camera_mode_changed.connect(_hud.set_camera_mode_label)
	_player.commander_saluted.connect(_on_commander_saluted)
	if _player.has_signal("swimming_changed") and _hud.has_method("set_swimming_indicator"):
		_player.swimming_changed.connect(_hud.set_swimming_indicator)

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
	_hud.photo_mode_opened.connect(_on_photo_mode_opened)
	_hud.photo_mode_closed.connect(_on_photo_mode_closed)
	_hud.call_jeep_pressed.connect(_on_call_jeep_pressed)
	_hud.chauffeur_board_pressed.connect(_on_secondary_board_pressed)
	_hud.sit_chill_stand_pressed.connect(_on_sit_chill_stand_pressed)
	_hud.sit_chill_photo_pressed.connect(_on_sit_chill_photo_requested)
	_hud.chauffeur_dest_selected.connect(_on_chauffeur_dest_selected)
	_hud.chauffeur_exit_pressed.connect(_exit_active_vehicle)
	_hud.chauffeur_camera_toggle_pressed.connect(_on_toggle_camera)
	if _hud.has_signal("flycam_requested"):
		_hud.flycam_requested.connect(_deploy_commander_drone)
	if _hud.has_signal("return_to_kilo_exterior_pressed"):
		_hud.return_to_kilo_exterior_pressed.connect(_return_to_kilo636_exterior)
	if not GameState.gps_changed.is_connected(_on_gps_changed):
		GameState.gps_changed.connect(_on_gps_changed)

	# VehicleHUD signals (Jeep / CQ-01 / EC-225)
	_vehicle_hud.exit_vehicle_pressed.connect(_exit_active_vehicle)
	_vehicle_hud.vehicle_action_pressed.connect(_on_vehicle_action_pressed)
	_vehicle_hud.camera_toggle_pressed.connect(_on_toggle_camera)
	_vehicle_hud.tablet_requested.connect(_open_tablet_tab)
	_vehicle_hud.photo_mode_requested.connect(func() -> void: _hud.open_photo_mode())
	if _vehicle_hud.has_signal("chauffeur_switch_requested"):
		_vehicle_hud.chauffeur_switch_requested.connect(_switch_driver_to_chauffeur)

	# SubmarineHUD signals (SSN-189 ONLY!)
	_sub_hud.submarine_action_pressed.connect(_on_vehicle_action_pressed)
	_sub_hud.throttle_selected.connect(func(v: float) -> void:
		if _ssn189 != null:
			_ssn189.set_throttle_override(v)
	)
	if _sub_hud.has_signal("rudder_changed"):
		_sub_hud.rudder_changed.connect(func(r: float) -> void:
			if _ssn189 != null and _ssn189.has_method("set_touch_rudder"):
				_ssn189.set_touch_rudder(r)
		)
	_sub_hud.depth_preset_selected.connect(func(d: float) -> void:
		if _ssn189 != null:
			_ssn189.set_target_depth(d)
			_hud.show_toast("Kilo 636 HQ-182 đặt mục tiêu độ sâu: -%.0fm!" % d)
	)
	_sub_hud.handover_to_xo_pressed.connect(_on_sub_handover_to_xo)
	_sub_hud.open_nautical_chart_pressed.connect(func() -> void: _open_tablet_tab(0))
	_sub_hud.exit_submarine_pressed.connect(_exit_active_vehicle)
	if _sub_hud.has_signal("enter_interior_walk_pressed"):
		_sub_hud.enter_interior_walk_pressed.connect(_enter_kilo636_interior_walk)
	if _ssn189 != null and _ssn189.has_signal("interior_walk_requested") and not _ssn189.interior_walk_requested.is_connected(_enter_kilo636_interior_walk):
		_ssn189.interior_walk_requested.connect(_enter_kilo636_interior_walk)

	# CSB8002HUD signals (Tàu CSB 8002 · DN-2000 ONLY!)
	if _csb8002 != null and _csb8002_hud != null:
		_csb8002.set_hud(_csb8002_hud)
		if _csb8002_hud.has_method("set_exploration_hud"):
			_csb8002_hud.set_exploration_hud(_hud)
		if not _csb8002_hud.action_pressed.is_connected(_csb8002.trigger_action):
			_csb8002_hud.action_pressed.connect(_csb8002.trigger_action)
		if not _csb8002_hud.throttle_selected.is_connected(_csb8002.set_throttle_override):
			_csb8002_hud.throttle_selected.connect(_csb8002.set_throttle_override)
		if _csb8002_hud.has_signal("rudder_changed") and not _csb8002_hud.rudder_changed.is_connected(_csb8002.set_touch_rudder):
			_csb8002_hud.rudder_changed.connect(_csb8002.set_touch_rudder)
		if _csb8002.has_signal("walk_mode_changed") and not _csb8002.walk_mode_changed.is_connected(_on_csb8002_walk_mode_changed):
			_csb8002.walk_mode_changed.connect(_on_csb8002_walk_mode_changed)
		if _csb8002.has_signal("gps_pin_needed") and not _csb8002.gps_pin_needed.is_connected(_on_marine_gps_pin_needed):
			_csb8002.gps_pin_needed.connect(_on_marine_gps_pin_needed)
		if not _csb8002_hud.tablet_requested.is_connected(_open_tablet_tab):
			_csb8002_hud.tablet_requested.connect(_open_tablet_tab)
		if not _csb8002_hud.photo_mode_requested.is_connected(_hud.open_photo_mode):
			_csb8002_hud.photo_mode_requested.connect(_hud.open_photo_mode)
		if not _csb8002_hud.exit_vessel_pressed.is_connected(_exit_active_vehicle):
			_csb8002_hud.exit_vessel_pressed.connect(_exit_active_vehicle)
		if _csb8002_hud.has_signal("deploy_drone_requested") and not _csb8002_hud.deploy_drone_requested.is_connected(_deploy_commander_drone):
			_csb8002_hud.deploy_drone_requested.connect(_deploy_commander_drone)
		if _csb8002_hud.has_signal("davit_toggle_requested") and not _csb8002_hud.davit_toggle_requested.is_connected(_on_csb_davit_toggle_requested):
			_csb8002_hud.davit_toggle_requested.connect(_on_csb_davit_toggle_requested)
		if _csb8002.has_signal("port_davit_panel_requested") and not _csb8002.port_davit_panel_requested.is_connected(_on_csb_davit_toggle_requested):
			_csb8002.port_davit_panel_requested.connect(_on_csb_davit_toggle_requested)

	if _csb_rhib_cano != null and is_instance_valid(_csb_rhib_cano):
		if _csb_rhib_cano.has_signal("gps_pin_needed") and not _csb_rhib_cano.gps_pin_needed.is_connected(_on_marine_gps_pin_needed):
			_csb_rhib_cano.gps_pin_needed.connect(_on_marine_gps_pin_needed)
		if _csb_rhib_cano.has_signal("hoist_requested") and not _csb_rhib_cano.hoist_requested.is_connected(_on_rhib_hoist_requested):
			_csb_rhib_cano.hoist_requested.connect(_on_rhib_hoist_requested)
		if _csb_rhib_cano.has_signal("davit_state_changed") and not _csb_rhib_cano.davit_state_changed.is_connected(_on_rhib_davit_state_changed):
			_csb_rhib_cano.davit_state_changed.connect(_on_rhib_davit_state_changed)

	if _ssn189 != null and _ssn189.has_signal("gps_pin_needed") and not _ssn189.gps_pin_needed.is_connected(_on_marine_gps_pin_needed):
		_ssn189.gps_pin_needed.connect(_on_marine_gps_pin_needed)
	if _cq_boat != null and _cq_boat.has_signal("gps_pin_needed") and not _cq_boat.gps_pin_needed.is_connected(_on_marine_gps_pin_needed):
		_cq_boat.gps_pin_needed.connect(_on_marine_gps_pin_needed)

	# UAVPilotHUD signals (UAV-01 Trinh Sát Biển Đảo & Flycam Cá Nhân Thủ Trưởng)
	if _uav_hud != null:
		if not _uav_hud.camera_mode_selected.is_connected(_on_uav_camera_mode_selected):
			_uav_hud.camera_mode_selected.connect(_on_uav_camera_mode_selected)
		if not _uav_hud.zoom_selected.is_connected(_on_uav_zoom_selected):
			_uav_hud.zoom_selected.connect(_on_uav_zoom_selected)
		if not _uav_hud.flight_mode_selected.is_connected(_on_uav_flight_mode_selected):
			_uav_hud.flight_mode_selected.connect(_on_uav_flight_mode_selected)
		if not _uav_hud.photo_requested.is_connected(_capture_aerial_photo):
			_uav_hud.photo_requested.connect(_capture_aerial_photo)
		if not _uav_hud.exit_uav_pressed.is_connected(_on_uav_exit_pressed):
			_uav_hud.exit_uav_pressed.connect(_on_uav_exit_pressed)

	# V6.0.2 Wave 3: Direct-Drag Joystick Customizer Overlay (layer = 48, shared by Main Menu & Tablet Tab 5)
	if _joystick_customizer == null:
		_joystick_customizer = JoystickCustomizerOverlay.new()
		_joystick_customizer.name = "JoystickCustomizerOverlay"
		add_child(_joystick_customizer)
		_joystick_customizer.customizer_closed.connect(_on_joystick_customizer_closed)

	# Register all sibling HUD layers on ExplorationHUD for bulletproof iOS real multi-touch hit-testing!
	if _hud != null and _hud.has_method("register_sibling_hud"):
		_hud.register_sibling_hud(_vehicle_hud)
		_hud.register_sibling_hud(_sub_hud)
		_hud.register_sibling_hud(_csb8002_hud)
		if _uav_hud != null:
			_hud.register_sibling_hud(_uav_hud)
		if _defense_hud != null:
			_hud.register_sibling_hud(_defense_hud)
		_hud.register_sibling_hud(_perf_analog_hud)
		if _joystick_customizer != null:
			_hud.register_sibling_hud(_joystick_customizer)

	# CommanderTablet signals
	_tablet.tablet_closed.connect(_on_tablet_closed)
	_tablet.tablet_toggle_requested.connect(_open_tablet_tab)
	_tablet.fast_travel_requested.connect(_on_fast_travel_requested)
	_tablet.save_requested.connect(_on_save_requested)
	_tablet.load_requested.connect(_on_load_requested)
	_tablet.outfit_modal_requested.connect(func() -> void: _hud.open_modal("outfit_picker"))
	if _tablet.has_signal("direct_command_kilo636_requested"):
		_tablet.direct_command_kilo636_requested.connect(_command_direct_kilo636)
	if _tablet.has_signal("flycam_requested"):
		_tablet.flycam_requested.connect(_deploy_commander_drone)
	if _tablet.has_signal("joystick_customizer_requested"):
		_tablet.joystick_customizer_requested.connect(func() -> void: _open_joystick_customizer("tablet"))
	if _tablet.has_signal("return_to_main_menu_requested"):
		_tablet.return_to_main_menu_requested.connect(_return_to_main_menu)


func _connect_world_announcements() -> void:
	if _commander_jeep != null:
		_commander_jeep.horn_honked.connect(func(_p: Vector3, _r: float) -> void:
			if AudioManager != null:
				AudioManager.play_jeep_horn()
			if IslandLifeEvents != null:
				IslandLifeEvents.unlock_diary("d04")
			_hud.show_toast("[CÔNG VỤ] Xe Chỉ Huy UAZ-469: Bíp còi hiệu lệnh (quân dân <15m nghiêm chào)!")
		)
		_commander_jeep.orderly_announcement.connect(func(msg: String) -> void:
			_hud.show_toast(msg, 5.2)
		)
		_commander_jeep.orderly_arrived_for_pickup.connect(func() -> void:
			_scan_timer = PROXIMITY_SCAN_INTERVAL
			_scan_nearby_interactables()
		)
		_commander_jeep.chauffeur_arrived.connect(func(_dest_name: String) -> void:
			if _commander_jeep != null:
				_hud.set_chauffeur_status(_commander_jeep.get_orderly_status_text(), -1)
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
	if _csb8002 != null:
		if not _csb8002.vessel_announcement.is_connected(_hud.show_toast):
			_csb8002.vessel_announcement.connect(_hud.show_toast)
		if not _csb8002.disembark_requested.is_connected(_exit_active_vehicle):
			_csb8002.disembark_requested.connect(_exit_active_vehicle)
	if _csb_rhib_cano != null and is_instance_valid(_csb_rhib_cano):
		if not _csb_rhib_cano.rhib_announcement.is_connected(_hud.show_toast):
			_csb_rhib_cano.rhib_announcement.connect(_hud.show_toast)
		_csb_rhib_cano.chauffeur_arrived.connect(func(_dest_name: String) -> void:
			if _active_vehicle == _csb_rhib_cano and _csb_rhib_cano != null:
				_hud.set_chauffeur_status(_csb_rhib_cano.get_orderly_status_text(), -1)
		)
	if _marine_base != null:
		_marine_base.combat_alert_changed.connect(_on_combat_alert_changed)
	if _helicopter != null:
		_helicopter.flight_announcement.connect(_hud.show_toast)
		_helicopter.flight_completed.connect(_on_heli_flight_completed)
	if _dk1_resupply_heli != null:
		_dk1_resupply_heli.radio_announced.connect(func(msg: String) -> void:
			if _hud != null:
				_hud.show_toast(msg, 5.2)
		)


func _open_tablet_tab(tab_idx: int) -> void:
	if GameState.title_screen_open or is_any_minigame_active() or not _active_aerial_mode.is_empty() or _defense_live_cam_active:
		return
	if _defense_hud != null and (_defense_hud.is_console_open() or _defense_hud.is_live_cam_open()):
		return
	if _hud.is_photo_mode_open():
		_hud.close_photo_mode()
	_hud.close_npc_dialogue()
	_hud.close_modal()
	_hud.set_tablet_open(true)
	_tablet.open_tablet(tab_idx)
	_set_tablet_background_cull(true)


func _on_tablet_closed() -> void:
	_set_tablet_background_cull(false)
	_hud.set_tablet_open(false)


func _set_tablet_background_cull(active: bool) -> void:
	if active == _tablet_3d_culled:
		return
	_tablet_3d_culled = active
	_apply_detail_cull_state()


func _sync_far_island_detail_culling() -> void:
	if InteriorManager.is_inside_interior and not InteriorManager.is_external_uav_pilot_view_active():
		if _far_island_culled:
			_far_island_culled = false
			_apply_detail_cull_state()
		return
	var cam := get_viewport().get_camera_3d()
	if cam == null:
		return
	var cp := cam.global_position
	var dx := cp.x
	var dz := cp.z + 180.0
	var d2 := dx * dx + dz * dz
	var want_far := (d2 > 1550.0 * 1550.0) if not _far_island_culled else (d2 > 1450.0 * 1450.0)
	if want_far != _far_island_culled:
		_far_island_culled = want_far
		_apply_detail_cull_state()


func _apply_detail_cull_state() -> void:
	if InteriorManager.is_inside_interior and not InteriorManager.is_external_uav_pilot_view_active():
		return
	var hide_details := _far_island_culled or _tablet_3d_culled
	var targets: Array[Node3D] = [
		_flora,
		_street_life,
		_marine_base,
		_commander_residence,
		_fishing_town,
		_island_traffic,
		_living_ai,
	]
	for t in targets:
		if t != null and is_instance_valid(t):
			t.visible = not hide_details
	if _tablet_3d_culled:
		if _nav_region != null and is_instance_valid(_nav_region):
			_nav_region.visible = false
	elif (not InteriorManager.is_inside_interior) or InteriorManager.is_external_uav_pilot_view_active():
		if _nav_region != null and is_instance_valid(_nav_region):
			_nav_region.visible = true


func _on_photo_mode_opened() -> void:
	if _vehicle_hud != null:
		_vehicle_hud.visible = false
	if _sub_hud != null:
		_sub_hud.visible = false
	if _csb8002_hud != null:
		_csb8002_hud.visible = false


func _on_photo_mode_closed() -> void:
	if _active_vehicle != null and is_instance_valid(_active_vehicle):
		if _active_vehicle == _ssn189:
			if _sub_hud != null:
				_sub_hud.visible = true
		elif _active_vehicle == _csb8002:
			if _csb8002_hud != null:
				_csb8002_hud.visible = true
		elif _is_active_vehicle_in_chauffeur_mode():
			if _vehicle_hud != null:
				_vehicle_hud.visible = false
		else:
			if _vehicle_hud != null:
				_vehicle_hud.visible = true


func _on_fast_travel_requested(world_pos: Vector3, yaw_rad: float, label: String) -> void:
	if InteriorManager.is_transitioning:
		return
	_cleanup_v604_active_systems(false)
	_stop_any_active_minigame()
	exit_active_aerial_mode(true)
	if _commander_jeep != null and is_instance_valid(_commander_jeep):
		_commander_jeep.cancel_orderly()
	if _sit_chill != null and _sit_chill.is_sitting():
		_sit_chill.stand_up(true)
	if InteriorManager.is_inside_interior:
		await InteriorManager.exit_to_island(true)
	if _ssn189 != null and is_instance_valid(_ssn189):
		_ssn189.clear_interior_walk_and_throttle()
	if _active_vehicle != null:
		_exit_active_vehicle()
	_player.teleport_to(world_pos, yaw_rad)
	_sync_far_island_detail_culling()
	_hud.show_toast("[GPS] Đã di chuyển nhanh tới: %s!" % label)
	_scan_nearby_interactables()


func _on_save_requested() -> void:
	var ok := SaveManager.save_game("manual") if SaveManager != null else GameState.save_game_state(_player.global_position, _player.rotation.y)
	_hud.show_toast("[LƯU GAME] Đã lưu toàn bộ tiến trình Thủ Trưởng (Tàu, Jeep, Dân Vận & Nhật Ký)!" if ok else "Không thể lưu file Save!")


func _on_load_requested() -> void:
	if InteriorManager.is_transitioning:
		return
	_cleanup_v604_active_systems(true)
	_stop_any_active_minigame()
	exit_active_aerial_mode(true)
	if _sit_chill != null and _sit_chill.is_sitting():
		_sit_chill.stand_up(true)
	if _ssn189 != null and is_instance_valid(_ssn189):
		_ssn189.clear_interior_walk_and_throttle()
	if _active_vehicle != null:
		_exit_active_vehicle()
	var ok := SaveManager.load_game() if SaveManager != null else not GameState.load_game_state().is_empty()
	if not ok:
		_hud.show_toast("Chưa có bản Save nào để tải.")
		return
	if _csb_rhib_cano != null and is_instance_valid(_csb_rhib_cano):
		_csb_rhib_cano.restore_save_state({})
	_sync_csb8002_rhib_hud_state()
	_tablet.close_tablet()
	_hud.show_toast("[LƯU GAME] Đã khôi phục toàn bộ bản Save Thủ Trưởng (Ngày %d · %s)!" % [GameState.day_count, GameState.get_time_string()])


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
	var prev_c := _csb8002_hud != null and _csb8002_hud.visible
	var prev_p := _perf_analog_hud != null and _perf_analog_hud.visible
	_hud.set_hud_hidden_for_capture(true)
	_vehicle_hud.visible = false
	_sub_hud.visible = false
	if _csb8002_hud != null:
		_csb8002_hud.visible = false
	if _perf_analog_hud != null:
		_perf_analog_hud.visible = false
	await get_tree().process_frame
	await get_tree().process_frame

	var img := get_viewport().get_texture().get_image()
	_hud.set_hud_hidden_for_capture(false)
	_vehicle_hud.visible = prev_v
	_sub_hud.visible = prev_s
	if _csb8002_hud != null:
		_csb8002_hud.visible = prev_c
	if _perf_analog_hud != null:
		_perf_analog_hud.visible = prev_p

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
				_hud.show_toast("[KỲ QUAN] ĐÃ CHỤP KỲ QUAN: %s! (+5 Uy tín · +4 Quân Dân · Xem trong Tablet -> Hồ Sơ)" % title, 5.2)
			else:
				_hud.show_toast("[MÁY ẢNH] Đã lưu ảnh vào Album Thủ Trưởng (%s)!" % fname, 4.0)
	_capturing_photo = false


func _on_commander_saluted(_world_pos: Vector3) -> void:
	_hud.show_toast("[CHỈ HUY] Thủ Trưởng chào điều lệnh! Quân dân xung quanh nghiêm chào đáp lễ.", 3.2)


func _on_hud_salute_pressed() -> void:
	if is_any_minigame_active() or not _active_aerial_mode.is_empty():
		return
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
		_hud.show_toast("[CHỈ HUY] BÁO ĐỘNG SSCĐ (%s): Nâng bệ phóng S-400 & Bastion-P 90°!" % source_name)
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
		_hud.show_toast("[RADAR] Quét Radar Tầm Xa 360° (45s): Đã khóa toàn bộ mục tiêu biển & không phận!")


func _scan_nearby_interactables() -> void:
	if _player == null or not is_instance_valid(_player):
		return
	if is_any_minigame_active():
		return
	if _sit_chill != null and _sit_chill.is_sitting():
		_nearby_target = null
		_nearby_npc = null
		_nearby_door = {}
		_nearby_life_spot = {}
		_nearby_room_interactable = {}
		_nearby_seat = {}
		_nearby_rope_ladder_csb = false
		if _last_prompt_visible:
			_last_prompt_visible = false
			_last_prompt_text = ""
			GameState.has_interact_prompt = false
			_hud.set_interact_prompt("", false)
		if _last_chauffeur_prompt_visible:
			_last_chauffeur_prompt_visible = false
			_hud.set_chauffeur_board_prompt("", false)
		_hud.set_call_jeep_visible(false)
		_player.suppress_weather_hotkey_g = true
		return

	var player_pos := _player.global_position
	_nearby_target = null
	_nearby_npc = null
	_nearby_door = {}
	_nearby_life_spot = {}
	_nearby_room_interactable = {}
	_nearby_seat = {}
	_nearby_rope_ladder_csb = false

	# Case A: Inside walkable interior room
	if InteriorManager.is_inside_interior:
		_hud.set_call_jeep_visible(false)
		if _last_chauffeur_prompt_visible:
			_last_chauffeur_prompt_visible = false
			_hud.set_chauffeur_board_prompt("", false)
		_player.suppress_weather_hotkey_g = false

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
					best_d2 = nd2
					best_item = {}
					_nearby_npc = near_npc

		# V3.0 Wave 2: Indoor Sit & Chill slots (commander_home/sit_tea, commander_office/commander_chair, town_cafe/table_1..3)
		if _sit_chill != null:
			var near_seat := _sit_chill.find_nearest_seat(player_pos)
			if not near_seat.is_empty():
				var seat_d2: float = float(near_seat.get("dist_sq", INF))
				if seat_d2 < best_d2:
					best_d2 = seat_d2
					best_item = {}
					_nearby_npc = null
					_nearby_seat = near_seat

		_nearby_room_interactable = best_item
		var show_room_btn := (_nearby_npc != null) or (not _nearby_seat.is_empty()) or (not _nearby_room_interactable.is_empty())
		var room_prompt := ""
		if _nearby_npc != null:
			room_prompt = str(_nearby_npc.call("get_interact_prompt"))
		elif not _nearby_seat.is_empty():
			room_prompt = str(_nearby_seat.get("prompt", ""))
		elif not _nearby_room_interactable.is_empty():
			room_prompt = str(_nearby_room_interactable.get("prompt", ""))
		if show_room_btn != _last_prompt_visible or room_prompt != _last_prompt_text:
			_last_prompt_visible = show_room_btn
			_last_prompt_text = room_prompt
			GameState.has_interact_prompt = show_room_btn
			_hud.set_interact_prompt(room_prompt, show_room_btn)
		return

	# Case B: Outdoors -> scan vehicles, defense stations, 20 doors, island NPCs, 5 DK1 soldiers & stone benches
	_update_proximity_door_marker(player_pos)
	var best_node: Node = null
	var best_dist_sq: float = INF

	for v in _interactable_vehicles:
		if v == null or not is_instance_valid(v):
			continue
		if v.has_method("is_player_in_boarding_zone") and v.has_method("get_boarding_distance_sq"):
			if bool(v.call("is_player_in_boarding_zone", player_pos)):
				var bd2: float = float(v.call("get_boarding_distance_sq", player_pos))
				if bd2 < best_dist_sq:
					best_dist_sq = bd2
					best_node = v
		else:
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
	if not near_door.is_empty() and str(near_door.get("id", "")) == "submarine_interior" and not _is_kilo636_at_pier_for_boarding():
		near_door = {}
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

	# Check 5 DK1/15 Soldiers on DK1 Platform (1555, 12.0, 1315)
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

	# Check V6.0 Wave 4 4th-Floor ATC Tower Control Console (strict Floor 4 height check!)
	var atc_pos: Vector3 = _atc_console_spot["pos"] as Vector3
	if player_pos.y >= atc_pos.y - 0.85 and player_pos.y <= atc_pos.y + 2.40:
		var atc_dx := player_pos.x - atc_pos.x
		var atc_dz := player_pos.z - atc_pos.z
		var atc_rad: float = float(_atc_console_spot["rad"])
		if atc_dx * atc_dx + atc_dz * atc_dz <= atc_rad * atc_rad:
			var atc_d2 := player_pos.distance_squared_to(atc_pos)
			if atc_d2 < best_dist_sq:
				best_dist_sq = atc_d2
				best_node = null
				_nearby_door = {}
				_nearby_npc = null
				_nearby_life_spot = _atc_console_spot

	# Check V3.0 Wave 2 Outdoor Sittable Stone Benches (group "sittable_anchors")
	if _sit_chill != null:
		var near_bench := _sit_chill.find_nearest_seat(player_pos)
		if not near_bench.is_empty():
			var bench_d2: float = float(near_bench.get("dist_sq", INF))
			if bench_d2 < best_dist_sq:
				best_dist_sq = bench_d2
				best_node = null
				_nearby_door = {}
				_nearby_npc = null
				_nearby_life_spot = {}
				_nearby_seat = near_bench

	_nearby_target = best_node

	# V6.0.4: Port Rope Ladder climb-up while swimming near CSB 8002 (R <= 5.5m, |speed| < 2.5 m/s)
	if _csb8002 != null and is_instance_valid(_csb8002) and _csb8002.is_rope_ladder_deployed():
		var is_swim := (_player.has_method("is_swimming") and bool(_player.call("is_swimming"))) or (player_pos.y < 1.85)
		var csb_spd := absf(float(_csb8002.get("_speed_mps")))
		if is_swim and csb_spd < 2.5:
			var rl_w := _csb8002.get_rope_ladder_water_world_pos()
			var rl_d2 := Vector2(player_pos.x - rl_w.x, player_pos.z - rl_w.z).length_squared()
			if rl_d2 <= 5.5 * 5.5:
				var rhib_closer := (
					_nearby_target == _csb_rhib_cano
					and _csb_rhib_cano != null
					and is_instance_valid(_csb_rhib_cano)
					and _csb_rhib_cano.is_deployed()
					and player_pos.distance_squared_to(_csb_rhib_cano.global_position) < rl_d2
				)
				if not rhib_closer:
					_nearby_rope_ladder_csb = true
					_nearby_target = _csb8002
					_nearby_door = {}
					_nearby_npc = null
					_nearby_life_spot = {}
					_nearby_seat = {}

	var show_btn := (_nearby_npc != null) or (_nearby_target != null) or (not _nearby_door.is_empty()) or (not _nearby_life_spot.is_empty()) or (not _nearby_seat.is_empty())
	var prompt := ""
	if _nearby_rope_ladder_csb:
		prompt = "[E] Leo Thang Dây Lên Tàu CSB 8002"
	elif _nearby_npc != null:
		prompt = str(_nearby_npc.call("get_interact_prompt"))
	elif not _nearby_seat.is_empty():
		prompt = str(_nearby_seat.get("prompt", ""))
	elif not _nearby_life_spot.is_empty():
		prompt = _get_life_spot_prompt(_nearby_life_spot)
	elif not _nearby_door.is_empty():
		prompt = str(_nearby_door.get("prompt", ""))
	elif _nearby_target != null:
		prompt = str(_nearby_target.call("get_interact_prompt"))
	if show_btn != _last_prompt_visible or prompt != _last_prompt_text:
		_last_prompt_visible = show_btn
		_last_prompt_text = prompt
		GameState.has_interact_prompt = show_btn
		_hud.set_interact_prompt(prompt, show_btn)

	# Secondary [G] quick prompt: Jeep Chauffeur Passenger, RHIB Coxswain OR Direct Kilo 636 Helm!
	var near_jeep := (_nearby_target == _commander_jeep and _commander_jeep != null)
	var near_rhib := (_nearby_target == _csb_rhib_cano and _csb_rhib_cano != null and _csb_rhib_cano.is_deployed())
	var sec_prompt := ""
	if near_jeep:
		sec_prompt = "[G] Ngồi Ghế Phụ"
	elif near_rhib:
		sec_prompt = "[G] Thủy Thủ Lái Xuồng"
	elif not _nearby_door.is_empty() and str(_nearby_door.get("id", "")) == "submarine_interior" and _ssn189 != null:
		sec_prompt = "[G] Cầm Lái Kilo 636"
	var show_sec_btn := not sec_prompt.is_empty()
	if show_sec_btn != _last_chauffeur_prompt_visible or sec_prompt != _last_secondary_prompt_text:
		_last_chauffeur_prompt_visible = show_sec_btn
		_last_secondary_prompt_text = sec_prompt
		_hud.set_chauffeur_board_prompt(sec_prompt, show_sec_btn)
	_player.suppress_weather_hotkey_g = show_sec_btn

	# Compact Gọi Xe visibility (outdoors on foot on Trường Sa Lớn OR Naval Pier / Mainland Port decks!)
	var show_call_jeep := false
	var is_calling_jeep := false
	if _commander_jeep != null and is_instance_valid(_commander_jeep) and _active_vehicle == null:
		var island_t := OceanPhysics.get_normalized_island_t(player_pos.x, player_pos.z)
		var on_island := (island_t <= 1.15) or (island_t <= 2.60 and player_pos.y >= 2.2)
		if on_island:
			var jdist := Vector2(player_pos.x - _commander_jeep.global_position.x, player_pos.z - _commander_jeep.global_position.z).length()
			is_calling_jeep = _commander_jeep.is_orderly_summoning()
			show_call_jeep = (jdist > 18.0) or is_calling_jeep or (jdist > 6.5 and not near_jeep)
	_hud.set_call_jeep_visible(show_call_jeep, is_calling_jeep)


func _handle_interact() -> void:
	if GameState.is_gameplay_input_blocked() or is_any_minigame_active() or not _active_aerial_mode.is_empty() or _defense_live_cam_active or (_title_screen != null and _title_screen.is_open) or InteriorManager.is_transitioning or _hud.is_ui_blocking_input():
		return

	if _sit_chill != null and _sit_chill.is_sitting():
		_sit_chill.stand_up()
		return

	if _active_vehicle != null and is_instance_valid(_active_vehicle):
		if _active_vehicle == _csb8002 and _csb8002 != null and is_instance_valid(_csb8002) and _csb8002.is_walking_onboard():
			var tel := _csb8002.get_vessel_telemetry_dict()
			if not str(tel.get("onboard_action", "")).is_empty():
				_csb8002.trigger_action("onboard_interact")
			else:
				_hud.show_toast("[HẠM ĐỘI] Lại gần Buồng Lái, Bàn Trực Thăng hoặc Cầu Lên Tàu để nhấn [E], hoặc bấm [C] / Rời Tàu.", 3.2)
			return
		_exit_active_vehicle()
		return

	_scan_nearby_interactables()

	if not _nearby_seat.is_empty() and _sit_chill != null:
		_sit_chill.sit_on_anchor(_nearby_seat)
		return

	if _nearby_npc != null and is_instance_valid(_nearby_npc):
		var dlg_data: Dictionary = {}
		var reply := ""
		if _nearby_npc.has_method("get_dialogue_data"):
			dlg_data = _nearby_npc.call("get_dialogue_data", _player.global_position)
			reply = str(dlg_data.get("speech", ""))
		else:
			reply = str(_nearby_npc.call("interact_with_commander", _player.global_position))
			dlg_data = {
				"npc": _nearby_npc,
				"name": str(_nearby_npc.get("display_name")) if _nearby_npc.get("display_name") != null else "Chiến sĩ Nhà Giàn DK1/15",
				"role": str(_nearby_npc.get("role_title")) if _nearby_npc.get("role_title") != null else "Cán bộ trực biển",
				"speech": reply,
				"can_boost": true,
			}

		if IslandLifeEvents != null:
			# Unlock Diary d24 if conversing with a soldier playing Volleyball 3v3
			if _nearby_npc.get("volleyball_team") != null and int(_nearby_npc.get("volleyball_team")) >= 0:
				IslandLifeEvents.unlock_diary("d24")
			if _nearby_npc.is_in_group("dk1_soldiers"):
				IslandLifeEvents.unlock_diary("d17")
				var g_reply := IslandLifeEvents.deliver_gift_parcel("dk1_platform")
				if not g_reply.is_empty():
					dlg_data["speech"] = g_reply
					_hud.show_toast(g_reply, 5.4)
			elif InteriorManager.is_inside_interior and IslandLifeEvents.gift_chain_active:
				var bid := InteriorManager.current_building_id
				var g_in := ""
				if bid == "school":
					g_in = IslandLifeEvents.deliver_gift_parcel("school")
				elif bid.begins_with("civilian_house_"):
					g_in = IslandLifeEvents.deliver_gift_parcel("town_families")
				elif bid == "seafood_house":
					g_in = IslandLifeEvents.deliver_gift_parcel("fishermen_lock")
				if not g_in.is_empty():
					dlg_data["speech"] = g_in
					_hud.show_toast(g_in, 5.4)

		_hud.open_npc_dialogue(dlg_data)
		return

	if not _nearby_life_spot.is_empty():
		var sid := str(_nearby_life_spot.get("id", ""))
		if sid == "atc_flight_report":
			_hud.show_toast(build_atc_flight_report(), 7.2, "radar")
			return
		if IslandLifeEvents != null:
			match sid:
				"fishing_naval_pier", "fishing_lock_pier":
					var spot_pos: Vector3 = _nearby_life_spot["pos"] as Vector3
					_start_fishing_minigame(sid, spot_pos, PI)
				"hq561_gift_pickup":
					IslandLifeEvents.start_hq561_gift_chain()
				"civic_solar_ro":
					if not IslandLifeEvents.complete_civic_situation("solar_ro_check", "[DÂN VẬN] Đã kiểm tra xong dàn Pin Mặt Trời & Hệ thống Lọc Nước Ngọt RO hoạt động ổn định 100%! (+4 Uy tín · +5 Quân Dân)"):
						_hud.show_toast("[DÂN VẬN] Trạm Điện Mặt Trời & Lọc RO đang vận hành ổn định, nguồn nước ngọt dồi dào.")
				"civic_ice_fuel":
					if not IslandLifeEvents.complete_civic_situation("ice_fuel_lock", "[DÂN VẬN] Đã duyệt lệnh cấp đá cây miễn phí & tiếp dầu diesel cho bà con ngư dân Âu Tàu! (+4 Uy tín · +5 Quân Dân)"):
						_hud.show_toast("[DÂN VẬN] Trạm Đá Lạnh & Dầu Âu Tàu luôn sẵn sàng tiếp ứng ngư dân 24/24.")
				"civic_lighthouse":
					if not IslandLifeEvents.complete_civic_situation("lighthouse_check", "[DÂN VẬN] Đã kiểm tra xong trục xoay & nguồn điện dự phòng Hải Đăng 30m — sáng rõ suốt đêm giông! (+4 Uy tín · +5 Quân Dân)"):
						_hud.show_toast("[HẢI ĐĂNG] Ngọn Hải Đăng Trường Sa 30m vận hành tin cậy 100%.")
				"civic_pagoda":
					if not IslandLifeEvents.complete_civic_situation("pagoda_incense", "[DÂN VẬN] Thủ Trưởng dâng nén hương thơm tại Chùa Trường Sa Lớn cầu quốc thái dân an, sóng yên biển lặng! (+4 Uy tín · +5 Quân Dân)"):
						_hud.show_toast("[CHÙA ĐẢO] Tiếng chuông Chùa Trường Sa Lớn ngân vang thanh tịnh giữa biển trời.")
				"civic_veg_garden":
					GameState.add_inventory("fresh_veg", 2)
					if not IslandLifeEvents.complete_civic_situation("seafood_feast", "[DÂN VẬN] Đã thu hoạch rau xanh kết hợp hải sản Âu Tàu tổ chức bữa liên hoan quân dân đầm ấm! (+4 Uy tín · +5 Quân Dân)"):
						_hud.show_toast("[DÂN VẬN] Đã hái thêm +2 Rau xanh tươi mướt từ Vườn Tăng Gia Trường Sa!")
				"volleyball_court":
					var tod := GameState.time_of_day
					if tod >= 6.0 and tod <= 19.0:
						_start_volleyball_minigame()
					else:
						_hud.show_toast("[THỂ THAO] Sân bóng chuyền 3v3 hoạt động ban ngày (06:00–19:00, sôi nổi nhất giờ thể thao 16:00–17:45)!", 4.5)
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
		if not _nearby_target.is_in_group("market_stations") and not _nearby_target.is_in_group("dk1_stations"):
			IslandCommandManager.complete_civic_task("inspect_defense")
		_hud.show_toast(msg)
		_scan_nearby_interactables()


func _process_room_interact_result(res: Dictionary, action_id: String = "") -> void:
	if res.is_empty():
		return

	var room_action: String = str(res.get("action", ""))
	if room_action == "start_guitar_minigame":
		_start_guitar_minigame(res)
		return
	if room_action == "pilot_uav_01":
		_enter_uav01_pilot_mode(res)
		return

	var stamina_delta: float = float(res.get("stamina_delta", 0.0))
	var cooked_caught: bool = bool(res.get("cooked_caught_fish", false))
	if absf(stamina_delta) > 0.001:
		GameState.add_stamina(stamina_delta)
	if (absf(stamina_delta) > 0.001 or cooked_caught) and _player != null:
		if action_id.contains("tea") or action_id.contains("cafe") or action_id.contains("meal") or action_id.contains("cook"):
			_player.start_sit_tea(3.6)

	var buff_name: String = str(res.get("buff_name", ""))
	if not buff_name.is_empty():
		GameState.apply_buff(buff_name, 120.0)

	var toast_msg: String = str(res.get("toast", ""))
	# Wave 6 living-soul room hooks (Cafe wonder clues, Clinic fever, School story, Feast)
	if IslandLifeEvents != null:
		if action_id == "drink_cafe":
			toast_msg = IslandLifeEvents.get_next_cafe_wonder_clue()
		elif action_id == "medical_checkup" or action_id == "heal_clinic":
			IslandLifeEvents.complete_civic_situation("fever_fisherman", "[QUÂN Y] Thủ Trưởng cùng Bác sĩ Phước khám và hạ sốt kịp thời cho ngư dân Quảng Ngãi tại Bệnh Xá! (+4 Uy tín · +5 Quân Dân)")
		elif action_id == "inspect_class":
			IslandLifeEvents.complete_civic_situation("school_story", "[TRƯỜNG HỌC] Thủ Trưởng kể chuyện biển đảo & tàu ngầm Kilo 636 HQ-182 cho 6 em nhỏ Trường Tiểu Học Trường Sa! (+4 Uy tín · +5 Quân Dân)")
			IslandLifeEvents.deliver_gift_parcel("school")
		elif action_id == "cook_meal" or action_id == "family_meal":
			if not cooked_caught:
				IslandLifeEvents.complete_civic_situation("seafood_feast", "[DÂN VẬN] Bữa cơm hải sản Âu Tàu & rau xanh vườn đảo gắn kết tình quân dân đầm ấm! (+4 Uy tín · +5 Quân Dân)")
			if action_id == "family_meal":
				IslandLifeEvents.deliver_gift_parcel("town_families")
		elif action_id == "inspect_seafood":
			IslandLifeEvents.deliver_gift_parcel("fishermen_lock")
		elif action_id in ["brew_tea", "commander_desk", "inspect_sandtable", "tea_table", "ops_table"]:
			IslandLifeEvents.unlock_diary("d03")

	if not toast_msg.is_empty():
		_hud.show_toast(toast_msg, 5.2)

	var portal_target: String = str(res.get("portal_target", ""))
	if portal_target == "exit_to_island":
		InteriorManager.exit_to_island()
		return
	elif portal_target == "pilot_kilo_636":
		_return_to_kilo636_exterior()
		return
	elif not portal_target.is_empty():
		InteriorManager.transfer_to_interior(portal_target)
		return

	var modal_id: String = str(res.get("modal", ""))
	if not modal_id.is_empty():
		if modal_id == "bastion_fire_control" or modal_id == "s400_fire_control":
			_open_defense_fire_control(modal_id)
			return
		if modal_id == "radar_scan":
			GameState.trigger_radar_long_scan(45.0)
		_hud.open_modal(modal_id)

	if cooked_caught:
		_scan_nearby_interactables()


func _enter_vehicle(vehicle: Node, csb_board_mode: String = "") -> void:
	if _commander_jeep != null and is_instance_valid(_commander_jeep):
		_commander_jeep.cancel_orderly()
	if _sit_chill != null and _sit_chill.is_sitting():
		_sit_chill.stand_up(true)
	var use_rope_ladder := (vehicle == _csb8002) and (csb_board_mode == "rope_ladder" or (csb_board_mode.is_empty() and _nearby_rope_ladder_csb))
	var use_rhib_hoist := (vehicle == _csb8002) and (csb_board_mode == "rhib_hoist")
	_touch_move_cache = Vector2.ZERO
	_active_vehicle = vehicle
	_nearby_target = null
	_nearby_seat = {}
	_nearby_rope_ladder_csb = false
	_last_chauffeur_prompt_visible = false
	_hud.set_chauffeur_board_prompt("", false)
	_hud.set_call_jeep_visible(false)
	_player.suppress_weather_hotkey_g = false
	_player.set_player_active(false)
	if use_rope_ladder and _csb8002 != null and _csb8002.has_method("board_from_rope_ladder"):
		_csb8002.board_from_rope_ladder(_player)
	elif use_rhib_hoist and _csb8002 != null and _csb8002.has_method("board_from_rhib_hoist"):
		_csb8002.board_from_rhib_hoist(_player)
	else:
		_active_vehicle.call("enter_vehicle", _player)

	# STRICT HUD SEPARATION: SubmarineHUD for SSN-189; CSB8002HUD for CSB 8002; VehicleHUD for Jeep/CQ-01/RHIB/EC-225!
	if _active_vehicle == _ssn189:
		_hud.set_hud_mode("submarine")
		if IslandLifeEvents != null:
			IslandLifeEvents.unlock_diary("d26")
		_vehicle_hud.hide_hud()
		if _csb8002_hud != null:
			_csb8002_hud.hide_hud()
		_sub_hud.show_for_submarine(_ssn189)
	elif _active_vehicle == _csb8002:
		_hud.set_hud_mode("onboard_walk" if (use_rope_ladder or use_rhib_hoist) else "submarine")
		_vehicle_hud.hide_hud()
		_sub_hud.hide_hud()
		if _csb8002_hud != null:
			_csb8002_hud.show_for_vessel(_csb8002)
		_sync_csb8002_rhib_hud_state()
	else:
		_hud.set_hud_mode("vehicle")
		if _active_vehicle == _helicopter and IslandLifeEvents != null:
			IslandLifeEvents.unlock_diary("d29")
		_sub_hud.hide_hud()
		if _csb8002_hud != null:
			_csb8002_hud.hide_hud()
		var actions: Array[Dictionary] = _active_vehicle.call("get_action_buttons")
		_vehicle_hud.show_for_vehicle(_active_vehicle, actions)
	GameState.has_interact_prompt = false


func _on_secondary_board_pressed() -> void:
	if _nearby_target == _commander_jeep and _commander_jeep != null:
		_enter_vehicle_as_chauffeur(_commander_jeep)
	elif _nearby_target == _csb_rhib_cano and _csb_rhib_cano != null and _csb_rhib_cano.is_deployed():
		_enter_vehicle_as_chauffeur(_csb_rhib_cano)
	elif not _nearby_door.is_empty() and str(_nearby_door.get("id", "")) == "submarine_interior" and _ssn189 != null:
		_enter_vehicle(_ssn189)


func _switch_driver_to_chauffeur() -> void:
	var v := _active_vehicle
	if v == null or not is_instance_valid(v):
		return
	if v != _commander_jeep and v != _csb_rhib_cano:
		return
	_exit_active_vehicle()
	_enter_vehicle_as_chauffeur(v)


func _switch_jeep_driver_to_chauffeur() -> void:
	_switch_driver_to_chauffeur()


func _command_direct_kilo636() -> void:
	if _ssn189 == null or not is_instance_valid(_ssn189) or InteriorManager.is_transitioning:
		return
	_stop_any_active_minigame()
	exit_active_aerial_mode(true)
	if _sit_chill != null and _sit_chill.is_sitting():
		_sit_chill.stand_up(true)
	if InteriorManager.is_inside_interior:
		if InteriorManager.current_building_id == "submarine_interior":
			await _return_to_kilo636_exterior(true)
			_hud.show_toast("[HẠM ĐỘI] Thủ Trưởng nhận lệnh trực tiếp cầm lái Tàu Ngầm Kilo 636 · HQ-182 Hà Nội!", 4.5)
			return
		await InteriorManager.exit_to_island(true)
	if _active_vehicle != null and is_instance_valid(_active_vehicle) and _active_vehicle != _ssn189:
		_exit_active_vehicle()
	if _active_vehicle != _ssn189:
		_enter_vehicle(_ssn189)
	_hud.show_toast("[HẠM ĐỘI] Thủ Trưởng nhận lệnh trực tiếp cầm lái Tàu Ngầm Kilo 636 · HQ-182 Hà Nội!", 4.5)


func _enter_kilo636_interior_walk(immediate: bool = false) -> void:
	if _ssn189 == null or not is_instance_valid(_ssn189):
		return
	if _active_vehicle != _ssn189 or InteriorManager.is_transitioning:
		return
	if _hud != null and _hud.is_photo_mode_open():
		_hud.close_photo_mode()
	var on_black := func() -> void:
		_touch_move_cache = Vector2.ZERO
		_ssn189.enter_interior_walk_mode()
		_active_vehicle = null
		_sub_hud.hide_hud()
		_vehicle_hud.hide_hud()
		if _csb8002_hud != null:
			_csb8002_hud.hide_hud()
		_player.suppress_weather_hotkey_g = false
		_player.set_player_active(true)
		_hud.set_hud_mode("foot")
	var ok := await InteriorManager.enter_building_with_swap(
		"submarine_interior",
		on_black,
		Vector3(58.0, 3.02, 2.2),
		immediate
	)
	if ok and _hud != null:
		_hud.show_toast("[HẠM ĐỘI] Đã vào 5 khoang nội thất Kilo 636 HQ-182! Nhấn [C] hoặc 'Lái Ngoài Tàu' bất cứ lúc nào để quay lại lái góc ngoài.", 4.8)


func _return_to_kilo636_exterior(immediate: bool = false) -> void:
	if _ssn189 == null or not is_instance_valid(_ssn189):
		return
	if not InteriorManager.is_inside_interior or InteriorManager.current_building_id != "submarine_interior" or InteriorManager.is_transitioning:
		return
	if _hud != null and _hud.is_photo_mode_open():
		_hud.close_photo_mode()
	var on_black := func() -> void:
		_touch_move_cache = Vector2.ZERO
		_active_vehicle = _ssn189
		_nearby_target = null
		_nearby_npc = null
		_nearby_door = {}
		_nearby_life_spot = {}
		_nearby_room_interactable = {}
		_nearby_seat = {}
		_last_prompt_visible = false
		_last_prompt_text = ""
		_last_chauffeur_prompt_visible = false
		GameState.has_interact_prompt = false
		_hud.set_interact_prompt("", false)
		_hud.set_chauffeur_board_prompt("", false)
		_hud.set_call_jeep_visible(false)
		_player.suppress_weather_hotkey_g = false
		_player.set_player_active(false)
		_ssn189.exit_interior_walk_mode(_player)
		_hud.set_hud_mode("submarine")
		if IslandLifeEvents != null:
			IslandLifeEvents.unlock_diary("d26")
		_vehicle_hud.hide_hud()
		if _csb8002_hud != null:
			_csb8002_hud.hide_hud()
		_sub_hud.show_for_submarine(_ssn189)
		_sync_atmosphere(true)
		_update_rain_particles()
		_apply_detail_cull_state()
		_sync_far_island_detail_culling()
	await InteriorManager.exit_to_vehicle_with_swap(on_black, immediate)


func _is_active_vehicle_in_chauffeur_mode() -> bool:
	return (
		_active_vehicle != null
		and is_instance_valid(_active_vehicle)
		and _active_vehicle.has_method("is_chauffeur_mode")
		and bool(_active_vehicle.call("is_chauffeur_mode"))
	)


func _enter_vehicle_as_chauffeur(vehicle: Node) -> void:
	if vehicle == null or not is_instance_valid(vehicle):
		return
	if vehicle == _csb_rhib_cano and not _csb_rhib_cano.is_deployed():
		return
	if _active_vehicle != null or not _active_aerial_mode.is_empty() or _defense_live_cam_active or InteriorManager.is_inside_interior or is_any_minigame_active():
		return
	if _sit_chill != null and _sit_chill.is_sitting():
		_sit_chill.stand_up(true)
	_touch_move_cache = Vector2.ZERO
	_active_vehicle = vehicle
	_nearby_target = null
	_nearby_seat = {}
	_nearby_rope_ladder_csb = false
	_last_prompt_visible = false
	_last_prompt_text = ""
	_last_chauffeur_prompt_visible = false
	_chauffeur_status_accum = 0.0
	_player.suppress_weather_hotkey_g = true
	_player.set_chauffeur_passenger_state(true)
	if _hud != null and _hud.has_method("set_chauffeur_profile"):
		if vehicle == _csb_rhib_cano:
			_hud.set_chauffeur_profile(
				_csb_rhib_cano.get_chauffeur_profile_defs(),
				"Rời Xuồng",
				"Xuồng CSB 8002-01 · Thủy Thủ Hải Quân chờ lệnh điểm đến"
			)
		else:
			_hud.set_chauffeur_profile(
				[],
				"Xuống Xe",
				"Ghế Phụ UAZ-469 · Công vụ Hùng chờ lệnh điểm đến"
			)
	vehicle.call("enter_chauffeur_mode", _player)

	_vehicle_hud.hide_hud()
	_sub_hud.hide_hud()
	if _csb8002_hud != null:
		_csb8002_hud.hide_hud()
	_hud.set_interact_prompt("", false)
	_hud.set_chauffeur_board_prompt("", false)
	_hud.set_call_jeep_visible(false)
	_hud.set_chauffeur_status(str(vehicle.call("get_orderly_status_text")), int(vehicle.call("get_active_destination_index")))
	_hud.set_hud_mode("chauffeur")
	GameState.has_interact_prompt = false


func _enter_jeep_chauffeur() -> void:
	_enter_vehicle_as_chauffeur(_commander_jeep)


func _on_call_jeep_pressed() -> void:
	if _commander_jeep == null or not is_instance_valid(_commander_jeep):
		return
	if _active_vehicle != null or not _active_aerial_mode.is_empty() or _defense_live_cam_active or InteriorManager.is_inside_interior or is_any_minigame_active():
		return
	if _sit_chill != null and _sit_chill.is_sitting():
		return
	_commander_jeep.call_orderly_jeep(_player)
	_hud.set_call_jeep_visible(true, _commander_jeep.is_orderly_summoning())


func _on_chauffeur_dest_selected(dest_idx: int) -> void:
	if _is_active_vehicle_in_chauffeur_mode():
		if bool(_active_vehicle.call("select_quick_destination", dest_idx)):
			_hud.set_chauffeur_status(str(_active_vehicle.call("get_orderly_status_text")), dest_idx)


func _on_marine_gps_pin_needed() -> void:
	_open_tablet_tab(0)
	var msg := "Hãy chạm chọn điểm trên biển và bấm Ghim GPS!"
	if _tablet != null and _tablet.has_method("show_map_hint"):
		_tablet.call("show_map_hint", msg)
	if _hud != null:
		_hud.show_toast(msg, 4.5, "gps")


func _on_gps_changed(active: bool, label: String, world_pos: Vector3) -> void:
	if active and _is_active_vehicle_in_chauffeur_mode():
		var lbl := label if not label.is_empty() else "Điểm GPS đã ghim"
		if bool(_active_vehicle.call("set_chauffeur_destination", world_pos, lbl, -1)):
			_hud.set_chauffeur_status(str(_active_vehicle.call("get_orderly_status_text")), -1)
	elif active and (_active_vehicle == _csb8002 or _active_vehicle == _ssn189 or _active_vehicle == _cq_boat or _active_vehicle == _csb_rhib_cano):
		var hint := "Đã ghim GPS! Bấm nút [Chạy GPS] trên bảng lái để tàu tự hành tới điểm đã chọn."
		if _tablet != null and _tablet.has_method("show_map_hint"):
			_tablet.call("show_map_hint", hint)
		if _hud != null:
			_hud.show_toast(hint, 5.0, "gps")


func _on_sit_chill_started(seat_info: Dictionary) -> void:
	_nearby_target = null
	_nearby_npc = null
	_nearby_door = {}
	_nearby_life_spot = {}
	_nearby_room_interactable = {}
	_nearby_seat = {}
	_last_prompt_visible = false
	_last_prompt_text = ""
	_last_chauffeur_prompt_visible = false
	GameState.has_interact_prompt = false
	_hud.set_interact_prompt("", false)
	_hud.set_chauffeur_board_prompt("", false)
	_hud.set_call_jeep_visible(false)
	_hud.set_sit_chill_status(str(seat_info.get("status", "")))
	_hud.set_hud_mode("sit_chill")
	if _player != null:
		_player.suppress_weather_hotkey_g = true


func _on_sit_chill_ended(_stand_pos: Vector3) -> void:
	if _player != null:
		_player.suppress_weather_hotkey_g = false
	_hud.set_hud_mode("foot")
	if _player != null:
		_hud.set_camera_mode_label(_player.is_third_person)
	_last_prompt_visible = false
	_last_prompt_text = ""
	_last_chauffeur_prompt_visible = false
	GameState.has_interact_prompt = false
	_hud.set_interact_prompt("", false)
	_scan_timer = PROXIMITY_SCAN_INTERVAL
	_scan_nearby_interactables()


func _on_sit_chill_stand_pressed() -> void:
	if _sit_chill != null and _sit_chill.is_sitting():
		_sit_chill.stand_up()


func _on_sit_chill_photo_requested() -> void:
	if _capturing_photo:
		return
	_capturing_photo = true
	if AudioManager != null and AudioManager.has_method("play_ui_click"):
		AudioManager.call("play_ui_click")

	var cam := get_viewport().get_camera_3d()
	var ref_pos := cam.global_position if cam != null else _player.global_position
	var wonder := GameState.detect_nearby_wonder(ref_pos)

	var prev_p := _perf_analog_hud != null and _perf_analog_hud.visible
	_hud.set_hud_hidden_for_capture(true)
	if _perf_analog_hud != null:
		_perf_analog_hud.visible = false
	await get_tree().process_frame
	await get_tree().process_frame

	var img: Image = null
	if DisplayServer.get_name() != "headless":
		var vp_tex := get_viewport().get_texture()
		if vp_tex != null:
			img = vp_tex.get_image()
	_hud.set_hud_hidden_for_capture(false)
	if _perf_analog_hud != null:
		_perf_analog_hud.visible = prev_p
	_hud.trigger_photo_flash()

	if img != null and not img.is_empty():
		var shot_dir := GameState.PHOTOS_DIR
		DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path(shot_dir))
		var fname := "chill_%d.png" % Time.get_ticks_msec()
		var user_path := "%s/%s" % [shot_dir, fname]
		var err := img.save_png(user_path)
		if err == OK:
			var title := str(wonder.get("title", "Thư giãn Trường Sa (%s)" % GameState.get_time_string()))
			var wid := str(wonder.get("id", ""))
			GameState.register_photo(user_path, title, wid)
			_hud.show_toast("[MÁY ẢNH] Đã chụp ảnh khoảnh khắc Trường Sa (%s)!" % fname, 4.0)
		else:
			_hud.show_toast("[MÁY ẢNH] Đã ghi nhận khung hình Trường Sa!", 3.2)
	else:
		_hud.show_toast("[MÁY ẢNH] Đã ghi nhận khung hình thư giãn Trường Sa!", 3.2)
	_capturing_photo = false


func _exit_active_vehicle() -> void:
	if _active_vehicle == null or not is_instance_valid(_active_vehicle):
		_active_vehicle = null
		return
	_touch_move_cache = Vector2.ZERO
	var exit_pos: Vector3 = _active_vehicle.call("exit_vehicle")
	exit_pos = _sanitize_disembark_pos(exit_pos)
	_active_vehicle = null
	_player.suppress_weather_hotkey_g = false
	_player.global_position = exit_pos
	_player.set_player_active(true)

	_vehicle_hud.hide_hud()
	_sub_hud.hide_hud()
	if _csb8002_hud != null:
		_csb8002_hud.hide_hud()
	_hud.set_hud_mode("foot")
	_hud.set_camera_mode_label(_player.is_third_person)
	_last_prompt_visible = false
	_last_prompt_text = ""
	_last_chauffeur_prompt_visible = false
	GameState.has_interact_prompt = false
	_hud.set_interact_prompt("", false)
	_hud.set_chauffeur_board_prompt("", false)
	_scan_timer = PROXIMITY_SCAN_INTERVAL
	_scan_nearby_interactables()


func _on_sub_handover_to_xo() -> void:
	if _active_vehicle == _ssn189 and _ssn189 != null:
		_ssn189.set_throttle_override(0.0)
		_exit_active_vehicle()
		_ssn189.start_autopilot_patrol()
		_hud.show_toast("[HẠM ĐỘI] Đã giao quyền lái cho Thuyền Phó AI! Kilo 636 HQ-182 tiếp tục hải trình tuần tra & tự về cầu cảng.", 5.0)


func _sanitize_disembark_pos(pos: Vector3) -> Vector3:
	# Wave 6: DK1/15 features a seamless hollow 2-room cabin (Y = 12.05m), working deck,
	# West boat-landing stairs, and cable-stayed bridge to Block B — never push disembark positions out.
	return pos


# ==============================================================================
# V5.0 WAVE 4 — LIVE UAV-01 PILOTING & COMMANDER PERSONAL FLYCAM DRONE
# ==============================================================================
func _get_active_aerial_unit() -> Node:
	if _active_aerial_mode == "uav":
		return _airfield_uav
	if _active_aerial_mode == "drone":
		return _commander_drone
	return null


func _enter_uav01_pilot_mode(ctx: Dictionary) -> bool:
	if _airfield_uav == null or not is_instance_valid(_airfield_uav):
		return false
	if not InteriorManager.is_inside_interior or InteriorManager.current_building_id != "uav_ops":
		return false
	if _active_aerial_mode == "uav":
		return true
	if _active_aerial_mode == "drone":
		exit_active_aerial_mode(true)
	if _sit_chill != null and _sit_chill.is_sitting():
		_sit_chill.stand_up(true)
	if _hud != null:
		if _hud.is_photo_mode_open():
			_hud.close_photo_mode()
		_hud.close_npc_dialogue()
		_hud.close_modal()
		_hud.set_interact_prompt("", false)
		_hud.set_chauffeur_board_prompt("", false)
		_hud.set_call_jeep_visible(false)

	_touch_move_cache = Vector2.ZERO
	_last_prompt_visible = false
	_last_prompt_text = ""
	_last_chauffeur_prompt_visible = false
	GameState.has_interact_prompt = false

	var seat_local_v: Variant = ctx.get("seat_local_pos", Vector3(4.07, 0.535, -1.63))
	var seat_local: Vector3 = seat_local_v as Vector3 if seat_local_v is Vector3 else Vector3(4.07, 0.535, -1.63)
	var seat_yaw: float = float(ctx.get("seat_yaw", -0.48))
	var stand_local_v: Variant = ctx.get("stand_local_pos", Vector3(3.15, 0.08, -1.00))
	_uav_seat_stand_local = stand_local_v as Vector3 if stand_local_v is Vector3 else Vector3(3.15, 0.08, -1.00)
	_uav_seat_stand_yaw = float(ctx.get("stand_yaw", -0.48))

	var room := InteriorManager.current_room
	if _player != null and is_instance_valid(_player):
		if room != null and is_instance_valid(room):
			var room_yaw := room.global_transform.basis.get_euler().y
			_player.global_position = room.global_transform * seat_local
			_player.rotation = Vector3(0.0, seat_yaw + room_yaw, 0.0)
		_player.suppress_weather_hotkey_g = true
		_player.set_player_active(false)
		# Keep Commander avatar visibly seated in uav_ops Layer 2!
		_player.visible = true
		if _player._avatar_root != null:
			_player._avatar_root.visible = true
			_player._avatar_root.rotation = Vector3.ZERO
		if not _player._rig.is_empty():
			HumanoidRigHelper.apply_pose(_player._rig, "type_console", 0.0, 1.0, 1.0, 0.0, 0.0, 0.0, 0.0, 0.535)

	InteriorManager.set_external_uav_pilot_view(true)
	_airfield_uav.enter_uav_manual_control()
	var pilot_cam := _airfield_uav.get_active_pilot_camera()
	if pilot_cam != null:
		pilot_cam.current = true
		pilot_cam.make_current()

	_active_aerial_mode = "uav"
	_sync_atmosphere(true)
	_update_rain_particles()
	if _hud != null:
		_hud.set_hud_mode("uav")
	if _uav_hud != null:
		_uav_hud.show_for_uav(_airfield_uav, "UAV-01 · Trinh Sát Biển Đảo", "uav")

	var toast_msg := str(ctx.get("toast", "[UAV] Thủ Trưởng ngồi vào đài GCS-02 — Tiếp quản điều khiển trực tiếp UAV-01!"))
	if _hud != null and not toast_msg.is_empty():
		_hud.show_toast(toast_msg, 4.8)
	return true


func _exit_uav01_pilot_mode(silent: bool = false) -> void:
	if _active_aerial_mode != "uav":
		return
	_active_aerial_mode = ""
	if _airfield_uav != null and is_instance_valid(_airfield_uav):
		_airfield_uav.exit_uav_manual_control()
	if _uav_hud != null:
		_uav_hud.hide_hud()
	# [H3] Restore all 7 far-culled island detail subtrees BEFORE exiting external UAV pilot view!
	_far_island_culled = false
	_tablet_3d_culled = false
	for detail_node: Node3D in [_flora, _street_life, _marine_base, _commander_residence, _fishing_town, _island_traffic, _living_ai]:
		if detail_node != null and is_instance_valid(detail_node):
			detail_node.visible = true
	if _nav_region != null and is_instance_valid(_nav_region):
		_nav_region.visible = true
	InteriorManager.set_external_uav_pilot_view(false)

	var room := InteriorManager.current_room
	if _player != null and is_instance_valid(_player):
		_player.suppress_weather_hotkey_g = false
		if room != null and is_instance_valid(room):
			var room_yaw := room.global_transform.basis.get_euler().y
			_player.teleport_to(room.global_transform * _uav_seat_stand_local, _uav_seat_stand_yaw + room_yaw)
		_player.set_player_active(true)
		if not _player._rig.is_empty():
			HumanoidRigHelper.apply_pose(_player._rig, "idle", 0.0, 1.0, 1.0)

	if _hud != null:
		_hud.set_hud_mode("foot")
		_hud.set_interior_mode(InteriorManager.is_inside_interior)
		if _player != null:
			_hud.set_camera_mode_label(_player.is_third_person)
	_last_prompt_visible = false
	_last_prompt_text = ""
	_last_chauffeur_prompt_visible = false
	GameState.has_interact_prompt = false
	_sync_atmosphere(true)
	_update_rain_particles()
	_scan_timer = PROXIMITY_SCAN_INTERVAL
	_scan_nearby_interactables()

	if not silent and _hud != null:
		_hud.show_toast("[UAV] Đã rời ghế điều khiển — UAV-01 tự động bay về quỹ đạo tuần tra Trường Sa!", 4.8)


func _deploy_commander_drone() -> bool:
	if _commander_drone == null or not is_instance_valid(_commander_drone):
		return false
	if GameState.title_screen_open or InteriorManager.is_transitioning or _defense_live_cam_active:
		return false
	if _defense_hud != null and (_defense_hud.is_console_open() or _defense_hud.is_live_cam_open()):
		return false
	if _active_aerial_mode == "drone":
		return true
	var from_csb := (_active_vehicle == _csb8002 and _csb8002 != null and is_instance_valid(_csb8002))
	if (not from_csb and _active_vehicle != null) or not _active_aerial_mode.is_empty() or is_any_minigame_active():
		if _hud != null:
			_hud.show_toast("[FLYCAM] Chỉ có thể tung Flycam cá nhân khi đang đi bộ ngoài trời hoặc ở trên Tàu CSB 8002!", 3.6)
		return false
	if InteriorManager.is_inside_interior:
		if _hud != null:
			_hud.show_toast("[FLYCAM] Hãy bước ra ngoài trời trước khi phóng Flycam cá nhân!", 3.6)
		return false
	if not from_csb and _sit_chill != null and _sit_chill.is_sitting():
		if _hud != null:
			_hud.show_toast("[FLYCAM] Hãy đứng dậy trước khi phóng Flycam cá nhân!", 3.4)
		return false
	if not from_csb and _player != null and _player.has_method("is_swimming") and bool(_player.call("is_swimming")):
		if _hud != null:
			_hud.show_toast("[FLYCAM] Không thể phóng Flycam khi đang bơi dưới nước!", 3.6)
		return false

	if _commander_jeep != null and is_instance_valid(_commander_jeep):
		_commander_jeep.cancel_orderly()
	if _hud != null:
		if _hud.is_photo_mode_open():
			_hud.close_photo_mode()
		_hud.close_npc_dialogue()
		_hud.close_modal()
		_hud.set_interact_prompt("", false)
		_hud.set_chauffeur_board_prompt("", false)
		_hud.set_call_jeep_visible(false)

	_touch_move_cache = Vector2.ZERO
	_last_prompt_visible = false
	_last_prompt_text = ""
	_last_chauffeur_prompt_visible = false
	GameState.has_interact_prompt = false

	if from_csb:
		_drone_carrier_vehicle = _csb8002
		_drone_csb_was_walking = _csb8002.is_walking_onboard()
		var pad_local := _csb8002.get_drone_launch_local_pad()
		# Launch drone BEFORE disabling ship camera so 0.85s camera transition blends smoothly from CSB 8002!
		var deployed_csb := _commander_drone.deploy_from_carrier(_player, _csb8002, pad_local)
		if not deployed_csb:
			_drone_carrier_vehicle = null
			_drone_csb_was_walking = false
			return false
		_csb8002.set_drone_remote_handover(true)
		if _csb8002_hud != null:
			_csb8002_hud.visible = false
		var csb_drone_cam := _commander_drone.get_active_pilot_camera()
		if csb_drone_cam != null:
			csb_drone_cam.current = true
			csb_drone_cam.make_current()
		_active_aerial_mode = "drone"
		_silent_drone_recall = false
		if _hud != null:
			_hud.set_hud_mode("uav")
		if _uav_hud != null:
			_uav_hud.show_for_uav(_commander_drone, "FLYCAM · CSB 8002", "drone")
		if _hud != null:
			_hud.show_toast("[FLYCAM] Đã phóng Flycam từ tàu CSB 8002 — Thuyền Phó AI tiếp quản giữ hải trình an toàn!", 5.0)
		return true

	_drone_carrier_vehicle = null
	_drone_csb_was_walking = false
	# Launch drone while player camera is still active so 0.85s camera transition blends seamlessly!
	var deployed := _commander_drone.deploy_from_player(_player)
	if not deployed:
		return false

	if _player != null and is_instance_valid(_player):
		_player.suppress_weather_hotkey_g = true
		_player.set_player_active(false)
		# Leave Commander avatar visibly standing on the island!
		_player.visible = true
		if _player._avatar_root != null:
			_player._avatar_root.visible = true
			_player._avatar_root.rotation = Vector3.ZERO
		if not _player._rig.is_empty():
			HumanoidRigHelper.apply_pose(_player._rig, "idle", 0.0, 1.0, 1.0)

	var drone_cam := _commander_drone.get_active_pilot_camera()
	if drone_cam != null:
		drone_cam.current = true
		drone_cam.make_current()

	_active_aerial_mode = "drone"
	_silent_drone_recall = false
	if _hud != null:
		_hud.set_hud_mode("uav")
	if _uav_hud != null:
		_uav_hud.show_for_uav(_commander_drone, "FLYCAM · TRƯỜNG SA", "drone")
	if _hud != null:
		_hud.show_toast("[FLYCAM] Đã phóng Flycam cá nhân! Chọn Tự Lái, Orbit Thủ Trưởng, Toàn Cảnh Đảo hoặc RTH Thu Hồi.", 5.0)
	return true


func _request_exit_commander_drone() -> void:
	if _commander_drone == null or not is_instance_valid(_commander_drone):
		_on_commander_drone_recalled()
		return
	if _commander_drone.get_drone_state_name() == "RTH":
		_commander_drone.force_recall_immediate()
	else:
		_commander_drone.recall_rth()
		if _hud != null:
			if _drone_carrier_vehicle == _csb8002:
				_hud.show_toast("[FLYCAM] Đang kích hoạt RTH — Flycam tăng tốc bám đuổi về sân đáp tàu CSB 8002...", 4.5)
			else:
				_hud.show_toast("[FLYCAM] Đang kích hoạt RTH — Flycam tự bay về vị trí Thủ Trưởng...", 4.5)


func _on_commander_drone_recalled() -> void:
	if _active_aerial_mode != "drone" and (_uav_hud == null or not _uav_hud.visible):
		_silent_drone_recall = false
		_drone_carrier_vehicle = null
		_drone_csb_was_walking = false
		return
	var carrier := _drone_carrier_vehicle
	var was_walking := _drone_csb_was_walking
	_drone_carrier_vehicle = null
	_drone_csb_was_walking = false
	_active_aerial_mode = ""
	if _uav_hud != null:
		_uav_hud.hide_hud()

	if carrier == _csb8002 and _active_vehicle == _csb8002 and _csb8002 != null and is_instance_valid(_csb8002):
		if _player != null and is_instance_valid(_player):
			_player.suppress_weather_hotkey_g = false
			_player.set_player_active(false)
		_csb8002.set_drone_remote_handover(false)
		if _csb8002_hud != null:
			_csb8002_hud.show_for_vessel(_csb8002)
		_sync_csb8002_rhib_hud_state()
		if _hud != null:
			_hud.set_hud_mode("onboard_walk" if was_walking else "submarine")
		_last_prompt_visible = false
		_last_prompt_text = ""
		_last_chauffeur_prompt_visible = false
		GameState.has_interact_prompt = false
		if not _silent_drone_recall and _hud != null:
			_hud.show_toast("[FLYCAM] Đã thu hồi Flycam hạ cánh an toàn về sân đáp tàu CSB 8002!", 4.4)
		_silent_drone_recall = false
		return

	if _player != null and is_instance_valid(_player):
		_player.suppress_weather_hotkey_g = false
		_player.set_player_active(true)
		if _player._camera != null and is_instance_valid(_player._camera):
			_player._camera.current = true
			_player._camera.make_current()
	if _hud != null:
		_hud.set_hud_mode("foot")
		_hud.set_interior_mode(InteriorManager.is_inside_interior)
		if _player != null:
			_hud.set_camera_mode_label(_player.is_third_person)
	_last_prompt_visible = false
	_last_prompt_text = ""
	_last_chauffeur_prompt_visible = false
	GameState.has_interact_prompt = false
	_scan_timer = PROXIMITY_SCAN_INTERVAL
	_scan_nearby_interactables()
	if not _silent_drone_recall and _hud != null:
		_hud.show_toast("[FLYCAM] Đã thu hồi Flycam về tay Thủ Trưởng an toàn!", 4.2)
	_silent_drone_recall = false


func _on_commander_drone_mode_changed(_mode_id: String) -> void:
	if _active_aerial_mode == "drone" and _uav_hud != null and _commander_drone != null:
		_uav_hud.update_telemetry(_commander_drone.get_uav_telemetry_dict())


func _on_uav_camera_mode_selected(mode_id: String) -> void:
	var unit := _get_active_aerial_unit()
	if unit == null or not is_instance_valid(unit):
		return
	if unit.has_method("set_camera_mode"):
		unit.call("set_camera_mode", mode_id)
	if unit.has_method("get_active_pilot_camera"):
		var cam := unit.call("get_active_pilot_camera") as Camera3D
		if cam != null:
			cam.current = true
			cam.make_current()


func _on_uav_zoom_selected(zoom_mult: float) -> void:
	var unit := _get_active_aerial_unit()
	if unit != null and is_instance_valid(unit) and unit.has_method("set_zoom"):
		unit.call("set_zoom", zoom_mult)


func _on_uav_flight_mode_selected(mode_id: String) -> void:
	var unit := _get_active_aerial_unit()
	if unit == null or not is_instance_valid(unit):
		return
	if unit.has_method("set_flight_mode"):
		unit.call("set_flight_mode", mode_id)
	if _hud == null:
		return
	if _active_aerial_mode == "uav":
		match mode_id:
			"manual":
				_hud.show_toast("[UAV] Chế độ Tự Lái trực tiếp UAV-01 (WASD/Joystick · Space/E lên · Shift/Q xuống).", 3.8)
			"orbit":
				_hud.show_toast("[UAV] Chế độ Tuần Tra quỹ đạo quanh Đảo Trường Sa Lớn.", 3.8)
			"rth":
				_hud.show_toast("[UAV] UAV-01 đang bay trở về quỹ đạo bảo vệ đảo Trường Sa.", 3.8)
	elif _active_aerial_mode == "drone":
		match mode_id:
			"manual":
				_hud.show_toast("[FLYCAM] Chế độ Tự Lái tự do (WASD/Joystick · Space/E lên · Shift/Q xuống).", 3.8)
			"orbit_player":
				_hud.show_toast("[FLYCAM] Chế độ Orbit Thủ Trưởng — Flycam bay vòng tròn quanh vị trí Thủ Trưởng!", 4.0)
			"scenic_island":
				_hud.show_toast("[FLYCAM] Chế độ Toàn Cảnh Đảo — Tự động quay 6 địa danh đẹp nhất Trường Sa Lớn!", 4.2)
			"rth":
				_hud.show_toast("[FLYCAM] Đang kích hoạt RTH — Flycam tự bay về vị trí Thủ Trưởng...", 4.2)


func _on_uav_exit_pressed() -> void:
	if _active_aerial_mode == "uav":
		_exit_uav01_pilot_mode()
	elif _active_aerial_mode == "drone":
		_request_exit_commander_drone()


func _capture_aerial_photo() -> void:
	if _capturing_photo or _active_aerial_mode.is_empty():
		return
	_capturing_photo = true
	if AudioManager != null and AudioManager.has_method("play_ui_click"):
		AudioManager.call("play_ui_click")

	var mode_snap := _active_aerial_mode
	var unit := _get_active_aerial_unit()
	var cam := get_viewport().get_camera_3d()
	if cam == null and unit != null and is_instance_valid(unit) and unit.has_method("get_active_pilot_camera"):
		cam = unit.call("get_active_pilot_camera") as Camera3D
	var ref_pos := cam.global_position if cam != null else _player.global_position
	var wonder := GameState.detect_nearby_wonder(ref_pos)

	var prev_p := _perf_analog_hud != null and _perf_analog_hud.visible
	if _uav_hud != null:
		_uav_hud.set_hidden_for_capture(true)
	if _hud != null:
		_hud.set_hud_hidden_for_capture(true)
	if _perf_analog_hud != null:
		_perf_analog_hud.visible = false
	await get_tree().process_frame
	await get_tree().process_frame

	var img: Image = null
	if DisplayServer.get_name() != "headless":
		var vp_tex := get_viewport().get_texture()
		if vp_tex != null:
			img = vp_tex.get_image()

	if _uav_hud != null:
		_uav_hud.set_hidden_for_capture(false)
	if _hud != null:
		_hud.set_hud_hidden_for_capture(false)
	if _perf_analog_hud != null:
		_perf_analog_hud.visible = prev_p
	if _hud != null:
		_hud.trigger_photo_flash()

	if img != null and not img.is_empty():
		var abs_dir := ProjectSettings.globalize_path(GameState.PHOTOS_DIR)
		DirAccess.make_dir_recursive_absolute(abs_dir)
		var prefix := "uav" if mode_snap == "uav" else "flycam"
		var fname := "%s_%d.png" % [prefix, Time.get_ticks_msec()]
		var user_path := "%s/%s" % [GameState.PHOTOS_DIR, fname]
		var err := img.save_png(user_path)
		if err == OK:
			var default_title := (
				"Không ảnh UAV-01 Trường Sa (%s)" % GameState.get_time_string()
				if mode_snap == "uav"
				else "Ảnh Flycam Trường Sa (%s)" % GameState.get_time_string()
			)
			var title := str(wonder.get("title", default_title))
			var wid := str(wonder.get("id", ""))
			GameState.register_photo(user_path, title, wid)
			if wid == "coral_reef" or wid == "blue_whale":
				IslandCommandManager.complete_civic_task("photo_coral_whale")
			if _hud != null:
				if not wid.is_empty():
					_hud.show_toast("[KỲ QUAN] ĐÃ CHỤP KỲ QUAN TỪ TRÊN KHÔNG: %s! (+5 Uy tín · +4 Quân Dân)" % title, 5.2)
				else:
					var tag := "[UAV]" if mode_snap == "uav" else "[FLYCAM]"
					_hud.show_toast("%s Đã chụp không ảnh lưu vào Album Thủ Trưởng (%s)!" % [tag, fname], 4.2)
	elif _hud != null:
		var tag := "[UAV]" if mode_snap == "uav" else "[FLYCAM]"
		_hud.show_toast("%s Đã ghi nhận khung hình không ảnh Trường Sa!" % tag, 3.4)
	_capturing_photo = false


func get_commander_drone() -> CommanderDrone:
	return _commander_drone


func get_dk1_resupply_heli() -> DK1ResupplyHeli:
	return _dk1_resupply_heli


func build_atc_flight_report() -> String:
	var casa_str := "Đậu sân đỗ"
	if _casa212 != null and is_instance_valid(_casa212):
		casa_str = _casa212.get_flight_phase()
		var kts := _casa212.get_airspeed_knots()
		if kts > 5.0:
			casa_str = "%s (%d kt)" % [casa_str, roundi(kts)]

	var uav_str := "Trực sẵn sàng (Hangar)"
	if _airfield_uav != null and is_instance_valid(_airfield_uav):
		var uav_tel := _airfield_uav.get_uav01_telemetry()
		if bool(uav_tel.get("active", false)):
			var uav_mode := str(uav_tel.get("mode", "PATROL"))
			var mode_vi := "Tuần tra"
			if uav_mode == "MANUAL":
				mode_vi = "Điều khiển tay"
			elif uav_mode == "RTH":
				mode_vi = "Quay về quỹ đạo"
			uav_str = "%s %dm (%d km/h)" % [mode_vi, roundi(float(uav_tel.get("altitude_m", 0.0))), roundi(float(uav_tel.get("speed_kmh", 0.0)))]

	var vn_str := "Đậu Sân Đỗ Tiếp Tế"
	if _dk1_resupply_heli != null and is_instance_valid(_dk1_resupply_heli):
		vn_str = _dk1_resupply_heli.get_status_label()

	var weather_vi := GameState.get_weather_label_vi()
	var wind_kt := maxi(1, roundi(GameState.wind_strength * 18.0))
	var wave_m := GameState.wave_height
	var rwy_state := "Hạn chế gió giật" if GameState.storm_factor >= 0.55 else "Khai thác tốt"

	return "[KHÔNG LƯU ATC 09/27] CASA-212: %s | UAV-01: %s | VN-8618: %s | ĐB 09/27: %s (%s, gió %d kt, sóng %.1fm)" % [
		casa_str, uav_str, vn_str, rwy_state, weather_vi, wind_kt, wave_m
	]


func deploy_commander_drone() -> bool:
	return _deploy_commander_drone()


func enter_uav01_pilot_mode_from_ops() -> bool:
	if not InteriorManager.is_inside_interior or InteriorManager.current_building_id != "uav_ops":
		return false
	var room := InteriorManager.current_room
	if room != null and is_instance_valid(room) and room.has_method("trigger_room_interact"):
		var res: Dictionary = room.call("trigger_room_interact", "pilot_uav_01")
		_process_room_interact_result(res, "pilot_uav_01")
		return _active_aerial_mode == "uav"
	return _enter_uav01_pilot_mode({})


func exit_active_aerial_mode(immediate: bool = false) -> void:
	if _active_aerial_mode == "uav":
		_exit_uav01_pilot_mode(immediate)
	elif _active_aerial_mode == "drone":
		if immediate:
			_silent_drone_recall = true
			if _commander_drone != null and is_instance_valid(_commander_drone):
				_commander_drone.force_recall_immediate()
			else:
				_on_commander_drone_recalled()
		else:
			_request_exit_commander_drone()


func get_active_aerial_mode() -> String:
	return _active_aerial_mode


func _on_hud_move_changed(move_vec: Vector2) -> void:
	if is_any_minigame_active() or not _active_aerial_mode.is_empty() or _defense_live_cam_active:
		_touch_move_cache = Vector2.ZERO
		return
	_touch_move_cache = move_vec
	if _sit_chill != null and _sit_chill.is_sitting():
		return
	if _active_vehicle != null and is_instance_valid(_active_vehicle):
		_active_vehicle.call("set_touch_input", _touch_move_cache, Vector2.ZERO)
	else:
		_player.set_virtual_move(_touch_move_cache)


func _on_hud_look_dragged(delta_px: Vector2) -> void:
	if is_any_minigame_active() or not _active_aerial_mode.is_empty() or _defense_live_cam_active:
		return
	if _sit_chill != null and _sit_chill.is_sitting():
		_sit_chill.apply_orbit_drag(delta_px)
		return
	if _active_vehicle != null and is_instance_valid(_active_vehicle):
		_active_vehicle.call("set_touch_input", _touch_move_cache, delta_px)
	else:
		_player.apply_look_delta(delta_px)


func _on_hud_jump_pressed() -> void:
	if is_any_minigame_active() or not _active_aerial_mode.is_empty() or _defense_live_cam_active:
		return
	if _sit_chill != null and _sit_chill.is_sitting():
		_sit_chill.stand_up()
		return
	if _active_vehicle == null:
		_player.request_jump()


func _on_toggle_camera() -> void:
	if is_any_minigame_active() or not _active_aerial_mode.is_empty() or _defense_live_cam_active:
		return
	if _sit_chill != null and _sit_chill.is_sitting():
		return
	if _active_vehicle != null and is_instance_valid(_active_vehicle):
		var cam_action := "periscope" if _active_vehicle == _ssn189 else "cam"
		_active_vehicle.call("trigger_action", cam_action)
		if _active_vehicle != _ssn189 and _active_vehicle != _csb8002 and not _is_active_vehicle_in_chauffeur_mode():
			_vehicle_hud.set_actions(_active_vehicle.call("get_action_buttons"))
		return
	var is_tpp := _player.toggle_camera_mode()
	_hud.set_camera_mode_label(is_tpp)


func _on_csb8002_walk_mode_changed(walking: bool) -> void:
	if _active_vehicle != _csb8002 or _hud == null or not _active_aerial_mode.is_empty():
		return
	_touch_move_cache = Vector2.ZERO
	_hud.set_hud_mode("onboard_walk" if walking else "submarine")


# ==============================================================================
# V6.0.4 WAVE 3 — PORT RHIB DAVIT, HOIST & BASTION-P / S-400 FIRE CONTROL FLOW
# ==============================================================================
func _sync_csb8002_rhib_hud_state() -> void:
	if _csb8002_hud == null or not is_instance_valid(_csb8002_hud):
		return
	if _csb_rhib_cano == null or not is_instance_valid(_csb_rhib_cano):
		_csb8002_hud.set_rhib_state(false, false)
		return
	var deployed := _csb_rhib_cano.get_rhib_state() != CSBRhibCano.RhibState.STOWED_ON_DAVIT
	_csb8002_hud.set_rhib_state(deployed, _csb_rhib_cano.can_hoist_now())


func _on_rhib_davit_state_changed(_new_state: int) -> void:
	_sync_csb8002_rhib_hud_state()


func _on_csb_davit_toggle_requested() -> void:
	if _csb_rhib_cano == null or not is_instance_valid(_csb_rhib_cano):
		if _csb8002 != null and is_instance_valid(_csb8002):
			_csb8002.toggle_port_davit()
		return
	var st := _csb_rhib_cano.get_rhib_state()
	if st == CSBRhibCano.RhibState.STOWED_ON_DAVIT:
		_csb_rhib_cano.request_lower_from_davit()
		_sync_csb8002_rhib_hud_state()
	elif st == CSBRhibCano.RhibState.DEPLOYED_WATER:
		if _csb_rhib_cano.can_hoist_now():
			_handle_rhib_hoist_to_csb(false)
		elif _hud != null:
			_hud.show_toast("[XUỒNG CSB 8002-01] Canô RHIB đang ở xa mạn trái (> 24m) hoặc tốc độ chênh lệch lớn (> 8.5 kt). Hãy đưa Canô áp sát CSB 8002 trước khi cẩu!", 4.8)
	elif _hud != null:
		_hud.show_toast("[XUỒNG CSB 8002-01] Cần cẩu mạn trái đang vận hành cáp, vui lòng chờ giây lát...", 3.0)


func _on_rhib_hoist_requested() -> void:
	_handle_rhib_hoist_to_csb(_active_vehicle == _csb_rhib_cano)


func _handle_rhib_hoist_to_csb(from_inside_rhib: bool) -> void:
	if _csb_rhib_cano == null or not is_instance_valid(_csb_rhib_cano):
		return
	if not _csb_rhib_cano.can_hoist_now():
		if _hud != null:
			_hud.show_toast("[XUỒNG CSB 8002-01] Cần áp sát mạn trái CSB 8002 (< 24m) và giảm tốc (< 8.5 kt) trước khi cẩu lên tàu!", 4.5)
		return
	if from_inside_rhib and _active_vehicle == _csb_rhib_cano:
		_touch_move_cache = Vector2.ZERO
		_csb_rhib_cano.exit_vehicle()
		_active_vehicle = null
		_vehicle_hud.hide_hud()
		_sub_hud.hide_hud()
		if _csb8002 != null and is_instance_valid(_csb8002):
			_enter_vehicle(_csb8002, "rhib_hoist")
		else:
			_player.set_player_active(true)
			_hud.set_hud_mode("foot")
	_csb_rhib_cano.request_hoist_to_davit()
	_sync_csb8002_rhib_hud_state()


func _open_defense_fire_control(modal_id: String) -> void:
	if _defense_hud == null or not is_instance_valid(_defense_hud) or _missile_sim == null or not is_instance_valid(_missile_sim):
		return
	if _hud != null:
		if _hud.is_photo_mode_open():
			_hud.close_photo_mode()
		_hud.close_npc_dialogue()
		_hud.close_modal()
		_hud.set_interact_prompt("", false)
		_hud.set_chauffeur_board_prompt("", false)
		_hud.set_call_jeep_visible(false)
	_touch_move_cache = Vector2.ZERO
	_last_prompt_visible = false
	_last_prompt_text = ""
	GameState.has_interact_prompt = false
	GameState.modal_open = true
	GameState.release_mouse_capture()
	if modal_id == "s400_fire_control":
		var site_id := "s400_ne" if InteriorManager.current_building_id == "s400_ops_ne" else "s400_nw"
		_missile_sim.select_s400_site(site_id)
		_defense_hud.open_console("console_s400")
	else:
		_defense_hud.open_console("console_bastion")


func _on_defense_live_cam_entered(_system_type: String, _cam_mode: int) -> void:
	_defense_live_cam_active = true
	GameState.modal_open = false
	_touch_move_cache = Vector2.ZERO
	_last_prompt_visible = false
	_last_prompt_text = ""
	_last_chauffeur_prompt_visible = false
	GameState.has_interact_prompt = false
	if _player != null and is_instance_valid(_player):
		_player.suppress_weather_hotkey_g = true
		_player.set_player_active(false)
	InteriorManager.set_external_uav_pilot_view(true)
	if _hud != null:
		_hud.set_hud_mode("uav")
	if _missile_sim != null and is_instance_valid(_missile_sim):
		var cam := _missile_sim.get_active_camera()
		if cam != null and is_instance_valid(cam):
			cam.current = true
			cam.make_current()
	_sync_atmosphere(true)
	_update_rain_particles()


func _on_defense_live_cam_exited() -> void:
	if not _defense_live_cam_active:
		return
	_defense_live_cam_active = false
	# Restore all 7 far-culled island detail subtrees BEFORE exiting external Layer-1 view!
	_far_island_culled = false
	_tablet_3d_culled = false
	for detail_node: Node3D in [_flora, _street_life, _marine_base, _commander_residence, _fishing_town, _island_traffic, _living_ai]:
		if detail_node != null and is_instance_valid(detail_node):
			detail_node.visible = true
	if _nav_region != null and is_instance_valid(_nav_region):
		_nav_region.visible = true
	InteriorManager.set_external_uav_pilot_view(false)
	if _player != null and is_instance_valid(_player):
		_player.suppress_weather_hotkey_g = false
		_player.set_player_active(true)
	if _hud != null:
		_hud.set_hud_mode("foot")
		_hud.set_interior_mode(InteriorManager.is_inside_interior)
		if _player != null:
			_hud.set_camera_mode_label(_player.is_third_person)
	_last_prompt_visible = false
	_last_prompt_text = ""
	_last_chauffeur_prompt_visible = false
	GameState.has_interact_prompt = false
	_sync_atmosphere(true)
	_update_rain_particles()
	_scan_timer = PROXIMITY_SCAN_INTERVAL
	_scan_nearby_interactables()


func _on_defense_console_closed() -> void:
	GameState.modal_open = false
	if _defense_live_cam_active:
		_on_defense_live_cam_exited()


func _on_defense_toast_requested(msg: String) -> void:
	if _hud != null and not msg.is_empty():
		_hud.show_toast(msg, 4.8)


func _cleanup_v604_active_systems(reset_world_objects: bool = false) -> void:
	if _defense_hud != null and is_instance_valid(_defense_hud):
		if _defense_hud.is_console_open() or _defense_hud.is_live_cam_open() or _defense_live_cam_active:
			_defense_hud.close_hud()
	if _defense_live_cam_active:
		_on_defense_live_cam_exited()
	GameState.modal_open = false
	if _missile_sim != null and is_instance_valid(_missile_sim):
		_missile_sim.reset_active_engagements(reset_world_objects)
	if not _active_aerial_mode.is_empty():
		exit_active_aerial_mode(true)
	_drone_carrier_vehicle = null
	_drone_csb_was_walking = false
	if reset_world_objects and _csb_rhib_cano != null and is_instance_valid(_csb_rhib_cano):
		if _active_vehicle == _csb_rhib_cano:
			_exit_active_vehicle()
		_csb_rhib_cano.restore_save_state({})
		_sync_csb8002_rhib_hud_state()


func get_csb_rhib_cano() -> CSBRhibCano:
	return _csb_rhib_cano


func get_missile_defense_simulator() -> MissileDefenseSimulator:
	return _missile_sim


func get_defense_fire_control_hud() -> DefenseFireControlHUD:
	return _defense_hud


func is_defense_live_cam_active() -> bool:
	return _defense_live_cam_active


func _on_vehicle_action_pressed(action_id: String) -> void:
	if _active_vehicle == null or not is_instance_valid(_active_vehicle):
		return
	if action_id == "sonar_ping":
		if AudioManager != null:
			AudioManager.play_sonar_ping()
		else:
			IslandCommandManager.play_sonar_ping()
	_active_vehicle.call("trigger_action", action_id)
	if _active_vehicle != _ssn189 and _active_vehicle != _csb8002:
		_vehicle_hud.set_actions(_active_vehicle.call("get_action_buttons"))


func _apply_graphics_profile() -> void:
	var want_q := GameState.graphics_quality
	var want_res := GameState.resolution_3d_scale
	var want_fps := GameState.fps_cap
	var want_ocean_fast := 1 if GameState.should_use_fast_ocean_shader() else 0
	if want_q == _applied_gfx_quality and is_equal_approx(want_res, _applied_res_3d_scale) and want_fps == _applied_fps_cap and want_ocean_fast == _applied_ocean_fast:
		return
	_applied_gfx_quality = want_q
	_applied_res_3d_scale = want_res
	_applied_fps_cap = want_fps
	_applied_ocean_fast = want_ocean_fast
	var is_mobile := OS.has_feature("mobile") or OS.has_feature("ios") or OS.has_feature("android")
	GameState.sync_viewport_graphics_settings()
	var q := GameState.graphics_quality
	if _sun_light != null:
		_sun_light.shadow_bias = 0.03
		_sun_light.shadow_normal_bias = 1.5
		if q == 0:
			_sun_light.directional_shadow_mode = DirectionalLight3D.SHADOW_ORTHOGONAL
			_sun_light.directional_shadow_blend_splits = false
			_sun_light.directional_shadow_max_distance = 95.0
		elif q == 1:
			_sun_light.directional_shadow_mode = DirectionalLight3D.SHADOW_PARALLEL_2_SPLITS
			_sun_light.directional_shadow_blend_splits = false
			_sun_light.directional_shadow_max_distance = 110.0
		else:
			_sun_light.directional_shadow_mode = DirectionalLight3D.SHADOW_PARALLEL_2_SPLITS
			_sun_light.directional_shadow_blend_splits = not is_mobile
			_sun_light.directional_shadow_max_distance = 110.0
	if _world_env != null and _world_env.environment != null:
		var env := _world_env.environment
		var nf := clampf(GameState.night_factor, 0.0, 1.0)
		if env.sky != null:
			env.sky.process_mode = Sky.PROCESS_MODE_REALTIME
			env.sky.radiance_size = Sky.RADIANCE_SIZE_128 if is_mobile else Sky.RADIANCE_SIZE_256
		env.tonemap_mode = Environment.TONE_MAPPER_AGX
		env.tonemap_exposure = 1.05
		env.ambient_light_sky_contribution = 0.62
		env.glow_enabled = (nf > 0.08)
		env.glow_normalized = true
		env.glow_intensity = lerpf(0.14, 0.28, nf) if q == 0 else lerpf(0.18, 0.38, nf)
		env.glow_bloom = lerpf(0.0, 0.04, nf)
		env.glow_hdr_threshold = lerpf(1.85, 1.05, nf)
		# SSAO is only supported on Forward+/Compatibility renderers (guard prevents Mobile renderer warning!)
		var supports_ssao := RenderingServer.get_current_rendering_method() != "mobile"
		env.ssao_enabled = supports_ssao and ((not is_mobile and q >= 1) or (is_mobile and q >= 2))
		env.ssao_radius = 1.2
		env.ssao_intensity = 0.85
	if _ocean_mesh != null and _ocean_mesh.has_method("sync_shader_variant"):
		_ocean_mesh.call("sync_shader_variant")


func _sync_atmosphere(force_sky_sync: bool = false) -> void:
	var is_uav_pilot_view := InteriorManager.is_external_uav_pilot_view_active()
	var is_live_layer_interior := InteriorManager.is_inside_interior and InteriorManager._uses_live_layer_isolation(InteriorManager.current_building_id)
	if InteriorManager.is_inside_interior and not is_live_layer_interior and not is_uav_pilot_view:
		return

	# Check if active camera is submerged beneath live Gerstner wave surface (never apply abyssal fog to Layer-2 live interiors at y=-180!)
	var cam := get_viewport().get_camera_3d()
	var underwater_depth := 0.0
	var is_submerged := false
	if not is_live_layer_interior and not is_uav_pilot_view and cam != null:
		var surf_y := OceanPhysics.sample_wave_height(cam.global_position.x, cam.global_position.z) if OceanPhysics != null else 0.0
		underwater_depth = maxf(0.0, surf_y - cam.global_position.y)
		is_submerged = cam.global_position.y < (surf_y - 0.85)

	var dt := get_process_delta_time()
	_sky_sync_accum += dt
	var sun_moved := true
	if _last_sky_sun_dir.length_squared() > 0.5:
		# Chord^2 threshold for > 0.15 deg sun direction change: (2*sin(0.075 deg))^2 ~= 6.85e-6
		sun_moved = _last_sky_sun_dir.distance_squared_to(GameState.sun_direction) > 0.00000685
	var weather_changed := (
		GameState.weather != _last_sky_weather
		or absf(GameState.storm_factor - _last_sky_storm) > 0.015
		or absf(GameState.rain_factor - _last_sky_rain) > 0.015
	)
	var need_sky_sync := force_sky_sync or _sky_sync_accum >= 0.5 or sun_moved or weather_changed

	if _sun_light != null:
		if need_sky_sync:
			var dir := GameState.active_light_direction
			if dir.length_squared() > 0.001:
				var up_ref := Vector3.FORWARD if absf(dir.y) > 0.97 else Vector3.UP
				_sun_light.basis = Basis.looking_at(-dir, up_ref)
			_sun_light.light_color = GameState.light_color
		var depth_atten := clampf(1.0 - underwater_depth / 120.0, 0.04, 1.0) if is_submerged else 1.0
		_sun_light.light_energy = GameState.light_energy * depth_atten

	if need_sky_sync:
		_sky_sync_accum = 0.0
		_last_sky_sun_dir = GameState.sun_direction
		_last_sky_weather = GameState.weather
		_last_sky_storm = GameState.storm_factor
		_last_sky_rain = GameState.rain_factor
		if _sky_mat != null:
			_sky_mat.set_shader_parameter("u_sun_dir", GameState.sun_direction)
			_sky_mat.set_shader_parameter("u_moon_dir", GameState.moon_direction)
			_sky_mat.set_shader_parameter("u_day_factor", GameState.day_factor)
			_sky_mat.set_shader_parameter("u_sunset_factor", GameState.sunset_factor)
			_sky_mat.set_shader_parameter("u_storm_factor", GameState.storm_factor)
			_sky_mat.set_shader_parameter("u_horizon_color", GameState.horizon_color)
			_sky_mat.set_shader_parameter("u_zenith_color", GameState.zenith_color)

	if _world_env != null and _world_env.environment != null:
		var env := _world_env.environment
		var nf := clampf(GameState.night_factor, 0.0, 1.0)
		var sf := clampf(GameState.storm_factor, 0.0, 1.0)
		var q := GameState.graphics_quality
		# V4.0 Wave 1 + V6.0.2: Photorealistic AgX tonemapping + disable 5-mip HDR Glow completely in daytime!
		env.tonemap_mode = Environment.TONE_MAPPER_AGX
		env.tonemap_exposure = 1.05
		env.ambient_light_sky_contribution = 0.62
		env.glow_enabled = (nf > 0.08)
		env.glow_bloom = lerpf(0.0, 0.04, nf)
		env.glow_hdr_threshold = lerpf(1.85, 1.05, nf)
		env.glow_intensity = lerpf(0.14, 0.28, nf) if q == 0 else lerpf(0.18, 0.38, nf)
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
			# V4.0 Wave 1: Coastal ground-bounce ambient fill (replaces Godot's pitch-black default ambient_light_color!)
			var c_amb_day := Color(0.56, 0.60, 0.64)
			var c_amb_gold := Color(0.68, 0.52, 0.38)
			var c_amb_storm := Color(0.32, 0.37, 0.44)
			var c_amb_night := Color(0.24, 0.33, 0.46)
			var amb_c := c_amb_day.lerp(c_amb_gold, clampf(GameState.sunset_factor * 0.78, 0.0, 1.0))
			amb_c = amb_c.lerp(c_amb_storm, sf * 0.75).lerp(c_amb_night, nf)
			env.ambient_light_color = amb_c
			env.fog_light_color = GameState.horizon_color
			# Subtle distant rain mist enhancement when raining/storming
			env.fog_density = GameState.fog_density + GameState.rain_factor * 0.00055
			env.fog_sky_affect = lerpf(0.18, 0.35, sf)

	# V3.0 Wave 4 + V6.0.2: Smoothly wet paved surfaces in 12s during rain; skip uniform push when completely dry!
	if GameState.rain_factor > 0.08:
		_surface_wetness = move_toward(_surface_wetness, clampf(maxf(GameState.rain_factor, GameState.storm_factor), 0.35, 1.0), dt / 12.0)
	else:
		_surface_wetness = move_toward(_surface_wetness, 0.0, dt / 25.0)

	WorldBuilderUtils.update_night_window_glow(GameState.night_factor)
	WorldBuilderUtils.update_flag_wind(GameState.wind_strength)
	var is_dry_now := (_surface_wetness <= 0.0001 and GameState.rain_factor <= 0.0001)
	if not is_dry_now or not _wet_surfaces_synced_dry:
		_wet_surfaces_synced_dry = is_dry_now
		WorldBuilderUtils.update_wet_surfaces(
			_surface_wetness,
			GameState.rain_factor,
			GameState.night_factor,
			OceanPhysics.ocean_time,
			GameState.horizon_color,
			GameState.zenith_color,
			GameState.sun_direction,
			GameState.light_color
		)


func set_surface_wetness_immediate(wet: float) -> void:
	_surface_wetness = clampf(wet, 0.0, 1.0)
	_wet_surfaces_synced_dry = (_surface_wetness <= 0.0001 and GameState.rain_factor <= 0.0001)
	WorldBuilderUtils.update_wet_surfaces(
		_surface_wetness,
		GameState.rain_factor,
		GameState.night_factor,
		OceanPhysics.ocean_time,
		GameState.horizon_color,
		GameState.zenith_color,
		GameState.sun_direction,
		GameState.light_color
	)


func _run_external_verify_script(script_path: String) -> void:
	var scr := ResourceLoader.load(script_path) as GDScript
	if scr == null:
		push_error("Cannot load verify script: " + script_path)
		get_tree().quit(2)
		return
	var runner := scr.new() as Node
	if runner != null:
		add_child(runner)
		runner.call("run_verification", self)


func _build_hardware_occluder() -> void:
	if _occluder_inst == null:
		return
	var verts := PackedVector3Array()
	var indices := PackedInt32Array()
	for src in [_island, _naval_dockyard, _mainland_port, _fishing_town, _marine_base, _commander_residence, _airfield_uav, _dk1_platform]:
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
	pmat.direction = Vector3(0.0, -1.0, 0.0)
	pmat.spread = 2.0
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
	var is_ext_uav := InteriorManager.is_external_uav_pilot_view_active()
	var submerged := false
	if cam != null:
		var surf_y := OceanPhysics.sample_wave_height(cam.global_position.x, cam.global_position.z) if OceanPhysics != null else 0.0
		submerged = cam.global_position.y < (surf_y - 0.45)
	var active := GameState.rain_factor > 0.08 and (not InteriorManager.is_inside_interior or is_ext_uav) and not submerged
	_rain_particles.emitting = active
	if active and cam != null:
		var wind := clampf(GameState.wind_strength, 0.2, 2.5)
		var slant_x := 0.14 + wind * 0.20
		var slant_z := 0.07 + wind * 0.10
		# Align node basis strictly with fall_dir while keeping local pmat.direction = (0, -1, 0)
		# so raindrop streaks stay 100% parallel to their true falling trajectory (zero double-slanting!)
		var fall_dir := Vector3(slant_x, -1.0, slant_z).normalized()
		var up_axis := -fall_dir
		var right_axis := up_axis.cross(Vector3.BACK).normalized()
		var back_axis := right_axis.cross(up_axis).normalized()
		_rain_particles.basis = Basis(right_axis, up_axis, back_axis)
		var pmat := _rain_particles.process_material as ParticleProcessMaterial
		if pmat != null:
			pmat.direction = Vector3(0.0, -1.0, 0.0)
			pmat.gravity = fall_dir * 9.8
			pmat.initial_velocity_min = 22.0 + wind * 5.0
			pmat.initial_velocity_max = 30.0 + wind * 7.5
		_rain_particles.global_position = cam.global_position + Vector3(-slant_x * 6.0, 14.0, -slant_z * 6.0)
		_rain_particles.amount_ratio = clampf(GameState.rain_factor, 0.25, 1.0)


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
	nav_mesh.filter_baking_aabb = AABB(Vector3(-340.0, 2.25, -435.0), Vector3(715.0, 3.20, 575.0))
	var src_data := NavigationMeshSourceGeometryData3D.new()
	NavigationServer3D.parse_source_geometry_data(nav_mesh, src_data, _nav_region)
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
	dismiss_title_screen()
	_hud.set_hud_hidden_for_capture(true)
	_vehicle_hud.visible = false
	_sub_hud.visible = false
	GameState.time_paused = true
	DirAccess.make_dir_recursive_absolute(out_dir)

	var qa_cam := Camera3D.new()
	qa_cam.name = "QACaptureCamera"
	qa_cam.fov = 62.0
	qa_cam.near = 0.2
	qa_cam.far = 9000.0
	add_child(qa_cam)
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
		if _open_ocean != null and _open_ocean.has_method("_update_distance_streaming"):
			_open_ocean.call("_update_distance_streaming", qa_cam.global_position, true)
		_sync_atmosphere()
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
	dismiss_title_screen()
	_hud.set_hud_hidden_for_capture(true)
	_vehicle_hud.visible = false
	_sub_hud.visible = false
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
	_player.set_camera_mode(true) # Start in TPP to verify indoor 1.35m retract + auto-FPP in submarine!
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
			tpp_indoor_arm = _player._desired_spring_length()
		elif bid == "submarine_interior":
			sub_auto_fpp = not _player.is_third_person
			# Place player directly inside Bulkhead #1 threshold (local z = 15.5) and verify anti-trap refuses close!
			_player.global_position = InteriorManager.current_room.to_global(Vector3(0.0, 0.08, 15.5))
			var res: Dictionary = InteriorManager.current_room.call("trigger_room_interact", "watertight_door_1")
			sub_antitrap_ok = str(res.get("toast", "")).contains("ngưỡng")
	await InteriorManager.exit_to_island(true)
	for _f in range(5):
		await get_tree().process_frame
	var leaked_children := _interior_stage.get_child_count()
	print("[InteriorQA] StressTest rooms=%d lightmap_gi=%d leaked_stage_children=%d tpp_indoor_arm=%.2f sub_auto_fpp=%s sub_antitrap=%s" % [
		stress_rooms.size(), total_lm, leaked_children, tpp_indoor_arm, str(sub_auto_fpp), str(sub_antitrap_ok)
	])

	# 2. Capture 10 live Vulkan Forward Mobile GPU interior views (spawn views + showcase angles)
	_player.set_camera_mode(false)
	var qa_cam := Camera3D.new()
	qa_cam.name = "InteriorQACamera"
	qa_cam.fov = 68.0
	qa_cam.near = 0.08
	qa_cam.far = 120.0
	add_child(qa_cam)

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
				qa_cam.global_position = _player.global_position + Vector3(0.0, 1.56, 0.0)
				var fwd := -_player.global_transform.basis.z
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
	print("[InteriorQA] Final stage children=%d" % _interior_stage.get_child_count())
	get_tree().quit(0)


func _find_npc_by_id(target_id: String) -> IslandNPC:
	if _living_ai == null:
		return null
	for n in _living_ai.npcs:
		if n != null and n.npc_id == target_id:
			return n
	return null


func _run_capture_phase5(out_dir: String) -> void:
	dismiss_title_screen()
	_hud.set_hud_hidden_for_capture(true)
	_vehicle_hud.visible = false
	_sub_hud.visible = false
	GameState.time_paused = true
	DirAccess.make_dir_recursive_absolute(out_dir)

	# Wait until LivingIslandAI finishes spawning all 61 NPCs AND applies initial NavMesh schedule!
	for _w in range(45):
		if _living_ai != null and _living_ai.npcs.size() >= 60 and not _living_ai._last_phase_key.is_empty():
			break
		await get_tree().physics_frame

	print("[Phase5QA] Total spawned NPCs=%d" % (_living_ai.npcs.size() if _living_ai != null else 0))

	var qa_cam := Camera3D.new()
	qa_cam.name = "Phase5QACamera"
	qa_cam.fov = 48.0
	qa_cam.near = 0.08
	qa_cam.far = 400.0
	add_child(qa_cam)
	qa_cam.make_current()

	# Warm golden morning sun angled onto Sovereignty Monument Plaza so every face & uniform is richly lit!
	GameState.set_time_hours(9.50)
	GameState.set_weather("calm")
	_sync_atmosphere()
	if _living_ai != null:
		_living_ai.apply_schedule_for_hour(9.50, true)
		_living_ai.set_process(false)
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
		_player.global_position = stage_pos + Vector3(0.0, 0.0, 9.0)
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
	_player.set_camera_mode(true)
	_player.apply_outfit(0)
	_player.global_position = stage_pos + Vector3(4.5, 0.0, 0.0)
	_player.rotation.y = stage_yaw
	_player._avatar_root.visible = true
	_player._avatar_root.rotation.y = 0.0
	HumanoidRigHelper.apply_pose(_player._rig, "salute", 0.3, 1.0, 1.0)
	var pfwd := -_player.global_transform.basis.z
	var pright := _player.global_transform.basis.x
	qa_cam.global_position = _player.global_position + pfwd * 2.15 + pright * 0.45 + Vector3(0.0, 1.32, 0.0)
	qa_cam.look_at(_player.global_position + Vector3(0.0, 1.18, 0.0), Vector3.UP)
	for _f in range(8):
		await get_tree().process_frame
		HumanoidRigHelper.apply_pose(_player._rig, "salute", 0.3, 1.0, 1.0)
	var img_cmd := get_viewport().get_texture().get_image()
	if img_cmd != null:
		img_cmd.save_png(out_dir.path_join("p5_05_commander_tpp_2m.png"))
		print("[Phase5QA] Saved p5_05_commander_tpp_2m.png")

	# 6. CommanderJeep Seated Avatar Close-Up (3/4 front-driver side!)
	if _commander_jeep != null and _commander_jeep._seated_commander != null:
		_commander_jeep._seated_commander.visible = true
		var jp := _commander_jeep.global_position
		var jfwd := _commander_jeep.global_transform.basis.z
		var jright := _commander_jeep.global_transform.basis.x
		qa_cam.global_position = jp + jfwd * 2.35 + jright * 1.45 + Vector3(0.0, 1.72, 0.0)
		qa_cam.look_at(jp + Vector3(0.0, 1.15, 0.0), Vector3.UP)
		for _f in range(8):
			await get_tree().process_frame
		var img_jp := get_viewport().get_texture().get_image()
		if img_jp != null:
			img_jp.save_png(out_dir.path_join("p5_06_jeep_commander_avatar.png"))
			print("[Phase5QA] Saved p5_06_jeep_commander_avatar.png")
		_commander_jeep._seated_commander.visible = false

	# 7. Furnished Interiors with Live Seated / Working / Playing NPCs + Submarine Crew!
	_player.set_camera_mode(false) # Hide TPP avatar so classroom view is 100% unobstructed!
	qa_cam.fov = 64.0
	var interior_shots: Array[Dictionary] = [
		{"file": "p5_07_school_seated_kids.png", "id": "school", "time": 9.50, "pos": Vector3(-0.3, 1.78, 3.85), "target": Vector3(-0.5, 0.90, -1.8)},
		{"file": "p5_08_library_guitar_night.png", "id": "library_hall", "time": 19.50, "pos": Vector3(-1.4, 1.78, 3.10), "target": Vector3(-0.4, 1.15, -3.8)},
		{"file": "p5_09_submarine_crew_cic.png", "id": "submarine_interior", "time": 11.00, "pos": Vector3(0.15, 1.56, 6.40), "target": Vector3(0.0, 1.25, 11.20)},
		{"file": "p5_10_submarine_galley_cook.png", "id": "submarine_interior", "time": 11.00, "pos": Vector3(0.45, 1.54, -7.20), "target": Vector3(-0.65, 1.15, -10.40)},
	]
	for ishot in interior_shots:
		GameState.set_time_hours(float(ishot["time"]))
		if _living_ai != null:
			_living_ai.apply_schedule_for_hour(float(ishot["time"]), true)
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
	_sync_atmosphere()
	if _living_ai != null:
		_living_ai.apply_schedule_for_hour(9.25, true)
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
		_hud.set_hud_hidden_for_capture(false)
		qa_cam.fov = 50.0
		var cfwd := -cos_npc.global_transform.basis.z
		var cright := cos_npc.global_transform.basis.x
		qa_cam.global_position = stage_pos + cfwd * 2.45 + cright * 0.35 + Vector3(0.0, 1.42, 0.0)
		qa_cam.look_at(stage_pos + Vector3(0.0, 1.15, 0.0), Vector3.UP)
		qa_cam.make_current()
		var ddata := cos_npc.get_dialogue_data(qa_cam.global_position)
		_hud.open_npc_dialogue(ddata)
		for _f in range(10):
			await get_tree().process_frame
		var img_dlg := get_viewport().get_texture().get_image()
		if img_dlg != null:
			img_dlg.save_png(out_dir.path_join("p5_11_npc_dialogue_ui.png"))
			print("[Phase5QA] Saved p5_11_npc_dialogue_ui.png")
		_hud.close_npc_dialogue()
		cos_npc.set_physics_process(true)

	get_tree().quit(0)


func _run_benchmark_v21(out_dir: String) -> void:
	dismiss_title_screen()
	_hud.set_hud_hidden_for_capture(true)
	_vehicle_hud.visible = false
	_sub_hud.visible = false
	GameState.time_paused = true
	DirAccess.make_dir_recursive_absolute(out_dir)

	var qa_cam := Camera3D.new()
	qa_cam.name = "V21BenchmarkCamera"
	qa_cam.fov = 62.0
	qa_cam.near = 0.12
	qa_cam.far = 9000.0
	add_child(qa_cam)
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
		_hud.open_npc_dialogue(test_npc.get_dialogue_data(_player.global_position))
		_hud.close_modal()
		var lock_still_true := GameState.modal_open and _hud.is_npc_dialogue_open()
		_open_tablet_tab(4)
		var dlg_closed_by_tablet := not _hud.is_npc_dialogue_open()
		_tablet.close_tablet()
		print("[V21_QA] UI Lock Sync OK! close_modal_kept_dialogue_lock=%s tablet_closed_dialogue=%s" % [str(lock_still_true), str(dlg_closed_by_tablet)])

	# 2. Live GPU Draw-Call & FPS Benchmark across 3 Hero Outdoor Views + Pagoda Smoke + Daytime Bang Vuong Check!
	GameState.set_time_hours(9.50)
	_sync_atmosphere()
	if _living_ai != null:
		_living_ai.apply_schedule_for_hour(9.50, true)

	var views: Array[Dictionary] = [
		{"name": "Plaza", "file": "v21_01_plaza.png", "pos": Vector3(-16.0, 6.0, -110.0), "target": Vector3(0.0, 5.5, -172.0)},
		{"name": "Town",  "file": "v21_02_town.png",  "pos": Vector3(-142.0, 5.5, -158.0), "target": Vector3(-142.0, 4.0, -225.0)},
		{"name": "Pier",  "file": "v21_03_pier.png",  "pos": Vector3(24.0, 6.2, -14.0),    "target": Vector3(88.0, 3.8, 10.0)},
		{"name": "PagodaSmoke", "file": "v21_04_pagoda_smoke.png", "pos": Vector3(106.5, 4.6, -182.5), "target": Vector3(117.0, 4.8, -191.5)},
	]

	for vw in views:
		qa_cam.global_position = vw["pos"]
		qa_cam.look_at(vw["target"], Vector3.UP)
		_player.global_position = Vector3((vw["pos"] as Vector3).x, 2.52, (vw["pos"] as Vector3).z)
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
	var bv_flora := _flora.get_node_or_null("BangVuongFlowersChunks") if _flora != null else null
	var bv_res := _commander_residence.get_node_or_null("CornerBangVuongPlanter/BangVuongFlowers") if _commander_residence != null else null
	print("[V21_QA] Daytime(09:30) BangVuongFlowers visible: flora=%s residence=%s (expected false/false)" % [
		str(bv_flora.visible if bv_flora != null else false),
		str(bv_res.visible if bv_res != null else false),
	])

	# 4. Verify Interior Polish: Medical Clinic (chair + doctor stethoscope!), Radar Ops (seated operators!), Civilian House (child eating without backpack!)
	GameState.set_time_hours(9.25)
	if _living_ai != null:
		_living_ai.apply_schedule_for_hour(9.25, true)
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
	if _living_ai != null:
		_living_ai.apply_schedule_for_hour(12.25, true)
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
	for c in get_children():
		if c == _nav_region:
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

	dismiss_title_screen()
	GameState.time_paused = true
	for _i in range(8):
		await get_tree().physics_frame

	check.call(_sit_chill != null, "SitChillController instantiated in MainWorld")
	check.call(_player.collision_layer == 2 and _player.collision_mask == (1 | 2 | 8), "PlayerCommander Wave 1 Jolt Layer 4 collision preserved")
	check.call(_player._spring_arm.collision_mask == 1, "PlayerCommander SpringArm3D collision_mask == 1 preserved")
	check.call(_player._nav_obstacle != null and is_equal_approx(_player._nav_obstacle.radius, 0.55), "PlayerNavObstacle r=0.55 preserved")

	# 1. Outdoor Stone Bench Sit & Chill
	var anchors := get_tree().get_nodes_in_group("sittable_anchors")
	check.call(anchors.size() == 25, "Found all 25 outdoor sittable_anchors (count=%d)" % anchors.size())
	var bench := anchors[0] as Node3D
	var bpos: Vector3 = bench.get_meta("seat_pos")
	var byaw: float = float(bench.get_meta("yaw"))
	var bfwd := Vector3(-sin(byaw), 0.0, -cos(byaw)).normalized()

	_player.teleport_to(bpos + bfwd * 1.15, byaw + PI)
	for _i in range(4):
		await get_tree().physics_frame
	_scan_nearby_interactables()
	check.call(not _nearby_seat.is_empty(), "Outdoor stone bench detected within <2.6m")
	check.call(_hud._btn_interact.visible and _hud._btn_interact.text.contains("Ngồi Nghỉ"), "Outdoor bench interact prompt: %s" % _hud._btn_interact.text)

	GameState.set_stamina(40.0)
	_handle_interact()
	for _i in range(2):
		await get_tree().physics_frame
	check.call(_sit_chill.is_sitting() and _player.is_sitting_chill, "Sit & Chill active on outdoor stone bench")
	check.call(_player._collision_shape.disabled and _player._avatar_root.visible, "Seated disables player collider and forces 3rd-person avatar visible")
	check.call(_hud._hud_mode == "sit_chill" and _hud._sit_chill_layer.visible and not _hud._explore_layer.visible, "Minimalist Sit & Chill bar shown & gameplay HUD hidden")
	check.call(_sit_chill.get_chill_camera().current, "Cinematic Chill Orbit Camera active")

	var yaw0 := _sit_chill._orbit_yaw
	var st0 := GameState.stamina
	var t_sim0 := GameState._elapsed_time
	for _i in range(60):
		await get_tree().process_frame
	var dt_sim := maxf(GameState._elapsed_time - t_sim0, 0.01)
	var st_gain := GameState.stamina - st0
	var st_rate := st_gain / dt_sim
	var dyaw := absf(wrapf(_sit_chill._orbit_yaw - yaw0, -PI, PI))
	print("[W2_INFO] Bench sit: dt_sim=%.3fs stamina %.1f->%.1f (rate=%.2f/s) dyaw=%.4f rad" % [dt_sim, st0, GameState.stamina, st_rate, dyaw])
	check.call(st_rate >= 11.5 and st_rate <= 12.5, "Stamina regenerates at +12/s (rate=%.2f/s)" % st_rate)
	check.call(dyaw > 0.005, "Cinematic camera auto-orbits smoothly (dyaw=%.4f rad)" % dyaw)

	_sit_chill.apply_orbit_drag(Vector2(28.0, -6.0))
	check.call(_sit_chill._orbit_pause_timer >= 3.4, "User orbit drag pauses auto-orbit for 3.5s")

	_on_sit_chill_photo_requested()
	for _i in range(4):
		await get_tree().process_frame

	var stand_p := _sit_chill.stand_up()
	for _i in range(3):
		await get_tree().physics_frame
	var exp_p := bpos + bfwd * 0.75
	var serr := Vector2(stand_p.x - exp_p.x, stand_p.z - exp_p.z).length()
	check.call(not _sit_chill.is_sitting() and not _player.is_sitting_chill and not _player._collision_shape.disabled, "Stood up cleanly & restored collider")
	check.call(_hud._hud_mode == "foot" and _hud._explore_layer.visible, "ExplorationHUD restored after stand-up")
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
		check.call(not _hud._btn_call_jeep.visible, "Gọi Xe hidden inside %s" % bid)

		var room := InteriorManager.current_room
		var spos := room.global_position
		for sl in room.call("get_activity_slots"):
			if str(sl.get("name", "")) == sname:
				spos = (sl["marker"] as Marker3D).global_position
				break
		_player.teleport_to(spos + Vector3(0.0, 0.04, 0.15))
		for _i in range(3):
			await get_tree().physics_frame
		_scan_nearby_interactables()
		check.call(not _nearby_seat.is_empty() and str(_nearby_seat.get("slot_name", "")) == sname, "Detected indoor seat %s/%s" % [bid, sname])

		_handle_interact()
		for _i in range(4):
			await get_tree().physics_frame
		var st := _player.get_sit_chill_state()
		check.call(
			_sit_chill.is_sitting()
			and is_equal_approx(float(st["seat_height"]), float(ic["h"]))
			and str(st["prop"]) == str(ic["prop"])
			and str(st["anim"]) == str(ic["anim"]),
			"Indoor sit pose/prop/height exact for %s/%s (h=%.3f prop=%s anim=%s)" % [bid, sname, float(st["seat_height"]), str(st["prop"]), str(st["anim"])]
		)

		var in_stand := _sit_chill.stand_up()
		for _i in range(3):
			await get_tree().physics_frame
		var space := get_world_3d().direct_space_state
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
		_commander_jeep._nav_obstacle != null
		and is_equal_approx(_commander_jeep._nav_obstacle.radius, 2.6)
		and _commander_jeep._nav_obstacle.avoidance_enabled
		and not _commander_jeep._nav_obstacle.affect_navigation_mesh,
		"Jeep NavigationObstacle3D r=2.6 RVO active"
	)

	var call_pos := Vector3(62.0, 2.55, -124.0)
	_player.teleport_to(call_pos, 0.0)
	for _i in range(5):
		await get_tree().physics_frame
	_scan_nearby_interactables()
	var dist0 := Vector2(_commander_jeep.global_position.x - call_pos.x, _commander_jeep.global_position.z - call_pos.z).length()
	check.call(dist0 > 18.0 and _hud._btn_call_jeep.visible, "Gọi Xe visible outdoors when Jeep >18m away (dist=%.1fm)" % dist0)

	var ok_call := _commander_jeep.call_orderly_jeep(_player)
	check.call(ok_call and _commander_jeep.is_orderly_summoning() and _commander_jeep._orderly_driver.visible, "call_orderly_jeep() summoned Công vụ Hùng visibly")

	var arrived := false
	var peak_kmh := 0.0
	for _f in range(1200):
		await get_tree().physics_frame
		peak_kmh = maxf(peak_kmh, _commander_jeep._speed_kmh)
		if _commander_jeep.get_drive_mode() == CommanderJeep.DriveMode.ORDERLY_WAITING:
			arrived = true
			break
	var dist1 := Vector2(_commander_jeep.global_position.x - call_pos.x, _commander_jeep.global_position.z - call_pos.z).length()
	print("[W2_INFO] Orderly summon: arrived=%s dist %.1fm->%.2fm peak=%.1f km/h pos=%s" % [str(arrived), dist0, dist1, peak_kmh, str(_commander_jeep.global_position)])
	check.call(peak_kmh > 8.0, "Jeep drove via real VehicleBody3D physics (peak=%.1f km/h)" % peak_kmh)
	check.call(arrived and dist1 >= 3.2 and dist1 <= 6.2, "Orderly stopped cleanly ~4.5-5.5m from Thủ Trưởng (dist=%.2fm)" % dist1)

	for _i in range(4):
		await get_tree().physics_frame
	_scan_nearby_interactables()
	check.call(_nearby_target == _commander_jeep and _hud._btn_interact.visible and _hud._btn_chauffeur_board.visible, "Dual [E] Self-Drive & [G] Ngồi Ghế Phụ prompts shown near Jeep")

	# Enter Chauffeur Mode
	_enter_jeep_chauffeur()
	for _i in range(4):
		await get_tree().physics_frame
	check.call(_commander_jeep.is_chauffeur_mode() and _player.is_in_chauffeur_mode(), "Entered Chauffeur Mode passenger state")
	check.call(_commander_jeep._orderly_driver.visible, "Orderly stays behind steering wheel in Chauffeur Mode")
	check.call(_commander_jeep._seated_commander.visible and _commander_jeep._seated_commander.position.distance_to(CommanderJeep.PASSENGER_SEAT_POS) < 0.05, "Thủ Trưởng seated visibly in front passenger seat")
	check.call(_hud._hud_mode == "chauffeur" and _hud._chauffeur_layer.visible and not _vehicle_hud.visible, "Chauffeur HUD active without VehicleHUD overlap")
	check.call(_commander_jeep.get_quick_destinations().size() == 8 and _hud._chauffeur_dest_btns.size() == 8, "All 8 quick destinations available")

	# GPS auto-drive
	GameState.set_gps_pin("Đài Chỉ Huy", Vector3(12.0, 2.52, -196.0))
	for _i in range(4):
		await get_tree().physics_frame
	check.call(_commander_jeep.get_drive_mode() == CommanderJeep.DriveMode.CHAUFFEUR_DRIVING, "GPS pin immediately engages Orderly Chauffeur driving")
	var ch0 := _commander_jeep.global_position
	for _i in range(180):
		await get_tree().physics_frame
	var ch_moved := Vector2(_commander_jeep.global_position.x - ch0.x, _commander_jeep.global_position.z - ch0.z).length()
	print("[W2_INFO] Chauffeur 3s drive displacement=%.2fm speed=%.1f km/h" % [ch_moved, _commander_jeep._speed_kmh])
	check.call(ch_moved > 3.0, "Chauffeur drives Jeep via VehicleBody3D toward GPS destination (moved=%.2fm)" % ch_moved)

	# Quick destination #2 (Sân Bay / UAV) + camera toggle + clean exit
	_on_chauffeur_dest_selected(2)
	for _i in range(3):
		await get_tree().physics_frame
	check.call(_commander_jeep.get_active_destination_index() == 2 and _commander_jeep._ai_dest_name == "Sân Bay / UAV", "Quick destination selector updates Orderly target")

	_on_toggle_camera()
	for _i in range(2):
		await get_tree().physics_frame
	check.call(_commander_jeep._is_cabin_cam and _commander_jeep._cabin_camera.current and _commander_jeep._cabin_camera.position.distance_to(CommanderJeep.PASSENGER_CABIN_CAM_POS) < 0.05, "Chauffeur passenger cabin view works")
	_on_toggle_camera()

	_exit_active_vehicle()
	for _i in range(4):
		await get_tree().physics_frame
	check.call(not _commander_jeep.is_chauffeur_mode() and _player.is_player_active() and not _player.is_in_chauffeur_mode(), "Exited Chauffeur Mode cleanly back to foot")
	check.call(_hud._hud_mode == "foot" and _hud._explore_layer.visible and not _hud._chauffeur_layer.visible, "HUD cleanly returned to foot exploration mode")

	# Verify [E] Self-Drive hides Orderly and puts Thủ Trưởng behind steering wheel, then exits cleanly
	_enter_vehicle(_commander_jeep)
	for _i in range(3):
		await get_tree().physics_frame
	check.call(_commander_jeep.get_drive_mode() == CommanderJeep.DriveMode.PLAYER_DRIVE and not _commander_jeep._orderly_driver.visible, "[E] Self-Drive hides Công vụ Hùng and hands wheel to Thủ Trưởng")
	_exit_active_vehicle()
	for _i in range(3):
		await get_tree().physics_frame
	check.call(_player.is_player_active() and _hud._hud_mode == "foot", "Exited [E] Self-Drive cleanly back to foot")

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
		_hud._apply_safe_area()
		for _i in range(2):
			await get_tree().process_frame
		_hud.set_hud_mode("foot")
		_hud.set_call_jeep_visible(true, false)
		_hud.set_interact_prompt("[E] Tự Lái Xe UAZ-469", true)
		_hud.set_chauffeur_board_prompt("[G] Ngồi Ghế Phụ", true)
		_hud.show_toast("[CÔNG VỤ] Xe công vụ đã tới nơi! [E] Tự Lái · [G] Ngồi Ghế Phụ", 4.0)
		for _i in range(2):
			await get_tree().process_frame
		var ov_foot: String = overlap_fn.call([_hud._minimap, _hud._btn_interact, _hud._btn_chauffeur_board, _hud._btn_call_jeep, _hud._btn_salute, _hud._btn_jump, _hud._subtitle_panel])
		check.call(ov_foot.is_empty(), "Zero HUD overlap on %s in foot+dual-jeep (%s)" % [vp_cfg["name"], ov_foot])

		_hud.set_hud_mode("sit_chill")
		for _i in range(2):
			await get_tree().process_frame
		var ov_sit: String = overlap_fn.call([_hud._sit_chill_panel, _hud._subtitle_panel])
		check.call(ov_sit.is_empty(), "Zero HUD overlap on %s in sit_chill (%s)" % [vp_cfg["name"], ov_sit])

		_hud.set_hud_mode("chauffeur")
		_hud.set_chauffeur_status("Công vụ Hùng đang chở tới Bệnh Xá / Thị Trấn · 35 km/h · 142m", 3)
		for _i in range(2):
			await get_tree().process_frame
		var ov_ch: String = overlap_fn.call([_hud._chauffeur_top_pill, _hud._chauffeur_dest_bar, _hud._btn_chauf_cam, _hud._btn_chauf_map, _hud._btn_chauf_exit, _hud._subtitle_panel])
		check.call(ov_ch.is_empty(), "Zero HUD overlap on %s in chauffeur (%s)" % [vp_cfg["name"], ov_ch])

	print("=== WAVE 2 VERIFICATION SUMMARY: %d checks, %d failures ===" % [int(stats["checks"]), fails.size()])
	get_tree().quit(0 if fails.is_empty() else 1)
