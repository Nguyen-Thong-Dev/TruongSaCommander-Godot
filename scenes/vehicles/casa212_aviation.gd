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
const RWY09_THRESH := Vector3(-158.0, 2.60, -326.0)
const WEST_HOLD_SHORT_Z: float = -298.0
const WEST_HOLD_SHORT_POS := Vector3(-46.0, 2.57, -298.0)
const CRUISE_ALT: float = 95.0
const GO_AROUND_ALT: float = 135.0

## Pre-allocated taxi routes (zero alloc at runtime)
const TAXI_OUT_PTS: Array[Vector3] = [
	Vector3(16.0, 2.57, -294.0),
	Vector3(-42.0, 2.57, -294.0),
	Vector3(-46.0, 2.57, -298.0),
	Vector3(-46.0, 2.59, -322.0),
	Vector3(-52.0, 2.60, -326.0),
	Vector3(-150.0, 2.60, -326.0),
	Vector3(-163.0, 2.60, -330.5),
	Vector3(-166.0, 2.60, -326.0),
	Vector3(-158.0, 2.60, -326.0),
]

## Vacate Runway 09 via West Taxiway (X = -46.0) -> zero head-on conflict with C-295M holding short on East Taxiway (+52.0)!
const TAXI_IN_PTS: Array[Vector3] = [
	Vector3(-46.0, 2.60, -326.0),
	Vector3(-46.0, 2.59, -318.0),
	Vector3(-46.0, 2.57, -298.0),
	Vector3(-40.0, 2.57, -294.0),
	Vector3(16.0, 2.57, -294.0),
]

## Offset denied-landing go-around holding pattern North of RWY 09 glide slope (Z = -450..-520, Y = 135m)
const GO_AROUND_PTS: Array[Vector3] = [
	Vector3(-940.0, 135.0, -450.0),
	Vector3(-1200.0, 135.0, -450.0),
	Vector3(-1300.0, 135.0, -520.0),
	Vector3(-900.0, 135.0, -520.0),
]

## Smooth scenic archipelago patrol orbit waypoints at Y = 95m ending dead-aligned on Runway 09 Final (-1080, 95, -326)
const PATROL_PTS: Array[Vector3] = [
	Vector3(640.0, 95.0, -326.0),
	Vector3(960.0, 95.0, -140.0),
	Vector3(820.0, 95.0, 260.0),
	Vector3(240.0, 95.0, 420.0),
	Vector3(-440.0, 95.0, 320.0),
	Vector3(-980.0, 95.0, 80.0),
	Vector3(-1280.0, 95.0, -170.0),
	Vector3(-1240.0, 95.0, -318.0),
	Vector3(-1080.0, 95.0, -326.0),
]

var _aircraft_root: Node3D = null
var _hull_collider: CollisionShape3D = null
var _prop_left: Node3D = null
var _prop_right: Node3D = null
var _prop_disc_mat: StandardMaterial3D = null
var _strobe_mat: StandardMaterial3D = null
var _beacon_mat: StandardMaterial3D = null
var _landing_beam: MeshInstance3D = null
var _game_state: Node = null
var _atc: AirfieldATCController = null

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
var _clearance_retry_t: float = 0.0
var _telem_accum: float = 0.0


func _ready() -> void:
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
	_hull_collider = null
	_prop_left = null
	_prop_right = null
	_prop_disc_mat = null
	_strobe_mat = null
	_beacon_mat = null
	_landing_beam = null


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
			"knots": get_airspeed_knots(),
			"node_ref": self,
		})
		_push_atc_telemetry()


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
	_update_props_and_lights(dt)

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
	elif _phase == Phase.TAXI_TO_RWY09 or _phase == Phase.TAXI_TO_APRON:
		stand = "TWY"
	elif _phase == Phase.LINEUP_HOLD or _phase == Phase.TAKEOFF_ROLL or _phase == Phase.LANDING_ROLLOUT:
		stand = "RWY-09"
	_atc.update_aircraft_status(AIRCRAFT_ID, get_flight_phase(), stand, pos, alt_m, get_airspeed_knots())


func get_flight_phase() -> String:
	match _phase:
		Phase.PARKED_APRON:
			return "Chờ hết bão (Sân đỗ)" if (_atc != null and _atc.airspace_mode == AirfieldATCController.MODE_STORM_HOLD) else "Đậu sân đỗ"
		Phase.TAXI_TO_RWY09:
			return "Chờ huấn lệnh ATC 09" if _waiting_atc else "Lăn ra đường băng 09"
		Phase.LINEUP_HOLD:
			return "Chờ huấn lệnh ATC 09" if _waiting_atc else "Tăng lực cất cánh"
		Phase.TAKEOFF_ROLL:
			return "Chạy đà cất cánh"
		Phase.CLIMB_OUT:
			return "Lấy độ cao tuần tra"
		Phase.PATROL_ORBIT:
			return "Bay chờ vòng lượn (135m)" if _go_around_holding else "Tuần thám quần đảo (95m)"
		Phase.FINAL_APPROACH:
			return "Tiếp cận hạ cánh 09"
		Phase.LANDING_ROLLOUT:
			return "Tiếp đất giảm tốc"
		Phase.TAXI_TO_APRON:
			return "Lăn về sân đỗ"
	return "CASA-212"


func get_aircraft_world_pos() -> Vector3:
	return _aircraft_root.global_position if _aircraft_root != null else global_position


func get_airspeed_knots() -> float:
	return _speed * 1.94384


func _is_cinematic_playing() -> bool:
	return _game_state != null and bool(_game_state.get("cinematic_playing"))


func force_recon_sortie() -> bool:
	if _is_cinematic_playing():
		return false
	if _atc != null and _atc.airspace_mode == AirfieldATCController.MODE_STORM_HOLD:
		return false
	if _game_state != null and _game_state.has_method("trigger_radar_long_scan"):
		_game_state.call("trigger_radar_long_scan", 60.0)
	if _phase == Phase.PARKED_APRON or _phase == Phase.TAXI_TO_APRON:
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
	if _hull_collider != null:
		_hull_collider.disabled = (_phase != Phase.PARKED_APRON)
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
	_aircraft_root.position = APRON_STAND
	_cur_yaw = lerp_angle(_cur_yaw, PI * 0.5, clampf(dt * 3.0, 0.0, 1.0))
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
		_speed = move_toward(_speed, 0.0, dt * 6.5)
		_prop_rpm_norm = move_toward(_prop_rpm_norm, 0.28, dt * 0.25)
		return
	_prop_rpm_norm = move_toward(_prop_rpm_norm, 0.65, dt * 0.35)
	# Hold cleanly at West Hold-Short (Z = -298.0, pulled >= 4m South so nose stays clear of Stop Bar Z=-311.25 & Fuel Tanker lane!)
	if _atc != null and not _has_takeoff_clearance and (_wp_idx == 2 or _wp_idx == 3) and _aircraft_root.position.z <= WEST_HOLD_SHORT_Z + 0.5:
		_clearance_retry_t -= dt
		if _clearance_retry_t <= 0.0:
			_clearance_retry_t = 1.0
			if _atc.request_takeoff_clearance(CALLSIGN):
				_has_takeoff_clearance = true
				_waiting_atc = false
			else:
				_waiting_atc = true
		if not _has_takeoff_clearance:
			_speed = move_toward(_speed, 0.0, dt * 6.5)
			var hold_pos := _aircraft_root.position.lerp(WEST_HOLD_SHORT_POS, clampf(dt * 3.5, 0.0, 1.0))
			hold_pos.z = maxf(hold_pos.z, WEST_HOLD_SHORT_Z)
			_aircraft_root.position = hold_pos
			_cur_yaw = lerp_angle(_cur_yaw, 0.0, clampf(dt * 3.5, 0.0, 1.0))
			return

	var finished := _follow_ground_waypoints(TAXI_OUT_PTS, 9.2, 1.45, dt)
	if finished:
		_aircraft_root.position = RWY09_THRESH
		_set_phase(Phase.LINEUP_HOLD)


func _tick_lineup_hold(dt: float) -> void:
	_speed = move_toward(_speed, 0.0, dt * 6.0)
	_aircraft_root.position = RWY09_THRESH
	# Align dead straight East (+X => yaw = -PI/2) along Runway 09
	_cur_yaw = lerp_angle(_cur_yaw, -PI * 0.5, clampf(dt * 3.2, 0.0, 1.0))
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
			if _atc.request_takeoff_clearance(CALLSIGN):
				_has_takeoff_clearance = true
				_waiting_atc = false
			else:
				_waiting_atc = true
		return
	_waiting_atc = false
	_prop_rpm_norm = move_toward(_prop_rpm_norm, 1.0, dt * 0.25)
	if _phase_t >= 3.5:
		_set_phase(Phase.TAKEOFF_ROLL)


func _tick_takeoff_roll(dt: float) -> void:
	_prop_rpm_norm = 1.0
	# Straight East along Runway 09 centerline z = -326.0
	_speed = move_toward(_speed, 56.0, 8.8 * dt)
	var pos := _aircraft_root.position
	pos.x += _speed * dt
	pos.z = lerpf(pos.z, RWY_Z, clampf(dt * 5.0, 0.0, 1.0))
	_cur_yaw = lerp_angle(_cur_yaw, -PI * 0.5, clampf(dt * 5.0, 0.0, 1.0))
	_cur_roll = lerpf(_cur_roll, 0.0, clampf(dt * 5.0, 0.0, 1.0))

	# Rotate smoothly after Vr (~40 m/s, x > 10m) and lift off cleanly along Runway 09
	if _speed > 40.0 and pos.x > 10.0:
		var rot_t := clampf((_speed - 40.0) / 14.0, 0.0, 1.0)
		_cur_pitch = lerpf(_cur_pitch, deg_to_rad(10.5) * rot_t, clampf(dt * 2.8, 0.0, 1.0))
		if pos.x > 42.0:
			var climb_vy := sin(maxf(_cur_pitch, 0.0)) * _speed * 0.95
			pos.y += climb_vy * dt
	else:
		pos.y = RWY_Y
		_cur_pitch = lerpf(_cur_pitch, 0.0, clampf(dt * 4.0, 0.0, 1.0))

	_aircraft_root.position = pos
	if pos.x >= 165.0 and pos.y >= RWY_Y + 8.0:
		_set_phase(Phase.CLIMB_OUT)


func _tick_climb_out(dt: float) -> void:
	_prop_rpm_norm = 1.0
	_speed = move_toward(_speed, 62.0, 6.0 * dt)
	var target := PATROL_PTS[0]  # (640, 95, -326) straight East climb corridor
	var pos := _aircraft_root.position
	var to_t := target - pos
	var dist := to_t.length()
	if dist < 24.0:
		_set_phase(Phase.PATROL_ORBIT)
		_wp_idx = 1
		return
	var dir := to_t / dist
	pos += dir * _speed * dt
	pos.y = minf(pos.y, CRUISE_ALT)
	_aircraft_root.position = pos

	var desired_yaw := atan2(-dir.x, -dir.z)
	var desired_pitch := asin(clampf(dir.y, -0.35, 0.35))
	_cur_yaw = lerp_angle(_cur_yaw, desired_yaw, clampf(dt * 2.4, 0.0, 1.0))
	_cur_pitch = lerpf(_cur_pitch, desired_pitch, clampf(dt * 2.6, 0.0, 1.0))
	_cur_roll = lerpf(_cur_roll, 0.0, clampf(dt * 2.8, 0.0, 1.0))


func _tick_patrol_orbit(dt: float) -> void:
	_prop_rpm_norm = 0.95
	_speed = move_toward(_speed, 62.0, 5.0 * dt)
	var pos := _aircraft_root.position

	# Denied-landing go-around orbit offset North of RWY 09 glide slope (Z = -450..-520, Y = 135m)
	if _go_around_holding:
		var g_target := GO_AROUND_PTS[_go_around_idx]
		var g_to := g_target - pos
		if Vector2(g_to.x, g_to.z).length() < 60.0:
			_go_around_idx = (_go_around_idx + 1) % GO_AROUND_PTS.size()
			g_target = GO_AROUND_PTS[_go_around_idx]
			g_to = g_target - pos

		var g_yaw := atan2(-g_to.x, -g_to.z)
		var g_err := angle_difference(_cur_yaw, g_yaw)
		var g_max_turn := 0.48 * dt
		_cur_yaw = wrapf(_cur_yaw + clampf(g_err, -g_max_turn, g_max_turn), -PI, PI)
		_cur_roll = lerpf(_cur_roll, clampf(-g_err * 0.72, -deg_to_rad(24.0), deg_to_rad(24.0)), clampf(dt * 2.4, 0.0, 1.0))
		var g_pitch := clampf((GO_AROUND_ALT - pos.y) * 0.018, -deg_to_rad(8.0), deg_to_rad(10.0))
		_cur_pitch = lerpf(_cur_pitch, g_pitch, clampf(dt * 2.5, 0.0, 1.0))

		var g_fwd := Vector3(-sin(_cur_yaw), sin(_cur_pitch), -cos(_cur_yaw)).normalized()
		pos += g_fwd * _speed * dt
		pos.y = clampf(pos.y, CRUISE_ALT - 10.0, GO_AROUND_ALT + 15.0)
		_aircraft_root.position = pos

		_clearance_retry_t -= dt
		if _clearance_retry_t <= 0.0:
			_clearance_retry_t = 1.5
			if _atc == null or _atc.request_landing_clearance(CALLSIGN):
				_has_landing_clearance = true
				_go_around_holding = false
				_wp_idx = PATROL_PTS.size() - 1
				flight_phase_changed.emit(get_flight_phase())
		return

	if _wp_idx >= PATROL_PTS.size():
		_set_phase(Phase.FINAL_APPROACH)
		return

	var target := PATROL_PTS[_wp_idx]
	var to_t := target - pos
	var horiz_dist := Vector2(to_t.x, to_t.z).length()
	if horiz_dist < 52.0:
		_wp_idx += 1
		if _wp_idx >= PATROL_PTS.size():
			if _has_landing_clearance or _atc == null:
				_has_landing_clearance = true
				_set_phase(Phase.FINAL_APPROACH)
				return
			if _atc.request_landing_clearance(CALLSIGN):
				_has_landing_clearance = true
				_set_phase(Phase.FINAL_APPROACH)
			else:
				# Offset denied-landing go-around clear of RWY 09 glide slope (Z = -450, Y = 135m)!
				_go_around_holding = true
				_go_around_idx = 0
				_clearance_retry_t = 1.5
				flight_phase_changed.emit(get_flight_phase())
			return
		target = PATROL_PTS[_wp_idx]
		to_t = target - pos

	var desired_yaw := atan2(-to_t.x, -to_t.z)
	var yaw_err := angle_difference(_cur_yaw, desired_yaw)
	var max_turn_rate := 0.42 * dt
	_cur_yaw = wrapf(_cur_yaw + clampf(yaw_err, -max_turn_rate, max_turn_rate), -PI, PI)

	# Coordinated aircraft bank angle proportional to turn rate (smooth aviation realism!)
	var target_bank := clampf(-yaw_err * 0.72, -deg_to_rad(24.0), deg_to_rad(24.0))
	_cur_roll = lerpf(_cur_roll, target_bank, clampf(dt * 2.4, 0.0, 1.0))

	var alt_err := CRUISE_ALT - pos.y
	var desired_pitch := clampf(alt_err * 0.015, -deg_to_rad(8.0), deg_to_rad(8.0))
	_cur_pitch = lerpf(_cur_pitch, desired_pitch, clampf(dt * 2.5, 0.0, 1.0))

	var fwd := Vector3(-sin(_cur_yaw), sin(_cur_pitch), -cos(_cur_yaw)).normalized()
	pos += fwd * _speed * dt
	pos.y = clampf(pos.y, CRUISE_ALT - 15.0, GO_AROUND_ALT + 15.0)
	_aircraft_root.position = pos


func _tick_final_approach(dt: float) -> void:
	_prop_rpm_norm = 0.80
	var pos := _aircraft_root.position
	# Strictly aligned straight along Runway 09 extended centerline (z = -326.0, heading East +X)
	var touch_x := -128.0
	var rem_x := touch_x - pos.x

	# Smooth glide speed reduction from 56 -> 35 m/s
	var approach_t := clampf((pos.x - (-1080.0)) / (touch_x - (-1080.0)), 0.0, 1.0)
	var target_spd := lerpf(56.0, 35.0, approach_t)
	_speed = move_toward(_speed, target_spd, 8.0 * dt)

	pos.x += _speed * dt
	pos.z = lerpf(pos.z, RWY_Z, clampf(dt * 2.6, 0.0, 1.0))

	# Smooth 3.5 deg glide slope + gentle landing flare over Runway 09 threshold (-170..-128)
	var glide_y := RWY_Y + maxf(rem_x, 0.0) * 0.096
	if rem_x < 56.0:
		# Smooth aerodynamic flare arrest
		var flare_u := clampf(1.0 - (rem_x / 56.0), 0.0, 1.0)
		glide_y = lerpf(glide_y, RWY_Y, flare_u * flare_u)
		_cur_pitch = lerpf(_cur_pitch, deg_to_rad(5.2) * sin(flare_u * PI * 0.75), clampf(dt * 3.5, 0.0, 1.0))
	else:
		_cur_pitch = lerpf(_cur_pitch, deg_to_rad(-3.6), clampf(dt * 2.5, 0.0, 1.0))

	pos.y = lerpf(pos.y, maxf(glide_y, RWY_Y), clampf(dt * 4.5, 0.0, 1.0))
	_cur_yaw = lerp_angle(_cur_yaw, -PI * 0.5, clampf(dt * 3.5, 0.0, 1.0))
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
	# Smooth STOL braking along Runway 09 centerline straight to West Taxiway exit (x = -46.0)
	var exit_x := -46.0
	var rem := maxf(exit_x - pos.x, 0.0)
	var desired_spd := clampf(sqrt(rem * 12.0), 7.2, 35.0)
	_speed = move_toward(_speed, desired_spd, 13.5 * dt)
	pos.x += _speed * dt
	pos.y = RWY_Y
	pos.z = lerpf(pos.z, RWY_Z, clampf(dt * 6.0, 0.0, 1.0))
	_cur_yaw = lerp_angle(_cur_yaw, -PI * 0.5, clampf(dt * 5.0, 0.0, 1.0))
	_cur_pitch = lerpf(_cur_pitch, 0.0, clampf(dt * 3.8, 0.0, 1.0))
	_cur_roll = lerpf(_cur_roll, 0.0, clampf(dt * 5.0, 0.0, 1.0))
	_aircraft_root.position = pos

	if pos.x >= exit_x - 1.5:
		_set_phase(Phase.TAXI_TO_APRON)
		_wp_idx = 1


func _tick_taxi_in(dt: float) -> void:
	_prop_rpm_norm = move_toward(_prop_rpm_norm, 0.52, dt * 0.20)
	# Release Runway 09/27 lock as soon as CASA-212 vacates onto West Taxiway South of Runway edge (Z >= -314.0)!
	if _has_landing_clearance and _atc != null and _aircraft_root.position.z >= -314.0:
		_has_landing_clearance = false
		_atc.release_runway(CALLSIGN)
	var finished := _follow_ground_waypoints(TAXI_IN_PTS, 8.2, 1.5, dt)
	if finished:
		_aircraft_root.position = APRON_STAND
		_set_phase(Phase.PARKED_APRON)


func _follow_ground_waypoints(pts: Array[Vector3], max_spd: float, turn_rate: float, dt: float) -> bool:
	if _wp_idx >= pts.size():
		return true
	var target := pts[_wp_idx]
	var pos := _aircraft_root.position
	var to_t := target - pos
	var dist := Vector2(to_t.x, to_t.z).length()
	if dist < 2.2:
		_wp_idx += 1
		if _wp_idx >= pts.size():
			return true
		target = pts[_wp_idx]
		to_t = target - pos
		dist = Vector2(to_t.x, to_t.z).length()

	var desired_yaw := atan2(-to_t.x, -to_t.z)
	var yaw_err := angle_difference(_cur_yaw, desired_yaw)
	_cur_yaw = wrapf(_cur_yaw + clampf(yaw_err, -turn_rate * dt, turn_rate * dt), -PI, PI)

	var corner_scale := clampf(1.0 - absf(yaw_err) * 0.45, 0.42, 1.0)
	var target_spd := max_spd * corner_scale
	if _wp_idx == pts.size() - 1 and dist < 12.0:
		target_spd = minf(target_spd, maxf(dist * 0.75, 2.2))
	_speed = move_toward(_speed, target_spd, 6.5 * dt)

	var step_dir := Vector3(-sin(_cur_yaw), 0.0, -cos(_cur_yaw))
	pos.x += step_dir.x * _speed * dt
	pos.z += step_dir.z * _speed * dt
	pos.y = lerpf(pos.y, target.y, clampf(dt * 4.0, 0.0, 1.0))
	_cur_pitch = lerpf(_cur_pitch, 0.0, clampf(dt * 5.0, 0.0, 1.0))
	_cur_roll = lerpf(_cur_roll, 0.0, clampf(dt * 5.0, 0.0, 1.0))
	_aircraft_root.position = pos
	return false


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


func _build_aircraft_visuals() -> void:
	_aircraft_root = Node3D.new()
	_aircraft_root.name = "CASA212Aircraft"
	add_child(_aircraft_root)

	# Basic fuselage collider enabled ONLY while parked on apron (prevents player walking through parked aircraft!)
	var body := StaticBody3D.new()
	body.name = "CASA212ParkedCollider"
	body.collision_layer = 1
	body.collision_mask = 0
	body.position = Vector3(0.0, 1.85, 0.0)
	var col := CollisionShape3D.new()
	var sh := BoxShape3D.new()
	sh.size = Vector3(4.2, 3.2, 14.5)
	col.shape = sh
	col.disabled = (_phase != Phase.PARKED_APRON)
	body.add_child(col)
	_aircraft_root.add_child(body)
	_hull_collider = col

	var loaded := false
	var res_path := "res://assets/models/CASA212_Plane.glb"
	if ResourceLoader.exists(res_path):
		var packed := load(res_path) as PackedScene
		if packed != null:
			var inst := packed.instantiate() as Node3D
			if inst != null:
				_aircraft_root.add_child(inst)
				_enable_shadows_recursive(inst)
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
