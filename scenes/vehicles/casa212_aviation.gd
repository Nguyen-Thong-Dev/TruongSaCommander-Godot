extends Node3D
class_name Casa212Aviation

## Autonomous CASA-212 Maritime Patrol Aircraft operating continuously on Truong Sa Runway 09/27 (z = -326.0).
## Cycle: Parked Apron (16, 2.57, -294) -> West Taxiway (Hold-Short Z = -298.0) -> Runway 09 Threshold (-158, 2.60, -326)
## -> Straight East Takeoff -> Climb to 95m -> Wide Scenic Archipelago Patrol Orbit
## -> Straight Final Approach Axis 09 -> Flare & Touchdown -> STOL Decelerate -> West Taxiway -> Apron.
## Zero dynamic lights (emissive nav strobes + additive night landing beam), zero per-frame allocations.

signal flight_phase_changed(phase_name: String)

enum Phase {
	PARKED_APRON,
	TAXI_TO_RWY09,
	LINEUP_HOLD,
	TAKEOFF_ROLL,
	CLIMB_OUT,
	PATROL_ORBIT,
	FINAL_APPROACH,
	LANDING_ROLLOUT,
	TAXI_TO_APRON,
}

const AIRCRAFT_ID: String = "casa212"
const CALLSIGN: String = "CASA-212 8981"
const APRON_STAND := Vector3(16.0, 2.57, -294.0)
const RWY_Z: float = -326.0
const RWY_Y: float = 2.60
const APRON_Y: float = 2.57
const RWY09_THRESH := Vector3(-148.0, 2.60, -326.0)
const WEST_HOLD_SHORT_Z: float = -298.0
const WEST_HOLD_SHORT_POS := Vector3(-46.0, 2.57, -298.0)
const CRUISE_ALT: float = 95.0
const GO_AROUND_ALT: float = 125.0
const GO_AROUND_HELD_ALT: float = 135.0
const CRUISE_SPEED_MPS: float = 48.0
const GO_AROUND_SPEED_MPS: float = 29.0 # Flaps-15 holding speed: R_min = 192.5m < 207m oval semi-width!
const TAKEOFF_VR_MPS: float = 36.0
const TAKEOFF_SPOOL_SEC: float = 2.2
const MAX_CLIMB_RATE_MPS: float = 6.5
const MAX_BANK_RAD: float = 0.4101524 # deg_to_rad(23.5)
const GLIDE_SLOPE_TAN: float = 0.0629 # 3.60 deg glideslope (clears West fence @ ~6.3m, Nam Yet @ ~80m)
const TOUCHDOWN_AIM_X: float = -122.0
const FLARE_START_AGL_M: float = 9.5
const DEROTATE_DURATION_SEC: float = 2.0
const TAXI_MAX_SPEED_MPS: float = 6.5
const TAXI_TURN_RATE_RAD_S: float = 0.48
const RWY_TURN_START_X: float = -152.0
const RWY_TURN_RADIUS_M: float = 1.0 # Differential-brake pivot arc: center stays Z[-327..-325], wingtips clear -339.2 & -312.8!
const COCKPIT_EYE_LOCAL := Vector3(0.0, 2.95, -7.55)
const TAIL_CAM_LOCAL := Vector3(0.0, 6.5, 22.0)

## Pre-allocated taxi routes (zero alloc at runtime)
## Back-taxi gently offsets 1.0m North to (-152, -327) then executes smooth R=1.0m 180-deg left pivot -> Z in [-327..-325]!
const TAXI_OUT_PTS: Array[Vector3] = [
	Vector3(16.0, 2.57, -294.0),
	Vector3(-38.0, 2.57, -294.0),
	Vector3(-46.0, 2.57, -298.0),
	Vector3(-46.0, 2.59, -323.5),
	Vector3(-56.0, 2.60, -326.0),
	Vector3(-130.0, 2.60, -326.0),
	Vector3(-152.0, 2.60, -327.0),
]

## Vacate Runway 09 via West Taxiway (X = -46.0) -> smooth apron loop arriving facing West (+PI/2) at APRON_STAND!
const TAXI_IN_PTS: Array[Vector3] = [
	Vector3(-46.0, 2.60, -326.0),
	Vector3(-46.0, 2.59, -318.0),
	Vector3(-46.0, 2.57, -298.0),
	Vector3(-38.0, 2.57, -294.0),
	Vector3(6.0, 2.57, -294.0),
	Vector3(21.0, 2.57, -290.5),
	Vector3(25.5, 2.57, -294.0),
	Vector3(16.0, 2.57, -294.0),
]

## Standard 420m-wide CCW oval racetrack go-around geometry North of RWY 09 (Z in [-740..-326], Y = 125m, R = 207m)
const GO_AROUND_EAST_X: float = -1050.0
const GO_AROUND_WEST_X: float = -1950.0
const GO_AROUND_CENTER_Z: float = -533.0
const GO_AROUND_RADIUS_M: float = 207.0

## Wide coordinated-turn archipelago patrol orbit at Y = 95m (every leg >= 1.4*R_min, gentle corners -> zero waypoint trapping!)
const PATROL_PTS: Array[Vector3] = [
	Vector3(1050.0, 95.0, -326.0),
	Vector3(1900.0, 95.0, 280.0),
	Vector3(1650.0, 95.0, 1250.0),
	Vector3(620.0, 95.0, 1720.0),
	Vector3(-820.0, 95.0, 1620.0),
	Vector3(-2100.0, 95.0, 1080.0),
	Vector3(-2620.0, 95.0, 180.0),
	Vector3(-2320.0, 95.0, -326.0),
	Vector3(-1640.0, 95.0, -326.0),
]

static var _live_instances: int = 0

var _aircraft_root: Node3D = null
var _hull_collider_data: Dictionary = {}
var _prop_left: Node3D = null
var _prop_right: Node3D = null
var _prop_disc_mat: StandardMaterial3D = null
var _strobe_mat: StandardMaterial3D = null
var _beacon_mat: StandardMaterial3D = null
var _landing_beam: MeshInstance3D = null
var _game_state: Node = null
var _atc: AirfieldATCController = null
var _living_ai: Node = null
var _crew_mount: VehicleCrewVisualMount = null

var _phase: Phase = Phase.PARKED_APRON
var _phase_t: float = 8.0  # Starts near end of parked turnaround so player sees sortie quickly!
var _wp_idx: int = 0
var _speed: float = 0.0
var _prop_rpm_norm: float = 0.20
var _cur_yaw: float = PI * 0.5  # Facing West (-X) on apron stand
var _cur_pitch: float = 0.0
var _cur_roll: float = 0.0
var _anim_t: float = 0.0
var _has_takeoff_clearance: bool = false
var _has_landing_clearance: bool = false
var _waiting_atc: bool = false
var _go_around_holding: bool = false
var _go_around_idx: int = 0
var _go_around_hb_t: float = 0.0
var _clearance_retry_t: float = 0.0
var _telem_accum: float = 0.0
var _touchdown_pitch_rad: float = 0.0
var _taxi_in_stage: int = 0
var _taxi_out_turn_stage: int = 0
var _rwy_turn_phi: float = 0.0
var _rwy_turn_start: Vector3 = Vector3.ZERO
var _backtrack_turn_x: float = 20.0
var _backtrack_turn_phi: float = 0.0


func _ready() -> void:
	_live_instances += 1
	add_to_group("airfield_aircraft")
	_game_state = get_node_or_null("/root/GameState")
	_build_aircraft_visuals()
	_aircraft_root.position = APRON_STAND
	_cur_yaw = PI * 0.5
	_apply_aircraft_pose()


func _exit_tree() -> void:
	if _atc != null and is_instance_valid(_atc):
		_atc.set_aircraft_landing_state(AIRCRAFT_ID, false, false)
		_atc.release_runway(CALLSIGN)
	_atc = null
	_game_state = null
	_aircraft_root = null
	AircraftColliderUtils.clear_compound_ref(_hull_collider_data)
	_prop_left = null
	_prop_right = null
	_prop_disc_mat = null
	_strobe_mat = null
	_beacon_mat = null
	_landing_beam = null
	_crew_mount = null
	_living_ai = null
	_live_instances = maxi(_live_instances - 1, 0)
	if _live_instances == 0:
		clear_caches()


static func clear_caches() -> void:
	pass


func set_atc_controller(atc: AirfieldATCController) -> void:
	_atc = atc
	if _atc != null:
		_atc.register_aircraft(AIRCRAFT_ID, {
			"callsign": CALLSIGN,
			"short_callsign": "CASA-212",
			"role": "MILITARY",
			"schedule": "07:30",
			"mission_vi": "TUẦN TRA BIỂN",
			"stand_id": "APRON-W",
			"phase_vi": get_flight_phase(),
			"pos": get_aircraft_world_pos(),
			"alt_m": 0.0,
			"speed_kmh": get_airspeed_kmh(),
			"knots": get_airspeed_knots(),
			"node_ref": self,
		})
		_push_atc_telemetry()


func bind_living_ai(living_ai: Node) -> void:
	_living_ai = living_ai
	if _crew_mount != null and is_instance_valid(_crew_mount):
		_crew_mount.bind_living_ai(living_ai)


func reset_for_new_game() -> void:
	if _atc != null and is_instance_valid(_atc):
		_atc.set_aircraft_landing_state(AIRCRAFT_ID, false, false)
		_atc.release_runway(CALLSIGN)
	_has_takeoff_clearance = false
	_has_landing_clearance = false
	_waiting_atc = false
	_go_around_holding = false
	_go_around_idx = 0
	_go_around_hb_t = 0.0
	_clearance_retry_t = 0.0
	_telem_accum = 0.0
	_touchdown_pitch_rad = 0.0
	_taxi_in_stage = 0
	_taxi_out_turn_stage = 0
	_rwy_turn_phi = 0.0
	_rwy_turn_start = Vector3.ZERO
	_backtrack_turn_x = 20.0
	_backtrack_turn_phi = 0.0
	_phase = Phase.PARKED_APRON
	_phase_t = 0.0
	_wp_idx = 0
	_speed = 0.0
	_prop_rpm_norm = 0.14
	_cur_yaw = PI * 0.5
	_cur_pitch = 0.0
	_cur_roll = 0.0
	if _aircraft_root != null and is_instance_valid(_aircraft_root):
		_aircraft_root.position = APRON_STAND
	_apply_aircraft_pose()
	AircraftColliderUtils.set_compound_enabled(_hull_collider_data, true)
	if _landing_beam != null and is_instance_valid(_landing_beam):
		_landing_beam.visible = false
	if _prop_disc_mat != null:
		_prop_disc_mat.albedo_color = Color(0.18, 0.20, 0.22, 0.0)
	if _crew_mount != null and is_instance_valid(_crew_mount):
		_crew_mount.set_slot_visibility_override("pilot_left", 0)
		_crew_mount.set_slot_visibility_override("copilot_right", 0)
		_crew_mount.sync_tick(0.0, Vector3.ZERO, true)
	_push_atc_telemetry()
	flight_phase_changed.emit(get_flight_phase())


func _process(delta: float) -> void:
	var dt := minf(delta, 0.05)
	_anim_t += dt
	_phase_t += dt

	match _phase:
		Phase.PARKED_APRON:
			_tick_parked(dt)
		Phase.TAXI_TO_RWY09:
			_tick_taxi_out(dt)
		Phase.LINEUP_HOLD:
			_tick_lineup_hold(dt)
		Phase.TAKEOFF_ROLL:
			_tick_takeoff_roll(dt)
		Phase.CLIMB_OUT:
			_tick_climb_out(dt)
		Phase.PATROL_ORBIT:
			_tick_patrol_orbit(dt)
		Phase.FINAL_APPROACH:
			_tick_final_approach(dt)
		Phase.LANDING_ROLLOUT:
			_tick_landing_rollout(dt)
		Phase.TAXI_TO_APRON:
			_tick_taxi_in(dt)

	_apply_aircraft_pose()
	_sync_compound_collider()
	_update_props_and_lights(dt)

	if _crew_mount != null and is_instance_valid(_crew_mount):
		var vp := get_viewport()
		var cam := vp.get_camera_3d() if vp != null else null
		var obs_pos: Vector3 = cam.global_position if cam != null else Vector3.ZERO
		_crew_mount.sync_tick(dt, obs_pos)

	_telem_accum += dt
	if _telem_accum >= 0.25:
		_telem_accum = 0.0
		_push_atc_telemetry()


func _push_atc_telemetry() -> void:
	if _atc == null or _aircraft_root == null:
		return
	var pos := _aircraft_root.global_position
	var alt_m := maxf(pos.y - RWY_Y, 0.0)
	var stand := "AIR"
	if _phase == Phase.PARKED_APRON:
		stand = "APRON-W"
	elif _phase == Phase.LINEUP_HOLD or _phase == Phase.TAKEOFF_ROLL or _phase == Phase.LANDING_ROLLOUT:
		stand = "RWY-09"
	elif (_phase == Phase.TAXI_TO_APRON or _phase == Phase.TAXI_TO_RWY09) and pos.z < -314.0:
		stand = "RWY-09"
	elif _phase == Phase.TAXI_TO_RWY09 or _phase == Phase.TAXI_TO_APRON:
		stand = "TWY"
	_atc.update_aircraft_status(AIRCRAFT_ID, get_flight_phase(), stand, pos, alt_m, get_airspeed_knots())
	# Periodically refresh active runway lock while genuinely progressing on/approaching RWY 09
	if (_has_takeoff_clearance or _has_landing_clearance) and not _waiting_atc:
		var progressing := (
			_phase == Phase.TAKEOFF_ROLL
			or _phase == Phase.FINAL_APPROACH
			or _phase == Phase.LANDING_ROLLOUT
			or (_phase == Phase.LINEUP_HOLD and _phase_t < 4.5)
			or ((_phase == Phase.TAXI_TO_RWY09 or _phase == Phase.TAXI_TO_APRON) and _speed > 0.35)
		)
		if progressing:
			_atc.refresh_runway_lock(CALLSIGN)


func get_flight_phase() -> String:
	var held_cmd := (_atc != null and is_instance_valid(_atc) and bool(_atc.call("is_aircraft_held", CALLSIGN)))
	match _phase:
		Phase.PARKED_APRON:
			if held_cmd:
				return "Chờ lệnh Thủ trưởng (HOLD)"
			return "Chờ hết bão (Sân đỗ)" if (_atc != null and _atc.airspace_mode == AirfieldATCController.MODE_STORM_HOLD) else "Đậu sân đỗ"
		Phase.TAXI_TO_RWY09:
			if _waiting_atc:
				return "Chờ lệnh Thủ trưởng (HOLD)" if held_cmd else "Chờ huấn lệnh ATC 09"
			return "Lăn ra đường băng 09"
		Phase.LINEUP_HOLD:
			if _waiting_atc:
				return "Chờ lệnh Thủ trưởng (HOLD)" if held_cmd else "Chờ huấn lệnh ATC 09"
			return "Tăng lực cất cánh"
		Phase.TAKEOFF_ROLL:
			return "Chạy đà cất cánh"
		Phase.CLIMB_OUT:
			return "Lấy độ cao tuần tra"
		Phase.PATROL_ORBIT:
			if _go_around_holding:
				return "Bay chờ vòng lượn (HOLD · 135m)" if held_cmd else "Bay chờ vòng lượn (125m)"
			return "Tuần thám quần đảo (95m)"
		Phase.FINAL_APPROACH:
			return "Tiếp cận hạ cánh 09"
		Phase.LANDING_ROLLOUT:
			return "Tiếp đất giảm tốc"
		Phase.TAXI_TO_APRON:
			return "Lăn về sân đỗ"
	return "CASA-212"


func get_aircraft_world_pos() -> Vector3:
	return _aircraft_root.global_position if _aircraft_root != null else global_position


func get_aircraft_yaw() -> float:
	return _cur_yaw


func get_airspeed_kmh() -> float:
	return _speed * AviationKinematics.MPS_TO_KMH


func get_airspeed_knots() -> float:
	return get_airspeed_kmh() / 1.852


func get_observer_camera_transform(mode: String = "tail") -> Transform3D:
	if _aircraft_root == null:
		return Transform3D.IDENTITY
	var xf := _aircraft_root.global_transform
	var basis_ortho := xf.basis.orthonormalized()
	var origin := xf.origin
	if mode == "cockpit":
		var cam_pos := origin + basis_ortho * COCKPIT_EYE_LOCAL
		var target := origin + basis_ortho * (COCKPIT_EYE_LOCAL + Vector3(0.0, -1.0, -65.0))
		var up_v := Vector3.UP.lerp(basis_ortho.y, 0.35).normalized()
		if up_v.length_squared() < 0.001:
			up_v = Vector3.UP
		var look_dir := (target - cam_pos).normalized()
		if look_dir.length_squared() < 0.0001:
			look_dir = Vector3.FORWARD
		return Transform3D(Basis.looking_at(look_dir, up_v), cam_pos)

	var tail_pos := origin + basis_ortho * TAIL_CAM_LOCAL
	tail_pos.y = maxf(tail_pos.y, 4.5)
	var focus_pt := origin + basis_ortho * Vector3(0.0, 2.6, -1.5)
	var chase_dir := (focus_pt - tail_pos).normalized()
	if chase_dir.length_squared() < 0.0001:
		chase_dir = Vector3.FORWARD
	return Transform3D(Basis.looking_at(chase_dir, Vector3.UP), tail_pos)


func _is_cinematic_playing() -> bool:
	return _game_state != null and bool(_game_state.get("cinematic_playing"))


func force_recon_sortie() -> bool:
	if _is_cinematic_playing():
		return false
	if _atc != null and _atc.airspace_mode == AirfieldATCController.MODE_STORM_HOLD:
		return false
	if _game_state != null and _game_state.has_method("trigger_radar_long_scan"):
		_game_state.call("trigger_radar_long_scan", 60.0)
	if _phase == Phase.PARKED_APRON or (_phase == Phase.TAXI_TO_APRON and _aircraft_root != null and _aircraft_root.position.z >= -314.0):
		if _has_landing_clearance and _atc != null:
			_has_landing_clearance = false
			_atc.release_runway(CALLSIGN)
		_has_takeoff_clearance = false
		_waiting_atc = false
		_clearance_retry_t = 0.0
		_set_phase(Phase.TAXI_TO_RWY09)
		_wp_idx = 1
		return true
	return false


func _set_phase(next_phase: Phase) -> void:
	_phase = next_phase
	_phase_t = 0.0
	_wp_idx = 0
	if next_phase != Phase.PATROL_ORBIT:
		_go_around_holding = false
		_go_around_idx = 0
		_go_around_hb_t = 0.0
	if next_phase == Phase.TAXI_TO_RWY09:
		_taxi_out_turn_stage = 0
		_rwy_turn_phi = 0.0
	elif next_phase == Phase.LANDING_ROLLOUT:
		_touchdown_pitch_rad = maxf(_cur_pitch, deg_to_rad(5.5))
	elif next_phase == Phase.TAXI_TO_APRON:
		if _aircraft_root != null and _aircraft_root.position.x > -42.0 and _aircraft_root.position.z < -316.0:
			_taxi_in_stage = 0
			_backtrack_turn_x = clampf(_aircraft_root.position.x, -36.0, 148.0)
			_backtrack_turn_phi = 0.0
			_rwy_turn_start = _aircraft_root.position
		else:
			_taxi_in_stage = 2
			_wp_idx = 1
	_sync_compound_collider()
	if _atc != null:
		if next_phase == Phase.FINAL_APPROACH:
			_atc.set_aircraft_landing_state(AIRCRAFT_ID, true, false)
		else:
			_atc.set_aircraft_landing_state(AIRCRAFT_ID, false, false)
		if next_phase == Phase.CLIMB_OUT and _has_takeoff_clearance:
			_has_takeoff_clearance = false
			_atc.release_runway(CALLSIGN)
		elif next_phase == Phase.PARKED_APRON:
			_waiting_atc = false
			if _has_takeoff_clearance or _has_landing_clearance:
				_has_takeoff_clearance = false
				_has_landing_clearance = false
				_atc.release_runway(CALLSIGN)
	_push_atc_telemetry()
	flight_phase_changed.emit(get_flight_phase())


func _tick_parked(dt: float) -> void:
	_speed = 0.0
	_aircraft_root.position = _aircraft_root.position.lerp(APRON_STAND, clampf(dt * 3.0, 0.0, 1.0))
	var yaw_err := angle_difference(_cur_yaw, PI * 0.5)
	_cur_yaw = wrapf(_cur_yaw + clampf(yaw_err, -TAXI_TURN_RATE_RAD_S * dt, TAXI_TURN_RATE_RAD_S * dt), -PI, PI)
	_cur_pitch = lerpf(_cur_pitch, 0.0, clampf(dt * 4.0, 0.0, 1.0))
	_cur_roll = lerpf(_cur_roll, 0.0, clampf(dt * 4.0, 0.0, 1.0))
	if _is_cinematic_playing():
		_phase_t = maxf(_phase_t - dt, 0.0)
		_prop_rpm_norm = move_toward(_prop_rpm_norm, 0.14, dt * 0.22)
		return
	if _atc != null and _atc.airspace_mode == AirfieldATCController.MODE_STORM_HOLD:
		_prop_rpm_norm = move_toward(_prop_rpm_norm, 0.14, dt * 0.22)
		return
	# Spool propellers up smoothly during final 4 seconds before taxi
	var target_rpm := 0.62 if _phase_t > 10.0 else 0.14
	_prop_rpm_norm = move_toward(_prop_rpm_norm, target_rpm, dt * 0.22)
	if _phase_t >= 14.0:
		_has_takeoff_clearance = false
		_waiting_atc = false
		_clearance_retry_t = 0.0
		_set_phase(Phase.TAXI_TO_RWY09)
		_wp_idx = 1


func _tick_taxi_out(dt: float) -> void:
	if _is_cinematic_playing():
		_speed = move_toward(_speed, 0.0, dt * 4.5)
		_prop_rpm_norm = move_toward(_prop_rpm_norm, 0.28, dt * 0.25)
		return
	_prop_rpm_norm = move_toward(_prop_rpm_norm, 0.65, dt * 0.35)
	# Hold cleanly at West Hold-Short (Z = -298.0, pulled >= 4m South so nose stays clear of Stop Bar Z=-311.25 & Fuel Tanker lane!)
	if _atc != null and not _has_takeoff_clearance and (_wp_idx == 2 or _wp_idx == 3) and _aircraft_root.position.z <= WEST_HOLD_SHORT_Z + 1.8:
		_clearance_retry_t -= dt
		if _clearance_retry_t <= 0.0:
			_clearance_retry_t = 1.0
			if bool(_atc.call("is_aircraft_held", CALLSIGN)):
				if _atc.has_method("register_waiting_queue"):
					_atc.call("register_waiting_queue", CALLSIGN, "runway", "takeoff", 1)
				_waiting_atc = true
			elif _atc.request_takeoff_clearance(CALLSIGN):
				_has_takeoff_clearance = true
				_waiting_atc = false
			else:
				_waiting_atc = true
		if not _has_takeoff_clearance:
			_speed = move_toward(_speed, 0.0, dt * 3.8)
			var hold_pos := _aircraft_root.position
			hold_pos.x += -sin(_cur_yaw) * _speed * dt
			hold_pos.z = maxf(hold_pos.z - cos(_cur_yaw) * _speed * dt, WEST_HOLD_SHORT_Z)
			_aircraft_root.position = hold_pos
			var hy_err := angle_difference(_cur_yaw, 0.0)
			_cur_yaw = wrapf(_cur_yaw + clampf(hy_err, -TAXI_TURN_RATE_RAD_S * dt, TAXI_TURN_RATE_RAD_S * dt), -PI, PI)
			return

	# Stage 0: Follow apron/West TWY/RWY 09 back-taxi to (-152, -327), decelerating smoothly before threshold turnaround
	if _taxi_out_turn_stage == 0:
		var finished := _follow_ground_waypoints(TAXI_OUT_PTS, TAXI_MAX_SPEED_MPS, TAXI_TURN_RATE_RAD_S, dt)
		if finished:
			_taxi_out_turn_stage = 1
			_rwy_turn_phi = 0.0
			_rwy_turn_start = _aircraft_root.position
		return

	# Stage 1: Align dead West (+PI/2) & settle speed <= 0.6 m/s before tight differential-brake 180-deg pivot
	if _taxi_out_turn_stage == 1:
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
			_taxi_out_turn_stage = 2
		return

	# Stage 2: Smooth pure-tangent 180-deg differential-brake pivot (R = 1.0m, omega = 0.48 rad/s -> center Z in [-327..-325]!)
	# Keeps nose X >= -161.5 (clears -170) & wingtips Z in [-337..-315] (clears edge lights -339.2 & -312.8 by > 2.0m!)
	if _taxi_out_turn_stage == 2:
		_rwy_turn_phi = minf(_rwy_turn_phi + TAXI_TURN_RATE_RAD_S * dt, PI)
		_cur_yaw = wrapf(PI * 0.5 + _rwy_turn_phi, -PI, PI)
		var tx := _rwy_turn_start.x - RWY_TURN_RADIUS_M * sin(_rwy_turn_phi)
		var tz := _rwy_turn_start.z + RWY_TURN_RADIUS_M * (1.0 - cos(_rwy_turn_phi))
		_speed = RWY_TURN_RADIUS_M * TAXI_TURN_RATE_RAD_S
		_aircraft_root.position = Vector3(tx, RWY_Y, tz)
		_cur_pitch = lerpf(_cur_pitch, 0.0, clampf(dt * 5.0, 0.0, 1.0))
		_cur_roll = lerpf(_cur_roll, 0.0, clampf(dt * 5.0, 0.0, 1.0))
		if _rwy_turn_phi >= PI - 0.001:
			_taxi_out_turn_stage = 3
		return

	# Stage 3: Roll smoothly 4m East onto dead-center RWY 09 lineup (-148, -326)
	var lineup_pt := RWY09_THRESH
	var p3 := _aircraft_root.position
	if p3.x >= lineup_pt.x - 0.5:
		_set_phase(Phase.LINEUP_HOLD)
		return
	_steer_ground_toward(lineup_pt, 2.4, TAXI_TURN_RATE_RAD_S, dt, true)


func _tick_lineup_hold(dt: float) -> void:
	_speed = move_toward(_speed, 0.0, dt * 3.4)
	var pos := _aircraft_root.position
	pos.x += -sin(_cur_yaw) * _speed * dt
	pos.z = lerpf(pos.z - cos(_cur_yaw) * _speed * dt, RWY_Z, clampf(dt * 2.0, 0.0, 1.0))
	pos.y = lerpf(pos.y, RWY_Y, clampf(dt * 4.0, 0.0, 1.0))
	_aircraft_root.position = pos
	# Align smoothly straight East (+X => yaw = -PI/2) along Runway 09 at realistic nosewheel rate
	var yaw_err := angle_difference(_cur_yaw, -PI * 0.5)
	_cur_yaw = wrapf(_cur_yaw + clampf(yaw_err, -TAXI_TURN_RATE_RAD_S * dt, TAXI_TURN_RATE_RAD_S * dt), -PI, PI)
	_cur_pitch = lerpf(_cur_pitch, 0.0, clampf(dt * 4.0, 0.0, 1.0))
	_cur_roll = lerpf(_cur_roll, 0.0, clampf(dt * 4.0, 0.0, 1.0))
	if _is_cinematic_playing():
		_phase_t = 0.0
		_prop_rpm_norm = move_toward(_prop_rpm_norm, 0.45, dt * 0.25)
		return
	if _atc != null and not _has_takeoff_clearance:
		_prop_rpm_norm = move_toward(_prop_rpm_norm, 0.68, dt * 0.25)
		_clearance_retry_t -= dt
		if _clearance_retry_t <= 0.0:
			_clearance_retry_t = 1.0
			if bool(_atc.call("is_aircraft_held", CALLSIGN)):
				if _atc.has_method("register_waiting_queue"):
					_atc.call("register_waiting_queue", CALLSIGN, "runway", "takeoff", 1)
				_waiting_atc = true
			elif _atc.request_takeoff_clearance(CALLSIGN):
				_has_takeoff_clearance = true
				_waiting_atc = false
			else:
				_waiting_atc = true
		return
	_waiting_atc = false
	_prop_rpm_norm = move_toward(_prop_rpm_norm, 1.0, dt * 0.25)
	if _phase_t >= 2.8 and absf(yaw_err) <= 0.04 and _speed <= 0.25:
		_set_phase(Phase.TAKEOFF_ROLL)


func _tick_takeoff_roll(dt: float) -> void:
	_prop_rpm_norm = 1.0
	# Smooth 2.2s thrust spool ramp -> real accel ~3.80 m/s^2 tapering gently with aero drag (~228-235m of 328m RWY 09!)
	var spool := clampf(_phase_t / TAKEOFF_SPOOL_SEC, 0.0, 1.0)
	var thrust_accel := 3.80 * lerpf(0.18, 1.0, spool * spool * (3.0 - 2.0 * spool))
	var aero_drag := 0.00095 * _speed * _speed
	var net_accel := maxf(thrust_accel - aero_drag, 0.6)
	_speed = minf(_speed + net_accel * dt, 52.0)

	var pos := _aircraft_root.position
	_cur_yaw = lerp_angle(_cur_yaw, -PI * 0.5, clampf(dt * 3.2, 0.0, 1.0))
	_cur_roll = lerpf(_cur_roll, 0.0, clampf(dt * 4.0, 0.0, 1.0))

	# Single clean Vr threshold (36 m/s): rotate smoothly at 3.0 deg/s to 9.8 deg AND lift off simultaneously (0 tailstrike!)
	var climb_vy := 0.0
	if _speed >= TAKEOFF_VR_MPS:
		_cur_pitch = move_toward(_cur_pitch, deg_to_rad(9.8), deg_to_rad(3.0) * dt)
		var excess_v := maxf(_speed - TAKEOFF_VR_MPS, 0.0)
		var pitch_frac := clampf(_cur_pitch / deg_to_rad(9.5), 0.0, 1.0)
		climb_vy = clampf((0.75 + excess_v * 0.68) * pitch_frac, 0.0, MAX_CLIMB_RATE_MPS)
		pos.y += climb_vy * dt
	else:
		pos.y = RWY_Y
		_cur_pitch = move_toward(_cur_pitch, 0.0, deg_to_rad(4.0) * dt)

	var horiz_spd := sqrt(maxf(_speed * _speed - climb_vy * climb_vy, 0.0))
	pos.x += -sin(_cur_yaw) * horiz_spd * dt
	pos.z = lerpf(pos.z - cos(_cur_yaw) * horiz_spd * dt, RWY_Z, clampf(dt * 3.0, 0.0, 1.0))

	_aircraft_root.position = pos
	if (pos.x >= 170.0 and pos.y >= RWY_Y + 8.0) or pos.x >= 220.0:
		_set_phase(Phase.CLIMB_OUT)


func _tick_climb_out(dt: float) -> void:
	_prop_rpm_norm = 1.0
	_speed = move_toward(_speed, CRUISE_SPEED_MPS, 3.6 * dt)
	var target := PATROL_PTS[0]
	var pos := _aircraft_root.position
	var to_t := target - pos
	var horiz_dist := Vector2(to_t.x, to_t.z).length()
	if horiz_dist < 65.0:
		_set_phase(Phase.PATROL_ORBIT)
		_wp_idx = 1
		return

	var desired_yaw := atan2(-to_t.x, -to_t.z)
	var turn_res := _coordinated_turn_step(_cur_yaw, desired_yaw, _cur_roll, _speed, MAX_BANK_RAD, 2.8, dt)
	_cur_yaw = turn_res.x
	_cur_roll = turn_res.y

	# Realistic CASA-212 climb rate <= 6.5 m/s
	var alt_err := CRUISE_ALT - pos.y
	var desired_vy := clampf(alt_err * 0.24, -4.5, MAX_CLIMB_RATE_MPS)
	var desired_pitch := clampf(asin(clampf(desired_vy / maxf(_speed, 26.0), -0.18, 0.20)), deg_to_rad(-6.0), deg_to_rad(10.0))
	_cur_pitch = lerpf(_cur_pitch, desired_pitch, clampf(dt * 2.4, 0.0, 1.0))

	var vy := clampf(sin(_cur_pitch) * _speed, -5.0, MAX_CLIMB_RATE_MPS)
	var horiz_spd := sqrt(maxf(_speed * _speed - vy * vy, 0.0))
	pos.x += -sin(_cur_yaw) * horiz_spd * dt
	pos.z += -cos(_cur_yaw) * horiz_spd * dt
	pos.y = clampf(pos.y + vy * dt, RWY_Y + 6.0, CRUISE_ALT + 5.0)
	_aircraft_root.position = pos


func _tick_patrol_orbit(dt: float) -> void:
	_prop_rpm_norm = 0.94
	var pos := _aircraft_root.position

	# Standard 420m-wide CCW oval racetrack go-around North of RWY 09 (Z in [-740..-326], Y = 125m / 135m HELD, R = 207m!)
	# V = 29 m/s (flaps-15) -> R_min = 192.5m < 207m -> smooth +22 deg coordinated bank, zero overshoot!
	if _go_around_holding:
		_speed = move_toward(_speed, GO_AROUND_SPEED_MPS, 4.8 * dt)
		var held_cmd := (_atc != null and is_instance_valid(_atc) and bool(_atc.call("is_aircraft_held", CALLSIGN)))
		if _atc != null and is_instance_valid(_atc) and _atc.has_method("register_waiting_queue"):
			_go_around_hb_t -= dt
			if _go_around_hb_t <= 0.0:
				_go_around_hb_t = 2.0
				_atc.call("register_waiting_queue", CALLSIGN, "runway", "landing", 1)
		var g_desired_yaw := -PI * 0.5
		var want_alt := GO_AROUND_HELD_ALT if held_cmd else GO_AROUND_ALT
		match _go_around_idx:
			0:
				# Leg 0: Climb Eastbound from FAF to East semi-circle entry (-1050, 125, -326)
				var to0 := Vector3(GO_AROUND_EAST_X - pos.x, 0.0, RWY_Z - pos.z)
				g_desired_yaw = atan2(-to0.x, -to0.z)
				if pos.x >= GO_AROUND_EAST_X - 40.0:
					_go_around_idx = 1
			1:
				# Leg 1: East CCW semi-circle centered (-1050, 125, -533), R = 207m -> rolls out Westbound on Z = -740!
				var near_e := atan2(-(pos.z - GO_AROUND_CENTER_Z), pos.x - GO_AROUND_EAST_X)
				var lead_e := near_e + 0.55
				var ex := GO_AROUND_EAST_X + cos(lead_e) * GO_AROUND_RADIUS_M
				var ez := GO_AROUND_CENTER_Z - sin(lead_e) * GO_AROUND_RADIUS_M
				g_desired_yaw = atan2(-(ex - pos.x), -(ez - pos.z))
				if pos.z <= GO_AROUND_CENTER_Z - GO_AROUND_RADIUS_M * 0.85 and pos.x <= GO_AROUND_EAST_X + 60.0 and cos(angle_difference(_cur_yaw, PI * 0.5)) > 0.65:
					_go_around_idx = 2
			2:
				# Leg 2: North downwind straight Westbound along Z = -740 to West turn (-1950, 125, -740)
				var to2 := Vector3(GO_AROUND_WEST_X - pos.x, 0.0, (GO_AROUND_CENTER_Z - GO_AROUND_RADIUS_M) - pos.z)
				g_desired_yaw = atan2(-to2.x, -to2.z)
				if pos.x <= GO_AROUND_WEST_X + 40.0:
					_go_around_idx = 3
			_:
				# Leg 3: West CCW semi-circle centered (-1950, 125, -533), R = 207m -> rolls out Eastbound on Z = -326!
				if pos.z >= RWY_Z - 35.0 and pos.x >= GO_AROUND_WEST_X - 60.0 and cos(angle_difference(_cur_yaw, -PI * 0.5)) > 0.70:
					# Aligned Eastbound on extended centerline -> fly straight to FAF (-1640, -326) & request ATC!
					var to_f := Vector3(-1640.0 - pos.x, 0.0, RWY_Z - pos.z)
					g_desired_yaw = atan2(-to_f.x, -to_f.z)
					if held_cmd:
						want_alt = GO_AROUND_HELD_ALT
					elif _atc == null or not _atc.is_runway_busy():
						want_alt = 98.0
					if pos.x >= -1660.0:
						if not held_cmd and (_atc == null or _atc.request_landing_clearance(CALLSIGN)):
							_has_landing_clearance = true
							_go_around_holding = false
							_go_around_hb_t = 0.0
							_set_phase(Phase.FINAL_APPROACH)
							return
						_go_around_idx = 0
				else:
					var near_w := atan2(-(pos.z - GO_AROUND_CENTER_Z), pos.x - GO_AROUND_WEST_X)
					var lead_w := near_w + 0.55
					var wx := GO_AROUND_WEST_X + cos(lead_w) * GO_AROUND_RADIUS_M
					var wz := GO_AROUND_CENTER_Z - sin(lead_w) * GO_AROUND_RADIUS_M
					g_desired_yaw = atan2(-(wx - pos.x), -(wz - pos.z))

		var g_turn := _coordinated_turn_step(_cur_yaw, g_desired_yaw, _cur_roll, _speed, deg_to_rad(24.0), 2.8, dt)
		_cur_yaw = g_turn.x
		_cur_roll = g_turn.y

		var g_vy := clampf((want_alt - pos.y) * 0.22, -4.5, MAX_CLIMB_RATE_MPS)
		var g_pitch := clampf(asin(clampf(g_vy / maxf(_speed, 26.0), -0.16, 0.20)), deg_to_rad(-7.0), deg_to_rad(9.0))
		_cur_pitch = lerpf(_cur_pitch, g_pitch, clampf(dt * 2.5, 0.0, 1.0))

		var vy_act := clampf(sin(_cur_pitch) * _speed, -5.0, MAX_CLIMB_RATE_MPS)
		var h_spd := sqrt(maxf(_speed * _speed - vy_act * vy_act, 0.0))
		pos.x += -sin(_cur_yaw) * h_spd * dt
		pos.z += -cos(_cur_yaw) * h_spd * dt
		pos.y = clampf(pos.y + vy_act * dt, CRUISE_ALT - 6.0, GO_AROUND_HELD_ALT + 10.0)
		_aircraft_root.position = pos
		return

	if _wp_idx >= PATROL_PTS.size():
		_try_enter_final_approach()
		return

	# Slow smoothly to 42 m/s on base turn so coordinated turn radius fits base-to-final cleanly!
	var target_spd := 42.0 if _wp_idx >= PATROL_PTS.size() - 3 else CRUISE_SPEED_MPS
	_speed = move_toward(_speed, target_spd, 4.5 * dt)

	var target := PATROL_PTS[_wp_idx]
	var to_t := target - pos
	var r_min := (_speed * _speed) / (9.81 * tan(MAX_BANK_RAD))
	var pass_rad := 120.0 if _wp_idx < PATROL_PTS.size() - 1 else 85.0
	if _should_advance_air_wp(PATROL_PTS, _wp_idx, pos, pass_rad, r_min):
		_wp_idx += 1
		if _wp_idx >= PATROL_PTS.size():
			_try_enter_final_approach()
			return
		target = PATROL_PTS[_wp_idx]
		to_t = target - pos

	var desired_yaw := atan2(-to_t.x, -to_t.z)
	var turn_res := _coordinated_turn_step(_cur_yaw, desired_yaw, _cur_roll, _speed, MAX_BANK_RAD, 2.8, dt)
	_cur_yaw = turn_res.x
	_cur_roll = turn_res.y

	var alt_err := CRUISE_ALT - pos.y
	var desired_vy := clampf(alt_err * 0.22, -4.5, MAX_CLIMB_RATE_MPS)
	var desired_pitch := clampf(asin(clampf(desired_vy / maxf(_speed, 26.0), -0.15, 0.18)), deg_to_rad(-7.0), deg_to_rad(8.0))
	_cur_pitch = lerpf(_cur_pitch, desired_pitch, clampf(dt * 2.5, 0.0, 1.0))

	var vy_p := clampf(sin(_cur_pitch) * _speed, -5.0, MAX_CLIMB_RATE_MPS)
	var h_spd_p := sqrt(maxf(_speed * _speed - vy_p * vy_p, 0.0))
	pos.x += -sin(_cur_yaw) * h_spd_p * dt
	pos.z += -cos(_cur_yaw) * h_spd_p * dt
	pos.y = clampf(pos.y + vy_p * dt, CRUISE_ALT - 15.0, GO_AROUND_ALT + 12.0)
	_aircraft_root.position = pos


func _try_enter_final_approach() -> void:
	if _has_landing_clearance or _atc == null:
		_has_landing_clearance = true
		_set_phase(Phase.FINAL_APPROACH)
		return
	var held_cmd := bool(_atc.call("is_aircraft_held", CALLSIGN))
	if not held_cmd and _atc.request_landing_clearance(CALLSIGN):
		_has_landing_clearance = true
		_set_phase(Phase.FINAL_APPROACH)
	else:
		# Runway busy or held -> enter standard 420m-wide CCW oval racetrack North of RWY 09 and keep ATC queue heartbeat active!
		if held_cmd and _atc.has_method("register_waiting_queue"):
			_atc.call("register_waiting_queue", CALLSIGN, "runway", "landing", 1)
		_go_around_holding = true
		_go_around_idx = 0
		_go_around_hb_t = 2.0
		_clearance_retry_t = 0.0
		flight_phase_changed.emit(get_flight_phase())


func _tick_final_approach(dt: float) -> void:
	_prop_rpm_norm = 0.78
	var pos := _aircraft_root.position
	var rem_x := TOUCHDOWN_AIM_X - pos.x
	var h_agl := maxf(pos.y - RWY_Y, 0.0)
	var in_flare := (h_agl <= FLARE_START_AGL_M and pos.x >= -320.0)

	# Smooth final speed schedule: 45 m/s -> 33 m/s on glideslope, bleeding gently to 29 m/s through flare!
	var approach_t := clampf((pos.x - (-1640.0)) / (TOUCHDOWN_AIM_X - (-1640.0)), 0.0, 1.0)
	var target_spd := lerpf(45.0, 33.0, approach_t)
	if in_flare:
		var flare_u := clampf(1.0 - (h_agl / FLARE_START_AGL_M), 0.0, 1.0)
		target_spd = lerpf(33.0, 29.0, flare_u)
	_speed = move_toward(_speed, target_spd, 4.2 * dt)

	# True heading localizer alignment onto RWY 09 centerline (Z = -326.0, Eastbound -PI/2, ZERO sideways crab!)
	var z_err := RWY_Z - pos.z
	var lookahead_x := clampf(absf(z_err) * 3.6, 180.0, 420.0)
	var loc_yaw := atan2(-lookahead_x, -z_err)
	var loc_diff := clampf(angle_difference(-PI * 0.5, loc_yaw), -deg_to_rad(22.0), deg_to_rad(22.0))
	var desired_yaw := wrapf(-PI * 0.5 + loc_diff, -PI, PI)
	if h_agl < 12.0:
		# Wings dead level on short final & flare; rudder aligns centerline smoothly
		_cur_roll = lerpf(_cur_roll, 0.0, clampf(dt * 4.5, 0.0, 1.0))
		var r_err := angle_difference(_cur_yaw, desired_yaw)
		_cur_yaw = wrapf(_cur_yaw + clampf(r_err, -0.22 * dt, 0.22 * dt), -PI, PI)
	else:
		var max_loc_bank := deg_to_rad(14.0)
		var turn_res := _coordinated_turn_step(_cur_yaw, desired_yaw, _cur_roll, _speed, max_loc_bank, 3.0, dt)
		_cur_yaw = turn_res.x
		_cur_roll = turn_res.y

	# 3.60 deg glideslope (tan = 0.0629) + continuous exponential flare arrest (0 teleport snap!)
	var glide_y := RWY_Y + maxf(rem_x, 0.0) * GLIDE_SLOPE_TAN
	var vy_glide_nom := -_speed * GLIDE_SLOPE_TAN
	var vy_cmd := clampf(vy_glide_nom + (glide_y - pos.y) * 0.42, -4.2, 0.5)
	if in_flare:
		var flare_u := clampf(1.0 - (h_agl / FLARE_START_AGL_M), 0.0, 1.0)
		var vy_exp := -clampf(h_agl * 0.55 + 0.45, 0.45, 3.4)
		# Never dive steeper than glideslope; smoothly arrest sink rate down to 0.45 m/s at main-gear touchdown!
		vy_cmd = maxf(vy_cmd, vy_exp)
		var flare_pitch := lerpf(deg_to_rad(1.5), deg_to_rad(6.0), flare_u * flare_u * (3.0 - 2.0 * flare_u))
		_cur_pitch = lerpf(_cur_pitch, flare_pitch, clampf(dt * 3.8, 0.0, 1.0))
	else:
		# Approach flaps attitude (+1.5 deg) while tracking 3.60 deg glideslope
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
	_prop_rpm_norm = move_toward(_prop_rpm_norm, 0.54, dt * 0.28)
	var pos := _aircraft_root.position

	# Smooth nosewheel derotation (+5.8..+6.0 deg -> 0 deg over 2.0s)
	var derot_u := clampf(_phase_t / DEROTATE_DURATION_SEC, 0.0, 1.0)
	var derot_s := derot_u * derot_u * (3.0 - 2.0 * derot_u)
	_cur_pitch = lerpf(_touchdown_pitch_rad, 0.0, derot_s)

	# Realistic rollout braking 3.6-4.0 m/s^2 (0.37-0.41 G) -> rolls naturally to X ~ +15..+35m, then backtracks!
	var brake_decel := 3.75 if pos.x < 70.0 else 4.0
	_speed = move_toward(_speed, 0.0, brake_decel * dt)

	# Centerline nosewheel steering along RWY 09 (no lateral teleport)
	var z_err := RWY_Z - pos.z
	var steer_yaw := wrapf(-PI * 0.5 + clampf(atan2(-28.0, -z_err) + PI * 0.5, -0.18, 0.18), -PI, PI)
	var y_err := angle_difference(_cur_yaw, steer_yaw)
	_cur_yaw = wrapf(_cur_yaw + clampf(y_err, -TAXI_TURN_RATE_RAD_S * dt, TAXI_TURN_RATE_RAD_S * dt), -PI, PI)
	_cur_roll = lerpf(_cur_roll, 0.0, clampf(dt * 5.0, 0.0, 1.0))

	pos.x += -sin(_cur_yaw) * _speed * dt
	pos.z += -cos(_cur_yaw) * _speed * dt
	pos.y = RWY_Y
	_aircraft_root.position = pos

	if _speed <= 2.2 or pos.x >= 140.0:
		_set_phase(Phase.TAXI_TO_APRON)


func _tick_taxi_in(dt: float) -> void:
	_prop_rpm_norm = move_toward(_prop_rpm_norm, 0.52, dt * 0.20)
	# Release Runway 09/27 lock ONLY after vacating South onto West Taxiway (Z >= -314.0)!
	if _has_landing_clearance and _atc != null and _aircraft_root.position.z >= -314.0:
		_has_landing_clearance = false
		_atc.release_runway(CALLSIGN)

	# Stage 0: Smooth tight 180-deg differential-brake turnaround at rollout stop (R = 1.0m, Z in [-327..-325]!)
	# Keeps wingtips Z in [-337..-315] (> 2.0m clear of North -339.2 & South -312.8 edge lights!)
	if _taxi_in_stage == 0:
		if _backtrack_turn_phi <= 0.001 and (_speed > 0.6 or absf(angle_difference(_cur_yaw, -PI * 0.5)) > 0.08):
			_speed = move_toward(_speed, 0.0, 3.8 * dt)
			var e_err := angle_difference(_cur_yaw, -PI * 0.5)
			_cur_yaw = wrapf(_cur_yaw + clampf(e_err, -TAXI_TURN_RATE_RAD_S * dt, TAXI_TURN_RATE_RAD_S * dt), -PI, PI)
			var p0 := _aircraft_root.position
			p0.x += -sin(_cur_yaw) * _speed * dt
			p0.z = clampf(lerpf(p0.z, RWY_Z + RWY_TURN_RADIUS_M, clampf(dt * 2.5, 0.0, 1.0)), RWY_Z - 1.2, RWY_Z + 1.2)
			p0.y = RWY_Y
			_aircraft_root.position = p0
			_rwy_turn_start = p0
			return
		_backtrack_turn_phi = minf(_backtrack_turn_phi + TAXI_TURN_RATE_RAD_S * dt, PI)
		_cur_yaw = wrapf(-PI * 0.5 + _backtrack_turn_phi, -PI, PI)
		var bx := _rwy_turn_start.x + RWY_TURN_RADIUS_M * sin(_backtrack_turn_phi)
		var bz := _rwy_turn_start.z - RWY_TURN_RADIUS_M * (1.0 - cos(_backtrack_turn_phi))
		_speed = RWY_TURN_RADIUS_M * TAXI_TURN_RATE_RAD_S
		_aircraft_root.position = Vector3(bx, RWY_Y, bz)
		_cur_pitch = lerpf(_cur_pitch, 0.0, clampf(dt * 5.0, 0.0, 1.0))
		_cur_roll = lerpf(_cur_roll, 0.0, clampf(dt * 5.0, 0.0, 1.0))
		if _backtrack_turn_phi >= PI - 0.001:
			_taxi_in_stage = 1
		return

	# Stage 1: Backtrack West along RWY 09 centerline to West Taxiway turnoff (X = -46.0)
	if _taxi_in_stage == 1:
		var exit_pt := Vector3(-42.0, RWY_Y, RWY_Z)
		var pos1 := _aircraft_root.position
		var dist1 := Vector2(exit_pt.x - pos1.x, exit_pt.z - pos1.z).length()
		if dist1 < 2.6 or pos1.x <= -44.0:
			_taxi_in_stage = 2
			_wp_idx = 1
			return
		_steer_ground_toward(exit_pt, TAXI_MAX_SPEED_MPS, TAXI_TURN_RATE_RAD_S, dt, false)
		return

	# Stage 2: Vacate South via West Taxiway (X = -46.0) -> Apron Stand (16, -294) facing West!
	var finished := _follow_ground_waypoints(TAXI_IN_PTS, TAXI_MAX_SPEED_MPS, TAXI_TURN_RATE_RAD_S, dt)
	if finished:
		_set_phase(Phase.PARKED_APRON)


func _steer_ground_toward(target: Vector3, max_spd: float, turn_rate: float, dt: float, slow_to_stop: bool) -> void:
	var pos := _aircraft_root.position
	var to_t := target - pos
	var dist := Vector2(to_t.x, to_t.z).length()
	var desired_yaw := atan2(-to_t.x, -to_t.z)
	var yaw_err := angle_difference(_cur_yaw, desired_yaw)
	_cur_yaw = wrapf(_cur_yaw + clampf(yaw_err, -turn_rate * dt, turn_rate * dt), -PI, PI)

	var corner_scale := clampf(1.0 - absf(yaw_err) * 0.72, 0.20, 1.0)
	var target_spd := max_spd * corner_scale
	if slow_to_stop and dist < 12.0:
		target_spd = minf(target_spd, maxf(dist * 0.55, 1.4))
	_speed = move_toward(_speed, target_spd, 4.2 * dt)

	pos.x += -sin(_cur_yaw) * _speed * dt
	pos.z += -cos(_cur_yaw) * _speed * dt
	pos.y = lerpf(pos.y, target.y, clampf(dt * 4.0, 0.0, 1.0))
	_cur_pitch = lerpf(_cur_pitch, 0.0, clampf(dt * 5.0, 0.0, 1.0))
	_cur_roll = lerpf(_cur_roll, 0.0, clampf(dt * 5.0, 0.0, 1.0))
	_aircraft_root.position = pos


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
				leg_spd = minf(leg_spd, maxf(0.95, dist * 0.28))

	_steer_ground_toward(target, leg_spd, turn_rate, dt, _wp_idx == pts.size() - 1)
	return false


static func _should_advance_air_wp(pts: Array[Vector3], idx: int, pos: Vector3, pass_rad: float, r_min: float) -> bool:
	var wp := pts[idx]
	var dx := wp.x - pos.x
	var dz := wp.z - pos.z
	var dist := sqrt(dx * dx + dz * dz)
	if dist < pass_rad:
		return true
	if idx >= pts.size() - 1:
		# Final leg abeam capture (for straight-in FAF): if passed East of FAF within 160m laterally, advance!
		if idx > 0:
			var prev_f := pts[idx - 1]
			var sf := Vector2(wp.x - prev_f.x, wp.z - prev_f.z)
			var sfl := sf.length()
			if sfl > 1.0:
				var uf := sf / sfl
				var relf := Vector2(pos.x - wp.x, pos.z - wp.z)
				if relf.dot(uf) >= 0.0 and dist < 240.0:
					return true
		return false
	# FMS turn-anticipation + abeam passage capture so coordinated turns NEVER orbit a waypoint!
	var nxt := pts[idx + 1]
	var out_v := Vector2(nxt.x - wp.x, nxt.z - wp.z)
	var out_len := out_v.length()
	if out_len > 1.0:
		var u_out := out_v / out_len
		var rel := Vector2(pos.x - wp.x, pos.z - wp.z)
		if idx == 0:
			if dist < maxf(pass_rad, r_min * 0.42) or (rel.dot(u_out) >= 0.0 and dist < maxf(r_min * 1.5, 320.0)):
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
			if rel.dot(u_in) >= 0.0 and dist < maxf(r_min * 1.8, 350.0):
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


func _update_props_and_lights(dt: float) -> void:
	var spin := lerpf(3.5, 42.0, _prop_rpm_norm) * dt
	if _prop_left != null:
		_prop_left.rotation.z += spin
	if _prop_right != null:
		_prop_right.rotation.z -= spin

	if _prop_disc_mat != null:
		var blur_a := clampf((_prop_rpm_norm - 0.40) * 0.48, 0.0, 0.28)
		_prop_disc_mat.albedo_color = Color(0.18, 0.20, 0.22, blur_a)

	# Double-pulse white aviation wingtip/tail anti-collision strobe
	if _strobe_mat != null:
		var cyc := fposmod(_anim_t, 1.35)
		var flash := 1.0 if (cyc < 0.08 or (cyc > 0.16 and cyc < 0.24)) else 0.0
		_strobe_mat.emission_energy_multiplier = 0.25 + flash * 6.5

	if _beacon_mat != null:
		var b_pulse := 0.5 + 0.5 * sin(_anim_t * TAU * 1.15)
		_beacon_mat.emission_energy_multiplier = lerpf(0.3, 4.4, b_pulse * b_pulse)

	# Additive volumetric nose landing/taxi cone visible at dusk/night or rain/storm (0 SpotLight!)
	if _landing_beam != null:
		var cur_night: float = float(_game_state.get("night_factor")) if _game_state != null else 0.0
		var cur_storm: float = float(_game_state.get("storm_factor")) if _game_state != null else 0.0
		var active := (cur_night > 0.30 or cur_storm > 0.45) and _phase != Phase.PARKED_APRON
		_landing_beam.visible = active


func _sync_compound_collider() -> void:
	if _hull_collider_data.is_empty() or _aircraft_root == null:
		return
	var agl := _aircraft_root.position.y - RWY_Y
	AircraftColliderUtils.set_compound_enabled(_hull_collider_data, agl <= 4.0)


func _build_aircraft_visuals() -> void:
	_aircraft_root = Node3D.new()
	_aircraft_root.name = "CASA212Aircraft"
	add_child(_aircraft_root)

	# Compound Jolt AnimatableBody3D collider hugging fuselage, 19.8m high wing, twin engines & tail (AGL <= 4.0m)
	var box_specs: Array[Dictionary] = [
		{"pos": Vector3(0.0, 1.50, 0.0), "size": Vector3(2.30, 2.80, 15.00)},
		{"pos": Vector3(0.0, 3.25, -1.10), "size": Vector3(19.80, 0.90, 2.40)},
		{"pos": Vector3(-3.35, 2.75, -1.85), "size": Vector3(1.05, 1.25, 3.60)},
		{"pos": Vector3(3.35, 2.75, -1.85), "size": Vector3(1.05, 1.25, 3.60)},
		{"pos": Vector3(0.0, 4.65, 6.85), "size": Vector3(0.70, 3.60, 2.50)},
		{"pos": Vector3(0.0, 3.05, 7.05), "size": Vector3(7.60, 0.55, 1.45)},
	]
	_hull_collider_data = AircraftColliderUtils.build_compound_body(_aircraft_root, "CASA212CompoundCollider", box_specs)
	AircraftColliderUtils.set_compound_enabled(_hull_collider_data, true)

	var loaded := false
	var res_path := "res://assets/models/CASA212_Plane.glb"
	if ResourceLoader.exists(res_path):
		var packed := load(res_path) as PackedScene
		if packed != null:
			var inst := packed.instantiate() as Node3D
			if inst != null:
				_aircraft_root.add_child(inst)
				_enable_shadows_recursive(inst)
				_apply_transparent_casa_glass(inst)
				_prop_left = _find_node_by_name(inst, "PropLeft")
				_prop_right = _find_node_by_name(inst, "PropRight")
				loaded = true

	if not loaded:
		_build_casa212_fallback(_aircraft_root)

	# Subtle spinning propeller blur discs attached to engine fronts
	_prop_disc_mat = StandardMaterial3D.new()
	_prop_disc_mat.albedo_color = Color(0.18, 0.20, 0.22, 0.0)
	_prop_disc_mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	_prop_disc_mat.cull_mode = BaseMaterial3D.CULL_DISABLED
	_prop_disc_mat.roughness = 0.45
	for sx in [-3.35, 3.35]:
		var disc := MeshInstance3D.new()
		var cm := CylinderMesh.new()
		cm.top_radius = 1.46
		cm.bottom_radius = 1.46
		cm.height = 0.03
		cm.radial_segments = 18
		cm.material = _prop_disc_mat
		disc.mesh = cm
		disc.position = Vector3(sx, 2.86, -3.70)
		disc.rotation.x = PI * 0.5
		disc.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		_aircraft_root.add_child(disc)

	# Aviation Nav Lights & Strobes (emissive only, 0 dynamic lights!)
	_strobe_mat = StandardMaterial3D.new()
	_strobe_mat.albedo_color = Color(1.0, 0.98, 0.92)
	_strobe_mat.emission_enabled = true
	_strobe_mat.emission = Color(1.0, 0.98, 0.92)
	_strobe_mat.emission_energy_multiplier = 3.0

	_beacon_mat = StandardMaterial3D.new()
	_beacon_mat.albedo_color = Color(1.0, 0.14, 0.10)
	_beacon_mat.emission_enabled = true
	_beacon_mat.emission = Color(1.0, 0.14, 0.08)
	_beacon_mat.emission_energy_multiplier = 2.0

	# Port red (-X) & Starboard green (+X) wingtip nav lamps + white tail strobe + red belly beacon
	_add_nav_bulb(_aircraft_root, Vector3(-10.02, 3.55, -0.98), 0.14, WorldBuilderUtils.get_mat("beacon_red"))
	_add_nav_bulb(_aircraft_root, Vector3( 10.02, 3.55, -0.98), 0.14, WorldBuilderUtils.get_mat("beacon_green"))
	_add_nav_bulb(_aircraft_root, Vector3(0.0, 6.52, 7.38), 0.16, _strobe_mat)
	_add_nav_bulb(_aircraft_root, Vector3(0.0, 0.92, 1.45), 0.15, _beacon_mat)

	# Lightweight additive night landing light beam cone (0 SpotLight!)
	var beam_shader := Shader.new()
	beam_shader.code = """
shader_type spatial;
render_mode blend_add, depth_draw_never, cull_disabled, unshaded;
void fragment() {
	float along = clamp(1.0 - UV.y, 0.0, 1.0);
	float len_fade = pow(along, 1.8) * smoothstep(0.0, 0.1, UV.y);
	float edge_fade = pow(abs(dot(normalize(NORMAL), normalize(VIEW))), 1.5);
	ALBEDO = vec3(1.0, 0.96, 0.82);
	ALPHA = 0.24 * len_fade * edge_fade;
}
"""
	var beam_mat := ShaderMaterial.new()
	beam_mat.shader = beam_shader
	var cone := CylinderMesh.new()
	cone.top_radius = 0.18
	cone.bottom_radius = 3.6
	cone.height = 38.0
	cone.radial_segments = 12
	cone.cap_top = false
	cone.cap_bottom = false
	cone.material = beam_mat
	var bmi := MeshInstance3D.new()
	bmi.name = "LandingBeamCone"
	bmi.mesh = cone
	bmi.position = Vector3(0.0, 0.85, -24.5)
	bmi.rotation.x = PI * 0.5 + 0.08
	bmi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	bmi.visible = false
	_aircraft_root.add_child(bmi)
	_landing_beam = bmi
	_setup_crew_mount()


func _apply_transparent_casa_glass(root_node: Node) -> void:
	var tinted_glass: StandardMaterial3D = null
	var stack: Array[Node] = [root_node]
	while not stack.is_empty():
		var n: Node = stack.pop_back()
		if n is MeshInstance3D:
			var mi := n as MeshInstance3D
			var msh := mi.mesh
			if msh != null:
				var surf_count := msh.get_surface_count()
				for si in range(surf_count):
					var smat := mi.get_surface_override_material(si)
					if smat == null:
						smat = msh.surface_get_material(si)
					if smat != null and (smat.resource_name == "CASA_Glass" or smat.resource_name.find("CASA_Glass") >= 0):
						if tinted_glass == null:
							if smat is StandardMaterial3D:
								tinted_glass = (smat as StandardMaterial3D).duplicate() as StandardMaterial3D
							else:
								tinted_glass = StandardMaterial3D.new()
							tinted_glass.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
							tinted_glass.albedo_color = Color(0.08, 0.16, 0.24, 0.36)
							tinted_glass.roughness = 0.14
							tinted_glass.metallic = 0.20
							tinted_glass.depth_draw_mode = BaseMaterial3D.DEPTH_DRAW_DISABLED
						mi.set_surface_override_material(si, tinted_glass)
		for c in n.get_children():
			stack.push_back(c)


func _setup_crew_mount() -> void:
	if _aircraft_root == null or not is_instance_valid(_aircraft_root):
		return
	var slot_defs: Array[Dictionary] = [
		{
			"slot_id": "pilot_left",
			"npc_id": "pil_casa_1",
			"pos": Vector3(-0.44, 1.92, -3.95),
			"rot_y": 0.0,
			"pose": "sit_pilot_stick",
			"scale": 0.86,
			"seat_height": 0.42,
			"mount_y_offset": -0.46,
			"helmet": "heli_helmet",
			"prop": "none",
			"force_visible": false,
		},
		{
			"slot_id": "copilot_right",
			"npc_id": "pil_casa_2",
			"pos": Vector3(0.44, 1.92, -3.95),
			"rot_y": 0.0,
			"pose": "sit_pilot_stick",
			"scale": 0.86,
			"seat_height": 0.42,
			"mount_y_offset": -0.46,
			"helmet": "heli_helmet",
			"prop": "none",
			"force_visible": false,
		},
	]
	_crew_mount = VehicleCrewVisualMount.new()
	_crew_mount.name = "CASA212_CrewMount"
	add_child(_crew_mount)
	_crew_mount.setup_slots(_aircraft_root, slot_defs)
	if _living_ai != null and is_instance_valid(_living_ai):
		_crew_mount.bind_living_ai(_living_ai)


func _add_nav_bulb(parent: Node3D, pos: Vector3, rad: float, mat: Material) -> void:
	var mi := MeshInstance3D.new()
	var sm := SphereMesh.new()
	sm.radius = rad
	sm.height = rad * 2.0
	sm.radial_segments = 8
	sm.rings = 4
	sm.material = mat
	mi.mesh = sm
	mi.position = pos
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	mi.visibility_range_end = 240.0
	mi.visibility_range_end_margin = 24.0
	mi.visibility_range_fade_mode = GeometryInstance3D.VISIBILITY_RANGE_FADE_DISABLED
	parent.add_child(mi)


func _enable_shadows_recursive(root_node: Node) -> void:
	var stack: Array[Node] = [root_node]
	while not stack.is_empty():
		var n: Node = stack.pop_back()
		if n is MeshInstance3D:
			var mi := n as MeshInstance3D
			var aabb := mi.get_aabb()
			var max_dim := maxf(aabb.size.x, maxf(aabb.size.y, aabb.size.z))
			var is_major := max_dim >= 1.8
			mi.cast_shadow = (
				GeometryInstance3D.SHADOW_CASTING_SETTING_ON
				if is_major
				else GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
			)
			if not is_major:
				mi.visibility_range_end = 220.0
				mi.visibility_range_end_margin = 24.0
				mi.visibility_range_fade_mode = GeometryInstance3D.VISIBILITY_RANGE_FADE_DISABLED
		for c in n.get_children():
			stack.push_back(c)


func _find_node_by_name(root_node: Node, target: String) -> Node3D:
	var stack: Array[Node] = [root_node]
	while not stack.is_empty():
		var n: Node = stack.pop_back()
		if n is Node3D and n.name == target:
			return n as Node3D
		for c in n.get_children():
			stack.push_back(c)
	return null


func _build_casa212_fallback(parent: Node3D) -> void:
	var m_white := WorldBuilderUtils.get_mat("white_paint")
	var m_navy := WorldBuilderUtils.get_mat("navy_steel")
	var m_red := WorldBuilderUtils.get_mat("red_crimson")
	var m_dark := WorldBuilderUtils.get_mat("rubber_black")

	WorldBuilderUtils.add_box(parent, Vector3(0.0, 2.05, 0.0), Vector3(2.35, 2.25, 14.8), m_white, false, false)
	WorldBuilderUtils.add_box(parent, Vector3(0.0, 3.22, -1.2), Vector3(20.0, 0.30, 2.2), m_white, false, false)
	WorldBuilderUtils.add_box(parent, Vector3(0.0, 4.75, 6.9), Vector3(0.28, 3.6, 2.4), m_white, false, false)
	WorldBuilderUtils.add_box(parent, Vector3(0.0, 5.75, 7.1), Vector3(0.32, 0.72, 1.8), m_red, false, false)
	WorldBuilderUtils.add_box(parent, Vector3(0.0, 3.05, 7.1), Vector3(7.6, 0.18, 1.35), m_white, false, false)
	for sx in [-3.35, 3.35]:
		WorldBuilderUtils.add_box(parent, Vector3(sx, 2.86, -1.8), Vector3(0.85, 0.85, 3.4), m_navy, false, false)
		var prop := Node3D.new()
		prop.position = Vector3(sx, 2.86, -3.68)
		parent.add_child(prop)
		WorldBuilderUtils.add_box(prop, Vector3.ZERO, Vector3(2.8, 0.18, 0.06), m_dark, false, false)
		WorldBuilderUtils.add_box(prop, Vector3.ZERO, Vector3(0.18, 2.8, 0.06), m_dark, false, false)
		if sx < 0.0:
			_prop_left = prop
		else:
			_prop_right = prop
