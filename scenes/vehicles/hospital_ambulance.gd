extends Node3D
class_name HospitalAmbulance

## V11.0.0 — Autonomous Hospital Emergency Ambulance 115 ("Xe Cap Cuu 115")
## High-roof Hyundai Solati / Ford Transit Ambulance (5.45m x 2.15m x 2.48m),
## parked standby under HospitalEmergencyCanopy (-124.0, 2.48, -160.8), yaw = +PI * 0.5 (facing West -X).
##
## Metal iOS 30/60 FPS Guardrails:
## - Strictly <= 6 simultaneous Vehicle Draw Calls (4 DC day idle/drive, 5 DC night, 6 DC night + open stretcher):
##     1. ChassisAndDoorsMesh (1 DC: vertex-color PBR shader + vertex-pivoted RearDoorL/RearDoorR 120 deg)
##     2. WheelsMM            (1 DC: MultiMeshInstance3D 4 sculpted wheels, 2 front steering + 4 spinning)
##     3. EmergencyLightsMesh (1 DC: unshaded 5 Hz Red-Blue roof lightbar + headlight/brake/reverse lenses)
##     4. SignageMesh         (1 DC: crisp CPU ImageTexture "CAP CUU 115" flanks/roof + mirrored hood)
##     5. HeadlightBeamsMesh  (0 DC day / 1 DC night: merged twin additive volumetric cones, 0 dynamic lights!)
##     6. StretcherMesh       (0 DC closed / 1 DC open: wheeled stainless stretcher + covered victim swap)
## - ParamedicCrewGroup (2 HumanoidRigHelper military medics) hidden when idle/driving (0 DC),
##   shown exclusively during 6.0s pickup loading & 5.0s hospital admission handoffs.
## - ZERO dynamic outdoor OmniLight3D/SpotLight3D, ZERO shader discard, ZERO per-frame allocations,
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
const HOSPITAL_DOOR_WORLD := Vector3(-125.6, 2.48, -162.8)

const VEHICLE_LEN_M: float = 5.45
const VEHICLE_WIDTH_M: float = 2.15
const VEHICLE_HEIGHT_M: float = 2.48
const HALF_LEN_M: float = VEHICLE_LEN_M * 0.5
const HALF_WIDTH_M: float = VEHICLE_WIDTH_M * 0.5
const WHEEL_RADIUS_M: float = 0.36
const DOOR_HINGE_X: float = 0.98
const DOOR_HINGE_Y: float = 1.24
const DOOR_HINGE_Z: float = 2.66
const DOOR_OPEN_MAX_RAD: float = 2.0943951 # deg_to_rad(120.0)

const PRIORITY_CRUISE_SPEED_MPS: float = 9.5 # ~34.2 km/h emergency response speed
const CORNER_MIN_SPEED_MPS: float = 4.2
const ACCEL_MPS2: float = 4.0
const BRAKE_MPS2: float = 9.8
const YIELD_CHECK_INTERVAL: float = 1.0 / 15.0 # 15 Hz zero-alloc corridor check
const YIELD_DISTANCE_AHEAD_M: float = 10.0
const YIELD_WATCHDOG_SEC: float = 8.0
const WATCHDOG_BYPASS_SEC: float = 4.5
const TARGET_REFRESH_INTERVAL: float = 1.0
const HORN_COOLDOWN_SEC: float = 4.5

const LOADING_DURATION_SEC: float = 6.0
const ADMITTING_DURATION_SEC: float = 5.0
const SIREN_SAMPLE_RATE: int = 22050
const PARAMEDIC_POSE_INTERVAL: float = 0.08 # ~12.5 Hz smooth bone updates only during handoff

# Verified 100% paved asphalt/concrete outbound routes (zero grass/curb/column/lamp collisions!)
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
	Vector3(  36.0, 2.52, -278.5),
	Vector3(  36.0, 2.52, -283.5), # Clears ATC Tower NW corner (-279.7) cleanly!
	Vector3(  53.0, 2.585, -284.0),
	Vector3(  61.5, 2.585, -281.2),
	Vector3(  90.0, 2.585, -281.0),
	Vector3( 114.5, 2.585, -281.0),
	Vector3( 117.5, 2.585, -274.0),
	Vector3( 117.5, 2.60, -263.5),
	Vector3( 120.5, 2.62, -260.0), # EC-225 pickup stop beside Helipad H
]

const ROUTE_VN8618_OUT: Array[Vector3] = [
	Vector3(-124.0, 2.48, -160.8),
	Vector3(-142.0, 2.48, -161.0),
	Vector3(-142.0, 2.48, -196.0),
	Vector3( -78.0, 2.48, -196.0),
	Vector3( -18.0, 2.52, -196.0),
	Vector3(  24.0, 2.52, -196.0),
	Vector3(  24.0, 2.52, -230.0),
	Vector3(  24.0, 2.52, -254.0), # Airfield Main Gate (auto-lifts barriers at 16m!)
	Vector3(  24.0, 2.52, -261.5),
	Vector3(  36.0, 2.52, -278.5),
	Vector3(  36.0, 2.52, -283.5),
	Vector3(  53.0, 2.585, -284.0),
	Vector3(  61.5, 2.585, -281.2),
	Vector3(  90.0, 2.585, -281.0),
	Vector3( 114.5, 2.585, -281.0),
	Vector3( 117.5, 2.585, -274.0),
	Vector3( 117.5, 2.60, -263.5),
	Vector3( 120.5, 2.62, -260.0),
	Vector3( 128.0, 2.66, -257.2), # Skirts South edge of Helipad H clearing parked EC-225 & SE Fence (-253.6)
	Vector3( 143.5, 2.62, -260.0), # VN-8618 pickup stop beside Helipad H_Supply
]

# Pier 3 routes split cleanly into West lane (X=215.85) & East lane (X=220.15) to clear all centerline X=218 lamps/power boxes & gangways!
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
	Vector3( 216.5,  2.85,  54.0), # CSB 8005 West berth pickup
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
	Vector3(  14.0, 2.85,  -14.0), # Naval Pier Gate
	Vector3(  14.0, 2.85,   -2.0),
	Vector3( 126.0, 2.85,   -2.0),
	Vector3( 220.15, 2.85,  -2.0),
	Vector3( 220.15, 2.85,  16.0),
	Vector3( 220.15, 2.85,  46.0),
	Vector3( 219.5,  2.85,  54.0), # CSB 8002 East berth pickup
]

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

# Pre-allocated smoothed polyline route buffers (0 per-frame allocs!)
var _route_pts: PackedVector3Array = PackedVector3Array()
var _route_cum: PackedFloat32Array = PackedFloat32Array()
var _route_len: float = 0.0
var _route_dist: float = 0.0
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
var _yield_targets: Array[Node3D] = []
var _yield_target_tier: PackedByteArray = PackedByteArray() # 0=player, 1=npc, 2=vehicle/traffic, 3=aircraft
var _targets_cached: bool = false
var _target_refresh_timer: float = 0.0
var _target_refresh_retries: int = 0
var _yield_check_accum: float = 0.0
var _yielding: bool = false
var _yield_watchdog_t: float = 0.0
var _watchdog_bypass_t: float = 0.0
var _horn_cd: float = 0.0

# Scene nodes & owned GPU/audio resources
var _body_pivot: Node3D = null
var _rear_door_l: Node3D = null
var _rear_door_r: Node3D = null
var _chassis_mi: MeshInstance3D = null
var _chassis_mat: ShaderMaterial = null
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
var _stretcher_mat: StandardMaterial3D = null
var _stretcher_empty_mesh: ArrayMesh = null
var _stretcher_patient_mesh: ArrayMesh = null
var _paramedic_group: Node3D = null
var _paramedic_nodes: Array[Node3D] = []
var _paramedic_rigs: Array[Dictionary] = []
var _paramedic_pose_accum: float = 0.0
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
	_build_stretcher_and_paramedics()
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
	if _wheels_mm != null and is_instance_valid(_wheels_mm):
		if _wheels_mm.multimesh != null:
			_wheels_mm.multimesh.mesh = null
		_wheels_mm.multimesh = null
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
	_wheel_mat = null
	_lights_mat = null
	_signage_mat = null
	_signage_tex = null
	_beam_mat = null
	_stretcher_mat = null
	_stretcher_empty_mesh = null
	_stretcher_patient_mesh = null

	_paramedic_rigs.clear()
	_paramedic_nodes.clear()
	_paramedic_group = null
	_stretcher_pivot = null
	_stretcher_mi = null
	_rear_door_l = null
	_rear_door_r = null
	_body_pivot = null
	_nav_obstacle = null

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
	_set_handoff_crew_visible(false, false)

	_compile_smoothed_route(raw_pts)
	_emergency_lights_active = true
	_state = AmbState.EN_ROUTE_PICKUP
	_state_t = 0.0
	_update_lights_and_beams(true)

	var msg := "Xe Cấp Cứu 115 xuất kích từ Bệnh Viện Quân Dân Y tới %s!" % _pickup_label
	ambulance_status_changed.emit("en_route_pickup", msg)
	return true


func is_busy() -> bool:
	return _state != AmbState.IDLE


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
		# Cinematic 3/4 rear angle framing open 120-deg rear doors, 2 paramedics & wheeled stretcher!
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
			_cur_speed_mps = 0.0
			if _nav_obstacle != null:
				_nav_obstacle.velocity = Vector3.ZERO
			_step_admitting_patient(dt)
			_sync_siren_audio(false)
			_update_lights_and_beams(false)


# ==============================================================================
# DRIVING, CORNERING, YIELD BRAKING & HANDOFF STATE TRANSITIONS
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


func _build_return_route_for_kind(pickup_kind: String) -> Array[Vector3]:
	var pts: Array[Vector3] = []
	if pickup_kind == "pier3_csb8005":
		# Loop cleanly across open Z=54..55 apron from West berth onto East outbound lane (X=220.15) -> 0 obstacle clips!
		pts.append(Vector3(216.5, 2.85, 54.0))
		pts.append(Vector3(218.2, 2.85, 55.2))
		pts.append(Vector3(220.15, 2.85, 52.0))
		pts.append(Vector3(220.15, 2.85, 46.0))
		pts.append(Vector3(220.15, 2.85, 16.0))
		pts.append(Vector3(220.15, 2.85, -2.0))
		pts.append(Vector3(126.0, 2.85, -2.0))
		pts.append(Vector3(14.0, 2.85, -2.0))
		pts.append(Vector3(14.0, 2.85, -14.0))
		pts.append(Vector3(14.0, 2.52, -38.0))
		pts.append(Vector3(14.0, 2.52, -110.0))
		pts.append(Vector3(-24.0, 2.52, -116.0))
		pts.append(Vector3(-52.0, 2.52, -145.5))
		pts.append(Vector3(-92.0, 2.48, -145.5))
		pts.append(Vector3(-142.0, 2.48, -146.0))
		pts.append(Vector3(-142.0, 2.48, -161.0))
		pts.append(IDLE_POS)
		return pts

	if pickup_kind == "pier3_csb8002":
		# Loop cleanly across open Z=54..55 apron from East berth onto West outbound lane (X=215.85) -> 0 obstacle clips!
		pts.append(Vector3(219.5, 2.85, 54.0))
		pts.append(Vector3(217.8, 2.85, 55.2))
		pts.append(Vector3(215.85, 2.85, 52.0))
		pts.append(Vector3(215.85, 2.85, 46.0))
		pts.append(Vector3(215.85, 2.85, 16.0))
		pts.append(Vector3(215.85, 2.85, -2.0))
		pts.append(Vector3(126.0, 2.85, -2.0))
		pts.append(Vector3(14.0, 2.85, -2.0))
		pts.append(Vector3(14.0, 2.85, -14.0))
		pts.append(Vector3(14.0, 2.52, -38.0))
		pts.append(Vector3(14.0, 2.52, -110.0))
		pts.append(Vector3(-24.0, 2.52, -116.0))
		pts.append(Vector3(-52.0, 2.52, -145.5))
		pts.append(Vector3(-92.0, 2.48, -145.5))
		pts.append(Vector3(-142.0, 2.48, -146.0))
		pts.append(Vector3(-142.0, 2.48, -161.0))
		pts.append(IDLE_POS)
		return pts

	var out_pts := _get_outbound_route_for_kind(pickup_kind)
	for i in range(out_pts.size() - 1, -1, -1):
		pts.append(out_pts[i])
	return pts


func _compile_smoothed_route(raw_pts: Array[Vector3]) -> void:
	# Quadratic Bezier corner filleting stays strictly inside the road corner convex hull (0 curb overshoot!).
	var dense: Array[Vector3] = []
	var n := raw_pts.size()
	if n < 2:
		_route_pts = PackedVector3Array()
		_route_cum = PackedFloat32Array()
		_route_len = 0.0
		_route_dist = 0.0
		return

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
		var fillet := minf(minf(len_in * 0.34, len_out * 0.34), 3.4)
		var p_a := curr_p - dir_in * fillet
		var p_b := curr_p + dir_out * fillet
		const FILLET_STEPS := 5
		for si in range(FILLET_STEPS + 1):
			var u := float(si) / float(FILLET_STEPS)
			var omt := 1.0 - u
			var q := p_a * (omt * omt) + curr_p * (2.0 * omt * u) + p_b * (u * u)
			if dense[dense.size() - 1].distance_squared_to(q) > 0.04:
				dense.append(q)
	if dense[dense.size() - 1].distance_squared_to(raw_pts[n - 1]) > 0.01:
		dense.append(raw_pts[n - 1])

	var m := dense.size()
	_route_pts.resize(m)
	_route_cum.resize(m)
	var acc := 0.0
	for i in range(m):
		_route_pts[i] = dense[i]
		if i > 0:
			acc += dense[i - 1].distance_to(dense[i])
		_route_cum[i] = acc
	_route_len = maxf(acc, 0.01)
	_route_dist = 0.0


func _sample_route_pos(dist_m: float) -> Vector3:
	var n := _route_pts.size()
	if n == 0:
		return IDLE_POS
	if n == 1 or dist_m <= 0.0:
		return _route_pts[0]
	if dist_m >= _route_len:
		return _route_pts[n - 1]
	# Binary search on _route_cum (O(log N), 0 allocations!)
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
	var p0 := _sample_route_pos(maxf(dist_m - 0.6, 0.0))
	var p1 := _sample_route_pos(minf(dist_m + 0.6, _route_len))
	var d := p1 - p0
	d.y = 0.0
	var lsq := d.length_squared()
	if lsq > 0.00001:
		return d / sqrt(lsq)
	return Vector3(-sin(_cur_yaw), 0.0, -cos(_cur_yaw))


func _step_drive_along_route(dt: float) -> bool:
	if _route_len <= 0.01:
		return true

	# 1. Smart 15 Hz yield check with 8s deadlock watchdog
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

	# 2. Lookahead curvature corner slowdown + smooth arrival braking
	var dist_left := maxf(_route_len - _route_dist, 0.0)
	var t_now := _sample_route_tangent(_route_dist)
	var t_ahead := _sample_route_tangent(minf(_route_dist + 6.5, _route_len))
	var turn_cos := clampf(t_now.dot(t_ahead), -1.0, 1.0)
	var turn_rad := acos(turn_cos)
	var corner_factor := clampf(1.0 - (turn_rad / (PI * 0.55)) * 0.58, 0.42, 1.0)
	var target_speed := maxf(PRIORITY_CRUISE_SPEED_MPS * corner_factor, CORNER_MIN_SPEED_MPS)

	if _watchdog_bypass_t > 0.0:
		target_speed = minf(target_speed, 4.5)
	if dist_left < 14.0:
		var stop_spd := sqrt(maxf(2.0 * 3.0 * dist_left, 0.0))
		target_speed = minf(target_speed, maxf(stop_spd, 0.85))
	if _yielding:
		target_speed = 0.0

	var prev_speed := _cur_speed_mps
	if target_speed < _cur_speed_mps:
		_cur_speed_mps = move_toward(_cur_speed_mps, target_speed, BRAKE_MPS2 * dt)
	else:
		_cur_speed_mps = move_toward(_cur_speed_mps, target_speed, ACCEL_MPS2 * dt)

	var delta_dist := _cur_speed_mps * dt
	_route_dist = minf(_route_dist + delta_dist, _route_len)

	# 3. Position & smooth yaw tracking along local -Z forward convention
	var next_pos := _sample_route_pos(_route_dist)
	var next_tan := _sample_route_tangent(_route_dist)
	var desired_yaw := atan2(-next_tan.x, -next_tan.z)
	var yaw_diff := wrapf(desired_yaw - _cur_yaw, -PI, PI)
	var yaw_alpha := clampf(dt * (7.5 if _cur_speed_mps > 1.2 else 4.5), 0.0, 1.0)
	_cur_yaw = wrapf(_cur_yaw + yaw_diff * yaw_alpha, -PI, PI)

	global_position = next_pos
	rotation = Vector3(0.0, _cur_yaw, 0.0)

	# 4. Wheel rolling + front-axle steering + suspension pitch/heave
	var dyaw := wrapf(_cur_yaw - _prev_yaw, -PI, PI)
	_prev_yaw = _cur_yaw
	var raw_steer := 0.0
	if delta_dist > 0.004:
		raw_steer = clampf((dyaw / delta_dist) * 3.8, -0.46, 0.46)
	_steer_angle = lerpf(_steer_angle, raw_steer, clampf(dt * 8.0, 0.0, 1.0))
	_wheel_spin_rad = wrapf(_wheel_spin_rad - (delta_dist / WHEEL_RADIUS_M), -TAU * 100.0, TAU * 100.0)
	_update_wheels_multimesh()

	var accel := (_cur_speed_mps - prev_speed) / maxf(dt, 0.001)
	_is_braking = _yielding or (accel < -0.6)
	var target_pitch := clampf(accel * 0.0055, -0.036, 0.024)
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

	return (_route_len - _route_dist) <= 0.18


func _begin_loading_patient() -> void:
	_state = AmbState.LOADING_PATIENT
	_state_t = 0.0
	_cur_speed_mps = 0.0
	_steer_angle = 0.0
	_update_wheels_multimesh()
	if _body_pivot != null:
		_body_pivot.rotation.x = 0.0
		_body_pivot.position.y = 0.0
	_set_handoff_crew_visible(true, false)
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

	# Stretcher & 2 paramedics roll out (+0.8m -> +4.3m behind rear doors), load victim at t=2.8s, roll back into bay!
	var s_z := 0.85
	var walking := false
	if t < 0.75:
		s_z = 0.85
	elif t < 2.20:
		var u := clampf((t - 0.75) / 1.45, 0.0, 1.0)
		s_z = lerpf(0.85, 4.35, u * u * (3.0 - 2.0 * u))
		walking = true
	elif t < 3.45:
		s_z = 4.35
		if t >= 2.80 and not _patient_onboard:
			_patient_onboard = true
			_set_handoff_crew_visible(true, true)
	elif t < 5.15:
		var u := clampf((t - 3.45) / 1.70, 0.0, 1.0)
		s_z = lerpf(4.35, 0.85, u * u * (3.0 - 2.0 * u))
		walking = true
	else:
		s_z = 0.85
		if _paramedic_group != null and _paramedic_group.visible:
			_paramedic_group.visible = false

	_update_stretcher_and_paramedics_local(Vector3(0.0, 0.0, s_z), 0.0, walking, dt)

	if t >= LOADING_DURATION_SEC:
		_apply_door_angle(0.0, true)
		_set_handoff_crew_visible(false, true)
		patient_picked_up.emit(_pickup_kind, _victim_info.duplicate(true))
		var ret_pts := _build_return_route_for_kind(_pickup_kind)
		_compile_smoothed_route(ret_pts)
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
	_update_wheels_multimesh()
	if _body_pivot != null:
		_body_pivot.rotation.x = 0.0
		_body_pivot.position.y = 0.0
	_set_handoff_crew_visible(true, true)
	var msg := "Xe Cấp Cứu 115 đã về tới Mái che Cấp Cứu! Quân y đang đưa nạn nhân vào Bệnh Viện."
	ambulance_status_changed.emit("admitting_patient", msg)


func _step_admitting_patient(dt: float) -> void:
	var t := _state_t
	var door_target := DOOR_OPEN_MAX_RAD
	if t < 0.65:
		var u := clampf(t / 0.65, 0.0, 1.0)
		door_target = DOOR_OPEN_MAX_RAD * (u * u * (3.0 - 2.0 * u))
	elif t > ADMITTING_DURATION_SEC - 0.70:
		var u := clampf((ADMITTING_DURATION_SEC - t) / 0.70, 0.0, 1.0)
		door_target = DOOR_OPEN_MAX_RAD * (u * u * (3.0 - 2.0 * u))
	_apply_door_angle(door_target, false)

	# Compute exact local position of Hospital South Emergency Double Glass Door (-125.6, 2.48, -162.8)
	var door_local := to_local(HOSPITAL_DOOR_WORLD)
	door_local.y = 0.0
	var out_bay := Vector3(0.0, 0.0, 3.65)
	var in_bay := Vector3(0.0, 0.0, 0.85)

	var cur_spos := in_bay
	var cur_syaw := 0.0
	var walking := false
	if t < 0.65:
		cur_spos = in_bay
	elif t < 1.55:
		var u := clampf((t - 0.65) / 0.90, 0.0, 1.0)
		cur_spos = in_bay.lerp(out_bay, u * u * (3.0 - 2.0 * u))
		walking = true
	elif t < 3.15:
		var u := clampf((t - 1.55) / 1.60, 0.0, 1.0)
		var su := u * u * (3.0 - 2.0 * u)
		cur_spos = out_bay.lerp(door_local, su)
		var d_dir := door_local - out_bay
		if d_dir.length_squared() > 0.01:
			cur_syaw = atan2(d_dir.x, d_dir.z)
		walking = true
	elif t < 3.65:
		cur_spos = door_local
		if _patient_onboard:
			_patient_onboard = false
			_set_handoff_crew_visible(true, false)
	elif t < 4.30:
		var u := clampf((t - 3.65) / 0.65, 0.0, 1.0)
		cur_spos = door_local.lerp(in_bay, u * u * (3.0 - 2.0 * u))
		walking = true
	else:
		cur_spos = in_bay
		if _paramedic_group != null and _paramedic_group.visible:
			_paramedic_group.visible = false

	_update_stretcher_and_paramedics_local(cur_spos, cur_syaw, walking, dt)

	if t >= ADMITTING_DURATION_SEC:
		var admitted_info := _victim_info.duplicate(true)
		_apply_door_angle(0.0, true)
		_set_handoff_crew_visible(false, false)
		_emergency_lights_active = false
		_is_braking = false
		_is_reversing = false
		_cur_speed_mps = 0.0
		_steer_angle = 0.0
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
		var tier := 0
		if grp == "island_npcs":
			tier = 1
		elif grp == "interactable_vehicles":
			tier = 2
		elif grp == "airfield_aircraft":
			tier = 3
		var nodes := tree.get_nodes_in_group(grp)
		for n in nodes:
			if n == self or not (n is Node3D) or not is_instance_valid(n):
				continue
			var n3 := n as Node3D
			if _yield_targets.has(n3):
				continue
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
		if tier == 3:
			var apos: Vector3 = target.call("get_aircraft_world_pos") as Vector3 if target.has_method("get_aircraft_world_pos") else target.global_position
			if not apos.is_finite():
				continue
			var adiff := apos - v_pos
			if absf(adiff.y) > 5.0:
				continue
			adiff.y = 0.0
			var a_bumper := adiff.dot(fwd) - HALF_LEN_M
			if a_bumper >= -2.0 and a_bumper <= 16.0:
				if absf(adiff.dot(right)) <= 10.5:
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
# VISUAL RIG CONSTRUCTION (<= 6 SIMULTANEOUS VEHICLE DRAW CALLS, 0 DYNAMIC LIGHTS!)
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

	# DC #5: Merged Twin Additive Volumetric Night Headlight Cones (0 DC daytime, 1 DC night, 0 dynamic lights!)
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
	var c_skin := Color(0.84, 0.65, 0.51)
	var c_hair := Color(0.09, 0.08, 0.08)
	var c_uniform := Color(0.92, 0.95, 0.96)

	# --- 1. Underbody chassis floor & lower skirts (5.45m long, z in [-2.725..+2.725]) ---
	_st_box(st, Transform3D(Basis.IDENTITY, Vector3(0.0, 0.44, 0.0)), Vector3(2.04, 0.22, 5.24), c_bumper, 0.0, 0.5)
	_st_box(st, Transform3D(Basis.IDENTITY, Vector3(0.0, 0.48, -2.62)), Vector3(2.12, 0.34, 0.22), c_bumper, 0.0, 0.5)
	_st_box(st, Transform3D(Basis.IDENTITY, Vector3(0.0, 0.46,  2.66)), Vector3(2.12, 0.28, 0.16), c_bumper, 0.0, 0.5)
	# Rear step bumper chrome plate
	_st_box(st, Transform3D(Basis.IDENTITY, Vector3(0.0, 0.59, 2.71)), Vector3(1.88, 0.05, 0.14), c_chrome, 0.0, 0.0)

	# --- 2. Front engine hood, grille & sculpted cab nose (z in [-2.68..-1.15]) ---
	_st_box(st, Transform3D(Basis.IDENTITY, Vector3(0.0, 0.90, -2.20)), Vector3(2.08, 0.62, 0.96), c_white, 0.0, 0.0)
	# Sloped front hood cap
	_st_box(st, Transform3D(Basis(Vector3.RIGHT, 0.18), Vector3(0.0, 1.24, -2.14)), Vector3(1.98, 0.14, 0.98), c_white_hi, 0.0, 0.0)
	# Dark honeycomb front grille + chrome accent slats
	_st_box(st, Transform3D(Basis.IDENTITY, Vector3(0.0, 0.88, -2.69)), Vector3(1.26, 0.44, 0.05), c_grille, 0.0, 0.5)
	for gy: float in [0.76, 0.88, 1.00]:
		_st_box(st, Transform3D(Basis.IDENTITY, Vector3(0.0, gy, -2.715)), Vector3(1.18, 0.035, 0.025), c_chrome, 0.0, 0.0)

	# --- 3. Cab windshield pillars, dark-blue raked windshield & side windows + military medic driver ---
	# Left/Right A-pillars & B-pillars
	for sx: float in [-0.99, 0.99]:
		_st_box(st, Transform3D(Basis(Vector3.RIGHT, 0.36), Vector3(sx, 1.66, -1.52)), Vector3(0.11, 0.86, 0.12), c_white, 0.0, 0.0)
		_st_box(st, Transform3D(Basis.IDENTITY, Vector3(sx, 1.66, -0.80)), Vector3(0.12, 0.82, 0.16), c_white, 0.0, 0.0)
		# Lower front cab doors
		_st_box(st, Transform3D(Basis.IDENTITY, Vector3(sx, 0.92, -1.26)), Vector3(0.12, 0.78, 0.96), c_white, 0.0, 0.0)
		# Side cab tinted window panes
		_st_box(st, Transform3D(Basis.IDENTITY, Vector3(sx * 0.99, 1.62, -1.16)), Vector3(0.06, 0.58, 0.72), c_glass, 0.0, 1.0)
		# Side wing mirrors
		_st_box(st, Transform3D(Basis.IDENTITY, Vector3(sx * 1.09, 1.44, -1.58)), Vector3(0.16, 0.06, 0.06), c_bumper, 0.0, 0.5)
		_st_box(st, Transform3D(Basis.IDENTITY, Vector3(sx * 1.15, 1.50, -1.56)), Vector3(0.07, 0.24, 0.14), c_bumper, 0.0, 0.5)
	# Raked glossy dark-blue windshield + cab header brow
	_st_box(st, Transform3D(Basis(Vector3.RIGHT, 0.36), Vector3(0.0, 1.66, -1.55)), Vector3(1.88, 0.76, 0.05), c_glass, 0.0, 1.0)
	_st_box(st, Transform3D(Basis.IDENTITY, Vector3(0.0, 2.12, -1.28)), Vector3(2.04, 0.26, 0.68), c_white_hi, 0.0, 0.0)

	# Military medic driver silhouette seated inside left cabin (visible through front/side glazing!)
	_st_box(st, Transform3D(Basis.IDENTITY, Vector3(-0.44, 1.32, -1.18)), Vector3(0.38, 0.48, 0.24), c_uniform, 0.0, 0.5)
	_st_box(st, Transform3D(Basis.IDENTITY, Vector3(-0.44, 1.68, -1.18)), Vector3(0.20, 0.22, 0.20), c_skin, 0.0, 0.5)
	_st_box(st, Transform3D(Basis.IDENTITY, Vector3(-0.44, 1.79, -1.20)), Vector3(0.22, 0.08, 0.24), c_hair, 0.0, 0.5)
	# Dashboard & steering wheel rim
	_st_box(st, Transform3D(Basis.IDENTITY, Vector3(0.0, 1.24, -1.56)), Vector3(1.78, 0.26, 0.34), c_bumper, 0.0, 0.5)
	_st_box(st, Transform3D(Basis(Vector3.RIGHT, 0.45), Vector3(-0.44, 1.36, -1.42)), Vector3(0.30, 0.30, 0.05), c_grille, 0.0, 0.5)

	# --- 4. Hollow High-Roof Rear Medical Box (z in [-0.76..+2.64], open rear doorway!) ---
	# Left & Right insulated walls (hollow inside so open rear doors reveal medical cabin!)
	for sx: float in [-1.01, 1.01]:
		_st_box(st, Transform3D(Basis.IDENTITY, Vector3(sx, 1.44, 0.94)), Vector3(0.13, 1.78, 3.42), c_white, 0.0, 0.0)
		# Dark side medical bay upper windows
		_st_box(st, Transform3D(Basis.IDENTITY, Vector3(sx * 1.03, 1.76, 0.42)), Vector3(0.04, 0.48, 1.18), c_glass, 0.0, 1.0)
	# High sculpted roof shell (top at Y = 2.34m) + aerodynamic roof fairing
	_st_box(st, Transform3D(Basis.IDENTITY, Vector3(0.0, 2.29, 0.88)), Vector3(2.06, 0.12, 3.58), c_white_hi, 0.0, 0.0)
	_st_box(st, Transform3D(Basis(Vector3.RIGHT, 0.26), Vector3(0.0, 2.22, -1.04)), Vector3(1.98, 0.16, 0.54), c_white_hi, 0.0, 0.0)
	# Bulkhead separating cab & medical bay
	_st_box(st, Transform3D(Basis.IDENTITY, Vector3(0.0, 1.42, -0.76)), Vector3(1.90, 1.70, 0.08), c_cab_in, 0.0, 0.0)
	# Clean bright medical floor + interior cabinets (left) + paramedic squad bench (right)
	_st_box(st, Transform3D(Basis.IDENTITY, Vector3(0.0, 0.58, 0.94)), Vector3(1.92, 0.06, 3.40), c_floor, 0.0, 0.0)
	_st_box(st, Transform3D(Basis.IDENTITY, Vector3(-0.76, 1.32, 0.65)), Vector3(0.36, 1.38, 2.55), c_cab_in, 0.0, 0.0)
	_st_box(st, Transform3D(Basis.IDENTITY, Vector3(-0.57, 1.44, 0.65)), Vector3(0.03, 0.22, 2.30), c_teal, 0.0, 0.0)
	_st_box(st, Transform3D(Basis.IDENTITY, Vector3( 0.76, 0.86, 0.78)), Vector3(0.36, 0.46, 2.35), c_cab_in, 0.0, 0.0)
	_st_box(st, Transform3D(Basis.IDENTITY, Vector3( 0.76, 1.12, 0.78)), Vector3(0.34, 0.08, 2.30), c_teal, 0.0, 0.5)
	# Interior stainless oxygen bottle on forward-left bulkhead
	_st_box(st, Transform3D(Basis.IDENTITY, Vector3(-0.68, 1.05, -0.58)), Vector3(0.22, 0.86, 0.22), c_teal, 0.0, 0.0)

	# --- 5. Reflective Crimson Emergency Stripes & 3D Raised Medical Crosses (both flanks + roof!) ---
	for sx: float in [-1.08, 1.08]:
		# Main reflective red waist stripe along full body length
		_st_box(st, Transform3D(Basis.IDENTITY, Vector3(sx, 1.06, 0.14)), Vector3(0.024, 0.20, 4.92), c_red, 0.0, 0.0)
		# Upper crimson roof trim line
		_st_box(st, Transform3D(Basis.IDENTITY, Vector3(sx * 0.985, 2.22, 0.88)), Vector3(0.024, 0.09, 3.48), c_red, 0.0, 0.0)
		# Crisp 3D raised crimson Red Cross on rear medical box flanks (z = 1.65)
		_st_box(st, Transform3D(Basis.IDENTITY, Vector3(sx * 1.005, 1.68, 1.68)), Vector3(0.030, 0.56, 0.18), c_red, 0.0, 0.0)
		_st_box(st, Transform3D(Basis.IDENTITY, Vector3(sx * 1.005, 1.68, 1.68)), Vector3(0.030, 0.18, 0.56), c_red, 0.0, 0.0)
	# Front red stripe across lower hood fascia
	_st_box(st, Transform3D(Basis.IDENTITY, Vector3(0.0, 1.08, -2.69)), Vector3(2.04, 0.12, 0.03), c_red, 0.0, 0.0)
	# Large 3D Red Cross on van roof (visible from helicopters & ATC tower!)
	_st_box(st, Transform3D(Basis.IDENTITY, Vector3(0.0, 2.362, 1.52)), Vector3(0.96, 0.026, 0.30), c_red, 0.0, 0.0)
	_st_box(st, Transform3D(Basis.IDENTITY, Vector3(0.0, 2.362, 1.52)), Vector3(0.30, 0.026, 0.96), c_red, 0.0, 0.0)

	# --- 6. Wheel arch flares (4 corners) ---
	for wpos: Vector3 in WHEEL_POSITIONS:
		var sx_arch := signf(wpos.x) * 1.045
		_st_box(st, Transform3D(Basis.IDENTITY, Vector3(sx_arch, 0.78, wpos.z)), Vector3(0.10, 0.14, 0.86), c_bumper, 0.0, 0.5)

	# --- 7. Roof lightbar aluminum mount housing ---
	_st_box(st, Transform3D(Basis.IDENTITY, Vector3(0.0, 2.37, -0.82)), Vector3(1.48, 0.06, 0.34), c_bumper, 0.0, 0.5)

	# --- 8. Hinged Left Rear Door (UV2.x = -1.0, pivots around (-0.98, 1.24, 2.66) by -u_door_rad) ---
	_st_box(st, Transform3D(Basis.IDENTITY, Vector3(-0.50, 1.40, 2.65)), Vector3(0.95, 1.64, 0.09), c_white, -1.0, 0.0)
	_st_box(st, Transform3D(Basis.IDENTITY, Vector3(-0.50, 1.76, 2.67)), Vector3(0.68, 0.48, 0.07), c_glass, -1.0, 1.0)
	_st_box(st, Transform3D(Basis.IDENTITY, Vector3(-0.50, 1.06, 2.70)), Vector3(0.94, 0.20, 0.024), c_red, -1.0, 0.0)
	_st_box(st, Transform3D(Basis.IDENTITY, Vector3(-0.50, 1.38, 2.705)), Vector3(0.36, 0.11, 0.024), c_red, -1.0, 0.0)
	_st_box(st, Transform3D(Basis.IDENTITY, Vector3(-0.50, 1.38, 2.705)), Vector3(0.11, 0.36, 0.024), c_red, -1.0, 0.0)
	_st_box(st, Transform3D(Basis.IDENTITY, Vector3(-0.12, 1.18, 2.71)), Vector3(0.05, 0.18, 0.04), c_bumper, -1.0, 0.5)

	# --- 9. Hinged Right Rear Door (UV2.x = +1.0, pivots around (+0.98, 1.24, 2.66) by +u_door_rad) ---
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

	# 16-segment sculpted cylinder oriented along local X axis (so rotation.x rolls the wheel!)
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
		# Tread cylinder band
		var tl0 := Vector3(-half_w, c0 * r_outer, s0 * r_outer)
		var tl1 := Vector3(-half_w, c1 * r_outer, s1 * r_outer)
		var tr0 := Vector3( half_w, c0 * r_outer, s0 * r_outer)
		var tr1 := Vector3( half_w, c1 * r_outer, s1 * r_outer)
		_st_quad(st, tl0, tr0, tr1, tl1, c_tire, 0.0, 0.0)
		# Both outer & inner sidewalls + alloy rims (strictly CW outward-facing!)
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
	# 1-DC unshaded emissive shader: Red-Blue roof lightbar (5 Hz alternating when active)
	# + warm headlight lenses + crimson brake/tail lenses + white reverse lenses (0 dynamic lights, 0 discard!)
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
		// Left Blue roof strobe bank (5 Hz alternating phase A)
		float ph = step(0.0, sin(u_strobe_t * 31.4159265));
		boost = mix(0.22, mix(0.32, 3.6, ph), u_emergency_active);
	} else if (v_tag > -0.5 && v_tag < 0.5) {
		// Center white double-flash strobe
		float ph_c = step(0.45, abs(sin(u_strobe_t * 62.831853)));
		boost = mix(0.24, mix(0.35, 3.2, ph_c), u_emergency_active);
	} else if (v_tag > 0.5 && v_tag < 1.5) {
		// Right Red roof strobe bank (5 Hz alternating phase B)
		float ph_r = 1.0 - step(0.0, sin(u_strobe_t * 31.4159265));
		boost = mix(0.22, mix(0.32, 3.6, ph_r), u_emergency_active);
	} else if (v_tag > 1.5 && v_tag < 2.5) {
		// Front headlight lenses
		boost = mix(0.45, 3.4, max(u_lights_on, u_emergency_active * 0.85));
	} else if (v_tag > 2.5 && v_tag < 3.5) {
		// Rear crimson brake & tail light lenses
		float tail_b = mix(0.28, 1.15, u_lights_on);
		boost = mix(tail_b, 3.5, u_braking);
	} else {
		// Rear white reverse lenses
		boost = mix(0.24, 2.8, u_reversing);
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

	# Roof emergency lightbar (top at Y = 2.48m -> exact vehicle height 2.48m!)
	_st_box(st, Transform3D(Basis.IDENTITY, Vector3(-0.46, 2.435, -0.82)), Vector3(0.50, 0.09, 0.28), c_blue, -1.0, 0.0)
	_st_box(st, Transform3D(Basis.IDENTITY, Vector3( 0.00, 2.435, -0.82)), Vector3(0.32, 0.09, 0.28), c_white, 0.0, 0.0)
	_st_box(st, Transform3D(Basis.IDENTITY, Vector3( 0.46, 2.435, -0.82)), Vector3(0.50, 0.09, 0.28), c_red, 1.0, 0.0)
	# Rear upper corner blue/red repeater strobes on roof rear fascia
	_st_box(st, Transform3D(Basis.IDENTITY, Vector3(-0.78, 2.28, 2.68)), Vector3(0.22, 0.09, 0.04), c_blue, -1.0, 0.0)
	_st_box(st, Transform3D(Basis.IDENTITY, Vector3( 0.78, 2.28, 2.68)), Vector3(0.22, 0.09, 0.04), c_red, 1.0, 0.0)
	# Front grille mini alternating wig-wag LEDs
	_st_box(st, Transform3D(Basis.IDENTITY, Vector3(-0.28, 0.94, -2.725)), Vector3(0.16, 0.06, 0.025), c_blue, -1.0, 0.0)
	_st_box(st, Transform3D(Basis.IDENTITY, Vector3( 0.28, 0.94, -2.725)), Vector3(0.16, 0.06, 0.025), c_red, 1.0, 0.0)

	# Front headlight lenses (left & right)
	for sx: float in [-0.78, 0.78]:
		_st_box(st, Transform3D(Basis.IDENTITY, Vector3(sx, 0.92, -2.695)), Vector3(0.32, 0.16, 0.04), c_head, 2.0, 0.0)
	# Rear vertical tail/brake light columns + lower white reverse lenses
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
	# 1-DC crisp CPU ImageTexture signage: Left & Right flanks "CAP CUU 115",
	# Roof "115 · CAP CUU", and Front Hood MIRRORED "CAP CUU 115" (visibility_range_end = 90.0)!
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

	# 1. Left flank (-X) reading normal from left side (-X normal)
	_st_uv_quad(st, Transform3D(Basis(Vector3.UP, -PI * 0.5), Vector3(-1.095, 1.38, 0.28)), 1.88, 0.34, uv_flank, false)
	# 2. Right flank (+X) reading normal from right side (+X normal)
	_st_uv_quad(st, Transform3D(Basis(Vector3.UP, PI * 0.5), Vector3(1.095, 1.38, 0.28)), 1.88, 0.34, uv_flank, false)
	# 3. Roof top (+Y) facing upward for aerial / ATC visibility
	_st_uv_quad(st, Transform3D(Basis(Vector3.RIGHT, -PI * 0.5), Vector3(0.0, 2.362, 0.24)), 1.56, 0.44, uv_roof, false)
	# 4. Front Hood MIRRORED "CAP CUU 115" (mirror_u = true so rearview mirrors read right-way-round!)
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

	# Top half (0..512, 0..128): Bold red "CẤP CỨU 115" on clean medical white band
	img.fill_rect(Rect2i(0, 0, W, 128), c_white)
	img.fill_rect(Rect2i(8, 8, W - 16, 4), c_red)
	img.fill_rect(Rect2i(8, 116, W - 16, 4), c_red)
	TruongSaIsland._lm_draw_text_centered(img, "CẤP CỨU 115", 256.0, 30.0, 26.0, 68.0, 6.5, 7.0, c_red)

	# Bottom half (0..512, 128..256): Roof badge "115 · CẤP CỨU"
	img.fill_rect(Rect2i(0, 128, W, 128), c_white)
	img.fill_rect(Rect2i(10, 136, W - 20, 5), c_red)
	img.fill_rect(Rect2i(10, 243, W - 20, 5), c_red)
	TruongSaIsland._lm_draw_text_centered(img, "115 · CẤP CỨU", 256.0, 158.0, 22.0, 64.0, 5.5, 6.5, c_navy)

	img.generate_mipmaps()
	return ImageTexture.create_from_image(img)


func _build_night_headlight_beams() -> void:
	# 1-DC merged twin additive volumetric headlight cones (0 dynamic lights, 0 DC daytime!)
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


func _build_stretcher_and_paramedics() -> void:
	_stretcher_mat = StandardMaterial3D.new()
	_stretcher_mat.vertex_color_use_as_albedo = true
	_stretcher_mat.albedo_color = Color.WHITE
	_stretcher_mat.roughness = 0.56
	_stretcher_mat.metallic = 0.22

	_stretcher_empty_mesh = _build_stretcher_mesh(false)
	_stretcher_patient_mesh = _build_stretcher_mesh(true)

	_stretcher_pivot = Node3D.new()
	_stretcher_pivot.name = "StretcherPivot"
	_stretcher_pivot.position = Vector3(0.0, 0.0, 0.85)
	_stretcher_pivot.visible = false
	add_child(_stretcher_pivot)

	_stretcher_mi = MeshInstance3D.new()
	_stretcher_mi.name = "StretcherMesh"
	_stretcher_mi.mesh = _stretcher_empty_mesh
	_stretcher_mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	_stretcher_mi.visibility_range_end = 110.0
	_stretcher_pivot.add_child(_stretcher_mi)

	# 2 Military Paramedics using HumanoidRigHelper (hidden when idle/driving -> 0 DC!)
	_paramedic_group = Node3D.new()
	_paramedic_group.name = "ParamedicCrewGroup"
	_paramedic_group.visible = false
	add_child(_paramedic_group)

	var crew_specs: Array[Dictionary] = [
		{
			"name": "Paramedic_1",
			"body_type": "male_adult",
			"offset": Vector3(-0.62, 0.0, 0.85),
			"spec": {
				"uniform_style": "medical_blouse",
				"gear": "medical_coat",
				"hat": "field_cap",
				"hat_color": Color(0.18, 0.34, 0.20),
				"skin_tone": "male_medium",
				"shirt": Color(0.96, 0.98, 0.99),
				"trousers": Color(0.16, 0.24, 0.32),
				"shoes": Color(0.10, 0.11, 0.12),
			},
		},
		{
			"name": "Paramedic_2",
			"body_type": "female_adult",
			"offset": Vector3(0.62, 0.0, 0.85),
			"spec": {
				"uniform_style": "medical_blouse",
				"hat": "nurse_cap",
				"skin_tone": "female_fair",
				"shirt": Color(0.96, 0.98, 0.99),
				"trousers": Color(0.18, 0.28, 0.36),
				"shoes": Color(0.92, 0.94, 0.96),
			},
		},
	]
	for cfg: Dictionary in crew_specs:
		var holder := Node3D.new()
		holder.name = str(cfg["name"])
		holder.position = cfg["offset"] as Vector3
		_paramedic_group.add_child(holder)
		var rig := HumanoidRigHelper.build_character_rig(holder, false, str(cfg["body_type"]))
		if not rig.is_empty():
			HumanoidRigHelper.apply_appearance(rig, cfg["spec"] as Dictionary)
			var bm := rig.get("body_mesh") as MeshInstance3D
			if bm != null:
				bm.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
				bm.visibility_range_end = 75.0
			HumanoidRigHelper.apply_pose(rig, "idle", 0.0, 0.0, 0.0, 0.0, 1.0)
			_paramedic_nodes.append(holder)
			_paramedic_rigs.append(rig)


func _build_stretcher_mesh(with_patient: bool) -> ArrayMesh:
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)

	var c_inox := Color(0.80, 0.84, 0.88)
	var c_wheel := Color(0.12, 0.13, 0.15)
	var c_matt := Color(0.18, 0.56, 0.64)
	var c_pillow := Color(0.96, 0.97, 0.98)
	var c_red := Color(0.86, 0.16, 0.14)
	var c_blanket := Color(0.24, 0.64, 0.78)
	var c_skin := Color(0.76, 0.55, 0.40)
	var c_hair := Color(0.10, 0.09, 0.09)

	# 4 legs + caster wheels + stainless X-undercarriage + flatbed (aligned along local Z)
	for lx: float in [-0.28, 0.28]:
		for lz: float in [-0.74, 0.74]:
			_st_box(st, Transform3D(Basis.IDENTITY, Vector3(lx, 0.38, lz)), Vector3(0.04, 0.64, 0.04), c_inox, 0.0, 0.0)
			_st_box(st, Transform3D(Basis.IDENTITY, Vector3(lx, 0.07, lz)), Vector3(0.05, 0.14, 0.14), c_wheel, 0.0, 0.0)
	_st_box(st, Transform3D(Basis.IDENTITY, Vector3(0.0, 0.26, 0.0)), Vector3(0.56, 0.035, 1.48), c_inox, 0.0, 0.0)
	_st_box(st, Transform3D(Basis.IDENTITY, Vector3(0.0, 0.72, 0.0)), Vector3(0.68, 0.055, 1.92), c_inox, 0.0, 0.0)
	# Mattress, pillow, red trauma strap & foldable side guardrails
	_st_box(st, Transform3D(Basis.IDENTITY, Vector3(0.0, 0.79, 0.0)), Vector3(0.62, 0.09, 1.84), c_matt, 0.0, 0.0)
	_st_box(st, Transform3D(Basis.IDENTITY, Vector3(0.0, 0.87, -0.68)), Vector3(0.46, 0.09, 0.30), c_pillow, 0.0, 0.0)
	for gx: float in [-0.33, 0.33]:
		_st_box(st, Transform3D(Basis.IDENTITY, Vector3(gx, 0.94, 0.0)), Vector3(0.03, 0.03, 1.20), c_inox, 0.0, 0.0)
		for gz: float in [-0.52, 0.52]:
			_st_box(st, Transform3D(Basis.IDENTITY, Vector3(gx, 0.84, gz)), Vector3(0.025, 0.20, 0.025), c_inox, 0.0, 0.0)

	if with_patient:
		# Rescued fisherman lying safely on stretcher under medical teal blanket & red safety belt!
		_st_box(st, Transform3D(Basis.IDENTITY, Vector3(0.0, 0.97, -0.66)), Vector3(0.19, 0.18, 0.22), c_skin, 0.0, 0.0)
		_st_box(st, Transform3D(Basis.IDENTITY, Vector3(0.0, 1.04, -0.70)), Vector3(0.20, 0.08, 0.18), c_hair, 0.0, 0.0)
		_st_box(st, Transform3D(Basis.IDENTITY, Vector3(0.0, 0.94, -0.34)), Vector3(0.42, 0.20, 0.38), c_blanket, 0.0, 0.0)
		_st_box(st, Transform3D(Basis.IDENTITY, Vector3(0.0, 0.93,  0.24)), Vector3(0.46, 0.19, 0.94), c_blanket, 0.0, 0.0)
		_st_box(st, Transform3D(Basis.IDENTITY, Vector3(0.0, 1.035, -0.18)), Vector3(0.48, 0.03, 0.08), c_red, 0.0, 0.0)
		_st_box(st, Transform3D(Basis.IDENTITY, Vector3(0.0, 1.030,  0.34)), Vector3(0.48, 0.03, 0.08), c_red, 0.0, 0.0)

	var mesh := st.commit()
	mesh.surface_set_material(0, _stretcher_mat)
	return mesh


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
	# Gentle, authentic 2-tone Hi-Lo emergency siren (660 Hz -> 880 Hz, 1.20s seamless loop!)
	const DURATION := 1.20
	var n := int(DURATION * float(SIREN_SAMPLE_RATE))
	var buf := PackedByteArray()
	buf.resize(n * 2)
	var phase := 0.0
	var inv_sr := 1.0 / float(SIREN_SAMPLE_RATE)
	for i in range(n):
		var u := float(i) / float(n)
		# Smooth cosine transition between 660 Hz (Lo) and 880 Hz (Hi)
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
		# Soft envelope at loop boundary so 0 click occurs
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


func _set_handoff_crew_visible(active: bool, with_patient: bool) -> void:
	if _stretcher_pivot != null:
		_stretcher_pivot.visible = active
	if _stretcher_mi != null:
		_stretcher_mi.mesh = _stretcher_patient_mesh if with_patient else _stretcher_empty_mesh
	if _paramedic_group != null:
		_paramedic_group.visible = active


func _update_stretcher_and_paramedics_local(s_pos: Vector3, s_yaw: float, walking: bool, dt: float) -> void:
	if _stretcher_pivot != null:
		_stretcher_pivot.position = s_pos
		_stretcher_pivot.rotation.y = s_yaw
	if _paramedic_group == null or not _paramedic_group.visible:
		return
	var sb := Basis(Vector3.UP, s_yaw)
	var left_off := sb * Vector3(-0.62, 0.0, -0.15)
	var right_off := sb * Vector3(0.62, 0.0, 0.25)
	if _paramedic_nodes.size() >= 2:
		_paramedic_nodes[0].position = s_pos + left_off
		_paramedic_nodes[0].rotation.y = s_yaw + (PI if not walking else 0.0)
		_paramedic_nodes[1].position = s_pos + right_off
		_paramedic_nodes[1].rotation.y = s_yaw + (PI if not walking else 0.0)

	_paramedic_pose_accum += dt
	if _paramedic_pose_accum >= PARAMEDIC_POSE_INTERVAL:
		var pose_dt := _paramedic_pose_accum
		_paramedic_pose_accum = 0.0
		var act := "walk" if walking else "examine_med"
		var spd := 1.45 if walking else 0.0
		for i in range(_paramedic_rigs.size()):
			HumanoidRigHelper.apply_pose(_paramedic_rigs[i], act, _anim_t + float(i) * 1.1, spd, 0.0, 0.0, pose_dt)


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
