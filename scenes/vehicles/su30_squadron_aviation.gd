extends Node3D
class_name Su30SquadronAviation

## V8.8.0 Wave 1 (W1-B) - Autonomous VPAF Su-30MK2 Flanker-G QRA Fighter Squadron (8581 & 8582).
## Operates from Truong Sa QRA Lot P-I North of Runway 09/27:
## - Bay F1 (8581): (+43.0, 2.585, -378.0), nose SSE 155 deg (Godot -Z yaw = -PI + 0.436332 = -2.7053 rad)
## - Bay F2 (8582): (+77.0, 2.585, -378.0), nose SSW 205 deg (Godot -Z yaw = +PI - 0.436332 = +2.7053 rad)
## - North QRA Taxiway centerline X = +60.0 (Hold-Short stop line Z = -341.0 -> jet center Z = -352.5).
##
## Features:
## - Conflict-free 2-ship QRA pair scramble under a single priority-2 ATC Runway 09/27 lock,
##   staggered 32m-36m lineup, 6.5s afterburner takeoff interval, and clean airspace >= 400m.
## - Right-echelon formation flight (+55m right, 65m aft, +20m up = 440m) with elastic speed feedback.
## - Full C4ISR & Live-Fire Exercise integration (BOGEY-AIR lead-pursuit, CIVIL-UNID IFF escort,
##   BOGEY-SEA/RIG deterrence flyby, EX-* R-77 / Kh-31A weapons, pooled warning flares).
## - Sequential PAPI-4 3.60 deg landing (8582 holds at (-1850, 330, -950) R=680m until 8581 clears RWY),
##   exponential flare, twin PTK-10MK drag chutes, direct left turn North onto X=+60 (0 backtrack),
##   immediate PAPI-4/RWY release at Z <= -338.0, R=2.0m bay pivot, and 25s refuel/rearm turnaround.
##
## Metal iOS 30/60 FPS Guardrails:
## - 100% zero-alloc in _process(); pre-allocated const PackedVector3Array routes & scratch pools.
## - 1 shared ImmediateMesh (JetTrailsMesh, 1 DC active / 0 DC idle on ground) for vortices, contrails,
##   pooled warning flares, and missile streaks; 0 dynamic outdoor lights; cast_shadow = OFF on all meshes.
## - Procedural 16-bit PCM AL-31FP jet audio (skipped headless), full cleanup in _exit_tree() -> 0 leaks.

signal squadron_status_changed()
signal radio_announced(msg: String)

enum Phase {
	PARKED_QRA,
	SPOOL_UP_SCRAMBLE,
	TAXI_OUT_QRA,
	TAKEOFF_AFTERBURNER,
	PATROL_CAP,
	INTERCEPT_DASH,
	DETERRENCE_FLYBY,
	HOLD_APPROACH,
	FINAL_PAPI_FLARE,
	ROLLOUT_DRAG_CHUTE,
	REFUEL_REARM,
}

# ==============================================================================
# AIRFIELD, QRA LOT P-I & AERODYNAMIC CONSTANTS
# ==============================================================================

const MODEL_BUILDER_PATH: String = "res://scenes/vehicles/su30_model_builder.gd"

const BAY_F1_POS := Vector3(43.0, 2.585, -378.0)
const BAY_F2_POS := Vector3(77.0, 2.585, -378.0)
# Godot -Z forward: compass 155 deg SSE -> yaw = -deg_to_rad(155) = -PI + 0.436332 (-2.70526 rad)
# compass 205 deg SSW -> yaw = +PI - 0.436332 (+2.70526 rad) so both noses point down V guide lines toward (60, -362)
const BAY_F1_YAW: float = -PI + 0.436332
const BAY_F2_YAW: float = PI - 0.436332

const QRA_MERGE_POS := Vector3(60.0, 2.575, -361.8)
const QRA_HOLD_SHORT_LINE_Z: float = -341.0
const QRA_HOLD_SHORT_CENTER := Vector3(60.0, 2.575, -361.8) # Holds cleanly North of Jog Track (-357.8..-354.2)
const QRA_RWY_CLEAR_Z: float = -338.0

const RWY_Z: float = -326.0
const RWY_Y: float = 2.60
const APRON_Y: float = 2.585
const RWY_EXIT_X: float = 60.0
const RWY_PIVOT_RADIUS_M: float = 1.2
const BAY_PIVOT_RADIUS_M: float = 2.0
const ISLAND_CENTER_XZ := Vector2(0.0, -240.0)
const OIL_RIG_XZ := Vector2(220.0, 2620.0)

const SPOOL_UP_DURATION_SEC: float = 3.5
const REFUEL_DURATION_SEC: float = 25.0
const PAIR_TAKEOFF_INTERVAL_SEC: float = 6.5
const PAIR_TAXI_SEP_M: float = 36.0
const CANOPY_OPEN_RAD: float = 0.62

const TAXI_MAX_SPEED_MPS: float = 7.5
const TAXI_RUNWAY_SPEED_MPS: float = 10.5
const TAXI_TURN_RATE_RAD_S: float = 0.62

const TAKEOFF_ACCEL_MPS2: float = 5.8
const TAKEOFF_ACCEL_PAIR_LEAD_MPS2: float = 6.35
const TAKEOFF_VR_MPS: float = 54.0
const TAKEOFF_ROTATE_PITCH_RAD: float = 0.21816616 # +12.5 deg
const TAKEOFF_CLIMB_PITCH_RAD: float = 0.31415927  # +18.0 deg
const GEAR_RETRACT_AGL_M: float = 18.0

const CAP_ALT_Y: float = 420.0
const CAP_MIN_SAFE_ALT_Y: float = 400.0
const CAP_SPEED_MPS: float = 115.0        # ~414 km/h
const CAP_MAX_BANK_RAD: float = 0.9075712 # 52 deg (R_min ~ 1054m @ 115 m/s)
const INTERCEPT_SPEED_MPS: float = 175.0  # ~630 km/h
const INTERCEPT_MAX_BANK_RAD: float = 1.1170107 # 64 deg
const FORM_RIGHT_M: float = 55.0
const FORM_AFT_M: float = 65.0
const FORM_UP_M: float = 20.0
const FORM_SPEED_MIN_MPS: float = 95.0
const FORM_SPEED_MAX_MPS: float = 175.0

const HOLD_ORBIT_CENTER := Vector3(-1850.0, 330.0, -950.0)
const HOLD_ORBIT_RADIUS_M: float = 680.0
const HOLD_ORBIT_SPEED_MPS: float = 72.0

const GLIDE_SLOPE_TAN: float = 0.0629     # 3.60 deg calibrated PAPI-4 2W2R
const TOUCHDOWN_AIM_X: float = -142.0     # Touchdown lands squarely inside Aiming Bars X in [-132..-108m]
const GEAR_DEPLOY_DIST_M: float = 900.0
const FINAL_APPROACH_SPEED_MPS: float = 58.0
const TOUCHDOWN_SPEED_MPS: float = 46.0
const FLARE_START_AGL_M: float = 6.5
const DEROTATE_DURATION_SEC: float = 1.4
const ROLLOUT_BRAKE_DECEL_MPS2: float = 4.2
const CHUTE_JETTISON_SPEED_MPS: float = 18.0

const VORTEX_ROLL_THRESHOLD_RAD: float = 0.56 # ~32 deg bank
const CONTRAIL_ALT_THRESHOLD_M: float = 380.0
const RADAR_RANGE_AIRBORNE_M: float = 4000.0

const COCKPIT_EYE_LOCAL := Vector3(0.0, 3.05, -5.25)
const TAIL_CAM_LOCAL := Vector3(0.0, 6.4, 24.0)
const PARKED_CAM_F1_LOCAL := Vector3(-10.5, 4.2, -16.5)
const PARKED_CAM_F2_LOCAL := Vector3(10.5, 4.2, -16.5)

# Pre-allocated const ground & air routes (100% zero-alloc; clear of blast wall Z=-377.0, CrossBeacons 48.8/71.2 & Jog Track)
const TAXI_F1_HOLD_PTS: PackedVector3Array = [
	Vector3(48.5, 2.585, -369.5),
	Vector3(56.5, 2.580, -366.5),
	Vector3(60.0, 2.575, -361.8),
]

const TAXI_F2_HOLD_PTS: PackedVector3Array = [
	Vector3(71.5, 2.585, -369.5),
	Vector3(63.5, 2.580, -366.5),
	Vector3(60.0, 2.575, -361.8),
]

const BACK_TAXI_SOLO_PTS: PackedVector3Array = [
	Vector3(60.0, 2.570, -341.0),
	Vector3(60.0, 2.600, -326.8),
	Vector3(46.0, 2.600, -326.0),
	Vector3(-130.0, 2.600, -326.0),
	Vector3(-152.0, 2.600, -327.2),
]

const BACK_TAXI_PAIR_LEAD_PTS: PackedVector3Array = [
	Vector3(60.0, 2.570, -341.0),
	Vector3(60.0, 2.600, -326.8),
	Vector3(46.0, 2.600, -326.0),
	Vector3(-104.0, 2.600, -326.0),
	Vector3(-122.0, 2.600, -327.2),
]

const BACK_TAXI_PAIR_WING_PTS: PackedVector3Array = [
	Vector3(60.0, 2.570, -341.0),
	Vector3(60.0, 2.600, -326.8),
	Vector3(46.0, 2.600, -326.0),
	Vector3(-138.0, 2.600, -326.0),
	Vector3(-156.0, 2.600, -327.2),
]

const TAXI_IN_F1_PTS: PackedVector3Array = [
	Vector3(60.0, 2.600, -326.0),
	Vector3(60.0, 2.575, -341.0),
	Vector3(60.0, 2.575, -360.5),
	Vector3(55.5, 2.580, -365.0),
	Vector3(48.2, 2.585, -369.5),
	Vector3(43.0, 2.585, -376.5),
]

const TAXI_IN_F2_PTS: PackedVector3Array = [
	Vector3(60.0, 2.600, -326.0),
	Vector3(60.0, 2.575, -341.0),
	Vector3(60.0, 2.575, -360.5),
	Vector3(64.5, 2.580, -365.0),
	Vector3(71.8, 2.585, -369.5),
	Vector3(77.0, 2.585, -376.5),
]

const OUTER_ISLANDS_TOUR_PTS: PackedVector3Array = [
	Vector3(1320.0, 420.0, 340.0),    # Sinh Ton
	Vector3(3250.0, 420.0, 2150.0),   # Dao An Bang
	Vector3(220.0, 420.0, 2620.0),    # Gian Dai Hung-TS
	Vector3(-2950.0, 420.0, 1450.0),  # Dao Da Tay
	Vector3(-1350.0, 420.0, -280.0),  # Nam Yet
	Vector3(-720.0, 420.0, -1650.0),  # Song Tu Tay
	Vector3(2850.0, 420.0, -2450.0),  # Dao Da Lon
]

const FINAL_VECTOR_PTS: PackedVector3Array = [
	Vector3(-2250.0, 285.0, -1550.0),
	Vector3(-3450.0, 190.0, -1100.0),
	Vector3(-3650.0, 138.0, -326.0),
	Vector3(-1800.0, 108.0, -326.0),
]

const EXERCISE_KIND_ORDER: PackedStringArray = ["AIR", "SEA", "SHORE"]

# Trail / Flare / Missile pool dimensions (zero-alloc flat typed arrays)
const VORTEX_RING_LEN: int = 18
const CONTRAIL_RING_LEN: int = 22
const TRAIL_SAMPLE_INTERVAL: float = 0.08
const VORTEX_MAX_AGE_S: float = 1.45
const CONTRAIL_MAX_AGE_S: float = 2.40
const MAX_FLARES: int = 16
const MAX_MISSILES: int = 4

# Procedural AL-31FP jet audio constants
const AUDIO_SAMPLE_RATE: int = 22050
const AUDIO_DURATION_SEC: float = 1.8
const AUDIO_FADE_SEC: float = 0.15

# ==============================================================================
# SQUADRON STATE & BOUND WORLD REFERENCES
# ==============================================================================

var _game_state: Node = null
var _audio_mgr: Node = null
var _interior_mgr: Node = null
var _atc: Node = null
var _c4isr: Node = null
var _exercise: Node = null
var _fleet_cmd: Node = null
var _missile_sim: Node = null

var _jet_1: Su30JetController = null
var _jet_2: Su30JetController = null
var _jet_nodes_arr: Array = []

var _active_mission_type: String = "STANDBY" # STANDBY | CAP | INTERCEPT | RECON | EXERCISE | RTB
var _sector_id: String = "north_adiz"
var _target_track_id: String = ""
var _pair_mode: bool = true
var _pair_takeoff_active: bool = false
var _pair_entered_runway: bool = false
var _pair_lock_owner_callsign: String = ""
var _pair_lead_liftoff_t: float = -1.0
var _squadron_rtb_active: bool = false
var _lazy_ref_accum: float = 0.0
var _telem_accum: float = 0.0
var _trail_sample_accum: float = 0.0
var _sim_t: float = 0.0
var _is_headless: bool = false

# Shared procedural 3D jet sound WAV (nulled cleanly in _exit_tree)
var _shared_jet_wav: AudioStreamWAV = null

# Shared 1-DC ImmediateMesh for wingtip vortices, contrails, warning flares, and missiles
var _trails_mesh: ImmediateMesh = null
var _trails_mi: MeshInstance3D = null
var _trails_mat: StandardMaterial3D = null
var _trails_had_geom: bool = false
var _trails_surf_open: bool = false

# Pre-allocated vortex & contrail ring buffers (0 heap allocations per frame)
var _vtx_l0: PackedVector3Array = PackedVector3Array()
var _vtx_r0: PackedVector3Array = PackedVector3Array()
var _vtx_a0: PackedFloat32Array = PackedFloat32Array()
var _vtx_head_0: int = 0
var _vtx_l1: PackedVector3Array = PackedVector3Array()
var _vtx_r1: PackedVector3Array = PackedVector3Array()
var _vtx_a1: PackedFloat32Array = PackedFloat32Array()
var _vtx_head_1: int = 0

var _ctr_l0: PackedVector3Array = PackedVector3Array()
var _ctr_r0: PackedVector3Array = PackedVector3Array()
var _ctr_a0: PackedFloat32Array = PackedFloat32Array()
var _ctr_head_0: int = 0
var _ctr_l1: PackedVector3Array = PackedVector3Array()
var _ctr_r1: PackedVector3Array = PackedVector3Array()
var _ctr_a1: PackedFloat32Array = PackedFloat32Array()
var _ctr_head_1: int = 0

# Pre-allocated flare burst pool (0 dynamic lights, rendered inside JetTrailsMesh)
var _flare_pos: PackedVector3Array = PackedVector3Array()
var _flare_vel: PackedVector3Array = PackedVector3Array()
var _flare_life: PackedFloat32Array = PackedFloat32Array()
var _flare_max_life: PackedFloat32Array = PackedFloat32Array()
var _flare_cursor: int = 0

# Pre-allocated missile / cannon streak pool
var _msl_pos: PackedVector3Array = PackedVector3Array()
var _msl_prev: PackedVector3Array = PackedVector3Array()
var _msl_target: PackedVector3Array = PackedVector3Array()
var _msl_life: PackedFloat32Array = PackedFloat32Array()
var _msl_active: PackedByteArray = PackedByteArray()
var _msl_is_ex: PackedByteArray = PackedByteArray()
var _msl_is_air: PackedByteArray = PackedByteArray()
var _msl_is_shore: PackedByteArray = PackedByteArray()
var _msl_target_ids: PackedStringArray = PackedStringArray()
var _msl_weapons: PackedStringArray = PackedStringArray()
var _msl_shooters: PackedStringArray = PackedStringArray()

# Pre-allocated zero-alloc status & target query scratch dictionaries
var _living_ai: Node = null
var _jet_status_dicts: Array[Dictionary] = []
var _status_dict: Dictionary = {}
var _target_scratch: Dictionary = {
	"found": false,
	"id": "",
	"callsign": "",
	"type": "BOGEY-AIR",
	"domain": "AIR",
	"iff": "UNKNOWN",
	"pos": Vector3.ZERO,
	"vel": Vector3.ZERO,
	"is_exercise": false,
}


# ==============================================================================
# LIFECYCLE & FULL CLEANUP (0 LEAKS)
# ==============================================================================

func _ready() -> void:
	name = "Su30SquadronAviation"
	add_to_group("su30_squadron")
	_is_headless = (DisplayServer.get_name() == "headless")
	_game_state = get_node_or_null("/root/GameState")
	_audio_mgr = get_node_or_null("/root/AudioManager")
	_interior_mgr = get_node_or_null("/root/InteriorManager")

	_init_preallocated_pools()
	_init_shared_vfx_mesh()
	if not _is_headless:
		if _audio_mgr != null and is_instance_valid(_audio_mgr) and _audio_mgr.has_method("get_jet_turbine_wav"):
			_shared_jet_wav = _audio_mgr.call("get_jet_turbine_wav") as AudioStreamWAV
		if _shared_jet_wav == null:
			_shared_jet_wav = _gen_al31fp_turbine_wav(AUDIO_DURATION_SEC)

	_jet_1 = Su30JetController.new()
	_jet_1.name = "Su30Jet_8581"
	add_child(_jet_1)
	_jet_1.setup(self, 0, "su30_1", "SU-30MK2 8581", "8581", BAY_F1_POS, BAY_F1_YAW, _shared_jet_wav, _is_headless)

	_jet_2 = Su30JetController.new()
	_jet_2.name = "Su30Jet_8582"
	add_child(_jet_2)
	_jet_2.setup(self, 1, "su30_2", "SU-30MK2 8582", "8582", BAY_F2_POS, BAY_F2_YAW, _shared_jet_wav, _is_headless)

	_jet_nodes_arr.clear()
	_jet_nodes_arr.append(_jet_1)
	_jet_nodes_arr.append(_jet_2)

	if _living_ai != null and is_instance_valid(_living_ai):
		_jet_1.bind_living_ai(_living_ai)
		_jet_2.bind_living_ai(_living_ai)

	_resolve_missing_world_refs()
	_refresh_squadron_status_in_place()


func bind_living_ai(living_ai: Node) -> void:
	_living_ai = living_ai
	if _jet_1 != null and is_instance_valid(_jet_1):
		_jet_1.bind_living_ai(living_ai)
	if _jet_2 != null and is_instance_valid(_jet_2):
		_jet_2.bind_living_ai(living_ai)


func _exit_tree() -> void:
	set_process(false)
	_release_all_atc_locks()
	if _trails_mesh != null:
		if _trails_surf_open:
			_trails_mesh.surface_end()
			_trails_surf_open = false
		_trails_mesh.clear_surfaces()
	if _trails_mi != null and is_instance_valid(_trails_mi):
		_trails_mi.mesh = null
	_trails_mesh = null
	_trails_mi = null
	_trails_mat = null
	_shared_jet_wav = null
	_jet_nodes_arr.clear()
	_jet_status_dicts.clear()
	_status_dict.clear()
	_target_scratch.clear()
	_jet_1 = null
	_jet_2 = null
	_game_state = null
	_audio_mgr = null
	_interior_mgr = null
	_atc = null
	_c4isr = null
	_exercise = null
	_fleet_cmd = null
	_missile_sim = null
	_living_ai = null


func _init_preallocated_pools() -> void:
	_vtx_l0.resize(VORTEX_RING_LEN)
	_vtx_r0.resize(VORTEX_RING_LEN)
	_vtx_a0.resize(VORTEX_RING_LEN)
	_vtx_l1.resize(VORTEX_RING_LEN)
	_vtx_r1.resize(VORTEX_RING_LEN)
	_vtx_a1.resize(VORTEX_RING_LEN)
	for i in range(VORTEX_RING_LEN):
		_vtx_a0[i] = 99.0
		_vtx_a1[i] = 99.0

	_ctr_l0.resize(CONTRAIL_RING_LEN)
	_ctr_r0.resize(CONTRAIL_RING_LEN)
	_ctr_a0.resize(CONTRAIL_RING_LEN)
	_ctr_l1.resize(CONTRAIL_RING_LEN)
	_ctr_r1.resize(CONTRAIL_RING_LEN)
	_ctr_a1.resize(CONTRAIL_RING_LEN)
	for i in range(CONTRAIL_RING_LEN):
		_ctr_a0[i] = 99.0
		_ctr_a1[i] = 99.0

	_flare_pos.resize(MAX_FLARES)
	_flare_vel.resize(MAX_FLARES)
	_flare_life.resize(MAX_FLARES)
	_flare_max_life.resize(MAX_FLARES)
	for i in range(MAX_FLARES):
		_flare_life[i] = 0.0
		_flare_max_life[i] = 1.0

	_msl_pos.resize(MAX_MISSILES)
	_msl_prev.resize(MAX_MISSILES)
	_msl_target.resize(MAX_MISSILES)
	_msl_life.resize(MAX_MISSILES)
	_msl_active.resize(MAX_MISSILES)
	_msl_is_ex.resize(MAX_MISSILES)
	_msl_is_air.resize(MAX_MISSILES)
	_msl_is_shore.resize(MAX_MISSILES)
	_msl_target_ids.resize(MAX_MISSILES)
	_msl_weapons.resize(MAX_MISSILES)
	_msl_shooters.resize(MAX_MISSILES)
	for i in range(MAX_MISSILES):
		_msl_active[i] = 0
		_msl_life[i] = 0.0

	_jet_status_dicts.clear()
	_jet_status_dicts.append({
		"id": "su30_1",
		"callsign": "SU-30MK2 8581",
		"tail_num": "8581",
		"phase": "PARKED_QRA",
		"phase_vi": "Đậu QRA P-I",
		"pos": BAY_F1_POS,
		"alt_m": 0.0,
		"speed_kmh": 0.0,
		"speed_kt": 0.0,
		"yaw": BAY_F1_YAW,
		"airborne": false,
		"ready": true,
		"refuel_pct": 100.0,
	})
	_jet_status_dicts.append({
		"id": "su30_2",
		"callsign": "SU-30MK2 8582",
		"tail_num": "8582",
		"phase": "PARKED_QRA",
		"phase_vi": "Đậu QRA P-I",
		"pos": BAY_F2_POS,
		"alt_m": 0.0,
		"speed_kmh": 0.0,
		"speed_kt": 0.0,
		"yaw": BAY_F2_YAW,
		"airborne": false,
		"ready": true,
		"refuel_pct": 100.0,
	})
	_status_dict = {
		"state": "READY",
		"active_mission_type": "STANDBY",
		"sector_id": _sector_id,
		"target_track_id": "",
		"pair_mode": true,
		"ready_count": 2,
		"airborne_count": 0,
		"jets": _jet_status_dicts,
	}


func _init_shared_vfx_mesh() -> void:
	_trails_mesh = ImmediateMesh.new()
	_trails_mat = StandardMaterial3D.new()
	_trails_mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	_trails_mat.vertex_color_use_as_albedo = true
	_trails_mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	_trails_mat.blend_mode = BaseMaterial3D.BLEND_MODE_ADD
	_trails_mat.cull_mode = BaseMaterial3D.CULL_DISABLED
	_trails_mat.depth_draw_mode = BaseMaterial3D.DEPTH_DRAW_DISABLED

	_trails_mi = MeshInstance3D.new()
	_trails_mi.name = "JetTrailsMesh"
	_trails_mi.mesh = _trails_mesh
	_trails_mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	_trails_mi.extra_cull_margin = 5000.0
	_trails_mi.visibility_range_fade_mode = GeometryInstance3D.VISIBILITY_RANGE_FADE_DISABLED
	_trails_mi.visible = false
	_trails_mi.set_meta("no_batch", true)
	add_child(_trails_mi)


# ==============================================================================
# PUBLIC BINDING & CROSS-MODULE API CONTRACT
# ==============================================================================

func bind_atc(atc: Node) -> void:
	_atc = atc
	_register_jets_with_atc()


func bind_c4isr(c4isr: Node) -> void:
	_c4isr = c4isr


func bind_exercise(ex: Node) -> void:
	_exercise = ex


func get_jet_node(index: int) -> Node3D:
	if index == 0:
		return _jet_1
	if index == 1:
		return _jet_2
	return null


func get_jet_nodes() -> Array:
	return _jet_nodes_arr


func is_ready_for_scramble(require_pair: bool = false) -> bool:
	var ready_cnt := 0
	if _jet_1 != null and _jet_1.is_ready_for_scramble():
		ready_cnt += 1
	if _jet_2 != null and _jet_2.is_ready_for_scramble():
		ready_cnt += 1
	return ready_cnt >= (2 if require_pair else 1)


func has_airborne_jet() -> bool:
	return (
		(_jet_1 != null and _jet_1.is_airborne())
		or (_jet_2 != null and _jet_2.is_airborne())
	)


func get_squadron_status() -> Dictionary:
	_refresh_squadron_status_in_place()
	return _status_dict


func scramble_cap(sector_id: String = "north_adiz", pair_mode: bool = true) -> bool:
	var norm_sec := _normalize_sector_id(sector_id)
	return _dispatch_squadron_mission("CAP", norm_sec, "", pair_mode)


func scramble_intercept(track_id: String, pair_mode: bool = true) -> bool:
	var tid := track_id.strip_edges()
	return _dispatch_squadron_mission("INTERCEPT", _sector_id, tid, pair_mode)


func scramble_recon(sector_id: String = "outer_islands", pair_mode: bool = false) -> bool:
	var norm_sec := _normalize_sector_id(sector_id if not sector_id.is_empty() else "outer_islands")
	return _dispatch_squadron_mission("RECON", norm_sec, "", pair_mode)


func scramble_exercise(pair_mode: bool = true) -> bool:
	return _dispatch_squadron_mission("EXERCISE", "archipelago", "", pair_mode)


func recall_to_base(immediate_abort: bool = false) -> bool:
	_resolve_missing_world_refs()
	var acted := false
	_squadron_rtb_active = true
	_target_track_id = ""
	if _jet_1 != null and _jet_1.command_rtb(immediate_abort, false):
		acted = true
	if _jet_2 != null:
		var hold_for_lead := _jet_1 != null and (_jet_1.is_airborne() or _jet_1.is_occupying_runway())
		if _jet_2.command_rtb(immediate_abort, hold_for_lead):
			acted = true
	if acted:
		_active_mission_type = "RTB"
		radio_announced.emit("[SU-30MK2] Toàn biên đội nhận lệnh thu hồi về sân đỗ QRA P-I -> Tuần tự tiếp cận ĐB 09 (PAPI-4)!")
		_refresh_squadron_status_in_place()
		squadron_status_changed.emit()
	return acted


func reset_for_new_game() -> void:
	_release_all_atc_locks()
	_active_mission_type = "STANDBY"
	_sector_id = "north_adiz"
	_target_track_id = ""
	_pair_mode = true
	_pair_takeoff_active = false
	_pair_entered_runway = false
	_pair_lock_owner_callsign = ""
	_pair_lead_liftoff_t = -1.0
	_squadron_rtb_active = false
	if _jet_1 != null:
		_jet_1.reset_to_parked()
	if _jet_2 != null:
		_jet_2.reset_to_parked()
	_clear_all_vfx()
	_refresh_squadron_status_in_place()
	squadron_status_changed.emit()


# ==============================================================================
# MAIN 60 HZ ZERO-ALLOC LOOP
# ==============================================================================

func _process(delta: float) -> void:
	var dt := minf(delta, 0.05)
	_sim_t += dt

	_lazy_ref_accum += dt
	if _lazy_ref_accum >= 2.0:
		_lazy_ref_accum = 0.0
		_resolve_missing_world_refs()

	var vp := get_viewport()
	var cam := vp.get_camera_3d() if vp != null else null
	var obs_pos: Vector3 = cam.global_position if cam != null else Vector3.ZERO

	if _jet_1 != null:
		_jet_1.tick_flight(dt)
		_jet_1.sync_crew(dt, obs_pos)
	if _jet_2 != null:
		_jet_2.tick_flight(dt)
		_jet_2.sync_crew(dt, obs_pos)

	_coordinate_squadron_pair_rules(dt)
	_tick_flares_and_missiles(dt)
	_update_shared_vfx_mesh(dt)

	_telem_accum += dt
	if _telem_accum >= 0.25:
		_telem_accum = 0.0
		_push_atc_telemetry_4hz()
		_refresh_squadron_status_in_place()


# ==============================================================================
# SQUADRON DISPATCH & PAIR COORDINATION
# ==============================================================================

func _dispatch_squadron_mission(mission_type: String, sector_id: String, track_id: String, pair_mode: bool) -> bool:
	_resolve_missing_world_refs()
	var j1_air := _jet_1 != null and _jet_1.is_airborne()
	var j2_air := _jet_2 != null and _jet_2.is_airborne()
	var j1_ready := _jet_1 != null and _jet_1.is_ready_for_scramble()
	var j2_ready := _jet_2 != null and _jet_2.is_ready_for_scramble()

	if not j1_air and not j2_air and _is_storm_hold_active():
		radio_announced.emit("[SU-30MK2] Tạm hoãn xuất kích QRA: Không phận đang TẠM HOÃN DO BÃO (STOP BAR ĐỎ)!")
		return false

	_active_mission_type = mission_type
	_sector_id = sector_id
	_target_track_id = track_id
	_squadron_rtb_active = false

	# Case 1: One or both jets already airborne -> retask immediately (and update any jet in takeoff sequence / scramble wingman!)
	if j1_air or j2_air:
		_pair_mode = pair_mode
		if j1_air:
			_jet_1.assign_airborne_mission(mission_type, sector_id, track_id)
		elif _jet_1 != null and _jet_1.is_in_takeoff_sequence():
			_jet_1.update_pending_mission(mission_type, sector_id, track_id)
		if j2_air:
			_jet_2.assign_airborne_mission(mission_type, sector_id, track_id)
		elif _jet_2 != null and _jet_2.is_in_takeoff_sequence():
			_jet_2.update_pending_mission(mission_type, sector_id, track_id)
		if pair_mode and not _is_storm_hold_active():
			if not j2_air and j2_ready:
				_jet_2.start_scramble(mission_type, sector_id, track_id, false)
			elif not j1_air and j1_ready:
				_jet_1.start_scramble(mission_type, sector_id, track_id, false)
		_emit_dispatch_radio(mission_type, sector_id, track_id, j1_air and j2_air or pair_mode)
		_refresh_squadron_status_in_place()
		squadron_status_changed.emit()
		return true

	# Case 2: Ground QRA launch
	if pair_mode and j1_ready and j2_ready:
		_pair_mode = true
		_pair_takeoff_active = true
		_pair_entered_runway = false
		_pair_lock_owner_callsign = ""
		_pair_lead_liftoff_t = -1.0
		_jet_1.start_scramble(mission_type, sector_id, track_id, true)
		_jet_2.start_scramble(mission_type, sector_id, track_id, true)
		_emit_dispatch_radio(mission_type, sector_id, track_id, true)
		_refresh_squadron_status_in_place()
		squadron_status_changed.emit()
		return true

	if j1_ready:
		_pair_mode = false
		_pair_takeoff_active = false
		_pair_lock_owner_callsign = ""
		_pair_lead_liftoff_t = -1.0
		_jet_1.start_scramble(mission_type, sector_id, track_id, false)
		_emit_dispatch_radio(mission_type, sector_id, track_id, false)
		_refresh_squadron_status_in_place()
		squadron_status_changed.emit()
		return true

	if j2_ready:
		_pair_mode = false
		_pair_takeoff_active = false
		_pair_lock_owner_callsign = ""
		_pair_lead_liftoff_t = -1.0
		_jet_2.start_scramble(mission_type, sector_id, track_id, false)
		_emit_dispatch_radio(mission_type, sector_id, track_id, false)
		_refresh_squadron_status_in_place()
		squadron_status_changed.emit()
		return true

	radio_announced.emit("[SU-30MK2] Biên đội đang tái trang bị hoặc trong pha tiếp cận, chưa thể xuất kích ngay.")
	return false


func _emit_dispatch_radio(mission_type: String, sector_id: String, track_id: String, is_pair: bool) -> void:
	var pair_txt := "biên đội 2 chiếc 8581 & 8582" if is_pair else "chiếc trực chiến"
	match mission_type:
		"INTERCEPT":
			var t_lbl := track_id if not track_id.is_empty() else "mục tiêu lạ"
			radio_announced.emit("[SU-30MK2 QRA] BÁO ĐỘNG ĐÁNH CHẶN! Xuất kích %s chặn mục tiêu %s (ưu tiên ĐB 09)!" % [pair_txt, t_lbl])
		"RECON":
			radio_announced.emit("[SU-30MK2 QRA] Xuất kích %s trinh sát không ảnh khu vực %s (420m)!" % [pair_txt, _sector_label_vi(sector_id)])
		"EXERCISE":
			radio_announced.emit("[SU-30MK2 QRA] Xuất kích %s tham gia Diễn Tập Bắn Đạn Thật Liên Quân!" % pair_txt)
		_:
			radio_announced.emit("[SU-30MK2 QRA] Xuất kích %s tuần tra phòng không CAP %s (độ cao 420m)!" % [pair_txt, _sector_label_vi(sector_id)])


func _coordinate_squadron_pair_rules(_dt: float) -> void:
	# Release shared QRA pair runway lock ONLY once BOTH jets are clear (X >= 170, Y >= RWY_Y + 12.0) or aborted off runway
	if _pair_takeoff_active:
		var j1_on_rwy := _jet_1 != null and _jet_1.is_occupying_runway()
		var j2_on_rwy := _jet_2 != null and _jet_2.is_occupying_runway()
		if j1_on_rwy or j2_on_rwy:
			_pair_entered_runway = true
		var any_departing := (_jet_1 != null and _jet_1.is_in_takeoff_sequence()) or (_jet_2 != null and _jet_2.is_in_takeoff_sequence())
		if not _pair_entered_runway:
			if not any_departing:
				if not _pair_lock_owner_callsign.is_empty() and _atc != null and is_instance_valid(_atc):
					_atc.call("release_runway", _pair_lock_owner_callsign)
				_pair_lock_owner_callsign = ""
				_pair_takeoff_active = false
				_pair_lead_liftoff_t = -1.0
		else:
			var j1_clear := _jet_1 == null or _jet_1.is_takeoff_departure_clear() or _jet_1.is_clear_north_of_runway()
			var j2_clear := _jet_2 == null or _jet_2.is_takeoff_departure_clear() or _jet_2.is_clear_north_of_runway()
			if j1_clear and j2_clear:
				if not _pair_lock_owner_callsign.is_empty() and _atc != null and is_instance_valid(_atc):
					_atc.call("release_runway", _pair_lock_owner_callsign)
				_pair_lock_owner_callsign = ""
				_pair_takeoff_active = false
				_pair_entered_runway = false
				_pair_lead_liftoff_t = -1.0

	# Auto-reset active mission back to STANDBY once both jets are safely back on QRA apron
	if _active_mission_type != "STANDBY":
		var j1_home := _jet_1 == null or _jet_1._phase == Phase.PARKED_QRA or _jet_1._phase == Phase.REFUEL_REARM
		var j2_home := _jet_2 == null or _jet_2._phase == Phase.PARKED_QRA or _jet_2._phase == Phase.REFUEL_REARM
		if j1_home and j2_home:
			_active_mission_type = "STANDBY"
			_target_track_id = ""
			_squadron_rtb_active = false


func _on_pair_lead_cleared_takeoff(callsign: String) -> void:
	_pair_lock_owner_callsign = callsign


func _on_pair_lead_liftoff() -> void:
	if _pair_lead_liftoff_t < 0.0:
		_pair_lead_liftoff_t = _sim_t


func _can_pair_wingman_roll_takeoff() -> bool:
	if not _pair_takeoff_active:
		return true
	if _jet_1 == null or _jet_1.is_clear_north_of_runway():
		return true
	if _pair_lead_liftoff_t >= 0.0 and (_sim_t - _pair_lead_liftoff_t) >= PAIR_TAKEOFF_INTERVAL_SEC:
		return true
	return false


func _is_partner_landing_or_on_runway(requester_index: int) -> bool:
	var other: Su30JetController = _jet_2 if requester_index == 0 else _jet_1
	if other == null:
		return false
	return other.is_landing_or_on_runway()


func _get_partner_jet(index: int) -> Su30JetController:
	return _jet_2 if index == 0 else _jet_1


func _is_cinematic_playing() -> bool:
	return _game_state != null and bool(_game_state.get("cinematic_playing"))


func _is_storm_hold_active() -> bool:
	if _atc != null and is_instance_valid(_atc) and str(_atc.get("airspace_mode")) == AirfieldATCController.MODE_STORM_HOLD:
		return true
	return _game_state != null and float(_game_state.get("storm_factor")) > 0.60


func _get_active_roe() -> String:
	if _fleet_cmd != null and is_instance_valid(_fleet_cmd) and _fleet_cmd.has_method("get_roe"):
		return str(_fleet_cmd.call("get_roe"))
	return "PEACEFUL"


func _is_audio_muted_for_interior() -> bool:
	if _game_state != null and bool(_game_state.get("title_screen_open")):
		return true
	if _interior_mgr != null and bool(_interior_mgr.get("is_inside_interior")):
		if _interior_mgr.has_method("is_external_uav_pilot_view_active") and bool(_interior_mgr.call("is_external_uav_pilot_view_active")):
			return false
		return true
	return false


# ==============================================================================
# C4ISR & LIVE-FIRE EXERCISE TARGET LOOKUP (ZERO ALLOC)
# ==============================================================================

func _resolve_intercept_target_into_scratch(from_pos: Vector3, preferred_id: String, mission_type: String) -> bool:
	_target_scratch["found"] = false
	_target_scratch["id"] = ""
	_target_scratch["callsign"] = ""
	_target_scratch["type"] = "BOGEY-AIR"
	_target_scratch["domain"] = "AIR"
	_target_scratch["iff"] = "UNKNOWN"
	_target_scratch["pos"] = Vector3.ZERO
	_target_scratch["vel"] = Vector3.ZERO
	_target_scratch["is_exercise"] = false

	# 1. Exercise target acquisition when in EXERCISE mode or EX-* track
	if mission_type == "EXERCISE" or preferred_id.begins_with("EX-"):
		if _exercise != null and is_instance_valid(_exercise) and _exercise.has_method("is_exercise_active"):
			if bool(_exercise.call("is_exercise_active")):
				if not preferred_id.is_empty() and _exercise.has_method("is_target_alive") and bool(_exercise.call("is_target_alive", preferred_id)):
					var ep: Vector3 = _exercise.call("get_target_live_pos", preferred_id, Vector3.ZERO) as Vector3
					var ev: Vector3 = _exercise.call("get_target_live_vel", preferred_id) as Vector3
					var is_sea := preferred_id.contains("SEA")
					var is_shore := preferred_id.contains("SHR") or preferred_id.contains("SHORE")
					_target_scratch["found"] = true
					_target_scratch["id"] = preferred_id
					_target_scratch["callsign"] = preferred_id
					_target_scratch["type"] = "BOGEY-SEA" if is_sea else ("EX-SHORE" if is_shore else "BOGEY-AIR")
					_target_scratch["domain"] = "SEA" if is_sea else ("SHORE" if is_shore else "AIR")
					_target_scratch["iff"] = "HOSTILE"
					_target_scratch["pos"] = ep
					_target_scratch["vel"] = ev
					_target_scratch["is_exercise"] = true
					return true
				if _exercise.has_method("get_nearest_alive_target"):
					for kind_pref: String in EXERCISE_KIND_ORDER:
						var cand_v: Variant = _exercise.call("get_nearest_alive_target", from_pos, kind_pref)
						if cand_v is Dictionary and not (cand_v as Dictionary).is_empty():
							var td := cand_v as Dictionary
							_target_scratch["found"] = true
							_target_scratch["id"] = str(td.get("id", ""))
							_target_scratch["callsign"] = str(td.get("name", _target_scratch["id"]))
							var tk := str(td.get("kind", kind_pref))
							_target_scratch["type"] = "BOGEY-SEA" if tk == "SEA" else ("EX-SHORE" if tk == "SHORE" else "BOGEY-AIR")
							_target_scratch["domain"] = tk
							_target_scratch["iff"] = "HOSTILE"
							_target_scratch["pos"] = td.get("pos", Vector3.ZERO) as Vector3
							_target_scratch["vel"] = td.get("vel", Vector3.ZERO) as Vector3
							_target_scratch["is_exercise"] = true
							return true

	# 2. Live C4ISR network track lookup (uses pre-allocated _active_tracks_view)
	if _c4isr != null and is_instance_valid(_c4isr) and _c4isr.has_method("get_active_tracks"):
		var tracks_v: Variant = _c4isr.call("get_active_tracks")
		if tracks_v is Array:
			var tracks := tracks_v as Array
			var best_idx := -1
			var best_score := -999999
			for i in range(tracks.size()):
				var tr_v: Variant = tracks[i]
				if not (tr_v is Dictionary):
					continue
				var tr := tr_v as Dictionary
				if not bool(tr.get("active", false)) or bool(tr.get("retreating", false)):
					continue
				var tid := str(tr.get("id", ""))
				if not preferred_id.is_empty() and tid == preferred_id:
					best_idx = i
					break
				if not preferred_id.is_empty():
					continue
				var t_type := str(tr.get("type", ""))
				var t_iff := str(tr.get("iff", ""))
				if t_iff == "CIVIL_SAFE":
					continue
				var sc := 0
				if t_type == "BOGEY-AIR":
					sc = 400
				elif t_type == "CIVIL-UNID":
					sc = 300
				elif t_type == "BOGEY-RIG":
					sc = 250
				elif t_type == "BOGEY-SEA":
					sc = 200
				else:
					sc = 150
				if bool(tr.get("is_exercise", false)):
					sc += 100
				var tp := tr.get("pos", Vector3.ZERO) as Vector3
				sc -= mini(int(from_pos.distance_to(tp) * 0.02), 90)
				if sc > best_score:
					best_score = sc
					best_idx = i
			if best_idx >= 0:
				var chosen := tracks[best_idx] as Dictionary
				_target_scratch["found"] = true
				_target_scratch["id"] = str(chosen.get("id", ""))
				_target_scratch["callsign"] = str(chosen.get("callsign", _target_scratch["id"]))
				_target_scratch["type"] = str(chosen.get("type", "BOGEY-AIR"))
				_target_scratch["domain"] = str(chosen.get("domain", "AIR"))
				_target_scratch["iff"] = str(chosen.get("iff", "UNKNOWN"))
				_target_scratch["pos"] = chosen.get("pos", Vector3.ZERO) as Vector3
				_target_scratch["vel"] = chosen.get("vel", Vector3.ZERO) as Vector3
				_target_scratch["is_exercise"] = bool(chosen.get("is_exercise", false))
				return true

	return false


func _resolve_missing_world_refs() -> void:
	var tree := get_tree()
	if tree == null:
		return
	if _atc == null or not is_instance_valid(_atc):
		_atc = tree.get_first_node_in_group("airfield_atc_controller")
		if _atc != null:
			_register_jets_with_atc()
	if _c4isr == null or not is_instance_valid(_c4isr):
		_c4isr = tree.get_first_node_in_group("airspace_c4isr_network")
	if _exercise == null or not is_instance_valid(_exercise):
		_exercise = tree.get_first_node_in_group("live_fire_exercise_director")
	if _fleet_cmd == null or not is_instance_valid(_fleet_cmd):
		_fleet_cmd = tree.get_first_node_in_group("fleet_command_manager")
	if _missile_sim == null or not is_instance_valid(_missile_sim):
		_missile_sim = tree.get_first_node_in_group("missile_defense_simulator")


func _register_jets_with_atc() -> void:
	if _atc == null or not is_instance_valid(_atc) or not _atc.has_method("register_aircraft"):
		return
	if _jet_1 != null:
		_atc.call("register_aircraft", "su30_1", {
			"callsign": "SU-30MK2 8581",
			"short_callsign": "SU-30 8581",
			"role": "MILITARY",
			"schedule": "TRỰC QRA 24/7",
			"mission_vi": "TIÊM KÍCH ĐÁNH CHẶN",
			"stand_id": "QRA-F1",
			"phase_vi": _jet_1.get_flight_phase(),
			"pos": _jet_1.get_aircraft_world_pos(),
			"alt_m": _jet_1.get_altitude_m(),
			"speed_kmh": _jet_1.get_airspeed_kmh(),
			"knots": _jet_1.get_airspeed_knots(),
			"node_ref": _jet_1,
		})
	if _jet_2 != null:
		_atc.call("register_aircraft", "su30_2", {
			"callsign": "SU-30MK2 8582",
			"short_callsign": "SU-30 8582",
			"role": "MILITARY",
			"schedule": "TRỰC QRA 24/7",
			"mission_vi": "TIÊM KÍCH HỘ TỐNG",
			"stand_id": "QRA-F2",
			"phase_vi": _jet_2.get_flight_phase(),
			"pos": _jet_2.get_aircraft_world_pos(),
			"alt_m": _jet_2.get_altitude_m(),
			"speed_kmh": _jet_2.get_airspeed_kmh(),
			"knots": _jet_2.get_airspeed_knots(),
			"node_ref": _jet_2,
		})


func _push_atc_telemetry_4hz() -> void:
	if _atc == null or not is_instance_valid(_atc):
		return
	if _jet_1 != null:
		_jet_1.push_atc_telemetry(_atc)
	if _jet_2 != null:
		_jet_2.push_atc_telemetry(_atc)
	if _pair_takeoff_active and not _pair_lock_owner_callsign.is_empty():
		if _atc.has_method("refresh_runway_lock"):
			_atc.call("refresh_runway_lock", _pair_lock_owner_callsign)


func _release_all_atc_locks() -> void:
	if _atc != null and is_instance_valid(_atc):
		if _atc.has_method("set_aircraft_landing_state"):
			_atc.call("set_aircraft_landing_state", "su30_1", false, false)
			_atc.call("set_aircraft_landing_state", "su30_2", false, false)
		if _atc.has_method("release_runway"):
			_atc.call("release_runway", "SU-30MK2 8581")
			_atc.call("release_runway", "SU-30MK2 8582")
	_pair_lock_owner_callsign = ""
	_pair_takeoff_active = false
	_pair_entered_runway = false


func _refresh_squadron_status_in_place() -> void:
	var ready_cnt := 0
	var airborne_cnt := 0
	for idx in range(2):
		var jet: Su30JetController = _jet_1 if idx == 0 else _jet_2
		var jd: Dictionary = _jet_status_dicts[idx]
		if jet == null:
			continue
		var is_air := jet.is_airborne()
		var is_rdy := jet.is_ready_for_scramble()
		if is_air:
			airborne_cnt += 1
		if is_rdy:
			ready_cnt += 1
		jd["id"] = jet.aircraft_id
		jd["callsign"] = jet.callsign
		jd["tail_num"] = jet.tail_num
		jd["phase"] = _phase_to_code(jet._phase)
		jd["phase_vi"] = jet.get_flight_phase()
		jd["pos"] = jet.get_aircraft_world_pos()
		jd["alt_m"] = jet.get_altitude_m()
		jd["speed_kmh"] = jet.get_airspeed_kmh()
		jd["speed_kt"] = jet.get_airspeed_knots()
		jd["yaw"] = jet.get_aircraft_yaw()
		jd["airborne"] = is_air
		jd["ready"] = is_rdy
		jd["refuel_pct"] = jet.get_refuel_pct()

	var sq_state := "READY"
	if airborne_cnt > 0:
		sq_state = "RTB" if _squadron_rtb_active else ("INTERCEPT" if _active_mission_type == "INTERCEPT" else "AIRBORNE")
	elif ready_cnt == 0:
		var any_refuel := (
			(_jet_1 != null and _jet_1._phase == Phase.REFUEL_REARM)
			or (_jet_2 != null and _jet_2._phase == Phase.REFUEL_REARM)
		)
		sq_state = "REFUELING" if any_refuel else "SCRAMBLING"
	elif ready_cnt == 1:
		sq_state = "PARTIAL_READY"

	_status_dict["state"] = sq_state
	_status_dict["active_mission_type"] = _active_mission_type
	_status_dict["sector_id"] = _sector_id
	_status_dict["target_track_id"] = _target_track_id
	_status_dict["pair_mode"] = _pair_mode
	_status_dict["ready_count"] = ready_cnt
	_status_dict["airborne_count"] = airborne_cnt


# ==============================================================================
# SHARED 1-DC VFX ENGINE (VORTICES, CONTRAILS, FLARES, MISSILES - ZERO ALLOC)
# ==============================================================================

func spawn_flare_burst(world_pos: Vector3, jet_yaw: float, jet_speed: float) -> void:
	var sy := sin(jet_yaw)
	var cy := cos(jet_yaw)
	var fwd := Vector3(-sy, 0.0, -cy)
	var right := Vector3(cy, 0.0, -sy)
	for k in range(4):
		var slot := _flare_cursor % MAX_FLARES
		_flare_cursor += 1
		var side := -1.0 if (k % 2 == 0) else 1.0
		var spread := 14.0 + float(k) * 5.5
		_flare_pos[slot] = world_pos - fwd * (4.0 + float(k) * 2.2) + right * (side * 2.5)
		_flare_vel[slot] = fwd * (jet_speed * 0.35) + right * (side * spread) + Vector3(0.0, -6.5 - float(k) * 2.0, 0.0)
		_flare_max_life[slot] = 2.6 + float(k) * 0.25
		_flare_life[slot] = _flare_max_life[slot]


func launch_pooled_weapon(
	origin: Vector3,
	target_pos: Vector3,
	target_id: String,
	weapon_label: String,
	shooter_label: String,
	is_exercise: bool,
	is_air: bool,
	is_shore: bool
) -> void:
	var slot := -1
	for i in range(MAX_MISSILES):
		if _msl_active[i] == 0:
			slot = i
			break
	if slot < 0:
		slot = 0
	_msl_active[slot] = 1
	_msl_pos[slot] = origin
	_msl_prev[slot] = origin
	_msl_target[slot] = target_pos
	_msl_life[slot] = 4.0
	_msl_is_ex[slot] = 1 if is_exercise else 0
	_msl_is_air[slot] = 1 if is_air else 0
	_msl_is_shore[slot] = 1 if is_shore else 0
	_msl_target_ids[slot] = target_id
	_msl_weapons[slot] = weapon_label
	_msl_shooters[slot] = shooter_label

	if _audio_mgr != null and is_instance_valid(_audio_mgr) and _audio_mgr.has_method("play_vls_launch"):
		_audio_mgr.call("play_vls_launch")
	if is_exercise and _exercise != null and is_instance_valid(_exercise) and _exercise.has_method("register_shot_fired"):
		_exercise.call("register_shot_fired", weapon_label, shooter_label)


func _tick_flares_and_missiles(dt: float) -> void:
	for i in range(MAX_FLARES):
		var lf := _flare_life[i]
		if lf <= 0.0:
			continue
		lf = maxf(lf - dt, 0.0)
		_flare_life[i] = lf
		var v := _flare_vel[i]
		v.x *= maxf(1.0 - 0.85 * dt, 0.0)
		v.z *= maxf(1.0 - 0.85 * dt, 0.0)
		v.y -= 9.81 * 0.65 * dt
		_flare_vel[i] = v
		_flare_pos[i] = _flare_pos[i] + v * dt

	for i in range(MAX_MISSILES):
		if _msl_active[i] == 0:
			continue
		var lf_m := _msl_life[i] - dt
		_msl_life[i] = lf_m
		var tid := _msl_target_ids[i]
		var tgt := _msl_target[i]
		if _msl_is_ex[i] == 1 and _exercise != null and is_instance_valid(_exercise) and _exercise.has_method("get_target_live_pos"):
			tgt = _exercise.call("get_target_live_pos", tid, tgt) as Vector3
		elif _c4isr != null and is_instance_valid(_c4isr) and _c4isr.has_method("get_track_live_pos"):
			tgt = _c4isr.call("get_track_live_pos", tid, tgt) as Vector3
		_msl_target[i] = tgt

		var cur_p := _msl_pos[i]
		_msl_prev[i] = cur_p
		var to_t := tgt - cur_p
		var dist := to_t.length()
		var step := 460.0 * dt
		if dist <= maxf(step, 26.0) or lf_m <= 0.0:
			_msl_active[i] = 0
			_resolve_missile_impact(i, tgt)
		else:
			_msl_pos[i] = cur_p + (to_t / dist) * step


func _resolve_missile_impact(slot: int, hit_pos: Vector3) -> void:
	var tid := _msl_target_ids[slot]
	var wpn := _msl_weapons[slot]
	var shooter := _msl_shooters[slot]
	var is_ex := _msl_is_ex[slot] == 1
	var is_air := _msl_is_air[slot] == 1
	var is_shore := _msl_is_shore[slot] == 1

	if _audio_mgr != null and is_instance_valid(_audio_mgr) and _audio_mgr.has_method("play_missile_explosion"):
		_audio_mgr.call("play_missile_explosion")

	if is_ex:
		if _exercise != null and is_instance_valid(_exercise) and _exercise.has_method("register_weapon_hit"):
			var hit_r := 48.0 if is_air else 58.0
			var dmg := 160.0 if is_air else 220.0
			_exercise.call("register_weapon_hit", hit_pos, hit_r, dmg, wpn, shooter)
	else:
		var neutralized := false
		if _c4isr != null and is_instance_valid(_c4isr) and _c4isr.has_method("neutralize_track_by_aircraft"):
			neutralized = bool(_c4isr.call("neutralize_track_by_aircraft", tid, shooter, wpn))
		if not neutralized and _missile_sim != null and is_instance_valid(_missile_sim):
			if is_air and _missile_sim.has_method("spawn_airburst_impact"):
				_missile_sim.call("spawn_airburst_impact", hit_pos, 1.0)
			elif not is_air and _missile_sim.has_method("spawn_shore_or_water_impact"):
				_missile_sim.call("spawn_shore_or_water_impact", hit_pos, is_shore, 1.15)


func _clear_all_vfx() -> void:
	for i in range(VORTEX_RING_LEN):
		_vtx_a0[i] = 99.0
		_vtx_a1[i] = 99.0
	for i in range(CONTRAIL_RING_LEN):
		_ctr_a0[i] = 99.0
		_ctr_a1[i] = 99.0
	for i in range(MAX_FLARES):
		_flare_life[i] = 0.0
	for i in range(MAX_MISSILES):
		_msl_active[i] = 0
	if _trails_mesh != null:
		if _trails_surf_open:
			_trails_mesh.surface_end()
			_trails_surf_open = false
		_trails_mesh.clear_surfaces()
	if _trails_mi != null:
		_trails_mi.visible = false
	_trails_had_geom = false


func _update_shared_vfx_mesh(dt: float) -> void:
	if _trails_mesh == null or _trails_mi == null:
		return

	# Age all trail ring points
	var any_alive := false
	for i in range(VORTEX_RING_LEN):
		if _vtx_a0[i] < VORTEX_MAX_AGE_S:
			_vtx_a0[i] += dt
			if _vtx_a0[i] < VORTEX_MAX_AGE_S:
				any_alive = true
		if _vtx_a1[i] < VORTEX_MAX_AGE_S:
			_vtx_a1[i] += dt
			if _vtx_a1[i] < VORTEX_MAX_AGE_S:
				any_alive = true

	for i in range(CONTRAIL_RING_LEN):
		if _ctr_a0[i] < CONTRAIL_MAX_AGE_S:
			_ctr_a0[i] += dt
			if _ctr_a0[i] < CONTRAIL_MAX_AGE_S:
				any_alive = true
		if _ctr_a1[i] < CONTRAIL_MAX_AGE_S:
			_ctr_a1[i] += dt
			if _ctr_a1[i] < CONTRAIL_MAX_AGE_S:
				any_alive = true

	# Sample new trail points at fixed interval when airborne
	_trail_sample_accum += dt
	if _trail_sample_accum >= TRAIL_SAMPLE_INTERVAL:
		_trail_sample_accum = 0.0
		if _jet_1 != null and _jet_1.is_airborne():
			if absf(_jet_1._cur_roll) > VORTEX_ROLL_THRESHOLD_RAD:
				var xf0 := _jet_1.get_aircraft_transform()
				_vtx_l0[_vtx_head_0] = xf0 * Vector3(-7.35, 2.05, 4.10)
				_vtx_r0[_vtx_head_0] = xf0 * Vector3(7.35, 2.05, 4.10)
				_vtx_a0[_vtx_head_0] = 0.0
				_vtx_head_0 = (_vtx_head_0 + 1) % VORTEX_RING_LEN
				any_alive = true
			if _jet_1.get_aircraft_world_pos().y > CONTRAIL_ALT_THRESHOLD_M:
				var xf0c := _jet_1.get_aircraft_transform()
				_ctr_l0[_ctr_head_0] = xf0c * Vector3(-1.35, 2.02, 10.2)
				_ctr_r0[_ctr_head_0] = xf0c * Vector3(1.35, 2.02, 10.2)
				_ctr_a0[_ctr_head_0] = 0.0
				_ctr_head_0 = (_ctr_head_0 + 1) % CONTRAIL_RING_LEN
				any_alive = true

		if _jet_2 != null and _jet_2.is_airborne():
			if absf(_jet_2._cur_roll) > VORTEX_ROLL_THRESHOLD_RAD:
				var xf1 := _jet_2.get_aircraft_transform()
				_vtx_l1[_vtx_head_1] = xf1 * Vector3(-7.35, 2.05, 4.10)
				_vtx_r1[_vtx_head_1] = xf1 * Vector3(7.35, 2.05, 4.10)
				_vtx_a1[_vtx_head_1] = 0.0
				_vtx_head_1 = (_vtx_head_1 + 1) % VORTEX_RING_LEN
				any_alive = true
			if _jet_2.get_aircraft_world_pos().y > CONTRAIL_ALT_THRESHOLD_M:
				var xf1c := _jet_2.get_aircraft_transform()
				_ctr_l1[_ctr_head_1] = xf1c * Vector3(-1.35, 2.02, 10.2)
				_ctr_r1[_ctr_head_1] = xf1c * Vector3(1.35, 2.02, 10.2)
				_ctr_a1[_ctr_head_1] = 0.0
				_ctr_head_1 = (_ctr_head_1 + 1) % CONTRAIL_RING_LEN
				any_alive = true

	for i in range(MAX_FLARES):
		if _flare_life[i] > 0.0:
			any_alive = true
			break
	if not any_alive:
		for i in range(MAX_MISSILES):
			if _msl_active[i] == 1:
				any_alive = true
				break

	if not any_alive:
		if _trails_had_geom:
			if _trails_surf_open:
				_trails_mesh.surface_end()
				_trails_surf_open = false
			_trails_mesh.clear_surfaces()
			_trails_mi.visible = false
			_trails_had_geom = false
		return

	if _trails_surf_open:
		_trails_mesh.surface_end()
		_trails_surf_open = false
	_trails_mesh.clear_surfaces()

	_emit_ring_ribbon(_vtx_l0, _vtx_a0, _vtx_head_0, VORTEX_RING_LEN, VORTEX_MAX_AGE_S, 0.34, Color(0.86, 0.93, 1.0, 0.42))
	_emit_ring_ribbon(_vtx_r0, _vtx_a0, _vtx_head_0, VORTEX_RING_LEN, VORTEX_MAX_AGE_S, 0.34, Color(0.86, 0.93, 1.0, 0.42))
	_emit_ring_ribbon(_vtx_l1, _vtx_a1, _vtx_head_1, VORTEX_RING_LEN, VORTEX_MAX_AGE_S, 0.34, Color(0.86, 0.93, 1.0, 0.42))
	_emit_ring_ribbon(_vtx_r1, _vtx_a1, _vtx_head_1, VORTEX_RING_LEN, VORTEX_MAX_AGE_S, 0.34, Color(0.86, 0.93, 1.0, 0.42))

	_emit_ring_ribbon(_ctr_l0, _ctr_a0, _ctr_head_0, CONTRAIL_RING_LEN, CONTRAIL_MAX_AGE_S, 0.62, Color(0.92, 0.96, 1.0, 0.24))
	_emit_ring_ribbon(_ctr_r0, _ctr_a0, _ctr_head_0, CONTRAIL_RING_LEN, CONTRAIL_MAX_AGE_S, 0.62, Color(0.92, 0.96, 1.0, 0.24))
	_emit_ring_ribbon(_ctr_l1, _ctr_a1, _ctr_head_1, CONTRAIL_RING_LEN, CONTRAIL_MAX_AGE_S, 0.62, Color(0.92, 0.96, 1.0, 0.24))
	_emit_ring_ribbon(_ctr_r1, _ctr_a1, _ctr_head_1, CONTRAIL_RING_LEN, CONTRAIL_MAX_AGE_S, 0.62, Color(0.92, 0.96, 1.0, 0.24))

	# Emit bright pooled warning flares (cross-quads, 0 dynamic lights)
	for i in range(MAX_FLARES):
		var lf := _flare_life[i]
		if lf <= 0.0:
			continue
		var frac := clampf(lf / maxf(_flare_max_life[i], 0.1), 0.0, 1.0)
		var p := _flare_pos[i]
		var sz := lerpf(0.8, 2.8, frac)
		var col_core := Color(1.0, 0.88, 0.48, 0.92 * frac)
		var col_tail := Color(1.0, 0.56, 0.18, 0.50 * frac)
		_emit_cross_diamond(p, sz, col_core)
		var tail_p := p - _flare_vel[i].normalized() * (6.5 * frac)
		_emit_ribbon_segment(p, tail_p, sz * 0.45, col_core, col_tail)

	# Emit pooled missile / cannon streaks
	for i in range(MAX_MISSILES):
		if _msl_active[i] == 0:
			continue
		var p_now := _msl_pos[i]
		var dir := (p_now - _msl_prev[i]).normalized()
		if dir.length_squared() < 0.01:
			dir = Vector3.FORWARD
		var p_tail := p_now - dir * 32.0
		_emit_cross_diamond(p_now, 2.2, Color(1.0, 0.92, 0.68, 0.95))
		_emit_ribbon_segment(p_now, p_tail, 0.85, Color(1.0, 0.72, 0.30, 0.88), Color(0.95, 0.95, 1.0, 0.08))

	if _trails_surf_open:
		_trails_mesh.surface_end()
		_trails_surf_open = false
		_trails_mi.visible = true
		_trails_had_geom = true
	else:
		_trails_mi.visible = false
		_trails_had_geom = false


func _ensure_trails_surface_open() -> void:
	if not _trails_surf_open:
		_trails_mesh.surface_begin(Mesh.PRIMITIVE_TRIANGLES, _trails_mat)
		_trails_surf_open = true


func _emit_ring_ribbon(
	pts: PackedVector3Array,
	ages: PackedFloat32Array,
	head: int,
	ring_len: int,
	max_age: float,
	half_w: float,
	base_col: Color
) -> bool:
	var any := false
	for k in range(ring_len - 1):
		var idx_a := (head - 1 - k + ring_len * 2) % ring_len
		var idx_b := (head - 2 - k + ring_len * 2) % ring_len
		var age_a := ages[idx_a]
		var age_b := ages[idx_b]
		if age_a >= max_age or age_b >= max_age or age_b < age_a:
			continue
		var pa := pts[idx_a]
		var pb := pts[idx_b]
		if pa.distance_squared_to(pb) > 250.0 * 250.0 or pa.distance_squared_to(pb) < 0.04:
			continue
		var fa := clampf(1.0 - (age_a / max_age), 0.0, 1.0)
		var fb := clampf(1.0 - (age_b / max_age), 0.0, 1.0)
		var ca := Color(base_col.r, base_col.g, base_col.b, base_col.a * fa)
		var cb := Color(base_col.r, base_col.g, base_col.b, base_col.a * fb)
		_emit_ribbon_segment(pa, pb, half_w * lerpf(1.45, 0.65, fa), ca, cb)
		any = true
	return any


func _emit_ribbon_segment(pa: Vector3, pb: Vector3, half_w: float, ca: Color, cb: Color) -> void:
	_ensure_trails_surface_open()
	var seg := pb - pa
	var side := seg.cross(Vector3.UP)
	if side.length_squared() < 0.0001:
		side = Vector3.RIGHT
	else:
		side = side.normalized()
	var s := side * half_w
	var up := Vector3.UP * (half_w * 0.65)
	# Horizontal ribbon quad
	_trails_mesh.surface_set_color(ca)
	_trails_mesh.surface_add_vertex(pa - s)
	_trails_mesh.surface_set_color(ca)
	_trails_mesh.surface_add_vertex(pa + s)
	_trails_mesh.surface_set_color(cb)
	_trails_mesh.surface_add_vertex(pb + s)
	_trails_mesh.surface_set_color(ca)
	_trails_mesh.surface_add_vertex(pa - s)
	_trails_mesh.surface_set_color(cb)
	_trails_mesh.surface_add_vertex(pb + s)
	_trails_mesh.surface_set_color(cb)
	_trails_mesh.surface_add_vertex(pb - s)
	# Vertical fin quad (visible from side & cockpit views)
	_trails_mesh.surface_set_color(ca)
	_trails_mesh.surface_add_vertex(pa - up)
	_trails_mesh.surface_set_color(ca)
	_trails_mesh.surface_add_vertex(pa + up)
	_trails_mesh.surface_set_color(cb)
	_trails_mesh.surface_add_vertex(pb + up)
	_trails_mesh.surface_set_color(ca)
	_trails_mesh.surface_add_vertex(pa - up)
	_trails_mesh.surface_set_color(cb)
	_trails_mesh.surface_add_vertex(pb + up)
	_trails_mesh.surface_set_color(cb)
	_trails_mesh.surface_add_vertex(pb - up)


func _emit_cross_diamond(center: Vector3, radius: float, col: Color) -> void:
	_ensure_trails_surface_open()
	var rx := Vector3(radius, 0.0, 0.0)
	var ry := Vector3(0.0, radius, 0.0)
	var rz := Vector3(0.0, 0.0, radius)
	_trails_mesh.surface_set_color(col)
	_trails_mesh.surface_add_vertex(center - rx)
	_trails_mesh.surface_set_color(col)
	_trails_mesh.surface_add_vertex(center + ry)
	_trails_mesh.surface_set_color(col)
	_trails_mesh.surface_add_vertex(center + rx)
	_trails_mesh.surface_set_color(col)
	_trails_mesh.surface_add_vertex(center - rx)
	_trails_mesh.surface_set_color(col)
	_trails_mesh.surface_add_vertex(center + rx)
	_trails_mesh.surface_set_color(col)
	_trails_mesh.surface_add_vertex(center - ry)

	_trails_mesh.surface_set_color(col)
	_trails_mesh.surface_add_vertex(center - rz)
	_trails_mesh.surface_set_color(col)
	_trails_mesh.surface_add_vertex(center + ry)
	_trails_mesh.surface_set_color(col)
	_trails_mesh.surface_add_vertex(center + rz)
	_trails_mesh.surface_set_color(col)
	_trails_mesh.surface_add_vertex(center - rz)
	_trails_mesh.surface_set_color(col)
	_trails_mesh.surface_add_vertex(center + rz)
	_trails_mesh.surface_set_color(col)
	_trails_mesh.surface_add_vertex(center - ry)


# ==============================================================================
# PROCEDURAL 16-BIT PCM AL-31FP TWIN TURBOFAN AUDIO (0 EXTERNAL ASSETS)
# ==============================================================================

func _gen_al31fp_turbine_wav(duration: float) -> AudioStreamWAV:
	var fade_n := int(AUDIO_FADE_SEC * float(AUDIO_SAMPLE_RATE))
	var base_n := int(duration * float(AUDIO_SAMPLE_RATE))
	var n := base_n + fade_n
	var samples := PackedFloat32Array()
	samples.resize(n)

	var rng := RandomNumberGenerator.new()
	rng.seed = 20263085
	var lp_rumble := 0.0
	var lp_roar := 0.0
	for i in range(n):
		var t := float(i) / float(AUDIO_SAMPLE_RATE)
		var white := rng.randf_range(-1.0, 1.0)
		lp_rumble += (white - lp_rumble) * 0.055
		lp_roar += (white - lp_roar) * 0.24
		var turbine := (
			sin(TAU * 138.0 * t) * 0.14
			+ sin(TAU * 276.0 * t + 0.4) * 0.10
			+ sin(TAU * 720.0 * t + 1.1) * 0.055
			+ sin(TAU * 1180.0 * t) * 0.030
		)
		var pulse := 0.92 + 0.08 * sin(TAU * (3.0 / duration) * t)
		samples[i] = clampf((lp_rumble * 0.68 + lp_roar * 0.34 + turbine * 0.38) * pulse, -0.82, 0.82)

	var buf := PackedByteArray()
	buf.resize(base_n * 2)
	for i in range(base_n):
		var s := samples[i]
		if i < fade_n:
			var u := float(i) / float(fade_n)
			var w_in := 0.5 - 0.5 * cos(PI * u)
			s = samples[i] * w_in + samples[base_n + i] * (1.0 - w_in)
		var v := clampi(int(roundf(s * 32767.0)), -32767, 32767)
		buf[i * 2] = v & 0xFF
		buf[i * 2 + 1] = (v >> 8) & 0xFF

	var wav := AudioStreamWAV.new()
	wav.format = AudioStreamWAV.FORMAT_16_BITS
	wav.mix_rate = AUDIO_SAMPLE_RATE
	wav.stereo = false
	wav.data = buf
	wav.loop_mode = AudioStreamWAV.LOOP_FORWARD
	wav.loop_begin = 0
	wav.loop_end = base_n
	return wav


# ==============================================================================
# STATIC SECTOR & LABEL HELPERS
# ==============================================================================

static func _normalize_sector_id(raw: String) -> String:
	var s := raw.strip_edges().to_lower()
	match s:
		"north_adiz", "se_dk1", "oil_rig", "outer_islands", "archipelago":
			return s
		_:
			return "north_adiz"


static func _get_sector_orbit_center(sector_id: String) -> Vector3:
	match sector_id:
		"se_dk1":
			return Vector3(1150.0, CAP_ALT_Y, 950.0)
		"oil_rig":
			return Vector3(220.0, CAP_ALT_Y, 2250.0)
		"archipelago":
			return Vector3(0.0, CAP_ALT_Y, -200.0)
		_:
			return Vector3(0.0, CAP_ALT_Y, -900.0)


static func _get_sector_orbit_radius(sector_id: String) -> float:
	match sector_id:
		"oil_rig":
			return 1350.0
		"se_dk1":
			return 1400.0
		"archipelago":
			return 2600.0
		_:
			return 2200.0


static func _sector_label_vi(sector_id: String) -> String:
	match sector_id:
		"se_dk1":
			return "Đông Nam DK1/15"
		"oil_rig":
			return "Giàn Đại Hùng-TS"
		"outer_islands":
			return "Đảo Ngoài Khơi"
		"archipelago":
			return "Toàn Quần Đảo"
		_:
			return "Bắc ADIZ"


static func _phase_to_code(ph: Phase) -> String:
	match ph:
		Phase.PARKED_QRA:
			return "PARKED_QRA"
		Phase.SPOOL_UP_SCRAMBLE:
			return "SPOOL_UP_SCRAMBLE"
		Phase.TAXI_OUT_QRA:
			return "TAXI_OUT_QRA"
		Phase.TAKEOFF_AFTERBURNER:
			return "TAKEOFF_AFTERBURNER"
		Phase.PATROL_CAP:
			return "PATROL_CAP"
		Phase.INTERCEPT_DASH:
			return "INTERCEPT_DASH"
		Phase.DETERRENCE_FLYBY:
			return "DETERRENCE_FLYBY"
		Phase.HOLD_APPROACH:
			return "HOLD_APPROACH"
		Phase.FINAL_PAPI_FLARE:
			return "FINAL_PAPI_FLARE"
		Phase.ROLLOUT_DRAG_CHUTE:
			return "ROLLOUT_DRAG_CHUTE"
		Phase.REFUEL_REARM:
			return "REFUEL_REARM"
	return "PARKED_QRA"


# ==============================================================================
# INNER CLASS: INDIVIDUAL SU-30MK2 FIGHTER CONTROLLER (60 HZ ZERO-ALLOC)
# ==============================================================================

class Su30JetController extends Node3D:
	signal flight_phase_changed(phase_name: String)

	var jet_index: int = 0
	var aircraft_id: String = "su30_1"
	var callsign: String = "SU-30MK2 8581"
	var tail_num: String = "8581"
	var parked_pos: Vector3 = Vector3(43.0, 2.585, -378.0)
	var parked_yaw: float = -PI + 0.436332

	var _squadron: Su30SquadronAviation = null
	var _aircraft_root: Node3D = null
	var _hull_collider_data: Dictionary = {}
	var _canopy_pivot: Node3D = null
	var _ladder_node: Node3D = null
	var _gear_root: Node3D = null
	var _taileron_left: Node3D = null
	var _taileron_right: Node3D = null
	var _nozzle_left: Node3D = null
	var _nozzle_right: Node3D = null
	var _lights_mat: StandardMaterial3D = null
	var _afterburner_root: Node3D = null
	var _drag_chute_root: Node3D = null
	var _landing_beam: MeshInstance3D = null
	var _turbine_audio: AudioStreamPlayer3D = null
	var _crew_mount: VehicleCrewVisualMount = null
	var _living_ai: Node = null
	var _is_headless: bool = false

	var _phase: Phase = Phase.PARKED_QRA
	var _phase_t: float = 0.0
	var _sub_stage: int = 0
	var _wp_idx: int = 0
	var _anim_t: float = 0.0

	var _speed_mps: float = 0.0
	var _cur_yaw: float = 0.0
	var _cur_pitch: float = 0.0
	var _cur_roll: float = 0.0
	var _prev_pitch: float = 0.0
	var _prev_roll: float = 0.0
	var _throttle: float = 0.0
	var _afterburner_on: bool = false
	var _ab_blend: float = 0.0
	var _canopy_rad: float = CANOPY_OPEN_RAD
	var _gear_deploy_t: float = 1.0
	var _chute_deploy_t: float = 0.0
	var _obs_parked_blend: float = 1.0
	var _refuel_pct: float = 100.0
	var _touchdown_pitch_rad: float = 0.0

	var _mission_type: String = "CAP"
	var _sector_id: String = "north_adiz"
	var _target_track_id: String = ""
	var _in_pair_launch: bool = false
	var _has_rwy_lock: bool = false
	var _has_landing_clearance: bool = false
	var _waiting_atc: bool = false
	var _clearance_retry_t: float = 0.0
	var _rtb_after_liftoff: bool = false
	var _rtb_hold_for_lead: bool = false
	var _orbit_angle: float = 0.0
	var _hold_orbit_angle: float = 0.0
	var _deterrence_timer: float = 0.0
	var _civil_escort_timer: float = 0.0
	var _reattack_extend_t: float = 0.0
	var _intercept_engaged: bool = false

	var _pivot_stage: int = 0
	var _pivot_phi: float = 0.0
	var _pivot_start_pos: Vector3 = Vector3.ZERO
	var _pivot_start_yaw: float = 0.0
	var _pivot_dir: float = 1.0


	func _ready() -> void:
		add_to_group("airfield_aircraft")
		add_to_group("su30_fighter")


	func _exit_tree() -> void:
		if _turbine_audio != null and is_instance_valid(_turbine_audio):
			_turbine_audio.stop()
			_turbine_audio.stream = null
		if _squadron != null and _squadron._atc != null and is_instance_valid(_squadron._atc):
			if _squadron._atc.has_method("set_aircraft_landing_state"):
				_squadron._atc.call("set_aircraft_landing_state", aircraft_id, false, false)
			if _has_rwy_lock or _has_landing_clearance:
				if _squadron._atc.has_method("release_runway"):
					_squadron._atc.call("release_runway", callsign)
		_turbine_audio = null
		_squadron = null
		_aircraft_root = null
		AircraftColliderUtils.clear_compound_ref(_hull_collider_data)
		_canopy_pivot = null
		_ladder_node = null
		_gear_root = null
		_taileron_left = null
		_taileron_right = null
		_nozzle_left = null
		_nozzle_right = null
		_lights_mat = null
		_afterburner_root = null
		_drag_chute_root = null
		_landing_beam = null
		_crew_mount = null
		_living_ai = null


	func setup(
		sq: Su30SquadronAviation,
		idx: int,
		aid: String,
		cs: String,
		t_num: String,
		p_pos: Vector3,
		p_yaw: float,
		jet_wav: AudioStreamWAV,
		headless: bool
	) -> void:
		_squadron = sq
		jet_index = idx
		aircraft_id = aid
		callsign = cs
		tail_num = t_num
		parked_pos = p_pos
		parked_yaw = p_yaw
		_is_headless = headless

		_build_visuals_and_collider()
		_setup_crew_mount()
		_setup_turbine_audio(jet_wav)
		reset_to_parked()


	func bind_living_ai(living_ai: Node) -> void:
		_living_ai = living_ai
		if _crew_mount != null and is_instance_valid(_crew_mount):
			_crew_mount.bind_living_ai(living_ai)


	func sync_crew(dt: float, obs_pos: Vector3) -> void:
		if _crew_mount != null and is_instance_valid(_crew_mount):
			_crew_mount.sync_tick(dt, obs_pos)


	func _setup_crew_mount() -> void:
		if _aircraft_root == null or not is_instance_valid(_aircraft_root):
			return
		var id_prefix: String = "pil_su30_8581" if (tail_num == "8581" or jet_index == 0) else "pil_su30_8582"
		var slot_defs: Array[Dictionary] = []
		for si in range(Su30ModelBuilder.COCKPIT_SEAT_SLOTS.size()):
			var sd: Dictionary = Su30ModelBuilder.COCKPIT_SEAT_SLOTS[si].duplicate()
			sd["npc_id"] = "%s_%d" % [id_prefix, si + 1]
			sd["pose"] = "sit_pilot_stick"
			sd["helmet"] = "jet_helmet"
			sd["force_visible"] = false
			slot_defs.append(sd)
		_crew_mount = VehicleCrewVisualMount.new()
		_crew_mount.name = "CrewMount_Su30_%s" % tail_num
		add_child(_crew_mount)
		_crew_mount.setup_slots(_aircraft_root, slot_defs)
		if _living_ai != null and is_instance_valid(_living_ai):
			_crew_mount.bind_living_ai(_living_ai)


	# --------------------------------------------------------------------------
	# REQUIRED OBSERVER CAMERA & TELEMETRY CONTRACT
	# --------------------------------------------------------------------------

	func get_observer_camera_transform(mode: String = "tail") -> Transform3D:
		if _aircraft_root == null:
			return Transform3D.IDENTITY
		var xf := _aircraft_root.global_transform
		var basis_ortho := xf.basis.orthonormalized()
		var origin := xf.origin
		if mode == "cockpit":
			var cam_pos := origin + basis_ortho * COCKPIT_EYE_LOCAL
			var target := origin + basis_ortho * (COCKPIT_EYE_LOCAL + Vector3(0.0, -0.8, -80.0))
			var up_v := Vector3.UP.lerp(basis_ortho.y, 0.35).normalized()
			if up_v.length_squared() < 0.001:
				up_v = Vector3.UP
			var look_dir := (target - cam_pos).normalized()
			return Transform3D(Basis.looking_at(look_dir, up_v), cam_pos)

		var s := _obs_parked_blend * _obs_parked_blend * (3.0 - 2.0 * _obs_parked_blend)
		var parked_local := PARKED_CAM_F1_LOCAL if jet_index == 0 else PARKED_CAM_F2_LOCAL
		var arc_side := -12.0 if jet_index == 0 else 12.0
		var local_cam := TAIL_CAM_LOCAL.lerp(parked_local, s) + Vector3(sin(s * PI) * arc_side, 0.0, 0.0)
		var local_focus := Vector3(0.0, 2.6, -5.0).lerp(Vector3(0.0, 2.3, -1.0), s)
		var tail_pos := origin + basis_ortho * local_cam
		tail_pos.y = maxf(tail_pos.y, 4.2)
		var focus_pt := origin + basis_ortho * local_focus
		var chase_dir := (focus_pt - tail_pos).normalized()
		return Transform3D(Basis.looking_at(chase_dir, Vector3.UP), tail_pos)


	func get_aircraft_world_pos() -> Vector3:
		return _aircraft_root.global_position if _aircraft_root != null else parked_pos


	func get_aircraft_transform() -> Transform3D:
		return _aircraft_root.global_transform if _aircraft_root != null else Transform3D.IDENTITY


	func get_aircraft_yaw() -> float:
		return _cur_yaw


	func get_airspeed_kmh() -> float:
		return _speed_mps * GameState.MPS_TO_KMH


	func get_airspeed_knots() -> float:
		return get_airspeed_kmh() / 1.852


	func get_altitude_m() -> float:
		return maxf(get_aircraft_world_pos().y - RWY_Y, 0.0)


	func is_airborne() -> bool:
		return (
			_phase == Phase.PATROL_CAP
			or _phase == Phase.INTERCEPT_DASH
			or _phase == Phase.DETERRENCE_FLYBY
			or _phase == Phase.HOLD_APPROACH
			or _phase == Phase.FINAL_PAPI_FLARE
			or (_phase == Phase.TAKEOFF_AFTERBURNER and _aircraft_root != null and _aircraft_root.position.y > RWY_Y + 1.2)
		)


	func get_radar_range_m() -> float:
		return RADAR_RANGE_AIRBORNE_M if is_airborne() else 0.0


	func is_ready_for_scramble() -> bool:
		return _phase == Phase.PARKED_QRA


	func get_refuel_pct() -> float:
		return _refuel_pct


	func _is_held_by_commander() -> bool:
		var atc := _squadron._atc if _squadron != null else null
		if atc != null and is_instance_valid(atc) and atc.has_method("is_aircraft_held"):
			return bool(atc.call("is_aircraft_held", callsign))
		return false


	func get_flight_phase() -> String:
		var held_cmd := _is_held_by_commander()
		match _phase:
			Phase.PARKED_QRA:
				return "Chờ lệnh Thủ trưởng (HOLD)" if held_cmd else "Đậu QRA P-I"
			Phase.SPOOL_UP_SCRAMBLE:
				return "Khởi Động Tua-bin"
			Phase.TAXI_OUT_QRA:
				if _waiting_atc or (held_cmd and _sub_stage <= 1):
					return "Chờ lệnh Thủ trưởng (HOLD)" if held_cmd else "Chờ ATC ĐB 09"
				return "Lăn Ra Đường Băng"
			Phase.TAKEOFF_AFTERBURNER:
				return "Chạy Đà Tăng Lực"
			Phase.PATROL_CAP:
				return "Tuần Tra CAP 420m"
			Phase.INTERCEPT_DASH:
				return "Đánh Chặn Mục Tiêu"
			Phase.DETERRENCE_FLYBY:
				return "Bay Răn Đe"
			Phase.HOLD_APPROACH:
				return "Chờ lệnh Thủ trưởng (HOLD)" if held_cmd else "Chờ Hạ Cánh"
			Phase.FINAL_PAPI_FLARE:
				return "Tiếp Cận PAPI-4"
			Phase.ROLLOUT_DRAG_CHUTE:
				return "Xả Đà Dù Hãm"
			Phase.REFUEL_REARM:
				return "Nạp Dầu Tái Trang Bị"
		return "Đậu QRA P-I"


	func trigger_priority_sortie() -> bool:
		if _squadron != null:
			return _squadron.scramble_cap("north_adiz", true)
		return false


	func is_in_takeoff_sequence() -> bool:
		return (
			_phase == Phase.SPOOL_UP_SCRAMBLE
			or _phase == Phase.TAXI_OUT_QRA
			or _phase == Phase.TAKEOFF_AFTERBURNER
		)


	func is_takeoff_departure_clear() -> bool:
		if _aircraft_root == null:
			return false
		if is_airborne() and _phase != Phase.TAKEOFF_AFTERBURNER:
			return true
		var p := _aircraft_root.position
		return p.x >= 170.0 and p.y >= RWY_Y + 12.0


	func is_clear_north_of_runway() -> bool:
		if _aircraft_root == null:
			return true
		if is_airborne():
			return false
		return _aircraft_root.position.z <= QRA_RWY_CLEAR_Z


	func is_occupying_runway() -> bool:
		if _aircraft_root == null:
			return false
		if _phase == Phase.FINAL_PAPI_FLARE and _sub_stage >= 1:
			return true
		if _phase == Phase.ROLLOUT_DRAG_CHUTE and _aircraft_root.position.z > QRA_RWY_CLEAR_Z:
			return true
		if (_phase == Phase.TAXI_OUT_QRA or _phase == Phase.TAKEOFF_AFTERBURNER) and _aircraft_root.position.z > QRA_RWY_CLEAR_Z:
			return true
		return false


	func is_landing_or_on_runway() -> bool:
		if _phase == Phase.FINAL_PAPI_FLARE:
			return true
		if _phase == Phase.ROLLOUT_DRAG_CHUTE and _aircraft_root != null and _aircraft_root.position.z > QRA_RWY_CLEAR_Z:
			return true
		return false


	# --------------------------------------------------------------------------
	# COMMAND TRANSITIONS
	# --------------------------------------------------------------------------

	func reset_to_parked() -> void:
		_has_rwy_lock = false
		_has_landing_clearance = false
		_waiting_atc = false
		_in_pair_launch = false
		_rtb_after_liftoff = false
		_rtb_hold_for_lead = false
		_intercept_engaged = false
		_speed_mps = 0.0
		_cur_yaw = parked_yaw
		_cur_pitch = 0.0
		_cur_roll = 0.0
		_prev_pitch = 0.0
		_prev_roll = 0.0
		_throttle = 0.0
		_afterburner_on = false
		_ab_blend = 0.0
		_canopy_rad = CANOPY_OPEN_RAD
		_gear_deploy_t = 1.0
		_chute_deploy_t = 0.0
		_obs_parked_blend = 1.0
		_refuel_pct = 100.0
		_phase = Phase.PARKED_QRA
		_phase_t = 0.0
		_sub_stage = 0
		_wp_idx = 0
		if _aircraft_root != null:
			_aircraft_root.position = parked_pos
		AircraftColliderUtils.set_compound_enabled(_hull_collider_data, true)
		if _ladder_node != null:
			_ladder_node.visible = true
		if _afterburner_root != null:
			_afterburner_root.visible = false
		if _drag_chute_root != null:
			_drag_chute_root.visible = false
		if _landing_beam != null:
			_landing_beam.visible = false
		if _turbine_audio != null and _turbine_audio.playing:
			_turbine_audio.stop()
		_apply_pose_and_surfaces(0.0, true)


	func start_scramble(mission_type: String, sector_id: String, track_id: String, in_pair: bool) -> void:
		_mission_type = mission_type
		_sector_id = sector_id
		_target_track_id = track_id
		_in_pair_launch = in_pair
		_has_rwy_lock = false
		_has_landing_clearance = false
		_waiting_atc = false
		_clearance_retry_t = 0.0
		_rtb_after_liftoff = false
		_rtb_hold_for_lead = false
		_intercept_engaged = false
		_civil_escort_timer = 0.0
		_reattack_extend_t = 0.0
		_set_phase(Phase.SPOOL_UP_SCRAMBLE)


	func update_pending_mission(mission_type: String, sector_id: String, track_id: String) -> void:
		_mission_type = mission_type
		_sector_id = sector_id
		_target_track_id = track_id
		_rtb_after_liftoff = false
		_rtb_hold_for_lead = false
		_intercept_engaged = false


	func assign_airborne_mission(mission_type: String, sector_id: String, track_id: String) -> void:
		_mission_type = mission_type
		_sector_id = sector_id
		_target_track_id = track_id
		_rtb_after_liftoff = false
		_rtb_hold_for_lead = false
		_intercept_engaged = false
		_civil_escort_timer = 0.0
		_reattack_extend_t = 0.0
		if _has_landing_clearance and _squadron != null and _squadron._atc != null and is_instance_valid(_squadron._atc):
			_squadron._atc.call("set_aircraft_landing_state", aircraft_id, false, false)
			_squadron._atc.call("release_runway", callsign)
			_has_landing_clearance = false
		if _phase == Phase.TAKEOFF_AFTERBURNER:
			return
		if mission_type == "INTERCEPT" or mission_type == "EXERCISE":
			_set_phase(Phase.INTERCEPT_DASH)
		else:
			_enter_cap_phase()


	func command_rtb(immediate_abort: bool, hold_for_lead: bool) -> bool:
		if _phase == Phase.PARKED_QRA or _phase == Phase.REFUEL_REARM:
			return false
		if _phase == Phase.ROLLOUT_DRAG_CHUTE or _phase == Phase.FINAL_PAPI_FLARE or _phase == Phase.HOLD_APPROACH:
			return true

		if _phase == Phase.SPOOL_UP_SCRAMBLE:
			_in_pair_launch = false
			_set_phase(Phase.PARKED_QRA)
			return true

		if _phase == Phase.TAXI_OUT_QRA:
			_in_pair_launch = false
			_waiting_atc = false
			if _aircraft_root != null and _aircraft_root.position.z <= QRA_RWY_CLEAR_Z:
				# Still on QRA apron / connecting taxiway -> release lock & return directly to Bay
				if _has_rwy_lock and _squadron != null and _squadron._atc != null and is_instance_valid(_squadron._atc):
					_squadron._atc.call("release_runway", callsign)
				_has_rwy_lock = false
				var cur_z := _aircraft_root.position.z
				_set_phase(Phase.ROLLOUT_DRAG_CHUTE)
				_sub_stage = 1
				if cur_z <= -364.0:
					_wp_idx = 4
				elif cur_z <= -360.0:
					_wp_idx = 3
				else:
					_wp_idx = 2
			else:
				# Already on Runway 09 -> abort back East to X=+60 and exit North cleanly
				_set_phase(Phase.ROLLOUT_DRAG_CHUTE)
				_sub_stage = 3
				_wp_idx = 0
			return true

		if _phase == Phase.TAKEOFF_AFTERBURNER:
			if immediate_abort and _aircraft_root != null and _aircraft_root.position.y <= RWY_Y + 0.15 and _speed_mps < 48.0:
				# Rejected Takeoff (RTO) safely on runway
				_afterburner_on = false
				_set_phase(Phase.ROLLOUT_DRAG_CHUTE)
				_sub_stage = 0
				return true
			# Already rotating/airborne -> complete climbout safely, then turn straight to approach
			_rtb_after_liftoff = true
			_rtb_hold_for_lead = hold_for_lead
			return true

		# Airborne in CAP / INTERCEPT / DETERRENCE
		if hold_for_lead:
			_enter_hold_approach()
		else:
			_set_phase(Phase.FINAL_PAPI_FLARE)
		return true


	func _set_phase(next_phase: Phase) -> void:
		_phase = next_phase
		_phase_t = 0.0
		_sub_stage = 0
		_wp_idx = 0
		_pivot_stage = 0
		_pivot_phi = 0.0

		var parked_like := (_phase == Phase.PARKED_QRA or _phase == Phase.REFUEL_REARM)
		_sync_compound_collider()
		if _ladder_node != null:
			_ladder_node.visible = parked_like

		if _phase != Phase.ROLLOUT_DRAG_CHUTE and _drag_chute_root != null:
			_drag_chute_root.visible = false
			_chute_deploy_t = 0.0

		if _phase == Phase.PARKED_QRA:
			_refuel_pct = 100.0
			_speed_mps = 0.0
			_throttle = 0.0
			_afterburner_on = false
			_in_pair_launch = false
			_release_own_atc_if_any()
		elif _phase == Phase.REFUEL_REARM:
			_refuel_pct = 0.0
			_speed_mps = 0.0
			_throttle = 0.0
			_afterburner_on = false
			_in_pair_launch = false
			_release_own_atc_if_any()
		elif _phase == Phase.ROLLOUT_DRAG_CHUTE:
			_touchdown_pitch_rad = maxf(_cur_pitch, deg_to_rad(5.5))
			_afterburner_on = false
		elif _phase != Phase.FINAL_PAPI_FLARE:
			if _squadron != null and _squadron._atc != null and is_instance_valid(_squadron._atc):
				_squadron._atc.call("set_aircraft_landing_state", aircraft_id, false, false)

		flight_phase_changed.emit(get_flight_phase())


	func _release_own_atc_if_any() -> void:
		if _squadron == null or _squadron._atc == null or not is_instance_valid(_squadron._atc):
			_has_rwy_lock = false
			_has_landing_clearance = false
			return
		_squadron._atc.call("set_aircraft_landing_state", aircraft_id, false, false)
		if _has_rwy_lock or _has_landing_clearance:
			_squadron._atc.call("release_runway", callsign)
		_has_rwy_lock = false
		_has_landing_clearance = false


	func push_atc_telemetry(atc: Node) -> void:
		if atc == null or _aircraft_root == null:
			return
		var pos := _aircraft_root.global_position
		var alt_m := maxf(pos.y - RWY_Y, 0.0)
		var stand := "AIR"
		if _phase == Phase.PARKED_QRA or _phase == Phase.SPOOL_UP_SCRAMBLE or _phase == Phase.REFUEL_REARM:
			stand = "QRA-F1" if jet_index == 0 else "QRA-F2"
		elif _phase == Phase.TAXI_OUT_QRA or _phase == Phase.ROLLOUT_DRAG_CHUTE:
			stand = "RWY-09" if pos.z > QRA_RWY_CLEAR_Z else "TWY-QRA"
		elif _phase == Phase.TAKEOFF_AFTERBURNER:
			stand = "RWY-09"
		atc.call("update_aircraft_status", aircraft_id, get_flight_phase(), stand, pos, alt_m, get_airspeed_knots(), get_airspeed_kmh())

		if (_has_rwy_lock or _has_landing_clearance) and not _waiting_atc:
			if atc.has_method("refresh_runway_lock"):
				atc.call("refresh_runway_lock", callsign)


	# --------------------------------------------------------------------------
	# 60 HZ FLIGHT LOOP & 11 PHASE HANDLERS
	# --------------------------------------------------------------------------

	func tick_flight(dt: float) -> void:
		_anim_t += dt
		_phase_t += dt
		_prev_pitch = _cur_pitch
		_prev_roll = _cur_roll

		match _phase:
			Phase.PARKED_QRA:
				_tick_parked_qra(dt)
			Phase.SPOOL_UP_SCRAMBLE:
				_tick_spool_up_scramble(dt)
			Phase.TAXI_OUT_QRA:
				_tick_taxi_out_qra(dt)
			Phase.TAKEOFF_AFTERBURNER:
				_tick_takeoff_afterburner(dt)
			Phase.PATROL_CAP:
				_tick_patrol_cap(dt)
			Phase.INTERCEPT_DASH:
				_tick_intercept_dash(dt)
			Phase.DETERRENCE_FLYBY:
				_tick_deterrence_flyby(dt)
			Phase.HOLD_APPROACH:
				_tick_hold_approach(dt)
			Phase.FINAL_PAPI_FLARE:
				_tick_final_papi_flare(dt)
			Phase.ROLLOUT_DRAG_CHUTE:
				_tick_rollout_drag_chute(dt)
			Phase.REFUEL_REARM:
				_tick_refuel_rearm(dt)

		_apply_pose_and_surfaces(dt, false)
		_sync_compound_collider()
		_update_lights_and_audio(dt)

		var want_parked := 1.0 if (
			(_phase == Phase.PARKED_QRA or _phase == Phase.SPOOL_UP_SCRAMBLE or _phase == Phase.REFUEL_REARM)
			and _speed_mps < 0.25
		) else 0.0
		_obs_parked_blend = move_toward(_obs_parked_blend, want_parked, dt * 0.90)


	func _tick_parked_qra(dt: float) -> void:
		_speed_mps = 0.0
		_throttle = move_toward(_throttle, 0.0, dt * 0.6)
		_afterburner_on = false
		_aircraft_root.position = parked_pos
		_cur_yaw = lerp_angle(_cur_yaw, parked_yaw, clampf(dt * 4.0, 0.0, 1.0))
		_cur_pitch = lerpf(_cur_pitch, 0.0, clampf(dt * 5.0, 0.0, 1.0))
		_cur_roll = lerpf(_cur_roll, 0.0, clampf(dt * 5.0, 0.0, 1.0))
		_refuel_pct = 100.0


	func _tick_spool_up_scramble(dt: float) -> void:
		_speed_mps = 0.0
		_afterburner_on = false
		_aircraft_root.position = parked_pos
		_cur_yaw = lerp_angle(_cur_yaw, parked_yaw, clampf(dt * 4.0, 0.0, 1.0))
		_cur_pitch = lerpf(_cur_pitch, 0.0, clampf(dt * 5.0, 0.0, 1.0))
		_cur_roll = lerpf(_cur_roll, 0.0, clampf(dt * 5.0, 0.0, 1.0))
		if _squadron != null and _squadron._is_cinematic_playing():
			_phase_t = maxf(_phase_t - dt, 0.0)
			_throttle = move_toward(_throttle, 0.14, dt * 0.3)
			return
		var u := clampf(_phase_t / SPOOL_UP_DURATION_SEC, 0.0, 1.0)
		_throttle = lerpf(0.08, 0.45, u)
		if _phase_t >= SPOOL_UP_DURATION_SEC and _canopy_rad <= 0.02:
			_set_phase(Phase.TAXI_OUT_QRA)


	func _tick_taxi_out_qra(dt: float) -> void:
		_afterburner_on = false
		if _squadron != null and _squadron._is_cinematic_playing():
			_phase_t = maxf(_phase_t - dt, 0.0)
			_speed_mps = move_toward(_speed_mps, 0.0, dt * 5.5)
			_throttle = move_toward(_throttle, 0.28, dt * 0.4)
			return

		var partner := _squadron._get_partner_jet(jet_index) if _squadron != null else null
		# In pair takeoff: Wingman (8582) rolls out first to reach the far West threshold (-156) while Lead (8581)
		# follows 36m behind to (-122), so after both execute 180 deg pivots, 8581 is IN FRONT at -122 and 8582 is
		# 34m behind at -156 -> zero path crossing, zero wingtip clipping, true military staggered pair launch!
		var pair_front_jet := _in_pair_launch and jet_index == 1
		var pair_trail_jet := _in_pair_launch and jet_index == 0

		# Sub-stage 0: Taxi from Bay F1/F2 onto North QRA Connecting Taxiway (X = +60.0) to Hold-Short North of Jog Track (Z = -361.8)
		if _sub_stage == 0:
			_throttle = move_toward(_throttle, 0.46, dt * 0.4)
			if pair_trail_jet and partner != null and partner._phase == Phase.TAXI_OUT_QRA and partner._sub_stage <= 1:
				var p_pos := partner.get_aircraft_world_pos()
				if p_pos.z < -355.0:
					# Wait cleanly in Bay F1 until 8582 clears the Y-merge & Hold-Short at (60, -361.8)
					_speed_mps = move_toward(_speed_mps, 0.0, dt * 5.0)
					return
			var hold_pts := TAXI_F1_HOLD_PTS if jet_index == 0 else TAXI_F2_HOLD_PTS
			var max_v := TAXI_MAX_SPEED_MPS
			if pair_trail_jet and partner != null and partner._phase == Phase.TAXI_OUT_QRA:
				var sep := _aircraft_root.position.distance_to(partner.get_aircraft_world_pos())
				if sep < PAIR_TAXI_SEP_M:
					max_v = clampf((sep - 28.0) * 0.75, 0.0, TAXI_MAX_SPEED_MPS)
			var reached_hold := _follow_ground_waypoints(hold_pts, max_v, TAXI_TURN_RATE_RAD_S, dt, 1.2)
			if reached_hold:
				_sub_stage = 1
				_wp_idx = 0
				_clearance_retry_t = 0.0
			return

		# Sub-stage 1: Hold Short North of Jog Track (Z = -361.8), align South (PI), & request QRA priority-2 ATC clearance
		if _sub_stage == 1:
			_throttle = move_toward(_throttle, 0.40, dt * 0.4)
			_speed_mps = move_toward(_speed_mps, 0.0, dt * 5.0)
			var sy_err := angle_difference(_cur_yaw, PI) # Facing South (+Z) toward RWY 09
			_cur_yaw = wrapf(_cur_yaw + clampf(sy_err, -TAXI_TURN_RATE_RAD_S * dt, TAXI_TURN_RATE_RAD_S * dt), -PI, PI)

			if _in_pair_launch and (_squadron == null or not _squadron._pair_takeoff_active):
				_in_pair_launch = false
			var cleared := false
			var held_self := _is_held_by_commander()
			if held_self:
				_waiting_atc = true
				_clearance_retry_t -= dt
				if _clearance_retry_t <= 0.0:
					_clearance_retry_t = 0.75
					var atc_h := _squadron._atc if _squadron != null else null
					if atc_h != null and is_instance_valid(atc_h):
						if atc_h.has_method("register_waiting_queue"):
							atc_h.call("register_waiting_queue", callsign, "runway", "takeoff", 2)
						elif atc_h.has_method("request_takeoff_clearance"):
							atc_h.call("request_takeoff_clearance", callsign, 2)
			elif _in_pair_launch:
				# Single squadron runway lock (priority 2), honoring Commander Hold & VIP priority on either jet
				if not _squadron._pair_lock_owner_callsign.is_empty():
					cleared = true
				else:
					_clearance_retry_t -= dt
					if _clearance_retry_t <= 0.0:
						_clearance_retry_t = 0.75
						var atc := _squadron._atc if _squadron != null else null
						if atc == null or not is_instance_valid(atc):
							_squadron._on_pair_lead_cleared_takeoff("SU-30MK2 8581")
							cleared = true
						elif partner != null and partner._is_held_by_commander():
							if atc.has_method("register_waiting_queue"):
								atc.call("register_waiting_queue", "SU-30MK2 8581", "runway", "takeoff", 2)
							_waiting_atc = true
						elif bool(atc.call("request_takeoff_clearance", "SU-30MK2 8581", 2)):
							_squadron._on_pair_lead_cleared_takeoff("SU-30MK2 8581")
							cleared = true
						elif jet_index == 1 and bool(atc.call("request_takeoff_clearance", callsign, 2)):
							_squadron._on_pair_lead_cleared_takeoff(callsign)
							cleared = true
						else:
							_waiting_atc = true
			else:
				if _has_rwy_lock:
					cleared = true
				else:
					_clearance_retry_t -= dt
					if _clearance_retry_t <= 0.0:
						_clearance_retry_t = 0.75
						var atc_s := _squadron._atc if _squadron != null else null
						if atc_s == null or not is_instance_valid(atc_s):
							_has_rwy_lock = true
							cleared = true
						elif bool(atc_s.call("request_takeoff_clearance", callsign, 2)):
							_has_rwy_lock = true
							cleared = true
						else:
							_waiting_atc = true

			if cleared:
				_waiting_atc = false
			if cleared and absf(sy_err) <= 0.12:
				if pair_trail_jet and partner != null and partner._phase == Phase.TAXI_OUT_QRA:
					var sep2 := _aircraft_root.position.distance_to(partner.get_aircraft_world_pos())
					if sep2 < PAIR_TAXI_SEP_M * 0.88:
						return
				# Remove any secondary queue entry for non-owner jet in pair launch without releasing owner lock
				if _in_pair_launch and _squadron != null and _squadron._atc != null and is_instance_valid(_squadron._atc):
					if not _squadron._pair_lock_owner_callsign.is_empty() and _squadron._pair_lock_owner_callsign != callsign:
						_squadron._atc.call("release_runway", callsign)
				_sub_stage = 2
				_wp_idx = 0
				_pivot_stage = 0
				flight_phase_changed.emit(get_flight_phase())
			return

		# Sub-stage 2: Enter RWY 09 at (60, -326), back-taxi West, execute R=1.2m 180 deg pivot East!
		if _sub_stage == 2:
			_throttle = move_toward(_throttle, 0.56, dt * 0.4)
			var bt_pts := BACK_TAXI_SOLO_PTS
			var lineup_x := -148.0
			if pair_front_jet:
				bt_pts = BACK_TAXI_PAIR_WING_PTS
				lineup_x = -152.0
			elif pair_trail_jet:
				bt_pts = BACK_TAXI_PAIR_LEAD_PTS
				lineup_x = -118.0

			if _pivot_stage == 0:
				var bt_spd := TAXI_RUNWAY_SPEED_MPS
				if pair_trail_jet and partner != null and partner._phase == Phase.TAXI_OUT_QRA:
					var sep_bt := _aircraft_root.position.distance_to(partner.get_aircraft_world_pos())
					if sep_bt < PAIR_TAXI_SEP_M:
						bt_spd = clampf((sep_bt - 26.0) * 0.9, 0.0, TAXI_RUNWAY_SPEED_MPS)
				if _follow_ground_waypoints(bt_pts, bt_spd, TAXI_TURN_RATE_RAD_S, dt, 1.5):
					_pivot_stage = 1
					_pivot_phi = 0.0
					_pivot_start_pos = _aircraft_root.position
				return

			if _pivot_stage == 1:
				var w_err := angle_difference(_cur_yaw, PI * 0.5)
				_cur_yaw = wrapf(_cur_yaw + clampf(w_err, -TAXI_TURN_RATE_RAD_S * dt, TAXI_TURN_RATE_RAD_S * dt), -PI, PI)
				_speed_mps = move_toward(_speed_mps, 0.0, 5.2 * dt)
				var p1 := _aircraft_root.position
				p1.x = maxf(p1.x - sin(_cur_yaw) * _speed_mps * dt, lineup_x - 6.0)
				p1.z = clampf(lerpf(p1.z, RWY_Z - RWY_PIVOT_RADIUS_M, clampf(dt * 3.0, 0.0, 1.0)), RWY_Z - 1.5, RWY_Z + 1.5)
				p1.y = RWY_Y
				_aircraft_root.position = p1
				if absf(w_err) <= 0.06 and _speed_mps <= 0.7:
					_pivot_start_pos = p1
					_pivot_phi = 0.0
					_pivot_stage = 2
				return

			if _pivot_stage == 2:
				_pivot_phi = minf(_pivot_phi + TAXI_TURN_RATE_RAD_S * 1.15 * dt, PI)
				_cur_yaw = wrapf(PI * 0.5 + _pivot_phi, -PI, PI)
				var tx := _pivot_start_pos.x - RWY_PIVOT_RADIUS_M * sin(_pivot_phi)
				var tz := _pivot_start_pos.z + RWY_PIVOT_RADIUS_M * (1.0 - cos(_pivot_phi))
				_speed_mps = RWY_PIVOT_RADIUS_M * TAXI_TURN_RATE_RAD_S * 1.15
				_aircraft_root.position = Vector3(tx, RWY_Y, tz)
				_cur_pitch = lerpf(_cur_pitch, 0.0, clampf(dt * 5.0, 0.0, 1.0))
				_cur_roll = lerpf(_cur_roll, 0.0, clampf(dt * 5.0, 0.0, 1.0))
				if _pivot_phi >= PI - 0.002:
					_pivot_stage = 3
				return

			var p3 := _aircraft_root.position
			if p3.x >= lineup_x - 0.6:
				_sub_stage = 3
				_phase_t = 0.0
				return
			var to3 := Vector3(lineup_x, RWY_Y, RWY_Z) - p3
			var y3 := atan2(-to3.x, -to3.z)
			var e3 := angle_difference(_cur_yaw, y3)
			_cur_yaw = wrapf(_cur_yaw + clampf(e3, -TAXI_TURN_RATE_RAD_S * dt, TAXI_TURN_RATE_RAD_S * dt), -PI, PI)
			_speed_mps = move_toward(_speed_mps, 3.0, 4.5 * dt)
			p3.x += -sin(_cur_yaw) * _speed_mps * dt
			p3.z += -cos(_cur_yaw) * _speed_mps * dt
			p3.y = RWY_Y
			_aircraft_root.position = p3
			return

		# Sub-stage 3: Line up straight East (-PI/2) & spool AL-31FP before releasing brakes
		_speed_mps = move_toward(_speed_mps, 0.0, dt * 5.0)
		var lp := _aircraft_root.position
		lp.z = lerpf(lp.z, RWY_Z, clampf(dt * 3.0, 0.0, 1.0))
		lp.y = RWY_Y
		_aircraft_root.position = lp
		var ly_err := angle_difference(_cur_yaw, -PI * 0.5)
		_cur_yaw = wrapf(_cur_yaw + clampf(ly_err, -TAXI_TURN_RATE_RAD_S * dt, TAXI_TURN_RATE_RAD_S * dt), -PI, PI)
		_throttle = move_toward(_throttle, 0.85, dt * 0.65)

		if _in_pair_launch and jet_index == 1:
			# Wingman 8582 holds brakes lined up at -152 until 6.5s after 8581 liftoff!
			if not _squadron._can_pair_wingman_roll_takeoff():
				return
		elif _in_pair_launch and jet_index == 0:
			# Lead 8581 waits cleanly until 8582 is also past its pivot (never more than a couple seconds)
			if partner != null and partner._phase == Phase.TAXI_OUT_QRA and partner._sub_stage < 3:
				return

		if _phase_t >= 1.1 and absf(ly_err) <= 0.05 and _speed_mps <= 0.35:
			_set_phase(Phase.TAKEOFF_AFTERBURNER)


	func _tick_takeoff_afterburner(dt: float) -> void:
		_throttle = 1.0
		_afterburner_on = true
		var pos := _aircraft_root.position
		var ground_y := RWY_Y + 1.65 * sin(maxf(_cur_pitch, 0.0))
		var agl := maxf(pos.y - ground_y, 0.0)

		var base_accel := TAKEOFF_ACCEL_PAIR_LEAD_MPS2 if (_in_pair_launch and jet_index == 0) else TAKEOFF_ACCEL_MPS2
		var drag := 0.00024 * _speed_mps * _speed_mps
		var net_a := maxf(base_accel - drag, 2.2)
		_speed_mps = minf(_speed_mps + net_a * dt, CAP_SPEED_MPS + 12.0)

		_cur_yaw = lerp_angle(_cur_yaw, -PI * 0.5, clampf(dt * 4.0, 0.0, 1.0))
		_cur_roll = lerpf(_cur_roll, 0.0, clampf(dt * 5.0, 0.0, 1.0))

		var climb_vy := 0.0
		if _speed_mps >= TAKEOFF_VR_MPS or agl > 0.25:
			var target_pitch := TAKEOFF_CLIMB_PITCH_RAD if agl > 6.0 else TAKEOFF_ROTATE_PITCH_RAD
			_cur_pitch = move_toward(_cur_pitch, target_pitch, deg_to_rad(8.5) * dt)
			ground_y = RWY_Y + 1.65 * sin(maxf(_cur_pitch, 0.0))
			var excess_v := maxf(_speed_mps - TAKEOFF_VR_MPS + 4.0, 0.0)
			var p_frac := clampf(_cur_pitch / TAKEOFF_ROTATE_PITCH_RAD, 0.0, 1.25)
			climb_vy = clampf(sin(_cur_pitch) * _speed_mps * clampf(p_frac, 0.0, 1.0), 0.0, 34.0)
			if agl <= 0.25 and excess_v < 2.0:
				climb_vy = minf(climb_vy, 4.0)
			pos.y = maxf(pos.y + climb_vy * dt, ground_y)
			if pos.y > RWY_Y + 2.0 and _in_pair_launch and jet_index == 0 and _squadron != null:
				_squadron._on_pair_lead_liftoff()
		else:
			_cur_pitch = move_toward(_cur_pitch, 0.0, deg_to_rad(5.0) * dt)
			pos.y = RWY_Y + 1.65 * sin(maxf(_cur_pitch, 0.0))

		var horiz_spd := sqrt(maxf(_speed_mps * _speed_mps - climb_vy * climb_vy, 0.0))
		pos.x += -sin(_cur_yaw) * horiz_spd * dt
		pos.z = lerpf(pos.z - cos(_cur_yaw) * horiz_spd * dt, RWY_Z, clampf(dt * 2.5, 0.0, 1.0))
		_aircraft_root.position = pos

		# Solo mode releases ATC runway lock immediately once clear (X >= 170, Y >= 12m AGL)
		if not _in_pair_launch and _has_rwy_lock and pos.x >= 170.0 and pos.y >= RWY_Y + 12.0:
			_has_rwy_lock = false
			if _squadron != null and _squadron._atc != null and is_instance_valid(_squadron._atc):
				_squadron._atc.call("release_runway", callsign)

		if pos.x >= 520.0 and pos.y >= RWY_Y + 85.0:
			if _rtb_after_liftoff:
				_rtb_after_liftoff = false
				if _rtb_hold_for_lead:
					_enter_hold_approach()
				else:
					_set_phase(Phase.FINAL_PAPI_FLARE)
			elif _mission_type == "INTERCEPT" or _mission_type == "EXERCISE":
				_set_phase(Phase.INTERCEPT_DASH)
			else:
				_enter_cap_phase()


	func _enter_cap_phase() -> void:
		var c := Su30SquadronAviation._get_sector_orbit_center(_sector_id)
		var p := _aircraft_root.position
		_orbit_angle = atan2(p.z - c.z, p.x - c.x)
		_set_phase(Phase.PATROL_CAP)


	func _tick_patrol_cap(dt: float) -> void:
		var pos := _aircraft_root.position
		var partner := _squadron._get_partner_jet(jet_index) if _squadron != null else null
		var follow_lead := (
			jet_index == 1
			and partner != null
			and partner.is_airborne()
			and (partner._phase == Phase.PATROL_CAP or partner._phase == Phase.TAKEOFF_AFTERBURNER)
		)

		if follow_lead:
			var lead_pos := partner.get_aircraft_world_pos()
			var lead_yaw := partner.get_aircraft_yaw()
			var slot := AviationKinematics.compute_formation_slot_pos(lead_pos, lead_yaw, FORM_RIGHT_M, FORM_AFT_M, FORM_UP_M)
			slot.y = maxf(slot.y, CAP_ALT_Y + FORM_UP_M)

			var sy := sin(lead_yaw)
			var cy := cos(lead_yaw)
			var lead_fwd_x := -sy
			var lead_fwd_z := -cy
			var to_slot := slot - pos
			var dist_h := sqrt(to_slot.x * to_slot.x + to_slot.z * to_slot.z)
			var along_err := to_slot.x * lead_fwd_x + to_slot.z * lead_fwd_z

			var target_spd := clampf(partner._speed_mps + along_err * 0.42, FORM_SPEED_MIN_MPS, FORM_SPEED_MAX_MPS)
			if dist_h > 320.0 and along_err > 120.0:
				target_spd = clampf(partner._speed_mps + 48.0, 120.0, FORM_SPEED_MAX_MPS)
			_speed_mps = move_toward(_speed_mps, target_spd, 14.0 * dt)
			_throttle = clampf((_speed_mps - 55.0) / 115.0, 0.55, 1.0)
			_afterburner_on = (_speed_mps > 132.0)

			# Blend aim point smoothly ahead of slot so wingman matches lead heading with zero weaving
			var blend_ahead := clampf(1.0 - (dist_h / 260.0), 0.0, 0.72)
			var aim_x := slot.x + lead_fwd_x * (280.0 * blend_ahead)
			var aim_z := slot.z + lead_fwd_z * (280.0 * blend_ahead)
			var desired_yaw := atan2(-(aim_x - pos.x), -(aim_z - pos.z))
			var turn := AviationKinematics.compute_jet_turn_step(_cur_yaw, desired_yaw, _cur_roll, _speed_mps, CAP_MAX_BANK_RAD, 2.5, dt)
			_cur_yaw = turn.x
			_cur_roll = turn.y
			_integrate_air_motion(pos, slot.y, CAP_MIN_SAFE_ALT_Y, 26.0, dt)
			return

		# Lead / solo patrol: outer_islands multi-island recon tour OR wide circular CAP orbit R=2200..2600m at Y=420m
		_speed_mps = move_toward(_speed_mps, CAP_SPEED_MPS, 11.0 * dt)
		_throttle = 0.76
		_afterburner_on = (pos.y < CAP_ALT_Y - 60.0)

		if _sector_id == "outer_islands":
			var r_min := (_speed_mps * _speed_mps) / (AviationKinematics.GRAVITY_MPS2 * tan(CAP_MAX_BANK_RAD))
			if AviationKinematics.should_advance_air_wp(OUTER_ISLANDS_TOUR_PTS, _wp_idx, pos, 260.0, r_min):
				_wp_idx = (_wp_idx + 1) % OUTER_ISLANDS_TOUR_PTS.size()
			var wp := OUTER_ISLANDS_TOUR_PTS[_wp_idx]
			var desired_yaw := atan2(-(wp.x - pos.x), -(wp.z - pos.z))
			var turn := AviationKinematics.compute_jet_turn_step(_cur_yaw, desired_yaw, _cur_roll, _speed_mps, CAP_MAX_BANK_RAD, 2.2, dt)
			_cur_yaw = turn.x
			_cur_roll = turn.y
			_integrate_air_motion(pos, CAP_ALT_Y, CAP_MIN_SAFE_ALT_Y, 24.0, dt)
			return

		var center := Su30SquadronAviation._get_sector_orbit_center(_sector_id)
		var rad := Su30SquadronAviation._get_sector_orbit_radius(_sector_id)
		var cur_theta := atan2(pos.z - center.z, pos.x - center.x)
		_orbit_angle = wrapf(cur_theta + 0.34, -PI, PI) # Clockwise lookahead point on orbit
		var aim_x := center.x + cos(_orbit_angle) * rad
		var aim_z := center.z + sin(_orbit_angle) * rad
		var desired_yaw_o := atan2(-(aim_x - pos.x), -(aim_z - pos.z))
		var turn_o := AviationKinematics.compute_jet_turn_step(_cur_yaw, desired_yaw_o, _cur_roll, _speed_mps, CAP_MAX_BANK_RAD, 2.1, dt)
		_cur_yaw = turn_o.x
		_cur_roll = turn_o.y
		_integrate_air_motion(pos, CAP_ALT_Y, CAP_MIN_SAFE_ALT_Y, 24.0, dt)


	func _tick_intercept_dash(dt: float) -> void:
		var pos := _aircraft_root.position
		var partner := _squadron._get_partner_jet(jet_index) if _squadron != null else null
		var is_cover_wingman := (
			jet_index == 1
			and partner != null
			and partner.is_airborne()
			and (partner._phase == Phase.INTERCEPT_DASH or partner._phase == Phase.DETERRENCE_FLYBY)
		)

		if is_cover_wingman:
			# High cover +95m above Lead 8581, trailing 140m aft / +85m right
			var lp := partner.get_aircraft_world_pos()
			var ly := partner.get_aircraft_yaw()
			var cover_slot := AviationKinematics.compute_formation_slot_pos(lp, ly, 85.0, 140.0, 95.0)
			var cover_floor := _compute_safe_min_alt(pos, 260.0)
			cover_slot.y = maxf(cover_slot.y, cover_floor)
			var l_sy := sin(ly)
			var l_cy := cos(ly)
			var lead_fwd_x := -l_sy
			var lead_fwd_z := -l_cy
			var to_cov := cover_slot - pos
			var dist_ch := sqrt(to_cov.x * to_cov.x + to_cov.z * to_cov.z)
			var along_c := to_cov.x * lead_fwd_x + to_cov.z * lead_fwd_z
			var tgt_v := clampf(partner._speed_mps + clampf(along_c * 0.40, -35.0, 42.0), 100.0, INTERCEPT_SPEED_MPS)
			if dist_ch > 360.0 and along_c > 120.0:
				tgt_v = clampf(partner._speed_mps + 45.0, 125.0, INTERCEPT_SPEED_MPS)
			_speed_mps = move_toward(_speed_mps, tgt_v, 18.0 * dt)
			_throttle = clampf((_speed_mps - 55.0) / 115.0, 0.65, 1.0)
			_afterburner_on = (_speed_mps > 130.0)
			var blend_c := clampf(1.0 - (dist_ch / 340.0), 0.25, 1.0)
			var aim_cx := cover_slot.x + lead_fwd_x * (240.0 * blend_c)
			var aim_cz := cover_slot.z + lead_fwd_z * (240.0 * blend_c)
			var dy := atan2(-(aim_cx - pos.x), -(aim_cz - pos.z))
			var turn_c := AviationKinematics.compute_jet_turn_step(_cur_yaw, dy, _cur_roll, _speed_mps, INTERCEPT_MAX_BANK_RAD, 2.8, dt)
			_cur_yaw = turn_c.x
			_cur_roll = turn_c.y
			_integrate_air_motion(pos, cover_slot.y, cover_floor, 32.0, dt)
			return

		var has_tgt := _squadron != null and _squadron._resolve_intercept_target_into_scratch(pos, _target_track_id, _mission_type)
		if not has_tgt:
			if _mission_type == "EXERCISE":
				# All exercise targets cleared -> resume CAP patrol cleanly
				_mission_type = "CAP"
				_enter_cap_phase()
			else:
				_target_track_id = ""
				_mission_type = "CAP"
				_enter_cap_phase()
			return

		var tid := str(_squadron._target_scratch["id"])
		var t_cs := str(_squadron._target_scratch["callsign"])
		var t_type := str(_squadron._target_scratch["type"])
		var t_dom := str(_squadron._target_scratch["domain"])
		var t_iff := str(_squadron._target_scratch["iff"])
		var t_pos := _squadron._target_scratch["pos"] as Vector3
		var t_vel := _squadron._target_scratch["vel"] as Vector3
		var is_ex := bool(_squadron._target_scratch["is_exercise"])
		_target_track_id = tid

		var roe := _squadron._get_active_roe()
		var lethal_ok := is_ex or (roe == "WEAPONS_FREE" and t_type != "CIVIL-UNID" and t_iff != "CIVIL_SAFE")
		var horiz_dist := Vector2(t_pos.x - pos.x, t_pos.z - pos.z).length()
		var dist_3d := pos.distance_to(t_pos)

		# Target aim point & altitude envelope per track class
		var aim_pt := t_pos
		var target_alt := CAP_ALT_Y
		var min_safe_alt := CAP_MIN_SAFE_ALT_Y
		var desired_spd := INTERCEPT_SPEED_MPS

		if t_type == "CIVIL-UNID":
			# Pull smoothly alongside starboard +42m at matching altitude 315..375m
			var tv_h := Vector2(t_vel.x, t_vel.z)
			var t_right := Vector3(1.0, 0.0, 0.0)
			if tv_h.length_squared() > 0.25:
				var tn := tv_h.normalized()
				t_right = Vector3(-tn.y, 0.0, tn.x)
			aim_pt = AviationKinematics.compute_lead_pursuit_point(pos, t_pos + t_right * 42.0, t_vel, _speed_mps, 3.0)
			var match_y := clampf(t_pos.y, 315.0, 375.0)
			min_safe_alt = _compute_safe_min_alt(pos, 315.0)
			target_alt = maxf(match_y, min_safe_alt)
			if dist_3d < 420.0:
				desired_spd = clampf(t_vel.length() + 18.0, 88.0, 130.0)
		elif t_dom == "AIR":
			# BOGEY-AIR / EX-AIR: Lead pursuit down to target_alt + 22m (descending cleanly outside island R>750m)
			aim_pt = AviationKinematics.compute_lead_pursuit_point(pos, t_pos, t_vel, _speed_mps, 4.5)
			min_safe_alt = _compute_safe_min_alt(pos, 140.0)
			target_alt = maxf(t_pos.y + 22.0, min_safe_alt)
		else:
			# BOGEY-SEA / BOGEY-RIG / EX-SEA / EX-SHORE: deterrence flyby at 135m over open sea (R > 600m from island)
			aim_pt = AviationKinematics.compute_lead_pursuit_point(pos, t_pos, t_vel, _speed_mps, 3.0)
			var d_isl := Vector2(pos.x - ISLAND_CENTER_XZ.x, pos.z - ISLAND_CENTER_XZ.y).length()
			min_safe_alt = 135.0 if d_isl > 600.0 else CAP_MIN_SAFE_ALT_Y
			target_alt = min_safe_alt

		var desired_yaw := atan2(-(aim_pt.x - pos.x), -(aim_pt.z - pos.z))
		var raw_err := absf(angle_difference(_cur_yaw, desired_yaw))
		if _reattack_extend_t > 0.0:
			_reattack_extend_t = maxf(_reattack_extend_t - dt, 0.0)
			desired_yaw = _cur_yaw
			desired_spd = 148.0
		elif horiz_dist < 580.0 and raw_err > 1.35:
			# Target inside minimum turning circle -> brief TVC extension to open re-attack geometry
			_reattack_extend_t = 4.2
			desired_yaw = _cur_yaw
			desired_spd = 148.0
		elif horiz_dist < 1850.0 and raw_err > 0.42:
			# Modulate smoothly down toward TVC corner speed (~92 m/s, R_min ~ 420m) during hard intercept turns
			var turn_u := clampf((raw_err - 0.42) / 1.10, 0.0, 1.0)
			desired_spd = minf(desired_spd, lerpf(138.0, 92.0, turn_u))

		_speed_mps = move_toward(_speed_mps, desired_spd, 24.0 * dt)
		_throttle = 1.0 if desired_spd >= 140.0 else 0.84
		_afterburner_on = (_speed_mps > 132.0)

		var turn := AviationKinematics.compute_jet_turn_step(_cur_yaw, desired_yaw, _cur_roll, _speed_mps, INTERCEPT_MAX_BANK_RAD, 3.1, dt)
		_cur_yaw = turn.x
		_cur_roll = turn.y
		_integrate_air_motion(pos, target_alt, min_safe_alt, 34.0, dt)

		# Engagement / Escort Resolution Envelope
		var engage_range := 260.0
		if lethal_ok:
			engage_range = 650.0 if t_dom == "AIR" else 520.0 # R-77 BVR / Kh-31A standoff launch envelope
		var in_range := (dist_3d <= engage_range) if t_dom == "AIR" else (horiz_dist <= engage_range)
		if in_range:
			if t_type == "CIVIL-UNID":
				_civil_escort_timer += dt
				if _civil_escort_timer >= 0.85 or dist_3d <= 165.0:
					_civil_escort_timer = 0.0
					var c4isr_resolved_civ := false
					if _squadron._c4isr != null and is_instance_valid(_squadron._c4isr) and _squadron._c4isr.has_method("resolve_track_by_aircraft_escort"):
						c4isr_resolved_civ = bool(_squadron._c4isr.call("resolve_track_by_aircraft_escort", tid, callsign))
					if not c4isr_resolved_civ:
						_squadron.radio_announced.emit("[SU-30MK2 %s] Đã bay áp sát xác minh bằng mắt thường %s -> IFF DÂN SỰ AN TOÀN! Mở hành lang không lưu." % [tail_num, t_cs])
					_target_track_id = ""
					_deterrence_timer = 5.5
					_set_phase(Phase.DETERRENCE_FLYBY)
				return

			# Launch 4 pooled bright warning flares (0 light)
			_squadron.spawn_flare_burst(pos, _cur_yaw, _speed_mps)
			if partner != null and partner.is_airborne() and partner.get_aircraft_world_pos().distance_to(pos) < 550.0:
				_squadron.spawn_flare_burst(partner.get_aircraft_world_pos(), partner.get_aircraft_yaw(), partner._speed_mps)

			var escort_lbl := "Biên đội SU-30MK2 (8581 & 8582)" if (partner != null and partner.is_airborne()) else callsign
			if lethal_ok:
				var wpn := "R-77 / GSh-30-1" if t_dom == "AIR" else "Kh-31A"
				_squadron.launch_pooled_weapon(
					pos,
					t_pos,
					tid,
					wpn,
					callsign,
					is_ex,
					t_dom == "AIR",
					t_dom == "SHORE"
				)
				_squadron.radio_announced.emit("[SU-30MK2 %s] Khai hỏa %s vào mục tiêu %s!" % [tail_num, wpn, t_cs])
			else:
				var c4isr_resolved_esc := false
				if _squadron._c4isr != null and is_instance_valid(_squadron._c4isr) and _squadron._c4isr.has_method("resolve_track_by_aircraft_escort"):
					c4isr_resolved_esc = bool(_squadron._c4isr.call("resolve_track_by_aircraft_escort", tid, escort_lbl))
				if not c4isr_resolved_esc:
					_squadron.radio_announced.emit("[SU-30MK2 %s] Phóng pháo sáng răn đe & hộ tống xua đuổi %s rời khỏi vùng trời/biển Trường Sa!" % [tail_num, t_cs])

			_target_track_id = ""
			_deterrence_timer = 6.5
			_set_phase(Phase.DETERRENCE_FLYBY)


	func _tick_deterrence_flyby(dt: float) -> void:
		# Steep afterburner breakaway climb back to safe 420m CAP altitude
		var pos := _aircraft_root.position
		_speed_mps = move_toward(_speed_mps, 145.0, 14.0 * dt)
		_throttle = 0.96
		_afterburner_on = (_phase_t < 3.5)
		var turn := AviationKinematics.compute_jet_turn_step(_cur_yaw, wrapf(_cur_yaw + 0.55, -PI, PI), _cur_roll, _speed_mps, deg_to_rad(42.0), 2.2, dt)
		_cur_yaw = turn.x
		_cur_roll = turn.y
		_integrate_air_motion(pos, CAP_ALT_Y + 25.0, 135.0, 32.0, dt)
		_deterrence_timer -= dt
		if _deterrence_timer <= 0.0 and pos.y >= 360.0:
			if _mission_type == "EXERCISE" and _squadron != null and _squadron._resolve_intercept_target_into_scratch(pos, "", "EXERCISE"):
				_set_phase(Phase.INTERCEPT_DASH)
			else:
				_mission_type = "CAP"
				_enter_cap_phase()


	func _enter_hold_approach() -> void:
		var p := _aircraft_root.position
		_hold_orbit_angle = atan2(-(p.z - HOLD_ORBIT_CENTER.z), p.x - HOLD_ORBIT_CENTER.x)
		_clearance_retry_t = 0.0
		_set_phase(Phase.HOLD_APPROACH)


	func _tick_hold_approach(dt: float) -> void:
		# Clean CCW holding orbit at (-1850, 330, -950), R = 680m (strictly clear above C-295 AEW&C 195m hold!)
		var pos := _aircraft_root.position
		_speed_mps = move_toward(_speed_mps, HOLD_ORBIT_SPEED_MPS, 10.0 * dt)
		_throttle = 0.64
		_afterburner_on = false

		var near_theta := atan2(-(pos.z - HOLD_ORBIT_CENTER.z), pos.x - HOLD_ORBIT_CENTER.x)
		_hold_orbit_angle = wrapf(near_theta + 0.44, -PI, PI)
		var hx := HOLD_ORBIT_CENTER.x + cos(_hold_orbit_angle) * HOLD_ORBIT_RADIUS_M
		var hz := HOLD_ORBIT_CENTER.z - sin(_hold_orbit_angle) * HOLD_ORBIT_RADIUS_M
		var desired_yaw := atan2(-(hx - pos.x), -(hz - pos.z))
		var turn := AviationKinematics.compute_jet_turn_step(_cur_yaw, desired_yaw, _cur_roll, _speed_mps, deg_to_rad(42.0), 2.4, dt)
		_cur_yaw = turn.x
		_cur_roll = turn.y
		_integrate_air_motion(pos, HOLD_ORBIT_CENTER.y, 260.0, 20.0, dt)

		_clearance_retry_t -= dt
		if _clearance_retry_t <= 0.0:
			_clearance_retry_t = 0.85
			var partner_busy := _squadron != null and _squadron._is_partner_landing_or_on_runway(jet_index)
			var atc := _squadron._atc if _squadron != null else null
			var held_cmd := _is_held_by_commander()
			if held_cmd:
				_waiting_atc = true
				if atc != null and is_instance_valid(atc) and atc.has_method("register_waiting_queue"):
					atc.call("register_waiting_queue", callsign, "runway", "landing", 2)
				return
			if partner_busy:
				_waiting_atc = true
				if atc != null and is_instance_valid(atc) and atc.has_method("register_waiting_queue"):
					atc.call("register_waiting_queue", callsign, "runway", "landing", 2)
				return
			if atc == null or not is_instance_valid(atc) or (not _is_held_by_commander() and bool(atc.call("request_landing_clearance", callsign, 2))):
				_has_landing_clearance = true
				_waiting_atc = false
				_set_phase(Phase.FINAL_PAPI_FLARE)
			else:
				_waiting_atc = true


	func _tick_final_papi_flare(dt: float) -> void:
		var pos := _aircraft_root.position
		_afterburner_on = false

		# Sub-stage 0: Vector smoothly to Final Entry (-1800, 108, -326), requesting ATC landing clearance
		if _sub_stage == 0:
			if not _has_landing_clearance and _is_held_by_commander():
				_enter_hold_approach()
				return
			var target_spd := 72.0 if _wp_idx >= FINAL_VECTOR_PTS.size() - 2 else 102.0
			_speed_mps = move_toward(_speed_mps, target_spd, 12.0 * dt)
			_throttle = 0.62
			var r_min := (_speed_mps * _speed_mps) / (AviationKinematics.GRAVITY_MPS2 * tan(deg_to_rad(42.0)))
			var pass_r := 210.0 if _wp_idx < FINAL_VECTOR_PTS.size() - 1 else 130.0
			if AviationKinematics.should_advance_air_wp(FINAL_VECTOR_PTS, _wp_idx, pos, pass_r, r_min):
				_wp_idx += 1
				if _wp_idx >= FINAL_VECTOR_PTS.size():
					_request_final_landing_clearance()
					return
			var wp := FINAL_VECTOR_PTS[_wp_idx]
			var desired_yaw := atan2(-(wp.x - pos.x), -(wp.z - pos.z))
			var turn := AviationKinematics.compute_jet_turn_step(_cur_yaw, desired_yaw, _cur_roll, _speed_mps, deg_to_rad(42.0), 2.5, dt)
			_cur_yaw = turn.x
			_cur_roll = turn.y
			var safe_alt := maxf(wp.y, 240.0) if pos.x > -1050.0 else wp.y
			_integrate_air_motion(pos, safe_alt, 95.0, 18.0, dt)
			return

		# Sub-stage 1: Committed PAPI-4 3.60 deg Final Approach -> Exponential Flare -> Touchdown inside Aiming Bars [-132..-108m]
		_throttle = 0.54
		var rem_x := TOUCHDOWN_AIM_X - pos.x
		var contact_y := RWY_Y + 1.65 * sin(maxf(_cur_pitch, 0.0))
		var h_agl := maxf(pos.y - contact_y, 0.0)
		var in_flare := (h_agl <= FLARE_START_AGL_M and pos.x >= -340.0)

		var app_t := clampf((pos.x - (-1800.0)) / (TOUCHDOWN_AIM_X - (-1800.0)), 0.0, 1.0)
		var target_spd := lerpf(72.0, FINAL_APPROACH_SPEED_MPS, app_t)
		if in_flare:
			var flare_u := clampf(1.0 - (h_agl / FLARE_START_AGL_M), 0.0, 1.0)
			target_spd = lerpf(FINAL_APPROACH_SPEED_MPS, TOUCHDOWN_SPEED_MPS, flare_u)
		_speed_mps = move_toward(_speed_mps, target_spd, 8.5 * dt)

		var z_err := RWY_Z - pos.z
		var lookahead_x := clampf(absf(z_err) * 3.8, 180.0, 440.0)
		var loc_yaw := atan2(-lookahead_x, -z_err)
		var loc_diff := clampf(angle_difference(-PI * 0.5, loc_yaw), -deg_to_rad(20.0), deg_to_rad(20.0))
		var desired_yaw := wrapf(-PI * 0.5 + loc_diff, -PI, PI)

		if h_agl < 12.0:
			_cur_roll = lerpf(_cur_roll, 0.0, clampf(dt * 5.0, 0.0, 1.0))
			var r_err := angle_difference(_cur_yaw, desired_yaw)
			_cur_yaw = wrapf(_cur_yaw + clampf(r_err, -0.25 * dt, 0.25 * dt), -PI, PI)
		else:
			var turn_f := AviationKinematics.compute_jet_turn_step(_cur_yaw, desired_yaw, _cur_roll, _speed_mps, deg_to_rad(18.0), 2.8, dt)
			_cur_yaw = turn_f.x
			_cur_roll = turn_f.y

		var glide_y := contact_y + maxf(rem_x, 0.0) * GLIDE_SLOPE_TAN
		var vy_glide := -_speed_mps * GLIDE_SLOPE_TAN
		var vy_cmd := clampf(vy_glide + (glide_y - pos.y) * 0.48, -6.5, 0.5)
		if in_flare:
			var flare_u2 := clampf(1.0 - (h_agl / FLARE_START_AGL_M), 0.0, 1.0)
			var vy_exp := -clampf(h_agl * 0.92 + 0.85, 0.85, 4.5)
			vy_cmd = maxf(vy_cmd, vy_exp)
			var flare_pitch := lerpf(deg_to_rad(3.0), deg_to_rad(9.0), flare_u2 * flare_u2 * (3.0 - 2.0 * flare_u2))
			_cur_pitch = lerpf(_cur_pitch, flare_pitch, clampf(dt * 4.0, 0.0, 1.0))
		else:
			var app_pitch := deg_to_rad(3.0) + clampf((glide_y - pos.y) * 0.004, -deg_to_rad(2.5), deg_to_rad(3.0))
			_cur_pitch = lerpf(_cur_pitch, app_pitch, clampf(dt * 2.8, 0.0, 1.0))

		contact_y = RWY_Y + 1.65 * sin(maxf(_cur_pitch, 0.0))
		var horiz_spd := sqrt(maxf(_speed_mps * _speed_mps - vy_cmd * vy_cmd, 0.0))
		pos.x += -sin(_cur_yaw) * horiz_spd * dt
		pos.z += -cos(_cur_yaw) * horiz_spd * dt
		pos.y = maxf(pos.y + vy_cmd * dt, contact_y)
		_aircraft_root.position = pos

		if pos.y <= contact_y + 0.02 and pos.x >= -170.0:
			pos.y = contact_y
			_aircraft_root.position = pos
			_set_phase(Phase.ROLLOUT_DRAG_CHUTE)


	func _request_final_landing_clearance() -> void:
		var partner_busy := _squadron != null and _squadron._is_partner_landing_or_on_runway(jet_index)
		if partner_busy:
			if _has_landing_clearance:
				_release_own_atc_if_any()
			_enter_hold_approach()
			return
		var atc := _squadron._atc if _squadron != null else null
		if _has_landing_clearance or atc == null or not is_instance_valid(atc):
			_has_landing_clearance = true
			_sub_stage = 1
			if atc != null and is_instance_valid(atc):
				atc.call("set_aircraft_landing_state", aircraft_id, true, false)
			flight_phase_changed.emit(get_flight_phase())
			return
		if not _is_held_by_commander() and bool(atc.call("request_landing_clearance", callsign, 2)):
			_has_landing_clearance = true
			_sub_stage = 1
			atc.call("set_aircraft_landing_state", aircraft_id, true, false)
			flight_phase_changed.emit(get_flight_phase())
		else:
			if _is_held_by_commander() and atc.has_method("register_waiting_queue"):
				atc.call("register_waiting_queue", callsign, "runway", "landing", 2)
			_enter_hold_approach()


	func _tick_rollout_drag_chute(dt: float) -> void:
		_afterburner_on = false
		var pos := _aircraft_root.position

		# Sub-stage 3: Ground abort while on RWY 09 -> pivot East & taxi to X = +60 exit
		if _sub_stage == 3:
			_throttle = 0.42
			var east_err := angle_difference(_cur_yaw, -PI * 0.5)
			if absf(east_err) > 0.12:
				_speed_mps = move_toward(_speed_mps, 0.0, 5.0 * dt)
				var turn_d := -1.0 if absf(east_err) > 2.9 else signf(east_err)
				_cur_yaw = wrapf(_cur_yaw + turn_d * minf(absf(east_err), TAXI_TURN_RATE_RAD_S * dt), -PI, PI)
			else:
				var rem_ab := maxf(RWY_EXIT_X - pos.x, 0.0)
				_speed_mps = move_toward(_speed_mps, clampf(rem_ab * 0.5, 2.0, TAXI_RUNWAY_SPEED_MPS), 4.5 * dt)
				pos.x += -sin(_cur_yaw) * _speed_mps * dt
				pos.z = lerpf(pos.z, RWY_Z, clampf(dt * 3.0, 0.0, 1.0))
				pos.y = RWY_Y
				_aircraft_root.position = pos
				if pos.x >= RWY_EXIT_X - 2.0:
					_sub_stage = 1
					_wp_idx = 0
			return

		# Sub-stage 4: Safety overrun brake-to-stop on RWY 27 & backtrack cleanly West to (60.0, -326.0)
		if _sub_stage == 4:
			_throttle = 0.36
			_cur_roll = lerpf(_cur_roll, 0.0, clampf(dt * 6.0, 0.0, 1.0))
			if _pivot_stage == 0:
				_cur_pitch = lerpf(_cur_pitch, 0.0, clampf(dt * 4.5, 0.0, 1.0))
				_speed_mps = move_toward(_speed_mps, 0.0, 10.5 * dt)
				var chute_over := 1.0 if _speed_mps > CHUTE_JETTISON_SPEED_MPS else 0.0
				_chute_deploy_t = move_toward(_chute_deploy_t, chute_over, dt * 4.5)
				pos.x = minf(pos.x - sin(_cur_yaw) * _speed_mps * dt, 162.0)
				pos.z = lerpf(pos.z, RWY_Z, clampf(dt * 3.0, 0.0, 1.0))
				pos.y = RWY_Y + 1.65 * sin(maxf(_cur_pitch, 0.0))
				_aircraft_root.position = pos
				if _speed_mps <= 0.35:
					_speed_mps = 0.0
					_chute_deploy_t = 0.0
					_pivot_stage = 1
					_pivot_phi = 0.0
					_pivot_start_pos = pos
				return
			if _pivot_stage == 1:
				_cur_pitch = lerpf(_cur_pitch, 0.0, clampf(dt * 5.0, 0.0, 1.0))
				_pivot_phi = minf(_pivot_phi + TAXI_TURN_RATE_RAD_S * 1.15 * dt, PI)
				_cur_yaw = wrapf(-PI * 0.5 + _pivot_phi, -PI, PI)
				var ox := _pivot_start_pos.x + RWY_PIVOT_RADIUS_M * sin(_pivot_phi)
				var oz := _pivot_start_pos.z - RWY_PIVOT_RADIUS_M * (1.0 - cos(_pivot_phi))
				_speed_mps = RWY_PIVOT_RADIUS_M * TAXI_TURN_RATE_RAD_S * 1.15
				_aircraft_root.position = Vector3(ox, RWY_Y, oz)
				if _pivot_phi >= PI - 0.002:
					_pivot_stage = 2
				return
			var w_err4 := angle_difference(_cur_yaw, PI * 0.5)
			_cur_yaw = wrapf(_cur_yaw + clampf(w_err4, -TAXI_TURN_RATE_RAD_S * dt, TAXI_TURN_RATE_RAD_S * dt), -PI, PI)
			var rem_back := maxf(pos.x - RWY_EXIT_X, 0.0)
			_speed_mps = move_toward(_speed_mps, clampf(rem_back * 0.5, 2.5, 7.5), 4.5 * dt)
			pos.x += -sin(_cur_yaw) * _speed_mps * dt
			pos.z = lerpf(pos.z, RWY_Z, clampf(dt * 3.0, 0.0, 1.0))
			pos.y = RWY_Y
			_aircraft_root.position = pos
			if pos.x <= RWY_EXIT_X + 3.0:
				_chute_deploy_t = 0.0
				_sub_stage = 1
				_wp_idx = 0
			return

		# Sub-stage 0: Touchdown derotation (1.4s) + Twin PTK-10MK Drag Chutes braking along RWY 09 to X = +60.0 (0 backtrack!)
		if _sub_stage == 0:
			_throttle = move_toward(_throttle, 0.30, dt * 0.5)
			var derot_u := clampf(_phase_t / DEROTATE_DURATION_SEC, 0.0, 1.0)
			var derot_s := derot_u * derot_u * (3.0 - 2.0 * derot_u)
			_cur_pitch = lerpf(_touchdown_pitch_rad, 0.0, derot_s)

			var rem_x := maxf(RWY_EXIT_X - pos.x, 0.0)
			var decel := clampf((_speed_mps * _speed_mps - 36.0) / maxf(2.0 * rem_x, 8.0), 4.2, 10.5)
			var desired_spd := 6.0 if rem_x <= 240.0 else clampf(sqrt(maxf(2.0 * 4.5 * rem_x, 0.0)), 6.0, TOUCHDOWN_SPEED_MPS)
			_speed_mps = move_toward(_speed_mps, desired_spd, decel * dt)

			# Deploy twin drag chutes > 18 m/s, jettison/hide naturally <= 18 m/s
			var chute_want := 1.0 if _speed_mps > CHUTE_JETTISON_SPEED_MPS else 0.0
			_chute_deploy_t = move_toward(_chute_deploy_t, chute_want, dt * (3.2 if chute_want > 0.5 else 4.2))

			var z_err := RWY_Z - pos.z
			var steer_yaw := wrapf(-PI * 0.5 + clampf(atan2(-28.0, -z_err) + PI * 0.5, -0.18, 0.18), -PI, PI)
			var y_err := angle_difference(_cur_yaw, steer_yaw)
			_cur_yaw = wrapf(_cur_yaw + clampf(y_err, -TAXI_TURN_RATE_RAD_S * dt, TAXI_TURN_RATE_RAD_S * dt), -PI, PI)
			_cur_roll = lerpf(_cur_roll, 0.0, clampf(dt * 6.0, 0.0, 1.0))

			pos.x += -sin(_cur_yaw) * _speed_mps * dt
			pos.z += -cos(_cur_yaw) * _speed_mps * dt
			pos.y = RWY_Y + 1.65 * sin(maxf(_cur_pitch, 0.0))
			_aircraft_root.position = pos

			if pos.x >= RWY_EXIT_X - 4.0 and pos.x <= RWY_EXIT_X + 2.0 and _speed_mps <= 13.5:
				_chute_deploy_t = 0.0
				_sub_stage = 1
				_wp_idx = 0
			elif pos.x > RWY_EXIT_X + 2.0:
				_sub_stage = 4
				_pivot_stage = 0
				_pivot_phi = 0.0
			return

		# Sub-stage 1: Direct Left Turn North onto X = +60.0 QRA Connecting Taxiway (0 backtrack!)
		if _sub_stage == 1:
			_throttle = 0.42
			_chute_deploy_t = 0.0
			_cur_pitch = lerpf(_cur_pitch, 0.0, clampf(dt * 5.0, 0.0, 1.0))
			_cur_roll = lerpf(_cur_roll, 0.0, clampf(dt * 5.0, 0.0, 1.0))
			_speed_mps = minf(_speed_mps, 7.8)
			var max_in_spd := minf(TAXI_MAX_SPEED_MPS, 7.8)
			var partner_in := _squadron._get_partner_jet(jet_index) if _squadron != null else null
			if partner_in != null and not partner_in.is_airborne() and partner_in._phase != Phase.PARKED_QRA and partner_in._phase != Phase.REFUEL_REARM:
				var to_pin := partner_in.get_aircraft_world_pos() - _aircraft_root.position
				var sep_in := to_pin.length()
				if sep_in < 34.0:
					var my_fwd_x := -sin(_cur_yaw)
					var my_fwd_z := -cos(_cur_yaw)
					if (to_pin.x * my_fwd_x + to_pin.z * my_fwd_z) > 0.0:
						max_in_spd = clampf((sep_in - 24.0) * 0.65, 0.0, max_in_spd)
			var in_pts := TAXI_IN_F1_PTS if jet_index == 0 else TAXI_IN_F2_PTS
			if _follow_ground_waypoints(in_pts, max_in_spd, TAXI_TURN_RATE_RAD_S * 1.15, dt, 1.3):
				_sub_stage = 2
				_pivot_stage = 0
				_pivot_phi = 0.0
				_pivot_start_pos = _aircraft_root.position
				_pivot_start_yaw = _cur_yaw
				_pivot_dir = 1.0 if jet_index == 0 else -1.0

			# Hard northern seawall boundary guard: NEVER cross off QRA apron into North ocean!
			if _aircraft_root.position.z < -389.5:
				_aircraft_root.position.z = -389.5

			# IMMEDIATELY disable PAPI-4 and release Runway 09/27 lock once Z <= -338.0!
			if _aircraft_root.position.z <= QRA_RWY_CLEAR_Z:
				if _has_landing_clearance or _has_rwy_lock:
					_release_own_atc_if_any()
			return

		# Sub-stage 2: Smooth R=2.0m bay pivot into parked heading (155 deg SSE / 205 deg SSW), then Refuel/Rearm!
		_throttle = move_toward(_throttle, 0.25, dt * 0.4)
		_cur_pitch = lerpf(_cur_pitch, 0.0, clampf(dt * 5.0, 0.0, 1.0))
		_cur_roll = lerpf(_cur_roll, 0.0, clampf(dt * 5.0, 0.0, 1.0))
		if _aircraft_root.position.z <= QRA_RWY_CLEAR_Z and (_has_landing_clearance or _has_rwy_lock):
			_release_own_atc_if_any()

		if _pivot_stage == 0:
			var ang_rem := angle_difference(_cur_yaw, parked_yaw)
			if absf(ang_rem) <= 0.04:
				_cur_yaw = parked_yaw
				_pivot_stage = 1
				return
			var step_a := TAXI_TURN_RATE_RAD_S * 1.1 * dt
			var turn_s := _pivot_dir if absf(ang_rem) > 2.8 else signf(ang_rem)
			_cur_yaw = wrapf(_cur_yaw + turn_s * minf(absf(ang_rem), step_a), -PI, PI)
			_pivot_phi = minf(_pivot_phi + step_a, PI)
			var swing := sin(_pivot_phi) * BAY_PIVOT_RADIUS_M
			var u_piv := clampf(_pivot_phi / PI, 0.0, 1.0)
			var px := lerpf(_pivot_start_pos.x, parked_pos.x, u_piv) + (swing * 0.65 if jet_index == 0 else -swing * 0.65)
			var pz := lerpf(_pivot_start_pos.z, parked_pos.z, u_piv) + swing * 0.45
			_aircraft_root.position = Vector3(px, APRON_Y, pz)
			_speed_mps = BAY_PIVOT_RADIUS_M * TAXI_TURN_RATE_RAD_S
			return

		# Settle smoothly onto exact bay center mark
		_speed_mps = move_toward(_speed_mps, 0.0, 4.0 * dt)
		_aircraft_root.position = _aircraft_root.position.lerp(parked_pos, clampf(dt * 4.5, 0.0, 1.0))
		_cur_yaw = lerp_angle(_cur_yaw, parked_yaw, clampf(dt * 4.5, 0.0, 1.0))
		if _aircraft_root.position.distance_to(parked_pos) <= 0.08:
			_aircraft_root.position = parked_pos
			_cur_yaw = parked_yaw
			_speed_mps = 0.0
			_set_phase(Phase.REFUEL_REARM)
			if _squadron != null:
				_squadron.radio_announced.emit("[SU-30MK2 %s] Đã vào ụ trực chiến QRA an toàn -> Mở buồng lái, nạp dầu & tái trang bị (25s)!" % tail_num)


	func _tick_refuel_rearm(dt: float) -> void:
		_speed_mps = 0.0
		_throttle = move_toward(_throttle, 0.0, dt * 0.6)
		_afterburner_on = false
		_aircraft_root.position = parked_pos
		_cur_yaw = lerp_angle(_cur_yaw, parked_yaw, clampf(dt * 4.0, 0.0, 1.0))
		_cur_pitch = lerpf(_cur_pitch, 0.0, clampf(dt * 5.0, 0.0, 1.0))
		_cur_roll = lerpf(_cur_roll, 0.0, clampf(dt * 5.0, 0.0, 1.0))
		if _squadron != null and _squadron._is_cinematic_playing():
			_phase_t = maxf(_phase_t - dt, 0.0)
			return
		_refuel_pct = clampf((_phase_t / REFUEL_DURATION_SEC) * 100.0, 0.0, 100.0)
		if _phase_t >= REFUEL_DURATION_SEC:
			_refuel_pct = 100.0
			_set_phase(Phase.PARKED_QRA)
			if _squadron != null:
				_squadron.radio_announced.emit("[SU-30MK2 %s] Hoàn tất nạp dầu & tái trang bị vũ khí -> Sẵn sàng trực chiến QRA 100%%!" % tail_num)


	# --------------------------------------------------------------------------
	# SHARED KINEMATICS, ANIMATED CONTROL SURFACES & AUDIO HELPERS
	# --------------------------------------------------------------------------

	func _compute_safe_min_alt(pos: Vector3, offshore_floor: float) -> float:
		var d_isl := Vector2(pos.x - ISLAND_CENTER_XZ.x, pos.z - ISLAND_CENTER_XZ.y).length()
		if d_isl <= 750.0:
			return CAP_MIN_SAFE_ALT_Y
		return offshore_floor


	func _integrate_air_motion(pos: Vector3, target_alt: float, min_alt: float, max_climb: float, dt: float) -> void:
		var eff_target_alt := maxf(target_alt, min_alt)
		var alt_err := eff_target_alt - pos.y
		var desired_vy := clampf(alt_err * 0.28, -max_climb * 0.75, max_climb)
		var desired_pitch := clampf(asin(clampf(desired_vy / maxf(_speed_mps, 32.0), -0.30, 0.34)), deg_to_rad(-16.0), deg_to_rad(19.0))
		_cur_pitch = lerpf(_cur_pitch, desired_pitch, clampf(dt * 3.0, 0.0, 1.0))
		var vy_act := clampf(sin(_cur_pitch) * _speed_mps, -max_climb, max_climb)
		var h_spd := sqrt(maxf(_speed_mps * _speed_mps - vy_act * vy_act, 0.0))
		pos.x += -sin(_cur_yaw) * h_spd * dt
		pos.z += -cos(_cur_yaw) * h_spd * dt
		var hard_floor := min_alt if pos.y >= min_alt else maxf(pos.y - 0.5, 22.0)
		pos.y = clampf(pos.y + vy_act * dt, hard_floor, 900.0)
		_aircraft_root.position = pos


	func _follow_ground_waypoints(
		pts: PackedVector3Array,
		max_spd: float,
		turn_rate: float,
		dt: float,
		end_pass_r: float = 1.2
	) -> bool:
		var count := pts.size()
		if _wp_idx >= count:
			return true
		var target := pts[_wp_idx]
		var pos := _aircraft_root.position
		var dx := target.x - pos.x
		var dz := target.z - pos.z
		var dist := sqrt(dx * dx + dz * dz)
		var pass_r := end_pass_r if _wp_idx == count - 1 else 2.2
		var passed_abeam := false
		if _wp_idx > 0 and _wp_idx < count - 1 and dist <= 4.2:
			var prev_pt := pts[_wp_idx - 1]
			var seg_x := target.x - prev_pt.x
			var seg_z := target.z - prev_pt.z
			if (seg_x * seg_x + seg_z * seg_z) > 1.0:
				if ((pos.x - target.x) * seg_x + (pos.z - target.z) * seg_z) >= 0.0:
					passed_abeam = true
		if dist <= pass_r or passed_abeam:
			_wp_idx += 1
			if _wp_idx >= count:
				return true
			target = pts[_wp_idx]
			dx = target.x - pos.x
			dz = target.z - pos.z
			dist = sqrt(dx * dx + dz * dz)

		var leg_spd := max_spd
		if _wp_idx < count - 1 and dist < 14.0:
			var nxt := pts[_wp_idx + 1]
			var in_v := Vector2(dx, dz)
			var out_v := Vector2(nxt.x - target.x, nxt.z - target.z)
			if in_v.length_squared() > 0.01 and out_v.length_squared() > 0.01:
				if in_v.normalized().dot(out_v.normalized()) < 0.72:
					leg_spd = minf(leg_spd, maxf(1.2, dist * 0.35))

		var desired_yaw := atan2(-dx, -dz)
		var yaw_err := angle_difference(_cur_yaw, desired_yaw)
		_cur_yaw = wrapf(_cur_yaw + clampf(yaw_err, -turn_rate * dt, turn_rate * dt), -PI, PI)

		var corner_scale := clampf(1.0 - absf(yaw_err) * 0.72, 0.18, 1.0)
		var target_spd := leg_spd * corner_scale
		if _wp_idx == count - 1 and dist < 12.0:
			target_spd = minf(target_spd, maxf(dist * 0.5, 1.1))
		var spd_rate := 8.5 if target_spd < _speed_mps else 5.2
		_speed_mps = move_toward(_speed_mps, target_spd, spd_rate * dt)

		pos.x += -sin(_cur_yaw) * _speed_mps * dt
		pos.z += -cos(_cur_yaw) * _speed_mps * dt
		pos.y = lerpf(pos.y, target.y, clampf(dt * 4.5, 0.0, 1.0))
		_cur_pitch = lerpf(_cur_pitch, 0.0, clampf(dt * 5.0, 0.0, 1.0))
		_cur_roll = lerpf(_cur_roll, 0.0, clampf(dt * 5.0, 0.0, 1.0))
		_aircraft_root.position = pos
		return false


	func _apply_pose_and_surfaces(dt: float, immediate: bool) -> void:
		if _aircraft_root != null:
			_aircraft_root.rotation = Vector3(_cur_pitch, _cur_yaw, _cur_roll)

		# 1. Canopy smooth open/close (open = 0.62 rad parked/refuel, closed = 0.0 in scramble/taxi/flight)
		var want_canopy := CANOPY_OPEN_RAD if (_phase == Phase.PARKED_QRA or _phase == Phase.REFUEL_REARM) else 0.0
		if immediate:
			_canopy_rad = want_canopy
		else:
			_canopy_rad = move_toward(_canopy_rad, want_canopy, dt * 0.34)
		if _canopy_pivot != null:
			_canopy_pivot.rotation.x = _canopy_rad

		# 2. Landing gear retract > 18m AGL on takeoff, deploy 900m out on final approach
		var agl := get_altitude_m()
		var want_gear := 1.0
		if _phase == Phase.PATROL_CAP or _phase == Phase.INTERCEPT_DASH or _phase == Phase.DETERRENCE_FLYBY or _phase == Phase.HOLD_APPROACH:
			want_gear = 0.0
		elif _phase == Phase.TAKEOFF_AFTERBURNER and agl > GEAR_RETRACT_AGL_M:
			want_gear = 0.0
		elif _phase == Phase.FINAL_PAPI_FLARE:
			var pos_x := _aircraft_root.position.x if _aircraft_root != null else -2000.0
			want_gear = 1.0 if (_sub_stage >= 1 and pos_x >= TOUCHDOWN_AIM_X - GEAR_DEPLOY_DIST_M) else 0.0

		if immediate:
			_gear_deploy_t = want_gear
		else:
			_gear_deploy_t = move_toward(_gear_deploy_t, want_gear, dt * 0.55)
		if _gear_root != null:
			var show_g := _gear_deploy_t > 0.02
			if _gear_root.visible != show_g:
				_gear_root.visible = show_g
			if show_g:
				var sg := _gear_deploy_t * _gear_deploy_t * (3.0 - 2.0 * _gear_deploy_t)
				_gear_root.scale = Vector3(1.0, lerpf(0.18, 1.0, sg), 1.0)
				_gear_root.position.y = lerpf(1.65, 0.0, sg)

		# 3. Differential all-moving tailerons & TVC thrust-vectoring nozzles
		# Right-handed Godot (-Z forward, +X right): -rotation.x raises trailing edge (+Z).
		# +pitch_cmd (nose up) -> both TE UP (-rot.x) & TVC exhaust UP (-rot.x).
		# +roll_cmd (left wing down) -> left TE UP (-rot.x), right TE DOWN (+rot.x).
		var pitch_cmd := clampf(_cur_pitch * 0.9 + (_cur_pitch - _prev_pitch) * 14.0, -0.45, 0.45)
		var roll_cmd := clampf((_cur_roll - _prev_roll) * 12.0 + _cur_roll * 0.20, -0.40, 0.40)
		if _taileron_left != null:
			_taileron_left.rotation.x = clampf(-pitch_cmd * 0.55 - roll_cmd * 0.42, -0.38, 0.38)
		if _taileron_right != null:
			_taileron_right.rotation.x = clampf(-pitch_cmd * 0.55 + roll_cmd * 0.42, -0.38, 0.38)

		_ab_blend = move_toward(_ab_blend, 1.0 if _afterburner_on else 0.0, dt * 4.5)
		var iris := lerpf(0.96, 1.12, _ab_blend)
		var tvc_pitch := clampf(-pitch_cmd * 0.28, -0.22, 0.22)
		var merged_nozzles := (_nozzle_right == null or _nozzle_right == _nozzle_left)
		if _nozzle_left != null:
			_nozzle_left.rotation.x = tvc_pitch
			_nozzle_left.scale = Vector3(1.0, iris, 1.0) if merged_nozzles else Vector3(iris, iris, 1.0)
		if not merged_nozzles and _nozzle_right != null:
			_nozzle_right.rotation.x = tvc_pitch
			_nozzle_right.scale = Vector3(iris, iris, 1.0)

		# 4. Twin afterburner plumes (emissive additive, 0 lights, synced to TVC nozzle pitch)
		if _afterburner_root != null:
			var show_ab := _ab_blend > 0.05
			if _afterburner_root.visible != show_ab:
				_afterburner_root.visible = show_ab
			if show_ab:
				var flick := 0.92 + 0.16 * absf(sin(_anim_t * 37.0 + float(jet_index) * 1.7))
				_afterburner_root.position = Vector3(0.0, 1.94 - 1.01 * sin(tvc_pitch), 6.85 + 1.01 * cos(tvc_pitch))
				_afterburner_root.rotation.x = tvc_pitch
				_afterburner_root.scale = Vector3(1.0, 1.0, _ab_blend * flick)

		# 5. Twin PTK-10MK drag chutes (counter-pitched horizontal aft of tail stinger -> never clips runway!)
		if _drag_chute_root != null:
			var show_ch := _chute_deploy_t > 0.03
			if _drag_chute_root.visible != show_ch:
				_drag_chute_root.visible = show_ch
			if show_ch:
				var sc := lerpf(0.22, 1.0, _chute_deploy_t)
				_drag_chute_root.scale = Vector3(sc, sc, sc)
				_drag_chute_root.rotation.y = sin(_anim_t * 11.5) * 0.05
				_drag_chute_root.rotation.x = -_cur_pitch


	func _update_lights_and_audio(dt: float) -> void:
		if _lights_mat != null:
			var cyc := fposmod(_anim_t + float(jet_index) * 0.42, 1.25)
			var flash := 1.0 if (cyc < 0.08 or (cyc > 0.16 and cyc < 0.24)) else 0.0
			_lights_mat.emission_energy_multiplier = 1.6 + flash * 5.4

		if _landing_beam != null:
			var gs := _squadron._game_state if _squadron != null else null
			var nf := float(gs.get("night_factor")) if gs != null else 0.0
			var sf := float(gs.get("storm_factor")) if gs != null else 0.0
			var want_beam := (
				(nf > 0.28 or sf > 0.42)
				and _gear_deploy_t > 0.72
				and _phase != Phase.PARKED_QRA
				and _phase != Phase.REFUEL_REARM
			)
			if _landing_beam.visible != want_beam:
				_landing_beam.visible = want_beam

		if _is_headless or _turbine_audio == null or _turbine_audio.stream == null:
			return
		var muted := _squadron != null and _squadron._is_audio_muted_for_interior()
		var active_eng := _throttle > 0.04 and not muted
		if active_eng:
			var target_db := lerpf(-22.0, -3.5 if _afterburner_on else -9.0, clampf(_throttle, 0.0, 1.0))
			var target_pitch := lerpf(0.76, 1.38 if _afterburner_on else 1.14, clampf(_throttle, 0.0, 1.0))
			_turbine_audio.volume_db = lerpf(_turbine_audio.volume_db, target_db, clampf(dt * 4.5, 0.0, 1.0))
			_turbine_audio.pitch_scale = lerpf(_turbine_audio.pitch_scale, target_pitch, clampf(dt * 4.0, 0.0, 1.0))
			if not _turbine_audio.playing:
				_turbine_audio.play()
		elif _turbine_audio.playing:
			_turbine_audio.stop()


	# --------------------------------------------------------------------------
	# VISUALS LOADER (Su30ModelBuilder CONTRACT + CLEAN 13-KEY FALLBACK)
	# --------------------------------------------------------------------------

	func _sync_compound_collider() -> void:
		if _hull_collider_data.is_empty() or _aircraft_root == null:
			return
		var agl := _aircraft_root.position.y - RWY_Y
		AircraftColliderUtils.set_compound_enabled(_hull_collider_data, agl <= 4.0)


	func _build_visuals_and_collider() -> void:
		_aircraft_root = Node3D.new()
		_aircraft_root.name = "Su30Root_%s" % tail_num
		add_child(_aircraft_root)

		# Compound Jolt AnimatableBody3D collider for Su-30MK2 8581/8582 (nose, fuselage, 42-deg aft-swept 14.7m wings, twin fins, tricycle gear)
		var box_specs: Array[Dictionary] = [
			{"pos": Vector3(0.0, 2.15, -6.55), "size": Vector3(1.85, 1.75, 8.60)},
			{"pos": Vector3(0.0, 2.05, 2.15), "size": Vector3(3.85, 1.90, 9.80)},
			{"pos": Vector3(-4.55, 2.02, 2.75), "size": Vector3(5.95, 0.95, 2.85), "rot": Vector3(0.0, 0.46, 0.0)},
			{"pos": Vector3(4.55, 2.02, 2.75), "size": Vector3(5.95, 0.95, 2.85), "rot": Vector3(0.0, -0.46, 0.0)},
			{"pos": Vector3(0.0, 3.95, 6.75), "size": Vector3(3.95, 4.65, 5.20)},
			{"pos": Vector3(0.0, 0.72, -0.50), "size": Vector3(4.30, 1.38, 10.60)},
		]
		_hull_collider_data = AircraftColliderUtils.build_compound_body(_aircraft_root, "Su30_CompoundCollider_%s" % tail_num, box_specs)
		AircraftColliderUtils.set_compound_enabled(_hull_collider_data, true)

		var visuals: Dictionary = {}
		if ResourceLoader.exists(MODEL_BUILDER_PATH):
			var builder_v: Variant = load(MODEL_BUILDER_PATH)
			if builder_v != null and builder_v.has_method("build_su30_visuals"):
				var built_v: Variant = builder_v.call("build_su30_visuals", tail_num)
				if built_v is Dictionary and not (built_v as Dictionary).is_empty():
					visuals = built_v as Dictionary

		if visuals.is_empty():
			visuals = _build_placeholder_su30_visuals(tail_num)

		var v_root := visuals.get("root", null) as Node3D
		if v_root != null and v_root.get_parent() == null:
			_aircraft_root.add_child(v_root)

		_canopy_pivot = visuals.get("canopy_pivot", null) as Node3D
		_ladder_node = visuals.get("ladder_node", null) as Node3D
		_gear_root = visuals.get("gear_root", null) as Node3D
		_taileron_left = visuals.get("taileron_left", null) as Node3D
		_taileron_right = visuals.get("taileron_right", null) as Node3D
		_nozzle_left = visuals.get("nozzle_left", null) as Node3D
		_nozzle_right = visuals.get("nozzle_right", null) as Node3D
		_lights_mat = visuals.get("lights_mat", null) as StandardMaterial3D
		_afterburner_root = visuals.get("afterburner_root", null) as Node3D
		_drag_chute_root = visuals.get("drag_chute_root", null) as Node3D
		_landing_beam = visuals.get("landing_beam", null) as MeshInstance3D


	func _setup_turbine_audio(jet_wav: AudioStreamWAV) -> void:
		_turbine_audio = AudioStreamPlayer3D.new()
		_turbine_audio.name = "JetTurbineAudio3D"
		_turbine_audio.unit_size = 38.0
		_turbine_audio.max_distance = 1650.0
		_turbine_audio.volume_db = -22.0
		_turbine_audio.attenuation_filter_cutoff_hz = 6200.0
		if _aircraft_root != null:
			_aircraft_root.add_child(_turbine_audio)
		else:
			add_child(_turbine_audio)
		if jet_wav != null:
			_turbine_audio.stream = jet_wav


	## Lightweight 13-key fallback when Su30ModelBuilder has not been merged yet (0 dynamic lights, cast_shadow OFF)
	static func _build_placeholder_su30_visuals(t_num: String) -> Dictionary:
		var root := Node3D.new()
		root.name = "Su30Placeholder_%s" % t_num
		root.set_meta("no_batch", true)

		var hull_mat := StandardMaterial3D.new()
		hull_mat.albedo_color = Color(0.24, 0.36, 0.48)
		hull_mat.roughness = 0.74
		hull_mat.metallic = 0.20

		var airframe := MeshInstance3D.new()
		airframe.name = "AirframeMesh"
		var fuse_mesh := BoxMesh.new()
		fuse_mesh.size = Vector3(14.0, 1.4, 21.0)
		airframe.mesh = fuse_mesh
		airframe.material_override = hull_mat
		airframe.position = Vector3(0.0, 2.05, 0.0)
		airframe.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		airframe.visibility_range_fade_mode = GeometryInstance3D.VISIBILITY_RANGE_FADE_DISABLED
		airframe.set_meta("no_batch", true)
		root.add_child(airframe)

		var canopy_pivot := Node3D.new()
		canopy_pivot.name = "CanopyPivot"
		canopy_pivot.position = Vector3(0.0, 2.75, -3.5)
		root.add_child(canopy_pivot)

		var ladder_node := Node3D.new()
		ladder_node.name = "LadderNode"
		ladder_node.position = Vector3(-1.4, 0.0, -5.0)
		root.add_child(ladder_node)

		var gear_root := Node3D.new()
		gear_root.name = "GearRoot"
		root.add_child(gear_root)

		var taileron_left := Node3D.new()
		taileron_left.name = "TaileronLeft"
		taileron_left.position = Vector3(-3.2, 2.0, 8.2)
		root.add_child(taileron_left)

		var taileron_right := Node3D.new()
		taileron_right.name = "TaileronRight"
		taileron_right.position = Vector3(3.2, 2.0, 8.2)
		root.add_child(taileron_right)

		var nozzle_left := Node3D.new()
		nozzle_left.name = "NozzleLeft"
		nozzle_left.position = Vector3(-1.35, 2.0, 9.4)
		root.add_child(nozzle_left)

		var nozzle_right := Node3D.new()
		nozzle_right.name = "NozzleRight"
		nozzle_right.position = Vector3(1.35, 2.0, 9.4)
		root.add_child(nozzle_right)

		var lights_mat := StandardMaterial3D.new()
		lights_mat.albedo_color = Color(1.0, 0.95, 0.85)
		lights_mat.emission_enabled = true
		lights_mat.emission = Color(1.0, 0.92, 0.80)
		lights_mat.emission_energy_multiplier = 2.0
		lights_mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED

		var afterburner_root := Node3D.new()
		afterburner_root.name = "AfterburnerRoot"
		afterburner_root.position = Vector3(0.0, 1.94, 7.86)
		afterburner_root.visible = false
		root.add_child(afterburner_root)

		var drag_chute_root := Node3D.new()
		drag_chute_root.name = "DragChuteRoot"
		drag_chute_root.position = Vector3(0.0, 2.05, 10.6)
		drag_chute_root.visible = false
		root.add_child(drag_chute_root)

		var landing_beam := MeshInstance3D.new()
		landing_beam.name = "LandingBeam"
		landing_beam.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		landing_beam.visibility_range_fade_mode = GeometryInstance3D.VISIBILITY_RANGE_FADE_DISABLED
		landing_beam.visible = false
		landing_beam.set_meta("no_batch", true)
		root.add_child(landing_beam)

		return {
			"root": root,
			"airframe": airframe,
			"canopy_pivot": canopy_pivot,
			"ladder_node": ladder_node,
			"gear_root": gear_root,
			"taileron_left": taileron_left,
			"taileron_right": taileron_right,
			"nozzle_left": nozzle_left,
			"nozzle_right": nozzle_right,
			"lights_mat": lights_mat,
			"afterburner_root": afterburner_root,
			"drag_chute_root": drag_chute_root,
			"landing_beam": landing_beam,
		}
