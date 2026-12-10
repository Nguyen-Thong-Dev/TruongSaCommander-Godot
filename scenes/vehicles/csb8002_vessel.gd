extends Node3D
class_name CSB8002Vessel

## Tàu Cảnh Sát Biển Đa Năng CSB 8002 · DN-2000 (Damen OPV 9014, 80.0m x 12.5m, Metal iOS 60 FPS)
## - Dynamically loads res://scenes/vehicles/csb8002_model_builder.gd (safe null check + clean fallback)
## - Strict Moored Stability Lock at Finger Pier 3 East (236.5, 0.0, 58.0, yaw = PI, bow South +Z)
## - Smooth 4-Point Multi-Point Ocean Buoyancy (half_len=34.0, half_beam=5.6, max 14.5 m/s ~ 52.2 km/h)
## - 3 Modes: Exterior Chase Cam, Panoramic 360° Bridge Helm Cam, & Zero-Drift Seamless Onboard Walk Mode
##   (works smoothly inside Bridge, Bridge Wings, Stairs, CIC, Lounge/Medbay & Aft Helideck even at 33+ km/h!)
## - XO Autopilot ("patrol", "dk1", "rescue", "return") operable onboard OR remotely from Tablet/CommandManager
## - Twin 23mm Naval Autocannons (aimed to camera ray, zero-alloc TracerPool + 0.06s muzzle flash + SplashPool)
## - Twin High-Pressure Fire Water Cannons (65-75m parabolic ImmediateMesh ribbons + ocean impact mist GPUParticles3D)
## - Shipborne CSBSarHeli (Patrol R=260m, Offshore Hoist Rescue, Live Moving Helideck Recall & Landing)
## - Live Animation of 5 Coast Guard Crew NPCs (helmsman, lookout, cic_officer, medic, flight_deck marshaller)

signal vessel_announcement(msg: String)
signal disembark_requested()
signal nautical_chart_requested()
signal walk_mode_changed(is_walking: bool)
signal gps_pin_needed()
signal cic_station_selected(station_id: String)
signal port_davit_toggled(deployed: bool)
signal port_davit_panel_requested()
signal rope_ladder_toggled(deployed: bool)
signal sar_mission_state_changed(vessel_id: String, stage: String, detail: String)
signal sar_victim_docked_at_pier(vessel_id: String, pier_pickup_pos: Vector3, victim_info: Dictionary)

enum SarMissionStage {
	SAR_IDLE,
	SAR_TRANSIT,
	SAR_DECEL_ALIGN,
	SAR_RHIB_ACTIVE,
	SAR_RETURN_PORT,
}
const SAR_PIER_PICKUP_POS := Vector3(219.5, 2.85, 54.0)

const BUILDER_SCRIPT_PATH: String = "res://scenes/vehicles/csb8002_model_builder.gd"
const ShipBowWaveVFXScript := preload("res://scenes/vehicles/ship_bow_wave_vfx.gd")
const PARAM_PW_INTENSITY: StringName = &"u_intensity"
const PARAM_PW_SCROLL: StringName = &"u_scroll"
const PARAM_PW_FLOW_DIR: StringName = &"u_flow_dir"
const PARAM_PW_RUDDER: StringName = &"u_rudder"
const PARAM_PW_FOAM_TEX: StringName = &"u_foam_tex"
const PARAM_PW_DAY_FACTOR: StringName = &"u_day_factor"
const PARAM_PW_SUN_COLOR: StringName = &"u_sun_color"
const PARAM_PW_STORM_FACTOR: StringName = &"u_storm_factor"
const PARAM_FLAG_WIND_DIR: StringName = &"u_wind_dir"
const PARAM_FLAG_WIND_STR: StringName = &"u_wind_strength"
const PARAM_FLAG_PHASE: StringName = &"u_flag_phase"
const PARAM_FLAG_TEX: StringName = &"u_flag_tex"
const BERTH_POS := Vector3(236.5, 0.0, 58.0)
const BERTH_YAW: float = PI  # Local -Z (bow) points South (+Z) straight out to open sea
const PIER_INTERACT_POS := Vector3(224.2, 2.85, 58.0)
const PIER_EXIT_POS := Vector3(224.8, 2.95, 56.2)
const DK1_CENTER := Vector2(1555.0, 1315.0)
const OIL_RIG_CENTER := Vector2(220.0, 2620.0)
const FSO_CENTER := Vector2(550.0, 2710.0)
const FSO_SPM_CENTER := Vector2(475.0, 2690.0)
const RESCUE_BOAT_XZ := Vector2(-480.0, 140.0)
const DRAFT_M: float = 3.4
const HALF_BEAM_M: float = 6.25
const OVERBOARD_SIDE_OFFSET: float = HALF_BEAM_M + 2.8
const DK1_WEST_LANDING := Vector3(1540.4, 3.35, 1317.5)
const OIL_RIG_BOAT_LANDING := Vector3(203.2, 3.35, 2620.0)
const OIL_RIG_LANDING_XZ := Vector2(203.2, 2620.0)
const SONG_TU_TAY_PIER_EXIT := Vector3(-720.0, 3.05, -1586.0)
const SONG_TU_TAY_APPROACH_XZ := Vector2(-712.2, -1584.0)
const SINH_TON_PIER_EXIT := Vector3(1320.0, 3.05, 395.0)
const SINH_TON_APPROACH_XZ := Vector2(1327.8, 397.0)
const NAM_YET_PIER_EXIT := Vector3(-1350.0, 3.05, -220.5)
const NAM_YET_APPROACH_XZ := Vector2(-1342.2, -218.5)
const DA_LON_LANDING_EXIT := Vector3(2734.0, 2.35, -2374.0)
const DA_LON_APPROACH_XZ := Vector2(2712.0, -2354.0)
const DA_TAY_LANDING_EXIT := Vector3(-2950.0, 2.15, 1512.0)
const DA_TAY_APPROACH_XZ := Vector2(-2950.0, 1534.0)
const AN_BANG_LANDING_EXIT := Vector3(3250.0, 2.10, 2096.0)
const AN_BANG_APPROACH_XZ := Vector2(3250.0, 2068.0)
const TRUONG_SA_BEACH_XZ := Vector2(116.0, -98.0)

const MAX_FORWARD_MPS: float = 14.5  # ~52.2 km/h flank speed
const MAX_REVERSE_MPS: float = 4.8   # ~17.3 km/h astern
const SAMPLE_RATE: int = 22050

const GUN76_COOLDOWN_SEC: float = 1.15
const GUN76_RECOIL_Z: float = 0.38
const GUN76_MUZZLE_VEL: float = 155.0
const GUN76_GRAVITY: float = 18.0
const GUN76_MAX_YAW_RAD: float = 2.70526   # +-155 deg
const GUN76_MIN_PITCH_RAD: float = -0.13963 # -8 deg
const GUN76_MAX_PITCH_RAD: float = 1.18682  # +68 deg
const GUN76_SHELL_POOL_SIZE: int = 6
const GUN76_SPLASH_POOL_SIZE: int = 4
const GUN76_SPLASH_PEAK_H: float = 14.0
const WC_MAX_YAW_RAD: float = 2.15
const WC_MIN_PITCH_RAD: float = 0.08
const WC_MAX_PITCH_RAD: float = 0.56
const XO_OBSTACLE_LOOKAHEAD_M: float = 120.0
const XO_AVOID_DEG_OFFSETS: PackedFloat32Array = [25.0, -25.0, 50.0, -50.0, 78.0, -78.0, 110.0, -110.0, 145.0, -145.0, 180.0]
const XO_PROBE_DISTS: PackedFloat32Array = [45.0, 85.0, XO_OBSTACLE_LOOKAHEAD_M]
const WALK_CAM_FAR_NORMAL: float = 11000.0
const WALK_CAM_FAR_ENCLOSED: float = 45.0
const WALK_CAM_BASE_FOV: float = 72.0
const BRIDGE_CAM_BASE_FOV: float = 72.0
const STAMINA_SPRINT_START_MIN: float = 12.0
const STAMINA_SPRINT_RECOVER_MIN: float = 18.0
const STAMINA_SPRINT_EXHAUST_AT: float = 0.5
const STAMINA_SPRINT_DRAIN_DECK: float = 2.0
const STAMINA_REGEN_DELAY_SEC: float = 1.5
const STAMINA_REGEN_IDLE_RATE: float = 4.0
const STAMINA_REGEN_WALK_RATE: float = 1.8
const SPRINT_FOV_BOOST_DEG: float = 5.5

const AUTOPILOT_PATROL_WPS: Array[Vector2] = [
	Vector2(236.5, 175.0),
	Vector2(465.0, 265.0),
	Vector2(505.0, 25.0),
	Vector2(380.0, -365.0),
	Vector2(45.0, -495.0),
	Vector2(-375.0, -355.0),
	Vector2(-435.0, 55.0),
	Vector2(-120.0, 255.0),
]

const AUTOPILOT_DK1_WPS: Array[Vector2] = [
	Vector2(236.5, 175.0),
	Vector2(560.0, 390.0),
	Vector2(1060.0, 820.0),
	Vector2(1415.0, 1215.0),
	Vector2(1695.0, 1215.0),
	Vector2(1695.0, 1455.0),
	Vector2(1415.0, 1455.0),
]

const AUTOPILOT_RESCUE_WPS: Array[Vector2] = [
	Vector2(236.5, 175.0),
	Vector2(65.0, 240.0),
	Vector2(-245.0, 220.0),
	Vector2(-425.0, 155.0),
]

# Dynamic Builder Node & Geometry References
var _model_root: Node3D = null
var _flag_mi: MeshInstance3D = null
var _flag_mat: ShaderMaterial = null
var _bridge_interior_mi: MeshInstance3D = null
var _bridge_controls_group: Node3D = null
var _lower_interior_group: Node3D = null
var _deck_crew_group: Node3D = null
var _underwater_drive_group: Node3D = null
var _berth_mooring_root: Node3D = null
var _lod_vis_accum: float = 0.0
var _idle_phys_accum: float = 0.0
var _turret_76mm_root: Node3D = null
var _turret_76mm_yaw: Node3D = null
var _turret_76mm_pitch: Node3D = null
var _turret_76mm_barrel: Node3D = null
var _turret_76mm_muzzle: Node3D = null
var _turret_left_yaw: Node3D = null
var _turret_left_pitch: Node3D = null
var _turret_left_muzzle: Node3D = null
var _turret_right_yaw: Node3D = null
var _turret_right_pitch: Node3D = null
var _turret_right_muzzle: Node3D = null
var _port_davit_arm_fwd: Node3D = null
var _port_davit_arm_aft: Node3D = null
var _port_davit_cable_fwd: Node3D = null
var _port_davit_cable_aft: Node3D = null
var _port_davit_control_box: Node3D = null
var _port_davit_deployed: bool = false
var _port_davit_cables_active: bool = false
var _port_davit_swing_t: float = 0.0
var _rhib_cano: Node = null
var _sar_stage: int = SarMissionStage.SAR_IDLE
var _sar_target_xz: Vector2 = Vector2.ZERO
var _sar_standoff_xz: Vector2 = Vector2.ZERO
var _sar_victim_info: Dictionary = {}
var _sar_align_timer: float = 0.0
var _sar_rhib_launched: bool = false
var _sar_rhib_retry_timer: float = 0.0
var _sar_rhib_retry_elapsed: float = 0.0
var _sar_stage_label: String = ""
var _port_rope_ladder_mesh: MeshInstance3D = null
var _rope_ladder_deployed: bool = false
var _use_pending_exit_override: bool = false
var _pending_exit_override_pos: Vector3 = Vector3.ZERO
static var _cached_rope_ladder_mesh: ArrayMesh = null
static var _cached_rope_ladder_mat: StandardMaterial3D = null
var _wc_left_yaw: Node3D = null
var _wc_left_pitch: Node3D = null
var _wc_left_nozzle: Node3D = null
var _wc_right_yaw: Node3D = null
var _wc_right_pitch: Node3D = null
var _wc_right_nozzle: Node3D = null
var _radars: Array[Node3D] = []
var _propellers: Array[Node3D] = []
var _rudders: Array[Node3D] = []
var _interior_lights: Array[OmniLight3D] = []
var _helideck_pad_local: Vector3 = Vector3(0.0, 4.65, 29.5)
var _helm_wheel: Node3D = null
var _eot_lever_l: Node3D = null
var _eot_lever_r: Node3D = null
var _crew_rigs: Array[Dictionary] = []
var _walk_zones: Array[Dictionary] = []
var _stairs: Array[Dictionary] = []
var _walk_blockers: Array[Dictionary] = []
var _interact_points: Dictionary = {}

# External & Child References
var _game_state: Node = null
var _ocean_physics: Node = null
var _has_ocean_orb_slope: bool = false
var _has_ocean_wave_forces: bool = false
var _has_ocean_calm: bool = false
var _has_seabed_depth: bool = false
var _has_ukc: bool = false
var _last_exit_was_overboard: bool = false
var _audio_mgr: Node = null
var _life_events: Node = null
var _hud_ref: Node = null
var _player_ref: Node3D = null
var _cached_psv: Node3D = null
var _psv_lookup_t: float = 0.0
var _sar_heli: CSBSarHeli = null
var _standalone_heli_rescue_seq: int = 0
var _cached_missile_sim: Node = null
var _cached_exercise_dir: Node = null
var _phys_ops_dir: Node = null
var _daily_life_dir: Node = null
var _po_lookup_accum: float = 0.0

# 3-DOF Hydrodynamics & Moored State
var _hydro: ShipHydrodynamics3DOF = null
var _is_controlling: bool = false
var _is_moored_at_berth: bool = true
var _has_cleared_berth: bool = false
var _buoyancy_blend: float = 0.0
var _yaw: float = BERTH_YAW
var _speed_mps: float = 0.0
var _prev_speed_mps: float = 0.0
var _rudder: float = 0.0
var _active_throttle: float = 0.0
var _pitch_rad: float = 0.0
var _roll_rad: float = 0.0
var _heave_vel: float = 0.0
var _pitch_vel: float = 0.0
var _roll_vel: float = 0.0
var _bow_slam_factor: float = 0.0
var _bow_encounter: float = 0.0
var _world_vel: Vector3 = Vector3.ZERO
var _prev_world_pos: Vector3 = BERTH_POS
var _throttle_override: float = 0.0
var _use_throttle_override: bool = false
var _anim_t: float = 0.0
var _crew_anim_accum: float = 0.0

# XO Autopilot & Moving-Ship Drone Handover State Machine
var autopilot_mission: bool = false
var _ap_mode: String = ""       # "", "patrol", "dk1", "rescue", "return"
var _ap_phase: int = 0          # 0=idle, 1=horn_depart, 2=cruising, 3=station_hold, 4=berthing
var _ap_wp_idx: int = 0
var _ap_timer: float = 0.0
var _ap_route: Array[Vector2] = []
var _ap_route_cache: PackedVector2Array = PackedVector2Array()
var _ap_seaward_turn_sign: float = 0.0
var _ap_mission_label: String = "Neo Cầu Cảng 3"
var _ap_silent: bool = false
var _ap_deter_wc_auto: bool = false
var _ap_deter_repath_accum: float = 0.0
var _rescue_arrival_announced: bool = false
var _drone_remote_paused: bool = false
var _xo_temp_hold_active: bool = false
var _xo_hold_speed_mps: float = 0.0
var _xo_hold_yaw: float = BERTH_YAW
var _pre_drone_cam_mode: int = 0
var _pre_drone_walking: bool = false
var _pre_drone_cic_station: String = ""
var _pre_drone_hud_visible: bool = false

# Camera Modes, CIC Combat Stations & Seamless Onboard Walk State
var _cam_mode: int = 0  # 0 = Exterior Chase, 1 = Panoramic Bridge Helm
var _is_walking_onboard: bool = false
var _cic_station: String = ""  # "", "gun_76mm", "gun_23mm", "water_cannon"
var _cic_return_local_pos: Vector3 = Vector3(-2.55, 5.20, -3.35)
var _cic_return_local_yaw: float = 0.0
var _cic_return_local_pitch: float = -0.04
var _chase_pivot: Node3D = null
var _chase_cam: Camera3D = null
var _bridge_pivot: Node3D = null
var _bridge_cam: Camera3D = null
var _walk_cam_pivot: Node3D = null
var _walk_cam: Camera3D = null
var _cic_76mm_cam_pivot: Node3D = null
var _cic_76mm_cam: Camera3D = null
var _cic_23mm_cam_pivot: Node3D = null
var _cic_23mm_cam: Camera3D = null
var _cic_wc_cam_pivot: Node3D = null
var _cic_wc_cam: Camera3D = null

var _orbit_yaw: float = 0.0
var _orbit_pitch: float = -0.20
var _orbit_dist: float = 46.0
var _cam_idle_timer: float = 0.0
var _cam_follow_yaw: float = BERTH_YAW
var _bridge_yaw: float = 0.0
var _bridge_pitch: float = -0.05
var _cic_76mm_aim_yaw: float = 0.0
var _cic_76mm_aim_pitch: float = 0.14
var _cic_23mm_aim_yaw: float = 0.0
var _cic_23mm_aim_pitch: float = -0.06
var _cic_23mm_holding: bool = false
var _cic_wc_cam_yaw: float = 0.0
var _cic_wc_cam_pitch: float = -0.14

var _onboard_local_pos: Vector3 = Vector3(0.0, 11.40, -5.0)
var _onboard_local_yaw: float = 0.0
var _onboard_local_pitch: float = -0.04
var _onboard_step_accum: float = 0.0
var _active_onboard_prompt: String = ""
var _active_onboard_action: String = ""
var _in_engine_room: bool = false

var _touch_move: Vector2 = Vector2.ZERO
var _touch_rudder: float = 0.0
var _touch_sprint_active: bool = false
var _is_sprinting_now: bool = false
var _sprint_exhausted: bool = false
var _time_since_sprint: float = STAMINA_REGEN_DELAY_SEC
var _has_sprint_action: bool = false
var _look_sens_mult: float = 1.0
var _binoculars_active: bool = false
var _bino_saved_cam_mode: int = 0
var _bino_saved_fov: float = BRIDGE_CAM_BASE_FOV
var _rmb_looking: bool = false
var _touch_look_sens: float = 0.0046
var _last_action_frame: int = -1
var _last_action_id: String = ""

# Bow 76mm Naval Gun System (Zero-Allocation 6-Shell Pool, 4x 14m Splash Pool, Recoil & Unshaded Flash)
var _gun76_cooldown: float = 0.0
var _gun76_recoil_z: float = 0.0
var _gun76_flash_pivot: Node3D = null
var _gun76_flash_mesh: MeshInstance3D = null
var _gun76_flash_timer: float = 0.0
var _shell76_pool: Array[Dictionary] = []
var _shell76_next_idx: int = 0
var _splash76_pool: Array[Dictionary] = []
var _splash76_next_idx: int = 0
var _ai_gun76_aim_timer: float = 0.0
var _ai_gun76_aim_yaw: float = 0.0
var _ai_gun76_aim_pitch: float = 0.14
var _gun23_shot_report_accum: int = 0

# Twin 23mm Naval Autocannons (Zero-Allocation TracerPool, Muzzle Flashes & SplashPool)
var _firing_burst_remaining: int = 0
var _fire_cooldown: float = 0.0
var _fire_alternate_side: int = 0
var _flash_left_pivot: Node3D = null
var _flash_right_pivot: Node3D = null
var _flash_left_mesh: MeshInstance3D = null
var _flash_right_mesh: MeshInstance3D = null
var _flash_left_timer: float = 0.0
var _flash_right_timer: float = 0.0
var _tracer_pool: Array[Dictionary] = []
var _tracer_next_idx: int = 0
var _splash_pool: Array[Dictionary] = []
var _splash_next_idx: int = 0
var _rng := RandomNumberGenerator.new()

# Independent Port & Starboard High-Pressure Water Cannons (ImmediateMesh Ribbons + Impact Mist GPUParticles3D)
var _wc_active_l: bool = false
var _wc_yaw_l: float = 0.0
var _wc_pitch_l: float = 0.30
var _wc_active_r: bool = false
var _wc_yaw_r: float = 0.0
var _wc_pitch_r: float = 0.30
var _wc_control_side: String = "both" # "left" | "right" | "both"
var _wc_independent_lock_l: bool = false
var _wc_independent_lock_r: bool = false
var _wc_mesh_l: ImmediateMesh = null
var _wc_mesh_r: ImmediateMesh = null
var _wc_mi_l: MeshInstance3D = null
var _wc_mi_r: MeshInstance3D = null
var _wc_mat: StandardMaterial3D = null
var _wc_mist_l: GPUParticles3D = null
var _wc_mist_r: GPUParticles3D = null
var _wc_pts_buf: PackedVector3Array = PackedVector3Array()

# 3D Bow Wave VFX, Curved World Wake & Stern Propeller Wash Boil
var _curved_wake: CurvedWakeTrail = null
var _bow_wave_vfx: ShipBowWaveVFX = null
var _prop_wash_mi: MeshInstance3D = null
var _prop_wash_mesh: ArrayMesh = null
var _prop_wash_mat: ShaderMaterial = null
var _prop_wash_shader: Shader = null
var _prop_wash_intensity: float = 0.0
var _prop_wash_len_scale: float = 0.42
var _prop_wash_yaw: float = 0.0
var _prop_wash_scroll: float = 0.0

# Weapon, Water Jet & Engine Room Audio (Zero Leaks on _exit_tree!)
var _cannon_sfx_player: AudioStreamPlayer = null
var _water_jet_player: AudioStreamPlayer = null
var _engine_room_player: AudioStreamPlayer = null
var _wav_cannon_shot: AudioStreamWAV = null
var _wav_water_jet: AudioStreamWAV = null
var _wav_engine_room: AudioStreamWAV = null
var _is_headless: bool = false


func _ready() -> void:
	_rng.seed = 80022026
	_is_headless = (DisplayServer.get_name() == "headless")
	_game_state = get_node_or_null("/root/GameState")
	_ocean_physics = get_node_or_null("/root/OceanPhysics")
	_has_ocean_orb_slope = (_ocean_physics != null and _ocean_physics.has_method("sample_wave_orbital_and_slope"))
	_has_ocean_wave_forces = (_ocean_physics != null and _ocean_physics.has_method("sample_vessel_wave_forces_4pt"))
	_has_ocean_calm = (_ocean_physics != null and _ocean_physics.has_method("get_ocean_calm_factor"))
	_has_seabed_depth = (_ocean_physics != null and _ocean_physics.has_method("sample_seabed_depth"))
	_has_ukc = (_ocean_physics != null and _ocean_physics.has_method("sample_under_keel_clearance"))
	_audio_mgr = get_node_or_null("/root/AudioManager")
	_life_events = get_node_or_null("/root/IslandLifeEvents")
	_phys_ops_dir = get_node_or_null("/root/PhysicalOperationsDirector")
	_daily_life_dir = get_node_or_null("/root/DailyLifeDirector")
	rotation_order = EULER_ORDER_YXZ
	add_to_group("interactable_vehicles")
	add_to_group("coast_guard_sar_ship")
	_has_sprint_action = InputMap.has_action(&"sprint")

	_hydro = ShipHydrodynamics3DOF.new()
	_hydro.configure({
		"displacement_tons": 2400.0,
		"length_m": 80.0,
		"beam_m": 12.5,
		"rudder_arm_m": 37.3,
		"max_fwd_mps": MAX_FORWARD_MPS,
		"max_rev_mps": MAX_REVERSE_MPS,
		"max_rudder_rad": deg_to_rad(35.0),
		"rudder_slew_rps": deg_to_rad(16.0),
		"heel_centripetal_k": 0.151,
		"is_planing_hull": false,
	})

	global_position = BERTH_POS
	_prev_world_pos = BERTH_POS
	_yaw = BERTH_YAW
	rotation = Vector3(0.0, BERTH_YAW, 0.0)
	_is_moored_at_berth = true
	_buoyancy_blend = 0.0
	_wc_pts_buf.resize(23)

	_build_vessel_visuals_and_mooring()
	_build_port_rope_ladder()
	_build_sar_helicopter()
	_build_cameras()
	_build_weapon_and_water_systems()
	_build_bow_wake_and_spray()
	_build_weapon_audio()

	_set_interior_lights_visible(false)
	_set_moored_at_berth(true)
	_sync_lod_visibility()
	_sync_transform_and_wake(0.016)
	_sync_ocean_ship_footprint()


func _exit_tree() -> void:
	if _ocean_physics != null and _ocean_physics.has_method("unregister_ship_footprint"):
		_ocean_physics.unregister_ship_footprint("csb8002")
	_rhib_cano = null
	_sar_stage = SarMissionStage.SAR_IDLE
	_sar_rhib_launched = false
	_sar_rhib_retry_timer = 0.0
	_sar_rhib_retry_elapsed = 0.0
	_sar_victim_info.clear()
	if _binoculars_active:
		set_binoculars_view(false)
	_touch_sprint_active = false
	_is_sprinting_now = false
	if _rmb_looking:
		_rmb_looking = false
		if _game_state != null and _game_state.has_method("release_mouse_capture"):
			_game_state.call("release_mouse_capture")
	if _hud_ref != null and is_instance_valid(_hud_ref):
		if _hud_ref.has_signal("action_pressed") and _hud_ref.is_connected("action_pressed", trigger_action):
			_hud_ref.disconnect("action_pressed", trigger_action)
		if _hud_ref.has_signal("throttle_selected") and _hud_ref.is_connected("throttle_selected", set_throttle_override):
			_hud_ref.disconnect("throttle_selected", set_throttle_override)
		if _hud_ref.has_signal("rudder_changed") and _hud_ref.is_connected("rudder_changed", set_touch_rudder):
			_hud_ref.disconnect("rudder_changed", set_touch_rudder)
	if _sar_heli != null and is_instance_valid(_sar_heli):
		if _sar_heli.heli_announcement.is_connected(_on_sar_heli_announcement):
			_sar_heli.heli_announcement.disconnect(_on_sar_heli_announcement)
		if _sar_heli.rescue_completed.is_connected(_on_sar_heli_rescue_completed):
			_sar_heli.rescue_completed.disconnect(_on_sar_heli_rescue_completed)
	for gp: GPUParticles3D in [_wc_mist_l, _wc_mist_r]:
		if gp != null and is_instance_valid(gp):
			gp.emitting = false
	if _wc_mesh_l != null:
		_wc_mesh_l.clear_surfaces()
	if _wc_mesh_r != null:
		_wc_mesh_r.clear_surfaces()
	for p: AudioStreamPlayer in [_cannon_sfx_player, _water_jet_player, _engine_room_player]:
		if p != null and is_instance_valid(p):
			p.stop()
			p.stream = null
	_wav_cannon_shot = null
	_wav_water_jet = null
	_wav_engine_room = null
	_wc_mesh_l = null
	_wc_mesh_r = null
	_wc_mat = null
	if _curved_wake != null and is_instance_valid(_curved_wake):
		_curved_wake.clear_trail()
	if _bow_wave_vfx != null and is_instance_valid(_bow_wave_vfx):
		_bow_wave_vfx.reset_vfx()
	if _prop_wash_mi != null and is_instance_valid(_prop_wash_mi):
		_prop_wash_mi.visible = false
		_prop_wash_mi.material_override = null
		_prop_wash_mi.mesh = null
	if _prop_wash_mesh != null:
		_prop_wash_mesh.clear_surfaces()
	if _prop_wash_mat != null:
		_prop_wash_mat.set_shader_parameter(PARAM_PW_FOAM_TEX, null)
		_prop_wash_mat.shader = null
	_curved_wake = null
	_bow_wave_vfx = null
	_prop_wash_mi = null
	_prop_wash_mesh = null
	_prop_wash_mat = null
	_prop_wash_shader = null
	if _flag_mi != null and is_instance_valid(_flag_mi):
		_flag_mi.material_override = null
	if _flag_mat != null:
		_flag_mat.set_shader_parameter(PARAM_FLAG_TEX, null)
		_flag_mat.shader = null
	_flag_mi = null
	_flag_mat = null
	_hydro = null
	_radars.clear()
	_propellers.clear()
	_rudders.clear()
	_interior_lights.clear()
	_crew_rigs.clear()
	_walk_zones.clear()
	_stairs.clear()
	_walk_blockers.clear()
	_interact_points.clear()
	_ap_route.clear()
	_wc_pts_buf.clear()
	_shell76_pool.clear()
	_splash76_pool.clear()
	_tracer_pool.clear()
	_splash_pool.clear()
	_model_root = null
	_bridge_interior_mi = null
	_cached_psv = null
	_bridge_controls_group = null
	_lower_interior_group = null
	_deck_crew_group = null
	_underwater_drive_group = null
	_berth_mooring_root = null
	_sar_heli = null
	_standalone_heli_rescue_seq = 0
	_game_state = null
	_ocean_physics = null
	_audio_mgr = null
	_life_events = null
	_hud_ref = null
	_player_ref = null
	_cached_missile_sim = null
	_cached_exercise_dir = null
	_phys_ops_dir = null
	_daily_life_dir = null
	_ap_deter_wc_auto = false


# ==============================================================================
# VESSEL ASSEMBLY (DYNAMIC WORKER 1 LOADER + CLEAN FALLBACK)
# ==============================================================================
func _build_vessel_visuals_and_mooring() -> void:
	_init_default_walk_layout()

	var builder_script: Resource = null
	if ResourceLoader.exists(BUILDER_SCRIPT_PATH):
		builder_script = load(BUILDER_SCRIPT_PATH)

	if builder_script != null and builder_script.has_method("build_vessel"):
		var built_v: Variant = builder_script.call("build_vessel", self)
		if built_v is Dictionary:
			_bind_builder_refs(built_v as Dictionary)
	else:
		_build_fallback_vessel()

	if builder_script != null and builder_script.has_method("build_berth_mooring_and_gangway"):
		var pier_y: float = float(_ocean_physics.get("ISLAND_PIER_Y")) if _ocean_physics != null else 2.85
		var rig_v: Variant = builder_script.call(
			"build_berth_mooring_and_gangway",
			self,
			BERTH_POS,
			226.0,
			pier_y
		)
		if rig_v is Node3D:
			_berth_mooring_root = rig_v as Node3D
			var orig_pos := _berth_mooring_root.position
			var orig_rot := _berth_mooring_root.rotation
			_berth_mooring_root.top_level = true
			_berth_mooring_root.global_position = orig_pos
			_berth_mooring_root.global_rotation = orig_rot
	else:
		_build_fallback_mooring_rig()

	var spawn_v: Variant = _interact_points.get("walk_spawn", Vector3(0.0, 11.40, -5.0))
	if spawn_v is Vector3:
		_onboard_local_pos = spawn_v as Vector3


func _init_default_walk_layout() -> void:
	_helideck_pad_local = Vector3(0.0, 4.65, 29.5)
	_interact_points = {
		"helm": Vector3(0.0, 11.40, -6.55),
		"chart_table": Vector3(-2.35, 11.40, -3.85),
		"bridge_heli_ops": Vector3(0.85, 11.40, -3.05),
		"heli_ops": Vector3(-1.55, 5.20, 3.60),
		"gangway_deck": Vector3(5.20, 4.65, -0.50),
		"port_rope_ladder": Vector3(-5.25, 4.65, -0.50),
		"port_davit_panel": Vector3(-4.60, 4.65, 5.10),
		"cic_gun_76mm": Vector3(-2.55, 5.20, -3.35),
		"cic_gun_23mm": Vector3(-0.15, 5.20, -3.35),
		"cic_water_cannon": Vector3(2.35, 5.20, 3.35),
		"bridge_cam": Vector3(1.05, 13.36, -5.35),
		"walk_spawn": Vector3(0.0, 11.40, -5.00),
	}
	_walk_zones = [
		{"id": "bridge_main_port", "min_x": -4.05, "max_x": 1.70, "min_z": -6.85, "max_z": -2.05, "floor_y": 11.40},
		{"id": "bridge_main_fwd", "min_x": 1.65, "max_x": 4.05, "min_z": -6.85, "max_z": -5.50, "floor_y": 11.40},
		{"id": "bridge_main_stbd", "min_x": 3.30, "max_x": 4.05, "min_z": -5.55, "max_z": -2.05, "floor_y": 11.40},
		{"id": "bridge_wing_l", "min_x": -6.15, "max_x": -4.45, "min_z": -7.15, "max_z": -3.75, "floor_y": 11.40},
		{"id": "bridge_wing_r", "min_x": 4.45, "max_x": 6.15, "min_z": -7.15, "max_z": -3.75, "floor_y": 11.40},
		{"id": "bridge_door_port", "min_x": -4.55, "max_x": -3.95, "min_z": -6.25, "max_z": -4.55, "floor_y": 11.40},
		{"id": "bridge_door_stbd", "min_x": 3.95, "max_x": 4.55, "min_z": -6.25, "max_z": -4.55, "floor_y": 11.40},
		{"id": "deck2_landing", "min_x": 1.75, "max_x": 4.15, "min_z": -3.40, "max_z": -2.15, "floor_y": 8.40},
		{"id": "cic", "min_x": -4.12, "max_x": 4.12, "min_z": -4.90, "max_z": 5.92, "floor_y": 5.20},
		{"id": "port_cic_door", "min_x": -4.60, "max_x": -4.05, "min_z": 2.15, "max_z": 3.65, "floor_y": 4.92},
		{"id": "stbd_cic_door", "min_x": 4.05, "max_x": 4.60, "min_z": 2.15, "max_z": 3.65, "floor_y": 4.92},
		{"id": "door_cic_corridor", "min_x": -1.02, "max_x": 1.02, "min_z": 5.82, "max_z": 6.25, "floor_y": 5.20},
		{"id": "center_corridor", "min_x": -0.96, "max_x": 0.96, "min_z": 6.15, "max_z": 16.05, "floor_y": 5.20},
		{"id": "door_rest_room", "min_x": -1.20, "max_x": -0.88, "min_z": 9.55, "max_z": 11.15, "floor_y": 5.20},
		{"id": "rest_room", "min_x": -4.10, "max_x": -1.12, "min_z": 6.22, "max_z": 15.95, "floor_y": 5.20},
		{"id": "door_mess_room", "min_x": 0.88, "max_x": 1.20, "min_z": 9.55, "max_z": 11.15, "floor_y": 5.20},
		{"id": "mess_room", "min_x": 1.12, "max_x": 4.10, "min_z": 6.22, "max_z": 15.95, "floor_y": 5.20},
		{"id": "logistics_room", "min_x": -4.65, "max_x": 4.65, "min_z": -8.85, "max_z": 3.48, "floor_y": 1.90},
		{"id": "door_logistics_engine", "min_x": -0.92, "max_x": 0.92, "min_z": 3.35, "max_z": 3.85, "floor_y": 1.90},
		{"id": "engine_room", "min_x": -4.65, "max_x": 4.65, "min_z": 3.78, "max_z": 16.65, "floor_y": 1.90},
		{"id": "bow_foredeck_mid", "min_z": -32.70, "max_z": -21.40, "x_half_z_min": 3.65, "x_half_z_max": 5.68, "y_z_min": 6.16, "y_z_max": 5.55},
		{"id": "port_walkway_mid", "min_x": -5.98, "max_x": -4.50, "min_z": -21.80, "max_z": 19.30, "y_z_min": 5.57, "y_z_max": 4.65},
		{"id": "stbd_walkway_mid", "min_x": 4.50, "max_x": 5.98, "min_z": -21.80, "max_z": 19.30, "y_z_min": 5.57, "y_z_max": 4.65},
		{"id": "helideck", "min_x": -5.65, "max_x": 5.65, "min_z": 18.85, "max_z": 37.80, "floor_y": 4.60},
	]
	_stairs = [
		{"id": "stairs_cic_lower", "min_x": -3.80, "max_x": -2.20, "z_a": -2.20, "y_a": 5.20, "z_b": 1.45, "y_b": 1.90},
		{"id": "bridge_to_cic", "min_x": 1.85, "max_x": 3.65, "z_a": -2.25, "y_a": 8.40, "z_b": 1.50, "y_b": 5.20},
		{"id": "deck2_to_bridge", "min_x": 1.82, "max_x": 3.18, "z_a": -3.20, "y_a": 8.40, "z_b": -5.55, "y_b": 11.40},
		{"id": "lounge_to_helideck", "min_x": -0.96, "max_x": 0.96, "z_a": 16.00, "y_a": 5.20, "z_b": 19.05, "y_b": 4.60},
	]


func _bind_builder_refs(refs: Dictionary) -> void:
	_model_root = refs.get("model_root") as Node3D
	if _model_root != null:
		_flag_mi = _model_root.get_node_or_null("CSB_MastVietnamFlag") as MeshInstance3D
		if _flag_mi != null:
			_flag_mat = WorldBuilderUtils.make_vehicle_flag_mat()
			if _flag_mat != null:
				_flag_mi.material_override = _flag_mat
				_update_vehicle_flag_wind()
	_bridge_interior_mi = refs.get("bridge_interior_mi") as MeshInstance3D
	_bridge_controls_group = refs.get("bridge_controls_group") as Node3D
	_lower_interior_group = refs.get("lower_interior_group") as Node3D
	_deck_crew_group = refs.get("deck_crew_group") as Node3D
	_underwater_drive_group = refs.get("underwater_drive_group") as Node3D
	_turret_76mm_root = refs.get("turret_76mm") as Node3D
	_turret_76mm_yaw = refs.get("turret_76mm_yaw") as Node3D
	_turret_76mm_pitch = refs.get("turret_76mm_pitch") as Node3D
	_turret_76mm_barrel = refs.get("turret_76mm_barrel") as Node3D
	_turret_76mm_muzzle = refs.get("turret_76mm_muzzle") as Node3D
	_turret_left_yaw = refs.get("turret_left_yaw") as Node3D
	_turret_left_pitch = refs.get("turret_left_pitch") as Node3D
	_turret_left_muzzle = refs.get("turret_left_muzzle") as Node3D
	_turret_right_yaw = refs.get("turret_right_yaw") as Node3D
	_turret_right_pitch = refs.get("turret_right_pitch") as Node3D
	_turret_right_muzzle = refs.get("turret_right_muzzle") as Node3D
	_port_davit_arm_fwd = refs.get("port_davit_arm_fwd") as Node3D
	_port_davit_arm_aft = refs.get("port_davit_arm_aft") as Node3D
	_port_davit_cable_fwd = refs.get("port_davit_cable_fwd") as Node3D
	_port_davit_cable_aft = refs.get("port_davit_cable_aft") as Node3D
	_port_davit_control_box = refs.get("port_davit_control_box") as Node3D

	_wc_left_yaw = refs.get("water_cannon_left_yaw") as Node3D
	_wc_left_pitch = refs.get("water_cannon_left_pitch") as Node3D
	_wc_left_nozzle = refs.get("water_cannon_left_nozzle") as Node3D
	_wc_right_yaw = refs.get("water_cannon_right_yaw") as Node3D
	_wc_right_pitch = refs.get("water_cannon_right_pitch") as Node3D
	_wc_right_nozzle = refs.get("water_cannon_right_nozzle") as Node3D

	_helm_wheel = refs.get("helm_wheel") as Node3D
	_eot_lever_l = refs.get("eot_lever_l") as Node3D
	_eot_lever_r = refs.get("eot_lever_r") as Node3D
	var pad_v: Variant = refs.get("helideck_pad_local")
	if pad_v is Vector3:
		_helideck_pad_local = pad_v as Vector3

	_radars.clear()
	var rad_v: Variant = refs.get("radars")
	if rad_v is Array:
		for r in (rad_v as Array):
			if r is Node3D:
				_radars.append(r as Node3D)

	_propellers.clear()
	var prop_v: Variant = refs.get("propellers")
	if prop_v is Array:
		for p in (prop_v as Array):
			if p is Node3D:
				_propellers.append(p as Node3D)

	_rudders.clear()
	var rud_v: Variant = refs.get("rudders")
	if rud_v is Array:
		for r in (rud_v as Array):
			if r is Node3D:
				_rudders.append(r as Node3D)

	_interior_lights.clear()
	var lgt_v: Variant = refs.get("interior_lights")
	if lgt_v is Array:
		for l in (lgt_v as Array):
			if l is OmniLight3D:
				var ol := l as OmniLight3D
				ol.visible = false
				_interior_lights.append(ol)

	_crew_rigs.clear()
	var cr_v: Variant = refs.get("crew_rigs")
	if cr_v is Array:
		for entry in (cr_v as Array):
			if entry is Dictionary:
				_crew_rigs.append(entry as Dictionary)

	var wz_v: Variant = refs.get("walk_zones")
	if wz_v is Array and not (wz_v as Array).is_empty():
		_walk_zones.clear()
		for z in (wz_v as Array):
			if z is Dictionary:
				_walk_zones.append(z as Dictionary)

	var st_v: Variant = refs.get("stairs")
	if st_v is Array:
		_stairs.clear()
		for s in (st_v as Array):
			if s is Dictionary:
				_stairs.append(s as Dictionary)

	var wb_v: Variant = refs.get("walk_blockers")
	if wb_v is Array:
		_walk_blockers.clear()
		for b in (wb_v as Array):
			if b is Dictionary:
				_walk_blockers.append(b as Dictionary)

	var ip_v: Variant = refs.get("interact_points")
	if ip_v is Dictionary and not (ip_v as Dictionary).is_empty():
		for k in (ip_v as Dictionary).keys():
			_interact_points[k] = (ip_v as Dictionary)[k]


func _build_fallback_vessel() -> void:
	## Clean standalone Coast Guard fallback geometry used ONLY if csb8002_model_builder.gd is absent!
	_model_root = Node3D.new()
	_model_root.name = "CSB8002FallbackModel"
	add_child(_model_root)

	var m_white := WorldBuilderUtils.get_mat("white_paint")
	var m_navy := WorldBuilderUtils.get_mat("navy_steel")
	var m_orange := WorldBuilderUtils.get_mat("container_orange")
	var m_dark := WorldBuilderUtils.get_mat("concrete_dark")
	var m_red := WorldBuilderUtils.get_mat("red_crimson")

	# Hull + Deck + Superstructure + Bridge + Aft Helideck (cast_shadow = OFF, 0 dynamic lights)
	WorldBuilderUtils.add_box(_model_root, Vector3(0.0, 0.8, 0.0), Vector3(12.2, 6.2, 78.0), m_white, false, false)
	WorldBuilderUtils.add_box(_model_root, Vector3(0.0, -2.0, 0.0), Vector3(11.6, 2.4, 76.0), m_red, false, false)
	WorldBuilderUtils.add_box(_model_root, Vector3(0.0, 6.6, 3.0), Vector3(9.4, 3.6, 24.0), m_white, false, false)
	WorldBuilderUtils.add_box(_model_root, Vector3(0.0, 12.8, -5.5), Vector3(9.2, 2.8, 7.2), m_white, false, false)
	WorldBuilderUtils.add_box(_model_root, Vector3(0.0, 4.5, 29.5), Vector3(11.8, 0.25, 18.0), m_dark, false, false)

	# Bow 76mm Naval Gun Fallback Pivot
	_turret_76mm_root = Node3D.new()
	_turret_76mm_root.name = "Turret76mm"
	_turret_76mm_root.position = Vector3(0.0, 5.88, -26.20)
	_model_root.add_child(_turret_76mm_root)
	_turret_76mm_yaw = Node3D.new()
	_turret_76mm_yaw.name = "Turret76mmYaw"
	_turret_76mm_root.add_child(_turret_76mm_yaw)
	WorldBuilderUtils.add_box(_turret_76mm_yaw, Vector3(0.0, 0.95, 0.0), Vector3(2.8, 1.9, 3.4), m_white, false, false)
	_turret_76mm_pitch = Node3D.new()
	_turret_76mm_pitch.name = "Turret76mmPitch"
	_turret_76mm_pitch.position = Vector3(0.0, 1.08, -1.25)
	_turret_76mm_yaw.add_child(_turret_76mm_pitch)
	_turret_76mm_barrel = Node3D.new()
	_turret_76mm_barrel.name = "Turret76mmBarrel"
	_turret_76mm_pitch.add_child(_turret_76mm_barrel)
	WorldBuilderUtils.add_box(_turret_76mm_barrel, Vector3(0.0, 0.0, -1.9), Vector3(0.22, 0.22, 3.8), m_navy, false, false)
	_turret_76mm_muzzle = Node3D.new()
	_turret_76mm_muzzle.name = "Turret76mmMuzzle"
	_turret_76mm_muzzle.position = Vector3(0.0, 0.0, -3.88)
	_turret_76mm_barrel.add_child(_turret_76mm_muzzle)

	# Twin 23mm Turret Pivots
	for side_idx: int in [0, 1]:
		var sx: float = -3.1 if side_idx == 0 else 3.1
		var yaw_n := Node3D.new()
		yaw_n.name = "TurretLeftYaw" if side_idx == 0 else "TurretRightYaw"
		yaw_n.position = Vector3(sx, 6.2, -15.5)
		_model_root.add_child(yaw_n)
		WorldBuilderUtils.add_cylinder(yaw_n, Vector3(0.0, 0.35, 0.0), 0.62, 0.72, 0.70, m_navy, false, false, 10)
		var pitch_n := Node3D.new()
		pitch_n.name = "Pitch"
		pitch_n.position = Vector3(0.0, 0.72, 0.0)
		yaw_n.add_child(pitch_n)
		WorldBuilderUtils.add_box(pitch_n, Vector3(0.0, 0.0, -1.1), Vector3(0.24, 0.16, 2.2), m_navy, false, false)
		var muz := Node3D.new()
		muz.name = "Muzzle"
		muz.position = Vector3(0.0, 0.0, -2.25)
		pitch_n.add_child(muz)
		if side_idx == 0:
			_turret_left_yaw = yaw_n; _turret_left_pitch = pitch_n; _turret_left_muzzle = muz
		else:
			_turret_right_yaw = yaw_n; _turret_right_pitch = pitch_n; _turret_right_muzzle = muz

	# Twin Bridge-Roof Fire Water Cannons
	for side_idx: int in [0, 1]:
		var sx: float = -2.8 if side_idx == 0 else 2.8
		var yaw_n := Node3D.new()
		yaw_n.name = "WaterCannonLeftYaw" if side_idx == 0 else "WaterCannonRightYaw"
		yaw_n.position = Vector3(sx, 14.4, -7.6)
		_model_root.add_child(yaw_n)
		WorldBuilderUtils.add_cylinder(yaw_n, Vector3(0.0, 0.3, 0.0), 0.18, 0.24, 0.6, m_orange, false, false, 8)
		var pitch_n := Node3D.new()
		pitch_n.name = "Pitch"
		pitch_n.position = Vector3(0.0, 0.58, 0.0)
		yaw_n.add_child(pitch_n)
		WorldBuilderUtils.add_box(pitch_n, Vector3(0.0, 0.0, -0.55), Vector3(0.16, 0.16, 1.15), m_orange, false, false)
		var noz := Node3D.new()
		noz.name = "Nozzle"
		noz.position = Vector3(0.0, 0.0, -1.18)
		pitch_n.add_child(noz)
		if side_idx == 0:
			_wc_left_yaw = yaw_n; _wc_left_pitch = pitch_n; _wc_left_nozzle = noz
		else:
			_wc_right_yaw = yaw_n; _wc_right_pitch = pitch_n; _wc_right_nozzle = noz

	# Mast Radar
	var radar := Node3D.new()
	radar.name = "MainRadar"
	radar.position = Vector3(0.0, 19.5, -5.2)
	_model_root.add_child(radar)
	WorldBuilderUtils.add_box(radar, Vector3.ZERO, Vector3(2.8, 0.2, 0.3), m_white, false, false)
	_radars.append(radar)


func _build_fallback_mooring_rig() -> void:
	_berth_mooring_root = Node3D.new()
	_berth_mooring_root.name = "CSB8002MooringRig"
	add_child(_berth_mooring_root)
	_berth_mooring_root.top_level = true
	_berth_mooring_root.global_position = Vector3.ZERO
	_berth_mooring_root.global_rotation = Vector3.ZERO
	var m_white := WorldBuilderUtils.get_mat("white_paint")
	var m_conc := WorldBuilderUtils.get_mat("concrete_dark")
	WorldBuilderUtils.add_box(_berth_mooring_root, Vector3(228.2, 3.72, 58.0), Vector3(4.8, 0.18, 2.0), m_conc, true, false)
	WorldBuilderUtils.add_box(_berth_mooring_root, Vector3(228.2, 4.25, 57.05), Vector3(4.8, 0.10, 0.10), m_white, false, false)
	WorldBuilderUtils.add_box(_berth_mooring_root, Vector3(228.2, 4.25, 58.95), Vector3(4.8, 0.10, 0.10), m_white, false, false)


func _build_port_rope_ladder() -> void:
	# Port Side Pilot/Boarding Rope Ladder (+1 DC ONLY when deployed, 0 DC when stowed!)
	# Located at open port gunwale x = -6.32, z = -0.50, hanging Y = 4.65m -> -0.45m (16 wooden rungs + 2 side ropes)
	var parent_n: Node3D = _model_root if (_model_root != null and is_instance_valid(_model_root)) else self
	var mi := MeshInstance3D.new()
	mi.name = "PortRopeLadderMesh"
	mi.mesh = _get_or_build_rope_ladder_mesh()
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	mi.visibility_range_end = 240.0
	mi.visible = _rope_ladder_deployed
	parent_n.add_child(mi)
	_port_rope_ladder_mesh = mi


static func _get_or_build_rope_ladder_mesh() -> ArrayMesh:
	if _cached_rope_ladder_mesh != null:
		return _cached_rope_ladder_mesh

	if _cached_rope_ladder_mat == null:
		var mat := StandardMaterial3D.new()
		mat.vertex_color_use_as_albedo = true
		mat.albedo_color = Color.WHITE
		mat.roughness = 0.84
		mat.metallic = 0.02
		mat.metallic_specular = 0.16
		_cached_rope_ladder_mat = mat

	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)

	var c_rope := Color(0.68, 0.60, 0.44)
	var c_rung := Color(0.48, 0.33, 0.19)
	var c_knot := Color(0.56, 0.48, 0.34)
	var lx: float = -6.32
	var lz: float = -0.50
	var half_w: float = 0.24

	# 2 Vertical side ropes hanging Y = 4.68m -> -0.45m + inboard gunwale lashings to x = -6.04
	for dz: float in [-half_w, half_w]:
		var rz: float = lz + dz
		_rl_add_box(st, Vector3(lx, 2.115, rz), Vector3(0.044, 5.13, 0.044), c_rope)
		_rl_add_box(st, Vector3(-6.18, 4.69, rz), Vector3(0.32, 0.045, 0.045), c_rope)
		_rl_add_box(st, Vector3(-6.04, 4.65, rz), Vector3(0.08, 0.08, 0.08), c_knot)

	# 16 Hardwood rungs evenly spaced from Y = 4.44m down to Y = -0.36m (5.10m ladder span)
	const RUNG_COUNT: int = 16
	for i: int in range(RUNG_COUNT):
		var u: float = float(i) / float(RUNG_COUNT - 1)
		var ry: float = lerpf(4.44, -0.36, u)
		_rl_add_box(st, Vector3(lx, ry, lz), Vector3(0.082, 0.036, 0.56), c_rung)
		_rl_add_box(st, Vector3(lx, ry, lz - half_w), Vector3(0.064, 0.056, 0.062), c_knot)
		_rl_add_box(st, Vector3(lx, ry, lz + half_w), Vector3(0.064, 0.056, 0.062), c_knot)

	var m: ArrayMesh = st.commit()
	m.surface_set_material(0, _cached_rope_ladder_mat)
	_cached_rope_ladder_mesh = m
	return m


static func _rl_add_quad(st: SurfaceTool, p0: Vector3, p1: Vector3, p2: Vector3, p3: Vector3, col: Color) -> void:
	var n: Vector3 = (p2 - p0).cross(p1 - p0).normalized()
	if n.length_squared() < 0.0001:
		n = Vector3.UP
	st.set_color(col); st.set_normal(n); st.add_vertex(p0)
	st.set_color(col); st.set_normal(n); st.add_vertex(p1)
	st.set_color(col); st.set_normal(n); st.add_vertex(p2)
	st.set_color(col); st.set_normal(n); st.add_vertex(p0)
	st.set_color(col); st.set_normal(n); st.add_vertex(p2)
	st.set_color(col); st.set_normal(n); st.add_vertex(p3)


static func _rl_add_box(st: SurfaceTool, center: Vector3, size: Vector3, col: Color) -> void:
	var hx: float = size.x * 0.5
	var hy: float = size.y * 0.5
	var hz: float = size.z * 0.5
	var v: Array[Vector3] = [
		center + Vector3(-hx, -hy,  hz),
		center + Vector3(-hx,  hy,  hz),
		center + Vector3( hx,  hy,  hz),
		center + Vector3( hx, -hy,  hz),
		center + Vector3(-hx, -hy, -hz),
		center + Vector3(-hx,  hy, -hz),
		center + Vector3( hx,  hy, -hz),
		center + Vector3( hx, -hy, -hz),
	]
	_rl_add_quad(st, v[0], v[1], v[2], v[3], col)
	_rl_add_quad(st, v[7], v[6], v[5], v[4], col)
	_rl_add_quad(st, v[3], v[2], v[6], v[7], col)
	_rl_add_quad(st, v[4], v[5], v[1], v[0], col)
	_rl_add_quad(st, v[1], v[5], v[6], v[2], col)
	_rl_add_quad(st, v[4], v[0], v[3], v[7], col)


func _build_sar_helicopter() -> void:
	_sar_heli = CSBSarHeli.new()
	_sar_heli.name = "CSBSarHeli"
	add_child(_sar_heli)
	_sar_heli.setup(self, _helideck_pad_local)
	if not _sar_heli.heli_announcement.is_connected(_on_sar_heli_announcement):
		_sar_heli.heli_announcement.connect(_on_sar_heli_announcement)
	if not _sar_heli.rescue_completed.is_connected(_on_sar_heli_rescue_completed):
		_sar_heli.rescue_completed.connect(_on_sar_heli_rescue_completed)


func _on_sar_heli_announcement(msg: String) -> void:
	vessel_announcement.emit(msg)


func _on_sar_heli_rescue_completed(_msg: String) -> void:
	if _game_state != null:
		if _game_state.has_method("add_prestige"):
			_game_state.call("add_prestige", 3.0)
		if _game_state.has_method("add_morale"):
			_game_state.call("add_morale", 4.0)


func _build_cameras() -> void:
	# 1. Exterior Chase Camera Pivot (horizon-level world orientation updated in _update_cameras)
	_chase_pivot = Node3D.new()
	_chase_pivot.name = "CSBChasePivot"
	_chase_pivot.top_level = true
	add_child(_chase_pivot)

	_chase_cam = Camera3D.new()
	_chase_cam.name = "CSBChaseCamera"
	_chase_cam.fov = 64.0
	_chase_cam.near = 0.25
	_chase_cam.far = 11000.0
	_chase_cam.current = false
	_chase_pivot.add_child(_chase_cam)

	# 2. Panoramic 360° Bridge Helm Camera (child of self so it moves seamlessly with ship)
	_bridge_pivot = Node3D.new()
	_bridge_pivot.name = "CSBBridgeCamPivot"
	var bpos: Vector3 = _interact_points.get("bridge_cam", Vector3(1.05, 13.36, -5.35))
	_bridge_pivot.position = bpos
	add_child(_bridge_pivot)

	_bridge_cam = Camera3D.new()
	_bridge_cam.name = "CSBBridgeCamera"
	_bridge_cam.fov = 72.0
	_bridge_cam.near = 0.10
	_bridge_cam.far = 11000.0
	_bridge_cam.current = false
	_bridge_pivot.add_child(_bridge_cam)

	# 3. Seamless Onboard Walk Camera (child of self in exact local ship space -> ZERO drift!)
	_walk_cam_pivot = Node3D.new()
	_walk_cam_pivot.name = "CSBOnboardWalkPivot"
	_walk_cam_pivot.position = _onboard_local_pos + Vector3(0.0, 1.62, 0.0)
	add_child(_walk_cam_pivot)

	_walk_cam = Camera3D.new()
	_walk_cam.name = "CSBOnboardWalkCamera"
	_walk_cam.fov = 72.0
	_walk_cam.near = 0.08
	_walk_cam.far = WALK_CAM_FAR_NORMAL
	_walk_cam.current = false
	_walk_cam_pivot.add_child(_walk_cam)

	# 4. CIC Bow 76mm Naval Gun EO/FCS Camera (starboard optronic offset clears bow jackstaff pole off reticle!)
	_cic_76mm_cam_pivot = Node3D.new()
	_cic_76mm_cam_pivot.name = "CSBCIC76mmCamPivot"
	_cic_76mm_cam_pivot.position = Vector3(0.0, 8.85, -26.20)
	add_child(_cic_76mm_cam_pivot)

	_cic_76mm_cam = Camera3D.new()
	_cic_76mm_cam.name = "CSBCIC76mmCamera"
	_cic_76mm_cam.position = Vector3(1.42, 0.90, 1.65)
	_cic_76mm_cam.fov = 52.0
	_cic_76mm_cam.near = 0.20
	_cic_76mm_cam.far = 11000.0
	_cic_76mm_cam.current = false
	_cic_76mm_cam_pivot.add_child(_cic_76mm_cam)

	# 5. CIC Twin 23mm Autocannon Gunnery Camera (panoramic view forward of bridge overlooking both 23mm turrets)
	_cic_23mm_cam_pivot = Node3D.new()
	_cic_23mm_cam_pivot.name = "CSBCIC23mmCamPivot"
	_cic_23mm_cam_pivot.position = Vector3(0.0, 10.60, -10.80)
	add_child(_cic_23mm_cam_pivot)

	_cic_23mm_cam = Camera3D.new()
	_cic_23mm_cam.name = "CSBCIC23mmCamera"
	_cic_23mm_cam.fov = 58.0
	_cic_23mm_cam.near = 0.20
	_cic_23mm_cam.far = 11000.0
	_cic_23mm_cam.current = false
	_cic_23mm_cam_pivot.add_child(_cic_23mm_cam)

	# 6. CIC Elevated Bridge-Roof Water Cannon Observation Camera (high & inboard clear of rising water jet & mast!)
	_cic_wc_cam_pivot = Node3D.new()
	_cic_wc_cam_pivot.name = "CSBCICWaterCannonCamPivot"
	_cic_wc_cam_pivot.position = Vector3(0.0, 17.85, -8.85)
	add_child(_cic_wc_cam_pivot)

	_cic_wc_cam = Camera3D.new()
	_cic_wc_cam.name = "CSBCICWaterCannonCamera"
	_cic_wc_cam.fov = 66.0
	_cic_wc_cam.near = 0.20
	_cic_wc_cam.far = 11000.0
	_cic_wc_cam.current = false
	_cic_wc_cam_pivot.add_child(_cic_wc_cam)


func _build_weapon_and_water_systems() -> void:
	# 1. Twin 23mm Muzzle Flash Cones (0.09s unshaded additive cone, render_priority=3 above ocean, 0 dynamic lights!)
	var flash_mat := StandardMaterial3D.new()
	flash_mat.albedo_color = Color(1.0, 0.86, 0.36, 0.96)
	flash_mat.emission_enabled = true
	flash_mat.emission = Color(1.0, 0.74, 0.20)
	flash_mat.emission_energy_multiplier = 4.6
	flash_mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	flash_mat.blend_mode = BaseMaterial3D.BLEND_MODE_ADD
	flash_mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	flash_mat.cull_mode = BaseMaterial3D.CULL_DISABLED
	flash_mat.render_priority = 3

	var flash_cone := CylinderMesh.new()
	flash_cone.top_radius = 0.06
	flash_cone.bottom_radius = 0.44
	flash_cone.height = 1.65
	flash_cone.radial_segments = 10
	flash_cone.material = flash_mat

	if _turret_left_muzzle != null:
		_flash_left_pivot = Node3D.new()
		_flash_left_pivot.name = "FlashRollPivotL"
		_flash_left_pivot.position = Vector3(0.0, 0.0, -0.82)
		_turret_left_muzzle.add_child(_flash_left_pivot)
		_flash_left_mesh = MeshInstance3D.new()
		_flash_left_mesh.name = "MuzzleFlashL"
		_flash_left_mesh.mesh = flash_cone
		_flash_left_mesh.rotation = Vector3(-PI * 0.5, 0.0, 0.0)
		_flash_left_mesh.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		_flash_left_mesh.visible = false
		_flash_left_pivot.add_child(_flash_left_mesh)

	if _turret_right_muzzle != null:
		_flash_right_pivot = Node3D.new()
		_flash_right_pivot.name = "FlashRollPivotR"
		_flash_right_pivot.position = Vector3(0.0, 0.0, -0.82)
		_turret_right_muzzle.add_child(_flash_right_pivot)
		_flash_right_mesh = MeshInstance3D.new()
		_flash_right_mesh.name = "MuzzleFlashR"
		_flash_right_mesh.mesh = flash_cone
		_flash_right_mesh.rotation = Vector3(-PI * 0.5, 0.0, 0.0)
		_flash_right_mesh.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		_flash_right_mesh.visible = false
		_flash_right_pivot.add_child(_flash_right_mesh)

	# 2. Pre-allocated TracerPool (24 bold emissive golden 23mm tracer bolts, unshaded, zero runtime alloc!)
	var tracer_mat := StandardMaterial3D.new()
	tracer_mat.albedo_color = Color(1.0, 0.90, 0.38)
	tracer_mat.emission_enabled = true
	tracer_mat.emission = Color(1.0, 0.84, 0.24)
	tracer_mat.emission_energy_multiplier = 2.8
	tracer_mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	tracer_mat.roughness = 0.20
	tracer_mat.cull_mode = BaseMaterial3D.CULL_DISABLED
	var tracer_mesh := BoxMesh.new()
	tracer_mesh.size = Vector3(0.22, 0.22, 4.2)
	tracer_mesh.material = tracer_mat

	for i in range(24):
		var mi := MeshInstance3D.new()
		mi.name = "Tracer23mm_%d" % i
		mi.mesh = tracer_mesh
		mi.top_level = true
		mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		mi.visible = false
		add_child(mi)
		_tracer_pool.append({
			"node": mi,
			"active": false,
			"age": 0.0,
			"pos": Vector3.ZERO,
			"vel": Vector3.ZERO,
		})

	# 3. Pre-allocated SplashPool (12 rising white ocean water plumes on tracer sea impact, render_priority=2 above ocean!)
	var plume_cyl := CylinderMesh.new()
	plume_cyl.top_radius = 0.32
	plume_cyl.bottom_radius = 1.15
	plume_cyl.height = 1.0
	plume_cyl.radial_segments = 10
	var ring_cyl := CylinderMesh.new()
	ring_cyl.top_radius = 1.85
	ring_cyl.bottom_radius = 2.35
	ring_cyl.height = 0.30
	ring_cyl.radial_segments = 12

	for i in range(12):
		var sroot := Node3D.new()
		sroot.name = "OceanSplash_%d" % i
		sroot.top_level = true
		sroot.visible = false
		add_child(sroot)

		var smat := StandardMaterial3D.new()
		smat.albedo_color = Color(0.96, 0.99, 1.0, 0.92)
		smat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
		smat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
		smat.depth_draw_mode = BaseMaterial3D.DEPTH_DRAW_DISABLED
		smat.cull_mode = BaseMaterial3D.CULL_DISABLED
		smat.render_priority = 2

		var col_mi := MeshInstance3D.new()
		col_mi.mesh = plume_cyl
		col_mi.material_override = smat
		col_mi.position = Vector3(0.0, 0.5, 0.0)
		col_mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		sroot.add_child(col_mi)

		var ring_mi := MeshInstance3D.new()
		ring_mi.mesh = ring_cyl
		ring_mi.material_override = smat
		ring_mi.position = Vector3(0.0, 0.14, 0.0)
		ring_mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		sroot.add_child(ring_mi)

		_splash_pool.append({
			"node": sroot,
			"col_mi": col_mi,
			"ring_mi": ring_mi,
			"mat": smat,
			"active": false,
			"age": 0.0,
			"base_pos": Vector3.ZERO,
		})

	# 4. Twin High-Pressure Water Cannons (2 reusable ImmediateMesh parabolic ribbons, render_priority=2 above ocean!)
	_wc_mat = StandardMaterial3D.new()
	_wc_mat.albedo_color = Color(0.96, 0.99, 1.0, 0.94)
	_wc_mat.vertex_color_use_as_albedo = true
	_wc_mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	_wc_mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	_wc_mat.depth_draw_mode = BaseMaterial3D.DEPTH_DRAW_DISABLED
	_wc_mat.cull_mode = BaseMaterial3D.CULL_DISABLED
	_wc_mat.render_priority = 2

	_wc_mesh_l = ImmediateMesh.new()
	_wc_mi_l = MeshInstance3D.new()
	_wc_mi_l.name = "WaterCannonArcL"
	_wc_mi_l.mesh = _wc_mesh_l
	_wc_mi_l.material_override = _wc_mat
	_wc_mi_l.top_level = true
	_wc_mi_l.extra_cull_margin = 120.0
	_wc_mi_l.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	_wc_mi_l.visible = false
	add_child(_wc_mi_l)

	_wc_mesh_r = ImmediateMesh.new()
	_wc_mi_r = MeshInstance3D.new()
	_wc_mi_r.name = "WaterCannonArcR"
	_wc_mi_r.mesh = _wc_mesh_r
	_wc_mi_r.material_override = _wc_mat
	_wc_mi_r.top_level = true
	_wc_mi_r.extra_cull_margin = 120.0
	_wc_mi_r.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	_wc_mi_r.visible = false
	add_child(_wc_mi_r)

	_wc_mist_l = _create_water_impact_mist("WaterCannonMistL")
	_wc_mist_r = _create_water_impact_mist("WaterCannonMistR")

	# 5. Bow 76mm Naval Gun Unshaded Muzzle Flash + 6-Shell Ballistic Pool + 4x 14m Explosive Splash Pool (0 dynamic lights!)
	if _turret_76mm_muzzle != null:
		var flash76_mat := StandardMaterial3D.new()
		flash76_mat.albedo_color = Color(1.0, 0.88, 0.42, 0.96)
		flash76_mat.emission_enabled = true
		flash76_mat.emission = Color(1.0, 0.68, 0.16)
		flash76_mat.emission_energy_multiplier = 5.4
		flash76_mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
		flash76_mat.blend_mode = BaseMaterial3D.BLEND_MODE_ADD
		flash76_mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
		flash76_mat.cull_mode = BaseMaterial3D.CULL_DISABLED
		flash76_mat.depth_draw_mode = BaseMaterial3D.DEPTH_DRAW_DISABLED
		flash76_mat.render_priority = 3

		var flash76_cone := CylinderMesh.new()
		flash76_cone.top_radius = 0.12
		flash76_cone.bottom_radius = 1.05
		flash76_cone.height = 3.45
		flash76_cone.radial_segments = 12
		flash76_cone.material = flash76_mat

		_gun76_flash_pivot = Node3D.new()
		_gun76_flash_pivot.name = "Gun76MuzzleFlashPivot"
		_gun76_flash_pivot.position = Vector3(0.0, 0.0, -1.70)
		_turret_76mm_muzzle.add_child(_gun76_flash_pivot)

		_gun76_flash_mesh = MeshInstance3D.new()
		_gun76_flash_mesh.name = "Gun76MuzzleFlashMesh"
		_gun76_flash_mesh.mesh = flash76_cone
		_gun76_flash_mesh.rotation = Vector3(-PI * 0.5, 0.0, 0.0)
		_gun76_flash_mesh.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		_gun76_flash_mesh.visible = false
		_gun76_flash_pivot.add_child(_gun76_flash_mesh)

	var shell76_mat := StandardMaterial3D.new()
	shell76_mat.albedo_color = Color(1.0, 0.92, 0.50)
	shell76_mat.emission_enabled = true
	shell76_mat.emission = Color(1.0, 0.72, 0.18)
	shell76_mat.emission_energy_multiplier = 3.6
	shell76_mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	shell76_mat.cull_mode = BaseMaterial3D.CULL_DISABLED
	var shell76_mesh := BoxMesh.new()
	shell76_mesh.size = Vector3(0.32, 0.32, 5.4)
	shell76_mesh.material = shell76_mat

	_shell76_pool.clear()
	for i in range(GUN76_SHELL_POOL_SIZE):
		var smi := MeshInstance3D.new()
		smi.name = "Shell76mm_%d" % i
		smi.mesh = shell76_mesh
		smi.top_level = true
		smi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		smi.visible = false
		add_child(smi)
		_shell76_pool.append({
			"node": smi,
			"active": false,
			"age": 0.0,
			"pos": Vector3.ZERO,
			"vel": Vector3.ZERO,
			"is_shore": false,
			"target_pos": Vector3.ZERO,
		})

	# Reusable pool of 4x 14m explosive water splash plumes (unshaded translucent, 0 dynamic lights!)
	var sp76_core_cyl := CylinderMesh.new()
	sp76_core_cyl.top_radius = 0.65
	sp76_core_cyl.bottom_radius = 2.45
	sp76_core_cyl.height = 1.0
	sp76_core_cyl.radial_segments = 12
	var sp76_skirt_cyl := CylinderMesh.new()
	sp76_skirt_cyl.top_radius = 1.85
	sp76_skirt_cyl.bottom_radius = 3.90
	sp76_skirt_cyl.height = 1.0
	sp76_skirt_cyl.radial_segments = 12
	var sp76_ring_cyl := CylinderMesh.new()
	sp76_ring_cyl.top_radius = 3.60
	sp76_ring_cyl.bottom_radius = 5.20
	sp76_ring_cyl.height = 0.42
	sp76_ring_cyl.radial_segments = 14

	_splash76_pool.clear()
	for i in range(GUN76_SPLASH_POOL_SIZE):
		var root76 := Node3D.new()
		root76.name = "Shell76Splash_%d" % i
		root76.top_level = true
		root76.visible = false
		add_child(root76)

		var mat_core := StandardMaterial3D.new()
		mat_core.albedo_color = Color(0.96, 0.99, 1.0, 0.94)
		mat_core.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
		mat_core.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
		mat_core.depth_draw_mode = BaseMaterial3D.DEPTH_DRAW_DISABLED
		mat_core.cull_mode = BaseMaterial3D.CULL_DISABLED
		mat_core.render_priority = 2

		var mat_skirt := StandardMaterial3D.new()
		mat_skirt.albedo_color = Color(0.90, 0.97, 1.0, 0.72)
		mat_skirt.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
		mat_skirt.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
		mat_skirt.depth_draw_mode = BaseMaterial3D.DEPTH_DRAW_DISABLED
		mat_skirt.cull_mode = BaseMaterial3D.CULL_DISABLED
		mat_skirt.render_priority = 2

		var core_mi := MeshInstance3D.new()
		core_mi.mesh = sp76_core_cyl
		core_mi.material_override = mat_core
		core_mi.position = Vector3(0.0, 0.5, 0.0)
		core_mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		root76.add_child(core_mi)

		var skirt_mi := MeshInstance3D.new()
		skirt_mi.mesh = sp76_skirt_cyl
		skirt_mi.material_override = mat_skirt
		skirt_mi.position = Vector3(0.0, 0.5, 0.0)
		skirt_mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		root76.add_child(skirt_mi)

		var ring_mi := MeshInstance3D.new()
		ring_mi.mesh = sp76_ring_cyl
		ring_mi.material_override = mat_core
		ring_mi.position = Vector3(0.0, 0.20, 0.0)
		ring_mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		root76.add_child(ring_mi)

		_splash76_pool.append({
			"node": root76,
			"core_mi": core_mi,
			"skirt_mi": skirt_mi,
			"ring_mi": ring_mi,
			"mat_core": mat_core,
			"mat_skirt": mat_skirt,
			"active": false,
			"age": 0.0,
			"peak_height": GUN76_SPLASH_PEAK_H,
			"base_pos": Vector3.ZERO,
		})


func _create_water_impact_mist(node_name: String) -> GPUParticles3D:
	var gp := GPUParticles3D.new()
	gp.name = node_name
	gp.top_level = true
	gp.amount = 24
	gp.lifetime = 0.85
	gp.emitting = false
	gp.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	gp.visibility_aabb = AABB(Vector3(-8.0, -2.0, -8.0), Vector3(16.0, 12.0, 16.0))

	var pmat := ParticleProcessMaterial.new()
	pmat.emission_shape = ParticleProcessMaterial.EMISSION_SHAPE_SPHERE
	pmat.emission_sphere_radius = 1.6
	pmat.direction = Vector3(0.0, 1.0, 0.0)
	pmat.spread = 48.0
	pmat.initial_velocity_min = 3.2
	pmat.initial_velocity_max = 7.4
	pmat.gravity = Vector3(0.0, -6.5, 0.0)
	pmat.scale_min = 1.1
	pmat.scale_max = 2.6
	var ramp := Gradient.new()
	ramp.offsets = PackedFloat32Array([0.0, 0.22, 0.72, 1.0])
	ramp.colors = PackedColorArray([
		Color(0.95, 0.99, 1.0, 0.0),
		Color(0.96, 0.99, 1.0, 0.78),
		Color(0.92, 0.98, 1.0, 0.36),
		Color(0.90, 0.97, 1.0, 0.0),
	])
	var ramp_tex := GradientTexture1D.new()
	ramp_tex.gradient = ramp
	pmat.color_ramp = ramp_tex
	gp.process_material = pmat

	var q := QuadMesh.new()
	q.size = Vector2(2.6, 2.6)
	var smat := StandardMaterial3D.new()
	smat.albedo_color = Color(0.97, 0.99, 1.0, 0.86)
	smat.albedo_texture = WorldBuilderUtils.get_soft_particle_tex()
	smat.vertex_color_use_as_albedo = true
	smat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	smat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	smat.depth_draw_mode = BaseMaterial3D.DEPTH_DRAW_DISABLED
	smat.billboard_mode = BaseMaterial3D.BILLBOARD_PARTICLES
	smat.render_priority = 3
	q.material = smat
	gp.draw_pass_1 = q
	gp.visible = false
	add_child(gp)
	return gp


func _build_bow_wake_and_spray() -> void:
	# 1. Persistent World-Space Curved Wake Trail (1 DC, top_level = true, 11.5m -> 30.0m width, ~154m length)
	_curved_wake = CurvedWakeTrail.new()
	_curved_wake.name = "CSB8002CurvedWake"
	_curved_wake.configure(5.75, 15.0, 3.2, 14.0)
	_curved_wake.set_visibility_range(640.0)
	add_child(_curved_wake)

	# 2. Lit 2-Tier Swirling Stern Propeller Wash Boil (1 DC, 4-channel ocean_foam.png, deflects with rudder!)
	_prop_wash_shader = Shader.new()
	_prop_wash_shader.code = """
shader_type spatial;
render_mode unshaded, cull_disabled, depth_draw_never, blend_mix;

uniform sampler2D u_foam_tex : filter_linear_mipmap_anisotropic, repeat_enable;
uniform float u_intensity = 0.0;
uniform float u_scroll = 0.0;
uniform float u_flow_dir = 1.0;
uniform float u_rudder : hint_range(-1.0, 1.0) = 0.0;
uniform float u_day_factor : hint_range(0.0, 1.0) = 0.85;
uniform vec3 u_sun_color : source_color = vec3(1.0, 0.92, 0.78);
uniform float u_storm_factor : hint_range(0.0, 1.0) = 0.0;

void vertex() {
	float v = UV.y;
	VERTEX.x += u_rudder * (v * v) * 2.8;
}

void fragment() {
	float u = UV.x;
	float v = UV.y;
	float cx = u - 0.5;
	float ax = abs(cx) * 2.0;

	// Twin bronze screw aerated cores emerging aft of transom and merging into turbulent boil
	float core_sep = mix(0.22, 0.10, v);
	float inv_w = 1.0 / mix(0.16, 0.34, v);
	float d_l = (cx + core_sep) * inv_w;
	float d_r = (cx - core_sep) * inv_w;
	float twin_jets = clamp(exp(-(d_l * d_l)) + exp(-(d_r * d_r)), 0.0, 1.25);

	// 2 counter-swirling 4-channel ocean_foam.png samples (R=thick, G=lace, B=subsurface cloud, A=height)
	float swirl = sin(v * 14.0 - u_scroll * 4.5 + cx * 8.0) * 0.07 * (0.3 + v);
	vec2 uv1 = vec2((u + swirl) * 2.20, v * 2.75 - u_scroll * u_flow_dir * 0.82);
	vec2 uv2 = vec2((u - swirl * 1.30) * 3.85 + 0.37, v * 4.80 - u_scroll * u_flow_dir * 1.32);
	vec4 f1 = texture(u_foam_tex, uv1);
	vec4 f2 = texture(u_foam_tex, uv2);

	float foam_thick = f1.r * 0.60 + f2.r * 0.40;
	float foam_lace = f1.g * 0.58 + f2.g * 0.42;
	float foam_sub = f1.b * 0.62 + f2.b * 0.38;
	float foam_h = f1.a * 0.60 + f2.a * 0.40;

	float head_fade = smoothstep(0.0, 0.07, v);
	float tail_raw = clamp(1.0 - smoothstep(0.18, 1.0, v), 0.0, 1.0);
	float tail_fade = tail_raw * sqrt(max(tail_raw, 0.0001));
	float edge_fade = 1.0 - smoothstep(0.52, 0.98, ax);

	// Tier 1: Subsurface aerated turquoise bubble cloud (.b)
	float sub_mask = clamp((0.38 + 0.62 * foam_sub) * (0.50 + 0.60 * twin_jets) * (1.0 - v * 0.25), 0.0, 1.0);

	// Tier 2: Churning creamy white foam (.r core + .g organic lace erosion)
	float churn_env = clamp(u_intensity * (0.58 + 0.54 * twin_jets) * (1.0 - v * 0.48), 0.0, 1.0);
	float erode_t = mix(0.74, 0.16, churn_env);
	float lace_mask = smoothstep(erode_t, erode_t + 0.16, foam_lace) * smoothstep(0.05, 0.22, churn_env);
	float thick_mask = smoothstep(0.24, 0.74, foam_thick + twin_jets * 0.18 - v * 0.22) * (1.0 - v * 0.42);
	float white_mask = clamp(max(thick_mask * 0.94, lace_mask * 0.82), 0.0, 1.0);

	// Linear-calibrated atmospheric lighting matching CurvedWakeTrail day / sunset / storm / night (ZERO night glow!)
	vec3 sub_day = vec3(0.068, 0.37, 0.40) * mix(vec3(1.0), u_sun_color * 0.55 + vec3(0.45), 0.40);
	vec3 sub_night = vec3(0.008, 0.028, 0.052);
	vec3 col_sub = mix(sub_night, sub_day, u_day_factor) * (1.0 - u_storm_factor * 0.28);

	vec3 foam_day = mix(vec3(0.76, 0.78, 0.77), u_sun_color * 0.88 + vec3(0.08, 0.08, 0.07), 0.56);
	vec3 foam_night = vec3(0.036, 0.062, 0.112) + u_sun_color * 0.022;
	vec3 foam_lit = mix(foam_night, foam_day, u_day_factor);
	vec3 storm_tint = mix(vec3(1.0), vec3(0.76, 0.82, 0.88), u_storm_factor * 0.48);
	vec3 col_foam = foam_lit * storm_tint * (0.86 + 0.18 * foam_h);

	ALBEDO = mix(col_sub, col_foam, white_mask);
	float total_mask = clamp(max(sub_mask * 0.74, white_mask), 0.0, 1.0);
	float night_alpha_mul = mix(0.78, 1.0, u_day_factor);
	ALPHA = clamp(total_mask * head_fade * tail_fade * edge_fade * u_intensity * night_alpha_mul * 0.90, 0.0, 0.90);
}
"""
	_prop_wash_mat = ShaderMaterial.new()
	_prop_wash_mat.shader = _prop_wash_shader
	_prop_wash_mat.render_priority = 2
	var foam_tex: Texture2D = WorldBuilderUtils.load_tex("ocean_foam.png")
	if foam_tex != null:
		_prop_wash_mat.set_shader_parameter(PARAM_PW_FOAM_TEX, foam_tex)
	_prop_wash_mat.set_shader_parameter(PARAM_PW_INTENSITY, 0.0)
	_prop_wash_mat.set_shader_parameter(PARAM_PW_SCROLL, 0.0)
	_prop_wash_mat.set_shader_parameter(PARAM_PW_FLOW_DIR, 1.0)
	_prop_wash_mat.set_shader_parameter(PARAM_PW_RUDDER, 0.0)
	_prop_wash_mat.set_shader_parameter(PARAM_PW_DAY_FACTOR, 0.85)
	_prop_wash_mat.set_shader_parameter(PARAM_PW_SUN_COLOR, Color(1.0, 0.92, 0.78))
	_prop_wash_mat.set_shader_parameter(PARAM_PW_STORM_FACTOR, 0.0)

	_prop_wash_mesh = _build_prop_wash_mesh()
	_prop_wash_mi = MeshInstance3D.new()
	_prop_wash_mi.name = "SternPropWashBoil"
	_prop_wash_mi.mesh = _prop_wash_mesh
	_prop_wash_mi.material_override = _prop_wash_mat
	_prop_wash_mi.position = Vector3(0.0, 0.18, 40.5)
	_prop_wash_mi.rotation_order = EULER_ORDER_ZXY
	_prop_wash_mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	_prop_wash_mi.visibility_range_end = 480.0
	_prop_wash_mi.visible = false
	add_child(_prop_wash_mi)

	# 3. 3D Bow Wave Mustache + Hull Foam Collars + 2-Tier Bow Slam Spray (attached to _model_root under pitched/rolled vessel)
	# Matches CSB8002ModelBuilder 80.0m x 12.5m hull (half_beam=6.25, bow waterline z=-37.55, sheer z=-40.15)
	# Replaces legacy dual CSBBowSprayL/R emitters (net 0 DC change while adding 3D bow wave & lit spray!)
	var hull_parent: Node3D = _model_root if (_model_root != null and is_instance_valid(_model_root)) else self
	_bow_wave_vfx = ShipBowWaveVFXScript.new()
	_bow_wave_vfx.name = "CSB8002BowWaveVFX"
	_bow_wave_vfx.configure(80.0, 6.25, -38.5, 0.15, false, 1.15)
	_bow_wave_vfx.set_visibility_range(480.0, 380.0)
	hull_parent.add_child(_bow_wave_vfx)


func _build_prop_wash_mesh() -> ArrayMesh:
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	const NX: int = 4
	const NZ: int = 8
	const BASE_LEN: float = 18.0
	const HALF_W_NEAR: float = 4.4
	const HALF_W_FAR: float = 7.2
	for iz: int in range(NZ):
		var v0: float = float(iz) / float(NZ)
		var v1: float = float(iz + 1) / float(NZ)
		var z0: float = v0 * BASE_LEN
		var z1: float = v1 * BASE_LEN
		var hw0: float = lerpf(HALF_W_NEAR, HALF_W_FAR, pow(v0, 0.85))
		var hw1: float = lerpf(HALF_W_NEAR, HALF_W_FAR, pow(v1, 0.85))
		for ix: int in range(NX):
			var u0: float = float(ix) / float(NX)
			var u1: float = float(ix + 1) / float(NX)
			var x00: float = lerpf(-hw0, hw0, u0)
			var x10: float = lerpf(-hw0, hw0, u1)
			var x01: float = lerpf(-hw1, hw1, u0)
			var x11: float = lerpf(-hw1, hw1, u1)
			var p0 := Vector3(x00, 0.0, z0)
			var p1 := Vector3(x10, 0.0, z0)
			var p2 := Vector3(x11, 0.0, z1)
			var p3 := Vector3(x01, 0.0, z1)
			var uv0 := Vector2(u0, v0)
			var uv1 := Vector2(u1, v0)
			var uv2 := Vector2(u1, v1)
			var uv3 := Vector2(u0, v1)
			st.set_normal(Vector3.UP); st.set_uv(uv0); st.add_vertex(p0)
			st.set_normal(Vector3.UP); st.set_uv(uv1); st.add_vertex(p1)
			st.set_normal(Vector3.UP); st.set_uv(uv2); st.add_vertex(p2)
			st.set_normal(Vector3.UP); st.set_uv(uv0); st.add_vertex(p0)
			st.set_normal(Vector3.UP); st.set_uv(uv2); st.add_vertex(p2)
			st.set_normal(Vector3.UP); st.set_uv(uv3); st.add_vertex(p3)
	return st.commit()


func _build_weapon_audio() -> void:
	_wav_cannon_shot = _gen_autocannon_wav(0.15)
	_wav_water_jet = _gen_water_jet_loop(1.2)
	_wav_engine_room = _gen_engine_room_mtu_loop(1.5)

	_cannon_sfx_player = AudioStreamPlayer.new()
	_cannon_sfx_player.name = "CSB23mmSfxPlayer"
	_cannon_sfx_player.stream = _wav_cannon_shot
	_cannon_sfx_player.volume_db = -7.5
	add_child(_cannon_sfx_player)

	_water_jet_player = AudioStreamPlayer.new()
	_water_jet_player.name = "CSBWaterJetLoop"
	_water_jet_player.stream = _wav_water_jet
	_water_jet_player.volume_db = -68.0
	add_child(_water_jet_player)

	_engine_room_player = AudioStreamPlayer.new()
	_engine_room_player.name = "CSBEngineRoomMTULoop"
	_engine_room_player.stream = _wav_engine_room
	_engine_room_player.volume_db = -68.0
	add_child(_engine_room_player)
	# Keep idle looping voices stopped until water cannons or engine room are active (zero idle mixer voices!)


func _gen_engine_room_mtu_loop(duration: float) -> AudioStreamWAV:
	# Warm twin MTU 16V 4000 diesel bass thrum (exact integer 36Hz fundamental cycles for click-free seamless loop!)
	var fund_cycles := maxi(1, int(round(duration * 36.0)))
	var n := int(round((float(fund_cycles) / 36.0) * float(SAMPLE_RATE)))
	var buf := PackedByteArray()
	buf.resize(n * 2)
	var rng := RandomNumberGenerator.new()
	rng.seed = 16400080
	var lp1 := 0.0
	var lp2 := 0.0
	for i in range(n):
		var frac := float(i) / float(n)
		var base_ph := TAU * float(fund_cycles) * frac
		var w := rng.randf_range(-1.0, 1.0)
		lp1 += (w - lp1) * 0.14
		lp2 += (lp1 - lp2) * 0.032
		var beat := 0.88 + 0.12 * sin(TAU * 3.0 * frac)
		var mtu := (
			sin(base_ph) * 0.44
			+ sin(base_ph * 2.0 + 0.4) * 0.26
			+ sin(base_ph * 3.0 + 1.1) * 0.12
		) * beat
		var sig := clampf((mtu + lp2 * 0.50) * 0.64, -0.86, 0.86)
		var v := clampi(int(roundf(sig * 32767.0)), -32767, 32767)
		buf[i * 2] = v & 0xFF
		buf[i * 2 + 1] = (v >> 8) & 0xFF
	var wav := AudioStreamWAV.new()
	wav.format = AudioStreamWAV.FORMAT_16_BITS
	wav.mix_rate = SAMPLE_RATE
	wav.stereo = false
	wav.data = buf
	wav.loop_mode = AudioStreamWAV.LOOP_FORWARD
	wav.loop_begin = 0
	wav.loop_end = n
	return wav


func _gen_autocannon_wav(duration: float) -> AudioStreamWAV:
	var n := int(duration * float(SAMPLE_RATE))
	var buf := PackedByteArray()
	buf.resize(n * 2)
	var rng := RandomNumberGenerator.new()
	rng.seed = 23008002
	var lp := 0.0
	for i in range(n):
		var t := float(i) / float(SAMPLE_RATE)
		var env := exp(-t * 28.0)
		var crack := exp(-t * 95.0)
		var thump := sin(TAU * (155.0 * exp(-t * 14.0) + 46.0) * t)
		var w := rng.randf_range(-1.0, 1.0)
		lp += (w - lp) * 0.34
		var sig := (thump * 0.58 + lp * 0.65) * env + w * 0.38 * crack
		var v := clampi(int(roundf(clampf(sig * 0.85, -0.95, 0.95) * 32767.0)), -32767, 32767)
		buf[i * 2] = v & 0xFF
		buf[i * 2 + 1] = (v >> 8) & 0xFF
	var wav := AudioStreamWAV.new()
	wav.format = AudioStreamWAV.FORMAT_16_BITS
	wav.mix_rate = SAMPLE_RATE
	wav.stereo = false
	wav.data = buf
	return wav


func _gen_water_jet_loop(duration: float) -> AudioStreamWAV:
	var n := int(duration * float(SAMPLE_RATE))
	var buf := PackedByteArray()
	buf.resize(n * 2)
	var rng := RandomNumberGenerator.new()
	rng.seed = 800244
	var lp1 := 0.0
	var lp2 := 0.0
	for i in range(n):
		var t := float(i) / float(SAMPLE_RATE)
		var mod := 0.88 + 0.12 * sin(TAU * 2.5 * t)
		var w := rng.randf_range(-1.0, 1.0)
		lp1 += (w - lp1) * 0.28
		lp2 += (lp1 - lp2) * 0.06
		var hiss := (lp1 - lp2) * 0.68 + lp2 * 0.45
		var sig := clampf(hiss * mod * 0.78, -0.9, 0.9)
		var v := clampi(int(roundf(sig * 32767.0)), -32767, 32767)
		buf[i * 2] = v & 0xFF
		buf[i * 2 + 1] = (v >> 8) & 0xFF
	var wav := AudioStreamWAV.new()
	wav.format = AudioStreamWAV.FORMAT_16_BITS
	wav.mix_rate = SAMPLE_RATE
	wav.stereo = false
	wav.data = buf
	wav.loop_mode = AudioStreamWAV.LOOP_FORWARD
	wav.loop_begin = 0
	wav.loop_end = n
	return wav


# ==============================================================================
# INPUT HANDLING (MOUSE LOOK, WEAPON KEYS, ONBOARD WALK INTERACT)
# ==============================================================================
func _is_input_blocked() -> bool:
	return _game_state != null and _game_state.has_method("is_gameplay_input_blocked") and bool(_game_state.call("is_gameplay_input_blocked"))


func _is_photo_mode_open() -> bool:
	if _game_state == null:
		return false
	var v: Variant = _game_state.get("photo_mode_open")
	return (v is bool) and (v as bool)


func _release_mouse_capture() -> void:
	if _game_state != null and _game_state.has_method("release_mouse_capture"):
		_game_state.call("release_mouse_capture")
	elif Input.mouse_mode == Input.MOUSE_MODE_CAPTURED:
		Input.mouse_mode = Input.MOUSE_MODE_VISIBLE


func _play_ship_horn() -> void:
	if _audio_mgr != null and _audio_mgr.has_method("play_ship_horn"):
		_audio_mgr.call("play_ship_horn")


func _unhandled_input(event: InputEvent) -> void:
	if not _is_controlling or _drone_remote_paused or _binoculars_active:
		return
	if _is_input_blocked():
		if _rmb_looking:
			_rmb_looking = false
			_release_mouse_capture()
		_cic_23mm_holding = false
		return
	if event is InputEventMouseButton:
		var mb := event as InputEventMouseButton
		if mb.device == InputEvent.DEVICE_ID_EMULATION:
			return
		if mb.button_index == MOUSE_BUTTON_RIGHT:
			_rmb_looking = mb.pressed
			if _rmb_looking:
				_cam_idle_timer = 0.0
				Input.set_mouse_mode(Input.MOUSE_MODE_CAPTURED)
			else:
				_release_mouse_capture()
			get_viewport().set_input_as_handled()
		elif mb.button_index == MOUSE_BUTTON_LEFT and not _cic_station.is_empty():
			if _is_photo_mode_open():
				_cic_23mm_holding = false
				return
			if _cic_station == "gun_76mm":
				if mb.pressed:
					fire_76mm()
					get_viewport().set_input_as_handled()
			elif _cic_station == "gun_23mm":
				_cic_23mm_holding = mb.pressed
				if mb.pressed:
					_firing_burst_remaining = maxi(_firing_burst_remaining, 2)
				get_viewport().set_input_as_handled()
		elif mb.button_index == MOUSE_BUTTON_WHEEL_UP and mb.pressed and not _is_walking_onboard and _cic_station.is_empty() and _cam_mode == 0:
			_orbit_dist = clampf(_orbit_dist - 3.5, 28.0, 74.0)
			get_viewport().set_input_as_handled()
		elif mb.button_index == MOUSE_BUTTON_WHEEL_DOWN and mb.pressed and not _is_walking_onboard and _cic_station.is_empty() and _cam_mode == 0:
			_orbit_dist = clampf(_orbit_dist + 3.5, 28.0, 74.0)
			get_viewport().set_input_as_handled()
	elif event is InputEventMouseMotion and _rmb_looking:
		var mm := event as InputEventMouseMotion
		if mm.device == InputEvent.DEVICE_ID_EMULATION:
			return
		_cam_idle_timer = 0.0
		var sens: float = float(_game_state.get("touch_sensitivity")) if _game_state != null else 1.0
		set_touch_input(_touch_move, mm.relative * sens)
		get_viewport().set_input_as_handled()


func _unhandled_key_input(event: InputEvent) -> void:
	if not _is_controlling or _drone_remote_paused or _is_input_blocked():
		return
	if event is InputEventKey and event.pressed and not event.echo:
		if not _cic_station.is_empty():
			match event.keycode:
				KEY_ESCAPE, KEY_E, KEY_C:
					exit_cic_station()
					get_viewport().set_input_as_handled()
					return
				KEY_SPACE, KEY_F:
					if _is_photo_mode_open():
						return
					if _cic_station == "gun_76mm":
						fire_76mm()
						get_viewport().set_input_as_handled()
						return
					elif _cic_station == "gun_23mm":
						trigger_action("autocannon")
						get_viewport().set_input_as_handled()
						return
					elif _cic_station == "water_cannon":
						toggle_water_cannon_side(_wc_control_side)
						get_viewport().set_input_as_handled()
						return
				KEY_R:
					if _is_photo_mode_open():
						return
					if _cic_station == "water_cannon":
						toggle_water_cannon_side(_wc_control_side)
						get_viewport().set_input_as_handled()
						return
				KEY_1:
					if _cic_station == "water_cannon":
						set_water_cannon_side("left")
						get_viewport().set_input_as_handled()
						return
				KEY_2:
					if _cic_station == "water_cannon":
						set_water_cannon_side("right")
						get_viewport().set_input_as_handled()
						return
				KEY_3:
					if _cic_station == "water_cannon":
						set_water_cannon_side("both")
						get_viewport().set_input_as_handled()
						return
			return
		match event.keycode:
			KEY_V:
				trigger_action("toggle_cam")
				get_viewport().set_input_as_handled()
			KEY_C:
				trigger_action("toggle_walk")
				get_viewport().set_input_as_handled()
			KEY_F:
				if not _is_walking_onboard and not _is_photo_mode_open():
					trigger_action("autocannon")
					get_viewport().set_input_as_handled()
			KEY_R:
				if not _is_walking_onboard and not _is_photo_mode_open():
					trigger_action("water_cannon")
					get_viewport().set_input_as_handled()
			KEY_H:
				trigger_action("horn")
				get_viewport().set_input_as_handled()
			KEY_P:
				trigger_action("autopilot")
				get_viewport().set_input_as_handled()
			KEY_E:
				if _is_walking_onboard and not _active_onboard_action.is_empty():
					trigger_action("onboard_interact")
					get_viewport().set_input_as_handled()


# ==============================================================================
# PHYSICS & VISUAL LOOP
# ==============================================================================
func _has_active_weapons_or_cooldowns() -> bool:
	if _gun76_cooldown > 0.0 or _fire_cooldown > 0.0 or _firing_burst_remaining > 0:
		return true
	if _gun76_flash_timer > 0.0 or _flash_left_timer > 0.0 or _flash_right_timer > 0.0:
		return true
	for pool in [_shell76_pool, _splash76_pool, _tracer_pool, _splash_pool]:
		for item in pool:
			if bool(item.get("active", false)):
				return true
	return false


func _physics_process(delta: float) -> void:
	var dt := minf(delta, 0.05)
	if not _is_controlling and not autopilot_mission and _sar_stage == SarMissionStage.SAR_IDLE and not _drone_remote_paused and _is_moored_at_berth and not _wc_active_l and not _wc_active_r and not _has_active_weapons_or_cooldowns():
		var sar_active := (_sar_heli != null and is_instance_valid(_sar_heli) and _sar_heli.is_taking_off_or_landing())
		if not sar_active:
			var in_other_interior := (
				InteriorManager != null
				and InteriorManager.is_in_interior()
				and InteriorManager.current_building_id != "commander_home"
				and not InteriorManager.is_external_uav_pilot_view_active()
			)
			var cam := get_viewport().get_camera_3d() if get_viewport() != null else null
			var is_far := (cam != null and is_instance_valid(cam) and cam.global_position.distance_squared_to(global_position) > 1200.0 * 1200.0)
			if in_other_interior or is_far:
				_idle_phys_accum += dt
				if _idle_phys_accum < 0.45:
					return
				_anim_t += _idle_phys_accum
				_idle_phys_accum = 0.0
				_sync_lod_visibility()
				if _water_jet_player != null and is_instance_valid(_water_jet_player) and _water_jet_player.playing:
					_water_jet_player.stop()
				if _engine_room_player != null and is_instance_valid(_engine_room_player) and _engine_room_player.playing:
					_engine_room_player.stop()
				return
	_idle_phys_accum = 0.0
	_anim_t += dt

	var throttle := 0.0
	var steer_in := 0.0
	var manual_override := false
	var input_blocked := _is_input_blocked() or _drone_remote_paused

	if _is_controlling and not input_blocked and not _is_walking_onboard and _cic_station.is_empty():
		var kb_fwd := float(Input.is_key_pressed(KEY_W) or Input.is_key_pressed(KEY_UP)) \
			- float(Input.is_key_pressed(KEY_S) or Input.is_key_pressed(KEY_DOWN))
		var kb_steer := float(Input.is_key_pressed(KEY_D) or Input.is_key_pressed(KEY_RIGHT)) \
			- float(Input.is_key_pressed(KEY_A) or Input.is_key_pressed(KEY_LEFT))

		# Independent rudder steering (PC A/D or RudderHelmControl) & EOT throttle (PC W/S or EOT Slider ONLY!)
		# Turning the rudder NEVER resets _throttle_override!
		if absf(kb_steer) > 0.01:
			steer_in = kb_steer
			manual_override = true
		elif absf(_touch_rudder) > 0.01:
			steer_in = _touch_rudder
			manual_override = true

		if absf(kb_fwd) > 0.01:
			throttle = kb_fwd
			_use_throttle_override = false
			_throttle_override = 0.0
			manual_override = true
		elif _use_throttle_override:
			throttle = _throttle_override
			manual_override = true

		if manual_override and autopilot_mission:
			if _ap_deter_wc_auto:
				_wc_active_l = false
				_wc_active_r = false
				_ap_deter_wc_auto = false
			autopilot_mission = false
			_ap_mode = ""
			_ap_phase = 0
			_ap_seaward_turn_sign = 0.0
			_ap_mission_label = "Thủ Trưởng Trực Tiếp Lái"
			vessel_announcement.emit("[HẠM ĐỘI] Chỉ Huy Trưởng tiếp quản quyền lái trực tiếp tàu CSB 8002!")
	elif _is_controlling and not _drone_remote_paused and (_is_walking_onboard or not _cic_station.is_empty()) and not autopilot_mission and _use_throttle_override:
		# [H1] Maintain live EOT cruise speed while Commander walks across decks or operates CIC combat stations!
		throttle = _throttle_override
	elif _rmb_looking and (not _is_controlling or input_blocked):
		_rmb_looking = false
		_release_mouse_capture()

	# Keyboard fine-aiming while seated in any CIC combat station (Arrow keys / WASD)
	if _is_controlling and not input_blocked and not _cic_station.is_empty():
		var aim_x := float(Input.is_key_pressed(KEY_D) or Input.is_key_pressed(KEY_RIGHT)) \
			- float(Input.is_key_pressed(KEY_A) or Input.is_key_pressed(KEY_LEFT))
		var aim_y := float(Input.is_key_pressed(KEY_S) or Input.is_key_pressed(KEY_DOWN)) \
			- float(Input.is_key_pressed(KEY_W) or Input.is_key_pressed(KEY_UP))
		if absf(aim_x) > 0.01 or absf(aim_y) > 0.01:
			var px_rate := 215.0 * dt
			set_touch_input(Vector2.ZERO, Vector2(aim_x * px_rate, aim_y * px_rate))

	# Instant unmooring when player engages throttle manually
	if _is_moored_at_berth and not autopilot_mission and not _drone_remote_paused and absf(throttle) > 0.02:
		_unmoor_vessel("[HẠM ĐỘI] Tháo dây neo & thu cầu lên tàu — Tàu CSB 8002 rời Cầu Cảng 3 Đông ra khơi!")

	# Autonomous Maritime SAR tick (Wave 2 contract)
	if _sar_stage != SarMissionStage.SAR_IDLE:
		_step_maritime_sar_mission(dt)

	if _sar_stage == SarMissionStage.SAR_DECEL_ALIGN or _sar_stage == SarMissionStage.SAR_RHIB_ACTIVE:
		_step_manual_dynamics(dt, 0.0, 0.0)
	elif autopilot_mission:
		_step_ai_autopilot(dt)
	elif _drone_remote_paused and _xo_temp_hold_active:
		_step_xo_temp_hold(dt)
	else:
		_step_manual_dynamics(dt, throttle, steer_in)

	_sync_transform_and_wake(dt)
	_sync_ocean_ship_footprint()

	if dt > 0.0001:
		_world_vel = (global_position - _prev_world_pos) / dt
	_prev_world_pos = global_position

	# Step Seamless Onboard Walk AFTER ship buoyancy transform updates -> ZERO sliding / ZERO drift!
	# Always sync Commander avatar transform even during _drone_remote_paused so avatar rides moving ship!
	if _is_controlling:
		if not _drone_remote_paused and _is_walking_onboard and _cic_station.is_empty():
			_step_onboard_walk(dt, input_blocked)
		_sync_player_onboard_transform()

	_in_engine_room = (
		_is_controlling
		and not _drone_remote_paused
		and _is_walking_onboard
		and _cic_station.is_empty()
		and _onboard_local_pos.y < 4.5
		and _onboard_local_pos.z > 3.5
	)

	_update_mechanical_subsystems(dt, throttle)
	_update_cameras(dt)
	_update_weapons_and_aim(dt)
	_update_crew_animations(dt)


func _process(delta: float) -> void:
	if not _wc_active_l and not _wc_active_r:
		if (_wc_mi_l == null or not _wc_mi_l.visible) and (_wc_mi_r == null or not _wc_mi_r.visible):
			return
	var dt := minf(delta, 0.05)
	_update_water_cannon_ribbons(dt)


# ==============================================================================
# MOORING, MANUAL DYNAMICS & 4-POINT BUOYANCY
# ==============================================================================
func _set_moored_at_berth(moored: bool) -> void:
	_is_moored_at_berth = moored
	if moored:
		_has_cleared_berth = false
		_buoyancy_blend = 0.0
		_speed_mps = 0.0
		_rudder = 0.0
		_active_throttle = 0.0
		_heave_vel = 0.0
		_pitch_vel = 0.0
		_roll_vel = 0.0
		_pitch_rad = 0.0
		_roll_rad = 0.0
		_bow_encounter = 0.0
		_prop_wash_intensity = 0.0
		_prop_wash_yaw = 0.0
		_yaw = BERTH_YAW
		_cam_follow_yaw = BERTH_YAW
		global_position = BERTH_POS
		_prev_world_pos = BERTH_POS
		_world_vel = Vector3.ZERO
		rotation = Vector3(0.0, BERTH_YAW, 0.0)
		if _hydro != null:
			_hydro.reset_motion(false)
		if _curved_wake != null and is_instance_valid(_curved_wake):
			_curved_wake.clear_trail()
		if _bow_wave_vfx != null and is_instance_valid(_bow_wave_vfx):
			_bow_wave_vfx.reset_vfx()
		if _prop_wash_mi != null and is_instance_valid(_prop_wash_mi):
			_prop_wash_mi.visible = false
	_set_mooring_rig_active(moored)


func _unmoor_vessel(announce_msg: String) -> void:
	if not _is_moored_at_berth:
		return
	_set_moored_at_berth(false)
	_has_cleared_berth = false
	_buoyancy_blend = 0.0
	_play_ship_horn()
	if not announce_msg.is_empty():
		vessel_announcement.emit(announce_msg)


func _set_mooring_rig_active(active: bool) -> void:
	if _berth_mooring_root == null or not is_instance_valid(_berth_mooring_root):
		return
	_berth_mooring_root.visible = active
	var stack: Array[Node] = [_berth_mooring_root]
	while not stack.is_empty():
		var n: Node = stack.pop_back()
		if n is CollisionShape3D:
			(n as CollisionShape3D).disabled = not active
		for c in n.get_children():
			stack.push_back(c)


func _step_manual_dynamics(dt: float, throttle: float, steer_in: float) -> void:
	if _is_moored_at_berth:
		_speed_mps = 0.0
		_active_throttle = 0.0
		_rudder = lerpf(_rudder, 0.0, clampf(dt * 4.0, 0.0, 1.0))
		if _hydro != null:
			_hydro.reset_motion(false)
		return

	_active_throttle = throttle if _is_controlling else 0.0
	var cur_xz := Vector2(global_position.x, global_position.z)
	var fwd2 := Vector2(-sin(_yaw), -cos(_yaw))
	var right2 := Vector2(cos(_yaw), -sin(_yaw))

	if _hydro != null:
		if not _is_controlling and not _drone_remote_paused:
			# Unoccupied offshore: smoothly decelerate to 0 km/h and hold station so Commander can swim back and reboard!
			var has_motion := absf(_hydro.surge_mps) > 0.04 or absf(_hydro.sway_mps) > 0.04 or absf(_hydro.yaw_rate) > 0.015
			if not has_motion:
				_hydro.reset_motion(false)
				_speed_mps = 0.0
				_bow_encounter = 0.0
				_rudder = lerpf(_rudder, 0.0, clampf(dt * 4.0, 0.0, 1.0))
				return
			_bow_encounter = 0.0
			_hydro.set_external_wind_wave(Vector2.ZERO, 0.0, 0.0, true)
			_hydro.step(dt, 0.0, 0.0, fwd2, right2, Vector4.ZERO, _bow_slam_factor, 1.0)
			_hydro.damp_lateral_and_yaw(dt, 4.0)
			_hydro.surge_mps = move_toward(_hydro.surge_mps, 0.0, 3.5 * dt)
			_hydro.world_vel_xz = fwd2 * _hydro.surge_mps + right2 * _hydro.sway_mps
		else:
			var wave_orb_slope := Vector4.ZERO
			var yaw_broach := 0.0
			var bow_enc := 0.0
			if _has_ocean_wave_forces:
				var wf: Dictionary = _ocean_physics.sample_vessel_wave_forces_4pt(cur_xz, fwd2, right2, 34.0, 5.6)
				wave_orb_slope = Vector4(float(wf["orb_vx"]), float(wf["orb_vz"]), float(wf["slope_x"]), float(wf["slope_z"]))
				yaw_broach = float(wf["yaw_broach_torque"])
				bow_enc = float(wf["bow_encounter"])
			elif _has_ocean_orb_slope:
				wave_orb_slope = _ocean_physics.sample_wave_orbital_and_slope(cur_xz.x, cur_xz.y)
			var calm_factor: float = float(_ocean_physics.get_ocean_calm_factor(cur_xz.x, cur_xz.y)) if _has_ocean_calm else 1.0
			_bow_encounter = 0.0 if _is_moored_at_berth else bow_enc
			var wind_vel_xz: Vector2 = (GameState.wind_dir_xz * (GameState.wind_speed_kmh * GameState.KMH_TO_MPS)) if GameState != null else Vector2.ZERO
			var wave_h_norm: float = clampf(GameState.wave_height / 2.2, 0.0, 2.0) if GameState != null else -1.0
			_hydro.set_external_wind_wave(wind_vel_xz, yaw_broach, bow_enc, _is_moored_at_berth, wave_h_norm)
			_hydro.step(dt, throttle, steer_in, fwd2, right2, wave_orb_slope, _bow_slam_factor, calm_factor)
		_yaw = wrapf(_yaw + _hydro.yaw_rate * dt, -PI, PI)
		_speed_mps = _hydro.surge_mps
		_rudder = _hydro.get_rudder_norm()
		var next_xz := cur_xz + _hydro.world_vel_xz * dt
		var safe_xz := _resolve_nav_boundaries(cur_xz, next_xz)
		global_position.x = safe_xz.x
		global_position.z = safe_xz.y
	else:
		var next_xz := cur_xz + fwd2 * _speed_mps * dt
		var safe_xz := _resolve_nav_boundaries(cur_xz, next_xz)
		global_position.x = safe_xz.x
		global_position.z = safe_xz.y

	# Auto-moor cleanly if player sails back and stops neatly alongside Finger Pier 3 East berth!
	var d_berth := Vector2(global_position.x - BERTH_POS.x, global_position.z - BERTH_POS.z).length()
	if d_berth > 10.0:
		_has_cleared_berth = true
	elif _has_cleared_berth and absf(throttle) < 0.02 and absf(_speed_mps) < 0.35:
		if d_berth < 4.5 and absf(angle_difference(_yaw, BERTH_YAW)) < 0.28:
			_set_moored_at_berth(true)
			vessel_announcement.emit("[HẠM ĐỘI] Tàu CSB 8002 đã cập Cầu Cảng 3 Đông an toàn, cố định dây neo & hạ cầu lên tàu!")


func _sync_transform_and_wake(dt: float) -> void:
	var fwd := Vector3(-sin(_yaw), 0.0, -cos(_yaw))
	var right := Vector3(cos(_yaw), 0.0, -sin(_yaw))
	var fwd2 := Vector2(fwd.x, fwd.z)
	var right2 := Vector2(right.x, right.z)

	var h_bow: float = 0.0
	var h_mid: float = 0.0
	var h_stern: float = 0.0
	var wave_roll_slope: float = 0.0
	if _is_moored_at_berth:
		# STRICT MOORED STABILITY LOCK: ZERO wave bobbing, pitch, or roll while tied to Finger Pier 3!
		global_position = BERTH_POS
		_yaw = BERTH_YAW
		_pitch_rad = 0.0
		_roll_rad = 0.0
		_prev_speed_mps = 0.0
		_heave_vel = 0.0
		_pitch_vel = 0.0
		_roll_vel = 0.0
		_bow_slam_factor = 0.0
		_bow_encounter = 0.0
		_prop_wash_intensity = 0.0
		_prop_wash_yaw = 0.0
		rotation = Vector3(0.0, BERTH_YAW, 0.0)
	else:
		# Smooth ramp into 4-Point Multi-Point Buoyancy (80.0m x 12.5m: half_len=34.0, half_beam=5.6)
		_buoyancy_blend = move_toward(_buoyancy_blend, 1.0, dt * 0.72)
		var b4 := Vector4.ZERO
		if _ocean_physics != null:
			b4 = _ocean_physics.sample_vessel_buoyancy_4pt(
				Vector2(global_position.x, global_position.z),
				fwd2,
				right2,
				34.0,
				5.6
			)
		h_bow = b4.w
		h_stern = b4.w - tan(clampf(b4.y, -1.2, 1.2)) * 68.0
		h_mid = 2.0 * b4.x - 0.5 * (h_bow + h_stern)
		wave_roll_slope = tan(clampf(b4.z, -1.2, 1.2))

		var calm_f: float = float(_ocean_physics.get_ocean_calm_factor(global_position.x, global_position.z)) if _has_ocean_calm else 1.0
		var in_berth_glide: bool = (autopilot_mission and _ap_mode == "return" and _ap_phase >= 4)
		var pitch_base: float = b4.y
		var pitch_gain: float = 0.72
		if not in_berth_glide and calm_f > 0.35 and _ocean_physics != null and _ocean_physics.has_method("sample_wave_height"):
			var offshore_t: float = clampf((calm_f - 0.35) / 0.35, 0.0, 1.0)
			var bow_cx: float = global_position.x + fwd2.x * 34.0
			var bow_cz: float = global_position.z + fwd2.y * 34.0
			var h_bf: float = float(_ocean_physics.sample_wave_height(bow_cx + fwd2.x * 28.0, bow_cz + fwd2.y * 28.0))
			var h_ba: float = float(_ocean_physics.sample_wave_height(bow_cx - fwd2.x * 28.0, bow_cz - fwd2.y * 28.0))
			var bow_short_pitch: float = atan2(h_bf - h_ba, 56.0)
			pitch_base = lerpf(b4.y, lerpf(b4.y, bow_short_pitch, 0.35), offshore_t)
			pitch_gain = lerpf(0.72, 0.88, offshore_t)

		var fwd_spd_pos := clampf(maxf(_speed_mps, 0.0) / MAX_FORWARD_MPS, 0.0, 1.0)
		# V6.0 Wave 2: Bow slam into oncoming crests -> inertial pitch lift, head-sea drag & dynamic bow spray bursts!
		var raw_bow_slam := maxf(0.0, b4.w - b4.x) * fwd_spd_pos * _buoyancy_blend
		_bow_slam_factor = lerpf(_bow_slam_factor, raw_bow_slam, clampf(dt * 4.5, 0.0, 1.0))

		var target_y := (b4.x + clampf(_bow_slam_factor * 0.12, 0.0, 0.24)) * _buoyancy_blend
		_heave_vel += ((target_y - global_position.y) * 7.8 - _heave_vel * 4.6) * dt
		global_position.y += _heave_vel * dt

		# Expanded 2,400-ton Coast Guard cutter wave motion + authentic 2-phase displacement-hull turn heel
		var wave_pitch := clampf(pitch_base * pitch_gain * _buoyancy_blend, deg_to_rad(-6.0), deg_to_rad(6.0))
		var wave_roll := clampf(b4.z * 0.82 * _buoyancy_blend, -0.165, 0.165)
		if OceanPhysics != null:
			var beam_dot: float = absf(right2.dot(OceanPhysics.wind_dir))
			if beam_dot > 0.65:
				var beam_t: float = clampf((beam_dot - 0.65) / 0.35, 0.0, 1.0)
				wave_roll = clampf(wave_roll * (1.0 + 0.25 * beam_t), -0.19, 0.19)
		var fwd_norm := clampf(_speed_mps / MAX_FORWARD_MPS, -0.35, 1.0)
		var turn_heel := (_hydro.target_turn_heel_rad if _hydro != null else 0.0) * _buoyancy_blend
		var bow_lift := clampf(fwd_norm * 0.018, 0.0, 0.022)
		var slam_pitch := clampf(_bow_slam_factor * 0.058 - maxf(0.0, -_heave_vel) * 0.010 * fwd_spd_pos, -0.032, 0.052)
		var accel_mps2 := (_speed_mps - _prev_speed_mps) / maxf(dt, 0.008)
		_prev_speed_mps = _speed_mps
		var pitch_accel := clampf(accel_mps2 * 0.0045, -0.025, 0.032)

		var target_pitch := clampf(wave_pitch + bow_lift + slam_pitch + pitch_accel, deg_to_rad(-6.0), deg_to_rad(6.0))
		var target_roll := wave_roll + turn_heel
		_pitch_vel += ((target_pitch - _pitch_rad) * 7.6 - _pitch_vel * 4.7) * dt
		_roll_vel += ((target_roll - _roll_rad) * 7.4 - _roll_vel * 4.6) * dt
		_pitch_rad = clampf(_pitch_rad + _pitch_vel * dt, deg_to_rad(-6.0), deg_to_rad(6.0))
		_roll_rad = clampf(_roll_rad + _roll_vel * dt, -0.218, 0.218)

		rotation_order = EULER_ORDER_YXZ
		rotation = Vector3(_pitch_rad, _yaw, _roll_rad)

	# 1. Persistent World-Space Curved Wake Trail (1 DC, zero overwrite of GameState.aux_*)
	var spd_abs := absf(_speed_mps)
	var spd_ratio := clampf(spd_abs / MAX_FORWARD_MPS, 0.0, 1.0)
	var drift_rad: float = _hydro.drift_angle_rad if _hydro != null else 0.0
	var prop_wash_pwr := maxf(_hydro.prop_wash_strength if _hydro != null else 0.0, absf(_active_throttle))
	if _curved_wake != null and is_instance_valid(_curved_wake):
		if _is_moored_at_berth:
			if _curved_wake.visible:
				_curved_wake.clear_trail()
		else:
			var stern_world_xz := Vector2(global_position.x - fwd2.x * 39.0, global_position.z - fwd2.y * 39.0)
			_curved_wake.update_trail(dt, stern_world_xz, fwd2, right2, _speed_mps, drift_rad, prop_wash_pwr, true)

	# 2. Stern Propeller Wash Boil (1 DC, lit 4-channel ocean_foam.png, swings with stern rudder!)
	if _prop_wash_mi != null and is_instance_valid(_prop_wash_mi):
		var target_wash_int: float = 0.0
		if not _is_moored_at_berth:
			target_wash_int = clampf(maxf(prop_wash_pwr * 0.95, spd_ratio * 0.85), 0.0, 1.0)
		_prop_wash_intensity = lerpf(_prop_wash_intensity, target_wash_int, clampf(dt * 4.5, 0.0, 1.0))
		var show_wash: bool = (not _is_moored_at_berth) and (_prop_wash_intensity > 0.04 or spd_abs > 0.55)
		_prop_wash_mi.visible = show_wash
		if show_wash:
			var rud_rad: float = _hydro.rudder_rad if _hydro != null else (_rudder * deg_to_rad(35.0))
			var rud_norm: float = _hydro.get_rudder_norm() if _hydro != null else _rudder
			var reversing: bool = (_speed_mps < -0.35) or (_active_throttle < -0.05)
			var rev_atten: float = 0.25 if reversing else 1.0
			# Mesh extends aft (+Z): positive rotation.y swings prop wash jet to Starboard (+X), matching rudder deflection
			var target_wash_yaw: float = rud_rad * 0.85 * rev_atten
			_prop_wash_yaw = lerpf(_prop_wash_yaw, target_wash_yaw, clampf(dt * 6.0, 0.0, 1.0))
			var target_len_s: float = lerpf(0.38, 1.42, clampf(prop_wash_pwr * 0.62 + spd_ratio * 0.52, 0.0, 1.0))
			_prop_wash_len_scale = lerpf(_prop_wash_len_scale, target_len_s, clampf(dt * 3.8, 0.0, 1.0))
			var width_s: float = lerpf(0.86, 1.12, spd_ratio)
			_prop_wash_mi.scale = Vector3(width_s, 1.0, _prop_wash_len_scale)

			var stern_wx: float = global_position.x - fwd2.x * 40.5
			var stern_wz: float = global_position.z - fwd2.y * 40.5
			var stern_wave_y: float = 0.0
			var stern_n := Vector3.UP
			if OceanPhysics != null:
				if OceanPhysics.has_method("sample_wave_height"):
					stern_wave_y = float(OceanPhysics.sample_wave_height(stern_wx, stern_wz))
				if OceanPhysics.has_method("sample_wave_normal"):
					stern_n = OceanPhysics.sample_wave_normal(stern_wx, stern_wz, 4.5)
			var local_wash_y: float = clampf(0.18 + (stern_wave_y - global_position.y) + 40.5 * sin(_pitch_rad), -2.6, 2.8)
			_prop_wash_mi.position = Vector3(0.0, local_wash_y, 40.5)
			var wash_yaw_world: float = _yaw + _prop_wash_yaw
			var wash_aft_xz := Vector3(sin(wash_yaw_world), 0.0, cos(wash_yaw_world))
			var wash_right: Vector3 = stern_n.cross(wash_aft_xz)
			if wash_right.length_squared() < 1e-6:
				wash_right = Vector3(cos(wash_yaw_world), 0.0, -sin(wash_yaw_world))
			else:
				wash_right = wash_right.normalized()
			var wash_aft: Vector3 = wash_right.cross(stern_n).normalized()
			var world_wash_basis := Basis(wash_right, stern_n, wash_aft)
			var local_wash_basis: Basis = global_transform.basis.orthonormalized().transposed() * world_wash_basis
			_prop_wash_mi.rotation = local_wash_basis.get_euler(EULER_ORDER_ZXY)

			_prop_wash_scroll = fposmod(_prop_wash_scroll + dt * (0.80 + spd_abs * 0.22 + prop_wash_pwr * 1.40), 100.0)
			if _prop_wash_mat != null:
				var day_f: float = float(_game_state.day_factor) if _game_state != null else 0.85
				var lc: Color = _game_state.light_color if _game_state != null else Color(1.0, 0.92, 0.78)
				var storm_f: float = float(_game_state.storm_factor) if _game_state != null else 0.0
				_prop_wash_mat.set_shader_parameter(PARAM_PW_INTENSITY, _prop_wash_intensity)
				_prop_wash_mat.set_shader_parameter(PARAM_PW_SCROLL, _prop_wash_scroll)
				_prop_wash_mat.set_shader_parameter(PARAM_PW_FLOW_DIR, -0.6 if reversing else 1.0)
				_prop_wash_mat.set_shader_parameter(PARAM_PW_RUDDER, rud_norm * rev_atten)
				_prop_wash_mat.set_shader_parameter(PARAM_PW_DAY_FACTOR, day_f)
				_prop_wash_mat.set_shader_parameter(PARAM_PW_SUN_COLOR, lc)
				_prop_wash_mat.set_shader_parameter(PARAM_PW_STORM_FACTOR, storm_f)

	# 3. 3D Bow Wave Mustache + Hull Collars + 2-Tier Bow Slam Spray (0 DC when moored/stopped!)
	if _bow_wave_vfx != null and is_instance_valid(_bow_wave_vfx):
		var slam_strength: float = 0.0
		if _speed_mps >= 0.0:
			var wave_h: float = float(_game_state.wave_height) if _game_state != null else 0.62
			var fwd_ratio: float = clampf(_speed_mps / MAX_FORWARD_MPS, 0.0, 1.0)
			var heave_plunge: float = maxf(0.0, -_heave_vel) * 0.22 * fwd_ratio
			var sea_chop: float = fwd_ratio * maxf(0.0, wave_h - 0.55) * 0.28
			var enc_boost: float = 0.0
			if _bow_encounter > 0.55 and _speed_mps > 1.0 and not _is_moored_at_berth:
				enc_boost = clampf((_bow_encounter - 0.55) / 0.45, 0.0, 1.0) * clampf(fwd_ratio, 0.25, 1.0) * 0.60
			slam_strength = clampf(_bow_slam_factor + heave_plunge + sea_chop + enc_boost, 0.0, 1.8)
		var fwd_n: Vector2 = fwd2.normalized() if fwd2.length_squared() > 1e-6 else Vector2(0.0, -1.0)
		var vfx_bow_enc: float = 0.5
		if OceanPhysics != null and OceanPhysics.wind_dir.length_squared() > 1e-6:
			vfx_bow_enc = clampf(0.5 - 0.5 * fwd_n.dot(OceanPhysics.wind_dir), 0.0, 1.0)
		var hull_y: float = global_position.y
		var pitch_sin: float = sin(_pitch_rad)
		var bow_world_y: float = hull_y + 34.0 * pitch_sin
		var stern_world_y: float = hull_y - 34.0 * pitch_sin
		var bow_submerge: float = 0.0 if _is_moored_at_berth else maxf(0.0, h_bow - bow_world_y)
		var wind_side_signed: float = right2.dot(GameState.wind_dir_xz) if GameState != null else 0.0
		var roll_slope_local: float = clampf(wave_roll_slope - sin(_roll_rad), -0.45, 0.45)
		var hull_wave_profile: Vector4 = Vector4.ZERO
		if not _is_moored_at_berth:
			hull_wave_profile = Vector4(
				h_bow - bow_world_y,
				h_mid - hull_y,
				h_stern - stern_world_y,
				roll_slope_local
			)
		_bow_wave_vfx.update_vfx(
			dt,
			_speed_mps,
			drift_rad,
			slam_strength,
			not _is_moored_at_berth,
			vfx_bow_enc,
			bow_submerge,
			wind_side_signed,
			0.0,
			hull_wave_profile
		)


# ==============================================================================
# MARINE OBSTACLE AVOIDANCE (Truong Sa Piers, HQ-183, Molniya, Drydock, Breakwater, Islands & DK1)
# Keeps CSB 8002's own berth (236.5, 58.0) 100% navigable departing South (+Z)!
# ==============================================================================
func _resolve_nav_boundaries(prev_xz: Vector2, next_xz: Vector2) -> Vector2:
	# 3-Point Hull Collision Check (Center, Bow +32m, Stern -32m along ship heading)
	# Prevents reversing hard into Main Naval Pier 1 or grazing piers with bow/stern overhang!
	var p := _push_point_out_obstacles(next_xz)
	var fwd2 := Vector2(-sin(_yaw), -cos(_yaw))
	var bow_pt := p + fwd2 * 32.0
	var bow_pushed := _push_point_out_obstacles(bow_pt)
	p += (bow_pushed - bow_pt)
	var stern_pt := p - fwd2 * 32.0
	var stern_pushed := _push_point_out_obstacles(stern_pt)
	p += (stern_pushed - stern_pt)
	p = _push_point_out_obstacles(p)

	if p.distance_squared_to(next_xz) > 0.005:
		var moved := p.distance_to(prev_xz)
		if moved < 0.02:
			_speed_mps *= 0.72
		else:
			_speed_mps *= 0.96
		if _hydro != null:
			_hydro.sway_mps *= 0.45
			if not (autopilot_mission and _ap_phase == 2 and (_ap_mode == "return" or _ap_mode == "gps")):
				_hydro.yaw_rate *= 0.55
			_hydro.surge_mps = _speed_mps
			var right2 := Vector2(cos(_yaw), -sin(_yaw))
			_hydro.world_vel_xz = fwd2 * _hydro.surge_mps + right2 * _hydro.sway_mps
	return p


func _push_point_out_obstacles(pt: Vector2) -> Vector2:
	var p := pt
	if _ocean_physics != null:
		var island_t: float = _ocean_physics.get_normalized_island_t(p.x, p.y)
		if island_t < 1.18:
			var island_c: Vector2 = _ocean_physics.ISLAND_CENTER
			var rel := p - island_c
			var ang := atan2(rel.y, rel.x)
			var min_r: float = float(_ocean_physics.truong_sa_shore_radius(ang)) * 1.185
			p = island_c + rel.normalized() * min_r

	# Main Naval Pier 1 + Extended Naval Spine [10..250, -10..6]
	p = _push_out_rect(p, 2.0, 258.0, -18.0, 16.5)
	# Finger Pier 2 solid concrete (v14.0.0: x0=139.0 clears Kilo 636 HQ-182 berth at X=133.5!) [139..166, 6..110]
	p = _push_out_rect(p, 139.0, 166.0, 6.0, 110.0)
	# Finger Pier 3 solid concrete (Molniya 378 removed in v11.0.0; leaves CSB 8005 & CSB 8002 berths clear!)
	p = _push_out_rect(p, 202.0, 234.0, 6.0, 114.0)
	# Zone B Heavy Technical Apron [250..354, -14..14]
	p = _push_out_rect(p, 246.0, 362.0, -22.0, 22.0)
	# Floating Drydock + Molniya 375 [292..314, 14..96]
	p = _push_out_rect(p, 282.0, 324.0, 14.0, 106.0)
	# Expanded SE Breakwater [346..362, -14..118] + South Harbor Spur [322..362, 110..124]
	p = _push_out_rect(p, 336.0, 374.0, -22.0, 134.0)
	p = _push_out_rect(p, 312.0, 374.0, 102.0, 134.0)
	# Flagship Approach Trestle [354..402, -10..4] & Relocated Outer Deepwater Frigate Pier HQ-179 [402..420, -10..150] (x1=428 keeps HQ-179 berth x=433 unobstructed!)
	p = _push_out_rect(p, 346.0, 410.0, -18.0, 12.0)
	p = _push_out_rect(p, 394.0, 428.0, -18.0, 158.0)
	# South Naval Causeway [6..22, -108..-10]
	p = _push_out_rect(p, -2.0, 30.0, -118.0, -4.0)
	# Mainland Port [-118..-12, -56..-22] & East Express Floating Pier [-16.9..-9.5, -36.5..-25.0]
	p = _push_out_rect(p, -120.0, -10.0, -58.0, -20.0)
	p = _push_out_rect(p, -26.9, 0.5, -46.5, -15.0)
	# SW Fishing Lock [-298..-138, -144..-30]
	p = _push_out_rect(p, -300.0, -136.0, -146.0, -28.0)

	# 6 Offshore Satellite Islands (oval shorelines + cutter draft margin, zero-alloc inline checks!)
	p = _push_out_ellipse(p, Vector2(-720.0, -1650.0), 124.0, 94.0)  # Song Tu Tay
	p = _push_out_ellipse(p, Vector2(1320.0, 340.0), 110.0, 82.0)    # Sinh Ton
	p = _push_out_ellipse(p, Vector2(-1350.0, -280.0), 118.0, 88.0)  # Nam Yet
	p = _push_out_ellipse(p, Vector2(2850.0, -2450.0), 213.0, 163.0) # Dao Da Lon
	p = _push_out_ellipse(p, Vector2(-2950.0, 1450.0), 143.0, 110.0) # Dao Da Tay
	p = _push_out_ellipse(p, Vector2(3250.0, 2150.0), 126.0, 100.0)  # Dao An Bang

	# DK1/15 offshore steel pilings
	var dk_rel := p - DK1_CENTER
	var dk_dist := dk_rel.length()
	if dk_dist < 52.0 and dk_dist > 0.001:
		p = DK1_CENTER + (dk_rel / dk_dist) * 52.0

	# Oil Rig Dai Hung-TS steel jacket pilings (r = 52.0m), FSO Truong Sa-01 (r = 66.0m), SPM Buoy (r = 20.0m) & dynamic PSV (r = 34.0m)
	var rig_rel := p - OIL_RIG_CENTER
	var rig_dist := rig_rel.length()
	if rig_dist < 52.0:
		var rig_n := (rig_rel / rig_dist) if rig_dist > 0.001 else Vector2(-1.0, 0.0)
		p = OIL_RIG_CENTER + rig_n * 52.0
	var fso_rel := p - FSO_CENTER
	var fso_dist := fso_rel.length()
	if fso_dist < 61.0:
		var fso_n := (fso_rel / fso_dist) if fso_dist > 0.001 else Vector2(-1.0, 0.0)
		p = FSO_CENTER + fso_n * 61.0
	var spm_rel := p - FSO_SPM_CENTER
	var spm_dist := spm_rel.length()
	if spm_dist < 15.5:
		var spm_n := (spm_rel / spm_dist) if spm_dist > 0.001 else Vector2(-1.0, 0.0)
		p = FSO_SPM_CENTER + spm_n * 15.5
	var psv_xz := _get_psv_xz()
	if is_finite(psv_xz.x):
		var psv_rel := p - psv_xz
		var psv_dist := psv_rel.length()
		if psv_dist < 34.0:
			var psv_n := (psv_rel / psv_dist) if psv_dist > 0.001 else Vector2(-1.0, 0.0)
			p = psv_xz + psv_n * 34.0

	# Shared ship-to-ship collision avoidance via OceanPhysics Contract #1
	if not _is_moored_at_berth and _ocean_physics != null and _ocean_physics.has_method("push_out_other_ships"):
		p = _ocean_physics.push_out_other_ships("csb8002", p, HALF_BEAM_M + 0.55)

	# World outer patrol radius (Wave 2 13.6 km ocean envelope)
	var r := p.length()
	if r > 6800.0:
		p = p * (6800.0 / r)
	return p


func _get_psv_xz() -> Vector2:
	if _cached_psv == null or not is_instance_valid(_cached_psv):
		_psv_lookup_t -= 0.0167
		if _psv_lookup_t <= 0.0:
			_psv_lookup_t = 1.5
			var tree := get_tree()
			if tree != null:
				var node := tree.get_first_node_in_group("psv_supply_vessel")
				if node is Node3D:
					_cached_psv = node as Node3D
	if _cached_psv != null and is_instance_valid(_cached_psv):
		return Vector2(_cached_psv.global_position.x, _cached_psv.global_position.z)
	return Vector2(INF, INF)


func _push_out_ellipse(p: Vector2, ic: Vector2, irx: float, irz: float) -> Vector2:
	var d: Vector2 = p - ic
	var norm_e := Vector2(d.x / irx, d.y / irz)
	var el: float = norm_e.length()
	if el < 1.0 and el > 0.0001:
		var push_n: Vector2 = norm_e / el
		return ic + Vector2(push_n.x * irx, push_n.y * irz)
	return p


func _push_out_rect(p: Vector2, x0: float, x1: float, z0: float, z1: float) -> Vector2:
	if p.x > x0 and p.x < x1 and p.y > z0 and p.y < z1:
		var dl := p.x - x0
		var dr := x1 - p.x
		var dn := p.y - z0
		var ds := z1 - p.y
		var m := minf(minf(dl, dr), minf(dn, ds))
		if m == dl:
			return Vector2(x0, p.y)
		elif m == dr:
			return Vector2(x1, p.y)
		elif m == dn:
			return Vector2(p.x, z0)
		else:
			return Vector2(p.x, z1)
	return p


func _resolve_phys_ops(dt: float = 0.0) -> Node:
	if _phys_ops_dir != null and is_instance_valid(_phys_ops_dir):
		return _phys_ops_dir
	if dt <= 0.0:
		_phys_ops_dir = get_node_or_null("/root/PhysicalOperationsDirector")
		return _phys_ops_dir
	_po_lookup_accum += dt
	if _po_lookup_accum >= 1.0:
		_po_lookup_accum = 0.0
		_phys_ops_dir = get_node_or_null("/root/PhysicalOperationsDirector")
	return _phys_ops_dir


func _log_navy_quiet(msg: String) -> void:
	if _daily_life_dir == null or not is_instance_valid(_daily_life_dir):
		_daily_life_dir = get_node_or_null("/root/DailyLifeDirector")
	if _daily_life_dir != null and is_instance_valid(_daily_life_dir) and _daily_life_dir.has_method("add_command_log"):
		_daily_life_dir.call("add_command_log", "navy", msg, false)


func _get_active_intruder_vessel(dt: float = 0.0) -> Node3D:
	var po := _resolve_phys_ops(dt)
	if po == null or not po.has_method("get_intruder_vessel"):
		return null
	var iv: Variant = po.call("get_intruder_vessel")
	if iv is Node3D and is_instance_valid(iv):
		var node := iv as Node3D
		var is_live := (int(node.call("get_state")) != 0) if node.has_method("get_state") else (node.has_method("is_active") and bool(node.call("is_active")))
		if is_live:
			return node
	return null


func _rebuild_deter_route(cur: Vector2, goal_xz: Vector2) -> void:
	var route: Array[Vector2] = []
	var near_slip := (cur.y < 148.0 and cur.x > 210.0 and cur.x < 295.0)
	var start_pt := cur
	if near_slip:
		route.append(Vector2(236.5, 175.0))
		start_pt = Vector2(236.5, 175.0)
	var safe_goal := goal_xz
	if _ocean_physics != null and _ocean_physics.has_method("clamp_marine_destination"):
		safe_goal = _ocean_physics.call("clamp_marine_destination", goal_xz, false) as Vector2
	if _ocean_physics != null and _ocean_physics.has_method("build_safe_marine_route"):
		var seg: Array = _ocean_physics.call("build_safe_marine_route", start_pt, safe_goal, false)
		for pt_v: Variant in seg:
			if pt_v is Vector2:
				var pt := pt_v as Vector2
				if route.is_empty() or route[route.size() - 1].distance_squared_to(pt) > 25.0:
					route.append(pt)
	if route.is_empty():
		route.append(safe_goal)
	_ap_route = route
	_ap_wp_idx = 0


# ==============================================================================
# XO AUTOPILOT ("patrol", "dk1", "rescue", "deter_intruder", "return")
# ==============================================================================
func start_autopilot_patrol(mode: String = "patrol") -> void:
	var m := mode.to_lower()
	_ap_seaward_turn_sign = 0.0
	if _ap_deter_wc_auto and m != "deter_intruder":
		_wc_active_l = false
		_wc_active_r = false
		_ap_deter_wc_auto = false
	if m == "stop" or m == "off" or m == "cancel":
		autopilot_mission = false
		_ap_mode = ""
		_ap_phase = 0
		_use_throttle_override = false
		_throttle_override = 0.0
		_touch_rudder = 0.0
		_ap_mission_label = "Tắt Tự Lái"
		if _is_controlling:
			vessel_announcement.emit("[HẠM ĐỘI] Đã tắt chế độ Thuyền Phó Tự Lái trên tàu CSB 8002.")
		else:
			_log_navy_quiet("[CSB 8002] Đã tắt chế độ Thuyền Phó Tự Lái.")
		return

	if m == "return":
		var tree := get_tree()
		if tree != null:
			var fleet_mgr := tree.get_first_node_in_group("fleet_command_manager")
			if fleet_mgr != null and fleet_mgr.has_method("clear_ship_orders"):
				fleet_mgr.call("clear_ship_orders", "csb8002")

	_ap_mode = m
	_ap_timer = 0.0
	_ap_deter_repath_accum = 0.0
	_rescue_arrival_announced = false
	_use_throttle_override = false
	_throttle_override = 0.0
	_touch_rudder = 0.0
	autopilot_mission = true
	var cur := Vector2(global_position.x, global_position.z)
	var near_berth := cur.distance_to(Vector2(BERTH_POS.x, BERTH_POS.z)) < 45.0

	match m:
		"deter_intruder":
			_ap_mission_label = "Xua Đuổi Tàu Lạ 4601"
			_ap_deter_wc_auto = false
			var intruder := _get_active_intruder_vessel(0.0)
			var goal_xz := OIL_RIG_CENTER
			if intruder != null:
				var i_pos: Vector3 = intruder.call("get_world_pos") as Vector3 if intruder.has_method("get_world_pos") else intruder.global_position
				goal_xz = Vector2(i_pos.x, i_pos.z)
			_rebuild_deter_route(cur, goal_xz)
			_ap_phase = 1 if _is_moored_at_berth else 2
			if _is_controlling:
				vessel_announcement.emit("[HẠM ĐỘI] Thuyền Phó AI: Xuất kích cắt mũi và phun vòi rồng cao áp xua đuổi Tàu lạ 4601!")
			else:
				_log_navy_quiet("[CSB 8002] Xuất kích cắt mũi và phun vòi rồng cao áp xua đuổi Tàu lạ 4601.")
		"dk1":
			_ap_mission_label = "Hải Trình DK1/15"
			_ap_route = AUTOPILOT_DK1_WPS.duplicate()
			_ap_phase = 1 if _is_moored_at_berth else 2
			_ap_wp_idx = 0 if near_berth else _pick_nearest_wp(_ap_route, cur)
			if _is_controlling:
				vessel_announcement.emit("[HẠM ĐỘI] Thuyền Phó AI: Kéo còi rời cảng! CSB 8002 xuất kích ra Nhà Giàn DK1/15 (1555, 1315)!")
			else:
				_log_navy_quiet("[CSB 8002] Rời cảng tuần tra khu vực Nhà Giàn DK1/15.")
		"rescue":
			_ap_mission_label = "Cứu Hộ Ngoài Khơi"
			_ap_route = AUTOPILOT_RESCUE_WPS.duplicate()
			_ap_phase = 1 if _is_moored_at_berth else 2
			_ap_wp_idx = 0 if near_berth else _pick_nearest_wp(_ap_route, cur)
			if _is_controlling:
				vessel_announcement.emit("[CỨU HỘ] Thuyền Phó AI: CSB 8002 tăng tốc xuất kích cứu hộ tàu cá QNg-918 (-480, 140)!")
			else:
				_log_navy_quiet("[CSB 8002] Xuất kích hỗ trợ tàu cá ngoài khơi (-480, 140).")
		"return":
			_ap_mission_label = "Về Neo Cầu Cảng 3"
			if _is_moored_at_berth:
				autopilot_mission = false
				_ap_mode = ""
				_ap_phase = 0
				if _is_controlling:
					vessel_announcement.emit("[HẠM ĐỘI] Tàu CSB 8002 hiện đã neo đậu an toàn tại Cầu Cảng 3 Đông.")
				return
			_ap_wp_idx = 0
			var aligned_south := absf(angle_difference(_yaw, BERTH_YAW)) < 0.45
			var in_slip3 := cur.x >= 226.0 and cur.x <= 292.0 and cur.y >= 45.0 and cur.y <= 150.0
			if cur.distance_to(Vector2(BERTH_POS.x, BERTH_POS.z)) < 14.0 and aligned_south:
				_ap_route = []
				_ap_phase = 4
			elif in_slip3 and aligned_south:
				_ap_route = []
				_ap_phase = 6
			elif in_slip3:
				# Inside Slip 3 facing North/sideways: NEVER attempt a 180-deg turn via build_safe_marine_route in a 66m slip!
				# Back/clear straight South out to open staging (246.0, 162.0) in Phase 5, pivot bow South PI, then back into berth.
				_ap_route = [Vector2(246.0, 162.0)]
				_ap_phase = 5
			elif cur.y >= 148.0 and cur.y <= 186.0 and absf(cur.x - 254.0) <= 24.0:
				_ap_route = [Vector2(246.0, 162.0)]
				_ap_phase = 5
			else:
				_ap_route = _build_safe_return_route(cur)
				_ap_phase = 2
			if _is_controlling:
				vessel_announcement.emit("[HẠM ĐỘI] Thuyền Phó AI: CSB 8002 dàn hàng ngoài vùng trống & lùi đuôi cập Cầu Cảng 3 Đông (236.5, 58.0)!")
			else:
				_log_navy_quiet("[CSB 8002] Bắt đầu hành trình quay về cập Cầu Cảng 3 Đông.")
		_:
			_ap_mode = "patrol"
			_ap_mission_label = "Tuần Tra Trường Sa"
			_ap_route = AUTOPILOT_PATROL_WPS.duplicate()
			_ap_phase = 1 if _is_moored_at_berth else 2
			_ap_wp_idx = 0 if near_berth else _pick_nearest_wp(_ap_route, cur)
			if _is_controlling:
				vessel_announcement.emit("[HẠM ĐỘI] Thuyền Phó AI: Kéo còi xuất kích! CSB 8002 tuần tra vòng quanh Quần đảo Trường Sa (~33 km/h)!")
			else:
				_log_navy_quiet("[CSB 8002] Xuất kích tuần tra vòng quanh Quần đảo Trường Sa (~33 km/h).")

	if _ap_phase == 1:
		_play_ship_horn()


func start_gps_autopilot(target_xz: Vector2, label: String = "", emit_notice: bool = true) -> void:
	var cur := Vector2(global_position.x, global_position.z)
	var route: Array[Vector2] = []
	if _ocean_physics != null and _ocean_physics.has_method("build_safe_marine_route"):
		route = _ocean_physics.call("build_safe_marine_route", cur, target_xz, false)
	if route.is_empty():
		route = [target_xz]
	var final_wp := route[route.size() - 1]
	if _ap_deter_wc_auto:
		_wc_active_l = false
		_wc_active_r = false
		_ap_deter_wc_auto = false
	_ap_mode = "gps"
	_ap_silent = not emit_notice
	_ap_seaward_turn_sign = 0.0
	_ap_timer = 0.0
	_rescue_arrival_announced = false
	_use_throttle_override = false
	_throttle_override = 0.0
	_touch_rudder = 0.0
	autopilot_mission = true
	_ap_route = route
	_ap_wp_idx = 0
	_ap_phase = 1 if _is_moored_at_berth else 2
	_ap_mission_label = "Tự Lái GPS" if label.is_empty() else ("GPS: " + label)
	if _ap_phase == 1:
		_play_ship_horn()
	if emit_notice:
		var tag := ("[%s] " % label) if not label.is_empty() else ""
		if _is_controlling:
			vessel_announcement.emit("[CSB 8002] Thuyền Phó AI: Bắt đầu tự lái tới điểm định vị GPS %s(%.0f, %.0f)!" % [tag, final_wp.x, final_wp.y])
		else:
			_log_navy_quiet("[CSB 8002] Hành trình tự lái tới điểm GPS %s(%.0f, %.0f)." % [tag, final_wp.x, final_wp.y])


func command_goto_world_xz(target_xz: Vector2) -> void:
	var clamped_xz := target_xz
	if _ocean_physics != null and _ocean_physics.has_method("clamp_marine_destination"):
		clamped_xz = _ocean_physics.call("clamp_marine_destination", target_xz, false) as Vector2
	if autopilot_mission and _ap_mode == "gps" and _ap_phase == 2 and not _ap_route.is_empty():
		var cur_end := _ap_route[_ap_route.size() - 1]
		if cur_end.distance_to(clamped_xz) < 28.0:
			return
	if _is_moored_at_berth and not _is_controlling:
		_unmoor_vessel("")
	start_gps_autopilot(clamped_xz, "" if _is_controlling else "Đội Hình Hạm Đội", _is_controlling)
	if not _is_controlling:
		_ap_phase = 2


func is_rth_active() -> bool:
	return autopilot_mission and _ap_mode == "return"


func get_active_route_xz() -> PackedVector2Array:
	_ap_route_cache.clear()
	if not autopilot_mission or _is_moored_at_berth or _ap_phase == 0 or _ap_phase == 3:
		return _ap_route_cache
	var berth_xz := Vector2(BERTH_POS.x, BERTH_POS.z)
	if _ap_phase == 4 or _ap_phase == 6:
		_ap_route_cache.append(berth_xz)
		return _ap_route_cache
	if _ap_phase == 5:
		_ap_route_cache.append(Vector2(246.0, 162.0))
		_ap_route_cache.append(berth_xz)
		return _ap_route_cache
	for i: int in range(_ap_wp_idx, _ap_route.size()):
		_ap_route_cache.append(_ap_route[i])
	if _ap_mode == "return":
		_ap_route_cache.append(berth_xz)
	return _ap_route_cache


func update_gps_intercept_target(target_xz: Vector2, label: String = "") -> bool:
	if not autopilot_mission or _ap_mode != "gps":
		return false
	if _ap_phase != 2 and _ap_phase != 3:
		return false
	var cur := Vector2(global_position.x, global_position.z)
	if not _ap_route.is_empty():
		var last_wp := _ap_route[_ap_route.size() - 1]
		if last_wp.distance_to(target_xz) < 95.0 and _ap_phase == 2:
			return false
	var route: Array[Vector2] = []
	if _ocean_physics != null and _ocean_physics.has_method("build_safe_marine_route"):
		route = _ocean_physics.call("build_safe_marine_route", cur, target_xz, false)
	if route.is_empty():
		route = [target_xz]
	_ap_route = route
	_ap_wp_idx = 0
	_ap_phase = 2
	if not label.is_empty():
		_ap_mission_label = "GPS: " + label
	return true


func _build_safe_return_route(cur: Vector2) -> Array[Vector2]:
	var wps: Array[Vector2] = []
	# V6.6.0: Route via outer South alignment point (254, 255) outside OceanPhysics harbor clamp (z > 180)
	# then straight 95m North into open Pier 3 staging pocket (254, 160), eliminating tight 90-deg doglegs!
	var outer_align := Vector2(254.0, 255.0)
	var stage_pt := Vector2(254.0, 160.0)
	var in_south_corridor := (absf(cur.x - 254.0) <= 32.0 and cur.y >= 152.0 and cur.y <= 265.0)
	if in_south_corridor:
		wps.append(stage_pt)
		return wps

	if cur.distance_to(outer_align) > 35.0 and _ocean_physics != null and _ocean_physics.has_method("build_safe_marine_route"):
		var routed: Array[Vector2] = _ocean_physics.call("build_safe_marine_route", cur, outer_align, false)
		for wp in routed:
			if wp.distance_to(outer_align) > 22.0 and wp.distance_to(stage_pt) > 22.0:
				wps.append(wp)
	if wps.is_empty() or wps[wps.size() - 1].distance_to(outer_align) > 12.0:
		wps.append(outer_align)
	wps.append(stage_pt)
	return wps


func _pick_nearest_wp(route: Array[Vector2], cur: Vector2) -> int:
	if route.size() <= 1:
		return 0
	var best_i := 0
	var best_d := INF
	for i in range(route.size()):
		var d := cur.distance_to(route[i])
		if d < best_d:
			best_d = d
			best_i = i
	if best_d < 35.0 and best_i + 1 < route.size():
		best_i += 1
	return best_i


func _step_xo_temp_hold(dt: float) -> void:
	## Executive Officer (XO) temporary course & speed hold while Commander operates Flycam.
	## Automatically steers clear of Truong Sa island, piers, satellite islands & DK1 120m ahead via OceanPhysics!
	if _is_moored_at_berth:
		_speed_mps = 0.0
		_active_throttle = 0.0
		_rudder = lerpf(_rudder, 0.0, clampf(dt * 4.0, 0.0, 1.0))
		if _hydro != null:
			_hydro.reset_motion(false)
		return

	var cur_xz := Vector2(global_position.x, global_position.z)
	var dir_sign := -1.0 if _xo_hold_speed_mps < -0.2 else 1.0
	var probe_yaw := _xo_hold_yaw if dir_sign >= 0.0 else wrapf(_xo_hold_yaw + PI, -PI, PI)

	if _is_xo_heading_obstructed(cur_xz, probe_yaw):
		# Search smallest deviation clear course left/right (preferring seaward side from OceanPhysics clamp)
		var best_yaw := _xo_hold_yaw
		var found_clear := false
		for i_off: int in range(XO_AVOID_DEG_OFFSETS.size()):
			var deg_off: float = XO_AVOID_DEG_OFFSETS[i_off]
			var cand_probe := wrapf(probe_yaw + deg_to_rad(deg_off), -PI, PI)
			if not _is_xo_heading_obstructed(cur_xz, cand_probe):
				best_yaw = cand_probe if dir_sign >= 0.0 else wrapf(cand_probe + PI, -PI, PI)
				found_clear = true
				break
		if found_clear:
			var steer_step := angle_difference(_xo_hold_yaw, best_yaw)
			_xo_hold_yaw = wrapf(_xo_hold_yaw + clampf(steer_step, -0.58 * dt, 0.58 * dt), -PI, PI)
		else:
			_xo_hold_yaw = wrapf(_xo_hold_yaw + 0.45 * dt, -PI, PI)

	var yaw_err := angle_difference(_yaw, _xo_hold_yaw)
	var fwd2 := Vector2(-sin(_yaw), -cos(_yaw))
	var right2 := Vector2(cos(_yaw), -sin(_yaw))
	var wave_orb_slope := Vector4.ZERO
	var yaw_broach := 0.0
	var bow_enc := 0.0
	if _has_ocean_wave_forces:
		var wf: Dictionary = _ocean_physics.sample_vessel_wave_forces_4pt(cur_xz, fwd2, right2, 34.0, 5.6)
		wave_orb_slope = Vector4(float(wf["orb_vx"]), float(wf["orb_vz"]), float(wf["slope_x"]), float(wf["slope_z"]))
		yaw_broach = float(wf["yaw_broach_torque"])
		bow_enc = float(wf["bow_encounter"])
	elif _has_ocean_orb_slope:
		wave_orb_slope = _ocean_physics.sample_wave_orbital_and_slope(cur_xz.x, cur_xz.y)
	var calm_factor: float = float(_ocean_physics.get_ocean_calm_factor(cur_xz.x, cur_xz.y)) if _has_ocean_calm else 1.0
	_bow_encounter = bow_enc

	if _hydro != null:
		var ap_steer: float
		var hold_thr: float
		if dir_sign >= 0.0:
			ap_steer = _hydro.compute_pd_rudder(yaw_err, 1.45, 1.85)
			var spd_r := clampf(_xo_hold_speed_mps / MAX_FORWARD_MPS, 0.0, 1.0)
			var ff_t := spd_r * spd_r * 0.85 + spd_r * 0.15
			hold_thr = clampf(ff_t + (_xo_hold_speed_mps - _speed_mps) * 0.22, 0.0, 1.0)
		else:
			ap_steer = clampf(yaw_err * 1.10 - _hydro.yaw_rate * 1.35, -0.75, 0.75)
			var rev_r := clampf(absf(_xo_hold_speed_mps) / MAX_REVERSE_MPS, 0.0, 1.0)
			var ff_r := -(rev_r * rev_r * 0.85 + rev_r * 0.15)
			hold_thr = clampf(ff_r + (_xo_hold_speed_mps - _speed_mps) * 0.25, -1.0, 0.0)
		_active_throttle = hold_thr
		var wind_vel_xz: Vector2 = (GameState.wind_dir_xz * (GameState.wind_speed_kmh * GameState.KMH_TO_MPS)) if GameState != null else Vector2.ZERO
		var wave_h_norm: float = clampf(GameState.wave_height / 2.2, 0.0, 2.0) if GameState != null else -1.0
		_hydro.set_external_wind_wave(wind_vel_xz, yaw_broach, bow_enc, _is_moored_at_berth, wave_h_norm)
		_hydro.step(dt, hold_thr, ap_steer, fwd2, right2, wave_orb_slope, _bow_slam_factor, calm_factor)
		_yaw = wrapf(_yaw + _hydro.yaw_rate * dt, -PI, PI)
		_speed_mps = _hydro.surge_mps
		_rudder = _hydro.get_rudder_norm()
		var next_xz := cur_xz + _hydro.world_vel_xz * dt
		var safe_xz := _resolve_nav_boundaries(cur_xz, next_xz)
		global_position.x = safe_xz.x
		global_position.z = safe_xz.y
	else:
		_rudder = lerpf(_rudder, clampf(-yaw_err * 1.35 * dir_sign, -1.0, 1.0), clampf(dt * 4.0, 0.0, 1.0))
		_yaw = wrapf(_yaw + clampf(yaw_err, -0.38 * dt, 0.38 * dt), -PI, PI)
		_speed_mps = move_toward(_speed_mps, _xo_hold_speed_mps, 2.2 * dt)
		var next_xz := cur_xz + fwd2 * _speed_mps * dt
		var safe_xz := _resolve_nav_boundaries(cur_xz, next_xz)
		global_position.x = safe_xz.x
		global_position.z = safe_xz.y


func _is_xo_heading_obstructed(origin_xz: Vector2, heading_yaw: float) -> bool:
	var fwd2 := Vector2(-sin(heading_yaw), -cos(heading_yaw))
	for i_d: int in range(XO_PROBE_DISTS.size()):
		var dist_m: float = XO_PROBE_DISTS[i_d]
		var probe := origin_xz + fwd2 * dist_m
		if _ocean_physics != null and _ocean_physics.has_method("clamp_marine_destination"):
			var safe_pt: Vector2 = _ocean_physics.call("clamp_marine_destination", probe, false)
			if safe_pt.distance_squared_to(probe) > 2.25:
				return true
		else:
			var pushed := _push_point_out_obstacles(probe)
			if pushed.distance_squared_to(probe) > 2.25:
				return true
	return false


func _step_ai_autopilot(dt: float) -> void:
	if _ap_phase == 1:
		# Departure line-slip pause (1.6s) after ship horn blast
		_ap_timer += dt
		_active_throttle = 0.0
		_speed_mps = move_toward(_speed_mps, 0.0, 2.5 * dt)
		if _hydro != null:
			_hydro.damp_lateral_and_yaw(dt, 6.0)
			_hydro.surge_mps = _speed_mps
			_hydro.prop_wash_strength = 0.0
			_hydro.target_turn_heel_rad = lerpf(_hydro.target_turn_heel_rad, 0.0, clampf(dt * 5.0, 0.0, 1.0))
		if _ap_timer >= 1.6:
			_ap_phase = 2
			_unmoor_vessel("")
		return

	if _ap_phase == 2:
		if _is_moored_at_berth:
			_unmoor_vessel("")
		if _ap_mode == "deter_intruder":
			_step_deter_intruder_autopilot(dt)
			return
		if _ap_route.is_empty():
			_ap_route = AUTOPILOT_PATROL_WPS.duplicate()
		var cur := Vector2(global_position.x, global_position.z)
		var wp := _ap_route[clampi(_ap_wp_idx, 0, _ap_route.size() - 1)]
		var to_wp := wp - cur
		var dist := to_wp.length()

		var is_last := (_ap_wp_idx >= _ap_route.size() - 1)
		if _ap_mode == "return" and is_last:
			if dist < 28.0 or (cur.y >= 152.0 and cur.y <= 186.0 and absf(cur.x - 254.0) <= 24.0):
				_ap_phase = 5
				return
		var reach_r := 28.0 if (_ap_mode == "return" and is_last) else (22.0 if (_ap_mode == "gps" and is_last) else 30.0)
		if dist < reach_r:
			_ap_wp_idx += 1
			_ap_seaward_turn_sign = 0.0
			if _ap_wp_idx >= _ap_route.size():
				if _ap_mode == "patrol":
					_ap_wp_idx = 1  # Continuous dignified perimeter patrol loop around Truong Sa!
					_log_navy_quiet("[CSB 8002] Tiếp tục vòng tuần tra chu vi Quần đảo Trường Sa.")
				elif _ap_mode == "dk1":
					_ap_wp_idx = 3  # Continuous wide patrol circle around DK1/15!
					_log_navy_quiet("[CSB 8002] Đã tới vùng biển Nhà Giàn DK1/15 - duy trì vòng tuần tra bảo vệ.")
				elif _ap_mode == "gps":
					_ap_phase = 3
					_ap_mission_label = "Giữ Vị Trí GPS"
					if not _ap_silent and _is_controlling:
						vessel_announcement.emit("[CSB 8002] Đã tới điểm định vị GPS! Tàu giảm tốc về 0 km/h và giữ vị trí an toàn.")
					elif not _ap_silent:
						_log_navy_quiet("[CSB 8002] Đã tới điểm định vị GPS và giữ vị trí an toàn.")
					return
				elif _ap_mode == "rescue":
					_ap_phase = 3
					if not _rescue_arrival_announced:
						_rescue_arrival_announced = true
						if _is_controlling:
							vessel_announcement.emit("[CỨU HỘ] CSB 8002 đã tiếp cận tàu cá QNg-918 (-480, 140)! Có thể dùng Vòi Rồng hoặc cử Trực Thăng SAR cứu hộ!")
						else:
							_log_navy_quiet("[CSB 8002] Đã tiếp cận tàu cá QNg-918 (-480, 140) ngoài khơi.")
						_resolve_rescue_on_arrival()
					return
				elif _ap_mode == "return":
					_ap_phase = 5
					return
			wp = _ap_route[clampi(_ap_wp_idx, 0, _ap_route.size() - 1)]
			to_wp = wp - cur
			dist = to_wp.length()
			is_last = (_ap_wp_idx >= _ap_route.size() - 1)

		var desired_yaw := atan2(-to_wp.x, -to_wp.y)
		var raw_yaw_err := angle_difference(_yaw, desired_yaw)
		var yaw_err := raw_yaw_err
		var fwd2 := Vector2(-sin(_yaw), -cos(_yaw))
		var right2 := Vector2(cos(_yaw), -sin(_yaw))
		# Hysteresis-latched seaward turn direction (eliminates +-165.5 deg rudder chatter & Z=360 boundary flip!)
		if _ap_mode == "return" and (cur.y < 360.0 or (_ap_seaward_turn_sign != 0.0 and cur.y < 410.0)):
			if _ap_seaward_turn_sign != 0.0:
				if absf(raw_yaw_err) < 0.85:
					_ap_seaward_turn_sign = 0.0
				else:
					if _ap_seaward_turn_sign > 0.0 and yaw_err < 0.0:
						yaw_err += TAU
					elif _ap_seaward_turn_sign < 0.0 and yaw_err > 0.0:
						yaw_err -= TAU
			elif absf(raw_yaw_err) > 2.2:
				if right2.y > 0.0:
					_ap_seaward_turn_sign = -1.0  # Starboard points South (+Z, seaward) -> CW turn
				elif right2.y < 0.0:
					_ap_seaward_turn_sign = 1.0   # Port points South (+Z, seaward) -> CCW turn
				else:
					_ap_seaward_turn_sign = 1.0 if raw_yaw_err >= 0.0 else -1.0
				if _ap_seaward_turn_sign > 0.0 and yaw_err < 0.0:
					yaw_err += TAU
				elif _ap_seaward_turn_sign < 0.0 and yaw_err > 0.0:
					yaw_err -= TAU
		else:
			_ap_seaward_turn_sign = 0.0

		var abs_yaw_err := absf(yaw_err)
		# Cruising ~9.8 m/s (~35 km/h) during patrol/DK1, ~10.8 m/s (~39 km/h) on GPS, brisk 12.2 m/s on rescue, controlled harbor return
		var cruise_spd := 10.8 if _ap_mode == "gps" else (9.8 if _ap_mode != "rescue" else 12.2)
		var max_thr := 0.84 if _ap_mode == "gps" else (0.92 if _ap_mode == "rescue" else 0.74)
		var brake_dist := 110.0
		if _ap_mode == "gps":
			brake_dist = 110.0 if is_last else 85.0
		elif _ap_mode == "return":
			max_thr = 0.80
			if cur.y < 320.0 and cur.x > 40.0 and cur.x < 440.0:
				max_thr = 0.62
			if is_last and dist < 110.0:
				max_thr = 0.56
			elif _ap_wp_idx == _ap_route.size() - 2 and dist < 95.0:
				max_thr = 0.62

		var wave_orb_slope := Vector4.ZERO
		var yaw_broach := 0.0
		var bow_enc := 0.0
		if _has_ocean_wave_forces:
			var wf: Dictionary = _ocean_physics.sample_vessel_wave_forces_4pt(cur, fwd2, right2, 34.0, 5.6)
			wave_orb_slope = Vector4(float(wf["orb_vx"]), float(wf["orb_vz"]), float(wf["slope_x"]), float(wf["slope_z"]))
			yaw_broach = float(wf["yaw_broach_torque"])
			bow_enc = float(wf["bow_encounter"])
		elif _has_ocean_orb_slope:
			wave_orb_slope = _ocean_physics.sample_wave_orbital_and_slope(cur.x, cur.y)
		var calm_factor: float = float(_ocean_physics.get_ocean_calm_factor(cur.x, cur.y)) if _has_ocean_calm else 1.0
		_bow_encounter = bow_enc

		if _hydro != null:
			var ap_steer := _hydro.compute_pd_rudder(yaw_err, 1.45, 1.85)
			var ap_throttle: float
			if _ap_mode == "return" or _ap_mode == "gps":
				ap_throttle = _hydro.compute_approach_throttle(dist, abs_yaw_err, max_thr, 0.08, brake_dist)
			else:
				var spd_r := clampf(cruise_spd / MAX_FORWARD_MPS, 0.0, 1.0)
				var ff_thr := spd_r * spd_r * 0.85 + spd_r * 0.15
				var spd_err := cruise_spd - _speed_mps
				var min_thr := -0.45 if spd_err < -1.0 else 0.0
				if abs_yaw_err > 1.05:
					ap_throttle = _hydro.compute_approach_throttle(dist, abs_yaw_err, max_thr, 0.08, brake_dist)
				else:
					ap_throttle = clampf(ff_thr + spd_err * 0.30, min_thr, 1.0)
			_active_throttle = ap_throttle
			var disable_env: bool = _is_moored_at_berth or (_ap_mode == "return" and (is_last or (cur.y < 320.0 and cur.x > 40.0 and cur.x < 440.0)))
			var wind_vel_xz: Vector2 = (GameState.wind_dir_xz * (GameState.wind_speed_kmh * GameState.KMH_TO_MPS)) if GameState != null else Vector2.ZERO
			var wave_h_norm: float = clampf(GameState.wave_height / 2.2, 0.0, 2.0) if GameState != null else -1.0
			_hydro.set_external_wind_wave(wind_vel_xz, yaw_broach, bow_enc, disable_env, wave_h_norm)
			_hydro.step(dt, ap_throttle, ap_steer, fwd2, right2, wave_orb_slope, _bow_slam_factor, calm_factor)
			var use_thruster := (_ap_mode == "return" or _ap_mode == "gps") or (abs_yaw_err > 1.05)
			if use_thruster and (abs_yaw_err > 0.35 or dist < 110.0):
				_hydro.apply_harbor_thruster_assist(yaw_err, dt, 0.34, 5.5)
				if abs_yaw_err > 0.70 and absf(_hydro.surge_mps) < 4.5:
					_hydro.sway_mps *= exp(-2.4 * dt)
					_hydro.world_vel_xz = fwd2 * _hydro.surge_mps + right2 * _hydro.sway_mps
			_yaw = wrapf(_yaw + _hydro.yaw_rate * dt, -PI, PI)
			_speed_mps = _hydro.surge_mps
			_rudder = _hydro.get_rudder_norm()
			var next_xz := cur + _hydro.world_vel_xz * dt
			var safe_xz := _resolve_nav_boundaries(cur, next_xz)
			global_position.x = safe_xz.x
			global_position.z = safe_xz.y
		else:
			_rudder = clampf(-yaw_err * 1.15, -1.0, 1.0)
			_yaw = wrapf(_yaw + clampf(yaw_err, -0.36 * dt, 0.36 * dt), -PI, PI)
			_speed_mps = move_toward(_speed_mps, cruise_spd, 2.4 * dt)
			var next_xz := cur + fwd2 * _speed_mps * dt
			var safe_xz := _resolve_nav_boundaries(cur, next_xz)
			global_position.x = safe_xz.x
			global_position.z = safe_xz.y
		return

	if _ap_phase == 3:
		# Holding station safely beside distressed fishing boat or GPS point
		_active_throttle = 0.0
		_speed_mps = move_toward(_speed_mps, 0.0, 2.2 * dt)
		_rudder = lerpf(_rudder, 0.0, clampf(dt * 3.0, 0.0, 1.0))
		if _hydro != null:
			_hydro.damp_lateral_and_yaw(dt, 6.0)
			_hydro.surge_mps = _speed_mps
			_hydro.rudder_rad = lerpf(_hydro.rudder_rad, 0.0, clampf(dt * 3.5, 0.0, 1.0))
			var fwd2 := Vector2(-sin(_yaw), -cos(_yaw))
			var right2 := Vector2(cos(_yaw), -sin(_yaw))
			_hydro.world_vel_xz = fwd2 * _hydro.surge_mps + right2 * _hydro.sway_mps
			_hydro.prop_wash_strength = 0.0
			_hydro.target_turn_heel_rad = lerpf(_hydro.target_turn_heel_rad, 0.0, clampf(dt * 4.5, 0.0, 1.0))
		return

	if _ap_phase == 5:
		# Step 5A: If still inside Slip 3 (Z < 152.0), back/clear straight South to (246.0, 162.0) WITHOUT turning sideways!
		var cur5 := Vector2(global_position.x, global_position.z)
		if cur5.y < 152.0:
			var facing_north := absf(angle_difference(_yaw, 0.0)) <= PI * 0.5
			var clear_yaw := 0.0 if facing_north else BERTH_YAW
			_yaw = lerp_angle(_yaw, clear_yaw, clampf(dt * 2.2, 0.0, 1.0))
			var clear_spd := -3.6 if facing_north else 3.6
			_speed_mps = move_toward(_speed_mps, clear_spd, 2.4 * dt)
			_active_throttle = clampf(_speed_mps / MAX_REVERSE_MPS, -0.75, 0.45)
			_rudder = lerpf(_rudder, 0.0, clampf(dt * 4.0, 0.0, 1.0))
			if _hydro != null:
				_hydro.damp_lateral_and_yaw(dt, 6.0)
				_hydro.surge_mps = _speed_mps
				_hydro.rudder_rad = lerpf(_hydro.rudder_rad, 0.0, clampf(dt * 4.5, 0.0, 1.0))
				var fwd2_c := Vector2(-sin(_yaw), -cos(_yaw))
				var right2_c := Vector2(cos(_yaw), -sin(_yaw))
				_hydro.world_vel_xz = fwd2_c * _hydro.surge_mps + right2_c * _hydro.sway_mps
				_hydro.prop_wash_strength = absf(_active_throttle)
				_hydro.target_turn_heel_rad = lerpf(_hydro.target_turn_heel_rad, 0.0, clampf(dt * 4.5, 0.0, 1.0))
			var next_cx := move_toward(cur5.x, 246.0, 2.2 * dt)
			var next_cz := move_toward(cur5.y, 162.0, 3.6 * dt)
			var safe_clear := _resolve_nav_boundaries(cur5, Vector2(next_cx, next_cz))
			global_position.x = safe_clear.x
			global_position.z = safe_clear.y
			return

		# Step 5B: Open-water staging south of Finger Pier 3 (Z >= 152.0) near (246.0, 162.0):
		# rotate bow cleanly South (BERTH_YAW = PI) via bow thruster + twin screws well outside Slip 3!
		_speed_mps = move_toward(_speed_mps, 0.0, 3.0 * dt)
		var yaw_err := angle_difference(_yaw, BERTH_YAW)
		_active_throttle = 0.22 if absf(yaw_err) > 0.10 else 0.0
		_rudder = clampf(-yaw_err * 0.9, -0.8, 0.8)
		_yaw = wrapf(_yaw + clampf(yaw_err, -0.44 * dt, 0.44 * dt), -PI, PI)
		if _hydro != null:
			_hydro.damp_lateral_and_yaw(dt, 6.0)
			_hydro.surge_mps = _speed_mps
			_hydro.rudder_rad = lerpf(_hydro.rudder_rad, _rudder * _hydro.max_rudder_rad, clampf(dt * 5.0, 0.0, 1.0))
			var fwd2 := Vector2(-sin(_yaw), -cos(_yaw))
			var right2 := Vector2(cos(_yaw), -sin(_yaw))
			_hydro.world_vel_xz = fwd2 * _hydro.surge_mps + right2 * _hydro.sway_mps
			_hydro.prop_wash_strength = _active_throttle
			_hydro.target_turn_heel_rad = lerpf(_hydro.target_turn_heel_rad, 0.0, clampf(dt * 4.5, 0.0, 1.0))
		var hold_x := move_toward(cur5.x, 246.0, 2.2 * dt)
		var target_hold_z := clampf(cur5.y, 158.0, 166.0)
		var hold_z := move_toward(cur5.y, target_hold_z, 2.2 * dt)
		var safe_stage := _resolve_nav_boundaries(cur5, Vector2(hold_x, hold_z))
		global_position.x = safe_stage.x
		global_position.z = safe_stage.y
		if absf(yaw_err) < 0.08 and absf(_speed_mps) < 0.8 and global_position.z >= 152.0:
			_ap_phase = 6
		return

	if _ap_phase == 6:
		# Controlled stern-first backing along (236.5, 118.0) -> (236.5, 58.0) parallel to Finger Pier 3!
		var cur := Vector2(global_position.x, global_position.z)
		var tgt_z := 118.0 if cur.y > 120.0 else BERTH_POS.z
		var dz := cur.y - BERTH_POS.z
		var rev_spd := -clampf(dz * 0.11, 1.2, 4.0)
		_speed_mps = move_toward(_speed_mps, rev_spd, 2.2 * dt)
		_active_throttle = clampf(_speed_mps / MAX_REVERSE_MPS, -1.0, 0.0)
		# Keep hull strictly aligned to BERTH_YAW (bow South) with gentle lateral alignment onto x = 236.5
		var lat_err := BERTH_POS.x - cur.x
		var corr_yaw := wrapf(BERTH_YAW - clampf(lat_err * 0.008, -0.09, 0.09), -PI, PI)
		_yaw = lerp_angle(_yaw, corr_yaw, clampf(dt * 2.2, 0.0, 1.0))
		_rudder = clampf(-lat_err * 0.08, -0.35, 0.35)
		if _hydro != null:
			_hydro.damp_lateral_and_yaw(dt, 6.0)
			_hydro.surge_mps = _speed_mps
			_hydro.rudder_rad = lerpf(_hydro.rudder_rad, _rudder * _hydro.max_rudder_rad, clampf(dt * 5.0, 0.0, 1.0))
			var fwd2 := Vector2(-sin(_yaw), -cos(_yaw))
			var right2 := Vector2(cos(_yaw), -sin(_yaw))
			_hydro.world_vel_xz = fwd2 * _hydro.surge_mps + right2 * _hydro.sway_mps
			_hydro.prop_wash_strength = absf(_active_throttle)
			_hydro.target_turn_heel_rad = lerpf(_hydro.target_turn_heel_rad, 0.0, clampf(dt * 5.0, 0.0, 1.0))
		var fwd := Vector3(-sin(_yaw), 0.0, -cos(_yaw))
		var next_x := lerpf(cur.x, BERTH_POS.x, clampf(dt * (1.1 if cur.y > 118.0 else 1.8), 0.0, 1.0))
		var next_z := move_toward(cur.y, BERTH_POS.z, clampf(absf(BERTH_POS.z - cur.y) * 0.14, 1.2, 4.0) * dt) if cur.y < BERTH_POS.z else maxf(BERTH_POS.z, cur.y + fwd.z * _speed_mps * dt)
		var safe_xz := _resolve_nav_boundaries(cur, Vector2(maxf(next_x, 236.2), next_z))
		global_position.x = safe_xz.x
		global_position.z = safe_xz.y
		if tgt_z <= BERTH_POS.z + 1.0 and cur.distance_to(Vector2(BERTH_POS.x, BERTH_POS.z)) < 9.5:
			_ap_phase = 4
		return

	if _ap_phase == 4:
		# Final precision berthing alignment onto Finger Pier 3 East (236.5, 0.0, 58.0) facing South (+Z = PI)
		_active_throttle = 0.0
		global_position.x = maxf(lerpf(global_position.x, BERTH_POS.x, clampf(dt * 1.8, 0.0, 1.0)), 236.2)
		global_position.z = lerpf(global_position.z, BERTH_POS.z, clampf(dt * 1.8, 0.0, 1.0))
		_yaw = lerp_angle(_yaw, BERTH_YAW, clampf(dt * 2.2, 0.0, 1.0))
		_speed_mps = move_toward(_speed_mps, 0.0, 3.2 * dt)
		_rudder = lerpf(_rudder, 0.0, clampf(dt * 3.5, 0.0, 1.0))
		if _hydro != null:
			_hydro.damp_lateral_and_yaw(dt, 6.0)
			_hydro.surge_mps = _speed_mps
			_hydro.rudder_rad = lerpf(_hydro.rudder_rad, 0.0, clampf(dt * 4.5, 0.0, 1.0))
			var fwd2 := Vector2(-sin(_yaw), -cos(_yaw))
			var right2 := Vector2(cos(_yaw), -sin(_yaw))
			_hydro.world_vel_xz = fwd2 * _hydro.surge_mps + right2 * _hydro.sway_mps
			_hydro.prop_wash_strength = 0.0
			_hydro.target_turn_heel_rad = lerpf(_hydro.target_turn_heel_rad, 0.0, clampf(dt * 5.0, 0.0, 1.0))

		var d_berth := Vector2(global_position.x - BERTH_POS.x, global_position.z - BERTH_POS.z).length()
		if d_berth < 0.55 and absf(angle_difference(_yaw, BERTH_YAW)) < 0.04:
			autopilot_mission = false
			_ap_mode = ""
			_ap_phase = 0
			_ap_mission_label = "Neo Cầu Cảng 3"
			_set_moored_at_berth(true)
			_play_ship_horn()
			if _is_controlling:
				vessel_announcement.emit("[HẠM ĐỘI] Tàu CSB 8002 đã cập Cầu Cảng 3 Đông an toàn, cố định dây neo & hạ cầu lên tàu!")
			else:
				_log_navy_quiet("[CSB 8002] Đã cập Cầu Cảng 3 Đông an toàn và cố định dây neo.")


func _step_deter_intruder_autopilot(dt: float) -> void:
	# Zero-alloc live cut-across-bow & 75..125 m parallel broadside standoff against IntruderVessel 4601
	var intruder := _get_active_intruder_vessel(dt)
	var is_retreating := false
	if intruder != null:
		if intruder.has_method("get_suppression_pct") and float(intruder.call("get_suppression_pct")) >= 100.0:
			is_retreating = true
		elif intruder.has_method("get_state") and int(intruder.call("get_state")) == 3:
			is_retreating = true
	if intruder == null or is_retreating:
		if _ap_deter_wc_auto or _wc_active_l or _wc_active_r:
			_wc_active_l = false
			_wc_active_r = false
			_ap_deter_wc_auto = false
		_log_navy_quiet("[CSB 8002] Tàu lạ 4601 đã quay đầu rút chạy! Tắt vòi rồng và tự động quay về Cầu Cảng 3 Đông.")
		start_autopilot_patrol("return")
		return

	var i_pos: Vector3 = intruder.call("get_world_pos") as Vector3 if intruder.has_method("get_world_pos") else intruder.global_position
	var i_xz := Vector2(i_pos.x, i_pos.z)
	var cur := Vector2(global_position.x, global_position.z)
	var rel_from_i := cur - i_xz
	var dist_i := rel_from_i.length()
	var i_yaw := intruder.rotation.y
	var i_fwd := Vector2(-sin(i_yaw), -cos(i_yaw))
	var i_right := Vector2(cos(i_yaw), -sin(i_yaw))
	var side_sign := 1.0 if rel_from_i.dot(i_right) >= 0.0 else -1.0

	var standoff_xz: Vector2
	if dist_i < 68.0:
		var away := rel_from_i.normalized() if dist_i > 1.0 else (i_right * side_sign)
		standoff_xz = i_xz + away * 105.0 + i_fwd * 24.0
	elif dist_i > 260.0:
		standoff_xz = i_xz + i_fwd * 95.0 + i_right * (side_sign * 95.0)
	else:
		standoff_xz = i_xz + i_fwd * 32.0 + i_right * (side_sign * 96.0)
	if _ocean_physics != null and _ocean_physics.has_method("clamp_marine_destination"):
		standoff_xz = _ocean_physics.call("clamp_marine_destination", standoff_xz, false) as Vector2

	# Auto-activate twin high-pressure water cannons within <= 165 m of active IntruderVessel
	if dist_i <= 165.0:
		_wc_active_l = true
		_wc_active_r = true
		_wc_independent_lock_l = false
		_wc_independent_lock_r = false
		_ap_deter_wc_auto = true
	elif _ap_deter_wc_auto and dist_i > 185.0:
		_wc_active_l = false
		_wc_active_r = false
		_ap_deter_wc_auto = false

	var in_harbor := (cur.y < 235.0 and cur.x > -20.0 and cur.x < 460.0)
	var wp := standoff_xz
	if in_harbor or dist_i > 420.0:
		_ap_deter_repath_accum += dt
		if _ap_route.is_empty() or _ap_deter_repath_accum >= 2.5:
			_ap_deter_repath_accum = 0.0
			_rebuild_deter_route(cur, standoff_xz)
		if not _ap_route.is_empty():
			wp = _ap_route[clampi(_ap_wp_idx, 0, _ap_route.size() - 1)]
			if cur.distance_to(wp) < 32.0 and _ap_wp_idx + 1 < _ap_route.size():
				_ap_wp_idx += 1
				wp = _ap_route[_ap_wp_idx]

	var to_wp := wp - cur
	var dist_wp := to_wp.length()
	var desired_yaw := atan2(-to_wp.x, -to_wp.y) if dist_wp > 16.0 else i_yaw
	var yaw_err := angle_difference(_yaw, desired_yaw)
	var abs_yaw_err := absf(yaw_err)
	var cruise_spd := 13.0 if dist_i > 185.0 else clampf(6.4 + dist_wp * 0.075, 4.8, 11.2)
	if dist_i < 72.0:
		cruise_spd = minf(cruise_spd, 6.0)

	var fwd2 := Vector2(-sin(_yaw), -cos(_yaw))
	var right2 := Vector2(cos(_yaw), -sin(_yaw))
	var wave_orb_slope := Vector4.ZERO
	var yaw_broach := 0.0
	var bow_enc := 0.0
	if _has_ocean_wave_forces:
		var wf: Dictionary = _ocean_physics.sample_vessel_wave_forces_4pt(cur, fwd2, right2, 34.0, 5.6)
		wave_orb_slope = Vector4(float(wf["orb_vx"]), float(wf["orb_vz"]), float(wf["slope_x"]), float(wf["slope_z"]))
		yaw_broach = float(wf["yaw_broach_torque"])
		bow_enc = float(wf["bow_encounter"])
	elif _has_ocean_orb_slope:
		wave_orb_slope = _ocean_physics.sample_wave_orbital_and_slope(cur.x, cur.y)
	var calm_factor: float = float(_ocean_physics.get_ocean_calm_factor(cur.x, cur.y)) if _has_ocean_calm else 1.0
	_bow_encounter = bow_enc

	if _hydro != null:
		var ap_steer := _hydro.compute_pd_rudder(yaw_err, 1.50, 1.85)
		var spd_r := clampf(cruise_spd / MAX_FORWARD_MPS, 0.0, 1.0)
		var ff_thr := spd_r * spd_r * 0.85 + spd_r * 0.15
		var spd_err := cruise_spd - _speed_mps
		var min_thr := -0.45 if spd_err < -1.0 else 0.0
		var ap_throttle := clampf(ff_thr + spd_err * 0.30, min_thr, 1.0)
		if abs_yaw_err > 1.15:
			ap_throttle = minf(ap_throttle, 0.45)
		_active_throttle = ap_throttle
		var wind_vel_xz: Vector2 = (GameState.wind_dir_xz * (GameState.wind_speed_kmh * GameState.KMH_TO_MPS)) if GameState != null else Vector2.ZERO
		var wave_h_norm: float = clampf(GameState.wave_height / 2.2, 0.0, 2.0) if GameState != null else -1.0
		_hydro.set_external_wind_wave(wind_vel_xz, yaw_broach, bow_enc, false, wave_h_norm)
		_hydro.step(dt, ap_throttle, ap_steer, fwd2, right2, wave_orb_slope, _bow_slam_factor, calm_factor)
		if abs_yaw_err > 0.65:
			_hydro.apply_harbor_thruster_assist(yaw_err, dt, 0.32, 5.5)
		_yaw = wrapf(_yaw + _hydro.yaw_rate * dt, -PI, PI)
		_speed_mps = _hydro.surge_mps
		_rudder = _hydro.get_rudder_norm()
		var next_xz := cur + _hydro.world_vel_xz * dt
		var safe_xz := _resolve_nav_boundaries(cur, next_xz)
		global_position.x = safe_xz.x
		global_position.z = safe_xz.y
	else:
		_rudder = clampf(-yaw_err * 1.2, -1.0, 1.0)
		_yaw = wrapf(_yaw + clampf(yaw_err, -0.40 * dt, 0.40 * dt), -PI, PI)
		_speed_mps = move_toward(_speed_mps, cruise_spd, 2.5 * dt)
		var next_xz := cur + fwd2 * _speed_mps * dt
		var safe_xz := _resolve_nav_boundaries(cur, next_xz)
		global_position.x = safe_xz.x
		global_position.z = safe_xz.y


func _resolve_rescue_on_arrival() -> void:
	if _life_events == null:
		_life_events = get_node_or_null("/root/IslandLifeEvents")
	if _life_events == null:
		return
	if _life_events.has_method("resolve_offshore_boat_rescue"):
		var expects_bool := false
		for m in _life_events.get_method_list():
			if str(m.get("name", "")) == "resolve_offshore_boat_rescue":
				var args_v: Variant = m.get("args", [])
				if args_v is Array and not (args_v as Array).is_empty():
					var arg0: Dictionary = (args_v as Array)[0] as Dictionary
					expects_bool = (int(arg0.get("type", TYPE_NIL)) == TYPE_BOOL)
				break
		if expects_bool:
			_life_events.call("resolve_offshore_boat_rescue", false)
		else:
			_life_events.call("resolve_offshore_boat_rescue", "csb8002")


# ==============================================================================
# SEAMLESS ONBOARD WALK MODE (ZERO-DRIFT LOCAL SHIP COORDS + STAIRS + PROMPTS)
# ==============================================================================
func _step_onboard_walk(dt: float, input_blocked: bool) -> void:
	# Zero-trap gentle push-out if CSB SAR-01 lands onto the Commander while standing on aft helideck
	if _is_sar_heli_blocking_deck_point(_onboard_local_pos.x, _onboard_local_pos.z, _onboard_local_pos.y):
		var heli_loc := to_local(_sar_heli.global_position)
		var push_x := 2.65 if _onboard_local_pos.x >= heli_loc.x else -2.65
		_onboard_local_pos.x = move_toward(_onboard_local_pos.x, clampf(push_x, -5.45, 5.45), 7.5 * dt)
	var moved_any: bool = false
	if not input_blocked:
		var kb_x := float(Input.is_key_pressed(KEY_D) or Input.is_key_pressed(KEY_RIGHT)) \
			- float(Input.is_key_pressed(KEY_A) or Input.is_key_pressed(KEY_LEFT))
		var kb_y := float(Input.is_key_pressed(KEY_S) or Input.is_key_pressed(KEY_DOWN)) \
			- float(Input.is_key_pressed(KEY_W) or Input.is_key_pressed(KEY_UP))
		var kb_active := absf(kb_x) > 0.01 or absf(kb_y) > 0.01
		var in_vec := Vector2(kb_x, kb_y).limit_length(1.0) if kb_active else _touch_move.limit_length(1.0)

		if Input.is_key_pressed(KEY_Q):
			_onboard_local_yaw = wrapf(_onboard_local_yaw + 1.8 * dt, -PI, PI)

		var shift_pressed: bool = Input.is_key_pressed(KEY_SHIFT) or (_has_sprint_action and Input.is_action_pressed(&"sprint"))
		var wants_sprint: bool = (in_vec.length_squared() > 0.0004) and (not _binoculars_active) and (shift_pressed or _touch_sprint_active)
		var cur_stamina: float = GameState.stamina if GameState != null else 100.0
		if _sprint_exhausted and cur_stamina >= STAMINA_SPRINT_RECOVER_MIN:
			_sprint_exhausted = false
		var sprinting: bool = false
		if wants_sprint and not _sprint_exhausted:
			if _is_sprinting_now:
				if cur_stamina <= STAMINA_SPRINT_EXHAUST_AT:
					_sprint_exhausted = true
				else:
					sprinting = true
			elif cur_stamina >= STAMINA_SPRINT_START_MIN:
				sprinting = true
		_is_sprinting_now = sprinting

		var walk_spd := 4.8 if sprinting else 3.2
		var local_move := Basis(Vector3.UP, _onboard_local_yaw) * Vector3(in_vec.x, 0.0, in_vec.y)
		local_move.y = 0.0

		if local_move.length_squared() > 0.0004:
			var step_vec := local_move.normalized() * (walk_spd * in_vec.length() * dt)
			var resolved := _resolve_onboard_position(_onboard_local_pos, _onboard_local_pos + step_vec)
			var moved_dist := Vector2(resolved.x - _onboard_local_pos.x, resolved.z - _onboard_local_pos.z).length()
			_onboard_local_pos.x = resolved.x
			_onboard_local_pos.z = resolved.z
			_onboard_local_pos.y = lerpf(_onboard_local_pos.y, resolved.y, clampf(dt * 18.0, 0.0, 1.0))

			moved_any = moved_dist > 0.002
			if moved_any and sprinting and GameState != null:
				_time_since_sprint = 0.0
				var next_stam: float = GameState.add_stamina(-STAMINA_SPRINT_DRAIN_DECK * dt)
				if next_stam <= STAMINA_SPRINT_EXHAUST_AT:
					_sprint_exhausted = true
					_is_sprinting_now = false
					sprinting = false
			elif not moved_any:
				_is_sprinting_now = false
				sprinting = false

			# Deck footstep cadence
			_onboard_step_accum += moved_dist
			var stride := 2.05 if sprinting else 1.55
			if _onboard_step_accum >= stride:
				_onboard_step_accum = 0.0
				if _audio_mgr != null and _audio_mgr.has_method("play_footstep"):
					_audio_mgr.call("play_footstep", "concrete")
		else:
			_is_sprinting_now = false
			var floor_y := _sample_onboard_floor_y(_onboard_local_pos.x, _onboard_local_pos.z, _onboard_local_pos.y)
			if not is_nan(floor_y):
				_onboard_local_pos.y = lerpf(_onboard_local_pos.y, floor_y, clampf(dt * 16.0, 0.0, 1.0))

		# Passive deck stamina regeneration after 1.5s without sprinting (+4.0/s standing, +1.8/s walking)
		if not _is_sprinting_now:
			_time_since_sprint = minf(_time_since_sprint + dt, 10.0)
			if _time_since_sprint >= STAMINA_REGEN_DELAY_SEC and GameState != null and GameState.stamina < 100.0:
				var regen_rate: float = STAMINA_REGEN_WALK_RATE if moved_any else STAMINA_REGEN_IDLE_RATE
				GameState.add_stamina(regen_rate * dt)
	else:
		_is_sprinting_now = false

	# Smooth deck-sprint FOV lerp +5.5 deg (yields 100% whenever Binoculars are active!)
	if _walk_cam != null and is_instance_valid(_walk_cam) and not _binoculars_active:
		var want_fov: float = WALK_CAM_BASE_FOV + (SPRINT_FOV_BOOST_DEG if (_is_sprinting_now and moved_any) else 0.0)
		if absf(_walk_cam.fov - want_fov) > 0.02:
			_walk_cam.fov = lerpf(_walk_cam.fov, want_fov, clampf(dt * 8.0, 0.0, 1.0))
		else:
			_walk_cam.fov = want_fov

	if _walk_cam_pivot != null:
		_walk_cam_pivot.position = _onboard_local_pos + Vector3(0.0, 1.62, 0.0)
		_walk_cam_pivot.rotation = Vector3(_onboard_local_pitch, _onboard_local_yaw, 0.0)

	_update_interior_lights_for_state()
	_update_walk_cam_far_plane()
	if _bridge_controls_group != null and is_instance_valid(_bridge_controls_group):
		var want_br_ctrl := _onboard_local_pos.y >= 9.5
		if _bridge_controls_group.visible != want_br_ctrl:
			_bridge_controls_group.visible = want_br_ctrl

	_scan_onboard_interact_prompts()


func _resolve_onboard_position(cur_pos: Vector3, cand_pos: Vector3) -> Vector3:
	# 1. Full diagonal move
	var y_full := _sample_onboard_floor_y(cand_pos.x, cand_pos.z, cur_pos.y)
	if not is_nan(y_full):
		return Vector3(cand_pos.x, y_full, cand_pos.z)
	# 2. Smooth wall-slide along X
	var y_x := _sample_onboard_floor_y(cand_pos.x, cur_pos.z, cur_pos.y)
	if not is_nan(y_x):
		return Vector3(cand_pos.x, y_x, cur_pos.z)
	# 3. Smooth wall-slide along Z
	var y_z := _sample_onboard_floor_y(cur_pos.x, cand_pos.z, cur_pos.y)
	if not is_nan(y_z):
		return Vector3(cur_pos.x, y_z, cand_pos.z)
	# 4. Stay cleanly inside current zone
	var y_stay := _sample_onboard_floor_y(cur_pos.x, cur_pos.z, cur_pos.y)
	if not is_nan(y_stay):
		return Vector3(cur_pos.x, y_stay, cur_pos.z)
	return cur_pos


func _is_sar_heli_blocking_deck_point(lx: float, lz: float, cur_y: float) -> bool:
	if _sar_heli == null or not is_instance_valid(_sar_heli):
		return false
	if cur_y < 3.6 or cur_y > 7.8:
		return false
	var heli_loc := to_local(_sar_heli.global_position)
	if heli_loc.y < 3.8 or heli_loc.y > 8.2:
		return false
	var dx := lx - heli_loc.x
	var dz := lz - heli_loc.z
	if absf(dx) > 2.35 or dz < -6.10 or dz > 7.60:
		return false
	# Forward nose, cabin & landing gear sponsons (0.86x EC-225; leaves ~3.4m aisles along both helideck sides!)
	if absf(dx) <= 2.20 and dz >= -5.90 and dz <= 2.85:
		return true
	# Narrow aft tail boom & fenestron fin
	if absf(dx) <= 1.15 and dz >= 2.85 and dz <= 7.45:
		return true
	return false


func _sample_onboard_floor_y(lx: float, lz: float, cur_y: float) -> float:
	# 0. Dynamic CSB SAR-01 helicopter hull blocker when parked/low on aft helideck
	if _is_sar_heli_blocking_deck_point(lx, lz, cur_y):
		return NAN
	# 1. Enforce interior furniture blockers (e.g. CIC central sandtable cutout)
	for wb in _walk_blockers:
		var b_min_x: float = float(wb.get("min_x", 0.0))
		var b_max_x: float = float(wb.get("max_x", 0.0))
		var b_min_z: float = float(wb.get("min_z", 0.0))
		var b_max_z: float = float(wb.get("max_z", 0.0))
		var b_min_y: float = float(wb.get("min_y", -99.0))
		var b_max_y: float = float(wb.get("max_y", 99.0))
		if lx >= b_min_x and lx <= b_max_x and lz >= b_min_z and lz <= b_max_z and cur_y >= b_min_y and cur_y <= b_max_y:
			return NAN

	# 2. Prioritize continuous inclined stairs cleanly whenever standing inside stair projection (<= 0.95m step match!)
	var best_stair_y := NAN
	var best_stair_dy := 0.96
	for st in _stairs:
		var min_x: float = float(st.get("min_x", 0.0))
		var max_x: float = float(st.get("max_x", 0.0))
		var z_a: float = float(st.get("z_a", 0.0))
		var z_b: float = float(st.get("z_b", 0.0))
		var y_a: float = float(st.get("y_a", 0.0))
		var y_b: float = float(st.get("y_b", 0.0))
		var z_lo := minf(z_a, z_b)
		var z_hi := maxf(z_a, z_b)
		if lx >= min_x and lx <= max_x and lz >= z_lo and lz <= z_hi:
			var t := 0.0
			if absf(z_b - z_a) > 0.05:
				t = clampf((lz - z_a) / (z_b - z_a), 0.0, 1.0)
			else:
				t = clampf((lx - min_x) / maxf(max_x - min_x, 0.05), 0.0, 1.0)
			var sy := lerpf(y_a, y_b, t)
			var dy := absf(sy - cur_y)
			if dy < best_stair_dy:
				best_stair_dy = dy
				best_stair_y = sy
	if not is_nan(best_stair_y):
		return best_stair_y

	# 3. Check walkable deck/compartment zones (supports bow sheer slope y_z_min/y_z_max & hull taper x_half_z_min/x_half_z_max!)
	var best_y := NAN
	var best_dy := 1.28
	for wz in _walk_zones:
		var min_z: float = float(wz.get("min_z", 0.0))
		var max_z: float = float(wz.get("max_z", 0.0))
		if lz < min_z or lz > max_z:
			continue
		var z_span: float = maxf(max_z - min_z, 0.001)
		var tz: float = clampf((lz - min_z) / z_span, 0.0, 1.0)
		var min_x: float
		var max_x: float
		if wz.has("x_half_z_min") or wz.has("x_half_z_max"):
			var xh_min: float = float(wz.get("x_half_z_min", 4.0))
			var xh_max: float = float(wz.get("x_half_z_max", xh_min))
			var xh: float = lerpf(xh_min, xh_max, tz)
			min_x = -xh
			max_x = xh
		else:
			min_x = float(wz.get("min_x", 0.0))
			max_x = float(wz.get("max_x", 0.0))
		if lx >= min_x and lx <= max_x:
			var fy: float
			if wz.has("y_z_min") or wz.has("y_z_max"):
				var y_min: float = float(wz.get("y_z_min", float(wz.get("floor_y", 5.20))))
				var y_max: float = float(wz.get("y_z_max", y_min))
				fy = lerpf(y_min, y_max, tz)
			else:
				fy = float(wz.get("floor_y", 5.20))
			var dy := absf(fy - cur_y)
			if dy < best_dy:
				best_dy = dy
				best_y = fy

	return best_y


func _scan_onboard_interact_prompts() -> void:
	_active_onboard_prompt = ""
	_active_onboard_action = ""
	var best_d: float = INF

	var helm_v: Variant = _interact_points.get("helm", Vector3(0.0, 11.40, -6.55))
	var helm_p: Vector3 = helm_v as Vector3 if helm_v is Vector3 else Vector3(0.0, 11.40, -6.55)
	var d_helm: float = _onboard_local_pos.distance_to(helm_p)
	if d_helm < 2.45 and absf(_onboard_local_pos.y - helm_p.y) < 1.5 and d_helm < best_d:
		best_d = d_helm
		_active_onboard_prompt = "[E] Cầm Lái Tàu CSB 8002"
		_active_onboard_action = "onboard_helm"

	var chart_v: Variant = _interact_points.get("chart_table", Vector3(-2.35, 11.40, -3.85))
	var chart_p: Vector3 = chart_v as Vector3 if chart_v is Vector3 else Vector3(-2.35, 11.40, -3.85)
	var d_chart: float = _onboard_local_pos.distance_to(chart_p)
	if d_chart < 2.25 and absf(_onboard_local_pos.y - chart_p.y) < 1.5 and d_chart < best_d:
		best_d = d_chart
		_active_onboard_prompt = "[E] Xem Hải Đồ Chiến Thuật"
		_active_onboard_action = "onboard_chart"

	var br_heli_v: Variant = _interact_points.get("bridge_heli_ops", Vector3(0.85, 11.40, -3.05))
	var br_heli_p: Vector3 = br_heli_v as Vector3 if br_heli_v is Vector3 else Vector3(0.85, 11.40, -3.05)
	var d_br_heli: float = _onboard_local_pos.distance_to(br_heli_p)
	if d_br_heli < 2.15 and absf(_onboard_local_pos.y - br_heli_p.y) < 1.5 and d_br_heli < best_d:
		best_d = d_br_heli
		_active_onboard_prompt = "[E] Điều Phối Trực Thăng SAR"
		_active_onboard_action = "onboard_heli_ops"

	var heli_v: Variant = _interact_points.get("heli_ops", Vector3(-1.55, 5.20, 3.60))
	var heli_p: Vector3 = heli_v as Vector3 if heli_v is Vector3 else Vector3(-1.55, 5.20, 3.60)
	var d_heli: float = _onboard_local_pos.distance_to(heli_p)
	if d_heli < 2.45 and absf(_onboard_local_pos.y - heli_p.y) < 1.45 and d_heli < best_d:
		best_d = d_heli
		_active_onboard_prompt = "[E] Điều Phối Trực Thăng SAR"
		_active_onboard_action = "onboard_heli_ops"

	# CIC Combat Console Chairs (76mm Main Gun, Twin 23mm, Water Cannons)
	var g76_v: Variant = _interact_points.get("cic_gun_76mm", Vector3(-2.55, 5.20, -3.35))
	var g76_p: Vector3 = g76_v as Vector3 if g76_v is Vector3 else Vector3(-2.55, 5.20, -3.35)
	var d_g76: float = _onboard_local_pos.distance_to(g76_p)
	if d_g76 < 1.85 and absf(_onboard_local_pos.y - g76_p.y) < 1.40 and d_g76 < best_d:
		best_d = d_g76
		_active_onboard_prompt = "[E] Ngồi Ghế Điều Khiển Pháo Hạm 76mm"
		_active_onboard_action = "cic_gun_76mm"

	var g23_v: Variant = _interact_points.get("cic_gun_23mm", Vector3(-0.15, 5.20, -3.35))
	var g23_p: Vector3 = g23_v as Vector3 if g23_v is Vector3 else Vector3(-0.15, 5.20, -3.35)
	var d_g23: float = _onboard_local_pos.distance_to(g23_p)
	if d_g23 < 1.85 and absf(_onboard_local_pos.y - g23_p.y) < 1.40 and d_g23 < best_d:
		best_d = d_g23
		_active_onboard_prompt = "[E] Ngồi Ghế Điều Khiển Pháo 23mm"
		_active_onboard_action = "cic_gun_23mm"

	var wc_v: Variant = _interact_points.get("cic_water_cannon", Vector3(2.35, 5.20, 3.35))
	var wc_p: Vector3 = wc_v as Vector3 if wc_v is Vector3 else Vector3(2.35, 5.20, 3.35)
	var d_wc: float = _onboard_local_pos.distance_to(wc_p)
	if d_wc < 2.05 and absf(_onboard_local_pos.y - wc_p.y) < 1.40 and d_wc < best_d:
		best_d = d_wc
		_active_onboard_prompt = "[E] Ngồi Đài Điều Khiển Vòi Rồng Trái/Phải"
		_active_onboard_action = "cic_water_cannon"

	# Port Side Davit Crane Control Box at (-4.60, 4.65, 5.10) (R = 2.6m)
	var dav_v: Variant = _interact_points.get("port_davit_panel", Vector3(-4.60, 4.65, 5.10))
	var dav_p: Vector3 = dav_v as Vector3 if dav_v is Vector3 else Vector3(-4.60, 4.65, 5.10)
	var d_dav: float = _onboard_local_pos.distance_to(dav_p)
	if d_dav < 2.60 and absf(_onboard_local_pos.y - dav_p.y) < 1.55 and d_dav < best_d:
		best_d = d_dav
		_active_onboard_prompt = "[E] Bảng Điều Khiển Cần Cẩu Mạn Trái"
		_active_onboard_action = "port_davit_panel"

	# Port Gunwale Rope Ladder at (-5.25, 4.65, -0.50) (R = 2.6m)
	var rl_v: Variant = _interact_points.get("port_rope_ladder", Vector3(-5.25, 4.65, -0.50))
	var rl_p: Vector3 = rl_v as Vector3 if rl_v is Vector3 else Vector3(-5.25, 4.65, -0.50)
	var d_rl: float = _onboard_local_pos.distance_to(rl_p)
	if d_rl < 2.60 and absf(_onboard_local_pos.y - rl_p.y) < 1.60 and d_rl < best_d:
		best_d = d_rl
		if not _rope_ladder_deployed:
			_active_onboard_prompt = "[E] Thả Thang Dây Xuống Biển"
			_active_onboard_action = "port_rope_ladder_deploy"
		elif absf(_speed_mps) > 2.5:
			_active_onboard_prompt = "[E] Giảm Tốc (< 9 km/h) Để Leo Thang Dây"
			_active_onboard_action = "port_rope_ladder_disembark"
		else:
			_active_onboard_prompt = "[E] Leo Thang Dây Rời Tàu Xuống Biển"
			_active_onboard_action = "port_rope_ladder_disembark"

	if _is_moored_at_berth:
		var gang_v: Variant = _interact_points.get("gangway_deck", Vector3(5.20, 4.65, -0.50))
		var gang_p: Vector3 = gang_v as Vector3 if gang_v is Vector3 else Vector3(5.20, 4.65, -0.50)
		var d_gang: float = _onboard_local_pos.distance_to(gang_p)
		if d_gang < 3.4 and absf(_onboard_local_pos.y - gang_p.y) < 1.65 and d_gang < best_d:
			best_d = d_gang
			_active_onboard_prompt = "[E] Xuống Cầu Cảng Quân Sự"
			_active_onboard_action = "onboard_disembark"


func _sync_player_onboard_transform() -> void:
	if _player_ref == null or not is_instance_valid(_player_ref):
		return
	if _is_walking_onboard:
		_player_ref.global_transform = self.global_transform * Transform3D(Basis(Vector3.UP, _onboard_local_yaw), _onboard_local_pos)
	else:
		var helm_p: Vector3 = _interact_points.get("helm", Vector3(0.0, 11.40, -6.55))
		_player_ref.global_transform = self.global_transform * Transform3D(Basis.IDENTITY, helm_p)


func _is_local_pos_indoors(p: Vector3) -> bool:
	# Strict enclosed interior check (prevents 100% of outdoor light leak on Bow, Side Walkways, Bridge Wings & Helideck!)
	if p.y >= 10.5:
		return absf(p.x) <= 4.25 and p.z >= -7.2 and p.z <= -1.9
	if p.y > 8.5 and p.y < 10.5:
		return p.x >= 1.65 and p.x <= 4.25 and p.z >= -5.65 and p.z <= -1.95
	if p.y <= 8.5:
		if p.y >= 4.5 and absf(p.x) > 4.25:
			return false
		return absf(p.x) <= 4.75 and p.z >= -9.0 and p.z <= 16.8
	return false


func _set_interior_lights_visible(show_lights: bool) -> void:
	for ol in _interior_lights:
		if ol != null and is_instance_valid(ol):
			ol.visible = show_lights


func _update_interior_lights_for_state() -> void:
	# STRICT INDOOR LIGHT LOCK: Outdoors, CIC exterior sight, Drone handover, or _cam_mode == 0 -> 100% of OmniLight3D OFF!
	if not _is_controlling or _drone_remote_paused or not _cic_station.is_empty():
		_set_interior_lights_visible(false)
		return
	if not _is_walking_onboard:
		if _cam_mode == 1:
			for ol in _interior_lights:
				if ol != null and is_instance_valid(ol):
					ol.visible = (ol.name == "BridgeInteriorLight")
		else:
			_set_interior_lights_visible(false)
		return

	if not _is_local_pos_indoors(_onboard_local_pos):
		_set_interior_lights_visible(false)
		return

	var in_bridge_upper := _onboard_local_pos.y >= 10.0
	var in_lower_basement := _onboard_local_pos.y < 3.6
	for ol in _interior_lights:
		if ol == null or not is_instance_valid(ol):
			continue
		if ol.name == "BridgeInteriorLight":
			ol.visible = in_bridge_upper
		else:
			ol.visible = not in_bridge_upper
			if ol.visible:
				ol.position.x = 0.0
				if in_lower_basement:
					ol.position.y = 3.95
					ol.position.z = clampf(_onboard_local_pos.z, -6.5, 13.5)
				else:
					ol.position.y = 7.65
					ol.position.z = clampf(_onboard_local_pos.z, -3.0, 12.5)


func _disable_all_ship_cameras() -> void:
	if _chase_cam != null and is_instance_valid(_chase_cam):
		_chase_cam.current = false
	if _bridge_cam != null and is_instance_valid(_bridge_cam):
		_bridge_cam.current = false
	if _walk_cam != null and is_instance_valid(_walk_cam):
		_walk_cam.current = false
	if _cic_76mm_cam != null and is_instance_valid(_cic_76mm_cam):
		_cic_76mm_cam.current = false
	if _cic_23mm_cam != null and is_instance_valid(_cic_23mm_cam):
		_cic_23mm_cam.current = false
	if _cic_wc_cam != null and is_instance_valid(_cic_wc_cam):
		_cic_wc_cam.current = false


func _update_walk_cam_far_plane() -> void:
	if _walk_cam == null or not is_instance_valid(_walk_cam):
		return
	var target_far := WALK_CAM_FAR_NORMAL if _binoculars_active else (WALK_CAM_FAR_ENCLOSED if is_in_enclosed_lower_compartment() else WALK_CAM_FAR_NORMAL)
	if absf(_walk_cam.far - target_far) > 0.5:
		_walk_cam.far = target_far


func _refresh_active_camera_and_lights() -> void:
	_update_walk_cam_far_plane()
	if not _is_controlling or _drone_remote_paused:
		_disable_all_ship_cameras()
		_update_interior_lights_for_state()
		return

	_disable_all_ship_cameras()
	if not _cic_station.is_empty():
		match _cic_station:
			"gun_76mm":
				if _cic_76mm_cam != null:
					_cic_76mm_cam.make_current()
			"gun_23mm":
				if _cic_23mm_cam != null:
					_cic_23mm_cam.make_current()
			"water_cannon":
				if _cic_wc_cam != null:
					_cic_wc_cam.make_current()
			_:
				if _walk_cam != null:
					_walk_cam.make_current()
	elif _is_walking_onboard:
		if _walk_cam != null:
			_walk_cam.make_current()
	elif _cam_mode == 1:
		if _bridge_cam != null:
			_bridge_cam.make_current()
	else:
		if _chase_cam != null:
			_chase_cam.make_current()
	_update_interior_lights_for_state()


func _update_cameras(dt: float) -> void:
	# Horizon-level smooth exterior chase camera orbit around 80m vessel
	if _chase_pivot != null and _chase_cam != null:
		var is_user_looking := _rmb_looking or (_game_state != null and bool(_game_state.get("touch_look_active")))
		if is_user_looking or _is_walking_onboard or not _cic_station.is_empty() or _cam_mode != 0 or _drone_remote_paused:
			_cam_idle_timer = 0.0
		elif _is_controlling:
			_cam_idle_timer += dt
		var moving_or_steering := (absf(_speed_mps) > 0.4) or (absf(_rudder) > 0.04) or (absf(_touch_rudder) > 0.04)
		if _is_controlling and not _drone_remote_paused and not _is_walking_onboard and _cic_station.is_empty() and _cam_mode == 0 and not is_user_looking and _cam_idle_timer > 1.35 and moving_or_steering:
			_orbit_yaw = lerp_angle(_orbit_yaw, 0.0, clampf(dt * 2.3, 0.0, 1.0))
			_orbit_pitch = lerpf(_orbit_pitch, -0.20, clampf(dt * 2.0, 0.0, 1.0))
		var target_cam_yaw := _yaw
		if _hydro != null and not _is_moored_at_berth and _speed_mps > 0.5:
			var vel_xz := _hydro.world_vel_xz
			if vel_xz.length_squared() > 2.25:
				var cog_yaw := atan2(-vel_xz.x, -vel_xz.y)
				target_cam_yaw = lerp_angle(_yaw, cog_yaw, 0.35)
		_cam_follow_yaw = lerp_angle(_cam_follow_yaw, target_cam_yaw, clampf(dt * 2.1, 0.0, 1.0))
		var focus_pos := global_position + Vector3(0.0, 8.8, 0.0)
		_chase_pivot.global_position = focus_pos
		var total_yaw := _cam_follow_yaw + _orbit_yaw
		var horiz := cos(_orbit_pitch) * _orbit_dist
		var vert := -sin(_orbit_pitch) * _orbit_dist
		_chase_cam.position = Vector3(sin(total_yaw) * horiz, maxf(vert, 3.2), cos(total_yaw) * horiz)
		_chase_cam.look_at(focus_pos, Vector3.UP)

	if _bridge_pivot != null:
		_bridge_pivot.rotation = Vector3(_bridge_pitch, _bridge_yaw, 0.0)

	# CIC 76mm EO/FCS camera tracks bow 76mm turret yaw & elevation directly above stealth cupola
	if _cic_76mm_cam_pivot != null and _cic_76mm_cam != null:
		var t_yaw := _turret_76mm_yaw.rotation.y if _turret_76mm_yaw != null else _cic_76mm_aim_yaw
		var t_pitch := _turret_76mm_pitch.rotation.x if _turret_76mm_pitch != null else _cic_76mm_aim_pitch
		_cic_76mm_cam_pivot.rotation = Vector3(0.0, t_yaw, 0.0)
		_cic_76mm_cam.rotation = Vector3(t_pitch, 0.0, 0.0)

	# CIC Twin 23mm gunnery camera forward of bridge
	if _cic_23mm_cam_pivot != null:
		_cic_23mm_cam_pivot.rotation = Vector3(_cic_23mm_aim_pitch, _cic_23mm_aim_yaw, 0.0)

	# CIC Elevated Bridge-Roof Water Cannon observation camera (elevated & inboard clear of rising jet & mast!)
	if _cic_wc_cam_pivot != null:
		var target_wc_pos := Vector3(0.0, 17.85, -8.85)
		if _wc_control_side == "left":
			target_wc_pos = Vector3(-1.45, 17.85, -8.60)
		elif _wc_control_side == "right":
			target_wc_pos = Vector3(1.45, 17.85, -8.60)
		_cic_wc_cam_pivot.position = _cic_wc_cam_pivot.position.lerp(target_wc_pos, clampf(dt * 6.5, 0.0, 1.0))
		_cic_wc_cam_pivot.rotation = Vector3(_cic_wc_cam_pitch, _cic_wc_cam_yaw, 0.0)


# ==============================================================================
# BOW 76mm NAVAL GUN, TWIN 23mm AUTOCANNONS & INDEPENDENT PORT/STBD WATER CANNONS
# ==============================================================================
func _compute_cam_ray_world_point(cam: Camera3D) -> Vector3:
	if cam == null or not is_instance_valid(cam):
		var fwd := Vector3(-sin(_yaw), -0.04, -cos(_yaw)).normalized()
		return global_position + Vector3(0.0, 6.0, 0.0) + fwd * 180.0
	var origin := cam.global_position
	var ray_dir := -cam.global_transform.basis.z.normalized()
	if ray_dir.y < -0.015:
		var t_sea := (0.0 - origin.y) / ray_dir.y
		if t_sea > 14.0 and t_sea < 480.0:
			return origin + ray_dir * t_sea
	return origin + ray_dir * 220.0


func _compute_camera_aim_world_point() -> Vector3:
	var cam: Camera3D = null
	if _is_controlling and not _drone_remote_paused:
		if _cic_station == "gun_76mm":
			cam = _cic_76mm_cam
		elif _cic_station == "gun_23mm":
			cam = _cic_23mm_cam
		elif _cic_station == "water_cannon":
			cam = _cic_wc_cam
		elif _is_walking_onboard:
			cam = _walk_cam
		elif _cam_mode == 1:
			cam = _bridge_cam
		else:
			cam = _chase_cam
	return _compute_cam_ray_world_point(cam)


func _aim_pivot_pair(yaw_node: Node3D, pitch_node: Node3D, aim_world: Vector3, dt: float, max_yaw: float, min_pitch: float, max_pitch: float, stow: bool) -> void:
	if yaw_node == null or not is_instance_valid(yaw_node):
		return
	var target_yaw := 0.0
	var target_pitch := 0.0 if stow else min_pitch
	if not stow:
		var yaw_parent := yaw_node.get_parent() as Node3D
		if yaw_parent != null:
			var local_t := yaw_parent.to_local(aim_world) - yaw_node.position
			target_yaw = clampf(atan2(-local_t.x, -local_t.z), -max_yaw, max_yaw)
			var horiz := sqrt(local_t.x * local_t.x + local_t.z * local_t.z)
			target_pitch = clampf(atan2(local_t.y, maxf(horiz, 0.5)), min_pitch, max_pitch)
	yaw_node.rotation.y = lerp_angle(yaw_node.rotation.y, target_yaw, clampf(dt * 4.8, 0.0, 1.0))
	if pitch_node != null and is_instance_valid(pitch_node):
		pitch_node.rotation.x = lerpf(pitch_node.rotation.x, target_pitch, clampf(dt * 4.8, 0.0, 1.0))


func _compute_wc_target_angles_for_pivot(yaw_node: Node3D, aim_world: Vector3) -> Vector2:
	if yaw_node == null or not is_instance_valid(yaw_node):
		return Vector2(0.0, 0.30)
	var yaw_parent := yaw_node.get_parent() as Node3D
	if yaw_parent == null:
		return Vector2(0.0, 0.30)
	var local_t := yaw_parent.to_local(aim_world) - yaw_node.position
	var ty := clampf(atan2(-local_t.x, -local_t.z), -WC_MAX_YAW_RAD, WC_MAX_YAW_RAD)
	var horiz := sqrt(local_t.x * local_t.x + local_t.z * local_t.z)
	var tp := clampf(atan2(local_t.y, maxf(horiz, 0.5)), WC_MIN_PITCH_RAD, WC_MAX_PITCH_RAD)
	return Vector2(ty, tp)


func _slew_pivot_angles(yaw_node: Node3D, pitch_node: Node3D, target_yaw: float, target_pitch: float, dt: float, rate: float = 5.4) -> void:
	var blend := clampf(dt * rate, 0.0, 1.0)
	if yaw_node != null and is_instance_valid(yaw_node):
		yaw_node.rotation.y = lerp_angle(yaw_node.rotation.y, target_yaw, blend)
	if pitch_node != null and is_instance_valid(pitch_node):
		pitch_node.rotation.x = lerpf(pitch_node.rotation.x, target_pitch, blend)


func _update_weapons_and_aim(dt: float) -> void:
	var aim_world := _compute_camera_aim_world_point()
	var can_helm_aim := _is_controlling and not _drone_remote_paused and not _is_walking_onboard and _cic_station.is_empty()
	var in_76_cic := _is_controlling and not _drone_remote_paused and _cic_station == "gun_76mm"
	var in_23_cic := _is_controlling and not _drone_remote_paused and _cic_station == "gun_23mm"
	var in_wc_cic := _is_controlling and not _drone_remote_paused and _cic_station == "water_cannon"

	# 1. Bow 76mm Naval Gun Turret Aiming (+-155 deg yaw, -8..+68 deg pitch) & Recoil Recovery
	if _ai_gun76_aim_timer > 0.0:
		_ai_gun76_aim_timer = maxf(0.0, _ai_gun76_aim_timer - dt)
	if in_76_cic:
		_slew_pivot_angles(_turret_76mm_yaw, _turret_76mm_pitch, _cic_76mm_aim_yaw, _cic_76mm_aim_pitch, dt, 6.2)
	elif can_helm_aim:
		_aim_pivot_pair(_turret_76mm_yaw, _turret_76mm_pitch, aim_world, dt, GUN76_MAX_YAW_RAD, GUN76_MIN_PITCH_RAD, GUN76_MAX_PITCH_RAD, false)
	elif _ai_gun76_aim_timer > 0.0:
		_slew_pivot_angles(_turret_76mm_yaw, _turret_76mm_pitch, _ai_gun76_aim_yaw, _ai_gun76_aim_pitch, dt, 6.8)
	else:
		_slew_pivot_angles(_turret_76mm_yaw, _turret_76mm_pitch, 0.0, 0.0, dt, 3.8)

	_gun76_cooldown = maxf(0.0, _gun76_cooldown - dt)
	if _gun76_recoil_z > 0.0005:
		_gun76_recoil_z = lerpf(_gun76_recoil_z, 0.0, clampf(dt * 7.2, 0.0, 1.0))
		if _gun76_recoil_z < 0.001:
			_gun76_recoil_z = 0.0
	if _turret_76mm_barrel != null and is_instance_valid(_turret_76mm_barrel):
		_turret_76mm_barrel.position.z = _gun76_recoil_z

	if _gun76_flash_timer > 0.0:
		_gun76_flash_timer = maxf(0.0, _gun76_flash_timer - dt)
		if _gun76_flash_mesh != null:
			_gun76_flash_mesh.visible = _gun76_flash_timer > 0.0
			if _gun76_flash_mesh.visible:
				var f_s := lerpf(0.65, 1.25, _gun76_flash_timer / 0.13)
				_gun76_flash_mesh.scale = Vector3(f_s, f_s, f_s)

	# 2. Twin 23mm Naval Autocannons Aiming
	var aim_23_world := _compute_cam_ray_world_point(_cic_23mm_cam) if in_23_cic else aim_world
	var stow_23 := (not can_helm_aim) and (not in_23_cic)
	_aim_pivot_pair(_turret_left_yaw, _turret_left_pitch, aim_23_world, dt, 2.35, -0.22, 0.72, stow_23)
	_aim_pivot_pair(_turret_right_yaw, _turret_right_pitch, aim_23_world, dt, 2.35, -0.22, 0.72, stow_23)

	# 3. Independent Port & Starboard Bridge-Roof Water Cannons (100% isolated L vs R state!)
	var wc_helm_aim := aim_world + Vector3(0.0, 18.0, 0.0)
	var ai_deter_aim_active := false
	var ai_deter_aim_pos := Vector3.ZERO
	if autopilot_mission and _ap_mode == "deter_intruder" and (_wc_active_l or _wc_active_r) and not in_wc_cic:
		var deter_target := _get_active_intruder_vessel(0.0)
		if deter_target != null:
			var t_pos: Vector3 = deter_target.call("get_world_pos") as Vector3 if deter_target.has_method("get_world_pos") else deter_target.global_position
			var d_aim := global_position.distance_to(t_pos)
			ai_deter_aim_pos = t_pos + Vector3(0.0, 4.5 + clampf(d_aim * 0.16, 4.0, 26.0), 0.0)
			ai_deter_aim_active = true
	if in_wc_cic:
		_slew_pivot_angles(_wc_left_yaw, _wc_left_pitch, _wc_yaw_l, _wc_pitch_l, dt, 7.2)
		_slew_pivot_angles(_wc_right_yaw, _wc_right_pitch, _wc_yaw_r, _wc_pitch_r, dt, 7.2)
	elif ai_deter_aim_active:
		var da_l := _compute_wc_target_angles_for_pivot(_wc_left_yaw, ai_deter_aim_pos)
		_wc_yaw_l = da_l.x
		_wc_pitch_l = da_l.y
		_slew_pivot_angles(_wc_left_yaw, _wc_left_pitch, _wc_yaw_l, _wc_pitch_l, dt, 6.0)
		var da_r := _compute_wc_target_angles_for_pivot(_wc_right_yaw, ai_deter_aim_pos)
		_wc_yaw_r = da_r.x
		_wc_pitch_r = da_r.y
		_slew_pivot_angles(_wc_right_yaw, _wc_right_pitch, _wc_yaw_r, _wc_pitch_r, dt, 6.0)
	else:
		# Port monitor
		if _wc_independent_lock_l:
			_slew_pivot_angles(_wc_left_yaw, _wc_left_pitch, _wc_yaw_l, _wc_pitch_l, dt, 5.4)
		elif can_helm_aim:
			var ang_l := _compute_wc_target_angles_for_pivot(_wc_left_yaw, wc_helm_aim)
			_wc_yaw_l = ang_l.x
			_wc_pitch_l = ang_l.y
			_slew_pivot_angles(_wc_left_yaw, _wc_left_pitch, _wc_yaw_l, _wc_pitch_l, dt, 4.8)
		elif _wc_active_l:
			_slew_pivot_angles(_wc_left_yaw, _wc_left_pitch, _wc_yaw_l, _wc_pitch_l, dt, 4.8)
		else:
			_slew_pivot_angles(_wc_left_yaw, _wc_left_pitch, 0.0, 0.0, dt, 4.0)

		# Starboard monitor
		if _wc_independent_lock_r:
			_slew_pivot_angles(_wc_right_yaw, _wc_right_pitch, _wc_yaw_r, _wc_pitch_r, dt, 5.4)
		elif can_helm_aim:
			var ang_r := _compute_wc_target_angles_for_pivot(_wc_right_yaw, wc_helm_aim)
			_wc_yaw_r = ang_r.x
			_wc_pitch_r = ang_r.y
			_slew_pivot_angles(_wc_right_yaw, _wc_right_pitch, _wc_yaw_r, _wc_pitch_r, dt, 4.8)
		elif _wc_active_r:
			_slew_pivot_angles(_wc_right_yaw, _wc_right_pitch, _wc_yaw_r, _wc_pitch_r, dt, 4.8)
		else:
			_slew_pivot_angles(_wc_right_yaw, _wc_right_pitch, 0.0, 0.0, dt, 4.0)

	# 4. Continuous 23mm Firing (Exterior/Bridge helm [F] OR CIC 23mm Station [F]/Space/Hold Button)
	var photo_open := _is_photo_mode_open()
	if photo_open:
		_cic_23mm_holding = false
		_firing_burst_remaining = 0
	var input_ok := _is_controlling and not _drone_remote_paused and not _is_input_blocked() and not photo_open
	var holding_fire_23 := false
	if input_ok:
		if in_23_cic:
			holding_fire_23 = _cic_23mm_holding or Input.is_key_pressed(KEY_F) or Input.is_key_pressed(KEY_SPACE)
		elif not _is_walking_onboard and _cic_station.is_empty():
			holding_fire_23 = Input.is_key_pressed(KEY_F)
	_fire_cooldown = maxf(0.0, _fire_cooldown - dt)
	if (holding_fire_23 or _firing_burst_remaining > 0) and _fire_cooldown <= 0.0:
		_fire_single_23mm_round()
		_fire_cooldown = 0.11
		if _firing_burst_remaining > 0:
			_firing_burst_remaining -= 1

	# 0.09s Unshaded 23mm Muzzle Flash Cone Timers (0 dynamic lights!)
	if _flash_left_timer > 0.0:
		_flash_left_timer = maxf(0.0, _flash_left_timer - dt)
		if _flash_left_mesh != null:
			_flash_left_mesh.visible = _flash_left_timer > 0.0
	if _flash_right_timer > 0.0:
		_flash_right_timer = maxf(0.0, _flash_right_timer - dt)
		if _flash_right_mesh != null:
			_flash_right_mesh.visible = _flash_right_timer > 0.0

	# 5. Step Active 76mm Ballistic Shells (Pool of 6, g = 18.0, v0 = 155 m/s) & 14m Explosive Splash Plumes (Pool of 4)
	for sh in _shell76_pool:
		if not bool(sh["active"]):
			continue
		var age: float = float(sh["age"]) + dt
		sh["age"] = age
		var smi: MeshInstance3D = sh["node"] as MeshInstance3D
		if age >= 18.0:
			sh["active"] = false
			smi.visible = false
			continue
		var pos: Vector3 = sh["pos"] as Vector3
		var prev_pos_76 := pos
		var vel: Vector3 = sh["vel"] as Vector3
		vel.y -= GUN76_GRAVITY * dt
		pos += vel * dt
		sh["pos"] = pos
		sh["vel"] = vel
		smi.global_position = pos
		if vel.length_squared() > 0.1:
			smi.look_at(pos + vel, Vector3.UP)

		var hit_76 := false
		var hit_shore_76 := false
		var hit_pos_76 := pos
		var mid76_x := (prev_pos_76.x + pos.x) * 0.5
		var mid76_y := (prev_pos_76.y + pos.y) * 0.5
		var mid76_z := (prev_pos_76.z + pos.z) * 0.5
		var ty_mid76 := _sample_shell_island_terrain_y(mid76_x, mid76_z)
		if ty_mid76 > 0.35 and mid76_y <= ty_mid76 + 1.4:
			hit_76 = true
			hit_shore_76 = true
			hit_pos_76 = Vector3(mid76_x, maxf(ty_mid76, mid76_y), mid76_z)
		else:
			var ty_76 := _sample_shell_island_terrain_y(pos.x, pos.z)
			if ty_76 > 0.35 and pos.y <= ty_76 + 1.4:
				hit_76 = true
				hit_shore_76 = true
				hit_pos_76 = Vector3(pos.x, maxf(ty_76, pos.y), pos.z)
		if not hit_76:
			var wave_y := 0.0
			if _ocean_physics != null and _ocean_physics.has_method("sample_wave_height"):
				wave_y = float(_ocean_physics.call("sample_wave_height", pos.x, pos.z))
			if pos.y <= wave_y:
				hit_76 = true
				hit_pos_76 = Vector3(pos.x, wave_y, pos.z)
		if hit_76:
			sh["active"] = false
			smi.visible = false
			var msim_76 := _resolve_missile_sim()
			if hit_shore_76:
				if msim_76 != null and msim_76.has_method("spawn_shore_or_water_impact"):
					msim_76.call("spawn_shore_or_water_impact", hit_pos_76, true, 0.95)
			else:
				_spawn_76mm_splash(hit_pos_76)
				if msim_76 != null and msim_76.has_method("spawn_shore_or_water_impact"):
					msim_76.call("spawn_shore_or_water_impact", hit_pos_76, false, 0.72)
			var ex_76 := _resolve_exercise_dir()
			if ex_76 != null and ex_76.has_method("is_exercise_active") and bool(ex_76.call("is_exercise_active")) and ex_76.has_method("register_weapon_hit"):
				ex_76.call("register_weapon_hit", hit_pos_76, 32.0, 42.0, "Pháo Hạm 76mm", "CSB 8002")

	for sp76 in _splash76_pool:
		if not bool(sp76["active"]):
			continue
		var age: float = float(sp76["age"]) + dt
		sp76["age"] = age
		var root76: Node3D = sp76["node"] as Node3D
		const SPLASH76_DUR: float = 1.95
		if age >= SPLASH76_DUR:
			sp76["active"] = false
			root76.visible = false
			continue
		var u := age / SPLASH76_DUR
		var rise := sin(clampf(pow(u, 0.62) * 1.06, 0.0, 1.0) * PI)
		var peak_h: float = float(sp76.get("peak_height", GUN76_SPLASH_PEAK_H))
		var core_h := maxf(0.60, rise * peak_h)
		var skirt_h := maxf(0.45, rise * peak_h * 0.56)
		var core_mi: MeshInstance3D = sp76["core_mi"] as MeshInstance3D
		var skirt_mi: MeshInstance3D = sp76["skirt_mi"] as MeshInstance3D
		var ring_mi: MeshInstance3D = sp76["ring_mi"] as MeshInstance3D
		var mat_core: StandardMaterial3D = sp76["mat_core"] as StandardMaterial3D
		var mat_skirt: StandardMaterial3D = sp76["mat_skirt"] as StandardMaterial3D
		var col_w := 0.72 + u * 1.45
		core_mi.scale = Vector3(col_w, core_h, col_w)
		core_mi.position.y = core_h * 0.5
		var sk_w := 0.85 + u * 1.90
		skirt_mi.scale = Vector3(sk_w, skirt_h, sk_w)
		skirt_mi.position.y = skirt_h * 0.5
		var ring_s := 0.65 + u * 2.85
		ring_mi.scale = Vector3(ring_s, 1.0, ring_s)
		mat_core.albedo_color.a = clampf((1.0 - u * u) * 0.94, 0.0, 0.94)
		mat_skirt.albedo_color.a = clampf((1.0 - u) * 0.74, 0.0, 0.74)

	# 6. Step Active 23mm TracerPool Bolts & Ocean SplashPool Plumes
	for entry in _tracer_pool:
		if not bool(entry["active"]):
			continue
		var age: float = float(entry["age"]) + dt
		entry["age"] = age
		var mi: MeshInstance3D = entry["node"] as MeshInstance3D
		if age >= 3.2:
			entry["active"] = false
			mi.visible = false
			continue
		var pos: Vector3 = entry["pos"] as Vector3
		var prev_pos := pos
		var vel: Vector3 = entry["vel"] as Vector3
		vel.y -= 9.81 * dt
		pos += vel * dt
		entry["pos"] = pos
		entry["vel"] = vel
		mi.global_position = pos
		if vel.length_squared() > 0.1:
			mi.look_at(pos + vel, Vector3.UP)

		# Mid-air proximity fuse check (radius <= 22m) against LiveFireExerciseDirector AIR targets ([HIGH-12])
		var ex_23_air := _resolve_exercise_dir()
		if ex_23_air != null and ex_23_air.has_method("is_exercise_active") and bool(ex_23_air.call("is_exercise_active")):
			if ex_23_air.has_method("check_air_proximity_hit"):
				var air_hit: Vector3 = ex_23_air.call("check_air_proximity_hit", prev_pos, pos, 22.0, 14.0, "Pháo 23mm Đôi", "CSB 8002") as Vector3
				if air_hit.is_finite():
					entry["active"] = false
					mi.visible = false
					var msim_23 := _resolve_missile_sim()
					if msim_23 != null and msim_23.has_method("spawn_airburst_impact"):
						msim_23.call("spawn_airburst_impact", air_hit, 0.48)
					continue

		var hit_23 := false
		var hit_shore_23 := false
		var hit_pos_23 := pos
		var mid23_x := (prev_pos.x + pos.x) * 0.5
		var mid23_y := (prev_pos.y + pos.y) * 0.5
		var mid23_z := (prev_pos.z + pos.z) * 0.5
		var ty_mid23 := _sample_shell_island_terrain_y(mid23_x, mid23_z)
		if ty_mid23 > 0.35 and mid23_y <= ty_mid23 + 1.0:
			hit_23 = true
			hit_shore_23 = true
			hit_pos_23 = Vector3(mid23_x, maxf(ty_mid23, mid23_y), mid23_z)
		else:
			var ty_23 := _sample_shell_island_terrain_y(pos.x, pos.z)
			if ty_23 > 0.35 and pos.y <= ty_23 + 1.0:
				hit_23 = true
				hit_shore_23 = true
				hit_pos_23 = Vector3(pos.x, maxf(ty_23, pos.y), pos.z)
		if not hit_23:
			var wave_y := 0.0
			if _ocean_physics != null:
				wave_y = _ocean_physics.sample_wave_height(pos.x, pos.z)
			if pos.y <= wave_y:
				hit_23 = true
				hit_pos_23 = Vector3(pos.x, wave_y, pos.z)
				_spawn_ocean_splash(hit_pos_23)
		if hit_23:
			entry["active"] = false
			mi.visible = false
			if hit_shore_23:
				var msim_23s := _resolve_missile_sim()
				if msim_23s != null and msim_23s.has_method("spawn_shore_or_water_impact"):
					msim_23s.call("spawn_shore_or_water_impact", hit_pos_23, true, 0.42)
			var ex_23 := _resolve_exercise_dir()
			if ex_23 != null and ex_23.has_method("is_exercise_active") and bool(ex_23.call("is_exercise_active")) and ex_23.has_method("register_weapon_hit"):
				ex_23.call("register_weapon_hit", hit_pos_23, 24.0, 14.0, "Pháo 23mm Đôi", "CSB 8002")

	for sp in _splash_pool:
		if not bool(sp["active"]):
			continue
		var age: float = float(sp["age"]) + dt
		sp["age"] = age
		var sroot: Node3D = sp["node"] as Node3D
		if age >= 1.05:
			sp["active"] = false
			sroot.visible = false
			continue
		var u := age / 1.05
		var rise := sin(clampf(u * 1.15, 0.0, 1.0) * PI)
		var col_mi: MeshInstance3D = sp["col_mi"] as MeshInstance3D
		var ring_mi: MeshInstance3D = sp["ring_mi"] as MeshInstance3D
		var smat: StandardMaterial3D = sp["mat"] as StandardMaterial3D
		var h := maxf(0.35, rise * 7.8)
		col_mi.scale = Vector3(0.75 + u * 1.05, h, 0.75 + u * 1.05)
		col_mi.position.y = h * 0.5
		var ring_s := 0.65 + u * 2.5
		ring_mi.scale = Vector3(ring_s, 1.0, ring_s)
		smat.albedo_color.a = clampf((1.0 - u) * 0.94, 0.0, 0.94)

	# 7. Water Cannon Pressurized Audio Loop & Engine Room MTU Diesel Warmth Boost (stopped when silent!)
	if _water_jet_player != null and is_instance_valid(_water_jet_player) and not _is_headless:
		var wc_on := _wc_active_l or _wc_active_r
		var wc_db := -11.5 if (_wc_active_l and _wc_active_r) else (-14.5 if wc_on else -68.0)
		if wc_on:
			if not _water_jet_player.playing:
				_water_jet_player.volume_db = -52.0
				_water_jet_player.play()
			_water_jet_player.volume_db = lerpf(_water_jet_player.volume_db, wc_db, clampf(dt * 7.0, 0.0, 1.0))
		elif _water_jet_player.playing:
			_water_jet_player.volume_db = lerpf(_water_jet_player.volume_db, -68.0, clampf(dt * 7.0, 0.0, 1.0))
			if _water_jet_player.volume_db <= -55.0:
				_water_jet_player.volume_db = -68.0
				_water_jet_player.stop()

	if _engine_room_player != null and is_instance_valid(_engine_room_player) and not _is_headless:
		var spd_n := clampf(absf(_speed_mps) / MAX_FORWARD_MPS, 0.0, 1.0)
		if _in_engine_room:
			var er_target_db := lerpf(-15.5, -9.5, sqrt(spd_n))
			if not _engine_room_player.playing:
				_engine_room_player.volume_db = -52.0
				_engine_room_player.play()
			_engine_room_player.volume_db = lerpf(_engine_room_player.volume_db, er_target_db, clampf(dt * 4.5, 0.0, 1.0))
			_engine_room_player.pitch_scale = lerpf(_engine_room_player.pitch_scale, lerpf(0.84, 1.24, spd_n), clampf(dt * 4.0, 0.0, 1.0))
		elif _engine_room_player.playing:
			_engine_room_player.volume_db = lerpf(_engine_room_player.volume_db, -68.0, clampf(dt * 4.5, 0.0, 1.0))
			if _engine_room_player.volume_db <= -55.0:
				_engine_room_player.volume_db = -68.0
				_engine_room_player.stop()


func fire_76mm() -> bool:
	if _is_photo_mode_open():
		return false
	if _gun76_cooldown > 0.01:
		return false
	if _turret_76mm_muzzle == null or not is_instance_valid(_turret_76mm_muzzle):
		return false
	if _shell76_pool.is_empty():
		return false

	_gun76_cooldown = GUN76_COOLDOWN_SEC
	_gun76_recoil_z = GUN76_RECOIL_Z
	if _turret_76mm_barrel != null and is_instance_valid(_turret_76mm_barrel):
		_turret_76mm_barrel.position.z = _gun76_recoil_z

	var launch_pos := _turret_76mm_muzzle.global_position
	var barrel_dir := (-_turret_76mm_muzzle.global_transform.basis.z).normalized()

	var sh := _shell76_pool[_shell76_next_idx]
	_shell76_next_idx = (_shell76_next_idx + 1) % _shell76_pool.size()
	var smi: MeshInstance3D = sh["node"] as MeshInstance3D
	sh["active"] = true
	sh["age"] = 0.0
	sh["pos"] = launch_pos
	sh["vel"] = barrel_dir * GUN76_MUZZLE_VEL + _world_vel
	sh["is_shore"] = false
	sh["target_pos"] = Vector3.ZERO
	smi.global_position = launch_pos
	smi.look_at(launch_pos + barrel_dir * 12.0, Vector3.UP)
	smi.visible = true

	_gun76_flash_timer = 0.13
	if _gun76_flash_mesh != null:
		_gun76_flash_mesh.visible = true
		_gun76_flash_mesh.scale = Vector3(1.25, 1.25, 1.25)
	if _gun76_flash_pivot != null:
		_gun76_flash_pivot.rotation.z = _rng.randf_range(0.0, TAU)

	if _audio_mgr != null and _audio_mgr.has_method("play_cannon_76mm"):
		_audio_mgr.call("play_cannon_76mm")
	var ex_f := _resolve_exercise_dir()
	if ex_f != null and ex_f.has_method("is_exercise_active") and bool(ex_f.call("is_exercise_active")) and ex_f.has_method("register_shot_fired"):
		ex_f.call("register_shot_fired", "Pháo Hạm 76mm", "CSB 8002")
	return true


func clear_active_projectiles() -> void:
	for sh in _shell76_pool:
		sh["active"] = false
		sh["age"] = 0.0
		var smi := sh.get("node") as MeshInstance3D
		if smi != null and is_instance_valid(smi):
			smi.visible = false
	for sp76 in _splash76_pool:
		sp76["active"] = false
		sp76["age"] = 0.0
		var root76 := sp76.get("node") as Node3D
		if root76 != null and is_instance_valid(root76):
			root76.visible = false
	for entry in _tracer_pool:
		entry["active"] = false
		entry["age"] = 0.0
		var mi := entry.get("node") as MeshInstance3D
		if mi != null and is_instance_valid(mi):
			mi.visible = false
	for sp in _splash_pool:
		sp["active"] = false
		sp["age"] = 0.0
		var sroot := sp.get("node") as Node3D
		if sroot != null and is_instance_valid(sroot):
			sroot.visible = false
	_firing_burst_remaining = 0
	_gun23_shot_report_accum = 0
	_gun76_flash_timer = 0.0
	if _gun76_flash_mesh != null and is_instance_valid(_gun76_flash_mesh):
		_gun76_flash_mesh.visible = false
	_flash_left_timer = 0.0
	if _flash_left_mesh != null and is_instance_valid(_flash_left_mesh):
		_flash_left_mesh.visible = false
	_flash_right_timer = 0.0
	if _flash_right_mesh != null and is_instance_valid(_flash_right_mesh):
		_flash_right_mesh.visible = false


func ai_fire_76mm_at(target_pos: Vector3, target_vel: Vector3 = Vector3.ZERO) -> bool:
	if not target_pos.is_finite():
		return false
	if _gun76_cooldown > 0.01:
		return false
	if _turret_76mm_muzzle == null or not is_instance_valid(_turret_76mm_muzzle):
		return false
	if _shell76_pool.is_empty():
		return false

	# Light ballistic velocity lead for moving USV / sea targets ([HIGH-12])
	var lead_vel := target_vel
	var ex_ai := _resolve_exercise_dir()
	if lead_vel.length_squared() < 0.01 and ex_ai != null and ex_ai.has_method("is_exercise_active") and bool(ex_ai.call("is_exercise_active")) and ex_ai.has_method("get_nearest_alive_target"):
		var ex_sea: Dictionary = ex_ai.call("get_nearest_alive_target", target_pos, "SEA") as Dictionary
		if not ex_sea.is_empty():
			var sp := ex_sea.get("pos", target_pos) as Vector3
			if Vector2(sp.x - target_pos.x, sp.z - target_pos.z).length() <= 85.0:
				var sv: Variant = ex_sea.get("vel", Vector3.ZERO)
				if sv is Vector3:
					lead_vel = sv as Vector3

	var launch_pos := _turret_76mm_muzzle.global_position
	var aim_pos := target_pos
	if lead_vel.length_squared() > 0.25:
		var d_est := maxf(25.0, Vector2(target_pos.x - launch_pos.x, target_pos.z - launch_pos.z).length())
		var v_est := clampf(sqrt(d_est * GUN76_GRAVITY * 1.18), GUN76_MUZZLE_VEL, 265.0)
		var t_est := clampf(d_est / v_est, 0.25, 8.0)
		aim_pos = target_pos + Vector3(lead_vel.x, 0.0, lead_vel.z) * (t_est * 0.85)

	# Slew bow 76mm turret toward lead aim point and hold aim for 4.5s
	if _turret_76mm_yaw != null and is_instance_valid(_turret_76mm_yaw):
		var yaw_parent := _turret_76mm_yaw.get_parent() as Node3D
		if yaw_parent != null:
			var local_t := yaw_parent.to_local(aim_pos) - _turret_76mm_yaw.position
			_ai_gun76_aim_yaw = clampf(atan2(-local_t.x, -local_t.z), -GUN76_MAX_YAW_RAD, GUN76_MAX_YAW_RAD)
			_turret_76mm_yaw.rotation.y = lerp_angle(_turret_76mm_yaw.rotation.y, _ai_gun76_aim_yaw, 0.72)

	launch_pos = _turret_76mm_muzzle.global_position
	var delta_xz := Vector3(aim_pos.x - launch_pos.x, 0.0, aim_pos.z - launch_pos.z)
	var horiz_d := maxf(25.0, delta_xz.length())
	var dir_xz := delta_xz / horiz_d
	var v_horiz := clampf(sqrt(horiz_d * GUN76_GRAVITY * 1.18), GUN76_MUZZLE_VEL, 265.0)
	var flight_t := clampf(horiz_d / v_horiz, 0.25, 12.0)
	var vy := ((aim_pos.y - launch_pos.y) + 0.5 * GUN76_GRAVITY * flight_t * flight_t) / flight_t
	_ai_gun76_aim_pitch = clampf(atan2(vy, v_horiz), GUN76_MIN_PITCH_RAD, GUN76_MAX_PITCH_RAD)
	_ai_gun76_aim_timer = 4.5
	if _turret_76mm_pitch != null and is_instance_valid(_turret_76mm_pitch):
		_turret_76mm_pitch.rotation.x = lerpf(_turret_76mm_pitch.rotation.x, _ai_gun76_aim_pitch, 0.72)

	launch_pos = _turret_76mm_muzzle.global_position
	var shell_vel := dir_xz * v_horiz + Vector3(0.0, vy, 0.0)

	_gun76_cooldown = GUN76_COOLDOWN_SEC
	_gun76_recoil_z = GUN76_RECOIL_Z
	if _turret_76mm_barrel != null and is_instance_valid(_turret_76mm_barrel):
		_turret_76mm_barrel.position.z = _gun76_recoil_z

	var sh := _shell76_pool[_shell76_next_idx]
	_shell76_next_idx = (_shell76_next_idx + 1) % _shell76_pool.size()
	var smi: MeshInstance3D = sh["node"] as MeshInstance3D
	sh["active"] = true
	sh["age"] = 0.0
	sh["pos"] = launch_pos
	sh["vel"] = shell_vel
	var dl_tx := target_pos.x - 2850.0
	var dl_tz := target_pos.z + 2450.0
	sh["is_shore"] = (dl_tx * dl_tx + dl_tz * dl_tz < 360.0 * 360.0 and RuggedTrainingIslandBuilder.sample_da_lon_height(dl_tx, dl_tz) > 0.5)
	sh["target_pos"] = aim_pos
	smi.global_position = launch_pos
	if shell_vel.length_squared() > 0.1:
		smi.look_at(launch_pos + shell_vel, Vector3.UP)
	smi.visible = true

	_gun76_flash_timer = 0.13
	if _gun76_flash_mesh != null:
		_gun76_flash_mesh.visible = true
		_gun76_flash_mesh.scale = Vector3(1.25, 1.25, 1.25)
	if _gun76_flash_pivot != null:
		_gun76_flash_pivot.rotation.z = _rng.randf_range(0.0, TAU)

	if _audio_mgr != null and _audio_mgr.has_method("play_cannon_76mm"):
		_audio_mgr.call("play_cannon_76mm")
	if ex_ai != null and ex_ai.has_method("is_exercise_active") and bool(ex_ai.call("is_exercise_active")) and ex_ai.has_method("register_shot_fired"):
		ex_ai.call("register_shot_fired", "Pháo Hạm 76mm", "CSB 8002")
	return true


func _resolve_missile_sim() -> Node:
	if _cached_missile_sim == null or not is_instance_valid(_cached_missile_sim):
		var tree := get_tree()
		if tree != null:
			_cached_missile_sim = tree.get_first_node_in_group("missile_defense_simulator")
	return _cached_missile_sim


func _resolve_exercise_dir() -> Node:
	if _cached_exercise_dir == null or not is_instance_valid(_cached_exercise_dir):
		var tree := get_tree()
		if tree != null:
			_cached_exercise_dir = tree.get_first_node_in_group("live_fire_exercise_director")
	return _cached_exercise_dir


func _spawn_76mm_splash(hit_pos: Vector3) -> void:
	if _splash76_pool.is_empty():
		return
	var sp76 := _splash76_pool[_splash76_next_idx]
	_splash76_next_idx = (_splash76_next_idx + 1) % _splash76_pool.size()
	var root76: Node3D = sp76["node"] as Node3D
	sp76["active"] = true
	sp76["age"] = 0.0
	sp76["peak_height"] = GUN76_SPLASH_PEAK_H
	sp76["base_pos"] = hit_pos
	root76.global_position = hit_pos
	root76.rotation.y = _rng.randf_range(0.0, TAU)
	root76.visible = true


func _fire_single_23mm_round() -> void:
	var use_left := (_fire_alternate_side % 2 == 0)
	_fire_alternate_side += 1
	var muzzle: Node3D = _turret_left_muzzle if use_left else _turret_right_muzzle
	if muzzle == null:
		muzzle = _turret_right_muzzle if use_left else _turret_left_muzzle
	if muzzle == null:
		return

	var launch_pos := muzzle.global_position
	var barrel_dir := (-muzzle.global_transform.basis.z).normalized()
	# Slight realistic naval autocannon dispersion
	barrel_dir = (barrel_dir + Vector3(
		_rng.randf_range(-0.012, 0.012),
		_rng.randf_range(-0.009, 0.009),
		_rng.randf_range(-0.012, 0.012)
	)).normalized()

	var entry := _tracer_pool[_tracer_next_idx]
	_tracer_next_idx = (_tracer_next_idx + 1) % _tracer_pool.size()
	var mi: MeshInstance3D = entry["node"] as MeshInstance3D
	entry["active"] = true
	entry["age"] = 0.0
	entry["pos"] = launch_pos
	entry["vel"] = barrel_dir * 185.0 + _world_vel
	mi.global_position = launch_pos
	mi.look_at(launch_pos + barrel_dir * 10.0, Vector3.UP)
	mi.visible = true

	_gun23_shot_report_accum += 1
	if _gun23_shot_report_accum >= 4:
		_gun23_shot_report_accum = 0
		var ex_23s := _resolve_exercise_dir()
		if ex_23s != null and ex_23s.has_method("is_exercise_active") and bool(ex_23s.call("is_exercise_active")) and ex_23s.has_method("register_shot_fired"):
			ex_23s.call("register_shot_fired", "Pháo 23mm Đôi", "CSB 8002")

	if use_left:
		_flash_left_timer = 0.09
		if _flash_left_mesh != null:
			_flash_left_mesh.visible = true
		if _flash_left_pivot != null:
			_flash_left_pivot.rotation.z = _rng.randf_range(0.0, TAU)
	else:
		_flash_right_timer = 0.09
		if _flash_right_mesh != null:
			_flash_right_mesh.visible = true
		if _flash_right_pivot != null:
			_flash_right_pivot.rotation.z = _rng.randf_range(0.0, TAU)

	if _cannon_sfx_player != null and is_instance_valid(_cannon_sfx_player) and not _is_headless:
		_cannon_sfx_player.pitch_scale = _rng.randf_range(0.93, 1.08)
		_cannon_sfx_player.play()


func _spawn_ocean_splash(hit_pos: Vector3) -> void:
	var sp := _splash_pool[_splash_next_idx]
	_splash_next_idx = (_splash_next_idx + 1) % _splash_pool.size()
	var sroot: Node3D = sp["node"] as Node3D
	sp["active"] = true
	sp["age"] = 0.0
	sp["base_pos"] = hit_pos
	sroot.global_position = hit_pos
	sroot.rotation.y = _rng.randf_range(0.0, TAU)
	sroot.visible = true


func _update_water_cannon_ribbons(dt: float) -> void:
	# v15.0.0 Op #2 Water Cannon Deterrence Hit Detection (zero-alloc, BOTH player self-helm AND AI helm, including while indoors)
	if (_wc_active_l or _wc_active_r) and dt > 0.0:
		_check_water_cannon_intruder_hit(dt)

	if not is_visible_in_tree():
		if _wc_mi_l != null and _wc_mi_l.visible:
			_wc_mesh_l.clear_surfaces()
			_wc_mi_l.visible = false
		if _wc_mi_r != null and _wc_mi_r.visible:
			_wc_mesh_r.clear_surfaces()
			_wc_mi_r.visible = false
		if _wc_mist_l != null and _wc_mist_l.emitting:
			_wc_mist_l.emitting = false
			_wc_mist_l.visible = false
		if _wc_mist_r != null and _wc_mist_r.emitting:
			_wc_mist_r.emitting = false
			_wc_mist_r.visible = false
		return

	var has_intruder := false
	var intruder_pos := Vector3.ZERO
	if _wc_active_l or _wc_active_r:
		var active_intruder := _get_active_intruder_vessel(0.0)
		if active_intruder != null:
			intruder_pos = active_intruder.call("get_world_pos") as Vector3 if active_intruder.has_method("get_world_pos") else active_intruder.global_position
			has_intruder = intruder_pos.is_finite()

	if _wc_active_l:
		_rebuild_single_water_arc(_wc_left_nozzle, _wc_mesh_l, _wc_mi_l, _wc_mist_l, 0.0, has_intruder, intruder_pos)
	else:
		if _wc_mi_l != null and _wc_mi_l.visible:
			_wc_mesh_l.clear_surfaces()
			_wc_mi_l.visible = false
		if _wc_mist_l != null:
			_wc_mist_l.emitting = false
			_wc_mist_l.visible = false

	if _wc_active_r:
		_rebuild_single_water_arc(_wc_right_nozzle, _wc_mesh_r, _wc_mi_r, _wc_mist_r, 1.7, has_intruder, intruder_pos)
	else:
		if _wc_mi_r != null and _wc_mi_r.visible:
			_wc_mesh_r.clear_surfaces()
			_wc_mi_r.visible = false
		if _wc_mist_r != null:
			_wc_mist_r.emitting = false
			_wc_mist_r.visible = false


func _check_water_cannon_intruder_hit(dt: float) -> void:
	var po := _resolve_phys_ops(dt)
	if po == null or not po.has_method("get_intruder_vessel") or not po.has_method("report_water_cannon_hit"):
		return
	var iv: Variant = po.call("get_intruder_vessel")
	if not (iv is Node3D) or not is_instance_valid(iv):
		return
	var intruder := iv as Node3D
	var is_live := (int(intruder.call("get_state")) != 0) if intruder.has_method("get_state") else (intruder.has_method("is_active") and bool(intruder.call("is_active")))
	if not is_live:
		return
	var i_pos: Vector3 = intruder.call("get_world_pos") as Vector3 if intruder.has_method("get_world_pos") else intruder.global_position
	var dx := i_pos.x - global_position.x
	var dz := i_pos.z - global_position.z
	var d_sq := dx * dx + dz * dz
	if d_sq > 185.0 * 185.0:
		return
	var in_sector := (autopilot_mission and _ap_mode == "deter_intruder")
	if not in_sector:
		var inv_d := 1.0 / maxf(sqrt(d_sq), 0.001)
		var dir_x := dx * inv_d
		var dir_z := dz * inv_d
		var ship_fwd_x := -sin(_yaw)
		var ship_fwd_z := -cos(_yaw)
		if (dir_x * ship_fwd_x + dir_z * ship_fwd_z) >= -0.45:
			in_sector = true
		else:
			if _wc_active_l and _wc_left_nozzle != null and is_instance_valid(_wc_left_nozzle):
				var nf_l := -_wc_left_nozzle.global_transform.basis.z
				if (nf_l.x * dir_x + nf_l.z * dir_z) >= 0.42:
					in_sector = true
			if not in_sector and _wc_active_r and _wc_right_nozzle != null and is_instance_valid(_wc_right_nozzle):
				var nf_r := -_wc_right_nozzle.global_transform.basis.z
				if (nf_r.x * dir_x + nf_r.z * dir_z) >= 0.42:
					in_sector = true
	if in_sector:
		po.call("report_water_cannon_hit", "CSB 8002", dt, global_position)


func _rebuild_single_water_arc(
	nozzle: Node3D,
	mesh: ImmediateMesh,
	mi: MeshInstance3D,
	mist: GPUParticles3D,
	phase_off: float,
	has_intruder: bool = false,
	intruder_pos: Vector3 = Vector3.ZERO
) -> void:
	if nozzle == null or mesh == null or mi == null:
		return
	mesh.clear_surfaces()
	var p0 := nozzle.global_position
	# Anchor ImmediateMesh MeshInstance3D directly at nozzle p0 using local offsets (pt - p0)
	# so frustum culling ALWAYS stays centered on the live arc even far from world origin (0,0,0)!
	mi.global_position = p0
	mi.global_basis = Basis.IDENTITY

	var launch_dir := (-nozzle.global_transform.basis.z).normalized()
	# Pressurized naval monitor jet velocity (~29.5 m/s + ship velocity -> dramatic 65-75m parabolic arc!)
	var v0 := launch_dir * 29.5 + _world_vel * 0.65
	var g := -9.81

	# Solve approximate time until hitting sea Y = 0
	var disc := v0.y * v0.y - 2.0 * g * p0.y
	var t_hit := 2.8
	if disc >= 0.0:
		t_hit = clampf((-v0.y - sqrt(disc)) / g, 0.6, 4.8)

	# Clamp jet arc against active IntruderVessel flank so spray impacts the hull instead of piercing through
	var hit_intruder := false
	if has_intruder:
		var v_horiz := sqrt(v0.x * v0.x + v0.z * v0.z)
		if v_horiz > 1.0:
			var to_ix := intruder_pos.x - p0.x
			var to_iz := intruder_pos.z - p0.z
			var dist_to_intruder := sqrt(to_ix * to_ix + to_iz * to_iz)
			if dist_to_intruder > 1.0 and dist_to_intruder <= 185.0:
				var inv_vh := 1.0 / v_horiz
				var jx := v0.x * inv_vh
				var jz := v0.z * inv_vh
				var inv_d := 1.0 / dist_to_intruder
				var cos_ang := jx * (to_ix * inv_d) + jz * (to_iz * inv_d)
				var perp_dist := absf(to_ix * jz - to_iz * jx)
				if cos_ang >= 0.65 and perp_dist <= 38.0:
					var max_range := v_horiz * t_hit
					var clamped_range := minf(max_range, maxf(14.0, dist_to_intruder - 5.5))
					if clamped_range < max_range:
						t_hit = clampf(clamped_range * inv_vh, 0.25, t_hit)
						hit_intruder = true

	const SEGS: int = 22
	if _wc_pts_buf.size() != SEGS + 1:
		_wc_pts_buf.resize(SEGS + 1)
	for i: int in range(SEGS + 1):
		var u: float = float(i) / float(SEGS)
		var t: float = u * t_hit
		var pt: Vector3 = p0 + v0 * t + Vector3(0.0, 0.5 * g * t * t, 0.0)
		# Subtle organic spray flutter expanding near impact
		var wobble: float = sin(_anim_t * 14.0 - u * 11.0 + phase_off) * (0.04 + u * 0.24)
		pt.y += wobble * 0.45
		_wc_pts_buf[i] = pt - p0
	var hit_pos: Vector3 = p0 + _wc_pts_buf[SEGS]
	if _ocean_physics != null:
		var sea_y: float = _ocean_physics.sample_wave_height(hit_pos.x, hit_pos.z)
		if hit_intruder:
			hit_pos.y = maxf(hit_pos.y, sea_y + 0.4)
		else:
			hit_pos.y = sea_y

	mesh.surface_begin(Mesh.PRIMITIVE_TRIANGLES, _wc_mat)
	for i: int in range(SEGS):
		var u0: float = float(i) / float(SEGS)
		var u1: float = float(i + 1) / float(SEGS)
		var a: Vector3 = _wc_pts_buf[i]
		var b: Vector3 = _wc_pts_buf[i + 1]
		var seg_dir: Vector3 = (b - a).normalized()
		var side: Vector3 = seg_dir.cross(Vector3.UP)
		if side.length_squared() < 0.001:
			side = Vector3.RIGHT
		else:
			side = side.normalized()
		var up_v: Vector3 = side.cross(seg_dir).normalized()

		var w0: float = lerpf(0.24, 1.65, pow(u0, 1.12))
		var w1: float = lerpf(0.24, 1.65, pow(u1, 1.12))
		var pulse0: float = 0.88 + 0.12 * sin(_anim_t * 18.0 - u0 * 14.0 + phase_off)
		var pulse1: float = 0.88 + 0.12 * sin(_anim_t * 18.0 - u1 * 14.0 + phase_off)
		var c0 := Color(0.96, 0.99, 1.0, clampf(lerpf(0.96, 0.56, u0) * pulse0, 0.25, 0.98))
		var c1 := Color(0.96, 0.99, 1.0, clampf(lerpf(0.96, 0.56, u1) * pulse1, 0.25, 0.98))

		# Crossed ribbon (+ cross-section, zero-alloc loop)
		for pass_i: int in range(2):
			var axis: Vector3 = side if pass_i == 0 else up_v
			var a_l: Vector3 = a - axis * w0
			var a_r: Vector3 = a + axis * w0
			var b_l: Vector3 = b - axis * w1
			var b_r: Vector3 = b + axis * w1

			mesh.surface_set_color(c0); mesh.surface_add_vertex(a_l)
			mesh.surface_set_color(c0); mesh.surface_add_vertex(a_r)
			mesh.surface_set_color(c1); mesh.surface_add_vertex(b_r)

			mesh.surface_set_color(c0); mesh.surface_add_vertex(a_l)
			mesh.surface_set_color(c1); mesh.surface_add_vertex(b_r)
			mesh.surface_set_color(c1); mesh.surface_add_vertex(b_l)
	mesh.surface_end()
	mi.visible = true

	if mist != null and is_instance_valid(mist):
		mist.global_position = hit_pos + Vector3(0.0, 0.45, 0.0)
		mist.visible = true
		mist.emitting = true


# ==============================================================================
# MECHANICAL SUBSYSTEMS & LIVE ANIMATION OF 5 COAST GUARD CREW NPCS
# ==============================================================================
func _update_vehicle_flag_wind() -> void:
	if _flag_mat == null:
		return
	var wind_dir_xz: Vector2 = GameState.wind_dir_xz if GameState != null else Vector2(-0.70710678, 0.70710678)
	var wind_mps: float = (GameState.wind_speed_kmh * GameState.KMH_TO_MPS) if GameState != null else 0.0
	var ship_vel_xz := Vector2.ZERO
	if not _is_moored_at_berth:
		if _hydro != null:
			ship_vel_xz = _hydro.world_vel_xz
		else:
			ship_vel_xz = Vector2(_world_vel.x, _world_vel.z)
	var apparent_w: Vector2 = wind_dir_xz * wind_mps - ship_vel_xz
	var app_spd_mps: float = apparent_w.length()
	var app_dir: Vector2 = (apparent_w / app_spd_mps) if app_spd_mps > 0.05 else wind_dir_xz
	if app_dir.length_squared() <= 1e-6:
		app_dir = Vector2(-0.70710678, 0.70710678)
	else:
		app_dir = app_dir.normalized()
	var app_str: float = GameState.wind_kmh_to_strength(app_spd_mps * 3.6) if GameState != null else 0.45
	var flag_ph: float = OceanPhysics.flag_phase if OceanPhysics != null else 0.0
	_flag_mat.set_shader_parameter(PARAM_FLAG_WIND_DIR, app_dir)
	_flag_mat.set_shader_parameter(PARAM_FLAG_WIND_STR, app_str)
	_flag_mat.set_shader_parameter(PARAM_FLAG_PHASE, flag_ph)


func _update_mechanical_subsystems(dt: float, throttle: float) -> void:
	_update_vehicle_flag_wind()
	# 1. Twin Mast Radars spinning continuously
	for i in range(_radars.size()):
		var rad := _radars[i]
		if rad != null and is_instance_valid(rad):
			rad.rotation.y = wrapf(rad.rotation.y + dt * (1.55 + float(i) * 0.72), -PI, PI)

	# 2. Twin Underwater Bronze Propellers proportional to surge + throttle w/ differential RPM in hard turns
	if not _is_moored_at_berth:
		var surge_val: float = _hydro.surge_mps if _hydro != null else _speed_mps
		var prop_thr: float = _active_throttle if absf(_active_throttle) > 0.02 else throttle
		var base_spin: float = (surge_val * 1.10 + prop_thr * 2.2) * dt
		if absf(base_spin) > 0.001 or (absf(_rudder) > 0.08 and _ap_phase == 5):
			var diff_factor: float = clampf(_rudder, -1.0, 1.0) * 0.28 if absf(_rudder) > 0.08 else 0.0
			for i in range(_propellers.size()):
				var prop := _propellers[i]
				if prop != null and is_instance_valid(prop):
					var is_port: bool = (i % 2 == 0)
					var dir_s: float = 1.0 if is_port else -1.0
					# Outer propeller spins faster (+28%), inner propeller slower (-28%) during hard turns
					var side_mul: float = (1.0 + diff_factor) if is_port else (1.0 - diff_factor)
					var prop_spin: float = base_spin * side_mul
					if absf(base_spin) <= 0.001 and _ap_phase == 5:
						prop_spin = (diff_factor * 4.5 * dt) * (1.0 if is_port else -1.0)
					prop.rotation.z = wrapf(prop.rotation.z + prop_spin * dir_s, -PI, PI)

	# 3. Twin Rudders matched directly to physical hydraulic rudder_rad (zero double-lag)
	var phys_rud_rad: float = _hydro.rudder_rad if _hydro != null else (_rudder * deg_to_rad(35.0))
	for rud in _rudders:
		if rud != null and is_instance_valid(rud):
			rud.rotation.y = phys_rud_rad

	# 4. Bridge IBS Helm Steering Wheel rotating smoothly with rudder input
	if _helm_wheel != null and is_instance_valid(_helm_wheel):
		_helm_wheel.rotation.z = lerpf(_helm_wheel.rotation.z, -_rudder * 1.65, clampf(dt * 6.5, 0.0, 1.0))

	# 5. Twin Animated IBS EOT Throttle Levers (Port & Stbd MTU engines pitching forward Ahead / aft Astern)
	var eff_thr: float = 0.0
	if not _is_moored_at_berth:
		if absf(_active_throttle) > 0.02:
			eff_thr = clampf(_active_throttle, -1.0, 1.0)
		elif absf(throttle) > 0.02:
			eff_thr = clampf(throttle, -1.0, 1.0)
		elif _use_throttle_override:
			eff_thr = _throttle_override
		else:
			eff_thr = clampf(_speed_mps / MAX_FORWARD_MPS, -1.0, 1.0)
	var diff_rud: float = _rudder * 0.07 if not _is_moored_at_berth else 0.0
	var target_eot_l: float = clampf(-eff_thr * 0.72 - diff_rud, -0.78, 0.64)
	var target_eot_r: float = clampf(-eff_thr * 0.72 + diff_rud, -0.78, 0.64)
	var eot_blend: float = clampf(dt * 6.5, 0.0, 1.0)
	if _eot_lever_l != null and is_instance_valid(_eot_lever_l):
		_eot_lever_l.rotation.x = lerpf(_eot_lever_l.rotation.x, target_eot_l, eot_blend)
	if _eot_lever_r != null and is_instance_valid(_eot_lever_r):
		_eot_lever_r.rotation.x = lerpf(_eot_lever_r.rotation.x, target_eot_r, eot_blend)

	# 6. Port Side Davit Crane Smooth Swing-Out Animation (pivots arms from x=-4.52 stowed outboard to x=-8.50!)
	var dav_target: float = 1.0 if _port_davit_deployed else 0.0
	if absf(_port_davit_swing_t - dav_target) > 0.001:
		_port_davit_swing_t = move_toward(_port_davit_swing_t, dav_target, dt * 0.65)
		_apply_port_davit_pose()


func _apply_port_davit_pose() -> void:
	var s: float = _port_davit_swing_t * _port_davit_swing_t * (3.0 - 2.0 * _port_davit_swing_t)
	var arm_rot_z: float = s * 1.28
	var show_cables: bool = _port_davit_cables_active and (_port_davit_swing_t > 0.05)
	var cable_len: float = lerpf(0.60, 6.20, s)
	if _port_davit_arm_fwd != null and is_instance_valid(_port_davit_arm_fwd):
		_port_davit_arm_fwd.rotation.z = arm_rot_z
	if _port_davit_arm_aft != null and is_instance_valid(_port_davit_arm_aft):
		_port_davit_arm_aft.rotation.z = arm_rot_z
	if _port_davit_cable_fwd != null and is_instance_valid(_port_davit_cable_fwd):
		_port_davit_cable_fwd.visible = show_cables
		_port_davit_cable_fwd.rotation.z = -arm_rot_z
		_port_davit_cable_fwd.scale = Vector3(1.0, cable_len, 1.0)
	if _port_davit_cable_aft != null and is_instance_valid(_port_davit_cable_aft):
		_port_davit_cable_aft.visible = show_cables
		_port_davit_cable_aft.rotation.z = -arm_rot_z
		_port_davit_cable_aft.scale = Vector3(1.0, cable_len, 1.0)


func _sync_lod_visibility() -> void:
	var cam := get_viewport().get_camera_3d()
	var dist_sq := INF
	if cam != null:
		dist_sq = cam.global_position.distance_squared_to(global_position)
	var viewing_interior_walk := _is_controlling and not _drone_remote_paused and _is_walking_onboard and _cic_station.is_empty()
	var in_enclosed_lower := is_in_enclosed_lower_compartment()
	var in_aft_cabin := viewing_interior_walk and _onboard_local_pos.y < 8.0 and _onboard_local_pos.z >= 6.1 and absf(_onboard_local_pos.x) >= 1.08
	if _lower_interior_group != null and is_instance_valid(_lower_interior_group):
		_lower_interior_group.visible = viewing_interior_walk
	if _bridge_interior_mi != null and is_instance_valid(_bridge_interior_mi):
		_bridge_interior_mi.visible = not (in_enclosed_lower or in_aft_cabin)
	if _bridge_controls_group != null and is_instance_valid(_bridge_controls_group):
		_bridge_controls_group.visible = _is_controlling and not _drone_remote_paused and _cic_station.is_empty() and ((not _is_walking_onboard and _cam_mode == 1) or (_is_walking_onboard and _onboard_local_pos.y >= 9.5))
	if _deck_crew_group != null and is_instance_valid(_deck_crew_group):
		_deck_crew_group.visible = (not in_enclosed_lower and not in_aft_cabin) and ((_is_controlling and not _drone_remote_paused) or (dist_sq <= 65.0 * 65.0))
	if _underwater_drive_group != null and is_instance_valid(_underwater_drive_group):
		_underwater_drive_group.visible = (not _is_moored_at_berth) and (not viewing_interior_walk) and (dist_sq <= 62.0 * 62.0)


func _update_crew_animations(dt: float) -> void:
	_lod_vis_accum += dt
	if _lod_vis_accum >= 0.25:
		_lod_vis_accum = 0.0
		_sync_lod_visibility()

	if _crew_rigs.is_empty():
		return
	var deck_vis := _deck_crew_group == null or _deck_crew_group.visible
	var lower_vis := _lower_interior_group == null or _lower_interior_group.visible
	if not deck_vis and not lower_vis:
		return
	# Throttle crew bone updates cleanly to ~20Hz when not directly aboard (saves mobile CPU!)
	_crew_anim_accum += dt
	var min_interval := 0.033 if _is_controlling else 0.066
	if _crew_anim_accum < min_interval:
		return
	var step_dt := _crew_anim_accum
	_crew_anim_accum = 0.0

	if not _is_controlling:
		var cam := get_viewport().get_camera_3d()
		if cam != null and cam.global_position.distance_squared_to(global_position) > 48.0 * 48.0:
			return

	var heli_marshalling := (_sar_heli != null and is_instance_valid(_sar_heli) and _sar_heli.is_taking_off_or_landing())
	var blend := clampf(step_dt * 10.0, 0.05, 0.65)

	for i in range(_crew_rigs.size()):
		var entry: Dictionary = _crew_rigs[i]
		var role := str(entry.get("role", ""))
		var is_lower_role := (role == "cic_officer" or role == "medic")
		if is_lower_role:
			if not lower_vis:
				continue
		elif not deck_vis:
			continue
		var rig_v: Variant = entry.get("rig")
		if not (rig_v is Dictionary) or (rig_v as Dictionary).is_empty():
			continue
		var rig := rig_v as Dictionary
		var seated := bool(entry.get("seated", false))
		var t_off := _anim_t + float(i) * 1.17

		match role:
			"helmsman":
				if seated:
					HumanoidRigHelper.apply_pose(rig, "steer_wheel", t_off, 1.0, blend, 0.0, _rudder * 0.35, -0.04, _rudder * 0.65, 0.52, step_dt)
				else:
					HumanoidRigHelper.apply_pose(rig, "idle", t_off, 1.0, blend, 0.0, _rudder * 0.45, -0.04, _rudder * 0.65, 0.46, step_dt)
			"lookout":
				var scan_yaw := sin(_anim_t * 0.42) * 0.72
				var scan_pitch := -0.03 + sin(_anim_t * 0.28) * 0.05
				HumanoidRigHelper.apply_pose(rig, "binoculars_look", t_off, 1.0, blend, 0.0, scan_yaw, scan_pitch, 0.0, 0.46, step_dt)
			"cic_officer":
				HumanoidRigHelper.apply_pose(rig, "type_radar", t_off, 1.0, blend, 0.0, sin(_anim_t * 0.65) * 0.18, -0.06, 0.0, 0.525, step_dt)
			"medic":
				HumanoidRigHelper.apply_pose(rig, "doctor_exam", t_off, 1.0, blend, 0.0, sin(_anim_t * 0.52) * 0.22, -0.08, 0.0, 0.46, step_dt)
			"flight_deck":
				if heli_marshalling:
					# Energetic 2-hand flight-deck wand marshalling during SAR Heli spool-up, takeoff & landing!
					HumanoidRigHelper.apply_pose(rig, "marshall_dual_wave", _anim_t * 1.35, 1.0, blend, 0.0, sin(_anim_t * 1.6) * 0.24, 0.18, 0.0, 0.46, step_dt)
				else:
					HumanoidRigHelper.apply_pose(rig, "idle", t_off, 1.0, blend, 0.0, sin(_anim_t * 0.48) * 0.35, 0.02, 0.0, 0.46, step_dt)
			_:
				HumanoidRigHelper.apply_pose(rig, "sit_chair" if seated else "idle", t_off, 1.0, blend, 0.0, 0.0, 0.0, 0.0, 0.46, step_dt)


# ==============================================================================
# PUBLIC API CONTRACT (main_world.gd, IslandCommandManager, SaveManager, CSB8002HUD)
# ==============================================================================
func get_interact_prompt() -> String:
	return "[E] Lên Tàu Cảnh Sát Biển CSB 8002 · DN-2000"


func get_interact_world_pos() -> Vector3:
	var dist_berth := Vector2(global_position.x - BERTH_POS.x, global_position.z - BERTH_POS.z).length()
	if dist_berth < 26.0:
		return PIER_INTERACT_POS
	return global_position + Vector3(0.0, 5.5, 0.0)


func get_interact_radius() -> float:
	return 18.0


func _is_oil_rig_boat_landing_transfer(world_pos: Vector3) -> bool:
	if world_pos.y < 1.2 or world_pos.y > 6.5:
		return false
	if Vector2(world_pos.x, world_pos.z).distance_squared_to(OIL_RIG_LANDING_XZ) > 10.0 * 10.0:
		return false
	var pos2 := Vector2(global_position.x, global_position.z)
	var bow_xz := pos2 + Vector2(-sin(_yaw), -cos(_yaw)) * 32.0
	return pos2.distance_to(OIL_RIG_LANDING_XZ) <= 54.0 or bow_xz.distance_to(OIL_RIG_LANDING_XZ) <= 42.0


## [H5] Hull-box boarding check: Finger Pier 3 gangway OR anywhere alongside the 90m Damen OPV hull (including swimmers)!
func is_player_in_boarding_zone(world_pos: Vector3) -> bool:
	var dist_berth := Vector2(global_position.x - BERTH_POS.x, global_position.z - BERTH_POS.z).length()
	if dist_berth < 26.0 and world_pos.distance_squared_to(PIER_INTERACT_POS) <= 18.0 * 18.0:
		return true
	if _is_oil_rig_boat_landing_transfer(world_pos):
		return true
	var local_p := to_local(world_pos)
	if absf(local_p.x) <= 14.5 and absf(local_p.z) <= 44.0 and local_p.y >= -8.0 and local_p.y <= 18.0:
		return true
	return world_pos.distance_squared_to(get_interact_world_pos()) <= 18.0 * 18.0


func get_boarding_distance_sq(world_pos: Vector3) -> float:
	var dist_berth := Vector2(global_position.x - BERTH_POS.x, global_position.z - BERTH_POS.z).length()
	if dist_berth < 26.0 and world_pos.distance_squared_to(PIER_INTERACT_POS) <= 18.0 * 18.0:
		return minf(world_pos.distance_squared_to(PIER_INTERACT_POS), 2.0)
	if _is_oil_rig_boat_landing_transfer(world_pos):
		return 16.0
	var local_p := to_local(world_pos)
	if absf(local_p.x) <= 14.5 and absf(local_p.z) <= 44.0 and local_p.y >= -8.0 and local_p.y <= 18.0:
		return 1.8
	return world_pos.distance_squared_to(get_interact_world_pos())


func enter_vehicle(player: Node3D) -> void:
	if is_busy_with_sar():
		abort_maritime_sar(false)
	_player_ref = player
	_is_controlling = true
	_is_walking_onboard = false
	_cic_station = ""
	_cic_23mm_holding = false
	_drone_remote_paused = false
	_xo_temp_hold_active = false
	_in_engine_room = false
	_cam_mode = 0
	_touch_move = Vector2.ZERO
	_touch_rudder = 0.0
	_orbit_yaw = 0.0
	_orbit_pitch = -0.20
	_cam_idle_timer = 0.0
	_cam_follow_yaw = _yaw
	_bridge_yaw = 0.0
	_bridge_pitch = -0.05
	var spawn_v: Variant = _interact_points.get("walk_spawn", Vector3(0.0, 11.40, -5.0))
	if spawn_v is Vector3:
		_onboard_local_pos = spawn_v as Vector3
	_onboard_local_yaw = 0.0
	_onboard_local_pitch = -0.04
	_sync_player_onboard_transform()
	_sync_lod_visibility()
	_refresh_active_camera_and_lights()
	walk_mode_changed.emit(false)
	if _hud_ref != null and is_instance_valid(_hud_ref) and _hud_ref.has_method("show_for_vessel"):
		_hud_ref.call("show_for_vessel", self)
	vessel_announcement.emit("[HẠM ĐỘI] Đã lên Tàu Cảnh Sát Biển CSB 8002 · DN-2000! Nhấn [V] đổi Buồng Lái, [C] Đi Dạo Khoang, [F] Pháo 23mm, [R] Vòi Rồng!")


func exit_vehicle() -> Vector3:
	if _binoculars_active:
		set_binoculars_view(false)
	var exiting_player := _player_ref
	var was_rope_ladder_override := _use_pending_exit_override
	_is_controlling = false
	_is_walking_onboard = false
	_touch_sprint_active = false
	_is_sprinting_now = false
	_cic_station = ""
	_cic_23mm_holding = false
	_drone_remote_paused = false
	_xo_temp_hold_active = false
	_in_engine_room = false
	_rmb_looking = false
	_release_mouse_capture()
	_touch_move = Vector2.ZERO
	_touch_rudder = 0.0
	_use_throttle_override = false
	_throttle_override = 0.0
	_active_throttle = 0.0
	_firing_burst_remaining = 0
	_wc_active_l = false
	_wc_active_r = false
	_wc_independent_lock_l = false
	_wc_independent_lock_r = false
	_active_onboard_prompt = ""
	_active_onboard_action = ""
	_sync_lod_visibility()
	_refresh_active_camera_and_lights()
	walk_mode_changed.emit(false)
	if _hud_ref != null and is_instance_valid(_hud_ref) and _hud_ref.has_method("hide_hud"):
		_hud_ref.call("hide_hud")
	_player_ref = null

	var pos2 := Vector2(global_position.x, global_position.z)
	if not autopilot_mission and pos2.distance_to(Vector2(BERTH_POS.x, BERTH_POS.z)) < 8.0 and absf(_speed_mps) < 1.2:
		_set_moored_at_berth(true)

	var disembark_pos := _find_smart_disembark_position()
	if _last_exit_was_overboard:
		# Stop autopilot & throttle so CSB 8002 coasts smoothly to 0 km/h right where it is in open ocean!
		autopilot_mission = false
		_ap_mode = ""
		_ap_phase = 0
		_ap_mission_label = "Giữ Vị Trí Ngoài Khơi"
		if not _rope_ladder_deployed:
			_rope_ladder_deployed = true
			if _port_rope_ladder_mesh != null and is_instance_valid(_port_rope_ladder_mesh):
				_port_rope_ladder_mesh.visible = true
			rope_ladder_toggled.emit(true)
		if exiting_player != null and is_instance_valid(exiting_player) and exiting_player.has_method("prepare_overboard_swim"):
			exiting_player.call("prepare_overboard_swim")
		if not was_rope_ladder_override:
			vessel_announcement.emit("[HẠM ĐỘI] Thủ Trưởng nhảy xuống biển bên mạn trái tàu CSB 8002! Đã tự động thả Thang Dây — bơi lại gần và nhấn [E] để leo lên tàu.")
	return disembark_pos


func _find_smart_disembark_position() -> Vector3:
	# Honor Port Rope Ladder ocean disembark override so Commander drops directly into the ocean to swim!
	if _use_pending_exit_override:
		_use_pending_exit_override = false
		_last_exit_was_overboard = true
		return _pending_exit_override_pos

	_last_exit_was_overboard = false
	var pos2 := Vector2(global_position.x, global_position.z)

	# 1. All 6 Offshore Island Landing Piers / Beaches (< 28m for large ships, supporting both broadside & bow-in approaches!)
	var fwd_xz := Vector2(-sin(_yaw), -cos(_yaw))
	var bow_xz := pos2 + fwd_xz * 32.0
	var stern_xz := pos2 - fwd_xz * 32.0
	if _dist_to_rect(pos2, -725.3, -714.7, -1604.1, -1578.1) < 28.0 or pos2.distance_to(SONG_TU_TAY_APPROACH_XZ) < 28.0 or bow_xz.distance_to(SONG_TU_TAY_APPROACH_XZ) < 22.0:
		return SONG_TU_TAY_PIER_EXIT
	if _dist_to_rect(pos2, 1314.7, 1325.3, 377.0, 403.0) < 28.0 or pos2.distance_to(SINH_TON_APPROACH_XZ) < 28.0 or bow_xz.distance_to(SINH_TON_APPROACH_XZ) < 22.0:
		return SINH_TON_PIER_EXIT
	if _dist_to_rect(pos2, -1355.3, -1344.7, -238.6, -212.6) < 28.0 or pos2.distance_to(NAM_YET_APPROACH_XZ) < 28.0 or bow_xz.distance_to(NAM_YET_APPROACH_XZ) < 22.0:
		return NAM_YET_PIER_EXIT
	if pos2.distance_to(Vector2(DA_LON_LANDING_EXIT.x, DA_LON_LANDING_EXIT.z)) < 28.0 or pos2.distance_to(DA_LON_APPROACH_XZ) < 28.0 or bow_xz.distance_to(DA_LON_APPROACH_XZ) < 22.0:
		return DA_LON_LANDING_EXIT
	if pos2.distance_to(Vector2(DA_TAY_LANDING_EXIT.x, DA_TAY_LANDING_EXIT.z)) < 28.0 or pos2.distance_to(DA_TAY_APPROACH_XZ) < 28.0 or bow_xz.distance_to(DA_TAY_APPROACH_XZ) < 22.0:
		return DA_TAY_LANDING_EXIT
	if pos2.distance_to(Vector2(AN_BANG_LANDING_EXIT.x, AN_BANG_LANDING_EXIT.z)) < 28.0 or pos2.distance_to(AN_BANG_APPROACH_XZ) < 28.0 or bow_xz.distance_to(AN_BANG_APPROACH_XZ) < 22.0:
		return AN_BANG_LANDING_EXIT

	# 2. DK1/15 West Boat Landing (<= 45m checking center, bow & stern to clear 52m DK1 piling push-out!)
	var dk1_xz := Vector2(DK1_WEST_LANDING.x, DK1_WEST_LANDING.z)
	if minf(pos2.distance_to(dk1_xz), minf(bow_xz.distance_to(dk1_xz), stern_xz.distance_to(dk1_xz))) <= 45.0:
		return DK1_WEST_LANDING

	# 2b. Oil Rig Dai Hung-TS West Boat Landing (< 54m midship or < 42m bow clears 52m push-out!)
	if pos2.distance_to(OIL_RIG_LANDING_XZ) < 54.0 or bow_xz.distance_to(OIL_RIG_LANDING_XZ) < 42.0:
		return OIL_RIG_BOAT_LANDING

	# 3. Truong Sa Harbor Piers (< 22m)
	if pos2.distance_to(Vector2(BERTH_POS.x, BERTH_POS.z)) < 22.0:
		return PIER_EXIT_POS
	if _dist_to_rect(pos2, 210.0, 226.0, 6.0, 108.0) < 22.0:
		if pos2.distance_to(Vector2(BERTH_POS.x, BERTH_POS.z)) < 30.0:
			return PIER_EXIT_POS
		return Vector3(218.0, 3.05, clampf(pos2.y, 12.0, 102.0))
	if _dist_to_rect(pos2, 10.0, 126.0, -12.7, 6.0) < 22.0:
		return Vector3(clampf(pos2.x, 18.0, 122.0), 3.05, -2.0)
	if _dist_to_rect(pos2, 126.0, 250.0, -10.0, 6.0) < 22.0:
		return Vector3(clampf(pos2.x, 130.0, 244.0), 3.05, -2.0)
	if _dist_to_rect(pos2, 142.0, 158.0, 6.0, 100.0) < 22.0:
		return Vector3(150.0, 3.05, clampf(pos2.y, 12.0, 94.0))
	if _dist_to_rect(pos2, 402.0, 420.0, -10.0, 150.0) < 22.0 and (pos2.x >= 394.0 or pos2.y >= 115.0 or pos2.y <= -6.0):
		return Vector3(415.0, 3.05, clampf(pos2.y, 4.0, 142.0))
	if _dist_to_rect(pos2, 354.0, 402.0, -10.0, 4.0) < 22.0:
		return Vector3(clampf(pos2.x, 358.0, 398.0), 3.05, -3.0)
	if _dist_to_rect(pos2, -110.0, -17.0, -48.0, -32.0) < 22.0:
		return Vector3(clampf(pos2.x, -104.0, -24.0), 3.05, -36.0)
	if _dist_to_rect(pos2, -214.0, -206.0, -118.0, -74.0) < 22.0:
		return Vector3(-210.0, 2.85, clampf(pos2.y, -114.0, -76.5))
	if _dist_to_rect(pos2, -245.0, -148.0, -138.0, -118.0) < 22.0:
		return Vector3(clampf(pos2.x, -240.0, -154.0), 2.85, -122.0)

	# 4. Truong Sa Sandy Beach (< 22m from waterline t = 1.08)
	if _ocean_physics != null:
		var island_c: Vector2 = _ocean_physics.ISLAND_CENTER
		var rel: Vector2 = pos2 - island_c
		var r_cur: float = rel.length()
		var ang: float = atan2(rel.y, rel.x)
		var shore_r: float = float(_ocean_physics.truong_sa_shore_radius(ang))
		var water_edge_r := shore_r * 1.08
		if (r_cur - water_edge_r) < 22.0:
			if pos2.x >= 55.0 and pos2.x <= 185.0 and pos2.y >= -135.0 and pos2.y <= -45.0:
				var by: float = float(_ocean_physics.sample_truong_sa_terrain_y(TRUONG_SA_BEACH_XZ.x, TRUONG_SA_BEACH_XZ.y))
				return Vector3(TRUONG_SA_BEACH_XZ.x, maxf(0.95, by + 0.14), TRUONG_SA_BEACH_XZ.y)
			var land_r := shore_r * 0.96
			var land_xz: Vector2 = island_c + rel.normalized() * land_r
			var ly: float = float(_ocean_physics.sample_truong_sa_terrain_y(land_xz.x, land_xz.y))
			return Vector3(land_xz.x, maxf(0.95, ly + 0.14), land_xz.y)

	# 5. Open Ocean: drop directly into the sea beside the Port Rope Ladder (never teleport back to harbor!)
	_last_exit_was_overboard = true
	return get_rope_ladder_water_world_pos()


static func _dist_to_rect(p: Vector2, x0: float, x1: float, z0: float, z1: float) -> float:
	var dx := maxf(maxf(x0 - p.x, p.x - x1), 0.0)
	var dz := maxf(maxf(z0 - p.y, p.y - z1), 0.0)
	return sqrt(dx * dx + dz * dz)


# ==============================================================================
# PORT ROPE LADDER, 76MM TURRET & PORT DAVIT PUBLIC APIS (Wave 2 / Wave 3 Ready)
# ==============================================================================
func is_rope_ladder_deployed() -> bool:
	return _rope_ladder_deployed


func toggle_rope_ladder() -> void:
	_rope_ladder_deployed = not _rope_ladder_deployed
	if _port_rope_ladder_mesh != null and is_instance_valid(_port_rope_ladder_mesh):
		_port_rope_ladder_mesh.visible = _rope_ladder_deployed
	rope_ladder_toggled.emit(_rope_ladder_deployed)
	if _rope_ladder_deployed:
		vessel_announcement.emit("[HẠM ĐỘI] Đã thả Thang Dây mạn trái xuống mặt biển! Nhấn [E] để leo xuống biển bơi.")
	else:
		vessel_announcement.emit("[HẠM ĐỘI] Đã thu gọn Thang Dây mạn trái lên boong tàu CSB 8002.")


func get_rope_ladder_water_world_pos() -> Vector3:
	var right_xz := Vector2(cos(_yaw), -sin(_yaw))
	var fwd_xz := Vector2(-sin(_yaw), -cos(_yaw))
	var drop_xz := Vector2(global_position.x, global_position.z) - right_xz * OVERBOARD_SIDE_OFFSET + fwd_xz * 0.50
	var wave_y := 0.0
	if _ocean_physics != null and _ocean_physics.has_method("sample_wave_height"):
		wave_y = float(_ocean_physics.call("sample_wave_height", drop_xz.x, drop_xz.y))
	return Vector3(drop_xz.x, wave_y - 0.55, drop_xz.y)


func board_from_rope_ladder(player: Node3D) -> void:
	_player_ref = player
	_is_controlling = true
	_is_walking_onboard = true
	_cic_station = ""
	_cic_23mm_holding = false
	_drone_remote_paused = false
	_xo_temp_hold_active = false
	_in_engine_room = false
	_cam_mode = 1
	_use_pending_exit_override = false
	_touch_move = Vector2.ZERO
	_touch_rudder = 0.0
	_orbit_yaw = 0.0
	_orbit_pitch = -0.20
	_cam_idle_timer = 0.0
	_cam_follow_yaw = _yaw
	_bridge_yaw = 0.0
	_bridge_pitch = -0.05
	_onboard_local_pos = Vector3(-5.25, 4.65, -0.50)
	_onboard_local_yaw = -PI * 0.5
	_onboard_local_pitch = -0.04
	if not _rope_ladder_deployed:
		_rope_ladder_deployed = true
		if _port_rope_ladder_mesh != null and is_instance_valid(_port_rope_ladder_mesh):
			_port_rope_ladder_mesh.visible = true
	_sync_player_onboard_transform()
	_sync_lod_visibility()
	_refresh_active_camera_and_lights()
	walk_mode_changed.emit(true)
	if _hud_ref != null and is_instance_valid(_hud_ref) and _hud_ref.has_method("show_for_vessel"):
		_hud_ref.call("show_for_vessel", self)
	vessel_announcement.emit("[HẠM ĐỘI] Thủ Trưởng đã leo thang dây mạn trái lên boong tàu CSB 8002!")


func board_from_rhib_hoist(player: Node3D) -> void:
	_player_ref = player
	_is_controlling = true
	_is_walking_onboard = true
	_cic_station = ""
	_cic_23mm_holding = false
	_drone_remote_paused = false
	_xo_temp_hold_active = false
	_in_engine_room = false
	_cam_mode = 1
	_use_pending_exit_override = false
	_touch_move = Vector2.ZERO
	_touch_rudder = 0.0
	_orbit_yaw = 0.0
	_orbit_pitch = -0.20
	_cam_idle_timer = 0.0
	_cam_follow_yaw = _yaw
	_bridge_yaw = 0.0
	_bridge_pitch = -0.05
	_onboard_local_pos = Vector3(-5.15, 4.65, 5.10)
	_onboard_local_yaw = PI * 0.5
	_onboard_local_pitch = -0.10
	_sync_player_onboard_transform()
	_sync_lod_visibility()
	_refresh_active_camera_and_lights()
	walk_mode_changed.emit(true)
	if _hud_ref != null and is_instance_valid(_hud_ref) and _hud_ref.has_method("show_for_vessel"):
		_hud_ref.call("show_for_vessel", self)
	vessel_announcement.emit("[HẠM ĐỘI] Thủ Trưởng đã lên boong mạn trái tàu CSB 8002 — Cần cẩu đang kéo xuồng RHIB lên vị trí an toàn!")


func get_turret_76mm_refs() -> Dictionary:
	var in_eng_room := is_in_engine_room()
	_in_engine_room = in_eng_room
	return {
		"root": _turret_76mm_root,
		"yaw": _turret_76mm_yaw,
		"pitch": _turret_76mm_pitch,
		"barrel": _turret_76mm_barrel,
		"muzzle": _turret_76mm_muzzle,
	}


func get_port_davit_refs() -> Dictionary:
	var in_eng_room := is_in_engine_room()
	_in_engine_room = in_eng_room
	return {
		"arm_fwd": _port_davit_arm_fwd,
		"arm_aft": _port_davit_arm_aft,
		"cable_fwd": _port_davit_cable_fwd,
		"cable_aft": _port_davit_cable_aft,
		"control_box": _port_davit_control_box,
	}


func is_port_davit_deployed() -> bool:
	return _port_davit_deployed


func set_port_davit_deployed(deployed: bool) -> void:
	_port_davit_deployed = deployed
	port_davit_toggled.emit(_port_davit_deployed)


func set_port_davit_cables_visible(active: bool) -> void:
	if _port_davit_cables_active == active:
		return
	_port_davit_cables_active = active
	_apply_port_davit_pose()


func toggle_port_davit() -> void:
	_port_davit_deployed = not _port_davit_deployed
	port_davit_toggled.emit(_port_davit_deployed)
	if _port_davit_deployed:
		vessel_announcement.emit("[HẠM ĐỘI] Cần Cẩu Mạn Trái đang vươn ra ngoài mạn tàu (x = -8.50m) sẵn sàng hạ xuồng!")
	else:
		vessel_announcement.emit("[HẠM ĐỘI] Cần Cẩu Mạn Trái đang thu gọn về vị trí hành trình an toàn.")


func is_player_controlling() -> bool:
	return _is_controlling


func is_controlling() -> bool:
	return _is_controlling


func is_walking_onboard() -> bool:
	return _is_controlling and _is_walking_onboard and _cic_station.is_empty()


func is_in_engine_room() -> bool:
	return (
		_is_controlling
		and not _drone_remote_paused
		and _is_walking_onboard
		and _cic_station.is_empty()
		and _onboard_local_pos.y < 4.5
		and _onboard_local_pos.z > 3.5
	)


func is_in_enclosed_lower_compartment() -> bool:
	return (
		_is_controlling
		and not _drone_remote_paused
		and _is_walking_onboard
		and _cic_station.is_empty()
		and _onboard_local_pos.y < 3.5
		and absf(_onboard_local_pos.x) <= 4.75
		and _onboard_local_pos.z >= -9.0
		and _onboard_local_pos.z <= 16.8
	)


func get_active_cic_station() -> String:
	return _cic_station


func set_cic_23mm_trigger_held(held: bool) -> void:
	_cic_23mm_holding = held and (_cic_station == "gun_23mm") and _is_controlling and not _drone_remote_paused and not _is_photo_mode_open()


func enter_cic_station(station_id: String) -> void:
	var sid := station_id.strip_edges().to_lower()
	if sid != "gun_76mm" and sid != "gun_23mm" and sid != "water_cannon":
		return
	if not _is_controlling:
		return

	# Preserve clean walkable standing position right beside the CIC chair for seamless return
	var chair_key := "cic_" + sid
	var chair_v: Variant = _interact_points.get(chair_key, Vector3(-2.55, 5.20, -3.35))
	var chair_p: Vector3 = chair_v as Vector3 if chair_v is Vector3 else Vector3(-2.55, 5.20, -3.35)
	if _is_walking_onboard and not is_nan(_sample_onboard_floor_y(_onboard_local_pos.x, _onboard_local_pos.z, _onboard_local_pos.y)):
		_cic_return_local_pos = _onboard_local_pos
		_cic_return_local_yaw = _onboard_local_yaw
		_cic_return_local_pitch = _onboard_local_pitch
	else:
		_cic_return_local_pos = chair_p
		_cic_return_local_yaw = 0.0 if sid != "water_cannon" else PI
		_cic_return_local_pitch = -0.04

	# Preserve ship cruise speed under EOT if moving manually without autopilot
	if not autopilot_mission and absf(_speed_mps) > 0.45 and not _use_throttle_override:
		if _speed_mps < 0.0:
			_throttle_override = clampf(_speed_mps / MAX_REVERSE_MPS, -1.0, 0.0)
		else:
			_throttle_override = clampf(_speed_mps / MAX_FORWARD_MPS, 0.0, 1.0)
		_use_throttle_override = true

	if _binoculars_active:
		set_binoculars_view(false)
	_cic_station = sid
	_cic_23mm_holding = false
	_touch_move = Vector2.ZERO
	_touch_sprint_active = false
	_is_sprinting_now = false
	_touch_rudder = 0.0
	_active_onboard_prompt = ""
	_active_onboard_action = ""

	match sid:
		"gun_76mm":
			if _turret_76mm_yaw != null:
				_cic_76mm_aim_yaw = clampf(_turret_76mm_yaw.rotation.y, -GUN76_MAX_YAW_RAD, GUN76_MAX_YAW_RAD)
			if _turret_76mm_pitch != null:
				_cic_76mm_aim_pitch = clampf(maxf(_turret_76mm_pitch.rotation.x, 0.06), GUN76_MIN_PITCH_RAD, GUN76_MAX_PITCH_RAD)
			else:
				_cic_76mm_aim_pitch = 0.14
			vessel_announcement.emit("[CIC] Đã vào đài EO/FCS Pháo Hạm 76mm! Kéo màn hình để ngắm mục tiêu, nhấn KHAI HỎA 76MM / [Space].")
		"gun_23mm":
			_cic_23mm_aim_yaw = 0.0
			_cic_23mm_aim_pitch = -0.06
			vessel_announcement.emit("[CIC] Đã vào đài Pháo Hải Quân 23mm Đôi! Kéo ngắm tự do và giữ BẮN 23MM / [F] để khai hỏa.")
		"water_cannon":
			# Lock both cannons to independent CIC angles so neither side overwrites the other!
			_wc_independent_lock_l = true
			_wc_independent_lock_r = true
			if _wc_control_side == "left":
				_cic_wc_cam_yaw = _wc_yaw_l
			elif _wc_control_side == "right":
				_cic_wc_cam_yaw = _wc_yaw_r
			else:
				_cic_wc_cam_yaw = 0.5 * (_wc_yaw_l + _wc_yaw_r)
			_cic_wc_cam_pitch = -0.18
			vessel_announcement.emit("[CIC] Đã vào Đài Điều Khiển Vòi Rồng Độc Lập! Chọn Vòi Trái / Vòi Phải / Cả 2 để ngắm và phun riêng biệt.")

	_sync_lod_visibility()
	_refresh_active_camera_and_lights()
	# Hide virtual walk joystick so 100% of open screen acts as precision touch aim pad!
	walk_mode_changed.emit(false)
	cic_station_selected.emit(sid)
	if _hud_ref != null and is_instance_valid(_hud_ref) and _hud_ref.has_method("update_telemetry"):
		_hud_ref.call("update_telemetry", get_vessel_telemetry_dict())


func exit_cic_station() -> void:
	if _cic_station.is_empty():
		return
	var prev_sid := _cic_station
	_cic_station = ""
	_cic_23mm_holding = false
	_touch_move = Vector2.ZERO
	_touch_rudder = 0.0
	_is_walking_onboard = true

	var valid_y := _sample_onboard_floor_y(_cic_return_local_pos.x, _cic_return_local_pos.z, _cic_return_local_pos.y)
	if not is_nan(valid_y):
		_onboard_local_pos = Vector3(_cic_return_local_pos.x, valid_y, _cic_return_local_pos.z)
	else:
		var fallback_v: Variant = _interact_points.get("cic_" + prev_sid, Vector3(-2.55, 5.20, -3.35))
		_onboard_local_pos = fallback_v as Vector3 if fallback_v is Vector3 else Vector3(-2.55, 5.20, -3.35)
	_onboard_local_yaw = _cic_return_local_yaw
	_onboard_local_pitch = _cic_return_local_pitch

	if _walk_cam_pivot != null:
		_walk_cam_pivot.position = _onboard_local_pos + Vector3(0.0, 1.62, 0.0)
		_walk_cam_pivot.rotation = Vector3(_onboard_local_pitch, _onboard_local_yaw, 0.0)

	_sync_player_onboard_transform()
	_sync_lod_visibility()
	_refresh_active_camera_and_lights()
	walk_mode_changed.emit(true)
	vessel_announcement.emit("[CIC] Đã rời ghế tác chiến — Thủ Trưởng trở lại chế độ đi bộ trong Phòng CIC!")
	if _hud_ref != null and is_instance_valid(_hud_ref) and _hud_ref.has_method("update_telemetry"):
		_hud_ref.call("update_telemetry", get_vessel_telemetry_dict())


func set_water_cannon_side(side: String) -> void:
	var s := side.strip_edges().to_lower()
	if s != "left" and s != "right" and s != "both":
		return
	_wc_control_side = s
	# Sync observation camera smoothly toward selected monitor WITHOUT touching either cannon's aim or spray state!
	if s == "left":
		_cic_wc_cam_yaw = _wc_yaw_l
	elif s == "right":
		_cic_wc_cam_yaw = _wc_yaw_r
	else:
		_cic_wc_cam_yaw = 0.5 * (_wc_yaw_l + _wc_yaw_r)
	if _hud_ref != null and is_instance_valid(_hud_ref) and _hud_ref.has_method("update_telemetry"):
		_hud_ref.call("update_telemetry", get_vessel_telemetry_dict())


func set_water_cannon_active(side: String, active: bool) -> void:
	var s := side.strip_edges().to_lower()
	match s:
		"left":
			_wc_active_l = active
			_wc_independent_lock_l = true
		"right":
			_wc_active_r = active
			_wc_independent_lock_r = true
		"both":
			_wc_active_l = active
			_wc_active_r = active
	if _hud_ref != null and is_instance_valid(_hud_ref) and _hud_ref.has_method("update_telemetry"):
		_hud_ref.call("update_telemetry", get_vessel_telemetry_dict())


func is_water_cannon_active() -> bool:
	return _wc_active_l or _wc_active_r


func toggle_water_cannon_side(side: String) -> void:
	var s := side.strip_edges().to_lower()
	match s:
		"left":
			_wc_active_l = not _wc_active_l
			_wc_independent_lock_l = true
			vessel_announcement.emit("[CIC] Vòi Rồng Mạn Trái: %s!" % ("ĐANG PHUN CAO ÁP" if _wc_active_l else "ĐÃ TẮT"))
		"right":
			_wc_active_r = not _wc_active_r
			_wc_independent_lock_r = true
			vessel_announcement.emit("[CIC] Vòi Rồng Mạn Phải: %s!" % ("ĐANG PHUN CAO ÁP" if _wc_active_r else "ĐÃ TẮT"))
		"both":
			var any_on := _wc_active_l or _wc_active_r
			_wc_active_l = not any_on
			_wc_active_r = not any_on
			vessel_announcement.emit("[CIC] Hệ thống 2 Vòi Rồng Cao Áp: %s!" % ("PHUN CẢ 2 MẠN" if not any_on else "ĐÃ TẮT"))
	if _hud_ref != null and is_instance_valid(_hud_ref) and _hud_ref.has_method("update_telemetry"):
		_hud_ref.call("update_telemetry", get_vessel_telemetry_dict())


func aim_water_cannon_delta(dyaw: float, dpitch: float) -> void:
	# Strictly mutates ONLY the active control side so Port and Starboard stay 100% independent!
	if _wc_control_side == "left":
		_wc_yaw_l = clampf(_wc_yaw_l + dyaw, -WC_MAX_YAW_RAD, WC_MAX_YAW_RAD)
		_wc_pitch_l = clampf(_wc_pitch_l + dpitch, WC_MIN_PITCH_RAD, WC_MAX_PITCH_RAD)
		_wc_independent_lock_l = true
	elif _wc_control_side == "right":
		_wc_yaw_r = clampf(_wc_yaw_r + dyaw, -WC_MAX_YAW_RAD, WC_MAX_YAW_RAD)
		_wc_pitch_r = clampf(_wc_pitch_r + dpitch, WC_MIN_PITCH_RAD, WC_MAX_PITCH_RAD)
		_wc_independent_lock_r = true
	else:
		_wc_yaw_l = clampf(_wc_yaw_l + dyaw, -WC_MAX_YAW_RAD, WC_MAX_YAW_RAD)
		_wc_pitch_l = clampf(_wc_pitch_l + dpitch, WC_MIN_PITCH_RAD, WC_MAX_PITCH_RAD)
		_wc_yaw_r = clampf(_wc_yaw_r + dyaw, -WC_MAX_YAW_RAD, WC_MAX_YAW_RAD)
		_wc_pitch_r = clampf(_wc_pitch_r + dpitch, WC_MIN_PITCH_RAD, WC_MAX_PITCH_RAD)
		_wc_independent_lock_l = true
		_wc_independent_lock_r = true


func get_drone_launch_local_pad() -> Vector3:
	# Open-sky pad: only launch from Commander's walk position if truly under unobstructed sky
	# (bow foredeck, outer bridge wings, or aft helideck clear of SAR-01 rotor R=6.45m around z=28.94).
	if _is_walking_onboard and _cic_station.is_empty() and not _is_local_pos_indoors(_onboard_local_pos):
		var p := _onboard_local_pos
		var clear_bow := p.z <= -22.2
		var clear_wing := p.y >= 11.0 and absf(p.x) >= 5.05
		var heli_dist := Vector2(p.x, p.z - 28.94).length()
		var clear_helideck := p.z >= 20.5 and p.z <= 37.5 and heli_dist >= 7.20
		if clear_bow or clear_wing or clear_helideck:
			return p + Vector3(0.0, 1.55, 0.0)
	# Default open-sky starboard helideck apron pad: clear of aft boat-deck overhang (z <= 19.85)
	# and 1.95m clear of SAR-01 rotor disc (Y = 8.32m, z = 22.49..35.39)!
	return Vector3(3.60, 6.20, 21.35)


func set_drone_remote_handover(active: bool) -> void:
	if active:
		if _drone_remote_paused:
			return
		if _binoculars_active:
			set_binoculars_view(false)
		_pre_drone_cam_mode = _cam_mode
		_pre_drone_walking = _is_walking_onboard
		_pre_drone_cic_station = _cic_station
		_pre_drone_hud_visible = (_hud_ref != null and is_instance_valid(_hud_ref) and bool(_hud_ref.get("visible")))
		if _rmb_looking:
			_rmb_looking = false
			_release_mouse_capture()
		_touch_move = Vector2.ZERO
		_touch_sprint_active = false
		_is_sprinting_now = false
		_touch_rudder = 0.0
		_cic_23mm_holding = false
		_firing_burst_remaining = 0
		_drone_remote_paused = true

		# Hand over bridge watch to Executive Officer (XO) without breaking autopilot or manual speed!
		if autopilot_mission:
			_xo_temp_hold_active = false
		elif absf(_speed_mps) > 0.6 and not _is_moored_at_berth:
			_xo_temp_hold_active = true
			_xo_hold_speed_mps = _speed_mps
			_xo_hold_yaw = _yaw
		else:
			_xo_temp_hold_active = false

		_disable_all_ship_cameras()
		_set_interior_lights_visible(false)
		_sync_lod_visibility()
		if _hud_ref != null and is_instance_valid(_hud_ref):
			_hud_ref.set("visible", false)
	else:
		if not _drone_remote_paused:
			return
		var was_xo_hold := _xo_temp_hold_active
		_drone_remote_paused = false
		_xo_temp_hold_active = false
		_cam_mode = _pre_drone_cam_mode
		_is_walking_onboard = _pre_drone_walking
		_cic_station = _pre_drone_cic_station
		_cam_follow_yaw = _yaw
		# Maintain smooth speed continuity if returning from XO hold into walking/CIC mode
		if was_xo_hold and not autopilot_mission and (_is_walking_onboard or not _cic_station.is_empty()) and absf(_speed_mps) > 0.45:
			if _speed_mps < 0.0:
				_throttle_override = clampf(_speed_mps / MAX_REVERSE_MPS, -1.0, 0.0)
			else:
				_throttle_override = clampf(_speed_mps / MAX_FORWARD_MPS, 0.0, 1.0)
			_use_throttle_override = true
		_sync_lod_visibility()
		_refresh_active_camera_and_lights()
		if _is_controlling and _pre_drone_hud_visible and _hud_ref != null and is_instance_valid(_hud_ref):
			_hud_ref.set("visible", true)
			if _hud_ref.has_method("update_telemetry"):
				_hud_ref.call("update_telemetry", get_vessel_telemetry_dict())


func set_touch_input(move_vec: Vector2, look_delta: Vector2) -> void:
	if not _is_controlling or _drone_remote_paused:
		return
	_touch_move = move_vec.limit_length(1.0)
	if _binoculars_active or look_delta.length_squared() <= 0.0001:
		return
	var ld: Vector2 = look_delta * _look_sens_mult
	_cam_idle_timer = 0.0
	if _cic_station == "gun_76mm":
		_cic_76mm_aim_yaw = clampf(_cic_76mm_aim_yaw - ld.x * _touch_look_sens * 0.85, -GUN76_MAX_YAW_RAD, GUN76_MAX_YAW_RAD)
		_cic_76mm_aim_pitch = clampf(_cic_76mm_aim_pitch - ld.y * _touch_look_sens * 0.85, GUN76_MIN_PITCH_RAD, GUN76_MAX_PITCH_RAD)
	elif _cic_station == "gun_23mm":
		_cic_23mm_aim_yaw = clampf(_cic_23mm_aim_yaw - ld.x * _touch_look_sens * 0.90, -2.44, 2.44)
		_cic_23mm_aim_pitch = clampf(_cic_23mm_aim_pitch - ld.y * _touch_look_sens * 0.90, -0.49, 0.73)
	elif _cic_station == "water_cannon":
		var dyaw := -ld.x * _touch_look_sens * 0.92
		var dpitch := -ld.y * _touch_look_sens * 0.80
		_cic_wc_cam_yaw = clampf(_cic_wc_cam_yaw + dyaw, -WC_MAX_YAW_RAD, WC_MAX_YAW_RAD)
		_cic_wc_cam_pitch = clampf(_cic_wc_cam_pitch + dpitch * 0.65, -0.52, 0.38)
		aim_water_cannon_delta(dyaw, dpitch)
	elif _is_walking_onboard:
		_onboard_local_yaw = wrapf(_onboard_local_yaw - ld.x * _touch_look_sens, -PI, PI)
		_onboard_local_pitch = clampf(_onboard_local_pitch - ld.y * _touch_look_sens, -1.12, 1.08)
	elif _cam_mode == 1:
		_bridge_yaw = wrapf(_bridge_yaw - ld.x * _touch_look_sens, -PI, PI)
		_bridge_pitch = clampf(_bridge_pitch - ld.y * _touch_look_sens, -0.55, 0.45)
	else:
		_orbit_yaw = wrapf(_orbit_yaw - ld.x * _touch_look_sens, -PI, PI)
		_orbit_pitch = clampf(_orbit_pitch - ld.y * _touch_look_sens, -0.82, 0.14)


func set_touch_sprint(active: bool) -> void:
	_touch_sprint_active = active and _is_controlling and not _drone_remote_paused


func is_sprinting() -> bool:
	return _is_sprinting_now and _is_walking_onboard and _cic_station.is_empty()


func set_look_sensitivity_mult(mult: float) -> void:
	_look_sens_mult = clampf(mult, 0.05, 2.0)


func get_binoculars_camera() -> Camera3D:
	if _is_walking_onboard and _cic_station.is_empty() and _walk_cam != null and is_instance_valid(_walk_cam):
		return _walk_cam
	if _bridge_cam != null and is_instance_valid(_bridge_cam):
		return _bridge_cam
	return _chase_cam


func is_binoculars_active() -> bool:
	return _binoculars_active


func set_binoculars_view(active: bool, target_fov: float = 0.0) -> void:
	if active:
		var had_rmb: bool = _rmb_looking
		_rmb_looking = false
		if had_rmb or Input.mouse_mode == Input.MOUSE_MODE_CAPTURED:
			_release_mouse_capture()
		if not _binoculars_active:
			_binoculars_active = true
			_is_sprinting_now = false
			_bino_saved_cam_mode = _cam_mode
			var bcam: Camera3D = get_binoculars_camera()
			_bino_saved_fov = bcam.fov if bcam != null else BRIDGE_CAM_BASE_FOV
			if not _is_walking_onboard and _cic_station.is_empty() and _cam_mode == 0 and _bridge_cam != null and is_instance_valid(_bridge_cam):
				_disable_all_ship_cameras()
				_bridge_cam.far = WALK_CAM_FAR_NORMAL
				_bridge_cam.make_current()
			elif _is_walking_onboard and _walk_cam != null and is_instance_valid(_walk_cam):
				_walk_cam.far = WALK_CAM_FAR_NORMAL
				_walk_cam.make_current()
		if target_fov > 1.0:
			var bcam2: Camera3D = get_binoculars_camera()
			if bcam2 != null and is_instance_valid(bcam2):
				bcam2.fov = target_fov
	else:
		_rmb_looking = false
		if not _binoculars_active:
			return
		_binoculars_active = false
		_look_sens_mult = 1.0
		if _bridge_cam != null and is_instance_valid(_bridge_cam):
			_bridge_cam.fov = BRIDGE_CAM_BASE_FOV
		if _walk_cam != null and is_instance_valid(_walk_cam):
			_walk_cam.fov = WALK_CAM_BASE_FOV
		_cam_mode = _bino_saved_cam_mode
		if _is_controlling and not _drone_remote_paused:
			_refresh_active_camera_and_lights()


func apply_binoculars_look_delta(delta_px: Vector2, sens_mult: float = 1.0) -> void:
	if not _is_controlling or _drone_remote_paused:
		return
	_cam_idle_timer = 0.0
	var sm: float = clampf(sens_mult, 0.05, 2.0)
	if _is_walking_onboard and _cic_station.is_empty():
		_onboard_local_yaw = wrapf(_onboard_local_yaw - delta_px.x * _touch_look_sens * sm, -PI, PI)
		_onboard_local_pitch = clampf(_onboard_local_pitch - delta_px.y * _touch_look_sens * sm, -1.12, 1.08)
		if _walk_cam_pivot != null and is_instance_valid(_walk_cam_pivot):
			_walk_cam_pivot.rotation = Vector3(_onboard_local_pitch, _onboard_local_yaw, 0.0)
	else:
		_bridge_yaw = wrapf(_bridge_yaw - delta_px.x * _touch_look_sens * sm, -PI, PI)
		_bridge_pitch = clampf(_bridge_pitch - delta_px.y * _touch_look_sens * sm, -0.55, 0.45)
		if _bridge_pivot != null and is_instance_valid(_bridge_pivot):
			_bridge_pivot.rotation = Vector3(_bridge_pitch, _bridge_yaw, 0.0)


func set_touch_rudder(rudder_in: float) -> void:
	_touch_rudder = clampf(rudder_in, -1.0, 1.0)


func set_hud(hud: Node) -> void:
	if _hud_ref != null and is_instance_valid(_hud_ref) and _hud_ref != hud:
		if _hud_ref.has_signal("action_pressed") and _hud_ref.is_connected("action_pressed", trigger_action):
			_hud_ref.disconnect("action_pressed", trigger_action)
		if _hud_ref.has_signal("throttle_selected") and _hud_ref.is_connected("throttle_selected", set_throttle_override):
			_hud_ref.disconnect("throttle_selected", set_throttle_override)
		if _hud_ref.has_signal("rudder_changed") and _hud_ref.is_connected("rudder_changed", set_touch_rudder):
			_hud_ref.disconnect("rudder_changed", set_touch_rudder)
	_hud_ref = hud
	if _hud_ref != null and is_instance_valid(_hud_ref):
		if _hud_ref.has_signal("action_pressed") and not _hud_ref.is_connected("action_pressed", trigger_action):
			_hud_ref.connect("action_pressed", trigger_action)
		if _hud_ref.has_signal("throttle_selected") and not _hud_ref.is_connected("throttle_selected", set_throttle_override):
			_hud_ref.connect("throttle_selected", set_throttle_override)
		if _hud_ref.has_signal("rudder_changed") and not _hud_ref.is_connected("rudder_changed", set_touch_rudder):
			_hud_ref.connect("rudder_changed", set_touch_rudder)


func set_throttle_override(throttle_norm: float) -> void:
	_throttle_override = clampf(throttle_norm, -1.0, 1.0)
	_use_throttle_override = absf(_throttle_override) > 0.02
	if autopilot_mission:
		autopilot_mission = false
		_ap_mode = ""
		_ap_phase = 0
		_ap_mission_label = "Thủ Trưởng Trực Tiếp Lái"
		vessel_announcement.emit("[HẠM ĐỘI] Thủ Trưởng chuyển về lái trực tiếp (EOT) trên tàu CSB 8002!")
	if _use_throttle_override and _is_moored_at_berth:
		_unmoor_vessel("[HẠM ĐỘI] Tháo dây neo & thu cầu lên tàu — Tàu CSB 8002 rời Cầu Cảng 3 Đông!")


func trigger_action(action_id: String) -> void:
	var cur_frame := Engine.get_process_frames()
	if _last_action_frame == cur_frame and _last_action_id == action_id:
		return
	_last_action_frame = cur_frame
	_last_action_id = action_id

	match action_id:
		"cam", "toggle_cam":
			if not _cic_station.is_empty():
				_cic_station = ""
				_cic_23mm_holding = false
			if _is_walking_onboard:
				_is_walking_onboard = false
				_touch_sprint_active = false
				_is_sprinting_now = false
				if _walk_cam != null and is_instance_valid(_walk_cam) and not _binoculars_active:
					_walk_cam.fov = WALK_CAM_BASE_FOV
				_active_onboard_prompt = ""
				_active_onboard_action = ""
				_cam_mode = 0
				walk_mode_changed.emit(false)
			else:
				_cam_mode = 1 if _cam_mode == 0 else 0
			_sync_lod_visibility()
			_refresh_active_camera_and_lights()
			vessel_announcement.emit("[HẠM ĐỘI] Đã chuyển sang %s!" % ("Buồng Lái Toàn Cảnh 360°" if _cam_mode == 1 else "Góc Nhìn Ngoài Tàu"))
		"toggle_walk", "walk_mode":
			if not _cic_station.is_empty():
				exit_cic_station()
				return
			_is_walking_onboard = not _is_walking_onboard
			if _is_walking_onboard:
				if not autopilot_mission and absf(_speed_mps) > 0.45 and not _use_throttle_override:
					if _speed_mps < 0.0:
						_throttle_override = clampf(_speed_mps / MAX_REVERSE_MPS, -1.0, 0.0)
					else:
						_throttle_override = clampf(_speed_mps / MAX_FORWARD_MPS, 0.0, 1.0)
					_use_throttle_override = true
				var spawn_v: Variant = _interact_points.get("walk_spawn", Vector3(0.0, 11.40, -5.0))
				if spawn_v is Vector3:
					var sp := spawn_v as Vector3
					var valid_y := _sample_onboard_floor_y(_onboard_local_pos.x, _onboard_local_pos.z, _onboard_local_pos.y)
					if is_nan(valid_y):
						_onboard_local_pos = sp
				_touch_move = Vector2.ZERO
				_touch_rudder = 0.0
				_sync_lod_visibility()
				_refresh_active_camera_and_lights()
				walk_mode_changed.emit(true)
				vessel_announcement.emit("[HẠM ĐỘI] Chế độ Đi Trong Tàu CSB 8002! Tự do di chuyển 360° Boong Ngoài <-> Buồng Lái <-> CIC <-> Phòng Nghỉ/Ăn <-> Hậu Cần <-> Phòng Máy!")
			else:
				_touch_sprint_active = false
				_is_sprinting_now = false
				if _walk_cam != null and is_instance_valid(_walk_cam) and not _binoculars_active:
					_walk_cam.fov = WALK_CAM_BASE_FOV
				_active_onboard_prompt = ""
				_active_onboard_action = ""
				_cam_mode = 1
				_sync_lod_visibility()
				_refresh_active_camera_and_lights()
				walk_mode_changed.emit(false)
				vessel_announcement.emit("[HẠM ĐỘI] Đã quay lại vị trí Cầm Lái tại Buồng Lái 360° CSB 8002!")
		"water_cannon":
			var any_wc := _wc_active_l or _wc_active_r
			var next_on := not any_wc
			_wc_active_l = next_on
			_wc_active_r = next_on
			if _cic_station != "water_cannon":
				_wc_independent_lock_l = false
				_wc_independent_lock_r = false
			vessel_announcement.emit("[HẠM ĐỘI] Hệ thống 2 Vòi Rồng Chữa Cháy Cao Áp (70m): %s!" % ("PHUN CÔNG SUẤT TỐI ĐA" if next_on else "ĐÃ TẮT"))
		"wc_select_left":
			set_water_cannon_side("left")
		"wc_select_right":
			set_water_cannon_side("right")
		"wc_select_both":
			set_water_cannon_side("both")
		"wc_toggle_left":
			toggle_water_cannon_side("left")
		"wc_toggle_right":
			toggle_water_cannon_side("right")
		"wc_toggle_both":
			toggle_water_cannon_side("both")
		"fire_76mm":
			if not _is_photo_mode_open():
				fire_76mm()
		"exit_cic_station":
			exit_cic_station()
			return
		"autocannon", "fire_23mm":
			if not _is_photo_mode_open():
				_firing_burst_remaining = mini(_firing_burst_remaining + 6, 12)
				if _is_walking_onboard and _cic_station.is_empty():
					vessel_announcement.emit("[HẠM ĐỘI] Hai tháp Pháo Hải Quân 23mm khai hỏa loạt đạn cảnh cáo!")
		"heli_patrol":
			if _sar_heli != null:
				_sar_heli.command_patrol()
		"heli_rescue":
			if _sar_heli != null:
				_prepare_sar_heli_rescue_seed()
				_sar_heli.command_rescue(RESCUE_BOAT_XZ)
		"heli_recall":
			if _sar_heli != null:
				_sar_heli.command_recall()
		"autopilot", "autopilot_cycle":
			if not autopilot_mission:
				start_autopilot_patrol("patrol")
			elif _ap_mode == "patrol":
				start_autopilot_patrol("dk1")
			elif _ap_mode == "dk1":
				start_autopilot_patrol("rescue")
			elif _ap_mode == "rescue":
				start_autopilot_patrol("return")
			else:
				start_autopilot_patrol("stop")
		"autopilot_patrol":
			start_autopilot_patrol("patrol")
		"autopilot_dk1":
			start_autopilot_patrol("dk1")
		"autopilot_rescue":
			start_autopilot_patrol("rescue")
		"autopilot_return", "return_berth":
			start_autopilot_patrol("return")
		"gps_auto", "autopilot_gps":
			if autopilot_mission and _ap_mode == "gps":
				start_autopilot_patrol("stop")
			elif _game_state != null and bool(_game_state.gps_active):
				var gp: Vector3 = _game_state.gps_target
				start_gps_autopilot(Vector2(gp.x, gp.z), str(_game_state.gps_label))
			else:
				gps_pin_needed.emit()
		"autopilot_stop":
			start_autopilot_patrol("stop")
		"throttle_full":
			set_throttle_override(1.0)
		"throttle_half":
			set_throttle_override(0.55)
		"throttle_stop":
			set_throttle_override(0.0)
		"throttle_rev":
			set_throttle_override(-0.55)
		"horn":
			_play_ship_horn()
			vessel_announcement.emit("[HẠM ĐỘI] Tàu CSB 8002 kéo còi chào biển đảo Trường Sa!")
		"toggle_rope_ladder":
			toggle_rope_ladder()
		"toggle_port_davit":
			toggle_port_davit()
		"onboard_interact":
			_execute_onboard_interact()
		"disembark", "exit":
			disembark_requested.emit()
	if _hud_ref != null and is_instance_valid(_hud_ref) and _hud_ref.has_method("update_telemetry"):
		_hud_ref.call("update_telemetry", get_vessel_telemetry_dict())


func _execute_onboard_interact() -> void:
	match _active_onboard_action:
		"onboard_helm":
			_is_walking_onboard = false
			_cam_mode = 1
			_active_onboard_prompt = ""
			_active_onboard_action = ""
			_sync_lod_visibility()
			_refresh_active_camera_and_lights()
			walk_mode_changed.emit(false)
			vessel_announcement.emit("[HẠM ĐỘI] Thủ Trưởng đã vào vị trí Cầm Lái Tàu CSB 8002!")
		"onboard_chart":
			nautical_chart_requested.emit()
			var pos2 := Vector2(global_position.x, global_position.z)
			var fwd2 := Vector2(-sin(_yaw), -cos(_yaw))
			var hdg: int = int(round(fposmod(rad_to_deg(atan2(fwd2.x, -fwd2.y)), 360.0))) % 360
			var dk1_str: String = GameState.format_distance_metric(pos2.distance_to(DK1_CENTER))
			var rig_str: String = GameState.format_distance_metric(pos2.distance_to(OIL_RIG_CENTER))
			var spd_kmh: float = absf(_speed_mps) * GameState.MPS_TO_KMH
			vessel_announcement.emit(
				"[HẢI ĐỒ IBS] CSB 8002 | Tọa độ (%.0f, %.0f) · Hướng %03d° · %.1f km/h | DK1/15: %s · Đại Hùng-TS: %s" % [
					pos2.x, pos2.y, hdg, spd_kmh, dk1_str, rig_str
				]
			)
			if _hud_ref != null and is_instance_valid(_hud_ref) and _hud_ref.has_signal("tablet_requested"):
				_hud_ref.emit_signal("tablet_requested", 0)
		"onboard_heli_ops":
			if _sar_heli != null:
				if not _sar_heli.is_airborne() and _sar_heli.get_state() == "parked":
					_sar_heli.command_patrol()
				else:
					_sar_heli.command_recall()
		"cic_gun_76mm":
			enter_cic_station("gun_76mm")
		"cic_gun_23mm":
			enter_cic_station("gun_23mm")
		"cic_water_cannon":
			enter_cic_station("water_cannon")
		"port_davit_panel":
			if port_davit_panel_requested.get_connections().size() > 0:
				port_davit_panel_requested.emit()
			else:
				toggle_port_davit()
		"port_rope_ladder_deploy":
			if not _rope_ladder_deployed:
				toggle_rope_ladder()
		"port_rope_ladder_disembark":
			if absf(_speed_mps) > 2.5:
				vessel_announcement.emit("[AN TOÀN] Tàu đang chạy %.1f km/h — cần giảm tốc dưới 9 km/h (< 2.5 m/s) trước khi leo thang dây xuống biển!" % (absf(_speed_mps) * GameState.MPS_TO_KMH))
				return
			_use_pending_exit_override = true
			_pending_exit_override_pos = get_rope_ladder_water_world_pos()
			vessel_announcement.emit("[HẠM ĐỘI] Thủ Trưởng leo thang dây mạn trái rời tàu CSB 8002 xuống biển!")
			disembark_requested.emit()
		"onboard_disembark":
			_use_pending_exit_override = false
			disembark_requested.emit()


func _compute_gun76_ballistic_range_m() -> float:
	var elev_rad := _turret_76mm_pitch.rotation.x if (_turret_76mm_pitch != null and is_instance_valid(_turret_76mm_pitch)) else _cic_76mm_aim_pitch
	var muz_y := _turret_76mm_muzzle.global_position.y if (_turret_76mm_muzzle != null and is_instance_valid(_turret_76mm_muzzle)) else 7.1
	var vy := GUN76_MUZZLE_VEL * sin(elev_rad)
	var vh := GUN76_MUZZLE_VEL * cos(elev_rad)
	var disc := vy * vy + 2.0 * GUN76_GRAVITY * maxf(muz_y, 1.0)
	if disc <= 0.0:
		return 0.0
	var t_hit := maxf(0.0, (vy + sqrt(disc)) / GUN76_GRAVITY)
	return vh * t_hit


func get_vessel_telemetry_dict() -> Dictionary:
	var fwd := Vector2(-sin(_yaw), -cos(_yaw))
	var hdg := int(round(fposmod(rad_to_deg(atan2(fwd.x, -fwd.y)), 360.0))) % 360
	var heli_lbl := _sar_heli.get_status_label() if _sar_heli != null else "Đậu Sàn Đáp"
	var heli_state := _sar_heli.get_state() if _sar_heli != null else "parked"
	var g76_yaw_rad := _turret_76mm_yaw.rotation.y if (_turret_76mm_yaw != null and is_instance_valid(_turret_76mm_yaw)) else _cic_76mm_aim_yaw
	var g76_pitch_rad := _turret_76mm_pitch.rotation.x if (_turret_76mm_pitch != null and is_instance_valid(_turret_76mm_pitch)) else _cic_76mm_aim_pitch
	var g76_azm_deg := -rad_to_deg(g76_yaw_rad) # +Right (Starboard), -Left (Port)
	var g76_brg_deg := int(round(fposmod(float(hdg) + g76_azm_deg, 360.0))) % 360
	var spd_norm := clampf(absf(_speed_mps) / MAX_FORWARD_MPS, 0.0, 1.0)
	var engine_rpm := int(round(lerpf(520.0, 1860.0, spd_norm))) if not _is_moored_at_berth else 480
	var engine_load_pct := int(round(lerpf(12.0, 96.0, spd_norm))) if not _is_moored_at_berth else 8
	var engine_temp_c := lerpf(62.0, 84.5, spd_norm) if not _is_moored_at_berth else 56.0
	var in_eng_room := is_in_engine_room()
	_in_engine_room = in_eng_room
	var water_depth_m: float = float(_ocean_physics.sample_seabed_depth(global_position.x, global_position.z)) if _has_seabed_depth else 18.0
	var ukc_m: float = float(_ocean_physics.sample_under_keel_clearance(global_position.x, global_position.z, DRAFT_M)) if _has_ukc else maxf(0.0, water_depth_m - DRAFT_M)
	var spd_kmh := absf(_speed_mps) * GameState.MPS_TO_KMH
	return {
		"speed_kmh": spd_kmh,
		# Backward-compatible numeric key for Wave 3 HUD / CommandManager
		"knots": spd_kmh * 0.539957,
		"speed_mps": _speed_mps,
		"heading": hdg,
		"water_depth_m": water_depth_m,
		"ukc_m": ukc_m,
		"rudder": _rudder,
		"heel_deg": rad_to_deg(_roll_rad),
		"drift_deg": _hydro.get_drift_deg() if (_hydro != null and not _is_moored_at_berth) else 0.0,
		"yaw_rate_dps": _hydro.get_yaw_rate_dps() if (_hydro != null and not _is_moored_at_berth) else 0.0,
		"throttle": _throttle_override if _use_throttle_override else (clampf(_speed_mps / MAX_REVERSE_MPS, -1.0, 0.0) if _speed_mps < 0.0 else clampf(_speed_mps / MAX_FORWARD_MPS, 0.0, 1.0)),
		"moored": _is_moored_at_berth,
		"cam_mode": _cam_mode,
		"walking_onboard": _is_walking_onboard and _cic_station.is_empty(),
		"cic_station": _cic_station,
		"water_cannon_on": _wc_active_l or _wc_active_r,
		"wc_active_l": _wc_active_l,
		"wc_active_r": _wc_active_r,
		"wc_yaw_l_deg": -rad_to_deg(_wc_yaw_l),
		"wc_pitch_l_deg": rad_to_deg(_wc_pitch_l),
		"wc_yaw_r_deg": -rad_to_deg(_wc_yaw_r),
		"wc_pitch_r_deg": rad_to_deg(_wc_pitch_r),
		"wc_control_side": _wc_control_side,
		"gun76_azimuth_deg": g76_azm_deg,
		"gun76_bearing_deg": g76_brg_deg,
		"gun76_elev_deg": rad_to_deg(g76_pitch_rad),
		"gun76_range_m": _compute_gun76_ballistic_range_m(),
		"gun76_ready": _gun76_cooldown <= 0.01,
		"gun76_cooldown_pct": clampf(1.0 - (_gun76_cooldown / GUN76_COOLDOWN_SEC), 0.0, 1.0),
		"gun23_azimuth_deg": -rad_to_deg(_cic_23mm_aim_yaw),
		"gun23_elev_deg": rad_to_deg(_cic_23mm_aim_pitch),
		"firing_23mm": _firing_burst_remaining > 0 or _cic_23mm_holding,
		"in_engine_room": in_eng_room,
		"engine_rpm": engine_rpm,
		"engine_load_pct": engine_load_pct,
		"engine_temp_c": engine_temp_c,
		"autopilot_active": autopilot_mission,
		"autopilot_mode": _ap_mode,
		"xo_temp_hold": _xo_temp_hold_active,
		"drone_remote_paused": _drone_remote_paused,
		"mission_label": _ap_mission_label if autopilot_mission else ("Thuyền Phó Giữ Hướng (Flycam)" if _xo_temp_hold_active else ("Đang trực tiếp lái" if _is_controlling else ("Neo Cầu Cảng 3" if _is_moored_at_berth else "Trực chiến ngoài khơi"))),
		"heli_state": heli_state,
		"heli_status": heli_lbl,
		"heli_airborne": _sar_heli.is_airborne() if _sar_heli != null else false,
		"onboard_prompt": _active_onboard_prompt if (_is_walking_onboard and _cic_station.is_empty()) else "",
		"onboard_action": _active_onboard_action if (_is_walking_onboard and _cic_station.is_empty()) else "",
		"rope_ladder_deployed": _rope_ladder_deployed,
		"port_davit_deployed": _port_davit_deployed,
		"world_pos": Vector2(global_position.x, global_position.z),
	}


func get_hud_telemetry() -> String:
	var tel := get_vessel_telemetry_dict()
	return "CSB 8002 · DN-2000 | %.1f km/h | HDG %03d° | SAR: %s" % [
		float(tel["speed_kmh"]),
		int(tel["heading"]),
		str(tel["heli_status"]),
	]


func get_action_buttons() -> Array[Dictionary]:
	return [
		{"id": "toggle_cam", "label": "Buồng Lái"},
		{"id": "toggle_walk", "label": "Đi Trong Tàu"},
		{"id": "water_cannon", "label": "Vòi Rồng"},
		{"id": "autocannon", "label": "Pháo 23mm"},
		{"id": "heli_patrol", "label": "Trực Thăng"},
		{"id": "autopilot", "label": "Tự Lái"},
	]


func get_world_velocity() -> Vector3:
	if _is_moored_at_berth:
		return Vector3.ZERO
	if _world_vel.length_squared() < 0.0001 and absf(_speed_mps) > 0.05:
		return Vector3(-sin(_yaw), 0.0, -cos(_yaw)) * _speed_mps
	return _world_vel


func get_sar_heli() -> CSBSarHeli:
	return _sar_heli


func _prepare_sar_heli_rescue_seed() -> void:
	if _sar_heli == null or not is_instance_valid(_sar_heli):
		return
	# 1) Never overwrite victim appearance seed while CSB SAR-01 is airborne or already spooling up a rescue sortie
	if _sar_heli.has_method("is_airborne") and bool(_sar_heli.call("is_airborne")):
		return
	if _sar_heli.has_method("get_state"):
		var h_state: String = str(_sar_heli.call("get_state"))
		if h_state != "parked" and (h_state != "spool_up" or str(_sar_heli.get("_pending_mission")) == "rescue"):
			return
	# 2) Preserve active SAR mission victim appearance_seed from local mission or MaritimeSarManager when > 0
	var active_seed: int = 0
	if _sar_stage != SarMissionStage.SAR_IDLE and not _sar_victim_info.is_empty():
		active_seed = int(_sar_victim_info.get("appearance_seed", 0))
	if active_seed <= 0 and is_inside_tree():
		var tree := get_tree()
		if tree != null:
			var sar_mgr := tree.get_first_node_in_group("maritime_sar_manager")
			if sar_mgr != null and is_instance_valid(sar_mgr) and sar_mgr.has_method("is_mission_active") and bool(sar_mgr.call("is_mission_active")):
				if sar_mgr.has_method("get_sar_ui_snapshot"):
					var snap_v: Variant = sar_mgr.call("get_sar_ui_snapshot")
					if snap_v is Dictionary:
						active_seed = int((snap_v as Dictionary).get("appearance_seed", 0))
				if active_seed <= 0:
					var raw_v: Variant = sar_mgr.get("_active_victim_seed")
					if raw_v != null:
						active_seed = int(raw_v)
	var chosen_seed: int = active_seed
	if chosen_seed <= 0:
		# 3) Deterministic standalone boat-rescue seed from GameState.day_count + monotonic sortie counter (no wall-clock ticks)
		_standalone_heli_rescue_seq += 1
		var cur_day: int = maxi(1, int(_game_state.get("day_count"))) if (_game_state != null and is_instance_valid(_game_state)) else 1
		chosen_seed = ((cur_day * 7919 + _standalone_heli_rescue_seq * 104729 + 8002) & 0x7FFFFFFF) % 89999 + 10001
	if _sar_heli.has_method("set_victim_appearance_seed"):
		_sar_heli.set_victim_appearance_seed(chosen_seed)


func get_save_state() -> Dictionary:
	var in_eng_room := is_in_engine_room()
	_in_engine_room = in_eng_room
	return {
		"pos": [global_position.x, global_position.y, global_position.z],
		"yaw": _yaw,
		"moored": _is_moored_at_berth,
		"autopilot": autopilot_mission,
		"ap_mode": _ap_mode,
		"ap_phase": _ap_phase,
		"ap_wp_idx": _ap_wp_idx,
		"ap_label": _ap_mission_label,
		"rope_ladder_deployed": _rope_ladder_deployed,
		"port_davit_deployed": _port_davit_deployed,
		"sar_heli": _sar_heli.get_save_state() if _sar_heli != null else {},
	}


func _reset_all_weapons_pools_and_fx() -> void:
	_gun76_cooldown = 0.0
	_gun76_recoil_z = 0.0
	_gun76_flash_timer = 0.0
	if _turret_76mm_barrel != null and is_instance_valid(_turret_76mm_barrel):
		_turret_76mm_barrel.position.z = 0.0
	if _gun76_flash_mesh != null and is_instance_valid(_gun76_flash_mesh):
		_gun76_flash_mesh.visible = false

	_firing_burst_remaining = 0
	_fire_cooldown = 0.0
	_cic_23mm_holding = false
	_flash_left_timer = 0.0
	_flash_right_timer = 0.0
	if _flash_left_mesh != null and is_instance_valid(_flash_left_mesh):
		_flash_left_mesh.visible = false
	if _flash_right_mesh != null and is_instance_valid(_flash_right_mesh):
		_flash_right_mesh.visible = false

	_shell76_next_idx = 0
	for sh in _shell76_pool:
		sh["active"] = false
		sh["age"] = 0.0
		var smi: Node3D = sh.get("node") as Node3D
		if smi != null and is_instance_valid(smi):
			smi.visible = false

	_splash76_next_idx = 0
	for sp76 in _splash76_pool:
		sp76["active"] = false
		sp76["age"] = 0.0
		var r76: Node3D = sp76.get("node") as Node3D
		if r76 != null and is_instance_valid(r76):
			r76.visible = false

	_tracer_next_idx = 0
	for tr in _tracer_pool:
		tr["active"] = false
		tr["age"] = 0.0
		var tmi: Node3D = tr.get("node") as Node3D
		if tmi != null and is_instance_valid(tmi):
			tmi.visible = false

	_splash_next_idx = 0
	for sp in _splash_pool:
		sp["active"] = false
		sp["age"] = 0.0
		var sr: Node3D = sp.get("node") as Node3D
		if sr != null and is_instance_valid(sr):
			sr.visible = false

	_wc_active_l = false
	_wc_active_r = false
	_wc_independent_lock_l = false
	_wc_independent_lock_r = false
	_wc_control_side = "both"
	_wc_yaw_l = 0.0
	_wc_pitch_l = 0.30
	_wc_yaw_r = 0.0
	_wc_pitch_r = 0.30
	if _wc_mesh_l != null:
		_wc_mesh_l.clear_surfaces()
	if _wc_mesh_r != null:
		_wc_mesh_r.clear_surfaces()
	if _wc_mi_l != null and is_instance_valid(_wc_mi_l):
		_wc_mi_l.visible = false
	if _wc_mi_r != null and is_instance_valid(_wc_mi_r):
		_wc_mi_r.visible = false
	if _wc_mist_l != null and is_instance_valid(_wc_mist_l):
		_wc_mist_l.emitting = false
		_wc_mist_l.visible = false
	if _wc_mist_r != null and is_instance_valid(_wc_mist_r):
		_wc_mist_r.emitting = false
		_wc_mist_r.visible = false
	if _bow_wave_vfx != null and is_instance_valid(_bow_wave_vfx):
		_bow_wave_vfx.reset_vfx()
	if _curved_wake != null and is_instance_valid(_curved_wake):
		_curved_wake.clear_trail()
	if _prop_wash_mi != null and is_instance_valid(_prop_wash_mi):
		_prop_wash_mi.visible = false
	_prop_wash_intensity = 0.0
	_prop_wash_yaw = 0.0
	_prop_wash_scroll = 0.0
	_active_throttle = 0.0
	if _hydro != null:
		_hydro.reset_motion(false)

	_is_walking_onboard = false
	_cic_station = ""
	_drone_remote_paused = false
	_xo_temp_hold_active = false
	_in_engine_room = false
	_cam_mode = 0
	_active_onboard_prompt = ""
	_active_onboard_action = ""
	_touch_move = Vector2.ZERO
	_touch_rudder = 0.0
	_use_throttle_override = false
	_throttle_override = 0.0
	_port_davit_cables_active = false
	var spawn_v: Variant = _interact_points.get("walk_spawn", Vector3(0.0, 11.40, -5.0))
	if spawn_v is Vector3:
		_onboard_local_pos = spawn_v as Vector3
	_onboard_local_yaw = 0.0
	_onboard_local_pitch = -0.04
	if _walk_cam != null and is_instance_valid(_walk_cam):
		_walk_cam.far = WALK_CAM_FAR_NORMAL


func restore_save_state(data: Dictionary) -> void:
	abort_maritime_sar(false)
	_use_pending_exit_override = false
	_ap_deter_wc_auto = false
	_ap_deter_repath_accum = 0.0
	_reset_all_weapons_pools_and_fx()
	if data.is_empty():
		autopilot_mission = false
		_ap_mode = ""
		_ap_phase = 0
		_ap_wp_idx = 0
		_ap_timer = 0.0
		_ap_route.clear()
		_ap_mission_label = "Neo Cầu Cảng 3"
		_rescue_arrival_announced = false
		_standalone_heli_rescue_seq = 0
		_set_moored_at_berth(true)
		_prev_world_pos = BERTH_POS
		_world_vel = Vector3.ZERO
		_rope_ladder_deployed = false
		if _port_rope_ladder_mesh != null and is_instance_valid(_port_rope_ladder_mesh):
			_port_rope_ladder_mesh.visible = false
		_port_davit_deployed = false
		_port_davit_cables_active = false
		_port_davit_swing_t = 0.0
		_apply_port_davit_pose()
		if _sar_heli != null:
			_sar_heli.restore_save_state({})
		_sync_lod_visibility()
		_refresh_active_camera_and_lights()
		_sync_transform_and_wake(0.016)
		_sync_ocean_ship_footprint()
		return

	var pv: Variant = data.get("pos")
	if pv is Array and (pv as Array).size() == 3:
		global_position = Vector3(float(pv[0]), float(pv[1]), float(pv[2]))
		_prev_world_pos = global_position
	_yaw = float(data.get("yaw", BERTH_YAW))
	_cam_follow_yaw = _yaw
	_speed_mps = 0.0
	_rudder = 0.0
	_active_throttle = 0.0
	_world_vel = Vector3.ZERO
	_rescue_arrival_announced = false
	_standalone_heli_rescue_seq = 0
	if _hydro != null:
		_hydro.reset_motion(false)
	if _curved_wake != null and is_instance_valid(_curved_wake):
		_curved_wake.clear_trail()
	if _bow_wave_vfx != null and is_instance_valid(_bow_wave_vfx):
		_bow_wave_vfx.reset_vfx()

	autopilot_mission = bool(data.get("autopilot", false))
	_ap_mode = str(data.get("ap_mode", ""))
	_ap_phase = int(data.get("ap_phase", 2 if autopilot_mission else 0))
	_ap_mission_label = str(data.get("ap_label", "Neo Cầu Cảng 3"))
	_ap_deter_wc_auto = false
	_ap_deter_repath_accum = 0.0
	var rebuilt_dynamic_route := false
	match _ap_mode:
		"deter_intruder":
			autopilot_mission = false
			_ap_mode = ""
			_ap_phase = 0
			_ap_mission_label = "Ngoài Khơi"
			_ap_route = AUTOPILOT_PATROL_WPS.duplicate()
		"dk1":
			_ap_route = AUTOPILOT_DK1_WPS.duplicate()
		"rescue":
			_ap_route = AUTOPILOT_RESCUE_WPS.duplicate()
		"return":
			_ap_route = _build_safe_return_route(Vector2(global_position.x, global_position.z))
			rebuilt_dynamic_route = true
		"gps":
			if _game_state != null and bool(_game_state.gps_active):
				var gp: Vector3 = _game_state.gps_target
				_ap_route = _ocean_physics.call("build_safe_marine_route", Vector2(global_position.x, global_position.z), Vector2(gp.x, gp.z), false) if (_ocean_physics != null and _ocean_physics.has_method("build_safe_marine_route")) else [Vector2(gp.x, gp.z)]
				rebuilt_dynamic_route = true
			else:
				autopilot_mission = false
				_ap_mode = ""
				_ap_phase = 0
				_ap_route = AUTOPILOT_PATROL_WPS.duplicate()
		_:
			_ap_route = AUTOPILOT_PATROL_WPS.duplicate()
	_ap_wp_idx = 0 if rebuilt_dynamic_route else clampi(int(data.get("ap_wp_idx", 0)), 0, maxi(0, _ap_route.size() - 1))

	var d_berth := Vector2(global_position.x - BERTH_POS.x, global_position.z - BERTH_POS.z).length()
	var wants_moored := bool(data.get("moored", false)) or ((not autopilot_mission) and d_berth < 3.5 and absf(angle_difference(_yaw, BERTH_YAW)) < 0.25)
	if wants_moored:
		_set_moored_at_berth(true)
	else:
		_set_moored_at_berth(false)
		_buoyancy_blend = 1.0
		rotation = Vector3(0.0, _yaw, 0.0)

	var hv: Variant = data.get("sar_heli")
	if _sar_heli != null:
		_sar_heli.restore_save_state(hv as Dictionary if hv is Dictionary else {})

	_rope_ladder_deployed = bool(data.get("rope_ladder_deployed", false))
	if _port_rope_ladder_mesh != null and is_instance_valid(_port_rope_ladder_mesh):
		_port_rope_ladder_mesh.visible = _rope_ladder_deployed
	_port_davit_deployed = bool(data.get("port_davit_deployed", false))
	_port_davit_cables_active = false
	_port_davit_swing_t = 1.0 if _port_davit_deployed else 0.0
	_apply_port_davit_pose()
	_sync_lod_visibility()
	_refresh_active_camera_and_lights()
	_sync_transform_and_wake(0.016)
	_sync_ocean_ship_footprint()


func _sync_ocean_ship_footprint() -> void:
	if _ocean_physics != null and _ocean_physics.has_method("register_ship_footprint"):
		_ocean_physics.register_ship_footprint(
			"csb8002",
			Vector2(global_position.x, global_position.z),
			Vector2(-sin(_yaw), -cos(_yaw)),
			40.0,
			HALF_BEAM_M
		)


# ==============================================================================
# MARITIME SAR AUTONOMOUS API (WAVE 2 CONTRACT — group "coast_guard_sar_ship")
# ==============================================================================
func bind_rhib_cano(rhib: Node) -> void:
	_rhib_cano = rhib


func is_busy_with_sar() -> bool:
	return _sar_stage != SarMissionStage.SAR_IDLE


func dispatch_maritime_sar(target_xz: Vector2, victim_info: Dictionary = {}) -> bool:
	if is_busy_with_sar() or _is_controlling:
		return false
	_sar_target_xz = target_xz
	_sar_victim_info = victim_info.duplicate(true)
	_sar_align_timer = 0.0
	_sar_rhib_launched = false
	_sar_rhib_retry_timer = 0.0
	_sar_rhib_retry_elapsed = 0.0

	var cur_xz := Vector2(global_position.x, global_position.z)
	var approach_dir := cur_xz - target_xz
	if approach_dir.length_squared() < 1.0:
		approach_dir = Vector2(-1.0, 0.0)
	approach_dir = approach_dir.normalized()
	var standoff := target_xz + approach_dir * 72.0
	if _ocean_physics != null and _ocean_physics.has_method("clamp_marine_destination"):
		standoff = _ocean_physics.call("clamp_marine_destination", standoff, false, false)
	_sar_standoff_xz = standoff

	_sar_stage = SarMissionStage.SAR_TRANSIT
	_sar_stage_label = "Cơ động ra hiện trường cứu hộ"
	start_gps_autopilot(standoff, "Cứu Hộ SAR (%.0f, %.0f)" % [target_xz.x, target_xz.y])
	sar_mission_state_changed.emit("csb8002", "transit", "CSB 8002 rời Cầu Cảng 3 Đông cơ động cứu hộ!")
	return true


func abort_maritime_sar(auto_return: bool = true) -> void:
	if _sar_stage == SarMissionStage.SAR_IDLE:
		return
	if _rhib_cano != null and is_instance_valid(_rhib_cano) and _rhib_cano.has_method("abort_sar_pickup_sortie"):
		_rhib_cano.call("abort_sar_pickup_sortie")
	_sar_stage = SarMissionStage.SAR_IDLE
	_sar_stage_label = ""
	_sar_victim_info.clear()
	_sar_align_timer = 0.0
	_sar_rhib_launched = false
	_sar_rhib_retry_timer = 0.0
	_sar_rhib_retry_elapsed = 0.0
	sar_mission_state_changed.emit("csb8002", "aborted", "CSB 8002 đã hủy nhiệm vụ cứu hộ SAR.")
	if auto_return and not _is_moored_at_berth and not _is_controlling:
		start_autopilot_patrol("return")


func get_sar_observer_camera_pose() -> Dictionary:
	if _sar_stage == SarMissionStage.SAR_RHIB_ACTIVE and _rhib_cano != null and is_instance_valid(_rhib_cano) and _rhib_cano.has_method("is_deployed") and bool(_rhib_cano.call("is_deployed")):
		var rpos: Vector3 = (_rhib_cano as Node3D).global_position
		var ryaw: float = (_rhib_cano as Node3D).global_rotation.y
		var fwd := Vector3(-sin(ryaw), 0.0, -cos(ryaw))
		var side := Vector3(cos(ryaw), 0.0, -sin(ryaw))
		var cam_pos := rpos - fwd * 12.5 + side * 8.5 + Vector3(0.0, 5.2, 0.0)
		var stage_txt := str(_rhib_cano.call("get_sar_stage_name")) if _rhib_cano.has_method("get_sar_stage_name") else _sar_stage_label
		return {
			"pos": cam_pos,
			"look_at": rpos + Vector3(0.0, 1.0, 0.0),
			"label": "CSB 8002-01 · %s" % stage_txt,
			"stage": stage_txt,
			"vessel_id": "csb8002",
		}
	var fwd_s := Vector3(-sin(_yaw), 0.0, -cos(_yaw))
	var right_s := Vector3(cos(_yaw), 0.0, -sin(_yaw))
	var cam_s := global_position + fwd_s * 54.0 + right_s * 42.0 + Vector3(0.0, 19.5, 0.0)
	return {
		"pos": cam_s,
		"look_at": global_position + Vector3(0.0, 6.5, 0.0),
		"label": "CSB 8002 · %s" % (_sar_stage_label if not _sar_stage_label.is_empty() else _ap_mission_label),
		"stage": _sar_stage_label,
		"vessel_id": "csb8002",
	}


func _step_maritime_sar_mission(dt: float) -> void:
	match _sar_stage:
		SarMissionStage.SAR_TRANSIT:
			var dist_standoff := Vector2(global_position.x, global_position.z).distance_to(_sar_standoff_xz)
			if not autopilot_mission or _ap_phase == 3 or dist_standoff <= 24.0:
				autopilot_mission = false
				_ap_phase = 0
				_ap_route.clear()
				_sar_stage = SarMissionStage.SAR_DECEL_ALIGN
				_sar_align_timer = 0.0
				_sar_stage_label = "Giảm tốc & xoay mạn trái thuận thả xuồng"
				_ap_mission_label = "Giữ vị trí SAR (72m)"
				sar_mission_state_changed.emit("csb8002", "aligning", "CSB 8002 tới cách nạn nhân 72m, giảm tốc về 0 km/h xoay mạn trái thuận thả xuồng!")
		SarMissionStage.SAR_DECEL_ALIGN:
			_sar_align_timer += dt
			# Rotate Port (-X) davit broadside smoothly toward victim _sar_target_xz so RHIB launches with a clear corridor!
			var target_yaw := _yaw
			var to_vic := _sar_target_xz - Vector2(global_position.x, global_position.z)
			if to_vic.length_squared() > 1.0:
				var vdir := to_vic.normalized()
				target_yaw = atan2(vdir.y, -vdir.x)
			elif _game_state != null and _game_state.get("wind_dir_xz") is Vector2:
				var wd: Vector2 = _game_state.get("wind_dir_xz") as Vector2
				if wd.length_squared() > 0.01:
					target_yaw = atan2(wd.x, wd.y)
			var yaw_err := angle_difference(_yaw, target_yaw)
			_yaw = wrapf(_yaw + clampf(yaw_err, -0.68 * dt, 0.68 * dt), -PI, PI)
			_speed_mps = move_toward(_speed_mps, 0.0, 3.8 * dt)
			if _hydro != null:
				_hydro.surge_mps = _speed_mps
				_hydro.sway_mps = move_toward(_hydro.sway_mps, 0.0, 3.0 * dt)
				_hydro.yaw_rate = 0.0
				_hydro.world_vel_xz = Vector2(-sin(_yaw), -cos(_yaw)) * _speed_mps
			if (absf(_speed_mps) < 0.35 and absf(yaw_err) < 0.25) or _sar_align_timer >= 6.0:
				_speed_mps = 0.0
				if _hydro != null:
					_hydro.reset_motion(false)
				_sar_stage = SarMissionStage.SAR_RHIB_ACTIVE
				_sar_rhib_launched = false
				_sar_rhib_retry_timer = 0.0
				_sar_rhib_retry_elapsed = 0.0
				if _rhib_cano != null and is_instance_valid(_rhib_cano) and _rhib_cano.has_method("start_sar_pickup_sortie"):
					var ok: bool = bool(_rhib_cano.call("start_sar_pickup_sortie", _sar_target_xz, Callable(self, "_on_sar_rhib_picked_up"), Callable(self, "_on_sar_rhib_recovered")))
					if ok:
						_sar_rhib_launched = true
						_sar_stage_label = "Hạ xuồng RHIB CSB 8002-01 vớt nạn nhân"
						_ap_mission_label = "Đang hạ xuồng cứu hộ"
						sar_mission_state_changed.emit("csb8002", "rhib_launch", "CSB 8002 hạ xuồng RHIB CSB 8002-01 ra vớt nạn nhân!")
					else:
						_sar_stage_label = "Chờ xuồng RHIB CSB 8002-01 sẵn sàng xuất kích"
						_ap_mission_label = "Chờ xuồng RHIB sẵn sàng"
				else:
					_sar_stage_label = "Chờ xuồng RHIB CSB 8002-01 sẵn sàng xuất kích"
					_ap_mission_label = "Chờ xuồng RHIB sẵn sàng"
		SarMissionStage.SAR_RHIB_ACTIVE:
			_speed_mps = move_toward(_speed_mps, 0.0, 4.0 * dt)
			if _hydro != null:
				_hydro.reset_motion(false)
			if not _sar_rhib_launched:
				_sar_rhib_retry_timer += dt
				_sar_rhib_retry_elapsed += dt
				if _sar_rhib_retry_timer >= 0.5:
					_sar_rhib_retry_timer = 0.0
					if _rhib_cano != null and is_instance_valid(_rhib_cano) and _rhib_cano.has_method("start_sar_pickup_sortie"):
						var ok_retry: bool = bool(_rhib_cano.call("start_sar_pickup_sortie", _sar_target_xz, Callable(self, "_on_sar_rhib_picked_up"), Callable(self, "_on_sar_rhib_recovered")))
						if ok_retry:
							_sar_rhib_launched = true
							_sar_stage_label = "Hạ xuồng RHIB CSB 8002-01 vớt nạn nhân"
							_ap_mission_label = "Đang hạ xuồng cứu hộ"
							sar_mission_state_changed.emit("csb8002", "rhib_launch", "CSB 8002 hạ xuồng RHIB CSB 8002-01 ra vớt nạn nhân!")
					if not _sar_rhib_launched and _sar_rhib_retry_elapsed >= 15.0:
						abort_maritime_sar(true)
		SarMissionStage.SAR_RETURN_PORT:
			if _is_moored_at_berth:
				var done_info := _sar_victim_info.duplicate(true)
				_sar_stage = SarMissionStage.SAR_IDLE
				_sar_stage_label = ""
				_sar_victim_info.clear()
				sar_mission_state_changed.emit("csb8002", "docked_at_pier", "CSB 8002 đã cập Cầu Cảng 3 Đông bàn giao nạn nhân cho Xe Cấp Cứu 115!")
				sar_victim_docked_at_pier.emit("csb8002", SAR_PIER_PICKUP_POS, done_info)
				if _is_controlling:
					vessel_announcement.emit("[CSB 8002] Đã cập chuẩn Cầu Cảng 3 Đông an toàn! Bàn giao nạn nhân cho lực lượng Quân Y 115.")
				else:
					_log_navy_quiet("[CSB 8002] Đã cập Cầu Cảng 3 Đông bàn giao nạn nhân cho lực lượng Quân Y 115.")


func _on_sar_rhib_picked_up() -> void:
	_sar_stage_label = "Xuồng CSB 8002-01 đã vớt nạn nhân lên xuồng"
	var ext_cb: Variant = _sar_victim_info.get("on_picked_up")
	if ext_cb is Callable and (ext_cb as Callable).is_valid():
		(ext_cb as Callable).call()
	sar_mission_state_changed.emit("csb8002", "victim_picked_up", "Xuồng CSB 8002-01 đã vớt nạn nhân mặc áo phao lên xuồng an toàn!")


func _on_sar_rhib_recovered() -> void:
	if _sar_stage != SarMissionStage.SAR_RHIB_ACTIVE:
		return
	_sar_stage = SarMissionStage.SAR_RETURN_PORT
	_sar_stage_label = "Đưa nạn nhân quay về Cầu Cảng 3 Đông"
	sar_mission_state_changed.emit("csb8002", "returning_port", "Đã thu hồi xuồng CSB 8002-01 lên tàu! CSB 8002 quay về Cầu Cảng 3 Đông.")
	start_autopilot_patrol("return")


func _sample_shell_island_terrain_y(wx: float, wz: float) -> float:
	# 1. Truong Sa Lon
	var ts_dz := wz + 240.0
	if wx * wx + ts_dz * ts_dz < 440.0 * 440.0 and _ocean_physics != null:
		var ts_y := float(_ocean_physics.sample_truong_sa_terrain_y(wx, wz))
		if ts_y > 0.35:
			return ts_y
	# 2. Dao Da Lon (2850, -2450)
	var dl_x := wx - 2850.0
	var dl_z := wz + 2450.0
	if dl_x * dl_x + dl_z * dl_z < 260.0 * 260.0:
		var dl_y := RuggedTrainingIslandBuilder.sample_da_lon_height(dl_x, dl_z)
		if dl_y > 0.35:
			return dl_y
	# 3. Dao Da Tay (-2950, 1450)
	var dt_x := wx + 2950.0
	var dt_z := wz - 1450.0
	if dt_x * dt_x + dt_z * dt_z < 180.0 * 180.0:
		var dt_y := RuggedTrainingIslandBuilder.sample_da_tay_height(dt_x, dt_z)
		if dt_y > 0.35:
			return dt_y
	# 4. Dao An Bang (3250, 2150)
	var ab_x := wx - 3250.0
	var ab_z := wz - 2150.0
	if ab_x * ab_x + ab_z * ab_z < 160.0 * 160.0:
		var ab_y := RuggedTrainingIslandBuilder.sample_an_bang_height(ab_x, ab_z)
		if ab_y > 0.35:
			return ab_y
	# 5. Satellite islands (Song Tu Tay, Sinh Ton, Nam Yet: SAT_ISLAND_MASKS[0..2])
	if _ocean_physics != null:
		for i_sat in range(3):
			var sm: Vector4 = _ocean_physics.SAT_ISLAND_MASKS[i_sat]
			if sm.z <= 1.0 or sm.w <= 1.0:
				continue
			var ex := (wx - sm.x) / sm.z
			var ez := (wz - sm.y) / sm.w
			if ex * ex + ez * ez <= 1.02:
				return 2.65
	return -100.0


func import_save_dict(data: Dictionary) -> void:
	restore_save_state(data)


func reset_for_session() -> void:
	restore_save_state({})
