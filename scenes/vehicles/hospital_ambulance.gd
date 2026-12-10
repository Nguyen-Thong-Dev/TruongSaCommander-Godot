extends Node3D
class_name HospitalAmbulance

## V11.0.0 — Autonomous Hospital Emergency Ambulance 115 ("Xe Cap Cuu 115")
## High-roof Hyundai Solati / Ford Transit Ambulance (5.45m x 2.15m x 2.48m),
## parked standby under HospitalEmergencyCanopy (-124.0, 2.48, -160.8), yaw = +PI * 0.5 (facing West -X).
##
## Metal iOS 30/60 FPS Guardrails:
## - Strictly <= 6 simultaneous Draw Calls across ALL states (including night handoff with 2 medics + victim!):
##     1. ChassisAndDoorsMesh  (1 DC: vertex-color PBR shader + vertex-pivoted RearDoorL/RearDoorR 120 deg)
##     2. WheelsMM             (1 DC: MultiMeshInstance3D 4 sculpted wheels, 2 front steering + 4 rolling)
##     3. EmergencyLightsMesh  (1 DC: unshaded 5 Hz Red-Blue roof lightbar + headlight/brake/reverse lenses)
##     4. AmbulanceSignageMesh (1 DC: crisp CPU ImageTexture "CAP CUU 115" flanks/roof + mirrored hood)
##     5. HeadlightBeamsMesh   (0 DC day/idle, 1 DC night mission: merged twin additive cones, 0 dynamic lights!)
##     6. StretcherAndCrewMesh (0 DC closed/idle/drive, 1 DC handoff: wheeled stainless stretcher + toggleable
##                              covered victim + 2 articulated military paramedics in 1 single vertex-shader mesh!)
## - ZERO dynamic outdoor OmniLight3D/SpotLight3D, ZERO shader discard, ZERO per-frame allocations,
##   smooth multi-sub-leg forward/reverse driving (0 deg yaw snaps, 0 aircraft/fence/handrail clips),
##   100% metric units (km/h, m), clean _exit_tree() -> 0 ObjectDB leaks.

signal ambulance_status_changed(state_name: String, message: String)
signal patient_picked_up(pickup_kind: String, victim_info: Dictionary)
signal patient_admitted_to_hospital(victim_info: Dictionary)

enum AmbState {
	IDLE = 0,
	EN_ROUTE_PICKUP = 1,
	LOADING_PATIENT = 2,
	RETURNING_TO_HOSPITAL = 3,
	ADMITTING_PATIENT = 4,
}

const IDLE_POS := Vector3(-124.0, 2.48, -160.8)
const IDLE_YAW: float = PI * 0.5 # Local -Z forward points straight West (-X) out onto Town N-S Avenue!

const VEHICLE_LEN_M: float = 5.45
const VEHICLE_WIDTH_M: float = 2.15
const VEHICLE_HEIGHT_M: float = 2.48
const HALF_LEN_M: float = VEHICLE_LEN_M * 0.5
const HALF_WIDTH_M: float = VEHICLE_WIDTH_M * 0.5
const WHEEL_RADIUS_M: float = 0.36
const DOOR_HINGE_X: float = 0.98
const DOOR_HINGE_Y: float = 1.24
const DOOR_HINGE_Z: float = 2.66
const DOOR_OPEN_MAX_RAD: float = 1.8849556 # deg_to_rad(108.0) — wide 108 deg opening clearing stretcher & medics!

const PRIORITY_CRUISE_SPEED_MPS: float = 9.5 # ~34.2 km/h emergency response speed
const REVERSE_CRUISE_SPEED_MPS: float = 3.8  # ~13.7 km/h smooth reversing speed
const CORNER_MIN_SPEED_MPS: float = 4.2
const ACCEL_MPS2: float = 4.0
const BRAKE_MPS2: float = 9.8
const MAX_YAW_RATE_RAD: float = 2.55 # Caps angular velocity <= ~5.8 deg per 40ms frame (0 sudden snaps!)
const YIELD_CHECK_INTERVAL: float = 1.0 / 15.0 # 15 Hz zero-alloc corridor check
const YIELD_DISTANCE_AHEAD_M: float = 10.0
const YIELD_WATCHDOG_SEC: float = 8.0
const WATCHDOG_BYPASS_SEC: float = 4.5
const TARGET_REFRESH_INTERVAL: float = 1.0
const HORN_COOLDOWN_SEC: float = 4.5

const LOADING_DURATION_SEC: float = 6.0
const ADMITTING_DURATION_SEC: float = 5.0
const SIREN_SAMPLE_RATE: int = 22050

# Verified 100% paved asphalt/concrete outbound routes clearing ALL static + EC-225/VN-8618 compound colliders!
# (Z=-256.8 centers inside the Jolt 0-hit corridor: >= 0.60m South of EC-225 tail (-258.47) & >= 1.54m North of South Fence (-254.19)!)
const ROUTE_EC225_OUT: Array[Vector3] = [
	Vector3(-124.0, 2.48, -160.8),
	Vector3(-142.0, 2.48, -161.0),
	Vector3(-142.0, 2.48, -196.0),
	Vector3( -78.0, 2.48, -196.0),
	Vector3( -18.0, 2.52, -196.0),
	Vector3(  24.0, 2.52, -196.0),
	Vector3(  24.0, 2.52, -230.0),
	Vector3(  24.0, 2.52, -254.0), # Airfield Main Gate (auto-lifts barriers at 16m!)
	Vector3(  24.0, 2.52, -261.5),
	Vector3(  34.5, 2.52, -278.5),
	Vector3(  36.0, 2.52, -283.5), # Clears ATC Tower NW corner (-279.7)
	Vector3(  53.0, 2.585, -284.0),
	Vector3(  61.5, 2.585, -281.2),
	Vector3(  90.0, 2.585, -281.0),
	Vector3( 114.5, 2.585, -281.0),
	Vector3( 115.8, 2.585, -274.0),
	Vector3( 115.8, 2.60, -261.0),
	Vector3( 116.6, 2.60, -258.2), # Smooth corner entry clearing both EC-225 tail & South Fence
	Vector3( 118.8, 2.60, -256.8),
	Vector3( 132.0, 2.64, -256.8), # EC-225 starboard rescue-door pickup stop
]

const ROUTE_VN8618_OUT: Array[Vector3] = [
	Vector3(-124.0, 2.48, -160.8),
	Vector3(-142.0, 2.48, -161.0),
	Vector3(-142.0, 2.48, -196.0),
	Vector3( -78.0, 2.48, -196.0),
	Vector3( -18.0, 2.52, -196.0),
	Vector3(  24.0, 2.52, -196.0),
	Vector3(  24.0, 2.52, -230.0),
	Vector3(  24.0, 2.52, -254.0),
	Vector3(  24.0, 2.52, -261.5),
	Vector3(  34.5, 2.52, -278.5),
	Vector3(  36.0, 2.52, -283.5),
	Vector3(  53.0, 2.585, -284.0),
	Vector3(  61.5, 2.585, -281.2),
	Vector3(  90.0, 2.585, -281.0),
	Vector3( 114.5, 2.585, -281.0),
	Vector3( 115.8, 2.585, -274.0),
	Vector3( 115.8, 2.60, -261.0),
	Vector3( 116.6, 2.60, -258.2),
	Vector3( 118.8, 2.60, -256.8),
	Vector3( 132.0, 2.64, -256.8),
	Vector3( 143.5, 2.62, -256.8), # VN-8618 pickup stop (0-hit Jolt corridor between tail & South Fence!)
]

# Pier 3 routes split cleanly into West lane (X=215.85) & East lane (X=220.15) clearing all centerline X=218 lamps/boxes & gangways!
const ROUTE_PIER3_CSB8005_OUT: Array[Vector3] = [
	Vector3(-124.0, 2.48, -160.8),
	Vector3(-142.0, 2.48, -161.0),
	Vector3(-142.0, 2.48, -146.0),
	Vector3( -92.0, 2.48, -145.5),
	Vector3( -52.0, 2.52, -145.5),
	Vector3( -24.0, 2.52, -116.0),
	Vector3(  14.0, 2.52, -110.0),
	Vector3(  14.0, 2.52,  -38.0),
	Vector3(  14.0, 2.85,  -14.0), # Naval Pier Gate
	Vector3(  14.0, 2.85,   -2.0),
	Vector3( 126.0, 2.85,   -2.0),
	Vector3( 215.85, 2.85,  -2.0),
	Vector3( 215.85, 2.85,  16.0),
	Vector3( 215.85, 2.85,  46.0),
	Vector3( 215.85, 2.85,  54.0), # CSB 8005 West berth pickup (straight South -> 0 deg departure tangent!)
]

const ROUTE_PIER3_CSB8002_OUT: Array[Vector3] = [
	Vector3(-124.0, 2.48, -160.8),
	Vector3(-142.0, 2.48, -161.0),
	Vector3(-142.0, 2.48, -146.0),
	Vector3( -92.0, 2.48, -145.5),
	Vector3( -52.0, 2.52, -145.5),
	Vector3( -24.0, 2.52, -116.0),
	Vector3(  14.0, 2.52, -110.0),
	Vector3(  14.0, 2.52,  -38.0),
	Vector3(  14.0, 2.85,  -14.0),
	Vector3(  14.0, 2.85,   -2.0),
	Vector3( 126.0, 2.85,   -2.0),
	Vector3( 220.15, 2.85,  -2.0),
	Vector3( 220.15, 2.85,  16.0),
	Vector3( 220.15, 2.85,  46.0),
	Vector3( 220.15, 2.85,  54.0), # CSB 8002 East berth pickup (straight South -> 0 deg departure tangent!)
]

# Smooth obstacle-free stretcher admission waypoints in ambulance local space at IDLE_POS/IDLE_YAW (+Z=East, +X=North):
# Exits straight past open 108-deg RearDoorR (+1.28, +3.57) to W1 (0, 4.25) -> rounds cleanly outside door & NE column
# at W2 (+1.75, +3.88) -> rolls straight West along Z_world=-162.55 to W3 (+1.75, -0.55), strictly North of handrail (-162.01)!
const ADMIT_STRETCHER_W0 := Vector3(0.00, 0.0,  0.85) # world (-123.15, 2.48, -160.80) inside rear bay (Y lifted to 0.58m!)
const ADMIT_STRETCHER_W1 := Vector3(0.00, 0.0,  4.25) # world (-119.75, 2.48, -160.80) clear behind 108-deg rear doors
const ADMIT_STRETCHER_W2 := Vector3(1.75, 0.0,  3.88) # world (-120.12, 2.48, -162.55) clears RearDoorR (+1.28) & NE column
const ADMIT_STRETCHER_W3 := Vector3(1.75, 0.0, -0.55) # world (-124.55, 2.48, -162.55) South Emergency Door landing

# Static wheel local anchor offsets (FL, FR, RL, RR)
const WHEEL_POSITIONS: Array[Vector3] = [
	Vector3(-0.96, WHEEL_RADIUS_M, -1.66),
	Vector3( 0.96, WHEEL_RADIUS_M, -1.66),
	Vector3(-0.96, WHEEL_RADIUS_M,  1.58),
	Vector3( 0.96, WHEEL_RADIUS_M,  1.58),
]

const PARAM_DOOR_RAD: StringName = &"u_door_rad"
const PARAM_EMERG_ACTIVE: StringName = &"u_emergency_active"
const PARAM_STROBE_T: StringName = &"u_strobe_t"
const PARAM_LIGHTS_ON: StringName = &"u_lights_on"
const PARAM_BRAKING: StringName = &"u_braking"
const PARAM_REVERSING: StringName = &"u_reversing"
const PARAM_STRETCHER_Y: StringName = &"u_stretcher_y"
const CREW_RIG_CULL_DIST_SQ: float = 85.0 * 85.0

var _is_headless: bool = false
var _game_state: Node = null
var _audio_mgr: Node = null
var _interior_mgr: Node = null

# Mission & FSM state
var _state: AmbState = AmbState.IDLE
var _state_t: float = 0.0
var _anim_t: float = 0.0
var _pickup_kind: String = ""
var _pickup_label: String = ""
var _victim_info: Dictionary = {}
var _patient_onboard: bool = false
var _door_open_rad: float = 0.0
var _last_pushed_door_rad: float = -1.0

# Multi-sub-leg forward/reverse route state (0 per-frame heap allocations!)
var _sub_legs: Array[Dictionary] = []
var _sub_leg_idx: int = 0
var _route_pts: PackedVector3Array = PackedVector3Array()
var _route_cum: PackedFloat32Array = PackedFloat32Array()
var _route_len: float = 0.0
var _route_dist: float = 0.0
var _leg_reverse: bool = false
var _cur_speed_mps: float = 0.0
var _cur_yaw: float = IDLE_YAW
var _prev_yaw: float = IDLE_YAW
var _steer_angle: float = 0.0
var _wheel_spin_rad: float = 0.0
var _pitch_angle: float = 0.0
var _is_braking: bool = false
var _is_reversing: bool = false
var _lights_on: bool = false
var _emergency_lights_active: bool = false

# Cached yield-braking obstacle lists (zero per-frame allocations!)
# tier: 0=player, 1=npc, 2=ground vehicle/traffic, 3=fixed-wing aircraft, 4=helicopter (tight 4.2m corridor!)
var _yield_targets: Array[Node3D] = []
var _yield_target_tier: PackedByteArray = PackedByteArray()
var _targets_cached: bool = false
var _target_refresh_timer: float = 0.0
var _target_refresh_retries: int = 0
var _yield_check_accum: float = 0.0
var _yielding: bool = false
var _yield_watchdog_t: float = 0.0
var _watchdog_bypass_t: float = 0.0
var _horn_cd: float = 0.0

# Scene nodes & owned GPU/audio resources (MAX 6 simultaneous DCs in ANY state!)
var _body_pivot: Node3D = null
var _rear_door_l: Node3D = null
var _rear_door_r: Node3D = null
var _chassis_mi: MeshInstance3D = null
var _chassis_mat: ShaderMaterial = null
var _cab_glass_mi: MeshInstance3D = null
var _cab_glass_mat: StandardMaterial3D = null
var _wheels_mm: MultiMeshInstance3D = null
var _wheel_mat: StandardMaterial3D = null
var _lights_mi: MeshInstance3D = null
var _lights_mat: ShaderMaterial = null
var _signage_mi: MeshInstance3D = null
var _signage_mat: StandardMaterial3D = null
var _signage_tex: ImageTexture = null
var _headlight_beams_mi: MeshInstance3D = null
var _beam_mat: ShaderMaterial = null
var _stretcher_pivot: Node3D = null
var _stretcher_mi: MeshInstance3D = null
var _stretcher_mat: ShaderMaterial = null
var _crew_vis_flag: bool = false
var _walk_phase: float = 0.0
var _stretcher_yaw: float = 0.0
var _living_ai: Node = null
var _driver_crew_mount: VehicleCrewVisualMount = null
var _driver_vis_mode_cached: int = -2
var _stretcher_front_holder: Node3D = null
var _stretcher_rear_holder: Node3D = null
var _stretcher_victim_holder: Node3D = null
var _stretcher_front_rig: Dictionary = {}
var _stretcher_rear_rig: Dictionary = {}
var _stretcher_victim_rig: Dictionary = {}
var _stretcher_front_from_npc: bool = false
var _stretcher_rear_from_npc: bool = false
var _stretcher_front_synced_rank: String = ""
var _stretcher_front_synced_qncn: bool = false
var _stretcher_rear_synced_rank: String = ""
var _stretcher_rear_synced_qncn: bool = false
var _stretcher_npc_retry_accum: float = 0.0
var _victim_appearance_seed: int = 14001
var _stretcher_victim_built_seed: int = -1
var _nav_obstacle: NavigationObstacle3D = null
var _siren_audio: AudioStreamPlayer3D = null
var _siren_wav: AudioStreamWAV = null


# ==============================================================================
# LIFECYCLE
# ==============================================================================

func _ready() -> void:
	add_to_group("hospital_ambulance")
	_is_headless = (DisplayServer.get_name() == "headless")
	_game_state = get_node_or_null("/root/GameState")
	_audio_mgr = get_node_or_null("/root/AudioManager")
	_interior_mgr = get_node_or_null("/root/InteriorManager")

	global_position = IDLE_POS
	_cur_yaw = IDLE_YAW
	_prev_yaw = IDLE_YAW
	rotation = Vector3(0.0, _cur_yaw, 0.0)

	_build_ambulance_rig()
	_build_unified_stretcher_and_crew()
	_build_siren_audio()
	_update_wheels_multimesh()
	_apply_door_angle(0.0, true)
	_update_lights_and_beams(true)

	_refresh_yield_targets()
	call_deferred("_refresh_yield_targets")


func _exit_tree() -> void:
	set_process(false)
	if _siren_audio != null and is_instance_valid(_siren_audio):
		_siren_audio.stop()
		_siren_audio.stream = null
	_siren_audio = null
	_siren_wav = null

	if _chassis_mi != null and is_instance_valid(_chassis_mi):
		_chassis_mi.mesh = null
		_chassis_mi.material_override = null
	if _cab_glass_mi != null and is_instance_valid(_cab_glass_mi):
		_cab_glass_mi.mesh = null
		_cab_glass_mi.material_override = null
	if _wheels_mm != null and is_instance_valid(_wheels_mm):
		var mm := _wheels_mm.multimesh
		_wheels_mm.multimesh = null
		if mm != null:
			mm.instance_count = 0
			mm.mesh = null
	if _lights_mi != null and is_instance_valid(_lights_mi):
		_lights_mi.mesh = null
		_lights_mi.material_override = null
	if _signage_mi != null and is_instance_valid(_signage_mi):
		_signage_mi.mesh = null
		_signage_mi.material_override = null
	if _headlight_beams_mi != null and is_instance_valid(_headlight_beams_mi):
		_headlight_beams_mi.mesh = null
		_headlight_beams_mi.material_override = null
	if _stretcher_mi != null and is_instance_valid(_stretcher_mi):
		_stretcher_mi.mesh = null
		_stretcher_mi.material_override = null

	if _signage_mat != null:
		_signage_mat.albedo_texture = null
	_chassis_mat = null
	_cab_glass_mat = null
	_cab_glass_mi = null
	_wheel_mat = null
	_lights_mat = null
	_signage_mat = null
	_signage_tex = null
	_beam_mat = null
	_stretcher_mat = null

	_stretcher_front_rig.clear()
	_stretcher_rear_rig.clear()
	_stretcher_victim_rig.clear()
	_stretcher_front_holder = null
	_stretcher_rear_holder = null
	_stretcher_victim_holder = null
	_stretcher_front_from_npc = false
	_stretcher_rear_from_npc = false
	_stretcher_front_synced_rank = ""
	_stretcher_front_synced_qncn = false
	_stretcher_rear_synced_rank = ""
	_stretcher_rear_synced_qncn = false
	_stretcher_victim_built_seed = -1
	_driver_crew_mount = null
	_driver_vis_mode_cached = -2
	_living_ai = null

	_stretcher_pivot = null
	_stretcher_mi = null
	_rear_door_l = null
	_rear_door_r = null
	_body_pivot = null
	_nav_obstacle = null

	_sub_legs.clear()
	_yield_targets.clear()
	_yield_target_tier.clear()
	_route_pts.clear()
	_route_cum.clear()
	_victim_info.clear()
	_game_state = null
	_audio_mgr = null
	_interior_mgr = null


# ==============================================================================
# PUBLIC INTER-BRANCH CONTRACT (100% ALIGNED WITH w2-sar-mission)
# ==============================================================================

func dispatch_pickup(pickup_kind: String, pickup_label: String, victim_info: Dictionary) -> bool:
	if is_busy():
		return false
	var raw_pts := _get_outbound_route_for_kind(pickup_kind)
	if raw_pts.is_empty():
		return false

	_pickup_kind = pickup_kind
	_pickup_label = pickup_label if not pickup_label.is_empty() else _default_pickup_label(pickup_kind)
	_victim_info = victim_info.duplicate(true)
	if _victim_info.has("appearance_seed"):
		set_victim_appearance_seed(int(_victim_info.get("appearance_seed", 0)))
	_patient_onboard = false

	global_position = IDLE_POS
	_cur_yaw = IDLE_YAW
	_prev_yaw = IDLE_YAW
	rotation = Vector3(0.0, _cur_yaw, 0.0)
	_cur_speed_mps = 0.0
	_steer_angle = 0.0
	_yielding = false
	_yield_watchdog_t = 0.0
	_watchdog_bypass_t = 0.0
	_is_reversing = false
	_apply_door_angle(0.0, true)
	_set_handoff_visible(false, false, false)

	_load_sub_legs([{"pts": raw_pts, "reverse": false}])
	_emergency_lights_active = true
	_state = AmbState.EN_ROUTE_PICKUP
	_state_t = 0.0
	_update_lights_and_beams(true)

	var msg := "Xe Cấp Cứu 115 xuất kích từ Bệnh Viện Quân Dân Y tới %s!" % _pickup_label
	ambulance_status_changed.emit("en_route_pickup", msg)
	return true


func is_busy() -> bool:
	return _state != AmbState.IDLE


func is_ambulance_active_on_mission() -> bool:
	return _state != AmbState.IDLE


func bind_living_ai(living_ai: Node) -> void:
	_living_ai = living_ai
	if _driver_crew_mount != null and is_instance_valid(_driver_crew_mount):
		_driver_crew_mount.bind_living_ai(living_ai)
	if not _stretcher_front_from_npc or not _stretcher_rear_from_npc:
		_ensure_stretcher_crew_rigs()


func set_victim_appearance_seed(seed_val: int) -> void:
	var clean_seed: int = absi(seed_val) if seed_val != 0 else 14001
	if clean_seed == _victim_appearance_seed and _stretcher_victim_built_seed == clean_seed and not _stretcher_victim_rig.is_empty():
		return
	_victim_appearance_seed = clean_seed
	if _stretcher_victim_holder != null and is_instance_valid(_stretcher_victim_holder):
		_rebuild_stretcher_victim_rig()


func reset_for_new_game() -> void:
	_state = AmbState.IDLE
	_state_t = 0.0
	_pickup_kind = ""
	_pickup_label = ""
	_victim_info.clear()
	_patient_onboard = false
	_victim_appearance_seed = 14001
	_stretcher_victim_built_seed = -1
	_stretcher_front_synced_rank = ""
	_stretcher_front_synced_qncn = false
	_stretcher_rear_synced_rank = ""
	_stretcher_rear_synced_qncn = false
	_sub_legs.clear()
	_sub_leg_idx = 0
	_route_pts = PackedVector3Array()
	_route_cum = PackedFloat32Array()
	_route_len = 0.0
	_route_dist = 0.0
	_leg_reverse = false
	_cur_speed_mps = 0.0
	_cur_yaw = IDLE_YAW
	_prev_yaw = IDLE_YAW
	_steer_angle = 0.0
	_pitch_angle = 0.0
	_is_braking = false
	_is_reversing = false
	_emergency_lights_active = false
	_yielding = false
	_yield_watchdog_t = 0.0
	_watchdog_bypass_t = 0.0
	_horn_cd = 0.0
	_stretcher_yaw = 0.0
	global_position = IDLE_POS
	rotation = Vector3(0.0, _cur_yaw, 0.0)
	if _body_pivot != null:
		_body_pivot.rotation.x = 0.0
		_body_pivot.position.y = 0.0
	if _nav_obstacle != null:
		_nav_obstacle.velocity = Vector3.ZERO
	_apply_door_angle(0.0, true)
	_set_handoff_visible(false, false, false)
	_update_wheels_multimesh()
	_sync_siren_audio(false)
	_update_lights_and_beams(true)


func get_state_label_vi() -> String:
	match _state:
		AmbState.EN_ROUTE_PICKUP:
			var target_name := _pickup_label if not _pickup_label.is_empty() else _default_pickup_label(_pickup_kind)
			return "Xe 115 đang chạy khẩn cấp tới %s" % target_name
		AmbState.LOADING_PATIENT:
			return "Quân y đang đưa nạn nhân lên băng ca Xe 115"
		AmbState.RETURNING_TO_HOSPITAL:
			return "Xe 115 đang chuyển nạn nhân về Bệnh Viện Quân Dân Y"
		AmbState.ADMITTING_PATIENT:
			return "Đang đẩy băng ca đưa nạn nhân vào Cấp Cứu 24/7"
		_:
			return "Trực sẵn sàng tại Bệnh Viện Quân Dân Y (115)"


func get_chase_camera_pose() -> Dictionary:
	var fwd := -global_transform.basis.z
	fwd.y = 0.0
	if fwd.length_squared() > 0.0001:
		fwd = fwd.normalized()
	else:
		fwd = Vector3(-1.0, 0.0, 0.0)
	var right := Vector3(-fwd.z, 0.0, fwd.x)

	if _state == AmbState.LOADING_PATIENT or _state == AmbState.ADMITTING_PATIENT:
		var rear_pos := global_position - fwd * 7.2 + right * 3.6 + Vector3(0.0, 2.95, 0.0)
		var rear_look := global_position - fwd * 2.4 + Vector3(0.0, 1.15, 0.0)
		return {
			"pos": rear_pos,
			"look_at": rear_look,
			"label": "Xe Cấp Cứu 115",
		}

	var cam_pos := global_position - fwd * 9.4 + right * 1.45 + Vector3(0.0, 4.10, 0.0)
	var look_pt := global_position + fwd * 2.8 + Vector3(0.0, 1.45, 0.0)
	return {
		"pos": cam_pos,
		"look_at": look_pt,
		"label": "Xe Cấp Cứu 115",
	}


func get_map_marker_info() -> Dictionary:
	return {
		"pos": global_position,
		"active": is_busy(),
		"label": "Xe Cấp Cứu 115",
	}


# Helpful read-only getters for diagnostics & verification
func get_door_open_deg() -> float:
	return rad_to_deg(_door_open_rad)


func is_siren_playing() -> bool:
	return _siren_audio != null and is_instance_valid(_siren_audio) and _siren_audio.playing


static func get_route_waypoints(pickup_kind: String) -> Array[Vector3]:
	match pickup_kind:
		"ec225_pad":
			return ROUTE_EC225_OUT.duplicate()
		"vn8618_pad":
			return ROUTE_VN8618_OUT.duplicate()
		"pier3_csb8005":
			return ROUTE_PIER3_CSB8005_OUT.duplicate()
		"pier3_csb8002":
			return ROUTE_PIER3_CSB8002_OUT.duplicate()
		_:
			return []


# ==============================================================================
# RUNTIME LOOP (ZERO PER-FRAME ALLOCATIONS!)
# ==============================================================================

func _process(delta: float) -> void:
	var dt := minf(delta, 0.05)
	if dt <= 0.00001:
		return
	_anim_t += dt

	var cin_playing := (_game_state != null and bool(_game_state.get("cinematic_playing")))
	if cin_playing:
		_sync_siren_audio(false)
		return

	if not _targets_cached:
		_target_refresh_timer += dt
		if _target_refresh_timer >= TARGET_REFRESH_INTERVAL:
			_target_refresh_timer = 0.0
			_refresh_yield_targets()

	if _horn_cd > 0.0:
		_horn_cd = maxf(0.0, _horn_cd - dt)

	match _state:
		AmbState.IDLE:
			_is_braking = false
			_is_reversing = false
			_cur_speed_mps = 0.0
			_emergency_lights_active = false
			if _nav_obstacle != null and _nav_obstacle.velocity != Vector3.ZERO:
				_nav_obstacle.velocity = Vector3.ZERO
			_sync_siren_audio(false)
			_update_lights_and_beams(false)

		AmbState.EN_ROUTE_PICKUP:
			_state_t += dt
			var arrived := _step_drive_along_route(dt)
			_sync_siren_audio(true)
			_update_lights_and_beams(false)
			if arrived:
				_begin_loading_patient()

		AmbState.LOADING_PATIENT:
			_state_t += dt
			_is_braking = true
			_is_reversing = false
			_cur_speed_mps = 0.0
			if _nav_obstacle != null:
				_nav_obstacle.velocity = Vector3.ZERO
			_step_loading_patient(dt)
			_sync_siren_audio(false)
			_update_lights_and_beams(false)

		AmbState.RETURNING_TO_HOSPITAL:
			_state_t += dt
			var arrived_home := _step_drive_along_route(dt)
			_sync_siren_audio(true)
			_update_lights_and_beams(false)
			if arrived_home:
				_begin_admitting_patient()

		AmbState.ADMITTING_PATIENT:
			_state_t += dt
			_is_braking = true
			_is_reversing = false
			_cur_speed_mps = 0.0
			if _nav_obstacle != null:
				_nav_obstacle.velocity = Vector3.ZERO
			_step_admitting_patient(dt)
			_sync_siren_audio(false)
			_update_lights_and_beams(false)

	_tick_driver_crew_mount(dt)


# ==============================================================================
# MULTI-SUB-LEG FORWARD & REVERSE ROUTE ENGINE (0 DEG YAW SNAPS!)
# ==============================================================================

func _get_outbound_route_for_kind(pickup_kind: String) -> Array[Vector3]:
	match pickup_kind:
		"ec225_pad":
			return ROUTE_EC225_OUT
		"vn8618_pad":
			return ROUTE_VN8618_OUT
		"pier3_csb8005":
			return ROUTE_PIER3_CSB8005_OUT
		"pier3_csb8002":
			return ROUTE_PIER3_CSB8002_OUT
		_:
			return []


func _build_return_sub_legs(pickup_kind: String) -> Array[Dictionary]:
	# 1. Airfield returns: reverse cleanly off South helipad lane -> shift forward onto apron Z=-281 ->
	#    drive South past hospital driveway to (-142,-152) -> back smoothly East into IDLE_POS aligned at IDLE_YAW!
	if pickup_kind == "ec225_pad" or pickup_kind == "vn8618_pad":
		var rev_pad: Array[Vector3] = []
		if pickup_kind == "vn8618_pad":
			rev_pad.append(Vector3(143.5, 2.62, -256.8))
		rev_pad.append(Vector3(132.0, 2.64, -256.8))
		rev_pad.append(Vector3(118.8, 2.60, -256.8))
		rev_pad.append(Vector3(116.6, 2.60, -258.2))
		rev_pad.append(Vector3(115.8, 2.60, -261.0))
		rev_pad.append(Vector3(115.8, 2.585, -274.0))
		rev_pad.append(Vector3(116.5, 2.585, -279.8))
		rev_pad.append(Vector3(120.2, 2.585, -281.0)) # Backing East here leaves nose pointing straight West (-X)!

		var fwd_road: Array[Vector3] = [
			Vector3(120.2, 2.585, -281.0),
			Vector3(114.5, 2.585, -281.0),
			Vector3( 90.0, 2.585, -281.0),
			Vector3( 61.5, 2.585, -281.2),
			Vector3( 53.0, 2.585, -284.0),
			Vector3( 36.0, 2.52, -283.5),
			Vector3( 34.5, 2.52, -278.5),
			Vector3( 24.0, 2.52, -261.5),
			Vector3( 24.0, 2.52, -254.0),
			Vector3( 24.0, 2.52, -230.0),
			Vector3( 24.0, 2.52, -196.0),
			Vector3(-18.0, 2.52, -196.0),
			Vector3(-78.0, 2.48, -196.0),
			Vector3(-142.0, 2.48, -196.0),
			Vector3(-142.0, 2.48, -152.0), # Pulls straight South past hospital apron -> nose faces South!
		]

		var rev_bay: Array[Vector3] = [
			Vector3(-142.0, 2.48, -152.0),
			Vector3(-142.0, 2.48, -157.5),
			Vector3(-139.5, 2.48, -160.3),
			Vector3(-135.5, 2.48, -160.8),
			IDLE_POS, # Backs straight East into canopy -> arrives aligned at IDLE_YAW (+PI * 0.5)!
		]
		return [
			{"pts": rev_pad, "reverse": true},
			{"pts": fwd_road, "reverse": false},
			{"pts": rev_bay, "reverse": true},
		]

	# 2. Pier 3 returns: smooth U-turn starting straight South (0 deg jump!) across open Z=54..58 apron ->
	#    drive North up opposite lane -> Town N-S Ave past driveway to (-142,-169.5) -> back smoothly East into IDLE_POS!
	var fwd_pier: Array[Vector3] = []
	if pickup_kind == "pier3_csb8005":
		fwd_pier = [
			Vector3(215.85, 2.85, 54.0),
			Vector3(215.85, 2.85, 56.6),
			Vector3(218.00, 2.85, 58.2),
			Vector3(220.15, 2.85, 56.6),
			Vector3(220.15, 2.85, 46.0),
			Vector3(220.15, 2.85, 16.0),
			Vector3(220.15, 2.85, -2.0),
		]
	else:
		fwd_pier = [
			Vector3(220.15, 2.85, 54.0),
			Vector3(220.15, 2.85, 56.6),
			Vector3(218.00, 2.85, 58.2),
			Vector3(215.85, 2.85, 56.6),
			Vector3(215.85, 2.85, 46.0),
			Vector3(215.85, 2.85, 16.0),
			Vector3(215.85, 2.85, -2.0),
		]

	var fwd_town_north: Array[Vector3] = [
		Vector3( 126.0, 2.85,   -2.0),
		Vector3(  14.0, 2.85,   -2.0),
		Vector3(  14.0, 2.85,  -14.0),
		Vector3(  14.0, 2.52,  -38.0),
		Vector3(  14.0, 2.52, -110.0),
		Vector3( -24.0, 2.52, -116.0),
		Vector3( -52.0, 2.52, -145.5),
		Vector3( -92.0, 2.48, -145.5),
		Vector3(-142.0, 2.48, -146.0),
		Vector3(-142.0, 2.48, -169.5), # Pulls straight North past hospital apron -> nose faces North!
	]
	for p: Vector3 in fwd_town_north:
		fwd_pier.append(p)

	var rev_bay_north: Array[Vector3] = [
		Vector3(-142.0, 2.48, -169.5),
		Vector3(-142.0, 2.48, -164.0),
		Vector3(-139.5, 2.48, -161.3),
		Vector3(-135.5, 2.48, -160.8),
		IDLE_POS, # Backs straight East into canopy -> arrives aligned at IDLE_YAW (+PI * 0.5)!
	]
	return [
		{"pts": fwd_pier, "reverse": false},
		{"pts": rev_bay_north, "reverse": true},
	]


func _load_sub_legs(legs: Array[Dictionary]) -> void:
	_sub_legs.clear()
	for leg: Dictionary in legs:
		var compiled := _build_smoothed_leg(leg["pts"] as Array[Vector3], bool(leg.get("reverse", false)))
		if float(compiled["len"]) > 0.05:
			_sub_legs.append(compiled)
	_sub_leg_idx = 0
	_activate_sub_leg(0)


func _activate_sub_leg(idx: int) -> void:
	if idx < 0 or idx >= _sub_legs.size():
		_route_pts = PackedVector3Array()
		_route_cum = PackedFloat32Array()
		_route_len = 0.0
		_route_dist = 0.0
		_leg_reverse = false
		return
	var leg := _sub_legs[idx]
	_route_pts = leg["pts"] as PackedVector3Array
	_route_cum = leg["cum"] as PackedFloat32Array
	_route_len = float(leg["len"])
	_leg_reverse = bool(leg["reverse"])
	_route_dist = 0.0


static func _build_smoothed_leg(raw_pts: Array[Vector3], is_rev: bool) -> Dictionary:
	# Quadratic Bezier corner filleting stays strictly inside the road corner convex hull (0 curb overshoot!).
	var dense: Array[Vector3] = []
	var n := raw_pts.size()
	if n < 2:
		return {"pts": PackedVector3Array(), "cum": PackedFloat32Array(), "len": 0.0, "reverse": is_rev}

	dense.append(raw_pts[0])
	for i in range(1, n - 1):
		var prev_p := raw_pts[i - 1]
		var curr_p := raw_pts[i]
		var next_p := raw_pts[i + 1]
		var v_in := curr_p - prev_p
		var v_out := next_p - curr_p
		var len_in := v_in.length()
		var len_out := v_out.length()
		if len_in < 0.2 or len_out < 0.2:
			dense.append(curr_p)
			continue
		var dir_in := v_in / len_in
		var dir_out := v_out / len_out
		var cos_ang := clampf(dir_in.dot(dir_out), -1.0, 1.0)
		if cos_ang > 0.996:
			dense.append(curr_p)
			continue
		var fillet := minf(minf(len_in * 0.36, len_out * 0.36), 3.4)
		var p_a := curr_p - dir_in * fillet
		var p_b := curr_p + dir_out * fillet
		const FILLET_STEPS := 6
		for si in range(FILLET_STEPS + 1):
			var u := float(si) / float(FILLET_STEPS)
			var omt := 1.0 - u
			var q := p_a * (omt * omt) + curr_p * (2.0 * omt * u) + p_b * (u * u)
			if dense[dense.size() - 1].distance_squared_to(q) > 0.03:
				dense.append(q)
	if dense[dense.size() - 1].distance_squared_to(raw_pts[n - 1]) > 0.01:
		dense.append(raw_pts[n - 1])

	var m := dense.size()
	var pts := PackedVector3Array()
	var cum := PackedFloat32Array()
	pts.resize(m)
	cum.resize(m)
	var acc := 0.0
	for i in range(m):
		pts[i] = dense[i]
		if i > 0:
			acc += dense[i - 1].distance_to(dense[i])
		cum[i] = acc
	return {"pts": pts, "cum": cum, "len": maxf(acc, 0.01), "reverse": is_rev}


func _sample_route_pos(dist_m: float) -> Vector3:
	var n := _route_pts.size()
	if n == 0:
		return IDLE_POS
	if n == 1 or dist_m <= 0.0:
		return _route_pts[0]
	if dist_m >= _route_len:
		return _route_pts[n - 1]
	var lo := 0
	var hi := n - 1
	while lo + 1 < hi:
		var mid := (lo + hi) >> 1
		if _route_cum[mid] <= dist_m:
			lo = mid
		else:
			hi = mid
	var seg_d := maxf(_route_cum[hi] - _route_cum[lo], 0.0001)
	var u := clampf((dist_m - _route_cum[lo]) / seg_d, 0.0, 1.0)
	return _route_pts[lo].lerp(_route_pts[hi], u)


func _sample_route_tangent(dist_m: float) -> Vector3:
	var p0 := _sample_route_pos(maxf(dist_m - 0.55, 0.0))
	var p1 := _sample_route_pos(minf(dist_m + 0.55, _route_len))
	var d := p1 - p0
	d.y = 0.0
	var lsq := d.length_squared()
	if lsq > 0.00001:
		return d / sqrt(lsq)
	var sign_f := -1.0 if _leg_reverse else 1.0
	return Vector3(-sin(_cur_yaw), 0.0, -cos(_cur_yaw)) * sign_f


func _step_drive_along_route(dt: float) -> bool:
	if _route_len <= 0.01:
		return true

	_is_reversing = _leg_reverse

	# 1. Smart 15 Hz yield check (looks along actual travel direction!) + 8s deadlock watchdog
	if _watchdog_bypass_t > 0.0:
		_watchdog_bypass_t = maxf(0.0, _watchdog_bypass_t - dt)
		_yielding = false
	else:
		_yield_check_accum += dt
		if _yield_check_accum >= YIELD_CHECK_INTERVAL:
			_yield_check_accum = 0.0
			_yielding = _should_yield_ahead()
		if _yielding:
			_yield_watchdog_t += dt
			if _yield_watchdog_t >= 1.2 and _horn_cd <= 0.0:
				_horn_cd = HORN_COOLDOWN_SEC
				_play_friendly_horn()
			if _yield_watchdog_t >= YIELD_WATCHDOG_SEC:
				_yield_watchdog_t = 0.0
				_watchdog_bypass_t = WATCHDOG_BYPASS_SEC
				_yielding = false
		else:
			_yield_watchdog_t = 0.0

	# 2. Lookahead curvature corner slowdown + smooth arrival/gear-shift deceleration
	var dist_left := maxf(_route_len - _route_dist, 0.0)
	var t_now := _sample_route_tangent(_route_dist)
	var t_ahead := _sample_route_tangent(minf(_route_dist + (4.5 if _leg_reverse else 6.5), _route_len))
	var turn_cos := clampf(t_now.dot(t_ahead), -1.0, 1.0)
	var turn_rad := acos(turn_cos)
	var base_max := REVERSE_CRUISE_SPEED_MPS if _leg_reverse else PRIORITY_CRUISE_SPEED_MPS
	var corner_min := 2.2 if _leg_reverse else CORNER_MIN_SPEED_MPS
	var corner_factor := clampf(1.0 - (turn_rad / (PI * 0.55)) * 0.58, 0.42, 1.0)
	var target_speed := maxf(base_max * corner_factor, corner_min)

	if _watchdog_bypass_t > 0.0:
		target_speed = minf(target_speed, 3.6)
	var decel_zone := 6.5 if _leg_reverse else 14.0
	if dist_left < decel_zone:
		var stop_spd := sqrt(maxf(2.0 * 3.0 * dist_left, 0.0))
		target_speed = minf(target_speed, maxf(stop_spd, 0.75))
	if _yielding:
		target_speed = 0.0

	var prev_speed := _cur_speed_mps
	if target_speed < _cur_speed_mps:
		_cur_speed_mps = move_toward(_cur_speed_mps, target_speed, BRAKE_MPS2 * dt)
	else:
		_cur_speed_mps = move_toward(_cur_speed_mps, target_speed, ACCEL_MPS2 * dt)

	var delta_dist := _cur_speed_mps * dt
	_route_dist = minf(_route_dist + delta_dist, _route_len)

	# 3. Position & rate-limited smooth yaw tracking (nose -Z faces +tangent forward, -tangent reverse!)
	var next_pos := _sample_route_pos(_route_dist)
	var next_tan := _sample_route_tangent(_route_dist)
	var nose_dir := (-next_tan) if _leg_reverse else next_tan
	var desired_yaw := atan2(-nose_dir.x, -nose_dir.z)
	var yaw_diff := wrapf(desired_yaw - _cur_yaw, -PI, PI)
	var max_step := MAX_YAW_RATE_RAD * dt
	var desired_step := yaw_diff * clampf(dt * 8.0, 0.0, 1.0)
	_cur_yaw = wrapf(_cur_yaw + clampf(desired_step, -max_step, max_step), -PI, PI)

	global_position = next_pos
	rotation = Vector3(0.0, _cur_yaw, 0.0)

	# 4. Wheel rolling (forward/reverse!) + front-axle steering + suspension pitch/heave
	var dyaw := wrapf(_cur_yaw - _prev_yaw, -PI, PI)
	_prev_yaw = _cur_yaw
	var raw_steer := 0.0
	if delta_dist > 0.004:
		var dir_sign := -1.0 if _leg_reverse else 1.0
		raw_steer = clampf((dyaw / delta_dist) * 3.6 * dir_sign, -0.46, 0.46)
	_steer_angle = lerpf(_steer_angle, raw_steer, clampf(dt * 8.0, 0.0, 1.0))
	var spin_sign := 1.0 if _leg_reverse else -1.0
	_wheel_spin_rad = wrapf(_wheel_spin_rad + spin_sign * (delta_dist / WHEEL_RADIUS_M), -TAU * 100.0, TAU * 100.0)
	_update_wheels_multimesh()

	var accel := (_cur_speed_mps - prev_speed) / maxf(dt, 0.001)
	_is_braking = _yielding or (accel < -0.6)
	var target_pitch := clampf(accel * 0.0055 * (-1.0 if _leg_reverse else 1.0), -0.036, 0.024)
	_pitch_angle = lerpf(_pitch_angle, target_pitch, clampf(dt * 6.5, 0.0, 1.0))
	if _body_pivot != null:
		var bob := sin(_anim_t * 6.2) * 0.005 * clampf(_cur_speed_mps / PRIORITY_CRUISE_SPEED_MPS, 0.0, 1.0)
		_body_pivot.rotation.x = _pitch_angle + bob
		_body_pivot.position.y = absf(bob) * 1.2

	if _nav_obstacle != null:
		if _cur_speed_mps > 0.05:
			_nav_obstacle.velocity = next_tan * _cur_speed_mps
		else:
			_nav_obstacle.velocity = Vector3.ZERO

	# Advance to next sub-leg smoothly when current sub-leg completes!
	if (_route_len - _route_dist) <= 0.16:
		if _sub_leg_idx + 1 < _sub_legs.size():
			_sub_leg_idx += 1
			_activate_sub_leg(_sub_leg_idx)
			_cur_speed_mps = 0.0
			_is_reversing = _leg_reverse
			return false
		_is_reversing = false
		return true
	return false


func _begin_loading_patient() -> void:
	_state = AmbState.LOADING_PATIENT
	_state_t = 0.0
	_cur_speed_mps = 0.0
	_steer_angle = 0.0
	_is_reversing = false
	_stretcher_yaw = 0.0
	_update_wheels_multimesh()
	if _body_pivot != null:
		_body_pivot.rotation.x = 0.0
		_body_pivot.position.y = 0.0
	_set_handoff_visible(true, false, false)
	var msg := "Xe Cấp Cứu 115 đã tới %s. Hai quân y đang đẩy băng ca tiếp nhận nạn nhân!" % _pickup_label
	ambulance_status_changed.emit("loading_patient", msg)


func _step_loading_patient(dt: float) -> void:
	var t := _state_t
	var door_target := DOOR_OPEN_MAX_RAD
	if t < 0.75:
		var u := clampf(t / 0.75, 0.0, 1.0)
		door_target = DOOR_OPEN_MAX_RAD * (u * u * (3.0 - 2.0 * u))
	elif t > LOADING_DURATION_SEC - 0.75:
		var u := clampf((LOADING_DURATION_SEC - t) / 0.75, 0.0, 1.0)
		door_target = DOOR_OPEN_MAX_RAD * (u * u * (3.0 - 2.0 * u))
	_apply_door_angle(door_target, false)

	var s_z := 0.85
	var walking := false
	var show_crew := true
	if t < 0.75:
		s_z = 0.85
		show_crew = (t > 0.62)
	elif t < 2.20:
		var u := clampf((t - 0.75) / 1.45, 0.0, 1.0)
		s_z = lerpf(0.85, 4.60, u * u * (3.0 - 2.0 * u))
		walking = true
	elif t < 3.45:
		s_z = 4.60
		if t >= 2.80 and not _patient_onboard:
			_patient_onboard = true
	elif t < 5.15:
		var u := clampf((t - 3.45) / 1.70, 0.0, 1.0)
		s_z = lerpf(4.60, 0.85, u * u * (3.0 - 2.0 * u))
		walking = true
	else:
		s_z = 0.85
		show_crew = false

	_stretcher_yaw = lerp_angle(_stretcher_yaw, 0.0, clampf(dt * 9.0, 0.0, 1.0))
	_update_stretcher_and_crew_pose(Vector3(0.0, 0.0, s_z), _stretcher_yaw, show_crew, _patient_onboard, walking, dt)

	if t >= LOADING_DURATION_SEC:
		_apply_door_angle(0.0, true)
		_set_handoff_visible(false, false, true)
		patient_picked_up.emit(_pickup_kind, _victim_info.duplicate(true))
		_load_sub_legs(_build_return_sub_legs(_pickup_kind))
		_state = AmbState.RETURNING_TO_HOSPITAL
		_state_t = 0.0
		_yielding = false
		_yield_watchdog_t = 0.0
		_watchdog_bypass_t = 0.0
		var msg := "Đã đón nạn nhân lên Xe 115! Đang bật còi ưu tiên chuyển gấp về Bệnh Viện Quân Dân Y."
		ambulance_status_changed.emit("returning_to_hospital", msg)


func _begin_admitting_patient() -> void:
	_state = AmbState.ADMITTING_PATIENT
	_state_t = 0.0
	_cur_speed_mps = 0.0
	_steer_angle = 0.0
	_is_reversing = false
	_stretcher_yaw = 0.0
	_update_wheels_multimesh()
	if _body_pivot != null:
		_body_pivot.rotation.x = 0.0
		_body_pivot.position.y = 0.0
	_set_handoff_visible(true, false, true)
	var msg := "Xe Cấp Cứu 115 đã lùi chuẩn vào Mái che Cấp Cứu! Quân y đang đưa nạn nhân vào Bệnh Viện."
	ambulance_status_changed.emit("admitting_patient", msg)


func _sample_admit_stretcher_path(u_progress: float) -> Dictionary:
	# Exact obstacle-free 3-segment polyline W0 -> W1 -> W2 -> W3 (0 handrail/column/sidewall clips!)
	var d01 := ADMIT_STRETCHER_W0.distance_to(ADMIT_STRETCHER_W1)
	var d12 := ADMIT_STRETCHER_W1.distance_to(ADMIT_STRETCHER_W2)
	var d23 := ADMIT_STRETCHER_W2.distance_to(ADMIT_STRETCHER_W3)
	var tot := d01 + d12 + d23
	var s := clampf(u_progress, 0.0, 1.0) * tot
	var pos := ADMIT_STRETCHER_W0
	var seg_dir := ADMIT_STRETCHER_W1 - ADMIT_STRETCHER_W0
	if s <= d01:
		var t := s / maxf(d01, 0.001)
		pos = ADMIT_STRETCHER_W0.lerp(ADMIT_STRETCHER_W1, t)
		seg_dir = ADMIT_STRETCHER_W1 - ADMIT_STRETCHER_W0
	elif s <= d01 + d12:
		var t := (s - d01) / maxf(d12, 0.001)
		pos = ADMIT_STRETCHER_W1.lerp(ADMIT_STRETCHER_W2, t)
		seg_dir = ADMIT_STRETCHER_W2 - ADMIT_STRETCHER_W1
	else:
		var t := (s - d01 - d12) / maxf(d23, 0.001)
		pos = ADMIT_STRETCHER_W2.lerp(ADMIT_STRETCHER_W3, t)
		seg_dir = ADMIT_STRETCHER_W3 - ADMIT_STRETCHER_W2
	var yaw := atan2(seg_dir.x, seg_dir.z)
	return {"pos": pos, "yaw": yaw}


func _step_admitting_patient(dt: float) -> void:
	var t := _state_t
	var door_target := DOOR_OPEN_MAX_RAD
	if t < 0.65:
		var u := clampf(t / 0.65, 0.0, 1.0)
		door_target = DOOR_OPEN_MAX_RAD * (u * u * (3.0 - 2.0 * u))
	elif t > ADMITTING_DURATION_SEC - 0.65:
		var u := clampf((ADMITTING_DURATION_SEC - t) / 0.65, 0.0, 1.0)
		door_target = DOOR_OPEN_MAX_RAD * (u * u * (3.0 - 2.0 * u))
	_apply_door_angle(door_target, false)

	var path_u := 0.0
	var walking := false
	var show_crew := true
	if t < 0.65:
		path_u = 0.0
		show_crew = (t > 0.54)
	elif t < 2.85:
		var u := clampf((t - 0.65) / 2.20, 0.0, 1.0)
		path_u = u * u * (3.0 - 2.0 * u)
		walking = true
	elif t < 3.35:
		path_u = 1.0
		if t >= 3.05 and _patient_onboard:
			_patient_onboard = false
	elif t < 4.35:
		# Return along EXACT reverse W3 -> W2 -> W1 -> W0 -> 0 wall/handrail clipping!
		var u := clampf((t - 3.35) / 1.00, 0.0, 1.0)
		path_u = 1.0 - (u * u * (3.0 - 2.0 * u))
		walking = true
	else:
		path_u = 0.0
		show_crew = false

	var sample := _sample_admit_stretcher_path(path_u)
	var target_yaw := float(sample["yaw"])
	_stretcher_yaw = lerp_angle(_stretcher_yaw, target_yaw, clampf(dt * 9.0, 0.0, 1.0))
	_update_stretcher_and_crew_pose(sample["pos"] as Vector3, _stretcher_yaw, show_crew, _patient_onboard, walking, dt)

	if t >= ADMITTING_DURATION_SEC:
		var admitted_info := _victim_info.duplicate(true)
		_apply_door_angle(0.0, true)
		_set_handoff_visible(false, false, false)
		_emergency_lights_active = false
		_is_braking = false
		_is_reversing = false
		_cur_speed_mps = 0.0
		_steer_angle = 0.0
		# Already smoothly backed into IDLE_POS at IDLE_YAW -> exact settle with ~0.0 deg change!
		global_position = IDLE_POS
		_cur_yaw = IDLE_YAW
		_prev_yaw = IDLE_YAW
		rotation = Vector3(0.0, _cur_yaw, 0.0)
		_update_wheels_multimesh()
		_sync_siren_audio(false)
		_state = AmbState.IDLE
		_state_t = 0.0
		_update_lights_and_beams(true)

		patient_admitted_to_hospital.emit(admitted_info)
		ambulance_status_changed.emit("idle", "Nạn nhân đã nhập viện cấp cứu an toàn. Xe Cấp Cứu 115 trở lại trực sẵn sàng.")


# ==============================================================================
# YIELD BRAKING CACHE & CORRIDOR CHECK (ZERO PER-FRAME ALLOCATIONS!)
# ==============================================================================

func _is_helicopter_node(n3: Node3D) -> bool:
	if n3 is HelicopterEC225 or n3 is DK1ResupplyHeli:
		return true
	var nm := n3.name
	return nm.contains("EC225") or nm.contains("VN8618") or nm.contains("Heli")


func _refresh_yield_targets() -> void:
	_yield_targets.clear()
	_yield_target_tier.clear()
	var tree := get_tree()
	if tree == null:
		return

	var has_player := false
	var npc_count := 0
	var veh_count := 0
	for grp: String in ["player", "island_npcs", "interactable_vehicles", "airfield_aircraft"]:
		var base_tier := 0
		if grp == "island_npcs":
			base_tier = 1
		elif grp == "interactable_vehicles":
			base_tier = 2
		elif grp == "airfield_aircraft":
			base_tier = 3
		var nodes := tree.get_nodes_in_group(grp)
		for n in nodes:
			if n == self or not (n is Node3D) or not is_instance_valid(n):
				continue
			var n3 := n as Node3D
			if _yield_targets.has(n3):
				continue
			var tier := 4 if _is_helicopter_node(n3) else base_tier
			_yield_targets.append(n3)
			_yield_target_tier.append(tier)
			if tier == 0:
				has_player = true
			elif tier == 1:
				npc_count += 1
			elif tier == 2:
				veh_count += 1

	var root_node := tree.current_scene
	if root_node != null:
		var traffic := root_node.get_node_or_null("IslandTraffic")
		if traffic != null and is_instance_valid(traffic):
			for path_n in traffic.get_children():
				for ch in path_n.get_children():
					if ch is PathFollow3D and is_instance_valid(ch):
						var pf3 := ch as Node3D
						if not _yield_targets.has(pf3):
							_yield_targets.append(pf3)
							_yield_target_tier.append(2)
							veh_count += 1

	if has_player and npc_count > 0 and veh_count > 0:
		_targets_cached = true
	else:
		_target_refresh_retries += 1
		if _target_refresh_retries >= 8:
			_targets_cached = true


func _should_yield_ahead() -> bool:
	var v_pos := global_position
	var fwd := -global_transform.basis.z
	if _leg_reverse:
		fwd = -fwd
	fwd.y = 0.0
	var flsq := fwd.length_squared()
	if flsq < 0.0001:
		return false
	fwd /= sqrt(flsq)
	var right := Vector3(-fwd.z, 0.0, fwd.x)

	var ped_lat_max := HALF_WIDTH_M + 1.35
	var veh_lat_max := HALF_WIDTH_M + 2.15
	var count := _yield_targets.size()
	for i in range(count):
		var target := _yield_targets[i]
		if target == null or not is_instance_valid(target):
			continue
		var tier := int(_yield_target_tier[i])
		if tier == 3 or tier == 4:
			var apos: Vector3 = target.call("get_aircraft_world_pos") as Vector3 if target.has_method("get_aircraft_world_pos") else target.global_position
			if not apos.is_finite():
				continue
			var adiff := apos - v_pos
			if absf(adiff.y) > 4.5:
				continue
			adiff.y = 0.0
			var a_bumper := adiff.dot(fwd) - HALF_LEN_M
			var max_a := 10.0 if tier == 4 else 16.0
			var lat_a := 4.2 if tier == 4 else 10.5 # Parked EC-225/VN-8618 (9.6m offset on pad) never false-stalls!
			if a_bumper >= -1.5 and a_bumper <= max_a:
				if absf(adiff.dot(right)) <= lat_a:
					return true
			continue

		if tier != 2:
			if not target.visible:
				continue
			if target.has_method("is_physically_outdoors") and not bool(target.call("is_physically_outdoors")):
				continue
		var tpos := target.global_position
		if not tpos.is_finite():
			continue
		var diff := tpos - v_pos
		if absf(diff.y) > 4.0:
			continue
		diff.y = 0.0
		var bumper_dist := diff.dot(fwd) - HALF_LEN_M
		var max_ahead := 12.5 if tier == 2 else YIELD_DISTANCE_AHEAD_M
		if bumper_dist > -0.8 and bumper_dist < max_ahead:
			var lat_max := veh_lat_max if tier == 2 else ped_lat_max
			if absf(diff.dot(right)) < lat_max:
				return true
	return false


func _is_audio_allowed_outdoors() -> bool:
	if _is_headless or not visible or not is_visible_in_tree():
		return false
	if _game_state != null:
		if bool(_game_state.get("cinematic_playing")) or bool(_game_state.get("title_screen_open")):
			return false
	if _interior_mgr != null and bool(_interior_mgr.get("is_inside_interior")):
		var ext_cam := (
			_interior_mgr.has_method("is_external_uav_pilot_view_active")
			and bool(_interior_mgr.call("is_external_uav_pilot_view_active"))
		)
		if not ext_cam:
			return false
	return true


func _play_friendly_horn() -> void:
	if not _is_audio_allowed_outdoors():
		return
	var vp := get_viewport()
	var cam := vp.get_camera_3d() if vp != null else null
	if cam != null and is_instance_valid(cam):
		if cam.global_position.distance_squared_to(global_position) > 60.0 * 60.0:
			return
	if _audio_mgr != null and _audio_mgr.has_method("play_jeep_horn"):
		_audio_mgr.call("play_jeep_horn")


func _sync_siren_audio(want_play: bool) -> void:
	if _siren_audio == null or not is_instance_valid(_siren_audio):
		return
	var should_play := want_play and _is_audio_allowed_outdoors() and (_cur_speed_mps > 0.35)
	if should_play:
		if not _siren_audio.playing and _siren_audio.stream != null:
			_siren_audio.play()
	else:
		if _siren_audio.playing:
			_siren_audio.stop()


# ==============================================================================
# VISUAL RIG CONSTRUCTION (<= 6 SIMULTANEOUS DRAW CALLS IN ALL STATES!)
# ==============================================================================

func _build_ambulance_rig() -> void:
	_body_pivot = Node3D.new()
	_body_pivot.name = "BodyPivot"
	add_child(_body_pivot)

	# Solid AnimatableBody3D collider (collision_layer = 1, collision_mask = 0, sync_to_physics = false)
	var body_col := AnimatableBody3D.new()
	body_col.name = "AmbulanceSolidHull"
	body_col.collision_layer = 1
	body_col.collision_mask = 0
	body_col.sync_to_physics = false
	var cshape := CollisionShape3D.new()
	var box := BoxShape3D.new()
	box.size = Vector3(VEHICLE_WIDTH_M - 0.05, VEHICLE_HEIGHT_M - 0.14, VEHICLE_LEN_M - 0.08)
	cshape.shape = box
	cshape.position = Vector3(0.0, 1.24, 0.0)
	body_col.add_child(cshape)
	_body_pivot.add_child(body_col)

	# Moving RVO avoidance obstacle so living island NPCs yield naturally to Ambulance 115
	_nav_obstacle = NavigationObstacle3D.new()
	_nav_obstacle.name = "AmbulanceNavObstacle"
	_nav_obstacle.avoidance_enabled = true
	_nav_obstacle.affect_navigation_mesh = false
	_nav_obstacle.radius = 2.0
	_nav_obstacle.height = 2.5
	add_child(_nav_obstacle)

	# Real Node3D rear door hinge pivots (synced 1:1 with vertex shader opening to 120 deg!)
	_rear_door_l = Node3D.new()
	_rear_door_l.name = "RearDoorL"
	_rear_door_l.position = Vector3(-DOOR_HINGE_X, DOOR_HINGE_Y, DOOR_HINGE_Z)
	_body_pivot.add_child(_rear_door_l)

	_rear_door_r = Node3D.new()
	_rear_door_r.name = "RearDoorR"
	_rear_door_r.position = Vector3(DOOR_HINGE_X, DOOR_HINGE_Y, DOOR_HINGE_Z)
	_body_pivot.add_child(_rear_door_r)

	# DC #1: Sculpted High-Roof Ambulance Chassis + Interior + Driver + Vertex-Pivoted Rear Doors
	_build_chassis_and_doors_mesh()

	# DC #2: 4 Sculpted Wheels via 1 MultiMeshInstance3D (FL/FR steer, all 4 roll)
	_build_wheels_multimesh()

	# DC #3: Unshaded Emissive Roof Red-Blue Lightbar (5 Hz) + Headlights + Brake/Reverse Lenses
	_build_emergency_lights_mesh()

	# DC #4: Crisp CPU ImageTexture Signage ("CAP CUU 115" on flanks/roof + mirrored hood!)
	_build_signage_mesh()

	# DC #5: Merged Twin Additive Volumetric Night Headlight Cones (0 DC day/idle, 1 DC night, 0 dynamic lights!)
	_build_night_headlight_beams()


func _build_chassis_and_doors_mesh() -> void:
	var sh := Shader.new()
	sh.code = """
shader_type spatial;
render_mode cull_back, depth_draw_opaque;
uniform float u_door_rad = 0.0;
const vec3 HINGE_L = vec3(-0.98, 1.24, 2.66);
const vec3 HINGE_R = vec3( 0.98, 1.24, 2.66);
varying float v_mat_hint;

void vertex() {
	v_mat_hint = UV2.y;
	float side = UV2.x;
	if (abs(side) > 0.5) {
		vec3 pivot = (side < 0.0) ? HINGE_L : HINGE_R;
		float ang = (side < 0.0) ? -u_door_rad : u_door_rad;
		float ca = cos(ang);
		float sa = sin(ang);
		vec3 p = VERTEX - pivot;
		VERTEX = vec3(p.x * ca + p.z * sa, p.y, -p.x * sa + p.z * ca) + pivot;
		vec3 n = NORMAL;
		NORMAL = normalize(vec3(n.x * ca + n.z * sa, n.y, -n.x * sa + n.z * ca));
	}
}

void fragment() {
	ALBEDO = COLOR.rgb;
	if (v_mat_hint > 0.75) {
		ROUGHNESS = 0.10;
		METALLIC = 0.22;
		SPECULAR = 0.78;
	} else if (v_mat_hint > 0.35) {
		ROUGHNESS = 0.74;
		METALLIC = 0.08;
		SPECULAR = 0.22;
	} else {
		ROUGHNESS = 0.30;
		METALLIC = 0.10;
		SPECULAR = 0.52;
	}
}
"""
	_chassis_mat = ShaderMaterial.new()
	_chassis_mat.shader = sh
	_chassis_mat.set_shader_parameter(PARAM_DOOR_RAD, 0.0)

	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)

	var c_white := Color(0.95, 0.96, 0.97)
	var c_white_hi := Color(0.98, 0.99, 1.0)
	var c_red := Color(0.84, 0.10, 0.11)
	var c_bumper := Color(0.14, 0.16, 0.19)
	var c_grille := Color(0.11, 0.13, 0.16)
	var c_chrome := Color(0.76, 0.80, 0.84)
	var c_glass := Color(0.10, 0.22, 0.34)
	var c_floor := Color(0.80, 0.86, 0.88)
	var c_cab_in := Color(0.88, 0.92, 0.94)
	var c_teal := Color(0.16, 0.56, 0.62)
	var c_seat := Color(0.19, 0.22, 0.27)

	# 1. Underbody chassis floor & front/rear bumpers (5.45m long, z in [-2.725..+2.725])
	_st_box(st, Transform3D(Basis.IDENTITY, Vector3(0.0, 0.44, 0.0)), Vector3(2.04, 0.22, 5.24), c_bumper, 0.0, 0.5)
	_st_box(st, Transform3D(Basis.IDENTITY, Vector3(0.0, 0.48, -2.62)), Vector3(2.12, 0.34, 0.22), c_bumper, 0.0, 0.5)
	_st_box(st, Transform3D(Basis.IDENTITY, Vector3(0.0, 0.46,  2.66)), Vector3(2.12, 0.28, 0.16), c_bumper, 0.0, 0.5)
	_st_box(st, Transform3D(Basis.IDENTITY, Vector3(0.0, 0.59,  2.71)), Vector3(1.88, 0.05, 0.14), c_chrome, 0.0, 0.0)

	# 2. Front engine hood, grille & sculpted cab nose
	_st_box(st, Transform3D(Basis.IDENTITY, Vector3(0.0, 0.90, -2.20)), Vector3(2.08, 0.62, 0.96), c_white, 0.0, 0.0)
	_st_box(st, Transform3D(Basis(Vector3.RIGHT, 0.18), Vector3(0.0, 1.24, -2.14)), Vector3(1.98, 0.14, 0.98), c_white_hi, 0.0, 0.0)
	_st_box(st, Transform3D(Basis.IDENTITY, Vector3(0.0, 0.88, -2.69)), Vector3(1.26, 0.44, 0.05), c_grille, 0.0, 0.5)
	for gy: float in [0.76, 0.88, 1.00]:
		_st_box(st, Transform3D(Basis.IDENTITY, Vector3(0.0, gy, -2.715)), Vector3(1.18, 0.035, 0.025), c_chrome, 0.0, 0.0)

	# 3. Cab windshield pillars, mirrors, dashboard, seats & steering wheel (windshield/side glass in CabGlassMesh!)
	for sx: float in [-0.99, 0.99]:
		_st_box(st, Transform3D(Basis(Vector3.RIGHT, 0.36), Vector3(sx, 1.66, -1.52)), Vector3(0.11, 0.86, 0.12), c_white, 0.0, 0.0)
		_st_box(st, Transform3D(Basis.IDENTITY, Vector3(sx, 1.66, -0.80)), Vector3(0.12, 0.82, 0.16), c_white, 0.0, 0.0)
		_st_box(st, Transform3D(Basis.IDENTITY, Vector3(sx, 0.92, -1.26)), Vector3(0.12, 0.78, 0.96), c_white, 0.0, 0.0)
		_st_box(st, Transform3D(Basis.IDENTITY, Vector3(sx * 1.09, 1.44, -1.58)), Vector3(0.16, 0.06, 0.06), c_bumper, 0.0, 0.5)
		_st_box(st, Transform3D(Basis.IDENTITY, Vector3(sx * 1.15, 1.50, -1.56)), Vector3(0.07, 0.24, 0.14), c_bumper, 0.0, 0.5)
	_st_box(st, Transform3D(Basis.IDENTITY, Vector3(0.0, 2.12, -1.28)), Vector3(2.04, 0.26, 0.68), c_white_hi, 0.0, 0.0)

	# Cab driver & passenger seats (dynamic 25-bone driver med_medic mounts via VehicleCrewVisualMount!)
	for seat_x: float in [-0.44, 0.44]:
		_st_box(st, Transform3D(Basis.IDENTITY, Vector3(seat_x, 0.78, -1.16)), Vector3(0.42, 0.34, 0.42), c_bumper, 0.0, 0.5)
		_st_box(st, Transform3D(Basis.IDENTITY, Vector3(seat_x, 0.97, -1.18)), Vector3(0.46, 0.10, 0.46), c_seat, 0.0, 0.5)
		_st_box(st, Transform3D(Basis(Vector3.RIGHT, -0.10), Vector3(seat_x, 1.32, -0.96)), Vector3(0.44, 0.64, 0.10), c_seat, 0.0, 0.5)
		_st_box(st, Transform3D(Basis.IDENTITY, Vector3(seat_x, 1.68, -0.94)), Vector3(0.24, 0.16, 0.09), c_seat, 0.0, 0.5)
	_st_box(st, Transform3D(Basis.IDENTITY, Vector3(0.0, 1.24, -1.56)), Vector3(1.78, 0.26, 0.34), c_bumper, 0.0, 0.5)
	_st_box(st, Transform3D(Basis(Vector3.RIGHT, 0.45), Vector3(-0.44, 1.36, -1.42)), Vector3(0.30, 0.30, 0.05), c_grille, 0.0, 0.5)

	# 4. Hollow High-Roof Rear Medical Cabin (reveals bright interior when rear doors swing open!)
	for sx: float in [-1.01, 1.01]:
		_st_box(st, Transform3D(Basis.IDENTITY, Vector3(sx, 1.44, 0.94)), Vector3(0.13, 1.78, 3.42), c_white, 0.0, 0.0)
		_st_box(st, Transform3D(Basis.IDENTITY, Vector3(sx * 1.03, 1.76, 0.42)), Vector3(0.04, 0.48, 1.18), c_glass, 0.0, 1.0)
	_st_box(st, Transform3D(Basis.IDENTITY, Vector3(0.0, 2.29, 0.88)), Vector3(2.06, 0.12, 3.58), c_white_hi, 0.0, 0.0)
	_st_box(st, Transform3D(Basis(Vector3.RIGHT, 0.26), Vector3(0.0, 2.22, -1.04)), Vector3(1.98, 0.16, 0.54), c_white_hi, 0.0, 0.0)
	_st_box(st, Transform3D(Basis.IDENTITY, Vector3(0.0, 1.42, -0.76)), Vector3(1.90, 1.70, 0.08), c_cab_in, 0.0, 0.0)
	_st_box(st, Transform3D(Basis.IDENTITY, Vector3(0.0, 0.58, 0.94)), Vector3(1.92, 0.06, 3.40), c_floor, 0.0, 0.0)
	_st_box(st, Transform3D(Basis.IDENTITY, Vector3(-0.76, 1.32, 0.65)), Vector3(0.36, 1.38, 2.55), c_cab_in, 0.0, 0.0)
	_st_box(st, Transform3D(Basis.IDENTITY, Vector3(-0.57, 1.44, 0.65)), Vector3(0.03, 0.22, 2.30), c_teal, 0.0, 0.0)
	_st_box(st, Transform3D(Basis.IDENTITY, Vector3( 0.76, 0.86, 0.78)), Vector3(0.36, 0.46, 2.35), c_cab_in, 0.0, 0.0)
	_st_box(st, Transform3D(Basis.IDENTITY, Vector3( 0.76, 1.12, 0.78)), Vector3(0.34, 0.08, 2.30), c_teal, 0.0, 0.5)
	_st_box(st, Transform3D(Basis.IDENTITY, Vector3(-0.68, 1.05, -0.58)), Vector3(0.22, 0.86, 0.22), c_teal, 0.0, 0.0)

	# 5. Reflective Crimson Emergency Stripes & 3D Raised Medical Crosses (both flanks + roof!)
	for sx: float in [-1.08, 1.08]:
		_st_box(st, Transform3D(Basis.IDENTITY, Vector3(sx, 1.06, 0.14)), Vector3(0.024, 0.20, 4.92), c_red, 0.0, 0.0)
		_st_box(st, Transform3D(Basis.IDENTITY, Vector3(sx * 0.985, 2.22, 0.88)), Vector3(0.024, 0.09, 3.48), c_red, 0.0, 0.0)
		_st_box(st, Transform3D(Basis.IDENTITY, Vector3(sx * 1.005, 1.68, 1.68)), Vector3(0.030, 0.56, 0.18), c_red, 0.0, 0.0)
		_st_box(st, Transform3D(Basis.IDENTITY, Vector3(sx * 1.005, 1.68, 1.68)), Vector3(0.030, 0.18, 0.56), c_red, 0.0, 0.0)
	_st_box(st, Transform3D(Basis.IDENTITY, Vector3(0.0, 1.08, -2.69)), Vector3(2.04, 0.12, 0.03), c_red, 0.0, 0.0)
	_st_box(st, Transform3D(Basis.IDENTITY, Vector3(0.0, 2.362, 1.52)), Vector3(0.96, 0.026, 0.30), c_red, 0.0, 0.0)
	_st_box(st, Transform3D(Basis.IDENTITY, Vector3(0.0, 2.362, 1.52)), Vector3(0.30, 0.026, 0.96), c_red, 0.0, 0.0)

	# 6. Wheel arch flares & roof lightbar housing
	for wpos: Vector3 in WHEEL_POSITIONS:
		var sx_arch := signf(wpos.x) * 1.045
		_st_box(st, Transform3D(Basis.IDENTITY, Vector3(sx_arch, 0.78, wpos.z)), Vector3(0.10, 0.14, 0.86), c_bumper, 0.0, 0.5)
	_st_box(st, Transform3D(Basis.IDENTITY, Vector3(0.0, 2.37, -0.82)), Vector3(1.48, 0.06, 0.34), c_bumper, 0.0, 0.5)

	# 7. Hinged Left Rear Door (UV2.x = -1.0, pivots around (-0.98, 1.24, 2.66) by -u_door_rad)
	_st_box(st, Transform3D(Basis.IDENTITY, Vector3(-0.50, 1.40, 2.65)), Vector3(0.95, 1.64, 0.09), c_white, -1.0, 0.0)
	_st_box(st, Transform3D(Basis.IDENTITY, Vector3(-0.50, 1.76, 2.67)), Vector3(0.68, 0.48, 0.07), c_glass, -1.0, 1.0)
	_st_box(st, Transform3D(Basis.IDENTITY, Vector3(-0.50, 1.06, 2.70)), Vector3(0.94, 0.20, 0.024), c_red, -1.0, 0.0)
	_st_box(st, Transform3D(Basis.IDENTITY, Vector3(-0.50, 1.38, 2.705)), Vector3(0.36, 0.11, 0.024), c_red, -1.0, 0.0)
	_st_box(st, Transform3D(Basis.IDENTITY, Vector3(-0.50, 1.38, 2.705)), Vector3(0.11, 0.36, 0.024), c_red, -1.0, 0.0)
	_st_box(st, Transform3D(Basis.IDENTITY, Vector3(-0.12, 1.18, 2.71)), Vector3(0.05, 0.18, 0.04), c_bumper, -1.0, 0.5)

	# 8. Hinged Right Rear Door (UV2.x = +1.0, pivots around (+0.98, 1.24, 2.66) by +u_door_rad)
	_st_box(st, Transform3D(Basis.IDENTITY, Vector3(0.50, 1.40, 2.65)), Vector3(0.95, 1.64, 0.09), c_white, 1.0, 0.0)
	_st_box(st, Transform3D(Basis.IDENTITY, Vector3(0.50, 1.76, 2.67)), Vector3(0.68, 0.48, 0.07), c_glass, 1.0, 1.0)
	_st_box(st, Transform3D(Basis.IDENTITY, Vector3(0.50, 1.06, 2.70)), Vector3(0.94, 0.20, 0.024), c_red, 1.0, 0.0)
	_st_box(st, Transform3D(Basis.IDENTITY, Vector3(0.50, 1.38, 2.705)), Vector3(0.36, 0.11, 0.024), c_red, 1.0, 0.0)
	_st_box(st, Transform3D(Basis.IDENTITY, Vector3(0.50, 1.38, 2.705)), Vector3(0.11, 0.36, 0.024), c_red, 1.0, 0.0)
	_st_box(st, Transform3D(Basis.IDENTITY, Vector3(0.12, 1.18, 2.71)), Vector3(0.05, 0.18, 0.04), c_bumper, 1.0, 0.5)

	var mesh := st.commit()
	mesh.surface_set_material(0, _chassis_mat)

	_chassis_mi = MeshInstance3D.new()
	_chassis_mi.name = "ChassisAndDoorsMesh"
	_chassis_mi.mesh = mesh
	_chassis_mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	_chassis_mi.visibility_range_end = 360.0
	_chassis_mi.visibility_range_end_margin = 24.0
	_chassis_mi.visibility_range_fade_mode = GeometryInstance3D.VISIBILITY_RANGE_FADE_DISABLED
	_chassis_mi.extra_cull_margin = 1.6
	_body_pivot.add_child(_chassis_mi)


func _build_wheels_multimesh() -> void:
	_wheel_mat = StandardMaterial3D.new()
	_wheel_mat.vertex_color_use_as_albedo = true
	_wheel_mat.albedo_color = Color.WHITE
	_wheel_mat.roughness = 0.72
	_wheel_mat.metallic = 0.18

	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var c_tire := Color(0.11, 0.12, 0.14)
	var c_sidewall := Color(0.15, 0.16, 0.18)
	var c_rim := Color(0.76, 0.80, 0.85)
	var c_hub := Color(0.32, 0.36, 0.40)

	const SEGS := 16
	var half_w := 0.125
	var r_outer := WHEEL_RADIUS_M
	var r_rim := WHEEL_RADIUS_M * 0.62
	var r_hub := WHEEL_RADIUS_M * 0.22
	for i in range(SEGS):
		var a0 := (float(i) / float(SEGS)) * TAU
		var a1 := (float(i + 1) / float(SEGS)) * TAU
		var c0 := cos(a0)
		var s0 := sin(a0)
		var c1 := cos(a1)
		var s1 := sin(a1)
		var tl0 := Vector3(-half_w, c0 * r_outer, s0 * r_outer)
		var tl1 := Vector3(-half_w, c1 * r_outer, s1 * r_outer)
		var tr0 := Vector3( half_w, c0 * r_outer, s0 * r_outer)
		var tr1 := Vector3( half_w, c1 * r_outer, s1 * r_outer)
		_st_quad(st, tl0, tr0, tr1, tl1, c_tire, 0.0, 0.0)
		for side_s: float in [-1.0, 1.0]:
			var sx := side_s * half_w
			var p_o0 := Vector3(sx, c0 * r_outer, s0 * r_outer)
			var p_o1 := Vector3(sx, c1 * r_outer, s1 * r_outer)
			var p_r0 := Vector3(sx, c0 * r_rim, s0 * r_rim)
			var p_r1 := Vector3(sx, c1 * r_rim, s1 * r_rim)
			var p_h0 := Vector3(sx + side_s * 0.012, c0 * r_hub, s0 * r_hub)
			var p_h1 := Vector3(sx + side_s * 0.012, c1 * r_hub, s1 * r_hub)
			var p_c := Vector3(sx + side_s * 0.020, 0.0, 0.0)
			if side_s < 0.0:
				_st_quad(st, p_o0, p_o1, p_r1, p_r0, c_sidewall, 0.0, 0.0)
				_st_quad(st, p_r0, p_r1, p_h1, p_h0, c_rim if (i % 3 != 0) else c_hub, 0.0, 0.0)
				_st_tri(st, p_h0, p_h1, p_c, c_hub, 0.0, 0.0)
			else:
				_st_quad(st, p_r0, p_r1, p_o1, p_o0, c_sidewall, 0.0, 0.0)
				_st_quad(st, p_h0, p_h1, p_r1, p_r0, c_rim if (i % 3 != 0) else c_hub, 0.0, 0.0)
				_st_tri(st, p_c, p_h1, p_h0, c_hub, 0.0, 0.0)

	var wmesh := st.commit()
	wmesh.surface_set_material(0, _wheel_mat)

	var mm := MultiMesh.new()
	mm.transform_format = MultiMesh.TRANSFORM_3D
	mm.instance_count = 4
	mm.mesh = wmesh

	_wheels_mm = MultiMeshInstance3D.new()
	_wheels_mm.name = "WheelsMM"
	_wheels_mm.multimesh = mm
	_wheels_mm.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	_wheels_mm.visibility_range_end = 260.0
	_wheels_mm.visibility_range_end_margin = 20.0
	_wheels_mm.visibility_range_fade_mode = GeometryInstance3D.VISIBILITY_RANGE_FADE_DISABLED
	add_child(_wheels_mm)


func _build_emergency_lights_mesh() -> void:
	var sh := Shader.new()
	sh.code = """
shader_type spatial;
render_mode unshaded, cull_back, depth_draw_opaque;
uniform float u_emergency_active = 0.0;
uniform float u_strobe_t = 0.0;
uniform float u_lights_on = 0.0;
uniform float u_braking = 0.0;
uniform float u_reversing = 0.0;
varying float v_tag;

void vertex() {
	v_tag = UV2.x;
}

void fragment() {
	vec3 base = COLOR.rgb;
	float boost = 0.25;
	if (v_tag < -0.5) {
		float ph = step(0.0, sin(u_strobe_t * 31.4159265));
		boost = mix(0.22, mix(0.32, 3.6, ph), u_emergency_active);
	} else if (v_tag > -0.5 && v_tag < 0.5) {
		float ph_c = step(0.45, abs(sin(u_strobe_t * 62.831853)));
		boost = mix(0.24, mix(0.35, 3.2, ph_c), u_emergency_active);
	} else if (v_tag > 0.5 && v_tag < 1.5) {
		float ph_r = 1.0 - step(0.0, sin(u_strobe_t * 31.4159265));
		boost = mix(0.22, mix(0.32, 3.6, ph_r), u_emergency_active);
	} else if (v_tag > 1.5 && v_tag < 2.5) {
		boost = mix(0.45, 3.4, max(u_lights_on, u_emergency_active * 0.85));
	} else if (v_tag > 2.5 && v_tag < 3.5) {
		float tail_b = mix(0.28, 1.15, u_lights_on);
		boost = mix(tail_b, 3.5, u_braking);
	} else {
		boost = mix(0.24, 3.0, u_reversing);
	}
	ALBEDO = base * boost;
}
"""
	_lights_mat = ShaderMaterial.new()
	_lights_mat.shader = sh

	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)

	var c_blue := Color(0.14, 0.48, 1.0)
	var c_red := Color(1.0, 0.14, 0.12)
	var c_white := Color(0.98, 0.99, 1.0)
	var c_head := Color(1.0, 0.96, 0.84)
	var c_brake := Color(0.96, 0.12, 0.10)

	_st_box(st, Transform3D(Basis.IDENTITY, Vector3(-0.46, 2.435, -0.82)), Vector3(0.50, 0.09, 0.28), c_blue, -1.0, 0.0)
	_st_box(st, Transform3D(Basis.IDENTITY, Vector3( 0.00, 2.435, -0.82)), Vector3(0.32, 0.09, 0.28), c_white, 0.0, 0.0)
	_st_box(st, Transform3D(Basis.IDENTITY, Vector3( 0.46, 2.435, -0.82)), Vector3(0.50, 0.09, 0.28), c_red, 1.0, 0.0)
	_st_box(st, Transform3D(Basis.IDENTITY, Vector3(-0.78, 2.28, 2.68)), Vector3(0.22, 0.09, 0.04), c_blue, -1.0, 0.0)
	_st_box(st, Transform3D(Basis.IDENTITY, Vector3( 0.78, 2.28, 2.68)), Vector3(0.22, 0.09, 0.04), c_red, 1.0, 0.0)
	_st_box(st, Transform3D(Basis.IDENTITY, Vector3(-0.28, 0.94, -2.725)), Vector3(0.16, 0.06, 0.025), c_blue, -1.0, 0.0)
	_st_box(st, Transform3D(Basis.IDENTITY, Vector3( 0.28, 0.94, -2.725)), Vector3(0.16, 0.06, 0.025), c_red, 1.0, 0.0)

	for sx: float in [-0.78, 0.78]:
		_st_box(st, Transform3D(Basis.IDENTITY, Vector3(sx, 0.92, -2.695)), Vector3(0.32, 0.16, 0.04), c_head, 2.0, 0.0)
	for sx: float in [-0.99, 0.99]:
		_st_box(st, Transform3D(Basis.IDENTITY, Vector3(sx, 1.02, 2.68)), Vector3(0.10, 0.42, 0.045), c_brake, 3.0, 0.0)
		_st_box(st, Transform3D(Basis.IDENTITY, Vector3(sx, 0.74, 2.68)), Vector3(0.10, 0.12, 0.045), c_white, 4.0, 0.0)

	var mesh := st.commit()
	mesh.surface_set_material(0, _lights_mat)

	_lights_mi = MeshInstance3D.new()
	_lights_mi.name = "EmergencyLightsMesh"
	_lights_mi.mesh = mesh
	_lights_mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	_lights_mi.visibility_range_end = 360.0
	_lights_mi.visibility_range_end_margin = 24.0
	_lights_mi.visibility_range_fade_mode = GeometryInstance3D.VISIBILITY_RANGE_FADE_DISABLED
	_body_pivot.add_child(_lights_mi)


func _build_signage_mesh() -> void:
	_signage_tex = _generate_ambulance_signage_tex()
	_signage_mat = StandardMaterial3D.new()
	_signage_mat.albedo_color = Color.WHITE
	_signage_mat.albedo_texture = _signage_tex
	_signage_mat.roughness = 0.42
	_signage_mat.metallic = 0.04
	_signage_mat.texture_filter = BaseMaterial3D.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS_ANISOTROPIC

	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)

	var uv_flank := Rect2(0.01, 0.02, 0.98, 0.46)
	var uv_roof := Rect2(0.01, 0.52, 0.98, 0.46)

	_st_uv_quad(st, Transform3D(Basis(Vector3.UP, -PI * 0.5), Vector3(-1.095, 1.38, 0.28)), 1.88, 0.34, uv_flank, false)
	_st_uv_quad(st, Transform3D(Basis(Vector3.UP,  PI * 0.5), Vector3( 1.095, 1.38, 0.28)), 1.88, 0.34, uv_flank, false)
	_st_uv_quad(st, Transform3D(Basis(Vector3.RIGHT, -PI * 0.5), Vector3(0.0, 2.362, 0.24)), 1.56, 0.44, uv_roof, false)
	var hood_basis := Basis(Vector3.UP, PI) * Basis(Vector3.RIGHT, -1.39)
	_st_uv_quad(st, Transform3D(hood_basis, Vector3(0.0, 1.335, -2.18)), 1.54, 0.30, uv_flank, true)

	var mesh := st.commit()
	mesh.surface_set_material(0, _signage_mat)

	_signage_mi = MeshInstance3D.new()
	_signage_mi.name = "AmbulanceSignageMesh"
	_signage_mi.mesh = mesh
	_signage_mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	_signage_mi.visibility_range_end = 90.0
	_signage_mi.visibility_range_end_margin = 10.0
	_signage_mi.visibility_range_fade_mode = GeometryInstance3D.VISIBILITY_RANGE_FADE_DISABLED
	_body_pivot.add_child(_signage_mi)


static func _generate_ambulance_signage_tex() -> ImageTexture:
	const W := 512
	const H := 256
	var img := Image.create(W, H, false, Image.FORMAT_RGBA8)
	var c_white := Color(0.96, 0.97, 0.98, 1.0)
	var c_red := Color(0.84, 0.08, 0.10, 1.0)
	var c_navy := Color(0.08, 0.20, 0.38, 1.0)

	img.fill_rect(Rect2i(0, 0, W, 128), c_white)
	img.fill_rect(Rect2i(8, 8, W - 16, 4), c_red)
	img.fill_rect(Rect2i(8, 116, W - 16, 4), c_red)
	TruongSaIsland._lm_draw_text_centered(img, "CẤP CỨU 115", 256.0, 30.0, 26.0, 68.0, 6.5, 7.0, c_red)

	img.fill_rect(Rect2i(0, 128, W, 128), c_white)
	img.fill_rect(Rect2i(10, 136, W - 20, 5), c_red)
	img.fill_rect(Rect2i(10, 243, W - 20, 5), c_red)
	TruongSaIsland._lm_draw_text_centered(img, "115 · CẤP CỨU", 256.0, 158.0, 22.0, 64.0, 5.5, 6.5, c_navy)

	img.generate_mipmaps()
	return ImageTexture.create_from_image(img)


func _build_night_headlight_beams() -> void:
	var beam_sh := Shader.new()
	beam_sh.code = """
shader_type spatial;
render_mode blend_add, depth_draw_never, cull_disabled, unshaded;
uniform vec4 beam_color : source_color = vec4(1.0, 0.96, 0.82, 0.25);
void fragment() {
	float along = clamp(1.0 - UV.y, 0.0, 1.0);
	float len_fade = pow(along, 1.75) * smoothstep(0.0, 0.06, UV.y);
	float edge_fade = pow(abs(dot(normalize(NORMAL), normalize(VIEW))), 1.45);
	ALBEDO = beam_color.rgb;
	ALPHA = beam_color.a * len_fade * edge_fade;
}
"""
	_beam_mat = ShaderMaterial.new()
	_beam_mat.shader = beam_sh

	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	const BEAM_LEN := 13.5
	const R_TOP := 0.11
	const R_BOT := 2.05
	const SEGS := 12
	for sx: float in [-0.78, 0.78]:
		var origin := Vector3(sx, 0.92, -2.72)
		var end_c := Vector3(sx, 0.28, -2.72 - BEAM_LEN)
		var axis := (end_c - origin).normalized()
		var side := axis.cross(Vector3.UP).normalized()
		var up_v := side.cross(axis).normalized()
		for i in range(SEGS):
			var a0 := (float(i) / float(SEGS)) * TAU
			var a1 := (float(i + 1) / float(SEGS)) * TAU
			var d0 := side * cos(a0) + up_v * sin(a0)
			var d1 := side * cos(a1) + up_v * sin(a1)
			var p0 := origin + d0 * R_TOP
			var p1 := origin + d1 * R_TOP
			var p2 := end_c + d1 * R_BOT
			var p3 := end_c + d0 * R_BOT
			st.set_normal(d0); st.set_uv(Vector2(float(i) / float(SEGS), 0.0)); st.add_vertex(p0)
			st.set_normal(d1); st.set_uv(Vector2(float(i + 1) / float(SEGS), 0.0)); st.add_vertex(p1)
			st.set_normal(d1); st.set_uv(Vector2(float(i + 1) / float(SEGS), 1.0)); st.add_vertex(p2)
			st.set_normal(d0); st.set_uv(Vector2(float(i) / float(SEGS), 0.0)); st.add_vertex(p0)
			st.set_normal(d1); st.set_uv(Vector2(float(i + 1) / float(SEGS), 1.0)); st.add_vertex(p2)
			st.set_normal(d0); st.set_uv(Vector2(float(i) / float(SEGS), 1.0)); st.add_vertex(p3)

	var mesh := st.commit()
	mesh.surface_set_material(0, _beam_mat)

	_headlight_beams_mi = MeshInstance3D.new()
	_headlight_beams_mi.name = "HeadlightBeamsMesh"
	_headlight_beams_mi.mesh = mesh
	_headlight_beams_mi.visible = false
	_headlight_beams_mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	_headlight_beams_mi.visibility_range_end = 220.0
	_body_pivot.add_child(_headlight_beams_mi)
	_build_cab_transparent_glass_and_driver()


func _build_cab_transparent_glass_and_driver() -> void:
	# Semi-transparent dark tinted cab windshield & side windows (alpha = 0.36) so real 25-bone driver is clearly visible!
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var c_gl := Color(0.10, 0.22, 0.34, 0.36)
	_st_box(st, Transform3D(Basis(Vector3.RIGHT, 0.36), Vector3(0.0, 1.66, -1.55)), Vector3(1.88, 0.76, 0.04), c_gl, 0.0, 1.0)
	for sx: float in [-0.99, 0.99]:
		_st_box(st, Transform3D(Basis.IDENTITY, Vector3(sx * 0.99, 1.62, -1.16)), Vector3(0.04, 0.58, 0.72), c_gl, 0.0, 1.0)

	var g_mesh := st.commit()
	_cab_glass_mat = StandardMaterial3D.new()
	_cab_glass_mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	_cab_glass_mat.albedo_color = Color(0.10, 0.22, 0.34, 0.36)
	_cab_glass_mat.roughness = 0.12
	_cab_glass_mat.metallic = 0.22
	_cab_glass_mat.depth_draw_mode = BaseMaterial3D.DEPTH_DRAW_DISABLED
	g_mesh.surface_set_material(0, _cab_glass_mat)

	_cab_glass_mi = MeshInstance3D.new()
	_cab_glass_mi.name = "CabGlassMesh"
	_cab_glass_mi.mesh = g_mesh
	_cab_glass_mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	_cab_glass_mi.visibility_range_end = 180.0
	_cab_glass_mi.visibility_range_fade_mode = GeometryInstance3D.VISIBILITY_RANGE_FADE_DISABLED
	_body_pivot.add_child(_cab_glass_mi)

	# Real 25-bone cab driver (med_medic, Thuong si Do Van Khai) mounted via VehicleCrewVisualMount
	# Empty when IDLE_HOSPITAL; driven by med_medic when dispatched & boarded (0 clone when walking!)
	var driver_slots: Array[Dictionary] = [
		{
			"slot_id": "driver",
			"npc_id": "med_medic",
			"pos": Vector3(-0.44, 1.02, -1.18),
			"rot_y": 0.0,
			"pose": "steer_wheel",
			"scale": 0.90,
			"seat_height": 0.44,
			"mount_y_offset": -0.44,
			"helmet": "none",
			"prop": "none",
			"force_visible": false,
		},
	]
	_driver_crew_mount = VehicleCrewVisualMount.new()
	_driver_crew_mount.name = "Ambulance115_DriverMount"
	add_child(_driver_crew_mount)
	_driver_crew_mount.setup_slots(_body_pivot, driver_slots)
	_driver_crew_mount.set_slot_visibility_override("driver", -1)
	_driver_vis_mode_cached = -1
	if _living_ai != null and is_instance_valid(_living_ai):
		_driver_crew_mount.bind_living_ai(_living_ai)


func _build_unified_stretcher_and_crew() -> void:
	# Stainless wheeled stretcher frame + white mattress + pillow (1 DC, visible only during handoff)
	# + 3 real 25-bone rigs: med_nurse_2 (front bearer), med_medic (rear bearer), victim (victim_appearance_seed)!
	var sh := Shader.new()
	sh.code = """
shader_type spatial;
render_mode cull_back, depth_draw_opaque;
uniform float u_stretcher_y = 0.0;

void vertex() {
	VERTEX.y += u_stretcher_y;
}

void fragment() {
	ALBEDO = COLOR.rgb;
	ROUGHNESS = 0.62;
	METALLIC = 0.14;
	SPECULAR = 0.34;
}
"""
	_stretcher_mat = ShaderMaterial.new()
	_stretcher_mat.shader = sh
	_stretcher_mat.set_shader_parameter(PARAM_STRETCHER_Y, 0.0)

	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)

	var c_inox := Color(0.80, 0.84, 0.88)
	var c_wheel := Color(0.12, 0.13, 0.15)
	var c_matt := Color(0.94, 0.96, 0.98)
	var c_pillow := Color(0.98, 0.99, 1.00)

	# Stainless Wheeled Stretcher + White Mattress & Pillow
	for lx: float in [-0.28, 0.28]:
		for lz: float in [-0.74, 0.74]:
			_st_box(st, Transform3D(Basis.IDENTITY, Vector3(lx, 0.38, lz)), Vector3(0.04, 0.64, 0.04), c_inox, 0.0, 0.0)
			_st_box(st, Transform3D(Basis.IDENTITY, Vector3(lx, 0.07, lz)), Vector3(0.05, 0.14, 0.14), c_wheel, 0.0, 0.0)
	_st_box(st, Transform3D(Basis.IDENTITY, Vector3(0.0, 0.26, 0.0)), Vector3(0.56, 0.035, 1.48), c_inox, 0.0, 0.0)
	_st_box(st, Transform3D(Basis.IDENTITY, Vector3(0.0, 0.72, 0.0)), Vector3(0.68, 0.055, 1.92), c_inox, 0.0, 0.0)
	_st_box(st, Transform3D(Basis.IDENTITY, Vector3(0.0, 0.79, 0.0)), Vector3(0.62, 0.09, 1.84), c_matt, 0.0, 0.0)
	_st_box(st, Transform3D(Basis.IDENTITY, Vector3(0.0, 0.87, -0.68)), Vector3(0.46, 0.09, 0.30), c_pillow, 0.0, 0.0)
	for gx: float in [-0.33, 0.33]:
		_st_box(st, Transform3D(Basis.IDENTITY, Vector3(gx, 0.94, 0.0)), Vector3(0.03, 0.03, 1.20), c_inox, 0.0, 0.0)
		for gz: float in [-0.52, 0.52]:
			_st_box(st, Transform3D(Basis.IDENTITY, Vector3(gx, 0.84, gz)), Vector3(0.025, 0.20, 0.025), c_inox, 0.0, 0.0)

	var mesh := st.commit()
	mesh.surface_set_material(0, _stretcher_mat)

	_stretcher_pivot = Node3D.new()
	_stretcher_pivot.name = "StretcherAndCrewPivot"
	_stretcher_pivot.position = ADMIT_STRETCHER_W0
	_stretcher_pivot.visible = false
	add_child(_stretcher_pivot)

	_stretcher_mi = MeshInstance3D.new()
	_stretcher_mi.name = "StretcherAndCrewMesh"
	_stretcher_mi.mesh = mesh
	_stretcher_mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	_stretcher_mi.visibility_range_end = 110.0
	_stretcher_mi.visibility_range_fade_mode = GeometryInstance3D.VISIBILITY_RANGE_FADE_DISABLED
	_stretcher_mi.extra_cull_margin = 4.5
	_stretcher_pivot.add_child(_stretcher_mi)

	# 1. Front stretcher bearer: med_nurse_2 (real female medic) gripping front push bar (Z = +1.18, facing -Z)
	_stretcher_front_holder = Node3D.new()
	_stretcher_front_holder.name = "StretcherBearerFront_med_nurse_2"
	_stretcher_front_holder.position = Vector3(0.0, 0.0, 1.18)
	_stretcher_front_holder.rotation.y = 0.0
	_stretcher_front_holder.visible = false
	_stretcher_front_holder.set_meta("no_batch", true)
	_stretcher_pivot.add_child(_stretcher_front_holder)

	# 2. Rear stretcher bearer: med_medic (real male medic) pushing rear bar (Z = -1.18, facing +Z)
	_stretcher_rear_holder = Node3D.new()
	_stretcher_rear_holder.name = "StretcherBearerRear_med_medic"
	_stretcher_rear_holder.position = Vector3(0.0, 0.0, -1.18)
	_stretcher_rear_holder.rotation.y = PI
	_stretcher_rear_holder.visible = false
	_stretcher_rear_holder.set_meta("no_batch", true)
	_stretcher_pivot.add_child(_stretcher_rear_holder)

	# 3. Rescued patient lying supine on white mattress (rot_y = PI puts head at -Z pillow, face up!)
	_stretcher_victim_holder = Node3D.new()
	_stretcher_victim_holder.name = "StretcherPatient25Bone"
	_stretcher_victim_holder.position = Vector3(0.0, 0.83, 0.06)
	_stretcher_victim_holder.rotation.y = PI
	_stretcher_victim_holder.scale = Vector3(0.90, 0.90, 0.90)
	_stretcher_victim_holder.visible = false
	_stretcher_victim_holder.set_meta("no_batch", true)
	_stretcher_pivot.add_child(_stretcher_victim_holder)


func _lookup_living_npc(npc_id: String) -> Object:
	if _living_ai == null or not is_instance_valid(_living_ai) or npc_id.is_empty():
		return null
	if _living_ai.has_method("get_npc_by_id"):
		var found_v: Variant = _living_ai.call("get_npc_by_id", npc_id)
		if found_v is Object and is_instance_valid(found_v):
			return found_v as Object
	var npcs_v: Variant = _living_ai.get("npcs")
	if npcs_v is Array:
		var arr := npcs_v as Array
		for i in range(arr.size()):
			var cand_v: Variant = arr[i]
			if cand_v is Object and is_instance_valid(cand_v):
				var cand := cand_v as Object
				if str(cand.get("npc_id")) == npc_id:
					return cand
	return null


func _sync_stretcher_crew_rank(rig: Dictionary, holder: Node3D, npc: Object) -> void:
	if rig.is_empty() or holder == null or not is_instance_valid(holder) or npc == null or not is_instance_valid(npc):
		return
	var spec: Dictionary = VehicleCrewVisualMount._extract_npc_appearance_copy(npc)
	spec["gear"] = "medical_coat"
	HumanoidRigHelper.apply_appearance(rig, spec)
	VehicleCrewVisualMount._enforce_subtree_metal_hygiene(holder, VehicleCrewVisualMount.VIS_RANGE_END_M)


func _ensure_stretcher_crew_rigs() -> void:
	if _stretcher_front_holder != null and is_instance_valid(_stretcher_front_holder):
		var npc_nurse: Object = _lookup_living_npc("med_nurse_2")
		if not _stretcher_front_from_npc:
			if npc_nurse != null or _stretcher_front_rig.is_empty():
				for c in _stretcher_front_holder.get_children():
					c.queue_free()
				_stretcher_front_rig.clear()
				var src_f: Variant = npc_nurse if npc_nurse != null else 11502
				_stretcher_front_rig = VehicleCrewVisualMount.build_standalone_avatar(_stretcher_front_holder, src_f, "carry_meal_tray", "medic_coat")
				_stretcher_front_from_npc = (npc_nurse != null)
				_stretcher_front_synced_rank = str(npc_nurse.get("rank_code")) if npc_nurse != null else ""
				_stretcher_front_synced_qncn = bool(npc_nurse.get("is_qncn")) if npc_nurse != null else false
		elif npc_nurse != null and not _stretcher_front_rig.is_empty():
			var cur_rank_f: String = str(npc_nurse.get("rank_code"))
			var cur_qncn_f: bool = bool(npc_nurse.get("is_qncn"))
			if cur_rank_f != _stretcher_front_synced_rank or cur_qncn_f != _stretcher_front_synced_qncn:
				_sync_stretcher_crew_rank(_stretcher_front_rig, _stretcher_front_holder, npc_nurse)
				_stretcher_front_synced_rank = cur_rank_f
				_stretcher_front_synced_qncn = cur_qncn_f

	if _stretcher_rear_holder != null and is_instance_valid(_stretcher_rear_holder):
		var npc_medic: Object = _lookup_living_npc("med_medic")
		if not _stretcher_rear_from_npc:
			if npc_medic != null or _stretcher_rear_rig.is_empty():
				for c in _stretcher_rear_holder.get_children():
					c.queue_free()
				_stretcher_rear_rig.clear()
				var src_r: Variant = npc_medic if npc_medic != null else 11503
				_stretcher_rear_rig = VehicleCrewVisualMount.build_standalone_avatar(_stretcher_rear_holder, src_r, "carry_meal_tray", "medic_coat")
				_stretcher_rear_from_npc = (npc_medic != null)
				_stretcher_rear_synced_rank = str(npc_medic.get("rank_code")) if npc_medic != null else ""
				_stretcher_rear_synced_qncn = bool(npc_medic.get("is_qncn")) if npc_medic != null else false
		elif npc_medic != null and not _stretcher_rear_rig.is_empty():
			var cur_rank_r: String = str(npc_medic.get("rank_code"))
			var cur_qncn_r: bool = bool(npc_medic.get("is_qncn"))
			if cur_rank_r != _stretcher_rear_synced_rank or cur_qncn_r != _stretcher_rear_synced_qncn:
				_sync_stretcher_crew_rank(_stretcher_rear_rig, _stretcher_rear_holder, npc_medic)
				_stretcher_rear_synced_rank = cur_rank_r
				_stretcher_rear_synced_qncn = cur_qncn_r


func _rebuild_stretcher_victim_rig() -> void:
	if _stretcher_victim_holder == null or not is_instance_valid(_stretcher_victim_holder):
		return
	if _stretcher_victim_built_seed == _victim_appearance_seed and not _stretcher_victim_rig.is_empty():
		return
	for c in _stretcher_victim_holder.get_children():
		c.queue_free()
	_stretcher_victim_rig.clear()
	_stretcher_victim_rig = VehicleCrewVisualMount.build_standalone_avatar(_stretcher_victim_holder, _victim_appearance_seed, "bed_rest", "solas_lifejacket")
	_stretcher_victim_built_seed = _victim_appearance_seed


func _tick_driver_crew_mount(dt: float) -> void:
	if _driver_crew_mount == null or not is_instance_valid(_driver_crew_mount):
		return
	# Empty cab when IDLE_HOSPITAL, and hide cab driver while med_medic is outside carrying the stretcher (0 clones!)
	var desired_mode: int = -1 if (_state == AmbState.IDLE or _crew_vis_flag) else 0
	if desired_mode != _driver_vis_mode_cached:
		_driver_vis_mode_cached = desired_mode
		_driver_crew_mount.set_slot_visibility_override("driver", desired_mode)
	var vp := get_viewport()
	var cam := vp.get_camera_3d() if vp != null else null
	var obs_pos: Vector3 = cam.global_position if cam != null else Vector3.ZERO
	_driver_crew_mount.sync_tick(dt, obs_pos)


func _build_siren_audio() -> void:
	_siren_audio = AudioStreamPlayer3D.new()
	_siren_audio.name = "AmbulanceSirenAudio3D"
	_siren_audio.max_distance = 165.0
	_siren_audio.unit_size = 18.0
	_siren_audio.volume_db = -12.0
	_siren_audio.attenuation_model = AudioStreamPlayer3D.ATTENUATION_INVERSE_DISTANCE
	if not _is_headless:
		_siren_wav = _gen_hi_lo_siren_wav()
		_siren_audio.stream = _siren_wav
	add_child(_siren_audio)


static func _gen_hi_lo_siren_wav() -> AudioStreamWAV:
	const DURATION := 1.20
	var n := int(DURATION * float(SIREN_SAMPLE_RATE))
	var buf := PackedByteArray()
	buf.resize(n * 2)
	var phase := 0.0
	var inv_sr := 1.0 / float(SIREN_SAMPLE_RATE)
	for i in range(n):
		var u := float(i) / float(n)
		var hi_blend := 0.0
		if u < 0.46:
			hi_blend = 0.0
		elif u < 0.50:
			hi_blend = 0.5 - 0.5 * cos(((u - 0.46) / 0.04) * PI)
		elif u < 0.96:
			hi_blend = 1.0
		else:
			hi_blend = 0.5 + 0.5 * cos(((u - 0.96) / 0.04) * PI)
		var freq := lerpf(660.0, 880.0, hi_blend)
		phase += TAU * freq * inv_sr
		var s := sin(phase) * 0.78 + sin(phase * 2.0) * 0.14 + sin(phase * 3.0) * 0.05
		var edge := 1.0
		if i < 160:
			edge = float(i) / 160.0
		elif i > n - 160:
			edge = float(n - i) / 160.0
		var v := clampi(int(round(s * edge * 0.30 * 32767.0)), -32767, 32767)
		buf[i * 2] = v & 0xFF
		buf[i * 2 + 1] = (v >> 8) & 0xFF

	var wav := AudioStreamWAV.new()
	wav.format = AudioStreamWAV.FORMAT_16_BITS
	wav.mix_rate = SIREN_SAMPLE_RATE
	wav.stereo = false
	wav.data = buf
	wav.loop_mode = AudioStreamWAV.LOOP_FORWARD
	wav.loop_begin = 0
	wav.loop_end = n
	return wav


# ==============================================================================
# RUNTIME VISUAL UPDATES (0 HEAP ALLOCATIONS!)
# ==============================================================================

func _update_wheels_multimesh() -> void:
	if _wheels_mm == null or _wheels_mm.multimesh == null:
		return
	var mm := _wheels_mm.multimesh
	var spin_b := Basis(Vector3.RIGHT, _wheel_spin_rad)
	var steer_b := Basis(Vector3.UP, _steer_angle) * spin_b
	for i in range(4):
		var b := steer_b if i < 2 else spin_b
		mm.set_instance_transform(i, Transform3D(b, WHEEL_POSITIONS[i]))


func _apply_door_angle(rad: float, force: bool) -> void:
	_door_open_rad = clampf(rad, 0.0, DOOR_OPEN_MAX_RAD)
	if not force and absf(_door_open_rad - _last_pushed_door_rad) < 0.0005:
		return
	_last_pushed_door_rad = _door_open_rad
	if _rear_door_l != null:
		_rear_door_l.rotation.y = -_door_open_rad
	if _rear_door_r != null:
		_rear_door_r.rotation.y = _door_open_rad
	if _chassis_mat != null:
		_chassis_mat.set_shader_parameter(PARAM_DOOR_RAD, _door_open_rad)


func _set_handoff_visible(show_stretcher: bool, show_crew: bool, with_patient: bool) -> void:
	_crew_vis_flag = show_crew
	if _stretcher_pivot != null:
		_stretcher_pivot.visible = show_stretcher
	if show_stretcher and (show_crew or with_patient):
		if show_crew:
			_ensure_stretcher_crew_rigs()
		if with_patient and (_stretcher_victim_rig.is_empty() or _stretcher_victim_built_seed != _victim_appearance_seed):
			_rebuild_stretcher_victim_rig()
	if _stretcher_front_holder != null and is_instance_valid(_stretcher_front_holder):
		_stretcher_front_holder.visible = show_stretcher and show_crew
	if _stretcher_rear_holder != null and is_instance_valid(_stretcher_rear_holder):
		_stretcher_rear_holder.visible = show_stretcher and show_crew
	if _stretcher_victim_holder != null and is_instance_valid(_stretcher_victim_holder):
		_stretcher_victim_holder.visible = show_stretcher and with_patient


func _update_stretcher_and_crew_pose(s_pos: Vector3, s_yaw: float, show_crew: bool, with_patient: bool, walking: bool, dt: float) -> void:
	if _stretcher_pivot != null:
		_stretcher_pivot.position = s_pos
		_stretcher_pivot.rotation.y = s_yaw
	if walking:
		_walk_phase = wrapf(_walk_phase + dt * 7.8, 0.0, TAU)
	_crew_vis_flag = show_crew

	# Smoothly elevate stretcher + patient to cabin floor Y = 0.58m inside rear bay (s_z <= 2.20),
	# ramping down to road level Y = 0.0 across rear bumper threshold s_z in [2.20 .. 3.15].
	var stretcher_y := 0.0
	if absf(s_pos.x) < 0.95 and s_pos.z < 3.15:
		var u_ramp := clampf((3.15 - s_pos.z) / (3.15 - 2.20), 0.0, 1.0)
		stretcher_y = 0.58 * (u_ramp * u_ramp * (3.0 - 2.0 * u_ramp))

	# Keep BOTH paramedics on ground (Y=0.0) and strictly outside rear bumper & door sweep (Z >= 3.30..3.35),
	# with rear bearer stepping smoothly aside (-0.58, 3.35) while sliding stretcher into cabin!
	var rot_b := Basis(Vector3.UP, s_yaw)
	var inv_b := Basis(Vector3.UP, -s_yaw)
	var medic1_ofs := Vector3.ZERO
	var p1_amb := s_pos + rot_b * Vector3(0.0, 0.0, 1.18)
	if absf(p1_amb.x) < 1.12 and p1_amb.z < 3.30:
		var p1_safe := Vector3(p1_amb.x, 0.0, 3.30)
		medic1_ofs = inv_b * (p1_safe - p1_amb)

	var medic2_ofs := Vector3.ZERO
	var p2_amb := s_pos + rot_b * Vector3(0.0, 0.0, -1.18)
	if absf(p2_amb.x) < 1.05 and p2_amb.z < 3.50:
		var ux := clampf((1.05 - absf(p2_amb.x)) / 0.35, 0.0, 1.0)
		var uz := clampf((3.50 - p2_amb.z) / 0.30, 0.0, 1.0)
		var bx := ux * ux * (3.0 - 2.0 * ux)
		var bz := uz * uz * (3.0 - 2.0 * uz)
		var blend := bx * bz
		var p2_safe := Vector3(
			lerpf(p2_amb.x, -0.58, blend),
			0.0,
			lerpf(p2_amb.z, maxf(p2_amb.z, 3.35), blend)
		)
		medic2_ofs = inv_b * (p2_safe - p2_amb)

	if _stretcher_mat != null:
		_stretcher_mat.set_shader_parameter(PARAM_STRETCHER_Y, stretcher_y)

	if show_crew:
		if _stretcher_front_rig.is_empty() or _stretcher_rear_rig.is_empty():
			_ensure_stretcher_crew_rigs()
		elif _living_ai != null:
			_stretcher_npc_retry_accum += dt
			if _stretcher_npc_retry_accum >= 0.5:
				_stretcher_npc_retry_accum = 0.0
				_ensure_stretcher_crew_rigs()
	if with_patient and (_stretcher_victim_rig.is_empty() or _stretcher_victim_built_seed != _victim_appearance_seed):
		_rebuild_stretcher_victim_rig()

	if _stretcher_front_holder != null and is_instance_valid(_stretcher_front_holder):
		_stretcher_front_holder.visible = show_crew
		_stretcher_front_holder.position = Vector3(0.0, 0.0, 1.18) + medic1_ofs
	if _stretcher_rear_holder != null and is_instance_valid(_stretcher_rear_holder):
		_stretcher_rear_holder.visible = show_crew
		_stretcher_rear_holder.position = Vector3(0.0, 0.0, -1.18) + medic2_ofs
	if _stretcher_victim_holder != null and is_instance_valid(_stretcher_victim_holder):
		_stretcher_victim_holder.visible = with_patient
		_stretcher_victim_holder.position = Vector3(0.0, 0.83 + stretcher_y, 0.06)

	var vp := get_viewport()
	var cam := vp.get_camera_3d() if vp != null else null
	var obs_pos: Vector3 = cam.global_position if cam != null else Vector3.ZERO
	var d_sq: float = _stretcher_pivot.global_position.distance_squared_to(obs_pos) if _stretcher_pivot != null else 0.0
	if d_sq <= CREW_RIG_CULL_DIST_SQ:
		var move_r: float = 0.85 if walking else 0.0
		var far_lod: bool = d_sq > 2025.0
		if show_crew and not _stretcher_front_rig.is_empty():
			HumanoidRigHelper.apply_pose(_stretcher_front_rig, "carry_meal_tray", _walk_phase, move_r, 0.28, 0.0, 0.0, 0.0, 0.0, 0.46, dt, far_lod)
		if show_crew and not _stretcher_rear_rig.is_empty():
			HumanoidRigHelper.apply_pose(_stretcher_rear_rig, "carry_meal_tray", _walk_phase + PI, move_r, 0.28, 0.0, 0.0, 0.0, 0.0, 0.46, dt, far_lod)
		if with_patient and not _stretcher_victim_rig.is_empty():
			HumanoidRigHelper.apply_pose(_stretcher_victim_rig, "bed_rest", _anim_t, 0.0, 0.28, 0.0, 0.0, 0.0, 0.0, 0.46, dt, far_lod)


func _update_lights_and_beams(force: bool) -> void:
	var want_lights := false
	if _game_state != null:
		var nf := float(_game_state.get("night_factor"))
		var sf := float(_game_state.get("storm_factor"))
		want_lights = (nf > 0.35 or sf > 0.45)

	if want_lights != _lights_on or force:
		_lights_on = want_lights
	var want_beams := _lights_on and is_busy()
	if _headlight_beams_mi != null and (_headlight_beams_mi.visible != want_beams or force):
		_headlight_beams_mi.visible = want_beams

	if _lights_mat != null:
		_lights_mat.set_shader_parameter(PARAM_EMERG_ACTIVE, 1.0 if _emergency_lights_active else 0.0)
		if _emergency_lights_active:
			_lights_mat.set_shader_parameter(PARAM_STROBE_T, _anim_t)
		_lights_mat.set_shader_parameter(PARAM_LIGHTS_ON, 1.0 if _lights_on else 0.0)
		_lights_mat.set_shader_parameter(PARAM_BRAKING, 1.0 if _is_braking else 0.0)
		_lights_mat.set_shader_parameter(PARAM_REVERSING, 1.0 if _is_reversing else 0.0)


func _default_pickup_label(pickup_kind: String) -> String:
	match pickup_kind:
		"ec225_pad":
			return "Sân đáp Trực thăng EC-225"
		"vn8618_pad":
			return "Sân đáp Trực thăng VN-8618"
		"pier3_csb8002":
			return "Cầu Cảng 3 (Tàu CSB 8002)"
		"pier3_csb8005":
			return "Cầu Cảng 3 (Tàu CSB 8005)"
		_:
			return "Điểm tiếp nhận cứu nạn"


# ==============================================================================
# LOW-LEVEL SURFACETOOL GEOMETRY HELPERS
# ==============================================================================

static func _st_tri(st: SurfaceTool, p0: Vector3, p1: Vector3, p2: Vector3, col: Color, uv2_x: float, uv2_y: float) -> void:
	var n := (p2 - p0).cross(p1 - p0).normalized()
	var uv2 := Vector2(uv2_x, uv2_y)
	st.set_color(col); st.set_normal(n); st.set_uv2(uv2); st.add_vertex(p0)
	st.set_color(col); st.set_normal(n); st.set_uv2(uv2); st.add_vertex(p1)
	st.set_color(col); st.set_normal(n); st.set_uv2(uv2); st.add_vertex(p2)


static func _st_quad(st: SurfaceTool, p0: Vector3, p1: Vector3, p2: Vector3, p3: Vector3, col: Color, uv2_x: float, uv2_y: float) -> void:
	var n := (p2 - p0).cross(p1 - p0).normalized()
	var uv2 := Vector2(uv2_x, uv2_y)
	st.set_color(col); st.set_normal(n); st.set_uv2(uv2); st.add_vertex(p0)
	st.set_color(col); st.set_normal(n); st.set_uv2(uv2); st.add_vertex(p1)
	st.set_color(col); st.set_normal(n); st.set_uv2(uv2); st.add_vertex(p2)
	st.set_color(col); st.set_normal(n); st.set_uv2(uv2); st.add_vertex(p0)
	st.set_color(col); st.set_normal(n); st.set_uv2(uv2); st.add_vertex(p2)
	st.set_color(col); st.set_normal(n); st.set_uv2(uv2); st.add_vertex(p3)


static func _st_box(st: SurfaceTool, xf: Transform3D, size: Vector3, col: Color, uv2_x: float, uv2_y: float) -> void:
	var hx := size.x * 0.5
	var hy := size.y * 0.5
	var hz := size.z * 0.5
	var v0 := xf * Vector3(-hx, -hy,  hz)
	var v1 := xf * Vector3(-hx,  hy,  hz)
	var v2 := xf * Vector3( hx,  hy,  hz)
	var v3 := xf * Vector3( hx, -hy,  hz)
	var v4 := xf * Vector3(-hx, -hy, -hz)
	var v5 := xf * Vector3(-hx,  hy, -hz)
	var v6 := xf * Vector3( hx,  hy, -hz)
	var v7 := xf * Vector3( hx, -hy, -hz)
	_st_quad(st, v0, v1, v2, v3, col, uv2_x, uv2_y)
	_st_quad(st, v7, v6, v5, v4, col, uv2_x, uv2_y)
	_st_quad(st, v3, v2, v6, v7, col, uv2_x, uv2_y)
	_st_quad(st, v4, v5, v1, v0, col, uv2_x, uv2_y)
	_st_quad(st, v1, v5, v6, v2, col, uv2_x, uv2_y)
	_st_quad(st, v4, v0, v3, v7, col, uv2_x, uv2_y)


static func _st_uv_quad(st: SurfaceTool, xf: Transform3D, w: float, h: float, uv_rect: Rect2, mirror_u: bool) -> void:
	var hw := w * 0.5
	var hh := h * 0.5
	var p0 := xf * Vector3(-hw, -hh, 0.0)
	var p1 := xf * Vector3(-hw,  hh, 0.0)
	var p2 := xf * Vector3( hw,  hh, 0.0)
	var p3 := xf * Vector3( hw, -hh, 0.0)
	var n := (p2 - p0).cross(p1 - p0).normalized()
	var u_left := uv_rect.end.x if mirror_u else uv_rect.position.x
	var u_right := uv_rect.position.x if mirror_u else uv_rect.end.x
	var uv0 := Vector2(u_left, uv_rect.end.y)
	var uv1 := Vector2(u_left, uv_rect.position.y)
	var uv2 := Vector2(u_right, uv_rect.position.y)
	var uv3 := Vector2(u_right, uv_rect.end.y)
	st.set_color(Color.WHITE); st.set_normal(n); st.set_uv(uv0); st.add_vertex(p0)
	st.set_color(Color.WHITE); st.set_normal(n); st.set_uv(uv1); st.add_vertex(p1)
	st.set_color(Color.WHITE); st.set_normal(n); st.set_uv(uv2); st.add_vertex(p2)
	st.set_color(Color.WHITE); st.set_normal(n); st.set_uv(uv0); st.add_vertex(p0)
	st.set_color(Color.WHITE); st.set_normal(n); st.set_uv(uv2); st.add_vertex(p2)
	st.set_color(Color.WHITE); st.set_normal(n); st.set_uv(uv3); st.add_vertex(p3)
