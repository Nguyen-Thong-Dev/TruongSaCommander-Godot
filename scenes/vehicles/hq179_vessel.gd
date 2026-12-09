extends Node3D
class_name HQ179Vessel

## Flagship Guided-Missile Frigate HQ-179 Dinh Tien Hoang (Project 22350 Admiral Gorshkov-class)
## Wave 4 Flagship Controller:
## - 5,400t CODAG 3-DOF hydrodynamics (2-phase heel 8..11.5 deg, realistic stern drift 10..15 deg,
##   4-point Gerstner wave buoyancy up to 14m storm seas, CurvedWakeTrail, deflecting SternPropWashBoil,
##   pooled 32-particle Bow Slam Spray).
## - Home berth at Relocated Outer Frigate Pier (433.0, 0.0, 65.0), yaw = PI (bow South toward East Sea;
##   starboard alongside pier gangway at (419.5, 2.95, 65.0); port boat bay facing unobstructed sea).
## - GPS Autopilot (OceanPhysics.build_safe_marine_route), Patrol Autopilot, PD-damped Return-to-Harbor,
##   Bathymetry (water_depth_m / ukc_m @ 4.5m draft), Smart 6-Island + Pier Disembark & Overboard Swim.
## - 3 Camera Modes (far = 11000m): 3rd-person Orbit Chase, 1st-person Glass Bridge, Walkable Exterior Decks.
## - 6 Live Shipborne Weapon Systems (0 dynamic lights, 0 per-frame allocs, 1 shared ImmediateMesh VFX pool):
##   1. UKSK P-800 Oniks (8 cells 0..7)
##   2. UKSK Kalibr-NK (8 cells 8..15)
##   3. Poliment-Redut SAM (16x 9M96E2 cells 0..15 + 16x 9M96D cells 16..31 = 32 cells)
##   4. A-192M 130mm Stealth Naval Gun (60 rounds, turret slew + pitch + recoil + ballistic shell)
##   5. Twin Palash / Broadsword CIWS (12 bursts, dual-mount slew + high-ROF glowing tracers)
##   6. Twin 4-tube Paket-NK 324mm Torpedoes (8 rounds = 4 port + 4 stbd, surface bubble wake)
## - Integrates Ka-27PL coaxial ASW ship helicopter & HQ-179-01 stealth composite interceptor boat.
##
## Metal iOS 30 FPS Guardrails:
## - 0 dynamic OmniLight3D/SpotLight3D outdoors; cast_shadow = OFF on wake/boil/spray/VFX.
## - Zero per-frame heap allocations in _process() / _physics_process().
## - Complete cleanup in _exit_tree() -> 0 ObjectDB/RID leaks.
## - Strictly 0 Unicode emojis or non-ASCII arrows.

signal vessel_entered
signal vessel_exited(exit_pos: Vector3, exit_yaw: float)
signal vehicle_exited(exit_pos: Vector3)
signal autopilot_status_changed(mode: String)
signal enter_interior_requested
signal disembark_requested
signal announcement_requested(text: String)
signal weapon_fired(weapon_id: String, ammo_left: int)
signal walk_mode_changed(is_walking: bool)
signal room_modal_requested(modal_id: String)

const HQ179ModelBuilderScript := preload("res://scenes/vehicles/hq179_model_builder.gd")
const HQ179SeamlessInteriorScript := preload("res://scenes/vehicles/hq179_seamless_interior_builder.gd")
const HQ179SeamlessCICUIScript := preload("res://scenes/vehicles/hq179_seamless_cic_ui.gd")
const ShipHydro3DOFScript := preload("res://scenes/vehicles/ship_hydrodynamics_3dof.gd")
const CurvedWakeScript := preload("res://scenes/vehicles/curved_wake_trail.gd")
const ShipBowWaveVFXScript := preload("res://scenes/vehicles/ship_bow_wave_vfx.gd")
const Ka27PLHeliScript := preload("res://scenes/vehicles/ka27pl_ship_heli.gd")

const PARAM_BOIL_POWER: StringName = &"u_power"
const PARAM_BOIL_RUDDER: StringName = &"u_rudder"
const PARAM_BOIL_SCROLL: StringName = &"u_scroll"
const PARAM_BOIL_FLOW_DIR: StringName = &"u_flow_dir"
const PARAM_BOIL_FOAM_TEX: StringName = &"u_foam_tex"
const PARAM_BOIL_DAY_FACTOR: StringName = &"u_day_factor"
const PARAM_BOIL_SUN_COLOR: StringName = &"u_sun_color"
const PARAM_BOIL_STORM_FACTOR: StringName = &"u_storm_factor"
const PARAM_FLAG_WIND_DIR: StringName = &"u_wind_dir"
const PARAM_FLAG_WIND_STR: StringName = &"u_wind_strength"
const PARAM_FLAG_PHASE: StringName = &"u_flag_phase"
const PARAM_FLAG_TEX: StringName = &"u_flag_tex"

const HOME_BERTH_POS := Vector3(433.0, 0.0, 65.0)
const HOME_BERTH_YAW: float = PI
const PIER_GANGWAY_POS := Vector3(419.5, 2.95, 65.0)
const PIER_GANGWAY_RADIUS: float = 6.8
const PIER_EXIT_POS := Vector3(416.5, 3.05, 65.0)
const SWIM_BOARDING_MIN_DIST_SQ: float = 36.0

# 4-Stage Parallel Lateral-Thruster RTH Docking Waypoints (clear offshore staging, 0 deg bow sweep near pier!)
const RTH_STAGING_POS := Vector2(496.0, 65.0)
const RTH_NORTH_ENTRY := Vector2(510.0, -140.0)
const RTH_SOUTH_ENTRY := Vector2(510.0, 235.0)

# 3-Point Hull Collision Stations along forward axis (-Z local = bow): [stern (-58m), midship (0m), bow (+58m)]
const HULL_COLLISION_STATIONS: PackedFloat32Array = [-58.0, 0.0, 58.0]
const HULL_COLLISION_PAD: float = 9.0

const DRAFT_M: float = 4.5
const HALF_LEN_BUOY: float = 58.0
const HALF_BEAM_BUOY: float = 7.6
const WORLD_BOUNDS_LIMIT: float = 6800.0
const CAMERA_FAR_OUTDOOR: float = 11000.0
const CAMERA_FAR_INTERIOR_SEALED: float = 65.0
const CIC_QUICK_SPAWN_LOCAL := Vector3(0.0, 9.00, -6.45)
const PORTAL_AUTO_OPEN_DIST: float = 2.15
const PORTAL_AUTO_CLOSE_DIST: float = 3.25
const PORTAL_PASSABLE_RATIO: float = 0.35
const PORTAL_IDS: PackedStringArray = ["portal_bridge", "portal_deck", "portal_hangar"]

const EXT_COMP_BRIDGE: Dictionary = {
	"deck_id": "BRG",
	"deck_label": "Đài Chỉ Huy",
	"room_id": "ext_bridge",
	"room_label": "Buồng Lái Kính 360 Độ",
	"compartment_label": "Buồng Lái Kính 360 Độ",
}
const EXT_COMP_GALLERY: Dictionary = {
	"deck_id": "01L",
	"deck_label": "Boong Thượng 01",
	"room_id": "ext_gallery_01",
	"room_label": "Hành Lang Quan Sát Tầng 01",
	"compartment_label": "Hành Lang Quan Sát Tầng 01",
}
const EXT_COMP_FOREDECK: Dictionary = {
	"deck_id": "MAIN",
	"deck_label": "Boong Chính",
	"room_id": "ext_foredeck",
	"room_label": "Boong Mũi 130mm & 48 Ống VLS",
	"compartment_label": "Boong Mũi 130mm & 48 Ống VLS",
}
const EXT_COMP_MAINDECK: Dictionary = {
	"deck_id": "MAIN",
	"deck_label": "Boong Chính",
	"room_id": "ext_main_deck",
	"room_label": "Hành Lang Boong Chính",
	"compartment_label": "Hành Lang Boong Chính",
}
const EXT_COMP_HANGAR: Dictionary = {
	"deck_id": "MAIN",
	"deck_label": "Boong Chính",
	"room_id": "ext_hangar",
	"room_label": "Hầm Trực Thăng Ka-27PL",
	"compartment_label": "Hầm Trực Thăng Ka-27PL",
}
const EXT_COMP_HELIDECK: Dictionary = {
	"deck_id": "MAIN",
	"deck_label": "Boong Chính",
	"room_id": "ext_helideck",
	"room_label": "Sàn Đáp Trực Thăng Đuôi Tàu",
	"compartment_label": "Sàn Đáp Trực Thăng Đuôi Tàu",
}
const WALK_CAM_BASE_FOV: float = 66.0
const BRIDGE_CAM_BASE_FOV: float = 64.0
const STAMINA_SPRINT_START_MIN: float = 12.0
const STAMINA_SPRINT_RECOVER_MIN: float = 18.0
const STAMINA_SPRINT_EXHAUST_AT: float = 0.5
const STAMINA_SPRINT_DRAIN_DECK: float = 2.0
const STAMINA_REGEN_DELAY_SEC: float = 1.5
const STAMINA_REGEN_IDLE_RATE: float = 4.0
const STAMINA_REGEN_WALK_RATE: float = 1.8
const SPRINT_FOV_BOOST_DEG: float = 5.5
const BRIDGE_CAM_LOCAL := Vector3(0.0, 14.28, -9.95)
const BRIDGE_HATCH_INTERACT_LOCAL := Vector3(0.0, 12.60, -6.70)
const BRIDGE_RETURN_LOCAL := Vector3(0.0, 12.60, -8.35)
const DECK_HATCH_INTERACT_LOCAL := Vector3(6.35, 5.40, -6.00)
const DECK_RETURN_LOCAL := Vector3(6.55, 5.40, -3.50)
const GANGWAY_SPAWN_LOCAL := Vector3(6.65, 5.40, 0.00)
const BOAT_BALCONY_SPAWN_LOCAL := Vector3(-3.92, 5.40, 16.00)
const HANGAR_INTERACT_OUT_PORT := Vector3(-3.95, 5.40, 48.00)
const HANGAR_INTERACT_OUT_STBD := Vector3( 3.95, 5.40, 48.00)
const HANGAR_INTERACT_IN_PORT := Vector3(-3.85, 5.40, 46.50)
const HANGAR_INTERACT_IN_STBD := Vector3( 3.85, 5.40, 46.50)
const HANGAR_INTERIOR_HATCH_LOCAL := Vector3(2.60, 5.40, 34.60)
const DECK_HATCH_PROMPT: String = "[E] Xuống Khoang Nội Thất (CIC · Hầm VLS · Phòng Máy · Phòng Nghỉ)"
const HANGAR_DOOR_OPEN_PROMPT: String = "[E] Mở Cửa Hầm Trực Thăng"
const HANGAR_DOOR_CLOSE_PROMPT: String = "[E] Đóng Cửa Hầm Trực Thăng"
const HANGAR_DOOR_SPEED: float = 0.95
const HANGAR_DOOR_OPEN_SCALE_Y: float = 0.04
const HANGAR_DOOR_CLEAR_THRESHOLD: float = 0.92
const HANGAR_WALKABLE_OPEN_THRESHOLD: float = 0.55

const BOARDING_HALF_X: float = 15.0
const BOARDING_HALF_Z: float = 69.0
const BOARDING_MIN_Y: float = -8.0

const DRONE_HELIDECK_PAD_LOCAL := Vector3(4.2, 6.2, 63.8)
const DRONE_BRIDGE_WING_PAD_LOCAL := Vector3(5.85, 14.15, -9.15)
const XO_OBSTACLE_LOOKAHEAD_M: float = 165.0
const XO_AVOID_DEG_OFFSETS: PackedFloat32Array = [25.0, -25.0, 50.0, -50.0, 78.0, -78.0, 110.0, -110.0, 145.0, -145.0, 180.0]
const XO_PROBE_DISTS: PackedFloat32Array = [55.0, 110.0, XO_OBSTACLE_LOOKAHEAD_M]

# Weapon capacities (authentic Project 22350 loadout)
const MAX_AMMO_ONIKS: int = 8
const MAX_AMMO_KALIBR: int = 8
const MAX_AMMO_9M96E2: int = 16
const MAX_AMMO_9M96D: int = 16
const MAX_AMMO_130MM: int = 60
const MAX_AMMO_CIWS: int = 12
const MAX_AMMO_TORP: int = 8

const UKSK_CELL_COUNT: int = 16
const REDUT_CELL_COUNT: int = 32
const VLS_LID_OPEN_RAD: float = 1.52
const VLS_LID_HOLD_SEC: float = 2.80

const SHELL_POOL_SIZE: int = 6
const CIWS_TRACER_POOL_SIZE: int = 32
const TORP_POOL_SIZE: int = 4
const TORP_WAKE_PTS: int = 18

enum CamMode {
	EXTERIOR_ORBIT = 0,
	BRIDGE_FPP = 1,
	DECK_WALK = 2,
}

# Shared v8.4.0 Offshore Oil & Gas navigation contract (Dai Hung-TS & FSO Truong Sa-01)
const OIL_RIG_CENTER := Vector2(220.0, 2620.0)
const FSO_CENTER := Vector2(550.0, 2710.0)
const FSO_SPM_CENTER := Vector2(475.0, 2690.0)
const OIL_RIG_BOAT_LANDING := Vector3(203.2, 3.35, 2620.0)
const OIL_RIG_LANDING_XZ := Vector2(203.2, 2620.0)

# Offshore islands & landing points (matching OceanPhysics & Wave 2/3 world atlas 1:1)
const OFFSHORE_LANDINGS: Array[Dictionary] = [
	{"name": "Cầu Cảng Kỳ Hạm HQ-179", "anchor": Vector3(419.5, 2.95, 65.0),     "exit": Vector3(416.5, 3.05, 65.0),     "yaw": -PI * 0.5, "radius": 28.0},
	{"name": "Cầu Cảng CSB 8002",       "anchor": Vector3(218.0, 2.95, 152.0),    "exit": Vector3(218.0, 3.05, 102.0),    "yaw": PI,        "radius": 38.0},
	{"name": "Cầu Cảng Đất Liền",       "anchor": Vector3(-64.0, 2.95, 12.0),     "exit": Vector3(-64.0, 3.05, -36.0),    "yaw": 0.0,       "radius": 44.0},
	{"name": "Cầu Cảng Quân Sự",        "anchor": Vector3(150.0, 2.95, 148.0),    "exit": Vector3(150.0, 3.05, 94.0),     "yaw": PI,        "radius": 38.0},
	{"name": "Nhà Giàn DK1/15",         "anchor": Vector3(1540.4, 3.35, 1317.5),  "exit": Vector3(1540.4, 3.45, 1317.5),  "yaw": PI * 0.5,  "radius": 38.0},
	{"name": "Giàn Khoan Đại Hùng-TS",  "anchor": Vector3(203.2, 3.35, 2620.0),   "exit": Vector3(203.2, 3.45, 2620.0),   "yaw": -PI * 0.5, "radius": 58.0},
	{"name": "Đảo Song Tử Tây",         "anchor": Vector3(-720.0, 3.05, -1586.0), "exit": Vector3(-720.0, 3.05, -1586.0), "yaw": 0.0,       "radius": 44.0},
	{"name": "Đảo Sinh Tồn",            "anchor": Vector3(1320.0, 3.05, 395.0),   "exit": Vector3(1320.0, 3.05, 395.0),   "yaw": PI,        "radius": 44.0},
	{"name": "Đảo Nam Yết",             "anchor": Vector3(-1350.0, 3.05, -220.5), "exit": Vector3(-1350.0, 3.05, -220.5), "yaw": 0.0,       "radius": 44.0},
	{"name": "Đảo Đá Lớn",              "anchor": Vector3(2734.0, 2.35, -2374.0), "exit": Vector3(2742.0, 2.55, -2380.0), "yaw": PI * 0.25, "radius": 78.0},
	{"name": "Đảo Đá Tây",              "anchor": Vector3(-2950.0, 2.15, 1512.0), "exit": Vector3(-2950.0, 2.35, 1498.0), "yaw": 0.0,       "radius": 78.0},
	{"name": "Đảo An Bang",             "anchor": Vector3(3250.0, 2.10, 2096.0),  "exit": Vector3(3250.0, 2.35, 2110.0),  "yaw": PI,        "radius": 78.0},
]

# Obstacle discs for hull anti-grounding (x, z, radius_m matching OceanPhysics 1:1)
const ISLAND_COLLIDERS: Array[Vector3] = [
	Vector3(1555.0, 1300.0, 44.0),     # DK1/15
	Vector3(220.0, 2620.0, 54.0),      # Oil Rig Dai Hung-TS
	Vector3(550.0, 2710.0, 52.0),      # FSO Truong Sa-01 (+10m pad = 62.0m; SPM 14.5m -> 76.5m < 77.62m dist, 0 overlap!)
	Vector3(-720.0, -1650.0, 96.0),    # Song Tu Tay
	Vector3(1320.0, 340.0, 82.0),      # Sinh Ton
	Vector3(-1350.0, -280.0, 90.0),    # Nam Yet
	Vector3(2850.0, -2450.0, 188.0),   # Dao Da Lon
	Vector3(-2950.0, 1450.0, 118.0),   # Dao Da Tay
	Vector3(3250.0, 2150.0, 102.0),    # Dao An Bang
]

# Core structural nodes
var _hull_root: Node3D = null
var _visual_root: Node3D = null
var _underwater_drive: Node3D = null
var _prop_port: Node3D = null
var _prop_stbd: Node3D = null
var _rudder_port: Node3D = null
var _rudder_stbd: Node3D = null
var _furke_radar_pivot: Node3D = null
var _gun130_turret_pivot: Node3D = null
var _gun130_barrel_pivot: Node3D = null
var _gun130_muzzle: Node3D = null
var _uksk_lids_mm: MultiMeshInstance3D = null
var _uksk_lid_base_xforms: Array[Transform3D] = []
var _uksk_cell_origins: Array[Vector3] = []
var _redut_lids_mm: MultiMeshInstance3D = null
var _redut_lid_base_xforms: Array[Transform3D] = []
var _redut_cell_origins: Array[Vector3] = []
var _ciws_port_pivot: Node3D = null
var _ciws_port_muzzle: Node3D = null
var _ciws_stbd_pivot: Node3D = null
var _ciws_stbd_muzzle: Node3D = null
var _torp_door_port: Node3D = null
var _torp_door_stbd: Node3D = null
var _torp_tube_port_local: Vector3 = Vector3(-7.48, 4.02, 25.50)
var _torp_tube_stbd_local: Vector3 = Vector3(7.48, 4.02, 25.50)
var _hangar_door_pivot: Node3D = null
var _boat_bay_door_port: Node3D = null
var _boat_davit_pivot: Node3D = null
var _flag_pivot: Node3D = null
var _flag_mi: MeshInstance3D = null
var _flag_mat: ShaderMaterial = null
var _helm_wheel: Node3D = null
var _eot_lever_l: Node3D = null
var _eot_lever_r: Node3D = null
var _helideck_pad_local: Vector3 = Vector3(0.0, 5.44, 57.0)
var _hangar_stow_local: Vector3 = Vector3(0.0, 5.44, 40.5)
var _boat_bay_stow_local: Vector3 = Vector3(-6.40, 5.65, 16.0)
var _boat_outboard_local: Vector3 = Vector3(-11.40, 5.55, 16.0)
var _bridge_cam_local: Vector3 = BRIDGE_CAM_LOCAL
var _boat_davit_base_x: float = -5.60
var _gun130_barrel_base_z: float = -1.70

# Berth Pier Gangway + 6 Mooring Lines (0 DC at sea!) & Sea Boarding Ladder (0 DC unless swimming at sea!)
var _berth_mooring_root: Node3D = null
var _berth_mooring_colliders: Array[CollisionShape3D] = []
var _berth_mooring_visible: bool = false
var _sea_boarding_ladder: Node3D = null
var _sea_ladder_visible: bool = false
var _cached_player: Node3D = null

var _walk_zones: Array[Dictionary] = []
var _stairs: Array[Dictionary] = []
var _walk_blockers: Array[Dictionary] = []
var _interact_points: Dictionary = {}
var _interact_list: Array[Dictionary] = []
var _occluder: OccluderInstance3D = null

# Bridge Watch Officers & Emissive Radar/ECDIS Panel (0 outdoor dynamic lights!)
var _bridge_watch_group: Node3D = null
var _bridge_helmsman_node: Node3D = null
var _bridge_watch_rigs: Array[Dictionary] = []
var _bridge_watch_anim_t: float = 0.0
var _bridge_watch_accum: float = 0.0
var _bridge_watch_vis_accum: float = 0.0
var _bridge_ecdis_mi: MeshInstance3D = null
var _bridge_ecdis_mat: ShaderMaterial = null
static var _cached_bridge_ecdis_tex: ImageTexture = null
static var _cached_bridge_ecdis_mesh: ArrayMesh = null
static var _cached_bridge_ecdis_shader: Shader = null

# Seamless 5-Deck x 15-Compartment Layer-4 Interior & Integrated CIC UI (v8.3.0)
var _seamless_interior: HQ179SeamlessInterior = null
var _cic_ui: HQ179SeamlessCICUI = null
var _hud_ref: Node = null
var _cached_ocean_mesh: Node = null
var _is_inside_seamless_interior: bool = false
var _seamless_int_visible: bool = false
var _ocean_cutout_active: bool = false
var _audio_interior_active: bool = false
var _audio_interior_zone: String = ""
var _last_player_hull_flag: bool = false
var _last_interior_toggle_frame: int = -1
var _portal_states: Dictionary = {}
var _cur_comp_info: Dictionary = {
	"deck_id": "MAIN",
	"deck_label": "Boong Chính",
	"room_id": "ext_main_deck",
	"room_label": "Hành Lang Boong Chính",
	"compartment_label": "Hành Lang Boong Chính",
}
var _drill_reload_armed_t: float = 0.0
var _captain_tea_day: int = -1
var _mess_meal_day: int = -1
var _engine_check_day: int = -1

# Sub-vehicles (Ka-27PL owned by ship; HQ179Boat bound by main_world or lazily resolved)
var _ka27_heli: Node3D = null
var _ship_boat: Node3D = null
var _player_ref: Node3D = null

# Hydrodynamics & kinematics
var _hydro: ShipHydrodynamics3DOF = null
var _yaw: float = HOME_BERTH_YAW
var _world_vel: Vector3 = Vector3.ZERO
var _eot_norm: float = 0.0
var _rudder_cmd: float = 0.0
var _kb_rudder_active: bool = false
var _sm_heave: float = 0.0
var _sm_pitch: float = 0.0
var _sm_roll: float = 0.0
var _heave_vel: float = 0.0
var _pitch_vel: float = 0.0
var _roll_vel: float = 0.0
var _bow_encounter: float = 0.0
var _is_moored_at_berth: bool = true
var _buoyancy_blend: float = 0.12
var _prev_bow_wave_y: float = 0.0
var _last_h_bow: float = 0.0
var _last_h_mid: float = 0.0
var _last_h_stern: float = 0.0
var _last_wave_roll_slope: float = 0.0
var _bow_slam_factor: float = 0.0
var _slam_cooldown: float = 0.0
var _prop_spin_angle: float = 0.0

# Wake, prop-wash boil & 3D bow wave / slam spray VFX
var _wake_trail: Node3D = null
var _bow_wave_vfx: ShipBowWaveVFX = null
var _boil_mi: MeshInstance3D = null
var _boil_mesh: ArrayMesh = null
var _boil_shader: Shader = null
var _boil_mat: ShaderMaterial = null
var _boil_scroll: float = 0.0

# Control state & cameras
var _is_controlled: bool = false
var _idle_phys_accum: float = 0.0
var _idle_proc_accum: float = 0.0
var _suspended_for_interior: bool = false
var _drone_remote_paused: bool = false
var _xo_temp_hold_active: bool = false
var _xo_hold_eot: float = 0.0
var _xo_hold_yaw: float = HOME_BERTH_YAW
var _pre_drone_cam_mode: int = CamMode.EXTERIOR_ORBIT
var _cam_mode: int = CamMode.EXTERIOR_ORBIT
var _orbit_cam: Camera3D = null
var _bridge_cam: Camera3D = null
var _walk_cam: Camera3D = null
var _orbit_yaw_off: float = 0.42
var _orbit_pitch: float = 0.24
var _orbit_dist: float = 104.0
var _bridge_look_yaw: float = 0.0
var _bridge_look_pitch: float = -0.04
var _walk_local_pos: Vector3 = BRIDGE_RETURN_LOCAL
var _walk_look_yaw: float = 0.0
var _walk_look_pitch: float = -0.03
var _walk_step_timer: float = 0.0
var _touch_sprint_active: bool = false
var _is_sprinting_now: bool = false
var _sprint_exhausted: bool = false
var _time_since_sprint: float = STAMINA_REGEN_DELAY_SEC
var _has_sprint_action: bool = false
var _look_sens_mult: float = 1.0
var _binoculars_active: bool = false
var _bino_saved_cam_mode: int = CamMode.EXTERIOR_ORBIT
var _bino_saved_fov: float = BRIDGE_CAM_BASE_FOV
var _active_deck_prompt: String = ""
var _active_deck_action: String = ""
var _last_deck_interact_frame: int = -1

# Safe-Area Deck-Walk Contextual Interact Prompt (layer = 14, 0 emojis, cleaned in _exit_tree)
var _deck_prompt_layer: CanvasLayer = null
var _deck_prompt_root: Control = null
var _deck_prompt_btn: Button = null
var _deck_prompt_last_text: String = ""
var _deck_prompt_last_vis: bool = false

# Touch orbit / look / virtual-joystick tracking (strictly filtering device != DEVICE_ID_EMULATION)
var _touch_move: Vector2 = Vector2.ZERO
var _mouse_dragging: bool = false
var _touch_drag_id: int = -1
var _touch_drag_last: Vector2 = Vector2.ZERO
var _pinch_touches: Dictionary = {}
var _pinch_prev_dist: float = 0.0

# Autopilot state ("manual", "gps", "patrol", "rth")
var _autopilot_mode: String = "manual"
var _ap_waypoints: PackedVector2Array = PackedVector2Array()
var _ap_wp_idx: int = 0
var _ap_dest_label: String = ""
var _ap_speed_frac: float = 0.86
var _ap_silent: bool = false
var _rth_stage: int = 0
var _rth_from_north: bool = false
var _rth_stage1_step: int = 0
var _rth_stage1_aligning: bool = false
var _ap_route_cache: PackedVector2Array = PackedVector2Array()
var _ap_thruster_active: bool = false
var _ap_thruster_yaw_err: float = 0.0
var _ap_thruster_max_rps: float = 0.28
var _ap_stall_timer: float = 0.0
var _ap_stall_anchor: Vector2 = Vector2.ZERO
var _ap_collision_frames: int = 0
var _ap_unstick_timer: float = 0.0
var _ap_hit_this_frame: bool = false
var _patrol_loop: PackedVector2Array = PackedVector2Array([
	Vector2(560.0, 380.0),
	Vector2(1060.0, -340.0),
	Vector2(1260.0, -1080.0),
	Vector2(540.0, -1120.0),
	Vector2(-520.0, -780.0),
	Vector2(-580.0, 560.0),
	Vector2(280.0, 740.0),
])
var _patrol_idx: int = 0

# Door / bay smooth animation states (0.0 closed .. 1.0 open/deployed)
var _hangar_door_manual_open: bool = false
var _hangar_door_heli_req: bool = false
var _hangar_open_curr: float = 0.0
var _boat_bay_open_target: float = 0.0
var _boat_bay_open_curr: float = 0.0
var _boat_davit_target: float = 0.0
var _boat_davit_curr: float = 0.0
var _torp_door_port_timer: float = 0.0
var _torp_door_stbd_timer: float = 0.0
var _torp_door_port_open: float = 0.0
var _torp_door_stbd_open: float = 0.0

# VLS lid animation states (zero-alloc PackedFloat32Array)
var _uksk_lid_timers: PackedFloat32Array = PackedFloat32Array()
var _uksk_lid_angles: PackedFloat32Array = PackedFloat32Array()
var _redut_lid_timers: PackedFloat32Array = PackedFloat32Array()
var _redut_lid_angles: PackedFloat32Array = PackedFloat32Array()

# Weapon ammo, cursors & cooldowns
var _ammo_oniks: int = MAX_AMMO_ONIKS
var _ammo_kalibr: int = MAX_AMMO_KALIBR
var _ammo_9m96e2: int = MAX_AMMO_9M96E2
var _ammo_9m96d: int = MAX_AMMO_9M96D
var _ammo_130mm: int = MAX_AMMO_130MM
var _ammo_ciws: int = MAX_AMMO_CIWS
var _ammo_torp_port: int = 4
var _ammo_torp_stbd: int = 4

var _cursor_oniks: int = 0
var _cursor_kalibr: int = 0
var _cursor_9m96e2: int = 0
var _cursor_9m96d: int = 0

var _active_weapon: String = "130mm"
var _chase_cam_enabled: bool = false
var _cd_vls: float = 0.0
var _cd_130mm: float = 0.0
var _cd_ciws: float = 0.0
var _cd_torp: float = 0.0

# 130mm turret aiming & recoil
var _gun130_yaw_curr: float = 0.0
var _gun130_yaw_tgt: float = 0.0
var _gun130_pitch_curr: float = 0.06
var _gun130_pitch_tgt: float = 0.06
var _gun130_recoil: float = 0.0
var _gun130_flash_t: float = 0.0

# Palash CIWS aiming & active burst state
var _ciws_port_yaw_curr: float = 0.0
var _ciws_port_yaw_tgt: float = 0.0
var _ciws_stbd_yaw_curr: float = 0.0
var _ciws_stbd_yaw_tgt: float = 0.0
var _ciws_burst_timer: float = 0.0
var _ciws_emit_accum: float = 0.0
var _ciws_burst_target: Vector3 = Vector3.ZERO
var _ciws_use_port: bool = true
var _ciws_use_stbd: bool = true
var _ciws_hit_accum: float = 0.0
var _ciws_target_id: String = ""

# Shared pooled ImmediateMesh for 130mm flash/shells + CIWS tracers + Paket-NK torpedoes & bubble wakes (1 DC active, 0 DC idle!)
var _vfx_mesh: ImmediateMesh = null
var _vfx_mi: MeshInstance3D = null
var _vfx_mat: StandardMaterial3D = null
var _shells_pool: Array[Dictionary] = []
var _ciws_pool: Array[Dictionary] = []
var _torp_pool: Array[Dictionary] = []
var _vfx_has_active: bool = false

# Cached node references (avoid per-frame get_first_node_in_group scans)
var _cached_missile_sim: Node = null
var _cached_c4isr: Node = null
var _cached_ocean_world: Node = null
var _cached_exercise_dir: Node = null
var _cached_psv: Node3D = null
var _psv_lookup_t: float = 0.0
var _cached_ref_timer: float = 0.0

# Bathymetry cache (updated at 5 Hz -> zero cost)
var _water_depth_m: float = 17.8
var _ukc_m: float = 13.3
var _bathy_timer: float = 0.0

# Audio (cached procedural CODAG engine hum + CIWS rotary burst, cleaned in _exit_tree)
var _engine_player: AudioStreamPlayer3D = null
var _ciws_audio: AudioStreamPlayer3D = null
static var _cached_codag_wav: AudioStreamWAV = null
static var _cached_ciws_wav: AudioStreamWAV = null

# Zero-alloc telemetry Dictionary
var _telemetry_dict: Dictionary = {}


func _ready() -> void:
	name = "HQ179Vessel"
	add_to_group("hq179_vessel")
	add_to_group("naval_vessels")
	add_to_group("interactable_vehicles")
	_has_sprint_action = InputMap.has_action(&"sprint")

	global_position = HOME_BERTH_POS
	_yaw = HOME_BERTH_YAW
	rotation = Vector3(0.0, _yaw, 0.0)
	_is_moored_at_berth = true
	_buoyancy_blend = 0.12

	_init_hydrodynamics()
	_build_visual_hierarchy()
	_build_bridge_crew_and_details()
	_build_wake_and_spray()
	_build_cameras()
	_build_deck_walk_prompt_ui()
	_init_weapon_pools()
	_init_audio()
	_spawn_ka27_helicopter()
	_init_telemetry_dict()
	_sync_ocean_ship_footprint()

	set_process(true)
	set_physics_process(true)
	set_process_unhandled_input(true)
	set_process_input(true)


func _exit_tree() -> void:
	if OceanPhysics != null and OceanPhysics.has_method("unregister_ship_footprint"):
		OceanPhysics.unregister_ship_footprint("hq179")
	if _binoculars_active:
		set_binoculars_view(false)
	_is_controlled = false
	_suspended_for_interior = false
	_drone_remote_paused = false
	_xo_temp_hold_active = false
	_touch_sprint_active = false
	_is_sprinting_now = false
	_reset_seamless_runtime_effects()
	if _cic_ui != null and is_instance_valid(_cic_ui):
		if _cic_ui.closed.is_connected(_on_cic_ui_closed):
			_cic_ui.closed.disconnect(_on_cic_ui_closed)
		if _cic_ui.live_cam_changed.is_connected(_on_cic_live_cam_changed):
			_cic_ui.live_cam_changed.disconnect(_on_cic_live_cam_changed)
	_cic_ui = null
	_seamless_interior = null
	_hud_ref = null
	_cached_ocean_mesh = null
	_portal_states.clear()
	if _mouse_dragging:
		_mouse_dragging = false
		if GameState != null and GameState.has_method("release_mouse_capture"):
			GameState.release_mouse_capture()
	_cancel_missile_chase_cam_if_needed()
	var vp: Viewport = get_viewport()
	if vp != null and vp.size_changed.is_connected(_refresh_deck_prompt_layout):
		vp.size_changed.disconnect(_refresh_deck_prompt_layout)
	if GameState != null and GameState.settings_changed.is_connected(_refresh_deck_prompt_layout):
		GameState.settings_changed.disconnect(_refresh_deck_prompt_layout)
	if _deck_prompt_btn != null and is_instance_valid(_deck_prompt_btn) and _deck_prompt_btn.pressed.is_connected(_on_deck_prompt_btn_pressed):
		_deck_prompt_btn.pressed.disconnect(_on_deck_prompt_btn_pressed)
	_deck_prompt_btn = null
	_deck_prompt_root = null
	_deck_prompt_layer = null
	if _bridge_ecdis_mi != null and is_instance_valid(_bridge_ecdis_mi):
		_bridge_ecdis_mi.mesh = null
		_bridge_ecdis_mi.material_override = null
	_bridge_ecdis_mi = null
	if _bridge_ecdis_mat != null:
		_bridge_ecdis_mat.shader = null
		_bridge_ecdis_mat = null
	_bridge_watch_rigs.clear()
	_bridge_helmsman_node = null
	_bridge_watch_group = null
	if _engine_player != null and is_instance_valid(_engine_player):
		_engine_player.stop()
		_engine_player.stream = null
	_engine_player = null
	if _ciws_audio != null and is_instance_valid(_ciws_audio):
		_ciws_audio.stop()
		_ciws_audio.stream = null
	_ciws_audio = null
	if _vfx_mesh != null:
		_vfx_mesh.clear_surfaces()
		_vfx_mesh = null
	_vfx_mat = null
	_vfx_mi = null
	if _wake_trail != null and is_instance_valid(_wake_trail) and _wake_trail.has_method("clear_trail"):
		_wake_trail.call("clear_trail")
	_wake_trail = null
	if _bow_wave_vfx != null and is_instance_valid(_bow_wave_vfx):
		_bow_wave_vfx.reset_vfx()
	_bow_wave_vfx = null
	if _boil_mi != null and is_instance_valid(_boil_mi):
		_boil_mi.visible = false
		_boil_mi.mesh = null
		_boil_mi.material_override = null
	if _boil_mesh != null:
		_boil_mesh.clear_surfaces()
	if _boil_mat != null:
		_boil_mat.set_shader_parameter(PARAM_BOIL_FOAM_TEX, null)
		_boil_mat.shader = null
	_boil_mi = null
	_boil_mesh = null
	_boil_shader = null
	_boil_mat = null
	if _flag_mi != null and is_instance_valid(_flag_mi):
		_flag_mi.material_override = null
	if _flag_mat != null:
		_flag_mat.set_shader_parameter(PARAM_FLAG_TEX, null)
		_flag_mat.shader = null
	_flag_mi = null
	_flag_mat = null
	_flag_pivot = null
	_shells_pool.clear()
	_ciws_pool.clear()
	_torp_pool.clear()
	_pinch_touches.clear()
	_uksk_lid_base_xforms.clear()
	_uksk_cell_origins.clear()
	_redut_lid_base_xforms.clear()
	_redut_cell_origins.clear()
	_walk_zones.clear()
	_stairs.clear()
	_walk_blockers.clear()
	_interact_points.clear()
	_interact_list.clear()
	_cached_missile_sim = null
	_cached_c4isr = null
	_cached_ocean_world = null
	_cached_exercise_dir = null
	_berth_mooring_colliders.clear()
	_berth_mooring_root = null
	_sea_boarding_ladder = null
	_cached_player = null
	_cached_psv = null
	_player_ref = null
	_ship_boat = null
	if _ka27_heli != null and is_instance_valid(_ka27_heli):
		if _ka27_heli.has_signal("asw_contact_engaged") and _ka27_heli.is_connected("asw_contact_engaged", _on_ka27_asw_contact_engaged):
			_ka27_heli.disconnect("asw_contact_engaged", _on_ka27_asw_contact_engaged)
	_ka27_heli = null


# ==============================================================================
# INITIALIZATION: HYDRODYNAMICS, MODEL, WAKE/BOIL/SPRAY, CAMERAS & WEAPON POOLS
# ==============================================================================

func _init_hydrodynamics() -> void:
	_hydro = ShipHydro3DOFScript.new()
	_hydro.configure({
		"displacement_tons": 5400.0,
		"length_m": 135.0,
		"beam_m": 16.4,
		"rudder_arm_m": 61.0,
		"max_fwd_mps": 15.2,
		"max_rev_mps": 5.4,
		"max_rudder_rad": deg_to_rad(35.0),
		"rudder_slew_rps": deg_to_rad(14.5),
		"thrust_accel": 1.55,
		"drag_quad": 0.00615,
		"sway_drag_lin": 0.25,
		"sway_drag_quad": 0.19,
		"yaw_inertia_k": 4.45,
		"yaw_damp_lin": 0.42,
		"yaw_damp_quad": 11.4,
		"rudder_lift_k": 0.0195,
		"prop_wash_k": 24.0,
		"heel_rudder_k": 0.044,
		"heel_centripetal_k": 0.145,
		"is_planing_hull": false,
	})
	_hydro.reset_motion(false)


func _build_visual_hierarchy() -> void:
	_hull_root = Node3D.new()
	_hull_root.name = "HullMotionRoot"
	add_child(_hull_root)

	var parts: Dictionary = HQ179ModelBuilderScript.build_hq179_vessel(_hull_root)
	_visual_root = parts.get("visual_root", null) as Node3D
	_underwater_drive = parts.get("underwater_drive", null) as Node3D
	_prop_port = parts.get("prop_port", null) as Node3D
	_prop_stbd = parts.get("prop_stbd", null) as Node3D
	_rudder_port = parts.get("rudder_port", null) as Node3D
	_rudder_stbd = parts.get("rudder_stbd", null) as Node3D
	_furke_radar_pivot = parts.get("furke_radar_pivot", null) as Node3D
	_gun130_turret_pivot = parts.get("gun130_turret_pivot", null) as Node3D
	_gun130_barrel_pivot = parts.get("gun130_barrel_pivot", null) as Node3D
	_gun130_muzzle = parts.get("gun130_muzzle", null) as Node3D
	_uksk_lids_mm = parts.get("uksk_lids_mm", null) as MultiMeshInstance3D
	var u_xf_v: Variant = parts.get("uksk_lid_base_xforms", [])
	if u_xf_v is Array:
		for x: Variant in u_xf_v:
			if x is Transform3D:
				_uksk_lid_base_xforms.append(x as Transform3D)
	var u_org_v: Variant = parts.get("uksk_cell_origins", [])
	if u_org_v is Array:
		for p: Variant in u_org_v:
			if p is Vector3:
				_uksk_cell_origins.append(p as Vector3)
	_redut_lids_mm = parts.get("redut_lids_mm", null) as MultiMeshInstance3D
	var r_xf_v: Variant = parts.get("redut_lid_base_xforms", [])
	if r_xf_v is Array:
		for x: Variant in r_xf_v:
			if x is Transform3D:
				_redut_lid_base_xforms.append(x as Transform3D)
	var r_org_v: Variant = parts.get("redut_cell_origins", [])
	if r_org_v is Array:
		for p: Variant in r_org_v:
			if p is Vector3:
				_redut_cell_origins.append(p as Vector3)
	_ciws_port_pivot = parts.get("ciws_port_pivot", null) as Node3D
	_ciws_port_muzzle = parts.get("ciws_port_muzzle", null) as Node3D
	_ciws_stbd_pivot = parts.get("ciws_stbd_pivot", null) as Node3D
	_ciws_stbd_muzzle = parts.get("ciws_stbd_muzzle", null) as Node3D
	_torp_door_port = parts.get("torp_door_port", null) as Node3D
	_torp_door_stbd = parts.get("torp_door_stbd", null) as Node3D
	if parts.has("torp_tube_port_local") and parts["torp_tube_port_local"] is Vector3:
		_torp_tube_port_local = parts["torp_tube_port_local"] as Vector3
	if parts.has("torp_tube_stbd_local") and parts["torp_tube_stbd_local"] is Vector3:
		_torp_tube_stbd_local = parts["torp_tube_stbd_local"] as Vector3
	_hangar_door_pivot = parts.get("hangar_door_pivot", null) as Node3D
	_boat_bay_door_port = parts.get("boat_bay_door_port", null) as Node3D
	_boat_davit_pivot = parts.get("boat_davit_pivot", null) as Node3D
	if _boat_davit_pivot != null:
		_boat_davit_base_x = _boat_davit_pivot.position.x
	if _gun130_barrel_pivot != null:
		_gun130_barrel_base_z = _gun130_barrel_pivot.position.z
	_flag_pivot = parts.get("flag_pivot", null) as Node3D
	if _flag_pivot != null:
		_flag_mi = _flag_pivot.get_node_or_null("HQ179_VietnamFlag") as MeshInstance3D
		if _flag_mi != null:
			_flag_mat = WorldBuilderUtils.make_vehicle_flag_mat()
			if _flag_mat != null:
				_flag_mi.material_override = _flag_mat
				_update_vehicle_flag_wind()
	_helm_wheel = parts.get("helm_wheel", null) as Node3D
	_eot_lever_l = parts.get("eot_lever_l", null) as Node3D
	_eot_lever_r = parts.get("eot_lever_r", null) as Node3D
	if parts.has("helideck_pad_local") and parts["helideck_pad_local"] is Vector3:
		_helideck_pad_local = parts["helideck_pad_local"] as Vector3
	if parts.has("hangar_stow_local") and parts["hangar_stow_local"] is Vector3:
		_hangar_stow_local = parts["hangar_stow_local"] as Vector3
	if parts.has("boat_bay_stow_local") and parts["boat_bay_stow_local"] is Vector3:
		_boat_bay_stow_local = parts["boat_bay_stow_local"] as Vector3
	if parts.has("boat_outboard_local") and parts["boat_outboard_local"] is Vector3:
		_boat_outboard_local = parts["boat_outboard_local"] as Vector3
	if parts.has("bridge_cam_local") and parts["bridge_cam_local"] is Vector3:
		_bridge_cam_local = parts["bridge_cam_local"] as Vector3
	else:
		_bridge_cam_local = BRIDGE_CAM_LOCAL
	var wz_v: Variant = parts.get("walk_zones", [])
	if wz_v is Array:
		for d: Variant in wz_v:
			if d is Dictionary:
				_walk_zones.append(d as Dictionary)
	var st_v: Variant = parts.get("stairs", [])
	if st_v is Array:
		for d: Variant in st_v:
			if d is Dictionary:
				_stairs.append(d as Dictionary)
	var ip_v: Variant = parts.get("interact_points", {})
	if ip_v is Dictionary:
		_interact_points = (ip_v as Dictionary).duplicate()
		if _interact_points.has("walk_spawn") and _interact_points["walk_spawn"] is Vector3:
			_walk_local_pos = _interact_points["walk_spawn"] as Vector3
	_occluder = parts.get("occluder", parts.get("occluder_node", null)) as OccluderInstance3D

	_uksk_lid_timers.resize(UKSK_CELL_COUNT)
	_uksk_lid_angles.resize(UKSK_CELL_COUNT)
	_uksk_lid_timers.fill(0.0)
	_uksk_lid_angles.fill(0.0)
	_redut_lid_timers.resize(REDUT_CELL_COUNT)
	_redut_lid_angles.resize(REDUT_CELL_COUNT)
	_redut_lid_timers.fill(0.0)
	_redut_lid_angles.fill(0.0)

	_refine_walkable_layout()
	_build_seamless_interior_and_cic_ui()
	_build_boarding_attachments()


func _build_seamless_interior_and_cic_ui() -> void:
	# 1. Mount Seamless 5-Deck x 15-Compartment Interior directly inside HullMotionRoot (Layer 4, +0 DC outdoors!)
	_seamless_interior = HQ179SeamlessInteriorScript.new() as HQ179SeamlessInterior
	_hull_root.add_child(_seamless_interior)
	_seamless_interior.build_interior(self)
	_seamless_interior.set_interior_visible(false)
	_seamless_int_visible = false

	# Append seamless 5-deck walk zones, 8 inclined stairways S1..S8, and 18 portal+compartment interactables
	var int_zones: Array[Dictionary] = _seamless_interior.get_interior_walk_zones()
	for wz: Dictionary in int_zones:
		_walk_zones.append(wz)
	var int_stairs: Array[Dictionary] = _seamless_interior.get_interior_stairs()
	for st: Dictionary in int_stairs:
		_stairs.append(st)
	var int_acts: Array[Dictionary] = _seamless_interior.get_interior_interactables()
	for it: Dictionary in int_acts:
		_interact_list.append(it)

	# Option-2A Watertight Exterior Portal proximity & manual toggle tracking (3D hull-local space)
	_portal_states = {
		"portal_bridge": {
			"pos": Vector3(0.0, 12.60, -6.10),
			"manual_lock_closed": false,
			"manual_hold_open": false,
			"is_open": false,
			"open_prompt": "[E] Mở Cửa Kín Nước Đài Chỉ Huy -> Tầng 02 CIC",
			"close_prompt": "[E] Đóng Cửa Kín Nước Đài Chỉ Huy",
		},
		"portal_deck": {
			"pos": Vector3(5.38, 5.45, -6.00),
			"manual_lock_closed": false,
			"manual_hold_open": false,
			"is_open": false,
			"open_prompt": "[E] Mở Cửa Kín Nước Mạn Phải -> Khoang Nội Thất",
			"close_prompt": "[E] Đóng Cửa Kín Nước Mạn Phải",
		},
		"portal_hangar": {
			"pos": Vector3(2.60, 5.45, 33.30),
			"manual_lock_closed": false,
			"manual_hold_open": false,
			"is_open": false,
			"open_prompt": "[E] Mở Cửa Kín Nước Hầm Trực Thăng -> Tầng 01",
			"close_prompt": "[E] Đóng Cửa Kín Nước Hầm Trực Thăng",
		},
	}

	# 2. Mount Zero-Load-Screen CIC Integrated Fire Control & Live Weapon Observation UI (CanvasLayer 36)
	_cic_ui = HQ179SeamlessCICUIScript.new() as HQ179SeamlessCICUI
	add_child(_cic_ui)
	if not _cic_ui.closed.is_connected(_on_cic_ui_closed):
		_cic_ui.closed.connect(_on_cic_ui_closed)
	if not _cic_ui.live_cam_changed.is_connected(_on_cic_live_cam_changed):
		_cic_ui.live_cam_changed.connect(_on_cic_live_cam_changed)
	_cic_ui.setup(self, _cached_missile_sim, _hud_ref)


func _build_boarding_attachments() -> void:
	# 1. Pier Gangway + 6 Mooring Lines (<= 1 DC ONLY when berthed, 0 DC at sea!)
	_berth_mooring_colliders.clear()
	var rig_v: Node3D = HQ179ModelBuilderScript.build_berth_mooring_and_gangway(HOME_BERTH_POS, HOME_BERTH_YAW)
	if rig_v != null:
		_berth_mooring_root = rig_v
		add_child(_berth_mooring_root)
		_berth_mooring_root.top_level = true
		_berth_mooring_root.global_position = Vector3.ZERO
		_berth_mooring_root.global_rotation = Vector3.ZERO
		_collect_collision_shapes(_berth_mooring_root, _berth_mooring_colliders)
		_berth_mooring_visible = true
		_set_berth_mooring_visible(is_berthed_at_home_pier())

	# 2. Sea Boarding Ladder (<= 1 DC ONLY when Commander is swimming at sea, 0 DC otherwise!)
	if _hull_root != null:
		var lad_v: Node3D = HQ179ModelBuilderScript.build_sea_boarding_ladder()
		if lad_v != null:
			_sea_boarding_ladder = lad_v
			_hull_root.add_child(_sea_boarding_ladder)
			_sea_ladder_visible = false
			_sea_boarding_ladder.visible = false


static func _collect_collision_shapes(root: Node, out: Array[CollisionShape3D]) -> void:
	if root == null:
		return
	if root is CollisionShape3D:
		out.append(root as CollisionShape3D)
	for c: Node in root.get_children():
		_collect_collision_shapes(c, out)


func _set_berth_mooring_visible(show_rig: bool) -> void:
	_berth_mooring_visible = show_rig
	if _berth_mooring_root != null and is_instance_valid(_berth_mooring_root):
		_berth_mooring_root.visible = show_rig
	var disable_col: bool = not show_rig
	for i: int in range(_berth_mooring_colliders.size()):
		var cs: CollisionShape3D = _berth_mooring_colliders[i]
		if cs != null and is_instance_valid(cs):
			cs.disabled = disable_col


func _set_sea_boarding_ladder_visible(show_lad: bool) -> void:
	_sea_ladder_visible = show_lad
	if _sea_boarding_ladder != null and is_instance_valid(_sea_boarding_ladder):
		_sea_boarding_ladder.visible = show_lad


func _update_boarding_attachments() -> void:
	var should_moor: bool = is_berthed_at_home_pier()
	if should_moor != _berth_mooring_visible:
		_set_berth_mooring_visible(should_moor)

	var show_lad: bool = false
	if not _is_controlled and not _suspended_for_interior and not should_moor:
		var pl: Node3D = _player_ref if (_player_ref != null and is_instance_valid(_player_ref)) else _cached_player
		if pl != null and is_instance_valid(pl) and pl.visible:
			if pl.has_method("is_swimming") and bool(pl.call("is_swimming")):
				var dx: float = pl.global_position.x - global_position.x
				var dz: float = pl.global_position.z - global_position.z
				if dx * dx + dz * dz <= 220.0 * 220.0:
					show_lad = true
	if show_lad != _sea_ladder_visible:
		_set_sea_boarding_ladder_visible(show_lad)


func _refine_walkable_layout() -> void:
	# Complete, gap-free 2-level exterior walk graph synced 1:1 with HQ179ModelBuilder:
	# Level 1 (Main Deck Y=5.40): Bow Gun & 48-cell VLS Foredeck <-> Port/Stbd Corridors (Port routed inward
	#   through Boat-Bay Observation Balcony, zero HQ-179-01 clip!) <-> Aft Helideck & Walkable Helicopter Hangar.
	# Level 2 (Bridge Y=12.60 & 01-Level Y=11.46): Forward 2-Flight Stairs -> Mid Landings -> Outboard Upper
	#   Flights -> Upper Stairhead Landings -> 100% Unlocked Bridge Wings <-> Hollow Glass Bridge (via 1.55m side
	#   doorways) -> 4-Step Connectors -> Twin 01-Level Observation Galleries & Aft Hangar Roof Scenic Deck ->
	#   Aft Exterior Stairs -> Helideck & Hangar Door Apron!
	_walk_zones.clear()
	_walk_zones.append({
		"id": "bow_gun_deck",
		"min_z": -59.50,
		"max_z": -39.60,
		"x_half_z_min": 1.85,
		"x_half_z_max": 5.80,
		"y_z_min": 6.18,
		"y_z_max": 5.40,
	})
	_walk_zones.append({
		"id": "vls_foredeck",
		"min_z": -40.20,
		"max_z": -17.40,
		"x_half_z_min": 5.72,
		"x_half_z_max": 7.25,
		"y_z_min": 5.40,
		"y_z_max": 5.40,
	})
	_walk_zones.append({
		"id": "vls_aft_apron",
		"min_x": -7.25,
		"max_x": 7.25,
		"min_z": -18.20,
		"max_z": -15.85,
		"floor_y": 5.40,
	})
	# Port Main Deck Corridor routed cleanly inward through Boat-Bay Observation Balcony (0% HQ-179-01 clip!)
	_walk_zones.append({
		"id": "port_corridor_fwd",
		"min_x": -7.25,
		"max_x": -5.85,
		"min_z": -16.10,
		"max_z": 11.95,
		"floor_y": 5.40,
	})
	_walk_zones.append({
		"id": "port_boat_alcove_fwd",
		"min_x": -6.50,
		"max_x": -3.25,
		"min_z": 10.70,
		"max_z": 11.95,
		"floor_y": 5.40,
	})
	_walk_zones.append({
		"id": "port_boat_balcony",
		"min_x": -4.55,
		"max_x": -3.25,
		"min_z": 10.70,
		"max_z": 21.30,
		"floor_y": 5.40,
	})
	_walk_zones.append({
		"id": "port_boat_alcove_aft",
		"min_x": -6.50,
		"max_x": -3.25,
		"min_z": 20.05,
		"max_z": 21.30,
		"floor_y": 5.40,
	})
	_walk_zones.append({
		"id": "port_corridor_aft",
		"min_z": 20.20,
		"max_z": 47.80,
		"min_x_z_min": -7.25,
		"min_x_z_max": -6.90,
		"max_x_z_min": -5.90,
		"max_x_z_max": -5.90,
		"floor_y": 5.40,
	})
	# Starboard Main Deck Corridor (with open 2.4m Pier Gangway Gate at z in [-1.20..+1.20])
	_walk_zones.append({
		"id": "stbd_corridor_fwd",
		"min_x": 5.85,
		"max_x": 7.25,
		"min_z": -16.10,
		"max_z": 21.60,
		"floor_y": 5.40,
	})
	_walk_zones.append({
		"id": "stbd_corridor_aft",
		"min_z": 21.40,
		"max_z": 47.80,
		"min_x_z_min": 5.90,
		"min_x_z_max": 5.90,
		"max_x_z_min": 7.25,
		"max_x_z_max": 6.90,
		"floor_y": 5.40,
	})
	# Aft Exterior Stair foot aprons linking Aft Stairs (|x| 5.25..6.20, z=46.80) & Aft Corridors onto Helideck
	_walk_zones.append({
		"id": "aft_stair_foot_port",
		"min_x": -6.90,
		"max_x": -5.25,
		"min_z": 46.60,
		"max_z": 48.00,
		"floor_y": 5.40,
	})
	_walk_zones.append({
		"id": "aft_stair_foot_stbd",
		"min_x": 5.25,
		"max_x": 6.90,
		"min_z": 46.60,
		"max_z": 48.00,
		"floor_y": 5.40,
	})
	# Stern Helideck (cleanly aft of hangar door jambs at z = 47.50)
	_walk_zones.append({
		"id": "aft_helideck",
		"min_z": 47.70,
		"max_z": 66.20,
		"x_half_z_min": 6.90,
		"x_half_z_max": 5.25,
		"y_z_min": 5.40,
		"y_z_max": 5.40,
	})
	# Forward Mid Landings (Y = 9.00, connecting Lower Flight |x| 5.45..6.35 to Outboard Upper Flight |x| 6.95..7.85)
	_walk_zones.append({
		"id": "mid_landing_port",
		"min_x": -7.80,
		"max_x": -5.40,
		"min_z": -12.40,
		"max_z": -10.40,
		"floor_y": 9.00,
	})
	_walk_zones.append({
		"id": "mid_landing_stbd",
		"min_x": 5.40,
		"max_x": 7.80,
		"min_z": -12.40,
		"max_z": -10.40,
		"floor_y": 9.00,
	})
	# Upper Stairhead Landings (Y = 12.60, outboard behind Bridge Wings -> 0% floor piercing!)
	_walk_zones.append({
		"id": "upper_landing_port",
		"min_x": -7.80,
		"max_x": -6.75,
		"min_z": -7.60,
		"max_z": -6.00,
		"floor_y": 12.60,
	})
	_walk_zones.append({
		"id": "upper_landing_stbd",
		"min_x": 6.75,
		"max_x": 7.80,
		"min_z": -7.60,
		"max_z": -6.00,
		"floor_y": 12.60,
	})
	# 100% Unlocked Bridge Observation Wings (Y = 12.60, full unobstructed width |x| 4.60..6.85!)
	_walk_zones.append({
		"id": "bridge_wing_port",
		"min_x": -6.85,
		"max_x": -4.60,
		"min_z": -10.72,
		"max_z": -6.00,
		"floor_y": 12.60,
	})
	_walk_zones.append({
		"id": "bridge_wing_stbd",
		"min_x": 4.60,
		"max_x": 6.85,
		"min_z": -10.72,
		"max_z": -6.00,
		"floor_y": 12.60,
	})
	# Hollow Panoramic Glass Bridge Interior (Y = 12.60; side doorways z in [-9.45..-7.90] kept 100% open!)
	_walk_zones.append({
		"id": "bridge_interior",
		"min_x": -4.62,
		"max_x": 4.62,
		"min_z": -10.75,
		"max_z": -6.65,
		"floor_y": 12.60,
	})
	# 2 Upper-Deck Observation Galleries (01-Level Y = 11.46, past pyramidal mast, funnel & Palash CIWS!)
	_walk_zones.append({
		"id": "gallery_01_port",
		"min_x": -6.62,
		"max_x": -5.15,
		"min_z": -4.50,
		"max_z": 39.20,
		"floor_y": 11.46,
	})
	_walk_zones.append({
		"id": "gallery_01_stbd",
		"min_x": 5.15,
		"max_x": 6.62,
		"min_z": -4.50,
		"max_z": 39.20,
		"floor_y": 11.46,
	})
	# Aft Hangar Roof Scenic Overlook Extensions flanking Flight Control Booth (Y = 11.46)
	# Entry throat z in [37.60..39.00] connects seamlessly to 01-Level Galleries; aft overlook z > 39.0 trimmed to |x| <= 5.02!
	_walk_zones.append({
		"id": "hangar_roof_entry_port",
		"min_x": -5.20,
		"max_x": -1.95,
		"min_z": 37.60,
		"max_z": 39.00,
		"floor_y": 11.46,
	})
	_walk_zones.append({
		"id": "hangar_roof_entry_stbd",
		"min_x": 1.95,
		"max_x": 5.20,
		"min_z": 37.60,
		"max_z": 39.00,
		"floor_y": 11.46,
	})
	_walk_zones.append({
		"id": "hangar_roof_port",
		"min_x": -5.02,
		"max_x": -1.95,
		"min_z": 39.00,
		"max_z": 46.35,
		"floor_y": 11.46,
	})
	_walk_zones.append({
		"id": "hangar_roof_stbd",
		"min_x": 1.95,
		"max_x": 5.02,
		"min_z": 39.00,
		"max_z": 46.35,
		"floor_y": 11.46,
	})

	# Continuous 2-Level Exterior Stairways (synced 1:1 with HQ179ModelBuilder):
	# 1-2: Forward Lower Flights (Y=5.40 -> 9.00, hugging superstructure -> outer corridor |x| 6.40..7.25 clear!)
	# 3-4: Forward Upper Flights (Y=9.00 -> 12.60, outboard |x| 6.95..7.80 -> 0% overlap with Bridge Wing & zero lip snag!)
	# 5-6: 4-Step Bridge Wing -> 01-Level Gallery Connectors (Y=12.60 -> 11.46, |x| 5.25..6.62 flush with gallery!)
	# 7-8: Aft Exterior Stairs along Hangar Outer Walls (Y=11.46 -> 5.40 -> outer bypass |x| 6.22..6.90 clear!)
	_stairs.clear()
	_stairs.append({"min_x": -6.35, "max_x": -5.45, "z_a": -15.60, "z_b": -12.40, "y_a":  5.40, "y_b":  9.00})
	_stairs.append({"min_x":  5.45, "max_x":  6.35, "z_a": -15.60, "z_b": -12.40, "y_a":  5.40, "y_b":  9.00})
	_stairs.append({"min_x": -7.80, "max_x": -6.95, "z_a": -10.40, "z_b":  -7.60, "y_a":  9.00, "y_b": 12.60})
	_stairs.append({"min_x":  6.95, "max_x":  7.80, "z_a": -10.40, "z_b":  -7.60, "y_a":  9.00, "y_b": 12.60})
	_stairs.append({"min_x": -6.62, "max_x": -5.25, "z_a":  -6.00, "z_b":  -4.50, "y_a": 12.60, "y_b": 11.46})
	_stairs.append({"min_x":  5.25, "max_x":  6.62, "z_a":  -6.00, "z_b":  -4.50, "y_a": 12.60, "y_b": 11.46})
	_stairs.append({"min_x": -6.20, "max_x": -5.25, "z_a":  39.00, "z_b":  46.80, "y_a": 11.46, "y_b":  5.40})
	_stairs.append({"min_x":  5.25, "max_x":  6.20, "z_a":  39.00, "z_b":  46.80, "y_a": 11.46, "y_b":  5.40})

	# Physical deck, weapon, furniture, watch-officer & bridge side-wall blockers (0% clipping!)
	_walk_blockers.clear()
	# Bow Deck: A-192M 130mm gun turret, V-breakwater & twin bow anchor capstans/winches
	_walk_blockers.append({"type": "circle", "x": 0.0, "z": -48.50, "r": 2.65, "min_y": 4.2, "max_y": 8.0})
	_walk_blockers.append({"type": "rect", "min_x": -4.25, "max_x": 4.25, "min_z": -41.60, "max_z": -40.00, "min_y": 4.2, "max_y": 8.0})
	_walk_blockers.append({"type": "circle", "x": -1.45, "z": -57.80, "r": 0.56, "min_y": 4.8, "max_y": 8.4})
	_walk_blockers.append({"type": "circle", "x":  1.45, "z": -57.80, "r": 0.56, "min_y": 4.8, "max_y": 8.4})
	# Glass Bridge Interior: helm console, 2 watch officers, aft chart desks, chairs, wing consoles & glass side walls
	_walk_blockers.append({"type": "rect", "min_x": -3.50, "max_x":  3.50, "min_z": -11.80, "max_z": -10.68, "min_y": 11.5, "max_y": 15.0})
	_walk_blockers.append({"type": "circle", "x": 0.0, "z": -10.36, "r": 0.44, "min_y": 11.5, "max_y": 15.0})
	_walk_blockers.append({"type": "circle", "x": 2.68, "z": -10.42, "r": 0.44, "min_y": 11.5, "max_y": 15.0})
	_walk_blockers.append({"type": "rect", "min_x": -3.48, "max_x": -0.96, "min_z": -7.30, "max_z": -6.30, "min_y": 11.5, "max_y": 15.0})
	_walk_blockers.append({"type": "rect", "min_x":  0.96, "max_x":  3.48, "min_z": -7.30, "max_z": -6.30, "min_y": 11.5, "max_y": 15.0})
	_walk_blockers.append({"type": "circle", "x": -1.95, "z": -9.55, "r": 0.42, "min_y": 11.5, "max_y": 15.0})
	_walk_blockers.append({"type": "circle", "x":  1.95, "z": -9.55, "r": 0.42, "min_y": 11.5, "max_y": 15.0})
	_walk_blockers.append({"type": "rect", "min_x": -4.65, "max_x": -3.35, "min_z": -11.40, "max_z": -9.35, "min_y": 11.5, "max_y": 15.0})
	_walk_blockers.append({"type": "rect", "min_x":  3.35, "max_x":  4.65, "min_z": -11.40, "max_z": -9.35, "min_y": 11.5, "max_y": 15.0})
	# Hollow Bridge side glass/coaming walls leaving 1.55m side doorways (z in [-9.45..-7.90]) 100% unobstructed!
	_walk_blockers.append({"type": "rect", "min_x": -4.90, "max_x": -4.55, "min_z": -11.00, "max_z": -9.45, "min_y": 11.5, "max_y": 15.0})
	_walk_blockers.append({"type": "rect", "min_x": -4.90, "max_x": -4.55, "min_z":  -7.90, "max_z": -6.00, "min_y": 11.5, "max_y": 15.0})
	_walk_blockers.append({"type": "rect", "min_x":  4.55, "max_x":  4.90, "min_z": -11.00, "max_z": -9.45, "min_y": 11.5, "max_y": 15.0})
	_walk_blockers.append({"type": "rect", "min_x":  4.55, "max_x":  4.90, "min_z":  -7.90, "max_z": -6.00, "min_y": 11.5, "max_y": 15.0})
	# Bridge Wing Pelorus compass & pedestal naval binoculars
	_walk_blockers.append({"type": "circle", "x": -5.75, "z": -10.22, "r": 0.34, "min_y": 11.5, "max_y": 15.0})
	_walk_blockers.append({"type": "circle", "x":  5.75, "z": -10.22, "r": 0.34, "min_y": 11.5, "max_y": 15.0})
	_walk_blockers.append({"type": "circle", "x": -6.45, "z": -10.22, "r": 0.30, "min_y": 11.5, "max_y": 15.0})
	_walk_blockers.append({"type": "circle", "x":  6.45, "z": -10.22, "r": 0.30, "min_y": 11.5, "max_y": 15.0})
	# 01-Level Twin Palash CIWS mounts (leaves |x| 5.60..6.62 walkway 100% clear past both CIWS!)
	_walk_blockers.append({"type": "rect", "min_x": -5.58, "max_x": -3.30, "min_z": 34.40, "max_z": 37.20, "min_y": 10.5, "max_y": 14.5})
	_walk_blockers.append({"type": "rect", "min_x":  3.30, "max_x":  5.58, "min_z": 34.40, "max_z": 37.20, "min_y": 10.5, "max_y": 14.5})
	# Deck-level under-stair blockers preventing ducking beneath forward/aft staircases (outer corridors & stair climbs stay 100% open!)
	_walk_blockers.append({"type": "rect", "min_x": -6.38, "max_x": -5.40, "min_z": -15.20, "max_z": -12.40, "min_y": 4.5, "max_y": 6.4, "deck_only": true})
	_walk_blockers.append({"type": "rect", "min_x":  5.40, "max_x":  6.38, "min_z": -15.20, "max_z": -12.40, "min_y": 4.5, "max_y": 6.4, "deck_only": true})
	_walk_blockers.append({"type": "rect", "min_x": -6.22, "max_x": -5.20, "min_z":  39.00, "max_z":  46.40, "min_y": 4.5, "max_y": 6.4, "deck_only": true})
	_walk_blockers.append({"type": "rect", "min_x":  5.20, "max_x":  6.22, "min_z":  39.00, "max_z":  46.40, "min_y": 4.5, "max_y": 6.4, "deck_only": true})
	# Thin lateral railing blockers preventing Bridge Wing & Hangar Roof side clip-through (leaves 1cm clear of stairs_upper |x|=6.95!)
	_walk_blockers.append({"type": "rect", "min_x": -6.94, "max_x": -6.86, "min_z": -10.80, "max_z": -7.62, "min_y": 11.5, "max_y": 14.5})
	_walk_blockers.append({"type": "rect", "min_x":  6.86, "max_x":  6.94, "min_z": -10.80, "max_z": -7.62, "min_y": 11.5, "max_y": 14.5})
	_walk_blockers.append({"type": "rect", "min_x": -5.22, "max_x": -5.04, "min_z":  39.05, "max_z": 46.55, "min_y": 10.5, "max_y": 13.5})
	_walk_blockers.append({"type": "rect", "min_x":  5.04, "max_x":  5.22, "min_z":  39.05, "max_z": 46.55, "min_y": 10.5, "max_y": 13.5})

	# Standardized interact points (Bridge, Deck & Forward Hangar Interior Hatches + Manual Hangar Door!)
	_interact_points["walk_spawn"] = GANGWAY_SPAWN_LOCAL
	_interact_points["helm"] = Vector3(0.0, 12.60, -10.15)
	_interact_points["interior_hatch_bridge"] = BRIDGE_HATCH_INTERACT_LOCAL
	_interact_points["interior_hatch_deck"] = DECK_HATCH_INTERACT_LOCAL
	_interact_points["interior_hatch_hangar"] = HANGAR_INTERIOR_HATCH_LOCAL
	_interact_points["interior_hatch"] = DECK_HATCH_INTERACT_LOCAL
	_interact_points["bow_gun"] = Vector3(0.0, 5.40, -43.20)
	_interact_points["vls_deck"] = Vector3(0.0, 5.40, -27.20)
	_interact_points["boat_bay"] = Vector3(-3.95, 5.40, 16.00)
	_interact_points["helideck_ops"] = Vector3(-3.45, 5.40, 53.50)
	_interact_points["hangar_door_out_port"] = HANGAR_INTERACT_OUT_PORT
	_interact_points["hangar_door_out_stbd"] = HANGAR_INTERACT_OUT_STBD
	_interact_points["hangar_door_in_port"] = HANGAR_INTERACT_IN_PORT
	_interact_points["hangar_door_in_stbd"] = HANGAR_INTERACT_IN_STBD
	_interact_points["gangway_deck"] = GANGWAY_SPAWN_LOCAL

	# Pre-built zero-alloc interact table scanned during DECK_WALK (strictly non-overlapping!)
	# Note: the 3 exterior watertight portals (portal_bridge, portal_deck, portal_hangar) and all 15 interior
	# compartment stations are appended directly from HQ179SeamlessInterior.get_interior_interactables().
	_interact_list.clear()
	_interact_list.append({
		"id": "helm",
		"pos": Vector3(0.0, 12.60, -10.15),
		"rad": 1.75,
		"y_tol": 1.60,
		"prompt": "[E] Cầm Lái Kỳ Hạm HQ-179",
	})
	_interact_list.append({
		"id": "hangar_door_toggle",
		"pos": HANGAR_INTERACT_OUT_PORT,
		"rad": 1.75,
		"y_tol": 1.60,
		"prompt": HANGAR_DOOR_OPEN_PROMPT,
	})
	_interact_list.append({
		"id": "hangar_door_toggle",
		"pos": HANGAR_INTERACT_OUT_STBD,
		"rad": 1.75,
		"y_tol": 1.60,
		"prompt": HANGAR_DOOR_OPEN_PROMPT,
	})
	_interact_list.append({
		"id": "hangar_door_toggle",
		"pos": HANGAR_INTERACT_IN_PORT,
		"rad": 1.75,
		"y_tol": 1.60,
		"prompt": HANGAR_DOOR_OPEN_PROMPT,
		"inside_hangar_only": true,
	})
	_interact_list.append({
		"id": "hangar_door_toggle",
		"pos": HANGAR_INTERACT_IN_STBD,
		"rad": 1.75,
		"y_tol": 1.60,
		"prompt": HANGAR_DOOR_OPEN_PROMPT,
		"inside_hangar_only": true,
	})
	_interact_list.append({
		"id": "bow_gun",
		"pos": Vector3(0.0, 5.40, -43.20),
		"rad": 3.50,
		"y_tol": 1.80,
		"prompt": "[E] Bắn Thử Pháo Hạm A-192M 130mm",
	})
	_interact_list.append({
		"id": "vls_deck",
		"pos": Vector3(0.0, 5.40, -27.20),
		"rad": 4.00,
		"y_tol": 1.80,
		"prompt": "[E] Khai Hỏa Tên Lửa UKSK VLS",
	})
	_interact_list.append({
		"id": "boat_bay",
		"pos": Vector3(-3.95, 5.40, 16.00),
		"rad": 3.20,
		"y_tol": 1.80,
		"prompt": "[E] Hạ / Thu Hồi Xuồng Cao Tốc HQ-179-01",
	})
	_interact_list.append({
		"id": "helideck_ops",
		"pos": Vector3(-3.45, 5.40, 53.50),
		"rad": 3.20,
		"y_tol": 1.80,
		"prompt": "[E] Điều Động Trực Thăng Săn Ngầm Ka-27PL",
	})
	_interact_list.append({
		"id": "gangway_deck",
		"pos": GANGWAY_SPAWN_LOCAL,
		"rad": 2.20,
		"y_tol": 1.80,
		"prompt": "[E] Rời Kỳ Hạm HQ-179",
	})
	_walk_local_pos = GANGWAY_SPAWN_LOCAL


func _build_bridge_crew_and_details() -> void:
	if _hull_root == null:
		return

	# 1. Emissive Bridge Radar / Poliment AESA / ECDIS Display Panel (1 DC, 0 dynamic lights, cast_shadow = OFF!)
	var ecdis_mi := MeshInstance3D.new()
	ecdis_mi.name = "BridgeECDISPanels"
	ecdis_mi.mesh = _get_or_build_bridge_ecdis_mesh()
	ecdis_mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	ecdis_mi.visibility_range_end = 56.0
	var ecdis_mat := ShaderMaterial.new()
	ecdis_mat.shader = _get_or_build_bridge_ecdis_shader()
	ecdis_mat.set_shader_parameter("u_tex", _get_or_build_bridge_ecdis_texture())
	ecdis_mi.material_override = ecdis_mat
	_hull_root.add_child(ecdis_mi)
	_bridge_ecdis_mi = ecdis_mi
	_bridge_ecdis_mat = ecdis_mat

	# 2. 2 Living Bridge Watch Officers (HumanoidRigHelper, cast_shadow = OFF, 0 dynamic lights!)
	# - Helm Petty Officer standing behind HelmWheel (hidden ONLY in BRIDGE_FPP so camera isn't blocked)
	# - Officer of the Watch (OOD) standing beside Starboard Radar/ECDIS console
	_bridge_watch_group = Node3D.new()
	_bridge_watch_group.name = "BridgeWatchOfficers"
	_hull_root.add_child(_bridge_watch_group)
	_bridge_watch_rigs.clear()

	var officer_specs: Array[Dictionary] = [
		{
			"role": "helmsman",
			"pos": Vector3(0.0, 12.66, -10.36),
			"yaw": 0.0,
			"phase": 0.0,
			"appearance": {
				"skin_tone": "tanned",
				"shirt": Color(0.92, 0.95, 0.98),
				"trousers": Color(0.11, 0.16, 0.28),
				"accent": Color(0.90, 0.74, 0.22),
				"short_sleeves": true,
				"uniform_style": "sailor_stripe",
				"hat": "field_cap",
				"hat_color": Color(0.12, 0.22, 0.42),
			},
		},
		{
			"role": "ood",
			"pos": Vector3(2.68, 12.66, -10.42),
			"yaw": 0.14,
			"phase": 1.9,
			"appearance": {
				"skin_tone": "medium",
				"shirt": Color(0.95, 0.96, 0.98),
				"trousers": Color(0.93, 0.94, 0.96),
				"accent": Color(0.94, 0.78, 0.22),
				"short_sleeves": true,
				"uniform_style": "ceremonial_white",
				"hat": "peaked_cap",
				"hat_color": Color(0.96, 0.97, 0.98),
			},
		},
	]

	for sp: Dictionary in officer_specs:
		var role_id: String = String(sp["role"])
		var holder := Node3D.new()
		holder.name = "BridgeOfficer_%s" % role_id
		holder.position = sp["pos"] as Vector3
		holder.rotation.y = float(sp["yaw"])
		_bridge_watch_group.add_child(holder)

		var rig: Dictionary = HumanoidRigHelper.build_character_rig(holder, false, "male_adult")
		if not rig.is_empty():
			rig["is_military"] = true
			HumanoidRigHelper.apply_appearance(rig, sp["appearance"] as Dictionary)
			HumanoidRigHelper.apply_pose(rig, "idle", float(sp["phase"]), 0.0, 1.0, 0.0, 0.0, 0.0, 0.0, 0.46, 0.016)
			# Cull bridge officers aggressively outside bridge (<= 22m) so exterior close-up HQ-179 stays <= 32 DC!
			_set_subtree_visibility_range(holder, 22.0)
			_bridge_watch_rigs.append({
				"role": role_id,
				"node": holder,
				"rig": rig,
				"phase": float(sp["phase"]),
			})
			if role_id == "helmsman":
				_bridge_helmsman_node = holder

	_update_bridge_watch_visibility()


func _set_subtree_visibility_range(node: Node, max_dist: float) -> void:
	if node is GeometryInstance3D:
		var gi := node as GeometryInstance3D
		gi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		gi.visibility_range_end = max_dist
		gi.visibility_range_fade_mode = GeometryInstance3D.VISIBILITY_RANGE_FADE_DISABLED
	for child: Node in node.get_children():
		_set_subtree_visibility_range(child, max_dist)


func _is_camera_near_bridge() -> bool:
	if _is_controlled and not _suspended_for_interior and not _drone_remote_paused:
		if _cam_mode == CamMode.BRIDGE_FPP or (_binoculars_active and _cam_mode != CamMode.DECK_WALK):
			return true
		if _cam_mode == CamMode.DECK_WALK:
			return _walk_local_pos.y >= 10.0 and _walk_local_pos.z >= -16.0 and _walk_local_pos.z <= -2.0
		return false
	if _hull_root == null or not is_instance_valid(_hull_root):
		return false
	var vp: Viewport = get_viewport()
	var cur_cam: Camera3D = vp.get_camera_3d() if vp != null else null
	if cur_cam != null and is_instance_valid(cur_cam):
		var bridge_w: Vector3 = _hull_root.to_global(Vector3(0.0, 13.6, -9.5))
		return cur_cam.global_position.distance_squared_to(bridge_w) <= 17.5 * 17.5
	return false


func _update_bridge_watch_visibility() -> void:
	if _bridge_watch_group != null and is_instance_valid(_bridge_watch_group):
		_bridge_watch_group.visible = _is_camera_near_bridge()
	if _bridge_helmsman_node != null and is_instance_valid(_bridge_helmsman_node):
		# Hide Helmsman ONLY while Commander sits in BRIDGE_FPP (or bridge binoculars) behind the exact wheel!
		var in_bridge_cam: bool = (_cam_mode == CamMode.BRIDGE_FPP) or (_binoculars_active and _cam_mode != CamMode.DECK_WALK)
		_bridge_helmsman_node.visible = not (_is_controlled and not _suspended_for_interior and not _drone_remote_paused and in_bridge_cam)


func _update_bridge_watch_officers(dt: float) -> void:
	if _bridge_watch_rigs.is_empty() or _bridge_watch_group == null:
		return
	_bridge_watch_vis_accum += dt
	if _bridge_watch_vis_accum >= 0.12:
		_bridge_watch_vis_accum = 0.0
		_bridge_watch_group.visible = _is_camera_near_bridge()
	if not _bridge_watch_group.visible:
		return

	_bridge_watch_anim_t += dt
	_bridge_watch_accum += dt
	if _bridge_watch_accum < 0.055:
		return
	var step_dt: float = _bridge_watch_accum
	_bridge_watch_accum = 0.0

	var rud: float = _hydro.get_rudder_norm() if _hydro != null else _rudder_cmd
	var blend: float = 0.24
	for i: int in range(_bridge_watch_rigs.size()):
		var entry: Dictionary = _bridge_watch_rigs[i]
		var holder: Node3D = entry["node"] as Node3D
		if holder == null or not is_instance_valid(holder) or not holder.visible:
			continue
		var rig: Dictionary = entry["rig"] as Dictionary
		var role_id: String = String(entry["role"])
		var t_off: float = _bridge_watch_anim_t + float(entry["phase"])
		if role_id == "helmsman":
			HumanoidRigHelper.apply_pose(rig, "idle", t_off, 1.0, blend, 0.0, rud * 0.42, -0.04, rud * 0.65, 0.46, step_dt)
			# Standing helm-wheel grip overlay (zero heap allocs!)
			var skel: Skeleton3D = rig["skeleton"] as Skeleton3D
			var bone_ids: PackedInt32Array = rig["bone_ids"] as PackedInt32Array
			var rest_rots: Array[Quaternion] = rig["rest_rots"] as Array[Quaternion]
			var st_c: float = clampf(rud * 0.50, -0.45, 0.45)
			_blend_watch_bone(skel, bone_ids, rest_rots, HumanoidRigHelper.BoneSlot.UPPER_ARM_L, Vector3(0.76 - st_c * 0.22, 0.0, 0.12), 0.42)
			_blend_watch_bone(skel, bone_ids, rest_rots, HumanoidRigHelper.BoneSlot.FOREARM_L, Vector3(0.68, 0.0, -0.18), 0.42)
			_blend_watch_bone(skel, bone_ids, rest_rots, HumanoidRigHelper.BoneSlot.UPPER_ARM_R, Vector3(0.76 + st_c * 0.22, 0.0, -0.12), 0.42)
			_blend_watch_bone(skel, bone_ids, rest_rots, HumanoidRigHelper.BoneSlot.FOREARM_R, Vector3(0.68, 0.0, 0.18), 0.42)
		else:
			# Officer of the Watch: alternating radar console inspection & horizon sea lookout
			var cyc: float = fmod(t_off, 18.0)
			if cyc > 13.5:
				var look_y: float = sin(t_off * 0.55) * 0.48
				HumanoidRigHelper.apply_pose(rig, "watch_sky", t_off, 1.0, blend, 0.0, look_y, 0.04, 0.0, 0.46, step_dt)
			else:
				var scan_y: float = sin(t_off * 0.46) * 0.52
				var scan_p: float = -0.12 + sin(t_off * 0.72) * 0.09
				HumanoidRigHelper.apply_pose(rig, "idle", t_off, 1.0, blend, 0.0, scan_y, scan_p, 0.0, 0.46, step_dt)


static func _blend_watch_bone(
	skel: Skeleton3D,
	bone_ids: PackedInt32Array,
	rest_rots: Array[Quaternion],
	slot: int,
	euler: Vector3,
	alpha: float
) -> void:
	if skel == null or slot < 0 or slot >= bone_ids.size():
		return
	var b_idx: int = bone_ids[slot]
	if b_idx < 0:
		return
	var target_q: Quaternion = rest_rots[slot] * Quaternion.from_euler(euler)
	var cur_q: Quaternion = skel.get_bone_pose_rotation(b_idx)
	skel.set_bone_pose_rotation(b_idx, cur_q.slerp(target_q, alpha))


static func _get_or_build_bridge_ecdis_texture() -> ImageTexture:
	if _cached_bridge_ecdis_tex != null:
		return _cached_bridge_ecdis_tex

	# 512x256 RGBA8 static texture (~0.66 MB VRAM): Left = 5P-20K Poliment AESA PPI, Right = ECDIS Sea Chart
	const W: int = 512
	const H: int = 256
	var img := Image.create(W, H, false, Image.FORMAT_RGBA8)
	img.fill(Color(0.02, 0.06, 0.09, 1.0))

	var c_bg_l := Color(0.02, 0.08, 0.09, 1.0)
	var c_bg_r := Color(0.03, 0.08, 0.14, 1.0)
	var c_ring := Color(0.10, 0.46, 0.38, 1.0)
	var c_grid := Color(0.08, 0.24, 0.34, 1.0)
	var c_cyan := Color(0.28, 0.92, 0.96, 1.0)
	var c_green := Color(0.26, 0.95, 0.56, 1.0)
	var c_amber := Color(0.98, 0.78, 0.22, 1.0)
	var c_land := Color(0.24, 0.52, 0.32, 1.0)
	var c_frame := Color(0.14, 0.38, 0.48, 1.0)

	_px_fill_rect(img, 0, 0, 255, 255, c_bg_l)
	_px_fill_rect(img, 256, 0, 511, 255, c_bg_r)

	# Outer borders & header bars
	_px_fill_rect(img, 4, 4, 251, 22, Color(0.04, 0.20, 0.22, 1.0))
	_px_fill_rect(img, 260, 4, 507, 22, Color(0.06, 0.18, 0.32, 1.0))
	_px_line(img, 4, 24, 251, 24, c_frame)
	_px_line(img, 260, 24, 507, 24, c_frame)

	# LEFT HALF (x 0..255): Poliment AESA Radar PPI Scope centered at (128, 138)
	var cx: int = 128
	var cy: int = 138
	_px_circle_ring(img, cx, cy, 98, c_cyan)
	_px_circle_ring(img, cx, cy, 74, c_ring)
	_px_circle_ring(img, cx, cy, 50, c_ring)
	_px_circle_ring(img, cx, cy, 26, c_ring)
	_px_line(img, cx - 100, cy, cx + 100, cy, c_ring)
	_px_line(img, cx, cy - 100, cx, cy + 100, c_ring)
	_px_line(img, cx - 70, cy - 70, cx + 70, cy + 70, Color(0.06, 0.28, 0.24, 1.0))
	_px_line(img, cx - 70, cy + 70, cx + 70, cy - 70, Color(0.06, 0.28, 0.24, 1.0))
	# Ownship & radar track blips
	_px_disc(img, cx, cy, 4, c_cyan)
	_px_disc(img, cx - 34, cy - 28, 4, c_green)
	_px_disc(img, cx + 48, cy - 42, 4, c_amber)
	_px_disc(img, cx + 22, cy + 54, 3, c_green)
	_px_disc(img, cx - 58, cy + 18, 3, c_amber)
	# Status bars at top-left
	_px_fill_rect(img, 12, 9, 86, 17, c_green)
	_px_fill_rect(img, 174, 9, 244, 17, c_cyan)

	# RIGHT HALF (x 256..511): Truong Sa ECDIS Electronic Chart + CODAG Propulsion Telemetry
	for gx: int in range(272, 504, 28):
		_px_line(img, gx, 28, gx, 212, c_grid)
	for gy: int in range(36, 212, 28):
		_px_line(img, 262, gy, 506, gy, c_grid)
	# Truong Sa main island + offshore islands contour patches
	_px_disc(img, 368, 124, 18, c_land)
	_px_circle_ring(img, 368, 124, 26, c_cyan)
	_px_disc(img, 326, 62, 8, c_land)
	_px_disc(img, 434, 148, 8, c_land)
	_px_disc(img, 302, 134, 7, c_land)
	_px_disc(img, 456, 72, 10, c_land)
	_px_disc(img, 472, 182, 7, c_land)
	# Route vector & flagship HQ-179 marker
	_px_line(img, 396, 132, 444, 168, c_amber)
	_px_line(img, 444, 168, 466, 98, c_amber)
	_px_disc(img, 396, 132, 5, c_cyan)
	# Bottom CODAG & VLS readiness bar strip
	_px_fill_rect(img, 264, 218, 504, 248, Color(0.04, 0.11, 0.18, 1.0))
	_px_fill_rect(img, 272, 224, 344, 242, c_green)
	_px_fill_rect(img, 354, 224, 424, 242, c_cyan)
	_px_fill_rect(img, 434, 224, 496, 242, c_amber)
	_px_fill_rect(img, 268, 9, 366, 17, c_cyan)
	_px_fill_rect(img, 428, 9, 500, 17, c_amber)

	img.generate_mipmaps()
	_cached_bridge_ecdis_tex = ImageTexture.create_from_image(img)
	return _cached_bridge_ecdis_tex


static func _get_or_build_bridge_ecdis_shader() -> Shader:
	if _cached_bridge_ecdis_shader != null:
		return _cached_bridge_ecdis_shader
	var sh := Shader.new()
	sh.code = """
shader_type spatial;
render_mode unshaded, cull_back;
uniform sampler2D u_tex : source_color, filter_linear_mipmap;
void fragment() {
	vec3 col = texture(u_tex, UV).rgb;
	// Subtle live rotating Poliment AESA radar sweep on left texture half (UV.x < 0.5)
	if (UV.x < 0.5) {
		vec2 p = vec2((UV.x - 0.25) * 2.0, (UV.y - 0.539));
		float r = length(p);
		if (r < 0.39) {
			float ang = atan(p.y, p.x);
			float sweep = mod(TIME * 1.45, 6.2831853) - 3.1415926;
			float diff = mod(sweep - ang + 6.2831853, 6.2831853);
			float trail = exp(-diff * 3.8) * smoothstep(0.39, 0.04, r);
			col += vec3(0.08, 0.52, 0.42) * trail * 0.95;
		}
	} else {
		float scan = 0.95 + 0.05 * sin(UV.y * 120.0 + TIME * 3.0);
		col *= scan;
	}
	ALBEDO = col * 1.15;
}
"""
	_cached_bridge_ecdis_shader = sh
	return sh


static func _get_or_build_bridge_ecdis_mesh() -> ArrayMesh:
	if _cached_bridge_ecdis_mesh != null:
		return _cached_bridge_ecdis_mesh

	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)

	# 1. Starboard Forward Console MFD (Poliment AESA Radar PPI right in front of OOD!)
	_add_uv_quad(
		st,
		Vector3(1.18, 13.60, -11.24),
		Vector3(1.18, 13.98, -11.50),
		Vector3(3.32, 13.98, -11.50),
		Vector3(3.32, 13.60, -11.24),
		Vector2(0.01, 0.99), Vector2(0.01, 0.01), Vector2(0.49, 0.01), Vector2(0.49, 0.99)
	)
	# 2. Port Forward Console MFD (Truong Sa ECDIS & CODAG Propulsion Status)
	_add_uv_quad(
		st,
		Vector3(-3.32, 13.60, -11.24),
		Vector3(-3.32, 13.98, -11.50),
		Vector3(-1.18, 13.98, -11.50),
		Vector3(-1.18, 13.60, -11.24),
		Vector2(0.51, 0.99), Vector2(0.51, 0.01), Vector2(0.99, 0.01), Vector2(0.99, 0.99)
	)
	# 3. Aft Bulkhead Starboard Wide ECDIS Tactical Monitor (facing forward -Z)
	_add_uv_quad(
		st,
		Vector3(3.26, 13.76, -6.31),
		Vector3(3.26, 14.74, -6.31),
		Vector3(1.14, 14.74, -6.31),
		Vector3(1.14, 13.76, -6.31),
		Vector2(0.51, 0.99), Vector2(0.51, 0.01), Vector2(0.99, 0.01), Vector2(0.99, 0.99)
	)
	# 4. Aft Bulkhead Port Poliment AESA Radar Wall Display (facing forward -Z)
	_add_uv_quad(
		st,
		Vector3(-1.14, 13.76, -6.31),
		Vector3(-1.14, 14.74, -6.31),
		Vector3(-3.26, 14.74, -6.31),
		Vector3(-3.26, 13.76, -6.31),
		Vector2(0.01, 0.99), Vector2(0.01, 0.01), Vector2(0.49, 0.01), Vector2(0.49, 0.99)
	)

	var m: ArrayMesh = st.commit()
	_cached_bridge_ecdis_mesh = m
	return m


static func _add_uv_quad(
	st: SurfaceTool,
	p0: Vector3,
	p1: Vector3,
	p2: Vector3,
	p3: Vector3,
	uv0: Vector2,
	uv1: Vector2,
	uv2: Vector2,
	uv3: Vector2
) -> void:
	var n: Vector3 = (p2 - p0).cross(p1 - p0).normalized()
	if n.length_squared() < 0.0001:
		n = Vector3.UP
	st.set_normal(n); st.set_uv(uv0); st.add_vertex(p0)
	st.set_normal(n); st.set_uv(uv1); st.add_vertex(p1)
	st.set_normal(n); st.set_uv(uv2); st.add_vertex(p2)
	st.set_normal(n); st.set_uv(uv0); st.add_vertex(p0)
	st.set_normal(n); st.set_uv(uv2); st.add_vertex(p2)
	st.set_normal(n); st.set_uv(uv3); st.add_vertex(p3)


static func _px_fill_rect(img: Image, x0: int, y0: int, x1: int, y1: int, col: Color) -> void:
	var w: int = img.get_width()
	var h: int = img.get_height()
	var ix0: int = clampi(mini(x0, x1), 0, w - 1)
	var ix1: int = clampi(maxi(x0, x1), 0, w - 1)
	var iy0: int = clampi(mini(y0, y1), 0, h - 1)
	var iy1: int = clampi(maxi(y0, y1), 0, h - 1)
	for y: int in range(iy0, iy1 + 1):
		for x: int in range(ix0, ix1 + 1):
			img.set_pixel(x, y, col)


static func _px_line(img: Image, x0: int, y0: int, x1: int, y1: int, col: Color) -> void:
	var w: int = img.get_width()
	var h: int = img.get_height()
	var steps: int = maxi(absi(x1 - x0), absi(y1 - y0))
	if steps <= 0:
		if x0 >= 0 and x0 < w and y0 >= 0 and y0 < h:
			img.set_pixel(x0, y0, col)
		return
	for i: int in range(steps + 1):
		var u: float = float(i) / float(steps)
		var px: int = int(roundf(lerpf(float(x0), float(x1), u)))
		var py: int = int(roundf(lerpf(float(y0), float(y1), u)))
		if px >= 0 and px < w and py >= 0 and py < h:
			img.set_pixel(px, py, col)


static func _px_circle_ring(img: Image, cx: int, cy: int, r: int, col: Color) -> void:
	var w: int = img.get_width()
	var h: int = img.get_height()
	var segs: int = maxi(32, r * 6)
	for i: int in range(segs):
		var a: float = float(i) * TAU / float(segs)
		var px: int = cx + int(roundf(cos(a) * float(r)))
		var py: int = cy + int(roundf(sin(a) * float(r)))
		if px >= 0 and px < w and py >= 0 and py < h:
			img.set_pixel(px, py, col)


static func _px_disc(img: Image, cx: int, cy: int, r: int, col: Color) -> void:
	var w: int = img.get_width()
	var h: int = img.get_height()
	var r2: int = r * r
	for dy: int in range(-r, r + 1):
		for dx: int in range(-r, r + 1):
			if dx * dx + dy * dy <= r2:
				var px: int = cx + dx
				var py: int = cy + dy
				if px >= 0 and px < w and py >= 0 and py < h:
					img.set_pixel(px, py, col)


func _build_wake_and_spray() -> void:
	# 1. CurvedWakeTrail (1 DC, cast_shadow = OFF)
	var wake: Node3D = CurvedWakeScript.new()
	wake.name = "HQ179CurvedWake"
	if wake.has_method("configure"):
		wake.call("configure", 7.8, 19.5, 3.6, 16.0)
	if wake.has_method("set_visibility_range"):
		wake.call("set_visibility_range", 680.0)
	add_child(wake)
	_wake_trail = wake

	# 2. Lit 2-Tier Swirling SternPropWashBoil (1 DC, 4-channel ocean_foam.png, deflects with rudder!)
	var boil_st := SurfaceTool.new()
	boil_st.begin(Mesh.PRIMITIVE_TRIANGLES)
	const SEGS: int = 12
	var z_len: float = 38.0
	var hw0: float = 4.6
	var hw1: float = 11.4
	for i: int in range(SEGS):
		var u0: float = float(i) / float(SEGS)
		var u1: float = float(i + 1) / float(SEGS)
		var z0: float = u0 * z_len
		var z1: float = u1 * z_len
		var w0: float = lerpf(hw0, hw1, u0)
		var w1: float = lerpf(hw0, hw1, u1)
		var p00 := Vector3(-w0, 0.14, z0)
		var p10 := Vector3(w0, 0.14, z0)
		var p01 := Vector3(-w1, 0.14, z1)
		var p11 := Vector3(w1, 0.14, z1)
		boil_st.set_uv(Vector2(0.0, u0)); boil_st.set_normal(Vector3.UP); boil_st.add_vertex(p00)
		boil_st.set_uv(Vector2(1.0, u0)); boil_st.set_normal(Vector3.UP); boil_st.add_vertex(p10)
		boil_st.set_uv(Vector2(1.0, u1)); boil_st.set_normal(Vector3.UP); boil_st.add_vertex(p11)
		boil_st.set_uv(Vector2(0.0, u0)); boil_st.set_normal(Vector3.UP); boil_st.add_vertex(p00)
		boil_st.set_uv(Vector2(1.0, u1)); boil_st.set_normal(Vector3.UP); boil_st.add_vertex(p11)
		boil_st.set_uv(Vector2(0.0, u1)); boil_st.set_normal(Vector3.UP); boil_st.add_vertex(p01)
	_boil_mesh = boil_st.commit()
	_boil_shader = Shader.new()
	_boil_shader.code = """
shader_type spatial;
render_mode unshaded, blend_mix, depth_draw_never, cull_disabled;

uniform sampler2D u_foam_tex : filter_linear_mipmap_anisotropic, repeat_enable;
uniform float u_power : hint_range(0.0, 1.0) = 0.0;
uniform float u_rudder : hint_range(-1.0, 1.0) = 0.0;
uniform float u_scroll = 0.0;
uniform float u_flow_dir = 1.0;
uniform float u_day_factor : hint_range(0.0, 1.0) = 0.85;
uniform vec3 u_sun_color : source_color = vec3(1.0, 0.92, 0.78);
uniform float u_storm_factor : hint_range(0.0, 1.0) = 0.0;

void vertex() {
	float v = UV.y;
	VERTEX.x += u_rudder * (v * v) * 8.5;
}

void fragment() {
	float u = UV.x;
	float v = UV.y;
	float cx = u - 0.5;
	float edge = abs(cx) * 2.0;

	// Twin counter-rotating 5-blade screw aerated vortex streams merging aft
	float core_sep = mix(0.21, 0.09, v);
	float inv_w = 1.0 / mix(0.15, 0.34, v);
	float d_l = (cx + core_sep) * inv_w;
	float d_r = (cx - core_sep) * inv_w;
	float twin_jets = clamp(exp(-(d_l * d_l)) + exp(-(d_r * d_r)), 0.0, 1.25);

	// 2 counter-swirling 4-channel ocean_foam.png samples (R=thick, G=lace, B=subsurface cloud, A=height)
	float swirl = sin(v * 13.0 - u_scroll * 4.2 + cx * 7.5) * 0.065 * (0.25 + v);
	vec2 uv1 = vec2((u + swirl) * 2.15, v * 3.10 - u_scroll * u_flow_dir * 0.78);
	vec2 uv2 = vec2((u - swirl * 1.25) * 3.60 + 0.31, v * 5.20 - u_scroll * u_flow_dir * 1.26);
	vec4 f1 = texture(u_foam_tex, uv1);
	vec4 f2 = texture(u_foam_tex, uv2);

	float foam_thick = f1.r * 0.60 + f2.r * 0.40;
	float foam_lace = f1.g * 0.58 + f2.g * 0.42;
	float foam_sub = f1.b * 0.62 + f2.b * 0.38;
	float foam_h = f1.a * 0.60 + f2.a * 0.40;

	float side_fade = smoothstep(1.0, 0.24, edge);
	float head_fade = smoothstep(0.0, 0.09, v);
	float tail_fade = smoothstep(1.0, 0.14, v);
	float env = side_fade * head_fade * tail_fade * u_power;

	// Tier 1: Subsurface aerated turquoise bubble cloud (.b)
	float sub_mask = clamp((0.36 + 0.64 * foam_sub) * (0.48 + 0.62 * twin_jets) * (1.0 - v * 0.28), 0.0, 1.0);

	// Tier 2: Churning creamy white foam (.r core + .g organic lace erosion)
	float churn_env = clamp(u_power * (0.58 + 0.52 * twin_jets) * (1.0 - v * 0.52), 0.0, 1.0);
	float erode_t = mix(0.74, 0.16, churn_env);
	float lace_mask = smoothstep(erode_t, erode_t + 0.16, foam_lace) * smoothstep(0.06, 0.24, churn_env);
	float thick_mask = smoothstep(0.24, 0.74, foam_thick + twin_jets * 0.16 - v * 0.24) * (1.0 - v * 0.45);
	float white_mask = clamp(max(thick_mask * 0.92, lace_mask * 0.80), 0.0, 1.0);

	// Linear-calibrated atmospheric lighting matching CurvedWakeTrail day / sunset / storm / night (ZERO night glow!)
	vec3 sub_day = vec3(0.068, 0.37, 0.40) * mix(vec3(1.0), u_sun_color * 0.55 + vec3(0.45), 0.40);
	vec3 sub_night = vec3(0.008, 0.028, 0.052);
	vec3 sub_col = mix(sub_night, sub_day, u_day_factor) * (1.0 - u_storm_factor * 0.28);

	vec3 foam_day = mix(vec3(0.76, 0.78, 0.77), u_sun_color * 0.88 + vec3(0.08, 0.08, 0.07), 0.56);
	vec3 foam_night = vec3(0.036, 0.062, 0.112) + u_sun_color * 0.022;
	vec3 foam_lit = mix(foam_night, foam_day, u_day_factor);
	vec3 storm_tint = mix(vec3(1.0), vec3(0.76, 0.82, 0.88), u_storm_factor * 0.48);
	vec3 foam_col = foam_lit * storm_tint * (0.86 + 0.18 * foam_h);

	ALBEDO = mix(sub_col, foam_col, white_mask);
	float total_mask = clamp(max(sub_mask * 0.72, white_mask), 0.0, 1.0);
	float night_alpha_mul = mix(0.78, 1.0, u_day_factor);
	ALPHA = clamp(total_mask * env * night_alpha_mul * 0.88, 0.0, 0.88);
}
"""
	_boil_mat = ShaderMaterial.new()
	_boil_mat.shader = _boil_shader
	_boil_mat.render_priority = 2
	var foam_tex: Texture2D = WorldBuilderUtils.load_tex("ocean_foam.png")
	if foam_tex != null:
		_boil_mat.set_shader_parameter(PARAM_BOIL_FOAM_TEX, foam_tex)
	_boil_mat.set_shader_parameter(PARAM_BOIL_POWER, 0.0)
	_boil_mat.set_shader_parameter(PARAM_BOIL_RUDDER, 0.0)
	_boil_mat.set_shader_parameter(PARAM_BOIL_SCROLL, 0.0)
	_boil_mat.set_shader_parameter(PARAM_BOIL_FLOW_DIR, 1.0)
	_boil_mat.set_shader_parameter(PARAM_BOIL_DAY_FACTOR, 0.85)
	_boil_mat.set_shader_parameter(PARAM_BOIL_SUN_COLOR, Color(1.0, 0.92, 0.78))
	_boil_mat.set_shader_parameter(PARAM_BOIL_STORM_FACTOR, 0.0)
	_boil_mi = MeshInstance3D.new()
	_boil_mi.name = "SternPropWashBoil"
	_boil_mi.mesh = _boil_mesh
	_boil_mi.material_override = _boil_mat
	_boil_mi.position = Vector3(0.0, 0.0, 67.2)
	_boil_mi.rotation_order = EULER_ORDER_ZXY
	_boil_mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	_boil_mi.extra_cull_margin = 10.0
	_boil_mi.visibility_range_end = 680.0
	_boil_mi.visible = false
	add_child(_boil_mi)

	# 3. 3D Bow Wave Mustache + Hull Foam Collars + 2-Tier Bow Slam Spray (attached to pitched/rolled _hull_root!)
	# Replaces legacy untextured BowSlamSpray GPUParticles3D to save 1 DC and eliminate double emission!
	_bow_wave_vfx = ShipBowWaveVFXScript.new()
	_bow_wave_vfx.name = "HQ179BowWaveVFX"
	_bow_wave_vfx.configure(135.0, 8.2, -64.5, 0.15, false, 1.45)
	_bow_wave_vfx.set_visibility_range(520.0, 420.0)
	_hull_root.add_child(_bow_wave_vfx)


func _build_cameras() -> void:
	_orbit_cam = Camera3D.new()
	_orbit_cam.name = "HQ179OrbitCam"
	_orbit_cam.cull_mask = 1
	_orbit_cam.fov = 56.0
	_orbit_cam.near = 0.60
	_orbit_cam.far = CAMERA_FAR_OUTDOOR
	_orbit_cam.current = false
	add_child(_orbit_cam)

	_bridge_cam = Camera3D.new()
	_bridge_cam.name = "HQ179BridgeCam"
	_bridge_cam.cull_mask = 1
	_bridge_cam.fov = 64.0
	_bridge_cam.near = 0.22
	_bridge_cam.far = CAMERA_FAR_OUTDOOR
	_bridge_cam.position = _bridge_cam_local
	_bridge_cam.current = false
	_hull_root.add_child(_bridge_cam)

	_walk_cam = Camera3D.new()
	_walk_cam.name = "HQ179DeckWalkCam"
	_walk_cam.cull_mask = 1 | 8
	_walk_cam.fov = 66.0
	_walk_cam.near = 0.08
	_walk_cam.far = CAMERA_FAR_OUTDOOR
	_walk_cam.position = _walk_local_pos + Vector3(0.0, 1.66, 0.0)
	_walk_cam.current = false
	_hull_root.add_child(_walk_cam)


func _build_deck_walk_prompt_ui() -> void:
	_deck_prompt_layer = CanvasLayer.new()
	_deck_prompt_layer.name = "HQ179DeckPromptLayer"
	_deck_prompt_layer.layer = 14
	_deck_prompt_layer.visible = false
	add_child(_deck_prompt_layer)

	_deck_prompt_root = Control.new()
	_deck_prompt_root.name = "HQ179DeckPromptRoot"
	_deck_prompt_root.set_anchors_preset(Control.PRESET_FULL_RECT)
	_deck_prompt_root.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_deck_prompt_layer.add_child(_deck_prompt_root)

	var sb_norm := StyleBoxFlat.new()
	sb_norm.bg_color = Color(0.04, 0.13, 0.22, 0.90)
	sb_norm.border_color = Color(0.36, 0.90, 0.98, 0.96)
	sb_norm.set_border_width_all(2)
	sb_norm.set_corner_radius_all(12)
	sb_norm.content_margin_left = 14.0
	sb_norm.content_margin_right = 14.0
	sb_norm.content_margin_top = 6.0
	sb_norm.content_margin_bottom = 6.0

	var sb_press := StyleBoxFlat.new()
	sb_press.bg_color = Color(0.10, 0.32, 0.46, 0.96)
	sb_press.border_color = Color(0.86, 0.98, 1.0, 1.0)
	sb_press.set_border_width_all(2)
	sb_press.set_corner_radius_all(12)
	sb_press.content_margin_left = 14.0
	sb_press.content_margin_right = 14.0
	sb_press.content_margin_top = 6.0
	sb_press.content_margin_bottom = 6.0

	_deck_prompt_btn = Button.new()
	_deck_prompt_btn.name = "HQ179DeckInteractBtn"
	_deck_prompt_btn.focus_mode = Control.FOCUS_NONE
	_deck_prompt_btn.clip_text = true
	_deck_prompt_btn.add_theme_stylebox_override("normal", sb_norm)
	_deck_prompt_btn.add_theme_stylebox_override("hover", sb_norm)
	_deck_prompt_btn.add_theme_stylebox_override("pressed", sb_press)
	_deck_prompt_btn.add_theme_color_override("font_color", Color(0.96, 0.99, 1.0))
	_deck_prompt_btn.add_theme_font_size_override("font_size", 13)
	_deck_prompt_btn.pressed.connect(_on_deck_prompt_btn_pressed)
	_deck_prompt_root.add_child(_deck_prompt_btn)

	var vp: Viewport = get_viewport()
	if vp != null and not vp.size_changed.is_connected(_refresh_deck_prompt_layout):
		vp.size_changed.connect(_refresh_deck_prompt_layout)
	if GameState != null and not GameState.settings_changed.is_connected(_refresh_deck_prompt_layout):
		GameState.settings_changed.connect(_refresh_deck_prompt_layout)
	_refresh_deck_prompt_layout()


func _refresh_deck_prompt_layout() -> void:
	if _deck_prompt_root == null or _deck_prompt_btn == null:
		return
	var vp: Viewport = get_viewport()
	if vp == null:
		return
	var sz: Vector2 = vp.get_visible_rect().size
	if sz.x <= 1.0 or sz.y <= 1.0:
		return
	var inset_x: float = 44.0 if (sz.x < 960.0 and sz.y < 520.0) else 16.0
	var inset_y: float = 8.0
	var safe_w: float = maxf(320.0, sz.x - inset_x * 2.0)
	var is_compact: bool = (safe_w < 820.0)
	var is_ultra_short: bool = (sz.y < 460.0)

	_deck_prompt_root.offset_left = inset_x
	_deck_prompt_root.offset_right = -inset_x
	_deck_prompt_root.offset_top = inset_y
	_deck_prompt_root.offset_bottom = -inset_y

	# Strictly placed in open bottom-center band (100% clear of Top-Right 2-row cluster, Top-Left toggle & Bottom-Left Touch Joystick!)
	var min_x: float = 166.0 if is_compact else 188.0
	var max_w: float = maxf(210.0, safe_w - min_x - 8.0)
	var btn_w: float = clampf(max_w, 210.0, 480.0 if not is_compact else 390.0)
	var btn_h: float = 36.0 if is_ultra_short else 42.0
	var x0: float = maxf(min_x, (safe_w - btn_w) * 0.5)
	if x0 + btn_w > safe_w - 4.0:
		x0 = maxf(min_x, safe_w - btn_w - 4.0)
	var bot_margin: float = 6.0 if is_ultra_short else 10.0
	_deck_prompt_btn.anchor_left = 0.0
	_deck_prompt_btn.anchor_top = 1.0
	_deck_prompt_btn.anchor_right = 0.0
	_deck_prompt_btn.anchor_bottom = 1.0
	_deck_prompt_btn.offset_left = x0
	_deck_prompt_btn.offset_top = -(btn_h + bot_margin)
	_deck_prompt_btn.offset_right = x0 + btn_w
	_deck_prompt_btn.offset_bottom = -bot_margin
	_deck_prompt_btn.add_theme_font_size_override("font_size", 11 if is_compact else 13)


func _update_deck_walk_prompt_ui() -> void:
	if _deck_prompt_layer == null or _deck_prompt_btn == null:
		return
	var vp: Viewport = get_viewport()
	var walk_cam_live: bool = (vp != null and _walk_cam != null and vp.get_camera_3d() == _walk_cam)
	var show_now: bool = (
		_is_controlled
		and not _suspended_for_interior
		and not _drone_remote_paused
		and _cam_mode == CamMode.DECK_WALK
		and walk_cam_live
		and not _active_deck_prompt.is_empty()
		and not _is_input_blocked()
	)
	if show_now != _deck_prompt_last_vis:
		_deck_prompt_last_vis = show_now
		_deck_prompt_layer.visible = show_now
		if show_now:
			_refresh_deck_prompt_layout()
	if show_now and _active_deck_prompt != _deck_prompt_last_text:
		_deck_prompt_last_text = _active_deck_prompt
		_deck_prompt_btn.text = _active_deck_prompt


func _on_deck_prompt_btn_pressed() -> void:
	trigger_deck_walk_interact()


func get_deck_walk_prompt_layer() -> CanvasLayer:
	return _deck_prompt_layer


func get_deck_walk_prompt() -> String:
	return _active_deck_prompt


func get_deck_walk_action_id() -> String:
	return _active_deck_action


func _init_weapon_pools() -> void:
	_vfx_mesh = ImmediateMesh.new()
	_vfx_mat = StandardMaterial3D.new()
	_vfx_mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	_vfx_mat.vertex_color_use_as_albedo = true
	_vfx_mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	_vfx_mat.cull_mode = BaseMaterial3D.CULL_DISABLED
	_vfx_mat.depth_draw_mode = BaseMaterial3D.DEPTH_DRAW_DISABLED

	_vfx_mi = MeshInstance3D.new()
	_vfx_mi.name = "HQ179WeaponVfxPool"
	_vfx_mi.top_level = true
	_vfx_mi.mesh = _vfx_mesh
	_vfx_mi.material_override = _vfx_mat
	_vfx_mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	_vfx_mi.extra_cull_margin = 4000.0
	_vfx_mi.visible = false
	add_child(_vfx_mi)

	for _i: int in range(SHELL_POOL_SIZE):
		_shells_pool.append({
			"active": false,
			"pos": Vector3.ZERO,
			"prev_pos": Vector3.ZERO,
			"vel": Vector3.ZERO,
			"age": 0.0,
			"max_age": 12.0,
			"target_shore": false,
			"target_id": "",
		})

	for _i: int in range(CIWS_TRACER_POOL_SIZE):
		_ciws_pool.append({
			"active": false,
			"pos": Vector3.ZERO,
			"vel": Vector3.ZERO,
			"age": 0.0,
			"max_age": 1.35,
		})

	for _i: int in range(TORP_POOL_SIZE):
		var wake_pts := PackedVector3Array()
		wake_pts.resize(TORP_WAKE_PTS)
		wake_pts.fill(Vector3.ZERO)
		_torp_pool.append({
			"active": false,
			"pos": Vector3.ZERO,
			"dir": Vector3.FORWARD,
			"speed": 32.0,
			"age": 0.0,
			"max_age": 52.0,
			"dist_traveled": 0.0,
			"max_range": 1600.0,
			"target_xz": Vector2.ZERO,
			"target_id": "",
			"has_target": false,
			"wake_pts": wake_pts,
			"wake_count": 0,
			"wake_accum": 0.0,
		})


func _init_audio() -> void:
	if _cached_codag_wav == null:
		_cached_codag_wav = _build_codag_engine_wav()
	if _cached_ciws_wav == null:
		_cached_ciws_wav = _build_ciws_burst_wav()

	_engine_player = AudioStreamPlayer3D.new()
	_engine_player.name = "HQ179CodagAudio"
	_engine_player.stream = _cached_codag_wav
	_engine_player.unit_size = 45.0
	_engine_player.max_distance = 360.0
	_engine_player.volume_db = -26.0
	_engine_player.position = Vector3(0.0, 3.0, 14.0)
	add_child(_engine_player)

	_ciws_audio = AudioStreamPlayer3D.new()
	_ciws_audio.name = "HQ179CiwsAudio"
	_ciws_audio.stream = _cached_ciws_wav
	_ciws_audio.unit_size = 65.0
	_ciws_audio.max_distance = 520.0
	_ciws_audio.volume_db = -8.0
	_ciws_audio.position = Vector3(0.0, 12.0, 35.8)
	add_child(_ciws_audio)


static func _build_codag_engine_wav() -> AudioStreamWAV:
	const SR: int = 11025
	const DUR: float = 1.6
	var n: int = int(SR * DUR)
	var data := PackedByteArray()
	data.resize(n * 2)
	for i: int in range(n):
		var t: float = float(i) / float(SR)
		var ph: float = TAU * t
		var s: float = (
			sin(ph * 48.0) * 0.36 +
			sin(ph * 96.0) * 0.22 +
			sin(ph * 144.0) * 0.11 +
			sin(ph * 265.0) * 0.06
		)
		var v: int = clampi(int(s * 16500.0), -32767, 32767)
		data[i * 2] = v & 0xFF
		data[i * 2 + 1] = (v >> 8) & 0xFF
	var wav := AudioStreamWAV.new()
	wav.format = AudioStreamWAV.FORMAT_16_BITS
	wav.mix_rate = SR
	wav.stereo = false
	wav.loop_mode = AudioStreamWAV.LOOP_FORWARD
	wav.loop_begin = 0
	wav.loop_end = n
	wav.data = data
	return wav


static func _build_ciws_burst_wav() -> AudioStreamWAV:
	const SR: int = 16000
	const DUR: float = 1.15
	var n: int = int(SR * DUR)
	var data := PackedByteArray()
	data.resize(n * 2)
	var lfsr: int = 0x5A3F19
	for i: int in range(n):
		var t: float = float(i) / float(SR)
		var env: float = clampf(t / 0.03, 0.0, 1.0) * clampf((DUR - t) / 0.08, 0.0, 1.0)
		lfsr = (lfsr * 1103515245 + 12345) & 0x7FFFFFFF
		var noise: float = (float((lfsr >> 16) & 0xFFFF) / 32768.0) - 1.0
		var pulse: float = 0.55 + 0.45 * sin(TAU * 72.0 * t)
		var brrrt: float = (sin(TAU * 144.0 * t) * 0.48 + sin(TAU * 288.0 * t) * 0.24 + noise * 0.45) * pulse * env
		var v: int = clampi(int(brrrt * 25000.0), -32767, 32767)
		data[i * 2] = v & 0xFF
		data[i * 2 + 1] = (v >> 8) & 0xFF
	var wav := AudioStreamWAV.new()
	wav.format = AudioStreamWAV.FORMAT_16_BITS
	wav.mix_rate = SR
	wav.stereo = false
	wav.data = data
	return wav


func _spawn_ka27_helicopter() -> void:
	_ka27_heli = Ka27PLHeliScript.new()
	_ka27_heli.name = "Ka27PLShipHeli"
	add_child(_ka27_heli)
	if _ka27_heli.has_method("setup"):
		_ka27_heli.call("setup", self, _helideck_pad_local, _hangar_stow_local)
	elif _ka27_heli.has_method("bind_to_ship"):
		_ka27_heli.call("bind_to_ship", self)
	if _ka27_heli.has_signal("asw_contact_engaged") and not _ka27_heli.is_connected("asw_contact_engaged", _on_ka27_asw_contact_engaged):
		_ka27_heli.connect("asw_contact_engaged", _on_ka27_asw_contact_engaged)


func _on_ka27_asw_contact_engaged(hit_pos: Vector3) -> void:
	var ex_dir: Node = _resolve_exercise_dir()
	var ex_hit: bool = false
	if ex_dir != null and ex_dir.has_method("is_exercise_active") and bool(ex_dir.call("is_exercise_active")):
		if ex_dir.has_method("register_shot_fired"):
			ex_dir.call("register_shot_fired", "Ka-27PL AT-1M", "HQ-179 Đinh Tiên Hoàng")
		if ex_dir.has_method("register_weapon_hit"):
			ex_hit = bool(ex_dir.call("register_weapon_hit", hit_pos, 48.0, 100.0, "Ka-27PL AT-1M", "HQ-179 Đinh Tiên Hoàng"))
		elif ex_dir.has_method("report_weapon_impact"):
			ex_hit = bool(ex_dir.call("report_weapon_impact", hit_pos, 48.0, 100.0, "Ka-27PL AT-1M"))
	if not ex_hit:
		_apply_non_exercise_sea_hit(hit_pos, 48.0, "Ka-27PL AT-1M", "")


func _init_telemetry_dict() -> void:
	_telemetry_dict = {
		"vessel_id": "hq179",
		"name": "HQ-179 Đinh Tiên Hoàng",
		"speed_kmh": 0.0,
		"kmh": 0.0,
		# Backward-compatible numeric keys for Wave 3 HUD / CommandManager
		"speed_kts": 0.0,
		"speed_knots": 0.0,
		"knots": 0.0,
		"speed_mps": 0.0,
		"heading_deg": 180.0,
		"eot_norm": 0.0,
		"eot_label": "STOP",
		"rudder_norm": 0.0,
		"rudder_cmd": 0.0,
		"rudder_deg": 0.0,
		"heel_deg": 0.0,
		"drift_deg": 0.0,
		"water_depth_m": 17.8,
		"ukc_m": 13.3,
		"draft_m": DRAFT_M,
		"ammo_oniks": _ammo_oniks,
		"ammo_kalibr": _ammo_kalibr,
		"ammo_9m96e2": _ammo_9m96e2,
		"ammo_9m96d": _ammo_9m96d,
		"ammo_130mm": _ammo_130mm,
		"ammo_ciws": _ammo_ciws,
		"ammo_torp": _ammo_torp_port + _ammo_torp_stbd,
		"max_oniks": MAX_AMMO_ONIKS,
		"max_kalibr": MAX_AMMO_KALIBR,
		"max_9m96e2": MAX_AMMO_9M96E2,
		"max_9m96d": MAX_AMMO_9M96D,
		"max_130mm": MAX_AMMO_130MM,
		"max_ciws": MAX_AMMO_CIWS,
		"max_torp": MAX_AMMO_TORP,
		"active_weapon": _active_weapon,
		"chase_cam_enabled": _chase_cam_enabled,
		"ka27_state": "hangar_stowed",
		"ka27_label": "Trong Hầm",
		"ka27_on_pad": false,
		"ka27_airborne": false,
		"boat_state": "stowed_in_bay",
		"boat_label": "Trong Khoang",
		"autopilot_mode": "manual",
		"autopilot_label": "Lái Tay",
		"camera_mode": _cam_mode,
		"camera_label": "Toàn Cảnh",
		"deck_walking": false,
		"inside_interior": false,
		"deck_id": "MAIN",
		"deck_label": "Boong Chính",
		"room_id": "ext_main_deck",
		"compartment_label": "Hành Lang Boong Chính",
		"drone_remote_paused": false,
		"onboard_prompt": "",
		"onboard_action": "",
		"hangar_door_manual_open": false,
		"hangar_door_open": 0.0,
		"at_home_berth": true,
		"world_pos": global_position,
		"yaw": _yaw,
	}


# ==============================================================================
# PUBLIC VEHICLE / BOARDING / SUB-VEHICLE / DOOR CONTRACT API
# ==============================================================================

func get_vehicle_id() -> String:
	return "hq179"


func get_display_name() -> String:
	return "HQ-179 Đinh Tiên Hoàng"


func is_controlled() -> bool:
	return _is_controlled


func is_controlling() -> bool:
	return _is_controlled


func is_berthed_at_home_pier() -> bool:
	if _autopilot_mode == "gps" or _autopilot_mode == "patrol":
		return false
	if _autopilot_mode == "rth":
		return false
	var dx: float = global_position.x - HOME_BERTH_POS.x
	var dz: float = global_position.z - HOME_BERTH_POS.z
	if dx * dx + dz * dz > 12.0 * 12.0:
		return false
	var spd: float = absf(_hydro.surge_mps) if _hydro != null else _world_vel.length()
	if spd > 1.2 or absf(_eot_norm) > 0.06:
		return false
	return absf(wrapf(_yaw - HOME_BERTH_YAW, -PI, PI)) < 0.25


func _is_oil_rig_boat_landing_transfer(world_pos: Vector3) -> bool:
	if world_pos.y < 1.2 or world_pos.y > 6.5:
		return false
	if Vector2(world_pos.x, world_pos.z).distance_squared_to(OIL_RIG_LANDING_XZ) > 10.0 * 10.0:
		return false
	var ship_xz := Vector2(global_position.x, global_position.z)
	if ship_xz.distance_squared_to(OIL_RIG_LANDING_XZ) <= 58.0 * 58.0:
		return true
	var fwd_xz := Vector2(-sin(_yaw), -cos(_yaw))
	var bow_xz := ship_xz + fwd_xz * 58.0
	var stern_xz := ship_xz - fwd_xz * 58.0
	return bow_xz.distance_squared_to(OIL_RIG_LANDING_XZ) <= 52.0 * 52.0 or stern_xz.distance_squared_to(OIL_RIG_LANDING_XZ) <= 52.0 * 52.0


func is_player_in_boarding_zone(world_pos: Vector3) -> bool:
	var near_home_pier: bool = (global_position.distance_squared_to(HOME_BERTH_POS) < 22.0 * 22.0)
	if near_home_pier:
		if world_pos.distance_squared_to(PIER_GANGWAY_POS) <= PIER_GANGWAY_RADIUS * PIER_GANGWAY_RADIUS:
			return true
		# Strictly prevent the 135m hull box from triggering on dry Outer Frigate Pier away from the gangway foot!
		if world_pos.x <= 425.5 and world_pos.y >= 1.5:
			return false
	if _is_oil_rig_boat_landing_transfer(world_pos):
		return true
	var local_p: Vector3 = to_local(world_pos)
	return (
		absf(local_p.x) <= BOARDING_HALF_X and
		absf(local_p.z) <= BOARDING_HALF_Z and
		local_p.y >= -14.0 and
		local_p.y <= 20.0
	)


func get_boarding_distance_sq(world_pos: Vector3) -> float:
	# When berthed at home pier and on the pier/gangway side, return REAL squared distance to PIER_GANGWAY_POS
	# (tight <= 6.8m activation radius) so HQ-179 NEVER steals [E] from CommanderJeep on the pier!
	var near_home_pier: bool = (global_position.distance_squared_to(HOME_BERTH_POS) < 22.0 * 22.0)
	if near_home_pier:
		var gw_d2: float = world_pos.distance_squared_to(PIER_GANGWAY_POS)
		if gw_d2 <= PIER_GANGWAY_RADIUS * PIER_GANGWAY_RADIUS or (world_pos.x <= 425.5 and world_pos.y >= 1.5):
			return gw_d2
	if _is_oil_rig_boat_landing_transfer(world_pos):
		return 16.0
	# When swimming near hull at sea, enforce minimum effective distance >= 6.0m (d2 >= 36.0)
	# so HQ-179 NEVER steals [E] from deployed HQ-179-01 speedboat on the water!
	var local_p: Vector3 = to_local(world_pos)
	var dx: float = maxf(0.0, absf(local_p.x) - 8.2)
	var dz: float = maxf(0.0, absf(local_p.z) - 67.5)
	var dy: float = 0.0
	if local_p.y < -4.5:
		dy = -4.5 - local_p.y
	elif local_p.y > 14.0:
		dy = local_p.y - 14.0
	var skin_d2: float = dx * dx + dy * dy + dz * dz
	return maxf(skin_d2, SWIM_BOARDING_MIN_DIST_SQ)


func get_interact_prompt() -> String:
	return "[E] Lên Kỳ Hạm HQ-179 Đinh Tiên Hoàng"


func get_interact_world_pos() -> Vector3:
	if global_position.distance_squared_to(HOME_BERTH_POS) < 22.0 * 22.0:
		return PIER_GANGWAY_POS
	return global_position + Vector3(0.0, 4.0, 0.0)


func get_interact_radius() -> float:
	if global_position.distance_squared_to(HOME_BERTH_POS) < 22.0 * 22.0:
		return PIER_GANGWAY_RADIUS
	return 22.0


func enter_vehicle(player_node: Node3D = null, start_mode: String = "deck_walk") -> void:
	_cancel_missile_chase_cam_if_needed()
	exit_cic_live_cam()
	if player_node != null and is_instance_valid(player_node):
		_player_ref = player_node
	_suspended_for_interior = false
	_drone_remote_paused = false
	_xo_temp_hold_active = false
	_is_controlled = true
	_is_inside_seamless_interior = false
	_close_all_exterior_portals(true)
	_touch_move = Vector2.ZERO
	_mouse_dragging = false
	_pinch_touches.clear()
	_active_deck_prompt = ""
	_active_deck_action = ""
	_last_deck_interact_frame = Engine.get_process_frames()

	var mode_low: String = start_mode.strip_edges().to_lower()
	match mode_low:
		"helm":
			_cam_mode = CamMode.BRIDGE_FPP
			_bridge_look_yaw = 0.0
			_bridge_look_pitch = -0.04
			_walk_local_pos = BRIDGE_RETURN_LOCAL
			if _bridge_cam != null and is_instance_valid(_bridge_cam):
				_bridge_cam.position = _bridge_cam_local
				_bridge_cam.rotation = Vector3(_bridge_look_pitch, _bridge_look_yaw, 0.0)
		"boat_hoist":
			_cam_mode = CamMode.DECK_WALK
			_walk_local_pos = BOAT_BALCONY_SPAWN_LOCAL
			_walk_look_yaw = PI * 0.5
			_walk_look_pitch = -0.10
			if _walk_cam != null and is_instance_valid(_walk_cam):
				_walk_cam.position = _walk_local_pos + Vector3(0.0, 1.66, 0.0)
				_walk_cam.rotation = Vector3(_walk_look_pitch, _walk_look_yaw, 0.0)
		"orbit":
			_cam_mode = CamMode.EXTERIOR_ORBIT
			_walk_local_pos = BRIDGE_RETURN_LOCAL
		_:
			# Default "deck_walk": spawn cleanly at Starboard Pier Gangway Gate (6.65, 5.40, 0.0) facing bow!
			_cam_mode = CamMode.DECK_WALK
			_walk_local_pos = GANGWAY_SPAWN_LOCAL
			_walk_look_yaw = 0.0
			_walk_look_pitch = -0.04
			if _walk_cam != null and is_instance_valid(_walk_cam):
				_walk_cam.position = _walk_local_pos + Vector3(0.0, 1.66, 0.0)
				_walk_cam.rotation = Vector3(_walk_look_pitch, _walk_look_yaw, 0.0)

	var is_walking_now: bool = (_cam_mode == CamMode.DECK_WALK)
	_activate_current_camera()
	_sync_seamless_interior_state(0.0)
	_sync_player_onboard_transform()
	if is_walking_now:
		_scan_deck_walk_interact_prompts()
	_update_bridge_watch_visibility()
	_update_deck_walk_prompt_ui()
	_update_boarding_attachments()
	if _engine_player != null and not _engine_player.playing:
		_engine_player.play()
	walk_mode_changed.emit(is_walking_now)
	vessel_entered.emit()


func can_exit_vehicle() -> bool:
	return true


func exit_vehicle(force: bool = false) -> Dictionary:
	if _binoculars_active:
		set_binoculars_view(false)
	_cancel_missile_chase_cam_if_needed()
	var was_walking: bool = (_cam_mode == CamMode.DECK_WALK)
	_is_controlled = false
	_suspended_for_interior = false
	_drone_remote_paused = false
	_xo_temp_hold_active = false
	_touch_sprint_active = false
	_is_sprinting_now = false
	_close_all_exterior_portals(false)
	_reset_seamless_runtime_effects()
	if _mouse_dragging:
		_mouse_dragging = false
		if GameState != null and GameState.has_method("release_mouse_capture"):
			GameState.release_mouse_capture()
	_touch_move = Vector2.ZERO
	_touch_drag_id = -1
	_pinch_touches.clear()
	_active_deck_prompt = ""
	_active_deck_action = ""
	_update_deck_walk_prompt_ui()
	_update_bridge_watch_visibility()
	_update_boarding_attachments()
	if was_walking:
		walk_mode_changed.emit(false)

	for c: Camera3D in [_orbit_cam, _bridge_cam, _walk_cam]:
		if c != null and is_instance_valid(c):
			c.current = false

	# Smart disembark: < 28..44m from piers / DK1 / 6 offshore islands -> dry shore;
	# otherwise drop Commander safely beside port hull into ocean swim & smoothly stop ship at sea!
	var exit_pos := Vector3.ZERO
	var exit_yaw: float = _yaw
	var is_overboard: bool = true
	var landing_label: String = ""

	var ship_xz := Vector2(global_position.x, global_position.z)
	var fwd_xz := Vector2(-sin(_yaw), -cos(_yaw))
	var bow_xz := ship_xz + fwd_xz * 58.0
	var stern_xz := ship_xz - fwd_xz * 58.0
	for ld: Dictionary in OFFSHORE_LANDINGS:
		var anc: Vector3 = ld["anchor"] as Vector3
		var anc_xz := Vector2(anc.x, anc.z)
		var min_dist: float = minf(ship_xz.distance_to(anc_xz), minf(bow_xz.distance_to(anc_xz), stern_xz.distance_to(anc_xz)))
		var hit_landing: bool = (min_dist <= float(ld["radius"]))
		if not hit_landing and anc_xz.distance_squared_to(OIL_RIG_LANDING_XZ) < 4.0:
			hit_landing = (bow_xz.distance_to(OIL_RIG_LANDING_XZ) <= 52.0 or stern_xz.distance_to(OIL_RIG_LANDING_XZ) <= 52.0)
		if hit_landing:
			exit_pos = ld["exit"] as Vector3
			exit_yaw = float(ld["yaw"])
			is_overboard = false
			landing_label = String(ld["name"])
			break

	# Also check Truong Sa main beach south/west fallback using true OceanPhysics.ISLAND_CENTER (0, -240)
	if is_overboard:
		var island_c: Vector2 = OceanPhysics.ISLAND_CENTER if OceanPhysics != null else Vector2(0.0, -240.0)
		var rel_ts: Vector2 = ship_xz - island_c
		var shore_r: float = OceanPhysics.truong_sa_shore_radius(atan2(rel_ts.y, rel_ts.x)) if (OceanPhysics != null and OceanPhysics.has_method("truong_sa_shore_radius")) else 240.0
		if rel_ts.length() < shore_r + 55.0:
			var dir_ts: Vector2 = rel_ts.normalized() if rel_ts.length_squared() > 1.0 else Vector2(0.0, 1.0)
			var land_xz: Vector2 = island_c + dir_ts * maxf(shore_r * 0.92, 30.0)
			var land_y: float = OceanPhysics.sample_truong_sa_terrain_y(land_xz.x, land_xz.y) if (OceanPhysics != null and OceanPhysics.has_method("sample_truong_sa_terrain_y")) else 2.5
			exit_pos = Vector3(land_xz.x, maxf(1.25, land_y + 0.18), land_xz.y)
			is_overboard = false
			landing_label = "Đảo Trường Sa Lớn"

	if is_overboard:
		# Drop into open ocean beside port hull (never teleport ship home!)
		var drop_world: Vector3 = to_global(Vector3(-11.8, 0.0, 8.0))
		var wy: float = OceanPhysics.sample_wave_height(drop_world.x, drop_world.z) if OceanPhysics != null else 0.0
		exit_pos = Vector3(drop_world.x, wy - 0.55, drop_world.z)
		exit_yaw = _yaw + PI * 0.5
		stop_autopilot()
		_eot_norm = 0.0
		_rudder_cmd = 0.0
		# [H2] Immediately brake residual surge/sway below 6.5 km/h so 5,400t hull never coasts 200m+ away from swimmer!
		if _hydro != null:
			_hydro.surge_mps = clampf(_hydro.surge_mps, -1.8, 1.8)
			_hydro.sway_mps = 0.0
			_hydro.yaw_rate = 0.0
			var brake_fwd := Vector2(-sin(_yaw), -cos(_yaw))
			_hydro.world_vel_xz = brake_fwd * _hydro.surge_mps
			_world_vel = Vector3(_hydro.world_vel_xz.x, 0.0, _hydro.world_vel_xz.y)
		else:
			_world_vel = Vector3.ZERO
		if _player_ref != null and is_instance_valid(_player_ref) and _player_ref.has_method("prepare_overboard_swim"):
			_player_ref.call("prepare_overboard_swim")
		if not force:
			announcement_requested.emit("[HQ-179] Thủ Trưởng nhảy xuống biển ngoài khơi! Tàu đã phanh giảm tốc dừng tại chỗ; bơi lại gần mạn tàu nhấn [E] để leo lên.")
	else:
		if not force and not landing_label.is_empty():
			announcement_requested.emit("[HQ-179] Rời kỳ hạm HQ-179 lên %s." % landing_label)

	_update_boarding_attachments()
	vessel_exited.emit(exit_pos, exit_yaw)
	vehicle_exited.emit(exit_pos)
	return {
		"exit_pos": exit_pos,
		"exit_yaw": exit_yaw,
		"overboard": is_overboard,
		"landing_name": landing_label,
	}


func set_eot_normalized(val: float) -> void:
	if _autopilot_mode != "manual" and absf(val - _eot_norm) > 0.04:
		stop_autopilot()
	_eot_norm = clampf(val, -1.0, 1.0)


func set_rudder_normalized(val: float) -> void:
	if _autopilot_mode != "manual" and absf(val) > 0.08:
		stop_autopilot()
	_kb_rudder_active = false
	_rudder_cmd = clampf(val, -1.0, 1.0)


func sound_ship_horn() -> void:
	if AudioManager != null and AudioManager.has_method("play_ship_horn"):
		AudioManager.play_ship_horn()


func setup_seamless_refs(missile_sim: Node, hud_ref: Node, ocean_ref: Node = null) -> void:
	if missile_sim != null and is_instance_valid(missile_sim):
		_cached_missile_sim = missile_sim
	if hud_ref != null and is_instance_valid(hud_ref):
		_hud_ref = hud_ref
	if ocean_ref != null and is_instance_valid(ocean_ref):
		_cached_ocean_mesh = ocean_ref
	if _cic_ui != null and is_instance_valid(_cic_ui):
		_cic_ui.setup(self, _resolve_missile_sim(), _resolve_hud_ref())


func is_camera_inside_interior() -> bool:
	return (
		_is_controlled
		and not _suspended_for_interior
		and not _drone_remote_paused
		and _cam_mode == CamMode.DECK_WALK
		and _is_inside_seamless_interior
		and not _is_cic_obs_cam_live()
	)


func is_camera_inside_hull() -> bool:
	return is_camera_inside_interior() and _walk_local_pos.y < 5.20


func is_cic_live_cam_active() -> bool:
	return _cic_ui != null and is_instance_valid(_cic_ui) and _cic_ui.is_any_ui_active()


func exit_cic_live_cam() -> void:
	if _cic_ui != null and is_instance_valid(_cic_ui) and _cic_ui.is_any_ui_active():
		_cic_ui.close_all()


func get_current_compartment_info() -> Dictionary:
	if _is_inside_seamless_interior and _seamless_interior != null and is_instance_valid(_seamless_interior):
		var raw: Dictionary = _seamless_interior.get_compartment_info_at(_walk_local_pos)
		var r_id: String = String(raw.get("room_id", "02_cic"))
		if r_id == "01_bridge":
			_cur_comp_info["deck_id"] = "D02"
			_cur_comp_info["deck_label"] = "Tầng 02 · Tác Chiến"
			_cur_comp_info["room_id"] = "02_cic"
			_cur_comp_info["room_label"] = "Cầu Thang Đài Chỉ Huy -> CIC"
			_cur_comp_info["compartment_label"] = "Cầu Thang Đài Chỉ Huy -> CIC"
			return _cur_comp_info
		var r_lbl: String = String(raw.get("room_label", ""))
		_cur_comp_info["deck_id"] = String(raw.get("deck_id", "D02"))
		_cur_comp_info["deck_label"] = String(raw.get("deck_label", "Tầng 02 · Tác Chiến"))
		_cur_comp_info["room_id"] = r_id
		_cur_comp_info["room_label"] = r_lbl
		_cur_comp_info["compartment_label"] = r_lbl
		return _cur_comp_info

	# Exterior decks & Bridge classification (zero heap allocs!)
	if _cam_mode == CamMode.BRIDGE_FPP or _walk_local_pos.y >= 12.00:
		return EXT_COMP_BRIDGE
	if _walk_local_pos.y >= 10.60:
		return EXT_COMP_GALLERY
	if _walk_local_pos.z <= -15.80:
		return EXT_COMP_FOREDECK
	if _walk_local_pos.z >= 47.40:
		return EXT_COMP_HELIDECK
	if absf(_walk_local_pos.x) <= 4.30 and _walk_local_pos.z >= 33.58:
		return EXT_COMP_HANGAR
	return EXT_COMP_MAINDECK


func request_enter_interior() -> void:
	# 0ms seamless toggle between Deck 02 CIC (5-deck x 15-compartment interior) and Glass Bridge!
	var cur_frame: int = Engine.get_process_frames()
	if cur_frame == _last_interior_toggle_frame:
		return
	_last_interior_toggle_frame = cur_frame

	if _binoculars_active:
		set_binoculars_view(false)
	exit_cic_live_cam()
	_cancel_missile_chase_cam_if_needed()

	var prev_walk: bool = (_cam_mode == CamMode.DECK_WALK)
	var was_inside: bool = prev_walk and _is_inside_seamless_interior
	_suspended_for_interior = false
	_drone_remote_paused = false
	_touch_move = Vector2.ZERO
	_touch_sprint_active = false
	_is_sprinting_now = false
	_cam_mode = CamMode.DECK_WALK
	_last_deck_interact_frame = cur_frame

	if was_inside:
		_walk_local_pos = BRIDGE_RETURN_LOCAL
		_walk_look_yaw = 0.0
		_walk_look_pitch = -0.04
		_close_all_exterior_portals(false)
		announcement_requested.emit("[HQ-179] Đã trở lại Đài Chỉ Huy Kính 360 Độ Kỳ Hạm HQ-179.")
	else:
		_walk_local_pos = CIC_QUICK_SPAWN_LOCAL
		_walk_look_yaw = 0.0
		_walk_look_pitch = -0.04
		_close_all_exterior_portals(true)
		announcement_requested.emit("[HQ-179] Đã vào Trung Tâm Thông Tin Chiến Đấu (CIC · Tầng 02) — đi bộ liền mạch 5 tầng x 15 khoang!")

	if AudioManager != null and AudioManager.has_method("play_door_sound"):
		AudioManager.play_door_sound(not was_inside)
	if _walk_cam != null and is_instance_valid(_walk_cam):
		_walk_cam.position = _walk_local_pos + Vector3(0.0, 1.66, 0.0)
		_walk_cam.rotation = Vector3(_walk_look_pitch, _walk_look_yaw, 0.0)
	if _is_controlled:
		_activate_current_camera()
	_sync_seamless_interior_state(0.0)
	_sync_player_onboard_transform()
	_scan_deck_walk_interact_prompts()
	_update_bridge_watch_visibility()
	_update_deck_walk_prompt_ui()
	if not prev_walk:
		walk_mode_changed.emit(true)


func suspend_control_for_interior() -> void:
	# Suspends helm/deck input & ship cameras cleanly while Commander walks inside legacy #29 hq179_interior
	# WITHOUT stopping Autopilot (GPS/Patrol/RTH) or snapping EOT throttle to zero!
	if _binoculars_active:
		set_binoculars_view(false)
	_cancel_missile_chase_cam_if_needed()
	_is_controlled = false
	_suspended_for_interior = true
	_drone_remote_paused = false
	_xo_temp_hold_active = false
	_touch_sprint_active = false
	_is_sprinting_now = false
	_reset_seamless_runtime_effects()
	if _mouse_dragging:
		_mouse_dragging = false
		if GameState != null and GameState.has_method("release_mouse_capture"):
			GameState.release_mouse_capture()
	_touch_move = Vector2.ZERO
	_touch_drag_id = -1
	_pinch_touches.clear()
	if _autopilot_mode == "manual":
		_rudder_cmd = 0.0
	_active_deck_prompt = ""
	_active_deck_action = ""
	for c: Camera3D in [_orbit_cam, _bridge_cam, _walk_cam]:
		if c != null and is_instance_valid(c):
			c.current = false
	_update_bridge_watch_visibility()
	_update_deck_walk_prompt_ui()


func get_interior_return_world_pos(return_spot: String = "bridge") -> Vector3:
	var local_p: Vector3 = _resolve_deck_walk_spawn_local(return_spot)
	if _hull_root != null and is_instance_valid(_hull_root):
		return _hull_root.to_global(local_p)
	return to_global(local_p)


func resume_control_from_interior(player: Node3D, return_spot: String = "bridge") -> void:
	_suspended_for_interior = false
	enter_deck_walk_mode(player, return_spot)


func clear_interior_suspend() -> void:
	_suspended_for_interior = false
	_update_bridge_watch_visibility()
	_update_deck_walk_prompt_ui()


func enter_deck_walk_mode(player: Node3D = null, spot: String = "bridge") -> void:
	_cancel_missile_chase_cam_if_needed()
	if player != null and is_instance_valid(player):
		_player_ref = player
	_suspended_for_interior = false
	_drone_remote_paused = false
	_xo_temp_hold_active = false
	_is_controlled = true
	_touch_move = Vector2.ZERO
	_mouse_dragging = false
	_pinch_touches.clear()
	_cam_mode = CamMode.DECK_WALK
	_last_deck_interact_frame = Engine.get_process_frames()
	_walk_local_pos = _resolve_deck_walk_spawn_local(spot)
	var sp_low: String = spot.to_lower()
	if sp_low == "deck" or sp_low == "aft" or sp_low == "corridor":
		_walk_look_yaw = -0.35
	elif sp_low == "boat_bay" or sp_low == "boat_hoist":
		_walk_look_yaw = PI * 0.5
	elif sp_low == "helideck":
		_walk_look_yaw = PI
	elif sp_low == "hangar":
		_walk_look_yaw = PI
	else:
		_walk_look_yaw = 0.0
	_walk_look_pitch = -0.10 if (sp_low == "boat_bay" or sp_low == "boat_hoist") else -0.04
	if _walk_cam != null and is_instance_valid(_walk_cam):
		_walk_cam.position = _walk_local_pos + Vector3(0.0, 1.66, 0.0)
		_walk_cam.rotation = Vector3(_walk_look_pitch, _walk_look_yaw, 0.0)
	_activate_current_camera()
	_sync_seamless_interior_state(0.0)
	_sync_player_onboard_transform()
	_scan_deck_walk_interact_prompts()
	_update_bridge_watch_visibility()
	_update_deck_walk_prompt_ui()
	_update_boarding_attachments()
	if _engine_player != null and not _engine_player.playing:
		_engine_player.play()
	walk_mode_changed.emit(true)


func _resolve_deck_walk_spawn_local(spot: String) -> Vector3:
	match spot.to_lower():
		"deck", "aft", "corridor":
			return DECK_RETURN_LOCAL
		"gangway":
			return GANGWAY_SPAWN_LOCAL
		"boat_bay", "boat_hoist":
			return BOAT_BALCONY_SPAWN_LOCAL
		"hangar":
			return Vector3(2.85, 5.40, 35.60)
		"foredeck", "vls":
			return Vector3(0.0, 5.40, -27.20)
		"helideck":
			return Vector3(0.0, 5.40, 52.00)
		_:
			return BRIDGE_RETURN_LOCAL


func set_touch_input(move_vec: Vector2, look_delta: Vector2) -> void:
	if not _is_controlled or _suspended_for_interior or _drone_remote_paused or _is_input_blocked():
		_touch_move = Vector2.ZERO
		return
	_touch_move = move_vec.limit_length(1.0)
	if not _binoculars_active and look_delta.length_squared() > 0.0001:
		_apply_camera_look_delta(look_delta * _look_sens_mult)


func set_touch_sprint(active: bool) -> void:
	_touch_sprint_active = active and _is_controlled and not _suspended_for_interior and not _drone_remote_paused


func is_sprinting() -> bool:
	return _is_sprinting_now and _cam_mode == CamMode.DECK_WALK


func set_look_sensitivity_mult(mult: float) -> void:
	_look_sens_mult = clampf(mult, 0.05, 2.0)


func get_binoculars_camera() -> Camera3D:
	if _cam_mode == CamMode.DECK_WALK and _walk_cam != null and is_instance_valid(_walk_cam):
		return _walk_cam
	if _bridge_cam != null and is_instance_valid(_bridge_cam):
		return _bridge_cam
	return get_active_camera()


func is_binoculars_active() -> bool:
	return _binoculars_active


func set_binoculars_view(active: bool, target_fov: float = 0.0) -> void:
	if active:
		var had_drag: bool = _mouse_dragging
		_mouse_dragging = false
		if had_drag or Input.mouse_mode == Input.MOUSE_MODE_CAPTURED:
			if GameState != null and GameState.has_method("release_mouse_capture"):
				GameState.release_mouse_capture()
		if not _binoculars_active:
			_binoculars_active = true
			_is_sprinting_now = false
			_bino_saved_cam_mode = _cam_mode
			var bcam: Camera3D = get_binoculars_camera()
			_bino_saved_fov = bcam.fov if bcam != null else BRIDGE_CAM_BASE_FOV
			_pinch_touches.clear()
			_pinch_prev_dist = 0.0
			if _cam_mode == CamMode.EXTERIOR_ORBIT and _bridge_cam != null and is_instance_valid(_bridge_cam):
				_bridge_cam.position = _bridge_cam_local
				_bridge_cam.rotation = Vector3(_bridge_look_pitch, _bridge_look_yaw, 0.0)
				_bridge_cam.far = CAMERA_FAR_OUTDOOR
				_bridge_cam.make_current()
			elif bcam != null and is_instance_valid(bcam):
				bcam.far = CAMERA_FAR_OUTDOOR
				bcam.make_current()
			_update_bridge_watch_visibility()
		if target_fov > 1.0:
			var bcam2: Camera3D = get_binoculars_camera()
			if bcam2 != null and is_instance_valid(bcam2):
				bcam2.fov = target_fov
	else:
		_mouse_dragging = false
		if not _binoculars_active:
			return
		_binoculars_active = false
		_look_sens_mult = 1.0
		if _bridge_cam != null and is_instance_valid(_bridge_cam):
			_bridge_cam.fov = BRIDGE_CAM_BASE_FOV
		if _walk_cam != null and is_instance_valid(_walk_cam):
			_walk_cam.fov = WALK_CAM_BASE_FOV
		_cam_mode = _bino_saved_cam_mode
		if _is_controlled and not _suspended_for_interior and not _drone_remote_paused:
			_activate_current_camera()
		_update_bridge_watch_visibility()


func apply_binoculars_look_delta(delta_px: Vector2, sens_mult: float = 1.0) -> void:
	if not _is_controlled or _suspended_for_interior or _drone_remote_paused:
		return
	var sm: float = clampf(sens_mult, 0.05, 2.0)
	if _cam_mode == CamMode.DECK_WALK:
		_walk_look_yaw = wrapf(_walk_look_yaw - delta_px.x * 0.0052 * sm, -PI, PI)
		_walk_look_pitch = clampf(_walk_look_pitch - delta_px.y * 0.0046 * sm, -1.08, 1.02)
		if _walk_cam != null and is_instance_valid(_walk_cam):
			_walk_cam.rotation = Vector3(_walk_look_pitch, _walk_look_yaw, 0.0)
	else:
		_bridge_look_yaw = wrapf(_bridge_look_yaw - delta_px.x * 0.0048 * sm, -PI, PI)
		_bridge_look_pitch = clampf(_bridge_look_pitch - delta_px.y * 0.0045 * sm, -0.52, 0.45)
		if _bridge_cam != null and is_instance_valid(_bridge_cam):
			_bridge_cam.rotation = Vector3(_bridge_look_pitch, _bridge_look_yaw, 0.0)


func get_active_camera() -> Camera3D:
	match _cam_mode:
		CamMode.BRIDGE_FPP:
			return _bridge_cam
		CamMode.DECK_WALK:
			return _walk_cam
		_:
			return _orbit_cam


func set_camera_mode(mode: int) -> void:
	_cancel_missile_chase_cam_if_needed()
	exit_cic_live_cam()
	var prev_walk: bool = (_cam_mode == CamMode.DECK_WALK)
	_cam_mode = clampi(mode, CamMode.EXTERIOR_ORBIT, CamMode.DECK_WALK)
	var now_walk: bool = (_cam_mode == CamMode.DECK_WALK)
	if now_walk and not prev_walk:
		var check_y: float = _sample_walkable_deck_y(_walk_local_pos.x, _walk_local_pos.z, _walk_local_pos.y)
		if not is_finite(check_y):
			_walk_local_pos = BRIDGE_RETURN_LOCAL
			_walk_look_yaw = 0.0
			_walk_look_pitch = -0.04
		_scan_deck_walk_interact_prompts()
	elif not now_walk:
		_close_all_exterior_portals(false)
		_touch_move = Vector2.ZERO
		_touch_sprint_active = false
		_is_sprinting_now = false
		if _walk_cam != null and is_instance_valid(_walk_cam) and not _binoculars_active:
			_walk_cam.fov = WALK_CAM_BASE_FOV
		_active_deck_prompt = ""
		_active_deck_action = ""
	if _is_controlled:
		_activate_current_camera()
	_sync_seamless_interior_state(0.0)
	_update_bridge_watch_visibility()
	_update_deck_walk_prompt_ui()
	if prev_walk != now_walk:
		walk_mode_changed.emit(now_walk)


func cycle_camera_mode() -> void:
	var next_m: int = (_cam_mode + 1) % 3
	set_camera_mode(next_m)
	if _is_controlled:
		announcement_requested.emit("[HQ-179] Góc nhìn: %s" % get_camera_mode_label())


func toggle_deck_walk() -> void:
	if _cam_mode == CamMode.DECK_WALK:
		set_camera_mode(CamMode.EXTERIOR_ORBIT)
	else:
		set_camera_mode(CamMode.DECK_WALK)


func is_deck_walking() -> bool:
	return _cam_mode == CamMode.DECK_WALK


func get_camera_mode_label() -> String:
	match _cam_mode:
		CamMode.BRIDGE_FPP:
			return "Buồng Lái"
		CamMode.DECK_WALK:
			return "Đi Boong"
		_:
			return "Toàn Cảnh"


func _activate_current_camera() -> void:
	var cam: Camera3D = get_active_camera()
	if cam != null and is_instance_valid(cam):
		cam.far = CAMERA_FAR_OUTDOOR
		cam.make_current()
	_update_bridge_watch_visibility()


func get_ka27_heli() -> Node3D:
	return _ka27_heli


func command_toggle_ka27() -> void:
	if _ka27_heli != null and is_instance_valid(_ka27_heli) and _ka27_heli.has_method("command_toggle_sortie"):
		_ka27_heli.call("command_toggle_sortie")


func command_spot_or_stow_ka27() -> void:
	if _ka27_heli == null or not is_instance_valid(_ka27_heli):
		return
	if _ka27_heli.has_method("command_spot_or_stow_deck"):
		_ka27_heli.call("command_spot_or_stow_deck")
	elif _ka27_heli.has_method("command_toggle_sortie"):
		_ka27_heli.call("command_toggle_sortie")


func command_launch_or_land_ka27() -> void:
	if _ka27_heli == null or not is_instance_valid(_ka27_heli):
		return
	if _ka27_heli.has_method("command_launch_or_land_flight"):
		_ka27_heli.call("command_launch_or_land_flight")
	elif _ka27_heli.has_method("command_toggle_sortie"):
		_ka27_heli.call("command_toggle_sortie")


func bind_ship_boat(boat: Node3D) -> void:
	_ship_boat = boat
	if _ship_boat != null and is_instance_valid(_ship_boat) and _ship_boat.has_method("bind_carrier"):
		_ship_boat.call("bind_carrier", self)


func get_ship_boat() -> Node3D:
	return _ship_boat


func _resolve_boat_state_name() -> String:
	if _ship_boat == null or not is_instance_valid(_ship_boat):
		return "stowed_in_bay"
	if _ship_boat.has_method("get_boat_state_name"):
		return String(_ship_boat.call("get_boat_state_name"))
	if _ship_boat.has_method("get_boat_state"):
		var raw_v: Variant = _ship_boat.call("get_boat_state")
		if raw_v is int:
			match int(raw_v):
				0: return "stowed_in_bay"
				1: return "launching"
				2: return "deployed_water"
				3: return "recovering"
		elif raw_v is String:
			return raw_v as String
	return "stowed_in_bay"


func command_toggle_ship_boat() -> void:
	if _ship_boat == null or not is_instance_valid(_ship_boat):
		_ship_boat = get_tree().get_first_node_in_group("hq179_boat") as Node3D
	if _cached_player == null or not is_instance_valid(_cached_player):
		_cached_player = get_tree().get_first_node_in_group("player") as Node3D
	if _ship_boat == null or not is_instance_valid(_ship_boat):
		announcement_requested.emit("[HQ-179] Xuồng cao tốc HQ-179-01 chưa sẵn sàng.")
		return
	var st: String = _resolve_boat_state_name()
	if st == "stowed_in_bay":
		if _ship_boat.has_method("request_launch_from_bay"):
			_ship_boat.call("request_launch_from_bay")
			announcement_requested.emit("[HQ-179] Mở cửa khoang tàng hình mạn trái · Hạ xuồng cao tốc HQ-179-01!")
	elif st == "deployed_water":
		if _ship_boat.has_method("can_hoist_now") and bool(_ship_boat.call("can_hoist_now")):
			if _ship_boat.has_method("request_recover_to_bay"):
				_ship_boat.call("request_recover_to_bay")
				announcement_requested.emit("[HQ-179] Đang cẩu thu hồi xuồng cao tốc HQ-179-01 về khoang mạn trái!")
		else:
			announcement_requested.emit("[HQ-179] Đưa xuồng HQ-179-01 lại gần mạn trái (< 20m) để cẩu thu hồi.")
	else:
		announcement_requested.emit("[HQ-179] Cần cẩu xuồng HQ-179-01 đang vận hành.")


# Manual & Helicopter Hangar Door Control + Boat Bay / Davit Hooks
func _is_ka27_crossing_hangar_threshold() -> bool:
	if _ka27_heli == null or not is_instance_valid(_ka27_heli) or _hull_root == null:
		return false
	var hl: Vector3
	if _ka27_heli.has_method("get_world_footprint_local"):
		var fp_v: Variant = _ka27_heli.call("get_world_footprint_local")
		hl = fp_v as Vector3 if fp_v is Vector3 else _hull_root.to_local(_ka27_heli.global_position)
	else:
		hl = _hull_root.to_local(_ka27_heli.global_position)
	if hl.y > 11.2 or hl.y < 3.5:
		return false
	return hl.z >= 42.0 and hl.z <= 52.5


func _apply_hangar_door_visual() -> void:
	if _hangar_door_pivot != null and is_instance_valid(_hangar_door_pivot):
		_hangar_door_pivot.scale.y = lerpf(1.0, HANGAR_DOOR_OPEN_SCALE_Y, _hangar_open_curr)


func toggle_hangar_door() -> bool:
	return set_hangar_door_manual(not _hangar_door_manual_open)


func set_hangar_door_manual(open: bool) -> bool:
	if not open and _is_ka27_crossing_hangar_threshold():
		announcement_requested.emit("[HQ-179] Không thể đóng cửa hầm — trực thăng Ka-27PL đang di chuyển qua ngưỡng cửa!")
		return false
	_hangar_door_manual_open = open
	if open:
		announcement_requested.emit("[HQ-179] Đang mở cửa cuốn thủy lực hầm trực thăng Ka-27PL.")
	elif _hangar_door_heli_req:
		announcement_requested.emit("[HQ-179] Đã tắt giữ mở thủ công — cửa hầm sẽ tự đóng sau khi Ka-27PL hoàn tất cơ động.")
	elif _is_commander_inside_hangar():
		announcement_requested.emit("[HQ-179] Đã chọn đóng cửa hầm — cửa sẽ tự hạ kín ngay khi Thủ Trưởng bước ra sàn đáp.")
	else:
		announcement_requested.emit("[HQ-179] Đang đóng kín cửa cuốn hầm trực thăng đuôi tàu.")
	return true


func is_hangar_door_manual_open() -> bool:
	return _hangar_door_manual_open


func set_hangar_door_heli_request(open: bool) -> void:
	_hangar_door_heli_req = open


func set_hangar_door_open(open_door: bool) -> void:
	set_hangar_door_heli_request(open_door)


func get_hangar_door_open_amount() -> float:
	return _hangar_open_curr


func is_hangar_door_clear() -> bool:
	return _hangar_open_curr >= HANGAR_DOOR_CLEAR_THRESHOLD


func set_boat_bay_open(open_door: bool) -> void:
	_boat_bay_open_target = 1.0 if open_door else 0.0


func set_boat_davit_deployed(deployed: bool) -> void:
	_boat_davit_target = 1.0 if deployed else 0.0


func get_helideck_pad_local() -> Vector3:
	return _helideck_pad_local


func get_hangar_stow_local() -> Vector3:
	return _hangar_stow_local


func get_boat_bay_stow_local() -> Vector3:
	return _boat_bay_stow_local


func get_boat_outboard_local() -> Vector3:
	return _boat_outboard_local


func get_world_velocity() -> Vector3:
	return _world_vel


func get_hull_world_transform() -> Transform3D:
	if _hull_root != null and is_instance_valid(_hull_root):
		return _hull_root.global_transform
	return global_transform


func get_drone_carrier_profile() -> Dictionary:
	return {
		"label": "HQ-179",
		"orbit_radius": 88.0,
		"orbit_alt": 32.0,
		"panoramic_radius": 115.0,
		"panoramic_alt": 42.0,
		"rth_min_transit_y": 42.0,
		"launch_min_local_y": 12.8,
		"open_aft_z": 48.5,
		"hover_inherit_radius": 84.0,
	}


func _is_ka27_occupying_helideck() -> bool:
	if _ka27_heli == null or not is_instance_valid(_ka27_heli):
		return false
	if _ka27_heli.has_method("is_on_helideck_pad") and bool(_ka27_heli.call("is_on_helideck_pad")):
		return true
	if _ka27_heli.has_method("get_state"):
		var kst: String = String(_ka27_heli.call("get_state"))
		if (
			kst == "deck_spotted_ready"
			or kst == "taxi_out_to_pad"
			or kst == "taxi_out"
			or kst == "taxi_in_to_hangar"
			or kst == "spool_up"
			or kst == "takeoff"
			or kst == "landing_descend"
		):
			return true
	return false


func _is_open_sky_deck_pos(p: Vector3) -> bool:
	if _compute_is_inside_seamless_interior(p):
		return false
	# 1. Bow gun & 48-cell VLS foredeck (clear of superstructure & forward stairs)
	if p.y >= 5.0 and p.y <= 7.0 and p.z <= -16.8:
		return true
	# 2. Aft helideck (clear of hangar doorway roof & Ka-27PL rotor disc when occupying pad)
	if p.y >= 5.0 and p.y <= 7.0 and p.z >= 48.5:
		if not _is_ka27_occupying_helideck():
			return true
		var d_pad := Vector2(p.x - _helideck_pad_local.x, p.z - _helideck_pad_local.z).length()
		return d_pad >= 8.2
	# 3. Unobstructed Bridge Observation Wings & Upper Stairhead Landings (strictly outboard of Glass Bridge roof!)
	if p.y >= 12.1 and absf(p.x) >= 5.35 and p.z >= -10.75 and p.z <= -5.80:
		return true
	# 4. 01-Level Observation Galleries & Aft Hangar Roof Scenic Overlook
	if p.y >= 11.0 and p.y < 12.1:
		if absf(p.x) >= 5.20 and p.z >= -4.50 and p.z <= 39.20:
			return true
		if absf(p.x) >= 2.00 and p.z >= 37.60 and p.z <= 46.35:
			return true
	return false


func get_drone_launch_local_pad() -> Vector3:
	if _cam_mode == CamMode.DECK_WALK and _is_open_sky_deck_pos(_walk_local_pos):
		return _walk_local_pos + Vector3(0.0, 1.55, 0.0)
	if _is_ka27_occupying_helideck():
		return DRONE_BRIDGE_WING_PAD_LOCAL
	return DRONE_HELIDECK_PAD_LOCAL


func is_drone_remote_paused() -> bool:
	return _drone_remote_paused


func set_drone_remote_handover(active: bool) -> void:
	if active:
		if _drone_remote_paused:
			return
		if _binoculars_active:
			set_binoculars_view(false)
		exit_cic_live_cam()
		_cancel_missile_chase_cam_if_needed()
		_pre_drone_cam_mode = _cam_mode
		_touch_sprint_active = false
		_is_sprinting_now = false
		if _mouse_dragging:
			_mouse_dragging = false
			if GameState != null and GameState.has_method("release_mouse_capture"):
				GameState.release_mouse_capture()
		_touch_move = Vector2.ZERO
		_touch_drag_id = -1
		_pinch_touches.clear()
		_pinch_prev_dist = 0.0
		_kb_rudder_active = false
		_drone_remote_paused = true
		_sync_seamless_interior_state(0.0)

		# Hand over bridge watch to First Officer AI without breaking active Autopilot or underway speed!
		var spd_mps: float = _hydro.surge_mps if _hydro != null else 0.0
		if _autopilot_mode != "manual":
			_xo_temp_hold_active = false
		elif not is_berthed_at_home_pier() and (absf(_eot_norm) > 0.05 or absf(spd_mps) > 0.6):
			_xo_temp_hold_active = true
			if absf(_eot_norm) > 0.05:
				_xo_hold_eot = _eot_norm
			else:
				_xo_hold_eot = clampf(spd_mps / 15.2, -0.5, 1.0)
			_xo_hold_yaw = _yaw
		else:
			_xo_temp_hold_active = false
			_rudder_cmd = 0.0

		for c: Camera3D in [_orbit_cam, _bridge_cam, _walk_cam]:
			if c != null and is_instance_valid(c):
				c.current = false
		_update_deck_walk_prompt_ui()
		_update_bridge_watch_visibility()
	else:
		if not _drone_remote_paused:
			return
		_drone_remote_paused = false
		_xo_temp_hold_active = false
		_cam_mode = _pre_drone_cam_mode
		if _autopilot_mode == "manual":
			_rudder_cmd = 0.0
		if _is_controlled and not _suspended_for_interior:
			_activate_current_camera()
			_sync_seamless_interior_state(0.0)
			_sync_player_onboard_transform()
			if _cam_mode == CamMode.DECK_WALK:
				_scan_deck_walk_interact_prompts()
		_update_deck_walk_prompt_ui()
		_update_bridge_watch_visibility()


# ==============================================================================
# NAVIGATION & AUTOPILOT (GPS, PATROL, PD-DAMPED RETURN TO OUTER FRIGATE PIER)
# ==============================================================================

func start_gps_autopilot(dest_xz: Vector2, label: String = "", silent: bool = false) -> void:
	var from_xz := Vector2(global_position.x, global_position.z)
	var clamped_dst: Vector2 = dest_xz
	if OceanPhysics != null and OceanPhysics.has_method("clamp_marine_destination"):
		clamped_dst = OceanPhysics.clamp_marine_destination(dest_xz, false)
	if OceanPhysics != null and OceanPhysics.has_method("build_safe_marine_route"):
		_ap_waypoints = OceanPhysics.build_safe_marine_route(from_xz, clamped_dst, false)
	else:
		_ap_waypoints = PackedVector2Array([clamped_dst])
	_ap_wp_idx = 0
	_rth_stage = 0
	_rth_stage1_step = 0
	_rth_stage1_aligning = false
	_ap_stall_timer = 0.0
	_ap_stall_anchor = from_xz
	_ap_collision_frames = 0
	_ap_unstick_timer = 0.0
	_ap_hit_this_frame = false
	_ap_thruster_active = false
	_ap_dest_label = label if not label.is_empty() else "(%.0f, %.0f)" % [clamped_dst.x, clamped_dst.y]
	_ap_speed_frac = 0.86
	_ap_silent = silent
	var changed: bool = (_autopilot_mode != "gps")
	_autopilot_mode = "gps"
	if changed or not silent:
		autopilot_status_changed.emit(_autopilot_mode)
	if not silent:
		announcement_requested.emit("[HQ-179] Tự lái GPS -> %s (%d điểm chuyển hướng an toàn)." % [_ap_dest_label, _ap_waypoints.size()])


func command_goto_world_xz(target_xz: Vector2, speed_frac: float = 0.85, label: String = "") -> void:
	var clamped_dst: Vector2 = target_xz
	if OceanPhysics != null and OceanPhysics.has_method("clamp_marine_destination"):
		clamped_dst = OceanPhysics.clamp_marine_destination(target_xz, false)
	var eff_speed: float = clampf(speed_frac, 0.25, 0.92)
	if _autopilot_mode == "gps" and not _ap_waypoints.is_empty() and _ap_wp_idx < _ap_waypoints.size():
		var cur_end: Vector2 = _ap_waypoints[_ap_waypoints.size() - 1]
		if cur_end.distance_to(clamped_dst) < 28.0:
			_ap_speed_frac = eff_speed
			return
	start_gps_autopilot(clamped_dst, label, not _is_controlled)
	_ap_speed_frac = eff_speed


func start_autopilot_patrol() -> void:
	_autopilot_mode = "patrol"
	_rth_stage = 0
	_rth_stage1_step = 0
	_rth_stage1_aligning = false
	_ap_stall_timer = 0.0
	_ap_stall_anchor = Vector2(global_position.x, global_position.z)
	_ap_collision_frames = 0
	_ap_unstick_timer = 0.0
	_ap_hit_this_frame = false
	_ap_thruster_active = false
	# Pick nearest upcoming patrol point
	var cur := Vector2(global_position.x, global_position.z)
	var best_i: int = 0
	var best_d: float = 1e12
	for i: int in range(_patrol_loop.size()):
		var d: float = cur.distance_to(_patrol_loop[i])
		if d < best_d:
			best_d = d
			best_i = i
	_patrol_idx = (best_i + 1) % _patrol_loop.size()
	autopilot_status_changed.emit(_autopilot_mode)
	announcement_requested.emit("[HQ-179] Kích hoạt Tự Lái Tuần Tra Biển Đông quanh quần đảo Trường Sa!")


static func _calc_route_length(start_xz: Vector2, pts: Array[Vector2]) -> float:
	var total: float = 0.0
	var prev: Vector2 = start_xz
	for p: Vector2 in pts:
		total += prev.distance_to(p)
		prev = p
	return total


func command_return_to_harbor(toggle_cancel: bool = false) -> void:
	if toggle_cancel and _autopilot_mode == "rth":
		stop_autopilot()
		announcement_requested.emit("[HQ-179] Đã hủy hành trình về cảng, chuyển về Lái Tay (CODAG).")
		return

	var tree := get_tree()
	if tree != null:
		var fleet_mgr := tree.get_first_node_in_group("fleet_command_manager")
		if fleet_mgr != null and fleet_mgr.has_method("clear_ship_orders"):
			fleet_mgr.call("clear_ship_orders", "hq179")

	var from_xz := Vector2(global_position.x, global_position.z)
	_rth_stage1_step = 0
	_rth_stage1_aligning = false
	_ap_stall_timer = 0.0
	_ap_stall_anchor = from_xz
	_ap_collision_frames = 0
	_ap_unstick_timer = 0.0
	_ap_hit_this_frame = false
	_ap_thruster_active = false

	# Already parallel in the lateral-slide corridor east of berth (facing South, < 0.08 rad matching physics bypass!) -> enter Stage 2 directly
	if (
		from_xz.x >= HOME_BERTH_POS.x - 0.5
		and from_xz.x <= 502.0
		and absf(from_xz.y - HOME_BERTH_POS.z) <= 20.0
		and absf(angle_difference(_yaw, HOME_BERTH_YAW)) < 0.08
	):
		_ap_waypoints = PackedVector2Array()
		_ap_wp_idx = 0
		_rth_from_north = false
		_rth_stage = 2
		_eot_norm = 0.0
		_rudder_cmd = 0.0
		if _hydro != null:
			_hydro.reset_motion(false)
	elif from_xz.x < 415.0 and from_xz.x >= 18.0 and from_xz.y >= -115.0 and from_xz.y < -12.0:
		# Escaping North CQ Cove -> exit East around Outer Frigate Pier to RTH_NORTH_ENTRY
		_ap_waypoints = PackedVector2Array([Vector2(510.0, -52.0), RTH_NORTH_ENTRY])
		_ap_wp_idx = 0
		_rth_from_north = true
		_rth_stage = 0
	elif from_xz.x >= 428.0 and from_xz.x <= 620.0 and from_xz.y >= -150.0 and from_xz.y <= 250.0:
		# Already inside the local deep-water corridor east of HQ-179 pier -> skip Stage 0 open-sea routing!
		var stage1_wps := PackedVector2Array()
		if from_xz.x < 486.0:
			var fwd_init := Vector2(-sin(_yaw), -cos(_yaw))
			var sep_z: float = clampf(from_xz.y + (30.0 if (from_xz.x < 460.0 and fwd_init.y > 0.35 and from_xz.y >= 110.0) else 0.0), -40.0, 185.0)
			var sep_pt := Vector2(496.0, sep_z)
			if sep_pt.distance_to(RTH_STAGING_POS) > 18.0:
				stage1_wps.append(sep_pt)
		stage1_wps.append(RTH_STAGING_POS)
		_ap_waypoints = stage1_wps
		_ap_wp_idx = 0
		_rth_from_north = (from_xz.y < 0.0)
		_rth_stage = 1
	else:
		# Open sea: pick North vs South entry by actual route length (never blind from_xz.y < 10.0!)
		var route_south: Array[Vector2] = []
		var route_north: Array[Vector2] = []
		if OceanPhysics != null and OceanPhysics.has_method("build_safe_marine_route"):
			route_south = OceanPhysics.build_safe_marine_route(from_xz, RTH_SOUTH_ENTRY, false)
			route_north = OceanPhysics.build_safe_marine_route(from_xz, RTH_NORTH_ENTRY, false)
		if route_south.is_empty():
			route_south = [RTH_SOUTH_ENTRY]
		if route_north.is_empty():
			route_north = [RTH_NORTH_ENTRY]
		var len_south: float = _calc_route_length(from_xz, route_south) + RTH_SOUTH_ENTRY.distance_to(RTH_STAGING_POS)
		var north_mid := Vector2(496.0, -40.0)
		var len_north: float = _calc_route_length(from_xz, route_north) + RTH_NORTH_ENTRY.distance_to(north_mid) + north_mid.distance_to(RTH_STAGING_POS)
		var prefer_north_zone: bool = (from_xz.x >= 320.0 and from_xz.y < -40.0) or (from_xz.y < -380.0)
		_rth_from_north = prefer_north_zone and (len_north <= len_south + 35.0)
		var chosen_route: Array[Vector2] = route_north if _rth_from_north else route_south
		var packed := PackedVector2Array()
		for wp: Vector2 in chosen_route:
			packed.append(wp)
		_ap_waypoints = packed
		_ap_wp_idx = 0
		_rth_stage = 0

	_autopilot_mode = "rth"
	_ap_dest_label = "Cầu Cảng Kỳ Hạm HQ-179"
	autopilot_status_changed.emit(_autopilot_mode)
	announcement_requested.emit("[HQ-179] Hành trình cập Cầu Cảng Kỳ Hạm HQ-179 (xoay hướng ngoài khơi, đẩy ngang song song 0 độ quét mũi).")


func stop_autopilot() -> void:
	if _autopilot_mode == "manual":
		return
	_autopilot_mode = "manual"
	_ap_waypoints = PackedVector2Array()
	_ap_wp_idx = 0
	_rth_stage = 0
	_rth_stage1_step = 0
	_rth_stage1_aligning = false
	_ap_thruster_active = false
	_ap_stall_timer = 0.0
	_ap_collision_frames = 0
	_ap_unstick_timer = 0.0
	_ap_hit_this_frame = false
	autopilot_status_changed.emit(_autopilot_mode)


func toggle_autopilot_patrol() -> void:
	if _autopilot_mode == "manual":
		start_autopilot_patrol()
	else:
		stop_autopilot()
		announcement_requested.emit("[HQ-179] Đã chuyển về chế độ Lái Tay (CODAG).")


func is_autopilot_active() -> bool:
	return _autopilot_mode != "manual"


func is_rth_active() -> bool:
	return _autopilot_mode == "rth"


func get_active_route_xz() -> PackedVector2Array:
	_ap_route_cache.clear()
	if _autopilot_mode == "manual":
		return _ap_route_cache
	if _autopilot_mode == "gps":
		for i: int in range(_ap_wp_idx, _ap_waypoints.size()):
			_ap_route_cache.append(_ap_waypoints[i])
		return _ap_route_cache
	if _autopilot_mode == "patrol":
		var n: int = _patrol_loop.size()
		for k: int in range(n):
			_ap_route_cache.append(_patrol_loop[(_patrol_idx + k) % n])
		return _ap_route_cache
	if _autopilot_mode == "rth":
		var berth_xz := Vector2(HOME_BERTH_POS.x, HOME_BERTH_POS.z)
		if _rth_stage == 0:
			for i: int in range(_ap_wp_idx, _ap_waypoints.size()):
				_ap_route_cache.append(_ap_waypoints[i])
			if _rth_from_north:
				_ap_route_cache.append(Vector2(496.0, -40.0))
			_ap_route_cache.append(RTH_STAGING_POS)
			_ap_route_cache.append(berth_xz)
		elif _rth_stage == 1:
			if not _rth_stage1_aligning:
				for i: int in range(_ap_wp_idx, _ap_waypoints.size()):
					_ap_route_cache.append(_ap_waypoints[i])
				if _ap_route_cache.is_empty() or _ap_route_cache[_ap_route_cache.size() - 1].distance_to(RTH_STAGING_POS) > 2.0:
					_ap_route_cache.append(RTH_STAGING_POS)
			else:
				_ap_route_cache.append(RTH_STAGING_POS)
			_ap_route_cache.append(berth_xz)
		else:
			_ap_route_cache.append(berth_xz)
		return _ap_route_cache
	return _ap_route_cache


func get_autopilot_mode() -> String:
	return _autopilot_mode


func _get_autopilot_label() -> String:
	match _autopilot_mode:
		"gps":
			return "GPS"
		"patrol":
			return "Tuần Tra"
		"rth":
			return "Về Cảng"
		_:
			return "Lái Tay"


# ==============================================================================
# 6 LIVE SHIPBORNE WEAPON SYSTEMS (0 DYNAMIC LIGHTS, 0 PER-FRAME ALLOCS)
# ==============================================================================

func set_active_weapon(weapon_id: String) -> void:
	_active_weapon = weapon_id


func get_active_weapon() -> String:
	return _active_weapon


func set_missile_chase_cam_enabled(enabled: bool) -> void:
	_chase_cam_enabled = enabled


func is_missile_chase_cam_enabled() -> bool:
	return _chase_cam_enabled


func toggle_missile_chase_cam() -> bool:
	_chase_cam_enabled = not _chase_cam_enabled
	return _chase_cam_enabled


func fire_active_weapon() -> bool:
	match _active_weapon:
		"oniks":
			return fire_uksk_oniks(Vector3.INF, _chase_cam_enabled)
		"kalibr":
			return fire_uksk_kalibr(Vector3.INF, _chase_cam_enabled)
		"9m96e2":
			return fire_redut_sam("9m96e2", "", Vector3.INF, _chase_cam_enabled)
		"9m96d":
			return fire_redut_sam("9m96d", "", Vector3.INF, _chase_cam_enabled)
		"ciws":
			return fire_palash_ciws(Vector3.INF)
		"torp":
			return fire_paket_torpedo("auto")
		_:
			return fire_130mm_gun(Vector3.INF)


func fire_uksk_oniks(target_pos: Vector3 = Vector3.INF, chase_cam: bool = false) -> bool:
	_active_weapon = "oniks"
	if _ammo_oniks <= 0:
		announcement_requested.emit("[HQ-179] Hết đạn tên lửa chống hạm P-800 Oniks (0/%d). Cập Cầu Cảng HQ-179 để tiếp đạn." % MAX_AMMO_ONIKS)
		return false
	if _cd_vls > 0.0:
		return false
	var sim: Node = _resolve_missile_sim()
	if sim == null or not sim.has_method("launch_ship_vls_missile"):
		announcement_requested.emit("[HQ-179] Hệ thống điều khiển hỏa lực VLS chưa sẵn sàng.")
		return false

	var cell_idx: int = _cursor_oniks % MAX_AMMO_ONIKS
	var launch_xf: Transform3D = _get_vls_cell_world_xf(_uksk_cell_origins, cell_idx, Vector3(0.0, 5.55, -24.5))
	var resolved: Dictionary = _resolve_sea_target(target_pos, 1250.0)
	var tgt: Vector3 = resolved["pos"] as Vector3
	var tid: String = String(resolved["id"])

	var slot: int = int(sim.call("launch_ship_vls_missile", launch_xf, "oniks", tgt, tid, "HQ-179 Đinh Tiên Hoàng", chase_cam))
	if slot < 0:
		announcement_requested.emit("[HQ-179] Đường bay tên lửa đang đầy, chờ 1 giây để phóng tiếp!")
		return false

	_open_uksk_lid(cell_idx)
	_ammo_oniks -= 1
	_cursor_oniks = (_cursor_oniks + 1) % MAX_AMMO_ONIKS
	_cd_vls = 0.75
	weapon_fired.emit("oniks", _ammo_oniks)
	return true


func fire_uksk_kalibr(target_pos: Vector3 = Vector3.INF, chase_cam: bool = false) -> bool:
	_active_weapon = "kalibr"
	if _ammo_kalibr <= 0:
		announcement_requested.emit("[HQ-179] Hết đạn tên lửa hành trình Kalibr-NK (0/%d). Cập Cầu Cảng HQ-179 để tiếp đạn." % MAX_AMMO_KALIBR)
		return false
	if _cd_vls > 0.0:
		return false
	var sim: Node = _resolve_missile_sim()
	if sim == null or not sim.has_method("launch_ship_vls_missile"):
		announcement_requested.emit("[HQ-179] Hệ thống điều khiển hỏa lực VLS chưa sẵn sàng.")
		return false

	var cell_idx: int = 8 + (_cursor_kalibr % MAX_AMMO_KALIBR)
	var launch_xf: Transform3D = _get_vls_cell_world_xf(_uksk_cell_origins, cell_idx, Vector3(0.0, 5.55, -28.0))
	var resolved: Dictionary = _resolve_kalibr_target(target_pos)
	var tgt: Vector3 = resolved["pos"] as Vector3
	var tid: String = String(resolved["id"])

	var slot: int = int(sim.call("launch_ship_vls_missile", launch_xf, "kalibr", tgt, tid, "HQ-179 Đinh Tiên Hoàng", chase_cam))
	if slot < 0:
		announcement_requested.emit("[HQ-179] Đường bay tên lửa đang đầy, chờ 1 giây để phóng tiếp!")
		return false

	_open_uksk_lid(cell_idx)
	_ammo_kalibr -= 1
	_cursor_kalibr = (_cursor_kalibr + 1) % MAX_AMMO_KALIBR
	_cd_vls = 0.80
	weapon_fired.emit("kalibr", _ammo_kalibr)
	return true


func fire_redut_sam(variant: String = "9m96e2", target_id: String = "", target_pos: Vector3 = Vector3.INF, chase_cam: bool = false) -> bool:
	var prof: String = "9m96d" if variant.to_lower() == "9m96d" else "9m96e2"
	_active_weapon = prof
	if prof == "9m96e2" and _ammo_9m96e2 <= 0:
		announcement_requested.emit("[HQ-179] Hết đạn phòng không tầm trung 9M96E2 (0/%d)." % MAX_AMMO_9M96E2)
		return false
	if prof == "9m96d" and _ammo_9m96d <= 0:
		announcement_requested.emit("[HQ-179] Hết đạn phòng không tầm xa 9M96D (0/%d)." % MAX_AMMO_9M96D)
		return false
	if _cd_vls > 0.0:
		return false
	var sim: Node = _resolve_missile_sim()
	if sim == null or not sim.has_method("launch_ship_vls_missile"):
		announcement_requested.emit("[HQ-179] Hệ thống điều khiển hỏa lực Redut chưa sẵn sàng.")
		return false

	var cell_idx: int = (_cursor_9m96e2 % MAX_AMMO_9M96E2) if prof == "9m96e2" else (16 + (_cursor_9m96d % MAX_AMMO_9M96D))
	var launch_xf: Transform3D = _get_vls_cell_world_xf(_redut_cell_origins, cell_idx, Vector3(0.0, 5.55, -34.0))
	var resolved: Dictionary = _resolve_air_target(target_id, target_pos)
	var tgt: Vector3 = resolved["pos"] as Vector3
	var tid: String = String(resolved["id"])

	var slot: int = int(sim.call("launch_ship_vls_missile", launch_xf, prof, tgt, tid, "HQ-179 Đinh Tiên Hoàng", chase_cam))
	if slot < 0:
		announcement_requested.emit("[HQ-179] Quỹ đạo đánh chặn đang đầy, chờ 1 giây để phóng tiếp!")
		return false

	_open_redut_lid(cell_idx)
	var left_ammo: int = 0
	if prof == "9m96e2":
		_ammo_9m96e2 -= 1
		_cursor_9m96e2 = (_cursor_9m96e2 + 1) % MAX_AMMO_9M96E2
		left_ammo = _ammo_9m96e2
	else:
		_ammo_9m96d -= 1
		_cursor_9m96d = (_cursor_9m96d + 1) % MAX_AMMO_9M96D
		left_ammo = _ammo_9m96d
	_cd_vls = 0.65
	weapon_fired.emit(prof, left_ammo)
	return true


func fire_130mm_gun(target_pos: Vector3 = Vector3.INF) -> bool:
	_active_weapon = "130mm"
	if _ammo_130mm <= 0:
		announcement_requested.emit("[HQ-179] Hết đạn pháo hạm A-192M 130mm (0/%d)." % MAX_AMMO_130MM)
		return false
	if _cd_130mm > 0.0:
		return false

	var resolved: Dictionary = _resolve_gun_target(target_pos)
	var tgt: Vector3 = resolved["pos"] as Vector3
	var tgt_id: String = String(resolved.get("id", ""))
	var tgt_vel: Vector3 = resolved.get("vel", Vector3.ZERO) as Vector3
	var is_shore_tgt: bool = bool(resolved["is_shore"])

	# Ballistic lead prediction for moving surface targets (v0 = 310 m/s, g = 28 m/s^2)
	var v0: float = 310.0
	var g_eff: float = 28.0
	var muzzle_w: Vector3 = _gun130_muzzle.global_position if (_gun130_muzzle != null and is_instance_valid(_gun130_muzzle)) else _hull_root.to_global(Vector3(0.0, 6.9, -56.5))
	var base_w: Vector3 = _gun130_turret_pivot.global_position if (_gun130_turret_pivot != null and is_instance_valid(_gun130_turret_pivot)) else _hull_root.to_global(Vector3(0.0, 5.5, -48.5))
	var aim_pos: Vector3 = tgt
	if not is_shore_tgt and tgt_vel.length_squared() > 0.25:
		var est_hdist: float = Vector2(tgt.x - muzzle_w.x, tgt.z - muzzle_w.z).length()
		var lead_t: float = clampf(est_hdist / v0, 0.15, 6.5) * 0.92
		aim_pos = Vector3(tgt.x + tgt_vel.x * lead_t, tgt.y, tgt.z + tgt_vel.z * lead_t)

	# Slew turret & clamp firing azimuth strictly to physical +-2.35 rad stop (NEVER shoot backward through Glass Bridge!)
	var rel_local: Vector3 = _hull_root.global_basis.inverse() * (aim_pos - base_w)
	var horiz_d: float = maxf(25.0, Vector2(rel_local.x, rel_local.z).length())
	var raw_az: float = atan2(-rel_local.x, -rel_local.z)
	var clamped_az: float = clampf(raw_az, -2.35, 2.35)
	_gun130_yaw_tgt = clamped_az

	var dy: float = aim_pos.y - muzzle_w.y
	var flight_t: float = clampf(horiz_d / v0, 0.25, 9.5)
	var vy: float = (dy + 0.5 * g_eff * flight_t * flight_t) / flight_t
	var elev_rad: float = clampf(atan2(vy, v0), -0.06, 0.88)
	_gun130_pitch_tgt = elev_rad

	# Snap partially toward aim immediately so shell leaves muzzle convincingly (lerpf keeps slew over the bow, never wrapping through Glass Bridge!)
	_gun130_yaw_curr = clampf(lerpf(_gun130_yaw_curr, _gun130_yaw_tgt, 0.65), -2.35, 2.35)
	_gun130_pitch_curr = lerpf(_gun130_pitch_curr, _gun130_pitch_tgt, 0.65)
	_apply_gun130_transforms()
	muzzle_w = _gun130_muzzle.global_position if (_gun130_muzzle != null and is_instance_valid(_gun130_muzzle)) else muzzle_w

	# Compute world horizontal launch direction strictly respecting the +-2.35 rad turret traverse limit!
	var dir_xz: Vector3
	var muzzle_rel_local: Vector3 = _hull_root.global_basis.inverse() * (aim_pos - muzzle_w)
	var muzzle_raw_az: float = atan2(-muzzle_rel_local.x, -muzzle_rel_local.z)
	if absf(raw_az) <= 2.35 and absf(muzzle_raw_az) <= 2.35:
		var d_xz := Vector3(aim_pos.x - muzzle_w.x, 0.0, aim_pos.z - muzzle_w.z)
		dir_xz = d_xz.normalized() if d_xz.length_squared() > 1.0 else (-_hull_root.global_basis.z)
	else:
		var clamped_local_dir := Vector3(-sin(clamped_az), 0.0, -cos(clamped_az))
		var world_dir := _hull_root.global_basis * clamped_local_dir
		world_dir.y = 0.0
		dir_xz = world_dir.normalized() if world_dir.length_squared() > 0.001 else (-_hull_root.global_basis.z)
	var shell_vel: Vector3 = dir_xz * v0 + Vector3(0.0, vy, 0.0)

	# [M8] Verify a free pooled shell slot BEFORE consuming ammo, triggering recoil/flash, or playing fire SFX!
	var chosen_shell: Dictionary = {}
	for sh: Dictionary in _shells_pool:
		if not bool(sh["active"]):
			chosen_shell = sh
			break
	if chosen_shell.is_empty():
		return false

	chosen_shell["active"] = true
	chosen_shell["pos"] = muzzle_w
	chosen_shell["prev_pos"] = muzzle_w
	chosen_shell["vel"] = shell_vel
	chosen_shell["age"] = 0.0
	chosen_shell["max_age"] = flight_t + 1.8
	chosen_shell["target_shore"] = is_shore_tgt
	chosen_shell["target_id"] = tgt_id

	_gun130_recoil = 1.0
	_gun130_flash_t = 0.16
	_ammo_130mm -= 1
	_cd_130mm = 1.35
	if AudioManager != null and AudioManager.has_method("play_cannon_76mm"):
		AudioManager.play_cannon_76mm()
	var ex_dir: Node = _resolve_exercise_dir()
	if ex_dir != null and ex_dir.has_method("is_exercise_active") and bool(ex_dir.call("is_exercise_active")) and ex_dir.has_method("register_shot_fired"):
		ex_dir.call("register_shot_fired", "Pháo A-192M 130mm", "HQ-179 Đinh Tiên Hoàng")
	weapon_fired.emit("130mm", _ammo_130mm)
	return true


func fire_palash_ciws(target_pos: Vector3 = Vector3.INF) -> bool:
	_active_weapon = "ciws"
	if _ammo_ciws <= 0:
		announcement_requested.emit("[HQ-179] Hết cơ số đạn pháo phòng thủ tầm gần Palash CIWS (0/%d)." % MAX_AMMO_CIWS)
		return false
	if _cd_ciws > 0.0:
		return false

	var tgt: Vector3 = target_pos
	var tgt_id: String = ""
	var air_res: Dictionary = _resolve_air_target("", target_pos)
	var air_id: String = String(air_res.get("id", ""))
	if not tgt.is_finite():
		if not air_id.is_empty():
			tgt = air_res["pos"] as Vector3
			tgt_id = air_id
		else:
			var sea_res: Dictionary = _resolve_sea_target(Vector3.INF, 420.0)
			tgt = sea_res["pos"] as Vector3
			tgt.y = maxf(tgt.y, 18.0)
	else:
		tgt = air_res["pos"] as Vector3
		tgt_id = air_id

	var rel_local: Vector3 = _hull_root.to_local(tgt)
	_ciws_use_port = (rel_local.x <= 80.0)
	_ciws_use_stbd = (rel_local.x >= -80.0)
	if not _ciws_use_port and not _ciws_use_stbd:
		_ciws_use_port = true
		_ciws_use_stbd = true

	var yaw_port: float = atan2(-(rel_local.x + 4.45), -(rel_local.z - 35.80))
	var yaw_stbd: float = atan2(-(rel_local.x - 4.45), -(rel_local.z - 35.80))
	_ciws_port_yaw_tgt = yaw_port
	_ciws_stbd_yaw_tgt = yaw_stbd
	_ciws_burst_target = tgt
	_ciws_target_id = tgt_id
	_ciws_burst_timer = 1.15
	_ciws_emit_accum = 0.0
	_ciws_hit_accum = 0.28

	_ammo_ciws -= 1
	_cd_ciws = 1.65
	if _ciws_audio != null and is_instance_valid(_ciws_audio):
		_ciws_audio.play()
	var ex_dir_c: Node = _resolve_exercise_dir()
	if ex_dir_c != null and ex_dir_c.has_method("is_exercise_active") and bool(ex_dir_c.call("is_exercise_active")) and ex_dir_c.has_method("register_shot_fired"):
		ex_dir_c.call("register_shot_fired", "Palash CIWS 30mm", "HQ-179 Đinh Tiên Hoàng")
	weapon_fired.emit("ciws", _ammo_ciws)
	announcement_requested.emit("[HQ-179] Khai hỏa tổ hợp phòng thủ tầm gần Palash CIWS 30mm! (Còn %d loạt)" % _ammo_ciws)
	return true


func fire_paket_torpedo(side: String = "auto") -> bool:
	_active_weapon = "torp"
	var total_left: int = _ammo_torp_port + _ammo_torp_stbd
	if total_left <= 0:
		announcement_requested.emit("[HQ-179] Hết ngư lôi Paket-NK 324mm (0/%d)." % MAX_AMMO_TORP)
		return false
	if _cd_torp > 0.0:
		return false

	var resolved: Dictionary = _resolve_sea_target(Vector3.INF, 950.0)
	var tgt: Vector3 = resolved["pos"] as Vector3
	var tid: String = String(resolved.get("id", ""))
	var has_live_tgt: bool = (not tid.is_empty() and tid != "gps_target")
	var dist_to_tgt: float = Vector2(tgt.x - global_position.x, tgt.z - global_position.z).length()
	# Cap realistic Paket-NK 324mm torpedo firing range at <= 1600m (never waste torpedoes out of range!)
	if has_live_tgt and dist_to_tgt > 1600.0:
		announcement_requested.emit("[HQ-179] Mục tiêu ở cự ly %.0fm vượt tầm ngư lôi Paket-NK (tối đa 1600m)! Hãy áp sát <= 1600m hoặc dùng tên lửa Oniks." % dist_to_tgt)
		return false
	if tid == "gps_target" and dist_to_tgt > 1600.0:
		var to_gps := Vector2(tgt.x - global_position.x, tgt.z - global_position.z).normalized()
		tgt = Vector3(global_position.x + to_gps.x * 1500.0, 0.0, global_position.z + to_gps.y * 1500.0)
		tid = ""
	var rel_local: Vector3 = _hull_root.to_local(tgt)

	var use_port: bool = true
	var s_low: String = side.to_lower()
	if s_low == "port":
		use_port = (_ammo_torp_port > 0)
	elif s_low == "stbd" or s_low == "starboard":
		use_port = (_ammo_torp_stbd <= 0)
	else:
		# Auto pick side facing target if available
		if rel_local.x > 0.0 and _ammo_torp_stbd > 0:
			use_port = false
		elif _ammo_torp_port > 0:
			use_port = true
		else:
			use_port = false

	if use_port and _ammo_torp_port <= 0:
		use_port = false
	elif not use_port and _ammo_torp_stbd <= 0:
		use_port = true

	var chosen_slot: Dictionary = {}
	for tp: Dictionary in _torp_pool:
		if not bool(tp["active"]):
			chosen_slot = tp
			break
	if chosen_slot.is_empty():
		announcement_requested.emit("[HQ-179] Đang có tối đa %d ngư lôi hành trình trên mặt nước." % TORP_POOL_SIZE)
		return false

	var tube_local: Vector3 = _torp_tube_port_local if use_port else _torp_tube_stbd_local
	var out_local: Vector3 = Vector3(-1.0, 0.0, -0.35).normalized() if use_port else Vector3(1.0, 0.0, -0.35).normalized()
	var start_w: Vector3 = _hull_root.to_global(tube_local + out_local * 2.4)
	var wy: float = OceanPhysics.sample_wave_height(start_w.x, start_w.z) if OceanPhysics != null else 0.0
	start_w.y = wy - 0.15

	var dir_w: Vector3 = (_hull_root.global_basis * out_local)
	dir_w.y = 0.0
	dir_w = dir_w.normalized() if dir_w.length_squared() > 0.01 else (-_hull_root.global_basis.z)

	chosen_slot["active"] = true
	chosen_slot["pos"] = start_w
	chosen_slot["dir"] = dir_w
	chosen_slot["speed"] = 32.0
	chosen_slot["age"] = 0.0
	chosen_slot["max_age"] = 52.0
	chosen_slot["dist_traveled"] = 0.0
	chosen_slot["max_range"] = 1600.0
	chosen_slot["target_xz"] = Vector2(tgt.x, tgt.z)
	chosen_slot["target_id"] = tid if has_live_tgt else ""
	chosen_slot["has_target"] = has_live_tgt
	chosen_slot["wake_count"] = 1
	chosen_slot["wake_accum"] = 0.0
	var wp: PackedVector3Array = chosen_slot["wake_pts"] as PackedVector3Array
	wp[0] = start_w

	if use_port:
		_ammo_torp_port -= 1
		_torp_door_port_timer = 3.2
	else:
		_ammo_torp_stbd -= 1
		_torp_door_stbd_timer = 3.2

	_cd_torp = 1.40
	if AudioManager != null and AudioManager.has_method("play_torpedo_launch"):
		AudioManager.play_torpedo_launch()
	var ex_dir_t: Node = _resolve_exercise_dir()
	if ex_dir_t != null and ex_dir_t.has_method("is_exercise_active") and bool(ex_dir_t.call("is_exercise_active")) and ex_dir_t.has_method("register_shot_fired"):
		ex_dir_t.call("register_shot_fired", "Ngư lôi Paket-NK 324mm", "HQ-179 Đinh Tiên Hoàng")
	var new_total: int = _ammo_torp_port + _ammo_torp_stbd
	weapon_fired.emit("torp", new_total)
	announcement_requested.emit("[HQ-179] Phóng ngư lôi Paket-NK 324mm mạn %s! (Còn %d/%d quả)" % [
		"Trái" if use_port else "Phải", new_total, MAX_AMMO_TORP
	])
	return true


func reload_all_weapons(silent: bool = false) -> void:
	_ammo_oniks = MAX_AMMO_ONIKS
	_ammo_kalibr = MAX_AMMO_KALIBR
	_ammo_9m96e2 = MAX_AMMO_9M96E2
	_ammo_9m96d = MAX_AMMO_9M96D
	_ammo_130mm = MAX_AMMO_130MM
	_ammo_ciws = MAX_AMMO_CIWS
	_ammo_torp_port = 4
	_ammo_torp_stbd = 4
	_cursor_oniks = 0
	_cursor_kalibr = 0
	_cursor_9m96e2 = 0
	_cursor_9m96d = 0
	if not silent:
		announcement_requested.emit("[HQ-179] Đã tiếp đầy cơ số vũ khí Kỳ Hạm (8 Oniks · 8 Kalibr · 32 Redut · 60 đạn 130mm · 12 CIWS · 8 Paket-NK)!")


func clear_active_projectiles() -> void:
	_gun130_flash_t = 0.0
	_ciws_burst_timer = 0.0
	_ciws_emit_accum = 0.0
	_ciws_hit_accum = 0.0
	_ciws_target_id = ""
	if _ciws_audio != null and is_instance_valid(_ciws_audio) and _ciws_audio.playing:
		_ciws_audio.stop()
	for sh: Dictionary in _shells_pool:
		sh["active"] = false
		sh["age"] = 0.0
		sh["target_id"] = ""
	for tr: Dictionary in _ciws_pool:
		tr["active"] = false
		tr["age"] = 0.0
	for tp: Dictionary in _torp_pool:
		tp["active"] = false
		tp["age"] = 0.0
		tp["dist_traveled"] = 0.0
		tp["wake_count"] = 0
		tp["has_target"] = false
		tp["target_id"] = ""
	if _vfx_mesh != null:
		_vfx_mesh.clear_surfaces()
	if _vfx_mi != null and is_instance_valid(_vfx_mi):
		_vfx_mi.visible = false
	_vfx_has_active = false


func reset_for_session() -> void:
	clear_active_projectiles()
	_cancel_missile_chase_cam_if_needed()
	_is_controlled = false
	_suspended_for_interior = false
	_drone_remote_paused = false
	_xo_temp_hold_active = false
	_drill_reload_armed_t = 0.0
	_captain_tea_day = -1
	_mess_meal_day = -1
	_engine_check_day = -1
	_close_all_exterior_portals(true)
	_reset_seamless_runtime_effects()
	_mouse_dragging = false
	_touch_move = Vector2.ZERO
	_touch_drag_id = -1
	_pinch_touches.clear()
	_cam_mode = CamMode.EXTERIOR_ORBIT
	_walk_local_pos = BRIDGE_RETURN_LOCAL
	_walk_look_yaw = 0.0
	_walk_look_pitch = -0.03
	_bridge_look_yaw = 0.0
	_bridge_look_pitch = -0.04
	_active_deck_prompt = ""
	_active_deck_action = ""
	for c: Camera3D in [_orbit_cam, _bridge_cam, _walk_cam]:
		if c != null and is_instance_valid(c):
			c.current = false

	# Close all 48 VLS hatches cleanly
	_uksk_lid_timers.fill(0.0)
	_uksk_lid_angles.fill(0.0)
	if _uksk_lids_mm != null and not _uksk_lid_base_xforms.is_empty():
		for i: int in range(UKSK_CELL_COUNT):
			HQ179ModelBuilderScript.set_vls_lid_angle(_uksk_lids_mm, _uksk_lid_base_xforms, i, 0.0)
	_redut_lid_timers.fill(0.0)
	_redut_lid_angles.fill(0.0)
	if _redut_lids_mm != null and not _redut_lid_base_xforms.is_empty():
		for i: int in range(REDUT_CELL_COUNT):
			HQ179ModelBuilderScript.set_vls_lid_angle(_redut_lids_mm, _redut_lid_base_xforms, i, 0.0)

	# Close hangar shutter, boat bay/davit & torpedo shutters cleanly
	_hangar_door_manual_open = false
	_hangar_door_heli_req = false
	_hangar_open_curr = 0.0
	_apply_hangar_door_visual()
	_boat_bay_open_target = 0.0
	_boat_bay_open_curr = 0.0
	if _boat_bay_door_port != null and is_instance_valid(_boat_bay_door_port):
		_boat_bay_door_port.rotation.z = 0.0
	_boat_davit_target = 0.0
	_boat_davit_curr = 0.0
	if _boat_davit_pivot != null and is_instance_valid(_boat_davit_pivot):
		_boat_davit_pivot.position.x = _boat_davit_base_x
	_torp_door_port_timer = 0.0
	_torp_door_stbd_timer = 0.0
	_torp_door_port_open = 0.0
	_torp_door_stbd_open = 0.0
	if _torp_door_port != null and is_instance_valid(_torp_door_port):
		_torp_door_port.rotation.z = 0.0
	if _torp_door_stbd != null and is_instance_valid(_torp_door_stbd):
		_torp_door_stbd.rotation.z = 0.0

	# Reset weapon cooldowns, ammo, cursors & turret orientations
	_cd_vls = 0.0
	_cd_130mm = 0.0
	_cd_ciws = 0.0
	_cd_torp = 0.0
	reload_all_weapons(true)
	_active_weapon = "130mm"
	_chase_cam_enabled = false
	_gun130_yaw_curr = 0.0
	_gun130_yaw_tgt = 0.0
	_gun130_pitch_curr = 0.06
	_gun130_pitch_tgt = 0.06
	_gun130_recoil = 0.0
	_apply_gun130_transforms()
	_ciws_port_yaw_curr = 0.0
	_ciws_port_yaw_tgt = 0.0
	_ciws_stbd_yaw_curr = 0.0
	_ciws_stbd_yaw_tgt = 0.0
	if _ciws_port_pivot != null and is_instance_valid(_ciws_port_pivot):
		_ciws_port_pivot.rotation.y = 0.0
	if _ciws_stbd_pivot != null and is_instance_valid(_ciws_stbd_pivot):
		_ciws_stbd_pivot.rotation.y = 0.0

	# Reset helm, autopilot, hydrodynamics, wake & return cleanly to home berth
	stop_autopilot()
	_rth_stage = 0
	_rth_from_north = false
	_rth_stage1_step = 0
	_rth_stage1_aligning = false
	_ap_silent = false
	_eot_norm = 0.0
	_rudder_cmd = 0.0
	_kb_rudder_active = false
	_sm_heave = 0.0
	_sm_pitch = 0.0
	_sm_roll = 0.0
	_heave_vel = 0.0
	_pitch_vel = 0.0
	_roll_vel = 0.0
	_bow_encounter = 0.0
	_is_moored_at_berth = true
	_buoyancy_blend = 0.12
	_bow_slam_factor = 0.0
	_slam_cooldown = 0.0
	_boil_scroll = 0.0
	_world_vel = Vector3.ZERO
	global_position = HOME_BERTH_POS
	_yaw = HOME_BERTH_YAW
	rotation = Vector3(0.0, _yaw, 0.0)
	_sync_ocean_ship_footprint()
	if _hull_root != null and is_instance_valid(_hull_root):
		_hull_root.position = Vector3.ZERO
		_hull_root.rotation = Vector3.ZERO
	if _hydro != null:
		_hydro.reset_motion(false)
	if _bow_wave_vfx != null and is_instance_valid(_bow_wave_vfx):
		_bow_wave_vfx.reset_vfx()
	if _boil_mi != null and is_instance_valid(_boil_mi):
		_boil_mi.visible = false
	if _wake_trail != null and is_instance_valid(_wake_trail) and _wake_trail.has_method("clear_trail"):
		_wake_trail.call("clear_trail")
	if _engine_player != null and is_instance_valid(_engine_player) and _engine_player.playing:
		_engine_player.stop()
	if _ka27_heli != null and is_instance_valid(_ka27_heli) and _ka27_heli.has_method("reset_for_session"):
		_ka27_heli.call("reset_for_session")
	_update_deck_walk_prompt_ui()
	_update_bridge_watch_visibility()
	_update_boarding_attachments()


# ==============================================================================
# TELEMETRY & SAVE / LOAD (ZERO-ALLOC TELEMETRY + SAVEMANAGER.GD COMPATIBLE)
# ==============================================================================

func get_vessel_telemetry_dict() -> Dictionary:
	var spd_mps: float = _hydro.surge_mps if _hydro != null else 0.0
	var spd_kmh: float = spd_mps * (GameState.MPS_TO_KMH if GameState != null else 3.6)
	# Backward-compatible numeric value for Wave 3 HUD / CommandManager
	var spd_compat: float = spd_kmh * 0.539957
	var hdg_deg: float = fposmod(rad_to_deg(-_yaw), 360.0)
	var heel_deg: float = rad_to_deg(_hydro.target_turn_heel_rad) if _hydro != null else 0.0
	var drift_deg: float = _hydro.get_drift_deg() if _hydro != null else 0.0
	var rudder_n: float = _hydro.get_rudder_norm() if _hydro != null else _rudder_cmd

	var k_st: String = "hangar_stowed"
	var k_lbl: String = "Trong Hầm"
	var k_on_pad: bool = false
	var k_airborne: bool = false
	if _ka27_heli != null and is_instance_valid(_ka27_heli):
		if _ka27_heli.has_method("get_state"):
			k_st = String(_ka27_heli.call("get_state"))
		if _ka27_heli.has_method("get_status_label"):
			k_lbl = String(_ka27_heli.call("get_status_label"))
		if _ka27_heli.has_method("is_on_helideck_pad"):
			k_on_pad = bool(_ka27_heli.call("is_on_helideck_pad"))
		else:
			k_on_pad = (k_st == "deck_spotted_ready" or k_st == "spool_up")
		if _ka27_heli.has_method("is_airborne"):
			k_airborne = bool(_ka27_heli.call("is_airborne"))
		else:
			k_airborne = (
				k_st == "takeoff"
				or k_st == "asw_patrol"
				or k_st == "dipping_sonar"
				or k_st == "torpedo_drop"
				or k_st == "landing_approach"
				or k_st == "landing_descend"
				or k_st == "landing"
			)

	var b_st: String = _resolve_boat_state_name()
	var b_lbl: String = "Trong Khoang"
	if _ship_boat != null and is_instance_valid(_ship_boat):
		if _ship_boat.has_method("get_state_label"):
			b_lbl = String(_ship_boat.call("get_state_label"))

	_telemetry_dict["speed_kmh"] = spd_kmh
	_telemetry_dict["kmh"] = spd_kmh
	_telemetry_dict["speed_kts"] = spd_compat
	_telemetry_dict["speed_knots"] = spd_compat
	_telemetry_dict["knots"] = spd_compat
	_telemetry_dict["speed_mps"] = spd_mps
	_telemetry_dict["heading_deg"] = hdg_deg
	_telemetry_dict["eot_norm"] = _eot_norm
	_telemetry_dict["eot_label"] = _format_eot_label(_eot_norm)
	_telemetry_dict["rudder_norm"] = rudder_n
	_telemetry_dict["rudder_cmd"] = _rudder_cmd
	_telemetry_dict["rudder_deg"] = rudder_n * 35.0
	_telemetry_dict["heel_deg"] = heel_deg
	_telemetry_dict["drift_deg"] = drift_deg
	_telemetry_dict["water_depth_m"] = _water_depth_m
	_telemetry_dict["ukc_m"] = _ukc_m
	_telemetry_dict["ammo_oniks"] = _ammo_oniks
	_telemetry_dict["ammo_kalibr"] = _ammo_kalibr
	_telemetry_dict["ammo_9m96e2"] = _ammo_9m96e2
	_telemetry_dict["ammo_9m96d"] = _ammo_9m96d
	_telemetry_dict["ammo_130mm"] = _ammo_130mm
	_telemetry_dict["ammo_ciws"] = _ammo_ciws
	_telemetry_dict["ammo_torp"] = _ammo_torp_port + _ammo_torp_stbd
	_telemetry_dict["active_weapon"] = _active_weapon
	_telemetry_dict["chase_cam_enabled"] = _chase_cam_enabled
	_telemetry_dict["ka27_state"] = k_st
	_telemetry_dict["ka27_label"] = k_lbl
	_telemetry_dict["ka27_on_pad"] = k_on_pad
	_telemetry_dict["ka27_airborne"] = k_airborne
	_telemetry_dict["boat_state"] = b_st
	_telemetry_dict["boat_label"] = b_lbl
	_telemetry_dict["autopilot_mode"] = _autopilot_mode
	_telemetry_dict["autopilot_label"] = _get_autopilot_label()
	_telemetry_dict["camera_mode"] = _cam_mode
	_telemetry_dict["camera_label"] = get_camera_mode_label()
	_telemetry_dict["deck_walking"] = (_cam_mode == CamMode.DECK_WALK)
	var comp_info: Dictionary = get_current_compartment_info()
	_telemetry_dict["inside_interior"] = is_camera_inside_interior()
	_telemetry_dict["deck_id"] = String(comp_info.get("deck_id", "MAIN"))
	_telemetry_dict["deck_label"] = String(comp_info.get("deck_label", "Boong Chính"))
	_telemetry_dict["room_id"] = String(comp_info.get("room_id", "ext_main_deck"))
	_telemetry_dict["compartment_label"] = String(comp_info.get("compartment_label", comp_info.get("room_label", "Hành Lang Boong Chính")))
	_telemetry_dict["drone_remote_paused"] = _drone_remote_paused
	_telemetry_dict["onboard_prompt"] = _active_deck_prompt
	_telemetry_dict["onboard_action"] = _active_deck_action
	_telemetry_dict["hangar_door_manual_open"] = _hangar_door_manual_open
	_telemetry_dict["hangar_door_open"] = _hangar_open_curr
	_telemetry_dict["at_home_berth"] = is_berthed_at_home_pier()
	_telemetry_dict["world_pos"] = global_position
	_telemetry_dict["yaw"] = _yaw
	return _telemetry_dict


func export_save_dict() -> Dictionary:
	var k_save: Dictionary = {}
	if _ka27_heli != null and is_instance_valid(_ka27_heli) and _ka27_heli.has_method("get_save_state"):
		k_save = _ka27_heli.call("get_save_state")
	return {
		"x": global_position.x,
		"z": global_position.z,
		"yaw": _yaw,
		"eot": _eot_norm,
		"ammo_oniks": _ammo_oniks,
		"ammo_kalibr": _ammo_kalibr,
		"ammo_9m96e2": _ammo_9m96e2,
		"ammo_9m96d": _ammo_9m96d,
		"ammo_130mm": _ammo_130mm,
		"ammo_ciws": _ammo_ciws,
		"ammo_torp_port": _ammo_torp_port,
		"ammo_torp_stbd": _ammo_torp_stbd,
		"active_weapon": _active_weapon,
		"chase_cam_enabled": _chase_cam_enabled,
		"hangar_door_manual_open": _hangar_door_manual_open,
		"ka27": k_save,
	}


func import_save_dict(d: Dictionary) -> void:
	if d.is_empty():
		reset_for_session()
		return
	clear_active_projectiles()
	exit_cic_live_cam()
	_close_all_exterior_portals(true)
	_reset_seamless_runtime_effects()
	_drone_remote_paused = false
	_xo_temp_hold_active = false
	var sx: float = float(d.get("x", HOME_BERTH_POS.x))
	var sz: float = float(d.get("z", HOME_BERTH_POS.z))
	var syaw: float = float(d.get("yaw", HOME_BERTH_YAW))
	# Seamless v7.9.0+ save migration matching SaveManager._migrate_legacy_hq179_save_dict() 1:1
	var invalid_xy: bool = (not is_finite(sx)) or (not is_finite(sz)) or Vector2(sx, sz).length() > WORLD_BOUNDS_LIMIT
	var old_berth_near: bool = (not invalid_xy) and Vector2(sx, sz).distance_to(Vector2(392.5, 63.0)) <= 22.0
	var hits_new_pier: bool = (not invalid_xy) and (sx >= 393.0 and sx <= 429.0 and sz >= -19.0 and sz <= 159.0)
	var hits_new_trestle: bool = (not invalid_xy) and (sx >= 345.0 and sx <= 411.0 and sz >= -19.0 and sz <= 13.0)
	var in_old_pocket: bool = (not invalid_xy) and (sx >= 362.0 and sx <= 402.0 and sz >= 4.0 and sz <= 150.0)
	var migrated_berth: bool = invalid_xy or old_berth_near or hits_new_pier or hits_new_trestle or in_old_pocket
	if migrated_berth:
		sx = HOME_BERTH_POS.x
		sz = HOME_BERTH_POS.z
		syaw = HOME_BERTH_YAW
	global_position = Vector3(sx, 0.0, sz)
	_yaw = syaw
	rotation = Vector3(0.0, _yaw, 0.0)
	_eot_norm = 0.0 if migrated_berth else clampf(float(d.get("eot", 0.0)), -1.0, 1.0)
	_rudder_cmd = 0.0
	stop_autopilot()
	if _hydro != null:
		_hydro.reset_motion(false)
	_ammo_oniks = clampi(int(d.get("ammo_oniks", MAX_AMMO_ONIKS)), 0, MAX_AMMO_ONIKS)
	_ammo_kalibr = clampi(int(d.get("ammo_kalibr", MAX_AMMO_KALIBR)), 0, MAX_AMMO_KALIBR)
	_ammo_9m96e2 = clampi(int(d.get("ammo_9m96e2", MAX_AMMO_9M96E2)), 0, MAX_AMMO_9M96E2)
	_ammo_9m96d = clampi(int(d.get("ammo_9m96d", MAX_AMMO_9M96D)), 0, MAX_AMMO_9M96D)
	_ammo_130mm = clampi(int(d.get("ammo_130mm", MAX_AMMO_130MM)), 0, MAX_AMMO_130MM)
	_ammo_ciws = clampi(int(d.get("ammo_ciws", MAX_AMMO_CIWS)), 0, MAX_AMMO_CIWS)
	_ammo_torp_port = clampi(int(d.get("ammo_torp_port", 4)), 0, 4)
	_ammo_torp_stbd = clampi(int(d.get("ammo_torp_stbd", 4)), 0, 4)
	_active_weapon = String(d.get("active_weapon", "130mm"))
	_chase_cam_enabled = bool(d.get("chase_cam_enabled", false))
	_hangar_door_manual_open = bool(d.get("hangar_door_manual_open", false))
	_hangar_door_heli_req = false
	var k_v: Variant = d.get("ka27", {})
	if k_v is Dictionary and _ka27_heli != null and is_instance_valid(_ka27_heli) and _ka27_heli.has_method("restore_save_state"):
		_ka27_heli.call("restore_save_state", k_v as Dictionary)
	_hangar_open_curr = 1.0 if (_hangar_door_manual_open or _hangar_door_heli_req) else 0.0
	_apply_hangar_door_visual()
	_bow_slam_factor = 0.0
	_bow_encounter = 0.0
	_heave_vel = 0.0
	_pitch_vel = 0.0
	_roll_vel = 0.0
	_slam_cooldown = 0.0
	_boil_scroll = 0.0
	if _bow_wave_vfx != null and is_instance_valid(_bow_wave_vfx):
		_bow_wave_vfx.reset_vfx()
	if _boil_mi != null and is_instance_valid(_boil_mi):
		_boil_mi.visible = false
	if _wake_trail != null and _wake_trail.has_method("clear_trail"):
		_wake_trail.call("clear_trail")
	_update_boarding_attachments()
	_is_moored_at_berth = is_berthed_at_home_pier()
	_buoyancy_blend = 0.12 if _is_moored_at_berth else 1.0
	_sync_ocean_ship_footprint()


func get_save_state() -> Dictionary:
	return export_save_dict()


func restore_save_state(d: Dictionary) -> void:
	import_save_dict(d)


# ==============================================================================
# INPUT (ORBIT TOUCH / PINCH / BRIDGE LOOK / DECK WALK / KEYBOARD HOTKEYS)
# ==============================================================================

func _is_input_blocked() -> bool:
	if _is_cic_ui_active():
		return true
	if GameState != null:
		if GameState.is_gameplay_input_blocked():
			return true
		if GameState.title_screen_open or GameState.cinematic_playing or GameState.photo_mode_open or GameState.tablet_open or GameState.modal_open:
			return true
	if InteriorManager != null and (InteriorManager.is_inside_interior or InteriorManager.is_transitioning):
		return true
	return false


func _input(event: InputEvent) -> void:
	if not _is_controlled or _suspended_for_interior or _drone_remote_paused or _binoculars_active:
		return
	if _is_input_blocked():
		_pinch_touches.clear()
		_pinch_prev_dist = 0.0
		return
	# Single-finger look & virtual joystick are handled cleanly by ExplorationHUD -> set_touch_input().
	# Keep 2-finger pinch zoom here for EXTERIOR_ORBIT so touch-look never double-rotates!
	if event is InputEventScreenTouch:
		var st := event as InputEventScreenTouch
		if st.device == InputEvent.DEVICE_ID_EMULATION:
			return
		if st.pressed:
			if _cam_mode != CamMode.EXTERIOR_ORBIT or _is_point_in_hud_safe_exclusion(st.position):
				return
			_pinch_touches[st.index] = st.position
			if _pinch_touches.size() == 2:
				var vals := _pinch_touches.values()
				_pinch_prev_dist = (vals[0] as Vector2).distance_to(vals[1] as Vector2)
		else:
			_pinch_touches.erase(st.index)
			if _pinch_touches.size() < 2:
				_pinch_prev_dist = 0.0
	elif event is InputEventScreenDrag:
		var sd := event as InputEventScreenDrag
		if sd.device == InputEvent.DEVICE_ID_EMULATION:
			return
		if _pinch_touches.has(sd.index):
			_pinch_touches[sd.index] = sd.position
		if _pinch_touches.size() >= 2 and _cam_mode == CamMode.EXTERIOR_ORBIT:
			var vals := _pinch_touches.values()
			var cur_d: float = (vals[0] as Vector2).distance_to(vals[1] as Vector2)
			if _pinch_prev_dist > 1.0:
				_orbit_dist = clampf(_orbit_dist - (cur_d - _pinch_prev_dist) * 0.28, 46.0, 230.0)
			_pinch_prev_dist = cur_d


func _unhandled_input(event: InputEvent) -> void:
	if not _is_controlled or _suspended_for_interior or _drone_remote_paused or _binoculars_active:
		return
	if _is_input_blocked():
		if _mouse_dragging:
			_mouse_dragging = false
			if GameState != null and GameState.has_method("release_mouse_capture"):
				GameState.release_mouse_capture()
		return
	if event is InputEventMouseButton:
		var mb := event as InputEventMouseButton
		if mb.device == InputEvent.DEVICE_ID_EMULATION:
			return
		if mb.button_index == MOUSE_BUTTON_RIGHT or mb.button_index == MOUSE_BUTTON_MIDDLE:
			_mouse_dragging = mb.pressed
			if _mouse_dragging:
				Input.set_mouse_mode(Input.MOUSE_MODE_CAPTURED)
			elif GameState != null and GameState.has_method("release_mouse_capture"):
				GameState.release_mouse_capture()
			var vp_m: Viewport = get_viewport()
			if vp_m != null:
				vp_m.set_input_as_handled()
		elif mb.pressed and _cam_mode == CamMode.EXTERIOR_ORBIT:
			if mb.button_index == MOUSE_BUTTON_WHEEL_UP:
				_orbit_dist = clampf(_orbit_dist - 8.0, 46.0, 230.0)
			elif mb.button_index == MOUSE_BUTTON_WHEEL_DOWN:
				_orbit_dist = clampf(_orbit_dist + 8.0, 46.0, 230.0)
	elif event is InputEventMouseMotion and (_mouse_dragging or Input.mouse_mode == Input.MOUSE_MODE_CAPTURED):
		var mm := event as InputEventMouseMotion
		if mm.device == InputEvent.DEVICE_ID_EMULATION:
			return
		_apply_camera_look_delta(mm.relative)
	elif event is InputEventKey and event.pressed and not event.echo:
		var kc: Key = (event as InputEventKey).keycode
		match kc:
			KEY_C:
				cycle_camera_mode()
			KEY_H:
				sound_ship_horn()
			KEY_P:
				toggle_autopilot_patrol()
			KEY_F:
				fire_active_weapon()
			KEY_1:
				fire_130mm_gun()
			KEY_2:
				fire_uksk_oniks(Vector3.INF, _chase_cam_enabled)
			KEY_3:
				fire_uksk_kalibr(Vector3.INF, _chase_cam_enabled)
			KEY_4:
				fire_redut_sam("9m96e2", "", Vector3.INF, _chase_cam_enabled)
			KEY_5:
				fire_redut_sam("9m96d", "", Vector3.INF, _chase_cam_enabled)
			KEY_6:
				fire_palash_ciws()
			KEY_7:
				fire_paket_torpedo("auto")
			KEY_K:
				command_toggle_ka27()
			KEY_B:
				command_toggle_ship_boat()
			KEY_E:
				if _cam_mode == CamMode.DECK_WALK:
					if trigger_deck_walk_interact():
						var vp: Viewport = get_viewport()
						if vp != null:
							vp.set_input_as_handled()


func _is_point_in_hud_safe_exclusion(pos: Vector2) -> bool:
	var vp: Viewport = get_viewport()
	if vp == null:
		return false
	var vs: Vector2 = vp.get_visible_rect().size
	# Exclude left EOT strip, bottom-right helm quadrant, and top pill/button bars
	if pos.y < 82.0:
		return true
	if pos.x < 140.0 and pos.y > 72.0:
		return true
	if pos.x > vs.x - 260.0 and pos.y > vs.y - 160.0:
		return true
	if pos.y > vs.y - 125.0:
		return true
	return false


func _apply_camera_look_delta(delta: Vector2) -> void:
	match _cam_mode:
		CamMode.EXTERIOR_ORBIT:
			_orbit_yaw_off = wrapf(_orbit_yaw_off - delta.x * 0.0055, -PI, PI)
			_orbit_pitch = clampf(_orbit_pitch + delta.y * 0.0045, -0.05, 1.08)
		CamMode.BRIDGE_FPP:
			_bridge_look_yaw = wrapf(_bridge_look_yaw - delta.x * 0.0048, -PI, PI)
			_bridge_look_pitch = clampf(_bridge_look_pitch - delta.y * 0.0045, -0.52, 0.45)
		CamMode.DECK_WALK:
			_walk_look_yaw = wrapf(_walk_look_yaw - delta.x * 0.0052, -PI, PI)
			_walk_look_pitch = clampf(_walk_look_pitch - delta.y * 0.0046, -1.08, 1.02)


# ==============================================================================
# PHYSICS & VISUAL SIMULATION LOOP (0 PER-FRAME ALLOCATIONS)
# ==============================================================================

func _is_far_or_indoors_idle() -> bool:
	if _is_controlled or _suspended_for_interior or _drone_remote_paused:
		return false
	if _autopilot_mode != "manual" or absf(_eot_norm) >= 0.005:
		return false
	if _hydro != null and (_hydro.world_vel_xz.length_squared() >= 0.01 or absf(_hydro.yaw_rate) >= 0.005):
		return false
	if _cd_vls > 0.0 or _cd_130mm > 0.0 or _cd_ciws > 0.0 or _cd_torp > 0.0:
		return false
	if _gun130_flash_t > 0.0 or _ciws_burst_timer > 0.0:
		return false
	if _torp_door_port_timer > 0.0 or _torp_door_stbd_timer > 0.0 or _torp_door_port_open > 0.01 or _torp_door_stbd_open > 0.01:
		return false
	for pool in [_shells_pool, _ciws_pool, _torp_pool]:
		for item in pool:
			if bool(item.get("active", false)):
				return false
	for lid_t in _uksk_lid_timers:
		if lid_t > 0.001:
			return false
	for lid_a in _uksk_lid_angles:
		if lid_a > 0.001:
			return false
	for lid_t in _redut_lid_timers:
		if lid_t > 0.001:
			return false
	for lid_a in _redut_lid_angles:
		if lid_a > 0.001:
			return false
	if _hangar_door_manual_open or _hangar_door_heli_req or _hangar_open_curr > 0.01:
		return false
	if _boat_bay_open_target > 0.01 or _boat_bay_open_curr > 0.01:
		return false
	var in_other_interior := (
		InteriorManager != null
		and InteriorManager.is_in_interior()
		and InteriorManager.current_building_id != "commander_home"
		and InteriorManager.current_building_id != "hq179_interior"
		and not InteriorManager.is_external_uav_pilot_view_active()
	)
	if in_other_interior:
		return true
	var cam := get_viewport().get_camera_3d() if get_viewport() != null else null
	if cam != null and is_instance_valid(cam):
		return cam.global_position.distance_squared_to(global_position) > 1500.0 * 1500.0
	return false


func _physics_process(delta: float) -> void:
	if delta <= 0.0:
		return
	var dt: float = minf(delta, 0.05)
	if _is_far_or_indoors_idle():
		_idle_phys_accum += dt
		if _idle_phys_accum < 0.35:
			return
		_idle_phys_accum = 0.0
	else:
		_idle_phys_accum = 0.0

	# Keyboard helm/throttle input when player is at the conn (and not walking decks or flying drone)
	if _is_controlled and not _suspended_for_interior and not _drone_remote_paused and _cam_mode != CamMode.DECK_WALK and not _is_input_blocked():
		var fwd_in: float = 0.0
		if Input.is_key_pressed(KEY_W) or Input.is_key_pressed(KEY_UP):
			fwd_in += 1.0
		if Input.is_key_pressed(KEY_S) or Input.is_key_pressed(KEY_DOWN):
			fwd_in -= 1.0
		if absf(fwd_in) > 0.01:
			stop_autopilot()
			_eot_norm = clampf(_eot_norm + fwd_in * 0.55 * dt, -1.0, 1.0)
		var turn_in: float = 0.0
		if Input.is_key_pressed(KEY_A) or Input.is_key_pressed(KEY_LEFT):
			turn_in -= 1.0
		if Input.is_key_pressed(KEY_D) or Input.is_key_pressed(KEY_RIGHT):
			turn_in += 1.0
		if absf(turn_in) > 0.01:
			stop_autopilot()
			_kb_rudder_active = true
			_rudder_cmd = clampf(move_toward(_rudder_cmd, turn_in, 2.2 * dt), -1.0, 1.0)
		elif _autopilot_mode == "manual" and _kb_rudder_active and not Input.is_mouse_button_pressed(MOUSE_BUTTON_LEFT):
			# Gentle keyboard rudder recenter when A/D released (preserves touch/HUD helm slider drags!)
			_rudder_cmd = move_toward(_rudder_cmd, 0.0, 1.45 * dt)
			if absf(_rudder_cmd) <= 0.005:
				_rudder_cmd = 0.0
				_kb_rudder_active = false

	var prev_pos: Vector3 = global_position
	var rth_thruster_tick: bool = (_autopilot_mode == "rth" and (_rth_stage >= 2 or (_rth_stage == 1 and _rth_stage1_aligning)))
	if _autopilot_mode != "manual":
		_step_autopilot(dt)
	elif _drone_remote_paused:
		if _xo_temp_hold_active:
			_step_xo_temp_hold(dt)
		else:
			_eot_norm = move_toward(_eot_norm, 0.0, 1.5 * dt)
			_rudder_cmd = move_toward(_rudder_cmd, 0.0, 2.0 * dt)
	elif not _is_controlled and _hydro != null and absf(_eot_norm) <= 0.02:
		# Unoccupied at sea: swiftly damp residual surge so HQ-179 holds station beside swimming Commander
		_hydro.surge_mps = move_toward(_hydro.surge_mps, 0.0, 2.4 * dt)
		_hydro.sway_mps = move_toward(_hydro.sway_mps, 0.0, 3.0 * dt)

	# 3-DOF CODAG Ship Hydrodynamics (0 heap allocs! Skip hydro velocity while RTH thrusters align offshore or slide laterally)
	var skip_hydro: bool = rth_thruster_tick or (_autopilot_mode == "rth" and (_rth_stage >= 2 or (_rth_stage == 1 and _rth_stage1_aligning)))
	if not skip_hydro:
		var fwd_xz := Vector2(-sin(_yaw), -cos(_yaw))
		var right_xz := Vector2(cos(_yaw), -sin(_yaw))
		var wave_orb_slope := Vector4.ZERO
		var calm_factor: float = 1.0
		var yaw_broach: float = 0.0
		var bow_enc: float = 0.0
		if OceanPhysics != null:
			if OceanPhysics.has_method("sample_vessel_wave_forces_4pt"):
				var wf: Dictionary = OceanPhysics.sample_vessel_wave_forces_4pt(
					Vector2(global_position.x, global_position.z),
					fwd_xz, right_xz, HALF_LEN_BUOY, HALF_BEAM_BUOY
				)
				wave_orb_slope = Vector4(
					float(wf["orb_vx"]), float(wf["orb_vz"]),
					float(wf["slope_x"]), float(wf["slope_z"])
				)
				yaw_broach = float(wf["yaw_broach_torque"])
				bow_enc = float(wf["bow_encounter"])
			else:
				wave_orb_slope = OceanPhysics.sample_wave_orbital_and_slope(global_position.x, global_position.z)
			calm_factor = OceanPhysics.get_ocean_calm_factor(global_position.x, global_position.z)
		_bow_encounter = 0.0 if _is_moored_at_berth else bow_enc
		var wind_vel_xz := Vector2.ZERO
		var wave_h_norm: float = -1.0
		if GameState != null:
			wind_vel_xz = GameState.wind_dir_xz * (GameState.wind_speed_kmh * GameState.KMH_TO_MPS)
			wave_h_norm = clampf(GameState.wave_height / 2.2, 0.0, 2.0)
		var disable_env: bool = (
			_is_moored_at_berth
			or (_autopilot_mode == "rth" and _rth_stage >= 1)
			or (not _is_controlled and _autopilot_mode == "manual" and not _drone_remote_paused and absf(_eot_norm) <= 0.02)
		)
		_hydro.set_external_wind_wave(wind_vel_xz, yaw_broach, bow_enc, disable_env, wave_h_norm)
		_hydro.step(dt, _eot_norm, _rudder_cmd, fwd_xz, right_xz, wave_orb_slope, _bow_slam_factor, calm_factor)
		if _autopilot_mode != "manual" and _ap_thruster_active:
			_hydro.apply_harbor_thruster_assist(_ap_thruster_yaw_err, dt, _ap_thruster_max_rps, 5.5)
			if absf(_ap_thruster_yaw_err) > 0.70 and absf(_hydro.surge_mps) < 4.5:
				_hydro.sway_mps *= exp(-2.4 * dt)
				_hydro.world_vel_xz = fwd_xz * _hydro.surge_mps + right_xz * _hydro.sway_mps
		_yaw = wrapf(_yaw + _hydro.yaw_rate * dt, -PI, PI)
		var next_x: float = global_position.x + _hydro.world_vel_xz.x * dt
		var next_z: float = global_position.z + _hydro.world_vel_xz.y * dt

		# 3-Point Hull Collision avoidance & 6800m world bounds
		var pushed: Vector2 = _clamp_and_resolve_obstacles(Vector2(next_x, next_z), dt)
		global_position = Vector3(pushed.x, 0.0, pushed.y)
	else:
		_ap_hit_this_frame = false
		# Suppress artificial pier push-back while parallel in corridor X >= 432.5, |yaw - PI| < 0.08 or open-water pivot X >= 492.0
		var rth_yaw_err: float = absf(angle_difference(_yaw, HOME_BERTH_YAW))
		var rth_bypass_obs: bool = (
			_rth_stage >= 3
			or (_rth_stage == 2 and rth_yaw_err < 0.08 and global_position.x >= 432.5)
			or (_rth_stage == 1 and _rth_stage1_aligning and global_position.x >= 492.0)
		)
		if not rth_bypass_obs:
			var rth_pushed: Vector2 = _clamp_and_resolve_obstacles(Vector2(global_position.x, global_position.z), dt)
			global_position = Vector3(rth_pushed.x, 0.0, rth_pushed.y)
		if _hydro != null:
			_hydro.world_vel_xz = Vector2.ZERO
	rotation = Vector3(0.0, _yaw, 0.0)
	_world_vel = (global_position - prev_pos) / dt
	_sync_ocean_ship_footprint()

	# 4-Point Gerstner wave buoyancy & 2-phase hydrodynamic heel
	_update_buoyancy_and_bow_slam(dt)

	# Deck walk movement & onboard Commander transform sync (never touch player while inside #29 interior!)
	# ALWAYS keep _sync_player_onboard_transform() running during _drone_remote_paused so Commander rides the moving ship!
	if _is_controlled and not _suspended_for_interior:
		if not _drone_remote_paused and _cam_mode == CamMode.DECK_WALK:
			_step_deck_walk(dt)
		_sync_player_onboard_transform()

	# Periodic bathymetry refresh (5 Hz, zero-alloc)
	_bathy_timer -= dt
	if _bathy_timer <= 0.0:
		_bathy_timer = 0.20
		if OceanPhysics != null:
			_water_depth_m = OceanPhysics.sample_seabed_depth(global_position.x, global_position.z)
			_ukc_m = OceanPhysics.sample_under_keel_clearance(global_position.x, global_position.z, DRAFT_M)


func _process(delta: float) -> void:
	if delta <= 0.0:
		return
	var dt: float = minf(delta, 0.05)
	if _is_far_or_indoors_idle():
		_idle_proc_accum += dt
		if _idle_proc_accum < 0.35:
			return
		dt = minf(_idle_proc_accum, 0.10)
		_idle_proc_accum = 0.0
		_update_boarding_attachments()
		_cached_ref_timer -= dt
		if _cached_ref_timer <= 0.0:
			_cached_ref_timer = 2.0
			_refresh_cached_refs()
		return
	_idle_proc_accum = 0.0

	# Weapon cooldowns
	if _cd_vls > 0.0:
		_cd_vls = maxf(0.0, _cd_vls - dt)
	if _cd_130mm > 0.0:
		_cd_130mm = maxf(0.0, _cd_130mm - dt)
	if _cd_ciws > 0.0:
		_cd_ciws = maxf(0.0, _cd_ciws - dt)
	if _cd_torp > 0.0:
		_cd_torp = maxf(0.0, _cd_torp - dt)
	if _drill_reload_armed_t > 0.0:
		_drill_reload_armed_t = maxf(0.0, _drill_reload_armed_t - dt)

	_update_mechanical_animations(dt)
	_update_bridge_watch_officers(dt)
	_update_exterior_portals(dt)
	_sync_seamless_interior_state(dt)
	_update_vls_lids(dt)
	_update_weapons_and_vfx(dt)
	_update_wake_and_audio(dt)
	_update_cameras(dt)
	_update_deck_walk_prompt_ui()
	_update_boarding_attachments()

	# Periodic cached singleton refresh
	_cached_ref_timer -= dt
	if _cached_ref_timer <= 0.0:
		_cached_ref_timer = 2.0
		_refresh_cached_refs()


func _update_buoyancy_and_bow_slam(dt: float) -> void:
	_is_moored_at_berth = is_berthed_at_home_pier()
	var target_blend: float = 0.12 if _is_moored_at_berth else 1.0
	_buoyancy_blend = move_toward(_buoyancy_blend, target_blend, dt * 0.85)

	var t: float = OceanPhysics.ocean_time if OceanPhysics != null else (float(Time.get_ticks_msec()) * 0.001)
	var fwd_xz := Vector2(-sin(_yaw), -cos(_yaw))
	var right_xz := Vector2(cos(_yaw), -sin(_yaw))
	var heave: float = 0.0
	var wave_pitch: float = 0.0
	var wave_roll: float = 0.0
	var bow_wave_y: float = 0.0
	_last_h_bow = 0.0
	_last_h_mid = 0.0
	_last_h_stern = 0.0
	_last_wave_roll_slope = 0.0
	if OceanPhysics != null and OceanPhysics.has_method("sample_vessel_buoyancy_4pt"):
		var b: Vector4 = OceanPhysics.sample_vessel_buoyancy_4pt(
			Vector2(global_position.x, global_position.z),
			fwd_xz, right_xz, HALF_LEN_BUOY, HALF_BEAM_BUOY, t
		)
		var calm_f: float = float(OceanPhysics.get_ocean_calm_factor(global_position.x, global_position.z)) if OceanPhysics.has_method("get_ocean_calm_factor") else 1.0
		var in_rth_berthing: bool = (_autopilot_mode == "rth" and _rth_stage >= 2)
		var pitch_base: float = b.y
		var pitch_gain: float = 0.72
		if not _is_moored_at_berth and not in_rth_berthing and calm_f > 0.35 and OceanPhysics.has_method("sample_wave_height"):
			var offshore_t: float = clampf((calm_f - 0.35) / 0.35, 0.0, 1.0)
			var bow_cx: float = global_position.x + fwd_xz.x * HALF_LEN_BUOY
			var bow_cz: float = global_position.z + fwd_xz.y * HALF_LEN_BUOY
			var h_bf: float = float(OceanPhysics.sample_wave_height(bow_cx + fwd_xz.x * 28.0, bow_cz + fwd_xz.y * 28.0, t))
			var h_ba: float = float(OceanPhysics.sample_wave_height(bow_cx - fwd_xz.x * 28.0, bow_cz - fwd_xz.y * 28.0, t))
			var bow_short_pitch: float = atan2(h_bf - h_ba, 56.0)
			pitch_base = lerpf(b.y, lerpf(b.y, bow_short_pitch, 0.35), offshore_t)
			pitch_gain = lerpf(0.72, 0.88, offshore_t)
		heave = b.x * _buoyancy_blend
		wave_pitch = clampf(pitch_base * pitch_gain * _buoyancy_blend, deg_to_rad(-6.0), deg_to_rad(6.0))
		wave_roll = b.z * 0.78 * _buoyancy_blend
		bow_wave_y = b.w
		_last_h_bow = b.w
		_last_h_stern = b.w - tan(clampf(b.y, -1.2, 1.2)) * (HALF_LEN_BUOY * 2.0)
		_last_h_mid = 2.0 * b.x - 0.5 * (_last_h_bow + _last_h_stern)
		_last_wave_roll_slope = tan(clampf(b.z, -1.2, 1.2))
		if not _is_moored_at_berth:
			var beam_dot: float = absf(right_xz.dot(OceanPhysics.wind_dir))
			if beam_dot > 0.65:
				var beam_t: float = clampf((beam_dot - 0.65) / 0.35, 0.0, 1.0)
				wave_roll *= (1.0 + 0.22 * beam_t)

	var spd_mps: float = _hydro.surge_mps if _hydro != null else 0.0
	var speed_ratio: float = clampf(spd_mps / 15.2, -0.4, 1.0)
	var trim_pitch: float = deg_to_rad(speed_ratio * 0.55) * _buoyancy_blend
	var hydro_heel: float = (_hydro.target_turn_heel_rad if _hydro != null else 0.0) * _buoyancy_blend

	# 2nd-order spring-damper flotation for 5,400-ton frigate (heavy authoritative heave/pitch/roll; damped smoothly when docked)
	var target_pitch: float = clampf(wave_pitch + trim_pitch, deg_to_rad(-6.0), deg_to_rad(6.0))
	var target_roll: float = clampf(wave_roll + hydro_heel, -0.34, 0.34)
	var k_heave: float = 6.2
	var k_pitch: float = 5.8
	var k_roll: float = 5.2
	var damp: float = 1.05 if _is_moored_at_berth else 0.72
	var c_heave: float = 2.0 * damp * sqrt(k_heave)
	var c_pitch: float = 2.0 * damp * sqrt(k_pitch)
	var c_roll: float = 2.0 * damp * sqrt(k_roll)
	_heave_vel += ((heave - _sm_heave) * k_heave - _heave_vel * c_heave) * dt
	_pitch_vel += ((target_pitch - _sm_pitch) * k_pitch - _pitch_vel * c_pitch) * dt
	_roll_vel += ((target_roll - _sm_roll) * k_roll - _roll_vel * c_roll) * dt
	_sm_heave = clampf(_sm_heave + _heave_vel * dt, -14.0, 14.0)
	_sm_pitch = clampf(_sm_pitch + _pitch_vel * dt, deg_to_rad(-6.0), deg_to_rad(6.0))
	_sm_roll = clampf(_sm_roll + _roll_vel * dt, -0.36, 0.36)

	if _hull_root != null:
		_hull_root.position = Vector3(0.0, _sm_heave, 0.0)
		_hull_root.rotation = Vector3(_sm_pitch, 0.0, _sm_roll)

	# Bow Slam factor for ShipBowWaveVFX 2-tier spray in rough / 14m storm seas (suppressed while berthed!)
	if _slam_cooldown > 0.0:
		_slam_cooldown = maxf(0.0, _slam_cooldown - dt)

	var wave_rise_rate: float = (bow_wave_y - _prev_bow_wave_y) / maxf(dt, 0.008)
	_prev_bow_wave_y = bow_wave_y
	var fwd_spd: float = maxf(spd_mps, 0.0)
	var spd_norm_s: float = clampf(fwd_spd / 15.2, 0.0, 1.0)
	var base_slam: float = clampf(
		maxf(0.0, bow_wave_y - 0.75) * 0.42 * spd_norm_s + maxf(0.0, wave_rise_rate - 0.85) * 0.28 * spd_norm_s,
		0.0,
		1.8
	) * (0.0 if _is_moored_at_berth else _buoyancy_blend)
	_bow_slam_factor = lerpf(_bow_slam_factor, base_slam, minf(1.0, 4.0 * dt))
	if not _is_moored_at_berth and _slam_cooldown <= 0.0 and spd_mps >= 0.0 and bow_wave_y > 1.35 and (wave_rise_rate > 1.45 or fwd_spd > 6.5):
		_bow_slam_factor = maxf(_bow_slam_factor, clampf(0.85 + (bow_wave_y - 1.2) * 0.35, 0.85, 2.0))
		_slam_cooldown = 1.45


func _update_vehicle_flag_wind() -> void:
	if _flag_mat == null:
		return
	var wind_dir_xz: Vector2 = GameState.wind_dir_xz if GameState != null else Vector2(-0.70710678, 0.70710678)
	var wind_mps: float = (float(GameState.wind_speed_kmh) * GameState.KMH_TO_MPS) if GameState != null else 0.0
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
	var flag_ph: float = float(OceanPhysics.flag_phase) if OceanPhysics != null else 0.0
	_flag_mat.set_shader_parameter(PARAM_FLAG_WIND_DIR, app_dir)
	_flag_mat.set_shader_parameter(PARAM_FLAG_WIND_STR, app_str)
	_flag_mat.set_shader_parameter(PARAM_FLAG_PHASE, flag_ph)


func _update_mechanical_animations(dt: float) -> void:
	_update_vehicle_flag_wind()
	# 1. Rotating 5P-27 Furke-4 radar dome
	if _furke_radar_pivot != null:
		_furke_radar_pivot.rotation.y = fmod(_furke_radar_pivot.rotation.y + 1.85 * dt, TAU)

	# 2. Twin 5-blade bronze propellers & twin rudders
	var spd: float = _hydro.surge_mps if _hydro != null else 0.0
	var rud: float = _hydro.get_rudder_norm() if _hydro != null else _rudder_cmd
	_prop_spin_angle = fmod(_prop_spin_angle + (spd * 1.15 + _eot_norm * 2.2) * dt, TAU)
	if _prop_port != null:
		_prop_port.rotation.z = _prop_spin_angle
	if _prop_stbd != null:
		_prop_stbd.rotation.z = -_prop_spin_angle
	if _rudder_port != null:
		_rudder_port.rotation.y = -rud * 0.58
	if _rudder_stbd != null:
		_rudder_stbd.rotation.y = -rud * 0.58

	# 3. Animated 1st-person bridge helm wheel & twin CODAG EOT levers
	if _helm_wheel != null:
		_helm_wheel.rotation.z = -rud * 1.85
	var eot_ang: float = -_eot_norm * 0.56
	if _eot_lever_l != null:
		_eot_lever_l.rotation.x = eot_ang
	if _eot_lever_r != null:
		_eot_lever_r.rotation.x = eot_ang

	# 4. Aft Hangar Rolling Shutter Door (rolls cleanly upward to >= 10.51m vertical clearance at open = 1.0;
	#    supports independent Manual Open + Helicopter Request + Commander-inside safety hold!)
	var eff_hangar_target: float = 1.0 if (_hangar_door_manual_open or _hangar_door_heli_req or _is_commander_inside_hangar()) else 0.0
	if absf(_hangar_open_curr - eff_hangar_target) > 0.001:
		_hangar_open_curr = move_toward(_hangar_open_curr, eff_hangar_target, HANGAR_DOOR_SPEED * dt)
		_apply_hangar_door_visual()

	# 5. Port Stealth Boat Bay Gull-Wing Shutter & Overhead Telescopic Davit Rail
	if absf(_boat_bay_open_curr - _boat_bay_open_target) > 0.002:
		_boat_bay_open_curr = move_toward(_boat_bay_open_curr, _boat_bay_open_target, 0.85 * dt)
		if _boat_bay_door_port != null:
			_boat_bay_door_port.rotation.z = -1.52 * _boat_bay_open_curr

	if absf(_boat_davit_curr - _boat_davit_target) > 0.002:
		_boat_davit_curr = move_toward(_boat_davit_curr, _boat_davit_target, 0.65 * dt)
		if _boat_davit_pivot != null:
			_boat_davit_pivot.position.x = _boat_davit_base_x - 3.00 * _boat_davit_curr

	# 6. Midship Paket-NK Torpedo Hull Shutters
	if _torp_door_port_timer > 0.0:
		_torp_door_port_timer = maxf(0.0, _torp_door_port_timer - dt)
	var tp_tgt: float = 1.0 if _torp_door_port_timer > 0.0 else 0.0
	if absf(_torp_door_port_open - tp_tgt) > 0.002:
		_torp_door_port_open = move_toward(_torp_door_port_open, tp_tgt, 1.8 * dt)
		if _torp_door_port != null:
			_torp_door_port.rotation.z = -1.48 * _torp_door_port_open

	if _torp_door_stbd_timer > 0.0:
		_torp_door_stbd_timer = maxf(0.0, _torp_door_stbd_timer - dt)
	var ts_tgt: float = 1.0 if _torp_door_stbd_timer > 0.0 else 0.0
	if absf(_torp_door_stbd_open - ts_tgt) > 0.002:
		_torp_door_stbd_open = move_toward(_torp_door_stbd_open, ts_tgt, 1.8 * dt)
		if _torp_door_stbd != null:
			_torp_door_stbd.rotation.z = 1.48 * _torp_door_stbd_open

	# 7. A-192M 130mm Gun Turret Slew, Pitch & Recoil + Palash CIWS Mounts
	_gun130_yaw_curr = clampf(lerpf(_gun130_yaw_curr, _gun130_yaw_tgt, minf(1.0, 5.5 * dt)), -2.35, 2.35)
	_gun130_pitch_curr = lerpf(_gun130_pitch_curr, _gun130_pitch_tgt, minf(1.0, 6.0 * dt))
	if _gun130_recoil > 0.0:
		_gun130_recoil = maxf(0.0, _gun130_recoil - 2.6 * dt)
	_apply_gun130_transforms()

	_ciws_port_yaw_curr = lerp_angle(_ciws_port_yaw_curr, _ciws_port_yaw_tgt, minf(1.0, 10.0 * dt))
	_ciws_stbd_yaw_curr = lerp_angle(_ciws_stbd_yaw_curr, _ciws_stbd_yaw_tgt, minf(1.0, 10.0 * dt))
	if _ciws_port_pivot != null:
		_ciws_port_pivot.rotation.y = _ciws_port_yaw_curr
	if _ciws_stbd_pivot != null:
		_ciws_stbd_pivot.rotation.y = _ciws_stbd_yaw_curr


func _apply_gun130_transforms() -> void:
	if _gun130_turret_pivot != null:
		_gun130_turret_pivot.rotation.y = _gun130_yaw_curr
	if _gun130_barrel_pivot != null:
		_gun130_barrel_pivot.rotation.x = _gun130_pitch_curr
		_gun130_barrel_pivot.position.z = _gun130_barrel_base_z + 0.56 * _gun130_recoil


func _open_uksk_lid(cell_idx: int) -> void:
	if cell_idx >= 0 and cell_idx < UKSK_CELL_COUNT:
		_uksk_lid_timers[cell_idx] = VLS_LID_HOLD_SEC
		_uksk_lid_angles[cell_idx] = VLS_LID_OPEN_RAD
		if _uksk_lids_mm != null:
			HQ179ModelBuilderScript.set_vls_lid_angle(_uksk_lids_mm, _uksk_lid_base_xforms, cell_idx, VLS_LID_OPEN_RAD)


func _open_redut_lid(cell_idx: int) -> void:
	if cell_idx >= 0 and cell_idx < REDUT_CELL_COUNT:
		_redut_lid_timers[cell_idx] = VLS_LID_HOLD_SEC
		_redut_lid_angles[cell_idx] = VLS_LID_OPEN_RAD
		if _redut_lids_mm != null:
			HQ179ModelBuilderScript.set_vls_lid_angle(_redut_lids_mm, _redut_lid_base_xforms, cell_idx, VLS_LID_OPEN_RAD)


func _update_vls_lids(dt: float) -> void:
	if _uksk_lids_mm != null:
		for i: int in range(UKSK_CELL_COUNT):
			var tm: float = _uksk_lid_timers[i]
			var ang: float = _uksk_lid_angles[i]
			if tm > 0.0:
				_uksk_lid_timers[i] = maxf(0.0, tm - dt)
			elif ang > 0.001:
				var next_ang: float = maxf(0.0, ang - 2.4 * dt)
				_uksk_lid_angles[i] = next_ang
				HQ179ModelBuilderScript.set_vls_lid_angle(_uksk_lids_mm, _uksk_lid_base_xforms, i, next_ang)

	if _redut_lids_mm != null:
		for i: int in range(REDUT_CELL_COUNT):
			var tm: float = _redut_lid_timers[i]
			var ang: float = _redut_lid_angles[i]
			if tm > 0.0:
				_redut_lid_timers[i] = maxf(0.0, tm - dt)
			elif ang > 0.001:
				var next_ang: float = maxf(0.0, ang - 2.6 * dt)
				_redut_lid_angles[i] = next_ang
				HQ179ModelBuilderScript.set_vls_lid_angle(_redut_lids_mm, _redut_lid_base_xforms, i, next_ang)


func _update_weapons_and_vfx(dt: float) -> void:
	var any_active: bool = false

	# 1. 130mm muzzle flash decay
	if _gun130_flash_t > 0.0:
		_gun130_flash_t = maxf(0.0, _gun130_flash_t - dt)
		if _gun130_flash_t > 0.0 and _gun130_muzzle != null:
			any_active = true

	# 2. Step pooled 130mm ballistic shells
	var sim: Node = _resolve_missile_sim()
	for sh: Dictionary in _shells_pool:
		if not bool(sh["active"]):
			continue
		var pos: Vector3 = sh["pos"] as Vector3
		var vel: Vector3 = sh["vel"] as Vector3
		sh["prev_pos"] = pos
		vel.y -= 28.0 * dt
		pos += vel * dt
		sh["pos"] = pos
		sh["vel"] = vel
		var age: float = float(sh["age"]) + dt
		sh["age"] = age

		var hit_shore: bool = false
		var hit: bool = false
		var hit_pos: Vector3 = pos
		# [M8] Check Truong Sa + all 6 offshore satellite/rugged island terrain heights (midpoint + endpoint)
		var prev_p: Vector3 = sh["prev_pos"] as Vector3
		var mid_x: float = (prev_p.x + pos.x) * 0.5
		var mid_y: float = (prev_p.y + pos.y) * 0.5
		var mid_z: float = (prev_p.z + pos.z) * 0.5
		var mid_ty: float = _sample_shell_island_terrain_y(mid_x, mid_z)
		if mid_ty > 0.35 and mid_y <= mid_ty + 1.2:
			hit = true
			hit_shore = true
			hit_pos = Vector3(mid_x, maxf(mid_ty, mid_y), mid_z)
		else:
			var terrain_y: float = _sample_shell_island_terrain_y(pos.x, pos.z)
			if terrain_y > 0.35 and pos.y <= terrain_y + 1.2:
				hit = true
				hit_shore = true
				hit_pos = Vector3(pos.x, maxf(terrain_y, pos.y), pos.z)
		if not hit:
			var wy: float = OceanPhysics.sample_wave_height(pos.x, pos.z) if OceanPhysics != null else 0.0
			if pos.y <= wy or age >= float(sh["max_age"]):
				hit = true
				hit_pos = Vector3(pos.x, wy, pos.z)

		if hit:
			sh["active"] = false
			if sim != null and sim.has_method("spawn_shore_or_water_impact"):
				sim.call("spawn_shore_or_water_impact", hit_pos, hit_shore, 1.15)
			if AudioManager != null and AudioManager.has_method("play_missile_explosion"):
				AudioManager.play_missile_explosion()
			var ex_sh: Node = _resolve_exercise_dir()
			var ex_sh_hit: bool = false
			if ex_sh != null and ex_sh.has_method("is_exercise_active") and bool(ex_sh.call("is_exercise_active")) and ex_sh.has_method("register_weapon_hit"):
				ex_sh_hit = bool(ex_sh.call("register_weapon_hit", hit_pos, 38.0, 55.0, "Pháo A-192M 130mm", "HQ-179 Đinh Tiên Hoàng"))
			if not hit_shore and not ex_sh_hit:
				_apply_non_exercise_sea_hit(hit_pos, 42.0, "Pháo A-192M 130mm", String(sh.get("target_id", "")))
		else:
			any_active = true

	# 3. Emit & step pooled Palash CIWS glowing tracers (live target_id tracking on all 3 burst beats!)
	if _ciws_burst_timer > 0.0:
		_ciws_burst_timer = maxf(0.0, _ciws_burst_timer - dt)
		if not _ciws_target_id.is_empty():
			var live_ciws_pos: Vector3 = _lookup_live_target_pos(_ciws_target_id, Vector3.INF)
			if live_ciws_pos.is_finite():
				_ciws_burst_target = live_ciws_pos
				var rel_live: Vector3 = _hull_root.to_local(live_ciws_pos)
				_ciws_port_yaw_tgt = atan2(-(rel_live.x + 4.45), -(rel_live.z - 35.80))
				_ciws_stbd_yaw_tgt = atan2(-(rel_live.x - 4.45), -(rel_live.z - 35.80))
		_ciws_emit_accum += dt
		while _ciws_emit_accum >= 0.045:
			_ciws_emit_accum -= 0.045
			if _ciws_use_port and _ciws_port_muzzle != null:
				_spawn_ciws_tracer(_ciws_port_muzzle.global_position, _ciws_burst_target)
			if _ciws_use_stbd and _ciws_stbd_muzzle != null:
				_spawn_ciws_tracer(_ciws_stbd_muzzle.global_position, _ciws_burst_target)
		_ciws_hit_accum -= dt
		if _ciws_hit_accum <= 0.0:
			_ciws_hit_accum = 0.36
			if not _ciws_target_id.is_empty():
				var beat_pos: Vector3 = _lookup_live_target_pos(_ciws_target_id, Vector3.INF)
				if beat_pos.is_finite():
					_ciws_burst_target = beat_pos
			if _ciws_burst_target.distance_to(global_position) <= 1850.0:
				var ex_cw: Node = _resolve_exercise_dir()
				var ex_cw_hit: bool = false
				if ex_cw != null and ex_cw.has_method("is_exercise_active") and bool(ex_cw.call("is_exercise_active")) and ex_cw.has_method("register_weapon_hit"):
					ex_cw_hit = bool(ex_cw.call("register_weapon_hit", _ciws_burst_target, 46.0, 28.0, "Palash CIWS 30mm", "HQ-179 Đinh Tiên Hoàng"))
				if not ex_cw_hit:
					_apply_non_exercise_air_hit(_ciws_burst_target, 72.0, "Palash CIWS 30mm", _ciws_target_id)

	for tr: Dictionary in _ciws_pool:
		if not bool(tr["active"]):
			continue
		var p: Vector3 = tr["pos"] as Vector3
		var v: Vector3 = tr["vel"] as Vector3
		p += v * dt
		tr["pos"] = p
		var age: float = float(tr["age"]) + dt
		tr["age"] = age
		if age >= float(tr["max_age"]) or p.y < -2.0:
			tr["active"] = false
		else:
			any_active = true

	# 4. Step pooled Paket-NK 324mm surface-running torpedoes + live target_id homing + island collision!
	for tp: Dictionary in _torp_pool:
		if not bool(tp["active"]):
			continue
		var p: Vector3 = tp["pos"] as Vector3
		var d: Vector3 = tp["dir"] as Vector3
		var spd: float = float(tp["speed"])
		var age: float = float(tp["age"]) + dt
		tp["age"] = age
		var tp_tid: String = String(tp.get("target_id", ""))

		# Live target_id tracking & homing turn after 1.5s water-entry run
		if bool(tp["has_target"]):
			var actual_txz: Vector2 = tp["target_xz"] as Vector2
			var steer_txz: Vector2 = actual_txz
			if not tp_tid.is_empty():
				var live_tp_pos: Vector3 = _lookup_live_target_pos(tp_tid, Vector3.INF)
				if live_tp_pos.is_finite():
					actual_txz = Vector2(live_tp_pos.x, live_tp_pos.z)
					tp["target_xz"] = actual_txz
					var live_tp_vel: Vector3 = _lookup_live_target_vel(tp_tid)
					var est_dist: float = Vector2(actual_txz.x - p.x, actual_txz.y - p.z).length()
					var lead_t: float = clampf(est_dist / maxf(spd, 20.0), 0.0, 2.5) * 0.55
					steer_txz = Vector2(actual_txz.x + live_tp_vel.x * lead_t, actual_txz.y + live_tp_vel.z * lead_t)
			if age > 1.5:
				var dist_actual: float = Vector2(actual_txz.x - p.x, actual_txz.y - p.z).length()
				if dist_actual < 26.0:
					tp["active"] = false
					if sim != null and sim.has_method("spawn_shore_or_water_impact"):
						sim.call("spawn_shore_or_water_impact", p, false, 1.45)
					if AudioManager != null and AudioManager.has_method("play_missile_explosion"):
						AudioManager.play_missile_explosion()
					var ex_tp: Node = _resolve_exercise_dir()
					var ex_tp_hit: bool = false
					if ex_tp != null and ex_tp.has_method("is_exercise_active") and bool(ex_tp.call("is_exercise_active")):
						if ex_tp.has_method("report_weapon_impact"):
							ex_tp_hit = bool(ex_tp.call("report_weapon_impact", p, 36.0, 95.0, "Ngư lôi Paket-NK 324mm", "HQ-179 Đinh Tiên Hoàng"))
						elif ex_tp.has_method("register_weapon_hit"):
							ex_tp_hit = bool(ex_tp.call("register_weapon_hit", p, 36.0, 95.0, "Ngư lôi Paket-NK 324mm", "HQ-179 Đinh Tiên Hoàng"))
					if ex_tp_hit:
						announcement_requested.emit("[HQ-179] Ngư lôi Paket-NK 324mm đánh trúng mục tiêu mặt nước!")
					else:
						_apply_non_exercise_sea_hit(p, 42.0, "Ngư lôi Paket-NK 324mm", tp_tid)
					continue
				var to_t := Vector3(steer_txz.x - p.x, 0.0, steer_txz.y - p.z)
				var dist_t: float = to_t.length()
				if dist_t > 1.0:
					var desired: Vector3 = to_t / dist_t
					d = d.lerp(desired, minf(1.0, 1.45 * dt)).normalized()
					tp["dir"] = d

		var step_d: float = spd * dt
		p += d * step_d
		var wy: float = OceanPhysics.sample_wave_height(p.x, p.z) if OceanPhysics != null else 0.0
		p.y = wy + 0.08
		tp["pos"] = p
		var dist_tr: float = float(tp["dist_traveled"]) + step_d
		tp["dist_traveled"] = dist_tr

		# Strict island collision check (Truong Sa + all 6 offshore islands -> NEVER swim through land!)
		if _is_point_inside_any_island(p.x, p.z):
			tp["active"] = false
			if sim != null and sim.has_method("spawn_shore_or_water_impact"):
				sim.call("spawn_shore_or_water_impact", Vector3(p.x, maxf(wy, 0.5), p.z), true, 1.15)
			if AudioManager != null and AudioManager.has_method("play_missile_explosion"):
				AudioManager.play_missile_explosion()
			continue

		# Shift wake history ring (zero alloc!)
		var wa: float = float(tp["wake_accum"]) + dt
		if wa >= 0.16:
			wa = 0.0
			var wp: PackedVector3Array = tp["wake_pts"] as PackedVector3Array
			var wc: int = mini(int(tp["wake_count"]) + 1, TORP_WAKE_PTS)
			for k: int in range(wc - 1, 0, -1):
				wp[k] = wp[k - 1]
			wp[0] = p
			tp["wake_count"] = wc
		tp["wake_accum"] = wa

		if dist_tr >= float(tp["max_range"]) or age >= float(tp["max_age"]):
			tp["active"] = false
			if sim != null and sim.has_method("spawn_shore_or_water_impact"):
				sim.call("spawn_shore_or_water_impact", p, false, 1.30)
			if AudioManager != null and AudioManager.has_method("play_missile_explosion"):
				AudioManager.play_missile_explosion()
			var ex_tp_end: Node = _resolve_exercise_dir()
			var ex_end_hit: bool = false
			if ex_tp_end != null and ex_tp_end.has_method("is_exercise_active") and bool(ex_tp_end.call("is_exercise_active")) and ex_tp_end.has_method("register_weapon_hit"):
				ex_end_hit = bool(ex_tp_end.call("register_weapon_hit", p, 34.0, 85.0, "Ngư lôi Paket-NK 324mm", "HQ-179 Đinh Tiên Hoàng"))
			if not ex_end_hit:
				_apply_non_exercise_sea_hit(p, 38.0, "Ngư lôi Paket-NK 324mm", tp_tid)
		else:
			any_active = true

	# 5. Rebuild shared ImmediateMesh ONLY when active (0 DC when idle!)
	if not any_active:
		if _vfx_has_active:
			_vfx_mesh.clear_surfaces()
			_vfx_mi.visible = false
			_vfx_has_active = false
		return

	_vfx_has_active = true
	_vfx_mi.visible = true
	_vfx_mesh.clear_surfaces()
	_vfx_mesh.surface_begin(Mesh.PRIMITIVE_TRIANGLES)

	# 130mm Muzzle Flash Cross-Quad
	if _gun130_flash_t > 0.0 and _gun130_muzzle != null:
		var mf: Vector3 = _gun130_muzzle.global_position
		var fwd: Vector3 = -_gun130_muzzle.global_basis.z
		var right: Vector3 = _gun130_muzzle.global_basis.x
		var up: Vector3 = _gun130_muzzle.global_basis.y
		var sc: float = (_gun130_flash_t / 0.16) * 4.8
		var fcol := Color(1.0, 0.82, 0.34, clampf(_gun130_flash_t / 0.12, 0.0, 0.92))
		_imm_quad(mf - right * (sc * 0.45), mf + right * (sc * 0.45), mf + fwd * sc + right * (sc * 0.12), mf + fwd * sc - right * (sc * 0.12), fcol)
		_imm_quad(mf - up * (sc * 0.45), mf + up * (sc * 0.45), mf + fwd * sc + up * (sc * 0.12), mf + fwd * sc - up * (sc * 0.12), fcol)

	# 130mm Ballistic Shell Glowing Streaks
	var shell_col := Color(1.0, 0.88, 0.42, 0.95)
	for sh: Dictionary in _shells_pool:
		if not bool(sh["active"]):
			continue
		var p: Vector3 = sh["pos"] as Vector3
		var v: Vector3 = sh["vel"] as Vector3
		var tail: Vector3 = p - v.normalized() * 14.0
		_imm_ribbon_seg(tail, p, 0.42, shell_col)

	# Palash CIWS Rapid Red-Orange Glowing Tracers
	var ciws_col := Color(1.0, 0.48, 0.18, 0.95)
	for tr: Dictionary in _ciws_pool:
		if not bool(tr["active"]):
			continue
		var p: Vector3 = tr["pos"] as Vector3
		var v: Vector3 = tr["vel"] as Vector3
		var tail: Vector3 = p - v.normalized() * 16.0
		_imm_ribbon_seg(tail, p, 0.24, ciws_col)

	# Paket-NK 324mm Torpedo Body & White Surface Bubble Wake Ribbon
	var torp_col := Color(0.16, 0.24, 0.28, 1.0)
	for tp: Dictionary in _torp_pool:
		if not bool(tp["active"]):
			continue
		var p: Vector3 = tp["pos"] as Vector3
		var d: Vector3 = tp["dir"] as Vector3
		_imm_ribbon_seg(p - d * 3.2, p + d * 0.8, 0.36, torp_col)
		var wp: PackedVector3Array = tp["wake_pts"] as PackedVector3Array
		var wc: int = int(tp["wake_count"])
		for k: int in range(wc - 1):
			var frac: float = 1.0 - float(k) / float(maxi(1, wc - 1))
			var wcol := Color(0.92, 0.98, 1.0, frac * 0.78)
			_imm_flat_ribbon(wp[k], wp[k + 1], 0.55 + (1.0 - frac) * 1.45, wcol)

	_vfx_mesh.surface_end()


func _spawn_ciws_tracer(origin: Vector3, tgt: Vector3) -> void:
	for tr: Dictionary in _ciws_pool:
		if not bool(tr["active"]):
			var dir: Vector3 = (tgt - origin)
			dir = dir.normalized() if dir.length_squared() > 1.0 else (-_hull_root.global_basis.z)
			# Subtle authentic rotary cannon dispersion cone
			dir = (dir + Vector3(randf_range(-0.022, 0.022), randf_range(-0.018, 0.018), randf_range(-0.022, 0.022))).normalized()
			tr["active"] = true
			tr["pos"] = origin
			tr["vel"] = dir * 480.0
			tr["age"] = 0.0
			tr["max_age"] = 1.25
			return


func _imm_quad(a: Vector3, b: Vector3, c: Vector3, d: Vector3, col: Color) -> void:
	_vfx_mesh.surface_set_color(col); _vfx_mesh.surface_add_vertex(a)
	_vfx_mesh.surface_set_color(col); _vfx_mesh.surface_add_vertex(b)
	_vfx_mesh.surface_set_color(col); _vfx_mesh.surface_add_vertex(c)
	_vfx_mesh.surface_set_color(col); _vfx_mesh.surface_add_vertex(a)
	_vfx_mesh.surface_set_color(col); _vfx_mesh.surface_add_vertex(c)
	_vfx_mesh.surface_set_color(col); _vfx_mesh.surface_add_vertex(d)


func _imm_ribbon_seg(a: Vector3, b: Vector3, half_w: float, col: Color) -> void:
	var seg: Vector3 = b - a
	if seg.length_squared() < 0.001:
		return
	var side: Vector3 = seg.cross(Vector3.UP)
	if side.length_squared() < 0.001:
		side = Vector3.RIGHT
	side = side.normalized() * half_w
	var up: Vector3 = seg.cross(side).normalized() * half_w
	_imm_quad(a - side, a + side, b + side, b - side, col)
	_imm_quad(a - up, a + up, b + up, b - up, col)


func _imm_flat_ribbon(a: Vector3, b: Vector3, half_w: float, col: Color) -> void:
	var seg: Vector3 = b - a
	seg.y = 0.0
	if seg.length_squared() < 0.001:
		return
	var side: Vector3 = Vector3(-seg.z, 0.0, seg.x).normalized() * half_w
	_imm_quad(a - side, a + side, b + side, b - side, col)


func _update_wake_and_audio(dt: float) -> void:
	var spd_signed: float = _hydro.surge_mps if _hydro != null else 0.0
	var spd: float = absf(spd_signed)
	var rud: float = _hydro.get_rudder_norm() if _hydro != null else _rudder_cmd
	var drift_rad: float = _hydro.drift_angle_rad if _hydro != null else 0.0
	var fwd_xz := Vector2(-sin(_yaw), -cos(_yaw))
	var right_xz := Vector2(cos(_yaw), -sin(_yaw))
	var stern_w: Vector3 = to_global(Vector3(0.0, 0.08, 67.2))
	if _wake_trail != null and _wake_trail.has_method("update_trail"):
		_wake_trail.call("update_trail", dt, Vector2(stern_w.x, stern_w.z), fwd_xz, right_xz, spd_signed, drift_rad, absf(_eot_norm), true)
	if _bow_wave_vfx != null and is_instance_valid(_bow_wave_vfx):
		var slam_pass: float = _bow_slam_factor if spd_signed >= 0.0 else 0.0
		if not _is_moored_at_berth and spd_signed > 1.0 and _bow_encounter > 0.55:
			var enc_boost: float = clampf((_bow_encounter - 0.55) / 0.45, 0.0, 1.0) * clampf(spd_signed / 12.0, 0.25, 1.0) * 0.65
			slam_pass = clampf(slam_pass + enc_boost, 0.0, 1.5)
		var fwd_n: Vector2 = fwd_xz.normalized() if fwd_xz.length_squared() > 1e-6 else Vector2(0.0, -1.0)
		var vfx_bow_enc: float = 0.5
		if OceanPhysics != null and OceanPhysics.wind_dir.length_squared() > 1e-6:
			vfx_bow_enc = clampf(0.5 - 0.5 * fwd_n.dot(OceanPhysics.wind_dir), 0.0, 1.0)
		var hull_y: float = _sm_heave
		var pitch_sin: float = sin(_sm_pitch)
		var bow_world_y: float = hull_y + HALF_LEN_BUOY * pitch_sin
		var stern_world_y: float = hull_y - HALF_LEN_BUOY * pitch_sin
		var bow_submerge: float = 0.0 if _is_moored_at_berth else maxf(0.0, _last_h_bow - bow_world_y)
		var wind_side_signed: float = right_xz.dot(GameState.wind_dir_xz) if GameState != null else 0.0
		var roll_slope_local: float = clampf(_last_wave_roll_slope - sin(_sm_roll), -0.45, 0.45)
		var hull_wave_profile: Vector4 = Vector4.ZERO
		if not _is_moored_at_berth:
			hull_wave_profile = Vector4(
				_last_h_bow - bow_world_y,
				_last_h_mid - hull_y,
				_last_h_stern - stern_world_y,
				roll_slope_local
			)
		_bow_wave_vfx.update_vfx(
			dt,
			spd_signed,
			drift_rad,
			slam_pass,
			not _is_moored_at_berth,
			vfx_bow_enc,
			bow_submerge,
			wind_side_signed,
			0.0,
			hull_wave_profile
		)
	if _boil_mi != null and _boil_mat != null:
		var pwr: float = clampf(maxf(spd / 12.0, absf(_eot_norm) * 0.88), 0.0, 1.0)
		_boil_mi.visible = (not _is_moored_at_berth) and (pwr > 0.04)
		if _boil_mi.visible:
			var stern_wy: float = _sm_heave
			var stern_n := Vector3.UP
			if OceanPhysics != null:
				if OceanPhysics.has_method("sample_wave_height"):
					stern_wy = float(OceanPhysics.sample_wave_height(stern_w.x, stern_w.z))
				if OceanPhysics.has_method("sample_wave_normal"):
					stern_n = OceanPhysics.sample_wave_normal(stern_w.x, stern_w.z, 4.5)
			_boil_mi.position = Vector3(0.0, stern_wy, 67.2)
			var wash_aft_xz := Vector3(sin(_yaw), 0.0, cos(_yaw))
			var wash_right: Vector3 = stern_n.cross(wash_aft_xz)
			if wash_right.length_squared() < 1e-6:
				wash_right = Vector3(cos(_yaw), 0.0, -sin(_yaw))
			else:
				wash_right = wash_right.normalized()
			var wash_aft: Vector3 = wash_right.cross(stern_n).normalized()
			var world_wash_basis := Basis(wash_right, stern_n, wash_aft)
			var local_wash_basis: Basis = global_transform.basis.orthonormalized().transposed() * world_wash_basis
			_boil_mi.rotation = local_wash_basis.get_euler(EULER_ORDER_ZXY)
			var reversing: bool = (spd_signed < -0.35) or (_eot_norm < -0.05)
			_boil_scroll = fposmod(_boil_scroll + dt * (0.85 + spd * 0.24 + absf(_eot_norm) * 1.45), 100.0)
			var day_f: float = float(GameState.day_factor) if GameState != null else 0.85
			var lc: Color = GameState.light_color if GameState != null else Color(1.0, 0.92, 0.78)
			var storm_f: float = float(GameState.storm_factor) if GameState != null else 0.0
			_boil_mat.set_shader_parameter(PARAM_BOIL_POWER, pwr)
			_boil_mat.set_shader_parameter(PARAM_BOIL_RUDDER, rud)
			_boil_mat.set_shader_parameter(PARAM_BOIL_SCROLL, _boil_scroll)
			_boil_mat.set_shader_parameter(PARAM_BOIL_FLOW_DIR, -0.6 if reversing else 1.0)
			_boil_mat.set_shader_parameter(PARAM_BOIL_DAY_FACTOR, day_f)
			_boil_mat.set_shader_parameter(PARAM_BOIL_SUN_COLOR, lc)
			_boil_mat.set_shader_parameter(PARAM_BOIL_STORM_FACTOR, storm_f)
	if _engine_player != null and is_instance_valid(_engine_player):
		var ext_live_cam: bool = (
			_is_cic_obs_cam_live()
			or (
				InteriorManager != null
				and InteriorManager.has_method("is_external_uav_pilot_view_active")
				and bool(InteriorManager.call("is_external_uav_pilot_view_active"))
			)
		)
		var mute_for_interior: bool = (_suspended_for_interior or is_camera_inside_interior()) and not ext_live_cam
		var eng_load: float = clampf(maxf(absf(_eot_norm), spd / 15.2), 0.0, 1.0)
		if not mute_for_interior and (_is_controlled or eng_load > 0.05):
			if not _engine_player.playing:
				_engine_player.play()
			_engine_player.pitch_scale = lerpf(0.76, 1.48, eng_load)
			_engine_player.volume_db = lerpf(-26.0, -11.0, eng_load)
		elif _engine_player.playing:
			_engine_player.stop()


func _update_cameras(_dt: float) -> void:
	if not _is_controlled or _drone_remote_paused:
		return
	if _binoculars_active and _cam_mode == CamMode.EXTERIOR_ORBIT and _bridge_cam != null:
		_bridge_cam.position = _bridge_cam_local
		_bridge_cam.rotation = Vector3(_bridge_look_pitch, _bridge_look_yaw, 0.0)
		return
	if _cam_mode == CamMode.EXTERIOR_ORBIT and _orbit_cam != null:
		var pivot := Vector3(0.0, 11.5, 0.0)
		var cp: float = cos(_orbit_pitch)
		var sp: float = sin(_orbit_pitch)
		var off := Vector3(sin(_orbit_yaw_off) * cp, sp, cos(_orbit_yaw_off) * cp) * _orbit_dist
		_orbit_cam.position = pivot + off
		var wy: float = OceanPhysics.sample_wave_height(_orbit_cam.global_position.x, _orbit_cam.global_position.z) if OceanPhysics != null else 0.0
		if _orbit_cam.global_position.y < wy + 2.5:
			_orbit_cam.global_position.y = wy + 2.5
		_orbit_cam.look_at(to_global(pivot), Vector3.UP)
	elif _cam_mode == CamMode.BRIDGE_FPP and _bridge_cam != null:
		_bridge_cam.position = _bridge_cam_local
		_bridge_cam.rotation = Vector3(_bridge_look_pitch, _bridge_look_yaw, 0.0)
	elif _cam_mode == CamMode.DECK_WALK and _walk_cam != null:
		_walk_cam.position = _walk_local_pos + Vector3(0.0, 1.66, 0.0)
		_walk_cam.rotation = Vector3(_walk_look_pitch, _walk_look_yaw, 0.0)


# ==============================================================================
# WALKABLE EXTERIOR DECKS & 360-DEG GLASS BRIDGE (ZERO-ALLOC WALL-SLIDING)
# ==============================================================================

func _sync_player_onboard_transform() -> void:
	var pl: Node3D = _player_ref if (_player_ref != null and is_instance_valid(_player_ref)) else _cached_player
	if pl == null or not is_instance_valid(pl):
		return
	var local_ref: Vector3 = _walk_local_pos if _cam_mode == CamMode.DECK_WALK else BRIDGE_RETURN_LOCAL
	var world_ref: Vector3 = _hull_root.to_global(local_ref) if _hull_root != null else to_global(local_ref)
	pl.global_position = world_ref
	if pl is CharacterBody3D:
		(pl as CharacterBody3D).velocity = Vector3.ZERO
	_sync_player_hull_guard(is_camera_inside_interior())


func _is_commander_inside_hangar() -> bool:
	if not _is_controlled or _suspended_for_interior or _cam_mode != CamMode.DECK_WALK:
		return false
	return (
		absf(_walk_local_pos.x) <= 4.15
		and _walk_local_pos.z >= 34.00
		and _walk_local_pos.z <= 47.75
		and absf(_walk_local_pos.y - 5.40) < 1.50
	)


func _get_ka27_footprint_local() -> Vector3:
	if _ka27_heli == null or not is_instance_valid(_ka27_heli) or _hull_root == null:
		return Vector3.INF
	if _ka27_heli.has_method("get_world_footprint_local"):
		var fp_v: Variant = _ka27_heli.call("get_world_footprint_local")
		if fp_v is Vector3:
			return fp_v as Vector3
	return _hull_root.to_local(_ka27_heli.global_position)


func _step_deck_walk(dt: float) -> void:
	if _is_input_blocked() or _is_cic_ui_active():
		_touch_move = Vector2.ZERO
		_is_sprinting_now = false
		_mouse_dragging = false
		return
	# Zero-trap push-out if Ka-27PL taxis out, taxis in, or lands onto Commander's position!
	if _is_ka27_blocking_deck_point(_walk_local_pos.x, _walk_local_pos.z, _walk_local_pos.y):
		var heli_local: Vector3 = _get_ka27_footprint_local()
		var heli_x: float = heli_local.x if heli_local.is_finite() else 0.0
		var stbd_x: float = maxf(2.45, heli_x + 2.45)
		var port_x: float = minf(-2.45, heli_x - 2.45)
		var stbd_y: float = _sample_walkable_deck_y(stbd_x, _walk_local_pos.z, _walk_local_pos.y)
		var port_y: float = _sample_walkable_deck_y(port_x, _walk_local_pos.z, _walk_local_pos.y)
		var stbd_ok: bool = is_finite(stbd_y)
		var port_ok: bool = is_finite(port_y)
		var push_x: float = INF
		var push_y: float = _walk_local_pos.y
		if stbd_ok and port_ok:
			if absf(stbd_x - _walk_local_pos.x) <= absf(port_x - _walk_local_pos.x):
				push_x = stbd_x
				push_y = stbd_y
			else:
				push_x = port_x
				push_y = port_y
		elif stbd_ok:
			push_x = stbd_x
			push_y = stbd_y
		elif port_ok:
			push_x = port_x
			push_y = port_y
		else:
			var fb_stbd_y: float = _sample_walkable_deck_y(2.45, _walk_local_pos.z, _walk_local_pos.y)
			var fb_port_y: float = _sample_walkable_deck_y(-2.45, _walk_local_pos.z, _walk_local_pos.y)
			if is_finite(fb_stbd_y) and (not is_finite(fb_port_y) or _walk_local_pos.x >= 0.0):
				push_x = 2.45
				push_y = fb_stbd_y
			elif is_finite(fb_port_y):
				push_x = -2.45
				push_y = fb_port_y
		if is_finite(push_x):
			_walk_local_pos.x = move_toward(_walk_local_pos.x, push_x, 8.5 * dt)
			_walk_local_pos.y = lerpf(_walk_local_pos.y, push_y, minf(1.0, 14.0 * dt))

	# While Commander is inside hangar, _update_mechanical_animations() opens the rolling shutter automatically
	# (eff_hangar_target = 1.0), so NEVER push Commander backwards into Ka-27PL while the door is opening!
	var in_hangar_door_band: bool = (
		absf(_walk_local_pos.x) <= 4.15
		and _walk_local_pos.z >= 34.00
		and _walk_local_pos.z <= 47.85
		and absf(_walk_local_pos.y - 5.40) < 1.50
	)
	if in_hangar_door_band and _hangar_open_curr <= 0.35 and (not _hangar_door_manual_open) and (not _hangar_door_heli_req) and (not _is_commander_inside_hangar()):
		_walk_local_pos.z = move_toward(_walk_local_pos.z, 48.60, 6.5 * dt)
		_walk_local_pos.y = lerpf(_walk_local_pos.y, 5.40, minf(1.0, 14.0 * dt))
	var in_x: float = _touch_move.x
	var in_z: float = _touch_move.y
	if Input.is_key_pressed(KEY_W) or Input.is_key_pressed(KEY_UP):
		in_z -= 1.0
	if Input.is_key_pressed(KEY_S) or Input.is_key_pressed(KEY_DOWN):
		in_z += 1.0
	if Input.is_key_pressed(KEY_A) or Input.is_key_pressed(KEY_LEFT):
		in_x -= 1.0
	if Input.is_key_pressed(KEY_D) or Input.is_key_pressed(KEY_RIGHT):
		in_x += 1.0

	var input_len_sq: float = in_x * in_x + in_z * in_z
	var shift_pressed: bool = Input.is_key_pressed(KEY_SHIFT) or (_has_sprint_action and Input.is_action_pressed(&"sprint"))
	var wants_sprint: bool = (input_len_sq > 0.0004) and (not _binoculars_active) and (shift_pressed or _touch_sprint_active)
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

	var moved_any: bool = false
	if input_len_sq > 0.0004:
		var mag: float = minf(1.0, sqrt(input_len_sq))
		var move_dir := Vector3(in_x, 0.0, in_z).normalized()
		var rotated: Vector3 = Basis(Vector3.UP, _walk_look_yaw) * move_dir
		var spd: float = (5.4 if sprinting else 3.5) * mag
		var total_step: Vector3 = rotated * spd * dt
		var step_dist: float = sqrt(total_step.x * total_step.x + total_step.z * total_step.z)
		var sub_steps: int = clampi(int(ceilf(step_dist / 0.075)), 1, 4)
		var sub_dt: float = dt / float(sub_steps)
		var step_v: Vector3 = total_step / float(sub_steps)

		# Tunnel-proof 3-step smooth wall-sliding (full diagonal -> X-only -> Z-only, <= 7.5cm substeps!)
		var moved: bool = false
		for _si: int in range(sub_steps):
			var cand_x: float = _walk_local_pos.x + step_v.x
			var cand_z: float = _walk_local_pos.z + step_v.z
			var floor_y: float = _sample_walkable_deck_y(cand_x, cand_z, _walk_local_pos.y)
			if is_finite(floor_y):
				_walk_local_pos.x = cand_x
				_walk_local_pos.z = cand_z
				var y_rate: float = 22.0 if absf(floor_y - _walk_local_pos.y) > 0.08 else 16.0
				_walk_local_pos.y = lerpf(_walk_local_pos.y, floor_y, minf(1.0, y_rate * sub_dt))
				moved = true
			else:
				var fy_x: float = _sample_walkable_deck_y(cand_x, _walk_local_pos.z, _walk_local_pos.y)
				if is_finite(fy_x):
					_walk_local_pos.x = cand_x
					var y_rate_x: float = 22.0 if absf(fy_x - _walk_local_pos.y) > 0.08 else 16.0
					_walk_local_pos.y = lerpf(_walk_local_pos.y, fy_x, minf(1.0, y_rate_x * sub_dt))
					moved = true
				else:
					var fy_z: float = _sample_walkable_deck_y(_walk_local_pos.x, cand_z, _walk_local_pos.y)
					if is_finite(fy_z):
						_walk_local_pos.z = cand_z
						var y_rate_z: float = 22.0 if absf(fy_z - _walk_local_pos.y) > 0.08 else 16.0
						_walk_local_pos.y = lerpf(_walk_local_pos.y, fy_z, minf(1.0, y_rate_z * sub_dt))
						moved = true

		moved_any = moved
		if moved:
			if sprinting and GameState != null:
				_time_since_sprint = 0.0
				var next_stam: float = GameState.add_stamina(-STAMINA_SPRINT_DRAIN_DECK * dt)
				if next_stam <= STAMINA_SPRINT_EXHAUST_AT:
					_sprint_exhausted = true
					_is_sprinting_now = false
					sprinting = false
			_walk_step_timer -= dt * (1.28 if sprinting else 1.0)
			if _walk_step_timer <= 0.0:
				_walk_step_timer = 0.42
				if AudioManager != null and AudioManager.has_method("play_footstep"):
					AudioManager.play_footstep("concrete")
		else:
			_is_sprinting_now = false
			sprinting = false
	else:
		_is_sprinting_now = false

	# Passive deck stamina regeneration after 1.5s without sprinting (+4.0/s standing, +1.8/s walking)
	if not _is_sprinting_now:
		_time_since_sprint = minf(_time_since_sprint + dt, 10.0)
		if _time_since_sprint >= STAMINA_REGEN_DELAY_SEC and GameState != null and GameState.stamina < 100.0:
			var regen_rate: float = STAMINA_REGEN_WALK_RATE if moved_any else STAMINA_REGEN_IDLE_RATE
			GameState.add_stamina(regen_rate * dt)

	# Smooth deck-sprint FOV lerp +5.5 deg (yields 100% whenever Binoculars are active!)
	if _walk_cam != null and is_instance_valid(_walk_cam) and not _binoculars_active:
		var want_fov: float = WALK_CAM_BASE_FOV + (SPRINT_FOV_BOOST_DEG if (_is_sprinting_now and moved_any) else 0.0)
		if absf(_walk_cam.fov - want_fov) > 0.02:
			_walk_cam.fov = lerpf(_walk_cam.fov, want_fov, clampf(dt * 8.0, 0.0, 1.0))
		else:
			_walk_cam.fov = want_fov

	_scan_deck_walk_interact_prompts()


func _is_ka27_blocking_deck_point(lx: float, lz: float, cur_y: float) -> bool:
	if cur_y < 4.2 or cur_y > 8.6:
		return false
	var heli_local: Vector3 = _get_ka27_footprint_local()
	if not heli_local.is_finite():
		return false
	if heli_local.y < 4.0 or heli_local.y > 8.8:
		return false
	var dx: float = lx - heli_local.x
	var dz: float = lz - heli_local.z
	if absf(dx) > 2.35 or dz < -5.35 or dz > 6.35:
		return false
	# Forward nose + chunky cabin + splayed heavy main landing gear wheels (leaves ~2.0m clear aisles on both sides!)
	if absf(dx) <= 2.02 and dz >= -5.20 and dz <= 2.55:
		return true
	# Narrow aft tail boom
	if absf(dx) <= 0.82 and dz >= 2.55 and dz <= 4.65:
		return true
	# Broad horizontal stabilizer + twin vertical tail fins
	if absf(dx) <= 2.15 and dz >= 4.65 and dz <= 6.25:
		return true
	return false


func _is_blocked_on_deck(lx: float, lz: float, cur_y: float, include_deck_only: bool = true) -> bool:
	if _is_ka27_blocking_deck_point(lx, lz, cur_y):
		return true
	for i: int in range(_walk_blockers.size()):
		var b: Dictionary = _walk_blockers[i]
		if not include_deck_only and b.has("deck_only") and bool(b["deck_only"]):
			continue
		if cur_y < float(b["min_y"]) or cur_y > float(b["max_y"]):
			continue
		if String(b["type"]) == "circle":
			var dx: float = lx - float(b["x"])
			var dz: float = lz - float(b["z"])
			var rr: float = float(b["r"])
			if dx * dx + dz * dz < rr * rr:
				return true
		else:
			if lx >= float(b["min_x"]) and lx <= float(b["max_x"]) and lz >= float(b["min_z"]) and lz <= float(b["max_z"]):
				return true
	return false


func _sample_walkable_deck_y(lx: float, lz: float, cur_y: float) -> float:
	if _is_blocked_on_deck(lx, lz, cur_y, false):
		return INF

	# 1. Prioritize exterior & interior staircases S1..S8 strictly within active vertical elevation band (dy < 1.10m!)
	var best_stair_y: float = INF
	var best_stair_dy: float = 1.10
	for i: int in range(_stairs.size()):
		var st: Dictionary = _stairs[i]
		var y_a: float = float(st["y_a"])
		var y_b: float = float(st["y_b"])
		if cur_y < minf(y_a, y_b) - 1.10 or cur_y > maxf(y_a, y_b) + 1.10:
			continue
		var x0: float = float(st["min_x"])
		var x1: float = float(st["max_x"])
		var za: float = float(st["z_a"])
		var zb: float = float(st["z_b"])
		var z_lo: float = minf(za, zb) - 0.28
		var z_hi: float = maxf(za, zb) + 0.28
		if lx >= x0 and lx <= x1 and lz >= z_lo and lz <= z_hi:
			var t: float = clampf((lz - za) / (zb - za), 0.0, 1.0) if absf(zb - za) > 0.01 else 0.0
			var sy: float = lerpf(y_a, y_b, t)
			var dy: float = absf(sy - cur_y)
			if dy < best_stair_dy:
				best_stair_dy = dy
				best_stair_y = sy
	if is_finite(best_stair_y):
		return best_stair_y

	# Under-stair deck-level blockers prevent ducking underneath exterior staircases on main deck (Y = 5.40)
	# without blocking valid stair ascents/descents handled in step 1 above!
	if _is_blocked_on_deck(lx, lz, cur_y, true):
		return INF

	# 2. Exterior & 5-Deck Interior Walk Zones strictly filtered by vertical proximity (<= 1.35m)
	#    so stacked decks (Y = -1.60, +2.05, +5.45, +9.00, +12.60) NEVER collide!
	var best_y: float = INF
	var best_dy: float = 1.35
	for i: int in range(_walk_zones.size()):
		var wz: Dictionary = _walk_zones[i]
		if wz.has("portal_id"):
			if not _is_portal_passable(String(wz["portal_id"])):
				continue
		if wz.has("x_half_z_min"):
			var z0: float = float(wz["min_z"])
			var z1: float = float(wz["max_z"])
			if lz >= z0 and lz <= z1:
				var u: float = clampf((lz - z0) / maxf(0.01, z1 - z0), 0.0, 1.0)
				var xh: float = lerpf(float(wz["x_half_z_min"]), float(wz["x_half_z_max"]), u)
				if absf(lx) <= xh:
					var fy: float = lerpf(float(wz["y_z_min"]), float(wz["y_z_max"]), u)
					var dy: float = absf(fy - cur_y)
					if dy < best_dy:
						best_dy = dy
						best_y = fy
		elif wz.has("min_x_z_min"):
			var z0: float = float(wz["min_z"])
			var z1: float = float(wz["max_z"])
			if lz >= z0 and lz <= z1:
				var u: float = clampf((lz - z0) / maxf(0.01, z1 - z0), 0.0, 1.0)
				var lx_min: float = lerpf(float(wz["min_x_z_min"]), float(wz["min_x_z_max"]), u)
				var lx_max: float = lerpf(float(wz["max_x_z_min"]), float(wz["max_x_z_max"]), u)
				if lx >= lx_min and lx <= lx_max:
					var fy: float = float(wz["floor_y"])
					var dy: float = absf(fy - cur_y)
					if dy < best_dy:
						best_dy = dy
						best_y = fy
		else:
			var fy: float = float(wz["floor_y"])
			var dy: float = absf(fy - cur_y)
			if dy >= best_dy:
				continue
			if lx >= float(wz["min_x"]) and lx <= float(wz["max_x"]) and lz >= float(wz["min_z"]) and lz <= float(wz["max_z"]):
				best_dy = dy
				best_y = fy

	# 3. Walkable Helicopter Hangar Interior (x in [-4.05..+4.05], z in [34.20..47.25] + 7.1m doorway throat
	#    x in [-3.55..+3.55], z in [47.15..47.85]; also smoothly connected through Portal 3 at X[+1.95..+3.25]!)
	var in_hangar_floor: bool = (
		(
			_hangar_open_curr > HANGAR_WALKABLE_OPEN_THRESHOLD
			or _is_commander_inside_hangar()
			or _is_portal_passable("portal_hangar")
		)
		and absf(lx) <= 4.05
		and lz >= 34.20
		and lz <= 47.25
	)
	var in_hangar_door: bool = (
		_hangar_open_curr > HANGAR_WALKABLE_OPEN_THRESHOLD
		and absf(lx) <= 3.55
		and lz >= 47.15
		and lz <= 47.85
	)
	if in_hangar_floor or in_hangar_door:
		var hdy: float = absf(5.40 - cur_y)
		if hdy < best_dy:
			best_dy = hdy
			best_y = 5.40

	return best_y


func _scan_deck_walk_interact_prompts() -> void:
	var best_id: String = ""
	var best_prompt: String = ""
	var best_d2: float = 1e9
	var inside_hangar_bounds: bool = (absf(_walk_local_pos.x) <= 4.15 and _walk_local_pos.z >= 34.00 and _walk_local_pos.z <= 47.60)
	for i: int in range(_interact_list.size()):
		var it: Dictionary = _interact_list[i]
		var iid: String = String(it["id"])
		var is_portal: bool = (
			_portal_states.has(iid)
			or iid == "hq179_portal_bridge"
			or iid == "hq179_portal_deck"
			or iid == "hq179_portal_hangar"
		)
		if not is_portal:
			var is_interior_act: bool = iid.begins_with("hq179_")
			if is_interior_act and not _is_inside_seamless_interior:
				continue
			if not is_interior_act and _is_inside_seamless_interior:
				continue
		if bool(it.get("inside_hangar_only", false)) and not inside_hangar_bounds:
			continue
		var ip: Vector3 = it["pos"] as Vector3
		var y_tol: float = minf(float(it.get("y_tol", 1.50)), 1.80)
		if absf(_walk_local_pos.y - ip.y) > y_tol:
			continue
		var dx: float = _walk_local_pos.x - ip.x
		var dz: float = _walk_local_pos.z - ip.z
		var d2: float = dx * dx + dz * dz
		var rad: float = float(it["rad"])
		if d2 <= rad * rad and d2 < best_d2:
			best_d2 = d2
			best_id = String(it["id"])
			if best_id == "hangar_door_toggle":
				best_prompt = HANGAR_DOOR_CLOSE_PROMPT if _hangar_door_manual_open else HANGAR_DOOR_OPEN_PROMPT
			elif _portal_states.has(best_id):
				var pst: Dictionary = _portal_states[best_id] as Dictionary
				best_prompt = String(pst["close_prompt"]) if bool(pst["is_open"]) else String(pst["open_prompt"])
			else:
				best_prompt = String(it["prompt"])
	_active_deck_action = best_id
	_active_deck_prompt = best_prompt


func trigger_deck_walk_interact() -> bool:
	if not _is_controlled or _suspended_for_interior or _drone_remote_paused or _cam_mode != CamMode.DECK_WALK or _is_cic_ui_active():
		return false
	var cur_frame: int = Engine.get_process_frames()
	if cur_frame == _last_deck_interact_frame:
		return false
	_scan_deck_walk_interact_prompts()
	if _active_deck_action.is_empty():
		return false
	_last_deck_interact_frame = cur_frame
	_handle_deck_walk_interact()
	return true


func _handle_deck_walk_interact() -> void:
	if _active_deck_action.is_empty():
		_scan_deck_walk_interact_prompts()
	_execute_deck_interactable(_active_deck_action)


func _execute_deck_interactable(action_id: String) -> void:
	match action_id:
		"portal_bridge", "portal_deck", "portal_hangar":
			_toggle_exterior_portal(action_id)
		"interior_hatch_bridge", "interior_hatch_deck", "interior_hatch_hangar", "interior_hatch":
			request_enter_interior()
		"hangar_door_toggle":
			toggle_hangar_door()
		"helm":
			set_camera_mode(CamMode.BRIDGE_FPP)
			announcement_requested.emit("[HQ-179] Đã nhận quyền cầm lái tại Buồng Lái Kỳ Hạm HQ-179.")
		"bow_gun":
			fire_130mm_gun()
		"vls_deck":
			fire_uksk_oniks(Vector3.INF, _chase_cam_enabled)
		"boat_bay":
			command_toggle_ship_boat()
		"helideck_ops":
			command_launch_or_land_ka27()
		"gangway_deck":
			disembark_requested.emit()
		# --- 15 SEAMLESS COMPARTMENT INTERACTIONS (5 DECKS x 15 COMPARTMENTS) ---
		"hq179_cic_fire_control":
			_ensure_cic_ui_wired()
			if _cic_ui != null and is_instance_valid(_cic_ui):
				_cic_ui.open_fire_panel()
		"hq179_comms_satcom":
			_handle_comms_satcom_interact()
		"hq179_sonar_zarya", "hq179_sonar_ping":
			_handle_sonar_zarya_interact()
		"hq179_captain_tea":
			_handle_captain_tea_interact()
		"hq179_cabin_wardrobe":
			room_modal_requested.emit("outfit_picker")
			announcement_requested.emit("[PHÒNG HẠM TRƯỞNG HQ-179] Mở Tủ Quân Phục Sĩ Quan Kỳ Hạm HQ-179...")
		"hq179_cabin_rest":
			room_modal_requested.emit("sleep_picker")
			announcement_requested.emit("[PHÒNG HẠM TRƯỞNG HQ-179] Chọn khung giờ nghỉ ngơi tại Phòng Riêng Hạm Trưởng HQ-179...")
		"hq179_mess_meal":
			_handle_mess_meal_interact()
		"hq179_sickbay_heal":
			_handle_sickbay_heal_interact()
		"hq179_ammo_130mm":
			_handle_ammo_130mm_interact()
		"hq179_vls_reload":
			_handle_vls_reload_interact()
		"hq179_torpedo_check":
			_handle_torpedo_check_interact()
		"hq179_provisions_check":
			_handle_provisions_check_interact()
		"hq179_engine_check":
			_handle_engine_check_interact()
		"hq179_aux_check":
			_handle_aux_check_interact()
		"hq179_fuel_check", "hq179_fuel_inspect":
			_handle_fuel_check_interact()


# ==============================================================================
# SEAMLESS 5-DECK PORTAL GATING, LAYER-4 CULLING, OCEAN CUTOUT & 15 ROOM HANDLERS
# ==============================================================================

func _is_cic_ui_active() -> bool:
	return _cic_ui != null and is_instance_valid(_cic_ui) and _cic_ui.is_any_ui_active()


func _is_cic_obs_cam_live() -> bool:
	return _cic_ui != null and is_instance_valid(_cic_ui) and _cic_ui.is_live_cam_active


func _on_cic_ui_closed() -> void:
	_sync_seamless_interior_state(0.0)
	_update_deck_walk_prompt_ui()


func _on_cic_live_cam_changed(_active: bool) -> void:
	_sync_seamless_interior_state(0.0)
	_update_deck_walk_prompt_ui()


func _ensure_cic_ui_wired() -> void:
	if _cic_ui != null and is_instance_valid(_cic_ui):
		_cic_ui.setup(self, _resolve_missile_sim(), _resolve_hud_ref())


func _resolve_hud_ref() -> Node:
	if _hud_ref == null or not is_instance_valid(_hud_ref):
		var tree: SceneTree = get_tree()
		if tree != null and tree.current_scene != null:
			_hud_ref = tree.current_scene.get_node_or_null("ExplorationHUD")
	return _hud_ref


func _resolve_ocean_mesh() -> Node:
	if _cached_ocean_mesh == null or not is_instance_valid(_cached_ocean_mesh):
		var tree: SceneTree = get_tree()
		if tree != null:
			_cached_ocean_mesh = tree.get_first_node_in_group("radial_ocean")
	return _cached_ocean_mesh


func _compute_is_inside_seamless_interior(p: Vector3) -> bool:
	# Exact geometric partition matching HQ179SeamlessInterior 5 decks & 3 watertight portal planes:
	# Deck -02 (Y < 0.40) & Deck -01 (Y < 3.90): always inside hull compartments
	if p.y < 3.90:
		return true
	# Deck 01 (Y in [3.90..7.20]): strictly inside Portal 2 (X < 5.34), Portal 3 (Z < 33.58), aft of VLS (Z > -15.0)
	# and inboard of Port Corridor (X > -4.55) / Port Boat Bay Balcony (X > -2.60 for Z in [9.60..21.80])
	if p.y < 7.20:
		if p.z <= -15.00 or p.z >= 33.58 or p.x >= 5.34:
			return false
		if p.z >= 9.60 and p.z <= 21.80:
			return p.x > -2.60
		return p.x > -4.55
	# Deck 02 (Y in [7.20..11.10]): strictly inboard of exterior stairs/mid-landings (|X| <= 4.60, Z in [-14.20..+9.60])
	if p.y < 11.10:
		return absf(p.x) <= 4.60 and p.z >= -14.20 and p.z <= 9.60
	# Bridge Deck & S1 Stairwell Vestibule (Y >= 11.10): strictly aft of Portal 1 plane (Z > -6.10, |X| <= 0.85)
	return absf(p.x) <= 0.85 and p.z > -6.10 and p.z <= -0.50


func _is_pos_in_portal_threshold(portal_id: String, p: Vector3) -> bool:
	match portal_id:
		"portal_bridge":
			return absf(p.y - 12.60) <= 1.35 and absf(p.x) <= 0.72 and p.z >= -6.68 and p.z <= -5.45
		"portal_deck":
			return absf(p.y - 5.45) <= 1.35 and p.x >= 4.55 and p.x <= 5.95 and p.z >= -6.50 and p.z <= -5.50
		"portal_hangar":
			return absf(p.y - 5.45) <= 1.35 and p.x >= 2.00 and p.x <= 3.20 and p.z >= 32.15 and p.z <= 34.30
	return false


func _is_portal_passable(portal_id: String) -> bool:
	if _seamless_interior == null or not is_instance_valid(_seamless_interior):
		return true
	if _is_pos_in_portal_threshold(portal_id, _walk_local_pos):
		return true
	var ratio: float = _seamless_interior.get_portal_open_ratio(portal_id)
	if _portal_states.has(portal_id):
		var st: Dictionary = _portal_states[portal_id] as Dictionary
		if bool(st["manual_lock_closed"]):
			return ratio >= PORTAL_PASSABLE_RATIO
		if bool(st["is_open"]):
			return ratio >= 0.20
	return ratio >= PORTAL_PASSABLE_RATIO


func _close_all_exterior_portals(snap_closed: bool) -> void:
	for pi: int in range(PORTAL_IDS.size()):
		var pid: String = PORTAL_IDS[pi]
		if _portal_states.has(pid):
			var st: Dictionary = _portal_states[pid] as Dictionary
			st["manual_lock_closed"] = false
			st["manual_hold_open"] = false
			st["is_open"] = false
		if _seamless_interior != null and is_instance_valid(_seamless_interior):
			_seamless_interior.set_portal_open(pid, false)
	if snap_closed and _seamless_interior != null and is_instance_valid(_seamless_interior):
		_seamless_interior.update_live_systems(1.0, _walk_local_pos, _telemetry_dict, false, "")


func _toggle_exterior_portal(portal_id: String) -> void:
	if _seamless_interior == null or not is_instance_valid(_seamless_interior) or not _portal_states.has(portal_id):
		return
	var st: Dictionary = _portal_states[portal_id] as Dictionary
	var currently_open: bool = bool(st["is_open"]) or _seamless_interior.get_portal_open_ratio(portal_id) > 0.5
	var label_vi: String = "Đài Chỉ Huy"
	if portal_id == "portal_deck":
		label_vi = "Mạn Phải Boong Chính"
	elif portal_id == "portal_hangar":
		label_vi = "Hầm Trực Thăng Ka-27PL"

	if currently_open:
		if _is_pos_in_portal_threshold(portal_id, _walk_local_pos):
			announcement_requested.emit("[HQ-179] Hãy bước qua ngưỡng cửa kín nước %s trước khi đóng!" % label_vi)
			return
		st["manual_lock_closed"] = true
		st["manual_hold_open"] = false
		st["is_open"] = false
		_seamless_interior.set_portal_open(portal_id, false)
		if AudioManager != null and AudioManager.has_method("play_door_sound"):
			AudioManager.play_door_sound(false)
		announcement_requested.emit("[HQ-179] Đã đóng kín cửa kín nước %s." % label_vi)
	else:
		st["manual_lock_closed"] = false
		st["manual_hold_open"] = true
		st["is_open"] = true
		_seamless_interior.set_portal_open(portal_id, true)
		if AudioManager != null and AudioManager.has_method("play_door_sound"):
			AudioManager.play_door_sound(true)
		announcement_requested.emit("[HQ-179] Đã mở cửa kín nước %s -> đi bộ liền mạch vào khoang nội thất!" % label_vi)


func _update_exterior_portals(_dt: float) -> void:
	if _seamless_interior == null or not is_instance_valid(_seamless_interior):
		return
	var active_walk: bool = (
		_is_controlled
		and not _suspended_for_interior
		and not _drone_remote_paused
		and _cam_mode == CamMode.DECK_WALK
		and not _is_cic_obs_cam_live()
	)
	var open_d2: float = PORTAL_AUTO_OPEN_DIST * PORTAL_AUTO_OPEN_DIST
	var close_d2: float = PORTAL_AUTO_CLOSE_DIST * PORTAL_AUTO_CLOSE_DIST

	for pi: int in range(PORTAL_IDS.size()):
		var pid: String = PORTAL_IDS[pi]
		if not _portal_states.has(pid):
			continue
		var st: Dictionary = _portal_states[pid] as Dictionary
		if not active_walk:
			if bool(st["is_open"]):
				st["is_open"] = false
				st["manual_lock_closed"] = false
				st["manual_hold_open"] = false
				_seamless_interior.set_portal_open(pid, false)
			continue

		var ppos: Vector3 = st["pos"] as Vector3
		var dx: float = _walk_local_pos.x - ppos.x
		var dy: float = _walk_local_pos.y - ppos.y
		var dz: float = _walk_local_pos.z - ppos.z
		var d2: float = dx * dx + dy * dy + dz * dz
		var cur_open: bool = bool(st["is_open"])

		if d2 <= open_d2:
			if not bool(st["manual_lock_closed"]) and not cur_open:
				st["is_open"] = true
				_seamless_interior.set_portal_open(pid, true)
				if AudioManager != null and AudioManager.has_method("play_door_sound"):
					AudioManager.play_door_sound(true)
		elif d2 > close_d2:
			st["manual_lock_closed"] = false
			st["manual_hold_open"] = false
			if cur_open:
				st["is_open"] = false
				_seamless_interior.set_portal_open(pid, false)
				if AudioManager != null and AudioManager.has_method("play_door_sound"):
					AudioManager.play_door_sound(false)


func _sync_seamless_interior_state(dt: float) -> void:
	if _seamless_interior == null or not is_instance_valid(_seamless_interior):
		return

	var cic_obs_live: bool = _is_cic_obs_cam_live()
	var active_walk: bool = (
		_is_controlled
		and not _suspended_for_interior
		and not _drone_remote_paused
		and _cam_mode == CamMode.DECK_WALK
		and not cic_obs_live
	)
	_is_inside_seamless_interior = active_walk and _compute_is_inside_seamless_interior(_walk_local_pos)

	var any_portal_open: bool = _seamless_interior.is_any_portal_open()
	var show_int: bool = active_walk and (_is_inside_seamless_interior or any_portal_open)

	# 1. Strict +0 DC & 0-light exterior gating when outdoors with all 3 portals closed or in Helm/Orbit!
	var just_shown: bool = show_int and not _seamless_int_visible
	if show_int != _seamless_int_visible:
		_seamless_int_visible = show_int
		_seamless_interior.set_interior_visible(show_int)

	var comp_info: Dictionary = get_current_compartment_info()
	var active_deck_id: String = String(comp_info.get("deck_id", ""))
	var active_room_id: String = String(comp_info.get("room_id", ""))

	# 2. Smart Far-Clip Culling (65m inside sealed compartments, 11000m outdoors / open portal / Wardroom porthole!)
	if _walk_cam != null and is_instance_valid(_walk_cam):
		var sealed_interior: bool = (
			active_walk
			and _is_inside_seamless_interior
			and not any_portal_open
			and not _binoculars_active
			and active_room_id != "05_captain_wardroom"
		)
		var want_far: float = CAMERA_FAR_INTERIOR_SEALED if sealed_interior else CAMERA_FAR_OUTDOOR
		if not is_equal_approx(_walk_cam.far, want_far):
			_walk_cam.far = want_far

	# 3. Step live interior screens, VLS 48 LED board, shafts, crew, internal doors & exterior portal leaf motion
	var portals_moving: bool = (
		any_portal_open
		or _seamless_interior.get_portal_open_ratio("portal_bridge") > 0.0001
		or _seamless_interior.get_portal_open_ratio("portal_deck") > 0.0001
		or _seamless_interior.get_portal_open_ratio("portal_hangar") > 0.0001
	)
	var eff_dt: float = dt if dt > 0.0 else (0.05 if just_shown else 0.0)
	if eff_dt > 0.0 and (show_int or portals_moving):
		var tel: Dictionary = get_vessel_telemetry_dict() if show_int else _telemetry_dict
		_seamless_interior.update_live_systems(eff_dt, _walk_local_pos, tel, _is_inside_seamless_interior, active_deck_id)

	# 4. Metal-Safe Vertex Ocean Cutout Sync (zero discard / Early-Z clean; strictly OFF when outdoors!)
	var ocean: Node = _resolve_ocean_mesh()
	if ocean != null and is_instance_valid(ocean) and ocean.has_method("set_hull_cutout"):
		if show_int:
			var hull_y: float = _hull_root.position.y if _hull_root != null else 0.0
			var deep_fwd_ammo: bool = (
				_is_inside_seamless_interior
				and not any_portal_open
				and (_walk_local_pos.y < 3.60 or _walk_local_pos.z < -15.5)
			)
			var fwd_cut_len: float = 44.0 if deep_fwd_ammo else 34.0
			ocean.call(
				"set_hull_cutout",
				true,
				Vector2(global_position.x, global_position.z),
				Vector2(-sin(rotation.y), -cos(rotation.y)),
				5.4,
				fwd_cut_len,
				44.0,
				hull_y - 14.0
			)
			_ocean_cutout_active = true
		elif _ocean_cutout_active:
			ocean.call("set_hull_cutout", false)
			_ocean_cutout_active = false

	# 5. AudioManager Ship Interior Context Sync ("ops" for D02, "home" for D01, "sub" for D-01/D-02)
	var want_audio_int: bool = is_camera_inside_interior()
	var want_zone: String = "ops"
	if want_audio_int:
		if active_deck_id == "D01":
			want_zone = "home"
		elif active_deck_id == "D-01" or active_deck_id == "D-02":
			want_zone = "sub"
		else:
			want_zone = "ops"
	if want_audio_int != _audio_interior_active or (want_audio_int and want_zone != _audio_interior_zone):
		_audio_interior_active = want_audio_int
		_audio_interior_zone = want_zone if want_audio_int else ""
		if AudioManager != null and AudioManager.has_method("set_ship_interior_context"):
			AudioManager.set_ship_interior_context(want_audio_int, want_zone)

	# 6. PlayerCommander Swim-Guard Sync (locks underwater swim trigger while inside dry lower decks!)
	_sync_player_hull_guard(want_audio_int)


func _sync_player_hull_guard(in_hull: bool) -> void:
	if in_hull == _last_player_hull_flag:
		return
	_last_player_hull_flag = in_hull
	var pl: Node3D = _player_ref if (_player_ref != null and is_instance_valid(_player_ref)) else _cached_player
	if pl != null and is_instance_valid(pl):
		pl.set("is_inside_ship_hull", in_hull)


func _reset_seamless_runtime_effects() -> void:
	exit_cic_live_cam()
	_is_inside_seamless_interior = false
	if _seamless_interior != null and is_instance_valid(_seamless_interior):
		_seamless_interior.set_interior_visible(false)
	_seamless_int_visible = false
	if _walk_cam != null and is_instance_valid(_walk_cam):
		_walk_cam.far = CAMERA_FAR_OUTDOOR
	if _ocean_cutout_active:
		var ocean: Node = _resolve_ocean_mesh()
		if ocean != null and is_instance_valid(ocean) and ocean.has_method("set_hull_cutout"):
			ocean.call("set_hull_cutout", false)
		_ocean_cutout_active = false
	if _audio_interior_active:
		_audio_interior_active = false
		_audio_interior_zone = ""
		if AudioManager != null and AudioManager.has_method("set_ship_interior_context"):
			AudioManager.set_ship_interior_context(false, "ops")
	_last_player_hull_flag = true
	_sync_player_hull_guard(false)


# --- 15 COMPARTMENT INTERACTION HANDLERS ---

func _handle_comms_satcom_interact() -> void:
	if AudioManager != null and AudioManager.has_method("play_ui_click"):
		AudioManager.play_ui_click()
	var ship_xz := Vector2(global_position.x, global_position.z)
	var d_hq: float = ship_xz.distance_to(Vector2(0.0, -240.0))
	var d_dk1: float = ship_xz.distance_to(Vector2(1555.0, 1300.0))
	var air_cnt: int = 0
	var sea_cnt: int = 0
	if _cached_c4isr == null or not is_instance_valid(_cached_c4isr):
		var tree_c: SceneTree = get_tree()
		if tree_c != null:
			_cached_c4isr = tree_c.get_first_node_in_group("airspace_c4isr_network")
	if _cached_c4isr != null and _cached_c4isr.has_method("get_c4isr_snapshot"):
		var snap_v: Variant = _cached_c4isr.call("get_c4isr_snapshot")
		if snap_v is Dictionary:
			var tr_v: Variant = (snap_v as Dictionary).get("active_tracks", [])
			if tr_v is Array:
				for tv: Variant in (tr_v as Array):
					if tv is Dictionary:
						if String((tv as Dictionary).get("domain", "AIR")) == "AIR":
							air_cnt += 1
						else:
							sea_cnt += 1
	announcement_requested.emit(
		"[PHÒNG THÔNG TIN · SATCOM] Kết nối mã hóa Link-T & vệ tinh ổn định 100%% -> Sở Chỉ Huy Trường Sa (%.0fm) · Nhà Giàn DK1/15 (%.0fm) · C4ISR: %d không / %d biển." % [
			d_hq, d_dk1, air_cnt, sea_cnt
		]
	)


func _handle_sonar_zarya_interact() -> void:
	if _seamless_interior != null and is_instance_valid(_seamless_interior):
		_seamless_interior.trigger_sonar_ping()
	elif AudioManager != null and AudioManager.has_method("play_sonar_ping"):
		AudioManager.play_sonar_ping()

	if OceanPhysics != null:
		_water_depth_m = OceanPhysics.sample_seabed_depth(global_position.x, global_position.z)
		_ukc_m = OceanPhysics.sample_under_keel_clearance(global_position.x, global_position.z, DRAFT_M)

	var nearest_lbl: String = ""
	var nearest_d: float = 4500.0
	var nearest_brg: float = 0.0
	var ship_xz := Vector2(global_position.x, global_position.z)

	if _cached_c4isr == null or not is_instance_valid(_cached_c4isr):
		var tree_s: SceneTree = get_tree()
		if tree_s != null:
			_cached_c4isr = tree_s.get_first_node_in_group("airspace_c4isr_network")
	if _cached_c4isr != null and _cached_c4isr.has_method("get_c4isr_snapshot"):
		var snap_v: Variant = _cached_c4isr.call("get_c4isr_snapshot")
		if snap_v is Dictionary:
			var snap: Dictionary = snap_v as Dictionary
			var tr_v: Variant = snap.get("active_tracks", [])
			if tr_v is Array:
				for tv: Variant in (tr_v as Array):
					if tv is Dictionary:
						var td: Dictionary = tv as Dictionary
						if String(td.get("domain", "")).to_upper() != "SEA":
							continue
						var tp: Vector3 = td.get("pos", Vector3.ZERO) as Vector3
						var rel: Vector2 = Vector2(tp.x, tp.z) - ship_xz
						var d: float = rel.length()
						if d < nearest_d:
							nearest_d = d
							nearest_lbl = String(td.get("callsign", "Mục tiêu mặt nước"))
							nearest_brg = fposmod(rad_to_deg(atan2(rel.x, -rel.y)), 360.0)
			var fu_v: Variant = snap.get("friendly_units", [])
			if nearest_lbl.is_empty() and fu_v is Array:
				for fv: Variant in (fu_v as Array):
					if fv is Dictionary:
						var fd: Dictionary = fv as Dictionary
						if String(fd.get("id", "")) == "hq179" or String(fd.get("domain", "")).to_upper() != "SEA":
							continue
						var fp: Vector3 = fd.get("pos", Vector3.ZERO) as Vector3
						var rel: Vector2 = Vector2(fp.x, fp.z) - ship_xz
						var d: float = rel.length()
						if d < nearest_d:
							nearest_d = d
							nearest_lbl = String(fd.get("label", fd.get("name", "Tàu Hải Quân ta")))
							nearest_brg = fposmod(rad_to_deg(atan2(rel.x, -rel.y)), 360.0)

	if GameState != null:
		var w_rel: Vector2 = Vector2(GameState.whale_world_pos.x, GameState.whale_world_pos.z) - ship_xz
		var wd: float = w_rel.length()
		if wd < nearest_d:
			nearest_d = wd
			nearest_lbl = "Cá Voi Xanh (tín hiệu sinh học)"
			nearest_brg = fposmod(rad_to_deg(atan2(w_rel.x, -w_rel.y)), 360.0)

	var contact_txt: String = "Tín hiệu gần nhất: %s (phương vị %03.0f°, cự ly %.0fm)." % [nearest_lbl, nearest_brg, nearest_d] if not nearest_lbl.is_empty() else "Vùng biển xung quanh 4.5 km trong sạch, không có mục tiêu ngầm lạ."
	announcement_requested.emit(
		"[SONAR ZARYA-M 2.4 kHz] Đáy biển: %.1fm · UKC sống tàu: %.1fm · %s" % [_water_depth_m, _ukc_m, contact_txt]
	)


func _handle_captain_tea_interact() -> void:
	var cur_day: int = GameState.day_count if GameState != null else 1
	var bonus_txt: String = "+35 Thể lực"
	if GameState != null:
		GameState.add_stamina(35.0)
		if _captain_tea_day != cur_day:
			_captain_tea_day = cur_day
			GameState.add_morale(3.0)
			bonus_txt = "+35 Thể lực · +3 Tinh thần"
		GameState.apply_buff("Trà Nóng Kỳ Hạm HQ-179", 180.0)
	if AudioManager != null and AudioManager.has_method("play_ui_click"):
		AudioManager.play_ui_click()
	announcement_requested.emit(
		"[PHÒNG HẠM TRƯỞNG HQ-179] Thủ Trưởng thưởng trà nóng ngắm Biển Đông! (%s · Buff Trà Nóng Kỳ Hạm HQ-179)" % bonus_txt
	)


func _handle_mess_meal_interact() -> void:
	var cur_day: int = GameState.day_count if GameState != null else 1
	var bonus_txt: String = "+30 Thể lực"
	if GameState != null:
		GameState.add_stamina(30.0)
		if _mess_meal_day != cur_day:
			_mess_meal_day = cur_day
			GameState.add_morale(2.0)
			bonus_txt = "+30 Thể lực · +2 Tinh thần"
	if AudioManager != null and AudioManager.has_method("play_ui_click"):
		AudioManager.play_ui_click()
	announcement_requested.emit(
		"[BẾP HẢI QUÂN HQ-179] Thủ Trưởng dùng bữa cơm nóng ấm áp cùng thủy thủ đoàn! (%s)" % bonus_txt
	)


func _handle_sickbay_heal_interact() -> void:
	if GameState != null:
		GameState.set_stamina(100.0)
	_sprint_exhausted = false
	if AudioManager != null and AudioManager.has_method("play_ui_click"):
		AudioManager.play_ui_click()
	announcement_requested.emit(
		"[PHÒNG QUÂN Y HQ-179] Quân y kiểm tra sức khỏe & bổ sung điện giải: Thể lực hồi phục 100% · Sẵn sàng trực chiến!"
	)


func _handle_ammo_130mm_interact() -> void:
	if AudioManager != null and AudioManager.has_method("play_ui_click"):
		AudioManager.play_ui_click()
	announcement_requested.emit(
		"[HẦM ĐẠN 130MM HQ-179] Pháo A-192M 130mm: %d/%d viên · Palash CIWS 30mm: %d/%d loạt · Nhiệt độ hầm đạn: 21 C (An toàn · Van phun sương sẵn sàng)." % [
			_ammo_130mm, MAX_AMMO_130MM, _ammo_ciws, MAX_AMMO_CIWS
		]
	)


func _handle_vls_reload_interact() -> void:
	var full_now: bool = (
		_ammo_oniks >= MAX_AMMO_ONIKS
		and _ammo_kalibr >= MAX_AMMO_KALIBR
		and _ammo_9m96e2 >= MAX_AMMO_9M96E2
		and _ammo_9m96d >= MAX_AMMO_9M96D
		and _ammo_130mm >= MAX_AMMO_130MM
		and _ammo_ciws >= MAX_AMMO_CIWS
		and (_ammo_torp_port + _ammo_torp_stbd) >= MAX_AMMO_TORP
	)
	if full_now:
		if AudioManager != null and AudioManager.has_method("play_ui_click"):
			AudioManager.play_ui_click()
		announcement_requested.emit(
			"[HẦM VLS HQ-179] Toàn bộ 48 ống VLS (8 Oniks · 8 Kalibr · 32 Redut), 60 đạn 130mm, 12 CIWS & 8 ngư lôi Paket-NK đang ĐẦY CƠ SỐ SẴN SÀNG!"
		)
		return

	var pier_dist: float = Vector2(global_position.x - HOME_BERTH_POS.x, global_position.z - HOME_BERTH_POS.z).length()
	if is_berthed_at_home_pier() or pier_dist <= 125.0:
		reload_all_weapons(true)
		_drill_reload_armed_t = 0.0
		if AudioManager != null and AudioManager.has_method("play_radar_lock_tone"):
			AudioManager.play_radar_lock_tone()
		announcement_requested.emit(
			"[HẬU CẦN CẢNG] Cần cẩu Cầu Cảng Kỳ Hạm HQ-179 đã tái nạp đầy 48 ống VLS, 60 đạn 130mm, 12 CIWS & 8 ngư lôi Paket-NK!"
		)
		return

	if _drill_reload_armed_t > 0.0:
		_drill_reload_armed_t = 0.0
		reload_all_weapons(true)
		if AudioManager != null and AudioManager.has_method("play_radar_lock_tone"):
			AudioManager.play_radar_lock_tone()
		announcement_requested.emit(
			"[DIỄN TẬP VLS] Đã tái nạp cơ số diễn tập nhanh ngoài khơi (48/48 VLS · 60 130mm · 12 CIWS · 8 Paket-NK)!"
		)
		return

	_drill_reload_armed_t = 12.0
	if AudioManager != null and AudioManager.has_method("play_ui_click"):
		AudioManager.play_ui_click()
	announcement_requested.emit(
		"[HẬU CẦN VLS] Tàu đang ngoài khơi (cách Cầu Cảng Kỳ Hạm %.0fm) — cần cập Cầu Cảng HQ-179 để cẩu nạp chính quy. Nhấn [E] lần nữa trong 12s để tái nạp diễn tập nhanh!" % pier_dist
	)


func _handle_torpedo_check_interact() -> void:
	if AudioManager != null and AudioManager.has_method("play_ui_click"):
		AudioManager.play_ui_click()
	var total_t: int = _ammo_torp_port + _ammo_torp_stbd
	announcement_requested.emit(
		"[KHOANG NGƯ LÔI PAKET-NK] Ống phóng mạn Trái: %d/4 quả · Mạn Phải: %d/4 quả (Tổng %d/%d) · Cần nạp thủy lực & cửa tàng hình mạn tàu sẵn sàng phóng." % [
			_ammo_torp_port, _ammo_torp_stbd, total_t, MAX_AMMO_TORP
		]
	)


func _handle_provisions_check_interact() -> void:
	if AudioManager != null and AudioManager.has_method("play_ui_click"):
		AudioManager.play_ui_click()
	announcement_requested.emit(
		"[KHO LƯƠNG THỰC HQ-179] Dự trữ hành trình độc lập: 30 ngày cho 210 thủy thủ · Kho đông lạnh: -18 C · Kho rau xanh & lương khô đạt 100% chuẩn biển xa."
	)


func _handle_engine_check_interact() -> void:
	var spd_kmh: float = (_hydro.surge_mps * (GameState.MPS_TO_KMH if GameState != null else 3.6)) if _hydro != null else 0.0
	var load_f: float = clampf(maxf(absf(_eot_norm), absf(spd_kmh) / 54.6), 0.0, 1.0)
	var diesel_rpm: int = int(round(480.0 + minf(load_f, 0.55) * 920.0))
	var turbine_active: bool = load_f > 0.42
	var turbine_rpm: int = int(round(lerpf(0.0, 3600.0, clampf((load_f - 0.35) / 0.65, 0.0, 1.0)))) if turbine_active else 0
	var exhaust_c: int = int(round(lerpf(215.0, 565.0, load_f)))
	var shaft_mw: float = lerpf(1.2, 48.0, load_f * load_f)

	var cur_day: int = GameState.day_count if GameState != null else 1
	var bonus_str: String = ""
	if GameState != null and _engine_check_day != cur_day:
		_engine_check_day = cur_day
		GameState.add_morale(1.0)
		bonus_str = " (+1 Tinh thần)"

	if AudioManager != null and AudioManager.has_method("play_ui_click"):
		AudioManager.play_ui_click()
	var mode_txt: String = "CODAG HỖN HỢP (2x M90FR + 2x 10D49)" if turbine_active else "HÀNH TRÌNH DIESEL (2x 10D49)"
	announcement_requested.emit(
		"[PHÒNG MÁY CODAG] %s · M90FR: %d RPM · 10D49: %d RPM · Khí xả: %d C · Trục chân vịt: %.1f MW (%.1f km/h).%s" % [
			mode_txt, turbine_rpm, diesel_rpm, exhaust_c, shaft_mw, spd_kmh, bonus_str
		]
	)


func _handle_aux_check_interact() -> void:
	if AudioManager != null and AudioManager.has_method("play_ui_click"):
		AudioManager.play_ui_click()
	var spd_kmh: float = (_hydro.surge_mps * (GameState.MPS_TO_KMH if GameState != null else 3.6)) if _hydro != null else 0.0
	var load_f: float = clampf(maxf(absf(_eot_norm), absf(spd_kmh) / 54.6), 0.0, 1.0)
	var gen_kw: float = lerpf(620.0, 1480.0, load_f)
	announcement_requested.emit(
		"[KHOANG PHỤ TRỢ HQ-179] 3x Máy phát Diesel: %.0f / 3000 kW (380V 50Hz ổn định) · Lọc nước ngọt RO: 18 m3/ngày (Bể chứa 96%%) · Áp suất bơm cứu hỏa: 8.4 bar." % gen_kw
	)


func _handle_fuel_check_interact() -> void:
	if AudioManager != null and AudioManager.has_method("play_ui_click"):
		AudioManager.play_ui_click()
	var dsl_pct: float = 94.0
	var jp5_pct: float = 96.0
	announcement_requested.emit(
		"[KHO NHIÊN LIỆU HQ-179] Dầu Diesel hàng hải: %.0f%% (tầm hoạt động ~7,800 km) · Nhiên liệu phản lực JP-5 trực thăng Ka-27PL: %.0f%% · Bơm chuyển & van tách nước ổn định." % [
			dsl_pct, jp5_pct
		]
	)


# ==============================================================================
# AUTOPILOT & OBSTACLE AVOIDANCE INTERNALS
# ==============================================================================

func _step_autopilot(dt: float) -> void:
	var cur := Vector2(global_position.x, global_position.z)
	_ap_thruster_active = false
	_ap_thruster_max_rps = 0.28

	# Universal Anti-Stall Watchdog (active during transit legs; excluded from Stage 1B thruster align & Stage 2/3 berth slide)
	var is_transit_leg: bool = not (_autopilot_mode == "rth" and (_rth_stage >= 2 or (_rth_stage == 1 and _rth_stage1_aligning)))
	if is_transit_leg:
		if _ap_unstick_timer > 0.0:
			_ap_unstick_timer -= dt
			var fwd_u := Vector2(-sin(_yaw), -cos(_yaw))
			var near_pier_zone: bool = cur.x >= 340.0 and cur.x <= 520.0 and cur.y >= -80.0 and cur.y <= 220.0
			var esc_yaw: float = -PI * 0.5
			if not near_pier_zone and _ap_wp_idx < _ap_waypoints.size():
				var to_esc: Vector2 = _ap_waypoints[_ap_wp_idx] - cur
				if to_esc.length_squared() > 1.0:
					esc_yaw = atan2(-to_esc.x, -to_esc.y)
			# Reverse -0.65 unless bow already points East (+X) away from pier while stern could still contact X=429 (up to X=492!)
			_eot_norm = 0.40 if (near_pier_zone and fwd_u.x > 0.35 and cur.x < 492.0) else -0.65
			var esc_yaw_err: float = angle_difference(_yaw, esc_yaw)
			if _eot_norm < 0.0:
				_rudder_cmd = 0.0
			elif _hydro != null:
				_rudder_cmd = _hydro.compute_pd_rudder(esc_yaw_err, 1.40, 1.80)
			else:
				_rudder_cmd = clampf(-esc_yaw_err, -1.0, 1.0)
			_ap_thruster_active = true
			_ap_thruster_yaw_err = esc_yaw_err
			_ap_thruster_max_rps = 0.32
			if _ap_unstick_timer <= 0.0:
				_ap_stall_timer = 0.0
				_ap_collision_frames = 0
				_ap_stall_anchor = cur
			return

		if _ap_hit_this_frame:
			_ap_collision_frames += 1
		else:
			_ap_collision_frames = maxi(0, _ap_collision_frames - 2)

		var yaw_rate_abs: float = absf(_hydro.yaw_rate) if _hydro != null else 0.0
		if cur.distance_to(_ap_stall_anchor) > 4.5:
			_ap_stall_anchor = cur
			_ap_stall_timer = 0.0
			_ap_collision_frames = 0
		elif yaw_rate_abs < 0.09 or _ap_hit_this_frame:
			_ap_stall_timer += dt

		if _ap_stall_timer > 3.5 or (_ap_collision_frames > 15 and cur.distance_to(_ap_stall_anchor) < 4.0):
			_ap_unstick_timer = 2.6
			_ap_stall_timer = 0.0
			_ap_collision_frames = 0
			return

	if _autopilot_mode == "rth":
		if _rth_stage == 0:
			# Stage 0: Open-sea safe route to RTH_SOUTH_ENTRY (510, 235) or RTH_NORTH_ENTRY (510, -140)
			while _ap_wp_idx < _ap_waypoints.size():
				var wp: Vector2 = _ap_waypoints[_ap_wp_idx]
				var is_entry_gate: bool = (_ap_wp_idx == _ap_waypoints.size() - 1)
				var reach_r: float = 55.0 if is_entry_gate else 72.0
				if cur.distance_to(wp) < reach_r:
					_ap_wp_idx += 1
				else:
					var brake_d: float = 95.0 if is_entry_gate else 75.0
					_steer_toward_point(wp, dt, 1.0, 0.08, brake_d, true)
					return
			_rth_stage = 1
			_rth_stage1_step = 0
			_rth_stage1_aligning = false
			if _rth_from_north:
				_ap_waypoints = PackedVector2Array([Vector2(496.0, -40.0), RTH_STAGING_POS])
			else:
				_ap_waypoints = PackedVector2Array([RTH_STAGING_POS])
			_ap_wp_idx = 0
			return
		elif _rth_stage == 1:
			# North CQ Cove drift guard: escape East cleanly around Outer Frigate Pier before re-approaching!
			if cur.x < 415.0 and cur.y < -12.0:
				_ap_waypoints = PackedVector2Array([Vector2(510.0, -52.0), RTH_NORTH_ENTRY])
				_ap_wp_idx = 0
				_rth_from_north = true
				_rth_stage = 0
				_rth_stage1_aligning = false
				return

			if not _rth_stage1_aligning:
				var d_stage: float = cur.distance_to(RTH_STAGING_POS)
				if d_stage <= 28.0 or (cur.x >= 478.0 and cur.x <= 525.0 and absf(cur.y - RTH_STAGING_POS.y) <= 22.0):
					_rth_stage1_aligning = true
					_ap_stall_timer = 0.0
					_ap_collision_frames = 0
				else:
					var wp_s1: Vector2 = RTH_STAGING_POS
					if _ap_wp_idx < _ap_waypoints.size():
						wp_s1 = _ap_waypoints[_ap_wp_idx]
						if _ap_wp_idx < _ap_waypoints.size() - 1:
							if cur.distance_to(wp_s1) < 34.0 or (cur.x >= 488.0 and absf(cur.y - wp_s1.y) < 38.0):
								_ap_wp_idx += 1
								wp_s1 = _ap_waypoints[mini(_ap_wp_idx, _ap_waypoints.size() - 1)]
					# Forbid crossing west X < 488.0 before aligned South at RTH_STAGING_POS!
					var aim_s1: Vector2 = wp_s1
					if wp_s1.distance_to(RTH_STAGING_POS) < 2.0 and cur.x < 488.0 and absf(cur.y - RTH_STAGING_POS.y) > 25.0:
						aim_s1 = Vector2(496.0, lerpf(cur.y, RTH_STAGING_POS.y, 0.55))
					_steer_toward_point(aim_s1, dt, 0.88, 0.08, 95.0, true)
					return

			# Stage 1B (Open-Water Thruster Align): brake surge -> 0, hold near (496, 65) at X >= 492, pivot yaw -> PI (< 0.04 rad)
			var spd_rem: float = 0.0
			if _hydro != null:
				_hydro.surge_mps = move_toward(_hydro.surge_mps, 0.0, 5.2 * dt)
				_hydro.sway_mps = move_toward(_hydro.sway_mps, 0.0, 5.2 * dt)
				spd_rem = _hydro.surge_mps
			_eot_norm = clampf(-spd_rem * 0.35, -0.65, 0.0) if spd_rem > 0.25 else 0.0
			_rudder_cmd = 0.0
			var yaw_diff: float = angle_difference(_yaw, HOME_BERTH_YAW)
			var target_x: float = clampf(cur.x, 492.5, RTH_STAGING_POS.x)
			var step_x: float = move_toward(cur.x, target_x, 5.0 * dt)
			var step_z: float = move_toward(cur.y, RTH_STAGING_POS.y, 5.0 * dt)
			global_position = Vector3(step_x, 0.0, step_z)
			if step_x >= 492.0:
				if _hydro != null:
					_hydro.apply_harbor_thruster_assist(yaw_diff, dt, 0.62, 5.5)
					var yaw_step: float = _hydro.yaw_rate * dt
					if yaw_step * yaw_diff > 0.0 and absf(yaw_step) >= absf(yaw_diff):
						_yaw = HOME_BERTH_YAW
						_hydro.yaw_rate = 0.0
					else:
						_yaw = wrapf(_yaw + yaw_step, -PI, PI)
				else:
					_yaw = wrapf(_yaw + clampf(yaw_diff, -0.62 * dt, 0.62 * dt), -PI, PI)
			if absf(angle_difference(_yaw, HOME_BERTH_YAW)) < 0.04 and absf(spd_rem) < 0.35 and step_x >= 492.0 and absf(step_z - RTH_STAGING_POS.y) < 6.0:
				_rth_stage1_aligning = false
				_rth_stage = 2
				if _hydro != null:
					_hydro.reset_motion(false)
			return
		elif _rth_stage == 2:
			# Stage 2: Smooth parallel lateral-thruster side-slide X: 496 -> 433, Z -> 65 (~3.2 m/s avg, ease-out in last 12m)
			_eot_norm = 0.0
			_rudder_cmd = 0.0
			if _hydro != null:
				_hydro.reset_motion(false)
			var rem_x: float = absf(cur.x - HOME_BERTH_POS.x)
			var ease_t: float = clampf(rem_x / 12.0, 0.0, 1.0)
			var lat_spd: float = lerpf(0.90, 3.55, ease_t)
			var next_x: float = move_toward(cur.x, HOME_BERTH_POS.x, lat_spd * dt)
			var next_z: float = move_toward(cur.y, HOME_BERTH_POS.z, 2.60 * dt)
			_yaw = lerp_angle(_yaw, HOME_BERTH_YAW, minf(dt * 2.4, 1.0))
			global_position = Vector3(next_x, 0.0, next_z)
			if Vector2(next_x, next_z).distance_to(Vector2(HOME_BERTH_POS.x, HOME_BERTH_POS.z)) < 1.0 and absf(angle_difference(_yaw, HOME_BERTH_YAW)) < 0.04:
				_rth_stage = 3
			return
		else:
			# Stage 3: Moor & lock berth at HOME_BERTH_POS (433.0, 0.0, 65.0), yaw = PI!
			global_position = HOME_BERTH_POS
			_yaw = HOME_BERTH_YAW
			rotation = Vector3(0.0, _yaw, 0.0)
			_eot_norm = 0.0
			_rudder_cmd = 0.0
			if _hydro != null:
				_hydro.reset_motion(false)
			_is_moored_at_berth = true
			stop_autopilot()
			reload_all_weapons(true)
			_update_boarding_attachments()
			announcement_requested.emit("[HQ-179] Đã cập Cầu Cảng Kỳ Hạm HQ-179 an toàn (đẩy ngang song song 0 độ quét mũi)! Toàn bộ cơ số vũ khí đã được bổ sung đầy.")
			return

	elif _autopilot_mode == "gps":
		if _ap_wp_idx >= _ap_waypoints.size():
			_eot_norm = 0.0
			_rudder_cmd = 0.0
			var was_silent: bool = _ap_silent
			_ap_silent = false
			stop_autopilot()
			if not was_silent:
				announcement_requested.emit("[HQ-179] Đã tới điểm đích GPS: %s!" % _ap_dest_label)
			return
		var wp: Vector2 = _ap_waypoints[_ap_wp_idx]
		var is_last: bool = (_ap_wp_idx == _ap_waypoints.size() - 1)
		var dist: float = cur.distance_to(wp)
		var bow_xz: Vector2 = cur + Vector2(-sin(_yaw), -cos(_yaw)) * 58.0
		if dist < (38.0 if is_last else 68.0) or (is_last and bow_xz.distance_to(wp) < 38.0):
			_ap_wp_idx += 1
			return
		var brake_d: float = 115.0 if is_last else 90.0
		_steer_toward_point(wp, dt, _ap_speed_frac, 0.08, brake_d, true)

	elif _autopilot_mode == "patrol":
		var wp: Vector2 = _patrol_loop[_patrol_idx]
		if cur.distance_to(wp) < 72.0:
			_patrol_idx = (_patrol_idx + 1) % _patrol_loop.size()
			wp = _patrol_loop[_patrol_idx]
		_steer_toward_point(wp, dt, 0.68, 0.08, 110.0, true)


func _steer_toward_point(
	target_xz: Vector2,
	dt: float,
	max_thr: float,
	min_crawl_thr: float = 0.08,
	brake_dist_m: float = 110.0,
	use_thruster: bool = true
) -> void:
	var cur := Vector2(global_position.x, global_position.z)
	var to_t: Vector2 = target_xz - cur
	var dist_m: float = to_t.length()
	if dist_m < 1.0:
		_eot_norm = 0.0
		_rudder_cmd = 0.0
		_ap_thruster_active = false
		return
	var desired_yaw: float = atan2(-to_t.x, -to_t.y)
	var yaw_err: float = angle_difference(_yaw, desired_yaw)
	var abs_yaw_err: float = absf(yaw_err)
	if _hydro != null:
		_rudder_cmd = _hydro.compute_pd_rudder(yaw_err, 1.55, 2.15)
		_eot_norm = _hydro.compute_approach_throttle(dist_m, abs_yaw_err, max_thr, min_crawl_thr, brake_dist_m)
		if use_thruster and (abs_yaw_err > 0.35 or dist_m < 95.0):
			_ap_thruster_active = true
			_ap_thruster_yaw_err = yaw_err
			_ap_thruster_max_rps = 0.28
		else:
			_ap_thruster_active = false
	else:
		_rudder_cmd = clampf(-yaw_err / 0.65, -1.0, 1.0)
		var turn_slow: float = clampf(1.0 - abs_yaw_err / PI, 0.20, 1.0)
		_eot_norm = clampf(max_thr * turn_slow, min_crawl_thr, max_thr)
		_ap_thruster_active = false
	if dt <= 0.0:
		return


func _step_xo_temp_hold(dt: float) -> void:
	## First Officer AI temporary course & speed hold while Commander operates Flycam.
	## Automatically steers HQ-179 clear of Truong Sa island, Outer Frigate Pier, DK1/15 & all 6 offshore islands!
	if is_berthed_at_home_pier():
		_eot_norm = 0.0
		_rudder_cmd = 0.0
		return

	var cur_xz := Vector2(global_position.x, global_position.z)
	var dir_sign: float = -1.0 if _xo_hold_eot < -0.05 else 1.0
	var probe_yaw: float = _xo_hold_yaw if dir_sign >= 0.0 else wrapf(_xo_hold_yaw + PI, -PI, PI)

	if _is_xo_heading_obstructed(cur_xz, probe_yaw):
		var best_yaw: float = _xo_hold_yaw
		var found_clear: bool = false
		for i_off: int in range(XO_AVOID_DEG_OFFSETS.size()):
			var deg_off: float = XO_AVOID_DEG_OFFSETS[i_off]
			var cand_probe: float = wrapf(probe_yaw + deg_to_rad(deg_off), -PI, PI)
			if not _is_xo_heading_obstructed(cur_xz, cand_probe):
				best_yaw = cand_probe if dir_sign >= 0.0 else wrapf(cand_probe + PI, -PI, PI)
				found_clear = true
				break
		if found_clear:
			var steer_step: float = angle_difference(_xo_hold_yaw, best_yaw)
			_xo_hold_yaw = wrapf(_xo_hold_yaw + clampf(steer_step, -0.48 * dt, 0.48 * dt), -PI, PI)
		else:
			_xo_hold_yaw = wrapf(_xo_hold_yaw + 0.38 * dt, -PI, PI)

	var yaw_err: float = angle_difference(_yaw, _xo_hold_yaw)
	if dir_sign >= 0.0:
		if _hydro != null:
			_rudder_cmd = _hydro.compute_pd_rudder(yaw_err, 1.50, 2.10)
		else:
			_rudder_cmd = clampf(-yaw_err / 0.65, -1.0, 1.0)
		var turn_slow: float = clampf(1.0 - absf(yaw_err) / PI, 0.45, 1.0)
		_eot_norm = clampf(_xo_hold_eot * turn_slow, 0.14, 1.0)
	else:
		if _hydro != null:
			_rudder_cmd = clampf(yaw_err * 1.10 - _hydro.yaw_rate * 1.35, -0.75, 0.75)
		else:
			_rudder_cmd = clampf(yaw_err / 0.65, -0.75, 0.75)
		_eot_norm = clampf(_xo_hold_eot, -1.0, -0.10)


func _is_xo_heading_obstructed(origin_xz: Vector2, heading_yaw: float) -> bool:
	var fwd2 := Vector2(-sin(heading_yaw), -cos(heading_yaw))
	for i_d: int in range(XO_PROBE_DISTS.size()):
		var dist_m: float = XO_PROBE_DISTS[i_d]
		var probe: Vector2 = origin_xz + fwd2 * dist_m
		if _is_point_marine_obstructed(probe):
			return true
	return false


func _is_point_marine_obstructed(p: Vector2) -> bool:
	if p.length() > WORLD_BOUNDS_LIMIT - 80.0:
		return true
	if OceanPhysics != null and OceanPhysics.has_method("clamp_marine_destination"):
		var safe_pt: Vector2 = OceanPhysics.clamp_marine_destination(p, false)
		if safe_pt.distance_squared_to(p) > 2.25:
			return true
	var pad: float = 22.0
	# Relocated Outer Frigate Pier [402..420, -10..150] & Flagship Approach Trestle [354..402, -10..4]
	if p.x > 402.0 - pad and p.x < 420.0 + pad and p.y > -10.0 - pad and p.y < 150.0 + pad:
		return true
	if p.x > 354.0 - pad and p.x < 402.0 + pad and p.y > -10.0 - pad and p.y < 4.0 + pad:
		return true
	# SE Breakwater, Floating Drydock, Heavy Technical Apron & Main Naval Harbor Complex
	if p.x > -258.0 - pad and p.x < 362.0 + pad and p.y > -260.0 - pad and p.y < 126.0 + pad:
		return true
	if p.x > -235.0 - pad and p.x < 260.0 + pad and p.y > -425.0 - pad and p.y < -255.0 + pad:
		return true
	for c: Vector3 in ISLAND_COLLIDERS:
		var min_r: float = c.z + 36.0
		var dx: float = p.x - c.x
		var dz: float = p.y - c.y
		if dx * dx + dz * dz < min_r * min_r:
			return true
	if p.distance_squared_to(FSO_SPM_CENTER) < 24.0 * 24.0:
		return true
	return false


func _get_psv_xz(dt: float) -> Vector2:
	if _cached_psv == null or not is_instance_valid(_cached_psv):
		_psv_lookup_t -= dt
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


func _clamp_and_resolve_obstacles(pos_xz: Vector2, dt: float = 0.0167) -> Vector2:
	var p: Vector2 = pos_xz
	# 1. Outer world bounds (6800m)
	var r: float = p.length()
	if r > WORLD_BOUNDS_LIMIT:
		p = p * (WORLD_BOUNDS_LIMIT / r)

	# 2. 3-Point Hull Collision simultaneously checking [stern (+58m local Z), midship (0m), bow (-58m local Z)]
	# with pad = 9.0m (zero hot-loop heap allocations!). Guarantees bow/stern NEVER clip pier, crane, drydock or islands!
	var pre_obs_p: Vector2 = p
	var fwd_xz := Vector2(-sin(_yaw), -cos(_yaw))
	var pad: float = HULL_COLLISION_PAD
	var hit_any: bool = false
	var psv_xz: Vector2 = _get_psv_xz(dt)
	var has_psv: bool = is_finite(psv_xz.x)

	for _pass: int in range(2):
		for si: int in range(HULL_COLLISION_STATIONS.size()):
			var st_off: Vector2 = fwd_xz * HULL_COLLISION_STATIONS[si]
			var before_p: Vector2 = p

			# A. Relocated Outer Frigate Pier [402..420, -10..150] (east pad = 429.0 -> berth 433.0 is 4.0m clear!)
			p = _push_station_out_rect(p, st_off, 402.0, 420.0, -10.0, 150.0, pad)
			# B. Flagship Approach Trestle [354..402, -10..4]
			p = _push_station_out_rect(p, st_off, 354.0, 402.0, -10.0, 4.0, pad)
			# C. SE Breakwater [346..362, 14..118] + South Spur [322..362, 110..124]
			p = _push_station_out_rect(p, st_off, 346.0, 362.0, 14.0, 118.0, pad)
			p = _push_station_out_rect(p, st_off, 322.0, 362.0, 110.0, 124.0, pad)
			# D. Floating Drydock + Molniya 375 + Access Bridge [292..314, 14..96]
			p = _push_station_out_rect(p, st_off, 292.0, 314.0, 14.0, 96.0, pad)
			# E. Heavy Technical Apron + Rail Portal Gantry Crane + Maintenance Hangar [250..354, -14..14]
			p = _push_station_out_rect(p, st_off, 250.0, 354.0, -14.0, 14.0, pad)
			# F. Main Naval Pier 1 + Extended Spine + Finger Piers 2 & 3 + Molniya 377/378 + CSB 8002 slip [10..250, -14..108]
			p = _push_station_out_rect(p, st_off, 10.0, 250.0, -14.0, 108.0, pad)
			# G. South Naval Causeway [6..22, -108..-10], Mainland Passenger Port Quay [-110..-16.9, -56..-32], East Express Floating Pier [-16.9..-9.5, -36.5..-25.0] & SW Fishing Lock [-292..-142, -140..-36]
			p = _push_station_out_rect(p, st_off, 6.0, 22.0, -108.0, -10.0, pad)
			p = _push_station_out_rect(p, st_off, -110.0, -16.9, -56.0, -32.0, pad)
			p = _push_station_out_rect(p, st_off, -16.9, -9.5, -36.5, -25.0, pad)
			p = _push_station_out_rect(p, st_off, -292.0, -142.0, -140.0, -36.0, pad)

			# H. Truong Sa Island superellipse reef & dry landmass (matches CSB 8002 / OceanPhysics 1:1!)
			var st_world: Vector2 = p + st_off
			if OceanPhysics != null:
				var isl_t: float = OceanPhysics.get_normalized_island_t(st_world.x, st_world.y)
				if isl_t < 1.18:
					var isl_c: Vector2 = OceanPhysics.ISLAND_CENTER
					var rel: Vector2 = st_world - isl_c
					var r_len: float = rel.length()
					var ang: float = atan2(rel.y, rel.x) if r_len > 0.01 else PI * 0.5
					var min_r: float = OceanPhysics.truong_sa_shore_radius(ang) * 1.185
					var dir_n: Vector2 = (rel / r_len) if r_len > 0.01 else Vector2(0.0, 1.0)
					p += (isl_c + dir_n * min_r) - st_world
			else:
				p = _push_station_out_rect(p, st_off, -258.0, 260.0, -425.0, -105.0, pad)

			# I. DK1/15 & all 6 offshore islands radial exclusions per hull station
			st_world = p + st_off
			for c: Vector3 in ISLAND_COLLIDERS:
				var min_r: float = c.z + 10.0
				var dx: float = st_world.x - c.x
				var dz: float = st_world.y - c.y
				var d2: float = dx * dx + dz * dz
				if d2 < min_r * min_r:
					var d: float = sqrt(d2)
					var nx: float = (dx / d) if d > 0.01 else 1.0
					var nz: float = (dz / d) if d > 0.01 else 0.0
					var push_d: float = min_r - d
					p.x += nx * push_d
					p.y += nz * push_d
					st_world.x += nx * push_d
					st_world.y += nz * push_d

			# I2. FSO SPM CALM Buoy (r = 14.5m -> 62.0 + 14.5 = 76.5m < 77.62m FSO-SPM dist, 0 overlap!) & dynamic PSV supply vessel (r = 34.0m)
			var spm_dx: float = st_world.x - FSO_SPM_CENTER.x
			var spm_dz: float = st_world.y - FSO_SPM_CENTER.y
			var spm_d2: float = spm_dx * spm_dx + spm_dz * spm_dz
			if spm_d2 < 14.5 * 14.5:
				var spm_d: float = sqrt(spm_d2)
				var spm_nx: float = (spm_dx / spm_d) if spm_d > 0.01 else -1.0
				var spm_nz: float = (spm_dz / spm_d) if spm_d > 0.01 else 0.0
				var spm_push: float = 14.5 - spm_d
				p.x += spm_nx * spm_push
				p.y += spm_nz * spm_push
				st_world.x += spm_nx * spm_push
				st_world.y += spm_nz * spm_push
			if has_psv:
				var psv_dx: float = st_world.x - psv_xz.x
				var psv_dz: float = st_world.y - psv_xz.y
				var psv_d2: float = psv_dx * psv_dx + psv_dz * psv_dz
				if psv_d2 < 34.0 * 34.0:
					var psv_d: float = sqrt(psv_d2)
					var psv_nx: float = (psv_dx / psv_d) if psv_d > 0.01 else 1.0
					var psv_nz: float = (psv_dz / psv_d) if psv_d > 0.01 else 0.0
					var psv_push: float = 34.0 - psv_d
					p.x += psv_nx * psv_push
					p.y += psv_nz * psv_push
					st_world.x += psv_nx * psv_push
					st_world.y += psv_nz * psv_push

			# I3. Shared ship-to-ship collision avoidance via OceanPhysics Contract #1
			if not _is_moored_at_berth and OceanPhysics != null and OceanPhysics.has_method("push_out_other_ships"):
				var ship_pushed: Vector2 = OceanPhysics.push_out_other_ships("hq179", st_world, HULL_COLLISION_PAD)
				if ship_pushed.distance_squared_to(st_world) > 0.0001:
					p += ship_pushed - st_world
					st_world = ship_pushed

			if p.distance_squared_to(before_p) > 0.0001:
				hit_any = true

	_ap_hit_this_frame = hit_any
	if hit_any and _hydro != null:
		var damp_f: float = exp(-maxf(dt, 0.001) * 2.5)
		var thruster_turning: bool = (_autopilot_mode != "manual") and (_ap_thruster_active or _ap_unstick_timer > 0.0)
		var push_vec: Vector2 = p - pre_obs_p
		var push_len_sq: float = push_vec.length_squared()
		if push_len_sq > 0.000001:
			var push_n: Vector2 = push_vec / sqrt(push_len_sq)
			var right_xz := Vector2(cos(_yaw), -sin(_yaw))
			# Cancel ONLY the sway_mps component pushing INTO the pier/obstacle; leave seaward sway & parallel surge 100% free!
			if (_hydro.sway_mps * right_xz.dot(push_n)) < 0.0:
				_hydro.sway_mps = 0.0
			var fwd_dot_n: float = fwd_xz.dot(push_n)
			if absf(fwd_dot_n) > 0.35 and (_hydro.surge_mps * fwd_dot_n) < 0.0:
				_hydro.surge_mps *= damp_f
			# Do NOT damp yaw_rate while thruster/unstick is actively rotating the ship away from the pier!
			if not thruster_turning:
				_hydro.yaw_rate *= damp_f
			_hydro.world_vel_xz = fwd_xz * _hydro.surge_mps + right_xz * _hydro.sway_mps
		elif not thruster_turning:
			_hydro.yaw_rate *= damp_f
	return p


func _push_station_out_rect(center_xz: Vector2, station_off: Vector2, x0: float, x1: float, z0: float, z1: float, pad: float) -> Vector2:
	var sx: float = center_xz.x + station_off.x
	var sz: float = center_xz.y + station_off.y
	var ex0: float = x0 - pad
	var ex1: float = x1 + pad
	var ez0: float = z0 - pad
	var ez1: float = z1 + pad
	if sx > ex0 and sx < ex1 and sz > ez0 and sz < ez1:
		var dl: float = sx - ex0
		var dr: float = ex1 - sx
		var dt_: float = sz - ez0
		var db: float = ez1 - sz
		var m: float = minf(minf(dl, dr), minf(dt_, db))
		if m == dr:
			center_xz.x += dr
		elif m == dl:
			center_xz.x -= dl
		elif m == db:
			center_xz.y += db
		else:
			center_xz.y -= dt_
	return center_xz


# ==============================================================================
# TARGET AUTO-SELECTION HELPERS (C4ISR IFF-SAFE + DAO DA LON SHORE + BARGE/DRONE)
# ==============================================================================

func _refresh_cached_refs() -> void:
	var tree: SceneTree = get_tree()
	if tree == null:
		return
	var cic_refs_updated: bool = false
	if _cached_missile_sim == null or not is_instance_valid(_cached_missile_sim):
		_cached_missile_sim = tree.get_first_node_in_group("missile_defense_simulator")
		if _cached_missile_sim != null:
			cic_refs_updated = true
	if _cached_c4isr == null or not is_instance_valid(_cached_c4isr):
		_cached_c4isr = tree.get_first_node_in_group("airspace_c4isr_network")
	if _cached_ocean_world == null or not is_instance_valid(_cached_ocean_world):
		_cached_ocean_world = tree.get_first_node_in_group("open_ocean_world")
	if _cached_exercise_dir == null or not is_instance_valid(_cached_exercise_dir):
		_cached_exercise_dir = tree.get_first_node_in_group("live_fire_exercise_director")
	if _ship_boat == null or not is_instance_valid(_ship_boat):
		_ship_boat = tree.get_first_node_in_group("hq179_boat") as Node3D
	if _cached_player == null or not is_instance_valid(_cached_player):
		_cached_player = tree.get_first_node_in_group("player") as Node3D
	if _cached_ocean_mesh == null or not is_instance_valid(_cached_ocean_mesh):
		_cached_ocean_mesh = tree.get_first_node_in_group("radial_ocean")
	if _hud_ref == null or not is_instance_valid(_hud_ref):
		if tree.current_scene != null:
			_hud_ref = tree.current_scene.get_node_or_null("ExplorationHUD")
			if _hud_ref != null:
				cic_refs_updated = true
	if cic_refs_updated and _cic_ui != null and is_instance_valid(_cic_ui):
		_cic_ui.setup(self, _cached_missile_sim, _hud_ref)


func _resolve_exercise_dir() -> Node:
	if _cached_exercise_dir == null or not is_instance_valid(_cached_exercise_dir):
		var tree := get_tree()
		if tree != null:
			_cached_exercise_dir = tree.get_first_node_in_group("live_fire_exercise_director")
	return _cached_exercise_dir


func _resolve_missile_sim() -> Node:
	if _cached_missile_sim == null or not is_instance_valid(_cached_missile_sim):
		var tree: SceneTree = get_tree()
		if tree != null:
			_cached_missile_sim = tree.get_first_node_in_group("missile_defense_simulator")
	return _cached_missile_sim


func _cancel_missile_chase_cam_if_needed() -> void:
	var sim: Node = _resolve_missile_sim()
	if sim != null and sim.has_method("is_ship_missile_cam_active") and bool(sim.call("is_ship_missile_cam_active")):
		if sim.has_method("cancel_ship_missile_cam"):
			sim.call("cancel_ship_missile_cam")


func _get_vls_cell_world_xf(origins: Array[Vector3], idx: int, fallback_local: Vector3) -> Transform3D:
	var local_o: Vector3 = origins[idx] if (idx >= 0 and idx < origins.size()) else fallback_local
	var world_o: Vector3 = _hull_root.to_global(local_o)
	return Transform3D(_hull_root.global_basis, world_o)


func _resolve_sea_target(explicit_pos: Vector3, fallback_dist: float) -> Dictionary:
	var ex_dir: Node = _resolve_exercise_dir()
	var ex_active: bool = (ex_dir != null and ex_dir.has_method("is_exercise_active") and bool(ex_dir.call("is_exercise_active")) and ex_dir.has_method("get_nearest_alive_target"))
	if explicit_pos.is_finite():
		if ex_active:
			var ex_near: Dictionary = ex_dir.call("get_nearest_alive_target", explicit_pos, "SEA") as Dictionary
			if not ex_near.is_empty():
				var ep: Vector3 = ex_near.get("pos", explicit_pos) as Vector3
				if Vector2(ep.x - explicit_pos.x, ep.z - explicit_pos.z).length() <= 180.0:
					return {"pos": ep, "id": String(ex_near.get("id", ""))}
		if _cached_c4isr == null or not is_instance_valid(_cached_c4isr):
			_cached_c4isr = get_tree().get_first_node_in_group("airspace_c4isr_network")
		if _cached_c4isr != null and _cached_c4isr.has_method("find_nearest_hostile_track_id") and _cached_c4isr.has_method("get_track_live_pos"):
			var near_c4: String = String(_cached_c4isr.call("find_nearest_hostile_track_id", "sea", explicit_pos, 180.0))
			if not near_c4.is_empty():
				var near_c4_p: Vector3 = _cached_c4isr.call("get_track_live_pos", near_c4, explicit_pos) as Vector3
				if near_c4_p.is_finite():
					return {"pos": near_c4_p, "id": near_c4}
		var sim_e: Node = _resolve_missile_sim()
		if sim_e != null:
			var bs_e: Variant = sim_e.get("_barge_state")
			if bs_e is int and int(bs_e) == 1:
				var bp_e: Variant = sim_e.get("_barge_pos")
				if bp_e is Vector3:
					var bpv: Vector3 = bp_e as Vector3
					if Vector2(bpv.x - explicit_pos.x, bpv.z - explicit_pos.z).length() <= 180.0:
						return {"pos": bpv, "id": "barge_target"}
		return {"pos": explicit_pos, "id": ""}

	# 0. Active Live-Fire Exercise Sea Target
	if ex_active:
		var ex_s: Dictionary = ex_dir.call("get_nearest_alive_target", global_position, "SEA") as Dictionary
		if not ex_s.is_empty() and float(ex_s.get("dist_m", 99999.0)) <= 5800.0:
			return {"pos": ex_s.get("pos", Vector3.ZERO) as Vector3, "id": String(ex_s.get("id", ""))}

	# 1. Check active C4ISR hostile surface track (strictly skip CIVIL_SAFE / FRIENDLY / CIVIL-UNID!)
	if _cached_c4isr == null or not is_instance_valid(_cached_c4isr):
		_cached_c4isr = get_tree().get_first_node_in_group("airspace_c4isr_network")
	if _cached_c4isr != null:
		if _cached_c4isr.has_method("find_nearest_hostile_track_id") and _cached_c4isr.has_method("get_track_live_pos"):
			var near_id: String = String(_cached_c4isr.call("find_nearest_hostile_track_id", "sea", global_position, 5800.0))
			if not near_id.is_empty():
				var near_pos: Vector3 = _cached_c4isr.call("get_track_live_pos", near_id, Vector3.INF) as Vector3
				if near_pos.is_finite():
					return {"pos": near_pos, "id": near_id}
		if _cached_c4isr.has_method("get_active_tracks"):
			var tracks_v: Variant = _cached_c4isr.call("get_active_tracks")
			if tracks_v is Array:
				var best_pos := Vector3.ZERO
				var best_id: String = ""
				var best_d: float = 5500.0
				for tr_v: Variant in tracks_v:
					if not (tr_v is Dictionary):
						continue
					var tr: Dictionary = tr_v as Dictionary
					if not bool(tr.get("active", false)):
						continue
					var dom: String = String(tr.get("domain", "")).to_lower()
					var tp_s: String = String(tr.get("type", ""))
					if dom != "sea" and tp_s != "BOGEY-SEA":
						continue
					var iff_s: String = String(tr.get("iff", ""))
					if iff_s == "CIVIL_SAFE" or iff_s == "FRIENDLY" or tp_s == "CIVIL-UNID":
						continue
					var p: Vector3 = tr.get("pos", Vector3.ZERO) as Vector3
					var d: float = global_position.distance_to(p)
					if d < best_d:
						best_d = d
						best_pos = p
						best_id = String(tr.get("id", ""))
				if not best_id.is_empty():
					return {"pos": best_pos, "id": best_id}

	# 2. Check MissileDefenseSimulator floating target barge
	var sim: Node = _resolve_missile_sim()
	if sim != null:
		var bs_v: Variant = sim.get("_barge_state")
		if bs_v is int and int(bs_v) == 1:
			var bp_v: Variant = sim.get("_barge_pos")
			if bp_v is Vector3:
				return {"pos": bp_v as Vector3, "id": "barge_target"}

	# 3. Check active GPS waypoint
	if _autopilot_mode == "gps" and not _ap_waypoints.is_empty():
		var dst: Vector2 = _ap_waypoints[_ap_waypoints.size() - 1]
		return {"pos": Vector3(dst.x, 0.0, dst.y), "id": "gps_target"}

	# 4. Fallback: forward along bow
	var fwd: Vector3 = -global_basis.z
	fwd.y = 0.0
	fwd = fwd.normalized() if fwd.length_squared() > 0.01 else Vector3(0.0, 0.0, 1.0)
	var fp: Vector3 = global_position + fwd * fallback_dist
	fp.y = 0.0
	return {"pos": fp, "id": ""}


func _resolve_kalibr_target(explicit_pos: Vector3) -> Dictionary:
	var ex_dir: Node = _resolve_exercise_dir()
	var ex_active: bool = (ex_dir != null and ex_dir.has_method("is_exercise_active") and bool(ex_dir.call("is_exercise_active")) and ex_dir.has_method("get_nearest_alive_target"))
	if explicit_pos.is_finite():
		if ex_active:
			var ex_k: Dictionary = ex_dir.call("get_nearest_alive_target", explicit_pos, "SHORE") as Dictionary
			if ex_k.is_empty():
				ex_k = ex_dir.call("get_nearest_alive_target", explicit_pos, "SEA") as Dictionary
			if not ex_k.is_empty():
				var ep: Vector3 = ex_k.get("pos", explicit_pos) as Vector3
				if ep.distance_to(explicit_pos) <= 180.0:
					return {"pos": ep, "id": String(ex_k.get("id", ""))}
		return {"pos": explicit_pos, "id": ""}

	# 0. Active Live-Fire Exercise Shore (or Sea) Target
	if ex_active:
		var ex_sh: Dictionary = ex_dir.call("get_nearest_alive_target", global_position, "SHORE") as Dictionary
		if not ex_sh.is_empty() and float(ex_sh.get("dist_m", 99999.0)) <= 6800.0:
			var shp: Vector3 = ex_sh.get("pos", Vector3.ZERO) as Vector3
			shp.y = maxf(shp.y, 4.5)
			return {"pos": shp, "id": String(ex_sh.get("id", ""))}
		var ex_se: Dictionary = ex_dir.call("get_nearest_alive_target", global_position, "SEA") as Dictionary
		if not ex_se.is_empty() and float(ex_se.get("dist_m", 99999.0)) <= 6000.0:
			return {"pos": ex_se.get("pos", Vector3.ZERO) as Vector3, "id": String(ex_se.get("id", ""))}

	# 1. Prefer Dao Da Lon shore training anchors (land attack profile y >= 1.5!)
	if _cached_ocean_world == null or not is_instance_valid(_cached_ocean_world):
		_cached_ocean_world = get_tree().get_first_node_in_group("open_ocean_world")
	if _cached_ocean_world != null and _cached_ocean_world.has_method("get_training_shore_anchors"):
		var anc_v: Variant = _cached_ocean_world.call("get_training_shore_anchors")
		if anc_v is Array and not (anc_v as Array).is_empty():
			var arr: Array = anc_v as Array
			var pick_i: int = _cursor_kalibr % arr.size()
			var entry_v: Variant = arr[pick_i]
			if entry_v is Dictionary:
				var entry: Dictionary = entry_v as Dictionary
				var ap_v: Variant = entry.get("pos", entry.get("world_pos", Vector3.ZERO))
				if ap_v is Vector3:
					var ap: Vector3 = ap_v as Vector3
					if ap.length_squared() > 10.0 and global_position.distance_to(ap) <= 6800.0:
						ap.y = maxf(ap.y, 4.5)
						return {"pos": ap, "id": String(entry.get("id", "da_lon_shore"))}

	# 2. Fallback to GPS / sea target
	return _resolve_sea_target(Vector3.INF, 1450.0)


func _resolve_air_target(explicit_id: String, explicit_pos: Vector3) -> Dictionary:
	var ex_dir: Node = _resolve_exercise_dir()
	var ex_active: bool = (ex_dir != null and ex_dir.has_method("is_exercise_active") and bool(ex_dir.call("is_exercise_active")) and ex_dir.has_method("get_nearest_alive_target"))
	if explicit_pos.is_finite():
		if explicit_id.is_empty():
			if ex_active:
				var ex_a0: Dictionary = ex_dir.call("get_nearest_alive_target", explicit_pos, "AIR") as Dictionary
				if not ex_a0.is_empty():
					var ep0: Vector3 = ex_a0.get("pos", explicit_pos) as Vector3
					if ep0.distance_to(explicit_pos) <= 220.0:
						return {"pos": ep0, "id": String(ex_a0.get("id", ""))}
			if _cached_c4isr == null or not is_instance_valid(_cached_c4isr):
				_cached_c4isr = get_tree().get_first_node_in_group("airspace_c4isr_network")
			if _cached_c4isr != null and _cached_c4isr.has_method("find_nearest_hostile_track_id") and _cached_c4isr.has_method("get_track_live_pos"):
				var near_aid: String = String(_cached_c4isr.call("find_nearest_hostile_track_id", "air", explicit_pos, 220.0))
				if not near_aid.is_empty():
					var near_ap: Vector3 = _cached_c4isr.call("get_track_live_pos", near_aid, explicit_pos) as Vector3
					if near_ap.is_finite():
						return {"pos": near_ap, "id": near_aid}
			var sim_a: Node = _resolve_missile_sim()
			if sim_a != null:
				var ds_a: Variant = sim_a.get("_drone_state")
				if ds_a is int and int(ds_a) == 1:
					var dp_a: Variant = sim_a.get("_drone_pos")
					if dp_a is Vector3 and (dp_a as Vector3).distance_to(explicit_pos) <= 220.0:
						return {"pos": dp_a as Vector3, "id": "drone"}
		return {"pos": explicit_pos, "id": explicit_id}

	# 0. Active Live-Fire Exercise Air Target
	if ex_active:
		var ex_a: Dictionary = ex_dir.call("get_nearest_alive_target", global_position, "AIR") as Dictionary
		if not ex_a.is_empty() and float(ex_a.get("dist_m", 99999.0)) <= 6800.0:
			return {"pos": ex_a.get("pos", Vector3.ZERO) as Vector3, "id": String(ex_a.get("id", ""))}

	# 1. Active C4ISR hostile air track (strictly skipping CIVIL_SAFE / FRIENDLY / CIVIL-UNID!)
	if _cached_c4isr == null or not is_instance_valid(_cached_c4isr):
		_cached_c4isr = get_tree().get_first_node_in_group("airspace_c4isr_network")
	if _cached_c4isr != null:
		if _cached_c4isr.has_method("find_nearest_hostile_track_id") and _cached_c4isr.has_method("get_track_live_pos"):
			var near_id: String = String(_cached_c4isr.call("find_nearest_hostile_track_id", "air", global_position, 6800.0))
			if not near_id.is_empty():
				var near_pos: Vector3 = _cached_c4isr.call("get_track_live_pos", near_id, Vector3.INF) as Vector3
				if near_pos.is_finite():
					return {"pos": near_pos, "id": near_id}
		if _cached_c4isr.has_method("get_active_tracks"):
			var tracks_v: Variant = _cached_c4isr.call("get_active_tracks")
			if tracks_v is Array:
				var best_pos := Vector3.ZERO
				var best_id: String = ""
				var best_d: float = 6500.0
				for tr_v: Variant in tracks_v:
					if not (tr_v is Dictionary):
						continue
					var tr: Dictionary = tr_v as Dictionary
					if not bool(tr.get("active", false)):
						continue
					var dom: String = String(tr.get("domain", "")).to_lower()
					var tp_s: String = String(tr.get("type", ""))
					if dom != "air" and tp_s != "BOGEY-AIR":
						continue
					var iff_s: String = String(tr.get("iff", ""))
					if iff_s == "CIVIL_SAFE" or iff_s == "FRIENDLY" or tp_s == "CIVIL-UNID":
						continue
					var p: Vector3 = tr.get("pos", Vector3.ZERO) as Vector3
					var d: float = global_position.distance_to(p)
					if d < best_d:
						best_d = d
						best_pos = p
						best_id = String(tr.get("id", ""))
				if not best_id.is_empty():
					return {"pos": best_pos, "id": best_id}

	# 2. Active S-400 flying target drone in MissileDefenseSimulator
	var sim: Node = _resolve_missile_sim()
	if sim != null:
		var ds_v: Variant = sim.get("_drone_state")
		if ds_v is int and int(ds_v) == 1:
			var dp_v: Variant = sim.get("_drone_pos")
			if dp_v is Vector3:
				return {"pos": dp_v as Vector3, "id": "drone"}

	# 3. High-altitude point ahead
	var fwd: Vector3 = -global_basis.z
	fwd.y = 0.0
	fwd = fwd.normalized() if fwd.length_squared() > 0.01 else Vector3(0.0, 0.0, 1.0)
	return {"pos": global_position + fwd * 1350.0 + Vector3(0.0, 235.0, 0.0), "id": explicit_id}


func _resolve_gun_target(explicit_pos: Vector3) -> Dictionary:
	var ex_dir: Node = _resolve_exercise_dir()
	var ex_active: bool = (ex_dir != null and ex_dir.has_method("is_exercise_active") and bool(ex_dir.call("is_exercise_active")) and ex_dir.has_method("get_nearest_alive_target"))
	if explicit_pos.is_finite():
		if ex_active:
			var ex_s0: Dictionary = ex_dir.call("get_nearest_alive_target", explicit_pos, "SEA") as Dictionary
			if not ex_s0.is_empty():
				var ep_s: Vector3 = ex_s0.get("pos", explicit_pos) as Vector3
				if Vector2(ep_s.x - explicit_pos.x, ep_s.z - explicit_pos.z).length() <= 180.0:
					var sid0: String = String(ex_s0.get("id", ""))
					return {"pos": ep_s, "is_shore": false, "id": sid0, "vel": _lookup_live_target_vel(sid0)}
			var ex_sh0: Dictionary = ex_dir.call("get_nearest_alive_target", explicit_pos, "SHORE") as Dictionary
			if not ex_sh0.is_empty():
				var ep_sh: Vector3 = ex_sh0.get("pos", explicit_pos) as Vector3
				if ep_sh.distance_to(explicit_pos) <= 180.0:
					return {"pos": ep_sh, "is_shore": true, "id": String(ex_sh0.get("id", "")), "vel": Vector3.ZERO}
		var sea_match: Dictionary = _resolve_sea_target(explicit_pos, 720.0)
		var sm_id: String = String(sea_match.get("id", ""))
		if not sm_id.is_empty():
			return {"pos": sea_match["pos"] as Vector3, "is_shore": false, "id": sm_id, "vel": _lookup_live_target_vel(sm_id)}
		var dl_dx: float = explicit_pos.x - 2850.0
		var dl_dz: float = explicit_pos.z + 2450.0
		var on_da_lon: bool = (dl_dx * dl_dx + dl_dz * dl_dz < 320.0 * 320.0 and RuggedTrainingIslandBuilder.sample_da_lon_height(dl_dx, dl_dz) > 0.5)
		return {"pos": explicit_pos, "is_shore": on_da_lon, "id": "", "vel": Vector3.ZERO}

	# 0. Active Live-Fire Exercise Sea or Shore target within 2250m
	if ex_active:
		var ex_s: Dictionary = ex_dir.call("get_nearest_alive_target", global_position, "SEA") as Dictionary
		var ex_sh: Dictionary = ex_dir.call("get_nearest_alive_target", global_position, "SHORE") as Dictionary
		var d_s: float = float(ex_s.get("dist_m", 99999.0)) if not ex_s.is_empty() else 99999.0
		var d_sh: float = float(ex_sh.get("dist_m", 99999.0)) if not ex_sh.is_empty() else 99999.0
		if d_s <= d_sh and d_s <= 2250.0:
			var es_id: String = String(ex_s.get("id", ""))
			return {"pos": ex_s.get("pos", Vector3.ZERO) as Vector3, "is_shore": false, "id": es_id, "vel": _lookup_live_target_vel(es_id)}
		if d_sh <= 2250.0:
			return {"pos": ex_sh.get("pos", Vector3.ZERO) as Vector3, "is_shore": true, "id": String(ex_sh.get("id", "")), "vel": Vector3.ZERO}

	# If near Dao Da Lon (< 1650m), aim at training shore anchor!
	if Vector2(global_position.x - 2850.0, global_position.z + 2450.0).length() < 1650.0:
		var k_res: Dictionary = _resolve_kalibr_target(Vector3.INF)
		var kp: Vector3 = k_res["pos"] as Vector3
		var k_id: String = String(k_res.get("id", ""))
		if kp.y >= 1.5 or k_id.begins_with("da_lon"):
			return {"pos": kp, "is_shore": true, "id": k_id, "vel": Vector3.ZERO}

	# Otherwise engage floating barge / hostile sea track within 1950m or fire 720m ahead
	var s_res: Dictionary = _resolve_sea_target(Vector3.INF, 720.0)
	var sp: Vector3 = s_res["pos"] as Vector3
	var s_id: String = String(s_res.get("id", ""))
	if global_position.distance_to(sp) > 1950.0:
		var fwd: Vector3 = -global_basis.z
		fwd.y = 0.0
		fwd = fwd.normalized() if fwd.length_squared() > 0.01 else Vector3(0.0, 0.0, 1.0)
		sp = global_position + fwd * 720.0
		sp.y = 0.0
		s_id = ""
	return {"pos": sp, "is_shore": false, "id": s_id, "vel": _lookup_live_target_vel(s_id)}


func _lookup_live_target_pos(target_id: String, fallback: Vector3) -> Vector3:
	if target_id.is_empty():
		return fallback
	if target_id.begins_with("EX-"):
		var ex_dir: Node = _resolve_exercise_dir()
		if ex_dir != null and ex_dir.has_method("is_target_alive") and bool(ex_dir.call("is_target_alive", target_id)):
			if ex_dir.has_method("get_target_live_pos"):
				return ex_dir.call("get_target_live_pos", target_id, fallback) as Vector3
		return fallback
	if target_id == "barge_target":
		var sim_b: Node = _resolve_missile_sim()
		if sim_b != null:
			var bs: Variant = sim_b.get("_barge_state")
			if bs is int and int(bs) == 1:
				var bp: Variant = sim_b.get("_barge_pos")
				if bp is Vector3:
					return bp as Vector3
		return fallback
	if target_id == "drone":
		var sim_d: Node = _resolve_missile_sim()
		if sim_d != null:
			var ds: Variant = sim_d.get("_drone_state")
			if ds is int and int(ds) == 1:
				var dp: Variant = sim_d.get("_drone_pos")
				if dp is Vector3:
					return dp as Vector3
		return fallback
	if _cached_c4isr == null or not is_instance_valid(_cached_c4isr):
		_cached_c4isr = get_tree().get_first_node_in_group("airspace_c4isr_network")
	if _cached_c4isr != null and _cached_c4isr.has_method("is_track_active") and bool(_cached_c4isr.call("is_track_active", target_id)):
		if _cached_c4isr.has_method("get_track_live_pos"):
			return _cached_c4isr.call("get_track_live_pos", target_id, fallback) as Vector3
	return fallback


func _lookup_live_target_vel(target_id: String) -> Vector3:
	if target_id.is_empty() or target_id == "barge_target" or target_id == "gps_target":
		return Vector3.ZERO
	if target_id.begins_with("EX-"):
		var ex_dir: Node = _resolve_exercise_dir()
		if ex_dir != null and ex_dir.has_method("get_target_live_vel"):
			return ex_dir.call("get_target_live_vel", target_id) as Vector3
		return Vector3.ZERO
	if target_id == "drone":
		var sim_d: Node = _resolve_missile_sim()
		if sim_d != null:
			var ds: Variant = sim_d.get("_drone_state")
			if ds is int and int(ds) == 1:
				var dv: Variant = sim_d.get("_drone_vel")
				if dv is Vector3:
					return dv as Vector3
		return Vector3.ZERO
	if _cached_c4isr == null or not is_instance_valid(_cached_c4isr):
		_cached_c4isr = get_tree().get_first_node_in_group("airspace_c4isr_network")
	if _cached_c4isr != null and _cached_c4isr.has_method("is_track_active") and bool(_cached_c4isr.call("is_track_active", target_id)):
		if _cached_c4isr.has_method("get_track_live_vel"):
			return _cached_c4isr.call("get_track_live_vel", target_id) as Vector3
	return Vector3.ZERO


func _sync_ocean_ship_footprint() -> void:
	if OceanPhysics != null and OceanPhysics.has_method("register_ship_footprint"):
		OceanPhysics.register_ship_footprint(
			"hq179",
			Vector2(global_position.x, global_position.z),
			Vector2(-sin(_yaw), -cos(_yaw)),
			67.5,
			8.2
		)


func _sample_shell_island_terrain_y(wx: float, wz: float) -> float:
	# 1. Truong Sa Lon
	var ts_dx: float = wx
	var ts_dz: float = wz + 240.0
	if ts_dx * ts_dx + ts_dz * ts_dz < 440.0 * 440.0 and OceanPhysics != null:
		var ts_y: float = OceanPhysics.sample_truong_sa_terrain_y(wx, wz)
		if ts_y > 0.35:
			return ts_y
	# 2. Dao Da Lon (2850, -2450)
	var dl_x: float = wx - 2850.0
	var dl_z: float = wz + 2450.0
	if dl_x * dl_x + dl_z * dl_z < 260.0 * 260.0:
		var dl_y: float = RuggedTrainingIslandBuilder.sample_da_lon_height(dl_x, dl_z)
		if dl_y > 0.35:
			return dl_y
	# 3. Dao Da Tay (-2950, 1450)
	var dt_x: float = wx + 2950.0
	var dt_z: float = wz - 1450.0
	if dt_x * dt_x + dt_z * dt_z < 180.0 * 180.0:
		var dt_y: float = RuggedTrainingIslandBuilder.sample_da_tay_height(dt_x, dt_z)
		if dt_y > 0.35:
			return dt_y
	# 4. Dao An Bang (3250, 2150)
	var ab_x: float = wx - 3250.0
	var ab_z: float = wz - 2150.0
	if ab_x * ab_x + ab_z * ab_z < 160.0 * 160.0:
		var ab_y: float = RuggedTrainingIslandBuilder.sample_an_bang_height(ab_x, ab_z)
		if ab_y > 0.35:
			return ab_y
	# 5. Satellite islands (Song Tu Tay, Sinh Ton, Nam Yet: SAT_ISLAND_MASKS[0..2])
	if OceanPhysics != null:
		for i_sat: int in range(3):
			var sm: Vector4 = OceanPhysics.SAT_ISLAND_MASKS[i_sat]
			if sm.z <= 1.0 or sm.w <= 1.0:
				continue
			var ex: float = (wx - sm.x) / sm.z
			var ez: float = (wz - sm.y) / sm.w
			if ex * ex + ez * ez <= 1.02:
				return 2.65
	return -100.0


func _is_point_inside_any_island(wx: float, wz: float) -> bool:
	if OceanPhysics != null:
		if OceanPhysics.has_method("is_inside_island_plateau") and bool(OceanPhysics.is_inside_island_plateau(wx, wz, -0.10)):
			return true
		for m: Vector4 in OceanPhysics.SAT_ISLAND_MASKS:
			if m.z <= 1.0 or m.w <= 1.0:
				continue
			var dx: float = (wx - m.x) / m.z
			var dz: float = (wz - m.y) / m.w
			if dx * dx + dz * dz <= 1.04:
				return true
	return false


func _apply_non_exercise_sea_hit(hit_pos: Vector3, radius_m: float, weapon_label: String, target_id: String = "") -> bool:
	var scored: bool = false
	var sim: Node = _resolve_missile_sim()
	if sim != null:
		var bs_v: Variant = sim.get("_barge_state")
		if bs_v is int and int(bs_v) == 1:
			var bxz_v: Variant = sim.get("_barge_xz")
			if bxz_v is Vector2:
				var bxz: Vector2 = bxz_v as Vector2
				if Vector2(hit_pos.x - bxz.x, hit_pos.z - bxz.y).length() <= maxf(radius_m, 40.0):
					sim.set("_barge_state", 2)
					sim.set("_barge_state_t", 0.0)
					sim.set("_bastion_locked", false)
					var blbl: String = String(sim.get("_barge_label")) if sim.get("_barge_label") != null else "Bia tàu mục tiêu"
					announcement_requested.emit("[HQ-179] TRÚNG ĐÍCH! %s đánh chìm %s tại (%.0f, %.0f)!" % [weapon_label, blbl, hit_pos.x, hit_pos.z])
					scored = true

	if _cached_c4isr == null or not is_instance_valid(_cached_c4isr):
		_cached_c4isr = get_tree().get_first_node_in_group("airspace_c4isr_network")
	if _cached_c4isr != null and _cached_c4isr.has_method("get_active_tracks"):
		var tracks_v: Variant = _cached_c4isr.call("get_active_tracks")
		if tracks_v is Array:
			var matched_tr: Dictionary = {}
			var best_d: float = maxf(radius_m, 48.0)
			for tr_v: Variant in tracks_v:
				if not (tr_v is Dictionary):
					continue
				var tr: Dictionary = tr_v as Dictionary
				if not bool(tr.get("active", false)) or bool(tr.get("retreating", false)) or bool(tr.get("is_exercise", false)):
					continue
				var dom: String = String(tr.get("domain", "")).to_upper()
				if dom != "SEA":
					continue
				var iff_s: String = String(tr.get("iff", ""))
				var tp_s: String = String(tr.get("type", ""))
				if iff_s == "CIVIL_SAFE" or iff_s == "FRIENDLY" or tp_s == "CIVIL-UNID":
					continue
				var tp: Vector3 = tr.get("pos", Vector3.ZERO) as Vector3
				var d: float = Vector2(tp.x - hit_pos.x, tp.z - hit_pos.z).length()
				var tid_s: String = String(tr.get("id", ""))
				var eff_rad: float = maxf(best_d, 62.0) if (not target_id.is_empty() and tid_s == target_id) else best_d
				if d <= eff_rad:
					best_d = d
					matched_tr = tr
			if not matched_tr.is_empty():
				var cs: String = String(matched_tr.get("callsign", "Mục tiêu biển"))
				if _cached_c4isr.has_method("_retire_track_cleanly"):
					_cached_c4isr.call("_retire_track_cleanly", matched_tr, true)
				if _cached_c4isr.has_method("_refresh_c4isr_snapshot"):
					_cached_c4isr.call("_refresh_c4isr_snapshot", 0.0)
				announcement_requested.emit("[HQ-179 · C4ISR] TRÚNG ĐÍCH! %s tiêu diệt %s — khôi phục vùng biển Trường Sa an toàn!" % [weapon_label, cs])
				scored = true
	return scored


func _apply_non_exercise_air_hit(hit_pos: Vector3, radius_m: float, weapon_label: String, target_id: String = "") -> bool:
	var scored: bool = false
	var sim: Node = _resolve_missile_sim()
	if sim != null:
		var ds_v: Variant = sim.get("_drone_state")
		if ds_v is int and int(ds_v) == 1:
			var dp_v: Variant = sim.get("_drone_pos")
			if dp_v is Vector3:
				var dp: Vector3 = dp_v as Vector3
				var d_dr: float = dp.distance_to(hit_pos)
				if d_dr <= maxf(radius_m, 72.0) and dp.distance_to(global_position) <= 1850.0:
					sim.set("_drone_state", 2)
					sim.set("_drone_shot_t", 0.0)
					sim.set("_s400_locked", false)
					if sim.has_method("_spawn_vfx_event"):
						sim.call("_spawn_vfx_event", dp, "airburst", 0.85)
					if AudioManager != null and AudioManager.has_method("play_missile_explosion"):
						AudioManager.play_missile_explosion()
					announcement_requested.emit("[HQ-179 · %s] ĐÁNH CHẶN THÀNH CÔNG! Bắn hạ máy bay mục tiêu ở độ cao %.0fm!" % [weapon_label, dp.y])
					scored = true

	if _cached_c4isr == null or not is_instance_valid(_cached_c4isr):
		_cached_c4isr = get_tree().get_first_node_in_group("airspace_c4isr_network")
	if _cached_c4isr != null and _cached_c4isr.has_method("get_active_tracks"):
		var tracks_v: Variant = _cached_c4isr.call("get_active_tracks")
		if tracks_v is Array:
			var matched_tr: Dictionary = {}
			var best_d: float = maxf(radius_m, 75.0)
			for tr_v: Variant in tracks_v:
				if not (tr_v is Dictionary):
					continue
				var tr: Dictionary = tr_v as Dictionary
				if not bool(tr.get("active", false)) or bool(tr.get("retreating", false)) or bool(tr.get("is_exercise", false)):
					continue
				var dom: String = String(tr.get("domain", "")).to_upper()
				if dom != "AIR":
					continue
				var iff_s: String = String(tr.get("iff", ""))
				var tp_s: String = String(tr.get("type", ""))
				if iff_s == "CIVIL_SAFE" or iff_s == "FRIENDLY" or tp_s == "CIVIL-UNID":
					continue
				var tp: Vector3 = tr.get("pos", Vector3.ZERO) as Vector3
				if tp.distance_to(global_position) > 1850.0:
					continue
				var d: float = tp.distance_to(hit_pos)
				var tid_s: String = String(tr.get("id", ""))
				var eff_rad: float = maxf(best_d, 95.0) if (not target_id.is_empty() and tid_s == target_id) else best_d
				if d <= eff_rad:
					best_d = d
					matched_tr = tr
			if not matched_tr.is_empty():
				var cs: String = String(matched_tr.get("callsign", "Mục tiêu bay"))
				var mpos: Vector3 = matched_tr.get("pos", hit_pos) as Vector3
				if _cached_c4isr.has_method("_retire_track_cleanly"):
					_cached_c4isr.call("_retire_track_cleanly", matched_tr, true)
				if _cached_c4isr.has_method("_refresh_c4isr_snapshot"):
					_cached_c4isr.call("_refresh_c4isr_snapshot", 0.0)
				if sim != null and sim.has_method("_spawn_vfx_event"):
					sim.call("_spawn_vfx_event", mpos, "airburst", 0.85)
				if AudioManager != null and AudioManager.has_method("play_missile_explosion"):
					AudioManager.play_missile_explosion()
				announcement_requested.emit("[HQ-179 · C4ISR] ĐÁNH CHẶN THÀNH CÔNG! %s bắn hạ %s ở độ cao %.0fm!" % [weapon_label, cs, maxf(mpos.y, 0.0)])
				scored = true
	return scored


static func _format_eot_label(eot: float) -> String:
	if eot >= 0.85:
		return "FLANK"
	if eot >= 0.60:
		return "FULL"
	if eot >= 0.35:
		return "HALF"
	if eot >= 0.12:
		return "SLOW"
	if eot <= -0.60:
		return "F.AST"
	if eot <= -0.12:
		return "S.AST"
	return "STOP"
