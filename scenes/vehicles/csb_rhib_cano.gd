extends Node3D
class_name CSBRhibCano

## Carrier-Launched Coast Guard RHIB Cano "CSB 8002-01" (7.6m x 2.8m, Metal iOS 60 FPS)
## - Strictly ~3 DC stowed (batched hull/tubes/console/mast + 2-instance MultiMesh outboards + combined hull-marking/windshield),
##   cast_shadow = SHADOW_CASTING_SETTING_OFF, 0 dynamic lights (unshaded flashing strobe beacon).
## - Bound to CSB8002Vessel Port Davit Crane (x = -4.52, Y = 7.25m, z = 5.4..11.0 -> swings outboard to x = -8.50).
## - States: STOWED_ON_DAVIT -> LOWERING (2.2s) -> DEPLOYED_WATER -> HOISTING (2.2s) -> STOWED_ON_DAVIT.
## - 2 Driving Modes mirroring CommanderJeep:
##     1. PLAYER_DRIVE (VehicleHUD "rhib": TRÁI/PHẢI + GA/PHANH, km/h, GPS autopilot, Thủy Thủ Lái, contextual Cẩu Lên Tàu)
##     2. COXSWAIN_IDLE / COXSWAIN_DRIVING (Naval Coxswain navigates 8 shallow-draft destinations via OceanPhysics RHIB mode,
##        including moving CSB 8002 tracking, Truong Sa Beach, 3 Satellite Island piers & DK1/15 West boat landing!).

signal hoist_requested()
signal rhib_announcement(msg: String)
signal gps_pin_needed()
signal chauffeur_arrived(dest_name: String)
signal davit_state_changed(new_state: int)
signal drive_mode_changed(new_mode: int)

enum RhibState {
	STOWED_ON_DAVIT,
	LOWERING,
	DEPLOYED_WATER,
	HOISTING,
}

enum DriveMode {
	PARKED_WATER,
	PLAYER_DRIVE,
	COXSWAIN_IDLE,
	COXSWAIN_DRIVING,
}

enum SarSortieStage {
	SAR_NONE,
	SAR_LOWERING,
	SAR_TO_VICTIM,
	SAR_BOARDING_WAIT,
	SAR_TO_CARRIER,
	SAR_HOISTING,
}

const ShipBowWaveVFXScript := preload("res://scenes/vehicles/ship_bow_wave_vfx.gd")
const DAVIT_DURATION: float = 2.2
const STOWED_LOCAL_POS := Vector3(-5.95, 7.35, 8.20)
const OUTBOARD_LOCAL_POS := Vector3(-8.50, 7.25, 8.20)
const CARRIER_PICKUP_LOCAL := Vector3(-11.0, 0.0, 8.20)
const HOIST_DAVIT_LOCAL_XZ := Vector2(-8.5, 8.2)
const HOIST_MAX_DIST: float = 16.0
const HOIST_PORT_MAX_X: float = -3.5
const HOIST_MAX_REL_SPEED: float = 4.5

const MAX_FORWARD_MPS: float = 18.0  # ~64.8 km/h agile Coast Guard RHIB interceptor (catches CSB 8002)
const MAX_REVERSE_MPS: float = 5.2   # ~18.7 km/h astern
const COXSWAIN_CRUISE_MPS: float = 16.5
const COXSWAIN_PURSUIT_MAX_MPS: float = 18.0
const DRAFT_M: float = 0.7
const HALF_BEAM_M: float = 1.4
const OVERBOARD_SIDE_OFFSET: float = HALF_BEAM_M + 2.8
const PARAM_RT_INTENSITY: StringName = &"u_intensity"
const PARAM_RT_SCROLL: StringName = &"u_scroll"
const PARAM_RT_DAY_FACTOR: StringName = &"u_day_factor"
const PARAM_RT_SUN_COLOR: StringName = &"u_sun_color"
const PARAM_RT_STORM_FACTOR: StringName = &"u_storm_factor"
const SAT_ISLAND_ELLIPSES: Array[Vector4] = [
	Vector4(-720.0, -1650.0,  92.0 * 1.07,  62.0 * 1.07),
	Vector4(1320.0,   340.0,  78.0 * 1.07,  50.0 * 1.07),
	Vector4(-1350.0, -280.0,  86.0 * 1.07,  56.0 * 1.07),
	Vector4(2850.0, -2450.0, 185.0 * 0.98, 135.0 * 0.98),
	Vector4(-2950.0, 1450.0, 115.0 * 0.98,  82.0 * 0.98),
	Vector4(3250.0,  2150.0,  98.0 * 0.98,  72.0 * 0.98),
]

const HELM_SEAT_LOCAL := Vector3(0.0, 0.34, 0.28)
const COMMANDER_SEAT_LOCAL := Vector3(0.0, 0.36, 1.38)
const HELM_CAM_LOCAL := Vector3(0.0, 1.66, 0.24)
const COMMANDER_CAM_LOCAL := Vector3(0.0, 1.72, 1.36)

const DK1_BLOCK_A_CENTER := Vector2(1555.0, 1315.0)
const DK1_BLOCK_B_CENTER := Vector2(1555.0, 1285.0)
const DK1_WEST_LANDING := Vector3(1540.4, 3.35, 1317.5)
const OIL_RIG_CENTER := Vector2(220.0, 2620.0)
const FSO_CENTER := Vector2(550.0, 2710.0)
const FSO_SPM_CENTER := Vector2(475.0, 2690.0)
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
const SHIP_COLLISION_ID: String = "csb_rhib"
const MAINLAND_PORT_BERTH_XZ := Vector2(-56.0, -28.0)
const MAINLAND_EXPRESS_BERTH_XZ := Vector2(-22.0, -28.0)
const MAINLAND_EXPRESS_APPROACH_XZ := Vector2(-22.0, -24.0)
const MAINLAND_WEST_BERTH_XZ := Vector2(-104.0, -28.0)

const COXSWAIN_APPEARANCE: Dictionary = {
	"face_style": "male_tanned",
	"skin_tone": "tanned",
	"uniform_style": "coast_guard",
	"gear": "none",
	"shirt": Color(0.14, 0.34, 0.64),
	"trousers": Color(0.08, 0.14, 0.28),
	"shoes": Color(0.10, 0.10, 0.12),
	"hair": Color(0.08, 0.08, 0.08),
	"accent": Color(0.92, 0.76, 0.22),
	"short_sleeves": true,
	"shorts": false,
	"hat": "field_cap",
	"hat_color": Color(0.10, 0.24, 0.48),
}

const CHAUFFEUR_DESTINATIONS: Array[Dictionary] = [
	{"id": "carrier",       "short": "Tàu CSB",     "name": "Về Tàu Mẹ",         "icon": "csb",        "pos_xz": Vector2(247.5, 49.8),     "dynamic_carrier": true},
	{"id": "beach",         "short": "Bãi Cát",     "name": "Bãi Cát Trường Sa", "icon": "island",     "pos_xz": Vector2(138.6, -66.8),    "dynamic_carrier": false},
	{"id": "naval_port",    "short": "Quân Cảng",   "name": "Quân Cảng",         "icon": "anchor",     "pos_xz": Vector2(106.0, -15.5),    "dynamic_carrier": false},
	{"id": "mainland_port", "short": "Cảng Khách",  "name": "Cảng Khách",        "icon": "port",       "pos_xz": Vector2(-56.0, -28.0),    "dynamic_carrier": false},
	{"id": "fishing_lock",  "short": "Âu Tàu",      "name": "Âu Tàu",            "icon": "fish",       "pos_xz": Vector2(-215.0, -75.0),   "dynamic_carrier": false},
	{"id": "song_tu_tay",   "short": "Song Tử Tây", "name": "Đảo Song Tử Tây",   "icon": "lighthouse", "pos_xz": Vector2(-712.2, -1584.0), "dynamic_carrier": false},
	{"id": "sinh_ton",      "short": "Sinh Tồn",    "name": "Đảo Sinh Tồn",      "icon": "flag",       "pos_xz": Vector2(1327.8, 397.0),   "dynamic_carrier": false},
	{"id": "dk1",           "short": "DK1/15",      "name": "Nhà Giàn DK1/15",        "icon": "dk1",        "pos_xz": Vector2(1535.8, 1316.0),  "dynamic_carrier": false},
	{"id": "oil_rig",       "short": "Đại Hùng-TS", "name": "Giàn Khoan Đại Hùng-TS", "icon": "fuel",       "pos_xz": Vector2(196.0, 2620.0),   "dynamic_carrier": false},
]

# Cached shared procedural meshes & materials (zero redundant GPU uploads, 0 leaks)
static var _cached_hull_mesh: ArrayMesh = null
static var _cached_hull_mat: StandardMaterial3D = null
static var _cached_outboard_mesh: ArrayMesh = null
static var _cached_outboard_mat: StandardMaterial3D = null
static var _cached_marking_meshes: Dictionary = {}
static var _cached_marking_mats: Dictionary = {}
static var _cached_beacon_mesh: ArrayMesh = null
static var _cached_sar_victims_mesh: ArrayMesh = null
static var _cached_sar_victims_mat: StandardMaterial3D = null

# Flexible Carrier Configuration (supports both CSB 8002 "CSB 8002-01" & CSB 8005 "CSB 8005-01")
var carrier_vessel: Node3D = null
var rhib_callsign: String = "CSB 8002-01"
var carrier_callsign: String = "CSB 8002"
var ship_collision_id: String = "csb_rhib"
var stowed_local_pos: Vector3 = STOWED_LOCAL_POS
var outboard_local_pos: Vector3 = OUTBOARD_LOCAL_POS
var pickup_local_pos: Vector3 = CARRIER_PICKUP_LOCAL

# Carrier & Lifecycle State
var _carrier: Node3D = null
var _rhib_state: int = RhibState.STOWED_ON_DAVIT
var _drive_mode: int = DriveMode.PARKED_WATER
var _davit_timer: float = 0.0
var _idle_phys_accum: float = 0.0
var _hoist_start_local_pos: Vector3 = Vector3.ZERO
var _hoist_start_local_yaw: float = 0.0
var _hoist_davit_retracted: bool = false

# Autonomous Maritime SAR Pickup Sortie State (Wave 2 contract)
var _sar_stage: int = SarSortieStage.SAR_NONE
var _sar_target_xz: Vector2 = Vector2.ZERO
var _sar_on_picked_up: Callable = Callable()
var _sar_on_recovered_to_ship: Callable = Callable()
var _sar_boarding_timer: float = 0.0
var _sar_hoist_wait_timer: float = 0.0
var _sar_stall_timer: float = 0.0
var _sar_low_spd_timer: float = 0.0
var _sar_progress_ref_xz: Vector2 = Vector2.ZERO
var _sar_victims_onboard: bool = false
var _sar_victim_root: Node3D = null
var _mark_mi: MeshInstance3D = null
var _chauffeur_destinations_cache: Array[Dictionary] = []

# Control & Navigation State
var _is_controlling: bool = false
var _player_ref: Node3D = null
var _prev_camera: Camera3D = null
var _camera_mode: int = 0  # 0 = 3rd-person orbit chase, 1 = 1st-person helm/command seat
var _beacon_enabled: bool = true

var _gps_autopilot: bool = false
var _rth_autopilot: bool = false
var _rth_station_keeping: bool = false
var _nav_route: Array[Vector2] = []
var _nav_wp_idx: int = 0
var _nav_dest_idx: int = -1
var _nav_dest_name: String = ""
var _nav_target_xz: Vector2 = Vector2.ZERO
var _carrier_replan_timer: float = 0.0
var _carrier_bypass_end_z: float = 0.0
var _mainland_recheck_timer: float = 0.0
var _active_route_cache: PackedVector2Array = PackedVector2Array()
var _stuck_timer: float = 0.0
var _stuck_ref_xz: Vector2 = Vector2.ZERO
var _stuck_reverse_timer: float = 0.0
var _stuck_reverse_steer: float = 0.0
var _launch_port_drift_xz: Vector2 = Vector2.ZERO

# Marine 3-DOF Planing Hydrodynamics, Wave Crest Hop & 4-Point Buoyancy
var _hydro: ShipHydrodynamics3DOF = null
var _has_ocean_orb_slope: bool = false
var _has_ocean_wave_forces: bool = false
var _has_ocean_calm: bool = false
var _has_seabed_depth: bool = false
var _has_ukc: bool = false
var _last_exit_was_overboard: bool = false
var _telemetry_dict: Dictionary = {}
var _active_throttle: float = 0.0
var _yaw: float = PI
var _speed_mps: float = 0.0
var _steer_angle: float = 0.0
var _pitch_rad: float = 0.0
var _roll_rad: float = 0.0
var _heave_vel: float = 0.0
var _pitch_vel: float = 0.0
var _roll_vel: float = 0.0
var _head_sea_chop: float = 0.0
var _bow_slam_factor: float = 0.0
var _bow_encounter: float = 0.0
var _airborne_height: float = 0.0
var _was_airborne: bool = false
var _slam_burst_timer: float = 0.0
var _roostertail_intensity: float = 0.0
var _roostertail_scroll: float = 0.0
var _anim_t: float = 0.0

# Input & Camera Orbit State
var _touch_move: Vector2 = Vector2.ZERO
var _touch_steer: float = 0.0
var _touch_gas_pedal: float = 0.0
var _touch_brake_pedal: float = 0.0
var _orbit_yaw: float = 0.0
var _orbit_pitch: float = -0.20
var _helm_look_yaw: float = 0.0
var _helm_look_pitch: float = -0.04
var _cam_idle_timer: float = 0.0
var _cam_follow_yaw: float = PI
var _rmb_looking: bool = false

# Scene Nodes & Visual References
var _game_state: Node = null
var _ocean_physics: Node = null
var _interior_mgr: Node = null
var _cached_psv: Node3D = null
var _psv_lookup_t: float = 0.0
var _hull_root: Node3D = null
var _hull_collider: CollisionShape3D = null
var _outboards_mm: MultiMeshInstance3D = null
var _beacon_mi: MeshInstance3D = null
var _beacon_mat: StandardMaterial3D = null
var _curved_wake: CurvedWakeTrail = null
var _bow_wave_vfx: ShipBowWaveVFX = null
var _roostertail_mi: MeshInstance3D = null
var _roostertail_mesh: ArrayMesh = null
var _roostertail_shader: Shader = null
var _roostertail_mat: ShaderMaterial = null

var _npc_coxswain: Node3D = null
var _coxswain_rig: Dictionary = {}
var _seated_commander: Node3D = null
var _seated_commander_rig: Dictionary = {}

var _chase_pivot: Node3D = null
var _chase_cam: Camera3D = null
var _helm_cam: Camera3D = null

var _action_buttons: Array[Dictionary] = [
	{"id": "cam", "label": "Góc nhìn"},
	{"id": "gps_auto", "label": "Chạy GPS"},
	{"id": "return_mothership", "label": "Về Tàu Mẹ", "icon": "anchor"},
	{"id": "hoist", "label": "Cẩu Lên Tàu"},
	{"id": "beacon", "label": "Đèn"},
]
var _chauffeur_action_buttons: Array[Dictionary] = [
	{"id": "cam", "label": "Góc nhìn"},
	{"id": "gps_auto", "label": "Chạy GPS"},
	{"id": "hoist", "label": "Cẩu Lên Tàu"},
	{"id": "beacon", "label": "Đèn"},
]


func _ready() -> void:
	_game_state = get_node_or_null("/root/GameState")
	_ocean_physics = get_node_or_null("/root/OceanPhysics")
	_interior_mgr = get_node_or_null("/root/InteriorManager")
	_rebuild_chauffeur_destinations_cache()
	_has_ocean_orb_slope = (_ocean_physics != null and _ocean_physics.has_method("sample_wave_orbital_and_slope"))
	_has_ocean_wave_forces = (_ocean_physics != null and _ocean_physics.has_method("sample_vessel_wave_forces_4pt"))
	_has_ocean_calm = (_ocean_physics != null and _ocean_physics.has_method("get_ocean_calm_factor"))
	_has_seabed_depth = (_ocean_physics != null and _ocean_physics.has_method("sample_seabed_depth"))
	_has_ukc = (_ocean_physics != null and _ocean_physics.has_method("sample_under_keel_clearance"))
	rotation_order = EULER_ORDER_YXZ
	add_to_group("interactable_vehicles")

	_hydro = ShipHydrodynamics3DOF.new()
	_hydro.configure({
		"displacement_tons": 2.2,
		"length_m": 7.6,
		"beam_m": 2.75,
		"rudder_arm_m": 3.5,
		"max_fwd_mps": MAX_FORWARD_MPS,
		"max_rev_mps": MAX_REVERSE_MPS,
		"max_rudder_rad": deg_to_rad(38.0),
		"rudder_slew_rps": deg_to_rad(125.0),
		"thrust_accel": 9.0,
		"drag_quad": 0.0249,
		"sway_drag_lin": 0.98,
		"sway_drag_quad": 0.68,
		"yaw_inertia_k": 0.78,
		"yaw_damp_lin": 1.05,
		"yaw_damp_quad": 2.40,
		"rudder_lift_k": 0.072,
		"prop_wash_k": 72.0,
		"heel_rudder_k": 0.015,
		"heel_centripetal_k": 0.023,
		"is_planing_hull": true,
	})

	_build_rhib_visuals()
	_build_occupant_avatars()
	_build_cameras()

	if _game_state != null and _game_state.has_signal("outfit_changed"):
		if not _game_state.is_connected("outfit_changed", _on_commander_outfit_changed):
			_game_state.connect("outfit_changed", _on_commander_outfit_changed)

	_sync_collider_and_visual_modes()
	_sync_occupant_rigs()
	if _carrier != null and is_instance_valid(_carrier):
		_snap_to_carrier_stowed()


func _exit_tree() -> void:
	if _rmb_looking:
		_rmb_looking = false
		if _game_state != null and _game_state.has_method("release_mouse_capture"):
			_game_state.call("release_mouse_capture")
	if _game_state != null and _game_state.has_signal("outfit_changed"):
		if _game_state.is_connected("outfit_changed", _on_commander_outfit_changed):
			_game_state.disconnect("outfit_changed", _on_commander_outfit_changed)
	if _bow_wave_vfx != null and is_instance_valid(_bow_wave_vfx):
		_bow_wave_vfx.reset_vfx()
	if _curved_wake != null and is_instance_valid(_curved_wake):
		_curved_wake.clear_trail()
	if _roostertail_mi != null and is_instance_valid(_roostertail_mi):
		_roostertail_mi.visible = false
		_roostertail_mi.mesh = null
		_roostertail_mi.material_override = null
	if _roostertail_mesh != null:
		_roostertail_mesh.clear_surfaces()
	_sar_stage = SarSortieStage.SAR_NONE
	_sar_on_picked_up = Callable()
	_sar_on_recovered_to_ship = Callable()
	_sar_stall_timer = 0.0
	_sar_low_spd_timer = 0.0
	_sar_victims_onboard = false
	_sar_victim_root = null
	_mark_mi = null
	_chauffeur_destinations_cache.clear()
	_hydro = null
	_carrier = null
	carrier_vessel = null
	_player_ref = null
	_prev_camera = null
	_game_state = null
	_ocean_physics = null
	_interior_mgr = null
	_cached_psv = null
	_hull_root = null
	_hull_collider = null
	_outboards_mm = null
	_beacon_mi = null
	_beacon_mat = null
	_curved_wake = null
	_bow_wave_vfx = null
	_roostertail_mi = null
	_roostertail_mesh = null
	_roostertail_shader = null
	_telemetry_dict.clear()
	_roostertail_mat = null
	_npc_coxswain = null
	_seated_commander = null
	_chase_pivot = null
	_chase_cam = null
	_helm_cam = null
	_coxswain_rig.clear()
	_seated_commander_rig.clear()
	_nav_route.clear()
	_rth_autopilot = false
	_active_route_cache.resize(0)


# ==============================================================================
# PROCEDURAL COAST GUARD RHIB VISUALS (~3 DC STOWED, 0 LIGHTS, cast_shadow=OFF)
# ==============================================================================
func _build_rhib_visuals() -> void:
	_hull_root = Node3D.new()
	_hull_root.name = "RHIBHullRoot"
	add_child(_hull_root)

	# Lightweight hull collider active ONLY when deployed & unoccupied
	var hull_body := StaticBody3D.new()
	hull_body.name = "RHIBHullCollider"
	hull_body.collision_layer = 1
	hull_body.collision_mask = 0
	hull_body.position = Vector3(0.0, 0.72, 0.0)
	var col := CollisionShape3D.new()
	var box := BoxShape3D.new()
	box.size = Vector3(2.8, 1.5, 7.6)
	col.shape = box
	col.disabled = true
	hull_body.add_child(col)
	_hull_root.add_child(hull_body)
	_hull_collider = col

	# DC 1: Batched Matte PBR Hull + U-Shaped Orange-Grey Sponsons + Console + Seats + A-Frame Mast
	var hull_mi := MeshInstance3D.new()
	hull_mi.name = "RHIBHullBatched"
	hull_mi.mesh = _get_or_build_hull_mesh()
	hull_mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	hull_mi.visibility_range_end = 420.0
	hull_mi.visibility_range_end_margin = 35.0
	hull_mi.visibility_range_fade_mode = GeometryInstance3D.VISIBILITY_RANGE_FADE_DISABLED
	_hull_root.add_child(hull_mi)

	# DC 2: 2-Instance MultiMeshInstance3D Twin Articulated Outboard Motors (pivoting with steering!)
	var mm := MultiMesh.new()
	mm.transform_format = MultiMesh.TRANSFORM_3D
	mm.mesh = _get_or_build_outboard_mesh()
	mm.instance_count = 2
	_outboards_mm = MultiMeshInstance3D.new()
	_outboards_mm.name = "RHIBOutboardsMM"
	_outboards_mm.multimesh = mm
	_outboards_mm.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	_outboards_mm.visibility_range_end = 360.0
	_hull_root.add_child(_outboards_mm)
	_update_outboard_transforms(0.0, 0.0)

	# DC 3: Combined Callsign Port/Starboard Hull Markings + Tinted Console Windshield (1 alpha texture atlas!)
	var mark_mi := MeshInstance3D.new()
	mark_mi.name = "RHIBMarkingsAndGlass"
	mark_mi.mesh = _get_or_build_marking_glass_mesh(rhib_callsign)
	mark_mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	mark_mi.visibility_range_end = 320.0
	_hull_root.add_child(mark_mi)
	_mark_mi = mark_mi

	# Seated Rescued Victims wearing Orange Life Vests (1-DC batched mesh, hidden unless SAR pickup active -> 0 DC idle!)
	_sar_victim_root = Node3D.new()
	_sar_victim_root.name = "RHIBSarVictims"
	_sar_victim_root.visible = false
	_hull_root.add_child(_sar_victim_root)
	var vic_mi := MeshInstance3D.new()
	vic_mi.name = "RHIBSarVictimsMesh"
	vic_mi.mesh = _get_or_build_sar_victims_mesh()
	vic_mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	vic_mi.visibility_range_end = 260.0
	_sar_victim_root.add_child(vic_mi)

	# Unshaded Flashing Patrol Beacon Mast Dome + Nav Light Dots (0 dynamic lights, hidden when stowed!)
	_beacon_mat = StandardMaterial3D.new()
	_beacon_mat.vertex_color_use_as_albedo = true
	_beacon_mat.albedo_color = Color(1.0, 1.0, 1.0)
	_beacon_mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	_beacon_mi = MeshInstance3D.new()
	_beacon_mi.name = "RHIBBeaconLight"
	_beacon_mi.mesh = _get_or_build_beacon_mesh()
	_beacon_mi.material_override = _beacon_mat
	_beacon_mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	_beacon_mi.visibility_range_end = 380.0
	_beacon_mi.visible = false
	_hull_root.add_child(_beacon_mi)

	# Persistent World-Space Curved Wake Trail (0 DC when STOWED/LOWERING/HOISTING/idle, 1 DC moving in water!)
	_curved_wake = CurvedWakeTrail.new()
	_curved_wake.name = "RHIBCurvedWake"
	_curved_wake.configure(1.15, 4.0, 1.25, 6.5)
	_curved_wake.set_visibility_range(440.0)
	add_child(_curved_wake)

	# Fast-Planing 3D Bow Wave Mustache + Hull Foam Collars + 2-Tier Spray (attached to pitched/rolled _hull_root, 0 DC stowed!)
	_bow_wave_vfx = ShipBowWaveVFXScript.new()
	_bow_wave_vfx.name = "RHIBBowWaveVFX"
	_bow_wave_vfx.configure(7.6, 1.40, -3.60, 0.08, false, 0.48)
	_bow_wave_vfx.set_visibility_range(340.0, 280.0)
	_hull_root.add_child(_bow_wave_vfx)

	# Compact High-Speed Roostertail Plume behind twin outboards (0 DC unless DEPLOYED_WATER & moving!)
	_build_roostertail_plume()


func _build_roostertail_plume() -> void:
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)

	# 5 longitudinal arch stations aft of twin outboards (z = 0..4.0m, scaled cleanly for 7.6m RHIB)
	var stations: Array[Vector4] = [
		# Vector4(z, y_bot, y_top, half_w)
		Vector4(0.00, -0.06, 0.24, 0.36),
		Vector4(0.95, -0.02, 0.64, 0.52),
		Vector4(1.95,  0.00, 0.72, 0.68),
		Vector4(2.95, -0.05, 0.44, 0.84),
		Vector4(4.00, -0.10, 0.06, 0.98),
	]
	var inv_last := 1.0 / float(stations.size() - 1)
	for i in range(stations.size() - 1):
		var a := stations[i]
		var b := stations[i + 1]
		var va := float(i) * inv_last
		var vb := float(i + 1) * inv_last

		# Ribbon 1: Arched horizontal spray canopy
		var ya_c := a.z * 0.62
		var yb_c := b.z * 0.62
		_st_uv_quad(
			st,
			Vector3(-a.w, ya_c, a.x), Vector2(0.0, va),
			Vector3( a.w, ya_c, a.x), Vector2(1.0, va),
			Vector3( b.w, yb_c, b.x), Vector2(1.0, vb),
			Vector3(-b.w, yb_c, b.x), Vector2(0.0, vb)
		)
		# Ribbon 2: Crossed starboard-rising spray crest sheet
		_st_uv_quad(
			st,
			Vector3(-a.w * 0.24, a.y, a.x), Vector2(0.08, va),
			Vector3( a.w * 0.42, a.z, a.x), Vector2(0.92, va),
			Vector3( b.w * 0.42, b.z, b.x), Vector2(0.92, vb),
			Vector3(-b.w * 0.24, b.y, b.x), Vector2(0.08, vb)
		)
		# Ribbon 3: Crossed port-rising spray crest sheet
		_st_uv_quad(
			st,
			Vector3( a.w * 0.24, a.y, a.x), Vector2(0.08, va),
			Vector3(-a.w * 0.42, a.z, a.x), Vector2(0.92, va),
			Vector3(-b.w * 0.42, b.z, b.x), Vector2(0.92, vb),
			Vector3( b.w * 0.24, b.y, b.x), Vector2(0.08, vb)
		)

	_roostertail_mesh = st.commit()
	_roostertail_shader = Shader.new()
	_roostertail_shader.code = """
shader_type spatial;
render_mode unshaded, cull_disabled, depth_draw_never, blend_mix;

uniform float u_intensity = 0.0;
uniform float u_scroll = 0.0;
uniform float u_day_factor : hint_range(0.0, 1.0) = 0.85;
uniform vec3 u_sun_color : source_color = vec3(1.0, 0.92, 0.78);
uniform float u_storm_factor : hint_range(0.0, 1.0) = 0.0;

float hash21(vec2 p) {
	p = fract(p * vec2(123.34, 456.21));
	p += dot(p, p + 45.32);
	return fract(p.x * p.y);
}

float vnoise(vec2 p) {
	vec2 i = floor(p);
	vec2 f = fract(p);
	f = f * f * (3.0 - 2.0 * f);
	float a = hash21(i);
	float b = hash21(i + vec2(1.0, 0.0));
	float c = hash21(i + vec2(0.0, 1.0));
	float d = hash21(i + vec2(1.0, 1.0));
	return mix(mix(a, b, f.x), mix(c, d, f.x), f.y);
}

void fragment() {
	float u = UV.x;
	float v = UV.y;
	float edge = abs(u - 0.5) * 2.0;

	vec2 p1 = vec2(u * 6.5, v * 4.5 - u_scroll * 4.4);
	vec2 p2 = vec2(u * 13.0 + 2.3, v * 8.5 - u_scroll * 6.6);
	float spray = vnoise(p1) * 0.58 + vnoise(p2) * 0.42;

	float head_fade = smoothstep(0.0, 0.10, v);
	float tail_fade = 1.0 - smoothstep(0.32, 1.0, v);
	float side_fade = 1.0 - smoothstep(0.38, 0.98, edge);
	float droplets = smoothstep(0.22 + v * 0.24, 0.78, spray + 0.18 * (1.0 - v));

	float df = clamp(u_day_factor, 0.0, 1.0);
	float sf = clamp(u_storm_factor, 0.0, 1.0);
	vec3 aqua_day = vec3(0.42, 0.68, 0.76) * mix(vec3(1.0), u_sun_color * 0.55 + vec3(0.45), 0.40);
	vec3 aqua_night = vec3(0.014, 0.036, 0.068);
	vec3 aqua = mix(aqua_night, aqua_day, df) * (1.0 - sf * 0.28);

	vec3 white_day = mix(vec3(0.78, 0.80, 0.79), u_sun_color * 0.88 + vec3(0.08, 0.08, 0.07), 0.56);
	vec3 white_night = vec3(0.036, 0.062, 0.112) + u_sun_color * 0.022;
	vec3 storm_tint = mix(vec3(1.0), vec3(0.76, 0.82, 0.88), sf * 0.48);
	vec3 white = mix(white_night, white_day, df) * storm_tint;

	float night_alpha_mul = mix(0.76, 1.0, df);
	ALBEDO = mix(aqua, white, clamp(droplets * 0.85 + (1.0 - v) * 0.30, 0.0, 1.0));
	ALPHA = clamp(droplets * head_fade * tail_fade * side_fade * u_intensity * night_alpha_mul * 0.86, 0.0, 0.86);
}
"""
	_roostertail_mat = ShaderMaterial.new()
	_roostertail_mat.shader = _roostertail_shader
	_roostertail_mat.render_priority = 2
	_roostertail_mat.set_shader_parameter(PARAM_RT_INTENSITY, 0.0)
	_roostertail_mat.set_shader_parameter(PARAM_RT_SCROLL, 0.0)
	_roostertail_mat.set_shader_parameter(PARAM_RT_DAY_FACTOR, 0.85)
	_roostertail_mat.set_shader_parameter(PARAM_RT_SUN_COLOR, Color(1.0, 0.92, 0.78))
	_roostertail_mat.set_shader_parameter(PARAM_RT_STORM_FACTOR, 0.0)

	_roostertail_mi = MeshInstance3D.new()
	_roostertail_mi.name = "RHIBRoostertailPlume"
	_roostertail_mi.mesh = _roostertail_mesh
	_roostertail_mi.material_override = _roostertail_mat
	_roostertail_mi.position = Vector3(0.0, 0.06, 3.98)
	_roostertail_mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	_roostertail_mi.visibility_range_end = 240.0
	_roostertail_mi.visible = false
	_hull_root.add_child(_roostertail_mi)


static func _get_or_build_hull_mesh() -> ArrayMesh:
	if _cached_hull_mesh != null:
		return _cached_hull_mesh

	if _cached_hull_mat == null:
		var mat := StandardMaterial3D.new()
		mat.vertex_color_use_as_albedo = true
		mat.albedo_color = Color.WHITE
		mat.roughness = 0.76
		mat.metallic = 0.08
		mat.metallic_specular = 0.20
		_cached_hull_mat = mat

	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)

	var c_white := Color(0.90, 0.92, 0.95)
	var c_hull_btm := Color(0.56, 0.15, 0.13)
	var c_deck := Color(0.54, 0.58, 0.62)
	var c_orange := Color(0.92, 0.36, 0.10)
	var c_orange_dk := Color(0.76, 0.26, 0.07)
	var c_tube_grey := Color(0.32, 0.36, 0.40)
	var c_rub := Color(0.18, 0.20, 0.23)
	var c_navy := Color(0.10, 0.22, 0.42)
	var c_steel := Color(0.68, 0.72, 0.76)
	var c_dash := Color(0.14, 0.18, 0.22)
	var c_screen := Color(0.14, 0.72, 0.84)

	# 1. Deep-V Fiberglass Hull Loft (Length 7.6m: z = -3.60..+3.55, Width 2.24m inside sponsons)
	var stations: Array[Array] = [
		# [z, half_w_top, half_w_chine, y_keel, y_chine, y_gunwale]
		[-3.60, 0.14, 0.08,  0.22, 0.34, 0.74],
		[-2.85, 0.66, 0.44, -0.06, 0.18, 0.68],
		[-1.65, 1.04, 0.82, -0.18, 0.12, 0.64],
		[ 0.25, 1.12, 0.92, -0.20, 0.10, 0.62],
		[ 2.15, 1.12, 0.92, -0.18, 0.12, 0.62],
		[ 3.55, 1.06, 0.88, -0.14, 0.14, 0.62],
	]
	for si in range(stations.size() - 1):
		var a: Array = stations[si]
		var b: Array = stations[si + 1]
		var za: float = float(a[0]); var zb: float = float(b[0])
		var wta: float = float(a[1]); var wtb: float = float(b[1])
		var wca: float = float(a[2]); var wcb: float = float(b[2])
		var yka: float = float(a[3]); var ykb: float = float(b[3])
		var yca: float = float(a[4]); var ycb: float = float(b[4])
		var yga: float = float(a[5]); var ygb: float = float(b[5])

		# Starboard (+X) & Port (-X) bottom V-hull + topside shear
		var ka := Vector3(0.0, yka, za)
		var kb := Vector3(0.0, ykb, zb)
		var ca_r := Vector3(wca, yca, za); var cb_r := Vector3(wcb, ycb, zb)
		var ga_r := Vector3(wta, yga, za); var gb_r := Vector3(wtb, ygb, zb)
		var ca_l := Vector3(-wca, yca, za); var cb_l := Vector3(-wcb, ycb, zb)
		var ga_l := Vector3(-wta, yga, za); var gb_l := Vector3(-wtb, ygb, zb)

		_st_quad(st, ka, kb, cb_r, ca_r, c_hull_btm)
		_st_quad(st, ca_l, cb_l, kb, ka, c_hull_btm)
		_st_quad(st, ca_r, cb_r, gb_r, ga_r, c_white)
		_st_quad(st, ga_l, gb_l, cb_l, ca_l, c_white)

	# Transom & flat non-slip deck floor (y = 0.30) + gunwale inner coaming
	_st_box(st, Vector3(0.0, 0.34, 3.48), Vector3(2.08, 0.64, 0.16), c_white)
	_st_box(st, Vector3(0.0, 0.24, 0.20), Vector3(1.94, 0.12, 6.40), c_deck)
	_st_box(st, Vector3(0.0, 0.44, -2.25), Vector3(1.56, 0.32, 1.38), c_white) # Bow locker platform
	_st_box(st, Vector3(0.0, 0.61, -2.25), Vector3(1.44, 0.05, 1.24), c_deck)

	# Coast Guard Diagonal Bow Racing Stripes on hull sides (Navy Blue + Orange-Red)
	for sx: float in [-1.0, 1.0]:
		_st_box(st, Vector3(sx * 0.90, 0.38, -2.18), Vector3(0.05, 0.26, 0.44), c_navy, Vector3(0.0, sx * 0.24, 0.0))
		_st_box(st, Vector3(sx * 0.96, 0.38, -1.78), Vector3(0.05, 0.26, 0.22), c_orange, Vector3(0.0, sx * 0.18, 0.0))

	# 2. U-Shaped Coast Guard Orange-Grey Inflatable Sponsons/Tubes (total beam = 2.80m!)
	var u_pts: Array[Vector3] = [
		Vector3(-1.11, 0.56,  3.78),
		Vector3(-1.11, 0.56,  2.10),
		Vector3(-1.11, 0.56,  0.15),
		Vector3(-1.11, 0.57, -1.55),
		Vector3(-0.96, 0.62, -2.55),
		Vector3(-0.56, 0.68, -3.28),
		Vector3( 0.00, 0.72, -3.66),
		Vector3( 0.56, 0.68, -3.28),
		Vector3( 0.96, 0.62, -2.55),
		Vector3( 1.11, 0.57, -1.55),
		Vector3( 1.11, 0.56,  0.15),
		Vector3( 1.11, 0.56,  2.10),
		Vector3( 1.11, 0.56,  3.78),
	]
	for i in range(u_pts.size() - 1):
		var p0 := u_pts[i]
		var p1 := u_pts[i + 1]
		var is_grey_band := (i == 0 or i == u_pts.size() - 2 or i == 5 or i == 6)
		var col_tube := c_tube_grey if is_grey_band else c_orange
		var rad := 0.25 if (i == 5 or i == 6) else 0.29
		_st_tube_seg(st, p0, p1, rad, col_tube, 8)
		# Dark heavy rubber rub-strake along outer beam flank
		var mid := (p0 + p1) * 0.5
		var side_s := -1.0 if mid.x < -0.05 else (1.0 if mid.x > 0.05 else 0.0)
		if absf(side_s) > 0.5:
			var r_off := Vector3(side_s * (rad + 0.01), 0.0, 0.0)
			_st_tube_seg(st, p0 + r_off, p1 + r_off, 0.055, c_rub, 6)

	# Conical stern sponson end-caps & top grey anti-slip boarding patches
	for sx: float in [-1.0, 1.0]:
		_st_cyl(st, Vector3(sx * 1.11, 0.56, 3.92), 0.12, 0.28, 0.30, c_rub, 8, Vector3(PI * 0.5, 0.0, 0.0))
		_st_box(st, Vector3(sx * 1.11, 0.84, 0.60), Vector3(0.24, 0.03, 1.95), c_tube_grey)
		_st_box(st, Vector3(sx * 1.11, 0.84, -1.15), Vector3(0.22, 0.03, 0.90), c_orange_dk)

	# 3. Center Steering Console + Dashboard + Wheel + Throttle + Grab Rail
	_st_box(st, Vector3(0.0, 0.78, -0.35), Vector3(0.92, 0.96, 0.86), c_white)
	_st_box(st, Vector3(0.0, 1.24, -0.44), Vector3(0.88, 0.16, 0.62), c_dash, Vector3(-0.22, 0.0, 0.0))
	_st_box(st, Vector3(-0.18, 1.28, -0.22), Vector3(0.32, 0.16, 0.04), c_screen, Vector3(-0.45, 0.0, 0.0))
	_st_box(st, Vector3( 0.22, 1.27, -0.22), Vector3(0.22, 0.14, 0.04), c_orange, Vector3(-0.45, 0.0, 0.0))
	# Windshield frame pillars around transparent polycarbonate screen
	_st_tube_seg(st, Vector3(-0.44, 1.24, -0.58), Vector3(-0.42, 1.72, -0.24), 0.026, c_steel, 6)
	_st_tube_seg(st, Vector3( 0.44, 1.24, -0.58), Vector3( 0.42, 1.72, -0.24), 0.026, c_steel, 6)
	_st_tube_seg(st, Vector3(-0.42, 1.72, -0.24), Vector3( 0.42, 1.72, -0.24), 0.026, c_steel, 6)
	# Helm steering wheel & twin throttle levers
	_st_cyl(st, Vector3(0.0, 1.12, 0.12), 0.18, 0.18, 0.04, c_rub, 10, Vector3(1.15, 0.0, 0.0))
	_st_cyl(st, Vector3(0.28, 1.18, 0.02), 0.018, 0.018, 0.22, c_steel, 6, Vector3(-0.35, 0.0, 0.0))
	_st_box(st, Vector3(0.28, 1.28, -0.02), Vector3(0.09, 0.04, 0.04), c_orange)

	# 4. Coxswain Bolster Seat & Aft Commander Command Bench Seat
	_st_box(st, Vector3(0.0, 0.56, 0.44), Vector3(0.86, 0.48, 0.42), c_white)
	_st_box(st, Vector3(0.0, 0.84, 0.48), Vector3(0.84, 0.12, 0.36), c_navy)
	_st_box(st, Vector3(0.0, 0.54, 1.48), Vector3(1.24, 0.46, 0.56), c_white)
	_st_box(st, Vector3(0.0, 0.80, 1.46), Vector3(1.20, 0.10, 0.52), c_navy)
	_st_box(st, Vector3(0.0, 1.06, 1.72), Vector3(1.20, 0.46, 0.12), c_navy)
	# Twin rescue lifebuoys clipped to bow locker / aft coaming
	_st_cyl(st, Vector3(0.0, 0.66, -1.52), 0.26, 0.26, 0.09, c_orange, 10, Vector3(PI * 0.5, 0.0, 0.0))

	# 5. Aft Coast Guard Tubular A-Frame Radar / Strobe Mast (z = 2.58, top Y = 2.38m)
	_st_tube_seg(st, Vector3(-0.96, 0.66, 2.52), Vector3(-0.62, 2.34, 2.66), 0.052, c_white, 6)
	_st_tube_seg(st, Vector3( 0.96, 0.66, 2.52), Vector3( 0.62, 2.34, 2.66), 0.052, c_white, 6)
	_st_tube_seg(st, Vector3(-0.92, 0.66, 2.98), Vector3(-0.64, 2.26, 2.68), 0.036, c_white, 6)
	_st_tube_seg(st, Vector3( 0.92, 0.66, 2.98), Vector3( 0.64, 2.26, 2.68), 0.036, c_white, 6)
	_st_tube_seg(st, Vector3(-0.68, 2.34, 2.66), Vector3( 0.68, 2.34, 2.66), 0.056, c_orange, 6)
	_st_box(st, Vector3(0.0, 2.38, 2.66), Vector3(0.32, 0.08, 0.26), c_white)
	# Twin thin VHF whip antennas atop A-frame
	_st_tube_seg(st, Vector3(-0.56, 2.36, 2.66), Vector3(-0.62, 3.15, 2.74), 0.012, c_steel, 4)
	_st_tube_seg(st, Vector3( 0.56, 2.36, 2.66), Vector3( 0.62, 3.15, 2.74), 0.012, c_steel, 4)

	var mesh: ArrayMesh = st.commit()
	mesh.surface_set_material(0, _cached_hull_mat)
	_cached_hull_mesh = mesh
	return mesh


static func _get_or_build_outboard_mesh() -> ArrayMesh:
	if _cached_outboard_mesh != null:
		return _cached_outboard_mesh

	if _cached_outboard_mat == null:
		var mat := StandardMaterial3D.new()
		mat.vertex_color_use_as_albedo = true
		mat.albedo_color = Color.WHITE
		mat.roughness = 0.72
		mat.metallic = 0.22
		mat.metallic_specular = 0.22
		_cached_outboard_mat = mat

	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)

	var c_dark := Color(0.16, 0.18, 0.21)
	var c_steel := Color(0.68, 0.72, 0.76)
	var c_orange := Color(0.92, 0.36, 0.10)

	# Transom clamp bracket
	_st_box(st, Vector3(0.0, 0.08, -0.04), Vector3(0.18, 0.28, 0.16), c_steel)
	# Sculpted 150HP Coast Guard outboard cowling + orange trim band
	_st_box(st, Vector3(0.0, 0.28, 0.18), Vector3(0.34, 0.46, 0.56), c_dark)
	_st_box(st, Vector3(0.0, 0.34, 0.20), Vector3(0.36, 0.08, 0.48), c_orange)
	# Mid-leg shaft + anti-cavitation plate + torpedo lower gearcase + skeg
	_st_box(st, Vector3(0.0, -0.22, 0.12), Vector3(0.14, 0.58, 0.24), c_dark)
	_st_box(st, Vector3(0.0, -0.48, 0.15), Vector3(0.30, 0.04, 0.38), c_dark)
	_st_cyl(st, Vector3(0.0, -0.64, 0.14), 0.068, 0.060, 0.42, c_dark, 8, Vector3(PI * 0.5, 0.0, 0.0))
	_st_box(st, Vector3(0.0, -0.78, 0.16), Vector3(0.03, 0.20, 0.22), c_dark)
	# 3-blade stainless propeller
	_st_cyl(st, Vector3(0.0, -0.64, 0.36), 0.040, 0.048, 0.12, c_steel, 6, Vector3(PI * 0.5, 0.0, 0.0))
	for bi in range(3):
		var ang := (float(bi) / 3.0) * TAU
		var bx := sin(ang) * 0.11
		var by := -0.64 + cos(ang) * 0.11
		_st_box(st, Vector3(bx, by, 0.38), Vector3(0.075, 0.16, 0.02), c_steel, Vector3(0.0, 0.38, ang))

	var mesh: ArrayMesh = st.commit()
	mesh.surface_set_material(0, _cached_outboard_mat)
	_cached_outboard_mesh = mesh
	return mesh


static func clear_caches() -> void:
	_cached_hull_mesh = null
	_cached_hull_mat = null
	_cached_outboard_mesh = null
	_cached_outboard_mat = null
	_cached_marking_meshes.clear()
	_cached_marking_mats.clear()
	_cached_beacon_mesh = null
	_cached_sar_victims_mesh = null
	_cached_sar_victims_mat = null


static func _get_or_build_sar_victims_mesh() -> ArrayMesh:
	if _cached_sar_victims_mesh != null:
		return _cached_sar_victims_mesh
	if _cached_sar_victims_mat == null:
		var mat := StandardMaterial3D.new()
		mat.vertex_color_use_as_albedo = true
		mat.albedo_color = Color.WHITE
		mat.roughness = 0.78
		_cached_sar_victims_mat = mat

	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var c_vest := Color(0.98, 0.44, 0.06)
	var c_reflect := Color(0.94, 0.96, 0.86)
	var c_skin := Color(0.78, 0.58, 0.44)
	var c_hair := Color(0.10, 0.10, 0.11)
	var c_shirt := Color(0.18, 0.30, 0.44)
	var c_pants := Color(0.14, 0.18, 0.24)
	# 2 rescued sailors/fishermen seated side-by-side on the midship bench (X = -0.34 & +0.34, Z = 1.44)
	for sx: float in [-0.34, 0.34]:
		# Seated legs & thighs resting on bench Y=0.84
		_st_box(st, Vector3(sx, 0.88, 1.24), Vector3(0.32, 0.16, 0.42), c_pants)
		_st_box(st, Vector3(sx, 0.60, 1.06), Vector3(0.28, 0.42, 0.16), c_pants)
		# Torso + bright international orange inflatable SAR life jacket + reflective shoulder stripes
		_st_box(st, Vector3(sx, 1.18, 1.44), Vector3(0.34, 0.46, 0.24), c_shirt)
		_st_box(st, Vector3(sx, 1.19, 1.44), Vector3(0.39, 0.40, 0.30), c_vest)
		_st_box(st, Vector3(sx, 1.38, 1.42), Vector3(0.38, 0.06, 0.26), c_reflect)
		# Arms resting forward holding knees/sponson
		_st_box(st, Vector3(sx - 0.21, 1.08, 1.30), Vector3(0.10, 0.12, 0.32), c_skin)
		_st_box(st, Vector3(sx + 0.21, 1.08, 1.30), Vector3(0.10, 0.12, 0.32), c_skin)
		# Head + dark wet hair
		_st_box(st, Vector3(sx, 1.54, 1.43), Vector3(0.20, 0.22, 0.20), c_skin)
		_st_box(st, Vector3(sx, 1.63, 1.44), Vector3(0.21, 0.08, 0.21), c_hair)

	var mesh: ArrayMesh = st.commit()
	mesh.surface_set_material(0, _cached_sar_victims_mat)
	_cached_sar_victims_mesh = mesh
	return mesh


static func _get_or_build_marking_glass_mesh(callsign: String = "CSB 8002-01") -> ArrayMesh:
	var key := callsign.strip_edges().to_upper()
	if key.is_empty():
		key = "CSB 8002-01"
	if _cached_marking_meshes.has(key):
		return _cached_marking_meshes[key] as ArrayMesh

	var mat: StandardMaterial3D = _cached_marking_mats.get(key) as StandardMaterial3D
	if mat == null:
		var tex := _generate_marking_and_glass_atlas(key)
		mat = StandardMaterial3D.new()
		mat.albedo_texture = tex
		mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
		mat.roughness = 0.42
		mat.metallic_specular = 0.24
		mat.cull_mode = BaseMaterial3D.CULL_DISABLED
		_cached_marking_mats[key] = mat

	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)

	# 1. Port & Starboard Callsign Hull Markings mapped to top half of atlas (UV v in [0.02, 0.48])
	# Starboard (+X = 1.425, outward normal +X, viewer left = +Z stern -> right = -Z bow)
	_st_uv_quad(
		st,
		Vector3(1.425, 0.72,  0.85), Vector2(0.0, 0.02),
		Vector3(1.425, 0.72, -1.25), Vector2(1.0, 0.02),
		Vector3(1.425, 0.40, -1.25), Vector2(1.0, 0.48),
		Vector3(1.425, 0.40,  0.85), Vector2(0.0, 0.48)
	)
	# Port (-X = -1.425, outward normal -X, viewer left = -Z bow -> right = +Z stern)
	_st_uv_quad(
		st,
		Vector3(-1.425, 0.72, -1.25), Vector2(0.0, 0.02),
		Vector3(-1.425, 0.72,  0.85), Vector2(1.0, 0.02),
		Vector3(-1.425, 0.40,  0.85), Vector2(1.0, 0.48),
		Vector3(-1.425, 0.40, -1.25), Vector2(0.0, 0.48)
	)

	# 2. Tinted Polycarbonate Center Console Windshield mapped to bottom half of atlas (UV v in [0.54, 0.96])
	_st_uv_quad(
		st,
		Vector3(-0.42, 1.71, -0.24), Vector2(0.04, 0.54),
		Vector3( 0.42, 1.71, -0.24), Vector2(0.96, 0.54),
		Vector3( 0.44, 1.25, -0.58), Vector2(0.96, 0.96),
		Vector3(-0.44, 1.25, -0.58), Vector2(0.04, 0.96)
	)

	var mesh: ArrayMesh = st.commit()
	mesh.surface_set_material(0, mat)
	_cached_marking_meshes[key] = mesh
	return mesh


static func _generate_marking_and_glass_atlas(label_str: String = "CSB 8002-01") -> ImageTexture:
	var w := 256
	var h := 128
	var img := Image.create(w, h, false, Image.FORMAT_RGBA8)
	img.fill(Color(0.0, 0.0, 0.0, 0.0))

	# Top half (y in 8..56): Coast Guard crisp stencil banner + callsign
	var bg_col := Color(0.94, 0.96, 0.98, 0.92)
	var border_col := Color(0.08, 0.22, 0.46, 0.96)
	var text_col := Color(0.06, 0.16, 0.36, 1.0)
	for y in range(8, 56):
		for x in range(6, 250):
			var is_border := (y <= 11 or y >= 52 or x <= 9 or x >= 246)
			img.set_pixel(x, y, border_col if is_border else bg_col)

	var glyphs: Dictionary = {
		"C": ["01110", "10001", "10000", "10000", "10000", "10001", "01110"],
		"S": ["01111", "10000", "10000", "01110", "00001", "00001", "11110"],
		"B": ["11110", "10001", "10001", "11110", "10001", "10001", "11110"],
		"8": ["01110", "10001", "10001", "01110", "10001", "10001", "01110"],
		"0": ["01110", "10011", "10101", "10101", "11001", "10001", "01110"],
		"2": ["01110", "10001", "00001", "00110", "01000", "10000", "11111"],
		"5": ["11111", "10000", "11110", "00001", "00001", "10001", "01110"],
		"-": ["00000", "00000", "00000", "11111", "00000", "00000", "00000"],
		"1": ["00100", "01100", "00100", "00100", "00100", "00100", "01110"],
		" ": ["000",   "000",   "000",   "000",   "000",   "000",   "000"],
	}
	var cursor_x := 20
	var scale_px := 4
	var origin_y := 18
	for ci in range(label_str.length()):
		var ch := label_str.substr(ci, 1)
		var rows: Array = glyphs.get(ch, glyphs[" "])
		var gw := (rows[0] as String).length()
		for ry in range(rows.size()):
			var rstr: String = rows[ry]
			for rx in range(gw):
				if rstr.substr(rx, 1) == "1":
					for sy in range(scale_px):
						for sx in range(scale_px):
							var px := cursor_x + rx * scale_px + sx
							var py := origin_y + ry * scale_px + sy
							if px >= 0 and px < w and py >= 0 and py < h:
								img.set_pixel(px, py, text_col)
		cursor_x += (gw + 1) * scale_px - (4 if ch == " " else 2)

	# Bottom half (y in 66..126): Translucent blue-grey marine polycarbonate windshield
	for y in range(66, 126):
		var v := float(y - 66) / 60.0
		for x in range(0, w):
			var u := float(x) / float(w)
			var sheen := 0.14 * maxf(0.0, 1.0 - absf((u - 0.34) * 3.8 + (v - 0.45) * 1.4))
			var col := Color(0.14 + sheen, 0.34 + sheen * 1.1, 0.46 + sheen * 1.1, 0.48 + 0.12 * (1.0 - v))
			img.set_pixel(x, y, col)

	return ImageTexture.create_from_image(img)


static func _get_or_build_beacon_mesh() -> ArrayMesh:
	if _cached_beacon_mesh != null:
		return _cached_beacon_mesh
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	# Mast-top flashing Coast Guard blue strobe dome + port red / stbd green nav light dots
	_st_cyl(st, Vector3(0.0, 2.50, 2.66), 0.085, 0.095, 0.18, Color(0.24, 0.72, 1.0), 10)
	_st_box(st, Vector3(-0.68, 2.34, 2.58), Vector3(0.09, 0.09, 0.10), Color(1.0, 0.20, 0.16))
	_st_box(st, Vector3( 0.68, 2.34, 2.58), Vector3(0.09, 0.09, 0.10), Color(0.18, 1.0, 0.46))
	_cached_beacon_mesh = st.commit()
	return _cached_beacon_mesh


static func _st_quad(st: SurfaceTool, p0: Vector3, p1: Vector3, p2: Vector3, p3: Vector3, col: Color) -> void:
	var n := (p2 - p0).cross(p1 - p0).normalized()
	if n.length_squared() < 0.0001:
		n = Vector3.UP
	st.set_color(col); st.set_normal(n); st.add_vertex(p0)
	st.set_color(col); st.set_normal(n); st.add_vertex(p1)
	st.set_color(col); st.set_normal(n); st.add_vertex(p2)
	st.set_color(col); st.set_normal(n); st.add_vertex(p0)
	st.set_color(col); st.set_normal(n); st.add_vertex(p2)
	st.set_color(col); st.set_normal(n); st.add_vertex(p3)


static func _st_uv_quad(st: SurfaceTool, p0: Vector3, uv0: Vector2, p1: Vector3, uv1: Vector2, p2: Vector3, uv2: Vector2, p3: Vector3, uv3: Vector2) -> void:
	var n := (p2 - p0).cross(p1 - p0).normalized()
	if n.length_squared() < 0.0001:
		n = Vector3.UP
	st.set_normal(n); st.set_uv(uv0); st.add_vertex(p0)
	st.set_normal(n); st.set_uv(uv1); st.add_vertex(p1)
	st.set_normal(n); st.set_uv(uv2); st.add_vertex(p2)
	st.set_normal(n); st.set_uv(uv0); st.add_vertex(p0)
	st.set_normal(n); st.set_uv(uv2); st.add_vertex(p2)
	st.set_normal(n); st.set_uv(uv3); st.add_vertex(p3)


static func _st_box(st: SurfaceTool, center: Vector3, size: Vector3, col: Color, rot_euler: Vector3 = Vector3.ZERO) -> void:
	var hx := size.x * 0.5
	var hy := size.y * 0.5
	var hz := size.z * 0.5
	var b := Basis.from_euler(rot_euler)
	var v: Array[Vector3] = [
		center + b * Vector3(-hx, -hy,  hz),
		center + b * Vector3(-hx,  hy,  hz),
		center + b * Vector3( hx,  hy,  hz),
		center + b * Vector3( hx, -hy,  hz),
		center + b * Vector3(-hx, -hy, -hz),
		center + b * Vector3(-hx,  hy, -hz),
		center + b * Vector3( hx,  hy, -hz),
		center + b * Vector3( hx, -hy, -hz),
	]
	_st_quad(st, v[0], v[1], v[2], v[3], col)
	_st_quad(st, v[7], v[6], v[5], v[4], col)
	_st_quad(st, v[3], v[2], v[6], v[7], col)
	_st_quad(st, v[4], v[5], v[1], v[0], col)
	_st_quad(st, v[1], v[5], v[6], v[2], col)
	_st_quad(st, v[4], v[0], v[3], v[7], col)


static func _st_cyl(st: SurfaceTool, center: Vector3, r_top: float, r_bot: float, height: float, col: Color, segs: int = 8, rot_euler: Vector3 = Vector3.ZERO) -> void:
	var b := Basis.from_euler(rot_euler)
	var hy := height * 0.5
	var top_c := center + b * Vector3(0.0, hy, 0.0)
	var bot_c := center + b * Vector3(0.0, -hy, 0.0)
	for i in range(segs):
		var a0 := (float(i) / float(segs)) * TAU
		var a1 := (float(i + 1) / float(segs)) * TAU
		var t0 := center + b * Vector3(cos(a0) * r_top,  hy, sin(a0) * r_top)
		var t1 := center + b * Vector3(cos(a1) * r_top,  hy, sin(a1) * r_top)
		var b0 := center + b * Vector3(cos(a0) * r_bot, -hy, sin(a0) * r_bot)
		var b1 := center + b * Vector3(cos(a1) * r_bot, -hy, sin(a1) * r_bot)
		_st_quad(st, b0, t0, t1, b1, col)
		var nt := (t1 - top_c).cross(t0 - top_c).normalized()
		st.set_color(col); st.set_normal(nt); st.add_vertex(top_c)
		st.set_color(col); st.set_normal(nt); st.add_vertex(t0)
		st.set_color(col); st.set_normal(nt); st.add_vertex(t1)
		var nb := (b0 - bot_c).cross(b1 - bot_c).normalized()
		st.set_color(col); st.set_normal(nb); st.add_vertex(bot_c)
		st.set_color(col); st.set_normal(nb); st.add_vertex(b1)
		st.set_color(col); st.set_normal(nb); st.add_vertex(b0)


static func _st_tube_seg(st: SurfaceTool, p0: Vector3, p1: Vector3, radius: float, col: Color, segs: int = 8) -> void:
	var diff := p1 - p0
	var length := diff.length()
	if length < 0.001:
		return
	var axis := diff / length
	var up_ref := Vector3.UP if absf(axis.dot(Vector3.UP)) < 0.94 else Vector3.RIGHT
	var right := axis.cross(up_ref).normalized()
	var fwd := right.cross(axis).normalized()
	for i in range(segs):
		var a0 := (float(i) / float(segs)) * TAU
		var a1 := (float(i + 1) / float(segs)) * TAU
		var off0 := (right * cos(a0) + fwd * sin(a0)) * radius
		var off1 := (right * cos(a1) + fwd * sin(a1)) * radius
		_st_quad(st, p0 + off0, p1 + off0, p1 + off1, p0 + off1, col)


func _update_outboard_transforms(steer_norm: float, speed_norm: float) -> void:
	if _outboards_mm == null or _outboards_mm.multimesh == null:
		return
	# Newton's 3rd law: +steer (Starboard) -> +rotation.y swings aft lower unit & prop to Starboard (+X), pushing stern Port -> bow turns Starboard!
	var eng_yaw := steer_norm * 0.50
	var eng_trim := clampf(speed_norm, 0.0, 1.0) * 0.08
	var b := Basis.from_euler(Vector3(-eng_trim, eng_yaw, 0.0))
	_outboards_mm.multimesh.set_instance_transform(0, Transform3D(b, Vector3(-0.42, 0.48, 3.60)))
	_outboards_mm.multimesh.set_instance_transform(1, Transform3D(b, Vector3( 0.42, 0.48, 3.60)))


# ==============================================================================
# HUMANOID OCCUPANTS (NAVAL COXSWAIN + SEATED COMMANDER, cast_shadow = OFF)
# ==============================================================================
func _build_occupant_avatars() -> void:
	# 1. Naval Coast Guard Coxswain (visible ONLY in COXSWAIN_IDLE / COXSWAIN_DRIVING!)
	var cox_root := Node3D.new()
	cox_root.name = "NavalCoxswain"
	cox_root.position = HELM_SEAT_LOCAL
	cox_root.visible = false
	_hull_root.add_child(cox_root)
	_coxswain_rig = HumanoidRigHelper.build_character_rig(cox_root, false, "male_adult")
	if not _coxswain_rig.is_empty():
		HumanoidRigHelper.apply_appearance(_coxswain_rig, COXSWAIN_APPEARANCE)
		HumanoidRigHelper.apply_pose(_coxswain_rig, "steer_wheel", 0.0, 1.0, 1.0, 0.0, 0.0, 0.0, 0.0)
	_npc_coxswain = cox_root

	# 2. Seated Commander (synced live to GameState.current_outfit, cast_shadow = OFF!)
	var cmd_root := Node3D.new()
	cmd_root.name = "SeatedCommander"
	cmd_root.position = HELM_SEAT_LOCAL
	cmd_root.visible = false
	_hull_root.add_child(cmd_root)
	_seated_commander_rig = HumanoidRigHelper.build_character_rig(cmd_root, false, "male_adult")
	var outfit_i: int = int(_game_state.current_outfit) if _game_state != null else 0
	_sync_seated_commander_outfit(outfit_i)
	if not _seated_commander_rig.is_empty():
		HumanoidRigHelper.apply_pose(_seated_commander_rig, "steer_wheel", 0.0, 1.0, 1.0, 0.0, 0.0, 0.0, 0.0)
	_seated_commander = cmd_root


func _on_commander_outfit_changed(outfit_idx: int, _outfit_name: String) -> void:
	_sync_seated_commander_outfit(outfit_idx)


func _sync_seated_commander_outfit(outfit_idx: int) -> void:
	if _seated_commander_rig.is_empty():
		return
	var idx := clampi(outfit_idx, 0, PlayerCommander.OUTFIT_SPECS.size() - 1)
	HumanoidRigHelper.apply_appearance(_seated_commander_rig, PlayerCommander.OUTFIT_SPECS[idx])


func _sync_occupant_rigs() -> void:
	var sar_deployed := (_sar_stage != SarSortieStage.SAR_NONE and is_deployed())
	var in_coxswain := is_chauffeur_mode() and is_deployed()
	var in_player_drive := (_drive_mode == DriveMode.PLAYER_DRIVE) and is_deployed()
	if _npc_coxswain != null:
		_npc_coxswain.visible = in_coxswain or sar_deployed
	if _sar_victim_root != null:
		_sar_victim_root.visible = _sar_victims_onboard and (_rhib_state == RhibState.DEPLOYED_WATER or _rhib_state == RhibState.HOISTING)
	if _seated_commander != null:
		if in_player_drive:
			_seated_commander.position = HELM_SEAT_LOCAL
			_seated_commander.visible = (_camera_mode == 0)
		elif in_coxswain:
			_seated_commander.position = COMMANDER_SEAT_LOCAL
			_seated_commander.visible = (_camera_mode == 0)
		else:
			_seated_commander.visible = false
	if _helm_cam != null:
		_helm_cam.position = COMMANDER_CAM_LOCAL if in_coxswain else HELM_CAM_LOCAL


func _build_cameras() -> void:
	_chase_pivot = Node3D.new()
	_chase_pivot.name = "RHIBChasePivot"
	_chase_pivot.position = Vector3(0.0, 2.2, 0.0)
	add_child(_chase_pivot)

	_chase_cam = Camera3D.new()
	_chase_cam.name = "RHIBChaseCamera"
	_chase_cam.fov = 66.0
	_chase_cam.near = 0.2
	_chase_cam.far = 11000.0
	_chase_cam.position = Vector3(0.0, 3.0, 10.6)
	_chase_cam.rotation.x = -0.18
	_chase_cam.current = false
	_chase_pivot.add_child(_chase_cam)

	_helm_cam = Camera3D.new()
	_helm_cam.name = "RHIBHelmCamera"
	_helm_cam.fov = 74.0
	_helm_cam.near = 0.1
	_helm_cam.far = 11000.0
	_helm_cam.position = HELM_CAM_LOCAL
	_helm_cam.current = false
	_hull_root.add_child(_helm_cam)


# ==============================================================================
# CARRIER DAVIT LIFECYCLE API (STOWED -> LOWERING -> DEPLOYED -> HOISTING)
# ==============================================================================
func _get_davit_side_sign() -> float:
	return -1.0 if outboard_local_pos.x < 0.0 else 1.0


func _get_davit_side_label() -> String:
	return "mạn trái" if outboard_local_pos.x < 0.0 else "mạn phải"


func _get_davit_local_xz() -> Vector2:
	return Vector2(outboard_local_pos.x, outboard_local_pos.z)


func configure_carrier(
	p_carrier: Node3D,
	p_rhib_callsign: String = "CSB 8002-01",
	p_carrier_callsign: String = "CSB 8002",
	p_stowed_local: Vector3 = STOWED_LOCAL_POS,
	p_outboard_local: Vector3 = OUTBOARD_LOCAL_POS,
	p_pickup_local: Vector3 = CARRIER_PICKUP_LOCAL,
	p_collision_id: String = "csb_rhib"
) -> void:
	carrier_vessel = p_carrier
	_carrier = p_carrier
	rhib_callsign = p_rhib_callsign
	carrier_callsign = p_carrier_callsign
	stowed_local_pos = p_stowed_local
	outboard_local_pos = p_outboard_local
	pickup_local_pos = p_pickup_local
	ship_collision_id = p_collision_id
	_rebuild_chauffeur_destinations_cache()
	if _mark_mi != null and is_instance_valid(_mark_mi):
		_mark_mi.mesh = _get_or_build_marking_glass_mesh(rhib_callsign)
	if _rhib_state == RhibState.STOWED_ON_DAVIT and _carrier != null and is_instance_valid(_carrier):
		_snap_to_carrier_stowed()


func _rebuild_chauffeur_destinations_cache() -> void:
	_chauffeur_destinations_cache.clear()
	for i: int in range(CHAUFFEUR_DESTINATIONS.size()):
		var entry: Dictionary = CHAUFFEUR_DESTINATIONS[i].duplicate()
		if i == 0:
			entry["name"] = "Về Tàu %s" % carrier_callsign
		_chauffeur_destinations_cache.append(entry)


func bind_carrier(csb_node: Node3D) -> void:
	_carrier = csb_node
	carrier_vessel = csb_node
	if _rhib_state == RhibState.STOWED_ON_DAVIT and _carrier != null and is_instance_valid(_carrier):
		_snap_to_carrier_stowed()


func get_rhib_state() -> int:
	return _rhib_state


func is_deployed() -> bool:
	return _rhib_state == RhibState.DEPLOYED_WATER


func can_hoist_now() -> bool:
	if not is_deployed() or _carrier == null or not is_instance_valid(_carrier):
		return false
	var c_loc := _carrier.to_local(Vector3(global_position.x, _carrier.global_position.y, global_position.z))
	var side := _get_davit_side_sign()
	if c_loc.x * side < 3.5:
		return false
	var dav_xz := _get_davit_local_xz()
	var dist_to_davit := Vector2(c_loc.x - dav_xz.x, c_loc.z - dav_xz.y).length()
	if dist_to_davit > HOIST_MAX_DIST:
		return false
	var rhib_vel_xz := _hydro.world_vel_xz if _hydro != null else Vector2(-sin(_yaw) * _speed_mps, -cos(_yaw) * _speed_mps)
	var carrier_vel := _get_carrier_world_velocity()
	var rel_speed := Vector2(rhib_vel_xz.x - carrier_vel.x, rhib_vel_xz.y - carrier_vel.z).length()
	return rel_speed < HOIST_MAX_REL_SPEED


# ==============================================================================
# AUTONOMOUS MARITIME SAR PICKUP SORTIE (WAVE 2 CONTRACT)
# ==============================================================================
func start_sar_pickup_sortie(
	target_xz: Vector2,
	on_picked_up: Callable = Callable(),
	on_recovered_to_ship: Callable = Callable()
) -> bool:
	if _carrier == null or not is_instance_valid(_carrier):
		return false
	if _is_controlling:
		return false
	_sar_target_xz = target_xz
	_sar_on_picked_up = on_picked_up
	_sar_on_recovered_to_ship = on_recovered_to_ship
	_sar_victims_onboard = false
	_sar_boarding_timer = 0.0
	_sar_hoist_wait_timer = 0.0
	_sar_stall_timer = 0.0
	_sar_low_spd_timer = 0.0
	_sar_progress_ref_xz = Vector2(global_position.x, global_position.z)
	_gps_autopilot = false
	_rth_autopilot = false
	_rth_station_keeping = false
	_beacon_enabled = true
	if _rhib_state == RhibState.STOWED_ON_DAVIT:
		_sar_stage = SarSortieStage.SAR_LOWERING
		if not request_lower_from_davit():
			_sar_stage = SarSortieStage.SAR_NONE
			return false
		return true
	elif _rhib_state == RhibState.LOWERING:
		_sar_stage = SarSortieStage.SAR_LOWERING
		return true
	elif _rhib_state == RhibState.DEPLOYED_WATER:
		_begin_sar_transit_to_victim()
		return true
	return false


func abort_sar_pickup_sortie() -> void:
	_sar_stage = SarSortieStage.SAR_NONE
	_sar_on_picked_up = Callable()
	_sar_on_recovered_to_ship = Callable()
	_sar_boarding_timer = 0.0
	_sar_hoist_wait_timer = 0.0
	_sar_stall_timer = 0.0
	_sar_low_spd_timer = 0.0
	_sar_victims_onboard = false
	if _sar_victim_root != null:
		_sar_victim_root.visible = false
	_nav_route.clear()
	_nav_wp_idx = 0
	_nav_dest_idx = -1
	_nav_dest_name = ""
	if _rhib_state != RhibState.STOWED_ON_DAVIT and not _is_controlling:
		_rhib_state = RhibState.STOWED_ON_DAVIT
		_beacon_enabled = false
		_gps_autopilot = false
		_rth_autopilot = false
		_rth_station_keeping = false
		_set_drive_mode(DriveMode.PARKED_WATER)
		_hide_deployed_fx()
		if _carrier != null and is_instance_valid(_carrier):
			if _carrier.has_method("set_port_davit_deployed"):
				_carrier.call("set_port_davit_deployed", false)
			if _carrier.has_method("set_port_davit_cables_visible"):
				_carrier.call("set_port_davit_cables_visible", false)
			_snap_to_carrier_stowed()
		_sync_collider_and_visual_modes()
		davit_state_changed.emit(_rhib_state)
	_sync_occupant_rigs()


func is_sar_sortie_active() -> bool:
	return _sar_stage != SarSortieStage.SAR_NONE


func get_sar_stage_name() -> String:
	match _sar_stage:
		SarSortieStage.SAR_LOWERING:
			return "Đang hạ xuồng %s xuống biển" % rhib_callsign
		SarSortieStage.SAR_TO_VICTIM:
			return "Xuồng %s đang rẽ sóng tới vớt nạn nhân" % rhib_callsign
		SarSortieStage.SAR_BOARDING_WAIT:
			return "Đưa nạn nhân mặc áo phao lên băng ghế xuồng %s" % rhib_callsign
		SarSortieStage.SAR_TO_CARRIER:
			return "Xuồng %s đưa nạn nhân quay về tàu %s" % [rhib_callsign, carrier_callsign]
		SarSortieStage.SAR_HOISTING:
			return "Đang cẩu xuồng %s lên tàu %s" % [rhib_callsign, carrier_callsign]
	return ""


static func _segment_intersects_box_2d(a: Vector2, b: Vector2, half_x: float, half_z: float) -> bool:
	var d := b - a
	var tmin := 0.0
	var tmax := 1.0
	if absf(d.x) < 0.0001:
		if a.x < -half_x or a.x > half_x:
			return false
	else:
		var tx1 := (-half_x - a.x) / d.x
		var tx2 := (half_x - a.x) / d.x
		tmin = maxf(tmin, minf(tx1, tx2))
		tmax = minf(tmax, maxf(tx1, tx2))
	if absf(d.y) < 0.0001:
		if a.y < -half_z or a.y > half_z:
			return false
	else:
		var ty1 := (-half_z - a.y) / d.y
		var ty2 := (half_z - a.y) / d.y
		tmin = maxf(tmin, minf(ty1, ty2))
		tmax = minf(tmax, maxf(ty1, ty2))
	return tmax >= tmin and tmax >= 0.0 and tmin <= 1.0


func _plan_sar_route_avoiding_carrier(target_xz: Vector2) -> void:
	_plan_shallow_route(target_xz)
	if _carrier == null or not is_instance_valid(_carrier):
		return
	var cur_l3 := _carrier.to_local(Vector3(global_position.x, _carrier.global_position.y, global_position.z))
	var tgt_l3 := _carrier.to_local(Vector3(target_xz.x, _carrier.global_position.y, target_xz.y))
	var cur_l := Vector2(cur_l3.x, cur_l3.z)
	var tgt_l := Vector2(tgt_l3.x, tgt_l3.z)
	if not _segment_intersects_box_2d(cur_l, tgt_l, 10.0, 48.0):
		return
	var d_bow := absf(cur_l.y + 54.0) + absf(tgt_l.y + 54.0)
	var d_stern := absf(cur_l.y - 54.0) + absf(tgt_l.y - 54.0)
	var end_z: float = -54.0 if d_bow <= d_stern else 54.0
	var cur_side: float = _get_davit_side_sign() if absf(cur_l.x) < 1.0 else signf(cur_l.x)
	var tgt_side: float = signf(tgt_l.x) if absf(tgt_l.x) > 4.0 else -cur_side
	var wp1_w := _carrier.to_global(Vector3(cur_side * 18.0, 0.0, end_z))
	var bypass_wps: Array[Vector2] = [Vector2(wp1_w.x, wp1_w.z)]
	if tgt_l.x * cur_side < 8.0:
		var wp2_w := _carrier.to_global(Vector3(tgt_side * 18.0, 0.0, end_z))
		bypass_wps.append(Vector2(wp2_w.x, wp2_w.z))
	for i: int in range(bypass_wps.size() - 1, -1, -1):
		_nav_route.insert(0, bypass_wps[i])
	_nav_wp_idx = 0


func _unstick_sar_from_carrier(to_carrier: bool) -> void:
	var cur := Vector2(global_position.x, global_position.z)
	_sar_low_spd_timer = 0.0
	_sar_stall_timer = 0.0
	_sar_progress_ref_xz = cur
	_stuck_reverse_timer = 0.0
	_stuck_timer = 0.0
	if _carrier != null and is_instance_valid(_carrier):
		var c_loc := _carrier.to_local(Vector3(cur.x, _carrier.global_position.y, cur.y))
		var push_side: float = signf(c_loc.x) if absf(c_loc.x) > 0.5 else _get_davit_side_sign()
		if absf(c_loc.x) < 18.0 and absf(c_loc.z) < 58.0:
			var push_x: float = push_side * maxf(16.0, absf(c_loc.x) + 16.0)
			var push_w := _carrier.to_global(Vector3(push_x, 0.0, clampf(c_loc.z, -54.0, 54.0)))
			var safe_push := _resolve_obstacle_avoidance(cur, Vector2(push_w.x, push_w.z))
			global_position.x = safe_push.x
			global_position.z = safe_push.y
			_sar_progress_ref_xz = safe_push
			_speed_mps = 0.0
			if _hydro != null:
				_hydro.reset_motion(false)
		if to_carrier:
			var side := _get_davit_side_sign()
			var c_loc2 := _carrier.to_local(Vector3(global_position.x, _carrier.global_position.y, global_position.z))
			var live_pickup := _get_carrier_pickup_xz()
			_nav_route.clear()
			if c_loc2.x * side < 4.0:
				var end_z: float = -54.0 if c_loc2.z <= 0.0 else 54.0
				var wp1 := _carrier.to_global(Vector3(signf(c_loc2.x) * 18.0 if absf(c_loc2.x) > 0.5 else -side * 18.0, 0.0, end_z))
				var wp2 := _carrier.to_global(Vector3(side * 18.0, 0.0, end_z))
				_nav_route.append(Vector2(wp1.x, wp1.z))
				_nav_route.append(Vector2(wp2.x, wp2.z))
			_nav_route.append(live_pickup)
			_nav_wp_idx = 0
		else:
			_plan_sar_route_avoiding_carrier(_sar_target_xz)
	elif not to_carrier:
		_plan_shallow_route(_sar_target_xz)


func _begin_sar_transit_to_victim() -> void:
	_sar_stage = SarSortieStage.SAR_TO_VICTIM
	_sar_stall_timer = 0.0
	_sar_low_spd_timer = 0.0
	_sar_progress_ref_xz = Vector2(global_position.x, global_position.z)
	_nav_dest_idx = -1
	_nav_dest_name = "Vị trí nạn nhân SAR"
	_nav_target_xz = _sar_target_xz
	_plan_sar_route_avoiding_carrier(_sar_target_xz)
	_sync_occupant_rigs()
	rhib_announcement.emit("[XUỒNG %s] Thủy thủ cứu hộ xuất phát rẽ sóng thẳng tới tọa độ nạn nhân!" % rhib_callsign)


func _step_sar_pickup_sortie(delta: float) -> void:
	var dt := minf(delta, 0.05)
	match _sar_stage:
		SarSortieStage.SAR_TO_VICTIM:
			var cur := Vector2(global_position.x, global_position.z)
			var dist := cur.distance_to(_sar_target_xz)
			if dist < 3.5:
				_speed_mps = 0.0
				_steer_angle = 0.0
				_active_throttle = 0.0
				if _hydro != null:
					_hydro.reset_motion(false)
				_nav_route.clear()
				_sar_victims_onboard = true
				_sar_boarding_timer = 2.5
				_sar_stall_timer = 0.0
				_sar_low_spd_timer = 0.0
				_sar_stage = SarSortieStage.SAR_BOARDING_WAIT
				_sync_occupant_rigs()
				if _sar_on_picked_up.is_valid():
					_sar_on_picked_up.call()
				rhib_announcement.emit("[XUỒNG %s] Đã vớt thành công nạn nhân mặc áo phao lên xuồng! Kiểm tra sơ cứu (2.5 giây)..." % rhib_callsign)
				return
			# Anti-stall watchdog (12.0s) & carrier hull rub unstick (< 0.8 m/s for > 2.5s)
			if cur.distance_to(_sar_progress_ref_xz) >= 3.0:
				_sar_progress_ref_xz = cur
				_sar_stall_timer = 0.0
			else:
				_sar_stall_timer += dt
			if absf(_speed_mps) < 0.8:
				_sar_low_spd_timer += dt
			else:
				_sar_low_spd_timer = 0.0
			if _sar_low_spd_timer > 2.5 or _sar_stall_timer >= 12.0:
				_unstick_sar_from_carrier(false)
				return
			# Smooth deceleration inside 12.0m for precision pickup stop < 3.5m
			var target_cruise := COXSWAIN_CRUISE_MPS
			if dist < 12.0:
				target_cruise = lerpf(2.8, 9.5, clampf((dist - 3.5) / 8.5, 0.0, 1.0))
			if _nav_route.is_empty():
				_plan_sar_route_avoiding_carrier(_sar_target_xz)
				if _nav_route.is_empty():
					_nav_route.append(_sar_target_xz)
					_nav_wp_idx = 0
			_advance_marine_route(dt, target_cruise, 3.2, Vector2.ZERO, target_cruise)
		SarSortieStage.SAR_BOARDING_WAIT:
			_step_manual_dynamics(dt, 0.0, 0.0)
			_sar_boarding_timer -= dt
			if _sar_boarding_timer <= 0.0:
				_sar_stage = SarSortieStage.SAR_TO_CARRIER
				_sar_hoist_wait_timer = 0.0
				_sar_stall_timer = 0.0
				_sar_low_spd_timer = 0.0
				_sar_progress_ref_xz = Vector2(global_position.x, global_position.z)
				_nav_dest_idx = 0
				_nav_dest_name = "Về Tàu %s" % carrier_callsign
				var live_pickup := _get_carrier_pickup_xz()
				_nav_target_xz = live_pickup
				_plan_shallow_route(live_pickup)
				rhib_announcement.emit("[XUỒNG %s] Nạn nhân đã an toàn trên băng ghế giữa xuồng -> quay về áp mạn tàu %s!" % [rhib_callsign, carrier_callsign])
		SarSortieStage.SAR_TO_CARRIER:
			if _carrier == null or not is_instance_valid(_carrier):
				abort_sar_pickup_sortie()
				return
			var carrier_vel_xz := _update_carrier_approach_route(dt)
			var cur := Vector2(global_position.x, global_position.z)
			var c_loc := _carrier.to_local(Vector3(cur.x, _carrier.global_position.y, cur.y))
			var side := _get_davit_side_sign()
			var dav_xz := _get_davit_local_xz()
			var d_dav := Vector2(c_loc.x - dav_xz.x, c_loc.z - dav_xz.y).length()
			if c_loc.x * side >= 3.5 and d_dav <= 14.5:
				_sar_stall_timer = 0.0
				_sar_low_spd_timer = 0.0
				_step_coxswain_carrier_station_keep(dt)
				_sar_hoist_wait_timer += dt
				if can_hoist_now() or _sar_hoist_wait_timer >= 2.2:
					# Match carrier velocity smoothly before hoisting
					var cvel := _get_carrier_world_velocity()
					var fwd2 := Vector2(-sin(_yaw), -cos(_yaw))
					_speed_mps = clampf(Vector2(cvel.x, cvel.z).dot(fwd2), 0.0, MAX_FORWARD_MPS)
					if _hydro != null:
						_hydro.surge_mps = _speed_mps
						_hydro.sway_mps = 0.0
						_hydro.world_vel_xz = Vector2(cvel.x, cvel.z)
					if request_hoist_to_davit():
						_sar_stage = SarSortieStage.SAR_HOISTING
				return
			# Anti-stall watchdog (12.0s) & carrier hull rub unstick (< 0.8 m/s for > 2.5s)
			if cur.distance_to(_sar_progress_ref_xz) >= 3.0:
				_sar_progress_ref_xz = cur
				_sar_stall_timer = 0.0
			else:
				_sar_stall_timer += dt
			if absf(_speed_mps) < 0.8:
				_sar_low_spd_timer += dt
			else:
				_sar_low_spd_timer = 0.0
			if _sar_low_spd_timer > 2.5 or _sar_stall_timer >= 12.0:
				_unstick_sar_from_carrier(true)
				return
			if _nav_route.is_empty():
				_nav_route.append(_get_carrier_pickup_xz())
				_nav_wp_idx = 0
			_advance_marine_route(dt, COXSWAIN_CRUISE_MPS, 8.5, carrier_vel_xz, COXSWAIN_PURSUIT_MAX_MPS)


func _get_carrier_world_velocity() -> Vector3:
	if _carrier != null and is_instance_valid(_carrier) and _carrier.has_method("get_world_velocity"):
		var cv: Variant = _carrier.call("get_world_velocity")
		if cv is Vector3:
			return cv as Vector3
	return Vector3.ZERO


func request_lower_from_davit() -> bool:
	if _rhib_state != RhibState.STOWED_ON_DAVIT:
		return false
	if _carrier == null or not is_instance_valid(_carrier):
		return false
	_rhib_state = RhibState.LOWERING
	_davit_timer = 0.0
	_speed_mps = 0.0
	_steer_angle = 0.0
	_active_throttle = 0.0
	_launch_port_drift_xz = Vector2.ZERO
	_gps_autopilot = false
	_rth_autopilot = false
	_mainland_recheck_timer = 0.0
	_nav_route.clear()
	_reset_stuck_tracker()
	if _hydro != null:
		_hydro.reset_motion(false)
	_hide_deployed_fx()
	_set_drive_mode(DriveMode.PARKED_WATER)
	if _carrier.has_method("set_port_davit_deployed"):
		_carrier.call("set_port_davit_deployed", true)
	if _carrier.has_method("set_port_davit_cables_visible"):
		_carrier.call("set_port_davit_cables_visible", true)
	_sync_collider_and_visual_modes()
	davit_state_changed.emit(_rhib_state)
	rhib_announcement.emit("[XUỒNG %s] Cần cẩu %s %s đang hạ xuồng RHIB xuống mặt biển..." % [rhib_callsign, _get_davit_side_label(), carrier_callsign])
	return true


func request_hoist_to_davit() -> bool:
	if not can_hoist_now():
		return false
	if _is_controlling:
		_release_control_for_hoist()
	_rhib_state = RhibState.HOISTING
	_davit_timer = 0.0
	_hoist_davit_retracted = false
	if _carrier != null and is_instance_valid(_carrier):
		_hoist_start_local_pos = _carrier.global_transform.affine_inverse() * global_position
		_hoist_start_local_yaw = wrapf(_yaw - _carrier.global_rotation.y, -PI, PI)
	else:
		_hoist_start_local_pos = outboard_local_pos
		_hoist_start_local_yaw = 0.0
	_speed_mps = 0.0
	_steer_angle = 0.0
	_active_throttle = 0.0
	_launch_port_drift_xz = Vector2.ZERO
	_gps_autopilot = false
	_rth_autopilot = false
	_mainland_recheck_timer = 0.0
	_nav_route.clear()
	_nav_dest_idx = -1
	_nav_dest_name = ""
	_reset_stuck_tracker()
	if _hydro != null:
		_hydro.reset_motion(false)
	_hide_deployed_fx()
	_set_drive_mode(DriveMode.PARKED_WATER)
	if _carrier != null and is_instance_valid(_carrier):
		if _carrier.has_method("set_port_davit_deployed"):
			_carrier.call("set_port_davit_deployed", true)
		if _carrier.has_method("set_port_davit_cables_visible"):
			_carrier.call("set_port_davit_cables_visible", true)
	_sync_collider_and_visual_modes()
	davit_state_changed.emit(_rhib_state)
	rhib_announcement.emit("[XUỒNG %s] Đang móc cáp cẩu xuồng RHIB lên %s tàu %s..." % [rhib_callsign, _get_davit_side_label(), carrier_callsign])
	return true


func _release_control_for_hoist() -> void:
	_is_controlling = false
	_rmb_looking = false
	if _game_state != null and _game_state.has_method("release_mouse_capture"):
		_game_state.call("release_mouse_capture")
	_touch_move = Vector2.ZERO
	_touch_steer = 0.0
	_touch_gas_pedal = 0.0
	_touch_brake_pedal = 0.0
	if _chase_cam != null:
		_chase_cam.current = false
	if _helm_cam != null:
		_helm_cam.current = false
	if _prev_camera != null and is_instance_valid(_prev_camera):
		_prev_camera.current = true
	_prev_camera = null
	_player_ref = null
	_sync_occupant_rigs()


func _snap_to_carrier_stowed() -> void:
	if _carrier == null or not is_instance_valid(_carrier):
		return
	var xform := _carrier.global_transform
	global_position = xform * stowed_local_pos
	global_rotation = _carrier.global_rotation
	_yaw = _carrier.global_rotation.y
	_pitch_rad = 0.0
	_roll_rad = 0.0
	_speed_mps = 0.0
	_steer_angle = 0.0
	_active_throttle = 0.0
	if _hull_root != null:
		_hull_root.rotation = Vector3.ZERO
	if _hydro != null and (absf(_hydro.surge_mps) > 0.001 or absf(_hydro.sway_mps) > 0.001 or absf(_hydro.yaw_rate) > 0.001 or absf(_hydro.rudder_rad) > 0.001):
		_hydro.reset_motion(false)
		_update_outboard_transforms(0.0, 0.0)
	if (_curved_wake != null and _curved_wake.visible) or (_roostertail_mi != null and _roostertail_mi.visible):
		_hide_deployed_fx()


func _step_davit_animation(delta: float) -> void:
	if _carrier == null or not is_instance_valid(_carrier):
		if _rhib_state == RhibState.LOWERING:
			_rhib_state = RhibState.DEPLOYED_WATER
			davit_state_changed.emit(_rhib_state)
		elif _rhib_state == RhibState.HOISTING:
			_rhib_state = RhibState.STOWED_ON_DAVIT
			davit_state_changed.emit(_rhib_state)
		_sync_collider_and_visual_modes()
		return

	_davit_timer += delta
	var u := clampf(_davit_timer / DAVIT_DURATION, 0.0, 1.0)
	var xform := _carrier.global_transform
	var carrier_yaw := _carrier.global_rotation.y

	if _rhib_state == RhibState.LOWERING:
		var stowed_w := xform * stowed_local_pos
		var outboard_w := xform * outboard_local_pos
		var water_xz := Vector2(outboard_w.x, outboard_w.z)
		var water_y: float = _ocean_physics.sample_wave_height(water_xz.x, water_xz.y) if _ocean_physics != null else 0.0
		var splash_w := Vector3(outboard_w.x, water_y, outboard_w.z)
		if u < 0.45:
			var s := _smoothstep01(u / 0.45)
			global_position = stowed_w.lerp(outboard_w, s)
			global_rotation = _carrier.global_rotation
		else:
			var s := _smoothstep01((u - 0.45) / 0.55)
			global_position = outboard_w.lerp(splash_w, s)
			var cur_eul := _carrier.global_rotation
			global_rotation = Vector3(lerpf(cur_eul.x, 0.0, s), cur_eul.y, lerpf(cur_eul.z, 0.0, s))
		_yaw = carrier_yaw
		_cam_follow_yaw = _yaw
		if _hull_root != null:
			_hull_root.rotation = Vector3.ZERO
		if u >= 1.0:
			_rhib_state = RhibState.DEPLOYED_WATER
			var cvel := _get_carrier_world_velocity()
			var cvel_xz := Vector2(cvel.x, cvel.z)
			var c_spd := cvel_xz.length()
			# Inherit parent ship velocity & apply gentle outboard davit-side clearance when launched underway!
			var side := _get_davit_side_sign()
			var out_dir := Vector3(xform.basis.x.x, 0.0, xform.basis.x.z) * side
			if out_dir.length_squared() > 0.001:
				out_dir = out_dir.normalized()
			else:
				out_dir = Vector3(cos(carrier_yaw) * side, 0.0, -sin(carrier_yaw) * side)
			var launch_pos := splash_w + out_dir * (1.7 if c_spd > 0.8 else 0.7)
			launch_pos.y = _ocean_physics.sample_wave_height(launch_pos.x, launch_pos.z) if _ocean_physics != null else water_y
			global_position = launch_pos
			rotation = Vector3(0.0, _yaw, 0.0)
			if c_spd > 0.35:
				var fwd2 := Vector2(-sin(_yaw), -cos(_yaw))
				_speed_mps = clampf(cvel_xz.dot(fwd2), -MAX_REVERSE_MPS, minf(MAX_FORWARD_MPS, 6.0 if c_spd <= 6.0 else c_spd))
				_launch_port_drift_xz = Vector2(out_dir.x, out_dir.z) * clampf(1.6 + c_spd * 0.14, 1.6, 3.2)
			else:
				_speed_mps = 0.0
				_launch_port_drift_xz = Vector2.ZERO
			if _hydro != null:
				_hydro.reset_motion(false)
				_hydro.surge_mps = _speed_mps
				_hydro.world_vel_xz = Vector2(-sin(_yaw), -cos(_yaw)) * _speed_mps
			_heave_vel = -0.8
			_pitch_rad = 0.0
			_roll_rad = 0.0
			_airborne_height = 0.0
			_was_airborne = false
			_bow_slam_factor = 0.0
			_slam_burst_timer = 0.0
			if _carrier.has_method("set_port_davit_cables_visible"):
				_carrier.call("set_port_davit_cables_visible", false)
			_sync_collider_and_visual_modes()
			davit_state_changed.emit(_rhib_state)
			rhib_announcement.emit("[XUỒNG %s] Xuồng RHIB đã hạ thủy an toàn bên %s %s! Sẵn sàng cơ động!" % [rhib_callsign, _get_davit_side_label(), carrier_callsign])
			if _sar_stage == SarSortieStage.SAR_LOWERING:
				_begin_sar_transit_to_victim()
	elif _rhib_state == RhibState.HOISTING:
		var outboard_w := xform * outboard_local_pos
		var stowed_w := xform * stowed_local_pos
		if u < 0.55:
			var s := _smoothstep01(u / 0.55)
			var cur_local := _hoist_start_local_pos.lerp(outboard_local_pos, s)
			global_position = xform * cur_local
			_yaw = lerp_angle(carrier_yaw + _hoist_start_local_yaw, carrier_yaw, s)
			rotation = Vector3(0.0, _yaw, 0.0)
			if _hull_root != null:
				_hull_root.rotation = _hull_root.rotation.lerp(Vector3.ZERO, clampf(delta * 8.0, 0.0, 1.0))
		else:
			if not _hoist_davit_retracted:
				_hoist_davit_retracted = true
				if _carrier.has_method("set_port_davit_deployed"):
					_carrier.call("set_port_davit_deployed", false)
			var s := _smoothstep01((u - 0.55) / 0.45)
			global_position = outboard_w.lerp(stowed_w, s)
			var target_eul := _carrier.global_rotation
			global_rotation = Vector3(
				lerpf(0.0, target_eul.x, s),
				lerp_angle(_yaw, target_eul.y, s),
				lerpf(0.0, target_eul.z, s)
			)
		if u >= 1.0:
			_rhib_state = RhibState.STOWED_ON_DAVIT
			if _carrier.has_method("set_port_davit_cables_visible"):
				_carrier.call("set_port_davit_cables_visible", false)
			var was_sar_hoist := (_sar_stage == SarSortieStage.SAR_HOISTING)
			var sar_done_cb := _sar_on_recovered_to_ship
			if was_sar_hoist:
				_sar_stage = SarSortieStage.SAR_NONE
				_sar_victims_onboard = false
				_sar_on_picked_up = Callable()
				_sar_on_recovered_to_ship = Callable()
			_snap_to_carrier_stowed()
			_sync_collider_and_visual_modes()
			_sync_occupant_rigs()
			davit_state_changed.emit(_rhib_state)
			rhib_announcement.emit("[XUỒNG %s] Xuồng RHIB đã cẩu gọn lên cần cẩu %s tàu %s an toàn!" % [rhib_callsign, _get_davit_side_label(), carrier_callsign])
			if was_sar_hoist and sar_done_cb.is_valid():
				sar_done_cb.call()


static func _smoothstep01(t: float) -> float:
	var c := clampf(t, 0.0, 1.0)
	return c * c * (3.0 - 2.0 * c)


func _hide_deployed_fx() -> void:
	if _curved_wake != null and is_instance_valid(_curved_wake):
		_curved_wake.clear_trail()
	if _bow_wave_vfx != null and is_instance_valid(_bow_wave_vfx):
		_bow_wave_vfx.reset_vfx()
	if _roostertail_mi != null:
		_roostertail_mi.visible = false
	_roostertail_intensity = 0.0
	_slam_burst_timer = 0.0
	_airborne_height = 0.0
	_was_airborne = false
	_bow_slam_factor = 0.0


func _sync_collider_and_visual_modes() -> void:
	if _hull_collider != null:
		_hull_collider.disabled = (not is_deployed()) or _is_controlling
	if not is_deployed():
		_hide_deployed_fx()
		if _beacon_mi != null:
			_beacon_mi.visible = false


# ==============================================================================
# INPUT & SIMULATION LOOP
# ==============================================================================
func _unhandled_input(event: InputEvent) -> void:
	if not _is_controlling or not is_deployed():
		return
	if _game_state != null and _game_state.is_gameplay_input_blocked():
		if _rmb_looking:
			_rmb_looking = false
			_game_state.call("release_mouse_capture")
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
			elif _game_state != null:
				_game_state.call("release_mouse_capture")
			get_viewport().set_input_as_handled()
	elif event is InputEventMouseMotion and _rmb_looking:
		var mm := event as InputEventMouseMotion
		if mm.device == InputEvent.DEVICE_ID_EMULATION:
			return
		_cam_idle_timer = 0.0
		var sens: float = float(_game_state.touch_sensitivity) if _game_state != null else 1.0
		set_touch_input(_touch_move, mm.relative * sens)
		get_viewport().set_input_as_handled()


func _unhandled_key_input(event: InputEvent) -> void:
	if not _is_controlling or not is_deployed():
		return
	if _game_state != null and _game_state.is_gameplay_input_blocked():
		return
	if event is InputEventKey and event.pressed and not event.echo:
		if event.keycode == KEY_V:
			trigger_action("cam")
			get_viewport().set_input_as_handled()
		elif event.keycode == KEY_L:
			trigger_action("beacon")
			get_viewport().set_input_as_handled()


func _physics_process(delta: float) -> void:
	if _rhib_state == RhibState.STOWED_ON_DAVIT:
		var in_other_int := (
			_interior_mgr != null
			and is_instance_valid(_interior_mgr)
			and bool(_interior_mgr.call("is_in_interior"))
			and str(_interior_mgr.get("current_building_id")) != "commander_home"
			and not bool(_interior_mgr.call("is_external_uav_pilot_view_active"))
		)
		var cam := get_viewport().get_camera_3d() if get_viewport() != null else null
		var is_far := (cam != null and is_instance_valid(cam) and cam.global_position.distance_squared_to(global_position) > 600.0 * 600.0)
		var carrier_moored := (_carrier != null and is_instance_valid(_carrier) and bool(_carrier.get("_is_moored_at_berth")))
		if in_other_int or is_far or carrier_moored:
			_idle_phys_accum += delta
			if _idle_phys_accum < 0.25:
				return
			_anim_t += _idle_phys_accum
			_idle_phys_accum = 0.0
			_snap_to_carrier_stowed()
			return
		_idle_phys_accum = 0.0
		_anim_t += delta
		_snap_to_carrier_stowed()
		return
	if _rhib_state == RhibState.LOWERING or _rhib_state == RhibState.HOISTING:
		_idle_phys_accum = 0.0
		_anim_t += delta
		_step_davit_animation(delta)
		return
	if not _is_controlling and _sar_stage == SarSortieStage.SAR_NONE and _drive_mode != DriveMode.COXSWAIN_DRIVING and not _gps_autopilot and not _rth_autopilot and absf(_speed_mps) < 0.05:
		var in_other_int_w := (
			_interior_mgr != null
			and is_instance_valid(_interior_mgr)
			and bool(_interior_mgr.call("is_in_interior"))
			and str(_interior_mgr.get("current_building_id")) != "commander_home"
			and not bool(_interior_mgr.call("is_external_uav_pilot_view_active"))
		)
		var cam_w := get_viewport().get_camera_3d() if get_viewport() != null else null
		var far_w := (cam_w != null and is_instance_valid(cam_w) and cam_w.global_position.distance_squared_to(global_position) > 600.0 * 600.0)
		if in_other_int_w or far_w:
			_idle_phys_accum += delta
			if _idle_phys_accum < 0.33:
				return
			_anim_t += _idle_phys_accum
			_idle_phys_accum = 0.0
			delta = minf(delta, 0.05)
		else:
			_idle_phys_accum = 0.0
			_anim_t += delta
	else:
		_idle_phys_accum = 0.0
		_anim_t += delta

	# DEPLOYED_WATER simulation
	var throttle := 0.0
	var steer_in := 0.0
	var blocked: bool = (_game_state != null and bool(_game_state.call("is_gameplay_input_blocked")))

	if _is_controlling and _drive_mode == DriveMode.PLAYER_DRIVE and not blocked:
		var kb_fwd := float(Input.is_key_pressed(KEY_W) or Input.is_key_pressed(KEY_UP)) \
			- float(Input.is_key_pressed(KEY_S) or Input.is_key_pressed(KEY_DOWN))
		var kb_steer := float(Input.is_key_pressed(KEY_D) or Input.is_key_pressed(KEY_RIGHT)) \
			- float(Input.is_key_pressed(KEY_A) or Input.is_key_pressed(KEY_LEFT))
		var pedal_thr := clampf(_touch_gas_pedal - _touch_brake_pedal, -1.0, 1.0)
		throttle = kb_fwd if absf(kb_fwd) > 0.01 else pedal_thr
		steer_in = kb_steer if absf(kb_steer) > 0.01 else _touch_steer
		if absf(throttle) > 0.01 or absf(steer_in) > 0.01:
			_rth_station_keeping = false
			if _gps_autopilot:
				_gps_autopilot = false
				_nav_route.clear()
			if _rth_autopilot:
				_rth_autopilot = false
				_nav_route.clear()
				_nav_dest_idx = -1
				_nav_dest_name = ""
				_carrier_bypass_end_z = 0.0
	elif _rmb_looking and blocked:
		_rmb_looking = false
		if _game_state != null:
			_game_state.call("release_mouse_capture")

	if _sar_stage != SarSortieStage.SAR_NONE:
		_step_sar_pickup_sortie(delta)
	elif _drive_mode == DriveMode.COXSWAIN_DRIVING:
		_step_coxswain_navigation(delta)
	elif (_drive_mode == DriveMode.COXSWAIN_IDLE and _nav_dest_idx == 0) or _rth_station_keeping:
		_step_coxswain_carrier_station_keep(delta)
		if _rth_station_keeping and not _is_controlling and can_hoist_now():
			_rth_station_keeping = false
			request_hoist_to_davit()
	elif _rth_autopilot:
		_step_return_mothership_autopilot(delta)
	elif _drive_mode == DriveMode.PLAYER_DRIVE and _gps_autopilot:
		_step_gps_autopilot(delta)
	else:
		_step_manual_dynamics(delta, throttle, steer_in)

	_sync_buoyancy_and_wake(delta)
	_update_animated_parts(delta)
	_update_cameras(delta)


func _step_manual_dynamics(delta: float, throttle: float, steer_in: float) -> void:
	var dt := minf(delta, 0.05)
	var cur_xz := Vector2(global_position.x, global_position.z)
	var fwd2 := Vector2(-sin(_yaw), -cos(_yaw))
	var right2 := Vector2(cos(_yaw), -sin(_yaw))

	var drift_step := _launch_port_drift_xz * dt
	if _launch_port_drift_xz.length_squared() > 0.001:
		_launch_port_drift_xz = _launch_port_drift_xz.move_toward(Vector2.ZERO, 2.8 * dt)
	else:
		_launch_port_drift_xz = Vector2.ZERO

	_active_throttle = throttle if _is_controlling else 0.0
	if _hydro != null:
		if not _is_controlling:
			# PARKED_WATER: coast smoothly to rest after launch/disembark and stay anchored without wave drift!
			var has_motion := absf(_hydro.surge_mps) > 0.04 or absf(_hydro.sway_mps) > 0.04 or absf(_hydro.yaw_rate) > 0.015 or drift_step.length_squared() > 0.00001
			if not has_motion:
				_hydro.reset_motion(false)
				_speed_mps = 0.0
				_bow_encounter = 0.0
				_steer_angle = 0.0
				return
			_bow_encounter = 0.0
			_hydro.set_external_wind_wave(Vector2.ZERO, 0.0, 0.0, true)
			_hydro.step(dt, 0.0, 0.0, fwd2, right2, Vector4.ZERO, _bow_slam_factor, 1.0)
			_hydro.damp_lateral_and_yaw(dt, 4.5)
			_hydro.surge_mps = move_toward(_hydro.surge_mps, 0.0, 4.2 * dt)
			_hydro.world_vel_xz = fwd2 * _hydro.surge_mps + right2 * _hydro.sway_mps
		else:
			var raw_orb_slope := Vector4.ZERO
			var yaw_broach := 0.0
			var bow_enc := 0.0
			if _has_ocean_wave_forces:
				var wf: Dictionary = _ocean_physics.sample_vessel_wave_forces_4pt(cur_xz, fwd2, right2, 3.4, 1.25)
				raw_orb_slope = Vector4(float(wf["orb_vx"]), float(wf["orb_vz"]), float(wf["slope_x"]), float(wf["slope_z"]))
				yaw_broach = float(wf["yaw_broach_torque"])
				bow_enc = float(wf["bow_encounter"])
			elif _has_ocean_orb_slope:
				raw_orb_slope = _ocean_physics.sample_wave_orbital_and_slope(cur_xz.x, cur_xz.y)
			var calm_factor: float = float(_ocean_physics.get_ocean_calm_factor(cur_xz.x, cur_xz.y)) if _has_ocean_calm else 1.0
			# Keep hover/hoist alignment rock-steady at rest while giving full wave orbital/slope feel underway
			var wave_interact := smoothstep(0.30, 2.2, absf(_hydro.surge_mps) + absf(throttle) * 2.0)
			_bow_encounter = bow_enc
			var wind_vel_xz: Vector2 = (GameState.wind_dir_xz * (GameState.wind_speed_kmh * GameState.KMH_TO_MPS) * wave_interact) if GameState != null else Vector2.ZERO
			var wave_h_norm: float = clampf(GameState.wave_height / 2.2, 0.0, 2.0) if GameState != null else -1.0
			_hydro.set_external_wind_wave(wind_vel_xz, yaw_broach * wave_interact, bow_enc, wave_interact <= 0.001, wave_h_norm)
			_hydro.step(dt, throttle, steer_in, fwd2, right2, raw_orb_slope * wave_interact, _bow_slam_factor, calm_factor)
			if absf(throttle) < 0.02 and absf(_hydro.surge_mps) < 0.65 and absf(steer_in) < 0.02:
				_hydro.damp_lateral_and_yaw(dt, 4.2)
				_hydro.surge_mps = move_toward(_hydro.surge_mps, 0.0, 2.0 * dt)
				_hydro.world_vel_xz = fwd2 * _hydro.surge_mps + right2 * _hydro.sway_mps

		_yaw = wrapf(_yaw + _hydro.yaw_rate * dt, -PI, PI)
		_speed_mps = _hydro.surge_mps
		_steer_angle = _hydro.get_rudder_norm()
		var next_xz := Vector2(cur_xz.x + _hydro.world_vel_xz.x * dt + drift_step.x, cur_xz.y + _hydro.world_vel_xz.y * dt + drift_step.y)
		var safe_xz := _resolve_obstacle_avoidance(cur_xz, next_xz)
		global_position.x = safe_xz.x
		global_position.z = safe_xz.y
	else:
		var next_xz := Vector2(cur_xz.x + fwd2.x * _speed_mps * dt + drift_step.x, cur_xz.y + fwd2.y * _speed_mps * dt + drift_step.y)
		var safe_xz := _resolve_obstacle_avoidance(cur_xz, next_xz)
		global_position.x = safe_xz.x
		global_position.z = safe_xz.y


func _step_gps_autopilot(delta: float) -> void:
	if _nav_route.is_empty():
		_gps_autopilot = false
		return
	_check_live_mainland_berth_replan(delta)
	var gps_reach := 4.5 if (_nav_route[_nav_route.size() - 1].distance_squared_to(OIL_RIG_CENTER) < 32.0 * 32.0) else 11.5
	var arrived := _advance_marine_route(delta, 15.0, gps_reach, Vector2.ZERO, 15.0)
	if arrived:
		_gps_autopilot = false
		_nav_route.clear()
		_reset_stuck_tracker()
		_active_throttle = 0.0
		_speed_mps = move_toward(_speed_mps, 0.0, 9.5 * minf(delta, 0.05))
		_steer_angle = 0.0
		if _hydro != null:
			_hydro.damp_lateral_and_yaw(minf(delta, 0.05), 6.0)
			_hydro.surge_mps = _speed_mps
			_hydro.rudder_rad = 0.0
			_hydro.prop_wash_strength = 0.0
			var f_g := Vector2(-sin(_yaw), -cos(_yaw))
			var r_g := Vector2(cos(_yaw), -sin(_yaw))
			_hydro.world_vel_xz = f_g * _hydro.surge_mps + r_g * _hydro.sway_mps
		rhib_announcement.emit("[XUỒNG %s] Đã tới điểm định vị GPS! Giữ vị trí an toàn trên mặt biển." % rhib_callsign)


func _reset_stuck_tracker() -> void:
	_stuck_timer = 0.0
	_stuck_ref_xz = Vector2(global_position.x, global_position.z)
	_stuck_reverse_timer = 0.0
	_stuck_reverse_steer = 0.0


func _pick_carrier_bypass_end_z(c_loc: Vector3, carrier_vel_xz: Vector2) -> float:
	if _carrier == null or not is_instance_valid(_carrier):
		return -52.0
	var bow_w := _carrier.to_global(Vector3(0.0, 0.0, -52.0))
	var stern_w := _carrier.to_global(Vector3(0.0, 0.0, 52.0))
	var bow_xz := Vector2(bow_w.x, bow_w.z)
	var stern_xz := Vector2(stern_w.x, stern_w.z)
	var bow_clear := true
	var stern_clear := true
	if _ocean_physics != null and _ocean_physics.has_method("clamp_marine_destination"):
		if bow_xz.length() <= 5150.0:
			var bow_clamped: Vector2 = _ocean_physics.call("clamp_marine_destination", bow_xz, true, true)
			bow_clear = bow_clamped.distance_to(bow_xz) < 4.5
		if stern_xz.length() <= 5150.0:
			var stern_clamped: Vector2 = _ocean_physics.call("clamp_marine_destination", stern_xz, true, true)
			stern_clear = stern_clamped.distance_to(stern_xz) < 4.5
	if bow_clear and not stern_clear:
		return -52.0
	if stern_clear and not bow_clear:
		return 52.0
	if absf(_carrier_bypass_end_z) > 10.0:
		return _carrier_bypass_end_z
	var c_yaw := _carrier.global_rotation.y
	var c_fwd2 := Vector2(-sin(c_yaw), -cos(c_yaw))
	var fwd_spd := carrier_vel_xz.dot(c_fwd2)
	if fwd_spd > 2.5 and c_loc.z > -28.0:
		return 52.0
	return -52.0 if c_loc.z < 0.0 else 52.0


func _step_coxswain_carrier_station_keep(delta: float) -> void:
	if _carrier == null or not is_instance_valid(_carrier):
		_step_manual_dynamics(delta, 0.0, 0.0)
		return
	var cvel := _get_carrier_world_velocity()
	var cvel_xz := Vector2(cvel.x, cvel.z)
	if cvel_xz.length() < 0.45:
		_step_manual_dynamics(delta, 0.0, 0.0)
		return
	var dt := minf(delta, 0.05)
	var cur := Vector2(global_position.x, global_position.z)
	var c_loc := _carrier.to_local(Vector3(cur.x, _carrier.global_position.y, cur.y))
	var side := _get_davit_side_sign()
	var dav_xz := _get_davit_local_xz()
	var dist_davit := Vector2(c_loc.x - dav_xz.x, c_loc.z - dav_xz.y).length()
	if c_loc.x * side < 3.5 or dist_davit > 26.0:
		_step_manual_dynamics(delta, 0.0, 0.0)
		return
	var live_pickup := _get_carrier_pickup_xz()
	var to_p := live_pickup - cur
	var dist_p := to_p.length()
	var desired_v := cvel_xz + to_p * 0.65
	var max_v := minf(COXSWAIN_PURSUIT_MAX_MPS, cvel_xz.length() + 4.5)
	if desired_v.length() > max_v:
		desired_v = desired_v.normalized() * max_v
	var target_yaw := _carrier.global_rotation.y if desired_v.length() < 0.6 else atan2(-desired_v.x, -desired_v.y)
	var yaw_err := angle_difference(_yaw, target_yaw)
	var desired_spd := desired_v.length()

	var fwd2 := Vector2(-sin(_yaw), -cos(_yaw))
	var right2 := Vector2(cos(_yaw), -sin(_yaw))
	if _hydro != null:
		var sk_steer := _hydro.compute_pd_rudder(yaw_err, 1.65, 0.82)
		var spd_ratio := desired_spd / maxf(_hydro.max_fwd_mps, 1.0)
		var spd_err := desired_spd - _hydro.surge_mps
		var sk_throttle := clampf(spd_ratio * spd_ratio + spd_err * 0.22, -0.50, 1.0)
		_active_throttle = sk_throttle
		var wave_orb_slope := Vector4.ZERO
		if _has_ocean_wave_forces:
			var wf: Dictionary = _ocean_physics.sample_vessel_wave_forces_4pt(cur, fwd2, right2, 3.4, 1.25)
			wave_orb_slope = Vector4(float(wf["orb_vx"]), float(wf["orb_vz"]), float(wf["slope_x"]), float(wf["slope_z"]))
			_bow_encounter = float(wf["bow_encounter"])
		elif _has_ocean_orb_slope:
			wave_orb_slope = _ocean_physics.sample_wave_orbital_and_slope(cur.x, cur.y)
		var calm_factor: float = float(_ocean_physics.get_ocean_calm_factor(cur.x, cur.y)) if _has_ocean_calm else 1.0
		_hydro.set_external_wind_wave(Vector2.ZERO, 0.0, 0.0, true)
		_hydro.step(dt, sk_throttle, sk_steer, fwd2, right2, wave_orb_slope * 0.5, _bow_slam_factor, calm_factor)
		# Smooth lateral & yaw damping alongside port davit so can_hoist_now() stays rock-solid!
		if dist_p < 14.0:
			var damp_rate := lerpf(4.8, 1.5, clampf(dist_p / 14.0, 0.0, 1.0))
			var hdg_aligned := 1.0 - smoothstep(0.15, 0.55, absf(yaw_err))
			_hydro.sway_mps *= exp(-damp_rate * dt)
			_hydro.damp_lateral_and_yaw(dt, damp_rate * hdg_aligned)
			_hydro.world_vel_xz = fwd2 * _hydro.surge_mps + right2 * _hydro.sway_mps
		_yaw = wrapf(_yaw + _hydro.yaw_rate * dt, -PI, PI)
		_speed_mps = _hydro.surge_mps
		_steer_angle = _hydro.get_rudder_norm()
		var next_p := cur + _hydro.world_vel_xz * dt
		var safe_p := _resolve_obstacle_avoidance(cur, next_p)
		global_position.x = safe_p.x
		global_position.z = safe_p.y
	else:
		_steer_angle = clampf(-yaw_err * 1.35, -1.0, 1.0)
		_yaw = wrapf(_yaw + clampf(yaw_err, -1.9 * dt, 1.9 * dt), -PI, PI)
		_speed_mps = move_toward(_speed_mps, desired_spd, 9.5 * dt)
		var next_p := cur + fwd2 * _speed_mps * dt
		var safe_p := _resolve_obstacle_avoidance(cur, next_p)
		global_position.x = safe_p.x
		global_position.z = safe_p.y


func _update_carrier_approach_route(delta: float) -> Vector2:
	if _carrier == null or not is_instance_valid(_carrier):
		return Vector2.ZERO
	var cvel := _get_carrier_world_velocity()
	var carrier_vel_xz := Vector2(cvel.x, cvel.z)
	_carrier_replan_timer += delta
	var live_pickup := _get_carrier_pickup_xz()
	var cur_xz := Vector2(global_position.x, global_position.z)
	var c_loc := _carrier.to_local(Vector3(cur_xz.x, _carrier.global_position.y, cur_xz.y))
	var dist_pickup := cur_xz.distance_to(live_pickup)
	var side := _get_davit_side_sign()
	if dist_pickup < 85.0:
		_nav_target_xz = live_pickup
		if c_loc.x * side < 2.0:
			# RHIB is on opposite/centerline side -> round bow or stern (0, 0, +-52) before davit-side pickup!
			var end_z := _pick_carrier_bypass_end_z(c_loc, carrier_vel_xz)
			_carrier_bypass_end_z = end_z
			var bypass_w := _carrier.to_global(Vector3(0.0, 0.0, end_z))
			var turn_w := _carrier.to_global(Vector3(side * 13.0, 0.0, signf(end_z) * 44.0))
			var bypass_xz := Vector2(bypass_w.x, bypass_w.z)
			var turn_xz := Vector2(turn_w.x, turn_w.z)
			if _nav_route.size() != 3:
				_nav_route.clear()
				_nav_route.append(bypass_xz)
				_nav_route.append(turn_xz)
				_nav_route.append(live_pickup)
				_nav_wp_idx = 0
			else:
				_nav_route[0] = bypass_xz
				_nav_route[1] = turn_xz
				_nav_route[2] = live_pickup
				_nav_wp_idx = mini(_nav_wp_idx, 1)
		elif c_loc.x * side < 7.5 and absf(c_loc.z) > 38.0:
			var end_sign := -1.0 if c_loc.z < 0.0 else 1.0
			var turn_w := _carrier.to_global(Vector3(side * 13.0, 0.0, end_sign * 44.0))
			var turn_xz := Vector2(turn_w.x, turn_w.z)
			if _nav_route.size() != 2:
				_nav_route.clear()
				_nav_route.append(turn_xz)
				_nav_route.append(live_pickup)
			else:
				_nav_route[0] = turn_xz
				_nav_route[1] = live_pickup
			_nav_wp_idx = 0
		else:
			_carrier_bypass_end_z = 0.0
			if _nav_route.size() != 1:
				_nav_route.clear()
				_nav_route.append(live_pickup)
			else:
				_nav_route[0] = live_pickup
			_nav_wp_idx = 0
	elif _carrier_replan_timer >= 1.0:
		_carrier_replan_timer = 0.0
		if live_pickup.distance_to(_nav_target_xz) > 12.0:
			_nav_target_xz = live_pickup
			_plan_shallow_route(live_pickup)
	return carrier_vel_xz


func _step_return_mothership_autopilot(delta: float) -> void:
	var carrier_vel_xz := Vector2.ZERO
	var max_chase_mps := COXSWAIN_CRUISE_MPS
	if _carrier != null and is_instance_valid(_carrier):
		carrier_vel_xz = _update_carrier_approach_route(delta)
		max_chase_mps = COXSWAIN_PURSUIT_MAX_MPS
	if _nav_route.is_empty():
		_finish_manual_rth_arrival()
		return
	var arrived := _advance_marine_route(delta, COXSWAIN_CRUISE_MPS, 9.5, carrier_vel_xz, max_chase_mps)
	if arrived:
		if _carrier != null and is_instance_valid(_carrier):
			var c_loc_end := _carrier.to_local(Vector3(global_position.x, _carrier.global_position.y, global_position.z))
			var dav_xz := _get_davit_local_xz()
			var d_dav := Vector2(c_loc_end.x - dav_xz.x, c_loc_end.z - dav_xz.y).length()
			if c_loc_end.x * _get_davit_side_sign() < 3.5 or d_dav > 14.5:
				_nav_wp_idx = maxi(0, _nav_route.size() - 1)
				return
		_finish_manual_rth_arrival()


func _finish_manual_rth_arrival() -> void:
	_rth_autopilot = false
	_reset_stuck_tracker()
	_carrier_bypass_end_z = 0.0
	_steer_angle = 0.0
	_active_throttle = 0.0
	_nav_route.clear()
	_nav_wp_idx = 0
	_nav_dest_idx = -1
	_nav_dest_name = ""
	if _carrier != null and is_instance_valid(_carrier):
		_rth_station_keeping = true
		_yaw = _carrier.global_rotation.y
		var cvel := _get_carrier_world_velocity()
		var c_fwd2 := Vector2(-sin(_yaw), -cos(_yaw))
		_speed_mps = clampf(Vector2(cvel.x, cvel.z).dot(c_fwd2), 0.0, MAX_FORWARD_MPS)
		if _hydro != null:
			_hydro.reset_motion(false)
			_hydro.surge_mps = _speed_mps
			_hydro.world_vel_xz = c_fwd2 * _speed_mps
		if not _is_controlling and can_hoist_now():
			_rth_station_keeping = false
			request_hoist_to_davit()
			return
	else:
		_rth_station_keeping = false
		_speed_mps = 0.0
		if _hydro != null:
			_hydro.reset_motion(false)
	rhib_announcement.emit("[XUỒNG %s] Đã áp sát %s tàu %s an toàn! Bấm Cẩu Lên Tàu để thu hồi xuồng." % [rhib_callsign, _get_davit_side_label(), carrier_callsign])


func _step_coxswain_navigation(delta: float) -> void:
	var carrier_vel_xz := Vector2.ZERO
	var max_chase_mps := COXSWAIN_CRUISE_MPS
	# Dynamically track moving CSB 8002 carrier when destination 0 ("Về Tàu CSB 8002") is active!
	if _nav_dest_idx == 0 and _carrier != null and is_instance_valid(_carrier):
		carrier_vel_xz = _update_carrier_approach_route(delta)
		max_chase_mps = COXSWAIN_PURSUIT_MAX_MPS
	else:
		_check_live_mainland_berth_replan(delta)

	if _nav_route.is_empty():
		_finish_coxswain_arrival()
		return

	var is_oil_rig_dest := (_nav_dest_idx >= 0 and _nav_dest_idx < CHAUFFEUR_DESTINATIONS.size() and str(CHAUFFEUR_DESTINATIONS[_nav_dest_idx].get("id", "")) == "oil_rig")
	var reach_final := 4.5 if is_oil_rig_dest else (9.5 if _nav_dest_idx == 0 else 10.5)
	var arrived := _advance_marine_route(delta, COXSWAIN_CRUISE_MPS, reach_final, carrier_vel_xz, max_chase_mps)
	if arrived:
		if _nav_dest_idx == 0 and _carrier != null and is_instance_valid(_carrier):
			var c_loc_end := _carrier.to_local(Vector3(global_position.x, _carrier.global_position.y, global_position.z))
			var dav_xz := _get_davit_local_xz()
			var d_dav := Vector2(c_loc_end.x - dav_xz.x, c_loc_end.z - dav_xz.y).length()
			if c_loc_end.x * _get_davit_side_sign() < 3.5 or d_dav > 14.5:
				_nav_wp_idx = maxi(0, _nav_route.size() - 1)
				return
		_finish_coxswain_arrival()


func _advance_marine_route(
	delta: float,
	cruise_mps: float,
	final_reach_r: float,
	carrier_vel_xz: Vector2 = Vector2.ZERO,
	max_chase_mps: float = 0.0
) -> bool:
	var dt := minf(delta, 0.05)
	var cur := Vector2(global_position.x, global_position.z)
	var fwd2 := Vector2(-sin(_yaw), -cos(_yaw))
	var right2 := Vector2(cos(_yaw), -sin(_yaw))

	# Unstick maneuver if boat progresses < 1.0m over 3.5s (reverses out & replans!)
	if _stuck_reverse_timer > 0.0:
		_stuck_reverse_timer -= dt
		_active_throttle = -0.72
		if _hydro != null:
			_bow_encounter = 0.0
			_hydro.set_external_wind_wave(Vector2.ZERO, 0.0, 0.0, true)
			_hydro.step(dt, -0.72, _stuck_reverse_steer, fwd2, right2, Vector4.ZERO, 0.0, 1.0)
			_yaw = wrapf(_yaw + _hydro.yaw_rate * dt, -PI, PI)
			_speed_mps = _hydro.surge_mps
			_steer_angle = _hydro.get_rudder_norm()
			var rev_next := cur + _hydro.world_vel_xz * dt
			var rev_safe := _resolve_obstacle_avoidance(cur, rev_next)
			global_position.x = rev_safe.x
			global_position.z = rev_safe.y
			if _stuck_reverse_timer <= 0.0:
				_hydro.damp_lateral_and_yaw(dt, 6.0)
				_stuck_timer = 0.0
				_stuck_ref_xz = rev_safe
				_carrier_bypass_end_z = 0.0
				var replan_goal := _get_carrier_pickup_xz() if (_nav_dest_idx == 0 and _carrier != null and is_instance_valid(_carrier)) else _nav_target_xz
				_plan_shallow_route(replan_goal)
		else:
			_steer_angle = lerpf(_steer_angle, _stuck_reverse_steer, clampf(dt * 6.0, 0.0, 1.0))
			_speed_mps = move_toward(_speed_mps, -3.6, 8.5 * dt)
			_yaw = wrapf(_yaw + _steer_angle * 1.15 * dt, -PI, PI)
			var rev_next := cur + fwd2 * _speed_mps * dt
			var rev_safe := _resolve_obstacle_avoidance(cur, rev_next)
			global_position.x = rev_safe.x
			global_position.z = rev_safe.y
			if _stuck_reverse_timer <= 0.0:
				_stuck_timer = 0.0
				_stuck_ref_xz = rev_safe
				_carrier_bypass_end_z = 0.0
				var replan_goal := _get_carrier_pickup_xz() if (_nav_dest_idx == 0 and _carrier != null and is_instance_valid(_carrier)) else _nav_target_xz
				_plan_shallow_route(replan_goal)
		return false

	if cur.distance_to(_stuck_ref_xz) >= 1.0:
		_stuck_ref_xz = cur
		_stuck_timer = 0.0
	else:
		_stuck_timer += dt
		if _stuck_timer >= 3.5:
			_stuck_timer = 0.0
			_stuck_ref_xz = cur
			_stuck_reverse_timer = 1.35
			_stuck_reverse_steer = 0.75 if _steer_angle <= 0.0 else -0.75
			_carrier_bypass_end_z = 0.0
			return false

	var wp := _nav_route[clampi(_nav_wp_idx, 0, _nav_route.size() - 1)]
	var to_wp := wp - cur
	var dist := to_wp.length()
	var is_last := (_nav_wp_idx >= _nav_route.size() - 1)
	var reach_r := final_reach_r if is_last else (4.5 if _nav_dest_idx == 0 else 9.0)
	if dist < reach_r:
		_nav_wp_idx += 1
		if _nav_wp_idx >= _nav_route.size():
			return true
		wp = _nav_route[_nav_wp_idx]
		to_wp = wp - cur
		dist = to_wp.length()
		is_last = (_nav_wp_idx >= _nav_route.size() - 1)

	var spd_cap := maxf(cruise_mps, max_chase_mps)
	var use_carrier_ff := (_nav_dest_idx == 0 and carrier_vel_xz.length_squared() > 0.04 and (is_last or dist < 120.0))
	var desired_yaw := atan2(-to_wp.x, -to_wp.y)
	var desired_spd := spd_cap

	if use_carrier_ff:
		var close_spd := clampf(dist * 0.58, 1.8, spd_cap) if (is_last and dist < 48.0) else spd_cap
		var to_dir := to_wp / maxf(dist, 0.001)
		var desired_vel := to_dir * close_spd + carrier_vel_xz
		var dvel_len := desired_vel.length()
		if dvel_len > spd_cap:
			desired_vel = desired_vel * (spd_cap / dvel_len)
			dvel_len = spd_cap
		if dvel_len > 0.25:
			desired_yaw = atan2(-desired_vel.x, -desired_vel.y)
		desired_spd = dvel_len
	else:
		if is_last and dist < 44.0:
			desired_spd = clampf(dist * 0.34, 2.8, spd_cap)
		elif _nav_dest_idx == 0 and not is_last and dist < 32.0:
			desired_spd = clampf(dist * 0.30, 3.8, 8.5)
		else:
			desired_spd = spd_cap

	var yaw_err := angle_difference(_yaw, desired_yaw)
	var abs_yaw_err := absf(yaw_err)
	if abs_yaw_err > 1.05:
		desired_spd = minf(desired_spd, maxf(carrier_vel_xz.length(), 2.4) if use_carrier_ff else 2.2)
	elif abs_yaw_err > 0.78:
		desired_spd *= 0.55 if use_carrier_ff else 0.48

	if _hydro != null:
		var ap_steer := _hydro.compute_pd_rudder(yaw_err, 1.65, 0.78)
		var ap_throttle := 0.0
		if abs_yaw_err > 1.05 and _hydro.surge_mps > 2.5 and not use_carrier_ff:
			ap_throttle = -0.45
		elif abs_yaw_err > 1.05 and not use_carrier_ff:
			ap_throttle = 0.14
		else:
			var spd_ratio := desired_spd / maxf(_hydro.max_fwd_mps, 1.0)
			var spd_err := desired_spd - _hydro.surge_mps
			ap_throttle = clampf(spd_ratio * spd_ratio + spd_err * 0.22, -0.55, 1.0)
			if abs_yaw_err > 0.65 and desired_spd > 1.5 and _hydro.surge_mps < 3.2:
				ap_throttle = maxf(ap_throttle, 0.24)
		_active_throttle = ap_throttle
		var wave_orb_slope := Vector4.ZERO
		var yaw_broach := 0.0
		var bow_enc := 0.0
		if _has_ocean_wave_forces:
			var wf: Dictionary = _ocean_physics.sample_vessel_wave_forces_4pt(cur, fwd2, right2, 3.4, 1.25)
			wave_orb_slope = Vector4(float(wf["orb_vx"]), float(wf["orb_vz"]), float(wf["slope_x"]), float(wf["slope_z"]))
			yaw_broach = float(wf["yaw_broach_torque"])
			bow_enc = float(wf["bow_encounter"])
		elif _has_ocean_orb_slope:
			wave_orb_slope = _ocean_physics.sample_wave_orbital_and_slope(cur.x, cur.y)
		var calm_factor: float = float(_ocean_physics.get_ocean_calm_factor(cur.x, cur.y)) if _has_ocean_calm else 1.0
		_bow_encounter = bow_enc
		var disable_env: bool = (_nav_dest_idx == 0 and is_last and dist < 38.0) or (is_last and dist < 24.0)
		var wind_vel_xz: Vector2 = (GameState.wind_dir_xz * (GameState.wind_speed_kmh * GameState.KMH_TO_MPS)) if GameState != null else Vector2.ZERO
		var wave_h_norm: float = clampf(GameState.wave_height / 2.2, 0.0, 2.0) if GameState != null else -1.0
		_hydro.set_external_wind_wave(wind_vel_xz, yaw_broach, bow_enc, disable_env, wave_h_norm)
		_hydro.step(dt, ap_throttle, ap_steer, fwd2, right2, wave_orb_slope, _bow_slam_factor, calm_factor)
		if abs_yaw_err > 1.05 and not use_carrier_ff:
			var pivot_r := clampf(yaw_err * 1.60, -1.25, 1.25)
			_hydro.yaw_rate = move_toward(_hydro.yaw_rate, pivot_r, 3.4 * dt)
			_hydro.sway_mps *= exp(-3.5 * dt)
			_hydro.world_vel_xz = fwd2 * _hydro.surge_mps + right2 * _hydro.sway_mps
		# Smoothly damp sway_mps (always) & yaw_rate (once aligned) during final port-side hoist approach so can_hoist_now() stays 100% reliable!
		if _nav_dest_idx == 0 and is_last and dist < 24.0:
			var align_t := 1.0 - smoothstep(6.0, 24.0, dist)
			var hdg_aligned := 1.0 - smoothstep(0.15, 0.55, absf(yaw_err))
			_hydro.sway_mps *= exp(-4.8 * align_t * dt)
			_hydro.damp_lateral_and_yaw(dt, 4.8 * align_t * hdg_aligned)
			_hydro.world_vel_xz = fwd2 * _hydro.surge_mps + right2 * _hydro.sway_mps
		_yaw = wrapf(_yaw + _hydro.yaw_rate * dt, -PI, PI)
		_speed_mps = _hydro.surge_mps
		_steer_angle = _hydro.get_rudder_norm()
		var next_p := cur + _hydro.world_vel_xz * dt
		var safe_p := _resolve_obstacle_avoidance(cur, next_p)
		global_position.x = safe_p.x
		global_position.z = safe_p.y
	else:
		_steer_angle = clampf(-yaw_err * 1.45, -1.0, 1.0)
		_yaw = wrapf(_yaw + clampf(yaw_err, -1.95 * dt, 1.95 * dt), -PI, PI)
		_speed_mps = move_toward(_speed_mps, desired_spd, (10.5 if use_carrier_ff else 8.6) * dt)
		var next_p := cur + fwd2 * _speed_mps * dt
		var safe_p := _resolve_obstacle_avoidance(cur, next_p)
		global_position.x = safe_p.x
		global_position.z = safe_p.y
	return false


func _finish_coxswain_arrival() -> void:
	var arrived_name := _nav_dest_name if not _nav_dest_name.is_empty() else "điểm đến"
	_reset_stuck_tracker()
	_carrier_bypass_end_z = 0.0
	_steer_angle = 0.0
	_active_throttle = 0.0
	_nav_route.clear()
	_nav_wp_idx = 0
	if _nav_dest_idx == 0 and _carrier != null and is_instance_valid(_carrier):
		_yaw = _carrier.global_rotation.y
		var cvel := _get_carrier_world_velocity()
		var c_fwd2 := Vector2(-sin(_yaw), -cos(_yaw))
		_speed_mps = clampf(Vector2(cvel.x, cvel.z).dot(c_fwd2), 0.0, MAX_FORWARD_MPS)
		if _hydro != null:
			_hydro.reset_motion(false)
			_hydro.surge_mps = _speed_mps
			_hydro.world_vel_xz = c_fwd2 * _speed_mps
	else:
		_speed_mps = 0.0
		if _hydro != null:
			_hydro.reset_motion(false)
	if _game_state != null and bool(_game_state.gps_active):
		var gpos: Vector3 = _game_state.gps_target
		if Vector2(gpos.x, gpos.z).distance_to(Vector2(global_position.x, global_position.z)) < 24.0:
			_game_state.call("clear_gps_pin")
	_set_drive_mode(DriveMode.COXSWAIN_IDLE)
	chauffeur_arrived.emit(arrived_name)
	if _nav_dest_idx == 0:
		rhib_announcement.emit("[XUỒNG %s] Thủy thủ: 'Đã áp sát %s tàu %s an toàn thưa Thủ Trưởng! Có thể cẩu xuồng lên tàu hoặc chọn điểm tiếp theo.'" % [rhib_callsign, _get_davit_side_label(), carrier_callsign])
	else:
		rhib_announcement.emit("[XUỒNG %s] Thủy thủ: 'Đã cập điểm %s thưa Thủ Trưởng! Mời Thủ Trưởng lên bờ hoặc chọn hải trình tiếp theo.'" % [rhib_callsign, arrived_name])


func _resolve_obstacle_avoidance(prev_xz: Vector2, next_xz: Vector2) -> Vector2:
	var p := next_xz
	var collided := false

	# 1. Truong Sa Lon shallow-draft shoreline (t_min = 1.095, depth ~= -0.26m; preserve SW Fishing Lock!)
	var in_lock := p.x >= -278.0 and p.x <= -155.0 and p.y >= -115.5 and p.y <= -49.0
	if _ocean_physics != null and not in_lock:
		var island_t: float = _ocean_physics.get_normalized_island_t(p.x, p.y)
		if island_t < 1.095:
			var island_c: Vector2 = _ocean_physics.ISLAND_CENTER
			var rel := p - island_c
			if rel.length_squared() < 1.0:
				rel = Vector2(0.0, 1.0)
			var ang := atan2(rel.y, rel.x)
			var min_r: float = _ocean_physics.truong_sa_shore_radius(ang) * 1.0955
			p = island_c + rel.normalized() * min_r
			collided = true

	# 2. Tight pier & breakwater collision boxes matching OceanPhysics shallow RHIB clearance
	p = _push_out_rect(p, 7.6, 252.4, -14.8, 8.4)
	p = _push_out_rect(p, 139.6, 160.4, 6.0, 102.5)
	p = _push_out_rect(p, 207.6, 228.5, 6.0, 110.5)
	p = _push_out_rect(p, 247.6, 356.5, -16.5, 16.5)
	p = _push_out_rect(p, 289.5, 316.5, 14.0, 98.5)
	p = _push_out_rect(p, 343.5, 364.5, -16.5, 126.5)
	p = _push_out_rect(p, 319.5, 364.5, 107.5, 126.5)
	# Flagship Approach Trestle [354..402, -10..4] & Relocated Outer Deepwater Frigate Pier HQ-179 [402..420, -10..150] (2.4m pad matching OceanPhysics)
	p = _push_out_rect(p, 351.6, 404.4, -12.4, 6.4)
	p = _push_out_rect(p, 399.6, 422.4, -12.4, 152.4)
	p = _push_out_rect(p, 3.5, 24.5, -110.5, -7.5)
	p = _push_out_rect(p, -112.4, -14.5, -50.4, -29.6)
	p = _push_out_rect(p, -19.3, -7.1, -38.9, -22.6)     # East Express Floating Pier [-16.9..-9.5, -36.5..-25.0]
	p = _push_out_rect(p, -76.4, -35.6, -58.4, -47.0)
	p = _push_out_rect(p, -31.4, -16.6, -110.4, -46.0)
	# SW Fishing Lock breakwaters & quays (26m West mouth open at x=-285, z in [-88.5..-67.5]!)
	p = _push_out_rect(p, -281.5, -242.5, -141.5, -124.5)
	p = _push_out_rect(p, -293.5, -276.5, -141.5, -88.5)
	p = _push_out_rect(p, -293.5, -276.5, -67.5, -45.5)
	p = _push_out_rect(p, -293.5, -139.5, -50.5, -33.5)
	p = _push_out_rect(p, -156.5, -139.5, -120.5, -45.5)
	p = _push_out_rect(p, -247.5, -145.5, -140.5, -115.5)
	p = _push_out_rect(p, -214.8, -205.2, -118.0, -72.5)

	# 3. All 6 Offshore Islands (shallow-draft landing clearance matching OceanPhysics.OFFSHORE_OBSTACLES_RHIB, zero-alloc!)
	for isl: Vector4 in SAT_ISLAND_ELLIPSES:
		var ic := Vector2(isl.x, isl.y)
		var irx: float = isl.z
		var irz: float = isl.w
		var d := p - ic
		var norm_e := Vector2(d.x / irx, d.y / irz)
		var el := norm_e.length()
		if el < 1.0 and el > 0.0001:
			var push_n := norm_e / el
			p = ic + Vector2(push_n.x * irx, push_n.y * irz)
			collided = true
	p = _push_out_rect(p, -726.8, -713.2, -1604.5, -1577.2)
	p = _push_out_rect(p, 1313.2, 1326.8, 376.5, 404.2)
	p = _push_out_rect(p, -1356.8, -1343.2, -239.0, -211.5)

	# 4. DK1/15 pilings: Block A R = 19.5m (West boat landing!) + Block B R = 13.5m
	var dk_a_rel := p - DK1_BLOCK_A_CENTER
	var dk_a_dist := dk_a_rel.length()
	if dk_a_dist < 19.5 and dk_a_dist > 0.001:
		p = DK1_BLOCK_A_CENTER + (dk_a_rel / dk_a_dist) * 19.5
		collided = true
	var dk_b_rel := p - DK1_BLOCK_B_CENTER
	var dk_b_dist := dk_b_rel.length()
	if dk_b_dist < 13.5 and dk_b_dist > 0.001:
		p = DK1_BLOCK_B_CENTER + (dk_b_rel / dk_b_dist) * 13.5
		collided = true

	# 4b. Oil Rig Dai Hung-TS pilings (R = 24.0m -> X=196, 7.2m off Boat Landing), FSO (R = 62.0m), SPM Buoy (R = 12.0m) & dynamic PSV (R = 14.0m)
	var rig_rel := p - OIL_RIG_CENTER
	var rig_dist := rig_rel.length()
	if rig_dist < 24.0:
		var rig_n := (rig_rel / rig_dist) if rig_dist > 0.001 else Vector2(-1.0, 0.0)
		p = OIL_RIG_CENTER + rig_n * 24.0
		collided = true
	var fso_rel := p - FSO_CENTER
	var fso_dist := fso_rel.length()
	if fso_dist < 62.0:
		var fso_n := (fso_rel / fso_dist) if fso_dist > 0.001 else Vector2(-1.0, 0.0)
		p = FSO_CENTER + fso_n * 62.0
		collided = true
	var spm_rel := p - FSO_SPM_CENTER
	var spm_dist := spm_rel.length()
	if spm_dist < 12.0:
		var spm_n := (spm_rel / spm_dist) if spm_dist > 0.001 else Vector2(-1.0, 0.0)
		p = FSO_SPM_CENTER + spm_n * 12.0
		collided = true
	var psv_xz := _get_psv_xz()
	if is_finite(psv_xz.x):
		# Capsule push-out for 62.0m x 13.5m PSV hull (seg_half=24.25m, half_beam=6.75m + 2.4m RHIB margin = 9.15m)
		var psv_fwd := Vector2(0.0, -1.0)
		if _cached_psv != null and is_instance_valid(_cached_psv):
			var psv_b := -_cached_psv.global_transform.basis.z
			var pf2 := Vector2(psv_b.x, psv_b.z)
			if pf2.length_squared() > 1e-6:
				psv_fwd = pf2.normalized()
		var psv_rel := p - psv_xz
		var psv_proj := clampf(psv_rel.dot(psv_fwd), -24.25, 24.25)
		var psv_closest := psv_xz + psv_fwd * psv_proj
		var psv_diff := p - psv_closest
		var psv_dist := psv_diff.length()
		if psv_dist < 9.15:
			var psv_n := (psv_diff / psv_dist) if psv_dist > 0.001 else Vector2(-psv_fwd.y, psv_fwd.x)
			p = psv_closest + psv_n * 9.20
			collided = true

	# Shared ship-to-ship collision avoidance via OceanPhysics Contract #1 (keeps davit pickup clear!)
	if _ocean_physics != null and _ocean_physics.has_method("push_out_other_ships"):
		var ship_p: Vector2 = _ocean_physics.push_out_other_ships(ship_collision_id, p, 1.85)
		if ship_p.distance_squared_to(p) > 0.0001:
			p = ship_p
			collided = true

	# 5. Keep RHIB smoothly outside parent carrier hull (dynamic beam for CSB 8002 & CSB 8005!)
	if _carrier != null and is_instance_valid(_carrier):
		var c_hb_v: Variant = _carrier.get("HALF_BEAM_M")
		var c_excl_x: float = (float(c_hb_v) if c_hb_v != null else 6.25) + 1.35
		var c_loc := _carrier.to_local(Vector3(p.x, _carrier.global_position.y, p.y))
		if absf(c_loc.x) < c_excl_x and absf(c_loc.z) < 42.5:
			var pushed_loc := _push_out_rect(Vector2(c_loc.x, c_loc.z), -c_excl_x, c_excl_x, -42.5, 42.5)
			var w3 := _carrier.to_global(Vector3(pushed_loc.x, 0.0, pushed_loc.y))
			p = Vector2(w3.x, w3.z)
			collided = true

	# 6. [H4] Outer archipelago world boundary raised to 6800m matching carrier CSB 8002 deep ocean envelope
	var world_r := p.length()
	if world_r > 6800.0:
		p = p * (6800.0 / world_r)
		collided = true

	if collided or p.distance_squared_to(next_xz) > 0.002:
		var move_len := p.distance_to(prev_xz)
		_speed_mps *= 0.65 if move_len < 0.01 else 0.92
		if _hydro != null:
			_hydro.sway_mps *= 0.45
			_hydro.yaw_rate *= 0.55
			_hydro.surge_mps = _speed_mps
			var f_c := Vector2(-sin(_yaw), -cos(_yaw))
			var r_c := Vector2(cos(_yaw), -sin(_yaw))
			_hydro.world_vel_xz = f_c * _hydro.surge_mps + r_c * _hydro.sway_mps
	return p


static func _push_out_rect(p: Vector2, x0: float, x1: float, z0: float, z1: float) -> Vector2:
	if p.x > x0 and p.x < x1 and p.y > z0 and p.y < z1:
		var d_left := p.x - x0
		var d_right := x1 - p.x
		var d_north := p.y - z0
		var d_south := z1 - p.y
		var m := minf(minf(d_left, d_right), minf(d_north, d_south))
		if m == d_left:
			return Vector2(x0, p.y)
		elif m == d_right:
			return Vector2(x1, p.y)
		elif m == d_north:
			return Vector2(p.x, z0)
		else:
			return Vector2(p.x, z1)
	return p


func _sync_buoyancy_and_wake(delta: float) -> void:
	var dt := minf(delta, 0.05)
	var wx := global_position.x
	var wz := global_position.z
	var fwd := Vector3(-sin(_yaw), 0.0, -cos(_yaw))
	var right := Vector3(cos(_yaw), 0.0, -sin(_yaw))
	var fwd2 := Vector2(fwd.x, fwd.z)
	var right2 := Vector2(right.x, right.z)

	var b4 := Vector4.ZERO
	if _ocean_physics != null:
		b4 = _ocean_physics.sample_vessel_buoyancy_4pt(Vector2(wx, wz), fwd2, right2, 3.4, 1.25)
	var calm_factor: float = float(_ocean_physics.get_ocean_calm_factor(wx, wz)) if _has_ocean_calm else 1.0
	var target_wy: float = b4.x
	var wave_pitch: float = clampf(b4.y * 0.90, -0.32, 0.34)
	var wave_roll: float = clampf(b4.z * 0.86, -0.32, 0.32)
	if OceanPhysics != null:
		var beam_dot: float = absf(right2.dot(OceanPhysics.wind_dir))
		if beam_dot > 0.65:
			var beam_t: float = clampf((beam_dot - 0.65) / 0.35, 0.0, 1.0)
			wave_roll = clampf(wave_roll * (1.0 + 0.24 * beam_t), -0.36, 0.36)
	var bow_wave_y: float = b4.w

	var wave_h: float = float(_game_state.wave_height) if _game_state != null else 0.62
	var speed_norm := clampf(absf(_speed_mps) / MAX_FORWARD_MPS, 0.0, 1.0)
	var fwd_norm := clampf(_speed_mps / MAX_FORWARD_MPS, -0.3, 1.0)
	var crest_diff := maxf(0.0, bow_wave_y - target_wy)
	_head_sea_chop = lerpf(_head_sea_chop, crest_diff * maxf(fwd_norm, 0.0), clampf(dt * 4.5, 0.0, 1.0))

	# Authentic 7.6m RHIB wave crest hop (airborne skip off steep open-sea crests at > 7 m/s!)
	var crest_hop := 0.0
	if _speed_mps > 7.0 and calm_factor > 0.45 and wave_h > 0.50 and crest_diff > 0.14:
		var spd_excess := clampf((_speed_mps - 6.5) / (MAX_FORWARD_MPS - 6.5), 0.0, 1.15)
		var swell_scale := clampf((wave_h - 0.42) * 0.92, 0.15, 1.75)
		crest_hop = clampf(crest_diff * spd_excess * calm_factor * swell_scale * 1.45, 0.0, 1.05)
		if crest_hop > 0.12 and global_position.y < target_wy + 0.55:
			_heave_vel += crest_hop * 7.8 * dt

	var plane_lift := speed_norm * speed_norm * 0.24 + crest_diff * speed_norm * 0.18 + crest_hop * 0.38
	var target_y := target_wy + plane_lift
	var water_clearance := global_position.y - target_y

	if water_clearance > 0.18:
		# Airborne crest-hop ballistic gravity phase
		_heave_vel -= 9.8 * dt
		_heave_vel *= (1.0 - minf(0.65 * dt, 0.1))
		_airborne_height = maxf(_airborne_height, water_clearance)
		_was_airborne = true
	else:
		# Water contact: 2nd-order cushioned spring-damper heave + bow slam splashdown detection
		var heave_k := 26.0 + speed_norm * 14.0
		var heave_c := 7.8 + speed_norm * 2.2
		_heave_vel += ((target_y - global_position.y) * heave_k - _heave_vel * heave_c) * dt
		if _was_airborne or (_heave_vel < -1.25 and _speed_mps > 5.5 and crest_diff > 0.12):
			var splash_impact := clampf(_airborne_height * 1.65 + maxf(0.0, -_heave_vel) * 0.32, 0.0, 1.65)
			if splash_impact > 0.28:
				_slam_burst_timer = maxf(_slam_burst_timer, clampf(0.28 + splash_impact * 0.38, 0.28, 0.75))
				_bow_slam_factor = maxf(_bow_slam_factor, clampf(splash_impact * 0.95, 0.0, 1.5))
			_was_airborne = false
			_airborne_height = 0.0

	global_position.y = clampf(global_position.y + _heave_vel * dt, target_wy - 0.85, target_wy + 2.40)

	# Decay bow slam burst & continuous head-sea slam factor
	if _slam_burst_timer > 0.0:
		_slam_burst_timer = maxf(0.0, _slam_burst_timer - dt)
	var raw_slam := clampf(crest_diff * maxf(fwd_norm, 0.0) * 1.15, 0.0, 1.4)
	_bow_slam_factor = lerpf(_bow_slam_factor, raw_slam, clampf(dt * 3.8, 0.0, 1.0))

	# Planing trim + deep inward bank (14-22 deg from ShipHydrodynamics3DOF, roll clamped +-0.42 rad!)
	var planing_pitch := fwd_norm * (0.110 + speed_norm * 0.055) + crest_hop * 0.16 + clampf(_airborne_height * 0.12, 0.0, 0.16)
	var turn_bank: float = _hydro.target_turn_heel_rad if _hydro != null else (-_steer_angle * fwd_norm * 0.24)
	var target_pitch := clampf(wave_pitch + planing_pitch, -0.34, 0.44)
	var target_roll := clampf(wave_roll + turn_bank, -0.42, 0.42)

	var ang_k := 24.0 + speed_norm * 10.0
	var ang_c := 7.0 + speed_norm * 1.8
	_pitch_vel += ((target_pitch - _pitch_rad) * ang_k - _pitch_vel * ang_c) * dt
	_roll_vel += ((target_roll - _roll_rad) * ang_k - _roll_vel * ang_c) * dt
	_pitch_rad = clampf(_pitch_rad + _pitch_vel * dt, -0.40, 0.46)
	_roll_rad = clampf(_roll_rad + _roll_vel * dt, -0.42, 0.42)

	rotation.y = _yaw
	if _hull_root != null:
		_hull_root.rotation.x = _pitch_rad
		_hull_root.rotation.z = _roll_rad

	# Persistent World-Space Curved Wake Trail (1 DC moving in water, 0 DC stowed/idle, zero GameState.aux_* overwrite!)
	var in_water: bool = (_rhib_state == RhibState.DEPLOYED_WATER)
	var drift_rad: float = _hydro.drift_angle_rad if _hydro != null else 0.0
	var prop_wash_pwr := maxf(_hydro.prop_wash_strength if _hydro != null else 0.0, absf(_active_throttle))
	if _curved_wake != null and is_instance_valid(_curved_wake):
		if not in_water:
			if _curved_wake.visible:
				_curved_wake.clear_trail()
		else:
			var stern_world_xz := Vector2(wx - fwd2.x * 3.7, wz - fwd2.y * 3.7)
			_curved_wake.update_trail(dt, stern_world_xz, fwd2, right2, _speed_mps, drift_rad, prop_wash_pwr, true)

	# Fast-Planing 3D Bow Wave + Hull Collars + 2-Tier Spray (0 DC stowed/lowering/hoisting!)
	var fwd_speed_norm := clampf(maxf(_speed_mps, 0.0) / MAX_FORWARD_MPS, 0.0, 1.0)
	var landing_slap := maxf(0.0, -_heave_vel) * 0.28 * fwd_speed_norm
	if _bow_wave_vfx != null and is_instance_valid(_bow_wave_vfx):
		var vfx_slam := 0.0
		if _speed_mps >= 0.0:
			var wave_chop := fwd_speed_norm * maxf(0.0, wave_h - 0.50) * 0.42
			var burst_boost := 0.65 if _slam_burst_timer > 0.0 else 0.0
			var enc_boost := 0.0
			if in_water and _speed_mps > 1.0 and _bow_encounter > 0.55:
				enc_boost = clampf((_bow_encounter - 0.55) / 0.45, 0.0, 1.0) * clampf(fwd_speed_norm, 0.25, 1.0) * 0.55
			vfx_slam = clampf(_bow_slam_factor * 1.15 + landing_slap * 1.25 + wave_chop + burst_boost + enc_boost, 0.0, 1.5)
		var h_bow: float = b4.w
		var h_stern: float = b4.w - tan(clampf(b4.y, -1.2, 1.2)) * 6.8
		var h_mid: float = 2.0 * b4.x - 0.5 * (h_bow + h_stern)
		var wave_roll_slope: float = tan(clampf(b4.z, -1.2, 1.2))
		var fwd_n: Vector2 = fwd2.normalized() if fwd2.length_squared() > 1e-6 else Vector2(0.0, -1.0)
		var vfx_bow_enc: float = 0.5
		if OceanPhysics != null and OceanPhysics.wind_dir.length_squared() > 1e-6:
			vfx_bow_enc = clampf(0.5 - 0.5 * fwd_n.dot(OceanPhysics.wind_dir), 0.0, 1.0)
		var hull_y: float = global_position.y
		var pitch_sin: float = sin(_pitch_rad)
		var bow_world_y: float = hull_y + 3.4 * pitch_sin
		var stern_world_y: float = hull_y - 3.4 * pitch_sin
		var bow_submerge: float = maxf(0.0, h_bow - bow_world_y) if in_water else 0.0
		var wind_side_signed: float = right2.dot(GameState.wind_dir_xz) if GameState != null else 0.0
		var vfx_clearance: float = maxf(0.0, maxf(_airborne_height, global_position.y - target_wy))
		var roll_slope_local: float = clampf(wave_roll_slope - sin(_roll_rad), -0.45, 0.45)
		var hull_wave_profile: Vector4 = Vector4.ZERO
		if in_water:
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
			vfx_slam,
			in_water,
			vfx_bow_enc,
			bow_submerge,
			wind_side_signed,
			vfx_clearance,
			hull_wave_profile
		)


func _update_animated_parts(delta: float) -> void:
	var spd_ratio := clampf(absf(_speed_mps) / MAX_FORWARD_MPS, 0.0, 1.0)
	var fwd_ratio := clampf(_speed_mps / MAX_FORWARD_MPS, 0.0, 1.0)
	var rud_norm: float = _hydro.get_rudder_norm() if _hydro != null else _steer_angle
	var prop_wash_pwr := maxf(_hydro.prop_wash_strength if _hydro != null else 0.0, absf(_active_throttle))

	# 1. Twin articulated outboard motors pivot physically with steering (+rud_norm * 0.50 -> Newton's 3rd law!)
	_update_outboard_transforms(rud_norm, spd_ratio)

	# 2. Unshaded flashing patrol strobe beacon on A-frame mast (0 dynamic lights!)
	if _beacon_mi != null:
		var pulse := false
		if _beacon_enabled and is_deployed():
			var cyc := fmod(_anim_t * 2.5, 1.0)
			pulse = (cyc < 0.16 or (cyc > 0.26 and cyc < 0.44))
		_beacon_mi.visible = pulse

	# 3. Compact High-Speed Roostertail Plume behind twin outboards (0 DC unless DEPLOYED_WATER & moving!)
	if _roostertail_mi != null and _roostertail_mat != null:
		var target_rt := 0.0
		if is_deployed() and _speed_mps > -0.25:
			target_rt = clampf(fwd_ratio * 0.85 + maxf(_active_throttle, 0.0) * 0.35 + prop_wash_pwr * 0.15 - 0.12, 0.0, 1.0)
		_roostertail_intensity = lerpf(_roostertail_intensity, target_rt, clampf(delta * 6.8, 0.0, 1.0))
		var show_rt := is_deployed() and _roostertail_intensity > 0.04
		_roostertail_mi.visible = show_rt
		if show_rt:
			_roostertail_scroll = fposmod(_roostertail_scroll + delta * (1.25 + absf(_speed_mps) * 0.28 + prop_wash_pwr * 1.4), 100.0)
			var rt_right2 := Vector2(cos(_yaw), -sin(_yaw))
			var rt_wind_side: float = rt_right2.dot(GameState.wind_dir_xz) if GameState != null else 0.0
			var rt_wind_str: float = GameState.wind_strength if GameState != null else 0.45
			var rt_cross_tilt: float = clampf(rt_wind_side * rt_wind_str * 0.16, -0.28, 0.28)
			_roostertail_mi.rotation.y = rud_norm * 0.50 * 1.05 + rt_cross_tilt * 0.45
			_roostertail_mi.rotation.z = -rt_cross_tilt
			var rt_w := lerpf(0.60, 1.12, _roostertail_intensity)
			var rt_h := lerpf(0.30, 1.25, _roostertail_intensity)
			var rt_l := lerpf(0.42, 1.35, _roostertail_intensity)
			_roostertail_mi.scale = Vector3(rt_w, rt_h, rt_l)
			_roostertail_mat.set_shader_parameter(PARAM_RT_INTENSITY, _roostertail_intensity)
			_roostertail_mat.set_shader_parameter(PARAM_RT_SCROLL, _roostertail_scroll)
			var rt_day_f: float = float(_game_state.day_factor) if _game_state != null else 0.85
			var rt_sun_c: Color = _game_state.light_color if _game_state != null else Color(1.0, 0.92, 0.78)
			var rt_storm_f: float = float(_game_state.storm_factor) if _game_state != null else 0.0
			_roostertail_mat.set_shader_parameter(PARAM_RT_DAY_FACTOR, rt_day_f)
			_roostertail_mat.set_shader_parameter(PARAM_RT_SUN_COLOR, rt_sun_c)
			_roostertail_mat.set_shader_parameter(PARAM_RT_STORM_FACTOR, rt_storm_f)

	# 4. Animate Coxswain & Seated Commander rigs (zero alloc!)
	var blend := clampf(delta * 10.0, 0.0, 1.0)
	if _npc_coxswain != null and _npc_coxswain.visible and not _coxswain_rig.is_empty():
		HumanoidRigHelper.apply_pose(_coxswain_rig, "steer_wheel", _anim_t, 1.0, blend, 0.0, rud_norm * 0.22, -0.02, -rud_norm * 0.58, 0.46, delta)
	if _seated_commander != null and _seated_commander.visible and not _seated_commander_rig.is_empty():
		if is_chauffeur_mode():
			HumanoidRigHelper.apply_pose(_seated_commander_rig, "sit_chair", _anim_t, 1.0, blend, 0.0, sin(_anim_t * 0.42) * 0.32, 0.0, 0.0, 0.48, delta)
		else:
			HumanoidRigHelper.apply_pose(_seated_commander_rig, "steer_wheel", _anim_t, 1.0, blend, 0.0, rud_norm * 0.22, -0.02, -rud_norm * 0.58, 0.46, delta)


func _update_cameras(delta: float) -> void:
	if _chase_pivot == null or not _is_controlling:
		return
	var is_user_looking := _rmb_looking or (_game_state != null and bool(_game_state.get("touch_look_active")))
	if _game_state == null or not _game_state.is_gameplay_input_blocked():
		var kb_cam := float(Input.is_key_pressed(KEY_R)) - float(Input.is_key_pressed(KEY_Q))
		if absf(kb_cam) > 0.01:
			_cam_idle_timer = 0.0
			is_user_looking = true
			if _camera_mode == 1:
				_helm_look_yaw = wrapf(_helm_look_yaw - kb_cam * 2.0 * delta, -PI, PI) if is_chauffeur_mode() else clampf(_helm_look_yaw - kb_cam * 1.9 * delta, -1.35, 1.35)
			else:
				_orbit_yaw = wrapf(_orbit_yaw - kb_cam * 2.1 * delta, -PI, PI)

	if _camera_mode == 1:
		_cam_idle_timer = 0.0
		if _helm_cam != null:
			_helm_cam.rotation = Vector3(_helm_look_pitch, _helm_look_yaw, 0.0)
		return

	if is_user_looking:
		_cam_idle_timer = 0.0
	else:
		_cam_idle_timer += delta

	# PLAYER_DRIVE auto-recenter behind stern after 1.35s idle; COXSWAIN mode stays 360-deg free orbit!
	var moving_or_steering := (absf(_speed_mps) > 0.4) or (absf(_steer_angle) > 0.04) or (absf(_touch_steer) > 0.04)
	if not is_chauffeur_mode() and not is_user_looking and _cam_idle_timer > 1.35 and moving_or_steering:
		_orbit_yaw = lerp_angle(_orbit_yaw, 0.0, clampf(delta * 3.0, 0.0, 1.0))
		_orbit_pitch = lerpf(_orbit_pitch, -0.20, clampf(delta * 2.2, 0.0, 1.0))

	_cam_follow_yaw = lerp_angle(_cam_follow_yaw, _yaw, clampf(delta * 5.2, 0.0, 1.0))
	var yaw_lag := angle_difference(_yaw, _cam_follow_yaw)
	_chase_pivot.rotation.y = wrapf(yaw_lag + _orbit_yaw, -PI, PI)
	_chase_pivot.rotation.x = clampf(_orbit_pitch, -0.62, 0.24)


func _set_drive_mode(new_mode: int) -> void:
	if _drive_mode == new_mode:
		_sync_occupant_rigs()
		return
	_drive_mode = new_mode
	_sync_occupant_rigs()
	drive_mode_changed.emit(_drive_mode)


func _apply_active_camera() -> void:
	if not _is_controlling:
		if _chase_cam != null:
			_chase_cam.current = false
		if _helm_cam != null:
			_helm_cam.current = false
		_sync_occupant_rigs()
		return
	if _chase_cam != null:
		_chase_cam.current = (_camera_mode == 0)
	if _helm_cam != null:
		_helm_cam.current = (_camera_mode == 1)
	_sync_occupant_rigs()


# ==============================================================================
# COXSWAIN / CHAUFFEUR PUBLIC API (100% Parity with CommanderJeep!)
# ==============================================================================
func is_chauffeur_mode() -> bool:
	return _drive_mode == DriveMode.COXSWAIN_IDLE or _drive_mode == DriveMode.COXSWAIN_DRIVING


func enter_chauffeur_mode(player: Node3D) -> void:
	if not is_deployed():
		return
	if is_sar_sortie_active():
		abort_sar_pickup_sortie()
	_player_ref = player
	_is_controlling = true
	_gps_autopilot = false
	_rth_autopilot = false
	_mainland_recheck_timer = 0.0
	_nav_route.clear()
	_nav_wp_idx = 0
	_nav_dest_idx = -1
	_nav_dest_name = ""
	_carrier_bypass_end_z = 0.0
	_reset_stuck_tracker()
	_camera_mode = 0
	_touch_move = Vector2.ZERO
	_touch_steer = 0.0
	_touch_gas_pedal = 0.0
	_touch_brake_pedal = 0.0
	_orbit_yaw = 0.42
	_orbit_pitch = -0.18
	_helm_look_yaw = 0.0
	_helm_look_pitch = -0.04
	_cam_idle_timer = 0.0
	_cam_follow_yaw = _yaw
	var vp := get_viewport()
	if vp != null:
		_prev_camera = vp.get_camera_3d()

	_sync_collider_and_visual_modes()
	_set_drive_mode(DriveMode.COXSWAIN_IDLE)
	_apply_active_camera()

	if _game_state != null and bool(_game_state.gps_active):
		var gpos: Vector3 = _game_state.gps_target
		var glbl: String = str(_game_state.gps_label) if not str(_game_state.gps_label).is_empty() else "Điểm GPS đã ghim"
		set_chauffeur_destination(gpos, glbl, -1)
		return
	rhib_announcement.emit("[XUỒNG CSB 8002-01] Thủy thủ Hải quân: 'Mời Thủ Trưởng chọn điểm đến bên dưới hoặc ghim GPS trên bản đồ!'")


func exit_chauffeur_mode() -> Vector3:
	return exit_vehicle()


func _resolve_mainland_port_berth(target_xz: Vector2, force_check: bool = false) -> Vector2:
	if not force_check and target_xz.distance_squared_to(MAINLAND_PORT_BERTH_XZ) > 14.0 * 14.0:
		return target_xz
	var op: Node = _ocean_physics if _ocean_physics != null else (get_node_or_null("/root/OceanPhysics") if is_inside_tree() else null)
	if op == null or not op.has_method("push_out_other_ships"):
		return target_xz
	var pushed_main: Vector2 = op.call("push_out_other_ships", ship_collision_id, MAINLAND_PORT_BERTH_XZ, 2.5)
	if pushed_main.distance_to(MAINLAND_PORT_BERTH_XZ) <= 1.5:
		return MAINLAND_PORT_BERTH_XZ if force_check else target_xz
	# HQ-571 occupies main berth (-56, -28) -> check Express Pontoon (-22, -28) & its front approach (-22, -24)
	var pushed_exp: Vector2 = op.call("push_out_other_ships", ship_collision_id, MAINLAND_EXPRESS_BERTH_XZ, 2.5)
	var pushed_exp_app: Vector2 = op.call("push_out_other_ships", ship_collision_id, MAINLAND_EXPRESS_APPROACH_XZ, 2.5)
	if pushed_exp.distance_to(MAINLAND_EXPRESS_BERTH_XZ) <= 1.5 and pushed_exp_app.distance_to(MAINLAND_EXPRESS_APPROACH_XZ) <= 1.5:
		return MAINLAND_EXPRESS_BERTH_XZ
	# Both main berth & Express Pontoon occupied -> fall back to clear West berth (-104, -28)
	return MAINLAND_WEST_BERTH_XZ


func _check_live_mainland_berth_replan(delta: float) -> void:
	var near_main := _nav_target_xz.distance_squared_to(MAINLAND_PORT_BERTH_XZ) <= 14.0 * 14.0
	var near_exp := _nav_target_xz.distance_squared_to(MAINLAND_EXPRESS_BERTH_XZ) < 4.0
	if not near_main and not near_exp:
		_mainland_recheck_timer = 0.0
		return
	var cur := Vector2(global_position.x, global_position.z)
	if cur.distance_squared_to(_nav_target_xz) > 75.0 * 75.0:
		return
	_mainland_recheck_timer += delta
	if _mainland_recheck_timer < 0.5:
		return
	_mainland_recheck_timer = 0.0
	var op: Node = _ocean_physics if _ocean_physics != null else (get_node_or_null("/root/OceanPhysics") if is_inside_tree() else null)
	if op == null or not op.has_method("push_out_other_ships"):
		return
	var blocked := false
	if near_main:
		var pm: Vector2 = op.call("push_out_other_ships", ship_collision_id, _nav_target_xz, 2.5)
		var pm0: Vector2 = op.call("push_out_other_ships", ship_collision_id, MAINLAND_PORT_BERTH_XZ, 2.5)
		blocked = pm.distance_to(_nav_target_xz) > 1.5 or pm0.distance_to(MAINLAND_PORT_BERTH_XZ) > 1.5
	elif near_exp:
		var pe: Vector2 = op.call("push_out_other_ships", ship_collision_id, MAINLAND_EXPRESS_BERTH_XZ, 2.5)
		var pea: Vector2 = op.call("push_out_other_ships", ship_collision_id, MAINLAND_EXPRESS_APPROACH_XZ, 2.5)
		blocked = pe.distance_to(MAINLAND_EXPRESS_BERTH_XZ) > 1.5 or pea.distance_to(MAINLAND_EXPRESS_APPROACH_XZ) > 1.5
	if blocked:
		var alt_berth := _resolve_mainland_port_berth(MAINLAND_PORT_BERTH_XZ, true)
		if alt_berth.distance_squared_to(_nav_target_xz) > 4.0:
			_nav_target_xz = alt_berth
			_plan_shallow_route(alt_berth)
			rhib_announcement.emit("[XUỒNG %s] Bến Cảng Khách đang có tàu neo -> tự động chuyển sang bến trống (%.0f, %.0f)!" % [rhib_callsign, alt_berth.x, alt_berth.y])


func drive_to_destination(idx: int) -> bool:
	if not is_deployed() or idx < 0 or idx >= CHAUFFEUR_DESTINATIONS.size():
		return false
	if not is_chauffeur_mode():
		_set_drive_mode(DriveMode.COXSWAIN_IDLE)
	var d: Dictionary = CHAUFFEUR_DESTINATIONS[idx]
	var dest_id := str(d.get("id", ""))
	var target_xz: Vector2 = _get_carrier_pickup_xz() if bool(d.get("dynamic_carrier", false)) else (d["pos_xz"] as Vector2)
	if dest_id == "mainland_port":
		var safe_berth := _resolve_mainland_port_berth(target_xz, true)
		if safe_berth.distance_squared_to(target_xz) > 4.0:
			rhib_announcement.emit("[XUỒNG %s] Tàu HQ-571 đang neo bến chính Cảng Khách -> tự động cập bến trống (%.0f, %.0f)!" % [rhib_callsign, safe_berth.x, safe_berth.y])
		target_xz = safe_berth
	var dname: String = ("Về Tàu %s" % carrier_callsign) if idx == 0 else str(d.get("name", "Điểm đến"))
	return set_chauffeur_destination(Vector3(target_xz.x, 0.0, target_xz.y), dname, idx)


func select_quick_destination(idx: int) -> bool:
	return drive_to_destination(idx)


func drive_to_gps() -> bool:
	if not is_deployed():
		return false
	if _game_state == null or not bool(_game_state.gps_active):
		gps_pin_needed.emit()
		rhib_announcement.emit("[XUỒNG %s] Chưa có điểm GPS! Hãy chạm chọn tọa độ trên Bản Đồ và bấm Ghim GPS." % rhib_callsign)
		return false
	var gp: Vector3 = _game_state.gps_target
	var glbl: String = str(_game_state.gps_label) if not str(_game_state.gps_label).is_empty() else "Điểm GPS đã ghim"
	if is_chauffeur_mode():
		return set_chauffeur_destination(gp, glbl, -1)
	_start_player_gps_autopilot(Vector2(gp.x, gp.z), glbl)
	return true


func set_chauffeur_destination(world_pos: Vector3, dest_name: String, dest_idx: int = -1) -> bool:
	if not is_deployed() or not is_chauffeur_mode():
		return false
	var is_mainland := (dest_idx >= 0 and dest_idx < CHAUFFEUR_DESTINATIONS.size() and str(CHAUFFEUR_DESTINATIONS[dest_idx].get("id", "")) == "mainland_port")
	var target_xz := _resolve_mainland_port_berth(Vector2(world_pos.x, world_pos.z), is_mainland)
	_nav_dest_idx = dest_idx
	_nav_dest_name = dest_name
	_nav_target_xz = target_xz
	_carrier_replan_timer = 0.0
	_mainland_recheck_timer = 0.0
	_gps_autopilot = false
	_rth_autopilot = false
	_rth_station_keeping = false
	_plan_shallow_route(target_xz)
	_set_drive_mode(DriveMode.COXSWAIN_DRIVING)
	rhib_announcement.emit("[XUỒNG %s] Thủy thủ Hải quân: 'Rõ thưa Thủ Trưởng! Xuất phát thẳng tiến tới %s!'" % [rhib_callsign, dest_name])
	return true


func _start_player_gps_autopilot(target_xz: Vector2, label: String) -> void:
	var safe_target := _resolve_mainland_port_berth(target_xz, false)
	_nav_dest_idx = -1
	_nav_dest_name = label
	_nav_target_xz = safe_target
	_rth_autopilot = false
	_rth_station_keeping = false
	_mainland_recheck_timer = 0.0
	_plan_shallow_route(safe_target)
	_gps_autopilot = true
	var final_wp := _nav_route[_nav_route.size() - 1] if not _nav_route.is_empty() else safe_target
	var tag := ("[%s] " % label) if not label.is_empty() else ""
	rhib_announcement.emit("[XUỒNG %s] Bắt đầu tự lái GPS %s(%.0f, %.0f)!" % [rhib_callsign, tag, final_wp.x, final_wp.y])


func command_return_to_mothership() -> void:
	if not is_deployed():
		return
	if is_chauffeur_mode():
		drive_to_destination(0)
	elif not _rth_autopilot:
		_start_return_mothership_autopilot()


func _start_return_mothership_autopilot() -> void:
	if not is_deployed():
		return
	var live_pickup := _get_carrier_pickup_xz()
	_gps_autopilot = false
	_rth_autopilot = true
	_rth_station_keeping = false
	_nav_dest_idx = 0
	_nav_dest_name = "Về Tàu %s" % carrier_callsign
	_nav_target_xz = live_pickup
	_carrier_replan_timer = 0.0
	_carrier_bypass_end_z = 0.0
	_mainland_recheck_timer = 0.0
	_plan_shallow_route(live_pickup)
	rhib_announcement.emit("[XUỒNG %s] Tự động quay về %s tàu %s (chạm lái/ga để hủy)!" % [rhib_callsign, _get_davit_side_label(), carrier_callsign])


func _plan_shallow_route(target_xz: Vector2) -> void:
	var cur := Vector2(global_position.x, global_position.z)
	var safe_target := _resolve_mainland_port_berth(target_xz, false)
	_nav_target_xz = safe_target
	var clamped_outer := safe_target.limit_length(6800.0)
	var route: Array[Vector2] = []
	if clamped_outer.length() > 5150.0:
		# [H4] Allow RHIB to pursue CSB 8002 all the way out to 6800m deep open ocean without 5200m clamp truncation
		if _ocean_physics != null and _ocean_physics.has_method("build_safe_marine_route") and cur.length() <= 5150.0:
			route = _ocean_physics.call("build_safe_marine_route", cur, clamped_outer.limit_length(5150.0), true, true)
			route.append(clamped_outer)
		else:
			route = [clamped_outer]
	elif _ocean_physics != null and _ocean_physics.has_method("build_safe_marine_route"):
		route = _ocean_physics.call("build_safe_marine_route", cur, clamped_outer, true, true)
	if route.is_empty():
		route = [clamped_outer]
	# When shifting across Mainland Port while HQ-571 is berthed, pull South first at cur.x, then cross at Z=-6.0 (0 hull clip!)
	var is_alt_mainland := (safe_target.distance_squared_to(MAINLAND_EXPRESS_BERTH_XZ) < 4.0 or safe_target.distance_squared_to(MAINLAND_WEST_BERTH_XZ) < 4.0)
	if is_alt_mainland and route.size() == 1 and cur.y < -8.0 and absf(cur.x - safe_target.x) > 18.0:
		route.insert(0, Vector2(safe_target.x, -6.0))
		route.insert(0, Vector2(cur.x, -6.0))
	# If approaching parent carrier from opposite side, insert bow/stern bypass before final davit-side pickup
	if _nav_dest_idx == 0 and _carrier != null and is_instance_valid(_carrier):
		var approach_from := route[route.size() - 2] if route.size() >= 2 else cur
		var c_loc := _carrier.to_local(Vector3(approach_from.x, _carrier.global_position.y, approach_from.y))
		var side := _get_davit_side_sign()
		if c_loc.x * side < 2.0:
			var cvel := _get_carrier_world_velocity()
			var end_z := _pick_carrier_bypass_end_z(c_loc, Vector2(cvel.x, cvel.z))
			_carrier_bypass_end_z = end_z
			var bypass_w := _carrier.to_global(Vector3(0.0, 0.0, end_z))
			var turn_w := _carrier.to_global(Vector3(side * 13.0, 0.0, signf(end_z) * 44.0))
			var last_pt := route[route.size() - 1]
			route[route.size() - 1] = Vector2(bypass_w.x, bypass_w.z)
			route.append(Vector2(turn_w.x, turn_w.z))
			route.append(last_pt)
	_nav_route = route
	_nav_wp_idx = 0
	_reset_stuck_tracker()


func _get_carrier_pickup_xz() -> Vector2:
	if _carrier != null and is_instance_valid(_carrier):
		var p3 := _carrier.to_global(pickup_local_pos)
		return Vector2(p3.x, p3.z)
	var fb_xf := Transform3D(Basis(Vector3.UP, CSB8002Vessel.BERTH_YAW), CSB8002Vessel.BERTH_POS)
	var fb_p3 := fb_xf * pickup_local_pos
	return Vector2(fb_p3.x, fb_p3.z)


func get_active_destination_index() -> int:
	return _nav_dest_idx


func get_chauffeur_destinations() -> Array[Dictionary]:
	if _chauffeur_destinations_cache.is_empty():
		_rebuild_chauffeur_destinations_cache()
	return _chauffeur_destinations_cache


func get_quick_destinations() -> Array[Dictionary]:
	return get_chauffeur_destinations()


func get_chauffeur_profile_defs() -> Array:
	var defs: Array = []
	for d in CHAUFFEUR_DESTINATIONS:
		defs.append([str(d["short"]), str(d["icon"])])
	return defs


func get_orderly_status_text() -> String:
	var spd_kmh := absf(_speed_mps) * GameState.MPS_TO_KMH
	if _drive_mode == DriveMode.COXSWAIN_DRIVING:
		var dist_str := GameState.format_distance_metric(Vector2(_nav_target_xz.x - global_position.x, _nav_target_xz.y - global_position.z).length())
		return "Thủy Thủ Hải Quân · %.1f km/h · -> %s (%s)" % [spd_kmh, _nav_dest_name, dist_str]
	if _drive_mode == DriveMode.COXSWAIN_IDLE:
		return "Xuồng %s · Thủy Thủ Hải Quân chờ lệnh điểm đến" % rhib_callsign
	return get_hud_telemetry()


func get_chauffeur_status_dict() -> Dictionary:
	var spd_kmh := absf(_speed_mps) * GameState.MPS_TO_KMH
	var dist_m := 0
	if _drive_mode == DriveMode.COXSWAIN_DRIVING:
		dist_m = int(round(Vector2(_nav_target_xz.x - global_position.x, _nav_target_xz.y - global_position.z).length()))
	return {
		"active": is_chauffeur_mode(),
		"driving": _drive_mode == DriveMode.COXSWAIN_DRIVING,
		"dest_idx": _nav_dest_idx,
		"dest_name": _nav_dest_name,
		"distance_m": dist_m,
		"speed_kmh": spd_kmh,
		# Backward-compatible numeric key for Wave 3 HUD
		"knots": spd_kmh * 0.539957,
		"can_hoist": can_hoist_now(),
		"status_text": get_orderly_status_text(),
	}


# ==============================================================================
# SMART SHORE / PIER / DK1 / OPEN-OCEAN SWIM DISEMBARK
# ==============================================================================
func _find_smart_disembark_position() -> Vector3:
	_last_exit_was_overboard = false
	var pos2 := Vector2(global_position.x, global_position.z)

	# 1. All 6 Offshore Island Landing Piers / Beaches (< 24m for small craft -> solidly onto dry pier/beach!)
	if _dist_to_rect(pos2, -725.3, -714.7, -1604.1, -1578.1) < 24.0 or pos2.distance_to(SONG_TU_TAY_APPROACH_XZ) < 24.0:
		return SONG_TU_TAY_PIER_EXIT
	if _dist_to_rect(pos2, 1314.7, 1325.3, 377.0, 403.0) < 24.0 or pos2.distance_to(SINH_TON_APPROACH_XZ) < 24.0:
		return SINH_TON_PIER_EXIT
	if _dist_to_rect(pos2, -1355.3, -1344.7, -238.6, -212.6) < 24.0 or pos2.distance_to(NAM_YET_APPROACH_XZ) < 24.0:
		return NAM_YET_PIER_EXIT
	if pos2.distance_to(Vector2(DA_LON_LANDING_EXIT.x, DA_LON_LANDING_EXIT.z)) < 24.0 or pos2.distance_to(DA_LON_APPROACH_XZ) < 24.0:
		return DA_LON_LANDING_EXIT
	if pos2.distance_to(Vector2(DA_TAY_LANDING_EXIT.x, DA_TAY_LANDING_EXIT.z)) < 24.0 or pos2.distance_to(DA_TAY_APPROACH_XZ) < 24.0:
		return DA_TAY_LANDING_EXIT
	if pos2.distance_to(Vector2(AN_BANG_LANDING_EXIT.x, AN_BANG_LANDING_EXIT.z)) < 24.0 or pos2.distance_to(AN_BANG_APPROACH_XZ) < 24.0:
		return AN_BANG_LANDING_EXIT

	# 2. DK1/15 West Boat Landing (< 22m from landing or < 30m from Block A)
	if pos2.distance_to(Vector2(DK1_WEST_LANDING.x, DK1_WEST_LANDING.z)) < 22.0 or pos2.distance_to(DK1_BLOCK_A_CENTER) < 30.0:
		return DK1_WEST_LANDING

	# 2b. Oil Rig Dai Hung-TS West Boat Landing (< 26m from landing or < 36m from Rig center; bow check covers West chauffeur stop)
	var rig_bow_xz := pos2 + Vector2(-sin(_yaw), -cos(_yaw)) * 4.0
	if pos2.distance_to(OIL_RIG_LANDING_XZ) < 26.0 or rig_bow_xz.distance_to(OIL_RIG_LANDING_XZ) < 26.0 or pos2.distance_to(OIL_RIG_CENTER) < 36.0:
		return OIL_RIG_BOAT_LANDING

	# 3. Truong Sa Harbor Piers (within < 22m of concrete quay edge -> solidly on pier deck!)
	if _dist_to_rect(pos2, 10.0, 126.0, -12.7, 6.0) < 22.0:
		return Vector3(clampf(pos2.x, 18.0, 122.0), 3.05, -2.0)
	if _dist_to_rect(pos2, 126.0, 250.0, -10.0, 6.0) < 22.0:
		return Vector3(clampf(pos2.x, 130.0, 244.0), 3.05, -2.0)
	# [M1] Zone B Heavy Technical Apron [250..354, -14..14] (clears Maintenance Hangar [268..314, -13.5..4.5]!)
	if _dist_to_rect(pos2, 250.0, 354.0, -14.0, 14.0) < 22.0:
		var zb_x := clampf(pos2.x, 254.0, 350.0)
		if pos2.y < -12.0:
			if zb_x > 265.0 and zb_x < 317.0:
				zb_x = 262.0 if zb_x < 291.0 else 320.0
			return Vector3(zb_x, 3.05, -9.0)
		return Vector3(zb_x, 3.05, 9.5)
	if _dist_to_rect(pos2, 142.0, 158.0, 6.0, 100.0) < 22.0:
		return Vector3(150.0, 3.05, clampf(pos2.y, 12.0, 94.0))
	# [M1] Allow both West and East Finger Pier 3 disembarks cleanly
	if _dist_to_rect(pos2, 210.0, 226.0, 6.0, 108.0) < 22.0:
		return Vector3(218.0, 3.05, clampf(pos2.y, 12.0, 102.0))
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

	# 4. Truong Sa Sandy Beach (within < 22m of waterline t = 1.08 -> place solidly ashore!)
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

	# 5. Deep Open Ocean: place Commander smoothly in the water beside the RHIB to swim (half_beam + 2.8m)!
	_last_exit_was_overboard = true
	var right_xz := Vector2(cos(_yaw), -sin(_yaw))
	var swim_xz := pos2 + right_xz * OVERBOARD_SIDE_OFFSET
	var wy: float = float(_ocean_physics.sample_wave_height(swim_xz.x, swim_xz.y)) if _ocean_physics != null else 0.0
	return Vector3(swim_xz.x, wy - 0.55, swim_xz.y)


static func _dist_to_rect(p: Vector2, x0: float, x1: float, z0: float, z1: float) -> float:
	var dx := maxf(maxf(x0 - p.x, p.x - x1), 0.0)
	var dz := maxf(maxf(z0 - p.y, p.y - z1), 0.0)
	return sqrt(dx * dx + dz * dz)


# ==============================================================================
# SHARED VEHICLE CONTRACT (group: "interactable_vehicles")
# ==============================================================================
func get_vehicle_hud_kind() -> String:
	return "rhib"


func get_interact_prompt() -> String:
	return "[E] Tự Lái Xuồng %s" % rhib_callsign


func get_interact_world_pos() -> Vector3:
	return global_position + Vector3(0.0, 1.2, 0.0)


func get_interact_radius() -> float:
	return 12.0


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


func _is_on_oil_rig_landing(world_pos: Vector3) -> bool:
	return world_pos.y >= 1.2 and world_pos.y <= 6.5 and Vector2(world_pos.x, world_pos.z).distance_squared_to(OIL_RIG_LANDING_XZ) <= 10.0 * 10.0


func is_player_in_boarding_zone(world_pos: Vector3) -> bool:
	if not is_deployed():
		return false
	if _is_on_oil_rig_landing(world_pos):
		var dx := world_pos.x - global_position.x
		var dz := world_pos.z - global_position.z
		if dx * dx + dz * dz <= 16.0 * 16.0:
			return true
	return world_pos.distance_squared_to(global_position + Vector3(0.0, 0.9, 0.0)) <= 12.0 * 12.0


func get_boarding_distance_sq(world_pos: Vector3) -> float:
	if not is_deployed():
		return INF
	var hull_d2 := world_pos.distance_squared_to(global_position + Vector3(0.0, 0.9, 0.0))
	if _is_on_oil_rig_landing(world_pos):
		var dx := world_pos.x - global_position.x
		var dz := world_pos.z - global_position.z
		if dx * dx + dz * dz <= 16.0 * 16.0:
			return minf(hull_d2, 9.0)
	return hull_d2


func enter_vehicle(player: Node3D) -> void:
	if not is_deployed():
		return
	if is_sar_sortie_active():
		abort_sar_pickup_sortie()
	_player_ref = player
	_is_controlling = true
	_gps_autopilot = false
	_rth_autopilot = false
	_mainland_recheck_timer = 0.0
	_nav_route.clear()
	_nav_dest_idx = -1
	_nav_dest_name = ""
	_camera_mode = 0
	_touch_move = Vector2.ZERO
	_touch_steer = 0.0
	_touch_gas_pedal = 0.0
	_touch_brake_pedal = 0.0
	_orbit_yaw = 0.0
	_orbit_pitch = -0.20
	_helm_look_yaw = 0.0
	_helm_look_pitch = -0.04
	_cam_idle_timer = 0.0
	_cam_follow_yaw = _yaw
	var vp := get_viewport()
	if vp != null:
		_prev_camera = vp.get_camera_3d()

	_sync_collider_and_visual_modes()
	_set_drive_mode(DriveMode.PLAYER_DRIVE)
	_apply_active_camera()


func exit_vehicle() -> Vector3:
	var exiting_player := _player_ref
	var disembark_pos := _find_smart_disembark_position()
	_is_controlling = false
	_gps_autopilot = false
	_rth_autopilot = false
	_mainland_recheck_timer = 0.0
	_active_throttle = 0.0
	_nav_route.clear()
	_nav_dest_idx = -1
	_nav_dest_name = ""
	_rmb_looking = false
	if _game_state != null and _game_state.has_method("release_mouse_capture"):
		_game_state.call("release_mouse_capture")
	_touch_move = Vector2.ZERO
	_touch_steer = 0.0
	_touch_gas_pedal = 0.0
	_touch_brake_pedal = 0.0
	_player_ref = null

	_set_drive_mode(DriveMode.PARKED_WATER)
	_sync_collider_and_visual_modes()
	_apply_active_camera()
	if _prev_camera != null and is_instance_valid(_prev_camera):
		_prev_camera.current = true
	_prev_camera = null
	if _last_exit_was_overboard:
		# [H2] Immediately brake overboard exit speed <= 2.0 m/s so RHIB stays beside swimming Commander!
		_speed_mps = clampf(_speed_mps, -2.0, 2.0)
		if _hydro != null:
			_hydro.surge_mps = _speed_mps
			_hydro.sway_mps = 0.0
			_hydro.yaw_rate = 0.0
			_hydro.world_vel_xz = Vector2(-sin(_yaw), -cos(_yaw)) * _speed_mps
		if exiting_player != null and is_instance_valid(exiting_player) and exiting_player.has_method("prepare_overboard_swim"):
			exiting_player.call("prepare_overboard_swim")
		call_deferred("_announce_overboard_if_parked")
	return disembark_pos


func _announce_overboard_if_parked() -> void:
	if not _is_controlling and _rhib_state == RhibState.DEPLOYED_WATER and _drive_mode == DriveMode.PARKED_WATER:
		rhib_announcement.emit("[XUỒNG %s] Thủ Trưởng nhảy xuống biển bơi tự do! Bơi lại gần xuồng và nhấn [E] để leo lên xuồng." % rhib_callsign)


func is_player_controlling() -> bool:
	return _is_controlling


func set_touch_input(move_vec: Vector2, look_delta: Vector2) -> void:
	_touch_move = move_vec.limit_length(1.0)
	if look_delta.length_squared() > 0.0001:
		_cam_idle_timer = 0.0
		if _camera_mode == 1:
			var ny := _helm_look_yaw - look_delta.x * 0.0048
			_helm_look_yaw = wrapf(ny, -PI, PI) if is_chauffeur_mode() else clampf(ny, -1.35, 1.35)
			_helm_look_pitch = clampf(_helm_look_pitch - look_delta.y * 0.0040, -0.48, 0.42)
		else:
			_orbit_yaw = wrapf(_orbit_yaw - look_delta.x * 0.0054, -PI, PI)
			_orbit_pitch = clampf(_orbit_pitch - look_delta.y * 0.0044, -0.62, 0.24)


func set_touch_steer(steer_x: float) -> void:
	_touch_steer = clampf(steer_x, -1.0, 1.0)


func set_touch_pedal(gas: float, brake: float) -> void:
	_touch_gas_pedal = clampf(gas, 0.0, 1.0)
	_touch_brake_pedal = clampf(brake, 0.0, 1.0)


func is_rth_active() -> bool:
	return _rth_autopilot or (_drive_mode == DriveMode.COXSWAIN_DRIVING and _nav_dest_idx == 0)


func get_active_route_xz() -> PackedVector2Array:
	var active := is_deployed() and (_rth_autopilot or _gps_autopilot or _drive_mode == DriveMode.COXSWAIN_DRIVING)
	if not active or _nav_route.is_empty():
		if not _active_route_cache.is_empty():
			_active_route_cache.resize(0)
		return _active_route_cache
	var start_i := clampi(_nav_wp_idx, 0, _nav_route.size() - 1)
	var count := _nav_route.size() - start_i
	if _active_route_cache.size() != count:
		_active_route_cache.resize(count)
	for i in range(count):
		_active_route_cache[i] = _nav_route[start_i + i]
	return _active_route_cache


func get_action_buttons() -> Array[Dictionary]:
	return _chauffeur_action_buttons if is_chauffeur_mode() else _action_buttons


func trigger_action(action_id: String) -> void:
	match action_id:
		"cam":
			_camera_mode = (_camera_mode + 1) % 2
			_apply_active_camera()
		"beacon":
			_beacon_enabled = not _beacon_enabled
		"gps_auto", "autopilot_gps":
			if _gps_autopilot:
				_gps_autopilot = false
				_nav_route.clear()
				rhib_announcement.emit("[XUỒNG %s] Đã tắt chế độ Tự Lái GPS." % rhib_callsign)
			else:
				drive_to_gps()
		"return_mothership":
			if not is_deployed():
				return
			if is_chauffeur_mode():
				drive_to_destination(0)
			elif _rth_autopilot or _rth_station_keeping:
				_rth_autopilot = false
				_rth_station_keeping = false
				_nav_route.clear()
				_nav_dest_idx = -1
				_nav_dest_name = ""
				_carrier_bypass_end_z = 0.0
				rhib_announcement.emit("[XUỒNG %s] Đã tắt chế độ tự động quay về tàu %s." % [rhib_callsign, carrier_callsign])
			else:
				_start_return_mothership_autopilot()
		"hoist":
			if not can_hoist_now():
				rhib_announcement.emit("[XUỒNG %s] Cần áp sát %s tàu %s (< 16m) và giảm tốc (< 16 km/h) trước khi cẩu lên tàu!" % [rhib_callsign, _get_davit_side_label(), carrier_callsign])
			else:
				_rth_station_keeping = false
				hoist_requested.emit()
				if hoist_requested.get_connections().is_empty():
					request_hoist_to_davit()


func get_vessel_telemetry_dict() -> Dictionary:
	var spd_kmh := absf(_speed_mps) * GameState.MPS_TO_KMH
	var fwd := Vector2(-sin(_yaw), -cos(_yaw))
	var hdg := int(round(fposmod(rad_to_deg(atan2(fwd.x, -fwd.y)), 360.0))) % 360
	var water_depth_m: float = float(_ocean_physics.sample_seabed_depth(global_position.x, global_position.z)) if _has_seabed_depth else 12.0
	var ukc_m: float = float(_ocean_physics.sample_under_keel_clearance(global_position.x, global_position.z, DRAFT_M)) if _has_ukc else maxf(0.0, water_depth_m - DRAFT_M)
	_telemetry_dict["speed_kmh"] = spd_kmh
	# Backward-compatible numeric key for Wave 3 HUD
	_telemetry_dict["knots"] = spd_kmh * 0.539957
	_telemetry_dict["speed_mps"] = _speed_mps
	_telemetry_dict["heading"] = hdg
	_telemetry_dict["water_depth_m"] = water_depth_m
	_telemetry_dict["ukc_m"] = ukc_m
	_telemetry_dict["draft_m"] = DRAFT_M
	_telemetry_dict["gps_autopilot"] = _gps_autopilot
	_telemetry_dict["rth_active"] = is_rth_active()
	_telemetry_dict["can_hoist"] = can_hoist_now()
	return _telemetry_dict


func get_hud_telemetry() -> String:
	var spd_kmh := absf(_speed_mps) * GameState.MPS_TO_KMH
	var fwd := Vector2(-sin(_yaw), -cos(_yaw))
	var hdg := int(round(fposmod(rad_to_deg(atan2(fwd.x, -fwd.y)), 360.0))) % 360
	var mode_str := "VỀ TÀU MẸ" if _rth_autopilot else ("TỰ LÁI GPS" if _gps_autopilot else ("THỦY THỦ LÁI" if is_chauffeur_mode() else ("CẦU LÁI" if _camera_mode == 1 else "CƠ ĐỘNG")))
	return "%s · %.1f km/h · HDG %03d° · %s" % [rhib_callsign, spd_kmh, hdg, mode_str]


func get_save_state() -> Dictionary:
	return {
		"state": _rhib_state,
		"pos": [global_position.x, global_position.y, global_position.z],
		"yaw": _yaw,
		"beacon": _beacon_enabled,
	}


func restore_save_state(data: Dictionary) -> void:
	abort_sar_pickup_sortie()
	_gps_autopilot = false
	_rth_autopilot = false
	_mainland_recheck_timer = 0.0
	_nav_route.clear()
	_nav_wp_idx = 0
	_nav_dest_idx = -1
	_nav_dest_name = ""
	_carrier_bypass_end_z = 0.0
	_launch_port_drift_xz = Vector2.ZERO
	_speed_mps = 0.0
	_steer_angle = 0.0
	_active_throttle = 0.0
	_heave_vel = 0.0
	_pitch_vel = 0.0
	_roll_vel = 0.0
	_pitch_rad = 0.0
	_roll_rad = 0.0
	if _hydro != null:
		_hydro.reset_motion(false)
	_hide_deployed_fx()
	_update_outboard_transforms(0.0, 0.0)
	_reset_stuck_tracker()
	_set_drive_mode(DriveMode.PARKED_WATER)
	if _carrier != null and is_instance_valid(_carrier) and _carrier.has_method("set_port_davit_cables_visible"):
		_carrier.call("set_port_davit_cables_visible", false)
	if data.is_empty():
		_rhib_state = RhibState.STOWED_ON_DAVIT
		_snap_to_carrier_stowed()
		_sync_collider_and_visual_modes()
		return
	_beacon_enabled = bool(data.get("beacon", true))
	var saved_state: int = int(data.get("state", RhibState.STOWED_ON_DAVIT))
	if saved_state == RhibState.DEPLOYED_WATER:
		_rhib_state = RhibState.DEPLOYED_WATER
		var pv: Variant = data.get("pos")
		if pv is Array and (pv as Array).size() == 3:
			global_position = Vector3(float(pv[0]), float(pv[1]), float(pv[2]))
		_yaw = float(data.get("yaw", PI))
		_cam_follow_yaw = _yaw
		rotation = Vector3(0.0, _yaw, 0.0)
	else:
		_rhib_state = RhibState.STOWED_ON_DAVIT
		_snap_to_carrier_stowed()
	_sync_collider_and_visual_modes()


func import_save_dict(data: Dictionary) -> void:
	restore_save_state(data)


func reset_for_session() -> void:
	if _is_controlling:
		_release_control_for_hoist()
	_davit_timer = 0.0
	_hoist_davit_retracted = false
	_beacon_enabled = true
	restore_save_state({})
	davit_state_changed.emit(_rhib_state)
