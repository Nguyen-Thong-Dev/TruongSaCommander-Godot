extends Node3D
class_name C295TransportAviation

## V6.2.2 Wave 3 - Autonomous Airbus C-295M Tactical Transport & MEDEVAC Aviation (Tail 8901).
## Operates from Truong Sa East Heavy Apron Stand 1 (+90.0, 2.585, -296.0) via East Taxiway (X = +52.0)
## and Dual-Use Runway 09/27 (Z = -326.0, RWY_Y = 2.60) with full AirfieldATCController locking,
## dynamic PAPI-4 Head 09 glide-slope tracking, Stand 1 GSE synchronization, daily 07:30 / 14:30
## mainland supply schedule, manual Supply / MEDEVAC dispatch, and cinematic Observer Camera rig.
## Metal iOS 60 FPS Guardrails: 0 dynamic lights, 0 Unicode emoji/arrows, zero-alloc _process(),
## and full resource / runway lock release in _exit_tree() -> 0 ObjectDB leaks.

signal flight_phase_changed(phase_name: String)
signal radio_announced(msg: String)
signal cargo_delivered(is_medevac: bool)

enum Phase {
	PARKED_STAND1,
	CLOSE_RAMP_START,
	TAXI_OUT_RWY09,
	HOLD_SHORT,
	TAKEOFF_ROLL,
	MAINLAND_CLIMB_OUT,
	MAINLAND_INBOUND_APPROACH,
	LANDING_ROLLOUT,
	TAXI_IN_STAND1,
	CARGO_DELIVERED,
}

const AIRCRAFT_ID: String = "c295m"
const CALLSIGN: String = "C-295M 8901"
const STAND1_POS := Vector3(90.0, 2.585, -296.0)
const STAND1_YAW: float = 0.0  # Facing North (-Z) so rear cargo ramp opens South toward Air Terminal & GSE
const MODEL_SCALE: float = 0.88

const RWY_Z: float = -326.0
const RWY_Y: float = 2.60
const APRON_Y: float = 2.585
const RWY09_THRESH := Vector3(-148.0, 2.60, -326.0)
const EAST_HOLD_SHORT := Vector3(52.0, 2.570, -300.5)  # Nose tip at Z=-311.25 right on Stop Bar!

const CRUISE_ALT_Y: float = 195.0
const CRUISE_SPEED_MPS: float = 68.0  # ~245 km/h coordinated mainland corridor cruise (R_min = 1,110m << leg lengths!)
const HOLD_SPEED_MPS: float = 39.0    # ~140 km/h flaps-15 holding speed matching R=380m @ 22.2 deg bank
const TAKEOFF_VR_MPS: float = 41.0
const TAKEOFF_SPOOL_SEC: float = 2.2
const MAX_CLIMB_RATE_MPS: float = 8.5
const MAX_BANK_RAD: float = 0.4014257 # deg_to_rad(23.0)
const GLIDE_SLOPE_TAN: float = 0.0629 # 3.60 deg glideslope (clears West fence @ ~6.3m, Nam Yet @ ~80m)
const TOUCHDOWN_AIM_X: float = -122.0
const FLARE_START_AGL_M: float = 9.5
const DEROTATE_DURATION_SEC: float = 2.0
const TAXI_MAX_SPEED_MPS: float = 6.8
const TAXI_TURN_RATE_RAD_S: float = 0.48
const RWY_TURN_RADIUS_M: float = 1.0 # Differential-brake pivot arc: center stays Z[-327..-325], wingtips clear -339.2 & -312.8!
const GEAR_RETRACT_AGL_M: float = 18.0
const RAMP_OPEN_RAD: float = 0.59341195  # deg_to_rad(34.0)
const RAMP_PREP_DURATION_SEC: float = 5.5
const PUSHBACK_DURATION_SEC: float = 7.6
const DOCK_IN_DURATION_SEC: float = 5.8
const LINEUP_SPOOL_SEC: float = 2.2
const CARGO_DELIVERY_HOLD_SEC: float = 4.0

## Pre-allocated zero-collision ground routes (verified clear of DockPole, GPU, Stairs, Windsock, Terminal, CASA-212!)
## Straight reverse + pure-tangent nose-guided left arc (R=7.5m) ends at (82.5, 2.585, -300.0) facing West (+PI/2):
const TAXI_OUT_CORRIDOR: Array[Vector3] = [
	Vector3(66.0, 2.585, -298.5),
	Vector3(56.0, 2.570, -295.0),
	Vector3(52.0, 2.570, -296.5),
	Vector3(52.0, 2.570, -300.5),
]

## After ATC grants takeoff clearance at East Hold-Short, enter RWY 09/27 & back-taxi West to (-152, -327) for tight R=1.0m pivot!
const BACK_TAXI_RWY09_PTS: Array[Vector3] = [
	Vector3(52.0, 2.590, -316.0),
	Vector3(52.0, 2.600, -324.2),
	Vector3(42.0, 2.600, -326.0),
	Vector3(-130.0, 2.600, -326.0),
	Vector3(-152.0, 2.600, -327.0),
]

## After landing rollout to East Taxiway exit (52, -326), vacate South (releases RWY lock at Z >= -314) -> Dock-In start (96, -302):
const TAXI_IN_CORRIDOR: Array[Vector3] = [
	Vector3(52.0, 2.590, -314.0),
	Vector3(52.0, 2.570, -297.5),
	Vector3(62.0, 2.570, -297.5),
	Vector3(74.0, 2.585, -302.0),
	Vector3(96.0, 2.585, -302.0),
]

## Grand scenic Southwest mainland supply corridor at Y = 195m (every leg >= 1.45*R_min -> zero waypoint trapping!)
const MAINLAND_ARC_PTS: Array[Vector3] = [
	Vector3(1400.0, 195.0, -326.0),
	Vector3(2850.0, 195.0, 620.0),
	Vector3(2600.0, 195.0, 2250.0),
	Vector3(1050.0, 195.0, 3150.0),
	Vector3(-950.0, 195.0, 3050.0),
	Vector3(-2650.0, 180.0, 2150.0),
	Vector3(-3400.0, 145.0, 650.0),
	Vector3(-3100.0, 118.0, -326.0),
	Vector3(-1700.0, 102.0, -326.0),
]

const HOLD_ORBIT_ALT_Y: float = 145.0
const HOLD_ORBIT_CENTER := Vector3(-1580.0, 145.0, -740.0) # South edge Z = -360, 100% clear of RWY 09 centerline!
const HOLD_ORBIT_RADIUS: float = 380.0
const PARKED_OBS_CAM_LOCAL := Vector3(13.0, 6.2, -21.0)
const PARKED_OBS_FOCUS_LOCAL := Vector3(0.0, 3.6, 0.0)

var _aircraft_root: Node3D = null
var _model_root: Node3D = null
var _hull_collider_data: Dictionary = {}
var _prop_left: Node3D = null
var _prop_right: Node3D = null
var _gear_root: Node3D = null
var _strobe_mat: StandardMaterial3D = null
var _landing_beam: MeshInstance3D = null
var _rear_ramp_pivot: Node3D = null
var _cockpit_cam_local: Vector3 = Vector3(0.0, 3.48, -10.35)
var _tail_cam_local: Vector3 = Vector3(0.0, 10.60, 25.50)
var _obs_parked_blend: float = 1.0

var _game_state: Node = null
var _atc: AirfieldATCController = null
var _expansion: AirfieldExpansionBuilder = null
var _living_ai: Node = null
var _crew_mount: VehicleCrewVisualMount = null

var _phase: Phase = Phase.PARKED_STAND1
var _phase_t: float = 0.0
var _sub_stage: int = 0
var _wp_idx: int = 0
var _speed: float = 0.0
var _prop_rpm_norm: float = 0.12
var _cur_yaw: float = STAND1_YAW
var _cur_pitch: float = 0.0
var _cur_roll: float = 0.0
var _ramp_angle: float = RAMP_OPEN_RAD
var _gear_deploy_t: float = 1.0
var _anim_t: float = 0.0

var _is_medevac: bool = false
var _has_takeoff_clearance: bool = false
var _has_landing_clearance: bool = false
var _waiting_atc: bool = false
var _holding_for_landing: bool = false
var _hold_orbit_angle: float = 0.0
var _inbound_announced: bool = false
var _clearance_retry_t: float = 0.0
var _queue_hb_t: float = 0.0
var _telem_accum: float = 0.0
var _touchdown_pitch_rad: float = 0.0
var _rwy_turn_stage: int = 0
var _rwy_turn_phi: float = 0.0
var _rwy_turn_start: Vector3 = Vector3.ZERO

var _last_morning_sortie_day: int = -1
var _last_afternoon_sortie_day: int = -1


func _ready() -> void:
	add_to_group("c295_transport")
	add_to_group("c295_aircraft")
	add_to_group("airfield_aircraft")
	_game_state = get_node_or_null("/root/GameState")
	_build_aircraft_visuals()
	_aircraft_root.position = STAND1_POS
	_cur_yaw = STAND1_YAW
	_ramp_angle = RAMP_OPEN_RAD
	_gear_deploy_t = 1.0
	_apply_aircraft_pose()
	_apply_ramp_and_gear(0.0, true)


func _exit_tree() -> void:
	if _atc != null and is_instance_valid(_atc):
		_atc.set_aircraft_landing_state(AIRCRAFT_ID, false, false)
		_atc.release_runway(CALLSIGN)
	if _expansion != null and is_instance_valid(_expansion) and _expansion.has_method("set_stand1_marshaller_waving"):
		_expansion.set_stand1_marshaller_waving(false)
	_atc = null
	_expansion = null
	_game_state = null
	_aircraft_root = null
	_model_root = null
	AircraftColliderUtils.clear_compound_ref(_hull_collider_data)
	_prop_left = null
	_prop_right = null
	_gear_root = null
	_strobe_mat = null
	_landing_beam = null
	_rear_ramp_pivot = null
	_crew_mount = null
	_living_ai = null


func bind_living_ai(living_ai: Node) -> void:
	_living_ai = living_ai
	if _crew_mount != null and is_instance_valid(_crew_mount):
		_crew_mount.bind_living_ai(living_ai)


# ==============================================================================
# WORLD BINDING & PUBLIC COMMAND API
# ==============================================================================

func set_world_refs(atc: AirfieldATCController, expansion: AirfieldExpansionBuilder) -> void:
	_atc = atc
	_expansion = expansion
	if _atc != null:
		_atc.register_aircraft(AIRCRAFT_ID, {
			"callsign": CALLSIGN,
			"short_callsign": "C-295M",
			"role": "MILITARY",
			"schedule": "07:30/14:30",
			"mission_vi": "VẬN TẢI ĐẤT LIỀN",
			"stand_id": "STAND-1",
			"phase_vi": get_flight_phase(),
			"pos": get_aircraft_world_pos(),
			"alt_m": maxf(get_aircraft_world_pos().y - RWY_Y, 0.0),
			"speed_kmh": get_airspeed_kmh(),
			"knots": get_airspeed_knots(),
			"node_ref": self,
		})
		_push_atc_telemetry()
	if _expansion != null:
		_expansion.set_stand1_service_active(_phase == Phase.PARKED_STAND1 or _phase == Phase.CARGO_DELIVERED)
		_sync_stand1_marshaller_waving()


func set_atc_controller(atc: AirfieldATCController) -> void:
	set_world_refs(atc, _expansion)


func dispatch_supply_flight(is_medevac: bool = false, emit_radio: bool = true) -> bool:
	var storm_hold := (_atc != null and _atc.airspace_mode == AirfieldATCController.MODE_STORM_HOLD) or (_game_state != null and float(_game_state.get("storm_factor")) > 0.60)
	if storm_hold:
		if emit_radio:
			radio_announced.emit("[C-295M 8901] Tạm hoãn cất cánh: Không phận đang TẠM HOÃN DO BÃO (STOP BAR ĐỎ).")
		return false
	if _phase != Phase.PARKED_STAND1:
		if emit_radio:
			radio_announced.emit("[C-295M 8901] Đang thực hiện nhiệm vụ (%s)." % get_flight_phase())
		return false

	_is_medevac = is_medevac
	_has_takeoff_clearance = false
	_has_landing_clearance = false
	_waiting_atc = false
	_holding_for_landing = false
	_inbound_announced = false
	_clearance_retry_t = 0.0
	_queue_hb_t = 0.0
	_sync_atc_mission_label()
	_set_phase(Phase.CLOSE_RAMP_START)
	if emit_radio:
		if _is_medevac:
			radio_announced.emit("[C-295M 8901] Nhận lệnh CẤP CỨU MEDEVAC KHẨN -> Đóng cửa sau, khởi động 2 động cơ PW127G!")
		else:
			radio_announced.emit("[C-295M 8901] Nhận lệnh bay VẬN TẢI ĐẤT LIỀN -> Đóng cửa khoang hàng, chuẩn bị lăn ra ĐB 09!")
	return true


func dispatch_medevac_flight(emit_radio: bool = true) -> bool:
	if _phase == Phase.PARKED_STAND1:
		return dispatch_supply_flight(true, emit_radio)
	if _phase == Phase.CARGO_DELIVERED:
		var storm_hold_m := (_atc != null and _atc.airspace_mode == AirfieldATCController.MODE_STORM_HOLD) or (_game_state != null and float(_game_state.get("storm_factor")) > 0.60)
		if storm_hold_m:
			if emit_radio:
				radio_announced.emit("[C-295M 8901] Tạm hoãn cất cánh MEDEVAC: Không phận đang TẠM HOÃN DO BÃO (STOP BAR ĐỎ).")
			return false
		_is_medevac = true
		_has_takeoff_clearance = false
		_has_landing_clearance = false
		_waiting_atc = false
		_holding_for_landing = false
		_inbound_announced = false
		_clearance_retry_t = 0.0
		_queue_hb_t = 0.0
		_sync_atc_mission_label()
		_set_phase(Phase.CLOSE_RAMP_START)
		if emit_radio:
			radio_announced.emit("[C-295M 8901] Nhận lệnh CẤP CỨU MEDEVAC KHẨN -> Đóng cửa sau, khởi động 2 động cơ PW127G!")
		return true

	# Already in an active sortie -> immediately flag priority MEDEVAC mission & sync ATC FIDS/phase label
	_is_medevac = true
	_sync_atc_mission_label()
	_push_atc_telemetry()
	flight_phase_changed.emit(get_flight_phase())
	if emit_radio:
		radio_announced.emit("[C-295M 8901] Đã chuyển chế độ ưu tiên CẤP CỨU MEDEVAC khẩn trên hành trình (%s)!" % get_flight_phase())
	return true


func force_recon_sortie() -> bool:
	return dispatch_supply_flight(false, false)


func reset_for_new_game() -> void:
	if _atc != null and is_instance_valid(_atc):
		_atc.set_aircraft_landing_state(AIRCRAFT_ID, false, false)
		_atc.release_runway(CALLSIGN)
	_is_medevac = false
	_has_takeoff_clearance = false
	_has_landing_clearance = false
	_waiting_atc = false
	_holding_for_landing = false
	_hold_orbit_angle = 0.0
	_inbound_announced = false
	_clearance_retry_t = 0.0
	_queue_hb_t = 0.0
	_telem_accum = 0.0
	_last_morning_sortie_day = -1
	_last_afternoon_sortie_day = -1
	_speed = 0.0
	_prop_rpm_norm = 0.12
	_cur_yaw = STAND1_YAW
	_cur_pitch = 0.0
	_cur_roll = 0.0
	_obs_parked_blend = 1.0
	_phase = Phase.PARKED_STAND1
	_phase_t = 0.0
	_sub_stage = 0
	_wp_idx = 0
	if _aircraft_root != null:
		_aircraft_root.position = STAND1_POS
	AircraftColliderUtils.set_compound_enabled(_hull_collider_data, true)
	if _landing_beam != null:
		_landing_beam.visible = false
	_apply_aircraft_pose()
	_apply_ramp_and_gear(0.0, true)
	if _expansion != null and is_instance_valid(_expansion):
		_expansion.set_stand1_service_active(true)
		_sync_stand1_marshaller_waving()
	_sync_atc_mission_label()
	_push_atc_telemetry()
	flight_phase_changed.emit(get_flight_phase())


func get_aircraft_world_pos() -> Vector3:
	return _aircraft_root.global_position if _aircraft_root != null else global_position


func _is_held_by_commander() -> bool:
	return _atc != null and is_instance_valid(_atc) and _atc.is_aircraft_held(CALLSIGN)


func get_flight_phase() -> String:
	var held_cmd := _is_held_by_commander()
	match _phase:
		Phase.PARKED_STAND1:
			if held_cmd:
				return "Chờ lệnh Thủ trưởng (HOLD)"
			if _atc != null and _atc.airspace_mode == AirfieldATCController.MODE_STORM_HOLD:
				return "Chờ hết bão (Stand 1)"
			return "Đậu sân đỗ S1 (Mở cửa hàng)"
		Phase.CLOSE_RAMP_START:
			return "Khởi động & đóng cửa khoang"
		Phase.TAXI_OUT_RWY09:
			return "Lăn từ Stand 1 ra ĐB 09"
		Phase.HOLD_SHORT:
			if _waiting_atc or not _has_takeoff_clearance:
				return "Chờ lệnh Thủ trưởng (HOLD)" if held_cmd else "Chờ huấn lệnh ATC ĐB 09"
			return "Lăn ngược ĐB 09 chuẩn bị cất cánh" if _sub_stage < 2 else "Tăng lực cất cánh ĐB 09"
		Phase.TAKEOFF_ROLL:
			return "Chạy đà cất cánh ĐB 09"
		Phase.MAINLAND_CLIMB_OUT:
			if _holding_for_landing:
				return "Chờ lệnh Thủ trưởng (HOLD)" if held_cmd else "Bay chờ huấn lệnh hạ cánh 09"
			if _is_medevac:
				return "Bay cấp cứu MEDEVAC đất liền"
			return "Bay tiếp tế hành lang đất liền"
		Phase.MAINLAND_INBOUND_APPROACH:
			return "Tiếp cận hạ cánh ĐB 09 (PAPI)"
		Phase.LANDING_ROLLOUT:
			return "Tiếp đất giảm tốc ĐB 09"
		Phase.TAXI_IN_STAND1:
			return "Lăn đường lăn Đông về Stand 1"
		Phase.CARGO_DELIVERED:
			return "Bốc dỡ hàng tiếp tế & cấp cứu" if _is_medevac else "Bốc dỡ hàng tiếp tế đất liền"
	return "C-295M 8901"


func get_airspeed_kmh() -> float:
	return _speed * GameState.MPS_TO_KMH


func get_airspeed_knots() -> float:
	return get_airspeed_kmh() / 1.852


func is_airborne() -> bool:
	return (
		_phase == Phase.MAINLAND_CLIMB_OUT
		or _phase == Phase.MAINLAND_INBOUND_APPROACH
		or (_phase == Phase.TAKEOFF_ROLL and _aircraft_root != null and _aircraft_root.position.y > RWY_Y + 1.5)
	)


func is_medevac_mission() -> bool:
	return _is_medevac


func get_observer_camera_transform(mode: String = "tail") -> Transform3D:
	if _aircraft_root == null:
		return Transform3D.IDENTITY
	var xf := _aircraft_root.global_transform
	var basis_ortho := xf.basis.orthonormalized()
	var origin := xf.origin
	if mode == "cockpit":
		var cam_pos := origin + basis_ortho * _cockpit_cam_local
		var target := origin + basis_ortho * (_cockpit_cam_local + Vector3(0.0, -1.2, -65.0))
		var up_v := Vector3.UP.lerp(basis_ortho.y, 0.35).normalized()
		if up_v.length_squared() < 0.001:
			up_v = Vector3.UP
		var look_dir := (target - cam_pos).normalized()
		return Transform3D(Basis.looking_at(look_dir, up_v), cam_pos)

	# Default: unobstructed North front 3/4 view when parked/stationary at Stand 1, smoothly arcing to tail chase when rolling/airborne
	var s := _obs_parked_blend * _obs_parked_blend * (3.0 - 2.0 * _obs_parked_blend)
	var arc_x := sin(s * PI) * 14.0
	var local_cam := _tail_cam_local.lerp(PARKED_OBS_CAM_LOCAL, s) + Vector3(arc_x, 0.0, 0.0)
	var local_focus := Vector3(0.0, 3.2, -4.0).lerp(PARKED_OBS_FOCUS_LOCAL, s)
	var tail_pos := origin + basis_ortho * local_cam
	tail_pos.y = maxf(tail_pos.y, 5.0)
	var focus_pt := origin + basis_ortho * local_focus
	var chase_dir := (focus_pt - tail_pos).normalized()
	return Transform3D(Basis.looking_at(chase_dir, Vector3.UP), tail_pos)


# ==============================================================================
# MAIN FLIGHT LOOP (ZERO PER-FRAME ALLOCATIONS)
# ==============================================================================

func _process(delta: float) -> void:
	var dt := minf(delta, 0.05)
	_anim_t += dt
	_phase_t += dt

	if _phase == Phase.PARKED_STAND1:
		_check_automatic_daily_schedule()

	match _phase:
		Phase.PARKED_STAND1:
			_tick_parked_stand1(dt)
		Phase.CLOSE_RAMP_START:
			_tick_close_ramp_start(dt)
		Phase.TAXI_OUT_RWY09:
			_tick_taxi_out_rwy09(dt)
		Phase.HOLD_SHORT:
			_tick_hold_short(dt)
		Phase.TAKEOFF_ROLL:
			_tick_takeoff_roll(dt)
		Phase.MAINLAND_CLIMB_OUT:
			_tick_mainland_climb_out(dt)
		Phase.MAINLAND_INBOUND_APPROACH:
			_tick_mainland_inbound_approach(dt)
		Phase.LANDING_ROLLOUT:
			_tick_landing_rollout(dt)
		Phase.TAXI_IN_STAND1:
			_tick_taxi_in_stand1(dt)
		Phase.CARGO_DELIVERED:
			_tick_cargo_delivered(dt)

	_apply_aircraft_pose()
	_sync_compound_collider()
	_apply_ramp_and_gear(dt, false)
	_update_props_and_lights(dt)

	if _crew_mount != null and is_instance_valid(_crew_mount):
		var vp := get_viewport()
		var cam := vp.get_camera_3d() if vp != null else null
		var obs_pos: Vector3 = cam.global_position if cam != null else Vector3.ZERO
		_crew_mount.sync_tick(dt, obs_pos)

	var want_parked := 1.0 if (
		(_phase == Phase.PARKED_STAND1 or _phase == Phase.CLOSE_RAMP_START or _phase == Phase.CARGO_DELIVERED)
		and _speed < 0.25
	) else 0.0
	_obs_parked_blend = move_toward(_obs_parked_blend, want_parked, dt * 0.85)

	_telem_accum += dt
	if _telem_accum >= 0.25:
		_telem_accum = 0.0
		_push_atc_telemetry()


func _is_cinematic_playing() -> bool:
	return _game_state != null and bool(_game_state.get("cinematic_playing"))


func _check_automatic_daily_schedule() -> void:
	if _game_state == null or _is_cinematic_playing():
		return
	if _atc != null and _atc.airspace_mode == AirfieldATCController.MODE_STORM_HOLD:
		return
	if _is_held_by_commander():
		return
	var tod: float = float(_game_state.get("time_of_day"))
	var day: int = int(_game_state.get("day_count"))
	# Morning mainland supply flight: 07:30 (7.50 .. 7.75)
	if tod >= 7.50 and tod < 7.75 and _last_morning_sortie_day != day:
		_last_morning_sortie_day = day
		dispatch_supply_flight(false)
	# Afternoon mainland supply flight: 14:30 (14.50 .. 14.75)
	elif tod >= 14.50 and tod < 14.75 and _last_afternoon_sortie_day != day:
		_last_afternoon_sortie_day = day
		dispatch_supply_flight(false)


func _set_phase(next_phase: Phase) -> void:
	_phase = next_phase
	_phase_t = 0.0
	_sub_stage = 0
	_wp_idx = 0

	_sync_compound_collider()

	if _expansion != null:
		var service_on := (_phase == Phase.PARKED_STAND1 or _phase == Phase.CARGO_DELIVERED)
		_expansion.set_stand1_service_active(service_on)
		_sync_stand1_marshaller_waving()

	if _atc != null:
		if next_phase == Phase.MAINLAND_INBOUND_APPROACH:
			_atc.set_aircraft_landing_state(AIRCRAFT_ID, true, false)
		else:
			_atc.set_aircraft_landing_state(AIRCRAFT_ID, false, false)

		if next_phase == Phase.MAINLAND_CLIMB_OUT and _has_takeoff_clearance:
			_has_takeoff_clearance = false
			_atc.release_runway(CALLSIGN)
		elif next_phase == Phase.PARKED_STAND1 or next_phase == Phase.CARGO_DELIVERED:
			_waiting_atc = false
			_holding_for_landing = false
			if _has_takeoff_clearance or _has_landing_clearance:
				_has_takeoff_clearance = false
				_has_landing_clearance = false
				_atc.release_runway(CALLSIGN)

	if next_phase == Phase.HOLD_SHORT:
		_rwy_turn_stage = 0
		_rwy_turn_phi = 0.0
		_queue_hb_t = 0.0
	elif next_phase == Phase.LANDING_ROLLOUT:
		_touchdown_pitch_rad = maxf(_cur_pitch, deg_to_rad(5.5))

	if next_phase == Phase.CARGO_DELIVERED:
		_award_mainland_cargo_delivery()

	_push_atc_telemetry()
	flight_phase_changed.emit(get_flight_phase())


func _sync_stand1_marshaller_waving() -> void:
	if _expansion == null or not is_instance_valid(_expansion) or not _expansion.has_method("set_stand1_marshaller_waving"):
		return
	var waving := (
		_phase == Phase.CLOSE_RAMP_START
		or _phase == Phase.TAXI_OUT_RWY09
		or _phase == Phase.LANDING_ROLLOUT
		or _phase == Phase.TAXI_IN_STAND1
	)
	_expansion.set_stand1_marshaller_waving(waving)


func _sync_atc_mission_label() -> void:
	if _atc == null or not is_instance_valid(_atc):
		return
	_atc.register_aircraft(AIRCRAFT_ID, {
		"callsign": CALLSIGN,
		"short_callsign": "C-295M",
		"role": "MILITARY",
		"schedule": "KHẨN MEDEVAC" if _is_medevac else "07:30/14:30",
		"mission_vi": "CẤP CỨU MEDEVAC" if _is_medevac else "VẬN TẢI ĐẤT LIỀN",
		"stand_id": "STAND-1" if (_phase == Phase.PARKED_STAND1 or _phase == Phase.CLOSE_RAMP_START or _phase == Phase.CARGO_DELIVERED) else "AIR",
		"phase_vi": get_flight_phase(),
		"pos": get_aircraft_world_pos(),
		"alt_m": maxf(get_aircraft_world_pos().y - RWY_Y, 0.0),
		"speed_kmh": get_airspeed_kmh(),
		"knots": get_airspeed_knots(),
		"node_ref": self,
	})


func _push_atc_telemetry() -> void:
	if _atc == null or _aircraft_root == null:
		return
	var pos := _aircraft_root.global_position
	var alt_m := maxf(pos.y - RWY_Y, 0.0)
	var stand := "AIR"
	if _phase == Phase.PARKED_STAND1 or _phase == Phase.CLOSE_RAMP_START or _phase == Phase.CARGO_DELIVERED:
		stand = "STAND-1"
	elif _phase == Phase.TAXI_OUT_RWY09 or _phase == Phase.TAXI_IN_STAND1:
		stand = "TWY-E"
	elif _phase == Phase.HOLD_SHORT:
		stand = "TWY-E" if not _has_takeoff_clearance else "RWY-09"
	elif _phase == Phase.TAKEOFF_ROLL or _phase == Phase.LANDING_ROLLOUT:
		stand = "RWY-09"
	_atc.update_aircraft_status(AIRCRAFT_ID, get_flight_phase(), stand, pos, alt_m, get_airspeed_knots(), get_airspeed_kmh())
	# Periodically refresh active runway lock while genuinely progressing on/approaching RWY 09
	if (_has_takeoff_clearance or _has_landing_clearance) and not _waiting_atc:
		var progressing := (
			_phase == Phase.TAKEOFF_ROLL
			or _phase == Phase.MAINLAND_INBOUND_APPROACH
			or _phase == Phase.LANDING_ROLLOUT
			or (_phase == Phase.HOLD_SHORT and _sub_stage == 1 and _speed > 0.35)
			or (_phase == Phase.HOLD_SHORT and _sub_stage == 2 and _phase_t < LINEUP_SPOOL_SEC + 2.0)
			or (_phase == Phase.TAXI_IN_STAND1 and _speed > 0.35)
		)
		if progressing:
			_atc.refresh_runway_lock(CALLSIGN)


# ==============================================================================
# 10 FLIGHT PHASE HANDLERS
# ==============================================================================

func _tick_parked_stand1(dt: float) -> void:
	_speed = 0.0
	_aircraft_root.position = STAND1_POS
	_cur_yaw = lerp_angle(_cur_yaw, STAND1_YAW, clampf(dt * 3.2, 0.0, 1.0))
	_cur_pitch = lerpf(_cur_pitch, 0.0, clampf(dt * 4.0, 0.0, 1.0))
	_cur_roll = lerpf(_cur_roll, 0.0, clampf(dt * 4.0, 0.0, 1.0))
	_prop_rpm_norm = move_toward(_prop_rpm_norm, 0.12, dt * 0.24)


func _tick_close_ramp_start(dt: float) -> void:
	_speed = 0.0
	_aircraft_root.position = STAND1_POS
	_cur_yaw = lerp_angle(_cur_yaw, STAND1_YAW, clampf(dt * 3.5, 0.0, 1.0))
	_cur_pitch = lerpf(_cur_pitch, 0.0, clampf(dt * 4.0, 0.0, 1.0))
	_cur_roll = lerpf(_cur_roll, 0.0, clampf(dt * 4.0, 0.0, 1.0))
	if _is_cinematic_playing():
		_phase_t = maxf(_phase_t - dt, 0.0)
		_prop_rpm_norm = move_toward(_prop_rpm_norm, 0.18, dt * 0.25)
		return
	# Spool twin 6-blade PW127G props smoothly as GSE retracts and rear ramp closes
	var target_rpm := clampf(0.18 + (_phase_t / RAMP_PREP_DURATION_SEC) * 0.50, 0.18, 0.68)
	_prop_rpm_norm = move_toward(_prop_rpm_norm, target_rpm, dt * 0.32)
	if _phase_t >= RAMP_PREP_DURATION_SEC and _ramp_angle <= 0.02:
		_set_phase(Phase.TAXI_OUT_RWY09)


func _tick_taxi_out_rwy09(dt: float) -> void:
	if _is_cinematic_playing():
		_phase_t = maxf(_phase_t - dt, 0.0)
		_speed = move_toward(_speed, 0.0, dt * 4.5)
		_prop_rpm_norm = move_toward(_prop_rpm_norm, 0.32, dt * 0.25)
		return
	_prop_rpm_norm = move_toward(_prop_rpm_norm, 0.66, dt * 0.30)

	# Sub-stage 0: Pure-tangent 2-stage departure from Stand 1 (0 deg sideways crab!)
	# Stage A (u < 0.36): Straight reverse 3.5m South along fuselage axis (90,-296) -> (90,-292.5), clearing Docking Pole.
	# Stage B (u >= 0.36): Forward nose-guided left circular arc R = 7.5m, yaw 0 -> +PI/2 -> (82.5, 2.585, -300.0) facing West!
	if _sub_stage == 0:
		var u := clampf(_phase_t / PUSHBACK_DURATION_SEC, 0.0, 1.0)
		var prev_pos := _aircraft_root.position
		var cx: float
		var cz: float
		if u < 0.36:
			var t1 := u / 0.36
			var s1 := t1 * t1 * (3.0 - 2.0 * t1)
			cx = STAND1_POS.x
			cz = lerpf(STAND1_POS.z, -292.5, s1)
			_cur_yaw = lerp_angle(_cur_yaw, 0.0, clampf(dt * 4.0, 0.0, 1.0))
		else:
			var t2 := (u - 0.36) / 0.64
			var s2 := t2 * t2 * (3.0 - 2.0 * t2)
			var arc_yaw := s2 * (PI * 0.5)
			_cur_yaw = arc_yaw
			cx = STAND1_POS.x - 7.5 * (1.0 - cos(arc_yaw))
			cz = -292.5 - 7.5 * sin(arc_yaw)
		var next_pos := Vector3(cx, APRON_Y, cz)
		_speed = prev_pos.distance_to(next_pos) / maxf(dt, 0.001)
		_aircraft_root.position = next_pos
		_cur_pitch = lerpf(_cur_pitch, 0.0, clampf(dt * 5.0, 0.0, 1.0))
		_cur_roll = lerpf(_cur_roll, 0.0, clampf(dt * 5.0, 0.0, 1.0))
		if u >= 1.0:
			_sub_stage = 1
			_wp_idx = 0
		return

	# Sub-stage 1: Taxi West cleanly through verified corridor to East Taxiway Hold-Short (52, -300.5)
	var finished := _follow_ground_waypoints(TAXI_OUT_CORRIDOR, TAXI_MAX_SPEED_MPS, TAXI_TURN_RATE_RAD_S, dt)
	if finished:
		_set_phase(Phase.HOLD_SHORT)


func _tick_hold_short(dt: float) -> void:
	if _is_cinematic_playing():
		_phase_t = maxf(_phase_t - dt, 0.0)
		_speed = move_toward(_speed, 0.0, dt * 4.5)
		_prop_rpm_norm = move_toward(_prop_rpm_norm, 0.36, dt * 0.25)
		return
	# Sub-stage 0: Stop smoothly behind East Hold-Short Stop Bar (Z = -311.25) and wait for ATC Runway 09 clearance
	if _sub_stage == 0:
		_speed = move_toward(_speed, 0.0, dt * 3.8)
		var hp := _aircraft_root.position
		hp.x = lerpf(hp.x - sin(_cur_yaw) * _speed * dt, EAST_HOLD_SHORT.x, clampf(dt * 1.6, 0.0, 1.0))
		hp.z = maxf(hp.z - cos(_cur_yaw) * _speed * dt, EAST_HOLD_SHORT.z)
		hp.y = lerpf(hp.y, EAST_HOLD_SHORT.y, clampf(dt * 4.0, 0.0, 1.0))
		_aircraft_root.position = hp
		var hy_err := angle_difference(_cur_yaw, 0.0)
		_cur_yaw = wrapf(_cur_yaw + clampf(hy_err, -TAXI_TURN_RATE_RAD_S * dt, TAXI_TURN_RATE_RAD_S * dt), -PI, PI)
		_cur_pitch = lerpf(_cur_pitch, 0.0, clampf(dt * 4.5, 0.0, 1.0))
		_cur_roll = lerpf(_cur_roll, 0.0, clampf(dt * 4.5, 0.0, 1.0))
		_prop_rpm_norm = move_toward(_prop_rpm_norm, 0.56, dt * 0.25)

		if _atc == null:
			_has_takeoff_clearance = true
			_waiting_atc = false
			_sub_stage = 1
			_wp_idx = 0
			return

		if not _has_takeoff_clearance:
			if _atc.has_method("register_waiting_queue"):
				_queue_hb_t -= dt
				if _queue_hb_t <= 0.0:
					_queue_hb_t = 2.0
					_atc.call("register_waiting_queue", CALLSIGN, "runway", "takeoff", 1)
			if _is_held_by_commander():
				var was_waiting_h := _waiting_atc
				_waiting_atc = true
				if not was_waiting_h:
					flight_phase_changed.emit(get_flight_phase())
				return
			_clearance_retry_t -= dt
			if _clearance_retry_t <= 0.0:
				_clearance_retry_t = 1.0
				if _atc.request_takeoff_clearance(CALLSIGN):
					_has_takeoff_clearance = true
					_waiting_atc = false
					_queue_hb_t = 0.0
					_sub_stage = 1
					_wp_idx = 0
					_push_atc_telemetry()
					flight_phase_changed.emit(get_flight_phase())
				else:
					var was_waiting := _waiting_atc
					_waiting_atc = true
					if not was_waiting:
						flight_phase_changed.emit(get_flight_phase())
		else:
			_waiting_atc = false
			_sub_stage = 1
			_wp_idx = 0
		return

	# Sub-stage 1: Enter Runway 09/27, back-taxi West to (-152, -327), and execute tight R=1.0m 180-deg pivot!
	# Center strictly stays X >= -153.5 & Z in [-327..-325] -> nose >= -164.2 (clears -170) & wingtips clear -339.2 & -312.8!
	if _sub_stage == 1:
		_prop_rpm_norm = move_toward(_prop_rpm_norm, 0.72, dt * 0.30)
		if _rwy_turn_stage == 0:
			var finished := _follow_ground_waypoints(BACK_TAXI_RWY09_PTS, TAXI_MAX_SPEED_MPS + 0.4, TAXI_TURN_RATE_RAD_S, dt)
			if finished:
				_rwy_turn_stage = 1
				_rwy_turn_phi = 0.0
				_rwy_turn_start = _aircraft_root.position
			return
		if _rwy_turn_stage == 1:
			var w_err := angle_difference(_cur_yaw, PI * 0.5)
			_cur_yaw = wrapf(_cur_yaw + clampf(w_err, -TAXI_TURN_RATE_RAD_S * dt, TAXI_TURN_RATE_RAD_S * dt), -PI, PI)
			_speed = move_toward(_speed, 0.0, 3.8 * dt)
			var p1 := _aircraft_root.position
			p1.x = maxf(p1.x - sin(_cur_yaw) * _speed * dt, -153.5)
			p1.z = clampf(lerpf(p1.z, RWY_Z - RWY_TURN_RADIUS_M, clampf(dt * 2.5, 0.0, 1.0)), RWY_Z - 1.2, RWY_Z + 1.2)
			p1.y = RWY_Y
			_aircraft_root.position = p1
			if absf(w_err) <= 0.05 and _speed <= 0.6:
				_rwy_turn_start = p1
				_rwy_turn_phi = 0.0
				_rwy_turn_stage = 2
			return
		if _rwy_turn_stage == 2:
			_rwy_turn_phi = minf(_rwy_turn_phi + TAXI_TURN_RATE_RAD_S * dt, PI)
			_cur_yaw = wrapf(PI * 0.5 + _rwy_turn_phi, -PI, PI)
			var tx := _rwy_turn_start.x - RWY_TURN_RADIUS_M * sin(_rwy_turn_phi)
			var tz := _rwy_turn_start.z + RWY_TURN_RADIUS_M * (1.0 - cos(_rwy_turn_phi))
			_speed = RWY_TURN_RADIUS_M * TAXI_TURN_RATE_RAD_S
			_aircraft_root.position = Vector3(tx, RWY_Y, tz)
			_cur_pitch = lerpf(_cur_pitch, 0.0, clampf(dt * 5.0, 0.0, 1.0))
			_cur_roll = lerpf(_cur_roll, 0.0, clampf(dt * 5.0, 0.0, 1.0))
			if _rwy_turn_phi >= PI - 0.001:
				_rwy_turn_stage = 3
			return
		# Stage 3: Roll smoothly 4m East onto dead-center RWY 09 lineup (-148, -326)
		var p3 := _aircraft_root.position
		if p3.x >= RWY09_THRESH.x - 0.5:
			_sub_stage = 2
			_phase_t = 0.0
			flight_phase_changed.emit(get_flight_phase())
			return
		var to3 := RWY09_THRESH - p3
		var y3 := atan2(-to3.x, -to3.z)
		var e3 := angle_difference(_cur_yaw, y3)
		_cur_yaw = wrapf(_cur_yaw + clampf(e3, -TAXI_TURN_RATE_RAD_S * dt, TAXI_TURN_RATE_RAD_S * dt), -PI, PI)
		_speed = move_toward(_speed, 2.2, 3.6 * dt)
		p3.x += -sin(_cur_yaw) * _speed * dt
		p3.z += -cos(_cur_yaw) * _speed * dt
		p3.y = RWY_Y
		_aircraft_root.position = p3
		return

	# Sub-stage 2: Line up smoothly straight East along Runway 09 & spool takeoff power (0 teleport snap!)
	_speed = move_toward(_speed, 0.0, dt * 3.5)
	var lp := _aircraft_root.position
	lp.x += -sin(_cur_yaw) * _speed * dt
	lp.z = lerpf(lp.z - cos(_cur_yaw) * _speed * dt, RWY_Z, clampf(dt * 2.0, 0.0, 1.0))
	lp.y = lerpf(lp.y, RWY_Y, clampf(dt * 4.0, 0.0, 1.0))
	_aircraft_root.position = lp
	var ly_err := angle_difference(_cur_yaw, -PI * 0.5)
	_cur_yaw = wrapf(_cur_yaw + clampf(ly_err, -TAXI_TURN_RATE_RAD_S * dt, TAXI_TURN_RATE_RAD_S * dt), -PI, PI)
	_cur_pitch = lerpf(_cur_pitch, 0.0, clampf(dt * 4.5, 0.0, 1.0))
	_cur_roll = lerpf(_cur_roll, 0.0, clampf(dt * 4.5, 0.0, 1.0))
	_prop_rpm_norm = move_toward(_prop_rpm_norm, 1.0, dt * 0.35)
	if _phase_t >= LINEUP_SPOOL_SEC and absf(ly_err) <= 0.04 and _speed <= 0.25:
		_set_phase(Phase.TAKEOFF_ROLL)


func _tick_takeoff_roll(dt: float) -> void:
	_prop_rpm_norm = 1.0
	# Smooth 2.2s thrust spool ramp -> real accel ~4.48 m/s^2 tapering gently with aero drag (~226-238m of 328m RWY 09!)
	var spool := clampf(_phase_t / TAKEOFF_SPOOL_SEC, 0.0, 1.0)
	var thrust_accel := 4.48 * lerpf(0.18, 1.0, spool * spool * (3.0 - 2.0 * spool))
	var aero_drag := 0.00062 * _speed * _speed
	var net_accel := maxf(thrust_accel - aero_drag, 0.7)
	_speed = minf(_speed + net_accel * dt, 62.0)

	var pos := _aircraft_root.position
	_cur_yaw = lerp_angle(_cur_yaw, -PI * 0.5, clampf(dt * 3.4, 0.0, 1.0))
	_cur_roll = lerpf(_cur_roll, 0.0, clampf(dt * 4.5, 0.0, 1.0))

	# Single clean Vr threshold (41 m/s): rotate smoothly at 3.0 deg/s to 10.2 deg AND lift off simultaneously (0 tailstrike!)
	var climb_vy := 0.0
	if _speed >= TAKEOFF_VR_MPS:
		_cur_pitch = move_toward(_cur_pitch, deg_to_rad(10.2), deg_to_rad(3.0) * dt)
		var excess_v := maxf(_speed - TAKEOFF_VR_MPS, 0.0)
		var pitch_frac := clampf(_cur_pitch / deg_to_rad(9.8), 0.0, 1.0)
		climb_vy = clampf((0.85 + excess_v * 0.78) * pitch_frac, 0.0, MAX_CLIMB_RATE_MPS)
		pos.y += climb_vy * dt
	else:
		pos.y = RWY_Y
		_cur_pitch = move_toward(_cur_pitch, 0.0, deg_to_rad(4.0) * dt)

	var horiz_spd := sqrt(maxf(_speed * _speed - climb_vy * climb_vy, 0.0))
	pos.x += -sin(_cur_yaw) * horiz_spd * dt
	pos.z = lerpf(pos.z - cos(_cur_yaw) * horiz_spd * dt, RWY_Z, clampf(dt * 3.2, 0.0, 1.0))

	_aircraft_root.position = pos
	if (pos.x >= 170.0 and pos.y >= RWY_Y + 9.0) or pos.x >= 225.0:
		_set_phase(Phase.MAINLAND_CLIMB_OUT)


func _tick_mainland_climb_out(dt: float) -> void:
	_prop_rpm_norm = 0.96
	var pos := _aircraft_root.position

	# North Holding Orbit centered (-1580, 145, -740), R = 380m (South edge Z = -360, clear of RWY 09 centerline!)
	# CCW orbit at 40.5 m/s -> physical bank ~ +23.7 deg <= 24 deg; requests ATC ONLY when turning Eastbound onto Final!
	if _holding_for_landing:
		_speed = move_toward(_speed, HOLD_SPEED_MPS, 5.5 * dt)
		var near_theta := atan2(-(pos.z - HOLD_ORBIT_CENTER.z), pos.x - HOLD_ORBIT_CENTER.x)
		_hold_orbit_angle = wrapf(near_theta + 0.48, -PI, PI)
		var tx := HOLD_ORBIT_CENTER.x + cos(_hold_orbit_angle) * HOLD_ORBIT_RADIUS
		var tz := HOLD_ORBIT_CENTER.z - sin(_hold_orbit_angle) * HOLD_ORBIT_RADIUS
		var to_h := Vector3(tx - pos.x, 0.0, tz - pos.z)
		var desired_yaw_h := atan2(-to_h.x, -to_h.z)
		var turn_h := _coordinated_turn_step(_cur_yaw, desired_yaw_h, _cur_roll, _speed, deg_to_rad(24.0), 2.8, dt)
		_cur_yaw = turn_h.x
		_cur_roll = turn_h.y

		var vy_h := clampf((HOLD_ORBIT_ALT_Y - pos.y) * 0.22, -5.5, MAX_CLIMB_RATE_MPS)
		var pitch_h := clampf(asin(clampf(vy_h / maxf(_speed, 26.0), -0.16, 0.20)), deg_to_rad(-7.0), deg_to_rad(9.0))
		_cur_pitch = lerpf(_cur_pitch, pitch_h, clampf(dt * 2.5, 0.0, 1.0))

		var vy_act_h := clampf(sin(_cur_pitch) * _speed, -6.0, MAX_CLIMB_RATE_MPS)
		var h_spd_h := sqrt(maxf(_speed * _speed - vy_act_h * vy_act_h, 0.0))
		pos.x += -sin(_cur_yaw) * h_spd_h * dt
		pos.z += -cos(_cur_yaw) * h_spd_h * dt
		pos.y = clampf(pos.y + vy_act_h * dt, HOLD_ORBIT_ALT_Y - 25.0, CRUISE_ALT_Y + 10.0)
		_aircraft_root.position = pos

		# Non-locking 2.0s waiting queue heartbeat so C-295M stays stably visible in ATC queue & keeps FIFO turn
		if _atc != null and not _has_landing_clearance and _atc.has_method("register_waiting_queue"):
			_queue_hb_t -= dt
			if _queue_hb_t <= 0.0:
				_queue_hb_t = 2.0
				_atc.call("register_waiting_queue", CALLSIGN, "runway", "landing", 1)

		_clearance_retry_t -= dt
		if _is_held_by_commander():
			return

		# Request landing clearance ONLY on Southwest/South turn-in window preparing Eastbound Final (X ~ -1960..-1540)!
		var east_align := cos(angle_difference(_cur_yaw, -PI * 0.5))
		if pos.x >= -1960.0 and pos.x <= -1540.0 and pos.z >= -620.0 and east_align > 0.35:
			if _clearance_retry_t <= 0.0:
				_clearance_retry_t = 1.0
				if _atc == null or _atc.request_landing_clearance(CALLSIGN):
					_has_landing_clearance = true
					_holding_for_landing = false
					_queue_hb_t = 0.0
					_set_phase(Phase.MAINLAND_INBOUND_APPROACH)
		return

	if _wp_idx >= MAINLAND_ARC_PTS.size():
		_try_enter_final_approach()
		return

	# Cruise smoothly along mainland arc, decelerating on base leg to match coordinated turn radius onto Final
	var target_spd := 52.0 if _wp_idx >= MAINLAND_ARC_PTS.size() - 2 else (60.0 if _wp_idx == MAINLAND_ARC_PTS.size() - 3 else CRUISE_SPEED_MPS)
	_speed = move_toward(_speed, target_spd, 6.5 * dt)

	var target := MAINLAND_ARC_PTS[_wp_idx]
	var to_t := target - pos
	var r_min := (_speed * _speed) / (9.81 * tan(MAX_BANK_RAD))
	var pass_rad := 145.0 if _wp_idx < MAINLAND_ARC_PTS.size() - 2 else (110.0 if _wp_idx == MAINLAND_ARC_PTS.size() - 2 else 85.0)
	if _should_advance_air_wp(MAINLAND_ARC_PTS, _wp_idx, pos, pass_rad, r_min):
		_wp_idx += 1
		if _wp_idx == 4 and not _inbound_announced:
			_inbound_announced = true
			if _is_medevac:
				radio_announced.emit("[C-295M 8901] Đã nhận thiết bị & thuốc cấp cứu đất liền -> Đang quay về Trường Sa!")
			else:
				radio_announced.emit("[C-295M 8901] Hoàn tất bốc hàng đất liền (R > 2.4 km) -> Đang bay về tiếp cận ĐB 09!")
		if _wp_idx >= MAINLAND_ARC_PTS.size():
			_try_enter_final_approach()
			return
		target = MAINLAND_ARC_PTS[_wp_idx]
		to_t = target - pos

	var desired_yaw := atan2(-to_t.x, -to_t.z)
	var turn_res := _coordinated_turn_step(_cur_yaw, desired_yaw, _cur_roll, _speed, MAX_BANK_RAD, 2.8, dt)
	_cur_yaw = turn_res.x
	_cur_roll = turn_res.y

	# Realistic C-295M climb <= 8.5 m/s, descent <= 6.5 m/s
	var alt_err := target.y - pos.y
	var desired_vy := clampf(alt_err * 0.22, -6.5, MAX_CLIMB_RATE_MPS)
	var desired_pitch := clampf(asin(clampf(desired_vy / maxf(_speed, 26.0), -0.15, 0.20)), deg_to_rad(-7.5), deg_to_rad(10.5))
	_cur_pitch = lerpf(_cur_pitch, desired_pitch, clampf(dt * 2.4, 0.0, 1.0))

	var vy_act := clampf(sin(_cur_pitch) * _speed, -6.8, MAX_CLIMB_RATE_MPS)
	var h_spd := sqrt(maxf(_speed * _speed - vy_act * vy_act, 0.0))
	pos.x += -sin(_cur_yaw) * h_spd * dt
	pos.z += -cos(_cur_yaw) * h_spd * dt
	pos.y = clampf(pos.y + vy_act * dt, 10.0, CRUISE_ALT_Y + 15.0)
	_aircraft_root.position = pos


func _try_enter_final_approach() -> void:
	if _has_landing_clearance or _atc == null:
		_has_landing_clearance = true
		_set_phase(Phase.MAINLAND_INBOUND_APPROACH)
		return
	if not _is_held_by_commander() and _atc.request_landing_clearance(CALLSIGN):
		_has_landing_clearance = true
		_queue_hb_t = 0.0
		_set_phase(Phase.MAINLAND_INBOUND_APPROACH)
	else:
		# Runway 09/27 busy or held -> smoothly join North holding orbit at 145m (R=380m) until ATC clears landing!
		if _is_held_by_commander() and _atc.has_method("register_waiting_queue"):
			_atc.call("register_waiting_queue", CALLSIGN, "runway", "landing", 1)
		_holding_for_landing = true
		_clearance_retry_t = 0.0
		_queue_hb_t = 2.0
		var p := _aircraft_root.position
		_hold_orbit_angle = atan2(-(p.z - HOLD_ORBIT_CENTER.z), p.x - HOLD_ORBIT_CENTER.x)
		flight_phase_changed.emit(get_flight_phase())


func _tick_mainland_inbound_approach(dt: float) -> void:
	_prop_rpm_norm = 0.78
	var pos := _aircraft_root.position
	var rem_x := TOUCHDOWN_AIM_X - pos.x
	var h_agl := maxf(pos.y - RWY_Y, 0.0)
	var in_flare := (h_agl <= FLARE_START_AGL_M and pos.x >= -320.0)

	# Smooth final speed schedule: 54 m/s -> 35.0 m/s on glideslope, bleeding gently to 31.5 m/s through flare!
	var approach_t := clampf((pos.x - (-1700.0)) / (TOUCHDOWN_AIM_X - (-1700.0)), 0.0, 1.0)
	var target_spd := lerpf(54.0, 35.0, approach_t)
	if in_flare:
		var flare_u := clampf(1.0 - (h_agl / FLARE_START_AGL_M), 0.0, 1.0)
		target_spd = lerpf(35.0, 31.5, flare_u)
	_speed = move_toward(_speed, target_spd, 4.8 * dt)

	# True heading localizer alignment onto RWY 09 centerline (Z = -326.0, Eastbound -PI/2, ZERO sideways crab!)
	var z_err := RWY_Z - pos.z
	var lookahead_x := clampf(absf(z_err) * 3.6, 180.0, 420.0)
	var loc_yaw := atan2(-lookahead_x, -z_err)
	var loc_diff := clampf(angle_difference(-PI * 0.5, loc_yaw), -deg_to_rad(22.0), deg_to_rad(22.0))
	var desired_yaw := wrapf(-PI * 0.5 + loc_diff, -PI, PI)
	if h_agl < 12.0:
		_cur_roll = lerpf(_cur_roll, 0.0, clampf(dt * 4.5, 0.0, 1.0))
		var r_err := angle_difference(_cur_yaw, desired_yaw)
		_cur_yaw = wrapf(_cur_yaw + clampf(r_err, -0.22 * dt, 0.22 * dt), -PI, PI)
	else:
		var turn_res := _coordinated_turn_step(_cur_yaw, desired_yaw, _cur_roll, _speed, deg_to_rad(14.0), 3.0, dt)
		_cur_yaw = turn_res.x
		_cur_roll = turn_res.y

	# 3.60 deg glideslope (tan = 0.0629, matches calibrated PAPI-4 2W2R!) + continuous exponential flare arrest!
	var glide_y := RWY_Y + maxf(rem_x, 0.0) * GLIDE_SLOPE_TAN
	var vy_glide_nom := -_speed * GLIDE_SLOPE_TAN
	var vy_cmd := clampf(vy_glide_nom + (glide_y - pos.y) * 0.42, -5.0, 0.5)
	if in_flare:
		var flare_u := clampf(1.0 - (h_agl / FLARE_START_AGL_M), 0.0, 1.0)
		var vy_exp := -clampf(h_agl * 0.55 + 0.45, 0.45, 3.4)
		vy_cmd = maxf(vy_cmd, vy_exp)
		var flare_pitch := lerpf(deg_to_rad(1.5), deg_to_rad(6.2), flare_u * flare_u * (3.0 - 2.0 * flare_u))
		_cur_pitch = lerpf(_cur_pitch, flare_pitch, clampf(dt * 3.8, 0.0, 1.0))
	else:
		var app_pitch := deg_to_rad(1.5) + clampf((glide_y - pos.y) * 0.004, -deg_to_rad(2.5), deg_to_rad(2.5))
		_cur_pitch = lerpf(_cur_pitch, app_pitch, clampf(dt * 2.4, 0.0, 1.0))

	var horiz_spd := sqrt(maxf(_speed * _speed - vy_cmd * vy_cmd, 0.0))
	pos.x += -sin(_cur_yaw) * horiz_spd * dt
	pos.z += -cos(_cur_yaw) * horiz_spd * dt
	pos.y = maxf(pos.y + vy_cmd * dt, RWY_Y)
	_aircraft_root.position = pos

	if pos.y <= RWY_Y + 0.015 and pos.x >= -170.0:
		pos.y = RWY_Y
		_aircraft_root.position = pos
		_set_phase(Phase.LANDING_ROLLOUT)


func _tick_landing_rollout(dt: float) -> void:
	_prop_rpm_norm = move_toward(_prop_rpm_norm, 0.56, dt * 0.28)
	var pos := _aircraft_root.position

	# Smooth nosewheel derotation (+6.0 deg -> 0 deg over 2.0s)
	var derot_u := clampf(_phase_t / DEROTATE_DURATION_SEC, 0.0, 1.0)
	var derot_s := derot_u * derot_u * (3.0 - 2.0 * derot_u)
	_cur_pitch = lerpf(_touchdown_pitch_rad, 0.0, derot_s)

	# Realistic rollout braking 3.5-4.0 m/s^2 (0.36-0.41 G) to East Taxiway exit X = +52.0!
	var exit_x := 52.0
	var rem := maxf(exit_x - pos.x, 0.0)
	var target_exit_spd := 5.8
	var desired_spd := clampf(sqrt(target_exit_spd * target_exit_spd + 2.0 * 3.65 * rem), target_exit_spd, 36.0)
	_speed = move_toward(_speed, desired_spd, 3.95 * dt)

	var z_err := RWY_Z - pos.z
	var steer_yaw := wrapf(-PI * 0.5 + clampf(atan2(-28.0, -z_err) + PI * 0.5, -0.18, 0.18), -PI, PI)
	var y_err := angle_difference(_cur_yaw, steer_yaw)
	_cur_yaw = wrapf(_cur_yaw + clampf(y_err, -TAXI_TURN_RATE_RAD_S * dt, TAXI_TURN_RATE_RAD_S * dt), -PI, PI)
	_cur_roll = lerpf(_cur_roll, 0.0, clampf(dt * 5.0, 0.0, 1.0))

	pos.x += -sin(_cur_yaw) * _speed * dt
	pos.z += -cos(_cur_yaw) * _speed * dt
	pos.y = RWY_Y
	_aircraft_root.position = pos

	if pos.x >= exit_x - 2.0:
		_set_phase(Phase.TAXI_IN_STAND1)


func _tick_taxi_in_stand1(dt: float) -> void:
	_prop_rpm_norm = move_toward(_prop_rpm_norm, 0.52, dt * 0.22)

	# Release Runway 09/27 lock & PAPI state immediately upon vacating South onto East Taxiway (Z >= -314.0)!
	if _has_landing_clearance and _atc != null and _aircraft_root.position.z >= -314.0:
		_has_landing_clearance = false
		_atc.set_aircraft_landing_state(AIRCRAFT_ID, false, false)
		_atc.release_runway(CALLSIGN)

	if _sub_stage == 0:
		var finished := _follow_ground_waypoints(TAXI_IN_CORRIDOR, TAXI_MAX_SPEED_MPS, TAXI_TURN_RATE_RAD_S, dt)
		if finished:
			_sub_stage = 1
			_phase_t = 0.0
		return

	# Sub-stage 1: Smooth stop & exact East alignment at (96.0, 2.585, -302.0) before reverse-pitch power-back
	if _sub_stage == 1:
		var align_pt := Vector3(96.0, APRON_Y, -302.0)
		_speed = move_toward(_speed, 0.0, dt * 3.5)
		_aircraft_root.position = _aircraft_root.position.lerp(align_pt, clampf(dt * 2.8, 0.0, 1.0))
		var y_err := angle_difference(_cur_yaw, -PI * 0.5)
		_cur_yaw = wrapf(_cur_yaw + clampf(y_err, -TAXI_TURN_RATE_RAD_S * dt, TAXI_TURN_RATE_RAD_S * dt), -PI, PI)
		_cur_pitch = lerpf(_cur_pitch, 0.0, clampf(dt * 5.0, 0.0, 1.0))
		_cur_roll = lerpf(_cur_roll, 0.0, clampf(dt * 5.0, 0.0, 1.0))
		if _aircraft_root.position.distance_to(align_pt) < 0.25 and absf(y_err) < 0.03 and _speed < 0.2:
			_sub_stage = 2
			_phase_t = 0.0
		return

	# Sub-stage 2: Pure-tangent reverse-pitch turboprop power-back circular arc R = 6.0m (0 deg sideways crab!)
	# yaw: -PI/2 -> 0, x = 90.0 + 6.0*(1 - cos(yaw)), z = -296.0 + 6.0*sin(yaw) -> exact STAND1_POS (90, -296, yaw=0)!
	var u := clampf(_phase_t / DOCK_IN_DURATION_SEC, 0.0, 1.0)
	var s := u * u * (3.0 - 2.0 * u)
	var arc_yaw := lerpf(-PI * 0.5, STAND1_YAW, s)
	var prev_pos := _aircraft_root.position
	var cx := STAND1_POS.x + 6.0 * (1.0 - cos(arc_yaw))
	var cz := STAND1_POS.z + 6.0 * sin(arc_yaw)
	var next_pos := Vector3(cx, APRON_Y, cz)
	_speed = prev_pos.distance_to(next_pos) / maxf(dt, 0.001)
	_aircraft_root.position = next_pos
	_cur_yaw = arc_yaw
	_cur_pitch = lerpf(_cur_pitch, 0.0, clampf(dt * 5.0, 0.0, 1.0))
	_cur_roll = lerpf(_cur_roll, 0.0, clampf(dt * 5.0, 0.0, 1.0))
	if u >= 1.0:
		_speed = 0.0
		_set_phase(Phase.CARGO_DELIVERED)


func _tick_cargo_delivered(dt: float) -> void:
	_speed = 0.0
	_aircraft_root.position = STAND1_POS
	_cur_yaw = lerp_angle(_cur_yaw, STAND1_YAW, clampf(dt * 4.0, 0.0, 1.0))
	_cur_pitch = lerpf(_cur_pitch, 0.0, clampf(dt * 4.0, 0.0, 1.0))
	_cur_roll = lerpf(_cur_roll, 0.0, clampf(dt * 4.0, 0.0, 1.0))
	_prop_rpm_norm = move_toward(_prop_rpm_norm, 0.14, dt * 0.25)
	if _phase_t >= CARGO_DELIVERY_HOLD_SEC:
		_is_medevac = false
		_sync_atc_mission_label()
		_set_phase(Phase.PARKED_STAND1)


func _award_mainland_cargo_delivery() -> void:
	var was_medevac := _is_medevac
	var med_delta := 2 if was_medevac else 1
	if _game_state != null:
		if _game_state.has_method("add_inventory"):
			_game_state.call("add_inventory", "mainland_gifts", 3)
			_game_state.call("add_inventory", "fresh_veg", 3)
			_game_state.call("add_inventory", "med_kits", med_delta)
		if _game_state.has_method("add_morale"):
			_game_state.call("add_morale", 4.0)
		if _game_state.has_method("add_prestige"):
			_game_state.call("add_prestige", 3.0)

	cargo_delivered.emit(was_medevac)

	if was_medevac:
		radio_announced.emit(
			"[C-295M 8901] Hạ cánh Stand 1 thành công (MEDEVAC): +3 Quà Đất Liền, +3 Rau Xanh, +2 Y Tế, +4 Tinh Thần, +3 Uy Tín!"
		)
	else:
		radio_announced.emit(
			"[C-295M 8901] Hoàn thành tiếp tế đất liền tại Stand 1: +3 Quà Đất Liền, +3 Rau Xanh, +1 Y Tế, +4 Tinh Thần, +3 Uy Tín!"
		)


# ==============================================================================
# GROUND WAYPOINT FOLLOWER, POSE, RAMP, GEAR & LIGHTS (ZERO ALLOC)
# ==============================================================================

func _follow_ground_waypoints(pts: Array[Vector3], max_spd: float, turn_rate: float, dt: float) -> bool:
	if _wp_idx >= pts.size():
		return true
	var target := pts[_wp_idx]
	var pos := _aircraft_root.position
	var to_t := target - pos
	var dist := Vector2(to_t.x, to_t.z).length()
	var pass_r := 1.0 if _wp_idx == pts.size() - 1 else 1.8
	if dist < pass_r:
		_wp_idx += 1
		if _wp_idx >= pts.size():
			return true
		target = pts[_wp_idx]
		to_t = target - pos
		dist = Vector2(to_t.x, to_t.z).length()

	var leg_spd := max_spd
	if _wp_idx < pts.size() - 1 and dist < 11.0:
		var nxt := pts[_wp_idx + 1]
		var in_v := Vector2(to_t.x, to_t.z)
		var out_v := Vector2(nxt.x - target.x, nxt.z - target.z)
		if in_v.length_squared() > 0.01 and out_v.length_squared() > 0.01:
			if in_v.normalized().dot(out_v.normalized()) < 0.72:
				leg_spd = minf(leg_spd, maxf(0.85, dist * 0.25))

	var desired_yaw := atan2(-to_t.x, -to_t.z)
	var yaw_err := angle_difference(_cur_yaw, desired_yaw)
	_cur_yaw = wrapf(_cur_yaw + clampf(yaw_err, -turn_rate * dt, turn_rate * dt), -PI, PI)

	var corner_scale := clampf(1.0 - absf(yaw_err) * 0.78, 0.16, 1.0)
	var target_spd := leg_spd * corner_scale
	if _wp_idx == pts.size() - 1 and dist < 12.0:
		target_spd = minf(target_spd, maxf(dist * 0.45, 0.95))
	_speed = move_toward(_speed, target_spd, 4.4 * dt)

	var step_x := -sin(_cur_yaw)
	var step_z := -cos(_cur_yaw)
	pos.x += step_x * _speed * dt
	pos.z += step_z * _speed * dt
	pos.y = lerpf(pos.y, target.y, clampf(dt * 4.5, 0.0, 1.0))
	_cur_pitch = lerpf(_cur_pitch, 0.0, clampf(dt * 5.0, 0.0, 1.0))
	_cur_roll = lerpf(_cur_roll, 0.0, clampf(dt * 5.0, 0.0, 1.0))
	_aircraft_root.position = pos
	return false


static func _should_advance_air_wp(pts: Array[Vector3], idx: int, pos: Vector3, pass_rad: float, r_min: float) -> bool:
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
				if relf.dot(uf) >= 0.0 and dist < 260.0:
					return true
		return false
	var nxt := pts[idx + 1]
	var out_v := Vector2(nxt.x - wp.x, nxt.z - wp.z)
	var out_len := out_v.length()
	if out_len > 1.0:
		var u_out := out_v / out_len
		var rel := Vector2(pos.x - wp.x, pos.z - wp.z)
		if idx == 0:
			if dist < maxf(pass_rad, r_min * 0.42) or (rel.dot(u_out) >= 0.0 and dist < maxf(r_min * 1.5, 420.0)):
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
			if rel.dot(u_in) >= 0.0 and dist < maxf(r_min * 1.8, 400.0):
				return true
	return false


static func _coordinated_turn_step(
	cur_yaw: float,
	desired_yaw: float,
	cur_roll: float,
	speed_mps: float,
	max_bank_rad: float,
	bank_response: float,
	dt: float
) -> Vector2:
	# -Z forward, +X right: +yaw_err = LEFT turn -> +roll (left wing dips) -> +omega
	var yaw_err := angle_difference(cur_yaw, desired_yaw)
	var eff_v := maxf(speed_mps, 26.0)
	var target_bank := clampf(yaw_err * 1.15, -max_bank_rad, max_bank_rad)
	var next_roll := lerpf(cur_roll, target_bank, clampf(1.0 - exp(-bank_response * dt), 0.0, 1.0))
	var phys_omega := (9.81 * tan(next_roll)) / eff_v
	var max_step := absf(phys_omega) * dt
	var yaw_step: float
	if absf(yaw_err) <= max_step and signf(yaw_err) == signf(phys_omega):
		yaw_step = yaw_err
	else:
		yaw_step = phys_omega * dt
	return Vector2(wrapf(cur_yaw + yaw_step, -PI, PI), next_roll)


func _apply_aircraft_pose() -> void:
	if _aircraft_root == null:
		return
	_aircraft_root.rotation = Vector3(_cur_pitch, _cur_yaw, _cur_roll)


func _apply_ramp_and_gear(dt: float, immediate: bool) -> void:
	# 1. Rear loading ramp: open +34 deg while parked/unloading at Stand 1, flush 0 deg otherwise
	var want_ramp := RAMP_OPEN_RAD if (_phase == Phase.PARKED_STAND1 or _phase == Phase.CARGO_DELIVERED) else 0.0
	if immediate:
		_ramp_angle = want_ramp
	else:
		_ramp_angle = move_toward(_ramp_angle, want_ramp, dt * 0.34)
	if _rear_ramp_pivot != null:
		_rear_ramp_pivot.rotation.x = _ramp_angle

	# 2. Landing gear smooth retract above 18m AGL (hides GearRoot in flight -> saves 1 DC!)
	var agl := maxf(_aircraft_root.position.y - RWY_Y, 0.0) if _aircraft_root != null else 0.0
	var want_gear := 1.0
	if _phase == Phase.MAINLAND_CLIMB_OUT and agl > GEAR_RETRACT_AGL_M:
		want_gear = 0.0
	elif _phase == Phase.TAKEOFF_ROLL and agl > GEAR_RETRACT_AGL_M:
		want_gear = 0.0
	if immediate:
		_gear_deploy_t = want_gear
	else:
		_gear_deploy_t = move_toward(_gear_deploy_t, want_gear, dt * 0.45)

	if _gear_root != null:
		var show_gear := _gear_deploy_t > 0.02
		if _gear_root.visible != show_gear:
			_gear_root.visible = show_gear
		if show_gear:
			var s := _gear_deploy_t * _gear_deploy_t * (3.0 - 2.0 * _gear_deploy_t)
			_gear_root.scale = Vector3(1.0, lerpf(0.18, 1.0, s), 1.0)
			_gear_root.position.y = lerpf(1.15, 0.0, s)


func _update_props_and_lights(dt: float) -> void:
	var spin := lerpf(2.8, 44.0, _prop_rpm_norm) * dt
	if _prop_left != null:
		_prop_left.rotation.z += spin
	if _prop_right != null:
		_prop_right.rotation.z -= spin

	# Aviation double-pulse strobe (baseline >= 1.65 keeps port red & starboard green nav bulbs crisp!)
	if _strobe_mat != null:
		var cyc := fposmod(_anim_t, 1.35)
		var flash := 1.0 if (cyc < 0.08 or (cyc > 0.16 and cyc < 0.24)) else 0.0
		_strobe_mat.emission_energy_multiplier = 1.65 + flash * 5.2

	# Additive volumetric landing/taxi cone active at dusk/night or storm while moving/flying (0 dynamic lights!)
	if _landing_beam != null:
		var cur_night: float = float(_game_state.get("night_factor")) if _game_state != null else 0.0
		var cur_storm: float = float(_game_state.get("storm_factor")) if _game_state != null else 0.0
		var active := (cur_night > 0.28 or cur_storm > 0.42) and _phase != Phase.PARKED_STAND1 and _phase != Phase.CARGO_DELIVERED
		if _landing_beam.visible != active:
			_landing_beam.visible = active


# ==============================================================================
# PROCEDURAL AIRCRAFT BUILD (VIA C295ModelBuilder CONTRACT)
# ==============================================================================

func _sync_compound_collider() -> void:
	if _hull_collider_data.is_empty() or _aircraft_root == null:
		return
	var agl := _aircraft_root.position.y - RWY_Y
	AircraftColliderUtils.set_compound_enabled(_hull_collider_data, agl <= 4.0)


func _build_aircraft_visuals() -> void:
	_aircraft_root = Node3D.new()
	_aircraft_root.name = "C295Transport8901"
	add_child(_aircraft_root)

	# Compound Jolt AnimatableBody3D collider scaled by MODEL_SCALE (AGL <= 4.0m), leaving rear cargo ramp opening unobstructed!
	var s := MODEL_SCALE
	var box_specs: Array[Dictionary] = [
		{"pos": Vector3(0.0, 2.00 * s, -3.40 * s), "size": Vector3(3.10 * s, 3.80 * s, 14.60 * s)},
		{"pos": Vector3(0.0, 3.45 * s, 7.60 * s), "size": Vector3(2.10 * s, 1.55 * s, 8.20 * s)},
		{"pos": Vector3(0.0, 4.20 * s, -0.75 * s), "size": Vector3(25.60 * s, 0.90 * s, 3.10 * s)},
		{"pos": Vector3(-3.85 * s, 3.55 * s, -1.65 * s), "size": Vector3(1.30 * s, 1.35 * s, 6.20 * s)},
		{"pos": Vector3(3.85 * s, 3.55 * s, -1.65 * s), "size": Vector3(1.30 * s, 1.35 * s, 6.20 * s)},
		{"pos": Vector3(0.0, 6.35 * s, 9.95 * s), "size": Vector3(0.85 * s, 4.70 * s, 4.20 * s)},
		{"pos": Vector3(0.0, 8.42 * s, 11.00 * s), "size": Vector3(9.20 * s, 0.50 * s, 2.15 * s)},
	]
	_hull_collider_data = AircraftColliderUtils.build_compound_body(_aircraft_root, "C295M_CompoundCollider", box_specs)
	AircraftColliderUtils.set_compound_enabled(_hull_collider_data, true)

	var m_res: Dictionary = C295ModelBuilder.build_c295(_aircraft_root, "transport_8901", MODEL_SCALE)
	_model_root = m_res.get("root", null) as Node3D
	_prop_left = m_res.get("prop_left", null) as Node3D
	_prop_right = m_res.get("prop_right", null) as Node3D
	_gear_root = m_res.get("gear_root", null) as Node3D
	_strobe_mat = m_res.get("strobe_mat", null) as StandardMaterial3D
	_landing_beam = m_res.get("landing_beam", null) as MeshInstance3D
	_rear_ramp_pivot = m_res.get("rear_ramp_pivot", null) as Node3D
	var cc: Variant = m_res.get("cockpit_cam_local", _cockpit_cam_local)
	if cc is Vector3:
		_cockpit_cam_local = cc as Vector3
	var tc: Variant = m_res.get("tail_cam_local", _tail_cam_local)
	if tc is Vector3:
		_tail_cam_local = tc as Vector3

	_setup_crew_mount()


func _setup_crew_mount() -> void:
	var mount_parent: Node3D = _model_root if _model_root != null else _aircraft_root
	if mount_parent == null or not is_instance_valid(mount_parent):
		return
	var pilot_ids: PackedStringArray = PackedStringArray(["pil_c295m_1", "pil_c295m_2"])
	var slot_defs: Array[Dictionary] = []
	for si in range(C295ModelBuilder.COCKPIT_SEAT_SLOTS.size()):
		var sd: Dictionary = C295ModelBuilder.COCKPIT_SEAT_SLOTS[si].duplicate()
		sd["npc_id"] = pilot_ids[si] if si < pilot_ids.size() else ""
		sd["pose"] = "sit_pilot_stick"
		sd["helmet"] = "heli_helmet"
		sd["force_visible"] = false
		slot_defs.append(sd)
	_crew_mount = VehicleCrewVisualMount.new()
	_crew_mount.name = "C295M_CrewMount"
	add_child(_crew_mount)
	_crew_mount.setup_slots(mount_parent, slot_defs)
	if _living_ai != null and is_instance_valid(_living_ai):
		_crew_mount.bind_living_ai(_living_ai)
