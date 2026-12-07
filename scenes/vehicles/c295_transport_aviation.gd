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
const RWY09_THRESH := Vector3(-158.0, 2.60, -326.0)
const EAST_HOLD_SHORT := Vector3(52.0, 2.570, -300.5)  # Nose tip at Z=-311.25 right on Stop Bar!

const CRUISE_ALT_Y: float = 155.0
const CRUISE_SPEED_MPS: float = 118.0  # ~229 kt authentic C-295M cruise
const GEAR_RETRACT_AGL_M: float = 18.0
const RAMP_OPEN_RAD: float = 0.59341195  # deg_to_rad(34.0)
const RAMP_PREP_DURATION_SEC: float = 5.5
const PUSHBACK_DURATION_SEC: float = 7.2
const DOCK_IN_DURATION_SEC: float = 6.4
const LINEUP_SPOOL_SEC: float = 2.2
const CARGO_DELIVERY_HOLD_SEC: float = 4.0

## Pre-allocated zero-collision ground routes (verified clear of DockPole, GPU, Stairs, Windsock, Terminal, CASA-212!)
## Pushback ends at (94.5, 2.585, -302.85) facing West (+PI/2), then follows TAXI_OUT_CORRIDOR to East Hold-Short:
const TAXI_OUT_CORRIDOR: Array[Vector3] = [
	Vector3(71.5, 2.585, -302.85),
	Vector3(61.5, 2.585, -295.5),
	Vector3(52.0, 2.570, -295.5),
	Vector3(52.0, 2.570, -300.5),
]

## After ATC grants takeoff clearance at East Hold-Short, enter RWY 09/27 & back-taxi West to RWY 09 threshold:
const BACK_TAXI_RWY09_PTS: Array[Vector3] = [
	Vector3(52.0, 2.590, -316.0),
	Vector3(52.0, 2.600, -326.0),
	Vector3(-150.0, 2.600, -326.0),
	Vector3(-163.0, 2.600, -330.5),
	Vector3(-166.0, 2.600, -326.0),
	Vector3(-158.0, 2.600, -326.0),
]

## After landing rollout to East Taxiway exit (52, -326), vacate South (releases RWY lock at Z >= -314) -> Dock-In start:
const TAXI_IN_CORRIDOR: Array[Vector3] = [
	Vector3(52.0, 2.590, -314.0),
	Vector3(52.0, 2.570, -295.5),
	Vector3(61.5, 2.585, -295.5),
	Vector3(71.5, 2.585, -302.85),
	Vector3(95.0, 2.585, -302.85),
]

## Grand scenic Southwest mainland supply corridor arc (flies out past 2,200m & arcs smoothly back to RWY 09 Final!)
## Aircraft stays 100% visible along a scenic R ~ 1,950..2,350m mainland arc so Observer Camera remains cinematic!
const MAINLAND_ARC_PTS: Array[Vector3] = [
	Vector3(680.0, 155.0, -326.0),
	Vector3(1020.0, 155.0, 120.0),
	Vector3(540.0, 155.0, 1280.0),
	Vector3(-560.0, 155.0, 2140.0),
	Vector3(-1740.0, 155.0, 1420.0),
	Vector3(-2060.0, 145.0, 220.0),
	Vector3(-1800.0, 128.0, -326.0),
	Vector3(-1250.0, 115.0, -326.0),
]

const HOLD_ORBIT_ALT_Y: float = 120.0
const HOLD_ORBIT_CENTER := Vector3(-1560.0, 120.0, -646.0)
const HOLD_ORBIT_RADIUS: float = 320.0
const PARKED_OBS_CAM_LOCAL := Vector3(13.0, 6.2, -21.0)
const PARKED_OBS_FOCUS_LOCAL := Vector3(0.0, 3.6, 0.0)

var _aircraft_root: Node3D = null
var _model_root: Node3D = null
var _hull_collider: CollisionShape3D = null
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
var _telem_accum: float = 0.0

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
	_hull_collider = null
	_prop_left = null
	_prop_right = null
	_gear_root = null
	_strobe_mat = null
	_landing_beam = null
	_rear_ramp_pivot = null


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
	if _hull_collider != null:
		_hull_collider.disabled = false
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


func get_flight_phase() -> String:
	match _phase:
		Phase.PARKED_STAND1:
			if _atc != null and _atc.airspace_mode == AirfieldATCController.MODE_STORM_HOLD:
				return "Chờ hết bão (Stand 1)"
			return "Đậu sân đỗ S1 (Mở cửa hàng)"
		Phase.CLOSE_RAMP_START:
			return "Khởi động & đóng cửa khoang"
		Phase.TAXI_OUT_RWY09:
			return "Lăn từ Stand 1 ra ĐB 09"
		Phase.HOLD_SHORT:
			if _waiting_atc or not _has_takeoff_clearance:
				return "Chờ huấn lệnh ATC ĐB 09"
			return "Lăn ngược ĐB 09 chuẩn bị cất cánh" if _sub_stage < 2 else "Tăng lực cất cánh ĐB 09"
		Phase.TAKEOFF_ROLL:
			return "Chạy đà cất cánh ĐB 09"
		Phase.MAINLAND_CLIMB_OUT:
			if _holding_for_landing:
				return "Bay chờ huấn lệnh hạ cánh 09"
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


func get_airspeed_knots() -> float:
	return _speed * 1.94384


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
	_apply_ramp_and_gear(dt, false)
	_update_props_and_lights(dt)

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

	if _hull_collider != null:
		_hull_collider.disabled = (_phase != Phase.PARKED_STAND1 and _phase != Phase.CARGO_DELIVERED)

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
	_atc.update_aircraft_status(AIRCRAFT_ID, get_flight_phase(), stand, pos, alt_m, get_airspeed_knots())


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
		_speed = move_toward(_speed, 0.0, dt * 6.5)
		_prop_rpm_norm = move_toward(_prop_rpm_norm, 0.32, dt * 0.25)
		return
	_prop_rpm_norm = move_toward(_prop_rpm_norm, 0.66, dt * 0.30)

	# Sub-stage 0: Smooth 2-stage pushback / power-back clear of Docking Pole, GPU & Stand 1 GSE
	# Ends cleanly at (94.5, 2.585, -302.85) heading straight West (+PI/2)
	if _sub_stage == 0:
		var u := clampf(_phase_t / PUSHBACK_DURATION_SEC, 0.0, 1.0)
		var prev_pos := _aircraft_root.position
		var cx: float
		var cz: float
		if u < 0.35:
			var t1 := u / 0.35
			var s1 := t1 * t1 * (3.0 - 2.0 * t1)
			cx = 90.0
			cz = lerpf(-296.0, -292.5, s1)
			_cur_yaw = lerp_angle(_cur_yaw, 0.0, clampf(dt * 4.0, 0.0, 1.0))
		else:
			var t2 := (u - 0.35) / 0.65
			var s2 := t2 * t2 * (3.0 - 2.0 * t2)
			var ys := minf(1.0, s2 * 1.45)
			ys = ys * ys * (3.0 - 2.0 * ys)
			_cur_yaw = ys * (PI * 0.5)
			var inv := 1.0 - s2
			cx = inv * inv * 90.0 + 2.0 * inv * s2 * 90.8 + s2 * s2 * 94.5
			cz = inv * inv * (-292.5) + 2.0 * inv * s2 * (-294.2) + s2 * s2 * (-302.85)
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
	var finished := _follow_ground_waypoints(TAXI_OUT_CORRIDOR, 7.6, 1.85, dt)
	if finished:
		_aircraft_root.position = EAST_HOLD_SHORT
		_set_phase(Phase.HOLD_SHORT)


func _tick_hold_short(dt: float) -> void:
	if _is_cinematic_playing():
		_phase_t = maxf(_phase_t - dt, 0.0)
		_speed = move_toward(_speed, 0.0, dt * 6.5)
		_prop_rpm_norm = move_toward(_prop_rpm_norm, 0.36, dt * 0.25)
		return
	# Sub-stage 0: Stop behind East Hold-Short Stop Bar (Z = -311.25) and wait for ATC Runway 09 clearance
	if _sub_stage == 0:
		_speed = move_toward(_speed, 0.0, dt * 6.5)
		_aircraft_root.position = _aircraft_root.position.lerp(EAST_HOLD_SHORT, clampf(dt * 3.0, 0.0, 1.0))
		_cur_yaw = lerp_angle(_cur_yaw, 0.0, clampf(dt * 3.4, 0.0, 1.0))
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
			_clearance_retry_t -= dt
			if _clearance_retry_t <= 0.0:
				_clearance_retry_t = 1.0
				if _atc.request_takeoff_clearance(CALLSIGN):
					_has_takeoff_clearance = true
					_waiting_atc = false
					_sub_stage = 1
					_wp_idx = 0
					_push_atc_telemetry()
					flight_phase_changed.emit(get_flight_phase())
				else:
					_waiting_atc = true
		else:
			_waiting_atc = false
			_sub_stage = 1
			_wp_idx = 0
		return

	# Sub-stage 1: Enter Runway 09/27 & back-taxi straight West to Runway 09 threshold (-158, -326)
	if _sub_stage == 1:
		_prop_rpm_norm = move_toward(_prop_rpm_norm, 0.72, dt * 0.30)
		var finished := _follow_ground_waypoints(BACK_TAXI_RWY09_PTS, 11.2, 1.50, dt)
		if finished:
			_aircraft_root.position = RWY09_THRESH
			_sub_stage = 2
			_phase_t = 0.0
			flight_phase_changed.emit(get_flight_phase())
		return

	# Sub-stage 2: Line up dead-straight East along Runway 09 & spool takeoff power
	_speed = move_toward(_speed, 0.0, dt * 7.0)
	_aircraft_root.position = RWY09_THRESH
	_cur_yaw = lerp_angle(_cur_yaw, -PI * 0.5, clampf(dt * 3.8, 0.0, 1.0))
	_cur_pitch = lerpf(_cur_pitch, 0.0, clampf(dt * 4.5, 0.0, 1.0))
	_cur_roll = lerpf(_cur_roll, 0.0, clampf(dt * 4.5, 0.0, 1.0))
	_prop_rpm_norm = move_toward(_prop_rpm_norm, 1.0, dt * 0.35)
	if _phase_t >= LINEUP_SPOOL_SEC:
		_set_phase(Phase.TAKEOFF_ROLL)


func _tick_takeoff_roll(dt: float) -> void:
	_prop_rpm_norm = 1.0
	_speed = move_toward(_speed, 64.0, 9.6 * dt)
	var pos := _aircraft_root.position
	pos.x += _speed * dt
	pos.z = lerpf(pos.z, RWY_Z, clampf(dt * 5.0, 0.0, 1.0))
	_cur_yaw = lerp_angle(_cur_yaw, -PI * 0.5, clampf(dt * 5.0, 0.0, 1.0))
	_cur_roll = lerpf(_cur_roll, 0.0, clampf(dt * 5.0, 0.0, 1.0))

	# Rotate smoothly after Vr (~41 m/s) and climb cleanly off Runway 09 (reaches Y >= 18m by X = +165m!)
	if _speed > 41.0 and pos.x > -8.0:
		var rot_t := clampf((_speed - 41.0) / 14.0, 0.0, 1.0)
		_cur_pitch = lerpf(_cur_pitch, deg_to_rad(11.2) * rot_t, clampf(dt * 3.0, 0.0, 1.0))
		if pos.x > 20.0:
			var climb_vy := sin(maxf(_cur_pitch, 0.0)) * _speed * 0.96
			pos.y += climb_vy * dt
	else:
		pos.y = RWY_Y
		_cur_pitch = lerpf(_cur_pitch, 0.0, clampf(dt * 4.0, 0.0, 1.0))

	_aircraft_root.position = pos
	if pos.x >= 165.0 and pos.y >= 14.0:
		_set_phase(Phase.MAINLAND_CLIMB_OUT)


func _tick_mainland_climb_out(dt: float) -> void:
	_prop_rpm_norm = 0.96
	var pos := _aircraft_root.position

	# Holding orbit West of Runway 09 at 120m (45m below C-295 AEW&C 165m holding orbit)
	if _holding_for_landing:
		_speed = move_toward(_speed, 68.0, 8.0 * dt)
		var omega := _speed / HOLD_ORBIT_RADIUS
		_hold_orbit_angle = wrapf(_hold_orbit_angle + omega * dt, -PI, PI)
		var tx := HOLD_ORBIT_CENTER.x + cos(_hold_orbit_angle) * HOLD_ORBIT_RADIUS
		var tz := HOLD_ORBIT_CENTER.z + sin(_hold_orbit_angle) * HOLD_ORBIT_RADIUS
		var target_h := Vector3(tx, HOLD_ORBIT_ALT_Y, tz)
		var to_h := target_h - pos
		var desired_yaw_h := atan2(-to_h.x, -to_h.z)
		var yaw_err_h := angle_difference(_cur_yaw, desired_yaw_h)
		_cur_yaw = wrapf(_cur_yaw + clampf(yaw_err_h, -0.58 * dt, 0.58 * dt), -PI, PI)
		_cur_roll = lerpf(_cur_roll, clampf(yaw_err_h * 0.72, -deg_to_rad(24.0), deg_to_rad(24.0)), clampf(dt * 2.5, 0.0, 1.0))
		_cur_pitch = lerpf(_cur_pitch, clampf((HOLD_ORBIT_ALT_Y - pos.y) * 0.015, -deg_to_rad(7.0), deg_to_rad(7.0)), clampf(dt * 2.5, 0.0, 1.0))
		var fwd_h := Vector3(-sin(_cur_yaw), sin(_cur_pitch), -cos(_cur_yaw)).normalized()
		pos += fwd_h * _speed * dt
		pos.y = clampf(pos.y, HOLD_ORBIT_ALT_Y - 15.0, HOLD_ORBIT_ALT_Y + 15.0)
		_aircraft_root.position = pos

		_clearance_retry_t -= dt
		if _clearance_retry_t <= 0.0:
			_clearance_retry_t = 1.0
			if _atc == null or _atc.request_landing_clearance(CALLSIGN):
				_has_landing_clearance = true
				_holding_for_landing = false
				_wp_idx = MAINLAND_ARC_PTS.size() - 2
				flight_phase_changed.emit(get_flight_phase())
		return

	if _wp_idx >= MAINLAND_ARC_PTS.size():
		_try_enter_final_approach()
		return

	# Cruise fast (~118 m/s) along grand mainland corridor, decelerate cleanly near final leg
	var target_spd := 72.0 if _wp_idx >= MAINLAND_ARC_PTS.size() - 2 else CRUISE_SPEED_MPS
	_speed = move_toward(_speed, target_spd, 12.0 * dt)

	var target := MAINLAND_ARC_PTS[_wp_idx]
	var to_t := target - pos
	var horiz_dist := Vector2(to_t.x, to_t.z).length()
	var pass_rad := 85.0 if _wp_idx < MAINLAND_ARC_PTS.size() - 1 else 65.0
	if horiz_dist < pass_rad:
		_wp_idx += 1
		if _wp_idx == 4 and not _inbound_announced:
			_inbound_announced = true
			if _is_medevac:
				radio_announced.emit("[C-295M 8901] Đã nhận thiết bị & thuốc cấp cứu đất liền -> Đang quay về Trường Sa!")
			else:
				radio_announced.emit("[C-295M 8901] Hoàn tất bốc hàng đất liền (R > 2.2 km) -> Đang bay về tiếp cận ĐB 09!")
		if _wp_idx >= MAINLAND_ARC_PTS.size():
			_try_enter_final_approach()
			return
		target = MAINLAND_ARC_PTS[_wp_idx]
		to_t = target - pos

	var desired_yaw := atan2(-to_t.x, -to_t.z)
	var yaw_err := angle_difference(_cur_yaw, desired_yaw)
	var max_turn := 0.46 * dt
	_cur_yaw = wrapf(_cur_yaw + clampf(yaw_err, -max_turn, max_turn), -PI, PI)

	# Positive roll banks port (-X) wing down for left turn (+yaw_err); negative roll banks starboard for right turn
	var target_bank := clampf(yaw_err * 0.68, -deg_to_rad(23.0), deg_to_rad(23.0))
	_cur_roll = lerpf(_cur_roll, target_bank, clampf(dt * 2.4, 0.0, 1.0))

	var alt_err := target.y - pos.y
	var desired_pitch := clampf(alt_err * 0.012, -deg_to_rad(8.0), deg_to_rad(10.5))
	_cur_pitch = lerpf(_cur_pitch, desired_pitch, clampf(dt * 2.4, 0.0, 1.0))

	var fwd := Vector3(-sin(_cur_yaw), sin(_cur_pitch), -cos(_cur_yaw)).normalized()
	pos += fwd * _speed * dt
	pos.y = clampf(pos.y, 12.0, CRUISE_ALT_Y + 25.0)
	_aircraft_root.position = pos


func _try_enter_final_approach() -> void:
	if _has_landing_clearance or _atc == null:
		_has_landing_clearance = true
		_set_phase(Phase.MAINLAND_INBOUND_APPROACH)
		return
	if _atc.request_landing_clearance(CALLSIGN):
		_has_landing_clearance = true
		_set_phase(Phase.MAINLAND_INBOUND_APPROACH)
	else:
		# Runway 09/27 busy -> smoothly join West holding orbit until ATC clears landing!
		_holding_for_landing = true
		_clearance_retry_t = 1.0
		var p := _aircraft_root.position
		_hold_orbit_angle = atan2(p.z - HOLD_ORBIT_CENTER.z, p.x - HOLD_ORBIT_CENTER.x)
		flight_phase_changed.emit(get_flight_phase())


func _tick_mainland_inbound_approach(dt: float) -> void:
	_prop_rpm_norm = 0.80
	var pos := _aircraft_root.position
	var touch_x := -122.0
	var rem_x := touch_x - pos.x

	# Smooth final speed schedule: 62 m/s (120 kt) -> 37 m/s (72 kt) over touchdown zone
	var approach_t := clampf((pos.x - (-1250.0)) / (touch_x - (-1250.0)), 0.0, 1.0)
	var target_spd := lerpf(62.0, 37.0, approach_t)
	_speed = move_toward(_speed, target_spd, 9.0 * dt)

	pos.x += _speed * dt
	pos.z = lerpf(pos.z, RWY_Z, clampf(dt * 2.8, 0.0, 1.0))

	# Smooth ICAO 5.4 deg visual glide slope (matches Head 09 PAPI-4 2-White / 2-Red!) + flare arrest
	var glide_y := RWY_Y + maxf(rem_x, 0.0) * 0.095
	if rem_x < 62.0:
		var flare_u := clampf(1.0 - (rem_x / 62.0), 0.0, 1.0)
		glide_y = lerpf(glide_y, RWY_Y, flare_u * flare_u)
		_cur_pitch = lerpf(_cur_pitch, deg_to_rad(5.4) * sin(flare_u * PI * 0.75), clampf(dt * 3.5, 0.0, 1.0))
	else:
		_cur_pitch = lerpf(_cur_pitch, deg_to_rad(-3.4), clampf(dt * 2.5, 0.0, 1.0))

	pos.y = lerpf(pos.y, maxf(glide_y, RWY_Y), clampf(dt * 4.5, 0.0, 1.0))
	_cur_yaw = lerp_angle(_cur_yaw, -PI * 0.5, clampf(dt * 3.6, 0.0, 1.0))
	_cur_roll = lerpf(_cur_roll, 0.0, clampf(dt * 4.0, 0.0, 1.0))
	_aircraft_root.position = pos

	if pos.x >= touch_x and pos.y <= RWY_Y + 0.35:
		pos.y = RWY_Y
		pos.z = RWY_Z
		_aircraft_root.position = pos
		_set_phase(Phase.LANDING_ROLLOUT)


func _tick_landing_rollout(dt: float) -> void:
	_prop_rpm_norm = move_toward(_prop_rpm_norm, 0.58, dt * 0.30)
	var pos := _aircraft_root.position
	var exit_x := 52.0
	var rem := maxf(exit_x - pos.x, 0.0)
	var desired_spd := clampf(sqrt(rem * 9.8), 7.4, 38.0)
	_speed = move_toward(_speed, desired_spd, 11.8 * dt)
	pos.x += _speed * dt
	pos.y = RWY_Y
	pos.z = lerpf(pos.z, RWY_Z, clampf(dt * 6.0, 0.0, 1.0))
	_cur_yaw = lerp_angle(_cur_yaw, -PI * 0.5, clampf(dt * 5.0, 0.0, 1.0))
	_cur_pitch = lerpf(_cur_pitch, 0.0, clampf(dt * 4.0, 0.0, 1.0))
	_cur_roll = lerpf(_cur_roll, 0.0, clampf(dt * 5.0, 0.0, 1.0))
	_aircraft_root.position = pos

	if pos.x >= exit_x - 1.5:
		_set_phase(Phase.TAXI_IN_STAND1)


func _tick_taxi_in_stand1(dt: float) -> void:
	_prop_rpm_norm = move_toward(_prop_rpm_norm, 0.52, dt * 0.22)

	# Release Runway 09/27 lock & PAPI state immediately upon vacating South onto East Taxiway (Z >= -314.0)!
	if _has_landing_clearance and _atc != null and _aircraft_root.position.z >= -314.0:
		_has_landing_clearance = false
		_atc.set_aircraft_landing_state(AIRCRAFT_ID, false, false)
		_atc.release_runway(CALLSIGN)

	if _sub_stage == 0:
		var finished := _follow_ground_waypoints(TAXI_IN_CORRIDOR, 7.6, 1.85, dt)
		if finished:
			_sub_stage = 1
			_phase_t = 0.0
		return

	# Sub-stage 1: Verified smooth Bezier dock-in (+1.13m min clearance!) from (95.0, -302.85, yaw=-PI/2) -> Stand 1 (90, -296, yaw=0)
	var u := clampf(_phase_t / DOCK_IN_DURATION_SEC, 0.0, 1.0)
	var s := u * u * (3.0 - 2.0 * u)
	var inv := 1.0 - s
	var prev_pos := _aircraft_root.position
	var cx := inv * inv * 95.0 + 2.0 * inv * s * 96.5 + s * s * STAND1_POS.x
	var cz := inv * inv * (-302.85) + 2.0 * inv * s * (-293.0) + s * s * STAND1_POS.z
	var next_pos := Vector3(cx, APRON_Y, cz)
	_speed = prev_pos.distance_to(next_pos) / maxf(dt, 0.001)
	_aircraft_root.position = next_pos
	_cur_yaw = lerp_angle(-PI * 0.5, STAND1_YAW, s)
	_cur_pitch = lerpf(_cur_pitch, 0.0, clampf(dt * 5.0, 0.0, 1.0))
	_cur_roll = lerpf(_cur_roll, 0.0, clampf(dt * 5.0, 0.0, 1.0))
	if u >= 1.0:
		_aircraft_root.position = STAND1_POS
		_cur_yaw = STAND1_YAW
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
	if dist < 1.65:
		_wp_idx += 1
		if _wp_idx >= pts.size():
			return true
		target = pts[_wp_idx]
		to_t = target - pos
		dist = Vector2(to_t.x, to_t.z).length()

	var desired_yaw := atan2(-to_t.x, -to_t.z)
	var yaw_err := angle_difference(_cur_yaw, desired_yaw)
	_cur_yaw = wrapf(_cur_yaw + clampf(yaw_err, -turn_rate * dt, turn_rate * dt), -PI, PI)

	var corner_scale := clampf(1.0 - absf(yaw_err) * 0.58, 0.24, 1.0)
	var target_spd := max_spd * corner_scale
	if _wp_idx == pts.size() - 1 and dist < 11.0:
		target_spd = minf(target_spd, maxf(dist * 0.72, 2.0))
	_speed = move_toward(_speed, target_spd, 6.8 * dt)

	var step_x := -sin(_cur_yaw)
	var step_z := -cos(_cur_yaw)
	pos.x += step_x * _speed * dt
	pos.z += step_z * _speed * dt
	pos.y = lerpf(pos.y, target.y, clampf(dt * 4.5, 0.0, 1.0))
	_cur_pitch = lerpf(_cur_pitch, 0.0, clampf(dt * 5.0, 0.0, 1.0))
	_cur_roll = lerpf(_cur_roll, 0.0, clampf(dt * 5.0, 0.0, 1.0))
	_aircraft_root.position = pos
	return false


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

func _build_aircraft_visuals() -> void:
	_aircraft_root = Node3D.new()
	_aircraft_root.name = "C295Transport8901"
	add_child(_aircraft_root)

	# Fuselage collider active ONLY while parked at Stand 1 (prevents walking/driving through parked plane)
	var body := StaticBody3D.new()
	body.name = "C295M_ParkedCollider"
	body.collision_layer = 1
	body.collision_mask = 0
	body.position = Vector3(0.0, 2.05, 0.0)
	var col := CollisionShape3D.new()
	var sh := BoxShape3D.new()
	sh.size = Vector3(3.4, 3.6, 19.6)
	col.shape = sh
	col.disabled = false
	body.add_child(col)
	_aircraft_root.add_child(body)
	_hull_collider = col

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
