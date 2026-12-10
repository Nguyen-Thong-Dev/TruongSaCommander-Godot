extends Node3D
class_name C295AewcAviation

## V6.2.2 Wave 3 - Autonomous Airbus C-295 AEW&C Early Warning & Control Aircraft (Tail 8904).
## Operates from Truong Sa Stand 2 Semi-Hardened Alert Shelter (+142.0, 2.585, -296.0, open North Z = -309.0)
## with Quick Reaction Alert (QRA) straight-North taxi onto Runway 09/27 (ATC-locked), climbs to Y = 260.0m,
## flies wide circular 360-degree radar patrol orbit (R = 1,450m centered on Truong Sa (0, 260, -200)) with
## spinning EL/W-2090 Rotodome (1.8 rad/s) & LINK-T datalink telemetry, auto duty shifts (08:00-11:00 &
## 15:00-18:00), manual scramble/recall, dynamic PAPI-4 Head 09 approach, and reverse-pitch power-back into S2.
## Metal iOS 60 FPS Guardrails: 0 dynamic lights, 0 Unicode emoji/arrows, zero-alloc _process(),
## and full resource / runway lock release in _exit_tree() -> 0 ObjectDB leaks.

signal flight_phase_changed(phase_name: String)
signal radio_announced(msg: String)

enum Phase {
	PARKED_STAND2,
	SPOOL_UP_SCRAMBLE,
	TAXI_OUT_RWY09,
	HOLD_SHORT,
	TAKEOFF_ROLL,
	CLIMB_TO_STATION,
	ON_STATION_ORBIT,
	DESCEND_APPROACH,
	LANDING_ROLLOUT,
	TAXI_IN_STAND2,
}

const AIRCRAFT_ID: String = "c295_aewc"
const CALLSIGN: String = "C-295 AEW&C 8904"
const STAND2_POS := Vector3(142.0, 2.585, -296.0)
const STAND2_YAW: float = 0.0  # Facing North (-Z) straight out of Stand 2 Alert Shelter portal (Z = -309.0)
const STAND2_HOLD_SHORT := Vector3(142.0, 2.585, -301.5)  # Nose at Z=-312.25, clear of RWY (-314) & lights (-312.8)!
const MODEL_SCALE: float = 0.88

const RWY_Z: float = -326.0
const RWY_Y: float = 2.60
const APRON_Y: float = 2.585
const RWY09_THRESH := Vector3(-148.0, 2.60, -326.0)
const RWY_S2_TURNOFF := Vector3(142.0, 2.60, -326.0)

const STATION_CENTER := Vector3(0.0, 260.0, -200.0)
const STATION_ALT_Y: float = 260.0
const STATION_RADIUS_M: float = 1450.0
const STATION_SPEED_MPS: float = 82.0  # ~295 km/h steady AEW&C endurance patrol speed
const CLIMB_SPEED_MPS: float = 60.0    # ~216 km/h climb speed (R_min = 865m -> clean tangent orbit entry!)
const HOLD_SPEED_MPS: float = 40.5     # ~146 km/h flaps-15 holding speed matching R=420m @ 21.7 deg bank
const TAKEOFF_VR_MPS: float = 41.0
const TAKEOFF_SPOOL_SEC: float = 2.2
const MAX_CLIMB_RATE_MPS: float = 7.8
const MAX_BANK_RAD: float = 0.4014257 # deg_to_rad(23.0)
const GLIDE_SLOPE_TAN: float = 0.0629 # 3.60 deg glideslope (clears West fence @ ~6.3m, Nam Yet @ ~80m)
const TOUCHDOWN_AIM_X: float = -122.0
const FLARE_START_AGL_M: float = 9.5
const DEROTATE_DURATION_SEC: float = 2.0
const TAXI_MAX_SPEED_MPS: float = 7.0
const TAXI_TURN_RATE_RAD_S: float = 0.48
const RWY_TURN_RADIUS_M: float = 1.0 # Differential-brake pivot arc: center stays Z[-327..-325], wingtips clear -339.2 & -312.8!
const ROTODOME_SPIN_RAD_S: float = 1.8
const SCAN_RADIUS_M: float = 4500.0

const GEAR_RETRACT_AGL_M: float = 18.0
const SPOOL_UP_DURATION_SEC: float = 4.5
const LINEUP_SPOOL_SEC: float = 2.0

## Verified 100% collision-free QRA back-taxi route from Stand 2 Portal (142, -301.5) straight North onto RWY 09/27 -> (-152, -327)!
const QRA_BACK_TAXI_RWY09_PTS: Array[Vector3] = [
	Vector3(142.0, 2.600, -324.2),
	Vector3(132.0, 2.600, -326.0),
	Vector3(-130.0, 2.600, -326.0),
	Vector3(-152.0, 2.600, -327.0),
]

## Smooth wide climb corridor (V = 60 m/s, R_min = 865m) curving tangent onto South clockwise R=1450m orbit!
const CLIMB_TO_ORBIT_PTS: Array[Vector3] = [
	Vector3(1200.0, 135.0, -326.0),
	Vector3(2100.0, 200.0, 380.0),
	Vector3(1950.0, 255.0, 1350.0),
	Vector3(380.0, 260.0, 1200.0),
]

## Wide NW-to-West descent vectoring (V = 54 -> 46 m/s, R_min = 700 -> 508m, zero waypoint trapping!)
const DESCEND_VECTOR_PTS: Array[Vector3] = [
	Vector3(-2050.0, 195.0, -1450.0),
	Vector3(-3200.0, 160.0, -1080.0),
	Vector3(-3400.0, 128.0, -326.0),
	Vector3(-1700.0, 102.0, -326.0),
]

const HOLD_ORBIT_ALT_Y: float = 195.0
const HOLD_ORBIT_CENTER := Vector3(-1620.0, 195.0, -780.0) # South edge Z = -360, 100% clear of RWY 09 centerline!
const HOLD_ORBIT_RADIUS: float = 420.0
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
var _rotodome_pivot: Node3D = null
var _cockpit_cam_local: Vector3 = Vector3(0.0, 3.48, -10.35)
var _tail_cam_local: Vector3 = Vector3(0.0, 10.60, 25.50)
var _obs_parked_blend: float = 1.0

var _game_state: Node = null
var _atc: AirfieldATCController = null
var _expansion: AirfieldExpansionBuilder = null
var _living_ai: Node = null
var _crew_mount: VehicleCrewVisualMount = null

var _phase: Phase = Phase.PARKED_STAND2
var _phase_t: float = 0.0
var _sub_stage: int = 0
var _wp_idx: int = 0
var _speed: float = 0.0
var _prop_rpm_norm: float = 0.10
var _cur_yaw: float = STAND2_YAW
var _cur_pitch: float = 0.0
var _cur_roll: float = 0.0
var _gear_deploy_t: float = 1.0
var _rotodome_angle: float = 0.0
var _rotodome_speed: float = 0.0
var _orbit_angle: float = 0.0
var _hold_orbit_angle: float = 0.0
var _anim_t: float = 0.0

var _manual_scramble: bool = false
var _has_takeoff_clearance: bool = false
var _has_landing_clearance: bool = false
var _waiting_atc: bool = false
var _holding_for_landing: bool = false
var _clearance_retry_t: float = 0.0
var _queue_hb_t: float = 0.0
var _telem_accum: float = 0.0
var _touchdown_pitch_rad: float = 0.0
var _rwy_turn_stage: int = 0
var _rwy_turn_phi: float = 0.0
var _rwy_turn_start: Vector3 = Vector3.ZERO

var _last_shift1_day: int = -1
var _last_shift2_day: int = -1

## Pre-allocated telemetry dictionary updated in-place (zero GC churn when polled by Radar/HUD!)
var _telem_dict: Dictionary = {
	"callsign": CALLSIGN,
	"pos": STAND2_POS,
	"alt_m": 0.0,
	"speed_kmh": 0.0,
	"knots": 0.0,
	"on_station": false,
	"datalink_status": "STANDBY",
	"scan_radius_m": SCAN_RADIUS_M,
	"sweep_deg": 0.0,
	"phase_vi": "Trực chiến Nhà vòm S2",
}


func _ready() -> void:
	add_to_group("c295_aewc")
	add_to_group("c295_aircraft")
	add_to_group("airfield_aircraft")
	_game_state = get_node_or_null("/root/GameState")
	_build_aircraft_visuals()
	_aircraft_root.position = STAND2_POS
	_cur_yaw = STAND2_YAW
	_gear_deploy_t = 1.0
	_apply_aircraft_pose()
	_apply_gear_and_rotodome(0.0, true)


func _exit_tree() -> void:
	if _atc != null and is_instance_valid(_atc):
		_atc.set_aircraft_landing_state(AIRCRAFT_ID, false, false)
		_atc.release_runway(CALLSIGN)
	if _expansion != null and is_instance_valid(_expansion) and _expansion.has_method("set_stand2_marshaller_waving"):
		_expansion.set_stand2_marshaller_waving(false)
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
	_rotodome_pivot = null
	_crew_mount = null
	_living_ai = null
	_telem_dict.clear()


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
			"short_callsign": "AEW&C 8904",
			"role": "MILITARY",
			"schedule": "08:00/15:00",
			"mission_vi": "CẢNH BÁO SỚM 360",
			"stand_id": "STAND-2",
			"phase_vi": get_flight_phase(),
			"pos": get_aircraft_world_pos(),
			"alt_m": maxf(get_aircraft_world_pos().y - RWY_Y, 0.0),
			"speed_kmh": get_airspeed_kmh(),
			"knots": get_airspeed_knots(),
			"node_ref": self,
		})
		_push_atc_telemetry()
	if _expansion != null:
		_expansion.set_stand2_service_active(_phase == Phase.PARKED_STAND2)
		_sync_stand2_marshaller_waving()


func set_atc_controller(atc: AirfieldATCController) -> void:
	set_world_refs(atc, _expansion)


func scramble_aewc(emit_radio: bool = true) -> bool:
	var storm_hold := (_atc != null and _atc.airspace_mode == AirfieldATCController.MODE_STORM_HOLD) or (_game_state != null and float(_game_state.get("storm_factor")) > 0.60)
	if storm_hold:
		if emit_radio:
			radio_announced.emit("[AEW&C 8904] Tạm hoãn cất cánh cảnh giới: Không phận đang TẠM HOÃN DO BÃO (STOP BAR ĐỎ).")
		return false
	if _phase == Phase.PARKED_STAND2:
		_manual_scramble = true
		_start_scramble_sequence(true, emit_radio)
		return true
	if _phase == Phase.ON_STATION_ORBIT or _phase == Phase.CLIMB_TO_STATION:
		_manual_scramble = true
		if emit_radio:
			radio_announced.emit("[AEW&C 8904] Đang trực cảnh giới trên không -> Duy trì quỹ đạo 260m (LINK-T ACTIVE).")
		return false
	if emit_radio:
		radio_announced.emit("[AEW&C 8904] Hiện đang ở trạng thái: %s." % get_flight_phase())
	return false


func recall_to_base(emit_radio: bool = true) -> bool:
	_manual_scramble = false
	if _phase == Phase.ON_STATION_ORBIT or _phase == Phase.CLIMB_TO_STATION:
		_begin_return_to_base(true, emit_radio)
		return true
	if _phase == Phase.SPOOL_UP_SCRAMBLE:
		_set_phase(Phase.PARKED_STAND2)
		if emit_radio:
			radio_announced.emit("[AEW&C 8904] Hủy lệnh xuất kích -> Tắt máy bảo dưỡng tại Nhà vòm S2.")
		return true
	if _phase == Phase.TAXI_OUT_RWY09 or (_phase == Phase.HOLD_SHORT and _sub_stage == 0):
		if _atc != null and is_instance_valid(_atc):
			_atc.release_runway(CALLSIGN)
		_has_takeoff_clearance = false
		_has_landing_clearance = false
		_waiting_atc = false
		_speed = 0.0
		_set_phase(Phase.TAXI_IN_STAND2)
		_sub_stage = 1
		if emit_radio:
			radio_announced.emit("[AEW&C 8904] Hủy lệnh xuất kích trên sân đỗ -> Lăn lùi về Nhà vòm trực chiến S2!")
		return true
	if _phase == Phase.HOLD_SHORT:
		var had_lock := _has_takeoff_clearance
		_has_takeoff_clearance = false
		_waiting_atc = false
		_has_landing_clearance = had_lock
		_speed = 0.0
		_set_phase(Phase.TAXI_IN_STAND2)
		if _aircraft_root != null and _aircraft_root.position.x >= 136.0:
			if _aircraft_root.position.z >= -316.0 and absf(angle_difference(_cur_yaw, STAND2_YAW)) <= 0.25:
				_sub_stage = 1
			else:
				_sub_stage = 0
		else:
			# Turn smoothly East in place & taxi nose-first back to Stand 2 turnoff (zero backwards moonwalk!)
			_sub_stage = 2
		flight_phase_changed.emit(get_flight_phase())
		if emit_radio:
			radio_announced.emit("[AEW&C 8904] Hủy lệnh cất cánh ĐB 09 -> Quay đầu rời đường băng về Nhà vòm S2!")
		return true
	return false


func trigger_priority_sortie() -> bool:
	return scramble_aewc(false)


func reset_for_new_game() -> void:
	if _atc != null and is_instance_valid(_atc):
		_atc.set_aircraft_landing_state(AIRCRAFT_ID, false, false)
		_atc.release_runway(CALLSIGN)
	_manual_scramble = false
	_has_takeoff_clearance = false
	_has_landing_clearance = false
	_waiting_atc = false
	_holding_for_landing = false
	_clearance_retry_t = 0.0
	_queue_hb_t = 0.0
	_telem_accum = 0.0
	_last_shift1_day = -1
	_last_shift2_day = -1
	_speed = 0.0
	_prop_rpm_norm = 0.10
	_cur_yaw = STAND2_YAW
	_cur_pitch = 0.0
	_cur_roll = 0.0
	_rotodome_angle = 0.0
	_rotodome_speed = 0.0
	_orbit_angle = 0.0
	_hold_orbit_angle = 0.0
	_obs_parked_blend = 1.0
	_phase = Phase.PARKED_STAND2
	_phase_t = 0.0
	_sub_stage = 0
	_wp_idx = 0
	if _aircraft_root != null:
		_aircraft_root.position = STAND2_POS
	AircraftColliderUtils.set_compound_enabled(_hull_collider_data, true)
	if _landing_beam != null:
		_landing_beam.visible = false
	if _rotodome_pivot != null:
		_rotodome_pivot.rotation.y = 0.0
	_apply_aircraft_pose()
	_apply_gear_and_rotodome(0.0, true)
	if _expansion != null and is_instance_valid(_expansion):
		_expansion.set_stand2_service_active(true)
		_sync_stand2_marshaller_waving()
	_push_atc_telemetry()
	get_aewc_telemetry()
	flight_phase_changed.emit(get_flight_phase())


func get_aircraft_world_pos() -> Vector3:
	return _aircraft_root.global_position if _aircraft_root != null else global_position


func _is_held_by_commander() -> bool:
	return _atc != null and is_instance_valid(_atc) and _atc.is_aircraft_held(CALLSIGN)


func get_flight_phase() -> String:
	var held_cmd := _is_held_by_commander()
	match _phase:
		Phase.PARKED_STAND2:
			if held_cmd:
				return "Chờ lệnh Thủ trưởng (HOLD)"
			if _atc != null and _atc.airspace_mode == AirfieldATCController.MODE_STORM_HOLD:
				return "Chờ hết bão (Nhà vòm S2)"
			return "Trực chiến Nhà vòm S2"
		Phase.SPOOL_UP_SCRAMBLE:
			return "Khởi động xuất kích khẩn S2"
		Phase.TAXI_OUT_RWY09:
			return "Lăn khỏi Nhà vòm S2"
		Phase.HOLD_SHORT:
			if _waiting_atc or not _has_takeoff_clearance:
				return "Chờ lệnh Thủ trưởng (HOLD)" if held_cmd else "Chờ huấn lệnh ATC ĐB 09"
			return "Lăn ngược ĐB 09 chuẩn bị cất cánh" if _sub_stage < 2 else "Tăng lực cất cánh ĐB 09"
		Phase.TAKEOFF_ROLL:
			return "Chạy đà cất cánh ĐB 09"
		Phase.CLIMB_TO_STATION:
			return "Lấy độ cao trực chiến (260m)"
		Phase.ON_STATION_ORBIT:
			return "Trực cảnh báo sớm 360 (260m - LINK-T)"
		Phase.DESCEND_APPROACH:
			if _holding_for_landing:
				return "Chờ lệnh Thủ trưởng (HOLD)" if held_cmd else "Bay chờ huấn lệnh hạ cánh 09"
			if _sub_stage >= 2:
				return "Tiếp cận hạ cánh ĐB 09 (PAPI)"
			return "Giảm độ cao tiếp cận ĐB 09"
		Phase.LANDING_ROLLOUT:
			return "Tiếp đất giảm tốc ĐB 09"
		Phase.TAXI_IN_STAND2:
			return "Quay đầu trên ĐB 09 về Nhà vòm S2" if _sub_stage == 2 else "Lăn lùi vào Nhà vòm S2"
	return "AEW&C 8904"


func get_airspeed_kmh() -> float:
	return _speed * GameState.MPS_TO_KMH


func get_airspeed_knots() -> float:
	return get_airspeed_kmh() / 1.852


func is_airborne() -> bool:
	return (
		_phase == Phase.CLIMB_TO_STATION
		or _phase == Phase.ON_STATION_ORBIT
		or _phase == Phase.DESCEND_APPROACH
		or (_phase == Phase.TAKEOFF_ROLL and _aircraft_root != null and _aircraft_root.position.y > RWY_Y + 1.5)
	)


func is_on_station() -> bool:
	return _phase == Phase.ON_STATION_ORBIT


func get_aewc_telemetry() -> Dictionary:
	var pos := get_aircraft_world_pos()
	var on_st := is_on_station()
	_telem_dict["callsign"] = CALLSIGN
	_telem_dict["pos"] = pos
	_telem_dict["alt_m"] = maxf(pos.y - RWY_Y, 0.0)
	_telem_dict["speed_kmh"] = get_airspeed_kmh()
	_telem_dict["knots"] = get_airspeed_knots()
	_telem_dict["on_station"] = on_st
	_telem_dict["datalink_status"] = "LINK-T ACTIVE" if on_st else "STANDBY"
	_telem_dict["scan_radius_m"] = SCAN_RADIUS_M
	_telem_dict["sweep_deg"] = fposmod(rad_to_deg(_rotodome_angle), 360.0)
	_telem_dict["phase_vi"] = get_flight_phase()
	return _telem_dict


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

	# Default: unobstructed North front 3/4 view when parked/stationary inside Stand 2 Shelter, smoothly arcing to tail chase when rolling/airborne
	var s := _obs_parked_blend * _obs_parked_blend * (3.0 - 2.0 * _obs_parked_blend)
	var arc_x := sin(s * PI) * 14.0
	var local_cam := _tail_cam_local.lerp(PARKED_OBS_CAM_LOCAL, s) + Vector3(arc_x, 0.0, 0.0)
	var local_focus := Vector3(0.0, 4.0, -3.0).lerp(PARKED_OBS_FOCUS_LOCAL, s)
	var tail_pos := origin + basis_ortho * local_cam
	tail_pos.y = maxf(tail_pos.y, 5.2)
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

	if _phase == Phase.PARKED_STAND2:
		_check_automatic_duty_shifts()
	elif _phase == Phase.ON_STATION_ORBIT:
		_check_duty_shift_end()

	match _phase:
		Phase.PARKED_STAND2:
			_tick_parked_stand2(dt)
		Phase.SPOOL_UP_SCRAMBLE:
			_tick_spool_up_scramble(dt)
		Phase.TAXI_OUT_RWY09:
			_tick_taxi_out_rwy09(dt)
		Phase.HOLD_SHORT:
			_tick_hold_short(dt)
		Phase.TAKEOFF_ROLL:
			_tick_takeoff_roll(dt)
		Phase.CLIMB_TO_STATION:
			_tick_climb_to_station(dt)
		Phase.ON_STATION_ORBIT:
			_tick_on_station_orbit(dt)
		Phase.DESCEND_APPROACH:
			_tick_descend_approach(dt)
		Phase.LANDING_ROLLOUT:
			_tick_landing_rollout(dt)
		Phase.TAXI_IN_STAND2:
			_tick_taxi_in_stand2(dt)

	_apply_aircraft_pose()
	_sync_compound_collider()
	_apply_gear_and_rotodome(dt, false)
	_update_props_and_lights(dt)

	if _crew_mount != null and is_instance_valid(_crew_mount):
		var vp := get_viewport()
		var cam := vp.get_camera_3d() if vp != null else null
		var obs_pos: Vector3 = cam.global_position if cam != null else Vector3.ZERO
		_crew_mount.sync_tick(dt, obs_pos)

	var want_parked := 1.0 if (
		(_phase == Phase.PARKED_STAND2 or _phase == Phase.SPOOL_UP_SCRAMBLE)
		and _speed < 0.25
	) else 0.0
	_obs_parked_blend = move_toward(_obs_parked_blend, want_parked, dt * 0.85)

	_telem_accum += dt
	if _telem_accum >= 0.25:
		_telem_accum = 0.0
		_push_atc_telemetry()


func _is_cinematic_playing() -> bool:
	return _game_state != null and bool(_game_state.get("cinematic_playing"))


func _check_automatic_duty_shifts() -> void:
	if _game_state == null or _is_cinematic_playing():
		return
	if _atc != null and _atc.airspace_mode == AirfieldATCController.MODE_STORM_HOLD:
		return
	if _is_held_by_commander():
		return
	var tod: float = float(_game_state.get("time_of_day"))
	var day: int = int(_game_state.get("day_count"))
	# Morning AEW&C duty shift: 08:00 - 11:00
	if tod >= 8.0 and tod < 10.75 and _last_shift1_day != day:
		_last_shift1_day = day
		_manual_scramble = false
		_start_scramble_sequence(false)
	# Afternoon AEW&C duty shift: 15:00 - 18:00
	elif tod >= 15.0 and tod < 17.75 and _last_shift2_day != day:
		_last_shift2_day = day
		_manual_scramble = false
		_start_scramble_sequence(false)


func _check_duty_shift_end() -> void:
	if _manual_scramble or _game_state == null or bool(_game_state.get("cinematic_playing")):
		return
	var tod: float = float(_game_state.get("time_of_day"))
	var in_shift1 := tod >= 8.0 and tod < 11.0
	var in_shift2 := tod >= 15.0 and tod < 18.0
	if not in_shift1 and not in_shift2:
		_begin_return_to_base(false)


func _start_scramble_sequence(is_manual: bool, emit_radio: bool = true) -> void:
	_has_takeoff_clearance = false
	_has_landing_clearance = false
	_waiting_atc = false
	_holding_for_landing = false
	_clearance_retry_t = 0.0
	_queue_hb_t = 0.0
	_set_phase(Phase.SPOOL_UP_SCRAMBLE)
	if not emit_radio:
		return
	if is_manual:
		radio_announced.emit("[AEW&C 8904] BÁO ĐỘNG XUẤT KÍCH CẢNH GIỚI! Thu sàn kỹ thuật S2, khởi động động cơ & radar EL/W-2090!")
	else:
		radio_announced.emit("[AEW&C 8904] Đến ca trực cảnh báo sớm 360 -> Khởi động tại Nhà vòm S2, chuẩn bị ra ĐB 09!")


func _begin_return_to_base(is_manual: bool, emit_radio: bool = true) -> void:
	_has_landing_clearance = false
	_holding_for_landing = false
	_clearance_retry_t = 0.0
	_queue_hb_t = 0.0
	_set_phase(Phase.DESCEND_APPROACH)
	if not emit_radio:
		return
	if is_manual:
		radio_announced.emit("[AEW&C 8904] Nhận lệnh thu hồi sân đỗ -> Rời quỹ đạo 260m, giảm độ cao tiếp cận ĐB 09!")
	else:
		radio_announced.emit("[AEW&C 8904] Hoàn tất ca trực cảnh báo sớm -> Giảm độ cao quay về hạ cánh ĐB 09!")


func _set_phase(next_phase: Phase) -> void:
	_phase = next_phase
	_phase_t = 0.0
	_sub_stage = 0
	_wp_idx = 0

	_sync_compound_collider()

	if _expansion != null:
		_expansion.set_stand2_service_active(_phase == Phase.PARKED_STAND2)
		_sync_stand2_marshaller_waving()

	if _atc != null:
		# PAPI-4 Head 09 is activated strictly when committed to Final Approach (sub_stage 2 of DESCEND_APPROACH)
		if next_phase != Phase.DESCEND_APPROACH:
			_atc.set_aircraft_landing_state(AIRCRAFT_ID, false, false)

		if next_phase == Phase.CLIMB_TO_STATION and _has_takeoff_clearance:
			_has_takeoff_clearance = false
			_atc.release_runway(CALLSIGN)
		elif next_phase == Phase.PARKED_STAND2:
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

	if next_phase == Phase.ON_STATION_ORBIT:
		radio_announced.emit("[AEW&C 8904] Đã đạt độ cao 260m (R = 1,450m) -> LINK-T ACTIVE! Quét cảnh báo sớm 360 bán kính 4.5 km.")

	_push_atc_telemetry()
	flight_phase_changed.emit(get_flight_phase())


func _sync_stand2_marshaller_waving() -> void:
	if _expansion == null or not is_instance_valid(_expansion) or not _expansion.has_method("set_stand2_marshaller_waving"):
		return
	var waving := (
		_phase == Phase.SPOOL_UP_SCRAMBLE
		or _phase == Phase.TAXI_OUT_RWY09
		or _phase == Phase.LANDING_ROLLOUT
		or _phase == Phase.TAXI_IN_STAND2
	)
	_expansion.set_stand2_marshaller_waving(waving)


func _push_atc_telemetry() -> void:
	if _atc == null or _aircraft_root == null:
		return
	var pos := _aircraft_root.global_position
	var alt_m := maxf(pos.y - RWY_Y, 0.0)
	var stand := "AIR"
	if _phase == Phase.PARKED_STAND2 or _phase == Phase.SPOOL_UP_SCRAMBLE:
		stand = "STAND-2"
	elif _phase == Phase.TAXI_OUT_RWY09:
		stand = "STAND-2"
	elif _phase == Phase.HOLD_SHORT:
		stand = "STAND-2" if not _has_takeoff_clearance else "RWY-09"
	elif _phase == Phase.TAKEOFF_ROLL or _phase == Phase.LANDING_ROLLOUT or _phase == Phase.TAXI_IN_STAND2:
		stand = "RWY-09" if pos.z < -301.5 else "STAND-2"
	_atc.update_aircraft_status(AIRCRAFT_ID, get_flight_phase(), stand, pos, alt_m, get_airspeed_knots(), get_airspeed_kmh())
	# Periodically refresh active runway lock while genuinely progressing on/approaching RWY 09
	if (_has_takeoff_clearance or _has_landing_clearance) and not _waiting_atc:
		var progressing := (
			_phase == Phase.TAKEOFF_ROLL
			or (_phase == Phase.DESCEND_APPROACH and (_sub_stage == 2 or (_sub_stage == 0 and _has_landing_clearance)))
			or _phase == Phase.LANDING_ROLLOUT
			or (_phase == Phase.HOLD_SHORT and _sub_stage == 1 and _speed > 0.35)
			or (_phase == Phase.HOLD_SHORT and _sub_stage == 2 and _phase_t < LINEUP_SPOOL_SEC + 2.0)
			or (_phase == Phase.TAXI_IN_STAND2 and (_sub_stage == 0 or _speed > 0.35))
		)
		if progressing:
			_atc.refresh_runway_lock(CALLSIGN)


# ==============================================================================
# 10 FLIGHT PHASE HANDLERS
# ==============================================================================

func _tick_parked_stand2(dt: float) -> void:
	_speed = 0.0
	_aircraft_root.position = STAND2_POS
	_cur_yaw = lerp_angle(_cur_yaw, STAND2_YAW, clampf(dt * 3.5, 0.0, 1.0))
	_cur_pitch = lerpf(_cur_pitch, 0.0, clampf(dt * 4.0, 0.0, 1.0))
	_cur_roll = lerpf(_cur_roll, 0.0, clampf(dt * 4.0, 0.0, 1.0))
	_prop_rpm_norm = move_toward(_prop_rpm_norm, 0.10, dt * 0.24)


func _tick_spool_up_scramble(dt: float) -> void:
	_speed = 0.0
	_aircraft_root.position = STAND2_POS
	_cur_yaw = lerp_angle(_cur_yaw, STAND2_YAW, clampf(dt * 3.5, 0.0, 1.0))
	_cur_pitch = lerpf(_cur_pitch, 0.0, clampf(dt * 4.0, 0.0, 1.0))
	_cur_roll = lerpf(_cur_roll, 0.0, clampf(dt * 4.0, 0.0, 1.0))
	if _is_cinematic_playing():
		_phase_t = maxf(_phase_t - dt, 0.0)
		_prop_rpm_norm = move_toward(_prop_rpm_norm, 0.16, dt * 0.25)
		return
	# Spool twin turboprops while Stand 2 maintenance deck glides back to standby (~1.54s)
	var target_rpm := clampf(0.16 + (_phase_t / SPOOL_UP_DURATION_SEC) * 0.54, 0.16, 0.70)
	_prop_rpm_norm = move_toward(_prop_rpm_norm, target_rpm, dt * 0.34)
	if _phase_t >= SPOOL_UP_DURATION_SEC:
		_set_phase(Phase.TAXI_OUT_RWY09)


func _tick_taxi_out_rwy09(dt: float) -> void:
	if _is_cinematic_playing():
		_phase_t = maxf(_phase_t - dt, 0.0)
		_speed = move_toward(_speed, 0.0, dt * 4.5)
		_prop_rpm_norm = move_toward(_prop_rpm_norm, 0.30, dt * 0.25)
		return
	# Straight-North QRA rollout from Stand 2 Alert Shelter (142, -296) -> Portal Hold-Short (142, -301.5)
	_prop_rpm_norm = move_toward(_prop_rpm_norm, 0.68, dt * 0.30)
	var pos := _aircraft_root.position
	var rem_z := pos.z - STAND2_HOLD_SHORT.z
	var target_spd := clampf(rem_z * 1.15, 1.2, 5.2)
	_speed = move_toward(_speed, target_spd, 4.0 * dt)
	pos.x = lerpf(pos.x, STAND2_POS.x, clampf(dt * 4.5, 0.0, 1.0))
	pos.z = move_toward(pos.z, STAND2_HOLD_SHORT.z, _speed * dt)
	pos.y = APRON_Y
	_cur_yaw = lerp_angle(_cur_yaw, STAND2_YAW, clampf(dt * 4.5, 0.0, 1.0))
	_cur_pitch = lerpf(_cur_pitch, 0.0, clampf(dt * 5.0, 0.0, 1.0))
	_cur_roll = lerpf(_cur_roll, 0.0, clampf(dt * 5.0, 0.0, 1.0))
	_aircraft_root.position = pos
	if absf(pos.z - STAND2_HOLD_SHORT.z) <= 0.06:
		_set_phase(Phase.HOLD_SHORT)


func _tick_hold_short(dt: float) -> void:
	if _is_cinematic_playing():
		_phase_t = maxf(_phase_t - dt, 0.0)
		_speed = move_toward(_speed, 0.0, dt * 4.5)
		_prop_rpm_norm = move_toward(_prop_rpm_norm, 0.36, dt * 0.25)
		return
	# Sub-stage 0: Hold short at Stand 2 Shelter mouth (142, -301.5, nose at -312.25) awaiting ATC RWY 09 clearance
	if _sub_stage == 0:
		_speed = move_toward(_speed, 0.0, dt * 3.8)
		var hp := _aircraft_root.position
		hp.x = lerpf(hp.x, STAND2_HOLD_SHORT.x, clampf(dt * 2.5, 0.0, 1.0))
		hp.z = maxf(hp.z - cos(_cur_yaw) * _speed * dt, STAND2_HOLD_SHORT.z)
		hp.y = lerpf(hp.y, STAND2_HOLD_SHORT.y, clampf(dt * 4.0, 0.0, 1.0))
		_aircraft_root.position = hp
		var hy_err := angle_difference(_cur_yaw, STAND2_YAW)
		_cur_yaw = wrapf(_cur_yaw + clampf(hy_err, -TAXI_TURN_RATE_RAD_S * dt, TAXI_TURN_RATE_RAD_S * dt), -PI, PI)
		_cur_pitch = lerpf(_cur_pitch, 0.0, clampf(dt * 4.5, 0.0, 1.0))
		_cur_roll = lerpf(_cur_roll, 0.0, clampf(dt * 4.5, 0.0, 1.0))
		_prop_rpm_norm = move_toward(_prop_rpm_norm, 0.58, dt * 0.25)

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

	# Sub-stage 1: Straight North out of Stand 2 onto RWY 09 -> back-taxi West to (-152, -327) -> tight R=1.0m 180-deg pivot!
	# Center strictly stays X >= -153.5 & Z in [-327..-325] -> nose >= -164.2 (clears -170) & wingtips clear -339.2 & -312.8!
	if _sub_stage == 1:
		_prop_rpm_norm = move_toward(_prop_rpm_norm, 0.74, dt * 0.30)
		if _rwy_turn_stage == 0:
			var finished := _follow_ground_waypoints(QRA_BACK_TAXI_RWY09_PTS, TAXI_MAX_SPEED_MPS, TAXI_TURN_RATE_RAD_S, dt)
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
	_prop_rpm_norm = move_toward(_prop_rpm_norm, 1.0, dt * 0.38)
	if _phase_t >= LINEUP_SPOOL_SEC and absf(ly_err) <= 0.04 and _speed <= 0.25:
		_set_phase(Phase.TAKEOFF_ROLL)


func _tick_takeoff_roll(dt: float) -> void:
	_prop_rpm_norm = 1.0
	# Smooth 2.2s thrust spool ramp -> real accel ~4.44 m/s^2 tapering gently with aero drag (~228-242m of 328m RWY 09!)
	var spool := clampf(_phase_t / TAKEOFF_SPOOL_SEC, 0.0, 1.0)
	var thrust_accel := 4.44 * lerpf(0.18, 1.0, spool * spool * (3.0 - 2.0 * spool))
	var aero_drag := 0.00062 * _speed * _speed
	var net_accel := maxf(thrust_accel - aero_drag, 0.7)
	_speed = minf(_speed + net_accel * dt, 62.0)

	var pos := _aircraft_root.position
	_cur_yaw = lerp_angle(_cur_yaw, -PI * 0.5, clampf(dt * 3.4, 0.0, 1.0))
	_cur_roll = lerpf(_cur_roll, 0.0, clampf(dt * 4.5, 0.0, 1.0))

	# Single clean Vr threshold (41 m/s): rotate smoothly at 3.0 deg/s to 9.8 deg AND lift off simultaneously (0 tailstrike!)
	var climb_vy := 0.0
	if _speed >= TAKEOFF_VR_MPS:
		_cur_pitch = move_toward(_cur_pitch, deg_to_rad(9.8), deg_to_rad(3.0) * dt)
		var excess_v := maxf(_speed - TAKEOFF_VR_MPS, 0.0)
		var pitch_frac := clampf(_cur_pitch / deg_to_rad(9.5), 0.0, 1.0)
		climb_vy = clampf((0.80 + excess_v * 0.74) * pitch_frac, 0.0, MAX_CLIMB_RATE_MPS)
		pos.y += climb_vy * dt
	else:
		pos.y = RWY_Y
		_cur_pitch = move_toward(_cur_pitch, 0.0, deg_to_rad(4.0) * dt)

	var horiz_spd := sqrt(maxf(_speed * _speed - climb_vy * climb_vy, 0.0))
	pos.x += -sin(_cur_yaw) * horiz_spd * dt
	pos.z = lerpf(pos.z - cos(_cur_yaw) * horiz_spd * dt, RWY_Z, clampf(dt * 3.2, 0.0, 1.0))

	_aircraft_root.position = pos
	if (pos.x >= 170.0 and pos.y >= RWY_Y + 9.0) or pos.x >= 225.0:
		_set_phase(Phase.CLIMB_TO_STATION)


func _tick_climb_to_station(dt: float) -> void:
	_prop_rpm_norm = 0.98
	_speed = move_toward(_speed, CLIMB_SPEED_MPS, 4.8 * dt)
	var pos := _aircraft_root.position
	if _wp_idx >= CLIMB_TO_ORBIT_PTS.size():
		_enter_station_orbit()
		return

	var target := CLIMB_TO_ORBIT_PTS[_wp_idx]
	var to_t := target - pos
	var r_min := (_speed * _speed) / (9.81 * tan(MAX_BANK_RAD))
	if _should_advance_air_wp(CLIMB_TO_ORBIT_PTS, _wp_idx, pos, 145.0, r_min):
		_wp_idx += 1
		if _wp_idx >= CLIMB_TO_ORBIT_PTS.size():
			_enter_station_orbit()
			return
		target = CLIMB_TO_ORBIT_PTS[_wp_idx]
		to_t = target - pos

	var desired_yaw := atan2(-to_t.x, -to_t.z)
	var turn_res := _coordinated_turn_step(_cur_yaw, desired_yaw, _cur_roll, _speed, MAX_BANK_RAD, 2.6, dt)
	_cur_yaw = turn_res.x
	_cur_roll = turn_res.y

	# Realistic AEW&C climb rate <= 7.8 m/s
	var alt_err := target.y - pos.y
	var desired_vy := clampf(alt_err * 0.22, -5.5, MAX_CLIMB_RATE_MPS)
	var desired_pitch := clampf(asin(clampf(desired_vy / maxf(_speed, 26.0), -0.14, 0.18)), deg_to_rad(-6.0), deg_to_rad(10.0))
	_cur_pitch = lerpf(_cur_pitch, desired_pitch, clampf(dt * 2.4, 0.0, 1.0))

	var vy_act := clampf(sin(_cur_pitch) * _speed, -6.0, MAX_CLIMB_RATE_MPS)
	var h_spd := sqrt(maxf(_speed * _speed - vy_act * vy_act, 0.0))
	pos.x += -sin(_cur_yaw) * h_spd * dt
	pos.z += -cos(_cur_yaw) * h_spd * dt
	pos.y = clampf(pos.y + vy_act * dt, 10.0, STATION_ALT_Y + 6.0)
	_aircraft_root.position = pos


func _enter_station_orbit() -> void:
	var p := _aircraft_root.position
	_orbit_angle = atan2(p.z - STATION_CENTER.z, p.x - STATION_CENTER.x)
	_set_phase(Phase.ON_STATION_ORBIT)


func _tick_on_station_orbit(dt: float) -> void:
	_prop_rpm_norm = 0.92
	_speed = move_toward(_speed, STATION_SPEED_MPS, 4.5 * dt)

	# Smooth clockwise circular AEW&C patrol orbit at Y = 260.0m, R = 1,450.0m centered on Truong Sa (0, 260, -200)
	var omega := _speed / STATION_RADIUS_M
	_orbit_angle = wrapf(_orbit_angle + omega * dt, -PI, PI)
	var ox := STATION_CENTER.x + cos(_orbit_angle) * STATION_RADIUS_M
	var oz := STATION_CENTER.z + sin(_orbit_angle) * STATION_RADIUS_M
	var pos := _aircraft_root.position
	var cur_vy := clampf((STATION_ALT_Y - pos.y) * 0.22, -5.5, MAX_CLIMB_RATE_MPS)
	var target_y := clampf(pos.y + cur_vy * dt, 120.0, STATION_ALT_Y + 4.0)
	var ideal_pos := Vector3(ox, target_y, oz)
	_aircraft_root.position = Vector3(
		lerpf(pos.x, ideal_pos.x, clampf(dt * 2.2, 0.0, 1.0)),
		target_y,
		lerpf(pos.z, ideal_pos.z, clampf(dt * 2.2, 0.0, 1.0))
	)

	# Exact clockwise tangent vector: dx/dtheta = -sin(theta), dz/dtheta = +cos(theta)
	var tx := -sin(_orbit_angle)
	var tz := cos(_orbit_angle)
	var desired_yaw := atan2(-tx, -tz)
	_cur_yaw = lerp_angle(_cur_yaw, desired_yaw, clampf(dt * 2.8, 0.0, 1.0))
	var target_pitch := clampf(asin(clampf(cur_vy / maxf(_speed, 26.0), -0.14, 0.16)), deg_to_rad(-6.0), deg_to_rad(8.0))
	_cur_pitch = lerpf(_cur_pitch, target_pitch, clampf(dt * 2.4, 0.0, 1.0))
	# Physical inward starboard bank for clockwise right-hand orbit: -atan2(V^2, R * g) (~ -25.3 deg @ 82 m/s, R=1450m!)
	var phys_bank := -atan2(_speed * _speed, STATION_RADIUS_M * 9.81)
	_cur_roll = lerpf(_cur_roll, phys_bank, clampf(dt * 2.2, 0.0, 1.0))


func _tick_descend_approach(dt: float) -> void:
	var pos := _aircraft_root.position

	# Sub-stage 0: Descend smoothly from Y = 260m via wide NW-to-West vector points to RWY 09 Final (-1700, 102, -326)
	if _sub_stage == 0:
		_prop_rpm_norm = 0.86
		var target_spd := 46.0 if _wp_idx >= DESCEND_VECTOR_PTS.size() - 2 else 54.0
		_speed = move_toward(_speed, target_spd, 6.0 * dt)
		var target := DESCEND_VECTOR_PTS[_wp_idx]
		var to_t := target - pos
		var r_min := (_speed * _speed) / (9.81 * tan(MAX_BANK_RAD))
		var pass_r := 145.0 if _wp_idx < DESCEND_VECTOR_PTS.size() - 1 else 90.0
		if _should_advance_air_wp(DESCEND_VECTOR_PTS, _wp_idx, pos, pass_r, r_min):
			_wp_idx += 1
			if _wp_idx >= DESCEND_VECTOR_PTS.size():
				_request_aewc_landing_clearance()
				return
			target = DESCEND_VECTOR_PTS[_wp_idx]
			to_t = target - pos

		var desired_yaw := atan2(-to_t.x, -to_t.z)
		var turn_res := _coordinated_turn_step(_cur_yaw, desired_yaw, _cur_roll, _speed, MAX_BANK_RAD, 2.8, dt)
		_cur_yaw = turn_res.x
		_cur_roll = turn_res.y

		# Stay safely above 198m whenever crossing East of X = -1050 so island/CASA/C-295M/UAV airspace stays clear!
		var safe_alt := maxf(target.y, 198.0) if pos.x > -1050.0 else target.y
		var desired_vy := clampf((safe_alt - pos.y) * 0.22, -6.5, MAX_CLIMB_RATE_MPS)
		var desired_pitch := clampf(asin(clampf(desired_vy / maxf(_speed, 26.0), -0.15, 0.16)), deg_to_rad(-7.5), deg_to_rad(7.0))
		_cur_pitch = lerpf(_cur_pitch, desired_pitch, clampf(dt * 2.4, 0.0, 1.0))

		var vy_act := clampf(sin(_cur_pitch) * _speed, -6.8, MAX_CLIMB_RATE_MPS)
		var h_spd := sqrt(maxf(_speed * _speed - vy_act * vy_act, 0.0))
		pos.x += -sin(_cur_yaw) * h_spd * dt
		pos.z += -cos(_cur_yaw) * h_spd * dt
		pos.y = clampf(pos.y + vy_act * dt, 92.0, STATION_ALT_Y + 10.0)
		_aircraft_root.position = pos
		return

	# Sub-stage 1: North Holding Orbit centered (-1620, 195, -780), R = 420m (50m above C-295M 145m hold!)
	# CCW orbit at 42.5 m/s -> physical bank ~ +23.7 deg; leaves hold to descend ONLY when RWY 09 is free (never hogs lock!)
	if _sub_stage == 1:
		_prop_rpm_norm = 0.84
		_speed = move_toward(_speed, HOLD_SPEED_MPS, 5.5 * dt)
		var near_theta := atan2(-(pos.z - HOLD_ORBIT_CENTER.z), pos.x - HOLD_ORBIT_CENTER.x)
		_hold_orbit_angle = wrapf(near_theta + 0.46, -PI, PI)
		var hx := HOLD_ORBIT_CENTER.x + cos(_hold_orbit_angle) * HOLD_ORBIT_RADIUS
		var hz := HOLD_ORBIT_CENTER.z - sin(_hold_orbit_angle) * HOLD_ORBIT_RADIUS
		var to_h := Vector3(hx - pos.x, 0.0, hz - pos.z)
		var desired_yaw_h := atan2(-to_h.x, -to_h.z)
		var turn_h := _coordinated_turn_step(_cur_yaw, desired_yaw_h, _cur_roll, _speed, deg_to_rad(24.0), 2.8, dt)
		_cur_yaw = turn_h.x
		_cur_roll = turn_h.y

		var vy_h := clampf((HOLD_ORBIT_ALT_Y - pos.y) * 0.22, -5.5, MAX_CLIMB_RATE_MPS)
		var pitch_h := clampf(asin(clampf(vy_h / maxf(_speed, 26.0), -0.16, 0.18)), deg_to_rad(-7.0), deg_to_rad(8.0))
		_cur_pitch = lerpf(_cur_pitch, pitch_h, clampf(dt * 2.4, 0.0, 1.0))

		var vy_act_h := clampf(sin(_cur_pitch) * _speed, -6.0, MAX_CLIMB_RATE_MPS)
		var h_spd_h := sqrt(maxf(_speed * _speed - vy_act_h * vy_act_h, 0.0))
		pos.x += -sin(_cur_yaw) * h_spd_h * dt
		pos.z += -cos(_cur_yaw) * h_spd_h * dt
		pos.y = clampf(pos.y + vy_act_h * dt, HOLD_ORBIT_ALT_Y - 25.0, STATION_ALT_Y + 8.0)
		_aircraft_root.position = pos

		# Non-locking 2.0s waiting queue heartbeat so AEW&C stays stably visible in ATC queue & keeps FIFO turn
		if _atc != null and not _has_landing_clearance and _atc.has_method("register_waiting_queue"):
			_queue_hb_t -= dt
			if _queue_hb_t <= 0.0:
				_queue_hb_t = 2.0
				_atc.call("register_waiting_queue", CALLSIGN, "runway", "landing", 1)

		_clearance_retry_t -= dt
		if _is_held_by_commander():
			return

		# When on West/North-West side of hold, leave hold ONLY when ATC actually grants landing clearance!
		if pos.x <= -1740.0 and pos.z <= -580.0:
			if _clearance_retry_t <= 0.0:
				_clearance_retry_t = 1.0
				if _atc == null or _atc.request_landing_clearance(CALLSIGN):
					_has_landing_clearance = true
					_holding_for_landing = false
					_queue_hb_t = 0.0
					_sub_stage = 0
					_wp_idx = 1
					flight_phase_changed.emit(get_flight_phase())
		return

	# Sub-stage 2: Committed Final Approach along Runway 09 centerline (Z = -326.0, driving PAPI-4 Head 09!)
	_prop_rpm_norm = 0.78
	var rem_x := TOUCHDOWN_AIM_X - pos.x
	var h_agl := maxf(pos.y - RWY_Y, 0.0)
	var in_flare := (h_agl <= FLARE_START_AGL_M and pos.x >= -320.0)

	# Smooth final speed schedule: 54 m/s -> 35.5 m/s on glideslope, bleeding gently to 32.5 m/s through flare!
	var approach_t := clampf((pos.x - (-1700.0)) / (TOUCHDOWN_AIM_X - (-1700.0)), 0.0, 1.0)
	var target_spd := lerpf(54.0, 35.5, approach_t)
	if in_flare:
		var flare_u := clampf(1.0 - (h_agl / FLARE_START_AGL_M), 0.0, 1.0)
		target_spd = lerpf(35.5, 32.5, flare_u)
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


func _request_aewc_landing_clearance() -> void:
	if _has_landing_clearance or _atc == null:
		_has_landing_clearance = true
		_holding_for_landing = false
		_sub_stage = 2
		if _atc != null:
			_atc.set_aircraft_landing_state(AIRCRAFT_ID, true, false)
		flight_phase_changed.emit(get_flight_phase())
		return
	if not _is_held_by_commander() and _atc.request_landing_clearance(CALLSIGN):
		_has_landing_clearance = true
		_holding_for_landing = false
		_queue_hb_t = 0.0
		_sub_stage = 2
		_atc.set_aircraft_landing_state(AIRCRAFT_ID, true, false)
		flight_phase_changed.emit(get_flight_phase())
	else:
		if _is_held_by_commander() and _atc.has_method("register_waiting_queue"):
			_atc.call("register_waiting_queue", CALLSIGN, "runway", "landing", 1)
		_holding_for_landing = true
		_sub_stage = 1
		_clearance_retry_t = 0.0
		_queue_hb_t = 2.0
		var p := _aircraft_root.position
		_hold_orbit_angle = atan2(-(p.z - HOLD_ORBIT_CENTER.z), p.x - HOLD_ORBIT_CENTER.x)
		flight_phase_changed.emit(get_flight_phase())


func _tick_landing_rollout(dt: float) -> void:
	_prop_rpm_norm = move_toward(_prop_rpm_norm, 0.56, dt * 0.28)
	var pos := _aircraft_root.position

	# Smooth nosewheel derotation (+6.0 deg -> 0 deg over 2.0s)
	var derot_u := clampf(_phase_t / DEROTATE_DURATION_SEC, 0.0, 1.0)
	var derot_s := derot_u * derot_u * (3.0 - 2.0 * derot_u)
	_cur_pitch = lerpf(_touchdown_pitch_rad, 0.0, derot_s)

	# Realistic deceleration 3.4-3.8 m/s^2 (0.35-0.39 G) along RWY 09/27 straight to Stand 2 alignment X = +142.0
	var exit_x := RWY_S2_TURNOFF.x
	var rem := maxf(exit_x - pos.x, 0.0)
	var desired_spd := clampf(sqrt(2.0 * 3.45 * rem), 1.2, 36.0)
	if rem > 45.0:
		desired_spd = minf(desired_spd, maxf(TAXI_MAX_SPEED_MPS, sqrt(2.0 * 3.45 * (rem - 25.0))))
	_speed = move_toward(_speed, desired_spd, 3.85 * dt)

	var z_err := RWY_Z - pos.z
	var steer_yaw := wrapf(-PI * 0.5 + clampf(atan2(-28.0, -z_err) + PI * 0.5, -0.18, 0.18), -PI, PI)
	var y_err := angle_difference(_cur_yaw, steer_yaw)
	_cur_yaw = wrapf(_cur_yaw + clampf(y_err, -TAXI_TURN_RATE_RAD_S * dt, TAXI_TURN_RATE_RAD_S * dt), -PI, PI)
	_cur_roll = lerpf(_cur_roll, 0.0, clampf(dt * 5.0, 0.0, 1.0))

	pos.x += -sin(_cur_yaw) * _speed * dt
	pos.z += -cos(_cur_yaw) * _speed * dt
	pos.y = RWY_Y
	_aircraft_root.position = pos

	if pos.x >= exit_x - 0.35:
		_set_phase(Phase.TAXI_IN_STAND2)


func _tick_taxi_in_stand2(dt: float) -> void:
	_prop_rpm_norm = move_toward(_prop_rpm_norm, 0.54, dt * 0.24)

	# Sub-stage 2: Ground recall while on Runway 09 -> pivot smoothly East (-PI/2) first, then taxi forward nose-first to Stand 2 turnoff!
	if _sub_stage == 2:
		var pos_r := _aircraft_root.position
		var east_yaw := -PI * 0.5
		var yaw_err_r := angle_difference(_cur_yaw, east_yaw)
		if absf(yaw_err_r) > 0.10:
			var turn_dir := -1.0 if absf(yaw_err_r) > 2.9 else signf(yaw_err_r)
			_speed = move_toward(_speed, 0.0, dt * 3.8)
			var max_step := TAXI_TURN_RATE_RAD_S * dt
			var step_ang := turn_dir * minf(absf(yaw_err_r), max_step)
			_cur_yaw = wrapf(_cur_yaw + step_ang, -PI, PI)
			pos_r.y = lerpf(pos_r.y, RWY_Y, clampf(dt * 5.0, 0.0, 1.0))
			pos_r.z = lerpf(pos_r.z, RWY_Z, clampf(dt * 2.0, 0.0, 1.0))
		else:
			_cur_yaw = wrapf(_cur_yaw + clampf(yaw_err_r, -TAXI_TURN_RATE_RAD_S * dt, TAXI_TURN_RATE_RAD_S * dt), -PI, PI)
			var rem_e := maxf(RWY_S2_TURNOFF.x - pos_r.x, 0.0)
			var target_e_spd := clampf(rem_e * 0.55, 1.4, TAXI_MAX_SPEED_MPS)
			_speed = move_toward(_speed, target_e_spd, 4.0 * dt)
			pos_r.x += -sin(_cur_yaw) * _speed * dt
			pos_r.y = RWY_Y
			pos_r.z = lerpf(pos_r.z - cos(_cur_yaw) * _speed * dt, RWY_Z, clampf(dt * 3.5, 0.0, 1.0))
		_cur_pitch = lerpf(_cur_pitch, 0.0, clampf(dt * 5.0, 0.0, 1.0))
		_cur_roll = lerpf(_cur_roll, 0.0, clampf(dt * 5.0, 0.0, 1.0))
		_aircraft_root.position = pos_r
		if pos_r.x >= RWY_S2_TURNOFF.x - 0.35:
			_sub_stage = 0
			flight_phase_changed.emit(get_flight_phase())
		return

	# Sub-stage 0: Smooth 90-deg left pivot on Runway at (142, -326) from East (-PI/2) -> North (0.0) at nosewheel rate
	if _sub_stage == 0:
		_speed = move_toward(_speed, 0.0, dt * 3.8)
		_aircraft_root.position = _aircraft_root.position.lerp(RWY_S2_TURNOFF, clampf(dt * 2.5, 0.0, 1.0))
		var yaw_err := angle_difference(_cur_yaw, STAND2_YAW)
		_cur_yaw = wrapf(_cur_yaw + clampf(yaw_err, -TAXI_TURN_RATE_RAD_S * dt, TAXI_TURN_RATE_RAD_S * dt), -PI, PI)
		_cur_pitch = lerpf(_cur_pitch, 0.0, clampf(dt * 5.0, 0.0, 1.0))
		_cur_roll = lerpf(_cur_roll, 0.0, clampf(dt * 5.0, 0.0, 1.0))
		if absf(yaw_err) <= 0.03:
			_cur_yaw = STAND2_YAW
			_sub_stage = 1
		return

	# Sub-stage 1: Turboprop reverse-pitch power-back straight South along X = 142.0 into Stand 2 Alert Shelter!
	var pos := _aircraft_root.position
	var rem := STAND2_POS.z - pos.z
	var target_spd := clampf(rem * 0.65, 1.2, 4.2)
	_speed = move_toward(_speed, target_spd, 3.8 * dt)
	pos.x = lerpf(pos.x, STAND2_POS.x, clampf(dt * 4.5, 0.0, 1.0))
	pos.z = move_toward(pos.z, STAND2_POS.z, _speed * dt)
	pos.y = lerpf(pos.y, APRON_Y, clampf(dt * 3.5, 0.0, 1.0))
	_cur_yaw = lerp_angle(_cur_yaw, STAND2_YAW, clampf(dt * 4.5, 0.0, 1.0))
	_cur_pitch = lerpf(_cur_pitch, 0.0, clampf(dt * 5.0, 0.0, 1.0))
	_cur_roll = lerpf(_cur_roll, 0.0, clampf(dt * 5.0, 0.0, 1.0))
	_aircraft_root.position = pos

	# Release Runway 09/27 lock as soon as nose clears Runway edge (Z >= -301.5 -> nose at -312.25 < -312.8!)
	if _has_landing_clearance and _atc != null and pos.z >= STAND2_HOLD_SHORT.z:
		_has_landing_clearance = false
		_atc.set_aircraft_landing_state(AIRCRAFT_ID, false, false)
		_atc.release_runway(CALLSIGN)

	if absf(pos.z - STAND2_POS.z) <= 0.06:
		_cur_yaw = STAND2_YAW
		_speed = 0.0
		_set_phase(Phase.PARKED_STAND2)
		radio_announced.emit("[AEW&C 8904] Đã lùi vào Nhà vòm trực chiến S2 an toàn -> Chuyển chế độ trực sẵn sàng (STANDBY).")


# ==============================================================================
# GROUND WAYPOINT FOLLOWER, POSE, GEAR, ROTODOME & LIGHTS (ZERO ALLOC)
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


func _apply_gear_and_rotodome(dt: float, immediate: bool) -> void:
	# 1. Landing gear smooth retract above 18m AGL (hides GearRoot in flight -> saves 1 DC!)
	var agl := maxf(_aircraft_root.position.y - RWY_Y, 0.0) if _aircraft_root != null else 0.0
	var want_gear := 1.0
	if _phase == Phase.ON_STATION_ORBIT:
		want_gear = 0.0
	elif _phase == Phase.CLIMB_TO_STATION and agl > GEAR_RETRACT_AGL_M:
		want_gear = 0.0
	elif _phase == Phase.TAKEOFF_ROLL and agl > GEAR_RETRACT_AGL_M:
		want_gear = 0.0
	elif _phase == Phase.DESCEND_APPROACH and _sub_stage < 2:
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

	# 2. Iconic EL/W-2090 360-degree Radar Rotodome spin (1.8 rad/s on station, smooth spin-up/down!)
	var target_dome_spd := 0.0
	match _phase:
		Phase.ON_STATION_ORBIT:
			target_dome_spd = ROTODOME_SPIN_RAD_S
		Phase.CLIMB_TO_STATION:
			target_dome_spd = ROTODOME_SPIN_RAD_S * 0.92
		Phase.DESCEND_APPROACH:
			target_dome_spd = 0.45 if _sub_stage >= 2 else ROTODOME_SPIN_RAD_S * 0.78
		Phase.SPOOL_UP_SCRAMBLE, Phase.TAXI_OUT_RWY09, Phase.HOLD_SHORT, Phase.TAKEOFF_ROLL:
			target_dome_spd = 0.35
		_:
			target_dome_spd = 0.0

	if immediate:
		_rotodome_speed = target_dome_spd
	else:
		_rotodome_speed = move_toward(_rotodome_speed, target_dome_spd, dt * 0.65)

	if _rotodome_speed > 0.001:
		_rotodome_angle = wrapf(_rotodome_angle + _rotodome_speed * dt, 0.0, TAU)
		if _rotodome_pivot != null:
			_rotodome_pivot.rotation.y = _rotodome_angle


func _update_props_and_lights(dt: float) -> void:
	var spin := lerpf(2.5, 44.0, _prop_rpm_norm) * dt
	if _prop_left != null:
		_prop_left.rotation.z += spin
	if _prop_right != null:
		_prop_right.rotation.z -= spin

	# Aviation double-pulse strobe (offset phase slightly from C-295M so airfield looks natural!)
	if _strobe_mat != null:
		var cyc := fposmod(_anim_t + 0.48, 1.35)
		var flash := 1.0 if (cyc < 0.08 or (cyc > 0.16 and cyc < 0.24)) else 0.0
		_strobe_mat.emission_energy_multiplier = 1.65 + flash * 5.2

	# Additive volumetric landing/taxi cone active at dusk/night or storm while moving/flying (0 dynamic lights!)
	if _landing_beam != null:
		var cur_night: float = float(_game_state.get("night_factor")) if _game_state != null else 0.0
		var cur_storm: float = float(_game_state.get("storm_factor")) if _game_state != null else 0.0
		var active := (cur_night > 0.28 or cur_storm > 0.42) and _phase != Phase.PARKED_STAND2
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
	_aircraft_root.name = "C295Aewc8904"
	add_child(_aircraft_root)

	# Compound Jolt AnimatableBody3D collider scaled by MODEL_SCALE including EL/W-2090 Rotodome (AGL <= 4.0m)
	var s := MODEL_SCALE
	var box_specs: Array[Dictionary] = [
		{"pos": Vector3(0.0, 2.15 * s, -0.30 * s), "size": Vector3(3.10 * s, 4.10 * s, 22.80 * s)},
		{"pos": Vector3(0.0, 4.20 * s, -0.75 * s), "size": Vector3(25.60 * s, 0.90 * s, 3.10 * s)},
		{"pos": Vector3(-3.85 * s, 3.55 * s, -1.65 * s), "size": Vector3(1.30 * s, 1.35 * s, 6.20 * s)},
		{"pos": Vector3(3.85 * s, 3.55 * s, -1.65 * s), "size": Vector3(1.30 * s, 1.35 * s, 6.20 * s)},
		{"pos": Vector3(0.0, 6.35 * s, 9.95 * s), "size": Vector3(0.85 * s, 4.70 * s, 4.20 * s)},
		{"pos": Vector3(0.0, 8.42 * s, 11.00 * s), "size": Vector3(9.20 * s, 0.50 * s, 2.15 * s)},
		{"pos": Vector3(0.0, 5.95 * s, 0.60 * s), "size": Vector3(5.30 * s, 3.10 * s, 5.30 * s)},
	]
	_hull_collider_data = AircraftColliderUtils.build_compound_body(_aircraft_root, "C295Aewc_CompoundCollider", box_specs)
	AircraftColliderUtils.set_compound_enabled(_hull_collider_data, true)

	var m_res: Dictionary = C295ModelBuilder.build_c295(_aircraft_root, "aewc_8904", MODEL_SCALE)
	_model_root = m_res.get("root", null) as Node3D
	_prop_left = m_res.get("prop_left", null) as Node3D
	_prop_right = m_res.get("prop_right", null) as Node3D
	_gear_root = m_res.get("gear_root", null) as Node3D
	_strobe_mat = m_res.get("strobe_mat", null) as StandardMaterial3D
	_landing_beam = m_res.get("landing_beam", null) as MeshInstance3D
	_rotodome_pivot = m_res.get("rotodome_pivot", null) as Node3D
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
	var pilot_ids: PackedStringArray = PackedStringArray(["pil_aewc_1", "pil_aewc_2"])
	var slot_defs: Array[Dictionary] = []
	for si in range(C295ModelBuilder.COCKPIT_SEAT_SLOTS.size()):
		var sd: Dictionary = C295ModelBuilder.COCKPIT_SEAT_SLOTS[si].duplicate()
		sd["npc_id"] = pilot_ids[si] if si < pilot_ids.size() else ""
		sd["pose"] = "sit_pilot_stick"
		sd["helmet"] = "heli_helmet"
		sd["force_visible"] = false
		slot_defs.append(sd)
	_crew_mount = VehicleCrewVisualMount.new()
	_crew_mount.name = "C295AEWC_CrewMount"
	add_child(_crew_mount)
	_crew_mount.setup_slots(mount_parent, slot_defs)
	if _living_ai != null and is_instance_valid(_living_ai):
		_crew_mount.bind_living_ai(_living_ai)
