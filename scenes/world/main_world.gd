extends Node3D

## Wave 6 Main World Orchestrator:
## - Single DirectionalLight3D + Atmospheric Sky + Dynamic Deep-Abyss Underwater Fog (0..250m)
## - Hardware ArrayOccluder3D across Truong Sa Island, 3 Ports, Brigade 147, Commander Residence & DK1/15
## - 29 Walkable Isolated Interiors via InteriorManager (0 LightmapGI) + 84 Living Island NPCs + 5 DK1/15 Soldiers
## - Open Ocean Archipelago (6 Offshore Islands, Coral Reef, 250m Abyss Wreck, Blue Whale/Dolphins/Manta/Seagulls)
## - Cleanly Separated GTA HUDs: ExplorationHUD (>90% open), VehicleHUD, SubmarineHUD, CSB8002HUD, HQ179HUD
## - 7-Tab CommanderTablet + FleetCommandManager (4 Formations · ROE · Multi-WP GPS) + LiveFireExerciseDirector (14-Target Joint BDA)

const PROXIMITY_SCAN_INTERVAL: float = 0.12
const FISHING_MINIGAME_SCRIPT := preload("res://scenes/minigames/fishing_minigame.gd")
const VOLLEYBALL_MINIGAME_SCRIPT := preload("res://scenes/minigames/volleyball_minigame.gd")
const GUITAR_MINIGAME_SCRIPT := preload("res://scenes/minigames/guitar_minigame.gd")
const OFFSHORE_OIL_RIG_SCENE: PackedScene = preload("res://scenes/world/OffshoreOilRig.tscn")
const OIL_SCADA_OVERLAY_SCRIPT := preload("res://scenes/ui/oil_gas_scada_overlay.gd")
const NPC_SOCIAL_MEMORY_SCRIPT := preload("res://scenes/systems/npc_social_memory.gd")
const ISLAND_FESTIVAL_DECOR_SCRIPT := preload("res://scenes/world/island_festival_decor.gd")
const INTRUDER_VESSEL_SCRIPT := preload("res://scenes/vehicles/intruder_vessel.gd")
const INTRUDER_AIRCRAFT_SCRIPT := preload("res://scenes/vehicles/intruder_aircraft.gd")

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
	{"id": "civic_lighthouse", "pos": Vector3(216.0, 2.55, -128.4), "rad": 3.2, "prompt": "[E] Kiểm Tra Đèn Hải Đăng 30m Trước Đêm Giông"},
	{"id": "civic_pagoda", "pos": Vector3(114.0, 2.55, -184.0), "rad": 5.5, "prompt": "[E] Dâng Hương Cầu Bình An Tại Chùa Trường Sa"},
	{"id": "civic_veg_garden", "pos": Vector3(-187.0, 2.50, -228.5), "rad": 6.8, "prompt": "[E] Hái Rau Xanh & Nấu Liên Hoan Quân Dân"},
	{"id": "volleyball_court", "pos": Vector3(-240.0, 2.52, -203.0), "rad": 6.8, "prompt": "[E] Đánh Bóng Chuyền 3v3"},
	{"id": "open_air_canteen", "pos": Vector3(-218.5, 2.52, -198.0), "rad": 5.2, "prompt": "[E] Uống Trà Đá & Nghe Chuyện Biển Đảo"},
]

const CANTEEN_ISLAND_STORIES: Array[String] = [
	"[CĂNG-TIN TRƯỜNG SA] Ly trà đá mát lạnh dưới tán bàng vuông (+25 Thể lực · +2 Tinh thần). Bác Năm ngư dân Bình Định kể: 'Đêm biển động cấp 7, thấy ánh đèn Hải Đăng Trường Sa 30m quét qua mặt sóng là anh em thuyền viên yên tâm cập Âu Tàu ngay!'",
	"[CĂNG-TIN TRƯỜNG SA] Nhâm nhi trà đá cùng chiến sĩ đảo (+25 Thể lực · +2 Tinh thần). Chú Tư chủ tàu cá kể: 'Mỗi chuyến biển xa, bà con ghé âu tàu nhận đá cây miễn phí, bơm nước ngọt từ trạm RO rồi mới yên tâm vươn khơi!'",
	"[CĂNG-TIN TRƯỜNG SA] Trà đá mát rượi gió biển Tây (+25 Thể lực · +2 Tinh thần). Cô Thư và Thầy Quân ở Trường Tiểu - Trung Học Trường Sa chia sẻ: 'Các em học sinh thích nhất buổi chiều ra sân bóng chuyền xem các chú bộ đội thi đấu dưới đèn pha!'",
	"[CĂNG-TIN TRƯỜNG SA] Ngồi ghế nhựa xanh nghe chuyện biển đảo (+25 Thể lực · +2 Tinh thần). Thiếu úy Hùng cười bảo: 'Hôm nào tàu HQ-571 cập cảng chở thư nhà với rau xanh đất liền, cả khu dân cư phía Tây vui như mở hội!'",
	"[CĂNG-TIN TRƯỜNG SA] Ly trà đá đậm tình quân dân (+25 Thể lực · +2 Tinh thần). Anh Ba thợ máy Âu Tàu nói: 'Thấy Kỳ Hạm HQ-179, CSB 8002 với Kilo 636 trực chiến ngoài quân cảng, bà con yên lòng bám biển quanh năm!'",
]

const LIGHTHOUSE_CENTER_XZ := Vector2(216.0, -138.0)
const LIGHTHOUSE_BALCONY_Y: float = 30.0
const LIGHTHOUSE_BALCONY_RETURN_POS := Vector3(216.0, 2.65, -130.6)
const LIGHTHOUSE_BALCONY_RETURN_YAW: float = PI
const LIGHTHOUSE_BALCONY_DOOR_SPOT: Dictionary = {
	"id": "lighthouse_balcony_descend",
	"pos": Vector3(216.0, 30.00, -136.60),
	"rad": 2.4,
	"prompt": "[E] Xuống Chân Tháp Hải Đăng",
}
const LIGHTHOUSE_BALCONY_BINO_SPOTS: Array[Dictionary] = [
	{
		"id": "lighthouse_balcony_binoculars",
		"pos": Vector3(214.74, 30.00, -135.66),
		"rad": 1.15,
		"prompt": "[E] Ngắm Biển Đông Qua Ống Nhòm 30m",
	},
	{
		"id": "lighthouse_balcony_binoculars",
		"pos": Vector3(217.84, 30.00, -136.08),
		"rad": 1.15,
		"prompt": "[E] Ngắm Biển Đông Qua Ống Nhòm 30m",
	},
]
const OBSERVER_CRAFT_ORDER: PackedStringArray = ["su30_1", "su30_2", "c295_aewc", "c295m", "casa212", "vn8618"]

var _sky_mat: ShaderMaterial = null
var _sky_sync_accum: float = 0.5
var _last_sky_sun_dir: Vector3 = Vector3.ZERO
var _last_sky_weather: String = ""
var _last_sky_storm: float = -1.0
var _last_sky_rain: float = -1.0
var _last_sky_wind_dir: Vector2 = Vector2.ZERO
var _cloud_uv_phase: Vector2 = Vector2.ZERO
var _cloud_warp_phase: float = 0.0
var _wet_surfaces_synced_dry: bool = false
var _rain_particles: GPUParticles3D = null
var _storm_spindrift: GPUParticles3D = null
var _spindrift_pmat: ParticleProcessMaterial = null
var _spindrift_quad: QuadMesh = null
var _spindrift_mat: StandardMaterial3D = null
var _spindrift_fade_timer: float = 0.0
var _rainbow_mesh: MeshInstance3D = null
var _surface_wetness: float = 0.0
var _door_markers_mm: Node3D = null
var _door_marker_mat: StandardMaterial3D = null

var _active_vehicle: Node = null
var _kamaz_truck: Node3D = null
var _logistics_beacon_root: Node3D = null
var _logistics_beacon_pillar: MeshInstance3D = null
var _logistics_beacon_ring: MeshInstance3D = null
var _logistics_beacon_mat_pillar: StandardMaterial3D = null
var _logistics_beacon_mat_ring: StandardMaterial3D = null
var _logistics_beacon_active: bool = false
var _logistics_beacon_pulse_t: float = 0.0
var _binoculars_overlay: BinocularsOverlay = null
var _bino_saved_hud_vis: bool = false
var _bino_saved_csb_hud_vis: bool = false
var _bino_saved_hq179_hud_vis: bool = false
var _csb_rhib_cano: CSBRhibCano = null
var _csb8005: OPV1800Vessel = null
var _csb8005_rhib: CSBRhibCano = null
var _hq179: HQ179Vessel = null
var _hq179_boat: HQ179Boat = null
var _hq179_hud: HQ179HUD = null
var _last_hq179_interior_req_frame: int = -1
var _hq179_interior_req_in_progress: bool = false
var _hq179_interior_return_to_vehicle: bool = false
var _missile_sim: MissileDefenseSimulator = null
var _defense_hud: DefenseFireControlHUD = null
var _defense_live_cam_active: bool = false
var _dk1_resupply_heli: DK1ResupplyHeli = null
var _atc_controller: AirfieldATCController = null
var _c4isr_network: AirspaceC4ISRNetwork = null
var _fleet_cmd_mgr: FleetCommandManager = null
var _exercise_director: LiveFireExerciseDirector = null
var _exercise_cam_active: bool = false
var _exercise_cam_entered_from_interior: bool = false
var _exercise_cam_saved_vehicle: Node = null
var _exercise_cam_saved_csb_walk: bool = false
var _exercise_cam_saved_hq179_walk: bool = false
var _exercise_cam_saved_chauffeur: bool = false
var _exercise_cam_hud_layer: CanvasLayer = null
var _exercise_cam_safe_root: Control = null
var _exercise_cam_top_bar: HBoxContainer = null
var _exercise_cam_lbl_title: Label = null
var _exercise_cam_lbl_status: Label = null
var _exercise_cam_lbl_bda: Label = null
var _exercise_cam_btn_cycle: Button = null
var _exercise_cam_btn_exit: Button = null
var _suppress_exercise_toasts: bool = false
var _airfield_expansion: AirfieldExpansionBuilder = null
var _aewc_bunker_exterior: AEWCBunkerExterior = null
var _oil_gas_hq_exterior: OilGasHQExterior = null
var _offshore_oil_rig: OffshoreOilRig = null
var _fso_tanker: FSOTanker = null
var _psv_vessel: PSVSupplyVessel = null
var _oil_export_tanker: OilExportTanker = null
var _oil_ahts_vessel: OilAHTSVessel = null
var _offshore_fishing_fleet: Node3D = null
var _c295_transport: C295TransportAviation = null
var _c295_aewc: C295AewcAviation = null
var _su30_squadron: Node3D = null
var _patrol_mgr: Node = null
var _aircraft_observer_active: bool = false
var _observer_aircraft_id: String = "" # "su30_1" | "su30_2" | "c295_aewc" | "c295m" | "casa212" | "vn8618"
var _observer_aircraft: Node = null
var _observer_cam_mode: String = "orbit" # "orbit" | "tail" | "cockpit"
var _aircraft_obs_cam: Camera3D = null
var _observer_entered_from_interior: bool = false
var _observer_saved_vehicle: Node = null
var _observer_saved_prev_cam: Camera3D = null
var _observer_saved_csb_walk: bool = false
var _observer_saved_hq179_walk: bool = false
var _observer_saved_chauffeur: bool = false
var _observer_hud_layer: CanvasLayer = null
var _observer_safe_root: Control = null
var _observer_top_bar: HBoxContainer = null
var _observer_info_pill: PanelContainer = null
var _observer_ico: TextureRect = null
var _observer_lbl_title: Label = null
var _observer_lbl_telem: Label = null
var _observer_lbl_linkt: Label = null
var _observer_btn_next_craft: Button = null
var _observer_btn_cam: Button = null
var _observer_btn_exit: Button = null
var _observer_ui_accum: float = 0.0
var _observer_cam_initialized: bool = false
var _obs_orbit_yaw: float = 0.55
var _obs_orbit_pitch: float = -0.26
var _obs_orbit_dist: float = 24.0
var _obs_orbit_idle_t: float = 0.0
var _obs_touches: Dictionary = {}
var _obs_pinch_prev_dist: float = 0.0
var _obs_mouse_dragging: bool = false
var _maritime_sar_mgr: Node3D = null
var _hospital_ambulance: Node3D = null
var _meeting_mgr: Node = null
var _social_memory: Node = null
var _sar_cam_active: bool = false
var _sar_obs_cam: Camera3D = null
var _sar_entered_from_interior: bool = false
var _sar_saved_vehicle: Node = null
var _sar_saved_prev_cam: Camera3D = null
var _sar_saved_csb_walk: bool = false
var _sar_saved_hq179_walk: bool = false
var _sar_saved_chauffeur: bool = false
var _sar_hud_layer: CanvasLayer = null
var _sar_safe_root: Control = null
var _sar_top_bar: HBoxContainer = null
var _sar_ico: TextureRect = null
var _sar_lbl_title: Label = null
var _sar_lbl_stage: Label = null
var _sar_btn_exit: Button = null
var _sar_orbit_yaw: float = 0.55
var _sar_orbit_pitch: float = -0.28
var _sar_orbit_dist: float = 18.0
var _sar_pivot_smooth: Vector3 = Vector3.ZERO
var _sar_cam_initialized: bool = false
var _sar_last_target_kind: String = ""
var _sar_ui_accum: float = 0.0
var _sar_idle_close_t: float = 0.0
var _sar_touches: Dictionary = {}
var _sar_pinch_prev_dist: float = 0.0
var _sar_mouse_dragging: bool = false
var _island_festival_decor: Node3D = null
var _intruder_vessel: Node3D = null
var _intruder_aircraft: Node3D = null
var _pending_morning_bulletin: Dictionary = {}
var _field_op_cam_active: bool = false
var _field_op_cam: Camera3D = null
var _field_op_entered_from_interior: bool = false
var _field_op_saved_vehicle: Node = null
var _field_op_saved_prev_cam: Camera3D = null
var _field_op_saved_csb_walk: bool = false
var _field_op_saved_hq179_walk: bool = false
var _field_op_saved_chauffeur: bool = false
var _field_op_hud_layer: CanvasLayer = null
var _field_op_safe_root: Control = null
var _field_op_top_bar: HBoxContainer = null
var _field_op_ico: TextureRect = null
var _field_op_lbl_title: Label = null
var _field_op_lbl_stage: Label = null
var _field_op_btn_exit: Button = null
var _field_op_orbit_yaw: float = 0.55
var _field_op_orbit_pitch: float = -0.30
var _field_op_orbit_dist: float = 48.0
var _field_op_pivot_smooth: Vector3 = Vector3.ZERO
var _field_op_cam_initialized: bool = false
var _field_op_last_target_kind: String = ""
var _field_op_ui_accum: float = 0.0
var _field_op_idle_close_t: float = 0.0
var _field_op_touches: Dictionary = {}
var _field_op_pinch_prev_dist: float = 0.0
var _field_op_mouse_dragging: bool = false
var _commander_drone: CommanderDrone = null
var _drone_carrier_vehicle: Node = null
var _drone_csb_was_walking: bool = false
var _drone_hq179_was_walking: bool = false
var _active_aerial_mode: String = "" # "" | "uav" | "drone"
var _uav_seat_stand_local: Vector3 = Vector3(3.15, 0.08, -1.00)
var _uav_seat_stand_yaw: float = -0.48
var _silent_drone_recall: bool = false
var _sit_chill: SitChillController = null
var _family_director: FamilyLifeDirector = null
var _hq_cctv_overlay: HQCCTVOverlay = null
var _oil_scada_overlay: CanvasLayer = null
var _scada_saved_vehicle_hud: bool = false
var _scada_saved_sub_hud: bool = false
var _scada_saved_csb_hud: bool = false
var _scada_saved_hq179_hud: bool = false
var _ec225_carrying_oil_patient: bool = false
var _deferred_outdoor_env_sync: bool = false
var _fishing_minigame: Node3D = null
var _volleyball_minigame: Node3D = null
var _guitar_minigame: Node3D = null
var _nearby_target: Node = null
var _nearby_npc: Node = null
var _nearby_pet_dog: Node = null
var _nearby_door: Dictionary = {}
var _nearby_life_spot: Dictionary = {}
var _canteen_story_idx: int = 0
var _atc_console_spot: Dictionary = {
	"id": "atc_flight_report",
	"pos": Vector3(46.0, 15.32, -277.20),
	"rad": 3.4,
	"prompt": "[E] Mở Bảng Điều Phối Không Lưu ATC",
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
var _defense_hud_hidden_for_photo: bool = false
var _far_cull_accum: float = 0.0
var _far_island_culled: bool = false
var _tablet_3d_culled: bool = false
var _cached_cam_wave_frame: int = -1
var _cached_cam_wave_cam_id: int = 0
var _cached_cam_wave_y: float = 0.0
var _env_cache_valid: bool = false
var _env_last_submerged: bool = false
var _env_last_glow_enabled: bool = false
var _env_last_glow_bloom: float = -1.0
var _env_last_glow_thresh: float = -1.0
var _env_last_glow_intensity: float = -1.0
var _env_last_amb_energy: float = -1.0
var _env_last_amb_color: Color = Color(-1.0, -1.0, -1.0, -1.0)
var _env_last_fog_color: Color = Color(-1.0, -1.0, -1.0, -1.0)
var _env_last_fog_density: float = -1.0
var _env_last_fog_sky: float = -1.0
var _last_window_glow_nf: float = -1.0
var _last_flag_wind_val: float = -1.0
var _last_flag_wind_dir: Vector2 = Vector2.ZERO
var _joystick_customizer: JoystickCustomizerOverlay = null
var _customizer_return_target: String = ""
var _title_scenic_cam: Camera3D = null
var _title_cam_base_yaw: float = 0.0
var _title_cam_base_pitch: float = -0.05
var _title_cam_time: float = 0.0
var _has_started_session: bool = false
var _suppress_life_event_toast_in_interact: bool = false
var _suppress_c295_radio_frame: int = -1
var _applied_gfx_quality: int = -1
var _applied_res_3d_scale: float = -1.0
var _applied_fps_cap: int = -1
var _applied_ocean_fast: int = -1
var _cinematic_director: TruongSaCinematicDirector = null
var _cinematic_overlay: CinematicIntroOverlay = null
var _cinematic_saved_hud_mode: String = "foot"
var _cinematic_saved_vehicle_hud: bool = false
var _cinematic_saved_sub_hud: bool = false
var _cinematic_saved_csb_hud: bool = false
var _cinematic_saved_hq179_hud: bool = false
var _cinematic_saved_uav_hud: bool = false
var _cinematic_saved_defense_hud: bool = false
var _cinematic_saved_perf_hud: bool = false
var _cinematic_saved_tablet_open: bool = false
var _tablet_saved_hq179_hud: bool = false
var _tablet_saved_hq179_deck_prompt: bool = false
var _modal_saved_vehicle_hud: bool = false
var _modal_saved_sub_hud: bool = false
var _modal_saved_csb_hud: bool = false
var _modal_saved_hq179_hud: bool = false
var _returning_to_main_menu: bool = false
var _exiting_tree: bool = false
var _tablet_pos_sync_accum: float = 0.0
var _suppress_gps_changed_hook: bool = false
var _active_vessel_info_cache: Dictionary = {
	"id": "foot",
	"name": "Thủ Trưởng Quốc Thông",
	"draft_m": 0.0,
	"max_speed_kmh": 6.5,
	"speed_kmh": 0.0,
	"yaw": 0.0,
	"pos": Vector3.ZERO,
	"can_gps_sail": false,
	"can_rth": false,
}


func _ready() -> void:
	if _sun_light != null:
		# Exclude Visual Layer 4 (bitmask 8) BEFORE InteriorManager registers world context -> zero sunlight leak in HQ-179 seamless compartments!
		_sun_light.light_cull_mask = _sun_light.light_cull_mask & (~8)
	if _world_env != null and _world_env.environment != null and _world_env.environment.sky != null:
		_sky_mat = _world_env.environment.sky.sky_material as ShaderMaterial

	_airfield_expansion = AirfieldExpansionBuilder.new()
	_airfield_expansion.name = "AirfieldExpansionBuilder"
	if _nav_region != null and is_instance_valid(_nav_region):
		_nav_region.add_child(_airfield_expansion)
	else:
		add_child(_airfield_expansion)

	_aewc_bunker_exterior = AEWCBunkerExterior.new()
	_aewc_bunker_exterior.name = "AEWCBunkerExterior"
	if _nav_region != null and is_instance_valid(_nav_region):
		_nav_region.add_child(_aewc_bunker_exterior)
	else:
		add_child(_aewc_bunker_exterior)

	_oil_gas_hq_exterior = OilGasHQExterior.new()
	_oil_gas_hq_exterior.name = "OilGasHQExterior"
	if _nav_region != null and is_instance_valid(_nav_region):
		_nav_region.add_child(_oil_gas_hq_exterior)
	else:
		add_child(_oil_gas_hq_exterior)

	_setup_offshore_oil_gas_world()

	_build_hardware_occluder()
	WorldBuilderUtils.merge_island_static_batches(
		[_island, _naval_dockyard, _mainland_port, _fishing_town, _marine_base, _commander_residence, _airfield_uav, _airfield_expansion, _aewc_bunker_exterior, _oil_gas_hq_exterior],
		_nav_region
	)
	var fleet_root: Node3D = _fishing_town.get_offshore_fleet_root() if (_fishing_town != null and is_instance_valid(_fishing_town) and _fishing_town.has_method("get_offshore_fleet_root")) else null
	if fleet_root != null and is_instance_valid(fleet_root):
		fleet_root.reparent(self, true)
		_offshore_fishing_fleet = fleet_root
	_build_exterior_door_markers()
	_kamaz_truck = get_node_or_null("KamAZ65224") as Node3D
	_setup_logistics_beacon()
	_setup_binoculars_overlay()
	_setup_post_storm_rainbow()
	_dk1_resupply_heli = DK1ResupplyHeli.new()
	_dk1_resupply_heli.name = "DK1ResupplyHeli"
	add_child(_dk1_resupply_heli)
	_setup_airfield_atc_controller()
	_setup_c295_aviation()
	_setup_su30_and_patrol()
	_setup_csb_rhib_cano()
	_setup_hq179_flagship()
	_setup_missile_defense_systems()
	if _hq179 != null and is_instance_valid(_hq179) and _hq179.has_method("setup_seamless_refs"):
		_hq179.call("setup_seamless_refs", _missile_sim, _hud, _ocean_mesh)
	_setup_airspace_c4isr_network()
	_setup_fleet_command_and_exercise()
	_setup_maritime_sar_and_ambulance()
	_setup_hq_meeting_manager()
	_setup_social_memory()
	_setup_v15_living_world_entities()
	if _island != null and is_instance_valid(_island) and _island.has_method("get_atc_console_world_pos"):
		_atc_console_spot["pos"] = _island.get_atc_console_world_pos()
	_register_interior_context()
	_register_command_manager()
	_register_wave6_systems()
	_setup_sit_chill_controller()
	_setup_family_life_and_cctv()
	_bind_v15_directors()
	_setup_oil_gas_scada_overlay()
	_setup_commander_drone()
	_setup_minigames()
	_setup_rain_particles()
	_setup_storm_spindrift()
	_cache_interactables()
	call_deferred("_cache_interactables")
	_connect_ui_and_player()
	_connect_world_announcements()
	_connect_v15_director_signals()
	_apply_graphics_profile()
	if not GameState.settings_changed.is_connected(_apply_graphics_profile):
		GameState.settings_changed.connect(_apply_graphics_profile)
	_sync_atmosphere(true)
	_setup_title_screen()
	_setup_cinematic_intro_system()

	var user_args := OS.get_cmdline_user_args()
	var has_qa_flag := false
	for arg in user_args:
		if arg == "--bake-navmesh" or arg.begins_with("--capture-") or arg.begins_with("--benchmark-") or arg.begins_with("--verify-"):
			has_qa_flag = true
			break
	if has_qa_flag:
		var qa_scr := load("res://scenes/debug/qa_harness.gd") as GDScript
		if qa_scr != null and qa_scr.can_instantiate():
			var qa_inst := qa_scr.new() as Node
			if qa_inst != null:
				qa_inst.name = "QAHarness"
				add_child(qa_inst)
				qa_inst.call("run_from_args", self, user_args)


func _exit_tree() -> void:
	_exiting_tree = true
	if _cinematic_director != null and is_instance_valid(_cinematic_director):
		if _cinematic_director.is_playing():
			_cinematic_director.stop_cinematic()
		if _cinematic_director.cinematic_finished.is_connected(_on_cinematic_intro_finished):
			_cinematic_director.cinematic_finished.disconnect(_on_cinematic_intro_finished)
	if _cinematic_overlay != null and is_instance_valid(_cinematic_overlay):
		_cinematic_overlay.hide_overlay()
	if _title_screen != null and is_instance_valid(_title_screen):
		if _title_screen.has_signal("play_cinematic_intro_requested") and _title_screen.play_cinematic_intro_requested.is_connected(start_cinematic_intro):
			_title_screen.play_cinematic_intro_requested.disconnect(start_cinematic_intro)
	if _tablet != null and is_instance_valid(_tablet):
		if _tablet.has_signal("play_cinematic_intro_requested") and _tablet.play_cinematic_intro_requested.is_connected(_on_tablet_play_cinematic_intro):
			_tablet.play_cinematic_intro_requested.disconnect(_on_tablet_play_cinematic_intro)
	_cinematic_director = null
	_cinematic_overlay = null
	_close_hq179_cic_live_cam_if_active()
	if _hq179 != null and is_instance_valid(_hq179) and _hq179.has_method("exit_cic_live_cam"):
		_hq179.call("exit_cic_live_cam")
	_hq179_interior_return_to_vehicle = false
	_hq179_interior_req_in_progress = false
	_modal_saved_vehicle_hud = false
	_modal_saved_sub_hud = false
	_modal_saved_csb_hud = false
	_modal_saved_hq179_hud = false
	_returning_to_main_menu = false
	if _exercise_director != null and is_instance_valid(_exercise_director):
		if _exercise_director.is_exercise_camera_active():
			_exercise_director.set_exercise_camera_active(false)
	_exercise_cam_active = false
	_exit_aircraft_observer_mode(true)
	_exit_sar_observer_mode(true)
	exit_field_op_camera(true)
	_pending_morning_bulletin.clear()
	_disconnect_v15_director_signals()
	if GameState != null:
		GameState.aircraft_observer_open = false
		GameState.cinematic_playing = false
	var vp := get_viewport()
	if vp != null:
		if vp.size_changed.is_connected(_apply_observer_hud_safe_area):
			vp.size_changed.disconnect(_apply_observer_hud_safe_area)
		if vp.size_changed.is_connected(_apply_exercise_cam_hud_safe_area):
			vp.size_changed.disconnect(_apply_exercise_cam_hud_safe_area)
		if vp.size_changed.is_connected(_apply_sar_hud_safe_area):
			vp.size_changed.disconnect(_apply_sar_hud_safe_area)
		if vp.size_changed.is_connected(_apply_field_op_hud_safe_area):
			vp.size_changed.disconnect(_apply_field_op_hud_safe_area)
	if _tablet != null and is_instance_valid(_tablet):
		if _tablet.has_signal("aircraft_observer_requested") and _tablet.aircraft_observer_requested.is_connected(_enter_aircraft_observer_mode):
			_tablet.aircraft_observer_requested.disconnect(_enter_aircraft_observer_mode)
		if _tablet.has_signal("board_ship_bridge_requested") and _tablet.board_ship_bridge_requested.is_connected(_command_direct_board_ship):
			_tablet.board_ship_bridge_requested.disconnect(_command_direct_board_ship)
		if _tablet.has_signal("exercise_camera_toggle_requested") and _tablet.exercise_camera_toggle_requested.is_connected(_on_tablet_exercise_camera_toggle_requested):
			_tablet.exercise_camera_toggle_requested.disconnect(_on_tablet_exercise_camera_toggle_requested)
		if _tablet.has_signal("oil_scada_requested") and _tablet.is_connected("oil_scada_requested", _on_tablet_oil_scada_requested):
			_tablet.disconnect("oil_scada_requested", _on_tablet_oil_scada_requested)
		if _tablet.has_signal("sail_to_gps_requested") and _tablet.is_connected("sail_to_gps_requested", _on_tablet_sail_to_gps_requested):
			_tablet.disconnect("sail_to_gps_requested", _on_tablet_sail_to_gps_requested)
		if _tablet.has_signal("ship_action_requested") and _tablet.is_connected("ship_action_requested", _on_tablet_ship_action_requested):
			_tablet.disconnect("ship_action_requested", _on_tablet_ship_action_requested)
		if _tablet.has_signal("sar_camera_requested") and _tablet.is_connected("sar_camera_requested", _enter_sar_observer_mode):
			_tablet.disconnect("sar_camera_requested", _enter_sar_observer_mode)
		if _tablet.has_signal("sar_self_pilot_requested") and _tablet.is_connected("sar_self_pilot_requested", _on_tablet_sar_self_pilot_requested):
			_tablet.disconnect("sar_self_pilot_requested", _on_tablet_sar_self_pilot_requested)
	if _maritime_sar_mgr != null and is_instance_valid(_maritime_sar_mgr):
		if _maritime_sar_mgr.has_signal("sar_announced") and _maritime_sar_mgr.is_connected("sar_announced", _on_sar_announced):
			_maritime_sar_mgr.disconnect("sar_announced", _on_sar_announced)
		if _maritime_sar_mgr.has_signal("sar_mission_completed") and _maritime_sar_mgr.is_connected("sar_mission_completed", _on_sar_mission_completed):
			_maritime_sar_mgr.disconnect("sar_mission_completed", _on_sar_mission_completed)
	if _hospital_ambulance != null and is_instance_valid(_hospital_ambulance):
		if _hospital_ambulance.has_signal("ambulance_status_changed") and _hospital_ambulance.is_connected("ambulance_status_changed", _on_ambulance_status_changed):
			_hospital_ambulance.disconnect("ambulance_status_changed", _on_ambulance_status_changed)
	if _helicopter != null and is_instance_valid(_helicopter):
		if _helicopter.has_signal("action_buttons_changed") and _helicopter.is_connected("action_buttons_changed", _on_heli_action_buttons_changed):
			_helicopter.disconnect("action_buttons_changed", _on_heli_action_buttons_changed)
	_active_vessel_info_cache.clear()
	if _fleet_cmd_mgr != null and is_instance_valid(_fleet_cmd_mgr):
		if _fleet_cmd_mgr.fleet_announcement.is_connected(_on_fleet_command_announced):
			_fleet_cmd_mgr.fleet_announcement.disconnect(_on_fleet_command_announced)
	if _exercise_director != null and is_instance_valid(_exercise_director):
		if _exercise_director.exercise_announced.is_connected(_on_exercise_announced):
			_exercise_director.exercise_announced.disconnect(_on_exercise_announced)
		if _exercise_director.exercise_camera_changed.is_connected(_on_exercise_camera_changed):
			_exercise_director.exercise_camera_changed.disconnect(_on_exercise_camera_changed)
		if _exercise_director.bda_updated.is_connected(_on_exercise_bda_updated):
			_exercise_director.bda_updated.disconnect(_on_exercise_bda_updated)
	if _c295_transport != null and is_instance_valid(_c295_transport):
		if _c295_transport.radio_announced.is_connected(_on_c295_radio_announced):
			_c295_transport.radio_announced.disconnect(_on_c295_radio_announced)
		if _c295_transport.has_signal("cargo_delivered") and _c295_transport.cargo_delivered.is_connected(_on_c295_cargo_delivered):
			_c295_transport.cargo_delivered.disconnect(_on_c295_cargo_delivered)
	if IslandLifeEvents != null:
		if IslandLifeEvents.life_event_announced.is_connected(_on_life_event_announced):
			IslandLifeEvents.life_event_announced.disconnect(_on_life_event_announced)
		if IslandLifeEvents.rainbow_visibility_changed.is_connected(_set_rainbow_visible):
			IslandLifeEvents.rainbow_visibility_changed.disconnect(_set_rainbow_visible)
		if IslandLifeEvents.has_signal("medevac_dispatch_requested") and IslandLifeEvents.medevac_dispatch_requested.is_connected(_on_medevac_dispatch_requested):
			IslandLifeEvents.medevac_dispatch_requested.disconnect(_on_medevac_dispatch_requested)
	if _c295_aewc != null and is_instance_valid(_c295_aewc):
		if _c295_aewc.radio_announced.is_connected(_on_c295_radio_announced):
			_c295_aewc.radio_announced.disconnect(_on_c295_radio_announced)
	if _su30_squadron != null and is_instance_valid(_su30_squadron):
		if _su30_squadron.has_signal("radio_announced") and _su30_squadron.is_connected("radio_announced", _on_su30_radio_announced):
			_su30_squadron.disconnect("radio_announced", _on_su30_radio_announced)
	if _patrol_mgr != null and is_instance_valid(_patrol_mgr):
		if _patrol_mgr.has_signal("mission_announced") and _patrol_mgr.is_connected("mission_announced", _on_patrol_mission_announced):
			_patrol_mgr.disconnect("mission_announced", _on_patrol_mission_announced)
	if _atc_controller != null and is_instance_valid(_atc_controller):
		if _atc_controller.atc_clearance_issued.is_connected(_on_atc_clearance_issued):
			_atc_controller.atc_clearance_issued.disconnect(_on_atc_clearance_issued)
	if _c4isr_network != null and is_instance_valid(_c4isr_network):
		if _c4isr_network.hq_intel_received.is_connected(_on_c4isr_hq_intel_received):
			_c4isr_network.hq_intel_received.disconnect(_on_c4isr_hq_intel_received)
		if _c4isr_network.c4isr_announced.is_connected(_on_c4isr_announced):
			_c4isr_network.c4isr_announced.disconnect(_on_c4isr_announced)
	if _uav_hud != null and is_instance_valid(_uav_hud):
		if _uav_hud.has_signal("tag_target_requested") and _uav_hud.tag_target_requested.is_connected(_on_uav_tag_target_requested):
			_uav_hud.tag_target_requested.disconnect(_on_uav_tag_target_requested)
	_c295_transport = null
	_c295_aewc = null
	_su30_squadron = null
	_patrol_mgr = null
	_maritime_sar_mgr = null
	_hospital_ambulance = null
	_meeting_mgr = null
	_social_memory = null
	_sar_obs_cam = null
	_sar_hud_layer = null
	_sar_safe_root = null
	_sar_top_bar = null
	_sar_ico = null
	_sar_lbl_title = null
	_sar_lbl_stage = null
	_sar_btn_exit = null
	_sar_saved_vehicle = null
	_sar_saved_prev_cam = null
	_sar_touches.clear()
	_field_op_cam = null
	_field_op_hud_layer = null
	_field_op_safe_root = null
	_field_op_top_bar = null
	_field_op_ico = null
	_field_op_lbl_title = null
	_field_op_lbl_stage = null
	_field_op_btn_exit = null
	_field_op_saved_vehicle = null
	_field_op_saved_prev_cam = null
	_field_op_touches.clear()
	_island_festival_decor = null
	_intruder_vessel = null
	_intruder_aircraft = null
	_c4isr_network = null
	_fleet_cmd_mgr = null
	_exercise_director = null
	_exercise_cam_saved_vehicle = null
	_exercise_cam_hud_layer = null
	_exercise_cam_safe_root = null
	_exercise_cam_top_bar = null
	_exercise_cam_lbl_title = null
	_exercise_cam_lbl_status = null
	_exercise_cam_lbl_bda = null
	_exercise_cam_btn_cycle = null
	_exercise_cam_btn_exit = null
	_observer_aircraft = null
	_observer_saved_vehicle = null
	_observer_saved_prev_cam = null
	_aircraft_obs_cam = null
	_observer_hud_layer = null
	_observer_safe_root = null
	_observer_top_bar = null
	_observer_info_pill = null
	_observer_ico = null
	_observer_lbl_title = null
	_observer_lbl_telem = null
	_observer_lbl_linkt = null
	_observer_btn_next_craft = null
	_observer_btn_cam = null
	_observer_btn_exit = null
	_obs_touches.clear()
	_obs_pinch_prev_dist = 0.0
	_obs_mouse_dragging = false
	_atc_controller = null
	_airfield_expansion = null
	_aewc_bunker_exterior = null
	_oil_gas_hq_exterior = null
	if _offshore_oil_rig != null and is_instance_valid(_offshore_oil_rig):
		if _offshore_oil_rig.has_signal("scada_terminal_requested") and _offshore_oil_rig.is_connected("scada_terminal_requested", _on_oil_rig_scada_requested):
			_offshore_oil_rig.disconnect("scada_terminal_requested", _on_oil_rig_scada_requested)
	_offshore_oil_rig = null
	_fso_tanker = null
	_psv_vessel = null
	_oil_export_tanker = null
	_oil_ahts_vessel = null
	if OilGasManager != null:
		OilGasManager.crew_heli_dispatch_handler = Callable()
		if OilGasManager.has_signal("crew_heli_dispatch_requested") and OilGasManager.is_connected("crew_heli_dispatch_requested", _on_oil_crew_heli_dispatch_requested):
			OilGasManager.disconnect("crew_heli_dispatch_requested", _on_oil_crew_heli_dispatch_requested)
	_offshore_fishing_fleet = null
	_missile_sim = null
	_defense_hud = null
	_dk1_resupply_heli = null
	var hud_valid := (_hud != null and is_instance_valid(_hud))
	if _commander_jeep != null and is_instance_valid(_commander_jeep):
		if _commander_jeep.has_signal("jeep_recovered") and _commander_jeep.jeep_recovered.is_connected(_on_commander_jeep_recovered):
			_commander_jeep.jeep_recovered.disconnect(_on_commander_jeep_recovered)
	if _kamaz_truck != null and is_instance_valid(_kamaz_truck):
		if _kamaz_truck.has_signal("horn_honked") and _kamaz_truck.is_connected("horn_honked", _on_kamaz_horn_honked):
			_kamaz_truck.disconnect("horn_honked", _on_kamaz_horn_honked)
		if _kamaz_truck.has_signal("truck_recovered") and _kamaz_truck.is_connected("truck_recovered", _on_kamaz_truck_recovered):
			_kamaz_truck.disconnect("truck_recovered", _on_kamaz_truck_recovered)
		if _kamaz_truck.has_signal("cargo_op_requested") and _kamaz_truck.is_connected("cargo_op_requested", _on_kamaz_cargo_op_requested):
			_kamaz_truck.disconnect("cargo_op_requested", _on_kamaz_cargo_op_requested)
	_kamaz_truck = null
	if _binoculars_overlay != null and is_instance_valid(_binoculars_overlay):
		if _binoculars_overlay.is_open():
			_binoculars_overlay.close_binoculars()
		if _binoculars_overlay.binoculars_opened.is_connected(_on_binoculars_opened):
			_binoculars_overlay.binoculars_opened.disconnect(_on_binoculars_opened)
		if _binoculars_overlay.binoculars_closed.is_connected(_on_binoculars_closed):
			_binoculars_overlay.binoculars_closed.disconnect(_on_binoculars_closed)
		if _binoculars_overlay.photo_requested.is_connected(_on_binoculars_photo_requested):
			_binoculars_overlay.photo_requested.disconnect(_on_binoculars_photo_requested)
	_binoculars_overlay = null
	if hud_valid:
		if _hud.has_signal("binoculars_requested") and _hud.is_connected("binoculars_requested", _toggle_binoculars):
			_hud.disconnect("binoculars_requested", _toggle_binoculars)
		if _hud.has_signal("sprint_toggled") and _hud.is_connected("sprint_toggled", _on_hud_sprint_toggled):
			_hud.disconnect("sprint_toggled", _on_hud_sprint_toggled)
		if _hud.has_signal("family_affection_requested") and _hud.is_connected("family_affection_requested", _on_family_affection_requested):
			_hud.disconnect("family_affection_requested", _on_family_affection_requested)
		if _hud.has_signal("pet_dog_action_requested") and _hud.is_connected("pet_dog_action_requested", _on_pet_dog_action_requested):
			_hud.disconnect("pet_dog_action_requested", _on_pet_dog_action_requested)
		if _hud.has_signal("sleep_scene_requested") and _hud.is_connected("sleep_scene_requested", _on_sleep_scene_requested):
			_hud.disconnect("sleep_scene_requested", _on_sleep_scene_requested)
		if _hud.has_signal("modal_closed") and _hud.is_connected("modal_closed", _on_hud_modal_closed):
			_hud.disconnect("modal_closed", _on_hud_modal_closed)
		if _hud.has_signal("meeting_debate_focus_changed") and _hud.is_connected("meeting_debate_focus_changed", _on_hud_meeting_debate_focus_changed):
			_hud.disconnect("meeting_debate_focus_changed", _on_hud_meeting_debate_focus_changed)
	_exit_hq_meeting_3d_view(false)
	if _hq_cctv_overlay != null and is_instance_valid(_hq_cctv_overlay):
		if _hq_cctv_overlay.is_open:
			_hq_cctv_overlay.close_cctv()
	_hq_cctv_overlay = null
	if _oil_scada_overlay != null and is_instance_valid(_oil_scada_overlay):
		if _oil_scada_overlay.has_signal("closed") and _oil_scada_overlay.is_connected("closed", _on_oil_scada_closed):
			_oil_scada_overlay.disconnect("closed", _on_oil_scada_closed)
		if _oil_scada_overlay.has_method("is_scada_open") and bool(_oil_scada_overlay.call("is_scada_open")):
			_oil_scada_overlay.call("close_scada")
	_oil_scada_overlay = null
	_scada_saved_vehicle_hud = false
	_scada_saved_sub_hud = false
	_scada_saved_csb_hud = false
	_scada_saved_hq179_hud = false
	_ec225_carrying_oil_patient = false
	_deferred_outdoor_env_sync = false
	if _family_director != null and is_instance_valid(_family_director):
		if _family_director.is_playing:
			_family_director.cancel_or_skip()
	_family_director = null
	_nearby_pet_dog = null
	if _csb8002_hud != null and is_instance_valid(_csb8002_hud):
		if _csb8002_hud.has_signal("binoculars_requested") and _csb8002_hud.is_connected("binoculars_requested", _toggle_binoculars):
			_csb8002_hud.disconnect("binoculars_requested", _toggle_binoculars)
		if _csb8002_hud.has_signal("onboard_crew_talk_requested") and _csb8002_hud.is_connected("onboard_crew_talk_requested", _on_csb8005_crew_talk_requested):
			_csb8002_hud.disconnect("onboard_crew_talk_requested", _on_csb8005_crew_talk_requested)
	if _csb8005 != null and is_instance_valid(_csb8005):
		_csb8005.set_hud(null)
		if hud_valid and _csb8005.vessel_announcement.is_connected(_hud.show_toast):
			_csb8005.vessel_announcement.disconnect(_hud.show_toast)
		if _csb8005.disembark_requested.is_connected(_exit_active_vehicle):
			_csb8005.disembark_requested.disconnect(_exit_active_vehicle)
		if _csb8005.walk_mode_changed.is_connected(_on_csb8002_walk_mode_changed):
			_csb8005.walk_mode_changed.disconnect(_on_csb8002_walk_mode_changed)
		if _csb8005.gps_pin_needed.is_connected(_on_marine_gps_pin_needed):
			_csb8005.gps_pin_needed.disconnect(_on_marine_gps_pin_needed)
		if _csb8005.port_davit_panel_requested.is_connected(_on_csb_davit_toggle_requested):
			_csb8005.port_davit_panel_requested.disconnect(_on_csb_davit_toggle_requested)
		if _csb8005.has_signal("nautical_chart_requested") and _csb8005.is_connected("nautical_chart_requested", _on_csb8005_nautical_chart_requested):
			_csb8005.disconnect("nautical_chart_requested", _on_csb8005_nautical_chart_requested)
	if _csb8005_rhib != null and is_instance_valid(_csb8005_rhib):
		if hud_valid and _csb8005_rhib.rhib_announcement.is_connected(_hud.show_toast):
			_csb8005_rhib.rhib_announcement.disconnect(_hud.show_toast)
		if _csb8005_rhib.gps_pin_needed.is_connected(_on_marine_gps_pin_needed):
			_csb8005_rhib.gps_pin_needed.disconnect(_on_marine_gps_pin_needed)
		if _csb8005_rhib.hoist_requested.is_connected(_on_csb8005_rhib_hoist_requested):
			_csb8005_rhib.hoist_requested.disconnect(_on_csb8005_rhib_hoist_requested)
		if _csb8005_rhib.davit_state_changed.is_connected(_on_rhib_davit_state_changed):
			_csb8005_rhib.davit_state_changed.disconnect(_on_rhib_davit_state_changed)
		if _csb8005_rhib.chauffeur_arrived.is_connected(_on_csb8005_rhib_chauffeur_arrived):
			_csb8005_rhib.chauffeur_arrived.disconnect(_on_csb8005_rhib_chauffeur_arrived)
	if _logistics_beacon_pillar != null and is_instance_valid(_logistics_beacon_pillar):
		_logistics_beacon_pillar.mesh = null
		_logistics_beacon_pillar.material_override = null
	if _logistics_beacon_ring != null and is_instance_valid(_logistics_beacon_ring):
		_logistics_beacon_ring.mesh = null
		_logistics_beacon_ring.material_override = null
	_logistics_beacon_pillar = null
	_logistics_beacon_ring = null
	_logistics_beacon_mat_pillar = null
	_logistics_beacon_mat_ring = null
	_logistics_beacon_root = null
	_logistics_beacon_active = false
	if _hq179 != null and is_instance_valid(_hq179):
		if hud_valid and _hq179.announcement_requested.is_connected(_hud.show_toast):
			_hq179.announcement_requested.disconnect(_hud.show_toast)
		if _hq179.enter_interior_requested.is_connected(_on_hq179_enter_interior_requested):
			_hq179.enter_interior_requested.disconnect(_on_hq179_enter_interior_requested)
		if _hq179.has_signal("walk_mode_changed") and _hq179.walk_mode_changed.is_connected(_on_hq179_walk_mode_changed):
			_hq179.walk_mode_changed.disconnect(_on_hq179_walk_mode_changed)
		if _hq179.has_signal("disembark_requested") and _hq179.is_connected("disembark_requested", _exit_active_vehicle):
			_hq179.disconnect("disembark_requested", _exit_active_vehicle)
		if _hq179.has_signal("gps_pin_needed") and _hq179.is_connected("gps_pin_needed", _on_marine_gps_pin_needed):
			_hq179.disconnect("gps_pin_needed", _on_marine_gps_pin_needed)
		if _hq179.has_signal("room_modal_requested") and _hq179.is_connected("room_modal_requested", _on_hq179_room_modal_requested):
			_hq179.disconnect("room_modal_requested", _on_hq179_room_modal_requested)
		var ka27_cleanup: Node3D = _hq179.get_ka27_heli()
		if hud_valid and ka27_cleanup != null and is_instance_valid(ka27_cleanup) and ka27_cleanup.has_signal("heli_announcement") and ka27_cleanup.is_connected("heli_announcement", _hud.show_toast):
			ka27_cleanup.disconnect("heli_announcement", _hud.show_toast)
	if _hq179_boat != null and is_instance_valid(_hq179_boat):
		if hud_valid and _hq179_boat.boat_announcement.is_connected(_hud.show_toast):
			_hq179_boat.boat_announcement.disconnect(_hud.show_toast)
		if _hq179_boat.gps_pin_needed.is_connected(_on_marine_gps_pin_needed):
			_hq179_boat.gps_pin_needed.disconnect(_on_marine_gps_pin_needed)
		if _hq179_boat.hoist_requested.is_connected(_on_hq179_boat_hoist_requested):
			_hq179_boat.hoist_requested.disconnect(_on_hq179_boat_hoist_requested)
		if _hq179_boat.chauffeur_arrived.is_connected(_on_hq179_boat_chauffeur_arrived):
			_hq179_boat.chauffeur_arrived.disconnect(_on_hq179_boat_chauffeur_arrived)
	if _hq179_hud != null and is_instance_valid(_hq179_hud):
		if _hq179_hud.exit_vessel_pressed.is_connected(_exit_active_vehicle):
			_hq179_hud.exit_vessel_pressed.disconnect(_exit_active_vehicle)
		if _hq179_hud.enter_interior_pressed.is_connected(_on_hq179_enter_interior_requested):
			_hq179_hud.enter_interior_pressed.disconnect(_on_hq179_enter_interior_requested)
		if _hq179_hud.tablet_requested.is_connected(_open_tablet_tab):
			_hq179_hud.tablet_requested.disconnect(_open_tablet_tab)
		if hud_valid and _hq179_hud.photo_mode_requested.is_connected(_hud.open_photo_mode):
			_hq179_hud.photo_mode_requested.disconnect(_hud.open_photo_mode)
		if _hq179_hud.gps_pin_requested.is_connected(_on_marine_gps_pin_needed):
			_hq179_hud.gps_pin_requested.disconnect(_on_marine_gps_pin_needed)
		if _hq179_hud.has_signal("deploy_drone_requested") and _hq179_hud.deploy_drone_requested.is_connected(_deploy_commander_drone):
			_hq179_hud.deploy_drone_requested.disconnect(_deploy_commander_drone)
		if _hq179_hud.has_signal("binoculars_requested") and _hq179_hud.is_connected("binoculars_requested", _toggle_binoculars):
			_hq179_hud.disconnect("binoculars_requested", _toggle_binoculars)
	if _commander_drone != null and is_instance_valid(_commander_drone):
		if _commander_drone.drone_recalled.is_connected(_on_commander_drone_recalled):
			_commander_drone.drone_recalled.disconnect(_on_commander_drone_recalled)
		if _commander_drone.drone_mode_changed.is_connected(_on_commander_drone_mode_changed):
			_commander_drone.drone_mode_changed.disconnect(_on_commander_drone_mode_changed)
	_drone_carrier_vehicle = null
	_commander_drone = null
	_hq179 = null
	_hq179_boat = null
	_hq179_hud = null
	_csb_rhib_cano = null
	_csb8005 = null
	_csb8005_rhib = null
	_rainbow_mesh = null
	if _storm_spindrift != null and is_instance_valid(_storm_spindrift):
		_storm_spindrift.emitting = false
		_storm_spindrift.visible = false
		_storm_spindrift.process_material = null
		_storm_spindrift.draw_pass_1 = null
		_storm_spindrift.queue_free()
	if _spindrift_pmat != null:
		_spindrift_pmat.color_ramp = null
		_spindrift_pmat.scale_curve = null
	if _spindrift_quad != null:
		_spindrift_quad.material = null
	if _spindrift_mat != null:
		_spindrift_mat.albedo_texture = null
	_storm_spindrift = null
	_spindrift_pmat = null
	_spindrift_quad = null
	_spindrift_mat = null
	_spindrift_fade_timer = 0.0
	if InteriorManager != null:
		if InteriorManager.interior_entered.is_connected(_on_interior_entered):
			InteriorManager.interior_entered.disconnect(_on_interior_entered)
		if InteriorManager.has_signal("interior_exiting") and InteriorManager.is_connected("interior_exiting", _on_interior_exiting):
			InteriorManager.disconnect("interior_exiting", _on_interior_exiting)
		if InteriorManager.interior_exited.is_connected(_on_interior_exited):
			InteriorManager.interior_exited.disconnect(_on_interior_exited)
	if IslandCommandManager != null and IslandCommandManager.command_announced.is_connected(_on_command_announced):
		IslandCommandManager.command_announced.disconnect(_on_command_announced)
	if IslandCommandManager != null and IslandCommandManager.has_signal("logistics_mission_changed") and IslandCommandManager.is_connected("logistics_mission_changed", _on_logistics_mission_changed):
		IslandCommandManager.disconnect("logistics_mission_changed", _on_logistics_mission_changed)
	if GameState != null:
		if GameState.settings_changed.is_connected(_apply_graphics_profile):
			GameState.settings_changed.disconnect(_apply_graphics_profile)
		if GameState.gps_changed.is_connected(_on_gps_changed):
			GameState.gps_changed.disconnect(_on_gps_changed)
	WorldBuilderUtils.clear_caches()
	HumanoidRigHelper.clear_caches()
	MarineBaseAndDefense.clear_caches()
	FishingBoatBuilder.clear_caches()
	Molniya12418Builder.clear_caches()
	NavalDockyard.clear_caches()
	RuggedTrainingIslandBuilder.clear_caches()
	SatelliteIslandsBuilder.clear_caches()
	OilGasHQExterior.clear_caches()
	Su30ModelBuilder.clear_caches()
	C295ModelBuilder.clear_caches()
	EC225ModelBuilder.clear_caches()
	Ka27PLModelBuilder.clear_caches()
	ShipBowWaveVFX.clear_caches()
	CurvedWakeTrail.clear_caches()
	OPV1800ModelBuilder.clear_caches()
	CSBRhibCano.clear_caches()


func _register_interior_context() -> void:
	var exterior_nodes: Array[Node3D] = [
		_ocean_mesh,
		_nav_region,
		_dk1_platform,
		_offshore_oil_rig,
		_fso_tanker,
		_psv_vessel,
		_oil_export_tanker,
		_oil_ahts_vessel,
		_open_ocean,
		_offshore_fishing_fleet,
		_commander_jeep,
		_island_traffic,
		_cq_boat,
		_ssn189,
		_surface_fleet,
		_csb8002,
		_csb_rhib_cano,
		_csb8005,
		_csb8005_rhib,
		_hq179,
		_hq179_boat,
		_missile_sim,
		_exercise_director,
		_casa212,
		_helicopter,
		_dk1_resupply_heli,
		_c295_transport,
		_c295_aewc,
		_su30_squadron,
		_flora,
		_airfield_expansion,
		_aewc_bunker_exterior,
		_oil_gas_hq_exterior,
		_occluder_inst,
		_door_markers_mm,
		_rainbow_mesh,
	]
	if _hq179 != null and is_instance_valid(_hq179):
		var ka27_ext: Node3D = _hq179.get_ka27_heli()
		if ka27_ext != null and is_instance_valid(ka27_ext):
			exterior_nodes.append(ka27_ext)
	if _kamaz_truck != null and is_instance_valid(_kamaz_truck):
		exterior_nodes.append(_kamaz_truck)
	if _logistics_beacon_root != null and is_instance_valid(_logistics_beacon_root):
		exterior_nodes.append(_logistics_beacon_root)
	if _maritime_sar_mgr != null and is_instance_valid(_maritime_sar_mgr):
		exterior_nodes.append(_maritime_sar_mgr)
	if _hospital_ambulance != null and is_instance_valid(_hospital_ambulance):
		exterior_nodes.append(_hospital_ambulance)
	if _island_festival_decor != null and is_instance_valid(_island_festival_decor):
		exterior_nodes.append(_island_festival_decor)
	if _intruder_vessel != null and is_instance_valid(_intruder_vessel):
		exterior_nodes.append(_intruder_vessel)
	if _intruder_aircraft != null and is_instance_valid(_intruder_aircraft):
		exterior_nodes.append(_intruder_aircraft)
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
	if InteriorManager.has_signal("interior_exiting") and not InteriorManager.is_connected("interior_exiting", _on_interior_exiting):
		InteriorManager.connect("interior_exiting", _on_interior_exiting)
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
	IslandCommandManager.register_c295_aircraft(_c295_transport, _c295_aewc)
	if _su30_squadron != null and is_instance_valid(_su30_squadron) and IslandCommandManager.has_method("register_su30_squadron"):
		IslandCommandManager.call("register_su30_squadron", _su30_squadron)
	if _patrol_mgr != null and is_instance_valid(_patrol_mgr) and IslandCommandManager.has_method("register_patrol_manager"):
		IslandCommandManager.call("register_patrol_manager", _patrol_mgr)
	if IslandCommandManager.has_method("register_hq179_vessel"):
		IslandCommandManager.register_hq179_vessel(_hq179, _hq179_boat)
	if IslandCommandManager.has_method("register_csb8005_vessel"):
		IslandCommandManager.register_csb8005_vessel(_csb8005, _csb8005_rhib)
	if IslandCommandManager.has_method("register_auxiliary_units"):
		IslandCommandManager.call("register_auxiliary_units", _cq_boat, _csb_rhib_cano, _airfield_uav)
	if _fleet_cmd_mgr != null and IslandCommandManager.has_method("register_fleet_command_manager"):
		IslandCommandManager.register_fleet_command_manager(_fleet_cmd_mgr)
	if not IslandCommandManager.command_announced.is_connected(_on_command_announced):
		IslandCommandManager.command_announced.connect(_on_command_announced)
	if IslandCommandManager.has_signal("logistics_mission_changed") and not IslandCommandManager.is_connected("logistics_mission_changed", _on_logistics_mission_changed):
		IslandCommandManager.connect("logistics_mission_changed", _on_logistics_mission_changed)
	_sync_logistics_beacon_from_manager()


func _on_command_announced(msg: String) -> void:
	if _suppress_life_event_toast_in_interact or GameState.cinematic_playing:
		return
	if _hud != null:
		_hud.show_toast(msg, 4.8)


func _register_wave6_systems() -> void:
	if IslandLifeEvents != null:
		IslandLifeEvents.register_fishing_town(_fishing_town)
		if not IslandLifeEvents.life_event_announced.is_connected(_on_life_event_announced):
			IslandLifeEvents.life_event_announced.connect(_on_life_event_announced)
		if not IslandLifeEvents.rainbow_visibility_changed.is_connected(_set_rainbow_visible):
			IslandLifeEvents.rainbow_visibility_changed.connect(_set_rainbow_visible)
		if IslandLifeEvents.has_signal("medevac_dispatch_requested") and not IslandLifeEvents.medevac_dispatch_requested.is_connected(_on_medevac_dispatch_requested):
			IslandLifeEvents.medevac_dispatch_requested.connect(_on_medevac_dispatch_requested)
	if AudioManager != null:
		AudioManager.attach_spatial_sources(_commander_jeep, _helicopter, _casa212, _cq_boat, _csb8002, _ssn189)
		if _kamaz_truck != null and is_instance_valid(_kamaz_truck) and AudioManager.has_method("set_kamaz_ref"):
			AudioManager.call("set_kamaz_ref", _kamaz_truck)
	if SaveManager != null:
		SaveManager.register_world_refs(_player, _commander_jeep, _cq_boat, _ssn189, _surface_fleet, _helicopter, _csb8002, _csb_rhib_cano, _fishing_town, _living_ai, _marine_base, _hq179, _hq179_boat, _kamaz_truck)
		if SaveManager.has_method("register_csb8005_refs"):
			SaveManager.call("register_csb8005_refs", _csb8005, _csb8005_rhib)
		if _kamaz_truck != null and is_instance_valid(_kamaz_truck) and SaveManager.has_method("register_kamaz"):
			SaveManager.call("register_kamaz", _kamaz_truck)
		if SaveManager.has_method("register_wave6_fleet_refs"):
			SaveManager.call("register_wave6_fleet_refs", _fleet_cmd_mgr, _exercise_director)
		if SaveManager.has_method("register_oil_gas_refs"):
			SaveManager.call("register_oil_gas_refs", _offshore_oil_rig, _fso_tanker, _psv_vessel)
	if OilGasManager != null:
		if OilGasManager.has_signal("crew_heli_dispatch_requested") and not OilGasManager.is_connected("crew_heli_dispatch_requested", _on_oil_crew_heli_dispatch_requested):
			OilGasManager.connect("crew_heli_dispatch_requested", _on_oil_crew_heli_dispatch_requested)
	if _airfield_uav != null:
		_airfield_uav.setup_gate_targets(_player, _commander_jeep, _island_traffic)
		if _kamaz_truck != null and is_instance_valid(_kamaz_truck) and _airfield_uav.has_method("set_kamaz_ref"):
			_airfield_uav.call("set_kamaz_ref", _kamaz_truck)
	if _island_traffic != null and is_instance_valid(_island_traffic) and _kamaz_truck != null and is_instance_valid(_kamaz_truck) and _island_traffic.has_method("register_yield_vehicle"):
		_island_traffic.call("register_yield_vehicle", _kamaz_truck)
	if _living_ai != null and is_instance_valid(_living_ai):
		var su30_8581_v: Variant = _su30_squadron.call("get_jet_node", 0) if (_su30_squadron != null and is_instance_valid(_su30_squadron) and _su30_squadron.has_method("get_jet_node")) else null
		var su30_8582_v: Variant = _su30_squadron.call("get_jet_node", 1) if (_su30_squadron != null and is_instance_valid(_su30_squadron) and _su30_squadron.has_method("get_jet_node")) else null
		var ka27_ref: Node = _hq179.get_ka27_heli() if (_hq179 != null and is_instance_valid(_hq179) and _hq179.has_method("get_ka27_heli")) else null
		if ka27_ref == null and _hq179 != null and is_instance_valid(_hq179):
			ka27_ref = _hq179.find_child("Ka27PLShipHeli", true, false)
		var csb_sar_ref: Node = _csb8002.get_sar_heli() if (_csb8002 != null and is_instance_valid(_csb8002) and _csb8002.has_method("get_sar_heli")) else null
		var live_fire_ref: Node = _exercise_director
		if live_fire_ref == null and is_inside_tree():
			live_fire_ref = get_tree().get_first_node_in_group("live_fire_exercise_director")
		var pet_dog_ref: Node = _resolve_outdoor_pet_dog_ref()
		if _social_memory != null and is_instance_valid(_social_memory) and _living_ai.has_method("sync_social_memory_profiles"):
			_living_ai.call("sync_social_memory_profiles", _social_memory)
		if _living_ai.has_method("bind_brain_world_refs"):
			_living_ai.bind_brain_world_refs({
				"player": _player,
				"jeep": _commander_jeep,
				"kamaz": _kamaz_truck,
				"traffic": _island_traffic,
				"ambulance": _hospital_ambulance,
				"c295_transport": _c295_transport,
				"c295_aewc": _c295_aewc,
				"casa212": _casa212,
				"helicopter": _helicopter,
				"dk1_heli": _dk1_resupply_heli,
				"su30_squadron": _su30_squadron,
				"su30_1": su30_8581_v,
				"su30_2": su30_8582_v,
				"hq179": _hq179,
				"csb8002": _csb8002,
				"csb8005": _csb8005,
				"ssn189": _ssn189,
				"ka27pl": ka27_ref,
				"csb_sar": csb_sar_ref,
				"missile_sim": _missile_sim,
				"sar_mgr": _maritime_sar_mgr,
				"meeting_mgr": _meeting_mgr,
				"live_fire_director": live_fire_ref,
				"social_memory": _social_memory,
				"pet_dog": pet_dog_ref,
				"surface_fleet": _surface_fleet,
				"living_ai": _living_ai,
				"rainbow_mesh": _rainbow_mesh,
			})
		if _living_ai.has_method("bind_vehicle_refs"):
			_living_ai.call("bind_vehicle_refs", {
				"hq179": _hq179,
				"csb8002": _csb8002,
				"csb8005": _csb8005,
				"ssn189": _ssn189,
				"ec225": _helicopter,
				"vn8618": _dk1_resupply_heli,
				"su30": _su30_squadron,
				"su30_8581": su30_8581_v,
				"su30_8582": su30_8582_v,
				"c295m": _c295_transport,
				"c295_aewc": _c295_aewc,
				"casa212": _casa212,
				"ka27pl": ka27_ref,
				"csb_sar": csb_sar_ref,
				"ambulance_115": _hospital_ambulance,
			})
		# V14.0.0 Bind LivingIslandAI onto all 11 real 25-bone crew hosts (cross-agent safe via has_method)
		var crew_bind_targets: Array[Node] = [
			_su30_squadron,
			_c295_transport,
			_c295_aewc,
			_casa212,
			_helicopter,
			_dk1_resupply_heli,
			ka27_ref,
			csb_sar_ref,
			_csb8005,
			_hospital_ambulance,
			_maritime_sar_mgr,
		]
		for crew_host: Node in crew_bind_targets:
			if crew_host != null and is_instance_valid(crew_host) and crew_host.has_method("bind_living_ai"):
				crew_host.call("bind_living_ai", _living_ai)


func _setup_sit_chill_controller() -> void:
	_sit_chill = SitChillController.new()
	_sit_chill.name = "SitChillController"
	add_child(_sit_chill)
	_sit_chill.setup(_player, _hud)
	_sit_chill.sit_started.connect(_on_sit_chill_started)
	_sit_chill.sit_ended.connect(_on_sit_chill_ended)
	_sit_chill.quick_photo_requested.connect(_on_sit_chill_photo_requested)


func _setup_family_life_and_cctv() -> void:
	_family_director = FamilyLifeDirector.new()
	_family_director.name = "FamilyLifeDirector"
	add_child(_family_director)
	_family_director.setup(_player, _living_ai, _hud, _sit_chill)

	_hq_cctv_overlay = HQCCTVOverlay.new()
	_hq_cctv_overlay.name = "HQCCTVOverlay"
	add_child(_hq_cctv_overlay)


func get_family_director() -> Node:
	return _family_director


func play_sar_patient_handshake(patient_root: Node3D, reply_text: String = "") -> bool:
	if _family_director == null or not is_instance_valid(_family_director):
		return false
	if patient_root == null or not is_instance_valid(patient_root) or not patient_root.is_visible_in_tree():
		return false
	if _is_hq_cctv_open() or _is_oil_scada_open() or _is_family_scene_playing():
		return false
	return _family_director.play_handshake_scene(patient_root, reply_text)


func _is_hq_cctv_open() -> bool:
	return _hq_cctv_overlay != null and is_instance_valid(_hq_cctv_overlay) and _hq_cctv_overlay.is_open


func _is_oil_scada_open() -> bool:
	return _oil_scada_overlay != null and is_instance_valid(_oil_scada_overlay) and _oil_scada_overlay.has_method("is_scada_open") and bool(_oil_scada_overlay.call("is_scada_open"))


func _close_oil_scada_if_open() -> void:
	if _is_oil_scada_open():
		_oil_scada_overlay.call("close_scada")


func _setup_offshore_oil_gas_world() -> void:
	if _offshore_oil_rig == null:
		var rig_inst := OFFSHORE_OIL_RIG_SCENE.instantiate() as OffshoreOilRig
		if rig_inst != null:
			rig_inst.name = "OffshoreOilRig"
			rig_inst.position = Vector3(220.0, 0.0, 2620.0)
			add_child(rig_inst)
			_offshore_oil_rig = rig_inst
			if _offshore_oil_rig.has_signal("scada_terminal_requested") and not _offshore_oil_rig.is_connected("scada_terminal_requested", _on_oil_rig_scada_requested):
				_offshore_oil_rig.connect("scada_terminal_requested", _on_oil_rig_scada_requested)

	if _fso_tanker == null:
		_fso_tanker = FSOTanker.new()
		_fso_tanker.name = "FSOTanker"
		_fso_tanker.position = Vector3(550.0, 0.0, 2710.0)
		add_child(_fso_tanker)

	if _psv_vessel == null:
		_psv_vessel = PSVSupplyVessel.new()
		_psv_vessel.name = "PSVSupplyVessel"
		_psv_vessel.position = Vector3(391.5, 0.0, 72.0)
		_psv_vessel.rotation.y = PI
		add_child(_psv_vessel)
		if not _psv_vessel.is_in_group("psv_supply_vessel"):
			_psv_vessel.add_to_group("psv_supply_vessel")

	if _oil_export_tanker == null:
		_oil_export_tanker = OilExportTanker.new()
		_oil_export_tanker.name = "OilExportTanker"
		add_child(_oil_export_tanker)
		if _fso_tanker != null and is_instance_valid(_fso_tanker) and _oil_export_tanker.has_method("bind_fso_node"):
			_oil_export_tanker.bind_fso_node(_fso_tanker)

	if _oil_ahts_vessel == null:
		_oil_ahts_vessel = OilAHTSVessel.new()
		_oil_ahts_vessel.name = "OilAHTSVessel"
		add_child(_oil_ahts_vessel)

	if OilGasManager != null:
		OilGasManager.crew_heli_dispatch_handler = Callable(self, "_try_dispatch_oil_crew_heli")


func _setup_oil_gas_scada_overlay() -> void:
	if _oil_scada_overlay != null and is_instance_valid(_oil_scada_overlay):
		return
	var scada_inst := OIL_SCADA_OVERLAY_SCRIPT.new() as CanvasLayer
	if scada_inst != null:
		scada_inst.name = "OilGasSCADAOverlay"
		scada_inst.layer = 34
		add_child(scada_inst)
		_oil_scada_overlay = scada_inst
		if _oil_scada_overlay.has_signal("closed") and not _oil_scada_overlay.is_connected("closed", _on_oil_scada_closed):
			_oil_scada_overlay.connect("closed", _on_oil_scada_closed)


func _open_oil_scada_overlay(source_label: String = "TRUNG TÂM SCADA") -> void:
	if _oil_scada_overlay == null or not is_instance_valid(_oil_scada_overlay):
		return
	if _is_oil_scada_open():
		return
	if (
		GameState.title_screen_open
		or GameState.cinematic_playing
		or InteriorManager.is_transitioning
		or is_any_minigame_active()
		or not _active_aerial_mode.is_empty()
		or _aircraft_observer_active
		or _exercise_cam_active
		or _sar_cam_active
		or _field_op_cam_active
		or _defense_live_cam_active
		or _is_hq179_cic_live_cam_active()
		or _is_hq_cctv_open()
		or _is_family_scene_playing()
	):
		return
	if _defense_hud != null and is_instance_valid(_defense_hud) and (_defense_hud.is_console_open() or _defense_hud.is_live_cam_open()):
		return
	if _tablet != null and _tablet.is_tablet_open():
		_tablet.close_tablet()
	_close_binoculars_if_open()
	_on_hud_sprint_toggled(false)
	if _sit_chill != null and _sit_chill.is_sitting():
		_sit_chill.stand_up(true)
	if _hud != null and is_instance_valid(_hud):
		if _hud.is_photo_mode_open():
			_hud.close_photo_mode()
		_hud.close_npc_dialogue()
		if _hud.has_method("close_pet_dog_menu"):
			_hud.call("close_pet_dog_menu")
		_hud.close_modal()
		_hud.set_interact_prompt("", false)
		_hud.set_chauffeur_board_prompt("", false)
		_hud.set_call_jeep_visible(false)
	_touch_move_cache = Vector2.ZERO
	_last_prompt_visible = false
	_last_prompt_text = ""
	_last_chauffeur_prompt_visible = false
	GameState.has_interact_prompt = false
	GameState.release_mouse_capture()
	_scada_saved_vehicle_hud = (_vehicle_hud != null and is_instance_valid(_vehicle_hud) and _vehicle_hud.visible)
	if _scada_saved_vehicle_hud:
		_vehicle_hud.visible = false
	_scada_saved_sub_hud = (_sub_hud != null and is_instance_valid(_sub_hud) and _sub_hud.visible)
	if _scada_saved_sub_hud:
		_sub_hud.visible = false
	_scada_saved_csb_hud = (_csb8002_hud != null and is_instance_valid(_csb8002_hud) and _csb8002_hud.visible)
	if _scada_saved_csb_hud:
		_csb8002_hud.visible = false
	_scada_saved_hq179_hud = (_hq179_hud != null and is_instance_valid(_hq179_hud) and _hq179_hud.visible)
	if _scada_saved_hq179_hud:
		_hq179_hud.visible = false
	if _oil_scada_overlay.has_method("open_scada"):
		_oil_scada_overlay.call("open_scada", source_label)


func _on_oil_scada_closed() -> void:
	var can_restore_hud := (
		_active_aerial_mode.is_empty()
		and not _aircraft_observer_active
		and not _exercise_cam_active
		and not _defense_live_cam_active
		and not _is_hq179_cic_live_cam_active()
		and not _is_binoculars_open()
		and not GameState.title_screen_open
		and not GameState.cinematic_playing
		and not GameState.tablet_open
		and not GameState.photo_mode_open
	)
	if _scada_saved_vehicle_hud:
		_scada_saved_vehicle_hud = false
		if can_restore_hud and _active_vehicle != null and _active_vehicle != _ssn189 and _active_vehicle != _csb8002 and _active_vehicle != _csb8005 and _active_vehicle != _hq179 and _vehicle_hud != null and is_instance_valid(_vehicle_hud):
			_vehicle_hud.visible = true
	if _scada_saved_sub_hud:
		_scada_saved_sub_hud = false
		if can_restore_hud and _active_vehicle == _ssn189 and _sub_hud != null and is_instance_valid(_sub_hud):
			_sub_hud.visible = true
	if _scada_saved_csb_hud:
		_scada_saved_csb_hud = false
		if can_restore_hud and (_active_vehicle == _csb8002 or _active_vehicle == _csb8005) and _csb8002_hud != null and is_instance_valid(_csb8002_hud):
			_csb8002_hud.visible = true
	if _scada_saved_hq179_hud:
		_scada_saved_hq179_hud = false
		if can_restore_hud and _active_vehicle == _hq179 and _hq179_hud != null and is_instance_valid(_hq179_hud):
			_hq179_hud.visible = true
	if is_inside_tree() and _active_vehicle == null and not GameState.title_screen_open and not GameState.cinematic_playing:
		_scan_timer = PROXIMITY_SCAN_INTERVAL
		_scan_nearby_interactables()


func _on_oil_rig_scada_requested() -> void:
	_open_oil_scada_overlay("PHÒNG ĐIỀU KHIỂN GIÀN ĐẠI HÙNG-TS")


func _on_tablet_oil_scada_requested() -> void:
	if _tablet != null and _tablet.is_tablet_open():
		_tablet.close_tablet()
	_open_oil_scada_overlay("BẢNG SCADA TỪ XA · TABLET CHỈ HUY")


func _try_dispatch_oil_crew_heli(mission_kind: String = "crew_change") -> bool:
	if _dk1_resupply_heli != null and is_instance_valid(_dk1_resupply_heli):
		if _dk1_resupply_heli.has_method("trigger_sortie"):
			return bool(_dk1_resupply_heli.call("trigger_sortie", "oil_rig", mission_kind))
		if _dk1_resupply_heli.has_method("trigger_supply_sortie_now"):
			return bool(_dk1_resupply_heli.call("trigger_supply_sortie_now"))
	return false


func _on_oil_crew_heli_dispatch_requested(mission_kind: String) -> void:
	_try_dispatch_oil_crew_heli(mission_kind)


func _open_oil_gas_tablet() -> void:
	if _tablet == null or not is_instance_valid(_tablet):
		return
	_open_tablet_tab(3)
	if _tablet.is_tablet_open() and _tablet.has_method("open_oil_gas_tab"):
		_tablet.call("open_oil_gas_tab")


func _is_family_scene_playing() -> bool:
	return _family_director != null and is_instance_valid(_family_director) and _family_director.is_playing


func _on_interior_exiting(_building_id: String) -> void:
	if _hud != null and is_instance_valid(_hud):
		if _hud.has_method("close_hq_debate_bar"):
			_hud.call("close_hq_debate_bar", false)
		if _hud.has_method("set_hq_chairman_idle_convene"):
			_hud.call("set_hq_chairman_idle_convene", false)
	if _meeting_mgr != null and is_instance_valid(_meeting_mgr) and _meeting_mgr.has_method("cancel_live_debate_session"):
		_meeting_mgr.call("cancel_live_debate_session")
	_exit_hq_meeting_3d_view(false)
	if _sit_chill != null and _sit_chill.is_sitting():
		_sit_chill.stand_up(true)
	_stop_any_active_minigame()
	if _is_hq_cctv_open():
		_hq_cctv_overlay.close_cctv()
	_close_oil_scada_if_open()
	if _is_family_scene_playing():
		_family_director.cancel_or_skip()


func _on_family_affection_requested(npc: Node, action_id: String) -> void:
	if _family_director == null or not is_instance_valid(_family_director):
		return
	if _is_hq_cctv_open() or _is_oil_scada_open() or _is_family_scene_playing():
		return
	_family_director.play_affection_scene(npc, action_id)


func _on_pet_dog_action_requested(dog: Node, action_id: String) -> void:
	if _family_director == null or not is_instance_valid(_family_director):
		return
	if _is_hq_cctv_open() or _is_oil_scada_open() or _is_family_scene_playing():
		return
	_family_director.play_pet_dog_scene(dog, action_id)


func _on_sleep_scene_requested(wake_hour: float, wake_msg: String) -> void:
	if _family_director == null or not is_instance_valid(_family_director):
		return
	if _is_hq_cctv_open() or _is_oil_scada_open() or _is_family_scene_playing():
		return
	var room := InteriorManager.current_room if InteriorManager != null else null
	_family_director.play_sleep_scene(wake_hour, wake_msg, room)


func _open_personnel_tablet() -> void:
	if _tablet == null or not is_instance_valid(_tablet):
		return
	_open_tablet_tab(3)
	if _tablet.is_tablet_open() and _tablet.has_method("open_personnel_tab"):
		_tablet.open_personnel_tab()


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


func _setup_airfield_atc_controller() -> void:
	_atc_controller = AirfieldATCController.new()
	_atc_controller.name = "AirfieldATCController"
	add_child(_atc_controller)
	_atc_controller.bind_world_aircraft(_casa212, _dk1_resupply_heli, _helicopter, _airfield_uav)
	if _island != null and is_instance_valid(_island) and _island.has_method("set_atc_controller"):
		_island.set_atc_controller(_atc_controller)
	if _casa212 != null and is_instance_valid(_casa212) and _casa212.has_method("set_atc_controller"):
		_casa212.set_atc_controller(_atc_controller)
	if _hud != null and is_instance_valid(_hud) and _hud.has_method("set_atc_controller"):
		_hud.set_atc_controller(_atc_controller)


func _setup_c295_aviation() -> void:
	_c295_transport = C295TransportAviation.new()
	_c295_transport.name = "C295TransportAviation"
	add_child(_c295_transport)
	_c295_transport.set_world_refs(_atc_controller, _airfield_expansion)

	_c295_aewc = C295AewcAviation.new()
	_c295_aewc.name = "C295AewcAviation"
	add_child(_c295_aewc)
	_c295_aewc.set_world_refs(_atc_controller, _airfield_expansion)
	if _aewc_bunker_exterior != null and is_instance_valid(_aewc_bunker_exterior):
		_aewc_bunker_exterior.set_aewc_target(_c295_aewc)

	# Refresh ATC Tower Lobby FIDS & 4th-Floor Radar screens so all 6 fleet aircraft show immediately!
	if _island != null and is_instance_valid(_island) and _island.has_method("set_atc_controller"):
		_island.set_atc_controller(_atc_controller)


func _setup_su30_and_patrol() -> void:
	_su30_squadron = Su30SquadronAviation.new()
	_su30_squadron.name = "Su30SquadronAviation"
	add_child(_su30_squadron)
	if _atc_controller != null and _su30_squadron.has_method("bind_atc"):
		_su30_squadron.call("bind_atc", _atc_controller)

	_patrol_mgr = PatrolMissionManager.new()
	_patrol_mgr.name = "PatrolMissionManager"
	add_child(_patrol_mgr)
	if _patrol_mgr.has_method("bind_su30_squadron"):
		_patrol_mgr.call("bind_su30_squadron", _su30_squadron)

	# Refresh ATC Tower FIDS & Radar screens so both Su-30MK2 QRA fighters appear immediately
	if _island != null and is_instance_valid(_island) and _island.has_method("set_atc_controller"):
		_island.set_atc_controller(_atc_controller)


func _setup_csb_rhib_cano() -> void:
	_csb_rhib_cano = CSBRhibCano.new()
	_csb_rhib_cano.name = "CSBRhibCano"
	add_child(_csb_rhib_cano)
	if _csb8002 != null and is_instance_valid(_csb8002):
		_csb_rhib_cano.bind_carrier(_csb8002)
		if _csb8002.has_method("bind_rhib_cano"):
			_csb8002.bind_rhib_cano(_csb_rhib_cano)

	_csb8005 = OPV1800Vessel.new()
	_csb8005.name = "OPV1800Vessel"
	add_child(_csb8005)

	_csb8005_rhib = CSBRhibCano.new()
	_csb8005_rhib.name = "CSB8005RhibCano"
	add_child(_csb8005_rhib)
	_csb8005_rhib.configure_carrier(
		_csb8005,
		"CSB 8005-01",
		"CSB 8005",
		OPV1800Vessel.RHIB_STOWED_LOCAL,
		OPV1800Vessel.RHIB_OUTBOARD_LOCAL,
		OPV1800Vessel.RHIB_PICKUP_LOCAL,
		"csb8005_rhib"
	)
	_csb8005.bind_rhib_cano(_csb8005_rhib)


func _setup_hq179_flagship() -> void:
	_hq179 = HQ179Vessel.new()
	_hq179.name = "HQ179Vessel"
	add_child(_hq179)

	_hq179_boat = HQ179Boat.new()
	_hq179_boat.name = "HQ179Boat"
	add_child(_hq179_boat)
	if not _hq179_boat.is_in_group("hq179_boat"):
		_hq179_boat.add_to_group("hq179_boat")
	_hq179.bind_ship_boat(_hq179_boat)

	_hq179_hud = HQ179HUD.new()
	_hq179_hud.name = "HQ179HUD"
	add_child(_hq179_hud)
	_hq179_hud.bind_vessel(_hq179)
	if _hud != null and _hq179_hud.has_method("set_exploration_hud"):
		_hq179_hud.set_exploration_hud(_hud)

	# Wire all 10/10 aircraft to AirfieldATCController (bind shipboard Ka-27PL 7543 & CSB SAR-01 helis)
	if _atc_controller != null and is_instance_valid(_atc_controller) and _atc_controller.has_method("register_ship_helis"):
		var _hq179_ka27: Node = _hq179.get_ka27_heli() if (_hq179 != null and is_instance_valid(_hq179) and _hq179.has_method("get_ka27_heli")) else null
		var _csb8002_sar: Node = _csb8002.get_sar_heli() if (_csb8002 != null and is_instance_valid(_csb8002) and _csb8002.has_method("get_sar_heli")) else null
		_atc_controller.register_ship_helis(_hq179_ka27, _csb8002_sar)
	if _island != null and is_instance_valid(_island) and _island.has_method("set_atc_controller"):
		_island.set_atc_controller(_atc_controller)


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
	_missile_sim.bind_c295_aircraft(_c295_transport, _c295_aewc)
	if _su30_squadron != null and is_instance_valid(_su30_squadron) and _missile_sim.has_method("bind_su30_fighters"):
		_missile_sim.bind_su30_fighters(_su30_squadron.call("get_jet_node", 0), _su30_squadron.call("get_jet_node", 1))
	_defense_hud = DefenseFireControlHUD.new()
	_defense_hud.name = "DefenseFireControlHUD"
	add_child(_defense_hud)
	_defense_hud.bind_simulator(_missile_sim)
	if _defense_hud.has_method("set_exploration_hud"):
		_defense_hud.call("set_exploration_hud", _hud)
	if _defense_hud.has_method("set_perf_hud"):
		_defense_hud.call("set_perf_hud", _perf_analog_hud)
	if not _defense_hud.live_cam_entered.is_connected(_on_defense_live_cam_entered):
		_defense_hud.live_cam_entered.connect(_on_defense_live_cam_entered)
	if not _defense_hud.live_cam_exited.is_connected(_on_defense_live_cam_exited):
		_defense_hud.live_cam_exited.connect(_on_defense_live_cam_exited)
	if not _defense_hud.console_closed.is_connected(_on_defense_console_closed):
		_defense_hud.console_closed.connect(_on_defense_console_closed)
	if not _defense_hud.toast_requested.is_connected(_on_defense_toast_requested):
		_defense_hud.toast_requested.connect(_on_defense_toast_requested)


func _setup_airspace_c4isr_network() -> void:
	_c4isr_network = AirspaceC4ISRNetwork.new()
	_c4isr_network.name = "AirspaceC4ISRNetwork"
	add_child(_c4isr_network)
	_c4isr_network.bind_world_systems(
		_atc_controller,
		_c295_transport,
		_c295_aewc,
		_casa212,
		_airfield_uav,
		_helicopter,
		_dk1_resupply_heli,
		_csb8002,
		_ssn189,
		_surface_fleet,
		_missile_sim,
		_marine_base
	)
	if _hq179 != null and is_instance_valid(_hq179) and _c4isr_network.has_method("bind_hq179_assets"):
		_c4isr_network.bind_hq179_assets(_hq179, _hq179.get_ka27_heli())
	if _su30_squadron != null and is_instance_valid(_su30_squadron):
		if _c4isr_network.has_method("bind_su30_squadron"):
			_c4isr_network.bind_su30_squadron(_su30_squadron)
		if _su30_squadron.has_method("bind_c4isr"):
			_su30_squadron.call("bind_c4isr", _c4isr_network)
	if _patrol_mgr != null and is_instance_valid(_patrol_mgr) and _patrol_mgr.has_method("bind_c4isr"):
		_patrol_mgr.call("bind_c4isr", _c4isr_network)
	if _hud != null and is_instance_valid(_hud) and _hud.has_method("set_c4isr_network"):
		_hud.set_c4isr_network(_c4isr_network)


func _setup_fleet_command_and_exercise() -> void:
	_fleet_cmd_mgr = FleetCommandManager.new()
	_fleet_cmd_mgr.name = "FleetCommandManager"
	add_child(_fleet_cmd_mgr)

	_exercise_director = LiveFireExerciseDirector.new()
	_exercise_director.name = "LiveFireExerciseDirector"
	add_child(_exercise_director)

	_fleet_cmd_mgr.bind_fleet_systems(_hq179, _csb8002, _ssn189, _c4isr_network, _exercise_director, _csb8005)
	_exercise_director.bind_world_systems(
		_open_ocean,
		_missile_sim,
		_c4isr_network,
		_fleet_cmd_mgr,
		_hq179,
		_csb8002,
		_ssn189,
		_marine_base,
		_c295_aewc,
		_airfield_uav
	)
	if _su30_squadron != null and is_instance_valid(_su30_squadron):
		if _exercise_director.has_method("bind_su30_squadron"):
			_exercise_director.bind_su30_squadron(_su30_squadron)
		if _su30_squadron.has_method("bind_exercise"):
			_su30_squadron.call("bind_exercise", _exercise_director)


func _stop_exercise_silently(reset_fleet: bool = false) -> void:
	var prev_suppress := _suppress_exercise_toasts
	_suppress_exercise_toasts = true
	if _exercise_director != null and is_instance_valid(_exercise_director):
		_exercise_director.stop_and_cleanup_exercise()
	if reset_fleet and _fleet_cmd_mgr != null and is_instance_valid(_fleet_cmd_mgr):
		_fleet_cmd_mgr.reset_fleet_commands()
	_suppress_exercise_toasts = prev_suppress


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
	if _tablet != null and _tablet.is_tablet_open():
		_tablet.close_tablet()
	_close_binoculars_if_open()
	_close_oil_scada_if_open()
	if _is_hq_cctv_open():
		_hq_cctv_overlay.close_cctv()
	if _is_family_scene_playing():
		_family_director.cancel_or_skip()
	_stop_exercise_silently(false)
	_close_hq179_cic_live_cam_if_active()
	_hq179_interior_return_to_vehicle = false
	_exit_aircraft_observer_mode(true)
	exit_active_aerial_mode(true)
	if _defense_hud != null and is_instance_valid(_defense_hud):
		if _defense_hud.is_console_open() or _defense_hud.is_live_cam_open() or _defense_live_cam_active:
			_defense_hud.close_hud()
	if _defense_live_cam_active:
		_on_defense_live_cam_exited()
	if _sit_chill != null and _sit_chill.is_sitting():
		_sit_chill.stand_up(true)
	if _active_vehicle != null and is_instance_valid(_active_vehicle):
		_exit_active_vehicle(true)
	if _hud != null:
		if _hud.is_photo_mode_open():
			_hud.close_photo_mode()
		_hud.close_npc_dialogue()
		if _hud.has_method("close_pet_dog_menu"):
			_hud.call("close_pet_dog_menu")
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
		"court_center": Vector3(-240.0, 2.52, -203.0),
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
	var forced_teardown := (
		GameState.cinematic_playing
		or GameState.title_screen_open
		or _returning_to_main_menu
		or InteriorManager.is_transitioning
	)
	if _hud != null and not forced_teardown:
		_hud.set_minigame_hidden(false)
		_hud.set_hud_mode("foot")
		_hud.set_interior_mode(InteriorManager.is_inside_interior)
	if _player != null and is_instance_valid(_player):
		_player.suppress_weather_hotkey_g = false
		if not forced_teardown:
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
	if forced_teardown:
		return
	_scan_timer = PROXIMITY_SCAN_INTERVAL
	_scan_nearby_interactables()

	if _hud != null and not summary.is_empty():
		var toast := str(summary.get("toast", ""))
		if not toast.is_empty():
			_hud.show_toast(toast, 5.2, "", "player")
		elif str(summary.get("minigame", "")) == "fishing":
			var cnt := int(summary.get("caught_count", 0))
			if cnt > 0:
				var w_kg := float(summary.get("total_weight_kg", 0.0))
				_hud.show_toast("[CÂU CÁ] Kết thúc buổi câu: %d con (%.1fkg)! Về Bếp Nhà Riêng nấu món cá tươi nhé!" % [cnt, w_kg], 5.4, "", "player")
		elif str(summary.get("minigame", "")) == "volleyball" and bool(summary.get("completed", false)):
			var sp := int(summary.get("player_score", 0))
			var so := int(summary.get("opponent_score", 0))
			_hud.show_toast("[THỂ THAO] Kết thúc trận Bóng Chuyền 3v3 (%d–%d)! Toàn đảo rộn vang tiếng cổ vũ!" % [sp, so], 4.8, "", "player")


func _get_life_spot_prompt(spot: Dictionary) -> String:
	var sid := str(spot.get("id", ""))
	if sid == "volleyball_court":
		var tod := GameState.time_of_day
		if tod >= 16.0 and tod <= 18.0:
			return "[E] Đánh Bóng Chuyền 3v3 (Giờ Thể Thao!)"
		elif tod > 18.0 and tod <= 21.0:
			return "[E] Đánh Bóng Chuyền 3v3 (Đèn Pha Đêm)"
		elif tod >= 6.0 and tod < 16.0:
			return "[E] Đánh Bóng Chuyền 3v3"
		else:
			return "[E] Sân Bóng Chuyền (Mở 06:00-21:00)"
	return str(spot.get("prompt", ""))


func _on_life_event_announced(msg: String) -> void:
	if _suppress_life_event_toast_in_interact or GameState.cinematic_playing:
		return
	if _hud != null:
		var src := "urgent_alert" if (msg.contains("BÁO BÃO") or msg.contains("CẢNH BÁO BÃO") or msg.contains("BÃO LỚN ĐỔ BỘ") or msg.contains("MEDEVAC KHẨN") or msg.contains("CẤP CỨU ĐƯỜNG KHÔNG")) else "system"
		_hud.show_toast(msg, 5.4, "", src)


func _setup_title_screen() -> void:
	if _title_scenic_cam == null:
		_title_scenic_cam = Camera3D.new()
		_title_scenic_cam.name = "TitleScenicCamera"
		_title_scenic_cam.fov = 52.0
		_title_scenic_cam.near = 0.25
		_title_scenic_cam.far = 11000.0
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
	if _title_screen.has_signal("play_cinematic_intro_requested") and not _title_screen.play_cinematic_intro_requested.is_connected(start_cinematic_intro):
		_title_screen.play_cinematic_intro_requested.connect(start_cinematic_intro)
	if OS.get_cmdline_user_args().has("--skip-title"):
		dismiss_title_screen()
	else:
		GameState.title_screen_open = true
		GameState.release_mouse_capture()
		_hud.set_hud_mode("title")
		_activate_title_scenic_camera(true)


func _setup_cinematic_intro_system() -> void:
	if _cinematic_director == null:
		_cinematic_director = TruongSaCinematicDirector.new()
		_cinematic_director.name = "TruongSaCinematicDirector"
		add_child(_cinematic_director)
	if _cinematic_overlay == null:
		_cinematic_overlay = CinematicIntroOverlay.new()
		_cinematic_overlay.name = "CinematicIntroOverlay"
		add_child(_cinematic_overlay)

	_cinematic_director.bind_world_context({
		"main_world": self,
		"player": _player,
		"surface_fleet": _surface_fleet,
		"c295_transport": _c295_transport,
		"c295_aewc": _c295_aewc,
		"airfield_uav": _airfield_uav,
		"airfield_expansion": _airfield_expansion,
		"aewc_bunker_exterior": _aewc_bunker_exterior,
		"c4isr_network": _c4isr_network,
		"missile_sim": _missile_sim,
		"marine_base": _marine_base,
		"csb8002": _csb8002,
		"csb8005": _csb8005,
		"hq179": _hq179,
		"ssn189": _ssn189,
		"dk1_platform": _dk1_platform,
		"dk1_heli": _dk1_resupply_heli,
		"commander_jeep": _commander_jeep,
		"kamaz_truck": _kamaz_truck,
		"helicopter": _helicopter,
		"living_ai": _living_ai,
		"sun_light": _sun_light,
		"world_env": _world_env,
		"ocean_mesh": _ocean_mesh,
	})

	if _hud != null and _hud.has_method("register_sibling_hud"):
		_hud.register_sibling_hud(_cinematic_overlay)

	if not _cinematic_director.act_changed.is_connected(_cinematic_overlay.set_act_info):
		_cinematic_director.act_changed.connect(_cinematic_overlay.set_act_info)
	if not _cinematic_director.subtitle_changed.is_connected(_cinematic_overlay.set_dialogue):
		_cinematic_director.subtitle_changed.connect(_cinematic_overlay.set_dialogue)
	if not _cinematic_director.fade_requested.is_connected(_cinematic_overlay.request_fade):
		_cinematic_director.fade_requested.connect(_cinematic_overlay.request_fade)
	if not _cinematic_director.finale_shown.is_connected(_cinematic_overlay.set_finale_visible):
		_cinematic_director.finale_shown.connect(_cinematic_overlay.set_finale_visible)
	if not _cinematic_director.progress_updated.is_connected(_cinematic_overlay.set_progress):
		_cinematic_director.progress_updated.connect(_cinematic_overlay.set_progress)
	if not _cinematic_director.pause_state_changed.is_connected(_cinematic_overlay.set_paused_state):
		_cinematic_director.pause_state_changed.connect(_cinematic_overlay.set_paused_state)
	if not _cinematic_director.cinematic_finished.is_connected(_on_cinematic_intro_finished):
		_cinematic_director.cinematic_finished.connect(_on_cinematic_intro_finished)

	if not _cinematic_overlay.prev_act_requested.is_connected(_cinematic_director.jump_to_prev_act):
		_cinematic_overlay.prev_act_requested.connect(_cinematic_director.jump_to_prev_act)
	if not _cinematic_overlay.next_act_requested.is_connected(_cinematic_director.skip_to_next_act):
		_cinematic_overlay.next_act_requested.connect(_cinematic_director.skip_to_next_act)
	if not _cinematic_overlay.pause_toggled_requested.is_connected(_cinematic_director.toggle_pause):
		_cinematic_overlay.pause_toggled_requested.connect(_cinematic_director.toggle_pause)
	if not _cinematic_overlay.skip_requested.is_connected(_cinematic_director.stop_cinematic):
		_cinematic_overlay.skip_requested.connect(_cinematic_director.stop_cinematic)

	call_deferred("_maybe_autoplay_intro_cinematic")


func _has_cinematic_autoplay_suppress_flag() -> bool:
	if DisplayServer.get_name() == "headless":
		return true
	for arg in OS.get_cmdline_user_args():
		if arg == "--skip-title" or arg == "--verify-script" or arg == "--bake-navmesh" or arg.begins_with("--verify-") or arg.begins_with("--capture-") or arg.begins_with("--benchmark-"):
			return true
	for arg in OS.get_cmdline_args():
		if arg == "--skip-title" or arg == "--verify-script" or arg == "--bake-navmesh" or arg.begins_with("--verify-") or arg.begins_with("--capture-") or arg.begins_with("--benchmark-"):
			return true
	return false


func _maybe_autoplay_intro_cinematic() -> void:
	if _has_cinematic_autoplay_suppress_flag():
		return
	if GameState == null or not GameState.title_screen_open:
		return
	if not GameState.auto_play_intro_cinematic or GameState.has_watched_intro_cinematic:
		return
	if SaveManager != null and SaveManager.has_save_file():
		return
	start_cinematic_intro("auto_first_launch")


func _on_tablet_play_cinematic_intro() -> void:
	start_cinematic_intro("ingame_settings")


func start_cinematic_intro(source: String = "title") -> bool:
	if _cinematic_director == null or _cinematic_overlay == null:
		return false
	if _cinematic_director.is_playing() or InteriorManager.is_transitioning:
		return false

	# Set cinematic_playing FIRST so teardown callbacks never resurrect HUDs or door markers!
	GameState.cinematic_playing = true
	GameState.release_mouse_capture()
	_close_binoculars_if_open()
	_close_oil_scada_if_open()
	if _is_hq_cctv_open():
		_hq_cctv_overlay.close_cctv()
	if _is_family_scene_playing():
		_family_director.cancel_or_skip()
	if _joystick_customizer != null and is_instance_valid(_joystick_customizer) and _joystick_customizer.is_customizer_open():
		_customizer_return_target = ""
		_joystick_customizer.close_customizer()
	_stop_any_active_minigame()
	if _aircraft_observer_active:
		_exit_aircraft_observer_mode(true)
	if _sar_cam_active:
		_exit_sar_observer_mode(true)
	if _field_op_cam_active:
		exit_field_op_camera(true)
	if _ocean_mesh != null and is_instance_valid(_ocean_mesh) and _ocean_mesh.has_method("set_hull_cutout"):
		_ocean_mesh.call("set_hull_cutout", false)
	_update_storm_spindrift(0.0)
	_stop_exercise_silently(false)
	if _missile_sim != null and is_instance_valid(_missile_sim):
		if _missile_sim.has_method("cancel_ship_missile_cam"):
			_missile_sim.call("cancel_ship_missile_cam")
		if _missile_sim.has_method("reset_active_engagements"):
			_missile_sim.call("reset_active_engagements", false)
	if _fleet_cmd_mgr != null and is_instance_valid(_fleet_cmd_mgr) and _fleet_cmd_mgr.has_method("set_roe"):
		_fleet_cmd_mgr.call("set_roe", "PEACEFUL")
	if _hq179 != null and is_instance_valid(_hq179) and _hq179.has_method("clear_active_projectiles"):
		_hq179.call("clear_active_projectiles")
	if _csb8002 != null and is_instance_valid(_csb8002) and _csb8002.has_method("clear_active_projectiles"):
		_csb8002.call("clear_active_projectiles")
	if _csb8005 != null and is_instance_valid(_csb8005) and _csb8005.has_method("clear_active_projectiles"):
		_csb8005.call("clear_active_projectiles")
	if _ssn189 != null and is_instance_valid(_ssn189) and _ssn189.has_method("clear_active_projectiles"):
		_ssn189.call("clear_active_projectiles")
	if _commander_jeep != null and is_instance_valid(_commander_jeep):
		_commander_jeep.cancel_orderly()
		_commander_jeep.visible = true
		if _commander_jeep.has_method("set_intro_freeze"):
			_commander_jeep.call("set_intro_freeze", true)
	if _kamaz_truck != null and is_instance_valid(_kamaz_truck):
		_kamaz_truck.visible = true
		if _kamaz_truck.has_method("set_intro_freeze"):
			_kamaz_truck.call("set_intro_freeze", true)
	if _logistics_beacon_root != null and is_instance_valid(_logistics_beacon_root):
		_logistics_beacon_root.visible = false
	if _living_ai != null and is_instance_valid(_living_ai) and _living_ai.has_method("get_brain_director"):
		var brain_dir: Variant = _living_ai.call("get_brain_director")
		if brain_dir != null and is_instance_valid(brain_dir) and brain_dir.has_method("on_cinematic_started"):
			brain_dir.call("on_cinematic_started")
	if DisplayServer.get_name() != "headless":
		GameState.mark_intro_cinematic_watched(true)

	_cinematic_saved_perf_hud = (_perf_analog_hud != null and is_instance_valid(_perf_analog_hud) and _perf_analog_hud.visible)
	if _perf_analog_hud != null and is_instance_valid(_perf_analog_hud):
		_perf_analog_hud.visible = false
	if _door_markers_mm != null and is_instance_valid(_door_markers_mm):
		_door_markers_mm.visible = false

	if source == "ingame_settings":
		# Cleanly stand up from Sit & Chill and exit transient drone/console/chauffeur modes BEFORE snapshotting HUD state
		# so mid-trailer interior swaps cannot bleed HUD through or softlock Sit & Chill on exit!
		if _sit_chill != null and _sit_chill.is_sitting():
			_sit_chill.stand_up(true)
		if not _active_aerial_mode.is_empty():
			exit_active_aerial_mode(true)
		if _defense_hud != null and is_instance_valid(_defense_hud):
			if _defense_hud.is_console_open() or _defense_hud.is_live_cam_open() or _defense_live_cam_active:
				_defense_hud.close_hud()
		if _defense_live_cam_active:
			_on_defense_live_cam_exited()
		_close_hq179_cic_live_cam_if_active()
		_cinematic_saved_tablet_open = (_tablet != null and _tablet.is_tablet_open())
		if _cinematic_saved_tablet_open:
			_tablet.close_tablet()
		elif _tablet != null:
			_tablet.visible = false
		GameState.tablet_open = false
		_set_tablet_background_cull(false)
		if _hud != null:
			_hud.visible = true
			_hud.set_tablet_open(false)
			if _hud.is_photo_mode_open():
				_hud.close_photo_mode()
			_hud.close_npc_dialogue()
			if _hud.has_method("close_pet_dog_menu"):
				_hud.call("close_pet_dog_menu")
			_hud.close_modal()
			_cinematic_saved_hud_mode = str(_hud.get("_hud_mode"))
			_hud.set_hud_mode("title")
		_cinematic_saved_vehicle_hud = (_vehicle_hud != null and _vehicle_hud.visible)
		_cinematic_saved_sub_hud = (_sub_hud != null and _sub_hud.visible)
		_cinematic_saved_csb_hud = (_csb8002_hud != null and _csb8002_hud.visible)
		_cinematic_saved_hq179_hud = (_hq179_hud != null and _hq179_hud.visible)
		_cinematic_saved_uav_hud = (_uav_hud != null and _uav_hud.visible)
		_cinematic_saved_defense_hud = (_defense_hud != null and is_instance_valid(_defense_hud) and _defense_hud.visible)
		if _vehicle_hud != null:
			_vehicle_hud.visible = false
		if _sub_hud != null:
			_sub_hud.visible = false
		if _csb8002_hud != null:
			_csb8002_hud.visible = false
		if _hq179_hud != null:
			_hq179_hud.visible = false
		if _uav_hud != null:
			_uav_hud.visible = false
		if _defense_hud != null and is_instance_valid(_defense_hud):
			_defense_hud.visible = false
	else:
		_cinematic_saved_tablet_open = false
		if _title_screen != null and _title_screen.has_method("set_temporarily_hidden_for_cinematic"):
			_title_screen.set_temporarily_hidden_for_cinematic(true)
		if _hud != null:
			_hud.set_hud_mode("title")

	_cinematic_overlay.show_overlay(_cinematic_director.get_total_duration(), 12)
	_cinematic_director.start_cinematic(source)
	_sync_atmosphere(true)
	_sync_far_island_detail_culling()
	return true


func _on_cinematic_intro_finished(source: String) -> void:
	if _cinematic_overlay != null and is_instance_valid(_cinematic_overlay):
		_cinematic_overlay.hide_overlay()
	GameState.cinematic_playing = false
	if _perf_analog_hud != null and is_instance_valid(_perf_analog_hud):
		_perf_analog_hud.visible = _cinematic_saved_perf_hud or GameState.show_perf_analog_hud

	if source == "ingame_settings":
		if _hud != null:
			_hud.visible = true
			var restore_mode := _cinematic_saved_hud_mode if not _cinematic_saved_hud_mode.is_empty() else "foot"
			_hud.set_hud_mode(restore_mode)
		if _vehicle_hud != null:
			_vehicle_hud.visible = _cinematic_saved_vehicle_hud
		if _sub_hud != null:
			_sub_hud.visible = _cinematic_saved_sub_hud
		if _csb8002_hud != null:
			_csb8002_hud.visible = _cinematic_saved_csb_hud
		if _hq179_hud != null:
			_hq179_hud.visible = _cinematic_saved_hq179_hud
		if _uav_hud != null:
			_uav_hud.visible = _cinematic_saved_uav_hud
		if _defense_hud != null and is_instance_valid(_defense_hud):
			_defense_hud.visible = _cinematic_saved_defense_hud
		if _cinematic_saved_tablet_open and _tablet != null:
			_cinematic_saved_tablet_open = false
			_open_tablet_tab(6)
		else:
			_cinematic_saved_tablet_open = false
	else:
		GameState.title_screen_open = true
		if _hud != null:
			_hud.visible = true
			_hud.set_hud_mode("title")
		_activate_title_scenic_camera(true)
		if _title_scenic_cam != null and is_instance_valid(_title_scenic_cam):
			_title_scenic_cam.make_current()
		if _title_screen != null and _title_screen.has_method("set_temporarily_hidden_for_cinematic"):
			_title_screen.set_temporarily_hidden_for_cinematic(false, source == "title_settings")

	if _commander_jeep != null and is_instance_valid(_commander_jeep):
		if _commander_jeep.has_method("set_intro_freeze"):
			_commander_jeep.call("set_intro_freeze", false)
		if not InteriorManager.is_inside_interior:
			_commander_jeep.visible = true
	if _kamaz_truck != null and is_instance_valid(_kamaz_truck):
		if _kamaz_truck.has_method("set_intro_freeze"):
			_kamaz_truck.call("set_intro_freeze", false)
		if not InteriorManager.is_inside_interior:
			_kamaz_truck.visible = true
	if _logistics_beacon_root != null and is_instance_valid(_logistics_beacon_root):
		_logistics_beacon_root.visible = _logistics_beacon_active and not InteriorManager.is_inside_interior
	_sync_atmosphere(true)
	_update_rain_particles()
	_update_storm_spindrift(0.0)
	_sync_far_island_detail_culling()


func get_cinematic_director() -> TruongSaCinematicDirector:
	return _cinematic_director


func get_cinematic_overlay() -> CinematicIntroOverlay:
	return _cinematic_overlay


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
			_tablet.select_tab(6)
		_set_tablet_background_cull(true)
	elif target == "title":
		if _title_screen != null and _title_screen.has_method("set_temporarily_hidden_for_customizer"):
			_title_screen.set_temporarily_hidden_for_customizer(false)


func _return_to_main_menu() -> void:
	if _returning_to_main_menu or InteriorManager.is_transitioning:
		return
	_returning_to_main_menu = true
	_pending_morning_bulletin.clear()
	# Persist gameplay progress BEFORE tearing down vehicles/interiors, then disable background auto-save & interior-exit autosave!
	if SaveManager != null:
		SaveManager.save_game("return_main_menu")
		SaveManager.set_gameplay_started(false)
	if _cinematic_director != null and is_instance_valid(_cinematic_director) and _cinematic_director.is_playing():
		_cinematic_director.stop_cinematic()
	if _cinematic_overlay != null and is_instance_valid(_cinematic_overlay):
		_cinematic_overlay.hide_overlay()
	GameState.cinematic_playing = false
	if _joystick_customizer != null and is_instance_valid(_joystick_customizer) and _joystick_customizer.is_customizer_open():
		_customizer_return_target = ""
		_joystick_customizer.close_customizer()
	if _tablet != null and _tablet.is_tablet_open():
		_tablet.close_tablet()
	_stop_exercise_silently(true)
	_cleanup_v604_active_systems(false)
	_stop_any_active_minigame()
	_close_binoculars_if_open()
	_close_oil_scada_if_open()
	if _is_hq_cctv_open():
		_hq_cctv_overlay.close_cctv()
	if _is_family_scene_playing():
		_family_director.cancel_or_skip()
	if _ocean_mesh != null and is_instance_valid(_ocean_mesh) and _ocean_mesh.has_method("set_hull_cutout"):
		_ocean_mesh.call("set_hull_cutout", false)
	_ec225_carrying_oil_patient = false
	exit_active_aerial_mode(true)
	if _commander_jeep != null and is_instance_valid(_commander_jeep):
		_commander_jeep.cancel_orderly()
	if _sit_chill != null and _sit_chill.is_sitting():
		_sit_chill.stand_up(true)
	_close_hq179_cic_live_cam_if_active()
	if _hq179 != null and is_instance_valid(_hq179) and _hq179.has_method("exit_cic_live_cam"):
		_hq179.call("exit_cic_live_cam")
	_hq179_interior_return_to_vehicle = false
	_modal_saved_vehicle_hud = false
	_modal_saved_sub_hud = false
	_modal_saved_csb_hud = false
	_modal_saved_hq179_hud = false
	_bino_saved_hud_vis = false
	_bino_saved_csb_hud_vis = false
	_bino_saved_hq179_hud_vis = false
	if InteriorManager.is_inside_interior:
		InteriorManager.suppress_next_exit_autosave = true
		await InteriorManager.exit_to_island(true)
		InteriorManager.suppress_next_exit_autosave = false
	if _ssn189 != null and is_instance_valid(_ssn189):
		_ssn189.clear_interior_walk_and_throttle()
	if _hq179 != null and is_instance_valid(_hq179) and _hq179.has_method("clear_interior_suspend"):
		_hq179.clear_interior_suspend()
	if _active_vehicle != null:
		_exit_active_vehicle(true)
	if _hq179_hud != null and is_instance_valid(_hq179_hud):
		_hq179_hud.hide_hud()
	_hud.close_npc_dialogue()
	if _hud.has_method("close_pet_dog_menu"):
		_hud.close_pet_dog_menu()
	_hud.close_modal()
	if _hud.is_photo_mode_open():
		_hud.close_photo_mode()
	if GameState.has_method("clear_modal_stack"):
		GameState.clear_modal_stack()
	GameState.title_screen_open = true
	GameState.release_mouse_capture()
	_hud.visible = true
	_hud.set_hud_mode("title")
	_activate_title_scenic_camera(true)
	_sync_atmosphere(true)
	_update_storm_spindrift(0.0)
	_sync_far_island_detail_culling()
	if _title_screen != null and _title_screen.has_method("reopen_main_menu"):
		_title_screen.reopen_main_menu()
	_returning_to_main_menu = false


func dismiss_title_screen() -> void:
	if _title_screen != null and _title_screen.is_open:
		_title_screen.dismiss_immediate()
	GameState.title_screen_open = false
	_has_started_session = true
	_activate_title_scenic_camera(false)
	_hud.visible = true
	_hud.set_hud_mode("foot")
	if SaveManager != null:
		SaveManager.mark_gameplay_started()


func _reset_world_for_new_game() -> void:
	_close_binoculars_if_open()
	_close_oil_scada_if_open()
	_stop_exercise_silently(true)
	_canteen_story_idx = 0
	_ec225_carrying_oil_patient = false
	GameState.reset_session_for_new_game()
	if IslandLifeEvents != null:
		IslandLifeEvents.import_save_dict({"unlocked_diary_ids": ["d01"]})
	if OilGasManager != null and OilGasManager.has_method("reset_for_new_game"):
		OilGasManager.reset_for_new_game()
	if _marine_base != null and is_instance_valid(_marine_base):
		_marine_base.set("_manual_alert_remaining", 0.0)
	if IslandCommandManager != null:
		if IslandCommandManager.has_method("reset_session_for_new_game"):
			IslandCommandManager.call("reset_session_for_new_game")
		else:
			for t in IslandCommandManager.civic_tasks:
				t["status"] = "active"
			IslandCommandManager._last_urgent_supply_day = -1
			IslandCommandManager.clear_garrison_order_silent()
			IslandCommandManager.civic_tasks_changed.emit()
		_sync_logistics_beacon_from_manager()
	if _player != null and is_instance_valid(_player):
		_player.teleport_to(Vector3(118.0, 2.95, -118.5), 2.799)
	if _commander_jeep != null and is_instance_valid(_commander_jeep):
		_commander_jeep.cancel_orderly()
		if _commander_jeep is RigidBody3D:
			var jrb := _commander_jeep as RigidBody3D
			jrb.freeze = false
			jrb.sleeping = false
			jrb.linear_velocity = Vector3.ZERO
			jrb.angular_velocity = Vector3.ZERO
		_commander_jeep.global_transform = Transform3D(Basis.from_euler(Vector3(0.0, CommanderJeep.SPAWN_YAW, 0.0)), CommanderJeep.SPAWN_POS)
		_commander_jeep.visible = true
	if _kamaz_truck != null and is_instance_valid(_kamaz_truck):
		if _kamaz_truck.has_method("reset_to_spawn"):
			_kamaz_truck.call("reset_to_spawn")
		_kamaz_truck.visible = true
	if _cq_boat != null and is_instance_valid(_cq_boat):
		if _cq_boat.has_method("restore_save_state"):
			_cq_boat.call("restore_save_state", {})
		else:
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
		if _ssn189.has_method("clear_active_projectiles"):
			_ssn189.call("clear_active_projectiles")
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
	if _csb8002 != null and is_instance_valid(_csb8002):
		if _csb8002.has_method("clear_active_projectiles"):
			_csb8002.call("clear_active_projectiles")
		if _csb8002.has_method("restore_save_state"):
			_csb8002.call("restore_save_state", {
				"moored": true,
				"autopilot": false,
				"ap_mode": "",
				"ap_phase": 0,
				"ap_label": "Neo Cầu Cảng 3",
			})
	if _csb8005 != null and is_instance_valid(_csb8005):
		if _csb8005.has_method("reset_hull_cutout_for_session"):
			_csb8005.call("reset_hull_cutout_for_session")
		if _csb8005.has_method("clear_active_projectiles"):
			_csb8005.call("clear_active_projectiles")
		if _csb8005.has_method("restore_save_state"):
			_csb8005.call("restore_save_state", {
				"moored": true,
				"autopilot": false,
				"ap_mode": "",
				"ap_phase": 0,
				"ap_label": "Neo Cầu Cảng 3 Tây",
			})
	if _hq179 != null and is_instance_valid(_hq179):
		if _hq179.has_method("reset_for_session"):
			_hq179.call("reset_for_session")
		else:
			_hq179.import_save_dict({
				"x": HQ179Vessel.HOME_BERTH_POS.x,
				"z": HQ179Vessel.HOME_BERTH_POS.z,
				"yaw": HQ179Vessel.HOME_BERTH_YAW,
				"eot": 0.0,
				"ka27": {},
			})
			_hq179.reload_all_weapons(true)
		var ka27_reset: Node3D = _hq179.get_ka27_heli() if _hq179.has_method("get_ka27_heli") else null
		if ka27_reset != null and is_instance_valid(ka27_reset) and ka27_reset.has_method("reset_for_session"):
			ka27_reset.call("reset_for_session")
	if _hq179_boat != null and is_instance_valid(_hq179_boat):
		if _hq179_boat.has_method("reset_for_session"):
			_hq179_boat.call("reset_for_session")
		else:
			_hq179_boat.restore_save_state({})
	_cleanup_v604_active_systems(true)
	if _psv_vessel != null and is_instance_valid(_psv_vessel):
		if _psv_vessel.has_method("reset_to_port"):
			_psv_vessel.call("reset_to_port")
		elif _psv_vessel.has_method("import_save_dict"):
			_psv_vessel.call("import_save_dict", {"state": "BERT_PORT"})
	if _oil_export_tanker != null and is_instance_valid(_oil_export_tanker) and _oil_export_tanker.has_method("reset_for_new_game"):
		_oil_export_tanker.call("reset_for_new_game")
	if _oil_ahts_vessel != null and is_instance_valid(_oil_ahts_vessel) and _oil_ahts_vessel.has_method("reset_for_new_game"):
		_oil_ahts_vessel.call("reset_for_new_game")
	if _casa212 != null and is_instance_valid(_casa212) and _casa212.has_method("reset_for_new_game"):
		_casa212.call("reset_for_new_game")
	if _dk1_resupply_heli != null and is_instance_valid(_dk1_resupply_heli) and _dk1_resupply_heli.has_method("reset_for_new_game"):
		_dk1_resupply_heli.call("reset_for_new_game")
	if _helicopter != null and is_instance_valid(_helicopter):
		if _helicopter.has_method("restore_to_pad"):
			_helicopter.call("restore_to_pad", 0)
		else:
			_helicopter.set("_current_pad", 0)
			_helicopter.set("_flight_mode", 0)
			_helicopter.set("_cur_speed_mps", 0.0)
			_helicopter.set("_rotor_rpm", 0.08)
			_helicopter.global_position = HelicopterEC225.PAD_TRUONG_SA
	if _surface_fleet != null and is_instance_valid(_surface_fleet):
		if _surface_fleet.has_method("reset_for_session_sync"):
			_surface_fleet.call("reset_for_session_sync")
		else:
			_surface_fleet.set("_hq561_urgent_timer", 0.0)
	if _fishing_town != null and is_instance_valid(_fishing_town) and _fishing_town.has_method("reset_fleet_for_session"):
		_fishing_town.call("reset_fleet_for_session")
	if _rainbow_mesh != null:
		_rainbow_mesh.visible = false
	if _living_ai != null and is_instance_valid(_living_ai):
		if _living_ai.has_method("reset_for_session"):
			_living_ai.call("reset_for_session")
		elif _living_ai.has_method("apply_schedule_for_hour"):
			_living_ai.call("apply_schedule_for_hour", 6.75, true)
	_reset_v15_systems_for_new_game()
	_sync_atmosphere(true)
	_update_rain_particles()
	_update_storm_spindrift(0.0)
	_sync_far_island_detail_culling()


func _on_title_new_game() -> void:
	var returning := _has_started_session
	_has_started_session = true
	_pending_morning_bulletin.clear()
	GameState.title_screen_open = false
	_activate_title_scenic_camera(false)
	if returning:
		_reset_world_for_new_game()
	else:
		_stop_exercise_silently(true)
		_cleanup_v604_active_systems(false)
		if _meeting_mgr != null and is_instance_valid(_meeting_mgr) and _meeting_mgr.has_method("reset_for_new_game"):
			_meeting_mgr.call("reset_for_new_game")
		if _social_memory != null and is_instance_valid(_social_memory) and _social_memory.has_method("reset_for_new_game"):
			_social_memory.call("reset_for_new_game")
		IslandPetDog.reset_shared_state()
		if is_inside_tree():
			for dog_n: Node in get_tree().get_nodes_in_group("island_pet_dogs"):
				if dog_n is IslandPetDog and is_instance_valid(dog_n):
					var dog: IslandPetDog = dog_n as IslandPetDog
					dog.following_commander = false
					if dog._mode == "outdoor":
						dog.global_position = dog._home_anchor
						dog._has_ground_y = false
						dog._patrol_idx = 0
						dog._patrol_wait_timer = 0.0
		_reset_v15_systems_for_new_game()
	_hud.visible = true
	_hud.set_hud_mode("foot")
	if SaveManager != null:
		SaveManager.mark_gameplay_started()
	if IslandLifeEvents != null:
		IslandLifeEvents.unlock_diary("d01")
	if GameState.iphone_test_mode:
		_hud.show_toast("[HỆ THỐNG] Chế độ Test iPhone: Joystick Cố Định (tùy chỉnh trong Cài Đặt) · Vuốt màn hình xoay Camera · [F3] Analog FPS!", 6.0, "", "player")
	else:
		var cal_new: String = GameState.get_full_calendar_string() if GameState.has_method("get_full_calendar_string") else ("Ngày %d" % GameState.day_count)
		var cmd_titled_new: String = GameState.get_commander_titled_name() if GameState.has_method("get_commander_titled_name") else "Đại tá Quốc Thông"
		_hud.show_toast("[CHỈ HUY] 06:45 · %s - Chào mừng %s! Phía trước hiên nhà là tàu ngầm Kilo 636 HQ-182 neo uy nghi." % [cal_new, cmd_titled_new], 5.5, "", "player")


func _on_title_continue_game() -> void:
	_has_started_session = true
	_pending_morning_bulletin.clear()
	GameState.title_screen_open = false
	_activate_title_scenic_camera(false)
	_stop_exercise_silently(true)
	_cleanup_v604_active_systems(true)
	_hud.visible = true
	_hud.set_hud_mode("foot")
	if SaveManager != null and SaveManager.load_game():
		if _commander_jeep != null and is_instance_valid(_commander_jeep):
			_commander_jeep.cancel_orderly()
			if not InteriorManager.is_inside_interior:
				_commander_jeep.visible = true
		if _kamaz_truck != null and is_instance_valid(_kamaz_truck) and not InteriorManager.is_inside_interior:
			_kamaz_truck.visible = true
		_sync_logistics_beacon_from_manager()
		_sync_csb8002_rhib_hud_state()
		_restore_loaded_active_vehicle()
		_cancel_family_outing_if_active("reset_new_game")
		_sync_v15_exterior_visibility()
		_sync_pet_dog_story_state()
		_sync_atmosphere(true)
		_update_rain_particles()
		_update_storm_spindrift(0.0)
		_sync_far_island_detail_culling()
		var cal_cont: String = GameState.get_full_calendar_string() if GameState.has_method("get_full_calendar_string") else ("Ngày %d" % GameState.day_count)
		var cmd_titled_cont: String = GameState.get_commander_titled_name() if GameState.has_method("get_commander_titled_name") else "Đại tá Quốc Thông"
		if GameState.iphone_test_mode:
			_hud.show_toast("[HỆ THỐNG] Test iPhone (%s · %s): Joystick Cố Định · Vuốt màn hình xoay Camera · [F3] Đồng hồ Analog!" % [cal_cont, GameState.get_time_string()], 5.8, "", "player")
		else:
			_hud.show_toast("[LƯU GAME] Chào mừng %s trở lại! Đã khôi phục tiến trình %s · %s." % [cmd_titled_cont, cal_cont, GameState.get_time_string()], 4.8, "", "player")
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
	if InteriorManager.is_inside_interior or _is_binoculars_open():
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
	_cancel_family_outing_if_active("interior")
	_close_binoculars_if_open()
	_close_oil_scada_if_open()
	_on_hud_sprint_toggled(false)
	var was_far_culled := _far_island_culled
	_far_island_culled = false
	_tablet_3d_culled = false
	if was_far_culled:
		_restore_all_far_culled_details()
	if _door_markers_mm != null and is_instance_valid(_door_markers_mm):
		_door_markers_mm.visible = false
	if _logistics_beacon_root != null and is_instance_valid(_logistics_beacon_root):
		_logistics_beacon_root.visible = false
	if GameState.cinematic_playing:
		_update_rain_particles()
		_update_storm_spindrift(0.0)
		return
	if _active_aerial_mode == "drone":
		exit_active_aerial_mode(true)
	if _commander_jeep != null and is_instance_valid(_commander_jeep):
		_commander_jeep.cancel_orderly()
	if _sit_chill != null and _sit_chill.is_sitting():
		_sit_chill.stand_up(true, true)
	_nearby_target = null
	_nearby_npc = null
	_nearby_pet_dog = null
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
	_update_storm_spindrift(0.0)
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
	_close_hq179_cic_live_cam_if_active()
	if _building_id == "hq179_interior":
		_hq179_interior_return_to_vehicle = false
		if _active_vehicle != _hq179 and _hq179 != null and is_instance_valid(_hq179) and _hq179.has_method("clear_interior_suspend"):
			_hq179.clear_interior_suspend()
	if GameState.cinematic_playing:
		_sync_atmosphere(true)
		_update_rain_particles()
		_update_storm_spindrift(0.0)
		_apply_detail_cull_state()
		_sync_far_island_detail_culling()
		if _door_markers_mm != null and is_instance_valid(_door_markers_mm):
			_door_markers_mm.visible = false
		return
	var skip_exit_side_effects := InteriorManager.suppress_next_exit_autosave
	if _defense_hud != null and is_instance_valid(_defense_hud):
		if _defense_hud.is_console_open() or _defense_hud.is_live_cam_open() or _defense_live_cam_active:
			_defense_hud.close_hud()
	if _defense_live_cam_active:
		_on_defense_live_cam_exited()
	if _sit_chill != null and _sit_chill.is_sitting():
		_sit_chill.stand_up(true, true)
	if not skip_exit_side_effects and _ssn189 != null and is_instance_valid(_ssn189):
		_ssn189.clear_interior_walk_and_throttle()
	_nearby_target = null
	_nearby_npc = null
	_nearby_pet_dog = null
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
	if _deferred_outdoor_env_sync:
		_deferred_outdoor_env_sync = false
		_applied_gfx_quality = -1
		_apply_graphics_profile()
	_sync_atmosphere(true)
	_update_rain_particles()
	_update_storm_spindrift(0.0)
	_apply_detail_cull_state()
	_sync_far_island_detail_culling()
	if _rainbow_mesh != null and IslandLifeEvents != null:
		_rainbow_mesh.visible = (IslandLifeEvents.storm_stage == 4)
	_sync_v15_exterior_visibility()
	if _logistics_beacon_root != null and is_instance_valid(_logistics_beacon_root):
		_logistics_beacon_root.visible = _logistics_beacon_active and not GameState.cinematic_playing
	if _door_markers_mm != null and is_instance_valid(_door_markers_mm):
		if not GameState.cinematic_playing and _active_vehicle == null and _player != null and is_instance_valid(_player):
			_update_proximity_door_marker(_player.global_position)
		else:
			_door_markers_mm.visible = false
	if not skip_exit_side_effects:
		if _active_vehicle == null:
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
	if _csb8005 != null and is_instance_valid(_csb8005) and not _interactable_vehicles.has(_csb8005):
		_interactable_vehicles.append(_csb8005)
	if _csb8005_rhib != null and is_instance_valid(_csb8005_rhib) and not _interactable_vehicles.has(_csb8005_rhib):
		_interactable_vehicles.append(_csb8005_rhib)
	if _hq179 != null and is_instance_valid(_hq179) and not _interactable_vehicles.has(_hq179):
		_interactable_vehicles.append(_hq179)
	if _hq179_boat != null and is_instance_valid(_hq179_boat) and not _interactable_vehicles.has(_hq179_boat):
		_interactable_vehicles.append(_hq179_boat)
	if _kamaz_truck != null and is_instance_valid(_kamaz_truck) and not _interactable_vehicles.has(_kamaz_truck):
		_interactable_vehicles.append(_kamaz_truck)
	for s in tree.get_nodes_in_group("interactable_stations"):
		if is_instance_valid(s):
			_interactable_stations.append(s)


func _input(event: InputEvent) -> void:
	if _field_op_cam_active and not GameState.title_screen_open and not GameState.tablet_open and not GameState.modal_open:
		if event is InputEventKey:
			var ke_fop := event as InputEventKey
			if ke_fop.pressed and not ke_fop.echo and ke_fop.keycode == KEY_ESCAPE:
				exit_field_op_camera()
				get_viewport().set_input_as_handled()
				return
	if _sar_cam_active and not GameState.title_screen_open and not GameState.tablet_open and not GameState.modal_open:
		if event is InputEventKey:
			var ke_sar := event as InputEventKey
			if ke_sar.pressed and not ke_sar.echo and ke_sar.keycode == KEY_ESCAPE:
				_exit_sar_observer_mode()
				get_viewport().set_input_as_handled()
				return
	if _exercise_cam_active and not GameState.title_screen_open and not GameState.tablet_open and not GameState.modal_open:
		if event is InputEventKey:
			var ke_ex := event as InputEventKey
			if ke_ex.pressed and not ke_ex.echo:
				if ke_ex.keycode == KEY_ESCAPE:
					if _exercise_director != null and is_instance_valid(_exercise_director):
						_exercise_director.set_exercise_camera_active(false)
					get_viewport().set_input_as_handled()
					return
				elif ke_ex.keycode == KEY_TAB or ke_ex.keycode == KEY_V:
					if _exercise_director != null and is_instance_valid(_exercise_director):
						_exercise_director.cycle_exercise_camera_target()
					_refresh_exercise_cam_hud()
					get_viewport().set_input_as_handled()
					return
	if GameState.photo_mode_open and event is InputEventKey:
		var ke := event as InputEventKey
		if ke.keycode in [KEY_E, KEY_C, KEY_F, KEY_R, KEY_SPACE, KEY_G, KEY_T]:
			get_viewport().set_input_as_handled()
			return


func _unhandled_input(event: InputEvent) -> void:
	if _field_op_cam_active:
		_handle_field_op_observer_unhandled_input(event)
		return
	if _sar_cam_active:
		_handle_sar_observer_unhandled_input(event)
		return
	if not _aircraft_observer_active or _observer_cam_mode != "orbit":
		return
	if GameState.title_screen_open or GameState.tablet_open or GameState.modal_open or GameState.photo_mode_open:
		_obs_mouse_dragging = false
		if not _obs_touches.is_empty():
			_obs_touches.clear()
			_obs_pinch_prev_dist = 0.0
		return

	if event is InputEventScreenTouch:
		var st := event as InputEventScreenTouch
		if st.device == InputEvent.DEVICE_ID_EMULATION:
			return
		if st.pressed:
			if _is_point_over_observer_buttons(st.position):
				return
			_obs_touches[st.index] = st.position
			_obs_orbit_idle_t = 0.0
			if _obs_touches.size() >= 2:
				_obs_pinch_prev_dist = _compute_obs_touch_pair_dist()
			get_viewport().set_input_as_handled()
		else:
			if _obs_touches.has(st.index):
				_obs_touches.erase(st.index)
				_obs_pinch_prev_dist = _compute_obs_touch_pair_dist() if _obs_touches.size() >= 2 else 0.0
		return

	if event is InputEventScreenDrag:
		var sd := event as InputEventScreenDrag
		if sd.device == InputEvent.DEVICE_ID_EMULATION:
			return
		if not _obs_touches.has(sd.index):
			if _is_point_over_observer_buttons(sd.position):
				return
			_obs_touches[sd.index] = sd.position
		else:
			_obs_touches[sd.index] = sd.position
		_obs_orbit_idle_t = 0.0
		if _obs_touches.size() == 1:
			var t_sens := 0.0052 * (GameState.touch_sensitivity if GameState != null else 1.0)
			_obs_orbit_yaw = wrapf(_obs_orbit_yaw - sd.relative.x * t_sens, -PI, PI)
			_obs_orbit_pitch = clampf(_obs_orbit_pitch - sd.relative.y * t_sens, -1.05, 0.28)
		elif _obs_touches.size() >= 2:
			var cur_d := _compute_obs_touch_pair_dist()
			if _obs_pinch_prev_dist > 1.0 and cur_d > 1.0:
				_obs_orbit_dist = clampf(_obs_orbit_dist - (cur_d - _obs_pinch_prev_dist) * 0.075, 12.0, 65.0)
			_obs_pinch_prev_dist = cur_d
		get_viewport().set_input_as_handled()
		return

	if event is InputEventMouseButton:
		var mb := event as InputEventMouseButton
		if mb.device == InputEvent.DEVICE_ID_EMULATION:
			return
		if mb.button_index == MOUSE_BUTTON_LEFT or mb.button_index == MOUSE_BUTTON_RIGHT:
			if mb.pressed and _is_point_over_observer_buttons(mb.position):
				return
			_obs_mouse_dragging = mb.pressed
			if mb.pressed:
				_obs_orbit_idle_t = 0.0
			get_viewport().set_input_as_handled()
		elif mb.button_index == MOUSE_BUTTON_WHEEL_UP and mb.pressed:
			_obs_orbit_dist = clampf(_obs_orbit_dist - 2.4, 12.0, 65.0)
			_obs_orbit_idle_t = 0.0
			get_viewport().set_input_as_handled()
		elif mb.button_index == MOUSE_BUTTON_WHEEL_DOWN and mb.pressed:
			_obs_orbit_dist = clampf(_obs_orbit_dist + 2.4, 12.0, 65.0)
			_obs_orbit_idle_t = 0.0
			get_viewport().set_input_as_handled()
		return

	if event is InputEventMouseMotion and _obs_mouse_dragging:
		var mm := event as InputEventMouseMotion
		if mm.device == InputEvent.DEVICE_ID_EMULATION:
			return
		if (mm.button_mask & (MOUSE_BUTTON_MASK_LEFT | MOUSE_BUTTON_MASK_RIGHT)) == 0:
			_obs_mouse_dragging = false
			return
		var m_sens := 0.0052 * (GameState.touch_sensitivity if GameState != null else 1.0)
		_obs_orbit_yaw = wrapf(_obs_orbit_yaw - mm.relative.x * m_sens, -PI, PI)
		_obs_orbit_pitch = clampf(_obs_orbit_pitch - mm.relative.y * m_sens, -1.05, 0.28)
		_obs_orbit_idle_t = 0.0
		get_viewport().set_input_as_handled()


func _unhandled_key_input(event: InputEvent) -> void:
	if _field_op_cam_active and not GameState.title_screen_open and not GameState.tablet_open and not GameState.modal_open:
		if event is InputEventKey and event.pressed and not event.echo:
			if event.keycode == KEY_ESCAPE:
				exit_field_op_camera()
				get_viewport().set_input_as_handled()
		return
	if _sar_cam_active and not GameState.title_screen_open and not GameState.tablet_open and not GameState.modal_open:
		if event is InputEventKey and event.pressed and not event.echo:
			if event.keycode == KEY_ESCAPE:
				_exit_sar_observer_mode()
				get_viewport().set_input_as_handled()
		return
	if _exercise_cam_active and not GameState.title_screen_open and not GameState.tablet_open and not GameState.modal_open:
		if event is InputEventKey and event.pressed and not event.echo:
			if event.keycode == KEY_ESCAPE:
				if _exercise_director != null and is_instance_valid(_exercise_director):
					_exercise_director.set_exercise_camera_active(false)
				get_viewport().set_input_as_handled()
		return
	if _is_hq179_cic_live_cam_active() and not GameState.title_screen_open and not GameState.tablet_open:
		if event is InputEventKey and event.pressed and not event.echo:
			if event.keycode == KEY_ESCAPE:
				_close_hq179_cic_live_cam_if_active()
				get_viewport().set_input_as_handled()
		return
	if _aircraft_observer_active and not GameState.title_screen_open and not GameState.tablet_open and not GameState.modal_open:
		if event is InputEventKey and event.pressed and not event.echo:
			if event.keycode == KEY_V:
				_toggle_aircraft_observer_cam_mode()
				get_viewport().set_input_as_handled()
			elif event.keycode == KEY_TAB:
				_cycle_next_observer_aircraft()
				get_viewport().set_input_as_handled()
			elif event.keycode == KEY_ESCAPE:
				_exit_aircraft_observer_mode()
				get_viewport().set_input_as_handled()
		return
	if _is_oil_scada_open():
		if event is InputEventKey and event.pressed and not event.echo and event.keycode == KEY_ESCAPE:
			_close_oil_scada_if_open()
			get_viewport().set_input_as_handled()
		return
	if GameState.is_gameplay_input_blocked() or GameState.photo_mode_open or is_any_minigame_active() or _is_hq_cctv_open() or _is_oil_scada_open() or _is_family_scene_playing():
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
			elif event.keycode == KEY_T and _active_aerial_mode == "uav":
				_on_uav_tag_target_requested()
				get_viewport().set_input_as_handled()
			return
		if event.keycode == KEY_F6:
			if (_active_vehicle == null or _active_vehicle == _csb8002 or _active_vehicle == _csb8005 or _active_vehicle == _hq179) and not InteriorManager.is_inside_interior and not _defense_live_cam_active and not (_sit_chill != null and _sit_chill.is_sitting()):
				_deploy_commander_drone()
				get_viewport().set_input_as_handled()
			return
		if event.keycode == KEY_B:
			if _toggle_binoculars():
				get_viewport().set_input_as_handled()
			return
		if _is_binoculars_open():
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
			elif _nearby_target == _csb8005_rhib and _csb8005_rhib != null and _csb8005_rhib.is_deployed():
				_enter_vehicle_as_chauffeur(_csb8005_rhib)
				get_viewport().set_input_as_handled()
			elif _nearby_target == _hq179_boat and _hq179_boat != null and _hq179_boat.is_deployed():
				_enter_vehicle_as_chauffeur(_hq179_boat)
				get_viewport().set_input_as_handled()
			elif _nearby_target == _hq179 and _hq179 != null:
				_enter_vehicle(_hq179, "helm")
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
	if GameState.title_screen_open and not GameState.cinematic_playing and _title_scenic_cam != null and is_instance_valid(_title_scenic_cam) and _title_scenic_cam.current:
		_title_cam_time += delta
		var sway_rad := sin(_title_cam_time * 0.24) * deg_to_rad(3.5)
		_title_scenic_cam.rotation = Vector3(_title_cam_base_pitch, _title_cam_base_yaw + sway_rad, 0.0)
	var cloud_dt := minf(delta, 0.05)
	var cloud_spd := 0.002 + 0.0095 * clampf(GameState.wind_strength, 0.0, 2.4)
	_cloud_uv_phase += GameState.wind_dir_xz * (cloud_dt * cloud_spd)
	_cloud_warp_phase = fposmod(_cloud_warp_phase + cloud_dt * cloud_spd, TAU * 100.0)
	_sync_atmosphere()
	_update_rain_particles()
	_update_storm_spindrift(delta)
	_far_cull_accum += delta
	if _far_cull_accum >= 0.35:
		_far_cull_accum = 0.0
		_sync_far_island_detail_culling()

	if _aircraft_observer_active:
		_tick_aircraft_observer(delta)
	if _sar_cam_active:
		_tick_sar_observer(delta)
	if _field_op_cam_active:
		_tick_field_op_observer(delta)

	if _logistics_beacon_active and _logistics_beacon_root != null and is_instance_valid(_logistics_beacon_root) and _logistics_beacon_root.visible:
		_logistics_beacon_pulse_t = fmod(_logistics_beacon_pulse_t + delta, TAU * 10.0)
		var b_wave: float = 0.5 + 0.5 * sin(_logistics_beacon_pulse_t * 3.2)
		if _logistics_beacon_mat_pillar != null:
			_logistics_beacon_mat_pillar.albedo_color.a = 0.16 + b_wave * 0.14
		if _logistics_beacon_mat_ring != null:
			_logistics_beacon_mat_ring.albedo_color.a = 0.64 + b_wave * 0.28

	if _hud != null and is_instance_valid(_hud):
		var sprinting_now: bool = false
		if not GameState.cinematic_playing and not GameState.title_screen_open and _active_aerial_mode.is_empty() and not _defense_live_cam_active and not _aircraft_observer_active and not _exercise_cam_active and not _sar_cam_active and not _field_op_cam_active and not is_any_minigame_active() and not _is_binoculars_open() and not _is_oil_scada_open():
			if _active_vehicle == null:
				if _player != null and is_instance_valid(_player):
					sprinting_now = _player.is_sprinting()
			elif _active_vehicle == _hq179 and _hq179 != null and is_instance_valid(_hq179):
				sprinting_now = _hq179.is_sprinting()
			elif _active_vehicle == _csb8002 and _csb8002 != null and is_instance_valid(_csb8002):
				sprinting_now = _csb8002.is_sprinting()
			elif _active_vehicle == _csb8005 and _csb8005 != null and is_instance_valid(_csb8005):
				sprinting_now = _csb8005.is_sprinting()
		_hud.set_sprint_visual_active(sprinting_now)

	if not GameState.cinematic_playing and _active_vehicle == null and _active_aerial_mode.is_empty() and not _defense_live_cam_active and not _aircraft_observer_active and not _exercise_cam_active and not _sar_cam_active and not _field_op_cam_active and not is_any_minigame_active() and not _is_binoculars_open() and not _is_oil_scada_open():
		_scan_timer += delta
		if _scan_timer >= PROXIMITY_SCAN_INTERVAL:
			_scan_timer = 0.0
			_scan_nearby_interactables()
	elif not GameState.cinematic_playing and _active_vehicle != null:
		# Keep player world position live while controlling ANY vehicle (except _helicopter, _csb8002 & _csb8005 which sync _player_ref onboard!)
		if _player != null and is_instance_valid(_player) and is_instance_valid(_active_vehicle) and _active_vehicle is Node3D and _active_vehicle != _helicopter and _active_vehicle != _csb8002 and _active_vehicle != _csb8005:
			_player.global_position = (_active_vehicle as Node3D).global_position
		# Keep player position & Chauffeur HUD telemetry live while Orderly / Coxswain drives Thủ Trưởng!
		if _is_active_vehicle_in_chauffeur_mode():
			_chauffeur_status_accum += delta
			if _chauffeur_status_accum >= 0.15:
				_chauffeur_status_accum = 0.0
				_hud.set_chauffeur_status(
					str(_active_vehicle.call("get_orderly_status_text")),
					int(_active_vehicle.call("get_active_destination_index"))
				)
				if _hud.has_method("set_chauffeur_hoist_visible"):
					var show_hoist := (
						(
							_active_vehicle == _csb_rhib_cano
							and _csb_rhib_cano != null
							and is_instance_valid(_csb_rhib_cano)
							and _csb_rhib_cano.can_hoist_now()
						)
						or (
							_active_vehicle == _csb8005_rhib
							and _csb8005_rhib != null
							and is_instance_valid(_csb8005_rhib)
							and _csb8005_rhib.can_hoist_now()
						)
						or (
							_active_vehicle == _hq179_boat
							and _hq179_boat != null
							and is_instance_valid(_hq179_boat)
							and _hq179_boat.can_hoist_now()
						)
					)
					_hud.call("set_chauffeur_hoist_visible", show_hoist)
		elif (_active_vehicle == _csb8002 or _active_vehicle == _csb8005) and _active_aerial_mode.is_empty():
			_rhib_hud_sync_accum += delta
			if _rhib_hud_sync_accum >= 0.22:
				_rhib_hud_sync_accum = 0.0
				_sync_csb8002_rhib_hud_state()

		# Check Personal Offshore Boat Rescue & Abyssal Shipwreck Discovery when sailing!
		var vpos := (_active_vehicle as Node3D).global_position if _active_vehicle is Node3D else _player.global_position
		if (_active_vehicle == _cq_boat or _active_vehicle == _ssn189 or _active_vehicle == _csb8002 or _active_vehicle == _csb_rhib_cano or _active_vehicle == _csb8005 or _active_vehicle == _csb8005_rhib or _active_vehicle == _hq179 or _active_vehicle == _hq179_boat) and IslandLifeEvents != null:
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

	if _tablet != null and is_instance_valid(_tablet) and _tablet.is_tablet_open():
		_tablet_pos_sync_accum += delta
		if _tablet_pos_sync_accum >= 0.10:
			_tablet_pos_sync_accum = 0.0
			_push_live_player_pos_to_tablet()


func _connect_ui_and_player() -> void:
	_hud.bind_world_refs(_player, _commander_jeep, _helicopter)
	if _kamaz_truck != null and is_instance_valid(_kamaz_truck) and _hud.has_method("bind_kamaz_ref"):
		_hud.call("bind_kamaz_ref", _kamaz_truck)
	if _hud.has_method("bind_submarine_ref"):
		_hud.bind_submarine_ref(_ssn189)
	_hud.set_camera_mode_label(_player.is_third_person)
	_tablet.bind_player(_player)
	if _tablet.has_method("bind_jeep"):
		_tablet.bind_jeep(_commander_jeep)
	if _kamaz_truck != null and is_instance_valid(_kamaz_truck) and _tablet.has_method("bind_kamaz"):
		_tablet.call("bind_kamaz", _kamaz_truck)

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
	if _hud.has_signal("chauffeur_hoist_pressed"):
		_hud.chauffeur_hoist_pressed.connect(_on_chauffeur_hoist_pressed)
	if _hud.has_signal("flycam_requested"):
		_hud.flycam_requested.connect(_deploy_commander_drone)
	if _hud.has_signal("binoculars_requested") and not _hud.is_connected("binoculars_requested", _toggle_binoculars):
		_hud.connect("binoculars_requested", _toggle_binoculars)
	if _hud.has_signal("sprint_toggled") and not _hud.is_connected("sprint_toggled", _on_hud_sprint_toggled):
		_hud.connect("sprint_toggled", _on_hud_sprint_toggled)
	if _hud.has_signal("return_to_kilo_exterior_pressed"):
		_hud.return_to_kilo_exterior_pressed.connect(_return_to_kilo636_exterior)
	if _hud.has_signal("family_affection_requested") and not _hud.is_connected("family_affection_requested", _on_family_affection_requested):
		_hud.connect("family_affection_requested", _on_family_affection_requested)
	if _hud.has_signal("pet_dog_action_requested") and not _hud.is_connected("pet_dog_action_requested", _on_pet_dog_action_requested):
		_hud.connect("pet_dog_action_requested", _on_pet_dog_action_requested)
	if _hud.has_signal("sleep_scene_requested") and not _hud.is_connected("sleep_scene_requested", _on_sleep_scene_requested):
		_hud.connect("sleep_scene_requested", _on_sleep_scene_requested)
	if _hud.has_signal("modal_closed") and not _hud.is_connected("modal_closed", _on_hud_modal_closed):
		_hud.connect("modal_closed", _on_hud_modal_closed)
	if _hud.has_signal("meeting_debate_focus_changed") and not _hud.is_connected("meeting_debate_focus_changed", _on_hud_meeting_debate_focus_changed):
		_hud.connect("meeting_debate_focus_changed", _on_hud_meeting_debate_focus_changed)
	if _hud.has_signal("field_camera_requested") and not _hud.is_connected("field_camera_requested", enter_field_op_camera):
		_hud.connect("field_camera_requested", enter_field_op_camera)
	if _hud.has_signal("week_skip_requested") and not _hud.is_connected("week_skip_requested", _on_week_skip_requested):
		_hud.connect("week_skip_requested", _on_week_skip_requested)
	if _hud.has_signal("family_outing_toggled") and not _hud.is_connected("family_outing_toggled", _on_family_outing_toggled):
		_hud.connect("family_outing_toggled", _on_family_outing_toggled)
	if _hud.has_signal("open_tablet_tab_requested") and not _hud.is_connected("open_tablet_tab_requested", _open_tablet_tab_mode):
		_hud.connect("open_tablet_tab_requested", _open_tablet_tab_mode)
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
			_hud.show_toast("Kilo 636 HQ-182 đặt mục tiêu độ sâu: -%.0fm!" % d, 3.2, "", "player")
	)
	_sub_hud.handover_to_xo_pressed.connect(_on_sub_handover_to_xo)
	_sub_hud.open_nautical_chart_pressed.connect(func() -> void: _open_tablet_tab(0))
	_sub_hud.exit_submarine_pressed.connect(_exit_active_vehicle)
	if _sub_hud.has_signal("enter_interior_walk_pressed"):
		_sub_hud.enter_interior_walk_pressed.connect(_enter_kilo636_interior_walk)
	if _ssn189 != null and _ssn189.has_signal("interior_walk_requested") and not _ssn189.interior_walk_requested.is_connected(_enter_kilo636_interior_walk):
		_ssn189.interior_walk_requested.connect(_enter_kilo636_interior_walk)

	# CSB8002HUD shared signals (dynamically bound via set_hud() to active CSB 8002 OR CSB 8005!)
	if _csb8002_hud != null:
		if _csb8002_hud.has_method("set_exploration_hud"):
			_csb8002_hud.set_exploration_hud(_hud)
		if not _csb8002_hud.tablet_requested.is_connected(_open_tablet_tab):
			_csb8002_hud.tablet_requested.connect(_open_tablet_tab)
		if not _csb8002_hud.photo_mode_requested.is_connected(_hud.open_photo_mode):
			_csb8002_hud.photo_mode_requested.connect(_hud.open_photo_mode)
		if _csb8002_hud.has_signal("binoculars_requested") and not _csb8002_hud.is_connected("binoculars_requested", _toggle_binoculars):
			_csb8002_hud.connect("binoculars_requested", _toggle_binoculars)
		if not _csb8002_hud.exit_vessel_pressed.is_connected(_exit_active_vehicle):
			_csb8002_hud.exit_vessel_pressed.connect(_exit_active_vehicle)
		if _csb8002_hud.has_signal("deploy_drone_requested") and not _csb8002_hud.deploy_drone_requested.is_connected(_deploy_commander_drone):
			_csb8002_hud.deploy_drone_requested.connect(_deploy_commander_drone)
		if _csb8002_hud.has_signal("davit_toggle_requested") and not _csb8002_hud.davit_toggle_requested.is_connected(_on_csb_davit_toggle_requested):
			_csb8002_hud.davit_toggle_requested.connect(_on_csb_davit_toggle_requested)
		if _csb8002_hud.has_signal("onboard_crew_talk_requested") and not _csb8002_hud.is_connected("onboard_crew_talk_requested", _on_csb8005_crew_talk_requested):
			_csb8002_hud.connect("onboard_crew_talk_requested", _on_csb8005_crew_talk_requested)
	if _csb8002 != null:
		_csb8002.set_hud(null)
		if _csb8002.has_signal("walk_mode_changed") and not _csb8002.walk_mode_changed.is_connected(_on_csb8002_walk_mode_changed):
			_csb8002.walk_mode_changed.connect(_on_csb8002_walk_mode_changed)
		if _csb8002.has_signal("gps_pin_needed") and not _csb8002.gps_pin_needed.is_connected(_on_marine_gps_pin_needed):
			_csb8002.gps_pin_needed.connect(_on_marine_gps_pin_needed)
		if _csb8002.has_signal("port_davit_panel_requested") and not _csb8002.port_davit_panel_requested.is_connected(_on_csb_davit_toggle_requested):
			_csb8002.port_davit_panel_requested.connect(_on_csb_davit_toggle_requested)
	if _csb8005 != null and is_instance_valid(_csb8005):
		_csb8005.set_hud(null)
		if not _csb8005.walk_mode_changed.is_connected(_on_csb8002_walk_mode_changed):
			_csb8005.walk_mode_changed.connect(_on_csb8002_walk_mode_changed)
		if not _csb8005.gps_pin_needed.is_connected(_on_marine_gps_pin_needed):
			_csb8005.gps_pin_needed.connect(_on_marine_gps_pin_needed)
		if not _csb8005.port_davit_panel_requested.is_connected(_on_csb_davit_toggle_requested):
			_csb8005.port_davit_panel_requested.connect(_on_csb_davit_toggle_requested)
		if _csb8005.has_signal("nautical_chart_requested") and not _csb8005.is_connected("nautical_chart_requested", _on_csb8005_nautical_chart_requested):
			_csb8005.connect("nautical_chart_requested", _on_csb8005_nautical_chart_requested)

	if _csb_rhib_cano != null and is_instance_valid(_csb_rhib_cano):
		if _csb_rhib_cano.has_signal("gps_pin_needed") and not _csb_rhib_cano.gps_pin_needed.is_connected(_on_marine_gps_pin_needed):
			_csb_rhib_cano.gps_pin_needed.connect(_on_marine_gps_pin_needed)
		if _csb_rhib_cano.has_signal("hoist_requested") and not _csb_rhib_cano.hoist_requested.is_connected(_on_rhib_hoist_requested):
			_csb_rhib_cano.hoist_requested.connect(_on_rhib_hoist_requested)
		if _csb_rhib_cano.has_signal("davit_state_changed") and not _csb_rhib_cano.davit_state_changed.is_connected(_on_rhib_davit_state_changed):
			_csb_rhib_cano.davit_state_changed.connect(_on_rhib_davit_state_changed)
	if _csb8005_rhib != null and is_instance_valid(_csb8005_rhib):
		if _csb8005_rhib.has_signal("gps_pin_needed") and not _csb8005_rhib.gps_pin_needed.is_connected(_on_marine_gps_pin_needed):
			_csb8005_rhib.gps_pin_needed.connect(_on_marine_gps_pin_needed)
		if _csb8005_rhib.has_signal("hoist_requested") and not _csb8005_rhib.hoist_requested.is_connected(_on_csb8005_rhib_hoist_requested):
			_csb8005_rhib.hoist_requested.connect(_on_csb8005_rhib_hoist_requested)
		if _csb8005_rhib.has_signal("davit_state_changed") and not _csb8005_rhib.davit_state_changed.is_connected(_on_rhib_davit_state_changed):
			_csb8005_rhib.davit_state_changed.connect(_on_rhib_davit_state_changed)

	# HQ179HUD & Flagship HQ-179 Dinh Tien Hoang signals
	if _hq179_hud != null and is_instance_valid(_hq179_hud):
		if _hq179_hud.has_method("set_exploration_hud"):
			_hq179_hud.set_exploration_hud(_hud)
		if not _hq179_hud.exit_vessel_pressed.is_connected(_exit_active_vehicle):
			_hq179_hud.exit_vessel_pressed.connect(_exit_active_vehicle)
		if not _hq179_hud.enter_interior_pressed.is_connected(_on_hq179_enter_interior_requested):
			_hq179_hud.enter_interior_pressed.connect(_on_hq179_enter_interior_requested)
		if not _hq179_hud.tablet_requested.is_connected(_open_tablet_tab):
			_hq179_hud.tablet_requested.connect(_open_tablet_tab)
		if not _hq179_hud.photo_mode_requested.is_connected(_hud.open_photo_mode):
			_hq179_hud.photo_mode_requested.connect(_hud.open_photo_mode)
		if _hq179_hud.has_signal("binoculars_requested") and not _hq179_hud.is_connected("binoculars_requested", _toggle_binoculars):
			_hq179_hud.connect("binoculars_requested", _toggle_binoculars)
		if not _hq179_hud.gps_pin_requested.is_connected(_on_marine_gps_pin_needed):
			_hq179_hud.gps_pin_requested.connect(_on_marine_gps_pin_needed)
		if _hq179_hud.has_signal("deploy_drone_requested") and not _hq179_hud.deploy_drone_requested.is_connected(_deploy_commander_drone):
			_hq179_hud.deploy_drone_requested.connect(_deploy_commander_drone)
	if _hq179 != null and is_instance_valid(_hq179):
		if not _hq179.enter_interior_requested.is_connected(_on_hq179_enter_interior_requested):
			_hq179.enter_interior_requested.connect(_on_hq179_enter_interior_requested)
		if _hq179.has_signal("walk_mode_changed") and not _hq179.walk_mode_changed.is_connected(_on_hq179_walk_mode_changed):
			_hq179.walk_mode_changed.connect(_on_hq179_walk_mode_changed)
		if _hq179.has_signal("disembark_requested") and not _hq179.is_connected("disembark_requested", _exit_active_vehicle):
			_hq179.connect("disembark_requested", _exit_active_vehicle)
		if _hq179.has_signal("gps_pin_needed") and not _hq179.is_connected("gps_pin_needed", _on_marine_gps_pin_needed):
			_hq179.connect("gps_pin_needed", _on_marine_gps_pin_needed)
		if _hq179.has_signal("room_modal_requested") and not _hq179.is_connected("room_modal_requested", _on_hq179_room_modal_requested):
			_hq179.connect("room_modal_requested", _on_hq179_room_modal_requested)
	if _hq179_boat != null and is_instance_valid(_hq179_boat):
		if _hq179_boat.has_signal("gps_pin_needed") and not _hq179_boat.gps_pin_needed.is_connected(_on_marine_gps_pin_needed):
			_hq179_boat.gps_pin_needed.connect(_on_marine_gps_pin_needed)
		if _hq179_boat.has_signal("hoist_requested") and not _hq179_boat.hoist_requested.is_connected(_on_hq179_boat_hoist_requested):
			_hq179_boat.hoist_requested.connect(_on_hq179_boat_hoist_requested)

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
		if _uav_hud.has_signal("tag_target_requested") and not _uav_hud.tag_target_requested.is_connected(_on_uav_tag_target_requested):
			_uav_hud.tag_target_requested.connect(_on_uav_tag_target_requested)
		if not _uav_hud.exit_uav_pressed.is_connected(_on_uav_exit_pressed):
			_uav_hud.exit_uav_pressed.connect(_on_uav_exit_pressed)

	# V6.0.2 Wave 3: Direct-Drag Joystick Customizer Overlay (layer = 48, shared by Main Menu & Tablet Tab 6)
	if _joystick_customizer == null:
		_joystick_customizer = JoystickCustomizerOverlay.new()
		_joystick_customizer.name = "JoystickCustomizerOverlay"
		add_child(_joystick_customizer)
		_joystick_customizer.customizer_closed.connect(_on_joystick_customizer_closed)

	# V6.2.2 Wave 3: Aircraft Observer Camera & Safe-Area Overlay Bar (C-295M 8901 & C-295 AEW&C 8904)
	_setup_aircraft_observer_mode()
	# V7.4.0 Wave 6: Live-Fire Exercise Observer Camera Safe-Area Overlay Bar (layer = 38, zero emojis)
	_setup_exercise_cam_hud()
	# V15.0.0: 360-Deg Field Observer Camera for 12 Physical 3D Operations (layer = 38, zero emojis)
	_setup_field_op_observer_mode()

	# Register all sibling HUD layers on ExplorationHUD for bulletproof iOS real multi-touch hit-testing!
	if _hud != null and _hud.has_method("register_sibling_hud"):
		_hud.register_sibling_hud(_vehicle_hud)
		_hud.register_sibling_hud(_sub_hud)
		_hud.register_sibling_hud(_csb8002_hud)
		if _hq179_hud != null:
			_hud.register_sibling_hud(_hq179_hud)
		if _hq179 != null and is_instance_valid(_hq179) and _hq179.has_method("get_deck_walk_prompt_layer"):
			var hq_prompt_layer: CanvasLayer = _hq179.call("get_deck_walk_prompt_layer") as CanvasLayer
			if hq_prompt_layer != null:
				_hud.register_sibling_hud(hq_prompt_layer)
		if _uav_hud != null:
			_hud.register_sibling_hud(_uav_hud)
		if _defense_hud != null:
			_hud.register_sibling_hud(_defense_hud)
		if _observer_hud_layer != null:
			_hud.register_sibling_hud(_observer_hud_layer)
		if _exercise_cam_hud_layer != null:
			_hud.register_sibling_hud(_exercise_cam_hud_layer)
		if _field_op_hud_layer != null:
			_hud.register_sibling_hud(_field_op_hud_layer)
		_hud.register_sibling_hud(_perf_analog_hud)
		if _joystick_customizer != null:
			_hud.register_sibling_hud(_joystick_customizer)
		if _hq_cctv_overlay != null:
			_hud.register_sibling_hud(_hq_cctv_overlay)
		if _oil_scada_overlay != null:
			_hud.register_sibling_hud(_oil_scada_overlay)
		if _binoculars_overlay != null:
			_hud.register_sibling_hud(_binoculars_overlay)

	# CommanderTablet signals
	_tablet.tablet_closed.connect(_on_tablet_closed)
	_tablet.tablet_toggle_requested.connect(_open_tablet_tab)
	_tablet.fast_travel_requested.connect(_on_fast_travel_requested)
	_tablet.save_requested.connect(_on_save_requested)
	_tablet.load_requested.connect(_on_load_requested)
	_tablet.outfit_modal_requested.connect(_on_outfit_modal_requested)
	if _tablet.has_signal("direct_command_kilo636_requested"):
		_tablet.direct_command_kilo636_requested.connect(_command_direct_kilo636)
	if _tablet.has_signal("board_ship_bridge_requested") and not _tablet.board_ship_bridge_requested.is_connected(_command_direct_board_ship):
		_tablet.board_ship_bridge_requested.connect(_command_direct_board_ship)
	if _tablet.has_signal("exercise_camera_toggle_requested") and not _tablet.exercise_camera_toggle_requested.is_connected(_on_tablet_exercise_camera_toggle_requested):
		_tablet.exercise_camera_toggle_requested.connect(_on_tablet_exercise_camera_toggle_requested)
	if _tablet.has_signal("flycam_requested"):
		_tablet.flycam_requested.connect(_deploy_commander_drone)
	if _tablet.has_signal("aircraft_observer_requested") and not _tablet.aircraft_observer_requested.is_connected(_enter_aircraft_observer_mode):
		_tablet.aircraft_observer_requested.connect(_enter_aircraft_observer_mode)
	if _tablet.has_signal("joystick_customizer_requested"):
		_tablet.joystick_customizer_requested.connect(func() -> void: _open_joystick_customizer("tablet"))
	if _tablet.has_signal("return_to_main_menu_requested"):
		_tablet.return_to_main_menu_requested.connect(_return_to_main_menu)
	if _tablet.has_signal("play_cinematic_intro_requested") and not _tablet.play_cinematic_intro_requested.is_connected(_on_tablet_play_cinematic_intro):
		_tablet.play_cinematic_intro_requested.connect(_on_tablet_play_cinematic_intro)
	if _tablet.has_signal("oil_scada_requested") and not _tablet.is_connected("oil_scada_requested", _on_tablet_oil_scada_requested):
		_tablet.connect("oil_scada_requested", _on_tablet_oil_scada_requested)
	if _tablet.has_signal("sail_to_gps_requested") and not _tablet.is_connected("sail_to_gps_requested", _on_tablet_sail_to_gps_requested):
		_tablet.connect("sail_to_gps_requested", _on_tablet_sail_to_gps_requested)
	if _tablet.has_signal("ship_action_requested") and not _tablet.is_connected("ship_action_requested", _on_tablet_ship_action_requested):
		_tablet.connect("ship_action_requested", _on_tablet_ship_action_requested)
	if _tablet.has_signal("sar_camera_requested") and not _tablet.is_connected("sar_camera_requested", _enter_sar_observer_mode):
		_tablet.connect("sar_camera_requested", _enter_sar_observer_mode)
	if _tablet.has_signal("sar_self_pilot_requested") and not _tablet.is_connected("sar_self_pilot_requested", _on_tablet_sar_self_pilot_requested):
		_tablet.connect("sar_self_pilot_requested", _on_tablet_sar_self_pilot_requested)
	if _tablet.has_signal("field_camera_requested") and not _tablet.is_connected("field_camera_requested", enter_field_op_camera):
		_tablet.connect("field_camera_requested", enter_field_op_camera)
	if _tablet.has_signal("week_skip_requested") and not _tablet.is_connected("week_skip_requested", _on_week_skip_requested):
		_tablet.connect("week_skip_requested", _on_week_skip_requested)
	if _tablet.has_signal("family_outing_toggled") and not _tablet.is_connected("family_outing_toggled", _on_family_outing_toggled):
		_tablet.connect("family_outing_toggled", _on_family_outing_toggled)
	if _tablet.has_signal("open_journal_requested") and not _tablet.is_connected("open_journal_requested", _on_tablet_open_journal_requested):
		_tablet.connect("open_journal_requested", _on_tablet_open_journal_requested)


func _connect_world_announcements() -> void:
	if _commander_jeep != null:
		_commander_jeep.horn_honked.connect(func(_p: Vector3, _r: float) -> void:
			if AudioManager != null:
				AudioManager.play_jeep_horn()
			if IslandLifeEvents != null:
				IslandLifeEvents.unlock_diary("d04")
			_hud.show_toast("[CÔNG VỤ] Xe Chỉ Huy UAZ-469: Bíp còi hiệu lệnh (quân dân <15m nghiêm chào)!", 3.2, "", "player")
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
		if _commander_jeep.has_signal("jeep_recovered") and not _commander_jeep.jeep_recovered.is_connected(_on_commander_jeep_recovered):
			_commander_jeep.jeep_recovered.connect(_on_commander_jeep_recovered)
	if _kamaz_truck != null and is_instance_valid(_kamaz_truck):
		if _kamaz_truck.has_signal("horn_honked") and not _kamaz_truck.is_connected("horn_honked", _on_kamaz_horn_honked):
			_kamaz_truck.connect("horn_honked", _on_kamaz_horn_honked)
		if _kamaz_truck.has_signal("truck_recovered") and not _kamaz_truck.is_connected("truck_recovered", _on_kamaz_truck_recovered):
			_kamaz_truck.connect("truck_recovered", _on_kamaz_truck_recovered)
		if _kamaz_truck.has_signal("cargo_op_requested") and not _kamaz_truck.is_connected("cargo_op_requested", _on_kamaz_cargo_op_requested):
			_kamaz_truck.connect("cargo_op_requested", _on_kamaz_cargo_op_requested)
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
			if msg.contains("đã cập Cảng Đất Liền") and _meeting_mgr != null and is_instance_valid(_meeting_mgr) and _meeting_mgr.has_method("trigger_delegation_arrival"):
				if GameState != null and not GameState.title_screen_open and not GameState.cinematic_playing and GameState.time_of_day >= 7.0 and GameState.time_of_day <= 16.5:
					_meeting_mgr.call("trigger_delegation_arrival", "Tàu HQ-571")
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
	if _csb8005 != null and is_instance_valid(_csb8005):
		if not _csb8005.vessel_announcement.is_connected(_hud.show_toast):
			_csb8005.vessel_announcement.connect(_hud.show_toast)
		if not _csb8005.disembark_requested.is_connected(_exit_active_vehicle):
			_csb8005.disembark_requested.connect(_exit_active_vehicle)
	if _csb8005_rhib != null and is_instance_valid(_csb8005_rhib):
		if not _csb8005_rhib.rhib_announcement.is_connected(_hud.show_toast):
			_csb8005_rhib.rhib_announcement.connect(_hud.show_toast)
		if not _csb8005_rhib.chauffeur_arrived.is_connected(_on_csb8005_rhib_chauffeur_arrived):
			_csb8005_rhib.chauffeur_arrived.connect(_on_csb8005_rhib_chauffeur_arrived)
	if _hq179 != null and is_instance_valid(_hq179):
		if not _hq179.announcement_requested.is_connected(_hud.show_toast):
			_hq179.announcement_requested.connect(_hud.show_toast)
		var ka27_ann: Node3D = _hq179.get_ka27_heli()
		if ka27_ann != null and is_instance_valid(ka27_ann) and ka27_ann.has_signal("heli_announcement") and not ka27_ann.is_connected("heli_announcement", _hud.show_toast):
			ka27_ann.connect("heli_announcement", _hud.show_toast)
	if _hq179_boat != null and is_instance_valid(_hq179_boat):
		if not _hq179_boat.boat_announcement.is_connected(_hud.show_toast):
			_hq179_boat.boat_announcement.connect(_hud.show_toast)
		if not _hq179_boat.chauffeur_arrived.is_connected(_on_hq179_boat_chauffeur_arrived):
			_hq179_boat.chauffeur_arrived.connect(_on_hq179_boat_chauffeur_arrived)
	if _marine_base != null:
		_marine_base.combat_alert_changed.connect(_on_combat_alert_changed)
	if _helicopter != null:
		_helicopter.flight_announcement.connect(_hud.show_toast)
		_helicopter.flight_completed.connect(_on_heli_flight_completed)
		if _helicopter.has_signal("action_buttons_changed") and not _helicopter.is_connected("action_buttons_changed", _on_heli_action_buttons_changed):
			_helicopter.connect("action_buttons_changed", _on_heli_action_buttons_changed)
	if _dk1_resupply_heli != null:
		_dk1_resupply_heli.radio_announced.connect(func(msg: String) -> void:
			if _hud != null:
				_hud.show_toast(msg, 5.2)
		)
	if _atc_controller != null:
		_atc_controller.atc_clearance_issued.connect(_on_atc_clearance_issued)
	if _c295_transport != null:
		if not _c295_transport.radio_announced.is_connected(_on_c295_radio_announced):
			_c295_transport.radio_announced.connect(_on_c295_radio_announced)
		if _c295_transport.has_signal("cargo_delivered") and not _c295_transport.cargo_delivered.is_connected(_on_c295_cargo_delivered):
			_c295_transport.cargo_delivered.connect(_on_c295_cargo_delivered)
	if _c295_aewc != null and not _c295_aewc.radio_announced.is_connected(_on_c295_radio_announced):
		_c295_aewc.radio_announced.connect(_on_c295_radio_announced)
	if _su30_squadron != null and is_instance_valid(_su30_squadron):
		if _su30_squadron.has_signal("radio_announced") and not _su30_squadron.is_connected("radio_announced", _on_su30_radio_announced):
			_su30_squadron.connect("radio_announced", _on_su30_radio_announced)
	if _patrol_mgr != null and is_instance_valid(_patrol_mgr):
		if _patrol_mgr.has_signal("mission_announced") and not _patrol_mgr.is_connected("mission_announced", _on_patrol_mission_announced):
			_patrol_mgr.connect("mission_announced", _on_patrol_mission_announced)
	if _c4isr_network != null and is_instance_valid(_c4isr_network):
		if not _c4isr_network.hq_intel_received.is_connected(_on_c4isr_hq_intel_received):
			_c4isr_network.hq_intel_received.connect(_on_c4isr_hq_intel_received)
		if not _c4isr_network.c4isr_announced.is_connected(_on_c4isr_announced):
			_c4isr_network.c4isr_announced.connect(_on_c4isr_announced)
	if _fleet_cmd_mgr != null and is_instance_valid(_fleet_cmd_mgr):
		if not _fleet_cmd_mgr.fleet_announcement.is_connected(_on_fleet_command_announced):
			_fleet_cmd_mgr.fleet_announcement.connect(_on_fleet_command_announced)
	if _exercise_director != null and is_instance_valid(_exercise_director):
		if not _exercise_director.exercise_announced.is_connected(_on_exercise_announced):
			_exercise_director.exercise_announced.connect(_on_exercise_announced)
		if not _exercise_director.exercise_camera_changed.is_connected(_on_exercise_camera_changed):
			_exercise_director.exercise_camera_changed.connect(_on_exercise_camera_changed)
		if not _exercise_director.bda_updated.is_connected(_on_exercise_bda_updated):
			_exercise_director.bda_updated.connect(_on_exercise_bda_updated)


func _on_fleet_command_announced(msg: String) -> void:
	if _suppress_exercise_toasts or _hud == null or GameState.title_screen_open or GameState.cinematic_playing or msg.is_empty():
		return
	_hud.show_toast(msg, 4.8, "anchor")


func _on_exercise_announced(msg: String) -> void:
	if _suppress_exercise_toasts or _hud == null or GameState.title_screen_open or GameState.cinematic_playing or msg.is_empty():
		return
	_hud.show_toast(msg, 5.2, "missile")


func _on_c4isr_hq_intel_received(packet: Dictionary) -> void:
	if _hud == null or GameState.title_screen_open or GameState.cinematic_playing:
		return
	if bool(packet.get("silent_toast", false)):
		return
	var in_hq := InteriorManager != null and InteriorManager.is_inside_interior and InteriorManager.current_building_id == "hq_command"
	var in_bunker := InteriorManager != null and InteriorManager.is_inside_interior and InteriorManager.current_building_id == "aewc_bunker"
	if in_hq:
		var pkt_id := str(packet.get("packet_id", "PKT"))
		var sum := str(packet.get("summary_vi", ""))
		var auto_tag := " (Hầm P5 tự động chuyển tiếp)" if bool(packet.get("auto_relayed", false)) else ""
		_hud.show_toast("[LINK-T HẦM P5 -> HQ: ĐÃ NHẬN %s]%s %s — Tới Bàn Tác Chiến [E] để phê duyệt!" % [pkt_id, auto_tag, sum], 6.0, "radar", "urgent_alert")
	elif not in_bunker and not (InteriorManager != null and InteriorManager.is_inside_interior) and _active_aerial_mode != "uav":
		var pkt_id2 := str(packet.get("packet_id", "PKT"))
		_hud.show_toast("[LINK-T C4ISR] Hầm P5 đã chuyển gói tin %s về Sở Chỉ Huy (%s)!" % [pkt_id2, str(packet.get("callsign", ""))], 4.8, "radar", "urgent_alert")


func _on_c4isr_announced(msg: String) -> void:
	if _hud == null or GameState.title_screen_open or GameState.cinematic_playing or msg.is_empty():
		return
	var is_urgent := (
		msg.contains("Phát hiện")
		or msg.contains("CẢNH BÁO")
		or msg.contains("ADIZ")
		or msg.contains("BÁO ĐỘNG")
		or msg.contains("chưa khai báo IFF")
		or msg.contains("vỏ sắt lạ")
	)
	_hud.show_toast(msg, 5.4, "radar", "urgent_alert" if is_urgent else "system")


func _on_c295_cargo_delivered(is_medevac: bool) -> void:
	if IslandLifeEvents != null and IslandLifeEvents.has_method("notify_c295_cargo_delivered"):
		var completed_civic := bool(IslandLifeEvents.call("notify_c295_cargo_delivered", is_medevac))
		if completed_civic:
			# Zero double-toast: primary civic completion toast already emitted by IslandLifeEvents
			_suppress_c295_radio_frame = Engine.get_process_frames()
	if not is_medevac and _meeting_mgr != null and is_instance_valid(_meeting_mgr) and _meeting_mgr.has_method("trigger_delegation_arrival"):
		if GameState != null and not GameState.title_screen_open and not GameState.cinematic_playing and GameState.time_of_day >= 7.0 and GameState.time_of_day <= 16.5:
			_meeting_mgr.call("trigger_delegation_arrival", "Chuyên cơ C-295M 8901")


func _on_medevac_dispatch_requested(_source_room: String) -> void:
	if _c295_transport != null and is_instance_valid(_c295_transport):
		if _c295_transport.has_method("dispatch_medevac_flight"):
			_c295_transport.call("dispatch_medevac_flight", false)
		elif _c295_transport.has_method("dispatch_supply_flight"):
			_c295_transport.call("dispatch_supply_flight", true, false)


func _on_c295_radio_announced(msg: String) -> void:
	if _suppress_c295_radio_frame == Engine.get_process_frames() or GameState.cinematic_playing:
		return
	if _hud != null and not msg.is_empty():
		_hud.show_toast(msg, 5.2, "plane")


func _on_su30_radio_announced(msg: String) -> void:
	if _hud == null or GameState.title_screen_open or GameState.cinematic_playing or msg.is_empty():
		return
	_hud.show_toast(msg, 5.2, "fighter")


func _on_patrol_mission_announced(msg: String) -> void:
	if _hud == null or GameState.title_screen_open or GameState.cinematic_playing or msg.is_empty():
		return
	_hud.show_toast(msg, 5.2, "patrol")


func _on_atc_clearance_issued(msg: String) -> void:
	if _hud == null or GameState.title_screen_open or GameState.cinematic_playing:
		return
	# Always show toast if Commander is using the ATC modal; otherwise show concise ATC radio callouts
	# only when outdoors near the airfield/island (avoids radio spam when submerged or inside distant rooms).
	if _hud.is_modal_open():
		_hud.show_toast(msg, 4.6, "radar", "player")
		return
	if InteriorManager != null and InteriorManager.is_inside_interior and not InteriorManager.is_external_uav_pilot_view_active():
		return
	var cam := get_viewport().get_camera_3d()
	var listen_pos := cam.global_position if cam != null else (_player.global_position if _player != null else Vector3.ZERO)
	if listen_pos.distance_squared_to(Vector3(0.0, 2.6, -300.0)) <= 480.0 * 480.0:
		_hud.show_toast(msg, 4.4, "radar")


func _open_tablet_tab(tab_idx: int) -> void:
	if (
		GameState.title_screen_open
		or GameState.cinematic_playing
		or InteriorManager.is_transitioning
		or is_any_minigame_active()
		or not _active_aerial_mode.is_empty()
		or _defense_live_cam_active
		or _is_hq_cctv_open()
		or _is_oil_scada_open()
		or _is_family_scene_playing()
	):
		return
	if _joystick_customizer != null and is_instance_valid(_joystick_customizer) and _joystick_customizer.is_customizer_open():
		return
	if _defense_hud != null and (_defense_hud.is_console_open() or _defense_hud.is_live_cam_open()):
		return
	if _sit_chill != null and _sit_chill.is_sitting():
		_sit_chill.stand_up(true)
	_stop_any_active_minigame()
	if _aircraft_observer_active:
		_exit_aircraft_observer_mode(true)
	if _sar_cam_active:
		_exit_sar_observer_mode(true)
	if _field_op_cam_active:
		exit_field_op_camera(true)
	if _exercise_cam_active and _exercise_director != null and is_instance_valid(_exercise_director):
		_exercise_director.set_exercise_camera_active(false)
	_close_hq179_cic_live_cam_if_active()
	_close_binoculars_if_open()
	if _hud.is_photo_mode_open():
		_hud.close_photo_mode()
	_hud.close_npc_dialogue()
	if _hud.has_method("close_pet_dog_menu"):
		_hud.call("close_pet_dog_menu")
	_hud.close_modal()
	var was_already_open: bool = (_tablet != null and _tablet.is_tablet_open())
	if was_already_open and int(_tablet.get("_active_tab")) == tab_idx:
		_push_live_player_pos_to_tablet()
		return
	if not was_already_open:
		_tablet_saved_hq179_hud = (_hq179_hud != null and is_instance_valid(_hq179_hud) and _hq179_hud.visible)
		_tablet_saved_hq179_deck_prompt = false
		if _hq179 != null and is_instance_valid(_hq179) and _hq179.has_method("get_deck_walk_prompt_layer"):
			var hq_prompt_layer: CanvasLayer = _hq179.call("get_deck_walk_prompt_layer") as CanvasLayer
			if hq_prompt_layer != null and is_instance_valid(hq_prompt_layer):
				_tablet_saved_hq179_deck_prompt = hq_prompt_layer.visible
	if _hq179 != null and is_instance_valid(_hq179) and _hq179.has_method("get_deck_walk_prompt_layer"):
		var hq_prompt_hide: CanvasLayer = _hq179.call("get_deck_walk_prompt_layer") as CanvasLayer
		if hq_prompt_hide != null and is_instance_valid(hq_prompt_hide):
			hq_prompt_hide.visible = false
	if _vehicle_hud != null and is_instance_valid(_vehicle_hud):
		_vehicle_hud.visible = false
	if _sub_hud != null and is_instance_valid(_sub_hud):
		_sub_hud.visible = false
	if _csb8002_hud != null and is_instance_valid(_csb8002_hud):
		_csb8002_hud.visible = false
	if _hq179_hud != null and is_instance_valid(_hq179_hud):
		_hq179_hud.visible = false
	_hud.set_tablet_open(true)
	_tablet_pos_sync_accum = 0.0
	_push_live_player_pos_to_tablet()
	_tablet.open_tablet(tab_idx)
	_push_live_player_pos_to_tablet()
	if _hq179 != null and is_instance_valid(_hq179) and _hq179.has_method("_update_deck_walk_prompt_ui"):
		_hq179.call("_update_deck_walk_prompt_ui")
	_set_tablet_background_cull(true)


func _open_tablet_tab_mode(tab_idx: int, sub_mode: String = "") -> void:
	_open_tablet_tab(tab_idx)
	if _tablet != null and is_instance_valid(_tablet) and _tablet.is_tablet_open() and _tablet.has_method("open_to_tab_mode"):
		_tablet.call("open_to_tab_mode", tab_idx, sub_mode)


func _on_tablet_closed() -> void:
	var was_hq179_hud: bool = _tablet_saved_hq179_hud
	var was_hq179_prompt: bool = _tablet_saved_hq179_deck_prompt
	_tablet_saved_hq179_hud = false
	_tablet_saved_hq179_deck_prompt = false
	_set_tablet_background_cull(false)
	_hud.set_tablet_open(false)
	var blocked_by_mode: bool = (
		GameState.title_screen_open
		or GameState.cinematic_playing
		or InteriorManager.is_inside_interior
		or (_hud != null and _hud.is_photo_mode_open())
		or not _active_aerial_mode.is_empty()
		or _aircraft_observer_active
		or _exercise_cam_active
		or _sar_cam_active
		or _field_op_cam_active
		or _defense_live_cam_active
	)
	if not blocked_by_mode and _active_vehicle != null and is_instance_valid(_active_vehicle):
		if _active_vehicle == _ssn189:
			if _sub_hud != null and is_instance_valid(_sub_hud):
				_sub_hud.visible = true
		elif _active_vehicle == _csb8002 or _active_vehicle == _csb8005:
			if _csb8002_hud != null and is_instance_valid(_csb8002_hud):
				_csb8002_hud.visible = true
		elif _active_vehicle == _hq179:
			if _hq179_hud != null and is_instance_valid(_hq179_hud):
				_hq179_hud.visible = true
			if _hq179 != null and is_instance_valid(_hq179):
				if _hq179.has_method("_update_deck_walk_prompt_ui"):
					_hq179.call("_update_deck_walk_prompt_ui")
				if was_hq179_prompt and _hq179.has_method("is_deck_walking") and bool(_hq179.call("is_deck_walking")) and _hq179.has_method("get_deck_walk_prompt_layer"):
					var hq_prompt_layer: CanvasLayer = _hq179.call("get_deck_walk_prompt_layer") as CanvasLayer
					var p_txt: String = String(_hq179.call("get_deck_walk_prompt")) if _hq179.has_method("get_deck_walk_prompt") else ""
					if hq_prompt_layer != null and is_instance_valid(hq_prompt_layer) and not p_txt.is_empty():
						hq_prompt_layer.visible = true
		elif _is_active_vehicle_in_chauffeur_mode():
			if _vehicle_hud != null and is_instance_valid(_vehicle_hud):
				_vehicle_hud.visible = false
		else:
			if _vehicle_hud != null and is_instance_valid(_vehicle_hud):
				_vehicle_hud.visible = true
	elif was_hq179_hud and _hq179_hud != null and is_instance_valid(_hq179_hud):
		_hq179_hud.visible = false


func _set_tablet_background_cull(active: bool) -> void:
	if active == _tablet_3d_culled:
		return
	_tablet_3d_culled = active
	_apply_detail_cull_state()


func _sync_far_island_detail_culling() -> void:
	if _aircraft_observer_active or _exercise_cam_active or _sar_cam_active or _field_op_cam_active:
		if _far_island_culled:
			_far_island_culled = false
			_apply_detail_cull_state()
		return
	if InteriorManager.is_inside_interior and not InteriorManager.is_external_uav_pilot_view_active():
		if _far_island_culled:
			_far_island_culled = false
			_restore_all_far_culled_details()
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


func _restore_all_far_culled_details() -> void:
	for detail_node: Node3D in [
		_flora,
		_street_life,
		_marine_base,
		_commander_residence,
		_fishing_town,
		_island_traffic,
		_living_ai,
		_airfield_expansion,
		_aewc_bunker_exterior,
		_airfield_uav,
		_naval_dockyard,
	]:
		if detail_node != null and is_instance_valid(detail_node):
			detail_node.visible = true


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
		_airfield_expansion,
		_aewc_bunker_exterior,
		_naval_dockyard,
	]
	for t in targets:
		if t != null and is_instance_valid(t):
			t.visible = not hide_details
	if _airfield_uav != null and is_instance_valid(_airfield_uav):
		# Keep _airfield_uav visible while piloting UAV-01 so the aircraft stays rendered offshore
		_airfield_uav.visible = (not hide_details) or (_active_aerial_mode == "uav")
	if _tablet_3d_culled:
		if _nav_region != null and is_instance_valid(_nav_region):
			_nav_region.visible = false
	elif (not InteriorManager.is_inside_interior) or InteriorManager.is_external_uav_pilot_view_active():
		if _nav_region != null and is_instance_valid(_nav_region):
			_nav_region.visible = true


func _on_photo_mode_opened() -> void:
	_close_binoculars_if_open()
	if _vehicle_hud != null:
		_vehicle_hud.visible = false
	if _sub_hud != null:
		_sub_hud.visible = false
	if _csb8002_hud != null:
		_csb8002_hud.visible = false
	if _hq179_hud != null:
		_hq179_hud.visible = false
	_defense_hud_hidden_for_photo = (_defense_hud != null and is_instance_valid(_defense_hud) and _defense_hud.visible)
	if _defense_hud_hidden_for_photo:
		_defense_hud.visible = false


func _on_photo_mode_closed() -> void:
	var major_blocked := (
		GameState.title_screen_open
		or GameState.cinematic_playing
		or GameState.tablet_open
		or GameState.photo_mode_open
		or _is_oil_scada_open()
		or _is_hq_cctv_open()
		or _aircraft_observer_active
		or _exercise_cam_active
		or _field_op_cam_active
		or not _active_aerial_mode.is_empty()
		or _is_hq179_cic_live_cam_active()
		or _is_binoculars_open()
	)
	if _defense_hud_hidden_for_photo:
		_defense_hud_hidden_for_photo = false
		if not major_blocked and _defense_hud != null and is_instance_valid(_defense_hud) and (_defense_hud.is_console_open() or _defense_hud.is_live_cam_open()):
			_defense_hud.visible = true
	if major_blocked or GameState.modal_open or _defense_live_cam_active:
		return
	if _active_vehicle != null and is_instance_valid(_active_vehicle):
		if _active_vehicle == _ssn189:
			if _sub_hud != null:
				_sub_hud.visible = true
		elif _active_vehicle == _csb8002 or _active_vehicle == _csb8005:
			if _csb8002_hud != null:
				_csb8002_hud.visible = true
		elif _active_vehicle == _hq179:
			if _hq179_hud != null:
				_hq179_hud.visible = true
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
	_close_binoculars_if_open()
	_close_oil_scada_if_open()
	exit_active_aerial_mode(true)
	if _commander_jeep != null and is_instance_valid(_commander_jeep):
		_commander_jeep.cancel_orderly()
	if _sit_chill != null and _sit_chill.is_sitting():
		_sit_chill.stand_up(true)
	_close_hq179_cic_live_cam_if_active()
	_hq179_interior_return_to_vehicle = false
	if InteriorManager.is_inside_interior:
		await InteriorManager.exit_to_island(true)
	if _ssn189 != null and is_instance_valid(_ssn189):
		_ssn189.clear_interior_walk_and_throttle()
	if _hq179 != null and is_instance_valid(_hq179) and _hq179.has_method("clear_interior_suspend"):
		_hq179.clear_interior_suspend()
	if _active_vehicle != null:
		_exit_active_vehicle(true)
	_player.teleport_to(world_pos, yaw_rad)
	if _open_ocean != null and is_instance_valid(_open_ocean) and _open_ocean.has_method("_update_distance_streaming"):
		_open_ocean._update_distance_streaming(world_pos, true)
	_sync_far_island_detail_culling()
	_hud.show_toast("[GPS] Đã di chuyển nhanh tới: %s!" % label, 3.4, "", "player")
	_scan_nearby_interactables()


func _on_save_requested() -> void:
	var ok := SaveManager.save_game("manual") if SaveManager != null else GameState.save_game_state(_player.global_position, _player.rotation.y)
	_hud.show_toast("[LƯU GAME] Đã lưu toàn bộ tiến trình Thủ Trưởng Quốc Thông (Tàu, Jeep, KamAZ, Dân Vận & Nhật Ký)!" if ok else "Không thể lưu file Save!", 3.6, "", "player")


func _has_parseable_save_file() -> bool:
	var paths: Array[String] = []
	if SaveManager != null:
		paths.append(SaveManager.SAVE_PATH)
		paths.append(SaveManager.SAVE_PATH + ".bak")
	else:
		paths.append(GameState.SAVE_PATH)
	for p in paths:
		if not FileAccess.file_exists(p):
			continue
		var f := FileAccess.open(p, FileAccess.READ)
		if f == null:
			continue
		var parsed: Variant = JSON.parse_string(f.get_as_text())
		f.close()
		if parsed is Dictionary and not (parsed as Dictionary).is_empty():
			return true
	return false


func _on_load_requested() -> void:
	if InteriorManager.is_transitioning:
		return
	var has_save := SaveManager.has_save_file() if SaveManager != null else FileAccess.file_exists(GameState.SAVE_PATH)
	if not has_save and not (SaveManager != null and FileAccess.file_exists(SaveManager.SAVE_PATH + ".bak")):
		_hud.show_toast("Chưa có bản Save nào để tải.", 3.2, "", "player")
		return
	if not _has_parseable_save_file():
		_hud.show_toast("Bản Save bị lỗi hoặc không hợp lệ — không thể tải.", 3.6, "", "player")
		return
	_pending_morning_bulletin.clear()
	_stop_exercise_silently(true)
	_cleanup_v604_active_systems(true)
	_stop_any_active_minigame()
	_close_binoculars_if_open()
	_close_oil_scada_if_open()
	_ec225_carrying_oil_patient = false
	exit_active_aerial_mode(true)
	if _commander_jeep != null and is_instance_valid(_commander_jeep):
		_commander_jeep.cancel_orderly()
	if _sit_chill != null and _sit_chill.is_sitting():
		_sit_chill.stand_up(true)
	_close_hq179_cic_live_cam_if_active()
	if _hq179 != null and is_instance_valid(_hq179) and _hq179.has_method("exit_cic_live_cam"):
		_hq179.call("exit_cic_live_cam")
	_hq179_interior_return_to_vehicle = false
	_modal_saved_vehicle_hud = false
	_modal_saved_sub_hud = false
	_modal_saved_csb_hud = false
	_modal_saved_hq179_hud = false
	if InteriorManager.is_inside_interior:
		InteriorManager.suppress_next_exit_autosave = true
		await InteriorManager.exit_to_island(true)
		InteriorManager.suppress_next_exit_autosave = false
	if _ssn189 != null and is_instance_valid(_ssn189):
		_ssn189.clear_interior_walk_and_throttle()
	if _hq179 != null and is_instance_valid(_hq179) and _hq179.has_method("clear_interior_suspend"):
		_hq179.clear_interior_suspend()
	if _active_vehicle != null:
		_exit_active_vehicle(true)
	var ok := SaveManager.load_game() if SaveManager != null else not GameState.load_game_state().is_empty()
	if not ok:
		_hud.show_toast("Không thể khôi phục bản Save.", 3.6, "", "player")
		return
	if _commander_jeep != null and is_instance_valid(_commander_jeep):
		_commander_jeep.cancel_orderly()
		if not InteriorManager.is_inside_interior:
			_commander_jeep.visible = true
	if _kamaz_truck != null and is_instance_valid(_kamaz_truck) and not InteriorManager.is_inside_interior:
		_kamaz_truck.visible = true
	_sync_logistics_beacon_from_manager()
	_sync_csb8002_rhib_hud_state()
	if _tablet != null and _tablet.is_tablet_open():
		_tablet.close_tablet()
	_restore_loaded_active_vehicle()
	_cancel_family_outing_if_active("reset_new_game")
	_sync_v15_exterior_visibility()
	_sync_pet_dog_story_state()
	_sync_atmosphere(true)
	_update_rain_particles()
	_update_storm_spindrift(0.0)
	_sync_far_island_detail_culling()
	var cal_load: String = GameState.get_full_calendar_string() if GameState.has_method("get_full_calendar_string") else ("Ngày %d" % GameState.day_count)
	var cmd_titled_load: String = GameState.get_commander_titled_name() if GameState.has_method("get_commander_titled_name") else "Đại tá Quốc Thông"
	_hud.show_toast("[LƯU GAME] Đã khôi phục toàn bộ bản Save %s (%s · %s)!" % [cmd_titled_load, cal_load, GameState.get_time_string()], 4.2, "", "player")


func _on_photo_capture_requested() -> void:
	if _capturing_photo:
		return
	_capturing_photo = true
	var cam := get_viewport().get_camera_3d()
	var ref_pos := cam.global_position if cam != null else _player.global_position
	var wonder := GameState.detect_nearby_wonder(ref_pos)

	# Hide all HUD layers briefly so saved photo is pure 3D scenery!
	var prev_hud_vis := _hud.visible
	var prev_v := _vehicle_hud.visible
	var prev_s := _sub_hud.visible
	var prev_c := _csb8002_hud != null and _csb8002_hud.visible
	var prev_h := _hq179_hud != null and _hq179_hud.visible
	var prev_d := _defense_hud != null and is_instance_valid(_defense_hud) and _defense_hud.visible
	var prev_e := _exercise_cam_hud_layer != null and is_instance_valid(_exercise_cam_hud_layer) and _exercise_cam_hud_layer.visible
	var prev_fop := _field_op_hud_layer != null and is_instance_valid(_field_op_hud_layer) and _field_op_hud_layer.visible
	var prev_p := _perf_analog_hud != null and _perf_analog_hud.visible
	var prev_bino := _binoculars_overlay != null and is_instance_valid(_binoculars_overlay) and _binoculars_overlay.visible
	_hud.set_hud_hidden_for_capture(true)
	_vehicle_hud.visible = false
	_sub_hud.visible = false
	if _csb8002_hud != null:
		_csb8002_hud.visible = false
	if _hq179_hud != null:
		_hq179_hud.visible = false
	if _defense_hud != null and is_instance_valid(_defense_hud):
		_defense_hud.visible = false
	if _exercise_cam_hud_layer != null and is_instance_valid(_exercise_cam_hud_layer):
		_exercise_cam_hud_layer.visible = false
	if _field_op_hud_layer != null and is_instance_valid(_field_op_hud_layer):
		_field_op_hud_layer.visible = false
	if _perf_analog_hud != null:
		_perf_analog_hud.visible = false
	if _binoculars_overlay != null and is_instance_valid(_binoculars_overlay):
		_binoculars_overlay.visible = false
	await get_tree().process_frame
	await get_tree().process_frame
	if not is_inside_tree():
		_capturing_photo = false
		return

	var img := get_viewport().get_texture().get_image()
	var restore_blocked := (
		GameState.title_screen_open
		or GameState.cinematic_playing
		or GameState.tablet_open
		or GameState.modal_open
		or _is_oil_scada_open()
		or _is_hq_cctv_open()
		or _aircraft_observer_active
		or _exercise_cam_active
		or _field_op_cam_active
		or not _active_aerial_mode.is_empty()
		or _is_hq179_cic_live_cam_active()
	)
	var can_restore_veh := (not restore_blocked) and (not GameState.photo_mode_open) and (not _is_binoculars_open())
	_hud.set_hud_hidden_for_capture(false)
	if not prev_hud_vis or GameState.title_screen_open or GameState.cinematic_playing or _is_binoculars_open():
		_hud.visible = false
	_vehicle_hud.visible = prev_v and can_restore_veh and _active_vehicle != null and _active_vehicle != _ssn189 and _active_vehicle != _csb8002 and _active_vehicle != _csb8005 and _active_vehicle != _hq179
	_sub_hud.visible = prev_s and can_restore_veh and _active_vehicle == _ssn189
	if _csb8002_hud != null:
		_csb8002_hud.visible = prev_c and can_restore_veh and (_active_vehicle == _csb8002 or _active_vehicle == _csb8005)
	if _hq179_hud != null:
		_hq179_hud.visible = prev_h and can_restore_veh and _active_vehicle == _hq179
	if _defense_hud != null and is_instance_valid(_defense_hud):
		_defense_hud.visible = prev_d and not GameState.title_screen_open and not GameState.cinematic_playing and not GameState.tablet_open and not GameState.photo_mode_open and not _is_oil_scada_open() and not _is_hq_cctv_open() and (_defense_hud.is_console_open() or _defense_hud.is_live_cam_open())
	if _exercise_cam_hud_layer != null and is_instance_valid(_exercise_cam_hud_layer):
		_exercise_cam_hud_layer.visible = prev_e and _exercise_cam_active and not GameState.title_screen_open and not GameState.cinematic_playing
	if _field_op_hud_layer != null and is_instance_valid(_field_op_hud_layer):
		_field_op_hud_layer.visible = prev_fop and _field_op_cam_active and not GameState.title_screen_open and not GameState.cinematic_playing
	if _perf_analog_hud != null:
		_perf_analog_hud.visible = prev_p and not GameState.title_screen_open and not GameState.cinematic_playing
	if _binoculars_overlay != null and is_instance_valid(_binoculars_overlay):
		_binoculars_overlay.visible = prev_bino and _binoculars_overlay.is_open() and not restore_blocked and not GameState.photo_mode_open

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
				_hud.show_toast("[KỲ QUAN] ĐÃ CHỤP KỲ QUAN: %s! (+5 Uy tín · +4 Quân Dân · Xem trong Tablet -> Hồ Sơ)" % title, 5.2, "", "player")
			else:
				_hud.show_toast("[MÁY ẢNH] Đã lưu ảnh vào Album Thủ Trưởng Quốc Thông (%s)!" % fname, 4.0, "", "player")
	_capturing_photo = false


func _on_commander_saluted(_world_pos: Vector3) -> void:
	_hud.show_toast("[CHỈ HUY] Thủ Trưởng Quốc Thông chào điều lệnh! Quân dân xung quanh nghiêm chào đáp lễ.", 3.2, "", "player")


func _on_hud_salute_pressed() -> void:
	if is_any_minigame_active() or not _active_aerial_mode.is_empty() or _aircraft_observer_active or _exercise_cam_active or _field_op_cam_active:
		return
	if _active_vehicle == null and _player != null:
		_player.trigger_salute()


func _on_combat_alert_changed(active: bool, source_name: String) -> void:
	if GameState.cinematic_playing:
		return
	if _living_ai != null:
		_living_ai.set_combat_alert_active(active)
	if _airfield_expansion != null and is_instance_valid(_airfield_expansion):
		_airfield_expansion.set_alert_mode(active)
	if _aewc_bunker_exterior != null and is_instance_valid(_aewc_bunker_exterior):
		_aewc_bunker_exterior.set_alert_mode(active)
	if active:
		var aewc_launched := false
		if _c295_aewc != null and is_instance_valid(_c295_aewc):
			aewc_launched = _c295_aewc.scramble_aewc(false)
		if AudioManager != null:
			AudioManager.play_alert_siren()
			var sfx_p: Variant = AudioManager.get("_sfx_player")
			var siren_wav: Variant = AudioManager.get("_wav_siren")
			if sfx_p is AudioStreamPlayer and siren_wav != null:
				var sp := sfx_p as AudioStreamPlayer
				if is_instance_valid(sp) and sp.stream == siren_wav:
					sp.volume_db = -12.0
		if IslandLifeEvents != null:
			IslandLifeEvents.unlock_diary("d25")
		var aewc_storm_hold := (
			_atc_controller != null
			and is_instance_valid(_atc_controller)
			and _atc_controller.airspace_mode == AirfieldATCController.MODE_STORM_HOLD
		) or GameState.storm_factor > 0.60
		var aewc_note := "AEW&C 8904 xuất kích cảnh giới!" if aewc_launched else ("AEW&C 8904 trực chiến Nhà vòm S2 (Hoãn Bão)!" if aewc_storm_hold else "AEW&C 8904 duy trì trực cảnh giới!")
		_hud.show_toast("[CHỈ HUY] BÁO ĐỘNG SSCĐ (%s): Nâng bệ phóng S-400 & Bastion-P 90° · %s" % [source_name, aewc_note], 5.2, "warning", "urgent_alert")
	else:
		_hud.show_toast("Kết thúc báo động SSCĐ · Các trận địa trở về trực ban.")


func _on_heli_action_buttons_changed() -> void:
	if _active_vehicle == _helicopter and _helicopter != null and is_instance_valid(_helicopter) and _vehicle_hud != null:
		_vehicle_hud.set_actions(_helicopter.get_action_buttons())


func _on_heli_flight_completed(_pad_name: String) -> void:
	if _active_vehicle == _helicopter and _helicopter != null:
		_vehicle_hud.set_actions(_helicopter.get_action_buttons())
	if _helicopter != null and is_instance_valid(_helicopter) and IslandLifeEvents != null and bool(IslandLifeEvents.get("oil_medevac_active")):
		var cur_pad: int = int(_helicopter.get("_current_pad"))
		if cur_pad == int(HelicopterEC225.PadLocation.OIL_RIG):
			_ec225_carrying_oil_patient = true
			if _hud != null:
				_hud.show_toast("Đã đón kỹ sư bị thương lên EC-225 - Bay về Đảo Trường Sa Lớn để cấp cứu!", 5.6, "warning", "urgent_alert")
			if GameState != null:
				GameState.set_gps_pin("Sân Đỗ Trực Thăng H (Cấp Cứu)", HelicopterEC225.PAD_TRUONG_SA, "helicopter")
		elif cur_pad == int(HelicopterEC225.PadLocation.TRUONG_SA) and _ec225_carrying_oil_patient:
			_ec225_carrying_oil_patient = false
			if IslandLifeEvents.has_method("resolve_oil_medevac"):
				IslandLifeEvents.call("resolve_oil_medevac", false)
	elif _ec225_carrying_oil_patient and (IslandLifeEvents == null or not bool(IslandLifeEvents.get("oil_medevac_active"))):
		_ec225_carrying_oil_patient = false


func _on_legacy_order_pressed(order_id: String) -> void:
	if order_id == "cmd_radar_scan":
		if AudioManager != null:
			AudioManager.play_sonar_ping()
		else:
			IslandCommandManager.play_sonar_ping()
		if _c4isr_network != null and is_instance_valid(_c4isr_network) and _c4isr_network.has_method("boost_ground_radar_scan"):
			var b_res: Dictionary = _c4isr_network.boost_ground_radar_scan(45.0)
			var b_toast := str(b_res.get("toast", ""))
			if not b_toast.is_empty():
				_hud.show_toast(b_toast, 5.0, "radar", "player")
		else:
			GameState.trigger_radar_long_scan(45.0)
			_hud.show_toast("[RADAR] Quét Radar Tầm Xa 360° (45s): Đã khóa toàn bộ mục tiêu biển & không phận!", 3.6, "radar", "player")


func _scan_nearby_interactables() -> void:
	if _player == null or not is_instance_valid(_player):
		return
	if is_any_minigame_active() or _is_hq_cctv_open() or _is_oil_scada_open() or _is_family_scene_playing():
		return
	if _is_binoculars_open():
		if _door_markers_mm != null and is_instance_valid(_door_markers_mm):
			_door_markers_mm.visible = false
		return
	if _sit_chill != null and _sit_chill.is_sitting():
		_nearby_target = null
		_nearby_npc = null
		_nearby_pet_dog = null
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
	_nearby_pet_dog = null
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

		if _is_hq179_cic_live_cam_active():
			if _last_prompt_visible:
				_last_prompt_visible = false
				_last_prompt_text = ""
				GameState.has_interact_prompt = false
				_hud.set_interact_prompt("", false)
			return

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

		# V3.0 Wave 2: Indoor Sit & Chill slots (commander_home, hq_command, guest_house)
		if _sit_chill != null:
			var near_seat := _sit_chill.find_nearest_seat(player_pos)
			if not near_seat.is_empty():
				var seat_d2: float = float(near_seat.get("dist_sq", INF))
				var seat_slot: String = str(near_seat.get("slot_name", ""))
				var best_item_id: String = str(best_item.get("id", ""))
				var allow_seat_override: bool = (seat_d2 < best_d2)
				if best_item_id == "hq_meeting_chair" and seat_slot == "hq_meeting_chair":
					# V14.0.0 Unified Chairman Chair: ANY direction always seats Colonel Quoc Thong & enters live 3D debate / quick-convene!
					allow_seat_override = false
				if allow_seat_override:
					best_d2 = seat_d2
					best_item = {}
					_nearby_npc = null
					_nearby_seat = near_seat

		# V8.2.0 Indoor Pet Dog ("Vàng" inside CommanderHomeInterior Layer 2 — strictly matching current interior!)
		if room != null and is_instance_valid(room):
			for dog_n in get_tree().get_nodes_in_group("island_pet_dogs"):
				if not (dog_n is Node3D) or not is_instance_valid(dog_n):
					continue
				var dog3 := dog_n as Node3D
				if not dog3.is_visible_in_tree():
					continue
				if str(dog3.get("_mode")) != "indoor":
					continue
				if dog3.get_parent() != room and not room.is_ancestor_of(dog3):
					continue
				var dpos := dog3.global_position
				if absf(player_pos.y - dpos.y) > 2.2:
					continue
				var ddx := player_pos.x - dpos.x
				var ddz := player_pos.z - dpos.z
				var dd2 := ddx * ddx + ddz * ddz
				if dd2 <= 2.8 * 2.8 and dd2 < best_d2:
					best_d2 = dd2
					best_item = {}
					_nearby_npc = null
					_nearby_seat = {}
					_nearby_pet_dog = dog3

		_nearby_room_interactable = best_item
		var show_room_btn := (_nearby_pet_dog != null) or (_nearby_npc != null) or (not _nearby_seat.is_empty()) or (not _nearby_room_interactable.is_empty())
		var room_prompt := ""
		if _nearby_pet_dog != null:
			room_prompt = str(_nearby_pet_dog.call("get_interact_prompt")) if _nearby_pet_dog.has_method("get_interact_prompt") else "[E] Chơi với chú chó Vàng"
		elif _nearby_npc != null:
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

	# Case B: Outdoors -> scan vehicles, defense stations, 28 doors, island NPCs, 5 DK1 soldiers & stone benches
	# V7.1.1 Wave 3: Elevated 30m Lighthouse Observation Balcony isolation
	# Standing on the 30m balcony (Y >= 26.0) NEVER triggers ground-floor doors, vehicle boarding, benches, or Call Jeep!
	var on_lighthouse_balcony := (
		player_pos.y >= 26.0
		and absf(player_pos.x - LIGHTHOUSE_CENTER_XZ.x) <= 7.5
		and absf(player_pos.z - LIGHTHOUSE_CENTER_XZ.y) <= 7.5
	)
	if on_lighthouse_balcony:
		if _door_markers_mm != null and is_instance_valid(_door_markers_mm):
			_door_markers_mm.visible = false
		var b_best_d2: float = INF
		if absf(player_pos.y - LIGHTHOUSE_BALCONY_Y) < 2.6:
			var lh_dpos: Vector3 = LIGHTHOUSE_BALCONY_DOOR_SPOT["pos"] as Vector3
			var lh_drad: float = float(LIGHTHOUSE_BALCONY_DOOR_SPOT["rad"])
			var lh_dx := player_pos.x - lh_dpos.x
			var lh_dz := player_pos.z - lh_dpos.z
			var lh_d2 := lh_dx * lh_dx + lh_dz * lh_dz
			if lh_d2 <= lh_drad * lh_drad:
				b_best_d2 = lh_d2
				_nearby_life_spot = LIGHTHOUSE_BALCONY_DOOR_SPOT
			for bspot in LIGHTHOUSE_BALCONY_BINO_SPOTS:
				var bpos: Vector3 = bspot["pos"] as Vector3
				var brad: float = float(bspot["rad"])
				var bdx := player_pos.x - bpos.x
				var bdz := player_pos.z - bpos.z
				var bd2 := bdx * bdx + bdz * bdz
				if bd2 <= brad * brad and bd2 < b_best_d2:
					b_best_d2 = bd2
					_nearby_life_spot = bspot
		var show_bal_btn := not _nearby_life_spot.is_empty()
		var bal_prompt := _get_life_spot_prompt(_nearby_life_spot) if show_bal_btn else ""
		if show_bal_btn != _last_prompt_visible or bal_prompt != _last_prompt_text:
			_last_prompt_visible = show_bal_btn
			_last_prompt_text = bal_prompt
			GameState.has_interact_prompt = show_bal_btn
			_hud.set_interact_prompt(bal_prompt, show_bal_btn)
		if _last_chauffeur_prompt_visible:
			_last_chauffeur_prompt_visible = false
			_last_secondary_prompt_text = ""
			_hud.set_chauffeur_board_prompt("", false)
		_hud.set_call_jeep_visible(false)
		_player.suppress_weather_hotkey_g = false
		return

	_update_proximity_door_marker(player_pos)
	var is_player_swimming := (_player.has_method("is_swimming") and bool(_player.call("is_swimming")))
	var best_node: Node = null
	var best_dist_sq: float = INF

	for v in _interactable_vehicles:
		if v == null or not is_instance_valid(v):
			continue
		if v == _commander_jeep and not _commander_jeep.visible:
			continue
		var in_zone := false
		var bd2: float = INF
		if v.has_method("is_player_in_boarding_zone") and v.has_method("get_boarding_distance_sq"):
			if bool(v.call("is_player_in_boarding_zone", player_pos)):
				in_zone = true
				bd2 = float(v.call("get_boarding_distance_sq", player_pos))
		else:
			var vpos: Vector3 = v.call("get_interact_world_pos")
			var rad: float = float(v.call("get_interact_radius"))
			var d2 := player_pos.distance_squared_to(vpos)
			if d2 <= rad * rad:
				in_zone = true
				bd2 = d2

		# V7.0.0: Open-sea 14m Force-12 wave fallback so swimming reboarding NEVER flickers on steep swells!
		if not in_zone and is_player_swimming and v is Node3D:
			var vn := v as Node3D
			var dy_abs := absf(player_pos.y - vn.global_position.y)
			if v == _cq_boat:
				var dx := player_pos.x - vn.global_position.x
				var dz := player_pos.z - vn.global_position.z
				var h_d2 := dx * dx + dz * dz
				if h_d2 <= 13.5 * 13.5 and dy_abs <= 14.0:
					in_zone = true
					bd2 = h_d2
			elif v == _csb_rhib_cano and _csb_rhib_cano != null and _csb_rhib_cano.is_deployed():
				var dx := player_pos.x - vn.global_position.x
				var dz := player_pos.z - vn.global_position.z
				var h_d2 := dx * dx + dz * dz
				if h_d2 <= 13.5 * 13.5 and dy_abs <= 14.0:
					in_zone = true
					bd2 = h_d2
			elif v == _csb8005_rhib and _csb8005_rhib != null and _csb8005_rhib.is_deployed():
				var dx := player_pos.x - vn.global_position.x
				var dz := player_pos.z - vn.global_position.z
				var h_d2 := dx * dx + dz * dz
				if h_d2 <= 13.5 * 13.5 and dy_abs <= 14.0:
					in_zone = true
					bd2 = h_d2
			elif v == _ssn189 and float(_ssn189.get("_current_depth")) <= 8.0:
				var lp := vn.to_local(player_pos)
				if absf(lp.x) <= 15.0 and absf(lp.z) <= 42.0 and dy_abs <= 14.0:
					in_zone = true
					bd2 = 1.5
			elif v == _csb8002:
				var lp := vn.to_local(player_pos)
				if absf(lp.x) <= 16.0 and absf(lp.z) <= 46.0 and dy_abs <= 16.0:
					in_zone = true
					bd2 = 1.8
			elif v == _csb8005:
				var lp := vn.to_local(player_pos)
				if absf(lp.x) <= 16.0 and absf(lp.z) <= 44.0 and dy_abs <= 16.0:
					in_zone = true
					bd2 = 1.8
			elif v == _hq179:
				var lp := vn.to_local(player_pos)
				if absf(lp.x) <= 18.0 and absf(lp.z) <= 71.0 and dy_abs <= 16.0:
					in_zone = true
					bd2 = 36.0
			elif v == _hq179_boat and _hq179_boat != null and _hq179_boat.is_deployed():
				var dx := player_pos.x - vn.global_position.x
				var dz := player_pos.z - vn.global_position.z
				var h_d2 := dx * dx + dz * dz
				if h_d2 <= 13.5 * 13.5 and dy_abs <= 14.0:
					in_zone = true
					bd2 = h_d2

		if in_zone and bd2 < best_dist_sq:
			best_dist_sq = bd2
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

	# Check 7 Living Offshore Crew on Oil Rig DAI HUNG-TS (220, 0, 2620)
	for oc in get_tree().get_nodes_in_group("oil_rig_crew"):
		if oc is Node3D and is_instance_valid(oc) and (oc as Node3D).is_visible_in_tree():
			var opos: Vector3 = oc.call("get_interact_world_pos")
			var orad: float = float(oc.call("get_interact_radius"))
			var od2 := player_pos.distance_squared_to(opos)
			if od2 <= orad * orad and od2 < best_dist_sq:
				best_dist_sq = od2
				best_node = null
				_nearby_door = {}
				_nearby_npc = oc

	# V14.0.0 Check 5 Real Crew Stations onboard CSB-8005 OPV 1800 when walking aboard on foot
	if _csb8005 != null and is_instance_valid(_csb8005) and _csb8005.has_method("get_nearest_interactable_crew"):
		if player_pos.distance_squared_to(_csb8005.global_position) <= 55.0 * 55.0:
			var csb5_crew_v: Variant = _csb8005.call("get_nearest_interactable_crew", player_pos, 2.8)
			if csb5_crew_v is Node and is_instance_valid(csb5_crew_v as Node):
				best_dist_sq = 0.25
				best_node = null
				_nearby_door = {}
				_nearby_npc = csb5_crew_v as Node

	# Check Wave 6 Outdoor Fishing, HQ-561 Gifts & Civic Outreach Spots
	for spot in OUTDOOR_LIFE_SPOTS:
		if not _nearby_door.is_empty() and str(_nearby_door.get("id", "")) == "lighthouse_tower" and str(spot.get("id", "")) == "civic_lighthouse":
			continue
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

	# Check V8.2.0 Outdoor Phu Quoc Pet Dog "Vàng" (Layer 1 outdoors ONLY, radius 2.8m)
	for dog_n in get_tree().get_nodes_in_group("island_pet_dogs"):
		if not (dog_n is Node3D) or not is_instance_valid(dog_n):
			continue
		var dog3 := dog_n as Node3D
		if not dog3.is_visible_in_tree():
			continue
		if str(dog3.get("_mode")) == "indoor":
			continue
		var dpos := dog3.global_position
		if absf(player_pos.y - dpos.y) > 2.4:
			continue
		var ddx := player_pos.x - dpos.x
		var ddz := player_pos.z - dpos.z
		var dd2 := ddx * ddx + ddz * ddz
		if dd2 <= 2.8 * 2.8 and dd2 < best_dist_sq:
			best_dist_sq = dd2
			best_node = null
			_nearby_door = {}
			_nearby_npc = null
			_nearby_life_spot = {}
			_nearby_seat = {}
			_nearby_pet_dog = dog3

	_nearby_target = best_node

	# V6.0.4 / V7.0.0: Port Rope Ladder climb-up while swimming near CSB 8002 (R <= 6.5m horizontal, |speed| < 2.5 m/s)
	if _csb8002 != null and is_instance_valid(_csb8002) and _csb8002.is_rope_ladder_deployed():
		var is_swim := is_player_swimming or (player_pos.y < 1.85)
		var csb_spd := absf(float(_csb8002.get("_speed_mps")))
		if is_swim and csb_spd < 2.5:
			var rl_w := _csb8002.get_rope_ladder_water_world_pos()
			var rl_dx := player_pos.x - rl_w.x
			var rl_dz := player_pos.z - rl_w.z
			var rl_d2 := rl_dx * rl_dx + rl_dz * rl_dz
			if rl_d2 <= 6.5 * 6.5:
				var rhib_closer := false
				if _nearby_target == _csb_rhib_cano and _csb_rhib_cano != null and is_instance_valid(_csb_rhib_cano) and _csb_rhib_cano.is_deployed():
					var r_dx := player_pos.x - _csb_rhib_cano.global_position.x
					var r_dz := player_pos.z - _csb_rhib_cano.global_position.z
					rhib_closer = (r_dx * r_dx + r_dz * r_dz) < rl_d2
				if not rhib_closer:
					_nearby_rope_ladder_csb = true
					_nearby_target = _csb8002
					_nearby_door = {}
					_nearby_npc = null
					_nearby_pet_dog = null
					_nearby_life_spot = {}
					_nearby_seat = {}

	var show_btn := (_nearby_pet_dog != null) or (_nearby_npc != null) or (_nearby_target != null) or (not _nearby_door.is_empty()) or (not _nearby_life_spot.is_empty()) or (not _nearby_seat.is_empty())
	var prompt := ""
	if _nearby_rope_ladder_csb:
		prompt = "[E] Leo Thang Dây Lên Tàu CSB 8002"
	elif _nearby_pet_dog != null:
		prompt = str(_nearby_pet_dog.call("get_interact_prompt")) if _nearby_pet_dog.has_method("get_interact_prompt") else "[E] Chơi với chú chó Vàng"
	elif _nearby_npc != null:
		prompt = str(_nearby_npc.call("get_interact_prompt"))
	elif not _nearby_seat.is_empty():
		prompt = str(_nearby_seat.get("prompt", ""))
	elif not _nearby_life_spot.is_empty():
		prompt = _get_life_spot_prompt(_nearby_life_spot)
	elif not _nearby_door.is_empty():
		prompt = str(_nearby_door.get("prompt", ""))
	elif _nearby_target != null:
		if is_player_swimming and _nearby_target == _csb8002:
			prompt = "[E] Leo Lên Tàu CSB 8002 · DN-2000"
		elif is_player_swimming and _nearby_target == _csb8005:
			prompt = "[E] Leo Lên Tàu CSB 8005 · Damen OPV 1800"
		elif is_player_swimming and _nearby_target == _ssn189:
			prompt = "[E] Leo Lên Tàu Ngầm Kilo 636 · HQ-182"
		elif is_player_swimming and _nearby_target == _cq_boat:
			prompt = "[E] Leo Lên Xuồng CQ-01 Tuần Tra"
		elif is_player_swimming and _nearby_target == _csb_rhib_cano:
			prompt = "[E] Leo Lên Xuồng CSB 8002-01"
		elif is_player_swimming and _nearby_target == _csb8005_rhib:
			prompt = "[E] Leo Lên Xuồng CSB 8005-01"
		elif is_player_swimming and _nearby_target == _hq179:
			prompt = "[E] Leo Lên Kỳ Hạm HQ-179 Đinh Tiên Hoàng"
		elif is_player_swimming and _nearby_target == _hq179_boat:
			prompt = "[E] Leo Lên Xuồng HQ-179-01"
		else:
			prompt = str(_nearby_target.call("get_interact_prompt"))
	if show_btn != _last_prompt_visible or prompt != _last_prompt_text:
		_last_prompt_visible = show_btn
		_last_prompt_text = prompt
		GameState.has_interact_prompt = show_btn
		_hud.set_interact_prompt(prompt, show_btn)

	# Secondary [G] quick prompt: Jeep Chauffeur Passenger, RHIB/Boat Coxswain, Direct HQ-179 Helm OR Direct Kilo 636 Helm!
	var near_jeep := (_nearby_target == _commander_jeep and _commander_jeep != null)
	var near_rhib := (
		(_nearby_target == _csb_rhib_cano and _csb_rhib_cano != null and _csb_rhib_cano.is_deployed())
		or (_nearby_target == _csb8005_rhib and _csb8005_rhib != null and _csb8005_rhib.is_deployed())
	)
	var near_hq179_boat := (_nearby_target == _hq179_boat and _hq179_boat != null and _hq179_boat.is_deployed())
	var near_hq179 := (_nearby_target == _hq179 and _hq179 != null)
	var sec_prompt := ""
	if near_jeep:
		sec_prompt = "[G] Ngồi Ghế Phụ"
	elif near_rhib or near_hq179_boat:
		sec_prompt = "[G] Thủy Thủ Lái Xuồng"
	elif near_hq179:
		sec_prompt = "[G] Cầm Lái Ngay"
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
		var on_island := (island_t <= 1.15 and player_pos.y >= 2.0) or (island_t <= 2.60 and player_pos.y >= 2.2)
		if on_island:
			var jpos := _commander_jeep.global_position
			var jdist := player_pos.distance_to(jpos) if jpos.is_finite() else INF
			var jeep_hidden := not _commander_jeep.visible
			is_calling_jeep = _commander_jeep.is_orderly_summoning()
			show_call_jeep = jeep_hidden or (jdist > 18.0) or is_calling_jeep or (jdist > 6.5 and not near_jeep)
	_hud.set_call_jeep_visible(show_call_jeep, is_calling_jeep)


func _handle_interact() -> void:
	if GameState.is_gameplay_input_blocked() or is_any_minigame_active() or not _active_aerial_mode.is_empty() or _defense_live_cam_active or _aircraft_observer_active or _exercise_cam_active or _is_hq179_cic_live_cam_active() or _is_hq_cctv_open() or _is_oil_scada_open() or _is_family_scene_playing() or (_title_screen != null and _title_screen.is_open) or InteriorManager.is_transitioning or _hud.is_ui_blocking_input():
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
				_hud.show_toast("[HẠM ĐỘI] Lại gần Buồng Lái, Bàn Trực Thăng hoặc Cầu Lên Tàu để nhấn [E], hoặc bấm [C] / Rời Tàu.", 3.2, "", "player")
			return
		if _active_vehicle == _csb8005 and _csb8005 != null and is_instance_valid(_csb8005) and _csb8005.is_walking_onboard():
			var tel8005 := _csb8005.get_vessel_telemetry_dict()
			if not str(tel8005.get("onboard_action", "")).is_empty():
				_csb8005.trigger_action("onboard_interact")
			else:
				var crew8005 := _find_nearby_csb8005_crew()
				if crew8005 != null:
					_open_csb8005_crew_dialogue(crew8005)
				else:
					_hud.show_toast("[CSB 8005] Lại gần Buồng Lái, Cần Cẩu Xuồng RHIB, Thủy Thủ Đoàn hoặc Cầu Lên Tàu để nhấn [E], hoặc bấm [C] / Rời Tàu.", 3.2, "", "player")
			return
		if _active_vehicle == _hq179 and _hq179 != null and is_instance_valid(_hq179) and _hq179.is_deck_walking():
			if not _hq179.trigger_deck_walk_interact():
				_hud.show_toast("[HQ-179] Lại gần Đài Chỉ Huy, Cửa Hầm Nội Thất, Khoang Xuồng, Cửa Hầm Trực Thăng hoặc Cầu Lên Tàu để nhấn [E], hoặc bấm [C] / Rời Tàu.", 3.4, "", "player")
			return
		if _active_vehicle == _kamaz_truck and _kamaz_truck != null and is_instance_valid(_kamaz_truck):
			if IslandCommandManager != null and IslandCommandManager.has_method("check_truck_logistics_zone"):
				var zcheck: Dictionary = IslandCommandManager.call("check_truck_logistics_zone", _kamaz_truck.global_position) as Dictionary
				if bool(zcheck.get("can_load", false)) or bool(zcheck.get("can_unload", false)):
					_perform_kamaz_cargo_op(_kamaz_truck)
					return
		_exit_active_vehicle()
		return

	_scan_nearby_interactables()

	if not _nearby_seat.is_empty() and _sit_chill != null:
		if str(_nearby_seat.get("slot_name", "")) == "hq_meeting_chair":
			_enter_hq_meeting_chair()
			return
		_sit_chill.sit_on_anchor(_nearby_seat)
		return

	if _nearby_pet_dog != null and is_instance_valid(_nearby_pet_dog):
		if _hud != null and _hud.has_method("open_pet_dog_menu"):
			_hud.open_pet_dog_menu(_nearby_pet_dog)
		return

	if _nearby_npc != null and is_instance_valid(_nearby_npc):
		var prev_suppress := _suppress_life_event_toast_in_interact
		_suppress_life_event_toast_in_interact = true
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
					dlg_data["reward_badge"] = "+4 Uy tín · +5 Quân Dân"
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
					dlg_data["reward_badge"] = "+4 Uy tín · +5 Quân Dân"

		_hud.open_npc_dialogue(dlg_data)
		_suppress_life_event_toast_in_interact = prev_suppress
		return

	if not _nearby_life_spot.is_empty():
		var sid := str(_nearby_life_spot.get("id", ""))
		if sid == "lighthouse_balcony_descend":
			if AudioManager != null and AudioManager.has_method("play_door_sound"):
				AudioManager.call("play_door_sound", false)
			_player.teleport_to(LIGHTHOUSE_BALCONY_RETURN_POS, LIGHTHOUSE_BALCONY_RETURN_YAW)
			_hud.show_toast("[HẢI ĐĂNG] Đã xuống chân Tháp Hải Đăng Trường Sa", 4.0, "", "player")
			_scan_nearby_interactables()
			return
		if sid == "lighthouse_balcony_binoculars":
			_toggle_binoculars(false, "HẢI ĐĂNG TRƯỜNG SA · 30M")
			return
		if sid == "atc_flight_report":
			_hud.open_modal("atc_control")
			return
		if sid == "open_air_canteen":
			GameState.add_stamina(25.0)
			GameState.add_morale(2.0)
			if _player != null and is_instance_valid(_player):
				_player.start_sit_tea(3.2)
			if AudioManager != null and AudioManager.has_method("play_ui_click"):
				AudioManager.call("play_ui_click")
			var story_count := CANTEEN_ISLAND_STORIES.size()
			var story := ""
			if IslandLifeEvents != null and (_canteen_story_idx % 2) == 0:
				story = "%s (+25 Thể lực · +2 Tinh thần)" % IslandLifeEvents.get_next_cafe_wonder_clue()
			elif story_count > 0:
				story = CANTEEN_ISLAND_STORIES[(_canteen_story_idx >> 1) % story_count]
			else:
				story = "[CĂNG-TIN TRƯỜNG SA] Ly trà đá mát lạnh giữa biển đảo! (+25 Thể lực · +2 Tinh thần)"
			var cycle_len := maxi(2, story_count * 2)
			_canteen_story_idx = (_canteen_story_idx + 1) % cycle_len
			if IslandLifeEvents != null:
				IslandLifeEvents.unlock_diary("d03")
			_hud.show_toast(story, 6.2, "", "player")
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
						_hud.show_toast("[DÂN VẬN] Trạm Điện Mặt Trời & Lọc RO đang vận hành ổn định, nguồn nước ngọt dồi dào.", 3.2, "", "player")
				"civic_ice_fuel":
					if not IslandLifeEvents.complete_civic_situation("ice_fuel_lock", "[DÂN VẬN] Đã duyệt lệnh cấp đá cây miễn phí & tiếp dầu diesel cho bà con ngư dân Âu Tàu! (+4 Uy tín · +5 Quân Dân)"):
						_hud.show_toast("[DÂN VẬN] Trạm Đá Lạnh & Dầu Âu Tàu luôn sẵn sàng tiếp ứng ngư dân 24/24.", 3.2, "", "player")
				"civic_lighthouse":
					if not IslandLifeEvents.complete_civic_situation("lighthouse_check", "[DÂN VẬN] Đã kiểm tra xong trục xoay & nguồn điện dự phòng Hải Đăng 30m — sáng rõ suốt đêm giông! (+4 Uy tín · +5 Quân Dân)"):
						_hud.show_toast("[HẢI ĐĂNG] Ngọn Hải Đăng Trường Sa 30m vận hành tin cậy 100%.", 3.2, "", "player")
				"civic_pagoda":
					if not IslandLifeEvents.complete_civic_situation("pagoda_incense", "[DÂN VẬN] Thủ Trưởng Quốc Thông dâng nén hương thơm tại Chùa Trường Sa Lớn cầu quốc thái dân an, sóng yên biển lặng! (+4 Uy tín · +5 Quân Dân)"):
						_hud.show_toast("[CHÙA ĐẢO] Tiếng chuông Chùa Trường Sa Lớn ngân vang thanh tịnh giữa biển trời.", 3.2, "", "player")
				"civic_veg_garden":
					GameState.add_inventory("fresh_veg", 2)
					if not IslandLifeEvents.complete_civic_situation("seafood_feast", "[DÂN VẬN] Đã thu hoạch rau xanh kết hợp hải sản Âu Tàu tổ chức bữa liên hoan quân dân đầm ấm! (+4 Uy tín · +5 Quân Dân)"):
						_hud.show_toast("[DÂN VẬN] Đã hái thêm +2 Rau xanh tươi mướt từ Vườn Tăng Gia Trường Sa!", 3.2, "", "player")
				"volleyball_court":
					var tod := GameState.time_of_day
					if tod >= 6.0 and tod <= 21.0:
						_start_volleyball_minigame()
					else:
						_hud.show_toast("[THỂ THAO] Sân bóng chuyền 3v3 mở cửa 06:00-21:00 (đèn pha buổi tối 18:00-21:00, sôi nổi nhất giờ thể thao 16:00-18:00)!", 4.5, "", "player")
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
		if action_id == "hq_meeting_chair":
			_enter_hq_meeting_chair()
			return
		var suppress_med_toast := action_id in ["medevac_air_transfer", "confirm_medevac_transfer", "terminal_medevac_desk"]
		if suppress_med_toast:
			_suppress_life_event_toast_in_interact = true
		var res: Dictionary = room.call("trigger_room_interact", action_id)
		_suppress_life_event_toast_in_interact = false
		if action_id == "cycle_sub_bow_cam" and res.is_empty() and room.has_method("cycle_bow_cam_mode"):
			var cam_lbl: String = str(room.call("cycle_bow_cam_mode"))
			if _hud != null and not cam_lbl.is_empty():
				_hud.show_toast("[KILO 636] Góc Camera Quan Sát: %s" % cam_lbl, 3.6, "camera", "player")
			return
		_process_room_interact_result(res, action_id)
		return

	if not _nearby_door.is_empty():
		var door_id: String = str(_nearby_door.get("id", ""))
		if not door_id.is_empty():
			if _sit_chill != null and _sit_chill.is_sitting():
				_sit_chill.stand_up(true)
			_stop_any_active_minigame()
			InteriorManager.enter_building(door_id)
		return

	if _nearby_target == null or not is_instance_valid(_nearby_target):
		return

	if _nearby_target.is_in_group("interactable_vehicles") or _nearby_target == _hq179 or _nearby_target == _hq179_boat:
		_enter_vehicle(_nearby_target)
		return

	if _nearby_target.is_in_group("interactable_stations"):
		var msg: String = str(_nearby_target.call("trigger_interact"))
		if not _nearby_target.is_in_group("market_stations") and not _nearby_target.is_in_group("dk1_stations") and not _nearby_target.is_in_group("oil_rig_stations"):
			IslandCommandManager.complete_civic_task("inspect_defense")
		_hud.show_toast(msg, 3.6, "", "player")
		_scan_nearby_interactables()


func _process_room_interact_result(res: Dictionary, action_id: String = "") -> void:
	if res.is_empty():
		return

	var room_action: String = str(res.get("action", ""))
	if room_action.is_empty():
		room_action = str(res.get("room_action", ""))
	if room_action == "start_guitar_minigame":
		_start_guitar_minigame(res)
		return
	if room_action == "pilot_uav_01":
		_enter_uav01_pilot_mode(res)
		return
	if room_action == "family_dinner_scene":
		if _family_director != null and is_instance_valid(_family_director):
			_family_director.play_family_dinner_scene(InteriorManager.current_room)
		else:
			var dl_din := get_node_or_null("/root/DailyLifeDirector")
			if dl_din != null and is_instance_valid(dl_din) and dl_din.has_method("get_interactive_dinner_script") and _hud != null and _hud.has_method("open_family_interactive_card"):
				var d_scr: Variant = dl_din.call("get_interactive_dinner_script")
				if d_scr is Dictionary and not (d_scr as Dictionary).is_empty():
					_hud.call("open_family_interactive_card", "dinner", d_scr)
		return
	if room_action == "open_desk_inbox" or action_id == "commander_desk":
		if IslandLifeEvents != null and IslandLifeEvents.has_method("unlock_diary"):
			IslandLifeEvents.unlock_diary("d03")
		if _hud != null and is_instance_valid(_hud) and _hud.has_method("open_desk_inbox_overlay"):
			_hud.call("open_desk_inbox_overlay")
			return
	if room_action == "open_hq_cctv":
		if _hq_cctv_overlay != null and is_instance_valid(_hq_cctv_overlay):
			_hq_cctv_overlay.open_cctv(InteriorManager.current_room)
		return
	if room_action == "open_oil_scada_terminal":
		_open_oil_scada_overlay("TRỤ SỞ ĐIỀU HÀNH DẦU KHÍ BIỂN ĐÔNG")
		return
	if room_action == "open_oil_gas_tablet":
		var og_prestige: float = float(res.get("prestige_delta", 0.0))
		if absf(og_prestige) > 0.001:
			GameState.add_prestige(og_prestige)
		var og_morale: float = float(res.get("morale_delta", 0.0))
		if absf(og_morale) > 0.001:
			GameState.add_morale(og_morale)
		var og_toast: String = str(res.get("toast", ""))
		if not og_toast.is_empty() and _hud != null:
			_hud.show_toast(og_toast, 5.2, "", "player")
		_open_oil_gas_tablet()
		return
	if room_action == "open_personnel_panel":
		_open_personnel_tablet()
		return
	if room_action == "exit_hq179_interior":
		var exit_toast: String = str(res.get("toast", ""))
		if not exit_toast.is_empty() and _hud != null:
			_hud.show_toast(exit_toast, 3.8, "", "player")
		_exit_hq179_interior(str(res.get("return_spot", "bridge")))
		return
	if room_action == "cycle_sub_bow_cam":
		var sub_room := InteriorManager.current_room if InteriorManager != null else null
		if sub_room != null and is_instance_valid(sub_room) and sub_room.has_method("cycle_bow_cam_mode"):
			var bow_lbl: String = str(sub_room.call("cycle_bow_cam_mode"))
			var bow_toast: String = str(res.get("toast", ""))
			if bow_toast.is_empty():
				bow_toast = "[KILO 636] Góc Camera Quan Sát: %s" % bow_lbl
			if _hud != null:
				_hud.show_toast(bow_toast, 3.6, "camera", "player")
		return

	var stamina_delta: float = float(res.get("stamina_delta", 0.0))
	var cooked_caught: bool = bool(res.get("cooked_caught_fish", false))
	if absf(stamina_delta) > 0.001:
		GameState.add_stamina(stamina_delta)
	var prestige_delta: float = float(res.get("prestige_delta", 0.0))
	if absf(prestige_delta) > 0.001:
		GameState.add_prestige(prestige_delta)
	var morale_delta: float = float(res.get("morale_delta", 0.0))
	if absf(morale_delta) > 0.001:
		GameState.add_morale(morale_delta)
	if (absf(stamina_delta) > 0.001 or cooked_caught) and _player != null:
		if action_id.contains("tea") or action_id.contains("cafe") or action_id.contains("meal") or action_id.contains("dinner") or action_id.contains("cook"):
			_player.start_sit_tea(3.6)

	var buff_name: String = str(res.get("buff_name", ""))
	if not buff_name.is_empty():
		GameState.apply_buff(buff_name, 120.0)

	var toast_msg: String = str(res.get("toast", ""))
	var toast_dur: float = 5.2
	if room_action in ["aewc_scramble_toggle", "aewc_push_hq", "aewc_sam_handoff", "aewc_atc_airspace_toggle"]:
		toast_dur = 6.0
		if room_action == "aewc_scramble_toggle":
			if _aewc_bunker_exterior != null and is_instance_valid(_aewc_bunker_exterior) and _c295_aewc != null and is_instance_valid(_c295_aewc):
				_aewc_bunker_exterior.set_aewc_target(_c295_aewc)
			if IslandCommandManager != null:
				IslandCommandManager.complete_civic_task("inspect_defense")
			if IslandLifeEvents != null:
				IslandLifeEvents.unlock_diary("d03")
		elif room_action == "aewc_push_hq":
			if AudioManager != null:
				AudioManager.play_sonar_ping()
			if IslandCommandManager != null:
				IslandCommandManager.complete_civic_task("inspect_defense")
			if IslandLifeEvents != null:
				IslandLifeEvents.unlock_diary("d03")
		elif room_action == "aewc_sam_handoff":
			if IslandCommandManager != null:
				IslandCommandManager.complete_civic_task("inspect_defense")
		elif room_action == "aewc_atc_airspace_toggle":
			if AudioManager != null:
				AudioManager.play_ui_click()
	if action_id == "terminal_dispatch_supply" and not bool(res.get("c295_dispatched", false)):
		if _c295_transport != null and is_instance_valid(_c295_transport):
			_c295_transport.dispatch_supply_flight(false, false)
	elif action_id == "terminal_medevac_desk" and not bool(res.get("c295_dispatched", false)):
		if _c295_transport != null and is_instance_valid(_c295_transport):
			if _c295_transport.has_method("dispatch_medevac_flight"):
				_c295_transport.dispatch_medevac_flight(false)
			else:
				_c295_transport.dispatch_supply_flight(true, false)
	# Wave 6 living-soul room hooks (Cafe wonder clues, Clinic fever, School story, Feast)
	if IslandLifeEvents != null:
		if action_id == "drink_cafe":
			toast_msg = IslandLifeEvents.get_next_cafe_wonder_clue()
		elif action_id == "medical_checkup" or action_id == "heal_clinic":
			IslandLifeEvents.complete_civic_situation("fever_fisherman", "[QUÂN Y] Thủ Trưởng Quốc Thông cùng Bác sĩ Phước khám và hạ sốt kịp thời cho ngư dân Quảng Ngãi tại Bệnh Xá! (+4 Uy tín · +5 Quân Dân)")
		elif action_id == "inspect_class" or action_id == "inspect_ms_class":
			var prev_sup_school := _suppress_life_event_toast_in_interact
			_suppress_life_event_toast_in_interact = true
			var school_story_msg := "[TRƯỜNG HỌC] Thủ Trưởng Quốc Thông kể chuyện biển đảo & tàu ngầm Kilo 636 HQ-182 cho Quốc Minh, Minh Anh và các em học sinh Trường Tiểu - Trung Học Trường Sa! (+4 Uy tín · +5 Quân Dân)"
			var school_story_done := IslandLifeEvents.complete_civic_situation("school_story", school_story_msg)
			var school_gift_msg := IslandLifeEvents.deliver_gift_parcel("school")
			_suppress_life_event_toast_in_interact = prev_sup_school
			if not school_gift_msg.is_empty():
				toast_msg = school_gift_msg
			elif school_story_done:
				toast_msg = school_story_msg
		elif action_id == "cook_meal" or action_id == "family_meal" or action_id == "commander_family_meal":
			var prev_sup_meal := _suppress_life_event_toast_in_interact
			_suppress_life_event_toast_in_interact = true
			var feast_msg := "[DÂN VẬN] Bữa cơm hải sản Âu Tàu & rau xanh vườn đảo gắn kết tình quân dân đầm ấm! (+4 Uy tín · +5 Quân Dân)"
			var feast_done := false
			if not cooked_caught:
				feast_done = IslandLifeEvents.complete_civic_situation("seafood_feast", feast_msg)
			var town_gift_msg := ""
			if action_id == "family_meal":
				town_gift_msg = IslandLifeEvents.deliver_gift_parcel("town_families")
			_suppress_life_event_toast_in_interact = prev_sup_meal
			if not town_gift_msg.is_empty():
				toast_msg = town_gift_msg
			elif feast_done:
				toast_msg = feast_msg
		elif action_id == "inspect_seafood":
			IslandLifeEvents.deliver_gift_parcel("fishermen_lock")
		elif action_id in ["brew_tea", "commander_desk", "inspect_sandtable", "tea_table", "ops_table"]:
			IslandLifeEvents.unlock_diary("d03")

	var opened_v15_family_card := false
	if action_id == "kids_study_desk" and InteriorManager.current_building_id == "commander_home":
		var study_payload: Dictionary = {}
		if _family_director != null and is_instance_valid(_family_director) and _family_director.has_method("play_home_study_moment"):
			var sp_v: Variant = _family_director.call("play_home_study_moment", InteriorManager.current_room)
			if sp_v is Dictionary:
				study_payload = sp_v as Dictionary
		if study_payload.is_empty():
			var dl_st := get_node_or_null("/root/DailyLifeDirector")
			if dl_st != null and is_instance_valid(dl_st) and dl_st.has_method("get_home_study_prompt"):
				var sp2_v: Variant = dl_st.call("get_home_study_prompt")
				if sp2_v is Dictionary:
					study_payload = sp2_v as Dictionary
		if not study_payload.is_empty() and _hud != null and is_instance_valid(_hud) and _hud.has_method("open_family_interactive_card"):
			_hud.call("open_family_interactive_card", "study", study_payload)
			opened_v15_family_card = true
	elif action_id == "brew_tea" and InteriorManager.current_building_id == "commander_home":
		var is_evening_tea := (GameState != null and GameState.time_of_day >= 17.5)
		if is_evening_tea or _is_phuong_anh_home_now():
			var tea_payload: Dictionary = {}
			if _family_director != null and is_instance_valid(_family_director) and _family_director.has_method("play_home_tea_moment"):
				var tp_v: Variant = _family_director.call("play_home_tea_moment", InteriorManager.current_room)
				if tp_v is Dictionary:
					tea_payload = tp_v as Dictionary
			if tea_payload.is_empty():
				var dl_t := get_node_or_null("/root/DailyLifeDirector")
				if dl_t != null and is_instance_valid(dl_t) and dl_t.has_method("get_home_tea_prompt"):
					var tp2_v: Variant = dl_t.call("get_home_tea_prompt")
					if tp2_v is Dictionary:
						tea_payload = tp2_v as Dictionary
			if not tea_payload.is_empty() and _hud != null and is_instance_valid(_hud) and _hud.has_method("open_family_interactive_card"):
				_hud.call("open_family_interactive_card", "tea", tea_payload)
				opened_v15_family_card = true

	if not toast_msg.is_empty():
		if action_id == "visit_sar_patient" and _is_family_scene_playing() and _family_director.has_method("set_pending_finish_toast"):
			_family_director.call("set_pending_finish_toast", toast_msg, "heart")
		elif not (opened_v15_family_card and action_id == "kids_study_desk"):
			_hud.show_toast(toast_msg, toast_dur, "", "player")

	if action_id == "inspect_sandtable":
		var po_st := get_node_or_null("/root/PhysicalOperationsDirector")
		var approved_stage1 := false
		if po_st != null and is_instance_valid(po_st) and po_st.has_method("get_active_operation"):
			var aop_v: Variant = po_st.call("get_active_operation")
			if aop_v is Dictionary and bool((aop_v as Dictionary).get("active", false)) and int((aop_v as Dictionary).get("stage", 0)) == 1:
				if po_st.has_method("approve_active_operation"):
					approved_stage1 = bool(po_st.call("approve_active_operation", "command"))
		if not approved_stage1:
			_open_tablet_tab_mode(4, "ops")
		return

	var portal_target: String = str(res.get("portal_target", ""))
	if portal_target == "exit_to_island":
		if InteriorManager.current_building_id == "hq179_interior":
			_exit_hq179_interior(str(res.get("return_spot", "bridge")))
			return
		InteriorManager.exit_to_island()
		return
	elif portal_target == "pilot_kilo_636":
		_return_to_kilo636_exterior()
		return
	elif not portal_target.is_empty():
		if _sit_chill != null and _sit_chill.is_sitting():
			_sit_chill.stand_up(true)
		_stop_any_active_minigame()
		InteriorManager.transfer_to_interior(portal_target)
		return

	var modal_id: String = str(res.get("modal", ""))
	if not modal_id.is_empty():
		if modal_id == "hq_meeting_console":
			_enter_hq_meeting_chair()
			return
		if modal_id == "bastion_fire_control" or modal_id == "s400_fire_control":
			_open_defense_fire_control(modal_id)
			return
		if modal_id == "radar_scan" and action_id != "radar_long_scan":
			GameState.trigger_radar_long_scan(45.0)
		_hud.open_modal(modal_id)

	if cooked_caught:
		_scan_nearby_interactables()


func _enter_vehicle(vehicle: Node, board_mode: String = "") -> void:
	_cancel_family_outing_if_active("vehicle")
	_close_binoculars_if_open()
	_on_hud_sprint_toggled(false)
	if _commander_jeep != null and is_instance_valid(_commander_jeep):
		_commander_jeep.cancel_orderly()
	if _sit_chill != null and _sit_chill.is_sitting():
		_sit_chill.stand_up(true)
	var use_rope_ladder := (vehicle == _csb8002) and (board_mode == "rope_ladder" or (board_mode.is_empty() and _nearby_rope_ladder_csb))
	var use_rhib_hoist := (vehicle == _csb8002 or vehicle == _csb8005) and (board_mode == "rhib_hoist")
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
	elif use_rhib_hoist and vehicle == _csb8002 and _csb8002 != null and _csb8002.has_method("board_from_rhib_hoist"):
		_csb8002.board_from_rhib_hoist(_player)
	elif use_rhib_hoist and vehicle == _csb8005 and _csb8005 != null and _csb8005.has_method("board_from_rhib_hoist"):
		_csb8005.board_from_rhib_hoist(_player)
	elif vehicle == _hq179 and _hq179 != null:
		var hq_mode := board_mode if not board_mode.is_empty() else "deck_walk"
		_hq179.enter_vehicle(_player, hq_mode)
	else:
		_active_vehicle.call("enter_vehicle", _player)

	if _active_vehicle == _helicopter and _helicopter != null:
		if _helicopter.has_method("is_player_controlling") and not bool(_helicopter.call("is_player_controlling")):
			_active_vehicle = null
			_player.set_player_active(true)
			return
		if _helicopter.has_signal("action_buttons_changed") and not _helicopter.is_connected("action_buttons_changed", _on_heli_action_buttons_changed):
			_helicopter.connect("action_buttons_changed", _on_heli_action_buttons_changed)

	# STRICT HUD SEPARATION: SubmarineHUD for SSN-189; CSB8002HUD for CSB 8002 & CSB 8005; HQ179HUD for HQ-179; VehicleHUD for Jeep/CQ-01/RHIB/HQ179Boat/EC-225!
	if _active_vehicle == _ssn189:
		_hud.set_hud_mode("submarine")
		if IslandLifeEvents != null:
			IslandLifeEvents.unlock_diary("d26")
		_vehicle_hud.hide_hud()
		if _csb8002 != null and is_instance_valid(_csb8002):
			_csb8002.set_hud(null)
		if _csb8005 != null and is_instance_valid(_csb8005):
			_csb8005.set_hud(null)
		if _csb8002_hud != null:
			_csb8002_hud.hide_hud()
		if _hq179_hud != null:
			_hq179_hud.hide_hud()
		_sub_hud.show_for_submarine(_ssn189)
	elif _active_vehicle == _csb8002:
		_hud.set_hud_mode("onboard_walk" if (use_rope_ladder or use_rhib_hoist) else "submarine")
		_vehicle_hud.hide_hud()
		_sub_hud.hide_hud()
		if _hq179_hud != null:
			_hq179_hud.hide_hud()
		if _csb8005 != null and is_instance_valid(_csb8005):
			_csb8005.set_hud(null)
		if _csb8002_hud != null:
			_csb8002.set_hud(_csb8002_hud)
			_csb8002_hud.show_for_vessel(_csb8002)
		_sync_csb8002_rhib_hud_state()
	elif _active_vehicle == _csb8005:
		_hud.set_hud_mode("onboard_walk" if use_rhib_hoist else "submarine")
		_vehicle_hud.hide_hud()
		_sub_hud.hide_hud()
		if _hq179_hud != null:
			_hq179_hud.hide_hud()
		if _csb8002 != null and is_instance_valid(_csb8002):
			_csb8002.set_hud(null)
		if _csb8002_hud != null:
			_csb8005.set_hud(_csb8002_hud)
			_csb8002_hud.show_for_vessel(_csb8005)
		_sync_csb8002_rhib_hud_state()
	elif _active_vehicle == _hq179:
		_hud.set_hud_mode("onboard_walk" if _hq179.is_deck_walking() else "submarine")
		_vehicle_hud.hide_hud()
		_sub_hud.hide_hud()
		if _csb8002 != null and is_instance_valid(_csb8002):
			_csb8002.set_hud(null)
		if _csb8005 != null and is_instance_valid(_csb8005):
			_csb8005.set_hud(null)
		if _csb8002_hud != null:
			_csb8002_hud.hide_hud()
		if _hq179_hud != null:
			_hq179_hud.show_for_vessel(_hq179)
	else:
		_hud.set_hud_mode("vehicle")
		if _active_vehicle == _helicopter and IslandLifeEvents != null:
			IslandLifeEvents.unlock_diary("d29")
		_sub_hud.hide_hud()
		if _csb8002 != null and is_instance_valid(_csb8002):
			_csb8002.set_hud(null)
		if _csb8005 != null and is_instance_valid(_csb8005):
			_csb8005.set_hud(null)
		if _csb8002_hud != null:
			_csb8002_hud.hide_hud()
		if _hq179_hud != null:
			_hq179_hud.hide_hud()
		var actions: Array[Dictionary] = _active_vehicle.call("get_action_buttons")
		_vehicle_hud.show_for_vehicle(_active_vehicle, actions)
	GameState.has_interact_prompt = false


func _on_secondary_board_pressed() -> void:
	if _nearby_target == _commander_jeep and _commander_jeep != null:
		_enter_vehicle_as_chauffeur(_commander_jeep)
	elif _nearby_target == _csb_rhib_cano and _csb_rhib_cano != null and _csb_rhib_cano.is_deployed():
		_enter_vehicle_as_chauffeur(_csb_rhib_cano)
	elif _nearby_target == _csb8005_rhib and _csb8005_rhib != null and _csb8005_rhib.is_deployed():
		_enter_vehicle_as_chauffeur(_csb8005_rhib)
	elif _nearby_target == _hq179_boat and _hq179_boat != null and _hq179_boat.is_deployed():
		_enter_vehicle_as_chauffeur(_hq179_boat)
	elif _nearby_target == _hq179 and _hq179 != null:
		_enter_vehicle(_hq179, "helm")
	elif not _nearby_door.is_empty() and str(_nearby_door.get("id", "")) == "submarine_interior" and _ssn189 != null:
		_enter_vehicle(_ssn189)


func _switch_driver_to_chauffeur() -> void:
	var v := _active_vehicle
	if v == null or not is_instance_valid(v):
		return
	if v != _commander_jeep and v != _csb_rhib_cano and v != _csb8005_rhib and v != _hq179_boat:
		return
	_exit_active_vehicle()
	_enter_vehicle_as_chauffeur(v)


func _switch_jeep_driver_to_chauffeur() -> void:
	_switch_driver_to_chauffeur()


func _command_direct_kilo636() -> void:
	await _command_direct_board_ship("kilo636")


func _command_direct_board_ship(ship_id: String) -> void:
	if InteriorManager.is_transitioning or GameState.title_screen_open or GameState.cinematic_playing:
		return
	var sid := ship_id.strip_edges().to_lower()
	var target_ship: Node = null
	var ship_title := ""
	var toast_icon := "ship"
	if sid == "hq179":
		target_ship = _hq179
		ship_title = "Kỳ Hạm HQ-179 Đinh Tiên Hoàng"
		toast_icon = "ship"
	elif sid == "csb8002":
		target_ship = _csb8002
		ship_title = "Tàu CSB 8002 · DN-2000"
		toast_icon = "csb"
	elif sid == "csb8005" or sid == "opv1800":
		target_ship = _csb8005
		ship_title = "Tàu CSB 8005 · Damen OPV 1800"
		toast_icon = "csb"
	elif sid == "kilo636" or sid == "ssn189":
		target_ship = _ssn189
		ship_title = "Tàu Ngầm Kilo 636 · HQ-182 Hà Nội"
		toast_icon = "submarine"
	elif sid == "cq01" or sid == "cq-01" or sid == "cq_boat":
		target_ship = _cq_boat
		ship_title = "Xuồng CQ-01"
		toast_icon = "anchor"
	elif sid == "rhib" or sid == "csb_rhib" or sid == "csb_rhib_cano":
		if _csb_rhib_cano == null or not is_instance_valid(_csb_rhib_cano) or not _csb_rhib_cano.is_deployed():
			if _hud != null:
				_hud.show_toast("[XUỒNG CSB 8002-01] Xuồng đang thu trên cần cẩu CSB 8002 - Hãy hạ xuồng trước khi lên lái!", 4.2, "anchor", "player")
			return
		target_ship = _csb_rhib_cano
		ship_title = "Xuồng CSB 8002-01"
		toast_icon = "anchor"
	elif sid == "rhib8005" or sid == "csb8005_rhib":
		if _csb8005_rhib == null or not is_instance_valid(_csb8005_rhib) or not _csb8005_rhib.is_deployed():
			if _hud != null:
				_hud.show_toast("[XUỒNG CSB 8005-01] Xuồng đang thu trên cần cẩu CSB 8005 - Hãy hạ xuồng trước khi lên lái!", 4.2, "anchor", "player")
			return
		target_ship = _csb8005_rhib
		ship_title = "Xuồng CSB 8005-01"
		toast_icon = "anchor"
	elif sid == "hq179_boat":
		if _hq179_boat == null or not is_instance_valid(_hq179_boat) or not _hq179_boat.is_deployed():
			if _hud != null:
				_hud.show_toast("[XUỒNG HQ-179-01] Xuồng đang ở trong khoang HQ-179 - Hãy hạ xuồng trước khi lên lái!", 4.2, "anchor", "player")
			return
		target_ship = _hq179_boat
		ship_title = "Xuồng HQ-179-01"
		toast_icon = "anchor"
	else:
		return
	if target_ship == null or not is_instance_valid(target_ship):
		return

	if _defense_hud != null and is_instance_valid(_defense_hud):
		if _defense_hud.is_console_open() or _defense_hud.is_live_cam_open() or _defense_live_cam_active:
			_defense_hud.close_hud()
	if _defense_live_cam_active:
		_on_defense_live_cam_exited()
	if _exercise_director != null and is_instance_valid(_exercise_director) and _exercise_director.is_exercise_camera_active():
		_exercise_director.set_exercise_camera_active(false)
	_exit_aircraft_observer_mode(true)
	_exit_sar_observer_mode(true)
	_stop_any_active_minigame()
	_close_binoculars_if_open()
	_close_oil_scada_if_open()
	exit_active_aerial_mode(true)
	if _sit_chill != null and _sit_chill.is_sitting():
		_sit_chill.stand_up(true)
	_close_hq179_cic_live_cam_if_active()

	if InteriorManager.is_inside_interior:
		var prev_bid := InteriorManager.current_building_id
		if prev_bid == "submarine_interior" and target_ship == _ssn189:
			await _return_to_kilo636_exterior(true)
			if _hud != null:
				_hud.show_toast("[HẠM ĐỘI] Thủ Trưởng nhận lệnh trực tiếp cầm lái %s!" % ship_title, 4.5, toast_icon, "player")
			return
		if prev_bid == "hq179_interior" and target_ship == _hq179:
			await _exit_hq179_interior("bridge", true)
			if _hud != null:
				_hud.show_toast("[HẠM ĐỘI] Thủ Trưởng đã lên cầu lái %s!" % ship_title, 4.5, toast_icon, "player")
			return
		_hq179_interior_return_to_vehicle = false
		InteriorManager.suppress_next_exit_autosave = true
		await InteriorManager.exit_to_island(true)
		InteriorManager.suppress_next_exit_autosave = false
		if prev_bid == "submarine_interior" and _ssn189 != null and is_instance_valid(_ssn189):
			_ssn189.clear_interior_walk_and_throttle()
		if prev_bid == "hq179_interior" and _hq179 != null and is_instance_valid(_hq179) and _hq179.has_method("clear_interior_suspend"):
			_hq179.clear_interior_suspend()

	if _active_vehicle != null and is_instance_valid(_active_vehicle) and _active_vehicle != target_ship:
		_exit_active_vehicle(true)
	if _active_vehicle != target_ship:
		if target_ship == _hq179:
			_enter_vehicle(_hq179, "helm")
		else:
			_enter_vehicle(target_ship)
	elif target_ship == _hq179 and _hq179.is_deck_walking():
		_hq179.enter_vehicle(_player, "helm")
	if target_ship is Node3D and _open_ocean != null and is_instance_valid(_open_ocean) and _open_ocean.has_method("_update_distance_streaming"):
		_open_ocean._update_distance_streaming((target_ship as Node3D).global_position, true)
	_sync_far_island_detail_culling()
	if _hud != null:
		_hud.show_toast("[HẠM ĐỘI] Thủ Trưởng nhận lệnh trực tiếp lên cầu lái %s!" % ship_title, 4.5, toast_icon, "player")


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
		if _hq179_hud != null:
			_hq179_hud.hide_hud()
		_player.suppress_weather_hotkey_g = false
		_player.set_player_active(true)
		_hud.set_hud_mode("foot")
	var ok := await InteriorManager.enter_building_with_swap(
		"submarine_interior",
		on_black,
		Vector3(144.2, 3.02, 52.0),
		immediate
	)
	if ok and _hud != null:
		_hud.show_toast("[HẠM ĐỘI] Đã vào 5 khoang nội thất Kilo 636 HQ-182! Nhấn [C] hoặc 'Lái Ngoài Tàu' bất cứ lúc nào để quay lại lái góc ngoài.", 4.8, "", "player")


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
		if _hq179_hud != null:
			_hq179_hud.hide_hud()
		_sub_hud.show_for_submarine(_ssn189)
		_sync_atmosphere(true)
		_update_rain_particles()
		_update_storm_spindrift(0.0)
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
	if vehicle == _csb8005_rhib and not _csb8005_rhib.is_deployed():
		return
	if vehicle == _hq179_boat and not _hq179_boat.is_deployed():
		return
	if _active_vehicle != null or not _active_aerial_mode.is_empty() or _defense_live_cam_active or _exercise_cam_active or InteriorManager.is_inside_interior or is_any_minigame_active():
		return
	if _sit_chill != null and _sit_chill.is_sitting():
		_sit_chill.stand_up(true)
	_cancel_family_outing_if_active("vehicle")
	_close_binoculars_if_open()
	_on_hud_sprint_toggled(false)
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
		elif vehicle == _csb8005_rhib:
			_hud.set_chauffeur_profile(
				_csb8005_rhib.get_chauffeur_profile_defs(),
				"Rời Xuồng",
				"Xuồng CSB 8005-01 · Thủy Thủ Cảnh Sát Biển chờ lệnh điểm đến"
			)
		elif vehicle == _hq179_boat:
			_hud.set_chauffeur_profile(
				_hq179_boat.get_chauffeur_profile_defs(),
				"Rời Xuồng",
				"Xuồng HQ-179-01 · Thủy Thủ Hải Quân chờ lệnh đổ bộ 6 đảo"
			)
		else:
			_hud.set_chauffeur_profile(
				_commander_jeep.get_chauffeur_profile_defs(),
				"Xuống Xe",
				"Ghế Phụ UAZ-469 · Công vụ Hùng chờ lệnh điểm đến"
			)
	vehicle.call("enter_chauffeur_mode", _player)

	_vehicle_hud.hide_hud()
	_sub_hud.hide_hud()
	if _csb8002 != null and is_instance_valid(_csb8002):
		_csb8002.set_hud(null)
	if _csb8005 != null and is_instance_valid(_csb8005):
		_csb8005.set_hud(null)
	if _csb8002_hud != null:
		_csb8002_hud.hide_hud()
	if _hq179_hud != null:
		_hq179_hud.hide_hud()
	_hud.set_interact_prompt("", false)
	_hud.set_chauffeur_board_prompt("", false)
	_hud.set_call_jeep_visible(false)
	_hud.set_chauffeur_status(str(vehicle.call("get_orderly_status_text")), int(vehicle.call("get_active_destination_index")))
	if _hud.has_method("set_chauffeur_hoist_visible"):
		var can_hoist_rhib := (
			(vehicle == _csb_rhib_cano and _csb_rhib_cano != null and is_instance_valid(_csb_rhib_cano) and _csb_rhib_cano.can_hoist_now())
			or (vehicle == _csb8005_rhib and _csb8005_rhib != null and is_instance_valid(_csb8005_rhib) and _csb8005_rhib.can_hoist_now())
			or (vehicle == _hq179_boat and _hq179_boat != null and is_instance_valid(_hq179_boat) and _hq179_boat.can_hoist_now())
		)
		_hud.call("set_chauffeur_hoist_visible", can_hoist_rhib)
	_hud.set_hud_mode("chauffeur")
	GameState.has_interact_prompt = false


func _enter_jeep_chauffeur() -> void:
	_enter_vehicle_as_chauffeur(_commander_jeep)


func _on_commander_jeep_recovered(reason: String) -> void:
	if _hud != null and is_instance_valid(_hud):
		var reason_txt := reason.strip_edges()
		if reason_txt.is_empty():
			_hud.show_toast("[CÔNG VỤ] Xe Chỉ Huy UAZ-469 đã tự động khôi phục về trục đường an toàn gần nhất!", 5.2, "", "player")
		else:
			_hud.show_toast("[CÔNG VỤ] Xe Chỉ Huy UAZ-469 đã tự động khôi phục về đường an toàn (%s)!" % reason_txt, 5.2, "", "player")


func _on_call_jeep_pressed() -> void:
	if _commander_jeep == null or not is_instance_valid(_commander_jeep):
		return
	if _active_vehicle != null or not _active_aerial_mode.is_empty() or _defense_live_cam_active or _exercise_cam_active or InteriorManager.is_inside_interior or is_any_minigame_active():
		return
	if _sit_chill != null and _sit_chill.is_sitting():
		return
	if not _commander_jeep.visible:
		_commander_jeep.visible = true
	_commander_jeep.call_orderly_jeep(_player)
	_hud.set_call_jeep_visible(true, _commander_jeep.is_orderly_summoning())


func _on_chauffeur_dest_selected(dest_idx: int) -> void:
	if _is_active_vehicle_in_chauffeur_mode():
		if bool(_active_vehicle.call("select_quick_destination", dest_idx)):
			_hud.set_chauffeur_status(str(_active_vehicle.call("get_orderly_status_text")), dest_idx)


func get_active_player_world_pos() -> Vector3:
	if _active_vehicle != null and is_instance_valid(_active_vehicle):
		if (
			_active_vehicle == _hq179
			or _active_vehicle == _csb8002
			or _active_vehicle == _csb8005
			or _active_vehicle == _ssn189
			or _active_vehicle == _cq_boat
			or _active_vehicle == _csb_rhib_cano
			or _active_vehicle == _csb8005_rhib
			or _active_vehicle == _hq179_boat
			or _active_vehicle == _commander_jeep
			or _active_vehicle == _kamaz_truck
			or _active_vehicle == _helicopter
		) and _active_vehicle is Node3D:
			return (_active_vehicle as Node3D).global_position
		if _active_vehicle is Node3D:
			return (_active_vehicle as Node3D).global_position
	if _player != null and is_instance_valid(_player):
		return _player.global_position
	return Vector3(118.0, 2.95, -118.5)


func get_active_vessel_info() -> Dictionary:
	var pos := get_active_player_world_pos()
	var vid := "foot"
	var vname := "Thủ Trưởng Quốc Thông"
	var draft_m := 0.0
	var max_kmh := 6.5
	var spd_kmh := 0.0
	var yaw := 0.0
	var can_gps := false
	var can_rth := false

	if _active_vehicle != null and is_instance_valid(_active_vehicle):
		if _active_vehicle == _hq179 and _hq179 != null:
			vid = "hq179"
			vname = "Kỳ Hạm HQ-179"
			draft_m = 4.5
			max_kmh = 54.6
			var h_hydro: Variant = _hq179.get("_hydro")
			if h_hydro != null and h_hydro is Object:
				spd_kmh = absf(float((h_hydro as Object).get("surge_mps"))) * GameState.MPS_TO_KMH
			yaw = float(_hq179.get("_yaw"))
			can_gps = true
			can_rth = true
		elif _active_vehicle == _csb8002 and _csb8002 != null:
			vid = "csb8002"
			vname = "Tàu CSB 8002"
			draft_m = 3.4
			max_kmh = 52.2
			spd_kmh = absf(float(_csb8002.get("_speed_mps"))) * GameState.MPS_TO_KMH
			yaw = float(_csb8002.get("_yaw"))
			can_gps = true
			can_rth = true
		elif _active_vehicle == _csb8005 and _csb8005 != null:
			vid = "csb8005"
			vname = "Tàu CSB 8005"
			draft_m = 3.6
			max_kmh = 49.7
			spd_kmh = absf(float(_csb8005.get("_speed_mps"))) * GameState.MPS_TO_KMH
			yaw = float(_csb8005.get("_yaw"))
			can_gps = true
			can_rth = true
		elif _active_vehicle == _ssn189 and _ssn189 != null:
			vid = "kilo636"
			vname = "Tàu Ngầm Kilo 636"
			draft_m = 6.0
			max_kmh = 59.5
			spd_kmh = absf(float(_ssn189.get("_speed_mps"))) * GameState.MPS_TO_KMH
			yaw = float(_ssn189.get("_yaw"))
			can_gps = true
			can_rth = true
		elif _active_vehicle == _cq_boat and _cq_boat != null:
			vid = "cq01"
			vname = "Xuồng CQ-01"
			draft_m = 0.8
			max_kmh = 66.7
			spd_kmh = absf(float(_cq_boat.get("_speed_mps"))) * GameState.MPS_TO_KMH
			yaw = float(_cq_boat.get("_yaw"))
			can_gps = true
			can_rth = true
		elif _active_vehicle == _csb_rhib_cano and _csb_rhib_cano != null:
			vid = "rhib"
			vname = "Xuồng CSB 8002-01"
			draft_m = 0.8
			max_kmh = 64.8
			spd_kmh = absf(float(_csb_rhib_cano.get("_speed_mps"))) * GameState.MPS_TO_KMH
			yaw = float(_csb_rhib_cano.get("_yaw"))
			can_gps = true
			can_rth = true
		elif _active_vehicle == _csb8005_rhib and _csb8005_rhib != null:
			vid = "rhib8005"
			vname = "Xuồng CSB 8005-01"
			draft_m = 0.8
			max_kmh = 64.8
			spd_kmh = absf(float(_csb8005_rhib.get("_speed_mps"))) * GameState.MPS_TO_KMH
			yaw = float(_csb8005_rhib.get("_yaw"))
			can_gps = true
			can_rth = true
		elif _active_vehicle == _hq179_boat and _hq179_boat != null:
			vid = "hq179_boat"
			vname = "Xuồng HQ-179-01"
			draft_m = 0.8
			max_kmh = 68.4
			spd_kmh = absf(float(_hq179_boat.get("_speed_mps"))) * GameState.MPS_TO_KMH
			yaw = float(_hq179_boat.get("_yaw"))
			can_gps = true
			can_rth = true
		elif _active_vehicle == _commander_jeep and _commander_jeep != null:
			vid = "jeep"
			vname = "Xe UAZ-469"
			draft_m = 0.0
			max_kmh = 63.0
			spd_kmh = absf(float(_commander_jeep.get("_speed_kmh")))
			var j_fwd := _commander_jeep.global_transform.basis.z
			yaw = atan2(-j_fwd.x, -j_fwd.z)
			can_gps = _is_active_vehicle_in_chauffeur_mode()
			can_rth = false
		elif _active_vehicle == _kamaz_truck and _kamaz_truck != null:
			vid = "kamaz"
			vname = "Xe KamAZ-65224"
			draft_m = 0.0
			max_kmh = 45.0
			if _kamaz_truck.has_method("get_speed_kmh"):
				spd_kmh = absf(float(_kamaz_truck.call("get_speed_kmh")))
			var k_fwd := _kamaz_truck.global_transform.basis.z
			yaw = atan2(-k_fwd.x, -k_fwd.z)
			can_gps = false
			can_rth = false
		elif _active_vehicle == _helicopter and _helicopter != null:
			vid = "ec225"
			vname = "Trực Thăng EC-225"
			draft_m = 0.0
			max_kmh = 195.0
			spd_kmh = absf(float(_helicopter.get("_cur_speed_mps"))) * GameState.MPS_TO_KMH
			yaw = float(_helicopter.get("_cur_yaw"))
			can_gps = false
			can_rth = false
		elif _active_vehicle is Node3D:
			yaw = (_active_vehicle as Node3D).rotation.y
	elif _player != null and is_instance_valid(_player):
		yaw = _player.rotation.y
		if _player is CharacterBody3D:
			var pv := (_player as CharacterBody3D).velocity
			spd_kmh = Vector2(pv.x, pv.z).length() * GameState.MPS_TO_KMH

	if not is_finite(spd_kmh) or absf(spd_kmh) < 0.05:
		spd_kmh = 0.0

	_active_vessel_info_cache["id"] = vid
	_active_vessel_info_cache["name"] = vname
	_active_vessel_info_cache["draft_m"] = draft_m
	_active_vessel_info_cache["max_speed_kmh"] = max_kmh
	_active_vessel_info_cache["speed_kmh"] = spd_kmh
	_active_vessel_info_cache["yaw"] = yaw
	_active_vessel_info_cache["pos"] = pos
	_active_vessel_info_cache["can_gps_sail"] = can_gps
	_active_vessel_info_cache["can_rth"] = can_rth
	return _active_vessel_info_cache


func _push_live_player_pos_to_tablet() -> void:
	if _tablet == null or not is_instance_valid(_tablet):
		return
	var info := get_active_vessel_info()
	var live_pos: Vector3 = info["pos"] as Vector3
	var live_yaw: float = float(info["yaw"])
	if _tablet.has_method("set_live_player_world_pos"):
		_tablet.call("set_live_player_world_pos", live_pos, live_yaw, info)
	var map_canvas: Variant = _tablet.get("_map_canvas")
	if map_canvas != null and map_canvas is Object and is_instance_valid(map_canvas as Object):
		(map_canvas as Object).set("player_pos", live_pos)


func _on_tablet_sail_to_gps_requested(world_xz: Vector2, label: String) -> void:
	if not world_xz.is_finite():
		return
	var pin_label := label.strip_edges()
	if pin_label.is_empty():
		pin_label = "Tọa độ GPS (%.0f, %.0f)" % [world_xz.x, world_xz.y]
	var pin_y := 2.52 if _active_vehicle == _commander_jeep else 0.0
	var pin_pos := Vector3(world_xz.x, pin_y, world_xz.y)

	_suppress_gps_changed_hook = true
	GameState.set_gps_pin(pin_label, pin_pos, "gps")
	_suppress_gps_changed_hook = false

	var dispatched := false
	var veh_name := ""
	if _active_vehicle != null and is_instance_valid(_active_vehicle):
		if _is_active_vehicle_in_chauffeur_mode():
			if _active_vehicle.has_method("set_chauffeur_destination"):
				if bool(_active_vehicle.call("set_chauffeur_destination", pin_pos, pin_label, -1)):
					dispatched = true
					if _hud != null and _active_vehicle.has_method("get_orderly_status_text"):
						_hud.set_chauffeur_status(str(_active_vehicle.call("get_orderly_status_text")), -1)
					if _active_vehicle == _commander_jeep:
						veh_name = "Xe UAZ-469"
					elif _active_vehicle == _csb_rhib_cano:
						veh_name = "Xuồng CSB 8002-01"
					elif _active_vehicle == _csb8005_rhib:
						veh_name = "Xuồng CSB 8005-01"
					elif _active_vehicle == _hq179_boat:
						veh_name = "Xuồng HQ-179-01"
					else:
						veh_name = "Phương tiện công vụ"
		elif _active_vehicle == _hq179 and _hq179 != null:
			if _fleet_cmd_mgr != null and is_instance_valid(_fleet_cmd_mgr) and _fleet_cmd_mgr.has_method("clear_ship_orders"):
				_fleet_cmd_mgr.call("clear_ship_orders", "hq179")
			if _hq179.has_method("start_gps_autopilot"):
				_hq179.call("start_gps_autopilot", world_xz, pin_label)
				dispatched = true
			elif _hq179.has_method("command_goto_world_xz"):
				_hq179.call("command_goto_world_xz", world_xz)
				dispatched = true
			veh_name = "Kỳ Hạm HQ-179"
		elif _active_vehicle == _csb8002 and _csb8002 != null:
			if _fleet_cmd_mgr != null and is_instance_valid(_fleet_cmd_mgr) and _fleet_cmd_mgr.has_method("clear_ship_orders"):
				_fleet_cmd_mgr.call("clear_ship_orders", "csb8002")
			if _csb8002.has_method("start_gps_autopilot"):
				_csb8002.call("start_gps_autopilot", world_xz, pin_label, false)
				dispatched = true
			elif _csb8002.has_method("command_goto_world_xz"):
				_csb8002.call("command_goto_world_xz", world_xz)
				dispatched = true
			veh_name = "Tàu CSB 8002"
		elif _active_vehicle == _csb8005 and _csb8005 != null:
			if _fleet_cmd_mgr != null and is_instance_valid(_fleet_cmd_mgr) and _fleet_cmd_mgr.has_method("clear_ship_orders"):
				_fleet_cmd_mgr.call("clear_ship_orders", "csb8005")
			if _csb8005.has_method("start_gps_autopilot"):
				_csb8005.call("start_gps_autopilot", world_xz, pin_label, false)
				dispatched = true
			elif _csb8005.has_method("command_goto_world_xz"):
				_csb8005.call("command_goto_world_xz", world_xz)
				dispatched = true
			veh_name = "Tàu CSB 8005"
		elif _active_vehicle == _ssn189 and _ssn189 != null:
			if _fleet_cmd_mgr != null and is_instance_valid(_fleet_cmd_mgr) and _fleet_cmd_mgr.has_method("clear_ship_orders"):
				_fleet_cmd_mgr.call("clear_ship_orders", "kilo636")
			if _ssn189.has_method("start_gps_autopilot"):
				_ssn189.call("start_gps_autopilot", world_xz, pin_label)
				dispatched = true
			elif _ssn189.has_method("command_goto_world_xz"):
				_ssn189.call("command_goto_world_xz", world_xz)
				dispatched = true
			veh_name = "Tàu Ngầm Kilo 636"
		elif _active_vehicle == _cq_boat and _cq_boat != null:
			if _cq_boat.has_method("start_gps_autopilot"):
				_cq_boat.call("start_gps_autopilot", world_xz, pin_label)
				dispatched = true
			veh_name = "Xuồng CQ-01"
		elif _active_vehicle == _csb_rhib_cano and _csb_rhib_cano != null:
			if _csb_rhib_cano.has_method("drive_to_gps"):
				dispatched = bool(_csb_rhib_cano.call("drive_to_gps"))
			veh_name = "Xuồng CSB 8002-01"
		elif _active_vehicle == _csb8005_rhib and _csb8005_rhib != null:
			if _csb8005_rhib.has_method("drive_to_gps"):
				dispatched = bool(_csb8005_rhib.call("drive_to_gps"))
			veh_name = "Xuồng CSB 8005-01"
		elif _active_vehicle == _hq179_boat and _hq179_boat != null:
			if _hq179_boat.has_method("drive_to_gps"):
				dispatched = bool(_hq179_boat.call("drive_to_gps"))
			veh_name = "Xuồng HQ-179-01"

	if _tablet != null and is_instance_valid(_tablet) and _tablet.is_tablet_open():
		_tablet.close_tablet()

	if _hud != null and is_instance_valid(_hud):
		if dispatched:
			_hud.show_toast("[GPS · TỰ HÀNH] %s đang cơ động tới %s (%.0f, %.0f)!" % [veh_name, pin_label, world_xz.x, world_xz.y], 4.8, "gps", "player")
		else:
			_hud.show_toast("[GPS] Đã ghim tọa độ %s (%.0f, %.0f)!" % [pin_label, world_xz.x, world_xz.y], 4.2, "gps", "player")


func _get_fleet_cmd_mgr_node() -> Node:
	if _fleet_cmd_mgr != null and is_instance_valid(_fleet_cmd_mgr):
		return _fleet_cmd_mgr
	var tree := get_tree()
	if tree != null:
		return tree.get_first_node_in_group("fleet_command_manager")
	return null


func _on_tablet_ship_action_requested(ship_id: String, action_id: String) -> void:
	var sid := ship_id.strip_edges().to_lower()
	var aid := action_id.strip_edges().to_lower()
	if sid.is_empty() or aid.is_empty():
		return

	match aid:
		"rth", "return", "dock", "return_mothership":
			var fcm := _get_fleet_cmd_mgr_node()
			match sid:
				"hq179", "hq-179", "hq_179", "flagship":
					if fcm != null and fcm.has_method("clear_ship_orders"):
						fcm.call("clear_ship_orders", "hq179")
					if _hq179 != null and is_instance_valid(_hq179) and _hq179.has_method("command_return_to_harbor"):
						_hq179.call("command_return_to_harbor")
					IslandCommandManager.invalidate_fleet_snapshot()
					IslandCommandManager.fleet_status_changed.emit()
					if _hud != null:
						_hud.show_toast("[KỲ HẠM HQ-179] Lệnh quay về neo Cầu Cảng Kỳ Hạm (433, 65)!", 4.5, "anchor", "player")
				"csb8002", "csb-8002", "csb_8002", "hq015", "csb":
					if fcm != null and fcm.has_method("clear_ship_orders"):
						fcm.call("clear_ship_orders", "csb8002")
					if _csb8002 != null and is_instance_valid(_csb8002) and _csb8002.has_method("start_autopilot_patrol"):
						_csb8002.call("start_autopilot_patrol", "return")
					IslandCommandManager.invalidate_fleet_snapshot()
					IslandCommandManager.fleet_status_changed.emit()
					if _hud != null:
						_hud.show_toast("[CSB 8002] Lệnh quay về cập Cầu Cảng 3 Đông (236.5, 58.0)!", 4.5, "anchor", "player")
				"csb8005", "csb-8005", "csb_8005", "opv1800":
					if fcm != null and fcm.has_method("clear_ship_orders"):
						fcm.call("clear_ship_orders", "csb8005")
					if _csb8005 != null and is_instance_valid(_csb8005) and _csb8005.has_method("start_autopilot_patrol"):
						_csb8005.call("start_autopilot_patrol", "return")
					IslandCommandManager.invalidate_fleet_snapshot()
					IslandCommandManager.fleet_status_changed.emit()
					if _hud != null:
						_hud.show_toast("[CSB 8005] Lệnh quay về cập Cầu Cảng 3 Tây (199.5, 58.0)!", 4.5, "anchor", "player")
				"kilo636", "kilo-636", "kilo_636", "ssn189", "hq182", "hq-182", "sub":
					if fcm != null and fcm.has_method("clear_ship_orders"):
						fcm.call("clear_ship_orders", "kilo636")
					if _ssn189 != null and is_instance_valid(_ssn189) and _ssn189.has_method("recall_to_berth"):
						_ssn189.call("recall_to_berth")
					IslandCommandManager.invalidate_fleet_snapshot()
					IslandCommandManager.fleet_status_changed.emit()
					if _hud != null:
						_hud.show_toast("[KILO 636] Lệnh thu hồi về neo Cầu Nhánh 2 Tây (133.5, 58.0)!", 4.5, "anchor", "player")
				"cq01", "cq-01", "cq_boat":
					if _cq_boat != null and is_instance_valid(_cq_boat) and _cq_boat.has_method("start_auto_dock"):
						_cq_boat.call("start_auto_dock")
					if _hud != null:
						_hud.show_toast("[XUỒNG CQ-01] Lệnh tự động quay về neo Bến Xuồng Bắc!", 4.2, "anchor", "player")
				"rhib", "csb_rhib", "csb_rhib_cano":
					if _csb_rhib_cano != null and is_instance_valid(_csb_rhib_cano):
						if _csb_rhib_cano.has_method("command_return_to_mothership"):
							_csb_rhib_cano.call("command_return_to_mothership")
						elif _csb_rhib_cano.has_method("trigger_action"):
							_csb_rhib_cano.call("trigger_action", "return_mothership")
					IslandCommandManager.invalidate_fleet_snapshot()
					IslandCommandManager.fleet_status_changed.emit()
					if _hud != null:
						_hud.show_toast("[XUỒNG CSB 8002-01] Lệnh tự động quay về mạn trái tàu CSB 8002!", 4.2, "anchor", "player")
				"rhib8005", "csb8005_rhib":
					if _csb8005_rhib != null and is_instance_valid(_csb8005_rhib):
						if _csb8005_rhib.has_method("command_return_to_mothership"):
							_csb8005_rhib.call("command_return_to_mothership")
						elif _csb8005_rhib.has_method("trigger_action"):
							_csb8005_rhib.call("trigger_action", "return_mothership")
					IslandCommandManager.invalidate_fleet_snapshot()
					IslandCommandManager.fleet_status_changed.emit()
					if _hud != null:
						_hud.show_toast("[XUỒNG CSB 8005-01] Lệnh tự động quay về mạn tàu CSB 8005!", 4.2, "anchor", "player")
				"hq179_boat":
					if _hq179_boat != null and is_instance_valid(_hq179_boat):
						if _hq179_boat.has_method("command_return_to_mothership"):
							_hq179_boat.call("command_return_to_mothership")
						elif _hq179_boat.has_method("trigger_action"):
							_hq179_boat.call("trigger_action", "return_mothership")
					IslandCommandManager.invalidate_fleet_snapshot()
					IslandCommandManager.fleet_status_changed.emit()
					if _hud != null:
						_hud.show_toast("[XUỒNG HQ-179-01] Lệnh tự động quay về khoang mạn trái HQ-179!", 4.2, "anchor", "player")
		"patrol":
			match sid:
				"hq179", "hq-179", "hq_179", "flagship":
					IslandCommandManager.issue_fleet_order("hq179", "patrol")
				"csb8002", "csb-8002", "csb_8002", "hq015", "csb":
					IslandCommandManager.issue_fleet_order("csb8002", "patrol")
				"csb8005", "csb-8005", "csb_8005", "opv1800":
					IslandCommandManager.issue_fleet_order("csb8005", "patrol")
				"kilo636", "kilo-636", "kilo_636", "ssn189", "hq182", "hq-182", "sub":
					IslandCommandManager.issue_fleet_order("ssn189", "north_patrol")
				"casa212":
					IslandCommandManager.issue_fleet_order("casa212", "recon")
				"c295_aewc":
					IslandCommandManager.issue_fleet_order("c295_aewc", "scramble")
				"c295m":
					IslandCommandManager.issue_fleet_order("c295m", "supply")
				"dk1_heli":
					IslandCommandManager.issue_fleet_order("dk1_heli", "supply")
		"board":
			var can_board := true
			if sid in ["rhib", "csb_rhib", "csb_rhib_cano"]:
				can_board = _csb_rhib_cano != null and is_instance_valid(_csb_rhib_cano) and _csb_rhib_cano.is_deployed()
			elif sid in ["rhib8005", "csb8005_rhib"]:
				can_board = _csb8005_rhib != null and is_instance_valid(_csb8005_rhib) and _csb8005_rhib.is_deployed()
			elif sid == "hq179_boat":
				can_board = _hq179_boat != null and is_instance_valid(_hq179_boat) and _hq179_boat.is_deployed()
			if can_board and not InteriorManager.is_transitioning and _tablet != null and is_instance_valid(_tablet) and _tablet.is_tablet_open():
				_tablet.close_tablet()
			match sid:
				"hq179", "hq-179", "hq_179", "flagship":
					await _command_direct_board_ship("hq179")
				"csb8002", "csb-8002", "csb_8002", "hq015", "csb":
					await _command_direct_board_ship("csb8002")
				"csb8005", "csb-8005", "csb_8005", "opv1800":
					await _command_direct_board_ship("csb8005")
				"kilo636", "kilo-636", "kilo_636", "ssn189", "hq182", "hq-182", "sub":
					await _command_direct_board_ship("kilo636")
				"cq01", "cq-01", "cq_boat":
					await _command_direct_board_ship("cq01")
				"rhib", "csb_rhib", "csb_rhib_cano":
					await _command_direct_board_ship("rhib")
				"rhib8005", "csb8005_rhib":
					await _command_direct_board_ship("rhib8005")
				"hq179_boat":
					await _command_direct_board_ship("hq179_boat")
		"focus":
			var focus_label := ship_id
			var focus_xz := Vector2.ZERO
			var has_pos := false
			match sid:
				"hq179", "hq-179", "hq_179", "flagship":
					focus_label = "Kỳ Hạm HQ-179"
					if _hq179 != null and is_instance_valid(_hq179):
						focus_xz = Vector2(_hq179.global_position.x, _hq179.global_position.z)
						has_pos = true
				"csb8002", "csb-8002", "csb_8002", "hq015", "csb":
					focus_label = "Tàu CSB 8002"
					if _csb8002 != null and is_instance_valid(_csb8002):
						focus_xz = Vector2(_csb8002.global_position.x, _csb8002.global_position.z)
						has_pos = true
				"csb8005", "csb-8005", "csb_8005", "opv1800":
					focus_label = "Tàu CSB 8005"
					if _csb8005 != null and is_instance_valid(_csb8005):
						focus_xz = Vector2(_csb8005.global_position.x, _csb8005.global_position.z)
						has_pos = true
				"kilo636", "kilo-636", "kilo_636", "ssn189", "hq182", "hq-182", "sub":
					focus_label = "Tàu Ngầm Kilo 636"
					if _ssn189 != null and is_instance_valid(_ssn189):
						focus_xz = Vector2(_ssn189.global_position.x, _ssn189.global_position.z)
						has_pos = true
				"cq01", "cq-01", "cq_boat":
					focus_label = "Xuồng CQ-01"
					if _cq_boat != null and is_instance_valid(_cq_boat):
						focus_xz = Vector2(_cq_boat.global_position.x, _cq_boat.global_position.z)
						has_pos = true
				"rhib", "csb_rhib", "csb_rhib_cano":
					focus_label = "Xuồng CSB 8002-01"
					if _csb_rhib_cano != null and is_instance_valid(_csb_rhib_cano):
						focus_xz = Vector2(_csb_rhib_cano.global_position.x, _csb_rhib_cano.global_position.z)
						has_pos = true
				"rhib8005", "csb8005_rhib":
					focus_label = "Xuồng CSB 8005-01"
					if _csb8005_rhib != null and is_instance_valid(_csb8005_rhib):
						focus_xz = Vector2(_csb8005_rhib.global_position.x, _csb8005_rhib.global_position.z)
						has_pos = true
				"hq179_boat":
					focus_label = "Xuồng HQ-179-01"
					if _hq179_boat != null and is_instance_valid(_hq179_boat):
						focus_xz = Vector2(_hq179_boat.global_position.x, _hq179_boat.global_position.z)
						has_pos = true
				"express", "express_ferry":
					focus_label = "Trường Sa Express"
					if _surface_fleet != null and is_instance_valid(_surface_fleet) and _surface_fleet.has_method("get_express_ferry_pos_xz"):
						focus_xz = _surface_fleet.call("get_express_ferry_pos_xz") as Vector2
						has_pos = true
				"hq561", "hq571":
					focus_label = "Tàu HQ-571"
					if _surface_fleet != null and is_instance_valid(_surface_fleet) and _surface_fleet.has_method("get_hq561_pos_xz"):
						focus_xz = _surface_fleet.call("get_hq561_pos_xz") as Vector2
						has_pos = true
				"uav01":
					focus_label = "UAV-01 Trinh Sát"
					if _airfield_uav != null and is_instance_valid(_airfield_uav) and _airfield_uav.has_method("get_aircraft_world_pos"):
						var up := _airfield_uav.call("get_aircraft_world_pos") as Vector3
						focus_xz = Vector2(up.x, up.z)
						has_pos = true
				"ec225":
					focus_label = "Trực Thăng EC-225"
					if _helicopter != null and is_instance_valid(_helicopter):
						focus_xz = Vector2(_helicopter.global_position.x, _helicopter.global_position.z)
						has_pos = true
				"casa212":
					focus_label = "CASA-212 8981"
					if _casa212 != null and is_instance_valid(_casa212):
						var cp := _casa212.get_aircraft_world_pos()
						focus_xz = Vector2(cp.x, cp.z)
						has_pos = true
			var fmsg := (
				"[HẢI ĐỒ] Đang định vị %s tại tọa độ (%.0f, %.0f)!" % [focus_label, focus_xz.x, focus_xz.y]
				if has_pos
				else "[HẢI ĐỒ] Đang theo dõi đơn vị %s trên bản đồ tác chiến." % focus_label
			)
			if _tablet != null and is_instance_valid(_tablet):
				if has_pos:
					var mc: Variant = _tablet.get("_map_canvas")
					if mc != null and is_instance_valid(mc) and mc.has_method("focus_world_pos"):
						mc.call("focus_world_pos", focus_xz)
				if _tablet.has_method("show_map_hint"):
					_tablet.call("show_map_hint", fmsg)
			if _hud != null:
				_hud.show_toast(fmsg, 3.8, "gps", "player")


func _on_marine_gps_pin_needed() -> void:
	var already_open_tab0: bool = (
		_tablet != null
		and is_instance_valid(_tablet)
		and _tablet.is_tablet_open()
		and int(_tablet.get("_active_tab")) == 0
	)
	if not already_open_tab0:
		_open_tablet_tab(0)
	else:
		_push_live_player_pos_to_tablet()
	var msg := "Hãy chạm chọn điểm trên biển và bấm Ghim GPS!"
	if _tablet != null and _tablet.has_method("show_map_hint"):
		_tablet.call("show_map_hint", msg)
	if _hud != null:
		_hud.show_toast(msg, 4.5, "gps", "player")


func _on_gps_changed(active: bool, label: String, world_pos: Vector3) -> void:
	if _suppress_gps_changed_hook:
		return
	if active and _is_active_vehicle_in_chauffeur_mode():
		var lbl := label if not label.is_empty() else "Điểm GPS đã ghim"
		if bool(_active_vehicle.call("set_chauffeur_destination", world_pos, lbl, -1)):
			_hud.set_chauffeur_status(str(_active_vehicle.call("get_orderly_status_text")), -1)
	elif active and (_active_vehicle == _csb8002 or _active_vehicle == _csb8005 or _active_vehicle == _ssn189 or _active_vehicle == _cq_boat or _active_vehicle == _csb_rhib_cano or _active_vehicle == _csb8005_rhib or _active_vehicle == _hq179 or _active_vehicle == _hq179_boat):
		var hint := "Đã ghim GPS! Bấm nút [Chạy GPS] trên bảng lái để tàu tự hành tới điểm đã chọn."
		if _tablet != null and _tablet.has_method("show_map_hint"):
			_tablet.call("show_map_hint", hint)
		if _hud != null:
			_hud.show_toast(hint, 5.0, "gps", "player")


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
	if _hud.has_method("set_hq_chairman_idle_convene"):
		var is_chair: bool = (str(seat_info.get("slot_name", "")) == "hq_meeting_chair")
		var debate_open: bool = _hud.has_method("is_hq_debate_bar_open") and bool(_hud.call("is_hq_debate_bar_open"))
		_hud.call("set_hq_chairman_idle_convene", is_chair and not debate_open)
	_hud.set_hud_mode("sit_chill")
	if _player != null:
		_player.suppress_weather_hotkey_g = true


func _on_sit_chill_ended(_stand_pos: Vector3) -> void:
	if _hud != null and is_instance_valid(_hud):
		if _hud.has_method("close_hq_debate_bar") and _hud.has_method("is_hq_debate_bar_open") and bool(_hud.call("is_hq_debate_bar_open")):
			_hud.call("close_hq_debate_bar", false)
		if _hud.has_method("set_hq_chairman_idle_convene"):
			_hud.call("set_hq_chairman_idle_convene", false)
	_exit_hq_meeting_3d_view(false)
	if _player != null:
		_player.suppress_weather_hotkey_g = false
	if GameState.cinematic_playing:
		return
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


func _enter_hq_meeting_chair() -> void:
	if _sit_chill == null or not is_instance_valid(_sit_chill) or _hud == null or not is_instance_valid(_hud):
		return
	var meeting_busy: bool = false
	if _meeting_mgr != null and is_instance_valid(_meeting_mgr) and _meeting_mgr.has_method("get_meeting_state"):
		var ms_v: Variant = _meeting_mgr.call("get_meeting_state")
		if ms_v is Dictionary:
			var ms_d := ms_v as Dictionary
			meeting_busy = bool(ms_d.get("active", false)) or bool(ms_d.get("reminding", false))

	# 1. Always seat Dai Ta Quoc Thong genuinely in the 2nd-floor Chairman Chair from ANY direction!
	if not _sit_chill.is_sitting():
		_sit_chill.sit_on_anchor("hq_meeting_chair", meeting_busy)

	var hq_room := InteriorManager.current_room if (InteriorManager != null and InteriorManager.is_inside_interior and InteriorManager.current_building_id == "hq_command") else null
	if meeting_busy and _meeting_mgr != null and is_instance_valid(_meeting_mgr) and _meeting_mgr.has_method("start_live_debate_session"):
		var st_v: Variant = _meeting_mgr.call("start_live_debate_session")
		var dstate: Dictionary = st_v as Dictionary if st_v is Dictionary else {}
		if not dstate.is_empty() and bool(dstate.get("active", false)):
			if _hud.has_method("set_hq_chairman_idle_convene"):
				_hud.call("set_hq_chairman_idle_convene", false)
			var chill_cam := _sit_chill.get_chill_camera()
			if chill_cam != null and is_instance_valid(chill_cam):
				chill_cam.current = false
			if hq_room != null and is_instance_valid(hq_room):
				if hq_room.has_method("enter_meeting_3d_camera"):
					hq_room.call("enter_meeting_3d_camera", str(dstate.get("speaker_npc_id", "")), str(dstate.get("camera_mode", "wide")))
				if hq_room.has_method("update_meeting_projection_debate"):
					hq_room.call("update_meeting_projection_debate", dstate)
			if _hud.has_method("open_hq_debate_bar"):
				_hud.call("open_hq_debate_bar", dstate)
			return

	# Idle state: seated genuinely in Chairman Chair with compact "Triệu tập Họp ngay" button!
	if _hud.has_method("set_hq_chairman_idle_convene"):
		_hud.call("set_hq_chairman_idle_convene", true)


func _on_hud_meeting_debate_focus_changed(speaker_npc_id: String, cam_mode: String, state: Dictionary) -> void:
	if InteriorManager == null or not InteriorManager.is_inside_interior or InteriorManager.current_building_id != "hq_command":
		return
	var hq_room := InteriorManager.current_room
	if hq_room == null or not is_instance_valid(hq_room):
		return
	if _sit_chill != null and is_instance_valid(_sit_chill):
		if not _sit_chill.is_sitting():
			_sit_chill.sit_on_anchor("hq_meeting_chair", true)
		var chill_cam := _sit_chill.get_chill_camera()
		if chill_cam != null and is_instance_valid(chill_cam):
			chill_cam.current = false
	if _hud != null and is_instance_valid(_hud) and _hud.has_method("set_hq_chairman_idle_convene"):
		_hud.call("set_hq_chairman_idle_convene", false)
	if hq_room.has_method("enter_meeting_3d_camera"):
		hq_room.call("enter_meeting_3d_camera", speaker_npc_id, cam_mode)
	if hq_room.has_method("update_meeting_projection_debate"):
		hq_room.call("update_meeting_projection_debate", state)


func _exit_hq_meeting_3d_view(restore_chair_cam: bool = true) -> void:
	var hq_room: Node3D = null
	if InteriorManager != null and InteriorManager.is_inside_interior and InteriorManager.current_building_id == "hq_command":
		hq_room = InteriorManager.current_room
	if hq_room != null and is_instance_valid(hq_room) and hq_room.has_method("exit_meeting_3d_camera"):
		hq_room.call("exit_meeting_3d_camera")
	if restore_chair_cam and _sit_chill != null and is_instance_valid(_sit_chill) and _sit_chill.is_sitting():
		var chill_cam := _sit_chill.get_chill_camera()
		if chill_cam != null and is_instance_valid(chill_cam):
			if InteriorManager != null and InteriorManager.is_live_layer_isolation_active():
				chill_cam.cull_mask = 2
				if hq_room != null and is_instance_valid(hq_room) and hq_room.has_method("get_camera_environment"):
					chill_cam.environment = hq_room.call("get_camera_environment") as Environment
			chill_cam.top_level = false
			chill_cam.position = Vector3.ZERO
			chill_cam.rotation = Vector3.ZERO
			chill_cam.current = true
			chill_cam.make_current()
		if _hud != null and is_instance_valid(_hud):
			var seat_d: Dictionary = _sit_chill.get_current_seat_info()
			if _hud.has_method("set_hq_chairman_idle_convene"):
				_hud.call("set_hq_chairman_idle_convene", str(seat_d.get("slot_name", "")) == "hq_meeting_chair")
			_hud.set_hud_mode("sit_chill")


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

	var prev_d := _defense_hud != null and is_instance_valid(_defense_hud) and _defense_hud.visible
	var prev_p := _perf_analog_hud != null and _perf_analog_hud.visible
	_hud.set_hud_hidden_for_capture(true)
	if _defense_hud != null and is_instance_valid(_defense_hud):
		_defense_hud.visible = false
	if _perf_analog_hud != null:
		_perf_analog_hud.visible = false
	await get_tree().process_frame
	await get_tree().process_frame
	if not is_inside_tree():
		_capturing_photo = false
		return

	var img: Image = null
	if DisplayServer.get_name() != "headless":
		var vp_tex := get_viewport().get_texture()
		if vp_tex != null:
			img = vp_tex.get_image()
	var restore_blocked := (
		GameState.title_screen_open
		or GameState.cinematic_playing
		or GameState.tablet_open
		or GameState.modal_open
		or GameState.photo_mode_open
		or _is_oil_scada_open()
		or _is_hq_cctv_open()
		or _aircraft_observer_active
		or _exercise_cam_active
		or _field_op_cam_active
		or not _active_aerial_mode.is_empty()
		or _is_hq179_cic_live_cam_active()
	)
	_hud.set_hud_hidden_for_capture(false)
	if GameState.title_screen_open or GameState.cinematic_playing or _is_binoculars_open():
		_hud.visible = false
	if _defense_hud != null and is_instance_valid(_defense_hud):
		_defense_hud.visible = prev_d and not restore_blocked and (_defense_hud.is_console_open() or _defense_hud.is_live_cam_open())
	if _perf_analog_hud != null:
		_perf_analog_hud.visible = prev_p and not GameState.title_screen_open and not GameState.cinematic_playing
	if not restore_blocked:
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
			_hud.show_toast("[MÁY ẢNH] Đã chụp ảnh khoảnh khắc Trường Sa vào Album Thủ Trưởng Quốc Thông (%s)!" % fname, 4.0, "", "player")
		else:
			_hud.show_toast("[MÁY ẢNH] Đã ghi nhận khung hình Trường Sa!", 3.2, "", "player")
	else:
		_hud.show_toast("[MÁY ẢNH] Đã ghi nhận khung hình thư giãn Trường Sa!", 3.2, "", "player")
	_capturing_photo = false


func _exit_active_vehicle(force: bool = false) -> bool:
	_close_binoculars_if_open()
	_on_hud_sprint_toggled(false)
	if _active_vehicle == null or not is_instance_valid(_active_vehicle):
		_active_vehicle = null
		return false
	if not _active_aerial_mode.is_empty():
		exit_active_aerial_mode(true)
	_touch_move_cache = Vector2.ZERO
	var exit_pos := Vector3.ZERO
	var exit_yaw := NAN
	if _active_vehicle == _ssn189:
		exit_pos = _ssn189.exit_vehicle(force)
	elif _active_vehicle == _hq179:
		_close_hq179_cic_live_cam_if_active()
		if _hq179 != null and is_instance_valid(_hq179) and _hq179.has_method("exit_cic_live_cam"):
			_hq179.call("exit_cic_live_cam")
		_modal_saved_vehicle_hud = false
		_modal_saved_sub_hud = false
		_modal_saved_csb_hud = false
		_modal_saved_hq179_hud = false
		var res_v: Variant = _hq179.exit_vehicle(force)
		if res_v is Dictionary:
			var rd := res_v as Dictionary
			var ep_v: Variant = rd.get("exit_pos", Vector3.INF)
			exit_pos = ep_v as Vector3 if ep_v is Vector3 else Vector3.INF
			if rd.has("exit_yaw"):
				exit_yaw = float(rd["exit_yaw"])
		elif res_v is Vector3:
			exit_pos = res_v as Vector3
		else:
			exit_pos = Vector3.INF
	elif _active_vehicle == _helicopter:
		exit_pos = _helicopter.exit_vehicle(force)
		if not force and _csb8005 != null and is_instance_valid(_csb8005) and _csb8005.has_method("is_player_controlling") and bool(_csb8005.call("is_player_controlling")):
			_active_vehicle = _csb8005
			_modal_saved_vehicle_hud = false
			_modal_saved_sub_hud = false
			_modal_saved_csb_hud = false
			_modal_saved_hq179_hud = false
			_player.suppress_weather_hotkey_g = false
			_vehicle_hud.hide_hud()
			_sub_hud.hide_hud()
			if _hq179_hud != null:
				_hq179_hud.hide_hud()
			if _csb8002 != null and is_instance_valid(_csb8002):
				_csb8002.set_hud(null)
			if _csb8002_hud != null:
				_csb8005.set_hud(_csb8002_hud)
				_csb8002_hud.show_for_vessel(_csb8005)
			_sync_csb8002_rhib_hud_state()
			_hud.set_hud_mode("onboard_walk")
			_last_prompt_visible = false
			_last_prompt_text = ""
			GameState.has_interact_prompt = false
			_hud.set_interact_prompt("", false)
			_sync_atmosphere(true)
			return true
	else:
		exit_pos = _active_vehicle.call("exit_vehicle")
	if not exit_pos.is_finite():
		return false
	exit_pos = _sanitize_disembark_pos(exit_pos)
	_active_vehicle = null
	_modal_saved_vehicle_hud = false
	_modal_saved_sub_hud = false
	_modal_saved_csb_hud = false
	_modal_saved_hq179_hud = false
	_player.suppress_weather_hotkey_g = false
	if _player.has_method("set_chauffeur_passenger_state"):
		_player.set_chauffeur_passenger_state(false)
	_player.global_position = exit_pos
	if is_finite(exit_yaw):
		_player.rotation.y = exit_yaw
	_player.set_player_active(true)

	_vehicle_hud.hide_hud()
	_sub_hud.hide_hud()
	if _csb8002 != null and is_instance_valid(_csb8002):
		_csb8002.set_hud(null)
	if _csb8005 != null and is_instance_valid(_csb8005):
		_csb8005.set_hud(null)
	if _csb8002_hud != null:
		_csb8002_hud.hide_hud()
	if _hq179_hud != null:
		_hq179_hud.hide_hud()
	if _hud.has_method("set_chauffeur_hoist_visible"):
		_hud.call("set_chauffeur_hoist_visible", false)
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
	_sync_atmosphere(true)
	_update_rain_particles()
	_update_storm_spindrift(0.0)
	return true


func _on_sub_handover_to_xo() -> void:
	if _active_vehicle == _ssn189 and _ssn189 != null:
		if not _exit_active_vehicle(true):
			return
		var pier_pos: Vector3 = SSN189Submarine.PIER_EXIT_POS
		if _player != null and is_instance_valid(_player):
			_player.teleport_to(pier_pos, PI)
			_player.set_player_active(true)
			if _hud != null:
				_hud.set_camera_mode_label(_player.is_third_person)
		if _open_ocean != null and is_instance_valid(_open_ocean) and _open_ocean.has_method("_update_distance_streaming"):
			_open_ocean._update_distance_streaming(pier_pos, true)
		_sync_far_island_detail_culling()
		_sync_atmosphere(true)
		_update_rain_particles()
		_update_storm_spindrift(0.0)
		_scan_nearby_interactables()
		_ssn189.start_autopilot_patrol()
		if _hud != null:
			_hud.show_toast("Đã bàn giao Kilo 636 cho Thuyền Phó tiếp tục tuần tra · Thủ Trưởng trở về Cầu Cảng!", 5.0, "", "player")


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
	_close_binoculars_if_open()
	_on_hud_sprint_toggled(false)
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
	_update_storm_spindrift(0.0)
	if _hud != null:
		_hud.set_hud_mode("uav")
	if _uav_hud != null:
		_uav_hud.show_for_uav(_airfield_uav, "UAV-01 · Trinh Sát Biển Đảo", "uav")

	var toast_msg := str(ctx.get("toast", "[UAV] Thủ Trưởng ngồi vào đài GCS-02 — Tiếp quản điều khiển trực tiếp UAV-01!"))
	if _hud != null and not toast_msg.is_empty():
		_hud.show_toast(toast_msg, 4.8, "", "player")
	return true


func _exit_uav01_pilot_mode(silent: bool = false) -> void:
	if _active_aerial_mode != "uav":
		return
	_active_aerial_mode = ""
	if _airfield_uav != null and is_instance_valid(_airfield_uav):
		_airfield_uav.exit_uav_manual_control()
	if _uav_hud != null:
		_uav_hud.hide_hud()
	# [H3] Restore all far-culled island detail subtrees BEFORE exiting external UAV pilot view!
	var was_far_culled := _far_island_culled
	_far_island_culled = false
	_tablet_3d_culled = false
	if was_far_culled:
		_restore_all_far_culled_details()
	_restore_all_far_culled_details()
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
	_update_storm_spindrift(0.0)
	_scan_timer = PROXIMITY_SCAN_INTERVAL
	_scan_nearby_interactables()

	if not silent and _hud != null:
		_hud.show_toast("[UAV] Đã rời ghế điều khiển — UAV-01 tự động bay về quỹ đạo tuần tra Trường Sa!", 4.8, "", "player")


func _deploy_commander_drone() -> bool:
	if _commander_drone == null or not is_instance_valid(_commander_drone):
		return false
	if (
		GameState.title_screen_open
		or GameState.cinematic_playing
		or GameState.modal_open
		or GameState.tablet_open
		or InteriorManager.is_transitioning
		or _defense_live_cam_active
		or _exercise_cam_active
		or _aircraft_observer_active
		or _is_hq179_cic_live_cam_active()
		or _is_oil_scada_open()
		or _is_hq_cctv_open()
		or _is_family_scene_playing()
	):
		return false
	if _defense_hud != null and (_defense_hud.is_console_open() or _defense_hud.is_live_cam_open()):
		return false
	if _active_aerial_mode == "drone":
		return true
	var from_csb := (_active_vehicle == _csb8002 and _csb8002 != null and is_instance_valid(_csb8002))
	var from_csb8005 := (_active_vehicle == _csb8005 and _csb8005 != null and is_instance_valid(_csb8005))
	var from_hq179 := (_active_vehicle == _hq179 and _hq179 != null and is_instance_valid(_hq179))
	var from_carrier := from_csb or from_csb8005 or from_hq179
	if (not from_carrier and _active_vehicle != null) or not _active_aerial_mode.is_empty() or is_any_minigame_active():
		if _hud != null:
			_hud.show_toast("[FLYCAM] Chỉ có thể tung Flycam cá nhân khi đang đi bộ ngoài trời hoặc ở trên Tàu CSB 8002 / CSB 8005 / Kỳ Hạm HQ-179!", 3.6, "", "player")
		return false
	if InteriorManager.is_inside_interior or _is_camera_inside_ship_interior():
		if _hud != null:
			_hud.show_toast("[FLYCAM] Hãy bước ra ngoài trời hoặc lên boong tàu trước khi phóng Flycam cá nhân!", 3.6, "", "player")
		return false
	if not from_carrier and _sit_chill != null and _sit_chill.is_sitting():
		if _hud != null:
			_hud.show_toast("[FLYCAM] Hãy đứng dậy trước khi phóng Flycam cá nhân!", 3.4, "", "player")
		return false
	if not from_carrier and _player != null and _player.has_method("is_swimming") and bool(_player.call("is_swimming")):
		if _hud != null:
			_hud.show_toast("[FLYCAM] Không thể phóng Flycam khi đang bơi dưới nước!", 3.6, "", "player")
		return false

	if _commander_jeep != null and is_instance_valid(_commander_jeep):
		_commander_jeep.cancel_orderly()
	_close_binoculars_if_open()
	_on_hud_sprint_toggled(false)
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
		_drone_hq179_was_walking = false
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
			_hud.show_toast("[FLYCAM] Đã phóng Flycam từ tàu CSB 8002 — Thuyền Phó AI tiếp quản giữ hải trình an toàn!", 5.0, "", "player")
		return true

	if from_csb8005:
		_drone_carrier_vehicle = _csb8005
		_drone_csb_was_walking = _csb8005.is_walking_onboard()
		_drone_hq179_was_walking = false
		var pad_local_8005 := _csb8005.get_drone_launch_local_pad()
		var deployed_8005 := _commander_drone.deploy_from_carrier(_player, _csb8005, pad_local_8005)
		if not deployed_8005:
			_drone_carrier_vehicle = null
			_drone_csb_was_walking = false
			return false
		_csb8005.set_drone_remote_handover(true)
		if _csb8002_hud != null:
			_csb8002_hud.visible = false
		var csb8005_drone_cam := _commander_drone.get_active_pilot_camera()
		if csb8005_drone_cam != null:
			csb8005_drone_cam.current = true
			csb8005_drone_cam.make_current()
		_active_aerial_mode = "drone"
		_silent_drone_recall = false
		if _hud != null:
			_hud.set_hud_mode("uav")
		if _uav_hud != null:
			_uav_hud.show_for_uav(_commander_drone, "FLYCAM · CSB 8005", "drone")
		if _hud != null:
			_hud.show_toast("[FLYCAM] Đã phóng Flycam từ tàu CSB 8005 — Thuyền Phó AI tiếp quản giữ hải trình an toàn!", 5.0, "", "player")
		return true

	if from_hq179:
		_drone_carrier_vehicle = _hq179
		_drone_csb_was_walking = false
		_drone_hq179_was_walking = _hq179.is_deck_walking()
		var pad_local_hq: Vector3 = _hq179.get_drone_launch_local_pad()
		# Launch drone BEFORE disabling ship camera so 0.85s camera transition blends smoothly from HQ-179!
		var deployed_hq := _commander_drone.deploy_from_carrier(_player, _hq179, pad_local_hq)
		if not deployed_hq:
			_drone_carrier_vehicle = null
			_drone_hq179_was_walking = false
			return false
		_hq179.set_drone_remote_handover(true)
		if _hq179_hud != null:
			_hq179_hud.visible = false
		var hq_drone_cam := _commander_drone.get_active_pilot_camera()
		if hq_drone_cam != null:
			hq_drone_cam.current = true
			hq_drone_cam.make_current()
		_active_aerial_mode = "drone"
		_silent_drone_recall = false
		if _hud != null:
			_hud.set_hud_mode("uav")
		if _uav_hud != null:
			_uav_hud.show_for_uav(_commander_drone, "FLYCAM · HQ-179", "drone")
		if _hud != null:
			_hud.show_toast("[FLYCAM] Đã phóng Flycam từ Kỳ Hạm HQ-179 — Thuyền Phó AI tiếp quản giữ hải trình an toàn!", 5.0, "", "player")
		return true

	_drone_carrier_vehicle = null
	_drone_csb_was_walking = false
	_drone_hq179_was_walking = false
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
		_hud.show_toast("[FLYCAM] Đã phóng Flycam cá nhân! Chọn Tự Lái, Orbit Thủ Trưởng, Toàn Cảnh Đảo hoặc RTH Thu Hồi.", 5.0, "", "player")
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
				_hud.show_toast("[FLYCAM] Đang kích hoạt RTH — Flycam tăng tốc bám đuổi về sân đáp tàu CSB 8002...", 4.5, "", "player")
			elif _drone_carrier_vehicle == _csb8005:
				_hud.show_toast("[FLYCAM] Đang kích hoạt RTH — Flycam tăng tốc bám đuổi về sân đáp tàu CSB 8005...", 4.5, "", "player")
			elif _drone_carrier_vehicle == _hq179:
				_hud.show_toast("[FLYCAM] Đang kích hoạt RTH — Flycam tăng tốc bám đuổi về sân đáp Kỳ Hạm HQ-179...", 4.5, "", "player")
			else:
				_hud.show_toast("[FLYCAM] Đang kích hoạt RTH — Flycam tự bay về vị trí Thủ Trưởng...", 4.5, "", "player")


func _on_commander_drone_recalled() -> void:
	if _active_aerial_mode != "drone" and (_uav_hud == null or not _uav_hud.visible):
		_silent_drone_recall = false
		_drone_carrier_vehicle = null
		_drone_csb_was_walking = false
		_drone_hq179_was_walking = false
		return
	var carrier := _drone_carrier_vehicle
	var was_walking := _drone_csb_was_walking
	var hq179_was_walking := _drone_hq179_was_walking
	_drone_carrier_vehicle = null
	_drone_csb_was_walking = false
	_drone_hq179_was_walking = false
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
			_hud.show_toast("[FLYCAM] Đã thu hồi Flycam hạ cánh an toàn về sân đáp tàu CSB 8002!", 4.4, "", "player")
		_silent_drone_recall = false
		return

	if carrier == _csb8005 and _active_vehicle == _csb8005 and _csb8005 != null and is_instance_valid(_csb8005):
		if _player != null and is_instance_valid(_player):
			_player.suppress_weather_hotkey_g = false
			_player.set_player_active(false)
		_csb8005.set_drone_remote_handover(false)
		if _csb8002_hud != null:
			_csb8005.set_hud(_csb8002_hud)
			_csb8002_hud.show_for_vessel(_csb8005)
		_sync_csb8002_rhib_hud_state()
		if _hud != null:
			_hud.set_hud_mode("onboard_walk" if was_walking else "submarine")
		_last_prompt_visible = false
		_last_prompt_text = ""
		_last_chauffeur_prompt_visible = false
		GameState.has_interact_prompt = false
		if not _silent_drone_recall and _hud != null:
			_hud.show_toast("[FLYCAM] Đã thu hồi Flycam hạ cánh an toàn về sân đáp tàu CSB 8005!", 4.4, "", "player")
		_silent_drone_recall = false
		return

	if carrier == _hq179 and _active_vehicle == _hq179 and _hq179 != null and is_instance_valid(_hq179):
		if _player != null and is_instance_valid(_player):
			_player.suppress_weather_hotkey_g = false
			_player.set_player_active(false)
		_hq179.set_drone_remote_handover(false)
		if _hq179_hud != null:
			_hq179_hud.show_for_vessel(_hq179)
		var is_hq_walking := _hq179.is_deck_walking() if _hq179.has_method("is_deck_walking") else hq179_was_walking
		if _hud != null:
			_hud.set_hud_mode("onboard_walk" if is_hq_walking else "submarine")
		_last_prompt_visible = false
		_last_prompt_text = ""
		_last_chauffeur_prompt_visible = false
		GameState.has_interact_prompt = false
		if not _silent_drone_recall and _hud != null:
			_hud.show_toast("[FLYCAM] Đã thu hồi Flycam hạ cánh an toàn về sân đáp Kỳ Hạm HQ-179!", 4.4, "", "player")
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
		_hud.show_toast("[FLYCAM] Đã thu hồi Flycam về tay Thủ Trưởng an toàn!", 4.2, "", "player")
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
				_hud.show_toast("[UAV] Chế độ Tự Lái trực tiếp UAV-01 (WASD/Joystick · Space/E lên · Shift/Q xuống).", 3.8, "", "player")
			"orbit":
				_hud.show_toast("[UAV] Chế độ Tuần Tra quỹ đạo quanh Đảo Trường Sa Lớn.", 3.8, "", "player")
			"rth":
				_hud.show_toast("[UAV] UAV-01 đang bay trở về quỹ đạo bảo vệ đảo Trường Sa.", 3.8, "", "player")
	elif _active_aerial_mode == "drone":
		match mode_id:
			"manual":
				_hud.show_toast("[FLYCAM] Chế độ Tự Lái tự do (WASD/Joystick · Space/E lên · Shift/Q xuống).", 3.8, "", "player")
			"orbit_player":
				if _drone_carrier_vehicle == _hq179:
					_hud.show_toast("[FLYCAM] Chế độ Orbit Kỳ Hạm HQ-179 — Flycam bay vòng tròn quanh Kỳ Hạm!", 4.0, "", "player")
				elif _drone_carrier_vehicle == _csb8002:
					_hud.show_toast("[FLYCAM] Chế độ Orbit Tàu CSB 8002 — Flycam bay vòng tròn quanh tàu!", 4.0, "", "player")
				elif _drone_carrier_vehicle == _csb8005:
					_hud.show_toast("[FLYCAM] Chế độ Orbit Tàu CSB 8005 — Flycam bay vòng tròn quanh tàu!", 4.0, "", "player")
				else:
					_hud.show_toast("[FLYCAM] Chế độ Orbit Thủ Trưởng — Flycam bay vòng tròn quanh vị trí Thủ Trưởng!", 4.0, "", "player")
			"scenic_island":
				if _drone_carrier_vehicle == _hq179:
					_hud.show_toast("[FLYCAM] Chế độ Toàn Cảnh Kỳ Hạm HQ-179 & Biển Đông!", 4.2, "", "player")
				elif _drone_carrier_vehicle == _csb8002:
					_hud.show_toast("[FLYCAM] Chế độ Toàn Cảnh Tàu CSB 8002 & Biển Đông!", 4.2, "", "player")
				elif _drone_carrier_vehicle == _csb8005:
					_hud.show_toast("[FLYCAM] Chế độ Toàn Cảnh Tàu CSB 8005 & Biển Đông!", 4.2, "", "player")
				else:
					_hud.show_toast("[FLYCAM] Chế độ Toàn Cảnh Đảo — Tự động quay 6 địa danh đẹp nhất Trường Sa Lớn!", 4.2, "", "player")
			"rth":
				if _drone_carrier_vehicle == _hq179:
					_hud.show_toast("[FLYCAM] Đang kích hoạt RTH — Flycam tăng tốc bám đuổi về sân đáp Kỳ Hạm HQ-179...", 4.2, "", "player")
				elif _drone_carrier_vehicle == _csb8002:
					_hud.show_toast("[FLYCAM] Đang kích hoạt RTH — Flycam tăng tốc bám đuổi về sân đáp tàu CSB 8002...", 4.2, "", "player")
				elif _drone_carrier_vehicle == _csb8005:
					_hud.show_toast("[FLYCAM] Đang kích hoạt RTH — Flycam tăng tốc bám đuổi về sân đáp tàu CSB 8005...", 4.2, "", "player")
				else:
					_hud.show_toast("[FLYCAM] Đang kích hoạt RTH — Flycam tự bay về vị trí Thủ Trưởng...", 4.2, "", "player")


func _on_uav_exit_pressed() -> void:
	if _active_aerial_mode == "uav":
		_exit_uav01_pilot_mode()
	elif _active_aerial_mode == "drone":
		_request_exit_commander_drone()


func _on_uav_tag_target_requested() -> void:
	if _active_aerial_mode != "uav" or _airfield_uav == null or not is_instance_valid(_airfield_uav):
		return
	if not _airfield_uav.has_method("tag_eoir_target"):
		return
	var res_v: Variant = _airfield_uav.call("tag_eoir_target")
	if res_v is Dictionary:
		var res := res_v as Dictionary
		var ok := bool(res.get("ok", false))
		var toast := str(res.get("toast", ""))
		if _hud != null and not toast.is_empty():
			_hud.show_toast(toast, 5.8, "radar" if ok else "warning", "player")
		if _uav_hud != null and _airfield_uav.has_method("get_uav_telemetry_dict"):
			_uav_hud.update_telemetry(_airfield_uav.call("get_uav_telemetry_dict") as Dictionary)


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

	var prev_d := _defense_hud != null and is_instance_valid(_defense_hud) and _defense_hud.visible
	var prev_p := _perf_analog_hud != null and _perf_analog_hud.visible
	if _uav_hud != null:
		_uav_hud.set_hidden_for_capture(true)
	if _hud != null:
		_hud.set_hud_hidden_for_capture(true)
	if _defense_hud != null and is_instance_valid(_defense_hud):
		_defense_hud.visible = false
	if _perf_analog_hud != null:
		_perf_analog_hud.visible = false
	await get_tree().process_frame
	await get_tree().process_frame
	if not is_inside_tree():
		_capturing_photo = false
		return

	var img: Image = null
	if DisplayServer.get_name() != "headless":
		var vp_tex := get_viewport().get_texture()
		if vp_tex != null:
			img = vp_tex.get_image()

	var restore_blocked := (
		GameState.title_screen_open
		or GameState.cinematic_playing
		or GameState.tablet_open
		or GameState.modal_open
		or GameState.photo_mode_open
		or _is_oil_scada_open()
		or _is_hq_cctv_open()
		or _aircraft_observer_active
		or _exercise_cam_active
		or _is_hq179_cic_live_cam_active()
	)
	if _uav_hud != null:
		_uav_hud.set_hidden_for_capture(false)
		if restore_blocked or _active_aerial_mode.is_empty():
			_uav_hud.visible = false
	if _hud != null:
		_hud.set_hud_hidden_for_capture(false)
		if GameState.title_screen_open or GameState.cinematic_playing or _is_binoculars_open():
			_hud.visible = false
	if _defense_hud != null and is_instance_valid(_defense_hud):
		_defense_hud.visible = prev_d and not restore_blocked and (_defense_hud.is_console_open() or _defense_hud.is_live_cam_open())
	if _perf_analog_hud != null:
		_perf_analog_hud.visible = prev_p and not GameState.title_screen_open and not GameState.cinematic_playing
	if _hud != null and not restore_blocked:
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
					_hud.show_toast("[KỲ QUAN] ĐÃ CHỤP KỲ QUAN TỪ TRÊN KHÔNG: %s! (+5 Uy tín · +4 Quân Dân)" % title, 5.2, "", "player")
				else:
					var tag := "[UAV]" if mode_snap == "uav" else "[FLYCAM]"
					_hud.show_toast("%s Đã chụp không ảnh lưu vào Album Thủ Trưởng Quốc Thông (%s)!" % [tag, fname], 4.2, "", "player")
	elif _hud != null:
		var tag := "[UAV]" if mode_snap == "uav" else "[FLYCAM]"
		_hud.show_toast("%s Đã ghi nhận khung hình không ảnh Trường Sa!" % tag, 3.4, "", "player")
	_capturing_photo = false


func get_commander_drone() -> CommanderDrone:
	return _commander_drone


func get_dk1_resupply_heli() -> DK1ResupplyHeli:
	return _dk1_resupply_heli


func get_atc_controller() -> AirfieldATCController:
	return _atc_controller


func get_airfield_expansion() -> AirfieldExpansionBuilder:
	return _airfield_expansion


func get_aewc_bunker_exterior() -> AEWCBunkerExterior:
	return _aewc_bunker_exterior


func get_c295_transport() -> C295TransportAviation:
	return _c295_transport


func get_c295_aewc() -> C295AewcAviation:
	return _c295_aewc


func get_su30_squadron() -> Node3D:
	return _su30_squadron


func get_patrol_mission_manager() -> Node:
	return _patrol_mgr


func is_aircraft_observer_active() -> bool:
	return _aircraft_observer_active


func get_aircraft_observer_mode() -> String:
	return _observer_cam_mode


# ==============================================================================
# V8.8.0 WAVE 2 - AIRCRAFT OBSERVER CAMERA (360-DEG FREE ORBIT FOR ALL 6 AIRCRAFT)
# ==============================================================================
func _setup_aircraft_observer_mode() -> void:
	if _aircraft_obs_cam == null:
		_aircraft_obs_cam = Camera3D.new()
		_aircraft_obs_cam.name = "AircraftObserverCamera"
		_aircraft_obs_cam.cull_mask = 1
		_aircraft_obs_cam.near = 0.25
		_aircraft_obs_cam.far = 11000.0
		_aircraft_obs_cam.fov = 62.0
		_aircraft_obs_cam.current = false
		add_child(_aircraft_obs_cam)

	if _observer_hud_layer != null:
		return

	_observer_hud_layer = CanvasLayer.new()
	_observer_hud_layer.name = "AircraftObserverHUD"
	_observer_hud_layer.layer = 38
	_observer_hud_layer.visible = false
	add_child(_observer_hud_layer)

	_observer_safe_root = Control.new()
	_observer_safe_root.name = "ObserverSafeRoot"
	_observer_safe_root.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_observer_safe_root.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_observer_hud_layer.add_child(_observer_safe_root)

	_observer_top_bar = HBoxContainer.new()
	_observer_top_bar.name = "ObserverTopBar"
	_observer_top_bar.anchor_left = 0.0
	_observer_top_bar.anchor_top = 0.0
	_observer_top_bar.anchor_right = 1.0
	_observer_top_bar.anchor_bottom = 0.0
	_observer_top_bar.offset_left = 0.0
	_observer_top_bar.offset_top = 0.0
	_observer_top_bar.offset_right = 0.0
	_observer_top_bar.offset_bottom = 58.0
	_observer_top_bar.add_theme_constant_override("separation", 6)
	_observer_top_bar.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_observer_safe_root.add_child(_observer_top_bar)

	var pill_st := StyleBoxFlat.new()
	pill_st.bg_color = Color(0.03, 0.09, 0.16, 0.84)
	pill_st.border_color = Color(0.28, 0.82, 0.96, 0.72)
	pill_st.set_border_width_all(1)
	pill_st.set_corner_radius_all(10)
	pill_st.content_margin_left = 10
	pill_st.content_margin_right = 10
	pill_st.content_margin_top = 6
	pill_st.content_margin_bottom = 6

	_observer_info_pill = PanelContainer.new()
	_observer_info_pill.name = "ObserverTelemetryPill"
	_observer_info_pill.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_observer_info_pill.add_theme_stylebox_override("panel", pill_st)
	_observer_info_pill.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_observer_top_bar.add_child(_observer_info_pill)

	var pill_vb := VBoxContainer.new()
	pill_vb.add_theme_constant_override("separation", 2)
	pill_vb.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_observer_info_pill.add_child(pill_vb)

	var row1 := HBoxContainer.new()
	row1.add_theme_constant_override("separation", 6)
	row1.mouse_filter = Control.MOUSE_FILTER_IGNORE
	pill_vb.add_child(row1)

	_observer_ico = UIIcons.make_icon_rect("plane", 18, Color(0.42, 0.94, 1.0))
	_observer_ico.mouse_filter = Control.MOUSE_FILTER_IGNORE
	row1.add_child(_observer_ico)

	_observer_lbl_title = Label.new()
	_observer_lbl_title.name = "LblObserverCallsign"
	_observer_lbl_title.text = "SU-30MK2 8581"
	_observer_lbl_title.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_observer_lbl_title.size_flags_stretch_ratio = 0.55
	_observer_lbl_title.clip_text = true
	_observer_lbl_title.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
	_observer_lbl_title.add_theme_font_size_override("font_size", 14)
	_observer_lbl_title.add_theme_color_override("font_color", Color(1.0, 0.90, 0.42))
	_observer_lbl_title.mouse_filter = Control.MOUSE_FILTER_IGNORE
	row1.add_child(_observer_lbl_title)

	_observer_lbl_linkt = Label.new()
	_observer_lbl_linkt.name = "LblObserverBadge"
	_observer_lbl_linkt.text = "TRỰC CHIẾN QRA LÔ P-I"
	_observer_lbl_linkt.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_observer_lbl_linkt.clip_text = true
	_observer_lbl_linkt.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
	_observer_lbl_linkt.add_theme_font_size_override("font_size", 12)
	_observer_lbl_linkt.add_theme_color_override("font_color", Color(0.40, 0.98, 0.78))
	_observer_lbl_linkt.mouse_filter = Control.MOUSE_FILTER_IGNORE
	row1.add_child(_observer_lbl_linkt)

	_observer_lbl_telem = Label.new()
	_observer_lbl_telem.name = "LblObserverTelemetry"
	_observer_lbl_telem.text = "Đậu QRA P-I · CAO 0m · 0 km/h"
	_observer_lbl_telem.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_observer_lbl_telem.clip_text = true
	_observer_lbl_telem.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
	_observer_lbl_telem.add_theme_font_size_override("font_size", 12)
	_observer_lbl_telem.add_theme_color_override("font_color", Color(0.88, 0.96, 1.0))
	_observer_lbl_telem.mouse_filter = Control.MOUSE_FILTER_IGNORE
	pill_vb.add_child(_observer_lbl_telem)

	var btn_st := StyleBoxFlat.new()
	btn_st.bg_color = Color(0.05, 0.16, 0.28, 0.90)
	btn_st.border_color = Color(0.36, 0.88, 1.0, 0.85)
	btn_st.set_border_width_all(1)
	btn_st.set_corner_radius_all(10)
	btn_st.content_margin_left = 8
	btn_st.content_margin_right = 8

	var next_st := StyleBoxFlat.new()
	next_st.bg_color = Color(0.08, 0.20, 0.30, 0.90)
	next_st.border_color = Color(1.0, 0.84, 0.36, 0.82)
	next_st.set_border_width_all(1)
	next_st.set_corner_radius_all(10)
	next_st.content_margin_left = 8
	next_st.content_margin_right = 8

	var btn_pressed := StyleBoxFlat.new()
	btn_pressed.bg_color = Color(0.12, 0.34, 0.50, 0.96)
	btn_pressed.border_color = Color(1.0, 0.88, 0.36, 0.95)
	btn_pressed.set_border_width_all(2)
	btn_pressed.set_corner_radius_all(10)
	btn_pressed.content_margin_left = 8
	btn_pressed.content_margin_right = 8

	var exit_st := StyleBoxFlat.new()
	exit_st.bg_color = Color(0.34, 0.08, 0.09, 0.92)
	exit_st.border_color = Color(1.0, 0.44, 0.38, 0.88)
	exit_st.set_border_width_all(1)
	exit_st.set_corner_radius_all(10)
	exit_st.content_margin_left = 8
	exit_st.content_margin_right = 8

	var btn_hb := HBoxContainer.new()
	btn_hb.name = "ObserverButtons"
	btn_hb.add_theme_constant_override("separation", 6)
	btn_hb.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_observer_top_bar.add_child(btn_hb)

	_observer_btn_next_craft = Button.new()
	_observer_btn_next_craft.name = "BtnObserverNextCraft"
	_observer_btn_next_craft.focus_mode = Control.FOCUS_NONE
	_observer_btn_next_craft.text = "Đổi Máy Bay"
	_observer_btn_next_craft.custom_minimum_size = Vector2(126, 48)
	_observer_btn_next_craft.clip_text = true
	_observer_btn_next_craft.add_theme_font_size_override("font_size", 13)
	_observer_btn_next_craft.add_theme_color_override("font_color", Color(1.0, 0.95, 0.78))
	_observer_btn_next_craft.add_theme_stylebox_override("normal", next_st)
	_observer_btn_next_craft.add_theme_stylebox_override("hover", next_st)
	_observer_btn_next_craft.add_theme_stylebox_override("pressed", btn_pressed)
	UIIcons.apply_button_icon(_observer_btn_next_craft, "plane", 16, Color(1.0, 0.86, 0.42))
	_observer_btn_next_craft.pressed.connect(_cycle_next_observer_aircraft)
	btn_hb.add_child(_observer_btn_next_craft)

	_observer_btn_cam = Button.new()
	_observer_btn_cam.name = "BtnObserverCamToggle"
	_observer_btn_cam.focus_mode = Control.FOCUS_NONE
	_observer_btn_cam.text = "Góc Thứ 3 (360°) [V]"
	_observer_btn_cam.custom_minimum_size = Vector2(198, 48)
	_observer_btn_cam.clip_text = true
	_observer_btn_cam.add_theme_font_size_override("font_size", 13)
	_observer_btn_cam.add_theme_color_override("font_color", Color(0.95, 0.99, 1.0))
	_observer_btn_cam.add_theme_stylebox_override("normal", btn_st)
	_observer_btn_cam.add_theme_stylebox_override("hover", btn_st)
	_observer_btn_cam.add_theme_stylebox_override("pressed", btn_pressed)
	UIIcons.apply_button_icon(_observer_btn_cam, "eye", 16, Color(0.46, 0.96, 1.0))
	_observer_btn_cam.pressed.connect(_toggle_aircraft_observer_cam_mode)
	btn_hb.add_child(_observer_btn_cam)

	_observer_btn_exit = Button.new()
	_observer_btn_exit.name = "BtnObserverExit"
	_observer_btn_exit.focus_mode = Control.FOCUS_NONE
	_observer_btn_exit.text = "Thoát Về Thủ Trưởng"
	_observer_btn_exit.custom_minimum_size = Vector2(168, 48)
	_observer_btn_exit.clip_text = true
	_observer_btn_exit.add_theme_font_size_override("font_size", 13)
	_observer_btn_exit.add_theme_color_override("font_color", Color(1.0, 0.94, 0.92))
	_observer_btn_exit.add_theme_stylebox_override("normal", exit_st)
	_observer_btn_exit.add_theme_stylebox_override("hover", exit_st)
	_observer_btn_exit.add_theme_stylebox_override("pressed", btn_pressed)
	UIIcons.apply_button_icon(_observer_btn_exit, "exit", 16, Color(1.0, 0.78, 0.74))
	_observer_btn_exit.pressed.connect(_exit_aircraft_observer_mode)
	btn_hb.add_child(_observer_btn_exit)

	var vp := get_viewport()
	if vp != null and not vp.size_changed.is_connected(_apply_observer_hud_safe_area):
		vp.size_changed.connect(_apply_observer_hud_safe_area)
	_apply_observer_hud_safe_area()


func _apply_observer_hud_safe_area() -> void:
	var vp := get_viewport()
	if vp == null or _observer_safe_root == null:
		return
	var vp_size := vp.get_visible_rect().size
	if vp_size.x <= 0.0 or vp_size.y <= 0.0:
		return
	TacticalHUDWidgets.apply_ios_safe_area(_observer_safe_root, vp, 12.0)
	var safe_w := maxf(320.0, vp_size.x - _observer_safe_root.offset_left + _observer_safe_root.offset_right)
	var narrow := safe_w < 880.0
	var ultra := safe_w < 680.0
	var fs := 11 if ultra else (12 if narrow else 13)
	if _observer_btn_next_craft != null:
		_observer_btn_next_craft.custom_minimum_size = Vector2(106.0 if ultra else (118.0 if narrow else 136.0), 48.0)
		_observer_btn_next_craft.add_theme_font_size_override("font_size", fs)
		_observer_btn_next_craft.text = "Đổi Máy Bay"
	if _observer_btn_cam != null:
		_observer_btn_cam.custom_minimum_size = Vector2(96.0 if ultra else (112.0 if narrow else 198.0), 48.0)
		_observer_btn_cam.add_theme_font_size_override("font_size", fs)
		_update_observer_cam_button_label(narrow or ultra)
	if _observer_btn_exit != null:
		_observer_btn_exit.custom_minimum_size = Vector2(88.0 if ultra else (126.0 if narrow else 168.0), 48.0)
		_observer_btn_exit.add_theme_font_size_override("font_size", fs)
		_observer_btn_exit.text = "Thoát" if ultra else ("Về Thủ Trưởng" if narrow else "Thoát Về Thủ Trưởng")
	if _observer_lbl_title != null:
		_observer_lbl_title.add_theme_font_size_override("font_size", 12 if ultra else (13 if narrow else 14))
		_observer_lbl_title.size_flags_stretch_ratio = 0.85 if ultra else (0.72 if narrow else 0.55)
	if _observer_lbl_linkt != null:
		_observer_lbl_linkt.add_theme_font_size_override("font_size", 11 if ultra else 12)
	if _observer_lbl_telem != null:
		_observer_lbl_telem.add_theme_font_size_override("font_size", 11 if ultra else 12)


func _update_observer_cam_button_label(compact: bool = false) -> void:
	if _observer_btn_cam == null:
		return
	if compact:
		if _observer_cam_mode == "orbit":
			_observer_btn_cam.text = "360°"
		elif _observer_cam_mode == "tail":
			_observer_btn_cam.text = "Đuôi"
		else:
			_observer_btn_cam.text = "Buồng Lái"
	else:
		if _observer_cam_mode == "orbit":
			_observer_btn_cam.text = "Góc Thứ 3 (360°) [V]"
		elif _observer_cam_mode == "tail":
			_observer_btn_cam.text = "Bám Đuôi [V]"
		else:
			_observer_btn_cam.text = "Buồng Lái [V]"


func _normalize_observer_aircraft_id(aircraft_id: String) -> String:
	var aid := aircraft_id.strip_edges().to_lower()
	match aid:
		"su30_1", "8581", "su30", "su30mk2":
			return "su30_1"
		"su30_2", "8582":
			return "su30_2"
		"c295_aewc", "aewc", "8904":
			return "c295_aewc"
		"casa212", "8981":
			return "casa212"
		"vn8618", "dk1_heli", "oil_heli", "ec225_supply":
			return "vn8618"
		"c295m", "8901", _:
			return "c295m"


func _resolve_observer_aircraft_node(norm_id: String) -> Node:
	match norm_id:
		"su30_1":
			if _su30_squadron != null and is_instance_valid(_su30_squadron) and _su30_squadron.has_method("get_jet_node"):
				return _su30_squadron.call("get_jet_node", 0) as Node
			return null
		"su30_2":
			if _su30_squadron != null and is_instance_valid(_su30_squadron) and _su30_squadron.has_method("get_jet_node"):
				return _su30_squadron.call("get_jet_node", 1) as Node
			return null
		"c295_aewc":
			return _c295_aewc
		"casa212":
			return _casa212
		"vn8618":
			return _dk1_resupply_heli
		_:
			return _c295_transport


func _get_observer_default_orbit_dist(norm_id: String) -> float:
	match norm_id:
		"c295_aewc", "c295m":
			return 34.0
		"vn8618":
			return 20.0
		_:
			return 24.0


func _get_observer_default_orbit_angles(aid: String, target: Node) -> Vector3:
	var init_yaw: float = 0.55
	var init_pitch: float = -0.26
	var init_dist: float = _get_observer_default_orbit_dist(aid)
	if target != null and is_instance_valid(target):
		var pos: Vector3 = target.call("get_aircraft_world_pos") as Vector3 if target.has_method("get_aircraft_world_pos") else ((target as Node3D).global_position if target is Node3D else Vector3.ZERO)
		var spd_kmh: float = float(target.call("get_airspeed_kmh")) if target.has_method("get_airspeed_kmh") else 0.0
		if pos.y < 8.0 and spd_kmh < 4.0:
			if aid == "c295_aewc":
				init_yaw = PI + 0.42
				init_pitch = -0.20
				init_dist = 27.0
			elif aid == "su30_1":
				init_yaw = PI + 0.42
				init_pitch = -0.18
				init_dist = 18.5
			elif aid == "su30_2":
				init_yaw = PI - 0.42
				init_pitch = -0.18
				init_dist = 18.5
	return Vector3(init_yaw, init_pitch, init_dist)


func _get_observer_callsign(norm_id: String) -> String:
	match norm_id:
		"su30_1":
			return "SU-30MK2 8581"
		"su30_2":
			return "SU-30MK2 8582"
		"c295_aewc":
			return "C-295 AEW&C 8904"
		"casa212":
			return "CASA-212 8981"
		"vn8618":
			return "Trực Thăng VN-8618"
		_:
			return "C-295M 8901"


func _get_observer_icon_id(norm_id: String) -> String:
	match norm_id:
		"su30_1", "su30_2":
			return "fighter"
		"c295_aewc":
			return "radar"
		"vn8618":
			return "helicopter"
		_:
			return "plane"


func _resolve_observer_aircraft_yaw(craft: Node) -> float:
	if craft == null or not is_instance_valid(craft):
		return 0.0
	if craft.has_method("get_aircraft_yaw"):
		return float(craft.call("get_aircraft_yaw"))
	var y_v: Variant = craft.get("_cur_yaw")
	if y_v is float or y_v is int:
		return float(y_v)
	if craft.has_method("get_aircraft_transform"):
		var xf: Transform3D = craft.call("get_aircraft_transform") as Transform3D
		var fwd := -xf.basis.z
		return atan2(-fwd.x, -fwd.z)
	if craft is Node3D:
		var n3 := craft as Node3D
		var fwd3 := -n3.global_transform.basis.z
		return atan2(-fwd3.x, -fwd3.z)
	return 0.0


func _compute_obs_touch_pair_dist() -> float:
	if _obs_touches.size() < 2:
		return 0.0
	var p0 := Vector2.ZERO
	var p1 := Vector2.ZERO
	var idx := 0
	for k in _obs_touches:
		if idx == 0:
			p0 = _obs_touches[k] as Vector2
		elif idx == 1:
			p1 = _obs_touches[k] as Vector2
			break
		idx += 1
	return p0.distance_to(p1)


func _is_point_over_observer_buttons(pos: Vector2) -> bool:
	if _observer_btn_next_craft != null and _observer_btn_next_craft.is_visible_in_tree() and _observer_btn_next_craft.get_global_rect().grow(6.0).has_point(pos):
		return true
	if _observer_btn_cam != null and _observer_btn_cam.is_visible_in_tree() and _observer_btn_cam.get_global_rect().grow(6.0).has_point(pos):
		return true
	if _observer_btn_exit != null and _observer_btn_exit.is_visible_in_tree() and _observer_btn_exit.get_global_rect().grow(6.0).has_point(pos):
		return true
	return false


func _apply_observer_orbit_camera_pose() -> void:
	if _observer_aircraft == null or not is_instance_valid(_observer_aircraft) or _aircraft_obs_cam == null or not is_instance_valid(_aircraft_obs_cam):
		return
	var craft_pos: Vector3 = _observer_aircraft.call("get_aircraft_world_pos") as Vector3 if _observer_aircraft.has_method("get_aircraft_world_pos") else ((_observer_aircraft as Node3D).global_position if _observer_aircraft is Node3D else Vector3.ZERO)
	var craft_yaw := _resolve_observer_aircraft_yaw(_observer_aircraft)
	var total_yaw := craft_yaw + _obs_orbit_yaw
	var horiz := cos(_obs_orbit_pitch) * _obs_orbit_dist
	var vert := -sin(_obs_orbit_pitch) * _obs_orbit_dist
	var pivot := craft_pos + Vector3(0.0, 2.2, 0.0)
	var cam_pos := pivot + Vector3(sin(total_yaw) * horiz, vert, cos(total_yaw) * horiz)
	cam_pos.y = maxf(cam_pos.y, 4.2)
	_aircraft_obs_cam.global_position = cam_pos
	if cam_pos.distance_squared_to(pivot) > 0.001:
		_aircraft_obs_cam.look_at(pivot, Vector3.UP)
	_observer_cam_initialized = true


func _cycle_next_observer_aircraft() -> void:
	if not _aircraft_observer_active:
		return
	var cur_idx := OBSERVER_CRAFT_ORDER.find(_observer_aircraft_id)
	var count := OBSERVER_CRAFT_ORDER.size()
	for step in range(1, count + 1):
		var next_id := OBSERVER_CRAFT_ORDER[(cur_idx + step) % count]
		var next_node := _resolve_observer_aircraft_node(next_id)
		if next_node != null and is_instance_valid(next_node) and next_node.has_method("get_observer_camera_transform"):
			_enter_aircraft_observer_mode(next_id)
			if AudioManager != null and AudioManager.has_method("play_ui_click"):
				AudioManager.call("play_ui_click")
			return


func _enter_aircraft_observer_mode(aircraft_id: String) -> bool:
	var aid := _normalize_observer_aircraft_id(aircraft_id)
	var target := _resolve_observer_aircraft_node(aid)

	if target == null or not is_instance_valid(target) or not target.has_method("get_observer_camera_transform"):
		if _hud != null:
			_hud.show_toast("[KHÔNG QUÂN] Không tìm thấy %s để mở Camera quan sát." % _get_observer_callsign(aid), 3.8, "warning", "player")
		return false
	if (
		GameState.title_screen_open
		or GameState.cinematic_playing
		or InteriorManager.is_transitioning
		or is_any_minigame_active()
		or _is_hq_cctv_open()
		or _is_family_scene_playing()
	):
		return false

	# Already observing -> cleanly switch target aircraft without tearing down interior/vehicle snapshot!
	if _aircraft_observer_active:
		_observer_aircraft_id = aid
		_observer_aircraft = target
		if _observer_cam_mode.is_empty():
			_observer_cam_mode = "orbit"
		var init_orbit_sw := _get_observer_default_orbit_angles(aid, target)
		_obs_orbit_yaw = init_orbit_sw.x
		_obs_orbit_pitch = init_orbit_sw.y
		_obs_orbit_dist = init_orbit_sw.z
		_obs_orbit_idle_t = 0.0
		_obs_touches.clear()
		_obs_pinch_prev_dist = 0.0
		_obs_mouse_dragging = false
		_observer_cam_initialized = false
		_observer_ui_accum = 0.0
		_tick_aircraft_observer(0.0)
		_apply_observer_hud_safe_area()
		_refresh_aircraft_observer_hud()
		if _hud != null:
			_hud.show_toast("[CAMERA KHÔNG QUÂN] Chuyển sang theo dõi %s." % _get_observer_callsign(aid), 2.8, _get_observer_icon_id(aid), "player")
		return true

	if _aircraft_obs_cam == null or _observer_hud_layer == null:
		_setup_aircraft_observer_mode()
	if _exercise_director != null and is_instance_valid(_exercise_director) and _exercise_director.is_exercise_camera_active():
		_exercise_director.set_exercise_camera_active(false)
	if _sar_cam_active:
		_exit_sar_observer_mode(true)
	if _field_op_cam_active:
		exit_field_op_camera(true)
	if not _active_aerial_mode.is_empty():
		exit_active_aerial_mode(true)
	if _defense_hud != null and is_instance_valid(_defense_hud):
		if _defense_hud.is_console_open() or _defense_hud.is_live_cam_open() or _defense_live_cam_active:
			_defense_hud.close_hud()
	if _defense_live_cam_active:
		_on_defense_live_cam_exited()
	if _tablet != null and _tablet.is_tablet_open():
		_tablet.close_tablet()
	_close_hq179_cic_live_cam_if_active()
	_close_binoculars_if_open()
	_close_oil_scada_if_open()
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
	GameState.release_mouse_capture()

	_observer_aircraft_id = aid
	_observer_aircraft = target
	_observer_cam_mode = "orbit"
	var init_orbit := _get_observer_default_orbit_angles(aid, target)
	_obs_orbit_yaw = init_orbit.x
	_obs_orbit_pitch = init_orbit.y
	_obs_orbit_dist = init_orbit.z
	_obs_orbit_idle_t = 0.0
	_obs_touches.clear()
	_obs_pinch_prev_dist = 0.0
	_obs_mouse_dragging = false
	_observer_cam_initialized = false
	_observer_ui_accum = 0.0
	_observer_entered_from_interior = InteriorManager.is_inside_interior
	_observer_saved_vehicle = _active_vehicle
	_observer_saved_prev_cam = get_viewport().get_camera_3d()
	_observer_saved_csb_walk = (
		(_active_vehicle == _csb8002 and _csb8002 != null and is_instance_valid(_csb8002) and _csb8002.is_walking_onboard())
		or (_active_vehicle == _csb8005 and _csb8005 != null and is_instance_valid(_csb8005) and _csb8005.is_walking_onboard())
	)
	_observer_saved_hq179_walk = (_active_vehicle == _hq179 and _hq179 != null and is_instance_valid(_hq179) and _hq179.is_deck_walking())
	_observer_saved_chauffeur = _is_active_vehicle_in_chauffeur_mode()

	if _observer_entered_from_interior:
		if _player != null and is_instance_valid(_player):
			_player.suppress_weather_hotkey_g = true
			_player.set_player_active(false)
		InteriorManager.set_external_uav_pilot_view(true)
	elif _observer_saved_vehicle != null and is_instance_valid(_observer_saved_vehicle):
		if _vehicle_hud != null:
			_vehicle_hud.visible = false
		if _sub_hud != null:
			_sub_hud.visible = false
		if _csb8002_hud != null:
			_csb8002_hud.visible = false
		if _hq179_hud != null:
			_hq179_hud.visible = false
		if _hq179 != null and is_instance_valid(_hq179) and _hq179.has_method("get_deck_walk_prompt_layer"):
			var hq_pl: CanvasLayer = _hq179.call("get_deck_walk_prompt_layer") as CanvasLayer
			if hq_pl != null and is_instance_valid(hq_pl):
				hq_pl.visible = false
	else:
		if _player != null and is_instance_valid(_player):
			_player.suppress_weather_hotkey_g = true
			_player.set_player_active(false)
			# Keep Commander avatar visibly standing on island during aerial observation
			_player.visible = true
			if _player._avatar_root != null:
				_player._avatar_root.visible = true
				_player._avatar_root.rotation = Vector3.ZERO

	_aircraft_observer_active = true
	_sync_observer_input_block_flag()
	var was_far_culled := _far_island_culled
	_far_island_culled = false
	_tablet_3d_culled = false
	if was_far_culled:
		_restore_all_far_culled_details()
	_apply_detail_cull_state()

	_apply_observer_orbit_camera_pose()
	_aircraft_obs_cam.current = true
	_aircraft_obs_cam.make_current()
	if _observer_saved_hq179_walk and _hq179 != null and is_instance_valid(_hq179) and _hq179.has_method("_update_deck_walk_prompt_ui"):
		_hq179.call("_update_deck_walk_prompt_ui")

	if _hud != null:
		_hud.set_hud_mode("uav")
	if _observer_hud_layer != null:
		_observer_hud_layer.visible = true
	_apply_observer_hud_safe_area()
	_refresh_aircraft_observer_hud()
	_sync_atmosphere(true)
	_update_rain_particles()
	_update_storm_spindrift(0.0)

	if _hud != null:
		_hud.show_toast("[CAMERA KHÔNG QUÂN] Đang theo dõi %s · Kéo xoay 360°, thu phóng 2 ngón/cuộn · [V] đổi góc · [ESC] thoát." % _get_observer_callsign(aid), 4.6, _get_observer_icon_id(aid), "player")
	return true


func _toggle_aircraft_observer_cam_mode() -> void:
	if not _aircraft_observer_active:
		return
	if _observer_cam_mode == "orbit":
		_observer_cam_mode = "tail"
	elif _observer_cam_mode == "tail":
		_observer_cam_mode = "cockpit"
	else:
		_observer_cam_mode = "orbit"
	_obs_touches.clear()
	_obs_pinch_prev_dist = 0.0
	_obs_mouse_dragging = false
	_obs_orbit_idle_t = 0.0
	_observer_cam_initialized = false
	if _observer_aircraft != null and is_instance_valid(_observer_aircraft) and _aircraft_obs_cam != null:
		if _observer_cam_mode == "orbit":
			_apply_observer_orbit_camera_pose()
		else:
			_aircraft_obs_cam.global_transform = _observer_aircraft.call("get_observer_camera_transform", _observer_cam_mode)
			_observer_cam_initialized = true
	_apply_observer_hud_safe_area()
	if AudioManager != null and AudioManager.has_method("play_ui_click"):
		AudioManager.call("play_ui_click")


func _exit_aircraft_observer_mode(silent: bool = false) -> void:
	if not _aircraft_observer_active:
		return
	_aircraft_observer_active = false
	_obs_touches.clear()
	_obs_pinch_prev_dist = 0.0
	_obs_mouse_dragging = false
	_obs_orbit_idle_t = 0.0
	_sync_observer_input_block_flag()
	if _observer_hud_layer != null and is_instance_valid(_observer_hud_layer):
		_observer_hud_layer.visible = false
	if _aircraft_obs_cam != null and is_instance_valid(_aircraft_obs_cam) and _aircraft_obs_cam.is_inside_tree():
		_aircraft_obs_cam.current = false

	var from_interior := _observer_entered_from_interior
	var saved_veh := _observer_saved_vehicle
	var saved_cam := _observer_saved_prev_cam
	var saved_csb_walk := _observer_saved_csb_walk
	var saved_hq179_walk := _observer_saved_hq179_walk
	var saved_chauf := _observer_saved_chauffeur
	_observer_entered_from_interior = false
	_observer_saved_vehicle = null
	_observer_saved_prev_cam = null
	_observer_saved_csb_walk = false
	_observer_saved_hq179_walk = false
	_observer_saved_chauffeur = false
	_observer_aircraft = null
	_observer_aircraft_id = ""
	_observer_cam_initialized = false

	if _exiting_tree or not is_inside_tree():
		return

	if from_interior:
		_far_island_culled = false
		_tablet_3d_culled = false
		_restore_all_far_culled_details()
		if _nav_region != null and is_instance_valid(_nav_region):
			_nav_region.visible = true
		InteriorManager.set_external_uav_pilot_view(false)
		if _player != null and is_instance_valid(_player) and _player.is_inside_tree():
			_player.suppress_weather_hotkey_g = false
			_player.set_player_active(true)
		if _hud != null and is_instance_valid(_hud) and _hud.is_inside_tree():
			_hud.set_hud_mode("foot")
			_hud.set_interior_mode(InteriorManager.is_inside_interior)
			if _player != null and is_instance_valid(_player):
				_hud.set_camera_mode_label(_player.is_third_person)
	elif saved_veh != null and is_instance_valid(saved_veh) and _active_vehicle == saved_veh:
		if _active_vehicle == _ssn189:
			if _hud != null:
				_hud.set_hud_mode("submarine")
			if _sub_hud != null:
				_sub_hud.visible = true
		elif _active_vehicle == _csb8002 or _active_vehicle == _csb8005:
			if _hud != null:
				_hud.set_hud_mode("onboard_walk" if saved_csb_walk else "submarine")
			if _csb8002_hud != null:
				_csb8002_hud.visible = true
		elif _active_vehicle == _hq179:
			if _hud != null:
				_hud.set_hud_mode("onboard_walk" if saved_hq179_walk else "submarine")
			if _hq179_hud != null:
				_hq179_hud.visible = true
		elif saved_chauf:
			if _hud != null:
				_hud.set_hud_mode("chauffeur")
		else:
			if _hud != null:
				_hud.set_hud_mode("vehicle")
			if _vehicle_hud != null:
				_vehicle_hud.visible = true
		if saved_cam != null and is_instance_valid(saved_cam) and saved_cam.is_inside_tree():
			saved_cam.current = true
			saved_cam.make_current()
		if _active_vehicle == _hq179 and saved_hq179_walk and _hq179 != null and is_instance_valid(_hq179) and _hq179.has_method("_update_deck_walk_prompt_ui"):
			_hq179.call("_update_deck_walk_prompt_ui")
	else:
		if _player != null and is_instance_valid(_player) and _player.is_inside_tree():
			_player.suppress_weather_hotkey_g = false
			_player.set_player_active(true)
			if _player._camera != null and is_instance_valid(_player._camera) and _player._camera.is_inside_tree():
				_player._camera.current = true
				_player._camera.make_current()
		if _hud != null and is_instance_valid(_hud) and _hud.is_inside_tree():
			_hud.set_hud_mode("foot")
			_hud.set_interior_mode(InteriorManager.is_inside_interior)
			if _player != null and is_instance_valid(_player):
				_hud.set_camera_mode_label(_player.is_third_person)

	_last_prompt_visible = false
	_last_prompt_text = ""
	_last_chauffeur_prompt_visible = false
	GameState.has_interact_prompt = false
	if not _exiting_tree and is_inside_tree():
		_sync_atmosphere(true)
		_update_rain_particles()
		_update_storm_spindrift(0.0)
		_sync_far_island_detail_culling()
		if _active_vehicle == null and _player != null and is_instance_valid(_player) and _player.is_inside_tree():
			_scan_timer = PROXIMITY_SCAN_INTERVAL
			_scan_nearby_interactables()
	if not silent and _hud != null and is_instance_valid(_hud) and _hud.is_inside_tree():
		_hud.show_toast("[CAMERA KHÔNG QUÂN] Đã trở về góc nhìn Thủ Trưởng.", 3.2, "eye", "player")


func _tick_aircraft_observer(delta: float) -> void:
	if _observer_aircraft == null or not is_instance_valid(_observer_aircraft) or _aircraft_obs_cam == null or not is_instance_valid(_aircraft_obs_cam):
		_exit_aircraft_observer_mode(true)
		return

	if _observer_cam_mode == "orbit":
		var dt := clampf(delta, 0.0, 0.05)
		if _obs_mouse_dragging and not (Input.is_mouse_button_pressed(MOUSE_BUTTON_LEFT) or Input.is_mouse_button_pressed(MOUSE_BUTTON_RIGHT)):
			_obs_mouse_dragging = false
		var kb_yaw := 0.0
		var kb_pitch := 0.0
		if dt > 0.0 and not GameState.title_screen_open and not GameState.tablet_open and not GameState.modal_open and not GameState.photo_mode_open:
			kb_yaw = (float(Input.is_key_pressed(KEY_E)) + float(Input.is_key_pressed(KEY_RIGHT))) - (float(Input.is_key_pressed(KEY_Q)) + float(Input.is_key_pressed(KEY_LEFT)))
			kb_pitch = float(Input.is_key_pressed(KEY_UP)) - float(Input.is_key_pressed(KEY_DOWN))
			if absf(kb_yaw) > 0.01:
				_obs_orbit_yaw = wrapf(_obs_orbit_yaw - clampf(kb_yaw, -1.0, 1.0) * 1.9 * dt, -PI, PI)
			if absf(kb_pitch) > 0.01:
				_obs_orbit_pitch = clampf(_obs_orbit_pitch - clampf(kb_pitch, -1.0, 1.0) * 1.2 * dt, -1.05, 0.28)
		var user_orbiting := _obs_mouse_dragging or not _obs_touches.is_empty() or absf(kb_yaw) > 0.01 or absf(kb_pitch) > 0.01
		if user_orbiting:
			_obs_orbit_idle_t = 0.0
		elif dt > 0.0:
			_obs_orbit_idle_t += dt
			var spd_kmh := float(_observer_aircraft.call("get_airspeed_kmh")) if _observer_aircraft.has_method("get_airspeed_kmh") else 0.0
			if spd_kmh > 10.0 and _obs_orbit_idle_t > 3.0:
				_obs_orbit_yaw = lerp_angle(_obs_orbit_yaw, 0.0, clampf(dt * 1.1, 0.0, 1.0))
		_apply_observer_orbit_camera_pose()
	else:
		var target_xf: Transform3D = _observer_aircraft.call("get_observer_camera_transform", _observer_cam_mode)
		if not _observer_cam_initialized or _observer_cam_mode == "cockpit" or delta <= 0.0:
			_aircraft_obs_cam.global_transform = target_xf
			_observer_cam_initialized = true
		else:
			var k := clampf(delta * 9.5, 0.0, 1.0)
			_aircraft_obs_cam.global_position = _aircraft_obs_cam.global_position.lerp(target_xf.origin, k)
			_aircraft_obs_cam.global_basis = _aircraft_obs_cam.global_basis.orthonormalized().slerp(target_xf.basis.orthonormalized(), k)

	_observer_ui_accum += delta
	if _observer_ui_accum >= 0.25:
		_observer_ui_accum = 0.0
		_refresh_aircraft_observer_hud()


func _refresh_aircraft_observer_hud() -> void:
	if _observer_aircraft == null or not is_instance_valid(_observer_aircraft):
		return
	var aid := _observer_aircraft_id
	var is_su30 := (aid == "su30_1" or aid == "su30_2")
	var is_aewc := (aid == "c295_aewc")
	var is_casa := (aid == "casa212")
	var is_vn8618 := (aid == "vn8618")
	var callsign := _get_observer_callsign(aid).to_upper()
	var phase_s := str(_observer_aircraft.call("get_flight_phase"))
	var pos: Vector3 = _observer_aircraft.call("get_aircraft_world_pos") as Vector3
	var alt_i := maxi(0, roundi(maxf(pos.y - 2.6, 0.0)))
	var kmh_i := maxi(0, roundi(float(_observer_aircraft.call("get_airspeed_kmh")))) if _observer_aircraft.has_method("get_airspeed_kmh") else 0

	if _observer_ico != null and UIIcons != null:
		if is_su30:
			UIIcons.set_icon_rect(_observer_ico, "fighter", Color(0.38, 0.94, 1.0))
		elif is_vn8618:
			UIIcons.set_icon_rect(_observer_ico, "helicopter", Color(1.0, 0.84, 0.34))
		elif is_aewc:
			UIIcons.set_icon_rect(_observer_ico, "radar", Color(0.36, 0.98, 0.78))
		elif is_casa:
			UIIcons.set_icon_rect(_observer_ico, "plane", Color(0.52, 0.92, 1.0))
		else:
			UIIcons.set_icon_rect(_observer_ico, "plane", Color(0.42, 0.94, 1.0))
	if _observer_lbl_title != null:
		_observer_lbl_title.text = callsign
	if _observer_lbl_linkt != null:
		if is_su30:
			var bay_lbl := "F1" if aid == "su30_1" else "F2"
			var is_air := _observer_aircraft.has_method("is_airborne") and bool(_observer_aircraft.call("is_airborne"))
			if is_air:
				var mtype_v: Variant = _observer_aircraft.get("_mission_type")
				var mtype := str(mtype_v) if mtype_v != null else "CAP"
				if mtype == "INTERCEPT":
					_observer_lbl_linkt.text = "ĐÁNH CHẶN QRA · BARS 4KM"
					_observer_lbl_linkt.add_theme_color_override("font_color", Color(1.0, 0.50, 0.34))
				elif mtype == "EXERCISE":
					_observer_lbl_linkt.text = "DIỄN TẬP BẮN ĐẠN THẬT"
					_observer_lbl_linkt.add_theme_color_override("font_color", Color(1.0, 0.72, 0.30))
				elif mtype == "RECON":
					_observer_lbl_linkt.text = "TRINH SÁT KHÔNG ẢNH"
					_observer_lbl_linkt.add_theme_color_override("font_color", Color(0.46, 0.94, 1.0))
				else:
					_observer_lbl_linkt.text = "TUẦN TRA CAP · BARS 4KM"
					_observer_lbl_linkt.add_theme_color_override("font_color", Color(0.32, 1.0, 0.76))
			elif phase_s.contains("Nạp Dầu"):
				_observer_lbl_linkt.text = "TÁI TRANG BỊ QRA %s" % bay_lbl
				_observer_lbl_linkt.add_theme_color_override("font_color", Color(1.0, 0.80, 0.36))
			else:
				_observer_lbl_linkt.text = "TRỰC CHIẾN QRA LÔ P-I (%s)" % bay_lbl
				_observer_lbl_linkt.add_theme_color_override("font_color", Color(0.58, 0.90, 1.0))
		elif is_aewc:
			var on_st := bool(_observer_aircraft.call("is_on_station"))
			_observer_lbl_linkt.text = "LINK-T ACTIVE" if on_st else "LINK-T STANDBY"
			_observer_lbl_linkt.add_theme_color_override("font_color", Color(0.28, 1.0, 0.68) if on_st else Color(0.68, 0.88, 0.96))
		elif is_casa:
			_observer_lbl_linkt.text = "TUẦN THÁM BIỂN ĐẢO"
			_observer_lbl_linkt.add_theme_color_override("font_color", Color(0.42, 0.96, 0.82))
		elif is_vn8618:
			var dest_v: Variant = _observer_aircraft.get("_active_dest_id")
			var mk_v: Variant = _observer_aircraft.get("_active_mission_kind")
			var dest_s := str(dest_v) if dest_v != null else ""
			var mk_s := str(mk_v) if mk_v != null else ""
			var badge_txt := "TIẾP TẾ ĐẠI HÙNG-TS" if dest_s == "oil_rig" else "TIẾP TẾ DK1 & DẦU KHÍ"
			var badge_col := Color(1.0, 0.82, 0.34)
			if mk_s == "rig_medevac":
				badge_txt = "MEDEVAC GIÀN KHOAN"
				badge_col = Color(1.0, 0.44, 0.34)
			elif mk_s == "storm_evac":
				badge_txt = "DI TẢN BÃO ĐẠI HÙNG-TS"
				badge_col = Color(1.0, 0.58, 0.24)
			elif mk_s == "crew_change":
				badge_txt = "THAY CA GIÀN ĐẠI HÙNG-TS"
				badge_col = Color(0.36, 0.98, 0.78)
			_observer_lbl_linkt.text = badge_txt
			_observer_lbl_linkt.add_theme_color_override("font_color", badge_col)
		else:
			var is_med := bool(_observer_aircraft.call("is_medevac_mission"))
			_observer_lbl_linkt.text = "MEDEVAC ƯU TIÊN" if is_med else "VẬN TẢI ĐẤT LIỀN"
			_observer_lbl_linkt.add_theme_color_override("font_color", Color(1.0, 0.72, 0.42) if is_med else Color(0.46, 0.94, 1.0))
	if _observer_lbl_telem != null:
		_observer_lbl_telem.text = "%s · CAO %dm · %d km/h" % [phase_s, alt_i, kmh_i]


# ==============================================================================
# V7.4.0 WAVE 6 — LIVE-FIRE EXERCISE OBSERVER CAMERA OVERLAY (layer = 38, 0 emoji)
# ==============================================================================
func _sync_observer_input_block_flag() -> void:
	if GameState != null:
		GameState.aircraft_observer_open = _aircraft_observer_active or _exercise_cam_active or _sar_cam_active or _field_op_cam_active


func _setup_exercise_cam_hud() -> void:
	if _exercise_cam_hud_layer != null:
		return
	_exercise_cam_hud_layer = CanvasLayer.new()
	_exercise_cam_hud_layer.name = "ExerciseObserverHUD"
	_exercise_cam_hud_layer.layer = 38
	_exercise_cam_hud_layer.visible = false
	add_child(_exercise_cam_hud_layer)

	_exercise_cam_safe_root = Control.new()
	_exercise_cam_safe_root.name = "ExerciseCamSafeRoot"
	_exercise_cam_safe_root.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_exercise_cam_safe_root.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_exercise_cam_hud_layer.add_child(_exercise_cam_safe_root)

	_exercise_cam_top_bar = HBoxContainer.new()
	_exercise_cam_top_bar.name = "ExerciseCamTopBar"
	_exercise_cam_top_bar.anchor_left = 0.0
	_exercise_cam_top_bar.anchor_top = 0.0
	_exercise_cam_top_bar.anchor_right = 1.0
	_exercise_cam_top_bar.anchor_bottom = 0.0
	_exercise_cam_top_bar.offset_left = 0.0
	_exercise_cam_top_bar.offset_top = 0.0
	_exercise_cam_top_bar.offset_right = 0.0
	_exercise_cam_top_bar.offset_bottom = 58.0
	_exercise_cam_top_bar.add_theme_constant_override("separation", 8)
	_exercise_cam_top_bar.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_exercise_cam_safe_root.add_child(_exercise_cam_top_bar)

	var pill_st := StyleBoxFlat.new()
	pill_st.bg_color = Color(0.05, 0.08, 0.14, 0.86)
	pill_st.border_color = Color(1.0, 0.56, 0.28, 0.78)
	pill_st.set_border_width_all(1)
	pill_st.set_corner_radius_all(10)
	pill_st.content_margin_left = 12
	pill_st.content_margin_right = 12
	pill_st.content_margin_top = 6
	pill_st.content_margin_bottom = 6

	var info_pill := PanelContainer.new()
	info_pill.name = "ExerciseCamInfoPill"
	info_pill.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	info_pill.add_theme_stylebox_override("panel", pill_st)
	info_pill.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_exercise_cam_top_bar.add_child(info_pill)

	var pill_vb := VBoxContainer.new()
	pill_vb.add_theme_constant_override("separation", 2)
	pill_vb.mouse_filter = Control.MOUSE_FILTER_IGNORE
	info_pill.add_child(pill_vb)

	var row1 := HBoxContainer.new()
	row1.add_theme_constant_override("separation", 8)
	row1.mouse_filter = Control.MOUSE_FILTER_IGNORE
	pill_vb.add_child(row1)

	var ico := UIIcons.make_icon_rect("missile", 18, Color(1.0, 0.56, 0.36))
	ico.mouse_filter = Control.MOUSE_FILTER_IGNORE
	row1.add_child(ico)

	_exercise_cam_lbl_title = Label.new()
	_exercise_cam_lbl_title.name = "LblExerciseCamTitle"
	_exercise_cam_lbl_title.text = "CAMERA DIỄN TẬP BẮN ĐẠN THẬT"
	_exercise_cam_lbl_title.add_theme_font_size_override("font_size", 14)
	_exercise_cam_lbl_title.add_theme_color_override("font_color", Color(1.0, 0.90, 0.42))
	_exercise_cam_lbl_title.mouse_filter = Control.MOUSE_FILTER_IGNORE
	row1.add_child(_exercise_cam_lbl_title)

	_exercise_cam_lbl_status = Label.new()
	_exercise_cam_lbl_status.name = "LblExerciseCamStatus"
	_exercise_cam_lbl_status.text = "TRỰC TIẾP BDA"
	_exercise_cam_lbl_status.add_theme_font_size_override("font_size", 12)
	_exercise_cam_lbl_status.add_theme_color_override("font_color", Color(1.0, 0.62, 0.36))
	_exercise_cam_lbl_status.mouse_filter = Control.MOUSE_FILTER_IGNORE
	row1.add_child(_exercise_cam_lbl_status)

	_exercise_cam_lbl_bda = Label.new()
	_exercise_cam_lbl_bda.name = "LblExerciseCamBDA"
	_exercise_cam_lbl_bda.text = "Toàn cảnh diễn tập · Hạ 0/0 mục tiêu · Điểm BDA: 0"
	_exercise_cam_lbl_bda.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_exercise_cam_lbl_bda.clip_text = true
	_exercise_cam_lbl_bda.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
	_exercise_cam_lbl_bda.add_theme_font_size_override("font_size", 12)
	_exercise_cam_lbl_bda.add_theme_color_override("font_color", Color(0.90, 0.96, 1.0))
	_exercise_cam_lbl_bda.mouse_filter = Control.MOUSE_FILTER_IGNORE
	pill_vb.add_child(_exercise_cam_lbl_bda)

	var btn_st := StyleBoxFlat.new()
	btn_st.bg_color = Color(0.05, 0.16, 0.28, 0.92)
	btn_st.border_color = Color(0.36, 0.88, 1.0, 0.85)
	btn_st.set_border_width_all(1)
	btn_st.set_corner_radius_all(10)
	btn_st.content_margin_left = 10
	btn_st.content_margin_right = 10

	var btn_pressed := StyleBoxFlat.new()
	btn_pressed.bg_color = Color(0.12, 0.34, 0.50, 0.96)
	btn_pressed.border_color = Color(1.0, 0.88, 0.36, 0.95)
	btn_pressed.set_border_width_all(2)
	btn_pressed.set_corner_radius_all(10)
	btn_pressed.content_margin_left = 10
	btn_pressed.content_margin_right = 10

	var exit_st := StyleBoxFlat.new()
	exit_st.bg_color = Color(0.34, 0.08, 0.09, 0.94)
	exit_st.border_color = Color(1.0, 0.44, 0.38, 0.88)
	exit_st.set_border_width_all(1)
	exit_st.set_corner_radius_all(10)
	exit_st.content_margin_left = 10
	exit_st.content_margin_right = 10

	var btn_hb := HBoxContainer.new()
	btn_hb.name = "ExerciseCamButtons"
	btn_hb.add_theme_constant_override("separation", 8)
	btn_hb.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_exercise_cam_top_bar.add_child(btn_hb)

	_exercise_cam_btn_cycle = Button.new()
	_exercise_cam_btn_cycle.name = "BtnExerciseCamCycle"
	_exercise_cam_btn_cycle.focus_mode = Control.FOCUS_NONE
	_exercise_cam_btn_cycle.text = "Đổi Mục Tiêu [TAB]"
	_exercise_cam_btn_cycle.custom_minimum_size = Vector2(180, 48)
	_exercise_cam_btn_cycle.clip_text = true
	_exercise_cam_btn_cycle.add_theme_font_size_override("font_size", 13)
	_exercise_cam_btn_cycle.add_theme_color_override("font_color", Color(0.95, 0.99, 1.0))
	_exercise_cam_btn_cycle.add_theme_stylebox_override("normal", btn_st)
	_exercise_cam_btn_cycle.add_theme_stylebox_override("hover", btn_st)
	_exercise_cam_btn_cycle.add_theme_stylebox_override("pressed", btn_pressed)
	UIIcons.apply_button_icon(_exercise_cam_btn_cycle, "radar", 18, Color(0.46, 0.96, 1.0))
	_exercise_cam_btn_cycle.pressed.connect(_on_exercise_cam_cycle_pressed)
	btn_hb.add_child(_exercise_cam_btn_cycle)

	_exercise_cam_btn_exit = Button.new()
	_exercise_cam_btn_exit.name = "BtnExerciseCamExit"
	_exercise_cam_btn_exit.focus_mode = Control.FOCUS_NONE
	_exercise_cam_btn_exit.text = "Thoát Camera [ESC]"
	_exercise_cam_btn_exit.custom_minimum_size = Vector2(168, 48)
	_exercise_cam_btn_exit.clip_text = true
	_exercise_cam_btn_exit.add_theme_font_size_override("font_size", 13)
	_exercise_cam_btn_exit.add_theme_color_override("font_color", Color(1.0, 0.94, 0.92))
	_exercise_cam_btn_exit.add_theme_stylebox_override("normal", exit_st)
	_exercise_cam_btn_exit.add_theme_stylebox_override("hover", exit_st)
	_exercise_cam_btn_exit.add_theme_stylebox_override("pressed", btn_pressed)
	UIIcons.apply_button_icon(_exercise_cam_btn_exit, "exit", 18, Color(1.0, 0.78, 0.74))
	_exercise_cam_btn_exit.pressed.connect(_on_exercise_cam_exit_pressed)
	btn_hb.add_child(_exercise_cam_btn_exit)

	var vp := get_viewport()
	if vp != null and not vp.size_changed.is_connected(_apply_exercise_cam_hud_safe_area):
		vp.size_changed.connect(_apply_exercise_cam_hud_safe_area)
	_apply_exercise_cam_hud_safe_area()


func _apply_exercise_cam_hud_safe_area() -> void:
	var vp := get_viewport()
	if vp == null or _exercise_cam_safe_root == null:
		return
	var vp_size := vp.get_visible_rect().size
	if vp_size.x <= 0.0 or vp_size.y <= 0.0:
		return
	TacticalHUDWidgets.apply_ios_safe_area(_exercise_cam_safe_root, vp, 12.0)
	var safe_w := maxf(320.0, vp_size.x - _exercise_cam_safe_root.offset_left + _exercise_cam_safe_root.offset_right)
	var narrow := safe_w < 820.0
	var ultra := safe_w < 680.0
	var fs := 12 if narrow else 13
	if _exercise_cam_btn_cycle != null:
		_exercise_cam_btn_cycle.custom_minimum_size = Vector2(126.0 if ultra else (148.0 if narrow else 180.0), 48.0)
		_exercise_cam_btn_cycle.add_theme_font_size_override("font_size", fs)
		_exercise_cam_btn_cycle.text = "Đổi Mục Tiêu" if narrow else "Đổi Mục Tiêu [TAB]"
	if _exercise_cam_btn_exit != null:
		_exercise_cam_btn_exit.custom_minimum_size = Vector2(104.0 if ultra else (132.0 if narrow else 168.0), 48.0)
		_exercise_cam_btn_exit.add_theme_font_size_override("font_size", fs)
		_exercise_cam_btn_exit.text = "Thoát" if ultra else ("Thoát Cam" if narrow else "Thoát Camera [ESC]")
	if _exercise_cam_lbl_title != null:
		_exercise_cam_lbl_title.add_theme_font_size_override("font_size", 13 if narrow else 14)
		_exercise_cam_lbl_title.text = "CAMERA TẬP TRẬN" if ultra else "CAMERA DIỄN TẬP BẮN ĐẠN THẬT"
	if _exercise_cam_lbl_status != null:
		_exercise_cam_lbl_status.visible = not ultra


func _on_tablet_exercise_camera_toggle_requested() -> void:
	if _exercise_director == null or not is_instance_valid(_exercise_director):
		return
	if _exercise_director.is_exercise_camera_active():
		_exercise_director.set_exercise_camera_active(false)
		return
	if not _exercise_director.is_exercise_active():
		if _hud != null:
			_hud.show_toast("[DIỄN TẬP] Chưa có cuộc diễn tập bắn đạn thật nào đang chạy! Hãy mở Tablet -> Tập Trận và bấm Bắt Đầu Tập Trận trước.", 4.8, "missile", "player")
		return
	if GameState.title_screen_open or GameState.cinematic_playing or InteriorManager.is_transitioning or is_any_minigame_active():
		return
	if _exercise_cam_hud_layer == null:
		_setup_exercise_cam_hud()
	if _aircraft_observer_active:
		_exit_aircraft_observer_mode(true)
	if _sar_cam_active:
		_exit_sar_observer_mode(true)
	if _field_op_cam_active:
		exit_field_op_camera(true)
	if not _active_aerial_mode.is_empty():
		exit_active_aerial_mode(true)
	if _defense_hud != null and is_instance_valid(_defense_hud):
		if _defense_hud.is_console_open() or _defense_hud.is_live_cam_open() or _defense_live_cam_active:
			_defense_hud.close_hud()
	if _defense_live_cam_active:
		_on_defense_live_cam_exited()
	_close_hq179_cic_live_cam_if_active()
	_close_binoculars_if_open()
	_close_oil_scada_if_open()
	if _sit_chill != null and _sit_chill.is_sitting():
		_sit_chill.stand_up(true)
	_exercise_director.toggle_exercise_camera()


func _on_exercise_cam_cycle_pressed() -> void:
	if AudioManager != null and AudioManager.has_method("play_ui_click"):
		AudioManager.call("play_ui_click")
	if _exercise_director != null and is_instance_valid(_exercise_director):
		_exercise_director.cycle_exercise_camera_target()
	_refresh_exercise_cam_hud()


func _on_exercise_cam_exit_pressed() -> void:
	if AudioManager != null and AudioManager.has_method("play_ui_click"):
		AudioManager.call("play_ui_click")
	if _exercise_director != null and is_instance_valid(_exercise_director):
		_exercise_director.set_exercise_camera_active(false)


func _on_exercise_bda_updated(bda: Dictionary) -> void:
	if _exercise_cam_active:
		_refresh_exercise_cam_hud(bda)


func _refresh_exercise_cam_hud(bda_override: Dictionary = {}) -> void:
	if _exercise_cam_lbl_bda == null or _exercise_director == null or not is_instance_valid(_exercise_director):
		return
	var bda: Dictionary = bda_override if not bda_override.is_empty() else _exercise_director.get_bda_snapshot()
	var sc_lbl := str(bda.get("scenario_label", "Diễn Tập Liên Quân"))
	var dest := int(bda.get("destroyed", 0))
	var tot := int(bda.get("total_targets", bda.get("total", 0)))
	var rem := int(bda.get("remaining", maxi(tot - dest, 0)))
	var acc := int(roundf(float(bda.get("accuracy_pct", 0.0))))
	var sc := int(bda.get("score", 0))
	_exercise_cam_lbl_bda.text = "%s · Đã hạ %d/%d (còn %d) · Chính xác %d%% · Điểm %d" % [
		sc_lbl, dest, tot, rem, acc, sc
	]
	if _exercise_cam_lbl_status != null:
		var done := bool(bda.get("completed", false))
		_exercise_cam_lbl_status.text = "HOÀN THÀNH" if done else "TRỰC TIẾP BDA"
		_exercise_cam_lbl_status.add_theme_color_override("font_color", Color(0.32, 0.98, 0.64) if done else Color(1.0, 0.62, 0.36))


func _on_exercise_camera_changed(active: bool) -> void:
	if active:
		if _exercise_cam_hud_layer == null:
			_setup_exercise_cam_hud()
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
		GameState.release_mouse_capture()

		_exercise_cam_entered_from_interior = InteriorManager.is_inside_interior
		_exercise_cam_saved_vehicle = _active_vehicle
		_exercise_cam_saved_csb_walk = (
			(_active_vehicle == _csb8002 and _csb8002 != null and is_instance_valid(_csb8002) and _csb8002.is_walking_onboard())
			or (_active_vehicle == _csb8005 and _csb8005 != null and is_instance_valid(_csb8005) and _csb8005.is_walking_onboard())
		)
		_exercise_cam_saved_hq179_walk = (_active_vehicle == _hq179 and _hq179 != null and is_instance_valid(_hq179) and _hq179.is_deck_walking())
		_exercise_cam_saved_chauffeur = _is_active_vehicle_in_chauffeur_mode()

		if _exercise_cam_saved_vehicle != null and is_instance_valid(_exercise_cam_saved_vehicle):
			if _vehicle_hud != null:
				_vehicle_hud.visible = false
			if _sub_hud != null:
				_sub_hud.visible = false
			if _csb8002_hud != null:
				_csb8002_hud.visible = false
			if _hq179_hud != null:
				_hq179_hud.visible = false
		elif _player != null and is_instance_valid(_player):
			_player.suppress_weather_hotkey_g = true
			_player.set_player_active(false)
			if not _exercise_cam_entered_from_interior:
				_player.visible = true
				if _player._avatar_root != null:
					_player._avatar_root.visible = true
					_player._avatar_root.rotation = Vector3.ZERO

		_exercise_cam_active = true
		_sync_observer_input_block_flag()
		_far_island_culled = false
		_tablet_3d_culled = false
		_apply_detail_cull_state()

		if _hud != null:
			_hud.set_hud_mode("uav")
		if _exercise_cam_hud_layer != null:
			_exercise_cam_hud_layer.visible = true
		_apply_exercise_cam_hud_safe_area()
		_refresh_exercise_cam_hud()
		_sync_atmosphere(true)
		_update_rain_particles()
		_update_storm_spindrift(0.0)
		return

	# Deactivating Exercise Observer Camera
	var was_active := _exercise_cam_active
	_exercise_cam_active = false
	_sync_observer_input_block_flag()
	if _exercise_cam_hud_layer != null and is_instance_valid(_exercise_cam_hud_layer):
		_exercise_cam_hud_layer.visible = false
	if _field_op_hud_layer != null and is_instance_valid(_field_op_hud_layer):
		_field_op_hud_layer.visible = false

	var from_interior := _exercise_cam_entered_from_interior
	var saved_veh := _exercise_cam_saved_vehicle
	var saved_csb_walk := _exercise_cam_saved_csb_walk
	var saved_hq179_walk := _exercise_cam_saved_hq179_walk
	var saved_chauf := _exercise_cam_saved_chauffeur
	_exercise_cam_entered_from_interior = false
	_exercise_cam_saved_vehicle = null
	_exercise_cam_saved_csb_walk = false
	_exercise_cam_saved_hq179_walk = false
	_exercise_cam_saved_chauffeur = false

	if not was_active or not is_inside_tree():
		return
	if GameState.title_screen_open or GameState.cinematic_playing:
		return

	if from_interior and InteriorManager.is_inside_interior:
		_far_island_culled = false
		_tablet_3d_culled = false
		if InteriorManager._uses_live_layer_isolation(InteriorManager.current_building_id):
			_restore_all_far_culled_details()
			if _nav_region != null and is_instance_valid(_nav_region):
				_nav_region.visible = true
		if _player != null and is_instance_valid(_player):
			_player.suppress_weather_hotkey_g = false
			_player.set_player_active(true)
		if _hud != null and is_instance_valid(_hud):
			_hud.set_hud_mode("foot")
			_hud.set_interior_mode(true)
			if _player != null and is_instance_valid(_player):
				_hud.set_camera_mode_label(_player.is_third_person)
	elif saved_veh != null and is_instance_valid(saved_veh) and _active_vehicle == saved_veh:
		if _active_vehicle == _ssn189:
			if _hud != null:
				_hud.set_hud_mode("submarine")
			if _sub_hud != null:
				_sub_hud.visible = true
		elif _active_vehicle == _csb8002 or _active_vehicle == _csb8005:
			if _hud != null:
				_hud.set_hud_mode("onboard_walk" if saved_csb_walk else "submarine")
			if _csb8002_hud != null:
				_csb8002_hud.visible = true
		elif _active_vehicle == _hq179:
			if _hud != null:
				_hud.set_hud_mode("onboard_walk" if saved_hq179_walk else "submarine")
			if _hq179_hud != null:
				_hq179_hud.visible = true
		elif saved_chauf:
			if _hud != null:
				_hud.set_hud_mode("chauffeur")
		else:
			if _hud != null:
				_hud.set_hud_mode("vehicle")
			if _vehicle_hud != null:
				_vehicle_hud.visible = true
	elif _active_vehicle == null:
		if _player != null and is_instance_valid(_player):
			_player.suppress_weather_hotkey_g = false
			_player.set_player_active(true)
			if _player._camera != null and is_instance_valid(_player._camera):
				_player._camera.current = true
				_player._camera.make_current()
		if _hud != null and is_instance_valid(_hud):
			_hud.set_hud_mode("foot")
			_hud.set_interior_mode(InteriorManager.is_inside_interior)
			if _player != null and is_instance_valid(_player):
				_hud.set_camera_mode_label(_player.is_third_person)

	_last_prompt_visible = false
	_last_prompt_text = ""
	_last_chauffeur_prompt_visible = false
	GameState.has_interact_prompt = false
	_sync_atmosphere(true)
	_update_rain_particles()
	_update_storm_spindrift(0.0)
	_sync_far_island_detail_culling()
	if _active_vehicle == null:
		_scan_timer = PROXIMITY_SCAN_INTERVAL
		_scan_nearby_interactables()


func build_atc_flight_report() -> String:
	var su1_str := "Đậu QRA P-I"
	var su2_str := "Đậu QRA P-I"
	if _su30_squadron != null and is_instance_valid(_su30_squadron) and _su30_squadron.has_method("get_jet_node"):
		var j1: Node = _su30_squadron.call("get_jet_node", 0) as Node
		if j1 != null and is_instance_valid(j1) and j1.has_method("get_flight_phase"):
			su1_str = str(j1.call("get_flight_phase"))
			var s1 := float(j1.call("get_airspeed_kmh")) if j1.has_method("get_airspeed_kmh") else 0.0
			if s1 > 10.0:
				su1_str = "%s (%d km/h)" % [su1_str, roundi(s1)]
		var j2: Node = _su30_squadron.call("get_jet_node", 1) as Node
		if j2 != null and is_instance_valid(j2) and j2.has_method("get_flight_phase"):
			su2_str = str(j2.call("get_flight_phase"))
			var s2 := float(j2.call("get_airspeed_kmh")) if j2.has_method("get_airspeed_kmh") else 0.0
			if s2 > 10.0:
				su2_str = "%s (%d km/h)" % [su2_str, roundi(s2)]

	var casa_str := "Đậu sân đỗ"
	if _casa212 != null and is_instance_valid(_casa212):
		casa_str = _casa212.get_flight_phase()
		var casa_kmh := _casa212.get_airspeed_kmh()
		if casa_kmh > 10.0:
			casa_str = "%s (%d km/h)" % [casa_str, roundi(casa_kmh)]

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

	var c295m_str := "Đậu Stand 1"
	if _c295_transport != null and is_instance_valid(_c295_transport):
		c295m_str = _c295_transport.get_flight_phase()

	var aewc_str := "Trực chiến Nhà vòm S2"
	if _c295_aewc != null and is_instance_valid(_c295_aewc):
		aewc_str = _c295_aewc.get_flight_phase()

	var weather_vi := GameState.get_weather_label_vi()
	var wind_kmh := roundi(_atc_controller.get_wind_kmh()) if _atc_controller != null else roundi(GameState.wind_speed_kmh)
	var wave_m := GameState.get_display_wave_height_m()
	var rwy_state := _atc_controller.get_runway_status_vi() if _atc_controller != null else ("Hạn chế gió giật" if GameState.storm_factor >= 0.55 else "Khai thác tốt")

	return "[KHÔNG LƯU ATC 09/27] Su-30MK2 8581: %s | Su-30MK2 8582: %s | CASA-212: %s | C-295M: %s | AEW&C 8904: %s | UAV-01: %s | VN-8618: %s | ĐB 09/27: %s (%s, gió %d km/h, sóng %.1fm)" % [
		su1_str, su2_str, casa_str, c295m_str, aewc_str, uav_str, vn_str, rwy_state, weather_vi, wind_kmh, wave_m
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
	if _is_binoculars_open() or _is_oil_scada_open() or is_any_minigame_active() or not _active_aerial_mode.is_empty() or _defense_live_cam_active or _aircraft_observer_active or _exercise_cam_active or _is_hq179_cic_live_cam_active():
		_touch_move_cache = Vector2.ZERO
		return
	_touch_move_cache = move_vec
	if _sit_chill != null and _sit_chill.is_sitting():
		return
	if _active_vehicle != null and is_instance_valid(_active_vehicle):
		if _active_vehicle.has_method("set_touch_input"):
			_active_vehicle.call("set_touch_input", _touch_move_cache, Vector2.ZERO)
	else:
		_player.set_virtual_move(_touch_move_cache)


func _on_hud_sprint_toggled(active: bool) -> void:
	if _is_binoculars_open() or _is_oil_scada_open() or is_any_minigame_active() or not _active_aerial_mode.is_empty() or _defense_live_cam_active or _aircraft_observer_active or _exercise_cam_active or _is_hq179_cic_live_cam_active():
		active = false
	if _player != null and is_instance_valid(_player) and _player.has_method("set_touch_sprint"):
		_player.call("set_touch_sprint", active and _active_vehicle == null)
	if _hq179 != null and is_instance_valid(_hq179) and _hq179.has_method("set_touch_sprint"):
		_hq179.call("set_touch_sprint", active and _active_vehicle == _hq179)
	if _csb8002 != null and is_instance_valid(_csb8002) and _csb8002.has_method("set_touch_sprint"):
		_csb8002.call("set_touch_sprint", active and _active_vehicle == _csb8002)
	if _csb8005 != null and is_instance_valid(_csb8005) and _csb8005.has_method("set_touch_sprint"):
		_csb8005.call("set_touch_sprint", active and _active_vehicle == _csb8005)


func _on_hud_look_dragged(delta_px: Vector2) -> void:
	if _is_binoculars_open() or _is_oil_scada_open() or is_any_minigame_active() or not _active_aerial_mode.is_empty() or _defense_live_cam_active or _aircraft_observer_active or _exercise_cam_active or _is_hq179_cic_live_cam_active():
		return
	if _sit_chill != null and _sit_chill.is_sitting():
		_sit_chill.apply_orbit_drag(delta_px)
		return
	if _active_vehicle != null and is_instance_valid(_active_vehicle):
		if _active_vehicle.has_method("set_touch_input"):
			_active_vehicle.call("set_touch_input", _touch_move_cache, delta_px)
	else:
		_player.apply_look_delta(delta_px)


func _on_hud_jump_pressed() -> void:
	if _is_binoculars_open() or _is_oil_scada_open() or is_any_minigame_active() or not _active_aerial_mode.is_empty() or _defense_live_cam_active or _aircraft_observer_active or _exercise_cam_active or _is_hq179_cic_live_cam_active():
		return
	if _sit_chill != null and _sit_chill.is_sitting():
		_sit_chill.stand_up()
		return
	if _active_vehicle == null:
		_player.request_jump()


func _on_toggle_camera() -> void:
	if _is_binoculars_open() or _is_oil_scada_open() or is_any_minigame_active() or not _active_aerial_mode.is_empty() or _defense_live_cam_active or _aircraft_observer_active or _exercise_cam_active or _is_hq179_cic_live_cam_active():
		return
	if _sit_chill != null and _sit_chill.is_sitting():
		return
	if _active_vehicle != null and is_instance_valid(_active_vehicle):
		if _active_vehicle == _hq179:
			_hq179.cycle_camera_mode()
			return
		var cam_action := "periscope" if _active_vehicle == _ssn189 else "cam"
		_active_vehicle.call("trigger_action", cam_action)
		if _active_vehicle != _ssn189 and _active_vehicle != _csb8002 and _active_vehicle != _csb8005 and not _is_active_vehicle_in_chauffeur_mode():
			_vehicle_hud.set_actions(_active_vehicle.call("get_action_buttons"))
		return
	var is_tpp := _player.toggle_camera_mode()
	_hud.set_camera_mode_label(is_tpp)


func _on_csb8002_walk_mode_changed(walking: bool) -> void:
	if (_active_vehicle != _csb8002 and _active_vehicle != _csb8005) or _hud == null or not _active_aerial_mode.is_empty():
		return
	_touch_move_cache = Vector2.ZERO
	_hud.set_hud_mode("onboard_walk" if walking else "submarine")


func _on_hq179_walk_mode_changed(walking: bool) -> void:
	if _active_vehicle != _hq179 or _hud == null or not _active_aerial_mode.is_empty() or _aircraft_observer_active or _exercise_cam_active:
		return
	_touch_move_cache = Vector2.ZERO
	_hud.set_hud_mode("onboard_walk" if walking else "submarine")


# ==============================================================================
# V6.0.4 WAVE 3 — PORT RHIB DAVIT, HOIST & BASTION-P / S-400 FIRE CONTROL FLOW
# ==============================================================================
func _get_active_csb_rhib() -> CSBRhibCano:
	if _active_vehicle == _csb8005 or _active_vehicle == _csb8005_rhib:
		return _csb8005_rhib
	return _csb_rhib_cano


func _sync_csb8002_rhib_hud_state() -> void:
	if _csb8002_hud == null or not is_instance_valid(_csb8002_hud):
		return
	var rhib := _get_active_csb_rhib()
	if rhib == null or not is_instance_valid(rhib):
		_csb8002_hud.set_rhib_state(false, false)
	else:
		var deployed := rhib.get_rhib_state() != CSBRhibCano.RhibState.STOWED_ON_DAVIT
		_csb8002_hud.set_rhib_state(deployed, rhib.can_hoist_now())
	if _csb8002_hud.has_method("set_onboard_crew_prompt"):
		var crew_prompt := ""
		if _active_vehicle == _csb8005 and _csb8005 != null and is_instance_valid(_csb8005) and _csb8005.is_walking_onboard():
			var crew_n := _find_nearby_csb8005_crew()
			if crew_n != null:
				var c_name := str(crew_n.get("display_name")) if crew_n.get("display_name") != null else (str(crew_n.get("npc_name")) if crew_n.get("npc_name") != null else "Thủy Thủ CSB 8005")
				crew_prompt = "[E] Trò Chuyện · %s" % c_name
		_csb8002_hud.call("set_onboard_crew_prompt", crew_prompt)


func _find_nearby_csb8005_crew() -> Node:
	if _csb8005 == null or not is_instance_valid(_csb8005) or not _csb8005.has_method("get_nearest_interactable_crew"):
		return null
	var ref_pos: Vector3 = _player.global_position if (_player != null and is_instance_valid(_player)) else _csb8005.global_position
	if _active_vehicle == _csb8005 and _csb8005.is_walking_onboard():
		var loc_v: Variant = _csb8005.get("_onboard_local_pos")
		if loc_v is Vector3:
			ref_pos = _csb8005.to_global(loc_v as Vector3)
	var crew_v: Variant = _csb8005.call("get_nearest_interactable_crew", ref_pos, 2.8)
	if crew_v is Node and is_instance_valid(crew_v as Node):
		return crew_v as Node
	return null


func _open_csb8005_crew_dialogue(crew_npc: Node) -> void:
	if crew_npc == null or not is_instance_valid(crew_npc) or _hud == null or not is_instance_valid(_hud):
		return
	if _csb8002_hud != null and is_instance_valid(_csb8002_hud) and _csb8002_hud.visible:
		_modal_saved_csb_hud = true
		_csb8002_hud.visible = false
	var ref_pos: Vector3 = _player.global_position if (_player != null and is_instance_valid(_player)) else _csb8005.global_position
	if _csb8005 != null and is_instance_valid(_csb8005) and _csb8005.is_walking_onboard():
		var loc_v: Variant = _csb8005.get("_onboard_local_pos")
		if loc_v is Vector3:
			ref_pos = _csb8005.to_global(loc_v as Vector3)
	if _hud.has_method("show_npc_dialogue"):
		_hud.call("show_npc_dialogue", crew_npc, ref_pos)
	elif crew_npc.has_method("get_dialogue_data"):
		var dlg_v: Variant = crew_npc.call("get_dialogue_data", ref_pos)
		if dlg_v is Dictionary:
			_hud.open_npc_dialogue(dlg_v as Dictionary)


func _on_csb8005_crew_talk_requested() -> void:
	if _active_vehicle != _csb8005 or _csb8005 == null or not is_instance_valid(_csb8005) or not _csb8005.is_walking_onboard():
		return
	var crew_npc := _find_nearby_csb8005_crew()
	if crew_npc != null:
		_open_csb8005_crew_dialogue(crew_npc)


func _on_csb8005_nautical_chart_requested() -> void:
	_open_tablet_tab(0)


func _on_rhib_davit_state_changed(_new_state: int) -> void:
	_sync_csb8002_rhib_hud_state()


func _on_csb_davit_toggle_requested() -> void:
	var is_8005 := (_active_vehicle == _csb8005)
	var rhib: CSBRhibCano = _csb8005_rhib if is_8005 else _csb_rhib_cano
	var rhib_name := "CSB 8005-01" if is_8005 else "CSB 8002-01"
	var ship_name := "CSB 8005" if is_8005 else "CSB 8002"
	if rhib == null or not is_instance_valid(rhib):
		if is_8005 and _csb8005 != null and is_instance_valid(_csb8005):
			_csb8005.toggle_port_davit()
		elif not is_8005 and _csb8002 != null and is_instance_valid(_csb8002):
			_csb8002.toggle_port_davit()
		return
	var st := rhib.get_rhib_state()
	if st == CSBRhibCano.RhibState.STOWED_ON_DAVIT:
		rhib.request_lower_from_davit()
		_sync_csb8002_rhib_hud_state()
	elif st == CSBRhibCano.RhibState.DEPLOYED_WATER:
		if rhib.can_hoist_now():
			_handle_rhib_hoist_to_csb(false, rhib)
		elif _hud != null:
			_hud.show_toast("[XUỒNG %s] Canô RHIB đang ở xa mạn tàu (> 16m) hoặc tốc độ chênh lệch lớn (> 16 km/h). Hãy đưa Canô áp sát %s trước khi cẩu!" % [rhib_name, ship_name], 4.8, "", "player")
	elif _hud != null:
		_hud.show_toast("[XUỒNG %s] Cần cẩu xuồng đang vận hành cáp, vui lòng chờ giây lát..." % rhib_name, 3.0, "", "player")


func _on_rhib_hoist_requested() -> void:
	_handle_rhib_hoist_to_csb(_active_vehicle == _csb_rhib_cano, _csb_rhib_cano)


func _on_csb8005_rhib_hoist_requested() -> void:
	_handle_rhib_hoist_to_csb(_active_vehicle == _csb8005_rhib, _csb8005_rhib)


func _on_csb8005_rhib_chauffeur_arrived(_dest_name: String) -> void:
	if _active_vehicle == _csb8005_rhib and _csb8005_rhib != null and is_instance_valid(_csb8005_rhib):
		_hud.set_chauffeur_status(_csb8005_rhib.get_orderly_status_text(), -1)


func _on_chauffeur_hoist_pressed() -> void:
	if _active_vehicle == _csb_rhib_cano:
		_handle_rhib_hoist_to_csb(true, _csb_rhib_cano)
	elif _active_vehicle == _csb8005_rhib:
		_handle_rhib_hoist_to_csb(true, _csb8005_rhib)
	elif _active_vehicle == _hq179_boat:
		_handle_hq179_boat_hoist(true)


func _is_camera_inside_ship_interior() -> bool:
	if not _active_aerial_mode.is_empty() or _exercise_cam_active or _aircraft_observer_active or _defense_live_cam_active:
		return false
	if GameState != null and (GameState.title_screen_open or GameState.cinematic_playing):
		return false
	if _hq179 != null and is_instance_valid(_hq179) and _hq179.has_method("is_camera_inside_interior"):
		return bool(_hq179.call("is_camera_inside_interior"))
	return false


func _is_camera_inside_ship_hull() -> bool:
	if not _active_aerial_mode.is_empty() or _exercise_cam_active or _aircraft_observer_active or _defense_live_cam_active:
		return false
	if GameState != null and (GameState.title_screen_open or GameState.cinematic_playing):
		return false
	if _hq179 != null and is_instance_valid(_hq179) and _hq179.has_method("is_camera_inside_hull"):
		return bool(_hq179.call("is_camera_inside_hull"))
	return false


func _is_hq179_cic_live_cam_active() -> bool:
	if _hq179 != null and is_instance_valid(_hq179) and _hq179.has_method("is_cic_live_cam_active"):
		if bool(_hq179.call("is_cic_live_cam_active")):
			return true
	if InteriorManager == null or not InteriorManager.is_inside_interior:
		return false
	var room := InteriorManager.current_room
	if room != null and is_instance_valid(room) and room.has_method("is_cic_live_cam_active"):
		return bool(room.call("is_cic_live_cam_active"))
	return false


func _close_hq179_cic_live_cam_if_active() -> void:
	var closed_any := false
	if _hq179 != null and is_instance_valid(_hq179) and _hq179.has_method("exit_cic_live_cam"):
		var was_seamless_cic := _hq179.has_method("is_cic_live_cam_active") and bool(_hq179.call("is_cic_live_cam_active"))
		if was_seamless_cic:
			_hq179.call("exit_cic_live_cam")
			closed_any = true
	if InteriorManager != null and InteriorManager.is_inside_interior:
		var room := InteriorManager.current_room
		if room != null and is_instance_valid(room) and room.has_method("is_cic_live_cam_active") and bool(room.call("is_cic_live_cam_active")):
			if room.has_method("exit_cic_live_cam"):
				room.call("exit_cic_live_cam")
			closed_any = true
	if closed_any:
		_far_island_culled = false
		_restore_all_far_culled_details()
		_last_prompt_visible = false
		_last_prompt_text = ""
		if is_inside_tree():
			_sync_atmosphere(true)
			_update_rain_particles()
			_update_storm_spindrift(0.0)


func _on_outfit_modal_requested() -> void:
	if _hud == null or not is_instance_valid(_hud):
		return
	if (
		GameState.title_screen_open
		or GameState.cinematic_playing
		or GameState.photo_mode_open
		or is_any_minigame_active()
		or not _active_aerial_mode.is_empty()
		or _aircraft_observer_active
		or _exercise_cam_active
		or _sar_cam_active
		or _field_op_cam_active
		or _defense_live_cam_active
		or _is_hq179_cic_live_cam_active()
		or _is_oil_scada_open()
		or _is_hq_cctv_open()
		or _is_family_scene_playing()
	):
		return
	_close_binoculars_if_open()
	_on_hud_sprint_toggled(false)
	_touch_move_cache = Vector2.ZERO
	# ExplorationHUD ModalPanel renders on layer 10 while ship/vehicle HUDs render on layer 13:
	# save & hide active layer-13 HUDs before opening outfit_picker and restore on modal_closed!
	if _vehicle_hud != null and is_instance_valid(_vehicle_hud) and _vehicle_hud.visible:
		_modal_saved_vehicle_hud = true
		_vehicle_hud.visible = false
	if _sub_hud != null and is_instance_valid(_sub_hud) and _sub_hud.visible:
		_modal_saved_sub_hud = true
		_sub_hud.visible = false
	if _csb8002_hud != null and is_instance_valid(_csb8002_hud) and _csb8002_hud.visible:
		_modal_saved_csb_hud = true
		_csb8002_hud.visible = false
	if _hq179_hud != null and is_instance_valid(_hq179_hud) and _hq179_hud.visible:
		_modal_saved_hq179_hud = true
		_hq179_hud.visible = false
	_hud.open_modal("outfit_picker")
	if _hq179 != null and is_instance_valid(_hq179) and _hq179.has_method("_update_deck_walk_prompt_ui"):
		_hq179.call("_update_deck_walk_prompt_ui")


func _on_hq179_room_modal_requested(modal_id: String) -> void:
	var clean_id := modal_id.strip_edges()
	if clean_id.is_empty() or _hud == null or not is_instance_valid(_hud):
		return
	if (
		GameState.title_screen_open
		or GameState.cinematic_playing
		or GameState.tablet_open
		or GameState.modal_open
		or GameState.photo_mode_open
		or InteriorManager.is_transitioning
		or is_any_minigame_active()
		or _is_oil_scada_open()
		or _is_hq_cctv_open()
		or _is_family_scene_playing()
	):
		return
	if not _active_aerial_mode.is_empty() or _aircraft_observer_active or _exercise_cam_active or _defense_live_cam_active or _is_hq179_cic_live_cam_active():
		return
	_close_binoculars_if_open()
	_on_hud_sprint_toggled(false)
	_touch_move_cache = Vector2.ZERO
	# ExplorationHUD ModalPanel renders on layer 10 while HQ179HUD renders on layer 13:
	# hide HQ179HUD & deck walk prompt while modal is active and restore cleanly on modal_closed!
	if _hq179_hud != null and is_instance_valid(_hq179_hud) and _hq179_hud.visible:
		_modal_saved_hq179_hud = true
		_hq179_hud.visible = false
	_hud.open_modal(clean_id)
	if _hq179 != null and is_instance_valid(_hq179) and _hq179.has_method("_update_deck_walk_prompt_ui"):
		_hq179.call("_update_deck_walk_prompt_ui")


func _on_hud_modal_closed(modal_id: String) -> void:
	if modal_id == "hq_meeting_console":
		if _meeting_mgr != null and is_instance_valid(_meeting_mgr) and _meeting_mgr.has_method("get_live_debate_state"):
			var ds_v: Variant = _meeting_mgr.call("get_live_debate_state")
			if ds_v is Dictionary:
				var dph: int = int((ds_v as Dictionary).get("phase", 0))
				if dph >= 1 and _meeting_mgr.has_method("cancel_live_debate_session"):
					_meeting_mgr.call("cancel_live_debate_session")
		_exit_hq_meeting_3d_view(true)
	if modal_id == "sleep_picker":
		_sync_atmosphere(true)
		_update_rain_particles()
		_update_storm_spindrift(0.0)
	var can_restore := (
		_active_aerial_mode.is_empty()
		and not _aircraft_observer_active
		and not _exercise_cam_active
		and not _defense_live_cam_active
		and not _is_hq179_cic_live_cam_active()
		and not _is_binoculars_open()
		and not _is_oil_scada_open()
		and not _is_hq_cctv_open()
		and not GameState.title_screen_open
		and not GameState.cinematic_playing
		and not GameState.tablet_open
		and not GameState.modal_open
		and not GameState.photo_mode_open
	)
	if _modal_saved_vehicle_hud:
		_modal_saved_vehicle_hud = false
		if can_restore and _active_vehicle != null and _active_vehicle != _ssn189 and _active_vehicle != _csb8002 and _active_vehicle != _csb8005 and _active_vehicle != _hq179 and not _is_active_vehicle_in_chauffeur_mode() and _vehicle_hud != null and is_instance_valid(_vehicle_hud):
			_vehicle_hud.visible = true
	if _modal_saved_sub_hud:
		_modal_saved_sub_hud = false
		if can_restore and _active_vehicle == _ssn189 and _sub_hud != null and is_instance_valid(_sub_hud):
			_sub_hud.visible = true
	if _modal_saved_csb_hud:
		_modal_saved_csb_hud = false
		if can_restore and (_active_vehicle == _csb8002 or _active_vehicle == _csb8005) and _csb8002_hud != null and is_instance_valid(_csb8002_hud):
			_csb8002_hud.visible = true
	if _modal_saved_hq179_hud:
		_modal_saved_hq179_hud = false
		if can_restore and _active_vehicle == _hq179 and _hq179_hud != null and is_instance_valid(_hq179_hud):
			_hq179_hud.visible = true
		if _hq179 != null and is_instance_valid(_hq179) and _hq179.has_method("_update_deck_walk_prompt_ui"):
			_hq179.call("_update_deck_walk_prompt_ui")
	if not _pending_morning_bulletin.is_empty():
		call_deferred("_try_flush_pending_morning_bulletin")


func _on_hq179_enter_interior_requested() -> void:
	if _hq179_interior_req_in_progress:
		return
	var cur_frame := Engine.get_process_frames()
	if cur_frame == _last_hq179_interior_req_frame:
		return
	_last_hq179_interior_req_frame = cur_frame
	if _hq179 == null or not is_instance_valid(_hq179):
		return
	if InteriorManager.is_transitioning or InteriorManager.is_inside_interior:
		return
	if (
		GameState.title_screen_open
		or GameState.cinematic_playing
		or GameState.tablet_open
		or GameState.modal_open
		or GameState.photo_mode_open
		or is_any_minigame_active()
		or _is_oil_scada_open()
		or _is_hq_cctv_open()
		or _is_family_scene_playing()
	):
		return
	if not _active_aerial_mode.is_empty() or _aircraft_observer_active or _exercise_cam_active or _defense_live_cam_active or _is_hq179_cic_live_cam_active():
		return
	_close_binoculars_if_open()
	_on_hud_sprint_toggled(false)
	if _hud != null:
		if _hud.is_photo_mode_open():
			_hud.close_photo_mode()
		_hud.close_npc_dialogue()
		_hud.close_modal()
	if _hq179.has_method("request_enter_interior"):
		_hq179_interior_req_in_progress = true
		_hq179.call("request_enter_interior")
		_hq179_interior_req_in_progress = false
		_sync_atmosphere(true)
		_update_rain_particles()
		_update_storm_spindrift(0.0)


func _enter_hq179_interior(immediate: bool = false) -> void:
	if _hq179 == null or not is_instance_valid(_hq179):
		return
	if InteriorManager.is_transitioning or InteriorManager.is_inside_interior:
		return
	if GameState.title_screen_open or GameState.cinematic_playing or GameState.photo_mode_open or is_any_minigame_active():
		return
	if not _active_aerial_mode.is_empty() or _aircraft_observer_active or _exercise_cam_active or _defense_live_cam_active:
		return
	_close_binoculars_if_open()
	_on_hud_sprint_toggled(false)
	if _hud != null:
		if _hud.is_photo_mode_open():
			_hud.close_photo_mode()
		_hud.close_npc_dialogue()
		_hud.close_modal()
	var fallback_pos: Vector3 = _hq179.get_interior_return_world_pos("bridge")
	var on_black := func() -> void:
		_touch_move_cache = Vector2.ZERO
		_hq179_interior_return_to_vehicle = true
		_hq179.suspend_control_for_interior()
		_active_vehicle = null
		if _hq179_hud != null:
			_hq179_hud.hide_hud()
		if _vehicle_hud != null:
			_vehicle_hud.hide_hud()
		if _sub_hud != null:
			_sub_hud.hide_hud()
		if _csb8002_hud != null:
			_csb8002_hud.hide_hud()
		if _player != null and is_instance_valid(_player):
			_player.suppress_weather_hotkey_g = false
			_player.set_player_active(true)
		if _hud != null:
			_hud.set_hud_mode("foot")
	var ok := await InteriorManager.enter_building_with_swap(
		"hq179_interior",
		on_black,
		fallback_pos,
		immediate
	)
	if not ok:
		_hq179_interior_return_to_vehicle = false
		return
	if _hud != null:
		_hud.show_toast("[HQ-179] Đã xuống 4 khoang nội thất Kỳ Hạm HQ-179 (CIC · Hầm VLS · Phòng Máy · Phòng Nghỉ)!", 4.6, "", "player")


func _exit_hq179_interior(return_spot: String = "bridge", immediate: bool = false) -> void:
	if InteriorManager.is_transitioning or not InteriorManager.is_inside_interior or InteriorManager.current_building_id != "hq179_interior":
		return
	_close_hq179_cic_live_cam_if_active()
	if _hud != null and _hud.is_photo_mode_open():
		_hud.close_photo_mode()
	if _hq179 == null or not is_instance_valid(_hq179):
		_hq179_interior_return_to_vehicle = false
		await InteriorManager.exit_to_island(immediate)
		return
	var spot_low: String = return_spot.to_lower()
	var spot_clean: String = "deck" if spot_low == "deck" else ("hangar" if spot_low == "hangar" else "bridge")
	InteriorManager.saved_exterior_pos = _hq179.get_interior_return_world_pos(spot_clean)
	var on_black := func() -> void:
		_touch_move_cache = Vector2.ZERO
		_hq179_interior_return_to_vehicle = false
		InteriorManager.saved_exterior_pos = _hq179.get_interior_return_world_pos(spot_clean)
		_active_vehicle = _hq179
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
		if _player != null and is_instance_valid(_player):
			_player.suppress_weather_hotkey_g = false
			_player.set_player_active(false)
		_hq179.resume_control_from_interior(_player, spot_clean)
		if _vehicle_hud != null:
			_vehicle_hud.hide_hud()
		if _sub_hud != null:
			_sub_hud.hide_hud()
		if _csb8002_hud != null:
			_csb8002_hud.hide_hud()
		if _hq179_hud != null:
			_hq179_hud.show_for_vessel(_hq179)
		if _hud != null:
			_hud.set_hud_mode("onboard_walk")
		_sync_atmosphere(true)
		_update_rain_particles()
		_update_storm_spindrift(0.0)
		_apply_detail_cull_state()
		_sync_far_island_detail_culling()
	await InteriorManager.exit_to_vehicle_with_swap(on_black, immediate)
	if _hud != null and not immediate:
		if spot_clean == "deck":
			_hud.show_toast("[HQ-179] Đã lên hành lang boong thượng tầng Kỳ Hạm HQ-179.", 3.6, "", "player")
		elif spot_clean == "hangar":
			_hud.show_toast("[HQ-179] Đã ra khoang nhà chứa trực thăng Ka-27PL Kỳ Hạm HQ-179.", 3.6, "", "player")
		else:
			_hud.show_toast("[HQ-179] Đã lên Đài Chỉ Huy Kính 360° Kỳ Hạm HQ-179.", 3.6, "", "player")


func _on_hq179_boat_chauffeur_arrived(_dest_name: String) -> void:
	if _active_vehicle == _hq179_boat and _hq179_boat != null and is_instance_valid(_hq179_boat):
		_hud.set_chauffeur_status(_hq179_boat.get_orderly_status_text(), -1)


func _on_hq179_boat_hoist_requested() -> void:
	_handle_hq179_boat_hoist(_active_vehicle == _hq179_boat)


func _handle_hq179_boat_hoist(from_inside_boat: bool) -> void:
	if _hq179_boat == null or not is_instance_valid(_hq179_boat):
		return
	if not _hq179_boat.can_hoist_now():
		if _hud != null:
			_hud.show_toast("[XUỒNG HQ-179-01] Cần áp sát khoang mạn trái HQ-179 (< 20m) và giảm tốc (< 18 km/h) trước khi thu xuồng!", 4.5, "", "player")
		return
	if from_inside_boat and _active_vehicle == _hq179_boat:
		_touch_move_cache = Vector2.ZERO
		_hq179_boat.exit_vehicle()
		_active_vehicle = null
		if _player != null and is_instance_valid(_player):
			_player.suppress_weather_hotkey_g = false
			if _player.has_method("set_chauffeur_passenger_state"):
				_player.set_chauffeur_passenger_state(false)
		if _hud != null and _hud.has_method("set_chauffeur_hoist_visible"):
			_hud.call("set_chauffeur_hoist_visible", false)
		_vehicle_hud.hide_hud()
		_sub_hud.hide_hud()
		if _csb8002_hud != null:
			_csb8002_hud.hide_hud()
		if _hq179 != null and is_instance_valid(_hq179):
			_enter_vehicle(_hq179, "boat_hoist")
		else:
			_player.set_player_active(true)
			_hud.set_hud_mode("foot")
	_hq179_boat.request_recover_to_bay()


func _restore_loaded_active_vehicle() -> void:
	if SaveManager == null or not SaveManager.has_method("get_last_loaded_active_vehicle"):
		return
	var av := str(SaveManager.call("get_last_loaded_active_vehicle"))
	if av == "hq179" and _hq179 != null and is_instance_valid(_hq179):
		_enter_vehicle(_hq179, "helm")
	elif av == "hq179_boat" and _hq179_boat != null and is_instance_valid(_hq179_boat) and _hq179_boat.is_deployed():
		_enter_vehicle(_hq179_boat)
	elif av == "csb8002" and _csb8002 != null and is_instance_valid(_csb8002):
		_enter_vehicle(_csb8002)
	elif av == "csb8005" and _csb8005 != null and is_instance_valid(_csb8005):
		_enter_vehicle(_csb8005)
	elif av == "ssn189" and _ssn189 != null and is_instance_valid(_ssn189):
		_enter_vehicle(_ssn189)
	elif av == "cq01" and _cq_boat != null and is_instance_valid(_cq_boat):
		_enter_vehicle(_cq_boat)
	elif av == "submarine_interior_at_sea" and _ssn189 != null and is_instance_valid(_ssn189):
		_enter_vehicle(_ssn189)
		_enter_kilo636_interior_walk(true)


func _handle_rhib_hoist_to_csb(from_inside_rhib: bool, rhib_target: CSBRhibCano = null) -> void:
	var rhib: CSBRhibCano = rhib_target if (rhib_target != null and is_instance_valid(rhib_target)) else _get_active_csb_rhib()
	if rhib == null or not is_instance_valid(rhib):
		return
	var is_8005 := (rhib == _csb8005_rhib)
	var carrier_ship: Node = _csb8005 if is_8005 else _csb8002
	var rhib_name := "CSB 8005-01" if is_8005 else "CSB 8002-01"
	var ship_name := "CSB 8005" if is_8005 else "CSB 8002"
	if not rhib.can_hoist_now():
		if _hud != null:
			_hud.show_toast("[XUỒNG %s] Cần áp sát mạn %s (< 16m) và giảm tốc (< 16 km/h) trước khi cẩu lên tàu!" % [rhib_name, ship_name], 4.5, "", "player")
		return
	if from_inside_rhib and _active_vehicle == rhib:
		_touch_move_cache = Vector2.ZERO
		rhib.exit_vehicle()
		_active_vehicle = null
		if _player != null and is_instance_valid(_player):
			_player.suppress_weather_hotkey_g = false
			if _player.has_method("set_chauffeur_passenger_state"):
				_player.set_chauffeur_passenger_state(false)
		if _hud != null and _hud.has_method("set_chauffeur_hoist_visible"):
			_hud.call("set_chauffeur_hoist_visible", false)
		_vehicle_hud.hide_hud()
		_sub_hud.hide_hud()
		if carrier_ship != null and is_instance_valid(carrier_ship):
			_enter_vehicle(carrier_ship, "rhib_hoist")
		else:
			_player.set_player_active(true)
			_hud.set_hud_mode("foot")
	rhib.request_hoist_to_davit()
	_sync_csb8002_rhib_hud_state()


func _open_defense_fire_control(modal_id: String) -> void:
	if _defense_hud == null or not is_instance_valid(_defense_hud) or _missile_sim == null or not is_instance_valid(_missile_sim):
		return
	_close_binoculars_if_open()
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
	if GameState.has_method("push_modal"):
		GameState.push_modal("defense_console")
	else:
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
	if GameState.has_method("pop_modal"):
		GameState.pop_modal("defense_console")
	else:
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
	_update_storm_spindrift(0.0)


func _on_defense_live_cam_exited() -> void:
	if not _defense_live_cam_active:
		return
	_defense_live_cam_active = false
	# Restore all far-culled island detail subtrees BEFORE exiting external Layer-1 view!
	var was_far_culled := _far_island_culled
	_far_island_culled = false
	_tablet_3d_culled = false
	if was_far_culled:
		_restore_all_far_culled_details()
	_restore_all_far_culled_details()
	if _nav_region != null and is_instance_valid(_nav_region):
		_nav_region.visible = true
	InteriorManager.set_external_uav_pilot_view(false)
	var restore_blocked := (
		GameState.title_screen_open
		or GameState.cinematic_playing
		or GameState.tablet_open
		or GameState.modal_open
		or GameState.photo_mode_open
		or _is_oil_scada_open()
		or _is_hq_cctv_open()
		or _aircraft_observer_active
		or _exercise_cam_active
		or _field_op_cam_active
		or not _active_aerial_mode.is_empty()
		or _is_hq179_cic_live_cam_active()
		or _active_vehicle != null
	)
	if not restore_blocked:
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
	_update_storm_spindrift(0.0)
	if not restore_blocked:
		_scan_timer = PROXIMITY_SCAN_INTERVAL
		_scan_nearby_interactables()


func _on_defense_console_closed() -> void:
	if GameState.has_method("pop_modal"):
		GameState.pop_modal("defense_console")
	else:
		GameState.modal_open = false
	if _defense_live_cam_active:
		_on_defense_live_cam_exited()
	else:
		var restore_blocked := (
			GameState.title_screen_open
			or GameState.cinematic_playing
			or GameState.tablet_open
			or GameState.modal_open
			or GameState.photo_mode_open
			or _is_oil_scada_open()
			or _is_hq_cctv_open()
			or _aircraft_observer_active
			or _exercise_cam_active
			or not _active_aerial_mode.is_empty()
			or _is_hq179_cic_live_cam_active()
			or _active_vehicle != null
		)
		if not restore_blocked:
			if _player != null and is_instance_valid(_player):
				_player.suppress_weather_hotkey_g = false
				_player.set_player_active(true)
			if _hud != null:
				_hud.set_hud_mode("foot")
				_hud.set_interior_mode(InteriorManager.is_inside_interior)
				if _player != null:
					_hud.set_camera_mode_label(_player.is_third_person)


func _on_defense_toast_requested(msg: String) -> void:
	if _hud != null and not msg.is_empty():
		_hud.show_toast(msg, 4.8, "", "player")


func _cleanup_v604_active_systems(reset_world_objects: bool = false) -> void:
	if _is_hq_cctv_open():
		_hq_cctv_overlay.close_cctv()
	_close_oil_scada_if_open()
	if _is_family_scene_playing():
		_family_director.cancel_or_skip()
	_close_hq179_cic_live_cam_if_active()
	if _hq179 != null and is_instance_valid(_hq179) and _hq179.has_method("exit_cic_live_cam"):
		_hq179.call("exit_cic_live_cam")
	_hq179_interior_return_to_vehicle = false
	_modal_saved_vehicle_hud = false
	_modal_saved_sub_hud = false
	_modal_saved_csb_hud = false
	_modal_saved_hq179_hud = false
	if _exercise_director != null and is_instance_valid(_exercise_director) and _exercise_director.is_exercise_camera_active():
		_exercise_director.set_exercise_camera_active(false)
	if reset_world_objects:
		_stop_exercise_silently(true)
	_exit_aircraft_observer_mode(true)
	_exit_sar_observer_mode(true)
	exit_field_op_camera(true)
	if _defense_hud != null and is_instance_valid(_defense_hud):
		if _defense_hud.is_console_open() or _defense_hud.is_live_cam_open() or _defense_live_cam_active:
			_defense_hud.close_hud()
	if _defense_live_cam_active:
		_on_defense_live_cam_exited()
	if GameState.has_method("clear_modal_stack"):
		GameState.clear_modal_stack()
	else:
		GameState.modal_open = false
	if _missile_sim != null and is_instance_valid(_missile_sim):
		_missile_sim.reset_active_engagements(reset_world_objects)
	if reset_world_objects:
		if _atc_controller != null and is_instance_valid(_atc_controller):
			_atc_controller.reset_for_new_game()
		if _c295_transport != null and is_instance_valid(_c295_transport):
			_c295_transport.reset_for_new_game()
		if _c295_aewc != null and is_instance_valid(_c295_aewc):
			_c295_aewc.reset_for_new_game()
		if _su30_squadron != null and is_instance_valid(_su30_squadron) and _su30_squadron.has_method("reset_for_new_game"):
			_su30_squadron.call("reset_for_new_game")
		if _casa212 != null and is_instance_valid(_casa212) and _casa212.has_method("reset_for_new_game"):
			_casa212.call("reset_for_new_game")
		if _dk1_resupply_heli != null and is_instance_valid(_dk1_resupply_heli) and _dk1_resupply_heli.has_method("reset_for_new_game"):
			_dk1_resupply_heli.call("reset_for_new_game")
		if _patrol_mgr != null and is_instance_valid(_patrol_mgr) and _patrol_mgr.has_method("reset_for_new_game"):
			_patrol_mgr.call("reset_for_new_game")
		if _maritime_sar_mgr != null and is_instance_valid(_maritime_sar_mgr) and _maritime_sar_mgr.has_method("reset_for_new_game"):
			_maritime_sar_mgr.call("reset_for_new_game")
		if _hospital_ambulance != null and is_instance_valid(_hospital_ambulance) and _hospital_ambulance.has_method("reset_for_new_game"):
			_hospital_ambulance.call("reset_for_new_game")
		if _meeting_mgr != null and is_instance_valid(_meeting_mgr) and _meeting_mgr.has_method("reset_for_new_game"):
			_meeting_mgr.call("reset_for_new_game")
		if _social_memory != null and is_instance_valid(_social_memory) and _social_memory.has_method("reset_for_new_game"):
			_social_memory.call("reset_for_new_game")
		IslandPetDog.reset_shared_state()
		if is_inside_tree():
			for dog_n: Node in get_tree().get_nodes_in_group("island_pet_dogs"):
				if dog_n is IslandPetDog and is_instance_valid(dog_n):
					var dog: IslandPetDog = dog_n as IslandPetDog
					dog.following_commander = false
					if dog._mode == "outdoor":
						dog.global_position = dog._home_anchor
						dog._has_ground_y = false
						dog._patrol_idx = 0
						dog._patrol_wait_timer = 0.0
		if _airfield_uav != null and is_instance_valid(_airfield_uav):
			_airfield_uav.sync_uav01_state_immediate()
		if _airfield_expansion != null and is_instance_valid(_airfield_expansion):
			_airfield_expansion.set_alert_mode(false)
		if _aewc_bunker_exterior != null and is_instance_valid(_aewc_bunker_exterior):
			_aewc_bunker_exterior.set_alert_mode(false)
		if _c4isr_network != null and is_instance_valid(_c4isr_network):
			_c4isr_network.reset_network()
	if not _active_aerial_mode.is_empty():
		exit_active_aerial_mode(true)
	_drone_carrier_vehicle = null
	_drone_csb_was_walking = false
	_drone_hq179_was_walking = false
	if reset_world_objects and _csb_rhib_cano != null and is_instance_valid(_csb_rhib_cano):
		if _active_vehicle == _csb_rhib_cano:
			_exit_active_vehicle(true)
		_csb_rhib_cano.restore_save_state({})
		_sync_csb8002_rhib_hud_state()
	if reset_world_objects and _csb8005_rhib != null and is_instance_valid(_csb8005_rhib):
		if _active_vehicle == _csb8005_rhib:
			_exit_active_vehicle(true)
		_csb8005_rhib.restore_save_state({})
		_sync_csb8002_rhib_hud_state()
	if _missile_sim != null and is_instance_valid(_missile_sim) and _missile_sim.has_method("cancel_ship_missile_cam"):
		_missile_sim.call("cancel_ship_missile_cam")
	if reset_world_objects:
		if _csb8002 != null and is_instance_valid(_csb8002) and _csb8002.has_method("clear_active_projectiles"):
			_csb8002.call("clear_active_projectiles")
		if _csb8005 != null and is_instance_valid(_csb8005) and _csb8005.has_method("clear_active_projectiles"):
			_csb8005.call("clear_active_projectiles")
		if _ssn189 != null and is_instance_valid(_ssn189) and _ssn189.has_method("clear_active_projectiles"):
			_ssn189.call("clear_active_projectiles")
	if reset_world_objects and _hq179 != null and is_instance_valid(_hq179):
		if _active_vehicle == _hq179:
			_exit_active_vehicle(true)
		if _hq179.has_method("clear_interior_suspend"):
			_hq179.clear_interior_suspend()
		if _hq179.has_method("reset_for_session"):
			_hq179.call("reset_for_session")
		var ka27_cleanup_reset: Node3D = _hq179.get_ka27_heli() if _hq179.has_method("get_ka27_heli") else null
		if ka27_cleanup_reset != null and is_instance_valid(ka27_cleanup_reset) and ka27_cleanup_reset.has_method("reset_for_session"):
			ka27_cleanup_reset.call("reset_for_session")
	if reset_world_objects and _hq179_boat != null and is_instance_valid(_hq179_boat):
		if _active_vehicle == _hq179_boat:
			_exit_active_vehicle(true)
		if _hq179_boat.has_method("reset_for_session"):
			_hq179_boat.call("reset_for_session")
		else:
			_hq179_boat.restore_save_state({})


func get_csb_rhib_cano() -> CSBRhibCano:
	return _csb_rhib_cano


func get_csb8005_vessel() -> OPV1800Vessel:
	return _csb8005


func get_csb8005_rhib() -> CSBRhibCano:
	return _csb8005_rhib


func get_hq179_vessel() -> HQ179Vessel:
	return _hq179


func get_hq179_boat() -> HQ179Boat:
	return _hq179_boat


func get_hq179_hud() -> HQ179HUD:
	return _hq179_hud


func get_missile_defense_simulator() -> MissileDefenseSimulator:
	return _missile_sim


func get_airspace_c4isr_network() -> AirspaceC4ISRNetwork:
	return _c4isr_network


func get_fleet_command_manager() -> FleetCommandManager:
	return _fleet_cmd_mgr


func get_live_fire_exercise_director() -> LiveFireExerciseDirector:
	return _exercise_director


func is_exercise_camera_active() -> bool:
	return _exercise_cam_active or (_exercise_director != null and is_instance_valid(_exercise_director) and _exercise_director.is_exercise_camera_active())


func get_defense_fire_control_hud() -> DefenseFireControlHUD:
	return _defense_hud


func get_oil_gas_hq_exterior() -> OilGasHQExterior:
	return _oil_gas_hq_exterior


func get_offshore_oil_rig() -> OffshoreOilRig:
	return _offshore_oil_rig


func get_fso_tanker() -> FSOTanker:
	return _fso_tanker


func get_psv_supply_vessel() -> PSVSupplyVessel:
	return _psv_vessel


func get_oil_export_tanker() -> OilExportTanker:
	return _oil_export_tanker


func get_oil_ahts_vessel() -> OilAHTSVessel:
	return _oil_ahts_vessel


func get_oil_scada_overlay() -> CanvasLayer:
	return _oil_scada_overlay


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
	if _active_vehicle != _ssn189 and _active_vehicle != _csb8002 and _active_vehicle != _csb8005 and _active_vehicle != _hq179:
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
		_sun_light.light_cull_mask = _sun_light.light_cull_mask & (~8)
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
	var in_interior := (InteriorManager != null and InteriorManager.is_inside_interior)
	if in_interior:
		_deferred_outdoor_env_sync = true
	if _world_env != null and _world_env.environment != null and not in_interior:
		var env := _world_env.environment
		var nf := clampf(GameState.night_factor, 0.0, 1.0)
		if env.sky != null:
			env.sky.process_mode = Sky.PROCESS_MODE_INCREMENTAL
			env.sky.radiance_size = Sky.RADIANCE_SIZE_64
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
		_env_cache_valid = false
	if _ocean_mesh != null and _ocean_mesh.has_method("sync_shader_variant"):
		_ocean_mesh.call("sync_shader_variant")


func _get_cached_cam_wave_height(cam: Camera3D) -> float:
	if cam == null or OceanPhysics == null:
		return 0.0
	var cur_frame := Engine.get_process_frames()
	var cam_id := cam.get_instance_id()
	if cur_frame == _cached_cam_wave_frame and cam_id == _cached_cam_wave_cam_id:
		return _cached_cam_wave_y
	_cached_cam_wave_frame = cur_frame
	_cached_cam_wave_cam_id = cam_id
	_cached_cam_wave_y = OceanPhysics.sample_wave_height(cam.global_position.x, cam.global_position.z)
	return _cached_cam_wave_y


func _sync_atmosphere(force_sky_sync: bool = false) -> void:
	var is_uav_pilot_view := InteriorManager.is_external_uav_pilot_view_active()
	var is_live_layer_interior := InteriorManager.is_inside_interior and InteriorManager._uses_live_layer_isolation(InteriorManager.current_building_id)
	if InteriorManager.is_inside_interior and not is_live_layer_interior and not is_uav_pilot_view:
		return

	# Check if active camera is submerged beneath live Gerstner wave surface (never apply abyssal fog to Layer-2 live interiors at y=-180 or seamless HQ-179 hull decks!)
	var cam := get_viewport().get_camera_3d()
	var underwater_depth := 0.0
	var is_submerged := false
	var in_ship_hull := _is_camera_inside_ship_hull()
	var in_ship_interior := _is_camera_inside_ship_interior()
	if not is_live_layer_interior and not is_uav_pilot_view and not in_ship_hull and not in_ship_interior and cam != null:
		var surf_y := _get_cached_cam_wave_height(cam)
		underwater_depth = maxf(0.0, surf_y - cam.global_position.y)
		is_submerged = cam.global_position.y < (surf_y - 0.85) and not in_ship_hull and not in_ship_interior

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
	var need_sky_sync := force_sky_sync or sun_moved or weather_changed
	if _sky_sync_accum >= 2.0 and (not GameState.time_paused) and (not GameState.title_screen_open):
		need_sky_sync = true

	if _sun_light != null:
		if need_sky_sync:
			var dir := GameState.active_light_direction
			if dir.length_squared() > 0.001:
				var up_ref := Vector3.FORWARD if absf(dir.y) > 0.97 else Vector3.UP
				_sun_light.basis = Basis.looking_at(-dir, up_ref)
			_sun_light.light_color = GameState.light_color
		var depth_atten := clampf(1.0 - underwater_depth / 120.0, 0.04, 1.0) if is_submerged else 1.0
		var next_energy := GameState.light_energy * depth_atten
		if absf(_sun_light.light_energy - next_energy) > 0.001 or force_sky_sync:
			_sun_light.light_energy = next_energy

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
			_sky_mat.set_shader_parameter("u_wind_dir", GameState.wind_dir_xz)
			_sky_mat.set_shader_parameter("u_horizon_color", GameState.horizon_color)
			_sky_mat.set_shader_parameter("u_zenith_color", GameState.zenith_color)
			_last_sky_wind_dir = GameState.wind_dir_xz
	elif _sky_mat != null and _last_sky_wind_dir.distance_squared_to(GameState.wind_dir_xz) > 0.0001:
		_last_sky_wind_dir = GameState.wind_dir_xz
		_sky_mat.set_shader_parameter("u_wind_dir", GameState.wind_dir_xz)
	if _sky_mat != null:
		_sky_mat.set_shader_parameter("u_cloud_uv_phase", _cloud_uv_phase)
		_sky_mat.set_shader_parameter("u_cloud_warp_phase", _cloud_warp_phase)

	if _world_env != null and _world_env.environment != null:
		var env := _world_env.environment
		var nf := clampf(GameState.night_factor, 0.0, 1.0)
		var sf := clampf(GameState.storm_factor, 0.0, 1.0)
		var q := GameState.graphics_quality
		var force_env := force_sky_sync or (not _env_cache_valid) or (is_submerged != _env_last_submerged)
		# V4.0 Wave 1 + V8.5.0: Dirty-checked Environment writes to eliminate redundant RenderingServer state churn
		if force_env:
			if env.tonemap_mode != Environment.TONE_MAPPER_AGX:
				env.tonemap_mode = Environment.TONE_MAPPER_AGX
			if absf(env.tonemap_exposure - 1.05) > 0.001:
				env.tonemap_exposure = 1.05
			if absf(env.ambient_light_sky_contribution - 0.62) > 0.001:
				env.ambient_light_sky_contribution = 0.62
		var want_glow := (nf > 0.08)
		if force_env or want_glow != _env_last_glow_enabled:
			_env_last_glow_enabled = want_glow
			env.glow_enabled = want_glow
		if want_glow or force_env:
			var g_bloom := lerpf(0.0, 0.04, nf)
			var g_thresh := lerpf(1.85, 1.05, nf)
			var g_int := lerpf(0.14, 0.28, nf) if q == 0 else lerpf(0.18, 0.38, nf)
			if force_env or absf(g_bloom - _env_last_glow_bloom) > 0.0005:
				_env_last_glow_bloom = g_bloom
				env.glow_bloom = g_bloom
			if force_env or absf(g_thresh - _env_last_glow_thresh) > 0.002:
				_env_last_glow_thresh = g_thresh
				env.glow_hdr_threshold = g_thresh
			if force_env or absf(g_int - _env_last_glow_intensity) > 0.001:
				_env_last_glow_intensity = g_int
				env.glow_intensity = g_int
		var target_fog_col: Color
		var target_fog_dens: float
		var target_fog_sky: float
		var target_amb_e: float
		var target_amb_col: Color = _env_last_amb_color
		var write_amb_col := false
		if is_submerged:
			# Deep Ocean Trench darkening: shallow turquoise -> dark indigo -> pitch-black abyss (-182m)!
			var d_norm := clampf(underwater_depth / 170.0, 0.0, 1.0)
			var c_shallow := Color(0.04, 0.34, 0.48)
			var c_abyss := Color(0.004, 0.012, 0.024)
			target_fog_col = c_shallow.lerp(c_abyss, d_norm)
			target_fog_dens = lerpf(0.0055, 0.0145, d_norm)
			target_fog_sky = 1.0
			target_amb_e = lerpf(0.45, 0.06, d_norm)
		else:
			target_amb_e = GameState.ambient_energy
			# V4.0 Wave 1: Coastal ground-bounce ambient fill (replaces Godot's pitch-black default ambient_light_color!)
			var c_amb_day := Color(0.56, 0.60, 0.64)
			var c_amb_gold := Color(0.68, 0.52, 0.38)
			var c_amb_storm := Color(0.32, 0.37, 0.44)
			var c_amb_night := Color(0.24, 0.33, 0.46)
			var amb_c := c_amb_day.lerp(c_amb_gold, clampf(GameState.sunset_factor * 0.78, 0.0, 1.0))
			amb_c = amb_c.lerp(c_amb_storm, sf * 0.75).lerp(c_amb_night, nf)
			target_amb_col = amb_c
			write_amb_col = true
			target_fog_col = GameState.horizon_color
			# Subtle distant rain mist enhancement when raining/storming
			target_fog_dens = GameState.fog_density + GameState.rain_factor * 0.00055
			target_fog_sky = lerpf(0.18, 0.35, sf)
		if force_env or absf(target_amb_e - _env_last_amb_energy) > 0.001:
			_env_last_amb_energy = target_amb_e
			env.ambient_light_energy = target_amb_e
		if write_amb_col and (force_env or not target_amb_col.is_equal_approx(_env_last_amb_color)):
			_env_last_amb_color = target_amb_col
			env.ambient_light_color = target_amb_col
		if force_env or not target_fog_col.is_equal_approx(_env_last_fog_color):
			_env_last_fog_color = target_fog_col
			env.fog_light_color = target_fog_col
		if force_env or absf(target_fog_dens - _env_last_fog_density) > 0.00001:
			_env_last_fog_density = target_fog_dens
			env.fog_density = target_fog_dens
		if force_env or absf(target_fog_sky - _env_last_fog_sky) > 0.001:
			_env_last_fog_sky = target_fog_sky
			env.fog_sky_affect = target_fog_sky
		_env_last_submerged = is_submerged
		_env_cache_valid = true

	# V3.0 Wave 4 + V6.0.2: Smoothly wet paved surfaces in 12s during rain; skip uniform push when completely dry!
	if GameState.rain_factor > 0.08:
		_surface_wetness = move_toward(_surface_wetness, clampf(maxf(GameState.rain_factor, GameState.storm_factor), 0.35, 1.0), dt / 12.0)
	else:
		_surface_wetness = move_toward(_surface_wetness, 0.0, dt / 25.0)

	if force_sky_sync or absf(GameState.night_factor - _last_window_glow_nf) > 0.002:
		_last_window_glow_nf = GameState.night_factor
		WorldBuilderUtils.update_night_window_glow(GameState.night_factor)
	if force_sky_sync or absf(GameState.wind_strength - _last_flag_wind_val) > 0.005 or _last_flag_wind_dir.distance_squared_to(GameState.wind_dir_xz) > 0.0001:
		_last_flag_wind_val = GameState.wind_strength
		_last_flag_wind_dir = GameState.wind_dir_xz
		WorldBuilderUtils.update_flag_wind(GameState.wind_strength, GameState.wind_dir_xz, OceanPhysics.flag_phase)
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


func _build_hardware_occluder() -> void:
	if _occluder_inst == null:
		return
	var verts := PackedVector3Array()
	var indices := PackedInt32Array()
	for src in [_island, _naval_dockyard, _mainland_port, _fishing_town, _marine_base, _commander_residence, _airfield_uav, _airfield_expansion, _aewc_bunker_exterior, _oil_gas_hq_exterior, _dk1_platform, _offshore_oil_rig]:
		if src == null:
			continue
		var boxes_v: Variant = src.call("get_occluder_boxes") if src.has_method("get_occluder_boxes") else src.get("occluder_boxes")
		if boxes_v is Array:
			for box_v in (boxes_v as Array):
				if box_v is AABB:
					var box := box_v as AABB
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
	p.transform_align = GPUParticles3D.TRANSFORM_ALIGN_Z_BILLBOARD_Y_TO_VELOCITY
	p.visibility_aabb = AABB(Vector3(-36.0, -26.0, -36.0), Vector3(72.0, 34.0, 72.0))

	var pmat := ParticleProcessMaterial.new()
	pmat.emission_shape = ParticleProcessMaterial.EMISSION_SHAPE_BOX
	pmat.emission_box_extents = Vector3(20.0, 1.0, 20.0)
	pmat.direction = Vector3(0.0, -1.0, 0.0)
	pmat.spread = 2.0
	pmat.initial_velocity_min = 24.0
	pmat.initial_velocity_max = 32.0
	pmat.gravity = Vector3(0.0, -9.8, 0.0)
	p.process_material = pmat

	var drop := QuadMesh.new()
	drop.size = Vector2(0.028, 0.85)
	var dmat := StandardMaterial3D.new()
	dmat.albedo_color = Color(0.82, 0.90, 0.98, 0.42)
	dmat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	dmat.depth_draw_mode = BaseMaterial3D.DEPTH_DRAW_DISABLED
	dmat.cull_mode = BaseMaterial3D.CULL_DISABLED
	dmat.billboard_mode = BaseMaterial3D.BILLBOARD_DISABLED
	dmat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	drop.material = dmat
	p.draw_pass_1 = drop

	add_child(p)
	_rain_particles = p


func _update_rain_particles() -> void:
	if _rain_particles == null:
		return
	var in_ship_interior := _is_camera_inside_ship_interior()
	if in_ship_interior:
		_rain_particles.emitting = false
		if _rain_particles.visible:
			_rain_particles.visible = false
		return
	if not _rain_particles.visible:
		_rain_particles.visible = true
	var cam := get_viewport().get_camera_3d()
	var is_ext_uav := InteriorManager.is_external_uav_pilot_view_active()
	var submerged := false
	if cam != null:
		var surf_y := _get_cached_cam_wave_height(cam)
		submerged = cam.global_position.y < (surf_y - 0.45)
	var active := GameState.rain_factor > 0.08 and (not InteriorManager.is_inside_interior or is_ext_uav) and not submerged
	_rain_particles.emitting = active
	if active and cam != null:
		var wind_kmh := clampf(GameState.wind_speed_kmh, 0.0, 140.0)
		var wdir: Vector2 = GameState.wind_dir_xz
		if not wdir.is_finite() or wdir.length_squared() < 0.0001:
			wdir = Vector2(-0.70710678, 0.70710678)
		else:
			wdir = wdir.normalized()
		var horiz_spd := clampf(wind_kmh * 0.24, 0.0, 26.0)
		var horiz_v := wdir * horiz_spd
		var vert_fall := lerpf(25.0, 22.0, clampf(horiz_spd / 26.0, 0.0, 1.0))
		var fall_vel := Vector3(horiz_v.x, -vert_fall, horiz_v.y)
		var fall_spd := fall_vel.length()
		_rain_particles.basis = Basis.IDENTITY
		var pmat := _rain_particles.process_material as ParticleProcessMaterial
		if pmat != null and fall_spd > 0.01:
			pmat.direction = fall_vel / fall_spd
			pmat.initial_velocity_min = fall_spd * 0.88
			pmat.initial_velocity_max = fall_spd * 1.12
			pmat.gravity = Vector3(horiz_v.x * 0.42, -9.8, horiz_v.y * 0.42)
		var slant_ratio := horiz_spd / vert_fall
		_rain_particles.global_position = cam.global_position + Vector3(-wdir.x * slant_ratio * 11.0, 14.0, -wdir.y * slant_ratio * 11.0)
		_rain_particles.amount_ratio = clampf(GameState.rain_factor, 0.25, 1.0)


func _setup_storm_spindrift() -> void:
	# v7.5.0 Wave 2: Force-9..Force-12 wind-blown ocean spindrift mist (strict 1 DC, 0 dynamic lights, 0 per-frame alloc)
	var p := GPUParticles3D.new()
	p.name = "StormSpindriftParticles"
	p.amount = 48
	p.lifetime = 1.6
	p.preprocess = 0.0
	p.emitting = false
	p.visible = false
	p.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	p.visibility_aabb = AABB(Vector3(-42.0, -14.0, -42.0), Vector3(84.0, 28.0, 84.0))

	var pmat := ParticleProcessMaterial.new()
	pmat.emission_shape = ParticleProcessMaterial.EMISSION_SHAPE_BOX
	pmat.emission_box_extents = Vector3(22.0, 2.2, 22.0)
	pmat.direction = Vector3(0.891, 0.14, 0.454).normalized()
	pmat.spread = 15.0
	pmat.initial_velocity_min = 14.0
	pmat.initial_velocity_max = 22.0
	pmat.gravity = Vector3(1.8, -1.5, 0.9)
	pmat.damping_min = 0.7
	pmat.damping_max = 1.5
	pmat.angle_min = -12.0
	pmat.angle_max = 12.0
	pmat.angular_velocity_min = -6.0
	pmat.angular_velocity_max = 6.0
	pmat.scale_min = 0.85
	pmat.scale_max = 1.55

	var scale_curve := Curve.new()
	scale_curve.add_point(Vector2(0.0, 0.40))
	scale_curve.add_point(Vector2(0.45, 0.76))
	scale_curve.add_point(Vector2(1.0, 1.0))
	var scale_tex := CurveTexture.new()
	scale_tex.curve = scale_curve
	pmat.scale_curve = scale_tex

	var ramp := Gradient.new()
	ramp.offsets = PackedFloat32Array([0.0, 0.18, 0.58, 1.0])
	ramp.colors = PackedColorArray([
		Color(1.0, 1.0, 1.0, 0.0),
		Color(1.0, 1.0, 1.0, 0.85),
		Color(1.0, 1.0, 1.0, 0.60),
		Color(1.0, 1.0, 1.0, 0.0),
	])
	var ramp_tex := GradientTexture1D.new()
	ramp_tex.gradient = ramp
	pmat.color_ramp = ramp_tex
	p.process_material = pmat

	var smat := StandardMaterial3D.new()
	smat.albedo_texture = WorldBuilderUtils.load_tex("ocean_spray_puff.png")
	smat.albedo_color = Color(0.86, 0.91, 0.95, 0.20)
	smat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	smat.depth_draw_mode = BaseMaterial3D.DEPTH_DRAW_DISABLED
	smat.billboard_mode = BaseMaterial3D.BILLBOARD_PARTICLES
	smat.billboard_keep_scale = true
	smat.particles_anim_h_frames = 1
	smat.particles_anim_v_frames = 1
	smat.particles_anim_loop = false
	smat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	smat.vertex_color_use_as_albedo = true
	smat.render_priority = 2

	var quad := QuadMesh.new()
	quad.size = Vector2(1.8, 0.55)
	quad.material = smat
	p.draw_pass_1 = quad

	add_child(p)
	_storm_spindrift = p
	_spindrift_pmat = pmat
	_spindrift_quad = quad
	_spindrift_mat = smat
	_spindrift_fade_timer = 0.0


func _update_storm_spindrift(delta: float) -> void:
	if _storm_spindrift == null or not is_instance_valid(_storm_spindrift):
		return
	var is_ext_uav := InteriorManager != null and InteriorManager.is_external_uav_pilot_view_active()
	var is_in_interior := (InteriorManager != null and InteriorManager.is_inside_interior and not is_ext_uav) or _is_camera_inside_ship_interior()
	var is_title_open := GameState != null and GameState.title_screen_open
	var is_cinematic := GameState != null and GameState.cinematic_playing
	var vp := get_viewport()
	var cam: Camera3D = vp.get_camera_3d() if vp != null else null
	if is_title_open or is_cinematic or is_in_interior or cam == null or GameState == null or OceanPhysics == null:
		_storm_spindrift.emitting = false
		_storm_spindrift.visible = false
		_spindrift_fade_timer = 0.0
		return

	var cam_pos := cam.global_position
	var wave_y := _get_cached_cam_wave_height(cam)
	if cam_pos.y < (wave_y - 0.35):
		_storm_spindrift.emitting = false
		_storm_spindrift.visible = false
		_spindrift_fade_timer = 0.0
		return

	var island_t := OceanPhysics.get_normalized_island_t(cam_pos.x, cam_pos.z)
	var outside_island_core := island_t > 0.896
	var min_shore_t := island_t
	if outside_island_core:
		for i in range(OceanPhysics.SAT_ISLAND_COUNT):
			var sm: Vector4 = OceanPhysics.SAT_ISLAND_MASKS[i]
			if sm.z <= 0.001 or sm.w <= 0.001:
				continue
			var ex := (cam_pos.x - sm.x) / sm.z
			var ez := (cam_pos.z - sm.y) / sm.w
			var el := sqrt(ex * ex + ez * ez)
			if el < min_shore_t:
				min_shore_t = el
			if el <= 0.88:
				outside_island_core = false
				break
	var low_over_sea := cam_pos.y < 42.0
	var wind_sev := clampf((GameState.wind_speed_kmh - 52.0) / 82.0, 0.0, 1.0)
	var wave_sev := clampf((GameState.wave_height - 1.8) / 4.85, 0.0, 1.0)
	var sev := maxf(wind_sev, wave_sev)
	var heavy_sea := (GameState.wind_speed_kmh >= 52.0) or (GameState.wave_height >= 1.8)
	var active := low_over_sea and outside_island_core and heavy_sea

	if active:
		if not _storm_spindrift.visible:
			_storm_spindrift.visible = true
		if not _storm_spindrift.emitting:
			_storm_spindrift.emitting = true
		_spindrift_fade_timer = _storm_spindrift.lifetime + 0.15

		var wdir := GameState.wind_dir_xz
		if not wdir.is_finite() or wdir.length_squared() < 0.0001:
			wdir = Vector2(-0.70710678, 0.70710678)
		else:
			wdir = wdir.normalized()
		_storm_spindrift.global_position = Vector3(
			cam_pos.x - wdir.x * 7.5,
			wave_y + 2.5,
			cam_pos.z - wdir.y * 7.5
		)

		var wind_str := clampf(GameState.wind_strength, 0.2, 2.5)
		var spray_vec := Vector3(wdir.x, 0.14, wdir.y) * (10.0 + wind_str * 8.0)
		var spray_spd := spray_vec.length()
		if _spindrift_pmat != null and spray_spd > 0.01:
			_spindrift_pmat.direction = spray_vec / spray_spd
			_spindrift_pmat.initial_velocity_min = spray_spd * 0.85
			_spindrift_pmat.initial_velocity_max = spray_spd * 1.18
			_spindrift_pmat.gravity = Vector3(wdir.x * 2.4, -1.5, wdir.y * 2.4)

		var open_sea_boost := lerpf(0.45, 1.0, smoothstep(0.90, 1.38, min_shore_t))
		var alt_fade := 1.0 - smoothstep(24.0, 42.0, cam_pos.y)
		_storm_spindrift.amount_ratio = clampf(lerpf(0.28, 1.0, sev) * open_sea_boost, 0.20, 1.0)

		if _spindrift_mat != null:
			var df := clampf(GameState.day_factor, 0.0, 1.0)
			var horiz := GameState.horizon_color
			var sun_c := GameState.light_color
			var day_tint := Color(0.86, 0.91, 0.95, 1.0).lerp(sun_c, 0.22).lerp(horiz, 0.28)
			var night_tint := Color(0.14, 0.20, 0.28, 1.0).lerp(horiz, 0.45)
			var mist_col := night_tint.lerp(day_tint, df)
			var mist_alpha := lerpf(0.16, 0.28, sev) * lerpf(0.55, 1.0, df) * open_sea_boost * alt_fade
			_spindrift_mat.albedo_color = Color(mist_col.r, mist_col.g, mist_col.b, clampf(mist_alpha, 0.0, 0.28))
	else:
		if _storm_spindrift.emitting:
			_storm_spindrift.emitting = false
		if delta <= 0.0:
			_spindrift_fade_timer = 0.0
			_storm_spindrift.visible = false
		elif _spindrift_fade_timer > 0.0:
			_spindrift_fade_timer = maxf(0.0, _spindrift_fade_timer - delta)
			if _spindrift_fade_timer <= 0.0:
				_storm_spindrift.visible = false
		elif _storm_spindrift.visible:
			_storm_spindrift.visible = false


# ==============================================================================
# V7.9.5 WAVE 3 — KAMAZ-65224 LOGISTICS BEACON & MILITARY BINOCULARS OVERLAY
# ==============================================================================

func _setup_logistics_beacon() -> void:
	# Lightweight 3D yellow logistics mission beacon (2 DC active, 0 DC idle, cast_shadow = OFF, 0 dynamic lights!)
	_logistics_beacon_root = Node3D.new()
	_logistics_beacon_root.name = "LogisticsZoneBeacon"
	_logistics_beacon_root.visible = false
	add_child(_logistics_beacon_root)

	_logistics_beacon_mat_pillar = StandardMaterial3D.new()
	_logistics_beacon_mat_pillar.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	_logistics_beacon_mat_pillar.cull_mode = BaseMaterial3D.CULL_DISABLED
	_logistics_beacon_mat_pillar.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	_logistics_beacon_mat_pillar.albedo_color = Color(1.0, 0.84, 0.22, 0.22)

	var cyl := CylinderMesh.new()
	cyl.top_radius = 1.65
	cyl.bottom_radius = 2.05
	cyl.height = 14.0
	cyl.radial_segments = 16
	cyl.cap_top = false
	cyl.cap_bottom = false
	cyl.material = _logistics_beacon_mat_pillar

	_logistics_beacon_pillar = MeshInstance3D.new()
	_logistics_beacon_pillar.name = "LogisticsBeaconPillar"
	_logistics_beacon_pillar.mesh = cyl
	_logistics_beacon_pillar.position = Vector3(0.0, 7.0, 0.0)
	_logistics_beacon_pillar.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	_logistics_beacon_root.add_child(_logistics_beacon_pillar)

	_logistics_beacon_mat_ring = StandardMaterial3D.new()
	_logistics_beacon_mat_ring.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	_logistics_beacon_mat_ring.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	_logistics_beacon_mat_ring.albedo_color = Color(1.0, 0.88, 0.28, 0.82)

	var torus := TorusMesh.new()
	torus.inner_radius = 3.60
	torus.outer_radius = 4.25
	torus.rings = 24
	torus.ring_segments = 8
	torus.material = _logistics_beacon_mat_ring

	_logistics_beacon_ring = MeshInstance3D.new()
	_logistics_beacon_ring.name = "LogisticsBeaconRing"
	_logistics_beacon_ring.mesh = torus
	_logistics_beacon_ring.position = Vector3(0.0, 0.16, 0.0)
	_logistics_beacon_ring.scale = Vector3(1.0, 0.28, 1.0)
	_logistics_beacon_ring.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	_logistics_beacon_root.add_child(_logistics_beacon_ring)


func _sync_logistics_beacon_from_manager() -> void:
	if IslandCommandManager == null or not IslandCommandManager.has_method("get_active_logistics_mission"):
		_on_logistics_mission_changed({})
		return
	var active_v: Variant = IslandCommandManager.call("get_active_logistics_mission")
	_on_logistics_mission_changed(active_v as Dictionary if active_v is Dictionary else {})


func _on_logistics_mission_changed(state_dict: Dictionary) -> void:
	var stg: String = str(state_dict.get("stage", ""))
	var has_target: bool = (not state_dict.is_empty()) and (state_dict.get("target_pos") is Vector3) and (stg == "TO_PICKUP" or stg == "TO_DROPOFF")
	_logistics_beacon_active = has_target
	if _logistics_beacon_root != null and is_instance_valid(_logistics_beacon_root):
		if has_target:
			var tp: Vector3 = state_dict["target_pos"] as Vector3
			_logistics_beacon_root.global_position = tp
			_logistics_beacon_root.visible = (not InteriorManager.is_inside_interior) and (not GameState.cinematic_playing)
		else:
			_logistics_beacon_root.visible = false
	if _kamaz_truck != null and is_instance_valid(_kamaz_truck) and _kamaz_truck.has_method("set_cargo_visual_loaded"):
		var loaded: bool = has_target and (bool(state_dict.get("cargo_loaded", false)) or stg == "TO_DROPOFF")
		var cargo_lbl: String = str(state_dict.get("cargo_label", "")) if loaded else ""
		_kamaz_truck.call("set_cargo_visual_loaded", loaded, cargo_lbl)


func _on_kamaz_horn_honked(_world_pos: Vector3, _radius: float) -> void:
	# KamAZ65224 already plays AudioManager.play_truck_horn() internally -> logistics horn toast only!
	if _hud != null and is_instance_valid(_hud):
		_hud.show_toast("[HẬU CẦN] Xe Vận Tải KamAZ-65224: Còi hơi kép báo hiệu đường thông thoáng!", 3.6, "", "player")


func _on_kamaz_truck_recovered(reason: String) -> void:
	if _hud != null and is_instance_valid(_hud):
		var reason_txt: String = reason.strip_edges()
		if reason_txt.is_empty():
			_hud.show_toast("[HẬU CẦN] Xe Vận Tải KamAZ-65224 đã tự động khôi phục về trục đường an toàn gần nhất!", 5.0, "", "player")
		else:
			_hud.show_toast("[HẬU CẦN] Xe Vận Tải KamAZ-65224 đã tự động khôi phục về đường an toàn (%s)!" % reason_txt, 5.0, "", "player")


func _on_kamaz_cargo_op_requested(truck: Node) -> void:
	_perform_kamaz_cargo_op(truck)


func _perform_kamaz_cargo_op(truck: Node) -> void:
	if truck == null or not is_instance_valid(truck) or not (truck is Node3D):
		return
	if IslandCommandManager == null or not IslandCommandManager.has_method("perform_truck_cargo_op"):
		return
	var res_v: Variant = IslandCommandManager.call("perform_truck_cargo_op", (truck as Node3D).global_position)
	var res: Dictionary = res_v as Dictionary if res_v is Dictionary else {}
	if not bool(res.get("ok", false)):
		return
	if AudioManager != null and AudioManager.has_method("play_ui_click"):
		AudioManager.call("play_ui_click")
	if _vehicle_hud != null and _vehicle_hud.visible and _active_vehicle == truck and truck.has_method("get_action_buttons"):
		_vehicle_hud.set_actions(truck.call("get_action_buttons"))


func get_kamaz_truck() -> Node3D:
	return _kamaz_truck


func _setup_binoculars_overlay() -> void:
	if _binoculars_overlay != null and is_instance_valid(_binoculars_overlay):
		return
	_binoculars_overlay = BinocularsOverlay.new()
	_binoculars_overlay.name = "BinocularsOverlay"
	add_child(_binoculars_overlay)
	if not _binoculars_overlay.binoculars_opened.is_connected(_on_binoculars_opened):
		_binoculars_overlay.binoculars_opened.connect(_on_binoculars_opened)
	if not _binoculars_overlay.binoculars_closed.is_connected(_on_binoculars_closed):
		_binoculars_overlay.binoculars_closed.connect(_on_binoculars_closed)
	if not _binoculars_overlay.photo_requested.is_connected(_on_binoculars_photo_requested):
		_binoculars_overlay.photo_requested.connect(_on_binoculars_photo_requested)
	if _hud != null and is_instance_valid(_hud) and _hud.has_method("register_sibling_hud"):
		_hud.register_sibling_hud(_binoculars_overlay)


func get_binoculars_overlay() -> BinocularsOverlay:
	return _binoculars_overlay


func _is_binoculars_open() -> bool:
	return _binoculars_overlay != null and is_instance_valid(_binoculars_overlay) and _binoculars_overlay.is_open()


func _close_binoculars_if_open() -> void:
	if _binoculars_overlay != null and is_instance_valid(_binoculars_overlay) and _binoculars_overlay.is_open():
		_binoculars_overlay.close_binoculars()


func _toggle_binoculars(start_4x: bool = false, context_override: String = "") -> bool:
	if _binoculars_overlay == null or not is_instance_valid(_binoculars_overlay):
		return false
	if _binoculars_overlay.is_open() and context_override.is_empty():
		_binoculars_overlay.close_binoculars()
		return true

	if GameState.is_gameplay_input_blocked() or GameState.photo_mode_open or is_any_minigame_active() or _is_hq_cctv_open() or _is_oil_scada_open() or _is_family_scene_playing():
		return false
	if (InteriorManager != null and (InteriorManager.is_inside_interior or InteriorManager.is_transitioning)) or _is_camera_inside_ship_interior():
		if _hud != null:
			_hud.show_toast("[ỐNG NHÒM] Hãy bước ra ngoài trời hoặc boong tàu trước khi sử dụng Ống Nhòm!", 3.4, "", "player")
		return false
	if not _active_aerial_mode.is_empty() or _defense_live_cam_active or _aircraft_observer_active or _exercise_cam_active or _is_hq179_cic_live_cam_active():
		return false
	if _sit_chill != null and _sit_chill.is_sitting():
		return false

	var cam: Camera3D = null
	var owner: Node = null
	var ctx_label: String = context_override.strip_edges()

	if _active_vehicle == null:
		if _player == null or not is_instance_valid(_player):
			return false
		if _player.has_method("is_swimming") and bool(_player.call("is_swimming")):
			if _hud != null:
				_hud.show_toast("[ỐNG NHÒM] Không thể dùng ống nhòm khi đang bơi dưới biển!", 3.2, "", "player")
			return false
		cam = _player.get_binoculars_camera() if _player.has_method("get_binoculars_camera") else get_viewport().get_camera_3d()
		owner = _player
		if ctx_label.is_empty():
			var d_lh: float = Vector2(_player.global_position.x - LIGHTHOUSE_CENTER_XZ.x, _player.global_position.z - LIGHTHOUSE_CENTER_XZ.y).length()
			if d_lh <= 10.5 and _player.global_position.y >= LIGHTHOUSE_BALCONY_Y - 2.5:
				ctx_label = "HẢI ĐĂNG TRƯỜNG SA · 30M"
			elif Vector2(_player.global_position.x - 220.0, _player.global_position.z - 2620.0).length() <= 64.0 and _player.global_position.y >= 2.8:
				ctx_label = "GIÀN KHOAN ĐẠI HÙNG-TS"
			else:
				ctx_label = "ĐẢO TRƯỜNG SA LỚN"
	elif _active_vehicle == _hq179 and _hq179 != null and is_instance_valid(_hq179):
		cam = _hq179.get_binoculars_camera() if _hq179.has_method("get_binoculars_camera") else _hq179.get_active_camera()
		owner = _hq179
		if ctx_label.is_empty():
			ctx_label = "KỲ HẠM HQ-179 · ĐI BOONG" if _hq179.is_deck_walking() else "KỲ HẠM HQ-179 · ĐÀI CHỈ HUY"
	elif _active_vehicle == _csb8002 and _csb8002 != null and is_instance_valid(_csb8002):
		var tel: Dictionary = _csb8002.get_vessel_telemetry_dict()
		if not str(tel.get("cic_station", "")).is_empty():
			return false
		cam = _csb8002.get_binoculars_camera() if _csb8002.has_method("get_binoculars_camera") else get_viewport().get_camera_3d()
		owner = _csb8002
		if ctx_label.is_empty():
			ctx_label = "TÀU CSB 8002 · BOONG TÀU" if _csb8002.is_walking_onboard() else "TÀU CSB 8002 · BUỒNG LÁI"
	elif _active_vehicle == _csb8005 and _csb8005 != null and is_instance_valid(_csb8005):
		cam = _csb8005.get_binoculars_camera() if _csb8005.has_method("get_binoculars_camera") else get_viewport().get_camera_3d()
		owner = _csb8005
		if ctx_label.is_empty():
			ctx_label = "TÀU CSB 8005 · BOONG TÀU" if _csb8005.is_walking_onboard() else "TÀU CSB 8005 · BUỒNG LÁI"
	else:
		if _hud != null:
			_hud.show_toast("[ỐNG NHÒM] Dùng ống nhòm trên đảo, Ban Công Hải Đăng 30m, hoặc boong/buồng lái HQ-179, CSB 8002 & CSB 8005!", 3.6, "", "player")
		return false

	if cam == null or not is_instance_valid(cam):
		return false
	_on_hud_sprint_toggled(false)
	_touch_move_cache = Vector2.ZERO
	_binoculars_overlay.open_binoculars(cam, owner, ctx_label, start_4x)
	return true


func _on_binoculars_opened() -> void:
	_bino_saved_hud_vis = (_hud != null and is_instance_valid(_hud) and _hud.visible)
	_bino_saved_csb_hud_vis = (_csb8002_hud != null and is_instance_valid(_csb8002_hud) and _csb8002_hud.visible)
	_bino_saved_hq179_hud_vis = (_hq179_hud != null and is_instance_valid(_hq179_hud) and _hq179_hud.visible)
	if _hud != null and is_instance_valid(_hud):
		_hud._cancel_active_touches()
		if _hud.has_method("set_binoculars_open"):
			_hud.call("set_binoculars_open", true)
		_hud.visible = false
	if _csb8002_hud != null and is_instance_valid(_csb8002_hud):
		_csb8002_hud.visible = false
	if _hq179_hud != null and is_instance_valid(_hq179_hud):
		_hq179_hud.visible = false
	if _door_markers_mm != null and is_instance_valid(_door_markers_mm):
		_door_markers_mm.visible = false


func _on_binoculars_closed() -> void:
	var saved_hud := _bino_saved_hud_vis
	var saved_csb := _bino_saved_csb_hud_vis
	var saved_hq179 := _bino_saved_hq179_hud_vis
	_bino_saved_hud_vis = false
	_bino_saved_csb_hud_vis = false
	_bino_saved_hq179_hud_vis = false
	var restore_blocked := (
		GameState.title_screen_open
		or GameState.cinematic_playing
		or GameState.tablet_open
		or GameState.modal_open
		or GameState.photo_mode_open
		or _is_oil_scada_open()
		or _is_hq_cctv_open()
		or _aircraft_observer_active
		or _exercise_cam_active
		or _field_op_cam_active
		or not _active_aerial_mode.is_empty()
		or _is_hq179_cic_live_cam_active()
		or _defense_live_cam_active
	)
	if _hud != null and is_instance_valid(_hud):
		if _hud.has_method("set_binoculars_open"):
			_hud.call("set_binoculars_open", false)
		if saved_hud and not GameState.title_screen_open and not GameState.cinematic_playing:
			_hud.visible = true
	if _csb8002_hud != null and is_instance_valid(_csb8002_hud):
		if saved_csb and not restore_blocked and (_active_vehicle == _csb8002 or _active_vehicle == _csb8005):
			_csb8002_hud.visible = true
	if _hq179_hud != null and is_instance_valid(_hq179_hud):
		if saved_hq179 and not restore_blocked and _active_vehicle == _hq179:
			_hq179_hud.visible = true
	if not restore_blocked and _active_vehicle == null and _player != null and is_instance_valid(_player) and not InteriorManager.is_inside_interior:
		_update_proximity_door_marker(_player.global_position)


func _on_binoculars_photo_requested() -> void:
	_on_photo_capture_requested()


# ==============================================================================
# V11.0.0 WAVE 2 — MARITIME SAR 24/7, HOSPITAL AMBULANCE 115 & 360 SAR CAMERA
# ==============================================================================
func _setup_maritime_sar_and_ambulance() -> void:
	if ResourceLoader.exists("res://scenes/vehicles/hospital_ambulance.gd"):
		var amb_scr := load("res://scenes/vehicles/hospital_ambulance.gd") as Script
		if amb_scr != null and amb_scr.can_instantiate():
			var amb_inst: Variant = amb_scr.new()
			if amb_inst is Node3D:
				_hospital_ambulance = amb_inst as Node3D
				_hospital_ambulance.name = "HospitalAmbulance"
				add_child(_hospital_ambulance)
				if _hospital_ambulance.has_signal("ambulance_status_changed") and not _hospital_ambulance.is_connected("ambulance_status_changed", _on_ambulance_status_changed):
					_hospital_ambulance.connect("ambulance_status_changed", _on_ambulance_status_changed)

	if ResourceLoader.exists("res://scenes/systems/maritime_sar_manager.gd"):
		var sar_scr := load("res://scenes/systems/maritime_sar_manager.gd") as Script
		if sar_scr != null and sar_scr.can_instantiate():
			var sar_inst: Variant = sar_scr.new()
			if sar_inst is Node3D:
				_maritime_sar_mgr = sar_inst as Node3D
				_maritime_sar_mgr.name = "MaritimeSarManager"
				add_child(_maritime_sar_mgr)
				if _maritime_sar_mgr.has_method("setup_world_refs"):
					_maritime_sar_mgr.call(
						"setup_world_refs",
						_helicopter,
						_dk1_resupply_heli,
						_csb8002,
						_csb8005,
						_csb_rhib_cano,
						_csb8005_rhib,
						_hospital_ambulance
					)
				if _maritime_sar_mgr.has_signal("sar_announced") and not _maritime_sar_mgr.is_connected("sar_announced", _on_sar_announced):
					_maritime_sar_mgr.connect("sar_announced", _on_sar_announced)
				if _maritime_sar_mgr.has_signal("sar_mission_completed") and not _maritime_sar_mgr.is_connected("sar_mission_completed", _on_sar_mission_completed):
					_maritime_sar_mgr.connect("sar_mission_completed", _on_sar_mission_completed)


func get_maritime_sar_manager() -> Node3D:
	return _maritime_sar_mgr


func get_hospital_ambulance() -> Node3D:
	return _hospital_ambulance


func _setup_hq_meeting_manager() -> void:
	if _meeting_mgr != null and is_instance_valid(_meeting_mgr):
		return
	if ResourceLoader.exists("res://scenes/systems/hq_meeting_manager.gd"):
		var meet_scr := load("res://scenes/systems/hq_meeting_manager.gd") as Script
		if meet_scr != null and meet_scr.can_instantiate():
			var meet_inst: Variant = meet_scr.new()
			if meet_inst is Node:
				_meeting_mgr = meet_inst as Node
				_meeting_mgr.name = "HQMeetingManager"
				add_child(_meeting_mgr)


func get_meeting_manager() -> Node:
	return _meeting_mgr


func _setup_social_memory() -> void:
	if _social_memory != null and is_instance_valid(_social_memory):
		return
	var sm_inst: Variant = NPC_SOCIAL_MEMORY_SCRIPT.new()
	if sm_inst is Node:
		_social_memory = sm_inst as Node
		_social_memory.name = "NPCSocialMemory"
		add_child(_social_memory)


func get_social_memory() -> Node:
	return _social_memory


func _resolve_outdoor_pet_dog_ref() -> Node:
	if _commander_residence != null and is_instance_valid(_commander_residence) and _commander_residence.has_method("get_outdoor_pet_dog"):
		var pd_v: Variant = _commander_residence.call("get_outdoor_pet_dog")
		if pd_v is Node and is_instance_valid(pd_v):
			return pd_v as Node
	if is_inside_tree():
		for dog_node: Node in get_tree().get_nodes_in_group("island_pet_dogs"):
			if dog_node != null and is_instance_valid(dog_node):
				if dog_node.has_method("get_world_pos_if_outdoor_visible") and str(dog_node.name).contains("Outdoor"):
					return dog_node
	return null


func _on_sar_announced(msg: String) -> void:
	if GameState.cinematic_playing or msg.is_empty():
		return
	if _hud != null and is_instance_valid(_hud):
		_hud.show_toast(msg, 5.4, "sos", "urgent_alert")


func _on_sar_mission_completed(_result: Dictionary) -> void:
	if _sar_cam_active:
		_sar_idle_close_t = 2.6


func _on_ambulance_status_changed(_state_name: String, message: String) -> void:
	if GameState.cinematic_playing or message.is_empty():
		return
	if _sar_cam_active:
		_refresh_sar_observer_hud()


func _on_tablet_sar_self_pilot_requested(target_pos: Vector3, label: String) -> void:
	if GameState != null and GameState.has_method("set_gps_pin"):
		GameState.set_gps_pin(label, target_pos, "sos")
	if _active_vehicle == _helicopter or _active_vehicle == _csb8002 or _active_vehicle == _csb8005 or _active_vehicle == _csb_rhib_cano or _active_vehicle == _csb8005_rhib:
		if _hud != null:
			_hud.show_toast("[CỨU HỘ SAR] Đã ghim tọa độ SOS! Thủ trưởng lái thẳng ra hiện trường pháo khói cam để cứu ngư dân.", 5.0, "sos", "player")
		return

	# Prefer boarding parked EC-225 for immediate manual SAR hoist; fallback to CSB 8002 / CSB 8005
	var ec_busy := (_helicopter == null or not is_instance_valid(_helicopter))
	if not ec_busy:
		var ec_sar_busy := _helicopter.has_method("is_busy_with_sar") and bool(_helicopter.call("is_busy_with_sar"))
		var ec_fm: Variant = _helicopter.get("_flight_mode")
		ec_busy = ec_sar_busy or (ec_fm != null and int(ec_fm) != 0)

	if not ec_busy:
		if _defense_hud != null and is_instance_valid(_defense_hud):
			if _defense_hud.is_console_open() or _defense_hud.is_live_cam_open() or _defense_live_cam_active:
				_defense_hud.close_hud()
		if _defense_live_cam_active:
			_on_defense_live_cam_exited()
		if _exercise_director != null and is_instance_valid(_exercise_director) and _exercise_director.is_exercise_camera_active():
			_exercise_director.set_exercise_camera_active(false)
		_exit_aircraft_observer_mode(true)
		_exit_sar_observer_mode(true)
		_stop_any_active_minigame()
		_close_binoculars_if_open()
		_close_oil_scada_if_open()
		exit_active_aerial_mode(true)
		if _sit_chill != null and _sit_chill.is_sitting():
			_sit_chill.stand_up(true)
		_close_hq179_cic_live_cam_if_active()
		if InteriorManager.is_inside_interior:
			InteriorManager.suppress_next_exit_autosave = true
			await InteriorManager.exit_to_island(true)
			InteriorManager.suppress_next_exit_autosave = false
		if _active_vehicle != null and is_instance_valid(_active_vehicle) and _active_vehicle != _helicopter:
			_exit_active_vehicle(true)
		_enter_vehicle(_helicopter)
		if _hud != null:
			_hud.show_toast("[CỨU HỘ SAR] Thủ trưởng đã lên buồng lái EC-225! Bay tới cột khói cam, treo 10-28m (< 25 km/h) rồi bấm [H] thả cáp cứu hộ.", 5.8, "helicopter", "player")
		return

	if _csb8002 != null and is_instance_valid(_csb8002) and not (_csb8002.has_method("is_busy_with_sar") and bool(_csb8002.call("is_busy_with_sar"))):
		_command_direct_board_ship("csb8002")
		return
	if _csb8005 != null and is_instance_valid(_csb8005) and not (_csb8005.has_method("is_busy_with_sar") and bool(_csb8005.call("is_busy_with_sar"))):
		_command_direct_board_ship("csb8005")
		return
	if _hud != null:
		_hud.show_toast("[CỨU HỘ SAR] Đã ghim tọa độ SOS trên GPS! Thủ trưởng có thể ra Sân bay hoặc Cầu cảng 3 để trực tiếp lái đi cứu.", 5.0, "gps", "player")


func _setup_sar_observer_mode() -> void:
	if _sar_obs_cam == null:
		_sar_obs_cam = Camera3D.new()
		_sar_obs_cam.name = "SarObserverCamera"
		_sar_obs_cam.fov = 60.0
		_sar_obs_cam.near = 0.25
		_sar_obs_cam.far = 11000.0
		_sar_obs_cam.current = false
		add_child(_sar_obs_cam)

	if _sar_hud_layer != null:
		return

	_sar_hud_layer = CanvasLayer.new()
	_sar_hud_layer.name = "SarObserverHUD"
	_sar_hud_layer.layer = 38
	_sar_hud_layer.visible = false
	add_child(_sar_hud_layer)

	_sar_safe_root = Control.new()
	_sar_safe_root.name = "SarObserverSafeRoot"
	_sar_safe_root.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_sar_safe_root.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_sar_hud_layer.add_child(_sar_safe_root)

	_sar_top_bar = HBoxContainer.new()
	_sar_top_bar.name = "SarObserverTopBar"
	_sar_top_bar.anchor_left = 0.0
	_sar_top_bar.anchor_top = 0.0
	_sar_top_bar.anchor_right = 1.0
	_sar_top_bar.anchor_bottom = 0.0
	_sar_top_bar.offset_left = 0.0
	_sar_top_bar.offset_top = 0.0
	_sar_top_bar.offset_right = 0.0
	_sar_top_bar.offset_bottom = 60.0
	_sar_top_bar.add_theme_constant_override("separation", 8)
	_sar_top_bar.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_sar_safe_root.add_child(_sar_top_bar)

	var pill_st := StyleBoxFlat.new()
	pill_st.bg_color = Color(0.05, 0.09, 0.16, 0.88)
	pill_st.border_color = Color(1.0, 0.46, 0.24, 0.86)
	pill_st.set_border_width_all(1)
	pill_st.set_corner_radius_all(10)
	pill_st.content_margin_left = 12
	pill_st.content_margin_right = 12
	pill_st.content_margin_top = 6
	pill_st.content_margin_bottom = 6

	var info_pill := PanelContainer.new()
	info_pill.name = "SarObserverInfoPill"
	info_pill.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	info_pill.add_theme_stylebox_override("panel", pill_st)
	info_pill.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_sar_top_bar.add_child(info_pill)

	var pill_vb := VBoxContainer.new()
	pill_vb.add_theme_constant_override("separation", 2)
	pill_vb.mouse_filter = Control.MOUSE_FILTER_IGNORE
	info_pill.add_child(pill_vb)

	var row1 := HBoxContainer.new()
	row1.add_theme_constant_override("separation", 8)
	row1.mouse_filter = Control.MOUSE_FILTER_IGNORE
	pill_vb.add_child(row1)

	_sar_ico = UIIcons.make_icon_rect("sos", 18, Color(1.0, 0.46, 0.24))
	_sar_ico.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	row1.add_child(_sar_ico)

	_sar_lbl_title = Label.new()
	_sar_lbl_title.name = "LblSarCamTitle"
	_sar_lbl_title.text = "CAMERA 360° THEO DÕI CỨU HỘ SAR"
	_sar_lbl_title.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_sar_lbl_title.clip_text = true
	_sar_lbl_title.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
	_sar_lbl_title.add_theme_font_size_override("font_size", 13)
	_sar_lbl_title.add_theme_color_override("font_color", Color(1.0, 0.90, 0.46))
	_sar_lbl_title.mouse_filter = Control.MOUSE_FILTER_IGNORE
	row1.add_child(_sar_lbl_title)

	_sar_lbl_stage = Label.new()
	_sar_lbl_stage.name = "LblSarCamStage"
	_sar_lbl_stage.text = "Kéo xoay 360° · Cuộn/2 ngón thu phóng · [ESC] thoát về Thủ Trưởng"
	_sar_lbl_stage.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_sar_lbl_stage.clip_text = true
	_sar_lbl_stage.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
	_sar_lbl_stage.add_theme_font_size_override("font_size", 12)
	_sar_lbl_stage.add_theme_color_override("font_color", Color(0.84, 0.96, 1.0))
	_sar_lbl_stage.mouse_filter = Control.MOUSE_FILTER_IGNORE
	pill_vb.add_child(_sar_lbl_stage)

	var exit_st := StyleBoxFlat.new()
	exit_st.bg_color = Color(0.36, 0.08, 0.09, 0.94)
	exit_st.border_color = Color(1.0, 0.46, 0.36, 0.92)
	exit_st.set_border_width_all(1)
	exit_st.set_corner_radius_all(10)
	exit_st.content_margin_left = 10
	exit_st.content_margin_right = 10

	var exit_pressed := StyleBoxFlat.new()
	exit_pressed.bg_color = Color(0.52, 0.14, 0.14, 0.98)
	exit_pressed.border_color = Color(1.0, 0.88, 0.40, 0.98)
	exit_pressed.set_border_width_all(2)
	exit_pressed.set_corner_radius_all(10)
	exit_pressed.content_margin_left = 10
	exit_pressed.content_margin_right = 10

	_sar_btn_exit = Button.new()
	_sar_btn_exit.name = "BtnSarCamExit"
	_sar_btn_exit.focus_mode = Control.FOCUS_NONE
	_sar_btn_exit.text = "Thoát Camera [ESC]"
	_sar_btn_exit.custom_minimum_size = Vector2(174, 48)
	_sar_btn_exit.clip_text = true
	_sar_btn_exit.add_theme_font_size_override("font_size", 13)
	_sar_btn_exit.add_theme_color_override("font_color", Color(1.0, 0.95, 0.92))
	_sar_btn_exit.add_theme_stylebox_override("normal", exit_st)
	_sar_btn_exit.add_theme_stylebox_override("hover", exit_st)
	_sar_btn_exit.add_theme_stylebox_override("pressed", exit_pressed)
	UIIcons.apply_button_icon(_sar_btn_exit, "exit", 16, Color(1.0, 0.78, 0.72))
	_sar_btn_exit.pressed.connect(_exit_sar_observer_mode)
	_sar_top_bar.add_child(_sar_btn_exit)

	var vp := get_viewport()
	if vp != null and not vp.size_changed.is_connected(_apply_sar_hud_safe_area):
		vp.size_changed.connect(_apply_sar_hud_safe_area)
	_apply_sar_hud_safe_area()


func _apply_sar_hud_safe_area() -> void:
	var vp := get_viewport()
	if vp == null or _sar_safe_root == null:
		return
	var vp_size := vp.get_visible_rect().size
	if vp_size.x <= 0.0 or vp_size.y <= 0.0:
		return
	TacticalHUDWidgets.apply_ios_safe_area(_sar_safe_root, vp, 12.0)
	var safe_w := maxf(320.0, vp_size.x - _sar_safe_root.offset_left + _sar_safe_root.offset_right)
	var ultra := safe_w < 680.0
	var narrow := safe_w < 880.0
	var fs := 11 if ultra else (12 if narrow else 13)
	if _sar_btn_exit != null:
		_sar_btn_exit.custom_minimum_size = Vector2(104.0 if ultra else (142.0 if narrow else 174.0), 48.0)
		_sar_btn_exit.add_theme_font_size_override("font_size", fs)
		_sar_btn_exit.text = "Thoát" if ultra else ("Thoát Camera" if narrow else "Thoát Camera [ESC]")
	if _sar_lbl_title != null:
		_sar_lbl_title.add_theme_font_size_override("font_size", 12 if ultra else 13)
	if _sar_lbl_stage != null:
		_sar_lbl_stage.add_theme_font_size_override("font_size", 11 if ultra else 12)


func _enter_sar_observer_mode() -> bool:
	if _maritime_sar_mgr == null or not is_instance_valid(_maritime_sar_mgr) or not _maritime_sar_mgr.has_method("get_active_sar_camera_pose"):
		if _hud != null:
			_hud.show_toast("[CỨU HỘ SAR] Hệ thống cứu hộ biển chưa sẵn sàng.", 3.5, "warning", "player")
		return false
	var pose_v: Variant = _maritime_sar_mgr.call("get_active_sar_camera_pose")
	if not (pose_v is Dictionary) or not bool((pose_v as Dictionary).get("active", false)):
		if _hud != null:
			_hud.show_toast("[CỨU HỘ SAR] Hiện chưa có ca cứu hộ biển đang mở để theo dõi.", 3.6, "sos", "player")
		return false
	if (
		GameState.title_screen_open
		or GameState.cinematic_playing
		or InteriorManager.is_transitioning
		or is_any_minigame_active()
		or _is_hq_cctv_open()
		or _is_family_scene_playing()
	):
		return false

	if _sar_obs_cam == null or _sar_hud_layer == null:
		_setup_sar_observer_mode()

	if _sar_cam_active:
		_refresh_sar_observer_hud()
		return true

	if _aircraft_observer_active:
		_exit_aircraft_observer_mode(true)
	if _field_op_cam_active:
		exit_field_op_camera(true)
	if _exercise_director != null and is_instance_valid(_exercise_director) and _exercise_director.is_exercise_camera_active():
		_exercise_director.set_exercise_camera_active(false)
	if not _active_aerial_mode.is_empty():
		exit_active_aerial_mode(true)
	if _defense_hud != null and is_instance_valid(_defense_hud):
		if _defense_hud.is_console_open() or _defense_hud.is_live_cam_open() or _defense_live_cam_active:
			_defense_hud.close_hud()
	if _defense_live_cam_active:
		_on_defense_live_cam_exited()
	if _tablet != null and _tablet.is_tablet_open():
		_tablet.close_tablet()
	_close_hq179_cic_live_cam_if_active()
	_close_binoculars_if_open()
	_close_oil_scada_if_open()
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
	GameState.release_mouse_capture()

	var pose := pose_v as Dictionary
	_sar_pivot_smooth = pose.get("look_at", Vector3.ZERO) as Vector3
	_sar_orbit_yaw = 0.55
	_sar_orbit_pitch = -0.28
	_sar_orbit_dist = clampf(float(pose.get("default_dist", 18.0)), 10.0, 65.0)
	_sar_last_target_kind = str(pose.get("target_kind", ""))
	_sar_cam_initialized = false
	_sar_ui_accum = 0.0
	_sar_idle_close_t = 0.0
	_sar_touches.clear()
	_sar_pinch_prev_dist = 0.0
	_sar_mouse_dragging = false

	_sar_entered_from_interior = InteriorManager.is_inside_interior
	_sar_saved_vehicle = _active_vehicle
	_sar_saved_prev_cam = get_viewport().get_camera_3d()
	_sar_saved_csb_walk = (
		(_active_vehicle == _csb8002 and _csb8002 != null and is_instance_valid(_csb8002) and _csb8002.is_walking_onboard())
		or (_active_vehicle == _csb8005 and _csb8005 != null and is_instance_valid(_csb8005) and _csb8005.is_walking_onboard())
	)
	_sar_saved_hq179_walk = (_active_vehicle == _hq179 and _hq179 != null and is_instance_valid(_hq179) and _hq179.is_deck_walking())
	_sar_saved_chauffeur = _is_active_vehicle_in_chauffeur_mode()

	if _sar_entered_from_interior:
		if _player != null and is_instance_valid(_player):
			_player.suppress_weather_hotkey_g = true
			_player.set_player_active(false)
		InteriorManager.set_external_uav_pilot_view(true)
	elif _sar_saved_vehicle != null and is_instance_valid(_sar_saved_vehicle):
		if _vehicle_hud != null:
			_vehicle_hud.visible = false
		if _sub_hud != null:
			_sub_hud.visible = false
		if _csb8002_hud != null:
			_csb8002_hud.visible = false
		if _hq179_hud != null:
			_hq179_hud.visible = false
		if _hq179 != null and is_instance_valid(_hq179) and _hq179.has_method("get_deck_walk_prompt_layer"):
			var hq_pl: CanvasLayer = _hq179.call("get_deck_walk_prompt_layer") as CanvasLayer
			if hq_pl != null and is_instance_valid(hq_pl):
				hq_pl.visible = false
	else:
		if _player != null and is_instance_valid(_player):
			_player.suppress_weather_hotkey_g = true
			_player.set_player_active(false)
			_player.visible = true
			if _player._avatar_root != null:
				_player._avatar_root.visible = true
				_player._avatar_root.rotation = Vector3.ZERO

	_sar_cam_active = true
	_sync_observer_input_block_flag()
	var was_far_culled := _far_island_culled
	_far_island_culled = false
	_tablet_3d_culled = false
	if was_far_culled:
		_restore_all_far_culled_details()
	_apply_detail_cull_state()

	_apply_sar_orbit_camera_pose(pose)
	_sar_obs_cam.current = true
	_sar_obs_cam.make_current()

	if _hud != null:
		_hud.set_hud_mode("uav")
	if _sar_hud_layer != null:
		_sar_hud_layer.visible = true
	_apply_sar_hud_safe_area()
	_refresh_sar_observer_hud()
	_sync_atmosphere(true)
	_update_rain_particles()
	_update_storm_spindrift(0.0)

	if _hud != null:
		_hud.show_toast("[CAMERA 360° SAR] Kéo xoay 360°, cuộn/2 ngón thu phóng · Tự động bám Xe Cấp Cứu 115 khi về đảo · [ESC] thoát.", 4.6, "eye", "player")
	return true


func _exit_sar_observer_mode(silent: bool = false) -> void:
	if not _sar_cam_active:
		return
	_sar_cam_active = false
	_sar_touches.clear()
	_sar_pinch_prev_dist = 0.0
	_sar_mouse_dragging = false
	_sar_idle_close_t = 0.0
	_sync_observer_input_block_flag()

	if _sar_hud_layer != null and is_instance_valid(_sar_hud_layer):
		_sar_hud_layer.visible = false
	if _sar_obs_cam != null and is_instance_valid(_sar_obs_cam) and _sar_obs_cam.is_inside_tree():
		_sar_obs_cam.current = false

	var from_interior := _sar_entered_from_interior
	var saved_veh := _sar_saved_vehicle
	var saved_cam := _sar_saved_prev_cam
	var saved_csb_walk := _sar_saved_csb_walk
	var saved_hq179_walk := _sar_saved_hq179_walk
	var saved_chauf := _sar_saved_chauffeur
	_sar_entered_from_interior = false
	_sar_saved_vehicle = null
	_sar_saved_prev_cam = null
	_sar_saved_csb_walk = false
	_sar_saved_hq179_walk = false
	_sar_saved_chauffeur = false
	_sar_cam_initialized = false
	_sar_last_target_kind = ""

	if _exiting_tree or not is_inside_tree():
		return

	if from_interior:
		_far_island_culled = false
		_tablet_3d_culled = false
		_restore_all_far_culled_details()
		if _nav_region != null and is_instance_valid(_nav_region):
			_nav_region.visible = true
		InteriorManager.set_external_uav_pilot_view(false)
		if _player != null and is_instance_valid(_player) and _player.is_inside_tree():
			_player.suppress_weather_hotkey_g = false
			_player.set_player_active(true)
		if _hud != null and is_instance_valid(_hud) and _hud.is_inside_tree():
			_hud.set_hud_mode("foot")
			_hud.set_interior_mode(InteriorManager.is_inside_interior)
			if _player != null and is_instance_valid(_player):
				_hud.set_camera_mode_label(_player.is_third_person)
	elif saved_veh != null and is_instance_valid(saved_veh) and _active_vehicle == saved_veh:
		if _active_vehicle == _ssn189:
			if _hud != null:
				_hud.set_hud_mode("submarine")
			if _sub_hud != null:
				_sub_hud.visible = true
		elif _active_vehicle == _csb8002 or _active_vehicle == _csb8005:
			if _hud != null:
				_hud.set_hud_mode("onboard_walk" if saved_csb_walk else "submarine")
			if _csb8002_hud != null:
				_csb8002_hud.visible = true
		elif _active_vehicle == _hq179:
			if _hud != null:
				_hud.set_hud_mode("onboard_walk" if saved_hq179_walk else "submarine")
			if _hq179_hud != null:
				_hq179_hud.visible = true
		elif saved_chauf:
			if _hud != null:
				_hud.set_hud_mode("chauffeur")
		else:
			if _hud != null:
				_hud.set_hud_mode("vehicle")
			if _vehicle_hud != null:
				_vehicle_hud.visible = true
		if saved_cam != null and is_instance_valid(saved_cam) and saved_cam.is_inside_tree():
			saved_cam.current = true
			saved_cam.make_current()
	else:
		if _player != null and is_instance_valid(_player) and _player.is_inside_tree():
			_player.suppress_weather_hotkey_g = false
			_player.set_player_active(true)
			if _player._camera != null and is_instance_valid(_player._camera) and _player._camera.is_inside_tree():
				_player._camera.current = true
				_player._camera.make_current()
		if _hud != null and is_instance_valid(_hud) and _hud.is_inside_tree():
			_hud.set_hud_mode("foot")
			_hud.set_interior_mode(InteriorManager.is_inside_interior)
			if _player != null and is_instance_valid(_player):
				_hud.set_camera_mode_label(_player.is_third_person)

	_last_prompt_visible = false
	_last_prompt_text = ""
	_last_chauffeur_prompt_visible = false
	GameState.has_interact_prompt = false
	if not _exiting_tree and is_inside_tree():
		_sync_atmosphere(true)
		_update_rain_particles()
		_update_storm_spindrift(0.0)
		_sync_far_island_detail_culling()
		if _active_vehicle == null and _player != null and is_instance_valid(_player) and _player.is_inside_tree():
			_scan_timer = PROXIMITY_SCAN_INTERVAL
			_scan_nearby_interactables()
	if not silent and _hud != null and is_instance_valid(_hud) and _hud.is_inside_tree():
		_hud.show_toast("[CAMERA 360° SAR] Đã trở về góc nhìn Thủ Trưởng.", 3.0, "eye", "player")


func _tick_sar_observer(delta: float) -> void:
	if _sar_obs_cam == null or not is_instance_valid(_sar_obs_cam) or _maritime_sar_mgr == null or not is_instance_valid(_maritime_sar_mgr):
		_exit_sar_observer_mode(true)
		return

	var dt := clampf(delta, 0.0, 0.05)
	if _sar_mouse_dragging and not (Input.is_mouse_button_pressed(MOUSE_BUTTON_LEFT) or Input.is_mouse_button_pressed(MOUSE_BUTTON_RIGHT)):
		_sar_mouse_dragging = false

	if dt > 0.0 and not GameState.title_screen_open and not GameState.tablet_open and not GameState.modal_open and not GameState.photo_mode_open:
		var kb_yaw := (float(Input.is_key_pressed(KEY_E)) + float(Input.is_key_pressed(KEY_RIGHT))) - (float(Input.is_key_pressed(KEY_Q)) + float(Input.is_key_pressed(KEY_LEFT)))
		var kb_pitch := float(Input.is_key_pressed(KEY_UP)) - float(Input.is_key_pressed(KEY_DOWN))
		if absf(kb_yaw) > 0.01:
			_sar_orbit_yaw = wrapf(_sar_orbit_yaw - clampf(kb_yaw, -1.0, 1.0) * 1.9 * dt, -PI, PI)
		if absf(kb_pitch) > 0.01:
			_sar_orbit_pitch = clampf(_sar_orbit_pitch - clampf(kb_pitch, -1.0, 1.0) * 1.2 * dt, -1.05, 0.25)

	var pose_v: Variant = _maritime_sar_mgr.call("get_active_sar_camera_pose")
	var pose: Dictionary = pose_v as Dictionary if pose_v is Dictionary else {}
	if not bool(pose.get("active", false)):
		if _sar_idle_close_t <= 0.0:
			_sar_idle_close_t = 2.6
		_sar_idle_close_t -= dt
		if _sar_idle_close_t <= 0.0:
			_exit_sar_observer_mode(false)
			return
		_apply_sar_orbit_camera_pose({"look_at": _sar_pivot_smooth, "yaw": 0.0, "default_dist": _sar_orbit_dist})
		return

	var t_kind := str(pose.get("target_kind", ""))
	if t_kind != _sar_last_target_kind:
		var prev_kind := _sar_last_target_kind
		_sar_last_target_kind = t_kind
		var target_def_d := clampf(float(pose.get("default_dist", 18.0)), 10.0, 65.0)
		_sar_orbit_dist = target_def_d
		if t_kind == "ambulance" and not prev_kind.is_empty() and _hud != null:
			_hud.show_toast("[CAMERA 360° SAR] Đã tự động chuyển sang bám theo Xe Cấp Cứu 115 đưa ngư dân về Bệnh Viện!", 4.2, "clinic", "operation")

	var goal_pivot: Vector3 = pose.get("look_at", _sar_pivot_smooth) as Vector3
	if not _sar_cam_initialized:
		_sar_pivot_smooth = goal_pivot
		_sar_cam_initialized = true
	else:
		_sar_pivot_smooth = _sar_pivot_smooth.lerp(goal_pivot, clampf(dt * 6.5, 0.0, 1.0))

	_apply_sar_orbit_camera_pose(pose)

	_sar_ui_accum += dt
	if _sar_ui_accum >= 0.25:
		_sar_ui_accum = 0.0
		_refresh_sar_observer_hud()


func _apply_sar_orbit_camera_pose(pose: Dictionary) -> void:
	if _sar_obs_cam == null or not is_instance_valid(_sar_obs_cam):
		return
	var base_yaw := float(pose.get("yaw", 0.0))
	var total_yaw := base_yaw + _sar_orbit_yaw
	var horiz := cos(_sar_orbit_pitch) * _sar_orbit_dist
	var vert := -sin(_sar_orbit_pitch) * _sar_orbit_dist
	var cam_pos := _sar_pivot_smooth + Vector3(sin(total_yaw) * horiz, vert, cos(total_yaw) * horiz)
	var min_y := 3.2
	if OceanPhysics != null:
		var wy := OceanPhysics.get_wave_height(cam_pos.x, cam_pos.z)
		min_y = maxf(min_y, wy + 2.8)
		if OceanPhysics.is_inside_island_plateau(cam_pos.x, cam_pos.z, -0.05):
			min_y = maxf(min_y, 4.6)
	cam_pos.y = maxf(cam_pos.y, min_y)
	_sar_obs_cam.global_position = cam_pos
	if cam_pos.distance_squared_to(_sar_pivot_smooth) > 0.001:
		_sar_obs_cam.look_at(_sar_pivot_smooth, Vector3.UP)


func _refresh_sar_observer_hud() -> void:
	if _maritime_sar_mgr == null or not is_instance_valid(_maritime_sar_mgr):
		return
	var pose_v: Variant = _maritime_sar_mgr.call("get_active_sar_camera_pose")
	var snap_v: Variant = _maritime_sar_mgr.call("get_sar_ui_snapshot") if _maritime_sar_mgr.has_method("get_sar_ui_snapshot") else {}
	var pose: Dictionary = pose_v as Dictionary if pose_v is Dictionary else {}
	var snap: Dictionary = snap_v as Dictionary if snap_v is Dictionary else {}
	var t_kind := str(pose.get("target_kind", ""))
	if _sar_ico != null and UIIcons != null:
		if t_kind == "ambulance":
			UIIcons.set_icon_rect(_sar_ico, "clinic", Color(0.46, 0.96, 1.0))
		elif t_kind == "ec225" or t_kind == "vn8618":
			UIIcons.set_icon_rect(_sar_ico, "helicopter", Color(1.0, 0.86, 0.36))
		elif t_kind == "csb8002" or t_kind == "csb8005":
			UIIcons.set_icon_rect(_sar_ico, "csb", Color(0.46, 0.98, 0.78))
		else:
			UIIcons.set_icon_rect(_sar_ico, "sos", Color(1.0, 0.42, 0.24))
	if _sar_lbl_title != null:
		var lbl := str(pose.get("label", "CAMERA 360° THEO DÕI CỨU HỘ SAR"))
		var rem_s := str(snap.get("remaining_text", ""))
		_sar_lbl_title.text = ("SAR 360° · %s · %s" % [lbl, rem_s]) if not rem_s.is_empty() else ("SAR 360° · %s" % lbl)
	if _sar_lbl_stage != null:
		var step_i := int(snap.get("step_idx", 0))
		var step_l := str(snap.get("step_label", "Đang theo dõi"))
		var det := str(snap.get("stage_detail", str(pose.get("stage", ""))))
		_sar_lbl_stage.text = "Bước %d/5 (%s) · %s" % [clampi(step_i + 1, 1, 5), step_l, det]


func _is_point_over_sar_buttons(pos: Vector2) -> bool:
	if _sar_btn_exit != null and _sar_btn_exit.is_visible_in_tree() and _sar_btn_exit.get_global_rect().grow(6.0).has_point(pos):
		return true
	return false


func _compute_sar_touch_pair_dist() -> float:
	if _sar_touches.size() < 2:
		return 0.0
	var p0 := Vector2.ZERO
	var p1 := Vector2.ZERO
	var idx := 0
	for k: Variant in _sar_touches:
		if idx == 0:
			p0 = _sar_touches[k] as Vector2
		elif idx == 1:
			p1 = _sar_touches[k] as Vector2
			break
		idx += 1
	return p0.distance_to(p1)


func _handle_sar_observer_unhandled_input(event: InputEvent) -> void:
	if GameState.title_screen_open or GameState.tablet_open or GameState.modal_open or GameState.photo_mode_open:
		_sar_mouse_dragging = false
		if not _sar_touches.is_empty():
			_sar_touches.clear()
			_sar_pinch_prev_dist = 0.0
		return

	if event is InputEventScreenTouch:
		var st := event as InputEventScreenTouch
		if st.device == InputEvent.DEVICE_ID_EMULATION:
			return
		if st.pressed:
			if _is_point_over_sar_buttons(st.position):
				return
			_sar_touches[st.index] = st.position
			if _sar_touches.size() >= 2:
				_sar_pinch_prev_dist = _compute_sar_touch_pair_dist()
			get_viewport().set_input_as_handled()
		else:
			if _sar_touches.has(st.index):
				_sar_touches.erase(st.index)
				_sar_pinch_prev_dist = _compute_sar_touch_pair_dist() if _sar_touches.size() >= 2 else 0.0
		return

	if event is InputEventScreenDrag:
		var sd := event as InputEventScreenDrag
		if sd.device == InputEvent.DEVICE_ID_EMULATION:
			return
		if not _sar_touches.has(sd.index):
			if _is_point_over_sar_buttons(sd.position):
				return
			_sar_touches[sd.index] = sd.position
		else:
			_sar_touches[sd.index] = sd.position
		if _sar_touches.size() == 1:
			var t_sens := 0.0052 * (GameState.touch_sensitivity if GameState != null else 1.0)
			_sar_orbit_yaw = wrapf(_sar_orbit_yaw - sd.relative.x * t_sens, -PI, PI)
			_sar_orbit_pitch = clampf(_sar_orbit_pitch - sd.relative.y * t_sens, -1.05, 0.25)
		elif _sar_touches.size() >= 2:
			var cur_d := _compute_sar_touch_pair_dist()
			if _sar_pinch_prev_dist > 1.0 and cur_d > 1.0:
				_sar_orbit_dist = clampf(_sar_orbit_dist - (cur_d - _sar_pinch_prev_dist) * 0.08, 8.5, 75.0)
			_sar_pinch_prev_dist = cur_d
		get_viewport().set_input_as_handled()
		return

	if event is InputEventMouseButton:
		var mb := event as InputEventMouseButton
		if mb.device == InputEvent.DEVICE_ID_EMULATION:
			return
		if mb.button_index == MOUSE_BUTTON_LEFT or mb.button_index == MOUSE_BUTTON_RIGHT:
			if mb.pressed and _is_point_over_sar_buttons(mb.position):
				return
			_sar_mouse_dragging = mb.pressed
			get_viewport().set_input_as_handled()
		elif mb.button_index == MOUSE_BUTTON_WHEEL_UP and mb.pressed:
			_sar_orbit_dist = clampf(_sar_orbit_dist - 2.4, 8.5, 75.0)
			get_viewport().set_input_as_handled()
		elif mb.button_index == MOUSE_BUTTON_WHEEL_DOWN and mb.pressed:
			_sar_orbit_dist = clampf(_sar_orbit_dist + 2.4, 8.5, 75.0)
			get_viewport().set_input_as_handled()
		return

	if event is InputEventMouseMotion and _sar_mouse_dragging:
		var mm := event as InputEventMouseMotion
		if mm.device == InputEvent.DEVICE_ID_EMULATION:
			return
		if (mm.button_mask & (MOUSE_BUTTON_MASK_LEFT | MOUSE_BUTTON_MASK_RIGHT)) == 0:
			_sar_mouse_dragging = false
			return
		var m_sens := 0.0052 * (GameState.touch_sensitivity if GameState != null else 1.0)
		_sar_orbit_yaw = wrapf(_sar_orbit_yaw - mm.relative.x * m_sens, -PI, PI)
		_sar_orbit_pitch = clampf(_sar_orbit_pitch - mm.relative.y * m_sens, -1.05, 0.25)
		get_viewport().set_input_as_handled()


# ==============================================================================
# V15.0.0 LIVING ISLAND DAILY LIFE, 12 PHYSICAL 3D OPS & FIELD OBSERVER CAMERA
# ==============================================================================
func _setup_v15_living_world_entities() -> void:
	if _island_festival_decor == null:
		var decor_inst := ISLAND_FESTIVAL_DECOR_SCRIPT.new() as Node3D
		if decor_inst != null:
			decor_inst.name = "IslandFestivalDecor"
			add_child(decor_inst)
			_island_festival_decor = decor_inst

	if _intruder_vessel == null:
		var vessel_inst := INTRUDER_VESSEL_SCRIPT.new() as Node3D
		if vessel_inst != null:
			vessel_inst.name = "IntruderVessel4601"
			add_child(vessel_inst)
			_intruder_vessel = vessel_inst

	if _intruder_aircraft == null:
		var ac_inst := INTRUDER_AIRCRAFT_SCRIPT.new() as Node3D
		if ac_inst != null:
			ac_inst.name = "IntruderAircraftADIZ"
			add_child(ac_inst)
			_intruder_aircraft = ac_inst


func _bind_v15_directors() -> void:
	var po := get_node_or_null("/root/PhysicalOperationsDirector")
	if po != null and is_instance_valid(po) and po.has_method("bind_world_nodes"):
		po.call("bind_world_nodes", {
			"main_world": self,
			"csb8002": _csb8002,
			"csb8005": _csb8005,
			"hq179": _hq179,
			"kilo636": _ssn189,
			"cq_boat": _cq_boat,
			"commander_jeep": _commander_jeep,
			"su30_squadron": _su30_squadron,
			"c295_transport": _c295_transport,
			"vn8618": _dk1_resupply_heli,
			"ec225": _helicopter,
			"ambulance": _hospital_ambulance,
			"ahts": _oil_ahts_vessel,
			"oil_ahts": _oil_ahts_vessel,
			"psv": _psv_vessel,
			"psv_vessel": _psv_vessel,
			"oil_rig": _offshore_oil_rig,
			"dk1_platform": _dk1_platform,
			"living_ai": _living_ai,
			"social_memory": _social_memory,
			"patrol_mgr": _patrol_mgr,
			"live_fire": _exercise_director,
			"exercise_director": _exercise_director,
			"sar_mgr": _maritime_sar_mgr,
			"sar_manager": _maritime_sar_mgr,
			"meeting_manager": _meeting_mgr,
			"surface_fleet": _surface_fleet,
			"fishing_town": _fishing_town,
			"c4isr_network": _c4isr_network,
			"intruder_vessel": _intruder_vessel,
			"intruder_aircraft": _intruder_aircraft,
			"player": _player,
		})
	_sync_pet_dog_story_state()


func _connect_v15_director_signals() -> void:
	var dl := get_node_or_null("/root/DailyLifeDirector")
	if dl != null and is_instance_valid(dl):
		if dl.has_signal("morning_bulletin_ready") and not dl.is_connected("morning_bulletin_ready", _on_daily_morning_bulletin_ready):
			dl.connect("morning_bulletin_ready", _on_daily_morning_bulletin_ready)
		if dl.has_signal("life_toast_requested") and not dl.is_connected("life_toast_requested", _on_v15_director_toast_requested):
			dl.connect("life_toast_requested", _on_v15_director_toast_requested)
		if dl.has_signal("family_outing_changed") and not dl.is_connected("family_outing_changed", _on_family_outing_changed):
			dl.connect("family_outing_changed", _on_family_outing_changed)
		if dl.has_signal("story_arc_updated") and not dl.is_connected("story_arc_updated", _on_story_arc_updated):
			dl.connect("story_arc_updated", _on_story_arc_updated)

	var po := get_node_or_null("/root/PhysicalOperationsDirector")
	if po != null and is_instance_valid(po):
		if po.has_signal("operation_toast_requested") and not po.is_connected("operation_toast_requested", _on_v15_director_toast_requested):
			po.connect("operation_toast_requested", _on_v15_director_toast_requested)
		if po.has_signal("operation_state_changed") and not po.is_connected("operation_state_changed", _on_physical_operation_state_changed):
			po.connect("operation_state_changed", _on_physical_operation_state_changed)
		if po.has_signal("operation_stage_changed") and not po.is_connected("operation_stage_changed", _on_physical_operation_stage_changed):
			po.connect("operation_stage_changed", _on_physical_operation_stage_changed)
		if po.has_signal("operation_completed") and not po.is_connected("operation_completed", _on_physical_operation_completed):
			po.connect("operation_completed", _on_physical_operation_completed)

	if _family_director != null and is_instance_valid(_family_director):
		if _family_director.has_signal("scene_finished") and not _family_director.is_connected("scene_finished", _on_family_director_scene_finished):
			_family_director.connect("scene_finished", _on_family_director_scene_finished)
		if _family_director.has_signal("sleep_journal_ready") and not _family_director.is_connected("sleep_journal_ready", _on_family_sleep_journal_ready):
			_family_director.connect("sleep_journal_ready", _on_family_sleep_journal_ready)
		if _family_director.has_signal("interactive_dinner_requested") and not _family_director.is_connected("interactive_dinner_requested", _on_family_interactive_dinner_requested):
			_family_director.connect("interactive_dinner_requested", _on_family_interactive_dinner_requested)


func _disconnect_v15_director_signals() -> void:
	var dl := get_node_or_null("/root/DailyLifeDirector")
	if dl != null and is_instance_valid(dl):
		if dl.has_signal("morning_bulletin_ready") and dl.is_connected("morning_bulletin_ready", _on_daily_morning_bulletin_ready):
			dl.disconnect("morning_bulletin_ready", _on_daily_morning_bulletin_ready)
		if dl.has_signal("life_toast_requested") and dl.is_connected("life_toast_requested", _on_v15_director_toast_requested):
			dl.disconnect("life_toast_requested", _on_v15_director_toast_requested)
		if dl.has_signal("family_outing_changed") and dl.is_connected("family_outing_changed", _on_family_outing_changed):
			dl.disconnect("family_outing_changed", _on_family_outing_changed)
		if dl.has_signal("story_arc_updated") and dl.is_connected("story_arc_updated", _on_story_arc_updated):
			dl.disconnect("story_arc_updated", _on_story_arc_updated)

	var po := get_node_or_null("/root/PhysicalOperationsDirector")
	if po != null and is_instance_valid(po):
		if po.has_signal("operation_toast_requested") and po.is_connected("operation_toast_requested", _on_v15_director_toast_requested):
			po.disconnect("operation_toast_requested", _on_v15_director_toast_requested)
		if po.has_signal("operation_state_changed") and po.is_connected("operation_state_changed", _on_physical_operation_state_changed):
			po.disconnect("operation_state_changed", _on_physical_operation_state_changed)
		if po.has_signal("operation_stage_changed") and po.is_connected("operation_stage_changed", _on_physical_operation_stage_changed):
			po.disconnect("operation_stage_changed", _on_physical_operation_stage_changed)
		if po.has_signal("operation_completed") and po.is_connected("operation_completed", _on_physical_operation_completed):
			po.disconnect("operation_completed", _on_physical_operation_completed)

	if _family_director != null and is_instance_valid(_family_director):
		if _family_director.has_signal("scene_finished") and _family_director.is_connected("scene_finished", _on_family_director_scene_finished):
			_family_director.disconnect("scene_finished", _on_family_director_scene_finished)
		if _family_director.has_signal("sleep_journal_ready") and _family_director.is_connected("sleep_journal_ready", _on_family_sleep_journal_ready):
			_family_director.disconnect("sleep_journal_ready", _on_family_sleep_journal_ready)
		if _family_director.has_signal("interactive_dinner_requested") and _family_director.is_connected("interactive_dinner_requested", _on_family_interactive_dinner_requested):
			_family_director.disconnect("interactive_dinner_requested", _on_family_interactive_dinner_requested)

	if _hud != null and is_instance_valid(_hud):
		if _hud.has_signal("field_camera_requested") and _hud.is_connected("field_camera_requested", enter_field_op_camera):
			_hud.disconnect("field_camera_requested", enter_field_op_camera)
		if _hud.has_signal("week_skip_requested") and _hud.is_connected("week_skip_requested", _on_week_skip_requested):
			_hud.disconnect("week_skip_requested", _on_week_skip_requested)
		if _hud.has_signal("family_outing_toggled") and _hud.is_connected("family_outing_toggled", _on_family_outing_toggled):
			_hud.disconnect("family_outing_toggled", _on_family_outing_toggled)
		if _hud.has_signal("open_tablet_tab_requested") and _hud.is_connected("open_tablet_tab_requested", _open_tablet_tab_mode):
			_hud.disconnect("open_tablet_tab_requested", _open_tablet_tab_mode)

	if _tablet != null and is_instance_valid(_tablet):
		if _tablet.has_signal("field_camera_requested") and _tablet.is_connected("field_camera_requested", enter_field_op_camera):
			_tablet.disconnect("field_camera_requested", enter_field_op_camera)
		if _tablet.has_signal("week_skip_requested") and _tablet.is_connected("week_skip_requested", _on_week_skip_requested):
			_tablet.disconnect("week_skip_requested", _on_week_skip_requested)
		if _tablet.has_signal("family_outing_toggled") and _tablet.is_connected("family_outing_toggled", _on_family_outing_toggled):
			_tablet.disconnect("family_outing_toggled", _on_family_outing_toggled)
		if _tablet.has_signal("open_journal_requested") and _tablet.is_connected("open_journal_requested", _on_tablet_open_journal_requested):
			_tablet.disconnect("open_journal_requested", _on_tablet_open_journal_requested)


func _reset_v15_systems_for_new_game() -> void:
	_pending_morning_bulletin.clear()
	exit_field_op_camera(true)
	_cancel_family_outing_if_active("reset_new_game")
	if _living_ai != null and is_instance_valid(_living_ai):
		if _living_ai.has_method("set_family_outing_mode"):
			_living_ai.call("set_family_outing_mode", false, null)
		if _living_ai.has_method("apply_physical_op_order"):
			_living_ai.call("apply_physical_op_order", "", false)
	if is_inside_tree():
		for dog_n: Node in get_tree().get_nodes_in_group("island_pet_dogs"):
			if dog_n != null and is_instance_valid(dog_n):
				if dog_n.has_method("set_family_outing_follow"):
					dog_n.call("set_family_outing_follow", false, null)
				if dog_n.has_method("set_story_lost_at_pier"):
					dog_n.call("set_story_lost_at_pier", false)
				if dog_n.has_method("reset_for_new_game"):
					dog_n.call("reset_for_new_game")
	var dl := get_node_or_null("/root/DailyLifeDirector")
	if dl != null and is_instance_valid(dl) and dl.has_method("reset_for_new_game"):
		dl.call("reset_for_new_game")
	var po := get_node_or_null("/root/PhysicalOperationsDirector")
	if po != null and is_instance_valid(po) and po.has_method("reset_for_new_game"):
		po.call("reset_for_new_game")
	if _intruder_vessel != null and is_instance_valid(_intruder_vessel) and _intruder_vessel.has_method("hide_and_reset"):
		_intruder_vessel.call("hide_and_reset")
	if _intruder_aircraft != null and is_instance_valid(_intruder_aircraft) and _intruder_aircraft.has_method("hide_and_reset"):
		_intruder_aircraft.call("hide_and_reset")
	if _island_festival_decor != null and is_instance_valid(_island_festival_decor) and _island_festival_decor.has_method("refresh_for_current_date"):
		_island_festival_decor.call("refresh_for_current_date")


func _sync_v15_exterior_visibility() -> void:
	if _island_festival_decor != null and is_instance_valid(_island_festival_decor):
		_island_festival_decor.visible = true
		if _island_festival_decor.has_method("refresh_for_current_date"):
			_island_festival_decor.call("refresh_for_current_date")
	if _intruder_vessel != null and is_instance_valid(_intruder_vessel):
		var v_act := _intruder_vessel.has_method("get_state") and int(_intruder_vessel.call("get_state")) != 0
		_intruder_vessel.visible = v_act
		_intruder_vessel.set_process(v_act)
	if _intruder_aircraft != null and is_instance_valid(_intruder_aircraft):
		var a_act := _intruder_aircraft.has_method("get_state") and int(_intruder_aircraft.call("get_state")) != 0
		_intruder_aircraft.visible = a_act
		_intruder_aircraft.set_process(a_act)


func _sync_pet_dog_story_state() -> void:
	var dl := get_node_or_null("/root/DailyLifeDirector")
	if dl == null or not is_instance_valid(dl) or not dl.has_method("get_story_arc_state"):
		return
	var st_v: Variant = dl.call("get_story_arc_state", "arc_anniv_vang")
	if st_v is Dictionary:
		_on_story_arc_updated("arc_anniv_vang", st_v as Dictionary)


func _is_phuong_anh_home_now() -> bool:
	if _living_ai == null or not is_instance_valid(_living_ai):
		return false
	if _living_ai.has_method("get_npc_by_id"):
		var wife: Variant = _living_ai.call("get_npc_by_id", "fam_wife")
		if wife is Node and is_instance_valid(wife):
			var staged: bool = bool(wife.get("_staged_indoors"))
			var g_bldg: String = str(wife.get("goal_building_id"))
			if staged and g_bldg == "commander_home":
				return true
			if wife.has_method("is_physically_outdoors") and not bool(wife.call("is_physically_outdoors")) and g_bldg == "commander_home":
				return true
	return false


func _cancel_family_outing_if_active(reason: String = "player") -> void:
	var dl := get_node_or_null("/root/DailyLifeDirector")
	if dl != null and is_instance_valid(dl) and dl.has_method("is_family_outing_active") and bool(dl.call("is_family_outing_active")):
		if dl.has_method("set_family_outing_active"):
			dl.call("set_family_outing_active", false, reason)


func _on_daily_morning_bulletin_ready(bulletin: Dictionary) -> void:
	if _exiting_tree or bulletin.is_empty() or GameState == null or GameState.title_screen_open:
		return
	var modal_busy: bool = (
		_hud != null
		and is_instance_valid(_hud)
		and _hud.has_method("is_modal_open")
		and bool(_hud.call("is_modal_open"))
	)
	if GameState.cinematic_playing or modal_busy:
		_pending_morning_bulletin = bulletin.duplicate(true)
		return
	_pending_morning_bulletin.clear()
	if _hud != null and is_instance_valid(_hud) and _hud.has_method("show_morning_bulletin"):
		_hud.call("show_morning_bulletin", bulletin)


func _on_family_director_scene_finished(_scene_kind: String) -> void:
	if _exiting_tree or _pending_morning_bulletin.is_empty():
		return
	call_deferred("_try_flush_pending_morning_bulletin")


func _try_flush_pending_morning_bulletin() -> void:
	if _exiting_tree or _pending_morning_bulletin.is_empty():
		return
	if GameState == null or GameState.title_screen_open or GameState.cinematic_playing:
		return
	if _hud == null or not is_instance_valid(_hud):
		return
	if _hud.has_method("is_modal_open") and bool(_hud.call("is_modal_open")):
		return
	if _hud.has_method("show_morning_bulletin"):
		var b: Dictionary = _pending_morning_bulletin.duplicate(true)
		_pending_morning_bulletin.clear()
		_hud.call("show_morning_bulletin", b)


func _on_v15_director_toast_requested(msg: String, dur: float, ico: String, src: String) -> void:
	if _exiting_tree or msg.is_empty() or (GameState != null and GameState.cinematic_playing):
		return
	if _hud != null and is_instance_valid(_hud):
		_hud.show_toast(msg, dur, ico, src)


func _on_family_outing_changed(active: bool) -> void:
	if _living_ai != null and is_instance_valid(_living_ai) and _living_ai.has_method("set_family_outing_mode"):
		_living_ai.call("set_family_outing_mode", active, _player if active else null)
	var outdoor_dog := _resolve_outdoor_pet_dog_ref()
	if outdoor_dog != null and is_instance_valid(outdoor_dog) and outdoor_dog.has_method("set_family_outing_follow"):
		outdoor_dog.call("set_family_outing_follow", active, _player if active else null)
	elif is_inside_tree():
		for dog_n: Node in get_tree().get_nodes_in_group("island_pet_dogs"):
			if dog_n != null and is_instance_valid(dog_n) and str(dog_n.get("_mode")) == "outdoor" and dog_n.has_method("set_family_outing_follow"):
				dog_n.call("set_family_outing_follow", active, _player if active else null)
				break


func _on_story_arc_updated(arc_id: String, state: Dictionary) -> void:
	if arc_id != "arc_anniv_vang":
		return
	var status_s: String = str(state.get("status", ""))
	var ch_idx: int = int(state.get("chapter_idx", state.get("chapter", -1)))
	var completed: bool = bool(state.get("completed", false)) or status_s == "completed"
	var lost_at_pier: bool = (ch_idx == 1 or ch_idx == 2) and not completed and status_s != "locked"
	var outdoor_dog := _resolve_outdoor_pet_dog_ref()
	if outdoor_dog != null and is_instance_valid(outdoor_dog) and outdoor_dog.has_method("set_story_lost_at_pier"):
		outdoor_dog.call("set_story_lost_at_pier", lost_at_pier)
	elif is_inside_tree():
		for dog_n: Node in get_tree().get_nodes_in_group("island_pet_dogs"):
			if dog_n != null and is_instance_valid(dog_n) and str(dog_n.get("_mode")) == "outdoor" and dog_n.has_method("set_story_lost_at_pier"):
				dog_n.call("set_story_lost_at_pier", lost_at_pier)
				break


func _on_family_sleep_journal_ready(entry: Dictionary) -> void:
	if _exiting_tree or entry.is_empty():
		return
	if _hud != null and is_instance_valid(_hud) and _hud.has_method("show_end_of_day_journal"):
		_hud.call("show_end_of_day_journal", entry)


func _on_family_interactive_dinner_requested(script: Dictionary) -> void:
	if _exiting_tree or script.is_empty():
		return
	if _hud != null and is_instance_valid(_hud) and _hud.has_method("open_family_interactive_card"):
		_hud.call("open_family_interactive_card", "dinner", script)


func _on_physical_operation_state_changed(op_id: String, active: bool, stage: int) -> void:
	if _living_ai != null and is_instance_valid(_living_ai) and _living_ai.has_method("apply_physical_op_order"):
		_living_ai.call("apply_physical_op_order", op_id, active and stage >= 2)
	if _field_op_cam_active:
		if not active:
			_field_op_idle_close_t = 2.6
		else:
			_refresh_field_op_observer_hud()


func _on_physical_operation_stage_changed(_op_id: String, _stage: int, _info: Dictionary) -> void:
	if _field_op_cam_active:
		_refresh_field_op_observer_hud()


func _on_physical_operation_completed(_op_id: String, _result: Dictionary) -> void:
	if _field_op_cam_active:
		_field_op_idle_close_t = 2.6


func _on_week_skip_requested() -> void:
	if GameState == null or not GameState.has_method("advance_week_smart"):
		return
	if GameState.title_screen_open or GameState.cinematic_playing or InteriorManager.is_transitioning:
		return
	_cancel_family_outing_if_active("reset_new_game")
	var res_v: Variant = GameState.call("advance_week_smart", 7)
	var res: Dictionary = res_v as Dictionary if res_v is Dictionary else {}
	var days_adv: int = int(res.get("days_advanced", 0))
	var cal_s: String = GameState.get_full_calendar_string() if GameState.has_method("get_full_calendar_string") else ("Ngày %d" % GameState.day_count)
	var season_d: Dictionary = res.get("season", {}) as Dictionary if res.get("season", null) is Dictionary else {}
	var season_lbl: String = str(season_d.get("name", season_d.get("label", "")))
	var stopped_hol: bool = bool(res.get("stopped_for_holiday", false))
	var hol_d: Dictionary = res.get("holiday", {}) as Dictionary if res.get("holiday", null) is Dictionary else {}
	var hol_title: String = str(hol_d.get("title", ""))

	if _island_festival_decor != null and is_instance_valid(_island_festival_decor) and _island_festival_decor.has_method("refresh_for_current_date"):
		_island_festival_decor.call("refresh_for_current_date")
	if _living_ai != null and is_instance_valid(_living_ai) and _living_ai.has_method("apply_schedule_for_hour"):
		_living_ai.call("apply_schedule_for_hour", GameState.time_of_day, true)
	_sync_pet_dog_story_state()
	_sync_atmosphere(true)

	if _hud != null and is_instance_valid(_hud):
		var msg := "[TỔNG KẾT TUẦN] Đã bước sang %s (+%d ngày)" % [cal_s, days_adv]
		if not season_lbl.is_empty():
			msg += " | %s" % season_lbl
		if stopped_hol and not hol_title.is_empty():
			msg += " - Tự động dừng đúng dịp: %s!" % hol_title
		elif not hol_title.is_empty():
			msg += " - Hôm nay có dịp: %s!" % hol_title
		_hud.show_toast(msg, 5.5, "calendar", "daily_life")


func _on_family_outing_toggled(active: bool) -> void:
	var dl := get_node_or_null("/root/DailyLifeDirector")
	if dl == null or not is_instance_valid(dl) or not dl.has_method("set_family_outing_active"):
		return
	if active and (InteriorManager.is_inside_interior or _active_vehicle != null):
		if _hud != null and is_instance_valid(_hud):
			_hud.show_toast("[GIA ĐÌNH] Hãy ra ngoài sân đảo đi bộ trước khi mời cả nhà cùng đi dạo đảo!", 4.2, "heart", "family")
		return
	var ok: bool = bool(dl.call("set_family_outing_active", active, "player"))
	if active and not ok:
		if not dl.has_signal("life_toast_requested") and _hud != null and is_instance_valid(_hud):
			var reason_s := "Chưa đến dịp Cuối Tuần / Kỷ Niệm hoặc thời tiết chưa thuận lợi để cả nhà đi dạo đảo."
			if dl.has_method("can_start_family_outing"):
				var chk_v: Variant = dl.call("can_start_family_outing")
				if chk_v is Dictionary and not str((chk_v as Dictionary).get("reason", "")).is_empty():
					reason_s = str((chk_v as Dictionary).get("reason", ""))
			_hud.show_toast("[GIA ĐÌNH] %s" % reason_s, 4.5, "heart", "family")
	elif ok and active:
		if _tablet != null and is_instance_valid(_tablet) and _tablet.is_tablet_open():
			_tablet.close_tablet()


func _on_tablet_open_journal_requested(entry: Dictionary) -> void:
	if entry.is_empty():
		return
	if _tablet != null and is_instance_valid(_tablet) and _tablet.is_tablet_open():
		_tablet.close_tablet()
	if _hud != null and is_instance_valid(_hud) and _hud.has_method("show_end_of_day_journal"):
		_hud.call("show_end_of_day_journal", entry)


# ==============================================================================
# V15.0.0 360-DEG FIELD OBSERVER CAMERA FOR 12 PHYSICAL 3D OPERATIONS (layer=38)
# ==============================================================================
func _setup_field_op_observer_mode() -> void:
	if _field_op_cam == null:
		_field_op_cam = Camera3D.new()
		_field_op_cam.name = "FieldOpObserverCamera"
		_field_op_cam.fov = 60.0
		_field_op_cam.near = 0.25
		_field_op_cam.far = 11000.0
		_field_op_cam.current = false
		add_child(_field_op_cam)

	if _field_op_hud_layer != null:
		return

	_field_op_hud_layer = CanvasLayer.new()
	_field_op_hud_layer.name = "FieldOpObserverHUD"
	_field_op_hud_layer.layer = 38
	_field_op_hud_layer.visible = false
	add_child(_field_op_hud_layer)

	_field_op_safe_root = Control.new()
	_field_op_safe_root.name = "FieldOpSafeRoot"
	_field_op_safe_root.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_field_op_safe_root.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_field_op_hud_layer.add_child(_field_op_safe_root)

	_field_op_top_bar = HBoxContainer.new()
	_field_op_top_bar.name = "FieldOpTopBar"
	_field_op_top_bar.anchor_left = 0.0
	_field_op_top_bar.anchor_top = 0.0
	_field_op_top_bar.anchor_right = 1.0
	_field_op_top_bar.anchor_bottom = 0.0
	_field_op_top_bar.offset_left = 0.0
	_field_op_top_bar.offset_top = 0.0
	_field_op_top_bar.offset_right = 0.0
	_field_op_top_bar.offset_bottom = 60.0
	_field_op_top_bar.add_theme_constant_override("separation", 8)
	_field_op_top_bar.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_field_op_safe_root.add_child(_field_op_top_bar)

	var pill_st := StyleBoxFlat.new()
	pill_st.bg_color = Color(0.05, 0.10, 0.17, 0.88)
	pill_st.border_color = Color(0.32, 0.86, 1.0, 0.86)
	pill_st.set_border_width_all(1)
	pill_st.set_corner_radius_all(10)
	pill_st.content_margin_left = 12
	pill_st.content_margin_right = 12
	pill_st.content_margin_top = 6
	pill_st.content_margin_bottom = 6

	var info_pill := PanelContainer.new()
	info_pill.name = "FieldOpInfoPill"
	info_pill.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	info_pill.add_theme_stylebox_override("panel", pill_st)
	info_pill.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_field_op_top_bar.add_child(info_pill)

	var pill_vb := VBoxContainer.new()
	pill_vb.add_theme_constant_override("separation", 2)
	pill_vb.mouse_filter = Control.MOUSE_FILTER_IGNORE
	info_pill.add_child(pill_vb)

	var row1 := HBoxContainer.new()
	row1.add_theme_constant_override("separation", 8)
	row1.mouse_filter = Control.MOUSE_FILTER_IGNORE
	pill_vb.add_child(row1)

	_field_op_ico = UIIcons.make_icon_rect("mission", 18, Color(0.36, 0.92, 1.0))
	_field_op_ico.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	row1.add_child(_field_op_ico)

	_field_op_lbl_title = Label.new()
	_field_op_lbl_title.name = "LblFieldOpCamTitle"
	_field_op_lbl_title.text = "CAMERA 360 HIỆN TRƯỜNG CHIẾN DỊCH 3D"
	_field_op_lbl_title.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_field_op_lbl_title.clip_text = true
	_field_op_lbl_title.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
	_field_op_lbl_title.add_theme_font_size_override("font_size", 13)
	_field_op_lbl_title.add_theme_color_override("font_color", Color(1.0, 0.92, 0.48))
	_field_op_lbl_title.mouse_filter = Control.MOUSE_FILTER_IGNORE
	row1.add_child(_field_op_lbl_title)

	_field_op_lbl_stage = Label.new()
	_field_op_lbl_stage.name = "LblFieldOpCamStage"
	_field_op_lbl_stage.text = "Kéo xoay 360 độ | Cuộn/2 ngón thu phóng | [ESC] thoát về Thủ Trưởng"
	_field_op_lbl_stage.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_field_op_lbl_stage.clip_text = true
	_field_op_lbl_stage.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
	_field_op_lbl_stage.add_theme_font_size_override("font_size", 12)
	_field_op_lbl_stage.add_theme_color_override("font_color", Color(0.84, 0.96, 1.0))
	_field_op_lbl_stage.mouse_filter = Control.MOUSE_FILTER_IGNORE
	pill_vb.add_child(_field_op_lbl_stage)

	var exit_st := StyleBoxFlat.new()
	exit_st.bg_color = Color(0.36, 0.08, 0.09, 0.94)
	exit_st.border_color = Color(1.0, 0.46, 0.36, 0.92)
	exit_st.set_border_width_all(1)
	exit_st.set_corner_radius_all(10)
	exit_st.content_margin_left = 10
	exit_st.content_margin_right = 10

	var exit_pressed := StyleBoxFlat.new()
	exit_pressed.bg_color = Color(0.52, 0.14, 0.14, 0.98)
	exit_pressed.border_color = Color(1.0, 0.88, 0.40, 0.98)
	exit_pressed.set_border_width_all(2)
	exit_pressed.set_corner_radius_all(10)
	exit_pressed.content_margin_left = 10
	exit_pressed.content_margin_right = 10

	_field_op_btn_exit = Button.new()
	_field_op_btn_exit.name = "BtnFieldOpCamExit"
	_field_op_btn_exit.focus_mode = Control.FOCUS_NONE
	_field_op_btn_exit.text = "Thoát Camera [ESC]"
	_field_op_btn_exit.custom_minimum_size = Vector2(174, 48)
	_field_op_btn_exit.clip_text = true
	_field_op_btn_exit.add_theme_font_size_override("font_size", 13)
	_field_op_btn_exit.add_theme_color_override("font_color", Color(1.0, 0.95, 0.92))
	_field_op_btn_exit.add_theme_stylebox_override("normal", exit_st)
	_field_op_btn_exit.add_theme_stylebox_override("hover", exit_st)
	_field_op_btn_exit.add_theme_stylebox_override("pressed", exit_pressed)
	UIIcons.apply_button_icon(_field_op_btn_exit, "exit", 16, Color(1.0, 0.78, 0.72))
	_field_op_btn_exit.pressed.connect(exit_field_op_camera)
	_field_op_top_bar.add_child(_field_op_btn_exit)

	var vp := get_viewport()
	if vp != null and not vp.size_changed.is_connected(_apply_field_op_hud_safe_area):
		vp.size_changed.connect(_apply_field_op_hud_safe_area)
	_apply_field_op_hud_safe_area()


func _apply_field_op_hud_safe_area() -> void:
	var vp := get_viewport()
	if vp == null or _field_op_safe_root == null:
		return
	var vp_size := vp.get_visible_rect().size
	if vp_size.x <= 0.0 or vp_size.y <= 0.0:
		return
	TacticalHUDWidgets.apply_ios_safe_area(_field_op_safe_root, vp, 12.0)
	var safe_w := maxf(320.0, vp_size.x - _field_op_safe_root.offset_left + _field_op_safe_root.offset_right)
	var ultra := safe_w < 680.0
	var narrow := safe_w < 880.0
	var fs := 11 if ultra else (12 if narrow else 13)
	if _field_op_btn_exit != null:
		_field_op_btn_exit.custom_minimum_size = Vector2(104.0 if ultra else (142.0 if narrow else 174.0), 48.0)
		_field_op_btn_exit.add_theme_font_size_override("font_size", fs)
		_field_op_btn_exit.text = "Thoát" if ultra else ("Thoát Camera" if narrow else "Thoát Camera [ESC]")
	if _field_op_lbl_title != null:
		_field_op_lbl_title.add_theme_font_size_override("font_size", 12 if ultra else 13)
	if _field_op_lbl_stage != null:
		_field_op_lbl_stage.add_theme_font_size_override("font_size", 11 if ultra else 12)


func enter_field_op_camera() -> bool:
	var po := get_node_or_null("/root/PhysicalOperationsDirector")
	if po == null or not is_instance_valid(po) or not po.has_method("get_field_observer_camera_pose"):
		if _hud != null:
			_hud.show_toast("[CAMERA HIỆN TRƯỜNG] Hệ thống chiến dịch thực địa chưa sẵn sàng.", 3.5, "warning", "operation")
		return false
	var pose_v: Variant = po.call("get_field_observer_camera_pose")
	if not (pose_v is Dictionary) or not bool((pose_v as Dictionary).get("active", false)):
		if _hud != null:
			_hud.show_toast("[CAMERA HIỆN TRƯỜNG] Hiện chưa có chiến dịch 3D đang triển khai để theo dõi.", 3.6, "mission", "operation")
		return false
	if (
		GameState.title_screen_open
		or GameState.cinematic_playing
		or InteriorManager.is_transitioning
		or is_any_minigame_active()
		or _is_hq_cctv_open()
		or _is_family_scene_playing()
	):
		return false

	if _field_op_cam == null or _field_op_hud_layer == null:
		_setup_field_op_observer_mode()
		if _hud != null and _hud.has_method("register_sibling_hud") and _field_op_hud_layer != null:
			_hud.register_sibling_hud(_field_op_hud_layer)

	if _field_op_cam_active:
		_refresh_field_op_observer_hud()
		return true

	if _aircraft_observer_active:
		_exit_aircraft_observer_mode(true)
	if _sar_cam_active:
		_exit_sar_observer_mode(true)
	if _exercise_director != null and is_instance_valid(_exercise_director) and _exercise_director.is_exercise_camera_active():
		_exercise_director.set_exercise_camera_active(false)
	if not _active_aerial_mode.is_empty():
		exit_active_aerial_mode(true)
	if _defense_hud != null and is_instance_valid(_defense_hud):
		if _defense_hud.is_console_open() or _defense_hud.is_live_cam_open() or _defense_live_cam_active:
			_defense_hud.close_hud()
	if _defense_live_cam_active:
		_on_defense_live_cam_exited()
	if _tablet != null and _tablet.is_tablet_open():
		_tablet.close_tablet()
	_close_hq179_cic_live_cam_if_active()
	_close_binoculars_if_open()
	_close_oil_scada_if_open()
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
	GameState.release_mouse_capture()

	var pose := pose_v as Dictionary
	_field_op_pivot_smooth = pose.get("look_at", Vector3.ZERO) as Vector3
	_field_op_orbit_yaw = 0.55
	_field_op_orbit_pitch = -0.30
	_field_op_orbit_dist = clampf(float(pose.get("default_dist", 48.0)), 10.0, 145.0)
	_field_op_last_target_kind = str(pose.get("target_kind", ""))
	_field_op_cam_initialized = false
	_field_op_ui_accum = 0.0
	_field_op_idle_close_t = 0.0
	_field_op_touches.clear()
	_field_op_pinch_prev_dist = 0.0
	_field_op_mouse_dragging = false

	_field_op_entered_from_interior = InteriorManager.is_inside_interior
	_field_op_saved_vehicle = _active_vehicle
	_field_op_saved_prev_cam = get_viewport().get_camera_3d()
	_field_op_saved_csb_walk = (
		(_active_vehicle == _csb8002 and _csb8002 != null and is_instance_valid(_csb8002) and _csb8002.is_walking_onboard())
		or (_active_vehicle == _csb8005 and _csb8005 != null and is_instance_valid(_csb8005) and _csb8005.is_walking_onboard())
	)
	_field_op_saved_hq179_walk = (_active_vehicle == _hq179 and _hq179 != null and is_instance_valid(_hq179) and _hq179.is_deck_walking())
	_field_op_saved_chauffeur = _is_active_vehicle_in_chauffeur_mode()

	if _field_op_entered_from_interior:
		if _player != null and is_instance_valid(_player):
			_player.suppress_weather_hotkey_g = true
			_player.set_player_active(false)
		InteriorManager.set_external_uav_pilot_view(true)
		_sync_v15_exterior_visibility()
		var refreshed_pose_v: Variant = po.call("get_field_observer_camera_pose")
		if refreshed_pose_v is Dictionary and bool((refreshed_pose_v as Dictionary).get("active", false)):
			pose = refreshed_pose_v as Dictionary
			_field_op_pivot_smooth = pose.get("look_at", _field_op_pivot_smooth) as Vector3
			_field_op_orbit_dist = clampf(float(pose.get("default_dist", _field_op_orbit_dist)), 10.0, 145.0)
			_field_op_last_target_kind = str(pose.get("target_kind", _field_op_last_target_kind))
	elif _field_op_saved_vehicle != null and is_instance_valid(_field_op_saved_vehicle):
		if _vehicle_hud != null:
			_vehicle_hud.visible = false
		if _sub_hud != null:
			_sub_hud.visible = false
		if _csb8002_hud != null:
			_csb8002_hud.visible = false
		if _hq179_hud != null:
			_hq179_hud.visible = false
		if _hq179 != null and is_instance_valid(_hq179) and _hq179.has_method("get_deck_walk_prompt_layer"):
			var hq_pl: CanvasLayer = _hq179.call("get_deck_walk_prompt_layer") as CanvasLayer
			if hq_pl != null and is_instance_valid(hq_pl):
				hq_pl.visible = false
	else:
		if _player != null and is_instance_valid(_player):
			_player.suppress_weather_hotkey_g = true
			_player.set_player_active(false)
			_player.visible = true
			if _player._avatar_root != null:
				_player._avatar_root.visible = true
				_player._avatar_root.rotation = Vector3.ZERO

	_field_op_cam_active = true
	_sync_observer_input_block_flag()
	var was_far_culled := _far_island_culled
	_far_island_culled = false
	_tablet_3d_culled = false
	if was_far_culled:
		_restore_all_far_culled_details()
	_apply_detail_cull_state()

	_apply_field_op_orbit_camera_pose(pose)
	_field_op_cam.current = true
	_field_op_cam.make_current()

	if _hud != null:
		_hud.set_hud_mode("uav")
	if _field_op_hud_layer != null:
		_field_op_hud_layer.visible = true
	_apply_field_op_hud_safe_area()
	_refresh_field_op_observer_hud()
	_sync_atmosphere(true)
	_update_rain_particles()
	_update_storm_spindrift(0.0)

	if _hud != null:
		_hud.show_toast("[CAMERA HIỆN TRƯỜNG] Kéo xoay 360 độ, cuộn/2 ngón thu phóng | [ESC] thoát về Thủ Trưởng.", 4.2, "eye", "operation")
	return true


func exit_field_op_camera(silent: bool = false) -> void:
	if not _field_op_cam_active:
		return
	_field_op_cam_active = false
	_field_op_touches.clear()
	_field_op_pinch_prev_dist = 0.0
	_field_op_mouse_dragging = false
	_field_op_idle_close_t = 0.0
	_sync_observer_input_block_flag()

	if _field_op_hud_layer != null and is_instance_valid(_field_op_hud_layer):
		_field_op_hud_layer.visible = false
	if _field_op_cam != null and is_instance_valid(_field_op_cam) and _field_op_cam.is_inside_tree():
		_field_op_cam.current = false

	var from_interior := _field_op_entered_from_interior
	var saved_veh := _field_op_saved_vehicle
	var saved_cam := _field_op_saved_prev_cam
	var saved_csb_walk := _field_op_saved_csb_walk
	var saved_hq179_walk := _field_op_saved_hq179_walk
	var saved_chauf := _field_op_saved_chauffeur
	_field_op_entered_from_interior = false
	_field_op_saved_vehicle = null
	_field_op_saved_prev_cam = null
	_field_op_saved_csb_walk = false
	_field_op_saved_hq179_walk = false
	_field_op_saved_chauffeur = false
	_field_op_cam_initialized = false
	_field_op_last_target_kind = ""

	if _exiting_tree or not is_inside_tree():
		return

	if from_interior:
		_far_island_culled = false
		_tablet_3d_culled = false
		_restore_all_far_culled_details()
		if _nav_region != null and is_instance_valid(_nav_region):
			_nav_region.visible = true
		InteriorManager.set_external_uav_pilot_view(false)
		if _player != null and is_instance_valid(_player) and _player.is_inside_tree():
			_player.suppress_weather_hotkey_g = false
			_player.set_player_active(true)
		if _hud != null and is_instance_valid(_hud) and _hud.is_inside_tree():
			_hud.set_hud_mode("foot")
			_hud.set_interior_mode(InteriorManager.is_inside_interior)
			if _player != null and is_instance_valid(_player):
				_hud.set_camera_mode_label(_player.is_third_person)
	elif saved_veh != null and is_instance_valid(saved_veh) and _active_vehicle == saved_veh:
		if _active_vehicle == _ssn189:
			if _hud != null:
				_hud.set_hud_mode("submarine")
			if _sub_hud != null:
				_sub_hud.visible = true
		elif _active_vehicle == _csb8002 or _active_vehicle == _csb8005:
			if _hud != null:
				_hud.set_hud_mode("onboard_walk" if saved_csb_walk else "submarine")
			if _csb8002_hud != null:
				_csb8002_hud.visible = true
		elif _active_vehicle == _hq179:
			if _hud != null:
				_hud.set_hud_mode("onboard_walk" if saved_hq179_walk else "submarine")
			if _hq179_hud != null:
				_hq179_hud.visible = true
		elif saved_chauf:
			if _hud != null:
				_hud.set_hud_mode("chauffeur")
		else:
			if _hud != null:
				_hud.set_hud_mode("vehicle")
			if _vehicle_hud != null:
				_vehicle_hud.visible = true
		if saved_cam != null and is_instance_valid(saved_cam) and saved_cam.is_inside_tree():
			saved_cam.current = true
			saved_cam.make_current()
	else:
		if _player != null and is_instance_valid(_player) and _player.is_inside_tree():
			_player.suppress_weather_hotkey_g = false
			_player.set_player_active(true)
			if _player._camera != null and is_instance_valid(_player._camera) and _player._camera.is_inside_tree():
				_player._camera.current = true
				_player._camera.make_current()
		if _hud != null and is_instance_valid(_hud) and _hud.is_inside_tree():
			_hud.set_hud_mode("foot")
			_hud.set_interior_mode(InteriorManager.is_inside_interior)
			if _player != null and is_instance_valid(_player):
				_hud.set_camera_mode_label(_player.is_third_person)

	_last_prompt_visible = false
	_last_prompt_text = ""
	_last_chauffeur_prompt_visible = false
	GameState.has_interact_prompt = false
	if not _exiting_tree and is_inside_tree():
		_sync_atmosphere(true)
		_update_rain_particles()
		_update_storm_spindrift(0.0)
		_sync_far_island_detail_culling()
		if _active_vehicle == null and _player != null and is_instance_valid(_player) and _player.is_inside_tree():
			_scan_timer = PROXIMITY_SCAN_INTERVAL
			_scan_nearby_interactables()
	if not silent and _hud != null and is_instance_valid(_hud) and _hud.is_inside_tree():
		_hud.show_toast("[CAMERA HIỆN TRƯỜNG] Đã trở về góc nhìn Thủ Trưởng.", 3.0, "eye", "operation")


func _tick_field_op_observer(delta: float) -> void:
	var po := get_node_or_null("/root/PhysicalOperationsDirector")
	if _field_op_cam == null or not is_instance_valid(_field_op_cam) or po == null or not is_instance_valid(po) or not po.has_method("get_field_observer_camera_pose"):
		exit_field_op_camera(true)
		return

	var dt := clampf(delta, 0.0, 0.05)
	if _field_op_mouse_dragging and not (Input.is_mouse_button_pressed(MOUSE_BUTTON_LEFT) or Input.is_mouse_button_pressed(MOUSE_BUTTON_RIGHT)):
		_field_op_mouse_dragging = false

	if dt > 0.0 and not GameState.title_screen_open and not GameState.tablet_open and not GameState.modal_open and not GameState.photo_mode_open:
		var kb_yaw := (float(Input.is_key_pressed(KEY_E)) + float(Input.is_key_pressed(KEY_RIGHT))) - (float(Input.is_key_pressed(KEY_Q)) + float(Input.is_key_pressed(KEY_LEFT)))
		var kb_pitch := float(Input.is_key_pressed(KEY_UP)) - float(Input.is_key_pressed(KEY_DOWN))
		if absf(kb_yaw) > 0.01:
			_field_op_orbit_yaw = wrapf(_field_op_orbit_yaw - clampf(kb_yaw, -1.0, 1.0) * 1.9 * dt, -PI, PI)
		if absf(kb_pitch) > 0.01:
			_field_op_orbit_pitch = clampf(_field_op_orbit_pitch - clampf(kb_pitch, -1.0, 1.0) * 1.2 * dt, -1.05, 0.25)

	var pose_v: Variant = po.call("get_field_observer_camera_pose")
	var pose: Dictionary = pose_v as Dictionary if pose_v is Dictionary else {}
	if not bool(pose.get("active", false)):
		if _field_op_idle_close_t <= 0.0:
			_field_op_idle_close_t = 2.6
		_field_op_idle_close_t -= dt
		if _field_op_idle_close_t <= 0.0:
			exit_field_op_camera(false)
			return
		_apply_field_op_orbit_camera_pose({"look_at": _field_op_pivot_smooth, "yaw": 0.0, "default_dist": _field_op_orbit_dist})
		return

	var t_kind := str(pose.get("target_kind", ""))
	if t_kind != _field_op_last_target_kind:
		_field_op_last_target_kind = t_kind
		_field_op_orbit_dist = clampf(float(pose.get("default_dist", 48.0)), 10.0, 145.0)

	var goal_pivot: Vector3 = pose.get("look_at", _field_op_pivot_smooth) as Vector3
	if not _field_op_cam_initialized:
		_field_op_pivot_smooth = goal_pivot
		_field_op_cam_initialized = true
	else:
		_field_op_pivot_smooth = _field_op_pivot_smooth.lerp(goal_pivot, clampf(dt * 6.0, 0.0, 1.0))

	_apply_field_op_orbit_camera_pose(pose)

	_field_op_ui_accum += dt
	if _field_op_ui_accum >= 0.25:
		_field_op_ui_accum = 0.0
		_refresh_field_op_observer_hud()


func _apply_field_op_orbit_camera_pose(pose: Dictionary) -> void:
	if _field_op_cam == null or not is_instance_valid(_field_op_cam):
		return
	var base_yaw := float(pose.get("yaw", 0.0))
	var total_yaw := base_yaw + _field_op_orbit_yaw
	var horiz := cos(_field_op_orbit_pitch) * _field_op_orbit_dist
	var vert := -sin(_field_op_orbit_pitch) * _field_op_orbit_dist
	var cam_pos := _field_op_pivot_smooth + Vector3(sin(total_yaw) * horiz, vert, cos(total_yaw) * horiz)
	var min_y := 3.2
	if OceanPhysics != null:
		var wy := OceanPhysics.get_wave_height(cam_pos.x, cam_pos.z)
		min_y = maxf(min_y, wy + 2.8)
		if OceanPhysics.is_inside_island_plateau(cam_pos.x, cam_pos.z, -0.05):
			min_y = maxf(min_y, 4.6)
	cam_pos.y = maxf(cam_pos.y, min_y)
	_field_op_cam.global_position = cam_pos
	if cam_pos.distance_squared_to(_field_op_pivot_smooth) > 0.001:
		_field_op_cam.look_at(_field_op_pivot_smooth, Vector3.UP)


func _refresh_field_op_observer_hud() -> void:
	var po := get_node_or_null("/root/PhysicalOperationsDirector")
	if po == null or not is_instance_valid(po):
		return
	var pose: Dictionary = {}
	if po.has_method("get_field_observer_camera_pose"):
		var pv: Variant = po.call("get_field_observer_camera_pose")
		if pv is Dictionary:
			pose = pv as Dictionary
	var op: Dictionary = {}
	if po.has_method("get_active_operation"):
		var ov: Variant = po.call("get_active_operation")
		if ov is Dictionary:
			op = ov as Dictionary
	var t_kind := str(pose.get("target_kind", ""))
	if _field_op_ico != null and UIIcons != null:
		if t_kind == "intruder_vessel" or t_kind == "hq179" or t_kind == "escort_boats" or t_kind == "cq_boat":
			UIIcons.set_icon_rect(_field_op_ico, "ship", Color(0.46, 0.96, 1.0))
		elif t_kind == "intruder_aircraft" or t_kind == "c295m":
			UIIcons.set_icon_rect(_field_op_ico, "fighter", Color(1.0, 0.84, 0.36))
		elif t_kind == "oil_rig":
			UIIcons.set_icon_rect(_field_op_ico, "oil_rig", Color(1.0, 0.56, 0.28))
		elif t_kind == "ambulance":
			UIIcons.set_icon_rect(_field_op_ico, "clinic", Color(0.46, 0.96, 1.0))
		elif t_kind == "vn8618":
			UIIcons.set_icon_rect(_field_op_ico, "helicopter", Color(1.0, 0.86, 0.36))
		else:
			UIIcons.set_icon_rect(_field_op_ico, "mission", Color(0.36, 0.92, 1.0))
	if _field_op_lbl_title != null:
		var lbl := str(pose.get("label", str(op.get("title", "CHIẾN DỊCH THỰC ĐỊA 3D"))))
		var pct := roundi(float(op.get("progress_pct", 0.0)))
		_field_op_lbl_title.text = "HIỆN TRƯỜNG 360 | %s (%d%%)" % [lbl, pct]
	if _field_op_lbl_stage != null:
		var st_i := int(op.get("stage", 0))
		var st_txt := str(pose.get("stage", str(op.get("status_text", "Đang quan sát hiện trường"))))
		_field_op_lbl_stage.text = "Giai đoạn %d/4 | %s" % [clampi(st_i, 1, 4), st_txt]


func _is_point_over_field_op_buttons(pos: Vector2) -> bool:
	if _field_op_btn_exit != null and _field_op_btn_exit.is_visible_in_tree() and _field_op_btn_exit.get_global_rect().grow(6.0).has_point(pos):
		return true
	return false


func _compute_field_op_touch_pair_dist() -> float:
	if _field_op_touches.size() < 2:
		return 0.0
	var p0 := Vector2.ZERO
	var p1 := Vector2.ZERO
	var idx := 0
	for k: Variant in _field_op_touches:
		if idx == 0:
			p0 = _field_op_touches[k] as Vector2
		elif idx == 1:
			p1 = _field_op_touches[k] as Vector2
			break
		idx += 1
	return p0.distance_to(p1)


func _handle_field_op_observer_unhandled_input(event: InputEvent) -> void:
	if GameState.title_screen_open or GameState.tablet_open or GameState.modal_open or GameState.photo_mode_open:
		_field_op_mouse_dragging = false
		if not _field_op_touches.is_empty():
			_field_op_touches.clear()
			_field_op_pinch_prev_dist = 0.0
		return

	if event is InputEventScreenTouch:
		var st := event as InputEventScreenTouch
		if st.device == InputEvent.DEVICE_ID_EMULATION:
			return
		if st.pressed:
			if _is_point_over_field_op_buttons(st.position):
				return
			_field_op_touches[st.index] = st.position
			if _field_op_touches.size() >= 2:
				_field_op_pinch_prev_dist = _compute_field_op_touch_pair_dist()
			get_viewport().set_input_as_handled()
		else:
			if _field_op_touches.has(st.index):
				_field_op_touches.erase(st.index)
				_field_op_pinch_prev_dist = _compute_field_op_touch_pair_dist() if _field_op_touches.size() >= 2 else 0.0
		return

	if event is InputEventScreenDrag:
		var sd := event as InputEventScreenDrag
		if sd.device == InputEvent.DEVICE_ID_EMULATION:
			return
		if not _field_op_touches.has(sd.index):
			if _is_point_over_field_op_buttons(sd.position):
				return
			_field_op_touches[sd.index] = sd.position
		else:
			_field_op_touches[sd.index] = sd.position
		if _field_op_touches.size() == 1:
			var t_sens := 0.0052 * (GameState.touch_sensitivity if GameState != null else 1.0)
			_field_op_orbit_yaw = wrapf(_field_op_orbit_yaw - sd.relative.x * t_sens, -PI, PI)
			_field_op_orbit_pitch = clampf(_field_op_orbit_pitch - sd.relative.y * t_sens, -1.05, 0.25)
		elif _field_op_touches.size() >= 2:
			var cur_d := _compute_field_op_touch_pair_dist()
			if _field_op_pinch_prev_dist > 1.0 and cur_d > 1.0:
				_field_op_orbit_dist = clampf(_field_op_orbit_dist - (cur_d - _field_op_pinch_prev_dist) * 0.12, 10.0, 145.0)
			_field_op_pinch_prev_dist = cur_d
		get_viewport().set_input_as_handled()
		return

	if event is InputEventMouseButton:
		var mb := event as InputEventMouseButton
		if mb.device == InputEvent.DEVICE_ID_EMULATION:
			return
		if mb.button_index == MOUSE_BUTTON_LEFT or mb.button_index == MOUSE_BUTTON_RIGHT:
			if mb.pressed and _is_point_over_field_op_buttons(mb.position):
				return
			_field_op_mouse_dragging = mb.pressed
			get_viewport().set_input_as_handled()
		elif mb.button_index == MOUSE_BUTTON_WHEEL_UP and mb.pressed:
			_field_op_orbit_dist = clampf(_field_op_orbit_dist - 4.0, 10.0, 145.0)
			get_viewport().set_input_as_handled()
		elif mb.button_index == MOUSE_BUTTON_WHEEL_DOWN and mb.pressed:
			_field_op_orbit_dist = clampf(_field_op_orbit_dist + 4.0, 10.0, 145.0)
			get_viewport().set_input_as_handled()
		return

	if event is InputEventMouseMotion and _field_op_mouse_dragging:
		var mm := event as InputEventMouseMotion
		if mm.device == InputEvent.DEVICE_ID_EMULATION:
			return
		if (mm.button_mask & (MOUSE_BUTTON_MASK_LEFT | MOUSE_BUTTON_MASK_RIGHT)) == 0:
			_field_op_mouse_dragging = false
			return
		var m_sens := 0.0052 * (GameState.touch_sensitivity if GameState != null else 1.0)
		_field_op_orbit_yaw = wrapf(_field_op_orbit_yaw - mm.relative.x * m_sens, -PI, PI)
		_field_op_orbit_pitch = clampf(_field_op_orbit_pitch - mm.relative.y * m_sens, -1.05, 0.25)
		get_viewport().set_input_as_handled()



