extends Node3D
class_name AirfieldSecurityAndUAV

## V3.0 Wave 3 — Airfield 09/27 Security Perimeter Fence, Automated Guarded Main Gate &
## UAV Battalion Complex (Operations Exterior, Vaulted Maintenance Hangar, Barracks Exterior,
## 3 Parked MALE UAVs [UAV-02..04], and Autonomous Patrol UAV-01 with Live EO/IR Camera Feed).
##
## Metal iOS 60 FPS Guardrails:
## - Strictly 0 dynamic OmniLight3D / SpotLight3D outdoors (emissive LEDs & HDR nav lights only).
## - Perimeter Fence batched via WorldBuilderUtils.batch_static_meshes -> 4 DC (< 5 DC).
## - Total module draw calls -> 17 DC (< 18 DC), keeping live island GPU well under 315 DC.
## - ONE combined StaticBody3D (Layer 1) with clean openings at Main Gate x in [+18, +30], Passenger Gate x in [+72, +80], & Heli Crew (122, -254).
## - Clean _exit_tree() stopping & nulling AudioStreamPlayer3D stream -> 0 ObjectDB leaks.

const GROUND_Y: float = 2.52
const CURB_BOTTOM_Y: float = 2.28
const GATE_CENTER := Vector3(24.0, GROUND_Y, -254.0)
const GATE_TRIGGER_RADIUS: float = 10.5
const BARRIER_OPEN_DEG: float = 76.0
const BARRIER_ARM_LEN: float = 4.80
const BARRIER_HALF_SPAN: float = 5.70
const BARRIER_PIVOT_Y: float = GROUND_Y + 0.90
const BARRIER_PIVOT_Z: float = -255.20
const BARRIER_OPEN_SPEED_DEG: float = 115.0
const BARRIER_CLOSE_SPEED_DEG: float = 85.0
const GATE_HOLD_OPEN_SEC: float = 1.25

const TERM_GATE_CENTER := Vector3(76.0, GROUND_Y, -254.0)
const TERM_GATE_TRIGGER_RADIUS: float = 9.5
const VEHICLE_GATE_EXTRA_RADIUS: float = 3.0
const TERM_BARRIER_HALF_SPAN: float = 4.10
const TERM_BARRIER_SCALE_X: float = 0.81
const TERM_BARRIER_PIVOT_Z: float = -255.15

enum UAVState {
	STANDBY = 0,
	AUTO_PATROL = 1,
	MANUAL_PILOT = 2,
	RETURN_TO_ORBIT = 3,
	TAXI_OUT = 4,
	RUNWAY_TAKEOFF = 5,
	CLIMB_TO_ORBIT = 6,
	APPROACH_LANDING = 7,
	LANDING_ROLLOUT = 8,
	TAXI_IN = 9,
}

const UAV01_CALLSIGN: String = "UAV-01"
const UAV01_AIRCRAFT_ID: String = "uav01"
const UAV01_HANGAR_POS := Vector3(-116.0, GROUND_Y, -274.5)
const UAV01_HANGAR_YAW: float = PI
const UAV01_LAUNCH_POS := Vector3(-116.0, 164.0, -240.0) # Clear of Runway 09/27 centerline (-326) & rotorcraft altitudes
const UAV01_LAUNCH_YAW: float = PI * 0.5 # Heading East (+X) parallel to Runway 09/27
const UAV01_LAUNCH_SPEED_MPS: float = 25.8
const UAV01_ORBIT_CENTER := Vector3(0.0, 164.0, -180.0)
const UAV01_ORBIT_RX: float = 260.0 # Widened ellipse so physical bank stays smooth <= 22 deg!
const UAV01_ORBIT_RZ: float = 210.0
const UAV01_ALTITUDE_M: float = 164.0
const UAV01_ALT_WAVE_M: float = 4.0 # Gentle wave strictly inside Y = 160..168m (clear of C-295M 195m & CASA 95/125m)
const UAV01_CRUISE_SPEED_MPS: float = 25.8 # 92.9 km/h authentic MALE endurance loiter speed (bank <= 21.8 deg!)
const UAV01_MIN_SPEED_MPS: float = 16.0
const UAV01_MAX_SPEED_MPS: float = 48.0
const UAV01_MIN_ALT_M: float = 18.0
const UAV01_MAX_ALT_M: float = 260.0
const UAV01_MAX_FLIGHT_RADIUS_M: float = 2600.0
const UAV01_SOFT_RADIUS_M: float = 2550.0
const UAV01_RWY_Y: float = 2.60
const UAV01_RWY_Z: float = -326.0
const UAV01_VR_MPS: float = 22.0
const UAV01_GLIDE_SLOPE_TAN: float = 0.0629 # 3.60 deg glideslope matching calibrated PAPI-4!
const UAV01_TOUCHDOWN_AIM_X: float = -124.0
const UAV01_FLARE_START_AGL_M: float = 7.5
const UAV01_MAX_CLIMB_AUTO_MPS: float = 5.5
const UAV01_MAX_CLIMB_MANUAL_MPS: float = 7.5
const UAV01_MAX_PITCH_MANUAL_RAD: float = 0.2443461 # deg_to_rad(14.0)
const UAV01_MAX_BANK_MANUAL_RAD: float = 0.4537856  # deg_to_rad(26.0)
const UAV01_MAX_BANK_AUTO_RAD: float = 0.3839724    # deg_to_rad(22.0)
const UAV01_TAXI_SPEED_MPS: float = 5.2
const UAV01_APRON_TAXI_SPEED_MPS: float = 2.0 # Slow apron speed guarantees >= 11m clearance from all 3 parked UAVs!
const UAV01_TAXI_TURN_RATE: float = 0.52
const UAV01_RWY_TURN_RADIUS_M: float = 1.0
const UAV01_HOLD_CENTER := Vector3(-1580.0, 112.0, -620.0)
const UAV01_HOLD_RADIUS: float = 230.0
const UAV01_LOOK_TARGET := Vector3(0.0, 3.0, -180.0)

## Pre-allocated zero-collision UAV-01 ground & approach routes (Z=-285.5 clears Hangar roof -279.35 by +1.03m & UAV-02/03 tails by +2.68m!)
const UAV_TAXI_OUT_PRE_HOLD: Array[Vector3] = [
	Vector3(-116.0, GROUND_Y, -285.5),
	Vector3(-80.0, GROUND_Y, -285.5),
	Vector3(-80.0, GROUND_Y, -301.5),
	Vector3(-68.0, 2.57, -301.5),
]
const UAV_TAXI_OUT_RWY09: Array[Vector3] = [
	Vector3(-46.0, 2.57, -304.2),
	Vector3(-46.0, 2.60, -326.0),
	Vector3(-130.0, 2.60, -326.0),
	Vector3(-152.0, 2.60, -327.0),
]
const UAV_APPROACH_VECTOR_PTS: Array[Vector3] = [
	Vector3(-820.0, 132.0, -760.0),
	Vector3(-1780.0, 112.0, -760.0),
	Vector3(-2180.0, 102.0, -620.0),
	Vector3(-2020.0, 96.0, -326.0),
	Vector3(-1560.0, 94.0, -326.0),
]
const UAV_TAXI_IN_PTS: Array[Vector3] = [
	Vector3(-46.0, 2.60, -326.0),
	Vector3(-46.0, 2.59, -314.0),
	Vector3(-46.0, 2.57, -304.2),
	Vector3(-80.0, GROUND_Y, -301.5),
	Vector3(-80.0, GROUND_Y, -285.5),
	Vector3(-116.0, GROUND_Y, -285.5),
]
const UAV_APRON_CAM_POS := Vector3(-90.0, 14.0, -274.0)
const UAV_APRON_CAM_TARGET := Vector3(-118.0, 3.0, -296.0)
const UAV_AUDIO_SAMPLE_RATE: int = 22050
const UAV_AUDIO_FADE_SEC: float = 0.14
const UAV_TRAIL_MAX_POINTS: int = 32
const UAV_TRAIL_SAMPLE_INTERVAL: float = 0.045
const UAV_TRAIL_REBUILD_INTERVAL: float = 1.0 / 22.0
const UAV_TRAIL_MAX_CAM_DIST_SQ: float = 350.0 * 350.0
const UAV01_WINGTIP_LOCAL_PORT := Vector3(5.12, 1.38, -0.24)
const UAV01_WINGTIP_LOCAL_STBD := Vector3(-5.12, 1.38, -0.24)
const UAV01_COLLIDER_MAX_AGL_M: float = 4.0

const PARKED_UAV_POSITIONS: Array[Vector3] = [
	Vector3(-96.0, GROUND_Y, -296.0),
	Vector3(-116.0, GROUND_Y, -296.0),
	Vector3(-136.0, GROUND_Y, -296.0),
]

## Hardware occlusion boxes consumed by MainWorld._build_hardware_occluder()
var occluder_boxes: Array[AABB] = []

## Cached references & materials
var _game_state: Node = null
var _fence_root: Node3D = null
var _buildings_root: Node3D = null
var _static_body: StaticBody3D = null

var _m_fence_steel: StandardMaterial3D = null
var _m_fence_mesh: StandardMaterial3D = null
var _m_runway_warn: StandardMaterial3D = null
var _m_vc_details: StandardMaterial3D = null
var _m_vc_uav: StandardMaterial3D = null
var _m_gate_led: StandardMaterial3D = null
var _m_term_gate_led: StandardMaterial3D = null
var _m_uav_nav_shader: ShaderMaterial = null

## Gate animation & proximity tracking (zero runtime allocations in _process)
var _left_barrier_pivot: Node3D = null
var _right_barrier_pivot: Node3D = null
var _barriers_mm: MultiMeshInstance3D = null
var _barrier_angle_deg: float = 0.0
var _gate_hold_timer: float = 0.0
var _gate_is_open: bool = false
var _gate_led_was_open: bool = false

var _term_barrier_angle_deg: float = 0.0
var _term_gate_hold_timer: float = 0.0
var _term_gate_is_open: bool = false
var _term_gate_led_was_open: bool = false
var _term_barrier_scale_basis: Basis = Basis.from_scale(Vector3(TERM_BARRIER_SCALE_X, 1.0, 1.0))

var _player_ref: Node3D = null
var _jeep_ref: Node3D = null
var _kamaz_ref: Node3D = null
var _ground_vehicles: Array[Node3D] = []
var _ambulance_nodes: Array[Node3D] = []
var _ambulance_scan_accum: float = 0.0
var _traffic_root: Node = null
var _traffic_followers: Array[Node3D] = []
var _target_scan_accum: float = 0.0
var _kamaz_scan_retries: int = 0

## Rotating UAV Ops rooftop datalink mast
var _datalink_mast_pivot: Node3D = null

## Autonomous Patrol & Live-Piloted UAV-01 state
var _uav01_root: Node3D = null
var _uav01_collider_data: Dictionary = {}
var _uav01_prop_pivot: Node3D = null
var _uav01_nav_mesh: MeshInstance3D = null
var _uav01_camera: Camera3D = null
var _uav_tpp_cam: Camera3D = null
var _uav_eoir_cam: Camera3D = null
var _uav_ir_env: Environment = null
var _uav01_audio: AudioStreamPlayer3D = null
var _uav01_prop_wav: AudioStreamWAV = null
var _is_headless: bool = false

## Wingtip contrail / vortex ribbon trails (1 DC, pre-allocated ring buffers, 0 GC in _process)
var _trail_mi: MeshInstance3D = null
var _trail_mesh: ImmediateMesh = null
var _trail_mat: StandardMaterial3D = null
var _trail_left_pts: PackedVector3Array = PackedVector3Array()
var _trail_right_pts: PackedVector3Array = PackedVector3Array()
var _trail_head: int = 0
var _trail_count: int = 0
var _trail_sample_accum: float = 0.0
var _trail_rebuild_accum: float = 0.0

var _uav01_state: int = UAVState.STANDBY
var _uav01_active: bool = false
var _pilot_session_active: bool = false
var _flight_mode: String = "manual"
var _cam_mode: String = "tpp"
var _zoom_mult: float = 1.0
var _uav01_orbit_angle: float = 0.42
var _uav01_heading_deg: float = 0.0
var _uav01_speed_kmh: float = 0.0
var _uav01_battery_pct: float = 96.0
var _uav01_live_cam_xform: Transform3D = Transform3D.IDENTITY
var _anim_t: float = 0.0
var _idle_throttle_accum: float = 0.0

## Smooth 6-DOF flight & camera rig state (zero allocations in _process)
var _pilot_pos: Vector3 = UAV01_HANGAR_POS
var _pilot_yaw: float = UAV01_HANGAR_YAW
var _pilot_pitch_rad: float = 0.0
var _pilot_bank_rad: float = 0.0
var _pilot_speed_mps: float = UAV01_CRUISE_SPEED_MPS
var _orbit_blend_timer: float = 0.0
var _post_manual_patrol_timer: float = 0.0

var _tpp_yaw_off: float = 0.0
var _tpp_pitch_off: float = 0.24
var _tpp_cam_pos: Vector3 = Vector3.ZERO
var _tpp_cam_initialized: bool = false
var _gimbal_yaw_off: float = 0.0
var _gimbal_pitch_deg: float = -26.0

var _touch_move_xy: Vector2 = Vector2.ZERO
var _touch_vert_in: float = 0.0
var _pending_look_delta_px: Vector2 = Vector2.ZERO
var _rmb_dragging: bool = false
var _c4isr_net_ref: Node = null
var _atc_ref: AirfieldATCController = null
var _last_tag_status: String = ""
var _last_tag_timer: float = 0.0

## Autonomous lifecycle state (taxi -> STOL takeoff -> climb -> patrol -> 3.6 deg landing -> hangar; zero-alloc)
var _uav_sub_stage: int = 0
var _uav_wp_idx: int = 0
var _uav_phase_t: float = 0.0
var _uav_has_rwy_lock: bool = false
var _uav_clearance_retry_t: float = 0.0
var _uav_hold_hb_t: float = 0.0
var _uav_lock_refresh_accum: float = 0.0
var _uav_touchdown_pitch_rad: float = 0.0
var _uav_rwy_turn_phi: float = 0.0
var _uav_rwy_turn_start: Vector3 = Vector3.ZERO
var _uav_backtrack_x: float = -46.0

## Draw-call diagnostic breakdown
var _fence_dc_count: int = 0
var _buildings_dc_count: int = 0
var _parked_uav_xforms: Array[Transform3D] = []


func _ready() -> void:
	add_to_group("uav_airfield_system")
	add_to_group("airfield_aircraft")
	_is_headless = (DisplayServer.get_name() == "headless")
	_game_state = get_node_or_null("/root/GameState")

	_init_custom_materials()

	_static_body = StaticBody3D.new()
	_static_body.name = "AirfieldStaticCollider"
	_static_body.collision_layer = 1
	_static_body.collision_mask = 0
	add_child(_static_body)

	# 1. Perimeter security fence (batched -> 4 DC)
	_build_security_perimeter_fence()

	# 2. Main Gate, Guardhouse & UAV Battalion Buildings + Interior Hangar Props + Apron Markings
	var st_details := SurfaceTool.new()
	st_details.begin(Mesh.PRIMITIVE_TRIANGLES)

	_buildings_root = Node3D.new()
	_buildings_root.name = "BuildingsStaticRoot"
	add_child(_buildings_root)

	_build_main_gate_and_guardhouse(st_details)
	_build_terminal_passenger_gate(st_details)
	_build_uav_ops_exterior(st_details)
	_build_uav_maintenance_hangar(st_details)
	_build_uav_barracks_exterior(st_details)
	_build_uav_apron_markings(st_details)

	var b_stats: Dictionary = WorldBuilderUtils.batch_static_meshes(_buildings_root, 0.0, true)
	_buildings_dc_count = int(b_stats.get("after", 0))

	st_details.generate_normals()
	var details_mesh: ArrayMesh = st_details.commit()
	details_mesh.surface_set_material(0, _m_vc_details)
	var details_mi := MeshInstance3D.new()
	details_mi.name = "StaticDetailsMesh"
	details_mi.mesh = details_mesh
	details_mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(details_mi)

	# 3. 3 Parked MALE UAVs (UAV-02, UAV-03, UAV-04) via 1 MultiMeshInstance3D (1 DC)
	_build_parked_uavs()

	# 4. Autonomous Patrol UAV-01 + Live EO/IR Camera + Procedural 3D Prop Audio
	_build_autonomous_uav01()

	# 5. Initial discovery & state sync
	_refresh_gate_targets()
	_sync_gate_barriers(0.0, true)
	sync_uav01_state_immediate()


func _exit_tree() -> void:
	var was_piloting := _pilot_session_active
	_pilot_session_active = false
	_rmb_dragging = false
	if was_piloting and _game_state != null and _game_state.has_method("release_mouse_capture"):
		_game_state.call("release_mouse_capture")
	if is_instance_valid(_uav_tpp_cam):
		_uav_tpp_cam.current = false
	if is_instance_valid(_uav_eoir_cam):
		_uav_eoir_cam.current = false
		_uav_eoir_cam.environment = null
	_uav_ir_env = null
	if is_instance_valid(_uav01_audio):
		_uav01_audio.stop()
		_uav01_audio.stream = null
	_uav01_prop_wav = null
	AircraftColliderUtils.clear_compound_ref(_uav01_collider_data)
	if _trail_mesh != null:
		_trail_mesh.clear_surfaces()
	_trail_mesh = null
	_trail_mat = null
	_trail_left_pts.clear()
	_trail_right_pts.clear()
	_traffic_followers.clear()
	_ground_vehicles.clear()
	_ambulance_nodes.clear()
	_player_ref = null
	_jeep_ref = null
	_kamaz_ref = null
	_traffic_root = null
	_c4isr_net_ref = null
	if _atc_ref != null and is_instance_valid(_atc_ref):
		_atc_ref.set_aircraft_landing_state(UAV01_AIRCRAFT_ID, false, false)
		if _uav_has_rwy_lock:
			_atc_ref.release_runway(UAV01_CALLSIGN)
	_uav_has_rwy_lock = false
	_atc_ref = null
	_last_tag_status = ""
	_last_tag_timer = 0.0
	_m_gate_led = null
	_m_term_gate_led = null


func setup_gate_targets(player_node: Node3D, jeep_node: Node3D, traffic_node: Node, kamaz_node: Node3D = null) -> void:
	_player_ref = player_node
	_jeep_ref = jeep_node
	if kamaz_node != null:
		_kamaz_ref = kamaz_node
	_traffic_root = traffic_node
	_collect_traffic_followers()
	_collect_ground_vehicles()


func set_kamaz_ref(truck: Node3D) -> void:
	_kamaz_ref = truck
	if truck != null and is_instance_valid(truck) and not _ground_vehicles.has(truck):
		_ground_vehicles.append(truck)


func set_atc_controller(atc: AirfieldATCController) -> void:
	_atc_ref = atc


func _ensure_atc_ref() -> AirfieldATCController:
	if _atc_ref != null and is_instance_valid(_atc_ref):
		return _atc_ref
	var tree := get_tree()
	if tree != null:
		_atc_ref = tree.get_first_node_in_group("airfield_atc_controller") as AirfieldATCController
	return _atc_ref


func get_aircraft_world_pos() -> Vector3:
	if _uav01_root != null and is_instance_valid(_uav01_root):
		return _uav01_root.global_position
	return global_position


func _is_west_twy_clear_of_other_aircraft() -> bool:
	var tree := get_tree()
	if tree == null:
		return true
	for node in tree.get_nodes_in_group("airfield_aircraft"):
		if node == self or not is_instance_valid(node) or not node.has_method("get_aircraft_world_pos"):
			continue
		var apos: Vector3 = node.call("get_aircraft_world_pos")
		if apos.y < 7.5 and apos.x >= -59.0 and apos.x <= -34.0 and apos.z >= -313.0 and apos.z <= -289.0:
			return false
	return true


func _release_uav_atc_lock() -> void:
	var atc := _ensure_atc_ref()
	if atc != null:
		atc.set_aircraft_landing_state(UAV01_AIRCRAFT_ID, false, false)
		# Always call release_runway unconditionally so even queued/ungranted takeoff/landing requests are pruned!
		atc.release_runway(UAV01_CALLSIGN)
	_uav_has_rwy_lock = false
	_uav_hold_hb_t = 0.0


func _is_uav_airborne_state() -> bool:
	return (
		_uav01_state == UAVState.AUTO_PATROL
		or _uav01_state == UAVState.MANUAL_PILOT
		or _uav01_state == UAVState.RETURN_TO_ORBIT
		or _uav01_state == UAVState.CLIMB_TO_ORBIT
		or _uav01_state == UAVState.APPROACH_LANDING
		or (_uav01_state == UAVState.RUNWAY_TAKEOFF and _pilot_pos.y > UAV01_RWY_Y + 1.0)
	)


# ==============================================================================
# REQUIRED CROSS-WORKER PUBLIC CONTRACT (uav_ops Live Feed & V5.0 Live Pilot API)
# ==============================================================================

func get_uav01_live_camera_transform() -> Transform3D:
	return _uav01_live_cam_xform


func get_uav01_telemetry() -> Dictionary:
	var pos: Vector3 = _uav01_root.global_position if _uav01_root != null else UAV01_HANGAR_POS
	var active_now: bool = _uav01_state != UAVState.STANDBY
	var airborne: bool = _is_uav_airborne_state()
	var alt_m: float = maxf(pos.y - UAV01_RWY_Y, 0.0) if airborne else 0.0
	var spd_kmh: float = _uav01_speed_kmh if active_now else 0.0
	var hdg: float = _uav01_heading_deg if active_now else 0.0
	var mode_str: String = "STANDBY"
	match _uav01_state:
		UAVState.AUTO_PATROL:
			mode_str = "PATROL"
		UAVState.MANUAL_PILOT:
			mode_str = "MANUAL"
		UAVState.RETURN_TO_ORBIT:
			mode_str = "RTH"
		UAVState.TAXI_OUT:
			mode_str = "TAXI_OUT"
		UAVState.RUNWAY_TAKEOFF:
			mode_str = "TAKEOFF"
		UAVState.CLIMB_TO_ORBIT:
			mode_str = "CLIMB"
		UAVState.APPROACH_LANDING:
			mode_str = "APPROACH"
		UAVState.LANDING_ROLLOUT:
			mode_str = "LANDING"
		UAVState.TAXI_IN:
			mode_str = "TAXI_IN"
	var atc_ref := _ensure_atc_ref()
	var in_hold_stage := (
		(_uav01_state == UAVState.TAXI_OUT and _uav_sub_stage <= 1)
		or (_uav01_state == UAVState.APPROACH_LANDING and not _uav_has_rwy_lock and _uav_sub_stage <= 1)
	)
	var is_held := (in_hold_stage and atc_ref != null and bool(atc_ref.call("is_aircraft_held", UAV01_CALLSIGN)))
	var status_str: String = (
		"UAV-01 HOLD · CHỜ LỆNH THỦ TRƯỞNG (HOLD)"
		if is_held
		else (
			"UAV-01 LIVE · ALT %dM · SPD %d KM/H · TRƯỜNG SA" % [roundi(alt_m), roundi(spd_kmh)]
			if active_now
			else "UAV-01 STANDBY · SÂN ĐỖ HANGAR"
		)
	)
	return {
		"active": active_now,
		"mode": mode_str,
		"altitude_m": alt_m,
		"speed_kmh": spd_kmh,
		"heading_deg": hdg,
		"pos": pos,
		"status_text": status_str,
		"is_held": is_held,
	}


func get_airspeed_kmh() -> float:
	return _uav01_speed_kmh if _uav01_state != UAVState.STANDBY else 0.0


func fill_uav01_c4isr_unit(out_unit: Dictionary) -> void:
	var pos: Vector3 = _uav01_root.global_position if _uav01_root != null else UAV01_HANGAR_POS
	var active_now: bool = _uav01_state != UAVState.STANDBY
	var airborne: bool = _is_uav_airborne_state()
	var spd_kmh: float = _uav01_speed_kmh if active_now else 0.0
	out_unit["pos"] = pos
	out_unit["alt_m"] = maxf(pos.y - UAV01_RWY_Y, 0.0) if airborne else 0.0
	out_unit["speed_kmh"] = spd_kmh
	out_unit["knots"] = spd_kmh / AirfieldATCController.KNOTS_TO_KMH
	out_unit["active"] = active_now
	match _uav01_state:
		UAVState.AUTO_PATROL:
			out_unit["status"] = "PATROL"
		UAVState.MANUAL_PILOT:
			out_unit["status"] = "MANUAL"
		UAVState.RETURN_TO_ORBIT:
			out_unit["status"] = "RTH"
		UAVState.TAXI_OUT:
			out_unit["status"] = "TAXI_OUT"
		UAVState.RUNWAY_TAKEOFF:
			out_unit["status"] = "TAKEOFF"
		UAVState.CLIMB_TO_ORBIT:
			out_unit["status"] = "CLIMB"
		UAVState.APPROACH_LANDING:
			out_unit["status"] = "APPROACH"
		UAVState.LANDING_ROLLOUT:
			out_unit["status"] = "LANDING"
		UAVState.TAXI_IN:
			out_unit["status"] = "TAXI_IN"
		_:
			out_unit["status"] = "STANDBY"


func get_uav01_camera() -> Camera3D:
	return _uav01_camera


func get_barrier_angle_deg() -> float:
	return _barrier_angle_deg


func is_gate_open() -> bool:
	return _gate_is_open


func get_terminal_barrier_angle_deg() -> float:
	return _term_barrier_angle_deg


func is_terminal_gate_open() -> bool:
	return _term_gate_is_open


func get_fence_draw_call_count() -> int:
	return _fence_dc_count


func get_parked_uav_transforms() -> Array[Transform3D]:
	return _parked_uav_xforms.duplicate()


func sync_uav01_state_immediate() -> void:
	_update_uav01(0.0, true)


func enter_uav_manual_control() -> void:
	if _uav01_root == null:
		return
	var need_air_launch := not _is_uav_airborne_state()
	_release_uav_atc_lock()
	if need_air_launch:
		_pilot_pos = UAV01_LAUNCH_POS
		_pilot_yaw = UAV01_LAUNCH_YAW
		_pilot_speed_mps = UAV01_LAUNCH_SPEED_MPS
		_pilot_pitch_rad = deg_to_rad(4.0)
		_pilot_bank_rad = 0.0
		_apply_uav01_airframe_pose(_pilot_pos, _pilot_yaw, _pilot_pitch_rad, _pilot_bank_rad)
		_reset_wingtip_trails()
		if _uav01_audio != null and not _is_headless and not _uav01_audio.playing:
			_uav01_audio.play()
	else:
		_pilot_pos = _uav01_root.position
		_pilot_speed_mps = clampf(_pilot_speed_mps, UAV01_MIN_SPEED_MPS, UAV01_MAX_SPEED_MPS)

	_pilot_session_active = true
	_uav01_active = true
	_uav01_state = UAVState.MANUAL_PILOT
	_flight_mode = "manual"
	_uav01_heading_deg = fposmod(rad_to_deg(_pilot_yaw), 360.0)
	_uav01_speed_kmh = _pilot_speed_mps * 3.6
	_orbit_blend_timer = 0.0
	_touch_move_xy = Vector2.ZERO
	_touch_vert_in = 0.0
	_pending_look_delta_px = Vector2.ZERO
	_rmb_dragging = false
	_tpp_yaw_off = 0.0
	_tpp_pitch_off = 0.24
	_tpp_cam_initialized = false
	_gimbal_yaw_off = 0.0
	_gimbal_pitch_deg = -26.0
	_zoom_mult = 1.0
	if _uav_eoir_cam != null:
		_uav_eoir_cam.fov = 58.0

	_update_uav_pilot_cameras(0.0, true)
	set_camera_mode(_cam_mode)


func exit_uav_manual_control() -> void:
	_pilot_session_active = false
	_rmb_dragging = false
	_touch_move_xy = Vector2.ZERO
	_touch_vert_in = 0.0
	_pending_look_delta_px = Vector2.ZERO

	if _game_state != null and _game_state.has_method("release_mouse_capture"):
		_game_state.call("release_mouse_capture")

	if _uav_tpp_cam != null:
		_uav_tpp_cam.current = false
	if _uav_eoir_cam != null:
		_uav_eoir_cam.current = false
		_uav_eoir_cam.environment = null

	if _is_uav01_grounded_condition():
		if _game_state != null and bool(_game_state.get("cinematic_playing")):
			_release_uav_atc_lock()
			_uav01_state = UAVState.STANDBY
			_flight_mode = "manual"
			_post_manual_patrol_timer = 0.0
			_uav01_active = false
			_reset_wingtip_trails()
		else:
			_start_uav01_approach_landing()
			_flight_mode = "rth"
			_post_manual_patrol_timer = 0.0
			_uav01_active = true
	elif _uav01_state != UAVState.STANDBY:
		_uav01_state = UAVState.RETURN_TO_ORBIT
		_flight_mode = "rth"
		_post_manual_patrol_timer = 180.0
		_uav01_active = true


func is_manual_piloting() -> bool:
	return _pilot_session_active


func get_uav01_state_name() -> String:
	match _uav01_state:
		UAVState.STANDBY:
			return "STANDBY"
		UAVState.AUTO_PATROL:
			return "AUTO_PATROL"
		UAVState.MANUAL_PILOT:
			return "MANUAL_PILOT"
		UAVState.RETURN_TO_ORBIT:
			return "RETURN_TO_ORBIT"
		UAVState.TAXI_OUT:
			return "TAXI_OUT"
		UAVState.RUNWAY_TAKEOFF:
			return "RUNWAY_TAKEOFF"
		UAVState.CLIMB_TO_ORBIT:
			return "CLIMB_TO_ORBIT"
		UAVState.APPROACH_LANDING:
			return "APPROACH_LANDING"
		UAVState.LANDING_ROLLOUT:
			return "LANDING_ROLLOUT"
		UAVState.TAXI_IN:
			return "TAXI_IN"
	return "STANDBY"


func set_camera_mode(mode_id: String) -> void:
	var m := mode_id.strip_edges().to_lower()
	if m != "tpp" and m != "eo" and m != "ir":
		m = "tpp"
	_cam_mode = m
	if _uav_eoir_cam != null:
		_uav_eoir_cam.environment = _uav_ir_env if _cam_mode == "ir" else null
	if _pilot_session_active:
		if _cam_mode == "tpp":
			if _uav_eoir_cam != null:
				_uav_eoir_cam.current = false
			if _uav_tpp_cam != null:
				_uav_tpp_cam.current = true
				_uav_tpp_cam.make_current()
		else:
			if _uav_tpp_cam != null:
				_uav_tpp_cam.current = false
			if _uav_eoir_cam != null:
				_uav_eoir_cam.current = true
				_uav_eoir_cam.make_current()


func set_zoom(zoom_mult: float) -> void:
	if zoom_mult >= 3.0:
		_zoom_mult = 4.0
	elif zoom_mult >= 1.5:
		_zoom_mult = 2.0
	else:
		_zoom_mult = 1.0
	if _uav_eoir_cam != null:
		_uav_eoir_cam.fov = _fov_for_zoom(_zoom_mult)


func set_flight_mode(mode_id: String) -> void:
	var m := mode_id.strip_edges().to_lower()
	if m != "manual" and m != "orbit" and m != "rth":
		m = "manual"
	_flight_mode = m
	if not _pilot_session_active:
		return
	match _flight_mode:
		"manual":
			_uav01_state = UAVState.MANUAL_PILOT
			_orbit_blend_timer = 0.0
		"orbit":
			var near_theta := _nearest_orbit_angle(_pilot_pos)
			var near_pt := _sample_orbit_pos(near_theta)
			var dx := _pilot_pos.x - near_pt.x
			var dz := _pilot_pos.z - near_pt.z
			if (dx * dx + dz * dz) <= 36.0 * 36.0 and absf(_pilot_pos.y - near_pt.y) <= 12.0:
				_uav01_orbit_angle = near_theta
				_orbit_blend_timer = 0.85
				_uav01_state = UAVState.AUTO_PATROL
			else:
				_uav01_state = UAVState.RETURN_TO_ORBIT
		"rth":
			_uav01_state = UAVState.RETURN_TO_ORBIT


func set_touch_flight_input(move_xy: Vector2, vertical_input: float, look_delta_px: Vector2) -> void:
	_touch_move_xy = move_xy.limit_length(1.0)
	_touch_vert_in = clampf(vertical_input, -1.0, 1.0)
	if look_delta_px.length_squared() > 0.0001:
		_pending_look_delta_px += look_delta_px


func get_active_pilot_camera() -> Camera3D:
	if _cam_mode == "tpp":
		return _uav_tpp_cam
	return _uav_eoir_cam


func tag_eoir_target() -> Dictionary:
	if _c4isr_net_ref == null or not is_instance_valid(_c4isr_net_ref):
		var tree := get_tree()
		if tree != null:
			_c4isr_net_ref = tree.get_first_node_in_group("airspace_c4isr_network")
	if _c4isr_net_ref == null or not is_instance_valid(_c4isr_net_ref) or not _c4isr_net_ref.has_method("tag_target_from_uav_eoir"):
		return {
			"ok": false,
			"toast": "[UAV-01 EO/IR] Chưa kết nối được Mạng C4ISR Toàn Đảo.",
		}

	var cam_xf := _uav01_live_cam_xform
	if _cam_mode != "tpp" and _uav_eoir_cam != null and is_instance_valid(_uav_eoir_cam):
		cam_xf = _uav_eoir_cam.global_transform if _uav_eoir_cam.is_inside_tree() else _uav_eoir_cam.transform
	elif _uav_tpp_cam != null and is_instance_valid(_uav_tpp_cam):
		cam_xf = _uav_tpp_cam.global_transform if _uav_tpp_cam.is_inside_tree() else _uav_tpp_cam.transform

	var cam_pos := cam_xf.origin
	var cam_fwd := (-cam_xf.basis.z).normalized()
	var res_v: Variant = _c4isr_net_ref.call("tag_target_from_uav_eoir", cam_pos, cam_fwd)
	if res_v is Dictionary:
		var res := res_v as Dictionary
		if bool(res.get("ok", false)):
			var cs := str(res.get("callsign", "TRK"))
			var pkt := str(res.get("packet_id", "PKT"))
			_last_tag_status = "EO/IR TAG: %s -> %s (HẦM P5 & HQ)" % [cs, pkt]
			_last_tag_timer = 6.0
		return res
	return {"ok": false, "toast": "[UAV-01 EO/IR] Không thể đánh dấu mục tiêu."}


func get_uav_telemetry_dict() -> Dictionary:
	var pos: Vector3 = _uav01_root.global_position if (_uav01_root != null and _uav01_root.is_inside_tree()) else _pilot_pos
	var airborne: bool = _uav01_state != UAVState.STANDBY
	var spd_mps: float = _pilot_speed_mps if airborne else 0.0
	var alt_m: float = pos.y if airborne else 0.0
	var hdg_deg: float = _uav01_heading_deg if airborne else 0.0
	var dx := pos.x - UAV01_ORBIT_CENTER.x
	var dz := pos.z - UAV01_ORBIT_CENTER.z
	var dist_m := sqrt(dx * dx + dz * dz)
	var pitch_deg := rad_to_deg(_pilot_pitch_rad) if airborne else 0.0
	var status_txt := "UAV-01 · STANDBY HANGAR"
	if _last_tag_timer > 0.0 and not _last_tag_status.is_empty():
		status_txt = _last_tag_status
	else:
		match _uav01_state:
			UAVState.MANUAL_PILOT:
				status_txt = "UAV-01 · ĐIỀU KHIỂN TRỰC TIẾP · ALT %dM · %d M/S" % [roundi(alt_m), roundi(spd_mps)]
			UAVState.RETURN_TO_ORBIT:
				status_txt = "UAV-01 · QUAY VỀ QUỸ ĐẠO TUẦN TRA · ALT %dM" % roundi(alt_m)
			UAVState.AUTO_PATROL:
				status_txt = "UAV-01 · TUẦN TRA TỰ ĐỘNG · ALT %dM · %d M/S" % [roundi(alt_m), roundi(spd_mps)]
			UAVState.TAXI_OUT:
				status_txt = "UAV-01 · LĂN RA ĐƯỜNG BĂNG 09"
			UAVState.RUNWAY_TAKEOFF:
				status_txt = "UAV-01 · CHẠY ĐÀ CẤT CÁNH ĐB 09 · %d M/S" % roundi(spd_mps)
			UAVState.CLIMB_TO_ORBIT:
				status_txt = "UAV-01 · LẤY ĐỘ CAO QUỸ ĐẠO · ALT %dM" % roundi(alt_m)
			UAVState.APPROACH_LANDING:
				status_txt = "UAV-01 · TIẾP CẬN HẠ CÁNH ĐB 09 · ALT %dM" % roundi(alt_m)
			UAVState.LANDING_ROLLOUT:
				status_txt = "UAV-01 · TIẾP ĐẤT GIẢM TỐC ĐB 09"
			UAVState.TAXI_IN:
				status_txt = "UAV-01 · LĂN VỀ NHÀ VÒM UAV"
	return {
		"heading_deg": hdg_deg,
		"alt_m": alt_m,
		"speed_mps": spd_mps,
		"dist_m": dist_m,
		"battery_pct": _uav01_battery_pct,
		"world_pos": pos,
		"pitch_deg": pitch_deg,
		"cam_mode": _cam_mode,
		"zoom": _zoom_mult,
		"flight_mode": _flight_mode,
		"status_text": status_txt,
		"tag_status": _last_tag_status if _last_tag_timer > 0.0 else "",
	}


# ==============================================================================
# RUNTIME LOOP & INPUT (ZERO ALLOCATIONS)
# ==============================================================================

func _is_input_blocked() -> bool:
	if _game_state != null and _game_state.has_method("is_gameplay_input_blocked"):
		return bool(_game_state.call("is_gameplay_input_blocked"))
	return false


func _input(event: InputEvent) -> void:
	if not _pilot_session_active:
		_rmb_dragging = false
		return
	if _is_input_blocked():
		_rmb_dragging = false
		return
	if event.device == InputEvent.DEVICE_ID_EMULATION:
		return
	if event is InputEventMouseButton:
		var mb := event as InputEventMouseButton
		if mb.button_index == MOUSE_BUTTON_RIGHT:
			_rmb_dragging = mb.pressed
	elif event is InputEventMouseMotion:
		if _rmb_dragging or Input.mouse_mode == Input.MOUSE_MODE_CAPTURED:
			var mm := event as InputEventMouseMotion
			var sens: float = float(_game_state.get("touch_sensitivity")) if _game_state != null else 1.0
			_pending_look_delta_px += mm.relative * sens


func _process(delta: float) -> void:
	var dt := minf(delta, 0.05)
	if not _pilot_session_active:
		var in_interior := (InteriorManager != null and InteriorManager.is_in_interior() and not InteriorManager.is_external_uav_pilot_view_active())
		var in_uav_ops := in_interior and InteriorManager.current_building_id == "uav_ops"
		var throttle_interval := 0.0
		if in_interior and not in_uav_ops:
			throttle_interval = 0.35 if _uav01_state == UAVState.STANDBY else 0.10
		elif not in_interior:
			var cam := get_viewport().get_camera_3d() if get_viewport() != null else null
			if cam != null and is_instance_valid(cam):
				var air_dist_sq := cam.global_position.distance_squared_to(Vector3(0.0, GROUND_Y, -280.0))
				if air_dist_sq > 1400.0 * 1400.0:
					throttle_interval = 0.40 if _uav01_state == UAVState.STANDBY else 0.10
		if throttle_interval > 0.0:
			_idle_throttle_accum += dt
			if _idle_throttle_accum < throttle_interval:
				return
			dt = minf(_idle_throttle_accum, 0.10)
			_idle_throttle_accum = 0.0
		else:
			_idle_throttle_accum = 0.0
	else:
		_idle_throttle_accum = 0.0
	_anim_t += dt
	if _last_tag_timer > 0.0:
		_last_tag_timer = maxf(0.0, _last_tag_timer - dt)

	# Refresh gate target nodes lazily if external refs were not injected
	_target_scan_accum += dt
	if _target_scan_accum >= 1.5:
		_target_scan_accum = 0.0
		var need_kamaz_scan := (_kamaz_ref == null or not is_instance_valid(_kamaz_ref)) and _kamaz_scan_retries < 8
		if _player_ref == null or not is_instance_valid(_player_ref) or _jeep_ref == null or not is_instance_valid(_jeep_ref) or need_kamaz_scan:
			if need_kamaz_scan:
				_kamaz_scan_retries += 1
			_refresh_gate_targets()

	# Lazy zero-alloc discovery (>= 1.0s) for autonomous Hospital Ambulance 115 nodes
	if _ambulance_nodes.is_empty():
		_ambulance_scan_accum += dt
		if _ambulance_scan_accum >= 1.0:
			_ambulance_scan_accum = 0.0
			_collect_ambulance_nodes()

	# 1. Automated Airfield Main Gate barriers & emissive status LED
	_sync_gate_barriers(dt, false)

	# 2. Slowly rotating UAV Operations rooftop datalink mast
	if _datalink_mast_pivot != null:
		_datalink_mast_pivot.rotation.y += dt * 0.58

	# 3. Patrol & Live-Piloted UAV-01 state machine, trails, prop spin, nav lights & cameras
	_update_uav01(dt, false)


func _refresh_gate_targets() -> void:
	var tree := get_tree()
	if tree == null:
		return
	if _player_ref == null or not is_instance_valid(_player_ref):
		var p := tree.get_first_node_in_group("player")
		if p is Node3D:
			_player_ref = p as Node3D
	_collect_ground_vehicles()
	_collect_ambulance_nodes()
	if _traffic_root == null or not is_instance_valid(_traffic_root):
		var scene_root := tree.current_scene
		if scene_root != null:
			_traffic_root = scene_root.get_node_or_null("IslandTraffic")
	_collect_traffic_followers()


func _collect_ground_vehicles() -> void:
	_ground_vehicles.clear()
	if _jeep_ref != null and is_instance_valid(_jeep_ref):
		_ground_vehicles.append(_jeep_ref)
	if _kamaz_ref != null and is_instance_valid(_kamaz_ref) and not _ground_vehicles.has(_kamaz_ref):
		_ground_vehicles.append(_kamaz_ref)
	var tree := get_tree()
	if tree == null:
		return
	var vehicles := tree.get_nodes_in_group("interactable_vehicles")
	for v in vehicles:
		if not (v is Node3D) or not is_instance_valid(v):
			continue
		var v3 := v as Node3D
		var sp := str(v.get_script().resource_path) if v.get_script() != null else ""
		if (_jeep_ref == null or not is_instance_valid(_jeep_ref)) and (v.name.contains("Jeep") or sp.contains("commander_jeep")):
			_jeep_ref = v3
		if (_kamaz_ref == null or not is_instance_valid(_kamaz_ref)) and (v3 is KamAZ65224 or v.name.contains("KamAZ") or v.name.contains("Kamaz") or sp.contains("kamaz_65224")):
			_kamaz_ref = v3
		if v3 is VehicleBody3D and not _ground_vehicles.has(v3):
			_ground_vehicles.append(v3)
	var scene_root := tree.current_scene
	if scene_root != null:
		for child in scene_root.get_children():
			if child is VehicleBody3D and is_instance_valid(child):
				var c3 := child as Node3D
				if (_kamaz_ref == null or not is_instance_valid(_kamaz_ref)) and (c3 is KamAZ65224 or child.name.contains("KamAZ") or child.name.contains("Kamaz")):
					_kamaz_ref = c3
				if not _ground_vehicles.has(c3):
					_ground_vehicles.append(c3)


func _collect_ambulance_nodes() -> void:
	_ambulance_nodes.clear()
	var tree := get_tree()
	if tree == null:
		return
	var ambs := tree.get_nodes_in_group("hospital_ambulance")
	for a in ambs:
		if a is Node3D and is_instance_valid(a):
			var a3 := a as Node3D
			if not _ambulance_nodes.has(a3):
				_ambulance_nodes.append(a3)


func _collect_traffic_followers() -> void:
	_traffic_followers.clear()
	if _traffic_root == null or not is_instance_valid(_traffic_root):
		return
	for path_node in _traffic_root.get_children():
		for child in path_node.get_children():
			if child is PathFollow3D:
				_traffic_followers.append(child as Node3D)


func _is_entity_near_point(node: Node3D, center: Vector3, radius: float) -> bool:
	if node == null or not is_instance_valid(node) or not node.visible:
		return false
	var p := node.global_position
	if absf(p.y - GROUND_Y) > 5.5:
		return false
	var dx := p.x - center.x
	var dz := p.z - center.z
	return (dx * dx + dz * dz) <= (radius * radius)


func _is_entity_near_gate(node: Node3D) -> bool:
	return _is_entity_near_point(node, GATE_CENTER, GATE_TRIGGER_RADIUS)


func _apply_gate_led_state(mat: StandardMaterial3D, is_open: bool) -> void:
	if mat == null:
		return
	if is_open:
		mat.albedo_color = Color(0.14, 0.96, 0.38)
		mat.emission = Color(0.12, 1.0, 0.36)
		mat.emission_energy_multiplier = 3.2
	else:
		mat.albedo_color = Color(0.96, 0.16, 0.12)
		mat.emission = Color(1.0, 0.14, 0.10)
		mat.emission_energy_multiplier = 2.8


func _sync_gate_barriers(dt: float, force_update: bool) -> void:
	# 1. Military Main Gate (24.0, 2.52, -254.0), radius 10.5m (+3.0m lead for VehicleBody3D trucks, +5.5m = 16.0m for HospitalAmbulance) -> _barriers_mm instances 0 & 1
	var veh_main_rad := GATE_TRIGGER_RADIUS + VEHICLE_GATE_EXTRA_RADIUS
	var amb_main_rad := veh_main_rad + 2.5
	var detected := (
		_is_entity_near_point(_player_ref, GATE_CENTER, GATE_TRIGGER_RADIUS)
		or _is_entity_near_point(_jeep_ref, GATE_CENTER, veh_main_rad)
		or _is_entity_near_point(_kamaz_ref, GATE_CENTER, veh_main_rad)
	)
	if not detected:
		for i in range(_ground_vehicles.size()):
			if _is_entity_near_point(_ground_vehicles[i], GATE_CENTER, veh_main_rad):
				detected = true
				break
	if not detected:
		for i in range(_ambulance_nodes.size()):
			if _is_entity_near_point(_ambulance_nodes[i], GATE_CENTER, amb_main_rad):
				detected = true
				break
	if not detected:
		for i in range(_traffic_followers.size()):
			if _is_entity_near_point(_traffic_followers[i], GATE_CENTER, GATE_TRIGGER_RADIUS):
				detected = true
				break

	if detected:
		_gate_hold_timer = GATE_HOLD_OPEN_SEC
	elif _gate_hold_timer > 0.0:
		_gate_hold_timer = maxf(0.0, _gate_hold_timer - dt)

	var want_open := detected or (_gate_hold_timer > 0.0)
	_gate_is_open = want_open

	var target_deg := BARRIER_OPEN_DEG if want_open else 0.0
	var rate := BARRIER_OPEN_SPEED_DEG if target_deg > _barrier_angle_deg else BARRIER_CLOSE_SPEED_DEG
	var prev_deg := _barrier_angle_deg
	if dt > 0.0:
		_barrier_angle_deg = move_toward(_barrier_angle_deg, target_deg, rate * dt)

	if force_update or not is_equal_approx(prev_deg, _barrier_angle_deg):
		var rad := deg_to_rad(_barrier_angle_deg)
		if _left_barrier_pivot != null:
			_left_barrier_pivot.rotation.z = rad
		if _right_barrier_pivot != null:
			_right_barrier_pivot.rotation.z = -rad
		if _barriers_mm != null and _barriers_mm.multimesh != null:
			# Instance 0: Left arm at (GATE_CENTER.x - 5.70, BARRIER_PIVOT_Y, BARRIER_PIVOT_Z), extending +X, rotating +Z upward.
			# Placed 1.20m North of archway lintel (z=-254.0) with 4.80m length & 76-deg open angle -> strictly clears archway beam in BOTH Y & Z!
			var b_left := Basis(Vector3.BACK, rad)
			var xf_left := Transform3D(b_left, Vector3(GATE_CENTER.x - BARRIER_HALF_SPAN, BARRIER_PIVOT_Y, BARRIER_PIVOT_Z))
			# Instance 1: Right arm at (GATE_CENTER.x + 5.70, BARRIER_PIVOT_Y, BARRIER_PIVOT_Z), mirrored Y=PI so boom points -X,
			# rotating around local +Z (which is world -Z) lifts tip upward!
			var b_right := Basis(Vector3.UP, PI) * Basis(Vector3.BACK, rad)
			var xf_right := Transform3D(b_right, Vector3(GATE_CENTER.x + BARRIER_HALF_SPAN, BARRIER_PIVOT_Y, BARRIER_PIVOT_Z))
			_barriers_mm.multimesh.set_instance_transform(0, xf_left)
			_barriers_mm.multimesh.set_instance_transform(1, xf_right)

	# Emissive Green (Open) / Red (Closed) gate signal lamp (0 dynamic lights!)
	var led_open := want_open or (_barrier_angle_deg > 30.0)
	if _m_gate_led != null and (force_update or led_open != _gate_led_was_open):
		_gate_led_was_open = led_open
		_apply_gate_led_state(_m_gate_led, led_open)

	# 2. Civil-Military Passenger Terminal Gate (76.0, 2.52, -254.0), radius 9.5m (+3.0m lead for VehicleBody3D trucks) -> _barriers_mm instances 2 & 3
	var veh_term_rad := TERM_GATE_TRIGGER_RADIUS + VEHICLE_GATE_EXTRA_RADIUS
	var term_detected := (
		_is_entity_near_point(_player_ref, TERM_GATE_CENTER, TERM_GATE_TRIGGER_RADIUS)
		or _is_entity_near_point(_jeep_ref, TERM_GATE_CENTER, veh_term_rad)
		or _is_entity_near_point(_kamaz_ref, TERM_GATE_CENTER, veh_term_rad)
	)
	if not term_detected:
		for i in range(_ground_vehicles.size()):
			if _is_entity_near_point(_ground_vehicles[i], TERM_GATE_CENTER, veh_term_rad):
				term_detected = true
				break
	if not term_detected:
		var amb_term_rad := veh_term_rad + 2.5
		for i in range(_ambulance_nodes.size()):
			if _is_entity_near_point(_ambulance_nodes[i], TERM_GATE_CENTER, amb_term_rad):
				term_detected = true
				break
	if not term_detected:
		for i in range(_traffic_followers.size()):
			if _is_entity_near_point(_traffic_followers[i], TERM_GATE_CENTER, TERM_GATE_TRIGGER_RADIUS):
				term_detected = true
				break

	if term_detected:
		_term_gate_hold_timer = GATE_HOLD_OPEN_SEC
	elif _term_gate_hold_timer > 0.0:
		_term_gate_hold_timer = maxf(0.0, _term_gate_hold_timer - dt)

	var term_want_open := term_detected or (_term_gate_hold_timer > 0.0)
	_term_gate_is_open = term_want_open

	var term_target_deg := BARRIER_OPEN_DEG if term_want_open else 0.0
	var term_rate := BARRIER_OPEN_SPEED_DEG if term_target_deg > _term_barrier_angle_deg else BARRIER_CLOSE_SPEED_DEG
	var term_prev_deg := _term_barrier_angle_deg
	if dt > 0.0:
		_term_barrier_angle_deg = move_toward(_term_barrier_angle_deg, term_target_deg, term_rate * dt)

	if force_update or not is_equal_approx(term_prev_deg, _term_barrier_angle_deg):
		if _barriers_mm != null and _barriers_mm.multimesh != null and _barriers_mm.multimesh.instance_count >= 4:
			var rad_t := deg_to_rad(_term_barrier_angle_deg)
			var b_tl := Basis(Vector3.BACK, rad_t) * _term_barrier_scale_basis
			var xf_tl := Transform3D(b_tl, Vector3(TERM_GATE_CENTER.x - TERM_BARRIER_HALF_SPAN, BARRIER_PIVOT_Y, TERM_BARRIER_PIVOT_Z))
			var b_tr := Basis(Vector3.UP, PI) * Basis(Vector3.BACK, rad_t) * _term_barrier_scale_basis
			var xf_tr := Transform3D(b_tr, Vector3(TERM_GATE_CENTER.x + TERM_BARRIER_HALF_SPAN, BARRIER_PIVOT_Y, TERM_BARRIER_PIVOT_Z))
			_barriers_mm.multimesh.set_instance_transform(2, xf_tl)
			_barriers_mm.multimesh.set_instance_transform(3, xf_tr)

	var term_led_open := term_want_open or (_term_barrier_angle_deg > 30.0)
	if _m_term_gate_led != null and (force_update or term_led_open != _term_gate_led_was_open):
		_term_gate_led_was_open = term_led_open
		_apply_gate_led_state(_m_term_gate_led, term_led_open)


func _is_uav01_patrol_hour(hour: float) -> bool:
	return (hour >= 5.5 and hour < 12.0) or (hour >= 12.75 and hour < 22.5)


func _is_uav01_grounded_condition() -> bool:
	if _game_state == null:
		return false
	# Ground during cinematic EXCEPT when Cinematic Act 5B explicitly commands UAV-01 airborne via _post_manual_patrol_timer!
	if bool(_game_state.get("cinematic_playing")) and _post_manual_patrol_timer <= 0.0:
		return true
	var sf := float(_game_state.get("storm_factor"))
	var wlvl := int(_game_state.get("wave_scale_level"))
	return sf > 0.60 or wlvl >= 6


func _fov_for_zoom(z: float) -> float:
	if z >= 3.0:
		return 15.0
	if z >= 1.5:
		return 30.0
	return 58.0


func _angle_diff_rad(from_rad: float, to_rad: float) -> float:
	return wrapf(to_rad - from_rad, -PI, PI)


func _nearest_orbit_angle(world_pos: Vector3) -> float:
	var rx_norm := (world_pos.x - UAV01_ORBIT_CENTER.x) / UAV01_ORBIT_RX
	var rz_norm := -(world_pos.z - UAV01_ORBIT_CENTER.z) / UAV01_ORBIT_RZ
	if rx_norm * rx_norm + rz_norm * rz_norm < 0.0001:
		return _uav01_orbit_angle
	return wrapf(atan2(rz_norm, rx_norm), 0.0, TAU)


func _sample_orbit_pos(theta: float) -> Vector3:
	return Vector3(
		UAV01_ORBIT_CENTER.x + UAV01_ORBIT_RX * cos(theta),
		UAV01_ALTITUDE_M + sin(theta * 2.0) * UAV01_ALT_WAVE_M,
		UAV01_ORBIT_CENTER.z - UAV01_ORBIT_RZ * sin(theta)
	)


func _apply_uav01_airframe_pose(pos: Vector3, yaw_rad: float, pitch_rad: float, bank_rad: float) -> void:
	var fwd_xz := Vector3(sin(yaw_rad), 0.0, -cos(yaw_rad))
	var cp := cos(pitch_rad)
	var fwd_3d := Vector3(fwd_xz.x * cp, sin(pitch_rad), fwd_xz.z * cp).normalized()
	var flat_port := Vector3.UP.cross(fwd_xz).normalized()
	var up_unbanked := fwd_3d.cross(flat_port).normalized()
	var up_banked := (up_unbanked * cos(bank_rad) + flat_port * sin(bank_rad)).normalized()
	var port_banked := up_banked.cross(fwd_3d).normalized()
	_uav01_root.transform = Transform3D(Basis(port_banked, up_banked, fwd_3d), pos)
	_sync_uav01_collider()


func _sync_uav01_collider() -> void:
	if _uav01_collider_data.is_empty() or _uav01_root == null or not is_instance_valid(_uav01_root):
		return
	var cur_y := _uav01_root.global_position.y if _uav01_root.is_inside_tree() else _uav01_root.position.y
	var agl := maxf(cur_y - GROUND_Y, 0.0)
	var want_enabled := (not _pilot_session_active) and (agl <= UAV01_COLLIDER_MAX_AGL_M)
	AircraftColliderUtils.set_compound_enabled(_uav01_collider_data, want_enabled)


func _step_uav01_auto_patrol(dt: float, snap: bool) -> void:
	var sa := sin(_uav01_orbit_angle)
	var ca := cos(_uav01_orbit_angle)
	var dxdt_unit := -UAV01_ORBIT_RX * sa
	var dzdt_unit := -UAV01_ORBIT_RZ * ca
	var tang_len := maxf(sqrt(dxdt_unit * dxdt_unit + dzdt_unit * dzdt_unit), 1.0)
	if dt > 0.0:
		_uav01_orbit_angle = wrapf(_uav01_orbit_angle + (UAV01_CRUISE_SPEED_MPS / tang_len) * dt, 0.0, TAU)
		sa = sin(_uav01_orbit_angle)
		ca = cos(_uav01_orbit_angle)
		dxdt_unit = -UAV01_ORBIT_RX * sa
		dzdt_unit = -UAV01_ORBIT_RZ * ca
		tang_len = maxf(sqrt(dxdt_unit * dxdt_unit + dzdt_unit * dzdt_unit), 1.0)

	var target_pos := _sample_orbit_pos(_uav01_orbit_angle)
	var fwd_xz := Vector3(dxdt_unit / tang_len, 0.0, dzdt_unit / tang_len)
	var target_yaw := wrapf(atan2(fwd_xz.x, -fwd_xz.z), 0.0, TAU)
	var dydt := cos(_uav01_orbit_angle * 2.0) * (2.0 * UAV01_ALT_WAVE_M) * (UAV01_CRUISE_SPEED_MPS / tang_len)
	var target_pitch := clampf(atan2(dydt, UAV01_CRUISE_SPEED_MPS), -0.14, 0.14)
	var kappa := (UAV01_ORBIT_RX * UAV01_ORBIT_RZ) / pow(tang_len, 3.0)
	var target_bank := clampf(atan((UAV01_CRUISE_SPEED_MPS * UAV01_CRUISE_SPEED_MPS * kappa) / 9.81), deg_to_rad(10.0), UAV01_MAX_BANK_AUTO_RAD)

	if snap or _orbit_blend_timer <= 0.0:
		_pilot_pos = target_pos
		_pilot_yaw = target_yaw
		_pilot_pitch_rad = target_pitch
		_pilot_bank_rad = target_bank
		_pilot_speed_mps = UAV01_CRUISE_SPEED_MPS
	else:
		_orbit_blend_timer = maxf(0.0, _orbit_blend_timer - dt)
		var alpha := clampf(1.0 - exp(-5.0 * dt), 0.0, 1.0)
		_pilot_pos = _pilot_pos.lerp(target_pos, alpha)
		_pilot_yaw = wrapf(_pilot_yaw + _angle_diff_rad(_pilot_yaw, target_yaw) * alpha, 0.0, TAU)
		_pilot_pitch_rad = lerpf(_pilot_pitch_rad, target_pitch, alpha)
		_pilot_bank_rad = lerpf(_pilot_bank_rad, target_bank, alpha)
		_pilot_speed_mps = lerpf(_pilot_speed_mps, UAV01_CRUISE_SPEED_MPS, alpha)

	_apply_uav01_airframe_pose(_pilot_pos, _pilot_yaw, _pilot_pitch_rad, _pilot_bank_rad)
	_uav01_speed_kmh = _pilot_speed_mps * 3.6
	_uav01_heading_deg = fposmod(rad_to_deg(_pilot_yaw), 360.0)


func _step_uav01_manual_pilot(dt: float) -> void:
	var throttle_in: float = 0.0
	var turn_in: float = 0.0
	var climb_in: float = 0.0

	if not _is_input_blocked():
		var kb_thr: float = (1.0 if Input.is_key_pressed(KEY_W) else 0.0) - (1.0 if Input.is_key_pressed(KEY_S) else 0.0)
		var kb_turn: float = (1.0 if Input.is_key_pressed(KEY_D) else 0.0) - (1.0 if Input.is_key_pressed(KEY_A) else 0.0)
		var kb_climb: float = (
			(1.0 if (Input.is_key_pressed(KEY_SPACE) or Input.is_key_pressed(KEY_E)) else 0.0)
			- (1.0 if (Input.is_key_pressed(KEY_SHIFT) or Input.is_key_pressed(KEY_Q)) else 0.0)
		)
		throttle_in = clampf(kb_thr - _touch_move_xy.y, -1.0, 1.0)
		turn_in = clampf(kb_turn + _touch_move_xy.x, -1.0, 1.0)
		climb_in = clampf(kb_climb + _touch_vert_in, -1.0, 1.0)

	# Smooth airspeed throttle [16 .. 48 m/s]
	if absf(throttle_in) > 0.02:
		_pilot_speed_mps = clampf(_pilot_speed_mps + throttle_in * 16.0 * dt, UAV01_MIN_SPEED_MPS, UAV01_MAX_SPEED_MPS)

	# Realistic MALE coordinated banked turn: bank <= 26 deg, omega = -(g * tan(bank)) / V (+bank = LEFT bank -> CCW)
	var max_bank := UAV01_MAX_BANK_MANUAL_RAD
	var eff_v := maxf(_pilot_speed_mps, UAV01_MIN_SPEED_MPS)
	var target_bank := -turn_in * max_bank

	# Gentle automatic inward bank if exceeding 2550m from (0, 0, -180)
	var off_x := _pilot_pos.x - UAV01_ORBIT_CENTER.x
	var off_z := _pilot_pos.z - UAV01_ORBIT_CENTER.z
	var dist_xz := sqrt(off_x * off_x + off_z * off_z)
	if dist_xz > UAV01_SOFT_RADIUS_M:
		var inward_yaw := atan2(-off_x, off_z)
		var inward_err := _angle_diff_rad(_pilot_yaw, inward_yaw)
		var blend_w := clampf((dist_xz - UAV01_SOFT_RADIUS_M) / maxf(UAV01_MAX_FLIGHT_RADIUS_M - UAV01_SOFT_RADIUS_M, 1.0), 0.0, 1.0)
		var inward_bank := clampf(-inward_err * 1.15, -max_bank, max_bank)
		target_bank = lerpf(target_bank, inward_bank, clampf(0.35 + blend_w * 0.65, 0.0, 1.0))

	_pilot_bank_rad = lerpf(_pilot_bank_rad, target_bank, clampf(1.0 - exp(-4.8 * dt), 0.0, 1.0))
	var coord_omega := -(9.81 * tan(_pilot_bank_rad)) / eff_v
	_pilot_yaw = wrapf(_pilot_yaw + coord_omega * dt, 0.0, TAU)

	# Realistic MALE altitude climb/descend limits: climb rate <= 7.5 m/s, pitch +-14 deg
	var vy := climb_in * UAV01_MAX_CLIMB_MANUAL_MPS
	if (_pilot_pos.y <= UAV01_MIN_ALT_M + 1.5 and vy < 0.0) or (_pilot_pos.y >= UAV01_MAX_ALT_M - 1.5 and vy > 0.0):
		vy = 0.0
	var target_pitch := clampf(asin(clampf(vy / eff_v, -0.242, 0.242)), -UAV01_MAX_PITCH_MANUAL_RAD, UAV01_MAX_PITCH_MANUAL_RAD)
	_pilot_pitch_rad = lerpf(_pilot_pitch_rad, target_pitch, clampf(1.0 - exp(-5.2 * dt), 0.0, 1.0))

	var fwd_xz := Vector3(sin(_pilot_yaw), 0.0, -cos(_pilot_yaw))
	var cp := cos(_pilot_pitch_rad)
	var vel_y := clampf(sin(_pilot_pitch_rad) * _pilot_speed_mps, -UAV01_MAX_CLIMB_MANUAL_MPS, UAV01_MAX_CLIMB_MANUAL_MPS)
	var vel := Vector3(fwd_xz.x * cp * _pilot_speed_mps, vel_y, fwd_xz.z * cp * _pilot_speed_mps)
	_pilot_pos += vel * dt
	_pilot_pos.y = clampf(_pilot_pos.y, UAV01_MIN_ALT_M, UAV01_MAX_ALT_M)

	# Hard safety clamp at 2600m radius
	var nx := _pilot_pos.x - UAV01_ORBIT_CENTER.x
	var nz := _pilot_pos.z - UAV01_ORBIT_CENTER.z
	var nd := sqrt(nx * nx + nz * nz)
	if nd > UAV01_MAX_FLIGHT_RADIUS_M and nd > 0.001:
		var scale_f := UAV01_MAX_FLIGHT_RADIUS_M / nd
		_pilot_pos.x = UAV01_ORBIT_CENTER.x + nx * scale_f
		_pilot_pos.z = UAV01_ORBIT_CENTER.z + nz * scale_f

	_apply_uav01_airframe_pose(_pilot_pos, _pilot_yaw, _pilot_pitch_rad, _pilot_bank_rad)
	_uav01_speed_kmh = _pilot_speed_mps * 3.6
	_uav01_heading_deg = fposmod(rad_to_deg(_pilot_yaw), 360.0)


func _step_uav01_return_to_orbit(dt: float) -> void:
	var near_theta := _nearest_orbit_angle(_pilot_pos)
	var near_pt := _sample_orbit_pos(near_theta)
	var dx_near := near_pt.x - _pilot_pos.x
	var dz_near := near_pt.z - _pilot_pos.z
	var dist_xz := sqrt(dx_near * dx_near + dz_near * dz_near)

	# Aim smoothly at lead point ahead along CCW orbit
	var lead_rad := clampf(0.20 + (1.0 - clampf(dist_xz / 260.0, 0.0, 1.0)) * 0.28, 0.18, 0.48)
	var lead_theta := wrapf(near_theta + lead_rad, 0.0, TAU)
	var lead_pt := _sample_orbit_pos(lead_theta)

	var to_lead_x := lead_pt.x - _pilot_pos.x
	var to_lead_z := lead_pt.z - _pilot_pos.z
	var desired_yaw := wrapf(atan2(to_lead_x, -to_lead_z), 0.0, TAU)
	var turn_res := _uav_coordinated_turn_step(_pilot_yaw, desired_yaw, _pilot_bank_rad, _pilot_speed_mps, UAV01_MAX_BANK_AUTO_RAD, 3.0, dt)
	_pilot_yaw = turn_res.x
	_pilot_bank_rad = turn_res.y

	# Cruise slightly faster if far out (e.g. returning from DK1), easing smoothly to patrol speed near orbit
	var target_spd := UAV01_CRUISE_SPEED_MPS + clampf((dist_xz - 280.0) / 800.0, 0.0, 1.0) * 9.0
	_pilot_speed_mps = lerpf(_pilot_speed_mps, target_spd, clampf(1.0 - exp(-2.5 * dt), 0.0, 1.0))

	var alt_err := lead_pt.y - _pilot_pos.y
	var desired_vy := clampf(alt_err * 0.32, -UAV01_MAX_CLIMB_AUTO_MPS, UAV01_MAX_CLIMB_AUTO_MPS)
	var eff_v := maxf(_pilot_speed_mps, UAV01_MIN_SPEED_MPS)
	var target_pitch := clampf(asin(clampf(desired_vy / eff_v, -0.24, 0.24)), -UAV01_MAX_PITCH_MANUAL_RAD, UAV01_MAX_PITCH_MANUAL_RAD)
	_pilot_pitch_rad = lerpf(_pilot_pitch_rad, target_pitch, clampf(1.0 - exp(-4.8 * dt), 0.0, 1.0))

	var fwd_xz := Vector3(sin(_pilot_yaw), 0.0, -cos(_pilot_yaw))
	var cp := cos(_pilot_pitch_rad)
	var vy_act := clampf(sin(_pilot_pitch_rad) * _pilot_speed_mps, -UAV01_MAX_CLIMB_AUTO_MPS, UAV01_MAX_CLIMB_AUTO_MPS)
	var vel := Vector3(fwd_xz.x * cp * _pilot_speed_mps, vy_act, fwd_xz.z * cp * _pilot_speed_mps)
	_pilot_pos += vel * dt
	_pilot_pos.y = clampf(_pilot_pos.y, UAV01_MIN_ALT_M, UAV01_MAX_ALT_M)

	_apply_uav01_airframe_pose(_pilot_pos, _pilot_yaw, _pilot_pitch_rad, _pilot_bank_rad)
	_uav01_speed_kmh = _pilot_speed_mps * 3.6
	_uav01_heading_deg = fposmod(rad_to_deg(_pilot_yaw), 360.0)

	# Check seamless handoff condition onto patrol ellipse
	var sa := sin(near_theta)
	var ca := cos(near_theta)
	var tang_yaw := wrapf(atan2(-UAV01_ORBIT_RX * sa, UAV01_ORBIT_RZ * ca), 0.0, TAU)
	var hdg_err := absf(_angle_diff_rad(_pilot_yaw, tang_yaw))
	if dist_xz < 28.0 and absf(_pilot_pos.y - near_pt.y) < 5.0 and hdg_err < deg_to_rad(28.0):
		_uav01_orbit_angle = near_theta
		_orbit_blend_timer = 0.90
		_uav01_state = UAVState.AUTO_PATROL
		if _pilot_session_active and _flight_mode == "rth":
			_flight_mode = "orbit"


func _uav_coordinated_turn_step(
	cur_yaw: float,
	desired_yaw: float,
	cur_bank: float,
	speed_mps: float,
	max_bank_rad: float,
	bank_response: float,
	dt: float
) -> Vector2:
	# UAV compass yaw (+yaw = RIGHT turn), +bank = LEFT bank -> omega = -(g * tan(bank)) / V
	var yaw_err := _angle_diff_rad(cur_yaw, desired_yaw)
	var eff_v := maxf(speed_mps, UAV01_MIN_SPEED_MPS)
	var target_bank := clampf(-yaw_err * 1.15, -max_bank_rad, max_bank_rad)
	var next_bank := lerpf(cur_bank, target_bank, clampf(1.0 - exp(-bank_response * dt), 0.0, 1.0))
	var phys_omega := -(9.81 * tan(next_bank)) / eff_v
	var max_step := absf(phys_omega) * dt
	var yaw_step: float
	if absf(yaw_err) <= max_step and signf(yaw_err) == signf(phys_omega):
		yaw_step = yaw_err
	else:
		yaw_step = phys_omega * dt
	return Vector2(wrapf(cur_yaw + yaw_step, 0.0, TAU), next_bank)


func _start_uav01_taxi_out() -> void:
	_uav01_state = UAVState.TAXI_OUT
	_uav_sub_stage = 0
	_uav_wp_idx = 0
	_uav_phase_t = 0.0
	_uav_clearance_retry_t = 0.0
	_uav_hold_hb_t = 0.0
	_uav_lock_refresh_accum = 0.0
	_pilot_pos = UAV01_HANGAR_POS
	_pilot_yaw = 0.0 # North (-Z) in compass-heading convention matching Hangar exit!
	_pilot_pitch_rad = 0.0
	_pilot_bank_rad = 0.0
	_pilot_speed_mps = 0.0
	_reset_wingtip_trails()


func _start_uav01_approach_landing() -> void:
	_uav01_state = UAVState.APPROACH_LANDING
	_uav_sub_stage = 0
	_uav_wp_idx = 0
	_uav_phase_t = 0.0
	_uav_clearance_retry_t = 0.0
	_uav_hold_hb_t = 0.0
	_uav_lock_refresh_accum = 0.0


func _start_uav01_taxi_in(start_stage: int, start_wp: int) -> void:
	_uav01_state = UAVState.TAXI_IN
	_uav_sub_stage = start_stage
	_uav_wp_idx = start_wp
	_uav_phase_t = 0.0
	_uav_backtrack_x = clampf(_pilot_pos.x, -42.0, 140.0)
	_uav_rwy_turn_phi = 0.0
	_uav_rwy_turn_start = _pilot_pos


func _uav_steer_ground_toward(target: Vector3, max_spd: float, turn_rate: float, dt: float, slow_to_stop: bool) -> void:
	var to_x := target.x - _pilot_pos.x
	var to_z := target.z - _pilot_pos.z
	var dist := sqrt(to_x * to_x + to_z * to_z)
	var desired_yaw := wrapf(atan2(to_x, -to_z), 0.0, TAU)
	var yaw_err := _angle_diff_rad(_pilot_yaw, desired_yaw)
	_pilot_yaw = wrapf(_pilot_yaw + clampf(yaw_err, -turn_rate * dt, turn_rate * dt), 0.0, TAU)

	var corner_scale := clampf(1.0 - absf(yaw_err) * 0.80, 0.16, 1.0)
	var target_spd := max_spd * corner_scale
	if slow_to_stop and dist < 8.0:
		target_spd = minf(target_spd, maxf(dist * 0.45, 0.85))
	_pilot_speed_mps = move_toward(_pilot_speed_mps, target_spd, 4.2 * dt)

	_pilot_pos.x += sin(_pilot_yaw) * _pilot_speed_mps * dt
	_pilot_pos.z += -cos(_pilot_yaw) * _pilot_speed_mps * dt
	_pilot_pos.y = lerpf(_pilot_pos.y, target.y, clampf(dt * 4.5, 0.0, 1.0))
	_pilot_pitch_rad = lerpf(_pilot_pitch_rad, 0.0, clampf(dt * 5.0, 0.0, 1.0))
	_pilot_bank_rad = lerpf(_pilot_bank_rad, 0.0, clampf(dt * 5.0, 0.0, 1.0))
	_apply_uav01_airframe_pose(_pilot_pos, _pilot_yaw, _pilot_pitch_rad, _pilot_bank_rad)
	_uav01_speed_kmh = _pilot_speed_mps * 3.6
	_uav01_heading_deg = fposmod(rad_to_deg(_pilot_yaw), 360.0)


func _uav_follow_ground_waypoints(pts: Array[Vector3], max_spd: float, turn_rate: float, dt: float) -> bool:
	if _uav_wp_idx >= pts.size():
		return true
	var target := pts[_uav_wp_idx]
	var dx := target.x - _pilot_pos.x
	var dz := target.z - _pilot_pos.z
	var dist := sqrt(dx * dx + dz * dz)
	var pass_r := 0.9 if _uav_wp_idx == pts.size() - 1 else 1.2
	if dist < pass_r:
		_uav_wp_idx += 1
		if _uav_wp_idx >= pts.size():
			return true
		target = pts[_uav_wp_idx]
		dx = target.x - _pilot_pos.x
		dz = target.z - _pilot_pos.z
		dist = sqrt(dx * dx + dz * dz)

	# Cap apron speed near parked UAVs (-96/-116/-136, -296) and brake before corners so R <= 1.8m (zero overshoot!)
	var leg_spd := max_spd
	if _pilot_pos.z > -306.0 and _pilot_pos.x < -64.0:
		leg_spd = minf(leg_spd, UAV01_APRON_TAXI_SPEED_MPS)
	if _uav_wp_idx < pts.size() - 1 and dist < 6.0:
		var nxt := pts[_uav_wp_idx + 1]
		var in_v := Vector2(dx, dz)
		var out_v := Vector2(nxt.x - target.x, nxt.z - target.z)
		if in_v.length_squared() > 0.01 and out_v.length_squared() > 0.01:
			var dot_c := in_v.normalized().dot(out_v.normalized())
			if dot_c < 0.7:
				leg_spd = minf(leg_spd, maxf(0.85, dist * 0.35))
	_uav_steer_ground_toward(target, leg_spd, turn_rate, dt, _uav_wp_idx == pts.size() - 1)
	return false


static func _uav_should_advance_air_wp(pts: Array[Vector3], idx: int, pos: Vector3, pass_rad: float, r_min: float) -> bool:
	var wp := pts[idx]
	var dx := wp.x - pos.x
	var dz := wp.z - pos.z
	var dist := sqrt(dx * dx + dz * dz)
	if dist < pass_rad:
		return true
	if idx >= pts.size() - 1:
		if idx > 0:
			var prev_f := pts[idx - 1]
			var sf := Vector2(wp.x - prev_f.x, wp.z - prev_f.z)
			var sfl := sf.length()
			if sfl > 1.0:
				var uf := sf / sfl
				var relf := Vector2(pos.x - wp.x, pos.z - wp.z)
				if relf.dot(uf) >= 0.0 and dist < 180.0:
					return true
		return false
	var nxt := pts[idx + 1]
	var out_v := Vector2(nxt.x - wp.x, nxt.z - wp.z)
	var out_len := out_v.length()
	if out_len > 1.0:
		var u_out := out_v / out_len
		var rel := Vector2(pos.x - wp.x, pos.z - wp.z)
		if idx == 0:
			if dist < maxf(pass_rad, r_min * 0.5) or (rel.dot(u_out) >= 0.0 and dist < maxf(r_min * 1.6, 260.0)):
				return true
			return false
		var prev := pts[idx - 1]
		var in_v := Vector2(wp.x - prev.x, wp.z - prev.z)
		var in_len := in_v.length()
		if in_len > 1.0:
			var u_in := in_v / in_len
			var turn_ang := acos(clampf(u_in.dot(u_out), -1.0, 1.0))
			var lead_d := clampf(r_min * 1.12 * tan(minf(turn_ang * 0.5, 1.2)), pass_rad, minf(in_len * 0.45, out_len * 0.45))
			if dist <= lead_d:
				return true
			if rel.dot(u_in) >= 0.0 and dist < maxf(r_min * 1.8, 280.0):
				return true
	return false


func _step_uav01_taxi_out(dt: float) -> void:
	_uav_phase_t += dt
	var atc := _ensure_atc_ref()

	# Sub-stage 0: Roll slowly out of Hangar (-116, -274.5) -> Z=-282.5 corridor (>= 12m clear of UAV-03!) -> UAV Hold-Short (-56, -304.2)
	if _uav_sub_stage == 0:
		var done0 := _uav_follow_ground_waypoints(UAV_TAXI_OUT_PRE_HOLD, UAV01_TAXI_SPEED_MPS, UAV01_TAXI_TURN_RATE, dt)
		if done0:
			_uav_sub_stage = 1
			_uav_wp_idx = 0
			_uav_clearance_retry_t = 0.0
		return

	# Sub-stage 1: Hold short on UAV apron (-68, -301.5, clear of FuelTanker Z=-307.2 & CASA-212 X=-46) awaiting ATC takeoff clearance
	if _uav_sub_stage == 1:
		_pilot_speed_mps = move_toward(_pilot_speed_mps, 0.0, 3.6 * dt)
		_pilot_pos.x = minf(_pilot_pos.x + sin(_pilot_yaw) * _pilot_speed_mps * dt, -67.0)
		_pilot_pos.z = lerpf(_pilot_pos.z - cos(_pilot_yaw) * _pilot_speed_mps * dt, -301.5, clampf(dt * 2.5, 0.0, 1.0))
		_pilot_pitch_rad = lerpf(_pilot_pitch_rad, 0.0, clampf(dt * 5.0, 0.0, 1.0))
		_pilot_bank_rad = lerpf(_pilot_bank_rad, 0.0, clampf(dt * 5.0, 0.0, 1.0))
		_apply_uav01_airframe_pose(_pilot_pos, _pilot_yaw, _pilot_pitch_rad, _pilot_bank_rad)
		_uav01_speed_kmh = _pilot_speed_mps * 3.6
		_uav01_heading_deg = fposmod(rad_to_deg(_pilot_yaw), 360.0)

		if not _is_west_twy_clear_of_other_aircraft():
			return

		if atc == null:
			_uav_has_rwy_lock = true
			_uav_sub_stage = 2
			_uav_wp_idx = 0
			return

		_uav_clearance_retry_t -= dt
		if _uav_clearance_retry_t <= 0.0:
			_uav_clearance_retry_t = 1.0
			if bool(atc.call("is_aircraft_held", UAV01_CALLSIGN)):
				# Non-locking queue heartbeat while strictly honoring Commander HOLD at holding point!
				if atc.has_method("register_waiting_queue"):
					atc.call("register_waiting_queue", UAV01_CALLSIGN, "runway", "takeoff", 1)
			elif atc.request_takeoff_clearance(UAV01_CALLSIGN):
				_uav_has_rwy_lock = true
				_uav_sub_stage = 2
				_uav_wp_idx = 0
		return

	# Sub-stage 2: Taxi via West TWY onto RWY 09 & back-taxi West to (-152, -327)
	if _uav_sub_stage == 2:
		var done2 := _uav_follow_ground_waypoints(UAV_TAXI_OUT_RWY09, UAV01_TAXI_SPEED_MPS + 0.8, UAV01_TAXI_TURN_RATE, dt)
		if done2:
			_uav_sub_stage = 3
			_uav_rwy_turn_phi = 0.0
			_uav_rwy_turn_start = _pilot_pos
			_uav_phase_t = 0.0
		return

	# Sub-stage 3: Settle heading dead West (3*PI/2) & execute tight R=1.0m 180-deg left pivot onto Eastbound centerline!
	if _uav_sub_stage == 3:
		if _uav_rwy_turn_phi <= 0.001 and (_pilot_speed_mps > 0.6 or absf(_angle_diff_rad(_pilot_yaw, 1.5 * PI)) > 0.06):
			_pilot_speed_mps = move_toward(_pilot_speed_mps, 0.0, 3.8 * dt)
			var w_err := _angle_diff_rad(_pilot_yaw, 1.5 * PI)
			_pilot_yaw = wrapf(_pilot_yaw + clampf(w_err, -UAV01_TAXI_TURN_RATE * dt, UAV01_TAXI_TURN_RATE * dt), 0.0, TAU)
			_pilot_pos.x = maxf(_pilot_pos.x + sin(_pilot_yaw) * _pilot_speed_mps * dt, -153.5)
			_pilot_pos.z = clampf(lerpf(_pilot_pos.z, UAV01_RWY_Z - UAV01_RWY_TURN_RADIUS_M, clampf(dt * 2.5, 0.0, 1.0)), UAV01_RWY_Z - 1.2, UAV01_RWY_Z + 1.2)
			_pilot_pos.y = UAV01_RWY_Y
			_uav_rwy_turn_start = _pilot_pos
			_apply_uav01_airframe_pose(_pilot_pos, _pilot_yaw, 0.0, 0.0)
			_uav01_speed_kmh = _pilot_speed_mps * 3.6
			_uav01_heading_deg = fposmod(rad_to_deg(_pilot_yaw), 360.0)
			return
		# CCW left pivot in compass yaw: yaw goes 3*PI/2 -> PI -> PI/2 (decreasing by phi!)
		_uav_rwy_turn_phi = minf(_uav_rwy_turn_phi + UAV01_TAXI_TURN_RATE * dt, PI)
		_pilot_yaw = wrapf(1.5 * PI - _uav_rwy_turn_phi, 0.0, TAU)
		_pilot_pos.x = _uav_rwy_turn_start.x - UAV01_RWY_TURN_RADIUS_M * sin(_uav_rwy_turn_phi)
		_pilot_pos.z = _uav_rwy_turn_start.z + UAV01_RWY_TURN_RADIUS_M * (1.0 - cos(_uav_rwy_turn_phi))
		_pilot_pos.y = UAV01_RWY_Y
		_pilot_speed_mps = UAV01_RWY_TURN_RADIUS_M * UAV01_TAXI_TURN_RATE
		_apply_uav01_airframe_pose(_pilot_pos, _pilot_yaw, 0.0, 0.0)
		_uav01_speed_kmh = _pilot_speed_mps * 3.6
		_uav01_heading_deg = fposmod(rad_to_deg(_pilot_yaw), 360.0)
		if _uav_rwy_turn_phi >= PI - 0.001:
			_uav_sub_stage = 4
			_uav_phase_t = 0.0
		return

	# Sub-stage 4: Roll smoothly 4m East onto RWY 09 centerline & spool pusher prop
	_pilot_speed_mps = move_toward(_pilot_speed_mps, 0.0, 3.6 * dt)
	_pilot_pos.x += sin(_pilot_yaw) * _pilot_speed_mps * dt
	_pilot_pos.z = lerpf(_pilot_pos.z - cos(_pilot_yaw) * _pilot_speed_mps * dt, UAV01_RWY_Z, clampf(dt * 2.5, 0.0, 1.0))
	_pilot_pos.y = lerpf(_pilot_pos.y, UAV01_RWY_Y, clampf(dt * 4.0, 0.0, 1.0))
	var ly_err := _angle_diff_rad(_pilot_yaw, PI * 0.5)
	_pilot_yaw = wrapf(_pilot_yaw + clampf(ly_err, -UAV01_TAXI_TURN_RATE * dt, UAV01_TAXI_TURN_RATE * dt), 0.0, TAU)
	_pilot_pitch_rad = lerpf(_pilot_pitch_rad, 0.0, clampf(dt * 5.0, 0.0, 1.0))
	_pilot_bank_rad = lerpf(_pilot_bank_rad, 0.0, clampf(dt * 5.0, 0.0, 1.0))
	_apply_uav01_airframe_pose(_pilot_pos, _pilot_yaw, _pilot_pitch_rad, _pilot_bank_rad)
	_uav01_speed_kmh = _pilot_speed_mps * 3.6
	_uav01_heading_deg = fposmod(rad_to_deg(_pilot_yaw), 360.0)
	if _uav_phase_t >= 1.2 and absf(ly_err) <= 0.04 and _pilot_speed_mps <= 0.25:
		_uav01_state = UAVState.RUNWAY_TAKEOFF
		_uav_phase_t = 0.0


func _step_uav01_runway_takeoff(dt: float) -> void:
	_uav_phase_t += dt
	# STOL takeoff roll <= 160m: smooth 1.2s spool -> accel ~2.45 m/s^2 -> Vr = 22.0 m/s around X = -30m!
	var spool := clampf(_uav_phase_t / 1.2, 0.0, 1.0)
	var thrust_a := 2.45 * lerpf(0.25, 1.0, spool * spool * (3.0 - 2.0 * spool))
	var drag_a := 0.0006 * _pilot_speed_mps * _pilot_speed_mps
	_pilot_speed_mps = minf(_pilot_speed_mps + maxf(thrust_a - drag_a, 0.5) * dt, 29.0)

	var y_err := _angle_diff_rad(_pilot_yaw, PI * 0.5)
	_pilot_yaw = wrapf(_pilot_yaw + clampf(y_err, -1.2 * dt, 1.2 * dt), 0.0, TAU)
	_pilot_bank_rad = lerpf(_pilot_bank_rad, 0.0, clampf(dt * 4.5, 0.0, 1.0))

	var vy := 0.0
	if _pilot_speed_mps >= UAV01_VR_MPS:
		_pilot_pitch_rad = move_toward(_pilot_pitch_rad, deg_to_rad(9.5), deg_to_rad(3.5) * dt)
		var excess_v := maxf(_pilot_speed_mps - UAV01_VR_MPS, 0.0)
		var pitch_frac := clampf(_pilot_pitch_rad / deg_to_rad(9.0), 0.0, 1.0)
		vy = clampf((0.75 + excess_v * 0.70) * pitch_frac, 0.0, UAV01_MAX_CLIMB_AUTO_MPS)
		_pilot_pos.y += vy * dt
	else:
		_pilot_pos.y = UAV01_RWY_Y
		_pilot_pitch_rad = move_toward(_pilot_pitch_rad, 0.0, deg_to_rad(4.0) * dt)

	var horiz_spd := sqrt(maxf(_pilot_speed_mps * _pilot_speed_mps - vy * vy, 0.0))
	_pilot_pos.x += sin(_pilot_yaw) * horiz_spd * dt
	_pilot_pos.z = lerpf(_pilot_pos.z - cos(_pilot_yaw) * horiz_spd * dt, UAV01_RWY_Z, clampf(dt * 3.0, 0.0, 1.0))
	_apply_uav01_airframe_pose(_pilot_pos, _pilot_yaw, _pilot_pitch_rad, _pilot_bank_rad)
	_uav01_speed_kmh = _pilot_speed_mps * 3.6
	_uav01_heading_deg = fposmod(rad_to_deg(_pilot_yaw), 360.0)

	if _pilot_pos.y >= 14.0 or _pilot_pos.x >= 140.0:
		_release_uav_atc_lock()
		_uav01_state = UAVState.CLIMB_TO_ORBIT
		_uav_phase_t = 0.0


func _step_uav01_climb_to_orbit(dt: float) -> void:
	_uav_phase_t += dt
	_pilot_speed_mps = move_toward(_pilot_speed_mps, UAV01_CRUISE_SPEED_MPS, 2.5 * dt)

	# Climb East past island end first, then smoothly join widened patrol ellipse at 164m (climb <= 5.5 m/s)
	var near_theta := _nearest_orbit_angle(_pilot_pos)
	var lead_theta := wrapf(near_theta + 0.36, 0.0, TAU)
	var target_pt := _sample_orbit_pos(lead_theta)
	if _pilot_pos.y < 52.0 and _pilot_pos.x < 340.0:
		target_pt = Vector3(360.0, UAV01_ALTITUDE_M, -260.0)

	var desired_yaw := wrapf(atan2(target_pt.x - _pilot_pos.x, -(target_pt.z - _pilot_pos.z)), 0.0, TAU)
	var turn_res := _uav_coordinated_turn_step(_pilot_yaw, desired_yaw, _pilot_bank_rad, _pilot_speed_mps, UAV01_MAX_BANK_AUTO_RAD, 3.0, dt)
	_pilot_yaw = turn_res.x
	_pilot_bank_rad = turn_res.y

	var desired_vy := clampf((target_pt.y - _pilot_pos.y) * 0.25, -4.0, UAV01_MAX_CLIMB_AUTO_MPS)
	var eff_v := maxf(_pilot_speed_mps, UAV01_MIN_SPEED_MPS)
	var target_pitch := clampf(asin(clampf(desired_vy / eff_v, -0.20, 0.23)), -UAV01_MAX_PITCH_MANUAL_RAD, UAV01_MAX_PITCH_MANUAL_RAD)
	_pilot_pitch_rad = lerpf(_pilot_pitch_rad, target_pitch, clampf(1.0 - exp(-4.0 * dt), 0.0, 1.0))

	var vy_act := clampf(sin(_pilot_pitch_rad) * _pilot_speed_mps, -4.5, UAV01_MAX_CLIMB_AUTO_MPS)
	var horiz_spd := sqrt(maxf(_pilot_speed_mps * _pilot_speed_mps - vy_act * vy_act, 0.0))
	_pilot_pos.x += sin(_pilot_yaw) * horiz_spd * dt
	_pilot_pos.z += -cos(_pilot_yaw) * horiz_spd * dt
	_pilot_pos.y = clampf(_pilot_pos.y + vy_act * dt, UAV01_RWY_Y + 8.0, UAV01_ALTITUDE_M + 8.0)

	_apply_uav01_airframe_pose(_pilot_pos, _pilot_yaw, _pilot_pitch_rad, _pilot_bank_rad)
	_uav01_speed_kmh = _pilot_speed_mps * 3.6
	_uav01_heading_deg = fposmod(rad_to_deg(_pilot_yaw), 360.0)

	var near_pt := _sample_orbit_pos(near_theta)
	var dx := near_pt.x - _pilot_pos.x
	var dz := near_pt.z - _pilot_pos.z
	if (dx * dx + dz * dz) < 34.0 * 34.0 and absf(_pilot_pos.y - near_pt.y) < 6.0:
		_uav01_orbit_angle = near_theta
		_orbit_blend_timer = 0.90
		_uav01_state = UAVState.AUTO_PATROL


func _step_uav01_approach_landing(dt: float) -> void:
	_uav_phase_t += dt
	var atc := _ensure_atc_ref()

	# Sub-stage 0: Descend along wide NW vectoring path to RWY 09 Final entry (-1560, 94, -326) Eastbound
	if _uav_sub_stage == 0:
		var leg_spd := 22.5 if _uav_wp_idx >= UAV_APPROACH_VECTOR_PTS.size() - 3 else UAV01_CRUISE_SPEED_MPS
		_pilot_speed_mps = move_toward(_pilot_speed_mps, leg_spd, 3.2 * dt)
		var target := UAV_APPROACH_VECTOR_PTS[_uav_wp_idx]
		var r_min := (_pilot_speed_mps * _pilot_speed_mps) / (9.81 * tan(UAV01_MAX_BANK_AUTO_RAD))
		var pass_r := 85.0 if _uav_wp_idx < UAV_APPROACH_VECTOR_PTS.size() - 1 else 65.0
		if _uav_should_advance_air_wp(UAV_APPROACH_VECTOR_PTS, _uav_wp_idx, _pilot_pos, pass_r, r_min):
			_uav_wp_idx += 1
			if _uav_wp_idx >= UAV_APPROACH_VECTOR_PTS.size():
				# Request ATC RWY 09 landing clearance ONLY when turning onto Final Eastbound (X ~ -1560)!
				var held_now := (atc != null and bool(atc.call("is_aircraft_held", UAV01_CALLSIGN)))
				if _uav_has_rwy_lock or atc == null or (not held_now and bool(atc.call("request_landing_clearance", UAV01_CALLSIGN, 0))):
					_uav_has_rwy_lock = true
					_uav_sub_stage = 2
					if atc != null:
						atc.set_aircraft_landing_state(UAV01_AIRCRAFT_ID, true, false)
				else:
					if atc != null and atc.has_method("register_waiting_queue"):
						atc.call("register_waiting_queue", UAV01_CALLSIGN, "runway", "landing", 0)
					_uav_sub_stage = 1
					_uav_clearance_retry_t = 0.0
					_uav_hold_hb_t = 2.0
				return
			target = UAV_APPROACH_VECTOR_PTS[_uav_wp_idx]
		var dx := target.x - _pilot_pos.x
		var dz := target.z - _pilot_pos.z

		var desired_yaw := wrapf(atan2(dx, -dz), 0.0, TAU)
		var turn_res := _uav_coordinated_turn_step(_pilot_yaw, desired_yaw, _pilot_bank_rad, _pilot_speed_mps, UAV01_MAX_BANK_AUTO_RAD, 3.0, dt)
		_pilot_yaw = turn_res.x
		_pilot_bank_rad = turn_res.y

		var desired_vy := clampf((target.y - _pilot_pos.y) * 0.22, -4.5, UAV01_MAX_CLIMB_AUTO_MPS)
		var eff_v := maxf(_pilot_speed_mps, UAV01_MIN_SPEED_MPS)
		var target_pitch := clampf(asin(clampf(desired_vy / eff_v, -0.20, 0.20)), -UAV01_MAX_PITCH_MANUAL_RAD, UAV01_MAX_PITCH_MANUAL_RAD)
		_pilot_pitch_rad = lerpf(_pilot_pitch_rad, target_pitch, clampf(dt * 3.0, 0.0, 1.0))

		var vy_act := clampf(sin(_pilot_pitch_rad) * _pilot_speed_mps, -4.8, UAV01_MAX_CLIMB_AUTO_MPS)
		var h_spd := sqrt(maxf(_pilot_speed_mps * _pilot_speed_mps - vy_act * vy_act, 0.0))
		_pilot_pos.x += sin(_pilot_yaw) * h_spd * dt
		_pilot_pos.z += -cos(_pilot_yaw) * h_spd * dt
		_pilot_pos.y = clampf(_pilot_pos.y + vy_act * dt, 60.0, UAV01_MAX_ALT_M)
		_apply_uav01_airframe_pose(_pilot_pos, _pilot_yaw, _pilot_pitch_rad, _pilot_bank_rad)
		_uav01_speed_kmh = _pilot_speed_mps * 3.6
		_uav01_heading_deg = fposmod(rad_to_deg(_pilot_yaw), 360.0)
		return

	# Sub-stage 1: Holding circle NW of RWY 09 (-1580, 112, -570, R=230m) while RWY 09 is occupied (never hogs lock!)
	if _uav_sub_stage == 1:
		_pilot_speed_mps = move_toward(_pilot_speed_mps, 25.0, 3.0 * dt)
		var near_a := atan2(-(_pilot_pos.z - UAV01_HOLD_CENTER.z), _pilot_pos.x - UAV01_HOLD_CENTER.x)
		var lead_a := wrapf(near_a + 0.45, 0.0, TAU)
		var hx := UAV01_HOLD_CENTER.x + cos(lead_a) * UAV01_HOLD_RADIUS
		var hz := UAV01_HOLD_CENTER.z - sin(lead_a) * UAV01_HOLD_RADIUS
		var desired_yaw := wrapf(atan2(hx - _pilot_pos.x, -(hz - _pilot_pos.z)), 0.0, TAU)
		var turn_res := _uav_coordinated_turn_step(_pilot_yaw, desired_yaw, _pilot_bank_rad, _pilot_speed_mps, UAV01_MAX_BANK_AUTO_RAD, 3.0, dt)
		_pilot_yaw = turn_res.x
		_pilot_bank_rad = turn_res.y

		var desired_vy := clampf((UAV01_HOLD_CENTER.y - _pilot_pos.y) * 0.22, -4.0, 4.5)
		var target_pitch := clampf(asin(clampf(desired_vy / maxf(_pilot_speed_mps, 16.0), -0.18, 0.18)), -UAV01_MAX_PITCH_MANUAL_RAD, UAV01_MAX_PITCH_MANUAL_RAD)
		_pilot_pitch_rad = lerpf(_pilot_pitch_rad, target_pitch, clampf(dt * 3.0, 0.0, 1.0))

		var vy_act := clampf(sin(_pilot_pitch_rad) * _pilot_speed_mps, -4.5, 4.8)
		var h_spd := sqrt(maxf(_pilot_speed_mps * _pilot_speed_mps - vy_act * vy_act, 0.0))
		_pilot_pos.x += sin(_pilot_yaw) * h_spd * dt
		_pilot_pos.z += -cos(_pilot_yaw) * h_spd * dt
		_pilot_pos.y = clampf(_pilot_pos.y + vy_act * dt, 85.0, UAV01_MAX_ALT_M)
		_apply_uav01_airframe_pose(_pilot_pos, _pilot_yaw, _pilot_pitch_rad, _pilot_bank_rad)
		_uav01_speed_kmh = _pilot_speed_mps * 3.6
		_uav01_heading_deg = fposmod(rad_to_deg(_pilot_yaw), 360.0)

		# Non-locking 2.0s waiting queue heartbeat so UAV-01 stays stably visible in ATC queue & never prunes after 15s
		if atc != null and atc.has_method("register_waiting_queue"):
			_uav_hold_hb_t -= dt
			if _uav_hold_hb_t <= 0.0:
				_uav_hold_hb_t = 2.0
				atc.call("register_waiting_queue", UAV01_CALLSIGN, "runway", "landing", 0)

		# Leave hold only when NOT held by commander AND ATC grants landing clearance -> descends cleanly onto (-1560, 94, -326) Eastbound -> _uav_sub_stage = 2!
		if _pilot_pos.x <= -1620.0 and _pilot_pos.z >= -680.0:
			_uav_clearance_retry_t -= dt
			if _uav_clearance_retry_t <= 0.0:
				_uav_clearance_retry_t = 1.0
				if atc == null or (not bool(atc.call("is_aircraft_held", UAV01_CALLSIGN)) and bool(atc.call("request_landing_clearance", UAV01_CALLSIGN, 0))):
					_uav_has_rwy_lock = true
					_uav_hold_hb_t = 0.0
					_uav_sub_stage = 0
					_uav_wp_idx = 2
		return

	# Sub-stage 2: Committed RWY 09 Final Approach on 3.60 deg glideslope + continuous exponential flare!
	var rem_x := UAV01_TOUCHDOWN_AIM_X - _pilot_pos.x
	var h_agl := maxf(_pilot_pos.y - UAV01_RWY_Y, 0.0)
	var in_flare := (h_agl <= UAV01_FLARE_START_AGL_M and _pilot_pos.x >= -280.0)

	var app_t := clampf((_pilot_pos.x - (-1560.0)) / (UAV01_TOUCHDOWN_AIM_X - (-1560.0)), 0.0, 1.0)
	var target_spd := lerpf(26.5, 20.0, app_t)
	if in_flare:
		var flare_u := clampf(1.0 - (h_agl / UAV01_FLARE_START_AGL_M), 0.0, 1.0)
		target_spd = lerpf(20.0, 17.5, flare_u)
	_pilot_speed_mps = move_toward(_pilot_speed_mps, target_spd, 3.2 * dt)

	# True heading localizer alignment onto RWY 09 centerline (Z = -326.0, Eastbound yaw = PI/2)
	var z_err := UAV01_RWY_Z - _pilot_pos.z
	var look_x := clampf(absf(z_err) * 3.4, 140.0, 360.0)
	var loc_yaw := wrapf(atan2(look_x, -z_err), 0.0, TAU)
	var loc_diff := clampf(_angle_diff_rad(PI * 0.5, loc_yaw), -deg_to_rad(20.0), deg_to_rad(20.0))
	var desired_yaw := wrapf(PI * 0.5 + loc_diff, 0.0, TAU)
	if h_agl < 10.0:
		_pilot_bank_rad = lerpf(_pilot_bank_rad, 0.0, clampf(dt * 4.5, 0.0, 1.0))
		var r_err := _angle_diff_rad(_pilot_yaw, desired_yaw)
		_pilot_yaw = wrapf(_pilot_yaw + clampf(r_err, -0.25 * dt, 0.25 * dt), 0.0, TAU)
	else:
		var turn_res := _uav_coordinated_turn_step(_pilot_yaw, desired_yaw, _pilot_bank_rad, _pilot_speed_mps, deg_to_rad(14.0), 3.2, dt)
		_pilot_yaw = turn_res.x
		_pilot_bank_rad = turn_res.y

	var glide_y := UAV01_RWY_Y + maxf(rem_x, 0.0) * UAV01_GLIDE_SLOPE_TAN
	var vy_glide := -_pilot_speed_mps * UAV01_GLIDE_SLOPE_TAN
	var vy_cmd := clampf(vy_glide + (glide_y - _pilot_pos.y) * 0.42, -3.6, 0.4)
	if in_flare:
		var flare_u := clampf(1.0 - (h_agl / UAV01_FLARE_START_AGL_M), 0.0, 1.0)
		var vy_exp := -clampf(h_agl * 0.55 + 0.45, 0.45, 2.6)
		vy_cmd = maxf(vy_cmd, vy_exp)
		var flare_pitch := lerpf(deg_to_rad(1.5), deg_to_rad(5.6), flare_u * flare_u * (3.0 - 2.0 * flare_u))
		_pilot_pitch_rad = lerpf(_pilot_pitch_rad, flare_pitch, clampf(dt * 3.8, 0.0, 1.0))
	else:
		var app_pitch := deg_to_rad(1.2) + clampf((glide_y - _pilot_pos.y) * 0.004, -deg_to_rad(2.5), deg_to_rad(2.5))
		_pilot_pitch_rad = lerpf(_pilot_pitch_rad, app_pitch, clampf(dt * 2.5, 0.0, 1.0))

	var h_spd := sqrt(maxf(_pilot_speed_mps * _pilot_speed_mps - vy_cmd * vy_cmd, 0.0))
	_pilot_pos.x += sin(_pilot_yaw) * h_spd * dt
	_pilot_pos.z += -cos(_pilot_yaw) * h_spd * dt
	_pilot_pos.y = maxf(_pilot_pos.y + vy_cmd * dt, UAV01_RWY_Y)
	_apply_uav01_airframe_pose(_pilot_pos, _pilot_yaw, _pilot_pitch_rad, _pilot_bank_rad)
	_uav01_speed_kmh = _pilot_speed_mps * 3.6
	_uav01_heading_deg = fposmod(rad_to_deg(_pilot_yaw), 360.0)

	if _pilot_pos.y <= UAV01_RWY_Y + 0.015 and _pilot_pos.x >= -170.0:
		_pilot_pos.y = UAV01_RWY_Y
		_uav_touchdown_pitch_rad = maxf(_pilot_pitch_rad, deg_to_rad(5.0))
		_uav01_state = UAVState.LANDING_ROLLOUT
		_uav_phase_t = 0.0
		if atc != null:
			atc.set_aircraft_landing_state(UAV01_AIRCRAFT_ID, false, false)


func _step_uav01_landing_rollout(dt: float) -> void:
	_uav_phase_t += dt
	# Smooth nosewheel derotation over 1.5s + realistic braking ~3.2 m/s^2
	var derot_u := clampf(_uav_phase_t / 1.5, 0.0, 1.0)
	_pilot_pitch_rad = lerpf(_uav_touchdown_pitch_rad, 0.0, derot_u * derot_u * (3.0 - 2.0 * derot_u))
	_pilot_speed_mps = move_toward(_pilot_speed_mps, 0.0, 3.2 * dt)
	_pilot_bank_rad = lerpf(_pilot_bank_rad, 0.0, clampf(dt * 5.0, 0.0, 1.0))

	var z_err := UAV01_RWY_Z - _pilot_pos.z
	var steer_yaw := wrapf(PI * 0.5 + clampf(_angle_diff_rad(PI * 0.5, atan2(26.0, -z_err)), -0.18, 0.18), 0.0, TAU)
	var y_err := _angle_diff_rad(_pilot_yaw, steer_yaw)
	_pilot_yaw = wrapf(_pilot_yaw + clampf(y_err, -UAV01_TAXI_TURN_RATE * dt, UAV01_TAXI_TURN_RATE * dt), 0.0, TAU)
	_pilot_pos.x += sin(_pilot_yaw) * _pilot_speed_mps * dt
	_pilot_pos.z += -cos(_pilot_yaw) * _pilot_speed_mps * dt
	_pilot_pos.y = UAV01_RWY_Y
	_apply_uav01_airframe_pose(_pilot_pos, _pilot_yaw, _pilot_pitch_rad, _pilot_bank_rad)
	_uav01_speed_kmh = _pilot_speed_mps * 3.6
	_uav01_heading_deg = fposmod(rad_to_deg(_pilot_yaw), 360.0)

	# Slow to taxi speed near West Taxiway (-46) -> vacate directly if West of -43, else smooth runway backtrack!
	if _pilot_speed_mps <= 2.2 or (_pilot_pos.x >= -48.0 and _pilot_pos.x <= -43.0 and _pilot_speed_mps <= 4.5):
		if _pilot_pos.x > -42.0:
			_start_uav01_taxi_in(0, 0) # Backtrack turnaround on RWY 09 -> West TWY
		else:
			_start_uav01_taxi_in(2, 0) # Roll forward to West TWY (-46, -326) and exit South!


func _step_uav01_taxi_in(dt: float) -> void:
	_uav_phase_t += dt
	# Release ATC Runway 09/27 lock immediately upon vacating South onto West Taxiway (Z >= -314.0)!
	if _uav_has_rwy_lock and _pilot_pos.z >= -314.0:
		_release_uav_atc_lock()

	# Sub-stage 0: Smooth tight R=1.0m 180-deg differential-brake turnaround if rolled East of West Taxiway (-46)
	if _uav_sub_stage == 0:
		if _uav_rwy_turn_phi <= 0.001 and (_pilot_speed_mps > 0.6 or absf(_angle_diff_rad(_pilot_yaw, PI * 0.5)) > 0.08):
			_pilot_speed_mps = move_toward(_pilot_speed_mps, 0.0, 3.8 * dt)
			var e_err := _angle_diff_rad(_pilot_yaw, PI * 0.5)
			_pilot_yaw = wrapf(_pilot_yaw + clampf(e_err, -UAV01_TAXI_TURN_RATE * dt, UAV01_TAXI_TURN_RATE * dt), 0.0, TAU)
			_pilot_pos.x += sin(_pilot_yaw) * _pilot_speed_mps * dt
			_pilot_pos.z = clampf(lerpf(_pilot_pos.z, UAV01_RWY_Z + UAV01_RWY_TURN_RADIUS_M, clampf(dt * 2.5, 0.0, 1.0)), UAV01_RWY_Z - 1.2, UAV01_RWY_Z + 1.2)
			_pilot_pos.y = UAV01_RWY_Y
			_uav_rwy_turn_start = _pilot_pos
			_apply_uav01_airframe_pose(_pilot_pos, _pilot_yaw, 0.0, 0.0)
			_uav01_speed_kmh = _pilot_speed_mps * 3.6
			_uav01_heading_deg = fposmod(rad_to_deg(_pilot_yaw), 360.0)
			return
		# CCW left pivot in compass yaw: PI/2 -> 0 -> 3*PI/2 (decreasing by phi!)
		_uav_rwy_turn_phi = minf(_uav_rwy_turn_phi + UAV01_TAXI_TURN_RATE * dt, PI)
		_pilot_yaw = wrapf(PI * 0.5 - _uav_rwy_turn_phi, 0.0, TAU)
		_pilot_pos.x = _uav_rwy_turn_start.x + UAV01_RWY_TURN_RADIUS_M * sin(_uav_rwy_turn_phi)
		_pilot_pos.z = _uav_rwy_turn_start.z - UAV01_RWY_TURN_RADIUS_M * (1.0 - cos(_uav_rwy_turn_phi))
		_pilot_pos.y = UAV01_RWY_Y
		_pilot_speed_mps = UAV01_RWY_TURN_RADIUS_M * UAV01_TAXI_TURN_RATE
		_apply_uav01_airframe_pose(_pilot_pos, _pilot_yaw, 0.0, 0.0)
		_uav01_speed_kmh = _pilot_speed_mps * 3.6
		_uav01_heading_deg = fposmod(rad_to_deg(_pilot_yaw), 360.0)
		if _uav_rwy_turn_phi >= PI - 0.001:
			_uav_sub_stage = 1
		return

	# Sub-stage 1: Backtrack West along RWY 09 centerline to West Taxiway (-46, -326)
	if _uav_sub_stage == 1:
		var exit_pt := Vector3(-44.0, UAV01_RWY_Y, UAV01_RWY_Z)
		var dx := exit_pt.x - _pilot_pos.x
		var dz := exit_pt.z - _pilot_pos.z
		if sqrt(dx * dx + dz * dz) < 2.2 or _pilot_pos.x <= -45.0:
			_uav_sub_stage = 2
			_uav_wp_idx = 1
			return
		_uav_steer_ground_toward(exit_pt, UAV01_TAXI_SPEED_MPS, UAV01_TAXI_TURN_RATE, dt, false)
		return

	# Sub-stage 2: Taxi along West TWY -> UAV taxi strip -> Hangar entrance (-116, -285.5)
	if _uav_sub_stage == 2:
		var done2 := _uav_follow_ground_waypoints(UAV_TAXI_IN_PTS, UAV01_TAXI_SPEED_MPS, UAV01_TAXI_TURN_RATE, dt)
		if done2:
			_uav_sub_stage = 3
			_uav_phase_t = 0.0
		return

	# Sub-stage 3: Align facing North (yaw = 0.0) outside Hangar portal before straight reverse tow-in
	if _uav_sub_stage == 3:
		_pilot_speed_mps = move_toward(_pilot_speed_mps, 0.0, 3.6 * dt)
		var y_err := _angle_diff_rad(_pilot_yaw, 0.0)
		_pilot_yaw = wrapf(_pilot_yaw + clampf(y_err, -UAV01_TAXI_TURN_RATE * dt, UAV01_TAXI_TURN_RATE * dt), 0.0, TAU)
		_pilot_pos.x = lerpf(_pilot_pos.x, UAV01_HANGAR_POS.x, clampf(dt * 2.5, 0.0, 1.0))
		_pilot_pos.y = GROUND_Y
		_apply_uav01_airframe_pose(_pilot_pos, _pilot_yaw, 0.0, 0.0)
		_uav01_speed_kmh = 0.0
		_uav01_heading_deg = fposmod(rad_to_deg(_pilot_yaw), 360.0)
		if absf(y_err) <= 0.03 and _pilot_speed_mps <= 0.15:
			_pilot_yaw = 0.0
			_uav_sub_stage = 4
			_uav_phase_t = 0.0
		return

	# Sub-stage 4: Straight reverse tow-in South into UAV Maintenance Hangar (-116, 2.52, -274.5) facing North!
	var rem_z := UAV01_HANGAR_POS.z - _pilot_pos.z
	var tow_spd := clampf(rem_z * 0.55, 1.0, 2.4)
	_pilot_speed_mps = move_toward(_pilot_speed_mps, tow_spd, 3.0 * dt)
	_pilot_pos.x = lerpf(_pilot_pos.x, UAV01_HANGAR_POS.x, clampf(dt * 4.0, 0.0, 1.0))
	_pilot_pos.z = move_toward(_pilot_pos.z, UAV01_HANGAR_POS.z, _pilot_speed_mps * dt)
	_pilot_pos.y = GROUND_Y
	_pilot_yaw = 0.0
	_apply_uav01_airframe_pose(_pilot_pos, _pilot_yaw, 0.0, 0.0)
	_uav01_speed_kmh = _pilot_speed_mps * 3.6
	_uav01_heading_deg = 0.0
	if absf(_pilot_pos.z - UAV01_HANGAR_POS.z) <= 0.06:
		_release_uav_atc_lock()
		_uav01_state = UAVState.STANDBY
		_reset_wingtip_trails()


func _consume_pilot_look_input(dt: float) -> void:
	var look_dx := _pending_look_delta_px.x
	var look_dy := _pending_look_delta_px.y
	_pending_look_delta_px = Vector2.ZERO

	if not _is_input_blocked():
		var arrow_x: float = (1.0 if Input.is_key_pressed(KEY_RIGHT) else 0.0) - (1.0 if Input.is_key_pressed(KEY_LEFT) else 0.0)
		var arrow_y: float = (1.0 if Input.is_key_pressed(KEY_DOWN) else 0.0) - (1.0 if Input.is_key_pressed(KEY_UP) else 0.0)
		look_dx += arrow_x * 260.0 * dt
		look_dy += arrow_y * 200.0 * dt

	if absf(look_dx) <= 0.0001 and absf(look_dy) <= 0.0001:
		return

	if _cam_mode == "tpp":
		_tpp_yaw_off = wrapf(_tpp_yaw_off + look_dx * 0.0052, -PI, PI)
		_tpp_pitch_off = clampf(_tpp_pitch_off + look_dy * 0.0042, -0.15, 0.88)
	else:
		var inv_z := 1.0 / maxf(_zoom_mult, 1.0)
		_gimbal_yaw_off = wrapf(_gimbal_yaw_off + look_dx * 0.0048 * inv_z, -PI, PI)
		_gimbal_pitch_deg = clampf(_gimbal_pitch_deg - look_dy * 0.24 * inv_z, -82.0, 12.0)


func _update_uav_pilot_cameras(dt: float, snap: bool) -> void:
	if _uav01_root == null:
		return
	var world_uav_xf := _uav01_root.global_transform if _uav01_root.is_inside_tree() else _uav01_root.transform
	var uav_world_pos := world_uav_xf.origin

	# 1. Smooth trailing 3rd-person chase camera showing full aircraft + trails + island below
	if _uav_tpp_cam != null:
		var look_yaw := _pilot_yaw + _tpp_yaw_off
		var view_fwd := Vector3(sin(look_yaw), 0.0, -cos(look_yaw))
		var follow_dist := 13.8
		var desired_pos := (
			uav_world_pos
			- view_fwd * (cos(_tpp_pitch_off) * follow_dist)
			+ Vector3.UP * (sin(_tpp_pitch_off) * follow_dist + 1.85)
		)
		desired_pos.y = maxf(desired_pos.y, 3.0)
		if snap or not _tpp_cam_initialized or dt <= 0.0:
			_tpp_cam_pos = desired_pos
			_tpp_cam_initialized = true
		else:
			_tpp_cam_pos = _tpp_cam_pos.lerp(desired_pos, clampf(1.0 - exp(-10.0 * dt), 0.0, 1.0))
		var look_target := uav_world_pos + view_fwd * 4.5 + Vector3.UP * 0.85
		if (look_target - _tpp_cam_pos).length_squared() > 0.01:
			var tpp_xf := Transform3D(Basis.IDENTITY, _tpp_cam_pos).looking_at(look_target, Vector3.UP)
			if _uav_tpp_cam.is_inside_tree():
				_uav_tpp_cam.global_transform = tpp_xf
			else:
				_uav_tpp_cam.transform = tpp_xf

	# 2. Belly EO/IR stabilized gimbal camera below nose sensor ball (0 airframe occlusion!)
	if _uav_eoir_cam != null:
		var turret_world := world_uav_xf * Vector3(0.0, 0.52, 1.78)
		var cam_world_pos := turret_world + Vector3(0.0, -0.48, 0.0)
		var gyaw := _pilot_yaw + _gimbal_yaw_off
		var gpitch := deg_to_rad(_gimbal_pitch_deg)
		var cp := cos(gpitch)
		var aim_dir := Vector3(sin(gyaw) * cp, sin(gpitch), -cos(gyaw) * cp).normalized()
		var eoir_xf := Transform3D(Basis.IDENTITY, cam_world_pos).looking_at(cam_world_pos + aim_dir * 40.0, Vector3.UP)
		if _uav_eoir_cam.is_inside_tree():
			_uav_eoir_cam.global_transform = eoir_xf
		else:
			_uav_eoir_cam.transform = eoir_xf


func _reset_wingtip_trails() -> void:
	_trail_head = 0
	_trail_count = 0
	_trail_sample_accum = 0.0
	_trail_rebuild_accum = UAV_TRAIL_REBUILD_INTERVAL
	if _trail_mesh != null:
		_trail_mesh.clear_surfaces()


func _update_wingtip_trails(dt: float, airborne: bool, cur_night: float) -> void:
	if _trail_mi == null or _trail_mesh == null:
		return
	if not airborne:
		_trail_mi.visible = false
		if _trail_count > 0:
			_reset_wingtip_trails()
		return

	var cam_pos := _pilot_pos + Vector3(0.0, -70.0, 0.0)
	var vp := get_viewport()
	if vp != null:
		var active_cam := vp.get_camera_3d()
		if active_cam != null and active_cam.is_inside_tree():
			cam_pos = active_cam.global_position

	var uav_world_pos := _uav01_root.global_position if _uav01_root.is_inside_tree() else _uav01_root.position
	if cam_pos.distance_squared_to(uav_world_pos) > UAV_TRAIL_MAX_CAM_DIST_SQ:
		_trail_mi.visible = false
		if _trail_count > 0:
			_reset_wingtip_trails()
		return

	_trail_mi.visible = true
	var uav_xf := _uav01_root.transform
	var p_left := uav_xf * UAV01_WINGTIP_LOCAL_PORT
	var p_right := uav_xf * UAV01_WINGTIP_LOCAL_STBD

	if _trail_count == 0:
		_trail_head = 0
		_trail_count = 1
		_trail_left_pts[0] = p_left
		_trail_right_pts[0] = p_right
		_trail_sample_accum = 0.0
		_trail_rebuild_accum = UAV_TRAIL_REBUILD_INTERVAL
		_trail_mesh.clear_surfaces()
		return

	_trail_sample_accum += dt
	var prev_idx := (_trail_head - 1 + UAV_TRAIL_MAX_POINTS) % UAV_TRAIL_MAX_POINTS
	var dist_sq := p_left.distance_squared_to(_trail_left_pts[prev_idx]) if _trail_count >= 2 else p_left.distance_squared_to(_trail_left_pts[_trail_head])
	if _trail_sample_accum >= UAV_TRAIL_SAMPLE_INTERVAL or dist_sq >= 4.0:
		_trail_sample_accum = 0.0
		_trail_head = (_trail_head + 1) % UAV_TRAIL_MAX_POINTS
		if _trail_count < UAV_TRAIL_MAX_POINTS:
			_trail_count += 1
	_trail_left_pts[_trail_head] = p_left
	_trail_right_pts[_trail_head] = p_right

	if _trail_count < 2:
		return

	_trail_rebuild_accum += dt
	if _trail_rebuild_accum < UAV_TRAIL_REBUILD_INTERVAL:
		return
	_trail_rebuild_accum = 0.0

	var base_alpha := lerpf(0.46, 0.22, cur_night)
	_trail_mesh.clear_surfaces()
	_trail_mesh.surface_begin(Mesh.PRIMITIVE_TRIANGLES, _trail_mat)
	_emit_trail_ribbon(_trail_left_pts, cam_pos, base_alpha)
	_emit_trail_ribbon(_trail_right_pts, cam_pos, base_alpha)
	_trail_mesh.surface_end()


func _emit_trail_ribbon(pts: PackedVector3Array, cam_pos: Vector3, base_alpha: float) -> void:
	var n_segs := _trail_count - 1
	var inv_n := 1.0 / float(maxi(n_segs, 1))
	for i in range(n_segs):
		var idx0 := (_trail_head - i + UAV_TRAIL_MAX_POINTS) % UAV_TRAIL_MAX_POINTS
		var idx1 := (_trail_head - i - 1 + UAV_TRAIL_MAX_POINTS) % UAV_TRAIL_MAX_POINTS
		var p0 := pts[idx0]
		var p1 := pts[idx1]
		var seg := p0 - p1
		var seg_len_sq := seg.length_squared()
		if seg_len_sq < 0.0004:
			continue
		var dir := seg / sqrt(seg_len_sq)
		var mid := (p0 + p1) * 0.5
		var to_cam := cam_pos - mid
		var perp := dir.cross(to_cam)
		if perp.length_squared() < 0.0001:
			perp = dir.cross(Vector3.UP)
		if perp.length_squared() < 0.0001:
			perp = Vector3.RIGHT
		perp = perp.normalized()

		var t0 := float(i) * inv_n
		var t1 := float(i + 1) * inv_n
		var w0 := lerpf(0.06, 0.34, t0)
		var w1 := lerpf(0.06, 0.34, t1)
		var a0 := base_alpha * pow(1.0 - t0, 1.45) * clampf(t0 * 8.0 + 0.15, 0.0, 1.0)
		var a1 := base_alpha * pow(1.0 - t1, 1.45) * clampf(t1 * 8.0 + 0.15, 0.0, 1.0)
		var col0 := Color(0.96, 0.98, 1.0, a0)
		var col1 := Color(0.96, 0.98, 1.0, a1)

		var v0l := p0 - perp * w0
		var v0r := p0 + perp * w0
		var v1l := p1 - perp * w1
		var v1r := p1 + perp * w1

		_trail_mesh.surface_set_color(col0); _trail_mesh.surface_add_vertex(v0l)
		_trail_mesh.surface_set_color(col0); _trail_mesh.surface_add_vertex(v0r)
		_trail_mesh.surface_set_color(col1); _trail_mesh.surface_add_vertex(v1r)
		_trail_mesh.surface_set_color(col0); _trail_mesh.surface_add_vertex(v0l)
		_trail_mesh.surface_set_color(col1); _trail_mesh.surface_add_vertex(v1r)
		_trail_mesh.surface_set_color(col1); _trail_mesh.surface_add_vertex(v1l)


func _update_uav01(dt: float, force_snap: bool) -> void:
	if _uav01_root == null:
		return

	var cur_hour: float = float(_game_state.get("time_of_day")) if _game_state != null else 6.75
	var cur_night: float = float(_game_state.get("night_factor")) if _game_state != null else 0.0

	if _pilot_session_active:
		_consume_pilot_look_input(dt)
		match _uav01_state:
			UAVState.MANUAL_PILOT:
				_step_uav01_manual_pilot(dt)
			UAVState.RETURN_TO_ORBIT:
				_step_uav01_return_to_orbit(dt)
			UAVState.AUTO_PATROL:
				_step_uav01_auto_patrol(dt, false)
			_:
				_uav01_state = UAVState.MANUAL_PILOT
				_step_uav01_manual_pilot(dt)
	else:
		var cine_active := (_game_state != null and bool(_game_state.get("cinematic_playing")))
		var in_cine_uav := (cine_active and _post_manual_patrol_timer > 0.0)
		if force_snap and not in_cine_uav:
			_post_manual_patrol_timer = 0.0
		elif _post_manual_patrol_timer > 0.0:
			_post_manual_patrol_timer = maxf(0.0, _post_manual_patrol_timer - dt)

		var grounded := _is_uav01_grounded_condition()
		var want_patrol := (not grounded) and (_is_uav01_patrol_hour(cur_hour) or (_post_manual_patrol_timer > 0.0))
		if force_snap:
			_release_uav_atc_lock()
			if want_patrol:
				# CRITICAL: Intro Act 5B & direct load jump straight into AUTO_PATROL (Y > 14m)!
				_uav01_state = UAVState.AUTO_PATROL
				_orbit_blend_timer = 0.0
				_reset_wingtip_trails()
				_step_uav01_auto_patrol(0.0, true)
			else:
				_uav01_state = UAVState.STANDBY
				_reset_wingtip_trails()
		else:
			if cine_active and not in_cine_uav:
				# Cinematic playing outside Act 5B -> keep UAV-01 parked cleanly in Hangar
				if _uav01_state != UAVState.STANDBY:
					_release_uav_atc_lock()
					_uav01_state = UAVState.STANDBY
					_reset_wingtip_trails()
			elif want_patrol:
				match _uav01_state:
					UAVState.STANDBY:
						_start_uav01_taxi_out()
						_step_uav01_taxi_out(dt)
					UAVState.TAXI_OUT:
						_step_uav01_taxi_out(dt)
					UAVState.RUNWAY_TAKEOFF:
						_step_uav01_runway_takeoff(dt)
					UAVState.CLIMB_TO_ORBIT:
						_step_uav01_climb_to_orbit(dt)
					UAVState.RETURN_TO_ORBIT:
						_step_uav01_return_to_orbit(dt)
					UAVState.AUTO_PATROL:
						_step_uav01_auto_patrol(dt, false)
					UAVState.APPROACH_LANDING:
						# Storm cleared or new patrol shift started while still airborne -> rejoin patrol!
						_release_uav_atc_lock()
						_uav01_state = UAVState.CLIMB_TO_ORBIT
						_step_uav01_climb_to_orbit(dt)
					UAVState.LANDING_ROLLOUT:
						_step_uav01_landing_rollout(dt)
					UAVState.TAXI_IN:
						_step_uav01_taxi_in(dt)
			else:
				# Shift ended or storm hold -> recover via real approach, landing rollout & taxi back to Hangar!
				match _uav01_state:
					UAVState.STANDBY:
						pass
					UAVState.AUTO_PATROL, UAVState.CLIMB_TO_ORBIT, UAVState.RETURN_TO_ORBIT:
						_start_uav01_approach_landing()
						_step_uav01_approach_landing(dt)
					UAVState.APPROACH_LANDING:
						_step_uav01_approach_landing(dt)
					UAVState.LANDING_ROLLOUT:
						_step_uav01_landing_rollout(dt)
					UAVState.TAXI_IN:
						_step_uav01_taxi_in(dt)
					UAVState.TAXI_OUT:
						if _uav_sub_stage == 0 and _pilot_pos.z > -290.0:
							# Still on South Hangar apron -> reverse straight back along Z=-285.5 to Hangar (never clip UAV-02/03!)
							_release_uav_atc_lock()
							_start_uav01_taxi_in(2, 5)
							_step_uav01_taxi_in(dt)
						elif _uav_sub_stage <= 1:
							_release_uav_atc_lock()
							_start_uav01_taxi_in(2, 3) # Return along UAV taxi strip straight to Hangar!
							_step_uav01_taxi_in(dt)
						elif _uav_sub_stage == 2 and _pilot_pos.z >= -314.0:
							# Still South of RWY 09 on West TWY -> release ATC lock & turn West off West TWY (never drive onto RWY 09!)
							_release_uav_atc_lock()
							_start_uav01_taxi_in(2, 2)
							_step_uav01_taxi_in(dt)
						else:
							# Already on RWY 09 -> vacate cleanly via West TWY to Hangar (holding ATC lock until Z >= -314)
							_start_uav01_taxi_in(2 if _pilot_pos.x <= -42.0 else 0, 0)
							_step_uav01_taxi_in(dt)
					UAVState.RUNWAY_TAKEOFF:
						if _pilot_pos.y > UAV01_RWY_Y + 2.0:
							_release_uav_atc_lock()
							_start_uav01_approach_landing()
							_step_uav01_approach_landing(dt)
						else:
							_uav_touchdown_pitch_rad = _pilot_pitch_rad
							_uav01_state = UAVState.LANDING_ROLLOUT
							_uav_phase_t = 0.0
							_step_uav01_landing_rollout(dt)

	# Periodically refresh active ATC runway lock while genuinely progressing on/approaching RWY 09
	if _uav_has_rwy_lock:
		_uav_lock_refresh_accum += dt
		if _uav_lock_refresh_accum >= 0.5:
			_uav_lock_refresh_accum = 0.0
			var atc_r := _ensure_atc_ref()
			if atc_r != null:
				var prog := (
					_uav01_state == UAVState.RUNWAY_TAKEOFF
					or (_uav01_state == UAVState.APPROACH_LANDING and (_uav_sub_stage == 2 or (_uav_sub_stage == 0 and _uav_has_rwy_lock)))
					or _uav01_state == UAVState.LANDING_ROLLOUT
					or (_uav01_state == UAVState.TAXI_OUT and ((_uav_sub_stage == 2 and _pilot_speed_mps > 0.3) or _uav_sub_stage == 3 or (_uav_sub_stage == 4 and _uav_phase_t < 4.0)))
					or (_uav01_state == UAVState.TAXI_IN and (_uav_sub_stage == 0 or _pilot_speed_mps > 0.3))
				)
				if prog:
					atc_r.refresh_runway_lock(UAV01_CALLSIGN)

	var active_now := (_uav01_state != UAVState.STANDBY)
	var airborne := _is_uav_airborne_state()
	_uav01_active = active_now

	if active_now:
		if airborne:
			_uav01_battery_pct = maxf(12.0, _uav01_battery_pct - dt * 0.025)

		# Clearly spinning rear 3-blade pusher propeller (smooth idle-to-cruise RPM!)
		if _uav01_prop_pivot != null:
			var prop_rate := (
				lerpf(42.0, 74.0, clampf((_pilot_speed_mps - UAV01_MIN_SPEED_MPS) / (UAV01_MAX_SPEED_MPS - UAV01_MIN_SPEED_MPS), 0.0, 1.0))
				if airborne
				else lerpf(16.0, 38.0, clampf(_pilot_speed_mps / UAV01_VR_MPS, 0.0, 1.0))
			)
			_uav01_prop_pivot.rotation.z = wrapf(_uav01_prop_pivot.rotation.z + dt * prop_rate, 0.0, TAU)

		# Stronger emissive wingtip nav lights (red port, green starboard) + white tail/dorsal double-strobe (0 dynamic lights!)
		if _uav01_nav_mesh != null:
			_uav01_nav_mesh.visible = true
		if _m_uav_nav_shader != null:
			var cycle := fmod(_anim_t, 1.25)
			var strobe_on := (cycle < 0.09) or (cycle >= 0.17 and cycle < 0.26)
			var nav_energy := lerpf(3.8, 6.2, cur_night)
			_m_uav_nav_shader.set_shader_parameter("u_energy", nav_energy)
			_m_uav_nav_shader.set_shader_parameter("u_strobe", 2.8 if strobe_on else 0.08)

		# Wingtip white contrail / vortex ribbon trails ONLY when truly airborne above 8m AGL!
		_update_wingtip_trails(dt, airborne and _pilot_pos.y > GROUND_Y + 8.0 and _pilot_speed_mps > 16.0, cur_night)

		# Update live pilot cameras (TPP chase + belly EO/IR gimbal)
		_update_uav_pilot_cameras(dt, force_snap)

		# Wall-screen Live EO/IR camera transform (mirrors pilot EO/IR gimbal while piloting, island overview airborne, apron overview while taxiing)
		if _pilot_session_active and _uav_eoir_cam != null:
			_uav01_live_cam_xform = _uav_eoir_cam.global_transform if _uav_eoir_cam.is_inside_tree() else _uav_eoir_cam.transform
		elif airborne:
			var world_uav_xf := _uav01_root.global_transform if _uav01_root.is_inside_tree() else _uav01_root.transform
			var turret_world := world_uav_xf * Vector3(0.0, 0.52, 1.78)
			var cam_world_pos := turret_world + Vector3(0.0, -0.46, 0.0)
			_uav01_live_cam_xform = Transform3D(Basis.IDENTITY, cam_world_pos).looking_at(UAV01_LOOK_TARGET, Vector3.UP)
		else:
			_uav01_live_cam_xform = Transform3D(Basis.IDENTITY, UAV_APRON_CAM_POS).looking_at(UAV_APRON_CAM_TARGET, Vector3.UP)
		if _uav01_camera != null and _uav01_camera.is_inside_tree():
			_uav01_camera.global_transform = _uav01_live_cam_xform

		# Soft 3D pusher-propeller buzz (skipped headless; stopped indoors or > 450m!)
		if _uav01_audio != null and not _is_headless:
			var listener_indoors := (InteriorManager != null and InteriorManager.is_in_interior() and not InteriorManager.is_external_uav_pilot_view_active())
			var uav_cam := get_viewport().get_camera_3d() if get_viewport() != null else null
			var uav_dist_sq := uav_cam.global_position.distance_squared_to(_uav01_root.global_position) if (uav_cam != null and is_instance_valid(uav_cam)) else 9999999.0
			if listener_indoors or uav_dist_sq > 450.0 * 450.0:
				if _uav01_audio.playing:
					_uav01_audio.stop()
			else:
				_uav01_audio.pitch_scale = lerpf(0.76, 1.24, clampf(_pilot_speed_mps / UAV01_MAX_SPEED_MPS, 0.0, 1.0))
				if not _uav01_audio.playing:
					_uav01_audio.play()
	else:
		# Standby: parked neatly inside the UAV Maintenance Hangar portal facing North (yaw = PI)
		_pilot_pos = UAV01_HANGAR_POS
		_pilot_yaw = UAV01_HANGAR_YAW
		_pilot_pitch_rad = 0.0
		_pilot_bank_rad = 0.0
		_pilot_speed_mps = 0.0
		_uav01_root.transform = Transform3D(Basis(Vector3.UP, UAV01_HANGAR_YAW), UAV01_HANGAR_POS)
		_uav01_speed_kmh = 0.0
		_uav01_heading_deg = 0.0
		_uav01_battery_pct = minf(100.0, _uav01_battery_pct + dt * 1.5)

		if _uav01_nav_mesh != null:
			_uav01_nav_mesh.visible = false
		_update_wingtip_trails(dt, false, cur_night)

		# Elevated exterior security overview watching UAV apron & 3 parked UAVs
		_uav01_live_cam_xform = Transform3D(Basis.IDENTITY, UAV_APRON_CAM_POS).looking_at(UAV_APRON_CAM_TARGET, Vector3.UP)
		if _uav01_camera != null and _uav01_camera.is_inside_tree():
			_uav01_camera.global_transform = _uav01_live_cam_xform

		if _uav01_audio != null and _uav01_audio.playing:
			_uav01_audio.stop()

	_sync_uav01_collider()


# ==============================================================================
# MATERIALS & PROCEDURAL TEXTURES (ZERO EXTERNAL BLOAT, METAL-SAFE)
# ==============================================================================

func _init_custom_materials() -> void:
	# 1. Military-green painted steel for fence posts, rails, bars & barbed-wire outriggers
	_m_fence_steel = StandardMaterial3D.new()
	_m_fence_steel.albedo_color = Color(0.24, 0.34, 0.25)
	_m_fence_steel.metallic = 0.22
	_m_fence_steel.roughness = 0.70
	_m_fence_steel.metallic_specular = 0.28

	# 2. Procedural 64x64 tileable B40 diamond steel wire mesh (ALPHA_SCISSOR, ~52.34% wire coverage > 0.44 threshold, mipmapped -> zero distant moire shimmer!)
	var mesh_img := Image.create(64, 64, false, Image.FORMAT_RGBA8)
	for y in range(64):
		for x in range(64):
			var d1: int = (x + y) % 16
			var d2: int = (x - y + 64) % 16
			var e1: int = mini(d1, 16 - d1)
			var e2: int = mini(d2, 16 - d2)
			var dmin: int = mini(e1, e2)
			if dmin <= 2:
				var hi := 1.18 if dmin == 0 else (0.96 if dmin == 1 else 0.78)
				mesh_img.set_pixel(x, y, Color(0.22 * hi, 0.34 * hi, 0.24 * hi, 1.0))
			else:
				mesh_img.set_pixel(x, y, Color(0.18, 0.28, 0.20, 0.0))
	mesh_img.generate_mipmaps()
	var mesh_tex := ImageTexture.create_from_image(mesh_img)

	_m_fence_mesh = StandardMaterial3D.new()
	_m_fence_mesh.albedo_texture = mesh_tex
	_m_fence_mesh.albedo_color = Color.WHITE
	_m_fence_mesh.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA_SCISSOR
	_m_fence_mesh.alpha_scissor_threshold = 0.44
	_m_fence_mesh.cull_mode = BaseMaterial3D.CULL_DISABLED
	_m_fence_mesh.metallic = 0.20
	_m_fence_mesh.roughness = 0.68
	_m_fence_mesh.metallic_specular = 0.26
	_m_fence_mesh.texture_filter = BaseMaterial3D.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS

	# 3. Procedural 64x64 crisp red-white diagonal reflective warning stripes for 1.8m runway-end safety fence
	var warn_img := Image.create(64, 64, false, Image.FORMAT_RGB8)
	for y in range(64):
		for x in range(64):
			var band: int = ((x + y) / 16) % 2
			if band == 0:
				warn_img.set_pixel(x, y, Color(0.84, 0.14, 0.12))
			else:
				warn_img.set_pixel(x, y, Color(0.94, 0.95, 0.96))
	warn_img.generate_mipmaps()
	var warn_tex := ImageTexture.create_from_image(warn_img)

	_m_runway_warn = StandardMaterial3D.new()
	_m_runway_warn.albedo_texture = warn_tex
	_m_runway_warn.albedo_color = Color(0.88, 0.88, 0.87)
	_m_runway_warn.roughness = 0.78
	_m_runway_warn.metallic = 0.02
	_m_runway_warn.metallic_specular = 0.20
	_m_runway_warn.cull_mode = BaseMaterial3D.CULL_DISABLED
	_m_runway_warn.texture_filter = BaseMaterial3D.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS_ANISOTROPIC

	# 4. Shared vertex-color PBR material for architectural trim, hangar interior props, apron markings & barriers
	_m_vc_details = StandardMaterial3D.new()
	_m_vc_details.vertex_color_use_as_albedo = true
	_m_vc_details.albedo_color = Color.WHITE
	_m_vc_details.roughness = 0.84
	_m_vc_details.metallic = 0.02
	_m_vc_details.metallic_specular = 0.20

	# 5. Shared sleek composite-airframe vertex-color PBR material for MALE UAVs
	_m_vc_uav = StandardMaterial3D.new()
	_m_vc_uav.vertex_color_use_as_albedo = true
	_m_vc_uav.albedo_color = Color.WHITE
	_m_vc_uav.roughness = 0.34
	_m_vc_uav.metallic = 0.22

	# 6. Emissive Gate Status Signal Lamps (Green = Open, Red = Closed; 0 dynamic lights!)
	_m_gate_led = StandardMaterial3D.new()
	_m_gate_led.albedo_color = Color(0.96, 0.16, 0.12)
	_m_gate_led.emission_enabled = true
	_m_gate_led.emission = Color(1.0, 0.14, 0.10)
	_m_gate_led.emission_energy_multiplier = 2.8
	_m_gate_led.roughness = 0.22

	_m_term_gate_led = StandardMaterial3D.new()
	_m_term_gate_led.albedo_color = Color(0.96, 0.16, 0.12)
	_m_term_gate_led.emission_enabled = true
	_m_term_gate_led.emission = Color(1.0, 0.14, 0.10)
	_m_term_gate_led.emission_energy_multiplier = 2.8
	_m_term_gate_led.roughness = 0.22

	# 7. Single-DC unshaded HDR shader for UAV-01 wingtip nav lights (red port, green starboard) & pulsing white tail strobe
	var nav_sh := Shader.new()
	nav_sh.code = """shader_type spatial;
render_mode unshaded;
uniform float u_strobe = 1.0;
uniform float u_energy = 3.2;
void fragment() {
	float mask = mix(u_strobe, 1.0, COLOR.a);
	ALBEDO = COLOR.rgb * u_energy * mask;
}
"""
	_m_uav_nav_shader = ShaderMaterial.new()
	_m_uav_nav_shader.shader = nav_sh
	_m_uav_nav_shader.set_shader_parameter("u_strobe", 1.0)
	_m_uav_nav_shader.set_shader_parameter("u_energy", 3.2)


# ==============================================================================
# 1. AIRFIELD 09/27 SECURITY PERIMETER FENCE (< 5 DC via batch_static_meshes)
# ==============================================================================

func _build_security_perimeter_fence() -> void:
	_fence_root = Node3D.new()
	_fence_root.name = "PerimeterFenceRoot"
	add_child(_fence_root)

	var m_conc := WorldBuilderUtils.get_mat("concrete")

	# Verified conflict-free perimeter segments:
	# { "a": Vector2, "b": Vector2, "low_runway": bool, "outward": Vector2 }
	# Clears Jog Track (x=+-186, z=-356/-249.5), Meteo Station (-174,-257),
	# Main Gate opening x in [+18, +30] (center x=+24, pillars at 17.45 & 30.55 -> fence joins at 16.95 & 31.05),
	# 3.2m Heli Crew opening centered at (122.0, -254.0) [120.4..123.6],
	# and HelipadH concrete rim (south edge z=-254.2 -> SE Fence B shifted South to z=-253.60 for >=0.45m clearance)!
	var segments: Array[Dictionary] = [
		# North edge: z = -348.0, cleanly split outside QRA gate pillars (49.6 / 70.4) at X=49.25 & X=70.75
		{"a": Vector2(-180.5, -348.0), "b": Vector2(49.25, -348.0), "low": false, "out": Vector2(0.0, -1.0)},
		{"a": Vector2(70.75, -348.0), "b": Vector2(180.5, -348.0), "low": false, "out": Vector2(0.0, -1.0)},
		# East edge: x = +180.5 (split for CASA-212 Runway 27 approach safety z in [-341, -311]!)
		{"a": Vector2(180.5, -348.0), "b": Vector2(180.5, -341.0), "low": false, "out": Vector2(1.0, 0.0)},
		{"a": Vector2(180.5, -341.0), "b": Vector2(180.5, -311.0), "low": true,  "out": Vector2(1.0, 0.0)},
		{"a": Vector2(180.5, -311.0), "b": Vector2(180.5, -253.60), "low": false, "out": Vector2(1.0, 0.0)},
		# West edge: x = -180.5 (split for CASA-212 Runway 09 approach safety z in [-341, -311]!)
		{"a": Vector2(-180.5, -348.0), "b": Vector2(-180.5, -341.0), "low": false, "out": Vector2(-1.0, 0.0)},
		{"a": Vector2(-180.5, -341.0), "b": Vector2(-180.5, -311.0), "low": true,  "out": Vector2(-1.0, 0.0)},
		{"a": Vector2(-180.5, -311.0), "b": Vector2(-180.5, -263.5), "low": false, "out": Vector2(-1.0, 0.0)},
		# SW jog clearing Meteo Station (-174, -257):
		{"a": Vector2(-180.5, -263.5), "b": Vector2(-164.0, -263.5), "low": false, "out": Vector2(0.0, 1.0)},
		{"a": Vector2(-164.0, -263.5), "b": Vector2(-164.0, -254.0), "low": false, "out": Vector2(-1.0, 0.0)},
		# South-West segment: z = -254.0, x in [-164.0, +16.95] (seals old [-6,+6] opening behind AircraftHangar & joins West Gate pillar!)
		{"a": Vector2(-164.0, -254.0), "b": Vector2(16.95, -254.0), "low": false, "out": Vector2(0.0, 1.0)},
		# South-East segment A1: z = -254.0, x in [+31.05, +71.05] (joins West pillar of 8.0m Passenger Terminal Gate X[+72..+80]!)
		{"a": Vector2(31.05, -254.0), "b": Vector2(71.05, -254.0), "low": false, "out": Vector2(0.0, 1.0)},
		# South-East segment A2: z = -254.0, x in [+80.95, +120.4] (resumes at East pillar of Passenger Gate -> West jamb of Heli Crew opening)
		{"a": Vector2(80.95, -254.0), "b": Vector2(120.4, -254.0), "low": false, "out": Vector2(0.0, 1.0)},
		# South-East segment B: z = -253.60, x in [+123.6, +180.5] (shifted 0.40m South for >=0.45m clearance from HelipadH!)
		{"a": Vector2(123.6, -253.60), "b": Vector2(180.5, -253.60), "low": false, "out": Vector2(0.0, 1.0)},
	]

	for seg: Dictionary in segments:
		var a2: Vector2 = seg["a"]
		var b2: Vector2 = seg["b"]
		var is_low: bool = bool(seg["low"])
		var out2: Vector2 = seg["out"]
		_add_fence_segment(a2, b2, is_low, out2, m_conc)

	# Batch ALL perimeter fence meshes by material -> strictly 4 DC (< 5 DC)!
	var f_stats: Dictionary = WorldBuilderUtils.batch_static_meshes(_fence_root, 0.0, true)
	_fence_dc_count = int(f_stats.get("after", 0))
	for fc: Node in _fence_root.get_children():
		if fc is MeshInstance3D:
			var fmi := fc as MeshInstance3D
			var fmat: Material = fmi.material_override
			if fmat == null and fmi.mesh != null and fmi.mesh.get_surface_count() > 0:
				fmat = fmi.mesh.surface_get_material(0)
			if fmat == _m_fence_mesh:
				fmi.visibility_range_end = 260.0
				fmi.visibility_range_fade_mode = GeometryInstance3D.VISIBILITY_RANGE_FADE_DISABLED


func _add_fence_segment(
	a2: Vector2,
	b2: Vector2,
	is_low_runway: bool,
	out2: Vector2,
	m_conc: Material
) -> void:
	var diff := b2 - a2
	var seg_len := diff.length()
	if seg_len < 0.2:
		return
	var dir2 := diff / seg_len
	var mid2 := (a2 + b2) * 0.5
	var yaw := atan2(dir2.x, dir2.y) # Local +Z runs along segment a2 -> b2

	var total_h: float = 1.80 if is_low_runway else 2.80
	var curb_top: float = GROUND_Y + (0.40 if is_low_runway else 0.50)
	var curb_h: float = curb_top - CURB_BOTTOM_Y

	# 1. Combined StaticBody3D collider (Layer 1)
	var col_center := Vector3(mid2.x, GROUND_Y + total_h * 0.5, mid2.y)
	var col_size := Vector3(0.38, total_h, seg_len + 0.12)
	_add_combined_box_collider(col_center, col_size, yaw)

	# 2. Solid concrete base curb (with ground skirt down to CURB_BOTTOM_Y -> 0 gaps!)
	var seg_holder := Node3D.new()
	seg_holder.position = Vector3(mid2.x, 0.0, mid2.y)
	seg_holder.rotation.y = yaw
	_fence_root.add_child(seg_holder)

	WorldBuilderUtils.add_box(
		seg_holder,
		Vector3(0.0, CURB_BOTTOM_Y + curb_h * 0.5, 0.0),
		Vector3(0.30, curb_h, seg_len + 0.14),
		m_conc,
		false,
		false
	)

	# Determine outward local X sign for angled barbed-wire outriggers
	# Local +X in world space is (cos(yaw), 0, -sin(yaw))
	var local_x_world := Vector2(cos(yaw), -sin(yaw))
	var out_sign := 1.0 if local_x_world.dot(out2) >= 0.0 else -1.0

	if is_low_runway:
		# Lowered 1.8m CASA-212 Runway Approach Safety Fence with crisp red-white reflective warning stripes!
		var post_count := maxi(int(round(seg_len / 3.75)), 2)
		var post_h := 1.40
		var post_cy := curb_top + post_h * 0.5
		for i in range(post_count + 1):
			var pz := lerpf(-seg_len * 0.5, seg_len * 0.5, float(i) / float(post_count))
			WorldBuilderUtils.add_box(seg_holder, Vector3(0.0, post_cy, pz), Vector3(0.11, post_h, 0.11), _m_fence_steel, false, false)

		# Horizontal top & bottom steel framing rails
		WorldBuilderUtils.add_box(seg_holder, Vector3(0.0, curb_top + 0.06, 0.0), Vector3(0.07, 0.07, seg_len), _m_fence_steel, false, false)
		WorldBuilderUtils.add_box(seg_holder, Vector3(0.0, GROUND_Y + 1.76, 0.0), Vector3(0.09, 0.09, seg_len), _m_fence_steel, false, false)

		# Crisp red-white striped warning panel (meter-scaled UVs via SurfaceTool + _commit_with_cpu_arrays!)
		var panel_h := 1.24
		var panel_y0 := curb_top + 0.08
		_add_uv_fence_strip(seg_holder, seg_len, panel_y0, panel_y0 + panel_h, 0.06, _m_runway_warn, 0.65)
	else:
		# Standard 2.8m Military Perimeter Fence: posts + 3 rails + B40 steel mesh + angled barbed-wire outriggers
		var spacing := 4.0
		var post_count := maxi(int(round(seg_len / spacing)), 1)
		var mesh_top := GROUND_Y + 2.40
		var post_h := mesh_top - curb_top
		var post_cy := curb_top + post_h * 0.5

		for i in range(post_count + 1):
			var pz := lerpf(-seg_len * 0.5, seg_len * 0.5, float(i) / float(post_count))
			var is_end := (i == 0 or i == post_count)
			var pw := 0.14 if is_end else 0.10
			# Upright steel post
			WorldBuilderUtils.add_box(seg_holder, Vector3(0.0, post_cy, pz), Vector3(pw, post_h, pw), _m_fence_steel, false, false)
			# Angled 45-deg outward barbed-wire outrigger arm rising from y=2.40 to y=2.80
			var arm := WorldBuilderUtils.add_box(
				seg_holder,
				Vector3(out_sign * 0.18, mesh_top + 0.19, pz),
				Vector3(0.06, 0.54, 0.06),
				_m_fence_steel,
				false,
				false
			)
			arm.rotation.z = -out_sign * 0.72

		# Bottom, middle & top steel rails
		for ry in [curb_top + 0.06, GROUND_Y + 1.46, mesh_top - 0.04]:
			WorldBuilderUtils.add_box(seg_holder, Vector3(0.0, ry, 0.0), Vector3(0.065, 0.065, seg_len), _m_fence_steel, false, false)

		# 3 continuous taut barbed-wire strands along angled outriggers
		for bi in range(3):
			var frac := float(bi + 1) / 3.0
			var bx := out_sign * (0.04 + frac * 0.32)
			var by := mesh_top + frac * 0.38
			WorldBuilderUtils.add_box(seg_holder, Vector3(bx, by, 0.0), Vector3(0.025, 0.025, seg_len), _m_fence_steel, false, false)

		# Semi-transparent B40 diamond chain-link steel mesh panel (meter-scaled UVs!)
		_add_uv_fence_strip(seg_holder, seg_len, curb_top + 0.04, mesh_top - 0.04, 0.0, _m_fence_mesh, 1.35)


func _add_uv_fence_strip(
	parent: Node3D,
	seg_len: float,
	y0: float,
	y1: float,
	thickness_x: float,
	mat: Material,
	uv_per_meter: float
) -> void:
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var hz := seg_len * 0.5
	var u_max := seg_len * uv_per_meter
	var v_max := (y1 - y0) * uv_per_meter

	if thickness_x <= 0.001:
		# Single crisp double-sided plane (mat has CULL_DISABLED)
		var p00 := Vector3(0.0, y1, -hz)
		var p10 := Vector3(0.0, y1,  hz)
		var p11 := Vector3(0.0, y0,  hz)
		var p01 := Vector3(0.0, y0, -hz)
		_st_quad_uv(st, p00, p10, p11, p01, Vector3.RIGHT, Vector2(0.0, 0.0), Vector2(u_max, 0.0), Vector2(u_max, v_max), Vector2(0.0, v_max))
	else:
		# Solid thin slab with crisp tiled stripes on both +X and -X faces plus top cap
		var hx := thickness_x * 0.5
		_st_quad_uv(st, Vector3(hx, y1, -hz), Vector3(hx, y1, hz), Vector3(hx, y0, hz), Vector3(hx, y0, -hz), Vector3.RIGHT, Vector2(0, 0), Vector2(u_max, 0), Vector2(u_max, v_max), Vector2(0, v_max))
		_st_quad_uv(st, Vector3(-hx, y1, hz), Vector3(-hx, y1, -hz), Vector3(-hx, y0, -hz), Vector3(-hx, y0, hz), Vector3.LEFT, Vector2(0, 0), Vector2(u_max, 0), Vector2(u_max, v_max), Vector2(0, v_max))
		_st_quad_uv(st, Vector3(-hx, y1, -hz), Vector3(hx, y1, -hz), Vector3(hx, y1, hz), Vector3(-hx, y1, hz), Vector3.UP, Vector2(0, 0), Vector2(0.2, 0), Vector2(0.2, u_max), Vector2(0, u_max))

	st.generate_normals()
	var arr_mesh := WorldBuilderUtils._commit_with_cpu_arrays(st, mat)
	var mi := MeshInstance3D.new()
	mi.mesh = arr_mesh
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	parent.add_child(mi)


# ==============================================================================
# 2. AIRFIELD MAIN GATE (x in [+18,+30], z = -254) & GUARDHOUSE (32.5, 2.52, -256.2)
#    Relocated East of AircraftHangar (-14,-278) -> wide open sightline to Runway 09/27!
# ==============================================================================

func _build_main_gate_and_guardhouse(st_details: SurfaceTool) -> void:
	var gx := GATE_CENTER.x
	var m_cream := WorldBuilderUtils.get_mat("stucco_cream")
	var m_roof := WorldBuilderUtils.get_mat("roof_red")
	var c_stone := Color(0.68, 0.70, 0.72)
	var c_stone_dark := Color(0.46, 0.49, 0.52)
	var c_white := Color(0.92, 0.93, 0.94)
	var c_crimson := Color(0.74, 0.11, 0.10)
	var c_gold := Color(0.92, 0.76, 0.20)
	var c_glass := Color(0.14, 0.27, 0.40)
	var c_wood := Color(0.56, 0.38, 0.24)
	var c_steel_dark := Color(0.24, 0.28, 0.32)

	# ---- A. Monumental 6.6m Military Archway (x in [+18.0, +30.0] strictly open!) ----
	# Overhead lintel bottom at y = GROUND_Y + 5.64m sits strictly ABOVE raised 4.8m barrier tips (5.56m)!
	for sx: float in [-1.0, 1.0]:
		var px := gx + sx * 6.55
		# Main cream stucco concrete pillar shaft (x in [16.95, 17.95] & [30.05, 31.05], z in [-254.55, -253.45])
		WorldBuilderUtils.add_box(_buildings_root, Vector3(px, GROUND_Y + 3.15, -254.0), Vector3(0.96, 6.30, 1.06), m_cream, false, true)
		_add_combined_box_collider(Vector3(px, GROUND_Y + 3.20, -254.0), Vector3(1.00, 6.40, 1.10), 0.0)
		# Stone-clad base plinth, mid stone banding & stepped capital
		_st_box(st_details, Vector3(px, GROUND_Y + 0.55, -254.0), Vector3(1.18, 1.10, 1.28), c_stone)
		_st_box(st_details, Vector3(px, GROUND_Y + 1.15, -254.0), Vector3(1.24, 0.12, 1.34), c_stone_dark)
		_st_box(st_details, Vector3(px, GROUND_Y + 3.10, -254.0), Vector3(1.06, 0.14, 1.16), c_stone)
		_st_box(st_details, Vector3(px, GROUND_Y + 5.56, -254.0), Vector3(1.22, 0.24, 1.32), c_stone)
		_st_box(st_details, Vector3(px, GROUND_Y + 6.58, -254.0), Vector3(1.30, 0.24, 1.40), c_gold)

		# Gate control/barrier stanchion box tucked cleanly 1.20m North of archway lintel (x = gx +- 5.82, z = BARRIER_PIVOT_Z)
		var bx := gx + sx * 5.82
		_st_box(st_details, Vector3(bx, GROUND_Y + 0.62, BARRIER_PIVOT_Z), Vector3(0.32, 1.24, 0.44), c_steel_dark)
		_st_box(st_details, Vector3(bx, GROUND_Y + 1.26, BARRIER_PIVOT_Z), Vector3(0.36, 0.08, 0.48), c_gold)
		# Yellow-black chevron warning band on control box
		_st_box(st_details, Vector3(bx, GROUND_Y + 0.34, BARRIER_PIVOT_Z + 0.23), Vector3(0.28, 0.26, 0.03), Color(0.92, 0.74, 0.14))

	# Overhead crimson & gold monumental lintel beam (bottom clearance = 5.64m, top = 6.72m!)
	_st_box(st_details, Vector3(gx, GROUND_Y + 6.18, -254.0), Vector3(14.80, 1.08, 0.92), c_crimson)
	_st_box(st_details, Vector3(gx, GROUND_Y + 6.74, -254.0), Vector3(15.20, 0.16, 1.12), c_gold)
	_st_box(st_details, Vector3(gx, GROUND_Y + 5.64, -254.0), Vector3(15.20, 0.14, 1.06), c_gold)
	# Central golden emblem crest atop archway
	_st_box(st_details, Vector3(gx, GROUND_Y + 7.04, -254.0), Vector3(2.40, 0.48, 0.56), c_crimson)
	_st_box(st_details, Vector3(gx, GROUND_Y + 7.30, -254.0), Vector3(2.56, 0.08, 0.64), c_gold)
	_st_star5(st_details, Vector3(gx, GROUND_Y + 7.04, -253.70), 0.20, 0.08, Vector3.BACK, c_gold)

	# Crisp Gold Signboard Text facing South toward Dai lo Truong Sa (1 DC, outline_size=0!)
	var gate_label := Label3D.new()
	gate_label.name = "GateArchSignLabel"
	gate_label.text = "SÂN BAY TRƯỜNG SA · KHU VỰC QUÂN SỰ"
	gate_label.position = Vector3(gx, GROUND_Y + 6.18, -253.50)
	gate_label.font_size = 64
	gate_label.pixel_size = 0.0082
	gate_label.outline_size = 0
	gate_label.modulate = Color(1.0, 0.90, 0.34)
	gate_label.shaded = false
	gate_label.double_sided = false
	gate_label.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	gate_label.visibility_range_end = 180.0
	gate_label.visibility_range_fade_mode = GeometryInstance3D.VISIBILITY_RANGE_FADE_DISABLED
	add_child(gate_label)

	# ---- B. 4 Automated Red-White Barrier Arms (Main Gate 0..1 + Passenger Gate 2..3 in 1 MultiMesh = 1 DC!) ----
	_left_barrier_pivot = Node3D.new()
	_left_barrier_pivot.name = "LeftBarrierPivot"
	_left_barrier_pivot.position = Vector3(gx - BARRIER_HALF_SPAN, BARRIER_PIVOT_Y, BARRIER_PIVOT_Z)
	add_child(_left_barrier_pivot)

	_right_barrier_pivot = Node3D.new()
	_right_barrier_pivot.name = "RightBarrierPivot"
	_right_barrier_pivot.position = Vector3(gx + BARRIER_HALF_SPAN, BARRIER_PIVOT_Y, BARRIER_PIVOT_Z)
	add_child(_right_barrier_pivot)

	var barrier_mesh := _build_barrier_arm_mesh(BARRIER_ARM_LEN)
	var barrier_xforms: Array[Transform3D] = [
		Transform3D(Basis.IDENTITY, Vector3(gx - BARRIER_HALF_SPAN, BARRIER_PIVOT_Y, BARRIER_PIVOT_Z)),
		Transform3D(Basis(Vector3.UP, PI), Vector3(gx + BARRIER_HALF_SPAN, BARRIER_PIVOT_Y, BARRIER_PIVOT_Z)),
		Transform3D(_term_barrier_scale_basis, Vector3(TERM_GATE_CENTER.x - TERM_BARRIER_HALF_SPAN, BARRIER_PIVOT_Y, TERM_BARRIER_PIVOT_Z)),
		Transform3D(Basis(Vector3.UP, PI) * _term_barrier_scale_basis, Vector3(TERM_GATE_CENTER.x + TERM_BARRIER_HALF_SPAN, BARRIER_PIVOT_Y, TERM_BARRIER_PIVOT_Z)),
	]
	_barriers_mm = WorldBuilderUtils.create_multimesh(self, "GateBarriersMultiMesh", barrier_mesh, barrier_xforms, false, 0.0, PackedColorArray(), false)
	_barriers_mm.custom_aabb = AABB(Vector3(16.0, 2.0, -257.0), Vector3(68.0, 8.0, 4.0))

	# Emissive Gate Status Signal Dome on East control box (1 DC, 0 dynamic lights!)
	var led_sm := SphereMesh.new()
	led_sm.radius = 0.13
	led_sm.height = 0.26
	led_sm.radial_segments = 10
	led_sm.rings = 5
	led_sm.material = _m_gate_led
	var led_mi := MeshInstance3D.new()
	led_mi.name = "GateSignalLED"
	led_mi.mesh = led_sm
	led_mi.position = Vector3(gx + 5.82, GROUND_Y + 1.42, BARRIER_PIVOT_Z + 0.12)
	led_mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(led_mi)

	# ---- C. Guardhouse ("Choi gac Ve Binh") at (32.5, 2.52, -256.2) ----
	# Footprint x in [31.0, 34.0], z in [-257.6, -254.8] -> clears Guard NPC (31.2, -252.6), East Pillar & Fuel Truck (z=-261)!
	var gh := Vector3(32.5, GROUND_Y, -256.2)
	WorldBuilderUtils.add_box(_buildings_root, gh + Vector3(0.0, 1.40, 0.0), Vector3(3.0, 2.80, 2.8), m_cream, false, true)
	_add_combined_box_collider(gh + Vector3(0.0, 1.40, 0.0), Vector3(3.0, 2.80, 2.8), 0.0)
	_add_hip_roof_clean(_buildings_root, gh + Vector3(0.0, 2.80, 0.0), 3.0, 2.8, 0.92, 0.52, m_roof, st_details)

	# Guardhouse plinth, corner trim & panoramic glazed observation windows (South, West, North)
	_st_box(st_details, gh + Vector3(0.0, 0.18, 0.0), Vector3(3.16, 0.36, 2.96), c_stone)
	# South observation window
	_add_vc_window(st_details, gh + Vector3(0.0, 1.72, 1.41), 0.0, 2.10, 1.18, c_white, c_glass)
	# West gate-facing observation window
	_add_vc_window(st_details, gh + Vector3(-1.51, 1.72, 0.0), -PI * 0.5, 1.95, 1.18, c_white, c_glass)
	# North apron-facing observation window
	_add_vc_window(st_details, gh + Vector3(0.0, 1.72, -1.41), PI, 1.90, 1.18, c_white, c_glass)
	# East entry door
	_st_box(st_details, gh + Vector3(1.52, 1.10, 0.0), Vector3(0.08, 2.15, 0.96), c_wood)
	_st_box(st_details, gh + Vector3(1.55, 1.10, 0.34), Vector3(0.04, 0.22, 0.04), c_gold)

	# Framed Military Security Regulation Board on Guardhouse South-lower facade
	var brd := gh + Vector3(0.0, 0.80, 1.44)
	_st_box(st_details, brd, Vector3(1.52, 0.72, 0.05), c_gold)
	_st_box(st_details, brd + Vector3(0.0, 0.0, 0.025), Vector3(1.40, 0.60, 0.02), c_white)
	_st_box(st_details, brd + Vector3(0.0, 0.21, 0.038), Vector3(1.36, 0.14, 0.015), c_crimson)
	for li in range(4):
		var ly := 0.06 - float(li) * 0.11
		var lw := 1.12 if li % 2 == 0 else 0.96
		_st_box(st_details, brd + Vector3(-0.04, ly, 0.038), Vector3(lw, 0.035, 0.015), c_steel_dark)


# ==============================================================================
# 2B. CIVIL-MILITARY PASSENGER TERMINAL GATE (x in [+72.0, +80.0], z = -254.0)
#     Pillars at X=71.5 & X=80.5 batched into _buildings_root (+0 DC), gantry
#     signboard "CỔNG NHÀ GA HÀNG KHÔNG", and dual auto barrier arms in _barriers_mm!
# ==============================================================================

func _build_terminal_passenger_gate(st_details: SurfaceTool) -> void:
	var tx := TERM_GATE_CENTER.x
	var m_cream := WorldBuilderUtils.get_mat("stucco_cream")
	var c_stone := Color(0.68, 0.70, 0.72)
	var c_stone_dark := Color(0.46, 0.49, 0.52)
	var c_navy := Color(0.11, 0.24, 0.42)
	var c_crimson := Color(0.74, 0.11, 0.10)
	var c_gold := Color(0.92, 0.76, 0.20)
	var c_steel_dark := Color(0.24, 0.28, 0.32)

	# 2 Sleek Gate Pillars flanking X=71.5 & X=80.5 (strictly outside X[+72.0 .. +80.0]!)
	for sx: float in [-1.0, 1.0]:
		var px := tx + sx * 4.50 # 71.50 & 80.50
		# Concrete stucco shaft batched into _buildings_root (+0 DC)
		WorldBuilderUtils.add_box(_buildings_root, Vector3(px, GROUND_Y + 2.75, -254.0), Vector3(0.86, 5.50, 0.96), m_cream, false, true)
		# Collider width 0.92m -> X[71.04..71.96] & X[80.04..80.96] -> 8.08m clear passable opening!
		_add_combined_box_collider(Vector3(px, GROUND_Y + 2.75, -254.0), Vector3(0.92, 5.50, 1.00), 0.0)
		# Architectural stone plinth, aviation navy vertical accent band & stepped capital (folded into st_details -> +0 DC)
		_st_box(st_details, Vector3(px, GROUND_Y + 0.48, -254.0), Vector3(0.98, 0.96, 1.14), c_stone)
		_st_box(st_details, Vector3(px, GROUND_Y + 1.00, -254.0), Vector3(1.02, 0.10, 1.18), c_stone_dark)
		_st_box(st_details, Vector3(px, GROUND_Y + 2.90, -253.50), Vector3(0.22, 3.30, 0.04), c_navy)
		_st_box(st_details, Vector3(px, GROUND_Y + 4.82, -254.0), Vector3(1.00, 0.20, 1.16), c_stone)
		_st_box(st_details, Vector3(px, GROUND_Y + 5.62, -254.0), Vector3(1.08, 0.20, 1.24), c_gold)

		# Barrier stanchion box tucked 1.15m North of gantry at X=71.72 & X=80.28 (outside X[72..80]!)
		var bx := tx + sx * 4.28
		_st_box(st_details, Vector3(bx, GROUND_Y + 0.60, TERM_BARRIER_PIVOT_Z), Vector3(0.30, 1.20, 0.40), c_steel_dark)
		_st_box(st_details, Vector3(bx, GROUND_Y + 1.22, TERM_BARRIER_PIVOT_Z), Vector3(0.34, 0.08, 0.44), c_gold)
		_st_box(st_details, Vector3(bx, GROUND_Y + 0.34, TERM_BARRIER_PIVOT_Z + 0.21), Vector3(0.26, 0.24, 0.03), Color(0.92, 0.74, 0.14))

	# Overhead Aviation Navy & Gold Gantry Lintel (bottom clearance = 4.88m, top = 5.74m)
	_st_box(st_details, Vector3(tx, GROUND_Y + 5.31, -254.0), Vector3(10.40, 0.86, 0.78), c_navy)
	_st_box(st_details, Vector3(tx, GROUND_Y + 5.76, -254.0), Vector3(10.64, 0.12, 0.92), c_gold)
	_st_box(st_details, Vector3(tx, GROUND_Y + 4.86, -254.0), Vector3(10.64, 0.12, 0.90), c_gold)
	_st_box(st_details, Vector3(tx, GROUND_Y + 4.96, -253.60), Vector3(9.80, 0.08, 0.04), c_crimson)
	# Central crest emblem atop gantry
	_st_box(st_details, Vector3(tx, GROUND_Y + 6.00, -254.0), Vector3(1.80, 0.38, 0.46), c_crimson)
	_st_box(st_details, Vector3(tx, GROUND_Y + 6.21, -254.0), Vector3(1.94, 0.07, 0.54), c_gold)
	_st_star5(st_details, Vector3(tx, GROUND_Y + 6.00, -253.75), 0.15, 0.06, Vector3.BACK, c_gold)

	# Crisp Overhead Signboard Text facing South toward Terminal Forecourt (1 DC, cast_shadow OFF, vis 220m, 0 dynamic lights!)
	var term_label := Label3D.new()
	term_label.name = "TerminalGateSignLabel"
	term_label.text = "CỔNG NHÀ GA HÀNG KHÔNG"
	term_label.position = Vector3(tx, GROUND_Y + 5.33, -253.58)
	term_label.font_size = 56
	term_label.pixel_size = 0.0076
	term_label.outline_size = 0
	term_label.modulate = Color(1.0, 0.92, 0.38)
	term_label.shaded = false
	term_label.double_sided = false
	term_label.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	term_label.visibility_range_end = 220.0
	term_label.visibility_range_end_margin = 20.0
	term_label.visibility_range_fade_mode = GeometryInstance3D.VISIBILITY_RANGE_FADE_DISABLED
	add_child(term_label)

	# Emissive Gate Status Signal Dome on East control box (0 dynamic lights!)
	var led_sm := SphereMesh.new()
	led_sm.radius = 0.11
	led_sm.height = 0.22
	led_sm.radial_segments = 10
	led_sm.rings = 5
	led_sm.material = _m_term_gate_led
	var led_mi := MeshInstance3D.new()
	led_mi.name = "TerminalGateSignalLED"
	led_mi.mesh = led_sm
	led_mi.position = Vector3(tx + 4.28, GROUND_Y + 1.38, TERM_BARRIER_PIVOT_Z + 0.10)
	led_mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	led_mi.visibility_range_end = 180.0
	led_mi.visibility_range_end_margin = 18.0
	led_mi.visibility_range_fade_mode = GeometryInstance3D.VISIBILITY_RANGE_FADE_DISABLED
	add_child(led_mi)


# ==============================================================================
# 3A. UAV OPERATIONS & FLIGHT COMMAND EXTERIOR (uav_ops, interior #21)
#     Center (-84.0, 2.52, -270.0), size 16m x 11m x 5.0m
# ==============================================================================

func _build_uav_ops_exterior(st_details: SurfaceTool) -> void:
	var c := Vector3(-84.0, GROUND_Y, -270.0)
	var m_cream := WorldBuilderUtils.get_mat("stucco_cream")
	var m_steel := WorldBuilderUtils.get_mat("navy_steel")
	var c_white := Color(0.92, 0.93, 0.94)
	var c_plinth := Color(0.62, 0.65, 0.68)
	var c_navy := Color(0.16, 0.28, 0.42)
	var c_glass := Color(0.12, 0.26, 0.40)
	var c_crimson := Color(0.74, 0.11, 0.10)
	var c_gold := Color(0.92, 0.76, 0.20)
	var c_ac := Color(0.84, 0.86, 0.86)

	# Main 16m x 5.0m x 11m Operations Block
	WorldBuilderUtils.add_box(_buildings_root, c + Vector3(0.0, 2.50, 0.0), Vector3(16.0, 5.0, 11.0), m_cream, false, true)
	_add_combined_box_collider(c + Vector3(0.0, 2.50, 0.0), Vector3(16.0, 5.0, 11.0), 0.0)
	occluder_boxes.append(AABB(c + Vector3(-7.6, 0.0, -5.1), Vector3(15.2, 4.8, 10.2)))

	# Flat roof steel parapet coping + mechanical deck
	WorldBuilderUtils.add_box(_buildings_root, c + Vector3(0.0, 5.18, 0.0), Vector3(16.4, 0.36, 11.4), m_steel, false, true)
	# Plinth, corner pilasters, tactical navy belt stripe & roof edge molding
	_st_box(st_details, c + Vector3(0.0, 0.26, 0.0), Vector3(16.22, 0.52, 11.22), c_plinth)
	_st_box(st_details, c + Vector3(0.0, 3.68, 0.0), Vector3(16.16, 0.22, 11.16), c_navy)
	for sx: float in [-8.0, 8.0]:
		for sz: float in [-5.5, 5.5]:
			_st_box(st_details, c + Vector3(sx, 2.50, sz), Vector3(0.36, 5.0, 0.36), c_white)

	# South Entrance Doorway Framing at (-84.0, 2.52, -264.5) -> keeps (-84.0, 2.65, -261.8) 100% clear!
	var d_pos := c + Vector3(0.0, 0.0, 5.50)
	_add_vc_doorway(st_details, d_pos, 2.40, 2.65, c_white, c_navy, c_glass, c_gold, c_plinth)

	# Crisp Front Signboard Backing + Gold Label3D: "TIỂU ĐOÀN UAV TRINH SÁT BIỂN ĐẢO"
	_st_box(st_details, c + Vector3(0.0, 4.30, 5.56), Vector3(10.40, 1.06, 0.12), c_gold)
	_st_box(st_details, c + Vector3(0.0, 4.30, 5.61), Vector3(10.16, 0.90, 0.06), c_crimson)

	var ops_label := Label3D.new()
	ops_label.name = "UAVOpsSignLabel"
	ops_label.text = "TIỂU ĐOÀN UAV TRINH SÁT BIỂN ĐẢO"
	ops_label.position = c + Vector3(0.0, 4.30, 5.66)
	ops_label.font_size = 56
	ops_label.pixel_size = 0.0074
	ops_label.outline_size = 0
	ops_label.modulate = Color(1.0, 0.90, 0.34)
	ops_label.shaded = false
	ops_label.double_sided = false
	ops_label.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	ops_label.visibility_range_end = 180.0
	ops_label.visibility_range_fade_mode = GeometryInstance3D.VISIBILITY_RANGE_FADE_DISABLED
	add_child(ops_label)

	# Command Windows on all 4 facades
	for wx: float in [-5.4, -2.9, 2.9, 5.4]:
		_add_vc_window(st_details, c + Vector3(wx, 2.15, 5.52), 0.0, 1.75, 1.40, c_white, c_glass)
	for wx: float in [-5.4, -1.8, 1.8, 5.4]:
		_add_vc_window(st_details, c + Vector3(wx, 2.25, -5.52), PI, 1.85, 1.40, c_white, c_glass)
	for wz: float in [-2.6, 2.6]:
		_add_vc_window(st_details, c + Vector3(-8.02, 2.25, wz), -PI * 0.5, 1.85, 1.40, c_white, c_glass)
		_add_vc_window(st_details, c + Vector3( 8.02, 2.25, wz),  PI * 0.5, 1.85, 1.40, c_white, c_glass)

	# Rooftop AC chiller units
	for ax: float in [-1.4, 0.4]:
		_st_box(st_details, c + Vector3(ax, 5.75, 2.4), Vector3(1.25, 0.80, 0.85), c_ac)
		_st_box(st_details, c + Vector3(ax, 5.78, 2.84), Vector3(0.65, 0.55, 0.05), Color(0.18, 0.20, 0.22))

	# ---- Rooftop Parabolic Satellite Dish Antenna (-88.5, 7.88, -271.5) ----
	var dish_base := c + Vector3(-4.5, 5.36, -1.5)
	WorldBuilderUtils.add_cylinder(_buildings_root, dish_base + Vector3(0.0, 0.75, 0.0), 0.24, 0.34, 1.50, m_steel, false, true, 10)
	_st_box(st_details, dish_base + Vector3(0.0, 0.14, 0.0), Vector3(1.40, 0.28, 1.40), c_plinth)
	# Tilted white parabolic dish bowl + feedhorn tripod aimed skyward toward South-East satcom arc
	var dish_center := dish_base + Vector3(0.0, 2.15, 0.0)
	var dish_rot := Basis.from_euler(Vector3(-0.62, 0.45, 0.0))
	_st_parabolic_dish(st_details, dish_center, dish_rot, 1.45, 0.48, 12, c_white, c_navy)

	# ---- Rooftop UAV Datalink Tower Base + Slowly Rotating Mast (-79.5, 7.88, -271.0) ----
	var mast_base := c + Vector3(4.5, 5.36, -1.0)
	WorldBuilderUtils.add_cylinder(_buildings_root, mast_base + Vector3(0.0, 1.35, 0.0), 0.16, 0.28, 2.70, m_steel, false, true, 10)
	_st_box(st_details, mast_base + Vector3(0.0, 0.16, 0.0), Vector3(1.20, 0.32, 1.20), c_plinth)
	_st_box(st_details, mast_base + Vector3(0.0, 2.68, 0.0), Vector3(0.62, 0.24, 0.62), c_navy)

	# Slowly rotating UAV datalink antenna array (1 DC)
	_datalink_mast_pivot = Node3D.new()
	_datalink_mast_pivot.name = "UAVDatalinkMastPivot"
	_datalink_mast_pivot.position = mast_base + Vector3(0.0, 2.95, 0.0)
	add_child(_datalink_mast_pivot)

	var st_mast := SurfaceTool.new()
	st_mast.begin(Mesh.PRIMITIVE_TRIANGLES)
	_st_box(st_mast, Vector3(0.0, 0.15, 0.0), Vector3(0.32, 0.42, 0.32), c_navy)
	_st_box(st_mast, Vector3(0.0, 0.36, 0.0), Vector3(2.85, 0.34, 0.24), c_white)
	_st_box(st_mast, Vector3(0.0, 0.36, 0.14), Vector3(2.55, 0.20, 0.06), c_gold)
	_st_box(st_mast, Vector3(-1.35, 0.36, 0.0), Vector3(0.18, 0.46, 0.32), c_crimson)
	_st_box(st_mast, Vector3( 1.35, 0.36, 0.0), Vector3(0.18, 0.46, 0.32), c_crimson)
	_st_cylinder(st_mast, Vector3(0.0, 0.85, 0.0), 0.10, 0.14, 0.72, c_white, 8)
	_st_sphere(st_mast, Vector3(0.0, 1.26, 0.0), 0.14, c_crimson, 8, 5)
	st_mast.generate_normals()
	var mast_mesh: ArrayMesh = st_mast.commit()
	mast_mesh.surface_set_material(0, _m_vc_details)
	var mast_mi := MeshInstance3D.new()
	mast_mi.name = "DatalinkMastMesh"
	mast_mi.mesh = mast_mesh
	mast_mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	_datalink_mast_pivot.add_child(mast_mi)


# ==============================================================================
# 3B. UAV MAINTENANCE HANGAR — Center (-116.0, 2.52, -272.0), 22m x 14m x 6.2m
#     Vaulted naval steel-grey-blue roof, wide-open North portal (z = -279.0),
#     walkable interior for UAV-01 parking at (-116.0, 2.52, -274.5) + props!
# ==============================================================================

func _build_uav_maintenance_hangar(st_details: SurfaceTool) -> void:
	var c := Vector3(-116.0, GROUND_Y, -272.0)
	var m_steel := WorldBuilderUtils.get_mat("navy_steel")
	var c_yellow := Color(0.92, 0.74, 0.14)
	var c_black := Color(0.14, 0.15, 0.17)
	var c_red := Color(0.76, 0.16, 0.14)
	var c_blue := Color(0.18, 0.42, 0.68)
	var c_uav_white := Color(0.86, 0.89, 0.92)
	var c_steel_mid := Color(0.46, 0.52, 0.58)
	var c_plinth := Color(0.62, 0.65, 0.68)

	# 3 Exterior Structural Walls ONLY (North portal z = -279.0 completely open!)
	# West wall (x = -126.6), East wall (x = -105.4), South back wall (z = -265.4)
	WorldBuilderUtils.add_box(_buildings_root, c + Vector3(-10.6, 2.20, 0.0), Vector3(0.80, 4.40, 14.0), m_steel, false, true)
	WorldBuilderUtils.add_box(_buildings_root, c + Vector3( 10.6, 2.20, 0.0), Vector3(0.80, 4.40, 14.0), m_steel, false, true)
	WorldBuilderUtils.add_box(_buildings_root, c + Vector3(0.0, 2.20, 6.60), Vector3(22.0, 4.40, 0.80), m_steel, false, true)

	# Walkable Hangar Wall Colliders (NO collider inside the cavity!)
	_add_combined_box_collider(c + Vector3(-10.6, 2.40, 0.0), Vector3(0.85, 4.80, 14.0), 0.0)
	_add_combined_box_collider(c + Vector3( 10.6, 2.40, 0.0), Vector3(0.85, 4.80, 14.0), 0.0)
	_add_combined_box_collider(c + Vector3(0.0, 2.40, 6.60), Vector3(22.0, 4.80, 0.85), 0.0)

	# Curved Barrel-Vaulted Naval Steel Roof (eaves y=4.30 -> crown y=6.20, 12 smooth arch segments!)
	var st_vault := SurfaceTool.new()
	st_vault.begin(Mesh.PRIMITIVE_TRIANGLES)
	var arch_segs := 12
	var half_span := 11.40
	var half_depth := 7.35
	var eave_y := 4.30
	var rise_h := 1.90
	var thick := 0.24

	for i in range(arch_segs):
		var u0 := float(i) / float(arch_segs)
		var u1 := float(i + 1) / float(arch_segs)
		var a0 := lerpf(-PI * 0.5, PI * 0.5, u0)
		var a1 := lerpf(-PI * 0.5, PI * 0.5, u1)
		var x0 := sin(a0) * half_span
		var y0 := eave_y + cos(a0) * rise_h
		var x1 := sin(a1) * half_span
		var y1 := eave_y + cos(a1) * rise_h

		# Top outer skin
		var o0n := c + Vector3(x0, y0, -half_depth)
		var o1n := c + Vector3(x1, y1, -half_depth)
		var o1s := c + Vector3(x1, y1,  half_depth)
		var o0s := c + Vector3(x0, y0,  half_depth)
		var n_out := Vector3((x0 + x1) * 0.12, 1.0, 0.0).normalized()
		_st_quad_uv(st_vault, o0n, o1n, o1s, o0s, n_out, Vector2(u0 * 6.0, 0.0), Vector2(u1 * 6.0, 0.0), Vector2(u1 * 6.0, 4.0), Vector2(u0 * 6.0, 4.0))

		# Underside inner vault skin (visible from inside hangar!)
		var i0n := o0n - Vector3(0.0, thick, 0.0)
		var i1n := o1n - Vector3(0.0, thick, 0.0)
		var i1s := o1s - Vector3(0.0, thick, 0.0)
		var i0s := o0s - Vector3(0.0, thick, 0.0)
		_st_quad_uv(st_vault, i0s, i1s, i1n, i0n, -n_out, Vector2(u0 * 6.0, 0.0), Vector2(u1 * 6.0, 0.0), Vector2(u1 * 6.0, 4.0), Vector2(u0 * 6.0, 4.0))

		# North & South arch fascia thickness rims
		_st_quad_uv(st_vault, o0n, o1n, i1n, i0n, Vector3.FORWARD, Vector2.ZERO, Vector2(1, 0), Vector2(1, 0.2), Vector2(0, 0.2))
		_st_quad_uv(st_vault, o1s, o0s, i0s, i1s, Vector3.BACK, Vector2.ZERO, Vector2(1, 0), Vector2(1, 0.2), Vector2(0, 0.2))

		# South arched gable closure wall under the barrel vault
		var sb0 := c + Vector3(x0, eave_y - 0.05, 6.60)
		var sb1 := c + Vector3(x1, eave_y - 0.05, 6.60)
		var st0 := c + Vector3(x0, y0 - 0.12, 6.60)
		var st1 := c + Vector3(x1, y1 - 0.12, 6.60)
		_st_quad_uv(st_vault, st0, st1, sb1, sb0, Vector3.BACK, Vector2(u0 * 4.0, 0), Vector2(u1 * 4.0, 0), Vector2(u1 * 4.0, 1), Vector2(u0 * 4.0, 1))
		_st_quad_uv(st_vault, st1, st0, sb0, sb1, Vector3.FORWARD, Vector2(u0 * 4.0, 0), Vector2(u1 * 4.0, 0), Vector2(u1 * 4.0, 1), Vector2(u0 * 4.0, 1))

	st_vault.generate_normals()
	var vault_mesh := WorldBuilderUtils._commit_with_cpu_arrays(st_vault, m_steel)
	var vault_mi := MeshInstance3D.new()
	vault_mi.mesh = vault_mesh
	vault_mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_ON
	_buildings_root.add_child(vault_mi)

	# External steel structural pilasters & open sliding hangar door pockets at North portal corners
	for hz: float in [-6.8, -3.4, 0.0, 3.4, 6.8]:
		_st_box(st_details, c + Vector3(-11.08, 2.20, hz), Vector3(0.24, 4.40, 0.34), c_steel_mid)
		_st_box(st_details, c + Vector3( 11.08, 2.20, hz), Vector3(0.24, 4.40, 0.34), c_steel_mid)
	# Folded sliding doors tucked cleanly at North portal extremes (x = +-9.4 -> 17.6m wide open clear portal!)
	_st_box(st_details, c + Vector3(-9.50, 2.15, -7.02), Vector3(1.45, 4.30, 0.22), c_steel_mid)
	_st_box(st_details, c + Vector3( 9.50, 2.15, -7.02), Vector3(1.45, 4.30, 0.22), c_steel_mid)

	# Yellow-black hazard warning header bar across North Hangar portal
	for si in range(18):
		var hx := lerpf(-8.5, 8.5, (float(si) + 0.5) / 18.0)
		var hc := c_yellow if (si % 2 == 0) else c_black
		_st_box(st_details, c + Vector3(hx, 4.26, -7.12), Vector3(0.96, 0.26, 0.14), hc)

	# ---- Hangar Interior Floor Markings (Yellow-Black Hazard Bay, Y = GROUND_Y + 0.018 -> 0 Z-fighting!) ----
	var fy := GROUND_Y + 0.018
	for si in range(12):
		var hz := lerpf(-6.6, 3.4, (float(si) + 0.5) / 12.0)
		var hc := c_yellow if (si % 2 == 0) else c_black
		_st_box(st_details, Vector3(c.x - 5.4, fy, c.z + hz), Vector3(0.22, 0.014, 0.80), hc)
		_st_box(st_details, Vector3(c.x + 5.4, fy, c.z + hz), Vector3(0.22, 0.014, 0.80), hc)
	# Center roll-out guide line leading North from Hangar to Apron
	_st_box(st_details, Vector3(c.x, fy, c.z - 2.0), Vector3(0.18, 0.014, 11.2), c_yellow)

	# ---- Hangar Interior Prop 1: Spare Wing Rack along West wall (x = -124.8, z = -273.0) ----
	var wr := Vector3(-124.8, GROUND_Y, -273.0)
	for rz: float in [-1.8, 0.0, 1.8]:
		_st_box(st_details, wr + Vector3(0.0, 1.15, rz), Vector3(0.10, 2.30, 0.10), c_blue)
		_st_box(st_details, wr + Vector3(0.35, 0.08, rz), Vector3(0.85, 0.14, 0.14), c_blue)
		_st_box(st_details, wr + Vector3(0.40, 0.85, rz), Vector3(0.76, 0.08, 0.08), c_blue)
		_st_box(st_details, wr + Vector3(0.40, 1.65, rz), Vector3(0.76, 0.08, 0.08), c_blue)
	# 2 Sleek white-grey replacement UAV wings resting on the rack
	_st_box(st_details, wr + Vector3(0.42, 0.98, 0.0), Vector3(0.58, 0.08, 4.30), c_uav_white)
	_st_box(st_details, wr + Vector3(0.42, 1.78, 0.0), Vector3(0.54, 0.08, 4.30), c_uav_white)

	# ---- Hangar Interior Prop 2: Tool Cabinets & Maintenance Benches along South back wall ----
	for tx: float in [-122.4, -120.2, -110.2, -108.0]:
		var cab_col := c_red if int(absf(tx)) % 2 == 0 else c_blue
		_st_box(st_details, Vector3(tx, GROUND_Y + 0.62, -266.65), Vector3(1.55, 1.24, 0.72), cab_col)
		_st_box(st_details, Vector3(tx, GROUND_Y + 1.26, -266.65), Vector3(1.62, 0.06, 0.78), c_plinth)
		for dy: float in [0.35, 0.68, 1.00]:
			_st_box(st_details, Vector3(tx, GROUND_Y + dy, -267.02), Vector3(1.26, 0.05, 0.04), c_steel_mid)

	# ---- Hangar Interior Prop 3: Compact Yellow Electric Tow Tractor along East bay (-108.4, -273.5) ----
	var tt := Vector3(-108.4, GROUND_Y, -273.5)
	_st_box(st_details, tt + Vector3(0.0, 0.44, 0.0), Vector3(1.25, 0.48, 2.45), c_yellow)
	_st_box(st_details, tt + Vector3(0.0, 0.76, -0.58), Vector3(1.18, 0.34, 1.05), c_yellow)
	_st_box(st_details, tt + Vector3(0.0, 0.84, 0.32), Vector3(0.54, 0.44, 0.50), c_black) # Operator seat
	_st_cylinder(st_details, tt + Vector3(0.0, 0.96, -0.14), 0.04, 0.05, 0.56, c_black, 6) # Steering column
	_st_cylinder(st_details, tt + Vector3(0.0, 1.22, -0.12), 0.19, 0.19, 0.05, c_black, 8) # Steering wheel
	_st_box(st_details, tt + Vector3(0.0, 0.24, -1.65), Vector3(0.10, 0.08, 0.95), c_red)  # Front UAV towbar
	for wx: float in [-0.62, 0.62]:
		for wz: float in [-0.78, 0.78]:
			_st_cylinder_x(st_details, tt + Vector3(wx, 0.24, wz), 0.24, 0.22, c_black, 10)


# ==============================================================================
# 3C. UAV BATTALION BARRACKS EXTERIOR (uav_barracks, interior #22)
#     Center (-146.0, 2.52, -270.0), size 16m x 11m x 4.6m
#     Matching red-tile island roof, front veranda with potted plants & bench!
# ==============================================================================

func _build_uav_barracks_exterior(st_details: SurfaceTool) -> void:
	var c := Vector3(-146.0, GROUND_Y, -270.0)
	var m_cream := WorldBuilderUtils.get_mat("stucco_cream")
	var m_roof := WorldBuilderUtils.get_mat("roof_red")
	var c_white := Color(0.92, 0.93, 0.94)
	var c_plinth := Color(0.66, 0.68, 0.70)
	var c_glass := Color(0.14, 0.27, 0.40)
	var c_shutter := Color(0.22, 0.46, 0.39)
	var c_wood := Color(0.56, 0.38, 0.24)
	var c_gold := Color(0.92, 0.76, 0.20)
	var c_pot := Color(0.68, 0.34, 0.20)
	var c_leaf := Color(0.20, 0.48, 0.24)
	var c_inox := Color(0.76, 0.80, 0.84)

	# Main 16m x 4.6m x 11m Barracks Block
	WorldBuilderUtils.add_box(_buildings_root, c + Vector3(0.0, 2.30, 0.0), Vector3(16.0, 4.60, 11.0), m_cream, false, true)
	_add_combined_box_collider(c + Vector3(0.0, 2.30, 0.0), Vector3(16.0, 4.60, 11.0), 0.0)
	occluder_boxes.append(AABB(c + Vector3(-7.6, 0.0, -5.1), Vector3(15.2, 4.4, 10.2)))

	# Matching Vietnamese Red Clay Tile Hipped Island Roof
	_add_hip_roof_clean(_buildings_root, c + Vector3(0.0, 4.60, 0.0), 16.0, 11.0, 2.15, 0.95, m_roof, st_details)

	# Ground plinth & corner pilasters
	_st_box(st_details, c + Vector3(0.0, 0.24, 0.0), Vector3(16.20, 0.48, 11.20), c_plinth)
	for sx: float in [-8.0, 8.0]:
		for sz: float in [-5.5, 5.5]:
			_st_box(st_details, c + Vector3(sx, 2.30, sz), Vector3(0.32, 4.60, 0.32), c_white)

	# South Entrance Doorway Framing at (-146.0, 2.52, -264.5) -> keeps (-146.0, 2.65, -261.8) 100% clear!
	_add_vc_doorway(st_details, c + Vector3(0.0, 0.0, 5.50), 2.10, 2.50, c_white, c_wood, c_glass, c_gold, c_plinth)

	# Front Veranda (non-colliding low porch slab + slender columns + red-tile awning + bench + 4 potted plants!)
	_st_box(st_details, c + Vector3(0.0, 0.06, 6.28), Vector3(14.8, 0.12, 1.56), c_plinth)
	# Sloped red-tile veranda canopy roof (cast_shadow = true so it shares the roof_red PBR batch -> 0 extra DC!)
	var v_canopy := WorldBuilderUtils.add_box(_buildings_root, c + Vector3(0.0, 3.18, 6.38), Vector3(15.2, 0.14, 1.95), m_roof, false, true)
	v_canopy.rotation.x = 0.20
	# Veranda columns flanking doorway cleanly (center x in [-148.5, -143.5] wide open!)
	for cx: float in [-6.8, -2.6, 2.6, 6.8]:
		_st_cylinder(st_details, c + Vector3(cx, 1.52, 6.96), 0.11, 0.13, 2.95, c_white, 8)
		_st_box(st_details, c + Vector3(cx, 0.18, 6.96), Vector3(0.34, 0.24, 0.34), c_plinth)

	# Veranda Wooden Bench on West wing (c.x - 4.7 = -150.7, z = -263.75, strictly clear of door return!)
	var bn := c + Vector3(-4.7, 0.12, 6.18)
	_st_box(st_details, bn + Vector3(0.0, 0.44, 0.0), Vector3(2.15, 0.08, 0.50), c_wood)
	_st_box(st_details, bn + Vector3(0.0, 0.78, -0.22), Vector3(2.15, 0.38, 0.07), c_wood)
	for lx: float in [-0.88, 0.88]:
		_st_box(st_details, bn + Vector3(lx, 0.22, 0.0), Vector3(0.10, 0.44, 0.46), c_plinth)

	# 4 Terracotta Potted Plants flanking veranda posts
	for px: float in [-6.1, -2.1, 2.1, 6.1]:
		var pp := c + Vector3(px, 0.12, 6.72)
		_st_cylinder(st_details, pp + Vector3(0.0, 0.24, 0.0), 0.28, 0.20, 0.48, c_pot, 8)
		_st_sphere(st_details, pp + Vector3(0.0, 0.68, 0.0), 0.38, c_leaf, 8, 5)
		_st_sphere(st_details, pp + Vector3(0.14, 0.84, 0.06), 0.24, Color(0.26, 0.56, 0.28), 7, 4)

	# Shuttered Vietnamese coastal windows on all 4 facades
	for wx: float in [-5.4, 5.4]:
		_add_vc_window(st_details, c + Vector3(wx, 2.05, 5.52), 0.0, 1.70, 1.35, c_white, c_glass, true, c_shutter)
	for wx: float in [-5.4, -1.8, 1.8, 5.4]:
		_add_vc_window(st_details, c + Vector3(wx, 2.15, -5.52), PI, 1.70, 1.35, c_white, c_glass, true, c_shutter)
	for wz: float in [-2.6, 2.6]:
		_add_vc_window(st_details, c + Vector3(-8.02, 2.15, wz), -PI * 0.5, 1.65, 1.35, c_white, c_glass, true, c_shutter)
		_add_vc_window(st_details, c + Vector3( 8.02, 2.15, wz),  PI * 0.5, 1.65, 1.35, c_white, c_glass, true, c_shutter)

	# Rooftop stainless water tank behind ridge (North slope side)
	_st_cylinder_x(st_details, c + Vector3(5.2, 5.18, -3.4), 0.48, 1.65, c_inox, 10)
	_st_box(st_details, c + Vector3(5.2, 4.72, -3.4), Vector3(1.20, 0.45, 0.72), c_plinth)


# ==============================================================================
# 3D. UAV APRON MARKINGS & 3 PARKED MALE UAVs (UAV-02, UAV-03, UAV-04)
# ==============================================================================

func _build_uav_apron_markings(st_details: SurfaceTool) -> void:
	var c_yellow := Color(0.92, 0.76, 0.16)
	var c_white := Color(0.90, 0.91, 0.92)
	var my := GROUND_Y + 0.018

	# Horizontal taxiway stripe connecting all 3 UAV parking pads + Hangar lead-in
	_st_box(st_details, Vector3(-116.0, my, -304.2), Vector3(48.0, 0.014, 0.24), c_yellow)
	# Link from Apron East end (-92, -304.2) toward West Runway Taxiway (-54)
	_st_box(st_details, Vector3(-73.0, my, -304.2), Vector3(38.0, 0.014, 0.24), c_yellow)

	# 3 Marked Yellow U/H Parking Pads at (-96, -296), (-116, -296), (-136, -296)
	for pad_pos: Vector3 in PARKED_UAV_POSITIONS:
		var px := pad_pos.x
		var pz := pad_pos.z
		# Outer pad boundary frame (10.6m x 8.0m)
		_st_box(st_details, Vector3(px, my, pz - 4.0), Vector3(10.6, 0.014, 0.22), c_yellow)
		_st_box(st_details, Vector3(px, my, pz + 4.0), Vector3(10.6, 0.014, 0.22), c_yellow)
		_st_box(st_details, Vector3(px - 5.3, my, pz), Vector3(0.22, 0.014, 8.0), c_yellow)
		_st_box(st_details, Vector3(px + 5.3, my, pz), Vector3(0.22, 0.014, 8.0), c_yellow)
		# Bold yellow 'U' (UAV Stand) marking in pad center + North nose-wheel stop T-bar
		_st_box(st_details, Vector3(px - 1.35, my, pz + 0.2), Vector3(0.42, 0.016, 3.2), c_yellow)
		_st_box(st_details, Vector3(px + 1.35, my, pz + 0.2), Vector3(0.42, 0.016, 3.2), c_yellow)
		_st_box(st_details, Vector3(px, my, pz + 1.65), Vector3(3.12, 0.016, 0.42), c_yellow)
		# White nose-gear stop line & lead-out centerline to North taxi lane
		_st_box(st_details, Vector3(px, my, pz - 1.85), Vector3(1.80, 0.016, 0.20), c_white)
		_st_box(st_details, Vector3(px, my, pz - 6.10), Vector3(0.18, 0.014, 4.2), c_yellow)


func _build_parked_uavs() -> void:
	# Sleek MALE Reconnaissance UAV mesh WITH yellow wheel chocks & static 3-blade rear pusher prop
	var parked_mesh := _build_male_uav_mesh(true, true)
	_parked_uav_xforms.clear()
	var rot_north := Basis(Vector3.UP, PI) # Local +Z nose -> World -Z (North toward runway!)
	for p: Vector3 in PARKED_UAV_POSITIONS:
		_parked_uav_xforms.append(Transform3D(rot_north, p))
		# Solid compound BoxShape3D colliders on AirfieldStaticCollider (layer=1) hugging fuselage, gear, 8.8m wings & V-tail
		_add_combined_box_collider(p + Vector3(0.0, 0.76, 0.0), Vector3(0.92, 1.52, 5.52), PI)
		_add_combined_box_collider(p + Vector3(0.0, 0.44, 0.34), Vector3(1.98, 0.88, 0.68), PI)
		_add_combined_box_collider(p + Vector3(0.0, 1.08, -0.02), Vector3(8.96, 0.72, 0.96), PI)
		_add_combined_box_collider(p + Vector3(0.0, 1.18, 2.30), Vector3(2.36, 1.38, 0.76), PI)
	WorldBuilderUtils.create_multimesh(self, "ParkedUAVsMultiMesh", parked_mesh, _parked_uav_xforms, true, 0.0)


# ==============================================================================
# 3E. AUTONOMOUS PATROL UAV-01 + LIVE CAMERA + 3D PROCEDURAL PROP AUDIO
# ==============================================================================

func _build_autonomous_uav01() -> void:
	_uav01_root = Node3D.new()
	_uav01_root.name = "PatrolUAV01"
	_uav01_root.position = UAV01_HANGAR_POS
	_uav01_root.rotation.y = UAV01_HANGAR_YAW
	add_child(_uav01_root)

	# 0. Jolt 60Hz compound AnimatableBody3D collider (layer=1, active whenever AGL <= 4.0m on hangar/apron/runway!)
	var uav01_boxes: Array[Dictionary] = [
		{"pos": Vector3(0.0, 0.76, 0.0), "size": Vector3(0.92, 1.52, 5.56)},
		{"pos": Vector3(0.0, 0.44, -0.34), "size": Vector3(1.98, 0.88, 0.68)},
		{"pos": Vector3(0.0, 1.10, 0.02), "size": Vector3(10.36, 0.76, 1.00)},
		{"pos": Vector3(0.0, 1.20, -2.30), "size": Vector3(2.48, 1.44, 0.78)},
	]
	_uav01_collider_data = AircraftColliderUtils.build_compound_body(_uav01_root, "UAV01CompoundCollider", uav01_boxes)
	_sync_uav01_collider()

	# 1. High-Contrast ~10.2m Wingspan MALE UAV-01 Airframe (1 DC, cast_shadow = OFF for Metal 60 FPS!)
	var airframe_mesh := _build_male_uav_mesh(false, false, true)
	var airframe_mi := MeshInstance3D.new()
	airframe_mi.name = "UAV01Airframe"
	airframe_mi.mesh = airframe_mesh
	airframe_mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	_uav01_root.add_child(airframe_mi)

	# 2. Clearly Spinning Rear 3-Blade Pusher Propeller (1 DC, cast_shadow = OFF)
	_uav01_prop_pivot = Node3D.new()
	_uav01_prop_pivot.name = "UAV01PropPivot"
	_uav01_prop_pivot.position = Vector3(0.0, 1.00, -2.72)
	_uav01_root.add_child(_uav01_prop_pivot)

	var st_prop := SurfaceTool.new()
	st_prop.begin(Mesh.PRIMITIVE_TRIANGLES)
	_append_uav_pusher_prop(st_prop, Vector3.ZERO, 1.24)
	st_prop.generate_normals()
	var prop_mesh: ArrayMesh = st_prop.commit()
	prop_mesh.surface_set_material(0, _m_vc_uav)
	var prop_mi := MeshInstance3D.new()
	prop_mi.name = "UAV01Prop"
	prop_mi.mesh = prop_mesh
	prop_mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	_uav01_prop_pivot.add_child(prop_mi)

	# 3. Stronger Emissive Wingtip Nav Lights + Tail & Dorsal White Strobes (ALL in 1 DC, 0 dynamic lights!)
	# Local nose is +Z, +Y up => Port (left) is +X, Starboard (right) is -X!
	var st_nav := SurfaceTool.new()
	st_nav.begin(Mesh.PRIMITIVE_TRIANGLES)
	_st_sphere(st_nav, Vector3( 5.14, 1.40, -0.24), 0.17, Color(1.0, 0.12, 0.08, 1.0), 8, 5) # Port RED (steady)
	_st_sphere(st_nav, Vector3(-5.14, 1.40, -0.24), 0.17, Color(0.08, 1.0, 0.34, 1.0), 8, 5) # Starboard GREEN (steady)
	_st_sphere(st_nav, Vector3( 0.00, 1.56, -2.52), 0.18, Color(1.0, 0.98, 0.92, 0.0), 8, 5) # Tail WHITE STROBE
	_st_sphere(st_nav, Vector3( 0.00, 1.49,  1.42), 0.12, Color(1.0, 0.96, 0.88, 0.0), 8, 5) # Dorsal WHITE STROBE
	st_nav.generate_normals()
	var nav_mesh: ArrayMesh = st_nav.commit()
	nav_mesh.surface_set_material(0, _m_uav_nav_shader)
	_uav01_nav_mesh = MeshInstance3D.new()
	_uav01_nav_mesh.name = "UAV01NavLights"
	_uav01_nav_mesh.mesh = nav_mesh
	_uav01_nav_mesh.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	_uav01_root.add_child(_uav01_nav_mesh)

	# 4. 2 Thin White Wingtip Contrail / Vortex Ribbon Trails (1 DC, pre-allocated ring buffers, cast_shadow = OFF, layers = 1)
	_build_uav01_wingtip_trails()

	# 5. Legacy UAVLiveCamera attached under EO/IR gimbal turret (current = false, Layer 1!)
	_uav01_camera = Camera3D.new()
	_uav01_camera.name = "UAVLiveCamera"
	_uav01_camera.current = false
	_uav01_camera.fov = 58.0
	_uav01_camera.near = 0.3
	_uav01_camera.far = 3600.0
	_uav01_camera.cull_mask = 1
	_uav01_camera.position = Vector3(0.0, 0.10, 1.78)
	_uav01_root.add_child(_uav01_camera)

	# 6. Live Pilot Cameras: Smooth Trailing TPP Chase Camera + Belly EO/IR Gimbal Camera (cull_mask = 1, far = 3600m)
	_uav_tpp_cam = Camera3D.new()
	_uav_tpp_cam.name = "UAV01PilotTPPCamera"
	_uav_tpp_cam.current = false
	_uav_tpp_cam.cull_mask = 1
	_uav_tpp_cam.fov = 62.0
	_uav_tpp_cam.near = 0.3
	_uav_tpp_cam.far = 3600.0
	add_child(_uav_tpp_cam)

	_uav_eoir_cam = Camera3D.new()
	_uav_eoir_cam.name = "UAV01PilotEOIRCamera"
	_uav_eoir_cam.current = false
	_uav_eoir_cam.cull_mask = 1
	_uav_eoir_cam.fov = 58.0
	_uav_eoir_cam.near = 0.3
	_uav_eoir_cam.far = 3600.0
	add_child(_uav_eoir_cam)

	_uav_ir_env = _build_uav_ir_environment()

	# 7. Soft Procedural 3D UAV Pusher-Propeller Buzz (AudioStreamPlayer3D, max_distance = 260m, skipped headless)
	_uav01_audio = AudioStreamPlayer3D.new()
	_uav01_audio.name = "UAV01PropAudio3D"
	_uav01_audio.max_distance = 260.0
	_uav01_audio.unit_size = 28.0
	_uav01_audio.volume_db = -13.0
	_uav01_audio.attenuation_model = AudioStreamPlayer3D.ATTENUATION_INVERSE_DISTANCE
	if not _is_headless:
		_uav01_prop_wav = _gen_uav_prop_buzz_wav(1.25)
		_uav01_audio.stream = _uav01_prop_wav
	_uav01_root.add_child(_uav01_audio)


func _build_uav01_wingtip_trails() -> void:
	_trail_left_pts.resize(UAV_TRAIL_MAX_POINTS)
	_trail_right_pts.resize(UAV_TRAIL_MAX_POINTS)
	_trail_head = 0
	_trail_count = 0
	_trail_sample_accum = 0.0

	_trail_mat = StandardMaterial3D.new()
	_trail_mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	_trail_mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	_trail_mat.vertex_color_use_as_albedo = true
	_trail_mat.albedo_color = Color.WHITE
	_trail_mat.cull_mode = BaseMaterial3D.CULL_DISABLED
	_trail_mat.depth_draw_mode = BaseMaterial3D.DEPTH_DRAW_DISABLED

	_trail_mesh = ImmediateMesh.new()
	_trail_mi = MeshInstance3D.new()
	_trail_mi.name = "UAV01WingtipTrails"
	_trail_mi.mesh = _trail_mesh
	_trail_mi.layers = 1
	_trail_mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	_trail_mi.visible = false
	add_child(_trail_mi)


func _build_uav_ir_environment() -> Environment:
	# Tactical Amber/White-Hot Thermal FLIR Camera Environment (0 dynamic lights, Metal Forward Mobile safe!)
	var env := Environment.new()
	var sky := Sky.new()
	var sky_mat := ProceduralSkyMaterial.new()
	sky_mat.sky_top_color = Color(0.05, 0.07, 0.11)
	sky_mat.sky_horizon_color = Color(0.24, 0.19, 0.13)
	sky_mat.ground_bottom_color = Color(0.04, 0.05, 0.07)
	sky_mat.ground_horizon_color = Color(0.18, 0.14, 0.10)
	sky_mat.sun_curve = 0.18
	sky.sky_material = sky_mat
	env.background_mode = Environment.BG_SKY
	env.sky = sky

	env.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	env.ambient_light_color = Color(0.76, 0.68, 0.56)
	env.ambient_light_energy = 0.68
	env.tonemap_mode = Environment.TONE_MAPPER_ACES
	env.tonemap_exposure = 1.12
	env.tonemap_white = 5.5
	env.fog_enabled = true
	env.fog_light_color = Color(0.18, 0.14, 0.10)
	env.fog_density = 0.00022

	# Built-in 1D color correction LUT (zero extra render passes on Metal mobile!)
	var grad := Gradient.new()
	grad.offsets = PackedFloat32Array([0.0, 0.28, 0.56, 0.82, 1.0])
	grad.colors = PackedColorArray([
		Color(0.04, 0.05, 0.08, 1.0),
		Color(0.18, 0.14, 0.11, 1.0),
		Color(0.58, 0.36, 0.10, 1.0),
		Color(0.94, 0.68, 0.22, 1.0),
		Color(1.00, 0.95, 0.74, 1.0),
	])
	var lut := GradientTexture1D.new()
	lut.gradient = grad
	lut.width = 64

	env.adjustment_enabled = true
	env.adjustment_brightness = 1.06
	env.adjustment_contrast = 1.38
	env.adjustment_saturation = 0.30
	env.adjustment_color_correction = lut
	return env


# ==============================================================================
# SLEEK MALE RECONNAISSANCE UAV PROCEDURAL SCULPTOR
# Length = 5.4m (z in [-2.70, +2.70], nose +Z), Wingspan = 8.8m parked / 10.2m UAV-01,
# V-Tail, Rear Pusher Prop, Spherical EO/IR Nose Turret, Tricycle Gear + Red/Gold-Star Roundels!
# ==============================================================================

func _build_male_uav_mesh(include_chocks: bool, include_static_prop: bool, high_vis_uav01: bool = false) -> ArrayMesh:
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)

	var c_body := Color(0.90, 0.92, 0.95) if high_vis_uav01 else Color(0.86, 0.89, 0.92)
	var c_belly := Color(0.20, 0.23, 0.27) if high_vis_uav01 else Color(0.56, 0.61, 0.66) # Dark charcoal-graphite underside for sky contrast!
	var c_hi_vis := Color(0.95, 0.30, 0.08)    # Aviation orange-red wingtip & tail stripes
	var c_dark := Color(0.16, 0.19, 0.22)      # EO/IR turret housing, tires, intake
	var c_lens := Color(0.08, 0.22, 0.36)      # Glossy sapphire EO/IR optics
	var c_red := Color(0.82, 0.12, 0.11)       # Vietnamese Air/Naval insignia red
	var c_gold := Color(0.96, 0.80, 0.18)      # 5-pointed gold star
	var c_chock := Color(0.95, 0.78, 0.12)     # Yellow wheel chocks
	var c_strut := Color(0.36, 0.40, 0.44)     # Landing gear steel struts

	# 1. Streamlined 8-station lofted MALE fuselage (length = 5.40m: z = +2.70 nose -> -2.70 tail)
	# Each station: [z, rx_half_width, y_bottom, y_top]
	var stations: Array[Array] = [
		[ 2.70, 0.04, 0.94, 1.00], # Pointed nose tip
		[ 2.30, 0.24, 0.82, 1.18], # Nose cone flare
		[ 1.65, 0.36, 0.76, 1.46], # Bulbous forward SATCOM radome hump!
		[ 0.85, 0.35, 0.76, 1.38], # Mid-forward avionics bay
		[ 0.00, 0.32, 0.78, 1.24], # Wing root fairing
		[-1.05, 0.25, 0.82, 1.16], # Tapered aft fuselage
		[-2.20, 0.18, 0.86, 1.12], # Engine nacelle
		[-2.70, 0.08, 0.94, 1.06], # Rear pusher spinner housing
	]
	var ring_segs := 10
	var rings: Array[Array] = []
	for s_arr: Array in stations:
		var sz: float = float(s_arr[0])
		var rx: float = float(s_arr[1])
		var yb: float = float(s_arr[2])
		var yt: float = float(s_arr[3])
		var ym := (yb + yt) * 0.5
		var ry := (yt - yb) * 0.5
		var ring: Array[Vector3] = []
		for ri in range(ring_segs):
			var a := (float(ri) / float(ring_segs)) * TAU
			ring.append(Vector3(cos(a) * rx, ym + sin(a) * ry, sz))
		rings.append(ring)

	for si in range(rings.size() - 1):
		var r0: Array = rings[si]
		var r1: Array = rings[si + 1]
		var cz := (float(stations[si][0]) + float(stations[si + 1][0])) * 0.5
		for ri in range(ring_segs):
			var rn := (ri + 1) % ring_segs
			var a0: Vector3 = r0[ri]
			var a1: Vector3 = r0[rn]
			var b1: Vector3 = r1[rn]
			var b0: Vector3 = r1[ri]
			var mid := (a0 + a1 + b0 + b1) * 0.25
			var hint := Vector3(mid.x, mid.y - 1.0, mid.z - cz).normalized()
			var belly_cutoff := 0.98 if high_vis_uav01 else 0.90
			var col := c_belly if mid.y < belly_cutoff else c_body
			_st_quad_col(st, a0, a1, b1, b0, hint, col)

	# Nose & tail caps
	var nose_tip := Vector3(0.0, 0.97, 2.74)
	var tail_tip := Vector3(0.0, 1.00, -2.72)
	for ri in range(ring_segs):
		var rn := (ri + 1) % ring_segs
		_st_tri_col(st, nose_tip, rings[0][rn], rings[0][ri], Vector3.BACK, c_hi_vis if high_vis_uav01 else c_dark)
		_st_tri_col(st, tail_tip, rings[rings.size() - 1][ri], rings[rings.size() - 1][rn], Vector3.FORWARD, c_dark)

	# Dorsal turbo-airscoop intake behind wing root
	_st_box(st, Vector3(0.0, 1.24, -1.35), Vector3(0.24, 0.16, 0.72), c_belly)
	_st_box(st, Vector3(0.0, 1.24, -0.98), Vector3(0.20, 0.12, 0.04), c_dark)

	# 2. High-Aspect-Ratio Tapered Wings (10.2m span for UAV-01, 8.8m for parked UAVs) + Canted Winglets
	var half_span: float = 5.10 if high_vis_uav01 else 4.40
	for side: float in [-1.0, 1.0]:
		var x_root := side * 0.26
		var x_tip := side * half_span
		var y_root := 0.94
		var y_tip := 1.15 if high_vis_uav01 else 1.12
		# Root chord [z_le=+0.48, z_te=-0.44], Tip chord [z_le=-0.02, z_te=-0.38]
		var r_le_t := Vector3(x_root, y_root + 0.065,  0.48 if high_vis_uav01 else 0.45)
		var r_te_t := Vector3(x_root, y_root + 0.035, -0.44 if high_vis_uav01 else -0.42)
		var r_le_b := Vector3(x_root, y_root - 0.045,  0.48 if high_vis_uav01 else 0.45)
		var r_te_b := Vector3(x_root, y_root - 0.025, -0.44 if high_vis_uav01 else -0.42)

		var t_le_t := Vector3(x_tip, y_tip + 0.038, -0.02)
		var t_te_t := Vector3(x_tip, y_tip + 0.022, -0.38)
		var t_le_b := Vector3(x_tip, y_tip - 0.028, -0.02)
		var t_te_b := Vector3(x_tip, y_tip - 0.018, -0.38)

		if high_vis_uav01:
			# Split wing at 76% span so outer 24% carries bold aviation orange-red high-visibility stripes (top & bottom!)
			var s_frac := 0.76
			var m_le_t := r_le_t.lerp(t_le_t, s_frac)
			var m_te_t := r_te_t.lerp(t_te_t, s_frac)
			var m_le_b := r_le_b.lerp(t_le_b, s_frac)
			var m_te_b := r_te_b.lerp(t_te_b, s_frac)

			# Inboard main wing (bright naval top, dark charcoal-graphite underside for sky silhouette!)
			_st_quad_col(st, r_le_t, m_le_t, m_te_t, r_te_t, Vector3.UP, c_body)
			_st_quad_col(st, r_le_b, r_te_b, m_te_b, m_le_b, Vector3.DOWN, c_belly)
			_st_quad_col(st, r_le_t, r_le_b, m_le_b, m_le_t, Vector3.BACK, c_belly)
			_st_quad_col(st, r_te_t, m_te_t, m_te_b, r_te_b, Vector3.FORWARD, c_belly)

			# Outboard aviation orange-red high-vis wingtip section
			_st_quad_col(st, m_le_t, t_le_t, t_te_t, m_te_t, Vector3.UP, c_hi_vis)
			_st_quad_col(st, m_le_b, m_te_b, t_te_b, t_le_b, Vector3.DOWN, c_hi_vis)
			_st_quad_col(st, m_le_t, m_le_b, t_le_b, t_le_t, Vector3.BACK, c_hi_vis)
			_st_quad_col(st, m_te_t, t_te_t, t_te_b, m_te_b, Vector3.FORWARD, c_hi_vis)
		else:
			_st_quad_col(st, r_le_t, t_le_t, t_te_t, r_te_t, Vector3.UP, c_body)
			_st_quad_col(st, r_le_b, r_te_b, t_te_b, t_le_b, Vector3.DOWN, c_belly)
			_st_quad_col(st, r_le_t, r_le_b, t_le_b, t_le_t, Vector3.BACK, c_belly)
			_st_quad_col(st, r_te_t, t_te_t, t_te_b, r_te_b, Vector3.FORWARD, c_belly)

		# Upturned canted wingtip winglet (rises +0.36m, orange-red on UAV-01!)
		var wl_le := Vector3(x_tip + side * 0.06, y_tip + 0.36, -0.14)
		var wl_te := Vector3(x_tip + side * 0.06, y_tip + 0.34, -0.42)
		var wl_outer_col := c_hi_vis if high_vis_uav01 else c_body
		var wl_inner_col := c_hi_vis if high_vis_uav01 else c_belly
		_st_quad_col(st, t_le_t, wl_le, wl_te, t_te_t, Vector3(side, 0.2, 0.0), wl_outer_col)
		_st_quad_col(st, t_te_t, wl_te, wl_le, t_le_t, Vector3(-side, 0.2, 0.0), wl_inner_col)

		# Crisp Vietnamese Air/Naval Red Roundel + 5-Pointed Gold Star on upper wing surface!
		var frac_ins := 0.50
		var ix := lerpf(x_root, x_tip, frac_ins)
		var iy := lerpf(y_root + 0.060, y_tip + 0.038, frac_ins) + 0.012
		var iz := lerpf(0.02, -0.20, frac_ins)
		_st_disc(st, Vector3(ix, iy, iz), 0.25 if high_vis_uav01 else 0.23, Vector3.UP, c_red, 12)
		_st_star5(st, Vector3(ix, iy + 0.008, iz), 0.17 if high_vis_uav01 else 0.16, 0.068, Vector3.UP, c_gold)

	# Fuselage flank insignia stars (Port +X and Starboard -X)
	for side: float in [-1.0, 1.0]:
		var n_side := Vector3(side, 0.0, 0.0)
		_st_disc(st, Vector3(side * 0.34, 1.06, 0.65), 0.13, n_side, c_red, 10)
		_st_star5(st, Vector3(side * 0.348, 1.06, 0.65), 0.095, 0.038, n_side, c_gold)

	# 3. Sleek Upward V-Tail Stabilizers (span 2.35m for UAV-01, canted 40 deg) + Ventral Tail Fin
	var vt_span: float = 1.20 if high_vis_uav01 else 1.12
	for side: float in [-1.0, 1.0]:
		var vr0 := Vector3(side * 0.12, 1.04, -1.96)
		var vr1 := Vector3(side * 0.10, 1.04, -2.56)
		var vt0 := Vector3(side * vt_span, 1.86 if high_vis_uav01 else 1.82, -2.28)
		var vt1 := Vector3(side * vt_span, 1.84 if high_vis_uav01 else 1.80, -2.62)
		var th := Vector3(0.0, 0.045, 0.0)
		_st_quad_col(st, vr0 + th, vt0 + th, vt1 + th, vr1 + th, Vector3(-side * 0.6, 0.8, 0.0), c_body)
		_st_quad_col(st, vr0, vr1, vt1, vt0, Vector3(side * 0.6, -0.8, 0.0), c_belly)
		_st_quad_col(st, vr0 + th, vr0, vt0, vt0 + th, Vector3.BACK, c_hi_vis if high_vis_uav01 else c_red)
		_st_quad_col(st, vt0 + th, vt0, vt1, vt1 + th, Vector3(side, 0.4, 0.0), c_hi_vis if high_vis_uav01 else c_belly)
	# Ventral prop-guard tail fin
	_st_box(st, Vector3(0.0, 0.70, -2.30), Vector3(0.05, 0.42, 0.56), c_belly)

	# 4. Spherical EO/IR Electro-Optical Sensor Turret under the forward nose
	_st_cylinder(st, Vector3(0.0, 0.72, 1.78), 0.11, 0.13, 0.18, c_strut, 8)
	_st_sphere(st, Vector3(0.0, 0.52, 1.78), 0.21, c_dark, 10, 6)
	# Forward sapphire optical lens dome protruding gently at +Z
	_st_sphere(st, Vector3(0.0, 0.50, 1.94), 0.09, c_lens, 8, 4)

	# 5. Tricycle Landing Gear (resting cleanly flush at y = 0.0!)
	# Nose gear strut + wheel
	_st_cylinder(st, Vector3(0.0, 0.44, 1.32), 0.032, 0.032, 0.66, c_strut, 6)
	_st_cylinder_x(st, Vector3(0.0, 0.13, 1.32), 0.13, 0.11, c_dark, 10)
	# Main twin gear struts + wheels
	for side: float in [-1.0, 1.0]:
		var top_p := Vector3(side * 0.26, 0.82, -0.34)
		var bot_p := Vector3(side * 0.82, 0.15, -0.34)
		_st_beam(st, top_p, bot_p, 0.055, 0.065, c_strut)
		_st_cylinder_x(st, Vector3(side * 0.86, 0.15, -0.34), 0.15, 0.14, c_dark, 10)

	# Optional yellow wheel chocks (fore & aft of main & nose tires on parked UAV-02/03/04!)
	if include_chocks:
		for ch_z: float in [1.14, 1.50]:
			_st_box(st, Vector3(0.0, 0.045, ch_z), Vector3(0.22, 0.09, 0.10), c_chock)
		for side: float in [-1.0, 1.0]:
			for ch_z: float in [-0.54, -0.14]:
				_st_box(st, Vector3(side * 0.86, 0.05, ch_z), Vector3(0.26, 0.10, 0.11), c_chock)

	# Optional static 3-blade rear pusher propeller (parked UAVs)
	if include_static_prop:
		_append_uav_pusher_prop(st, Vector3(0.0, 1.00, -2.72), 1.0)

	st.generate_normals()
	var arr_mesh: ArrayMesh = st.commit()
	arr_mesh.surface_set_material(0, _m_vc_uav)
	return arr_mesh


func _append_uav_pusher_prop(st: SurfaceTool, center: Vector3, scale_mult: float = 1.0) -> void:
	var c_hub := Color(0.20, 0.22, 0.25)
	var c_blade := Color(0.14, 0.16, 0.18)
	var c_tip := Color(0.98, 0.42, 0.08) if scale_mult > 1.05 else Color(0.96, 0.78, 0.14)
	# Spinner cone facing -Z
	_st_sphere(st, center + Vector3(0.0, 0.0, -0.04), 0.12 * scale_mult, c_hub, 8, 5)
	for bi in range(3):
		var ang := (float(bi) / 3.0) * TAU + 0.35
		var dir := Vector3(cos(ang), sin(ang), 0.0)
		var perp := Vector3(-sin(ang), cos(ang), 0.0)
		var b_mid := center + dir * (0.30 * scale_mult)
		var b_tip := center + dir * (0.56 * scale_mult)
		_st_beam_oriented(st, center + dir * 0.06, b_mid + dir * (0.17 * scale_mult), perp * (0.056 * scale_mult), Vector3(0.0, 0.0, 0.020), c_blade)
		_st_beam_oriented(st, b_mid + dir * (0.17 * scale_mult), b_tip, perp * (0.044 * scale_mult), Vector3(0.0, 0.0, 0.016), c_tip)


func _build_barrier_arm_mesh(arm_length: float) -> ArrayMesh:
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var c_red := Color(0.84, 0.14, 0.12)
	var c_white := Color(0.95, 0.96, 0.97)
	var c_dark := Color(0.22, 0.25, 0.28)
	var c_yellow := Color(0.94, 0.78, 0.14)

	# Counterweight block behind pivot (-X)
	_st_box(st, Vector3(-0.42, 0.0, 0.0), Vector3(0.74, 0.16, 0.14), c_dark)
	_st_box(st, Vector3(-0.72, 0.0, 0.0), Vector3(0.22, 0.22, 0.18), c_yellow)
	# Alternating crisp red-white barrier boom extending along +X from 0 to arm_length
	var stripe_n := 10
	var seg_w := arm_length / float(stripe_n)
	for i in range(stripe_n):
		var sx := (float(i) + 0.5) * seg_w
		var col := c_red if (i % 2 == 0) else c_white
		_st_box(st, Vector3(sx, 0.0, 0.0), Vector3(seg_w + 0.005, 0.11, 0.065), col)
	# End bumper cap
	_st_box(st, Vector3(arm_length + 0.04, 0.0, 0.0), Vector3(0.08, 0.13, 0.08), c_red)

	st.generate_normals()
	var arr_mesh: ArrayMesh = st.commit()
	arr_mesh.surface_set_material(0, _m_vc_details)
	return arr_mesh


# ==============================================================================
# PROCEDURAL 16-BIT PCM 3D UAV PUSHER-PROPELLER AUDIO (ZERO EXTERNAL FILES)
# ==============================================================================

func _gen_uav_prop_buzz_wav(duration: float) -> AudioStreamWAV:
	var fade_n := int(UAV_AUDIO_FADE_SEC * float(UAV_AUDIO_SAMPLE_RATE))
	var base_n := int(duration * float(UAV_AUDIO_SAMPLE_RATE))
	var n := base_n + fade_n
	var samples := PackedFloat32Array()
	samples.resize(n)

	var rng := RandomNumberGenerator.new()
	rng.seed = 20260901
	var lp := 0.0
	for i in range(n):
		var t := float(i) / float(UAV_AUDIO_SAMPLE_RATE)
		var white := rng.randf_range(-1.0, 1.0)
		lp += (white - lp) * 0.14
		# Soft high-RPM pusher-prop buzz (136Hz fundamental + 272Hz + 408Hz + airy prop wash)
		var buzz := (
			sin(TAU * 136.0 * t) * 0.28
			+ sin(TAU * 272.0 * t) * 0.22
			+ sin(TAU * 408.0 * t) * 0.10
			+ sin(TAU * 544.0 * t) * 0.05
		)
		var mod := 0.86 + 0.14 * sin(TAU * (3.0 / duration) * t)
		samples[i] = clampf((buzz + lp * 0.24) * mod * 0.44, -0.82, 0.82)

	# Seamless cosine crossfade tail -> head (zero loop clicks!)
	var out_n := base_n
	var buf := PackedByteArray()
	buf.resize(out_n * 2)
	for i in range(out_n):
		var s := samples[i]
		if i < fade_n:
			var u := float(i) / float(fade_n)
			var w_in := 0.5 - 0.5 * cos(PI * u)
			s = samples[i] * w_in + samples[out_n + i] * (1.0 - w_in)
		var v := clampi(int(roundf(s * 32767.0)), -32767, 32767)
		buf[i * 2] = v & 0xFF
		buf[i * 2 + 1] = (v >> 8) & 0xFF

	var wav := AudioStreamWAV.new()
	wav.format = AudioStreamWAV.FORMAT_16_BITS
	wav.mix_rate = UAV_AUDIO_SAMPLE_RATE
	wav.stereo = false
	wav.data = buf
	wav.loop_mode = AudioStreamWAV.LOOP_FORWARD
	wav.loop_begin = 0
	wav.loop_end = out_n
	return wav


# ==============================================================================
# COMBINED COLLIDER & CLEAN ARCHITECTURAL GEOMETRY HELPERS
# ==============================================================================

func _add_combined_box_collider(world_pos: Vector3, box_size: Vector3, rot_y: float) -> void:
	var col := CollisionShape3D.new()
	var shape := BoxShape3D.new()
	shape.size = box_size
	col.shape = shape
	col.position = world_pos
	col.rotation.y = rot_y
	_static_body.add_child(col)


func _add_hip_roof_clean(
	pbr_parent: Node3D,
	pos: Vector3,
	width: float,
	depth: float,
	ridge_h: float,
	overhang: float,
	roof_mat: Material,
	st_details: SurfaceTool
) -> void:
	var hx := width * 0.5 + overhang
	var hz := depth * 0.5 + overhang
	var rx := maxf(hx - hz * 0.85, 0.30)
	var eave_y := -0.05

	var rw := pos + Vector3(-rx, ridge_h, 0.0)
	var re := pos + Vector3( rx, ridge_h, 0.0)
	var c_nw := pos + Vector3(-hx, eave_y, -hz)
	var c_ne := pos + Vector3( hx, eave_y, -hz)
	var c_se := pos + Vector3( hx, eave_y,  hz)
	var c_sw := pos + Vector3(-hx, eave_y,  hz)

	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	_st_quad_uv(st, rw, re, c_se, c_sw, Vector3(0.0, hz,  ridge_h), Vector2(0, 0), Vector2(hx * 0.4, 0), Vector2(hx * 0.4, hz * 0.4), Vector2(0, hz * 0.4))
	_st_quad_uv(st, re, rw, c_nw, c_ne, Vector3(0.0, hz, -ridge_h), Vector2(0, 0), Vector2(hx * 0.4, 0), Vector2(hx * 0.4, hz * 0.4), Vector2(0, hz * 0.4))
	_st_tri_uv(st, re, c_ne, c_se, Vector3( ridge_h, hx - rx, 0.0))
	_st_tri_uv(st, rw, c_sw, c_nw, Vector3(-ridge_h, hx - rx, 0.0))
	st.generate_normals()

	var roof_mesh := WorldBuilderUtils._commit_with_cpu_arrays(st, roof_mat)
	var mi := MeshInstance3D.new()
	mi.mesh = roof_mesh
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_ON
	pbr_parent.add_child(mi)

	# White soffit slab + terracotta ridge cap & hip ribs folded into StaticDetailsMesh (0 extra DC!)
	var c_white := Color(0.92, 0.93, 0.94)
	var c_terra := Color(0.60, 0.21, 0.14)
	_st_box(st_details, pos + Vector3(0.0, eave_y - 0.07, 0.0), Vector3(hx * 2.0 - 0.04, 0.14, hz * 2.0 - 0.04), c_white)
	_st_box(st_details, pos + Vector3(0.0, ridge_h + 0.06, 0.0), Vector3(rx * 2.0 + 0.24, 0.20, 0.26), c_terra)
	_st_beam(st_details, rw + Vector3(0.0, 0.05, 0.0), c_sw + Vector3(0.0, 0.05, 0.0), 0.16, 0.14, c_terra)
	_st_beam(st_details, rw + Vector3(0.0, 0.05, 0.0), c_nw + Vector3(0.0, 0.05, 0.0), 0.16, 0.14, c_terra)
	_st_beam(st_details, re + Vector3(0.0, 0.05, 0.0), c_se + Vector3(0.0, 0.05, 0.0), 0.16, 0.14, c_terra)
	_st_beam(st_details, re + Vector3(0.0, 0.05, 0.0), c_ne + Vector3(0.0, 0.05, 0.0), 0.16, 0.14, c_terra)


func _add_vc_window(
	st: SurfaceTool,
	pos: Vector3,
	rot_y: float,
	w: float,
	h: float,
	c_frame: Color,
	c_glass: Color,
	with_shutters: bool = false,
	c_shutter: Color = Color(0.22, 0.46, 0.39)
) -> void:
	var xf := Transform3D(Basis(Vector3.UP, rot_y), pos)
	_st_box_xf(st, xf, Vector3(0.0, -h * 0.5 - 0.05, 0.08), Vector3(w + 0.22, 0.10, 0.18), c_frame)
	_st_box_xf(st, xf, Vector3(0.0,  h * 0.5 + 0.05, 0.07), Vector3(w + 0.18, 0.10, 0.15), c_frame)
	_st_box_xf(st, xf, Vector3(-w * 0.5 - 0.04, 0.0, 0.06), Vector3(0.08, h, 0.12), c_frame)
	_st_box_xf(st, xf, Vector3( w * 0.5 + 0.04, 0.0, 0.06), Vector3(0.08, h, 0.12), c_frame)
	_st_box_xf(st, xf, Vector3(0.0, 0.0, 0.03), Vector3(w - 0.02, h - 0.02, 0.04), c_glass)
	_st_box_xf(st, xf, Vector3(0.0, 0.0, 0.06), Vector3(0.05, h - 0.02, 0.04), c_frame)
	_st_box_xf(st, xf, Vector3(0.0, h * 0.14, 0.06), Vector3(w - 0.02, 0.05, 0.04), c_frame)
	if with_shutters:
		var sw := clampf(w * 0.32, 0.36, 0.56)
		for sx: float in [-1.0, 1.0]:
			var sh_x := sx * (w * 0.5 + 0.08 + sw * 0.5 + 0.02)
			_st_box_xf(st, xf, Vector3(sh_x, 0.0, 0.055), Vector3(sw, h - 0.04, 0.05), c_shutter)


func _add_vc_doorway(
	st: SurfaceTool,
	pos: Vector3,
	w: float,
	h: float,
	c_frame: Color,
	c_leaf: Color,
	c_glass: Color,
	c_gold: Color,
	c_step: Color
) -> void:
	# Flush on south exterior wall (+Z outward), projecting <= 0.55m -> door return spot 100% clear!
	var xf := Transform3D(Basis.IDENTITY, pos)
	var base_y := 0.10
	var leaf_h := h - 0.32
	_st_box_xf(st, xf, Vector3(-w * 0.5 - 0.07, base_y + h * 0.5, 0.08), Vector3(0.14, h, 0.16), c_frame)
	_st_box_xf(st, xf, Vector3( w * 0.5 + 0.07, base_y + h * 0.5, 0.08), Vector3(0.14, h, 0.16), c_frame)
	_st_box_xf(st, xf, Vector3(0.0, base_y + h + 0.09, 0.10), Vector3(w + 0.42, 0.18, 0.22), c_frame)
	_st_box_xf(st, xf, Vector3(0.0, base_y + leaf_h + 0.18, 0.05), Vector3(w - 0.06, 0.24, 0.04), c_glass)
	var lw := w * 0.5 - 0.03
	for sx: float in [-1.0, 1.0]:
		var lx := sx * (w * 0.25)
		_st_box_xf(st, xf, Vector3(lx, base_y + leaf_h * 0.5, 0.055), Vector3(lw, leaf_h, 0.055), c_leaf)
		_st_box_xf(st, xf, Vector3(lx, base_y + leaf_h * 0.66, 0.090), Vector3(lw * 0.58, leaf_h * 0.36, 0.025), c_glass)
		_st_box_xf(st, xf, Vector3(sx * 0.11, base_y + 1.02, 0.115), Vector3(0.04, 0.26, 0.05), c_gold)
	# Compact 2-tier visual entry steps (projects only 0.52m!)
	_st_box_xf(st, xf, Vector3(0.0, 0.08, 0.20), Vector3(w + 0.52, 0.16, 0.40), c_step)
	_st_box_xf(st, xf, Vector3(0.0, 0.04, 0.42), Vector3(w + 0.78, 0.08, 0.24), c_step)
	# Overhead flat protective canopy lintel (y > 2.8m)
	_st_box_xf(st, xf, Vector3(0.0, base_y + h + 0.26, 0.48), Vector3(w + 0.90, 0.14, 0.96), c_leaf)


func _st_parabolic_dish(
	st: SurfaceTool,
	center: Vector3,
	rot: Basis,
	radius: float,
	depth: float,
	segs: int,
	c_dish: Color,
	c_feed: Color
) -> void:
	var xf := Transform3D(rot, center)
	var rings := 3
	var pts: Array[Array] = []
	for ri in range(rings + 1):
		var frac := float(ri) / float(rings)
		var r := radius * frac
		var z_off := depth * frac * frac
		var ring: Array[Vector3] = []
		for si in range(segs):
			var a := (float(si) / float(segs)) * TAU
			ring.append(xf * Vector3(cos(a) * r, sin(a) * r, z_off))
		pts.append(ring)

	var fwd_w := (rot * Vector3.BACK).normalized()
	for ri in range(rings):
		for si in range(segs):
			var sn := (si + 1) % segs
			var a0: Vector3 = pts[ri][si]
			var a1: Vector3 = pts[ri][sn]
			var b1: Vector3 = pts[ri + 1][sn]
			var b0: Vector3 = pts[ri + 1][si]
			_st_quad_col(st, a0, a1, b1, b0, fwd_w, c_dish)
			_st_quad_col(st, a1, a0, b0, b1, -fwd_w, c_feed)

	# Feedhorn tripod struts + receiver cap
	var feed_p := xf * Vector3(0.0, 0.0, depth * 1.85)
	_st_sphere(st, feed_p, 0.14, c_feed, 8, 4)
	for ti in range(3):
		var a := (float(ti) / 3.0) * TAU
		var rim_p := xf * Vector3(cos(a) * radius * 0.78, sin(a) * radius * 0.78, depth * 0.62)
		_st_beam(st, rim_p, feed_p, 0.035, 0.035, c_feed)


# ==============================================================================
# LOW-LEVEL SURFACETOOL VERTEX-COLOR PRIMITIVES (OUTWARD WINDING GUARANTEED)
# ==============================================================================

func _st_tri_uv(st: SurfaceTool, a: Vector3, b: Vector3, c: Vector3, hint: Vector3) -> void:
	var n := (c - a).cross(b - a)
	if n.dot(hint) >= 0.0:
		st.set_uv(Vector2(0.0, 0.0)); st.add_vertex(a)
		st.set_uv(Vector2(1.0, 0.0)); st.add_vertex(b)
		st.set_uv(Vector2(0.5, 1.0)); st.add_vertex(c)
	else:
		st.set_uv(Vector2(0.0, 0.0)); st.add_vertex(a)
		st.set_uv(Vector2(0.5, 1.0)); st.add_vertex(c)
		st.set_uv(Vector2(1.0, 0.0)); st.add_vertex(b)


func _st_quad_uv(
	st: SurfaceTool,
	p00: Vector3, p10: Vector3, p11: Vector3, p01: Vector3,
	hint: Vector3,
	uv00: Vector2, uv10: Vector2, uv11: Vector2, uv01: Vector2
) -> void:
	var n := (p11 - p00).cross(p10 - p00)
	if n.dot(hint) >= 0.0:
		st.set_uv(uv00); st.add_vertex(p00)
		st.set_uv(uv10); st.add_vertex(p10)
		st.set_uv(uv11); st.add_vertex(p11)
		st.set_uv(uv00); st.add_vertex(p00)
		st.set_uv(uv11); st.add_vertex(p11)
		st.set_uv(uv01); st.add_vertex(p01)
	else:
		st.set_uv(uv00); st.add_vertex(p00)
		st.set_uv(uv11); st.add_vertex(p11)
		st.set_uv(uv10); st.add_vertex(p10)
		st.set_uv(uv00); st.add_vertex(p00)
		st.set_uv(uv01); st.add_vertex(p01)
		st.set_uv(uv11); st.add_vertex(p11)


func _st_tri_col(st: SurfaceTool, a: Vector3, b: Vector3, c: Vector3, hint: Vector3, col: Color) -> void:
	var n := (c - a).cross(b - a)
	st.set_color(col)
	if n.dot(hint) >= 0.0:
		st.add_vertex(a)
		st.add_vertex(b)
		st.add_vertex(c)
	else:
		st.add_vertex(a)
		st.add_vertex(c)
		st.add_vertex(b)


func _st_quad_col(
	st: SurfaceTool,
	p00: Vector3, p10: Vector3, p11: Vector3, p01: Vector3,
	hint: Vector3,
	col: Color
) -> void:
	_st_tri_col(st, p00, p10, p11, hint, col)
	_st_tri_col(st, p00, p11, p01, hint, col)


func _st_box(st: SurfaceTool, center: Vector3, size: Vector3, col: Color) -> void:
	_st_box_xf(st, Transform3D.IDENTITY, center, size, col)


func _st_box_xf(st: SurfaceTool, xf: Transform3D, local_center: Vector3, size: Vector3, col: Color) -> void:
	var hx := size.x * 0.5
	var hy := size.y * 0.5
	var hz := size.z * 0.5
	var b := xf.basis
	var c := xf * local_center
	var dx := b * Vector3(hx, 0.0, 0.0)
	var dy := b * Vector3(0.0, hy, 0.0)
	var dz := b * Vector3(0.0, 0.0, hz)

	var p000 := c - dx - dy - dz
	var p100 := c + dx - dy - dz
	var p110 := c + dx + dy - dz
	var p010 := c - dx + dy - dz
	var p001 := c - dx - dy + dz
	var p101 := c + dx - dy + dz
	var p111 := c + dx + dy + dz
	var p011 := c - dx + dy + dz

	_st_quad_col(st, p011, p111, p101, p001,  dz, col) # +Z
	_st_quad_col(st, p110, p010, p000, p100, -dz, col) # -Z
	_st_quad_col(st, p111, p110, p100, p101,  dx, col) # +X
	_st_quad_col(st, p010, p011, p001, p000, -dx, col) # -X
	_st_quad_col(st, p010, p110, p111, p011,  dy, col) # +Y
	_st_quad_col(st, p001, p101, p100, p000, -dy, col) # -Y


func _st_beam(st: SurfaceTool, a: Vector3, b: Vector3, w: float, h: float, col: Color) -> void:
	var diff := b - a
	var length := diff.length()
	if length < 0.005:
		return
	var dir := diff / length
	var up_ref := Vector3.RIGHT if absf(dir.y) > 0.95 else Vector3.UP
	var rx := up_ref.cross(dir).normalized()
	var ry := dir.cross(rx).normalized()
	var xf := Transform3D(Basis(rx, ry, dir), (a + b) * 0.5)
	_st_box_xf(st, xf, Vector3.ZERO, Vector3(w, h, length), col)


func _st_beam_oriented(st: SurfaceTool, a: Vector3, b: Vector3, half_w_vec: Vector3, half_t_vec: Vector3, col: Color) -> void:
	var a0 := a - half_w_vec + half_t_vec
	var a1 := a + half_w_vec + half_t_vec
	var b1 := b + half_w_vec + half_t_vec
	var b0 := b - half_w_vec + half_t_vec
	var a0d := a - half_w_vec - half_t_vec
	var a1d := a + half_w_vec - half_t_vec
	var b1d := b + half_w_vec - half_t_vec
	var b0d := b - half_w_vec - half_t_vec
	_st_quad_col(st, a0, a1, b1, b0,  half_t_vec, col)
	_st_quad_col(st, a1d, a0d, b0d, b1d, -half_t_vec, col)
	_st_quad_col(st, a1, a1d, b1d, b1,  half_w_vec, col)
	_st_quad_col(st, a0d, a0, b0, b0d, -half_w_vec, col)


func _st_cylinder(st: SurfaceTool, center: Vector3, top_r: float, bot_r: float, height: float, col: Color, segs: int = 8) -> void:
	var hh := height * 0.5
	var top_c := center + Vector3(0.0, hh, 0.0)
	var bot_c := center - Vector3(0.0, hh, 0.0)
	for i in range(segs):
		var a0 := (float(i) / float(segs)) * TAU
		var a1 := (float(i + 1) / float(segs)) * TAU
		var d0 := Vector3(cos(a0), 0.0, sin(a0))
		var d1 := Vector3(cos(a1), 0.0, sin(a1))
		var t0 := top_c + d0 * top_r
		var t1 := top_c + d1 * top_r
		var b0 := bot_c + d0 * bot_r
		var b1 := bot_c + d1 * bot_r
		_st_quad_col(st, t0, t1, b1, b0, (d0 + d1).normalized(), col)
		_st_tri_col(st, top_c, t1, t0, Vector3.UP, col)
		_st_tri_col(st, bot_c, b0, b1, Vector3.DOWN, col)


func _st_cylinder_x(st: SurfaceTool, center: Vector3, rad: float, width_x: float, col: Color, segs: int = 10) -> void:
	var hx := width_x * 0.5
	var rc := center + Vector3(hx, 0.0, 0.0)
	var lc := center - Vector3(hx, 0.0, 0.0)
	for i in range(segs):
		var a0 := (float(i) / float(segs)) * TAU
		var a1 := (float(i + 1) / float(segs)) * TAU
		var d0 := Vector3(0.0, cos(a0), sin(a0))
		var d1 := Vector3(0.0, cos(a1), sin(a1))
		var r0 := rc + d0 * rad
		var r1 := rc + d1 * rad
		var l0 := lc + d0 * rad
		var l1 := lc + d1 * rad
		_st_quad_col(st, r0, r1, l1, l0, (d0 + d1).normalized(), col)
		_st_tri_col(st, rc, r0, r1, Vector3.RIGHT, col)
		_st_tri_col(st, lc, l1, l0, Vector3.LEFT, col)


func _st_sphere(st: SurfaceTool, center: Vector3, rad: float, col: Color, segs: int = 8, rings: int = 5) -> void:
	for ri in range(rings):
		var p0 := (float(ri) / float(rings)) * PI
		var p1 := (float(ri + 1) / float(rings)) * PI
		var y0 := cos(p0) * rad
		var r0 := sin(p0) * rad
		var y1 := cos(p1) * rad
		var r1 := sin(p1) * rad
		for si in range(segs):
			var a0 := (float(si) / float(segs)) * TAU
			var a1 := (float(si + 1) / float(segs)) * TAU
			var v00 := center + Vector3(cos(a0) * r0, y0, sin(a0) * r0)
			var v10 := center + Vector3(cos(a1) * r0, y0, sin(a1) * r0)
			var v11 := center + Vector3(cos(a1) * r1, y1, sin(a1) * r1)
			var v01 := center + Vector3(cos(a0) * r1, y1, sin(a0) * r1)
			var hint := ((v00 + v10 + v11 + v01) * 0.25 - center).normalized()
			if ri == 0:
				_st_tri_col(st, v00, v11, v01, hint, col)
			elif ri == rings - 1:
				_st_tri_col(st, v00, v10, v01, hint, col)
			else:
				_st_quad_col(st, v00, v10, v11, v01, hint, col)


func _st_disc(st: SurfaceTool, center: Vector3, rad: float, normal: Vector3, col: Color, segs: int = 10) -> void:
	var n := normal.normalized()
	var ref := Vector3.FORWARD if absf(n.y) > 0.9 else Vector3.UP
	var u := ref.cross(n).normalized()
	var v := n.cross(u).normalized()
	for i in range(segs):
		var a0 := (float(i) / float(segs)) * TAU
		var a1 := (float(i + 1) / float(segs)) * TAU
		var p0 := center + (u * cos(a0) + v * sin(a0)) * rad
		var p1 := center + (u * cos(a1) + v * sin(a1)) * rad
		_st_tri_col(st, center, p0, p1, n, col)


func _st_star5(st: SurfaceTool, center: Vector3, outer_r: float, inner_r: float, normal: Vector3, col: Color) -> void:
	var n := normal.normalized()
	var ref := Vector3.FORWARD if absf(n.y) > 0.9 else Vector3.UP
	var u := ref.cross(n).normalized()
	var v := n.cross(u).normalized()
	for i in range(10):
		var a0 := (float(i) / 10.0) * TAU + PI * 0.5
		var a1 := (float(i + 1) / 10.0) * TAU + PI * 0.5
		var r0 := outer_r if (i % 2 == 0) else inner_r
		var r1 := outer_r if ((i + 1) % 2 == 0) else inner_r
		var p0 := center + (u * cos(a0) + v * sin(a0)) * r0
		var p1 := center + (u * cos(a1) + v * sin(a1)) * r1
		_st_tri_col(st, center, p0, p1, n, col)
