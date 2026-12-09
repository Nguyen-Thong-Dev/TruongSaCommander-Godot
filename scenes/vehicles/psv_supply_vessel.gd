extends Node3D
class_name PSVSupplyVessel

## V8.4.0 Wave 2 — Autonomous Offshore Platform Supply Vessel "PSV TRƯỜNG SA-09"
## Dimensions: 62.0m x 13.5m (bow -Z, stern +Z), orange/navy offshore hull, tall forward bridge
## superstructure, wide flat aft cargo deck carrying drill pipes & orange supply containers,
## slewing offshore deck crane, rotating X-band radar & CurvedWakeTrail.
##
## Autonomous Shuttle FSM along verified zero-conflict offshore waypoints:
##   PORT_BERTH (391.5, 72.0) -> (385, 240) -> (365, 580) -> (200, 880) -> (180, 1480)
##   -> (175, 2100) -> RIG_BERTH (165.0, 2580.0) (and exact reverse on INBOUND).
## States: "BERT_PORT", "OUTBOUND", "UNLOADING_RIG" (25s crane transfer -> +8 fuel + status update), "INBOUND".
## Auto-schedules twice daily (08:00 & 14:30) and responds immediately to OilGasManager.psv_dispatch_requested.
##
## Metal iOS 30/60 FPS Guardrails:
## - cast_shadow = OFF on all meshes, 0 dynamic lights, Tier-1 fine details visibility_range_end = 1800.0
##   (VISIBILITY_RANGE_FADE_DISABLED), CurvedWakeTrail active strictly underway & camera < 520m.
## - Zero per-frame heap allocations, clean _exit_tree() teardown (0 ObjectDB leaks).

const PSV_NAME: String = "PSV TRƯỜNG SA-09"
const PSV_PORT_BERTH := Vector3(391.5, 0.0, 72.0)
const PSV_PORT_YAW: float = PI
const OIL_RIG_PSV_BERTH := Vector3(165.0, 0.0, 2580.0)
const RIG_BERTH_YAW: float = -0.62 # Station-keeping along NW flank of Rig so Starboard crane faces Rig directly!

const STATE_BERT_PORT: String = "BERT_PORT"
const STATE_OUTBOUND: String = "OUTBOUND"
const STATE_UNLOADING_RIG: String = "UNLOADING_RIG"
const STATE_INBOUND: String = "INBOUND"

const UNLOAD_DURATION_SEC: float = 25.0
const CRUISE_SPEED_MPS: float = 11.2
const APPROACH_SPEED_MPS: float = 3.8
const TURN_RATE_RAD: float = 0.42
const STERN_WAKE_Z: float = 30.2
const WAKE_MAX_DIST_SQ: float = 520.0 * 520.0
const TIER1_VIS_END: float = 1800.0
const BUOY_SKIP_DIST_SQ: float = 2200.0 * 2200.0

# Verified zero-conflict offshore route waypoints (Port -> Rig; reverse for Rig -> Port)
const ROUTE_WAYPOINTS: Array[Vector2] = [
	Vector2(391.5,   72.0), # 0: PORT_BERTH (West of Outer Frigate Pier X=402, East of SE Breakwater X=362)
	Vector2(385.0,  240.0), # 1: South harbor departure gate
	Vector2(365.0,  580.0), # 2: SE offshore transit corridor (clears Express Ferry apex X=325 by > 40m!)
	Vector2(200.0,  880.0), # 3: Mid-South open ocean
	Vector2(180.0, 1480.0), # 4: Deep South lane (clears DK1/15 at X=1555 by > 1.3 km!)
	Vector2(175.0, 2100.0), # 5: Rig approach alignment
	Vector2(165.0, 2580.0), # 6: RIG_BERTH (NW of ĐẠI HÙNG-TS at (220, 2620))
]

var _hull_pivot: Node3D = null
var _crane_pivot: Node3D = null
var _radar_pivot: Node3D = null
var _wake: CurvedWakeTrail = null

var _game_state: Node = null
var _ocean_physics: Node = null
var _oil_mgr: Node = null
var _audio_mgr: Node = null
var _sig_connected: bool = false

var _state: String = STATE_BERT_PORT
var _pos_xz: Vector2 = Vector2(PSV_PORT_BERTH.x, PSV_PORT_BERTH.z)
var _yaw: float = PSV_PORT_YAW
var _speed_mps: float = 0.0
var _wp_idx: int = 0
var _unload_timer: float = 0.0
var _trips_completed: int = 0

var _sched_day: int = -1
var _sched_08_done: bool = false
var _sched_1430_done: bool = false

var _anim_t: float = 0.0
var _idle_proc_accum: float = 0.0
var _prev_yaw: float = PSV_PORT_YAW
var _yaw_rate_smooth: float = 0.0
var _turn_heel: float = 0.0
var _heave_y: float = 0.0
var _pitch_rad: float = 0.0
var _roll_rad: float = 0.0
var _heave_vel: float = 0.0
var _pitch_vel: float = 0.0
var _roll_vel: float = 0.0


func _ready() -> void:
	add_to_group("psv_supply_vessel")
	set_meta("no_batch", true)

	_game_state = get_node_or_null("/root/GameState")
	_ocean_physics = get_node_or_null("/root/OceanPhysics")
	_oil_mgr = get_node_or_null("/root/OilGasManager")
	_audio_mgr = get_node_or_null("/root/AudioManager")

	if _oil_mgr != null and is_instance_valid(_oil_mgr) and _oil_mgr.has_signal("psv_dispatch_requested"):
		if not _oil_mgr.is_connected("psv_dispatch_requested", dispatch_supply_run_now):
			_oil_mgr.connect("psv_dispatch_requested", dispatch_supply_run_now)
			_sig_connected = true

	_build_psv_model()
	_apply_transform(0.016, true)
	_sync_oil_manager_status()


func _exit_tree() -> void:
	if _sig_connected and _oil_mgr != null and is_instance_valid(_oil_mgr):
		if _oil_mgr.has_signal("psv_dispatch_requested") and _oil_mgr.is_connected("psv_dispatch_requested", dispatch_supply_run_now):
			_oil_mgr.disconnect("psv_dispatch_requested", dispatch_supply_run_now)
	_sig_connected = false

	if _wake != null and is_instance_valid(_wake):
		_wake.clear_trail()
	_wake = null
	_crane_pivot = null
	_radar_pivot = null
	_hull_pivot = null
	_game_state = null
	_ocean_physics = null
	_oil_mgr = null
	_audio_mgr = null


func _process(delta: float) -> void:
	var dt := minf(delta, 0.10)
	if _game_state != null and (bool(_game_state.get("title_screen_open")) or bool(_game_state.get("cinematic_playing"))):
		return

	var in_other_interior := (
		InteriorManager != null
		and InteriorManager.is_in_interior()
		and InteriorManager.current_building_id != "commander_home"
		and not InteriorManager.is_external_uav_pilot_view_active()
	)
	var far_away := false
	if not in_other_interior:
		var cam := get_viewport().get_camera_3d() if get_viewport() != null else null
		if cam != null and is_instance_valid(cam):
			var dist_sq := Vector2(cam.global_position.x, cam.global_position.z).distance_squared_to(_pos_xz)
			far_away = (dist_sq > (1200.0 * 1200.0 if _state == STATE_BERT_PORT else 1500.0 * 1500.0))
	if in_other_interior or far_away:
		var interval := 0.45 if _state == STATE_BERT_PORT else 0.25
		_idle_proc_accum += dt
		if _idle_proc_accum < interval:
			return
		var step_dt := _idle_proc_accum
		_idle_proc_accum = 0.0
		_anim_t += step_dt
		_check_daily_schedule()
		_step_fsm(step_dt)
		_apply_transform(minf(step_dt, 0.05), false)
		_update_crane_and_radar(minf(step_dt, 0.10))
		_update_wake_trail(minf(step_dt, 0.10))
		return
	_idle_proc_accum = 0.0
	_anim_t += dt

	_check_daily_schedule()
	_step_fsm(dt)
	_apply_transform(dt, false)
	_update_crane_and_radar(dt)
	_update_wake_trail(dt)


# ==============================================================================
# PUBLIC API (SHARED CONTRACT)
# ==============================================================================
func dispatch_supply_run_now() -> void:
	if _state == STATE_BERT_PORT:
		_state = STATE_OUTBOUND
		_wp_idx = 1
		_unload_timer = 0.0
		_play_horn_if_near()
		_sync_oil_manager_status()
	elif _state == STATE_INBOUND:
		# Smoothly turn around back toward the rig from current live position
		_state = STATE_OUTBOUND
		_wp_idx = clampi(_wp_idx + 1, 1, ROUTE_WAYPOINTS.size() - 1)
		_play_horn_if_near()
		_sync_oil_manager_status()
	else:
		_sync_oil_manager_status()


func get_world_pos() -> Vector3:
	if is_inside_tree():
		return global_position
	return Vector3(_pos_xz.x, _heave_y, _pos_xz.y)


func get_state() -> String:
	return _state


func get_status_label(include_timer: bool = true) -> String:
	match _state:
		STATE_OUTBOUND:
			return "Đang ra Giàn ĐẠI HÙNG-TS"
		STATE_UNLOADING_RIG:
			if include_timer:
				var rem := maxi(1, int(ceilf(UNLOAD_DURATION_SEC - _unload_timer)))
				return "Đang bốc dỡ tại Giàn (%ds)" % rem
			return "Đang bốc dỡ tại Giàn"
		STATE_INBOUND:
			return "Đang về Bến Dầu Khí"
		_:
			return "Neo Bến Dầu Khí"


func export_save_dict() -> Dictionary:
	return {
		"state": _state,
		"pos_x": snappedf(_pos_xz.x, 0.01),
		"pos_z": snappedf(_pos_xz.y, 0.01),
		"yaw": snappedf(_yaw, 0.001),
		"speed_mps": snappedf(_speed_mps, 0.01),
		"wp_idx": _wp_idx,
		"unload_timer": snappedf(_unload_timer, 0.01),
		"trips_completed": _trips_completed,
		"sched_day": _sched_day,
		"sched_08_done": _sched_08_done,
		"sched_1430_done": _sched_1430_done,
	}


func import_save_dict(d: Dictionary) -> void:
	if d.is_empty():
		_reset_to_port()
		return
	var st := str(d.get("state", STATE_BERT_PORT))
	if st != STATE_BERT_PORT and st != STATE_OUTBOUND and st != STATE_UNLOADING_RIG and st != STATE_INBOUND:
		st = STATE_BERT_PORT
	_state = st
	_pos_xz = Vector2(
		float(d.get("pos_x", PSV_PORT_BERTH.x)),
		float(d.get("pos_z", PSV_PORT_BERTH.z))
	)
	_yaw = float(d.get("yaw", PSV_PORT_YAW))
	_prev_yaw = _yaw
	_speed_mps = clampf(float(d.get("speed_mps", 0.0)), 0.0, CRUISE_SPEED_MPS)
	_wp_idx = clampi(int(d.get("wp_idx", 0)), 0, ROUTE_WAYPOINTS.size() - 1)
	_unload_timer = clampf(float(d.get("unload_timer", 0.0)), 0.0, UNLOAD_DURATION_SEC)
	_trips_completed = maxi(0, int(d.get("trips_completed", 0)))
	_sched_day = int(d.get("sched_day", -1))
	_sched_08_done = bool(d.get("sched_08_done", false))
	_sched_1430_done = bool(d.get("sched_1430_done", false))
	_heave_vel = 0.0
	_pitch_vel = 0.0
	_roll_vel = 0.0
	_yaw_rate_smooth = 0.0
	_turn_heel = 0.0
	if _wake != null and is_instance_valid(_wake):
		_wake.clear_trail()
	_apply_transform(0.016, true)
	_sync_oil_manager_status()


func _reset_to_port() -> void:
	_state = STATE_BERT_PORT
	_pos_xz = Vector2(PSV_PORT_BERTH.x, PSV_PORT_BERTH.z)
	_yaw = PSV_PORT_YAW
	_prev_yaw = PSV_PORT_YAW
	_speed_mps = 0.0
	_wp_idx = 0
	_unload_timer = 0.0
	_heave_y = 0.0
	_pitch_rad = 0.0
	_roll_rad = 0.0
	_heave_vel = 0.0
	_pitch_vel = 0.0
	_roll_vel = 0.0
	if _wake != null and is_instance_valid(_wake):
		_wake.clear_trail()
	_apply_transform(0.016, true)
	_sync_oil_manager_status()


# ==============================================================================
# AUTONOMOUS SHUTTLE FSM & SCHEDULE (08:00 & 14:30)
# ==============================================================================
func _check_daily_schedule() -> void:
	if _game_state == null:
		return
	var cur_day := int(_game_state.get("day_count"))
	var tod := float(_game_state.get("time_of_day"))
	if cur_day != _sched_day:
		_sched_day = cur_day
		_sched_08_done = (tod > 8.35)
		_sched_1430_done = (tod > 14.85)
	if _state != STATE_BERT_PORT:
		return
	if not _sched_08_done and tod >= 8.0 and tod < 8.35:
		_sched_08_done = true
		dispatch_supply_run_now()
	elif not _sched_1430_done and tod >= 14.5 and tod < 14.85:
		_sched_1430_done = true
		dispatch_supply_run_now()


func _step_fsm(dt: float) -> void:
	match _state:
		STATE_BERT_PORT:
			var port_xz := ROUTE_WAYPOINTS[0]
			_pos_xz = _pos_xz.move_toward(port_xz, dt * 1.5)
			_yaw = _step_angle(_yaw, PSV_PORT_YAW, 0.55 * dt)
			_speed_mps = move_toward(_speed_mps, 0.0, 2.5 * dt)

		STATE_OUTBOUND:
			var target_wp: Vector2 = ROUTE_WAYPOINTS[clampi(_wp_idx, 0, ROUTE_WAYPOINTS.size() - 1)]
			var to_wp := target_wp - _pos_xz
			var dist := to_wp.length()
			var is_final := (_wp_idx >= ROUTE_WAYPOINTS.size() - 1)
			var arrive_r := 8.5 if is_final else 26.0
			if dist <= arrive_r:
				if is_final:
					_pos_xz = ROUTE_WAYPOINTS[ROUTE_WAYPOINTS.size() - 1]
					_speed_mps = 0.0
					_unload_timer = 0.0
					_state = STATE_UNLOADING_RIG
					_play_horn_if_near()
					_sync_oil_manager_status()
					return
				_wp_idx += 1
				target_wp = ROUTE_WAYPOINTS[_wp_idx]
				to_wp = target_wp - _pos_xz
				dist = to_wp.length()

			var desired_spd := CRUISE_SPEED_MPS
			if _wp_idx <= 1:
				desired_spd = lerpf(APPROACH_SPEED_MPS, CRUISE_SPEED_MPS, smoothstep(0.0, 140.0, _pos_xz.distance_to(ROUTE_WAYPOINTS[0])))
			elif is_final and dist < 240.0:
				desired_spd = lerpf(1.8, CRUISE_SPEED_MPS, smoothstep(10.0, 240.0, dist))
			_speed_mps = move_toward(_speed_mps, desired_spd, 1.8 * dt)
			if dist > 0.2:
				var desired_yaw := atan2(-to_wp.x, -to_wp.y)
				_yaw = _step_angle(_yaw, desired_yaw, TURN_RATE_RAD * dt)
			var fwd := Vector2(-sin(_yaw), -cos(_yaw))
			_pos_xz += fwd * (_speed_mps * dt)

		STATE_UNLOADING_RIG:
			var rig_wp := ROUTE_WAYPOINTS[ROUTE_WAYPOINTS.size() - 1]
			_pos_xz = _pos_xz.move_toward(rig_wp, dt * 1.2)
			_yaw = _step_angle(_yaw, RIG_BERTH_YAW, 0.35 * dt)
			_speed_mps = move_toward(_speed_mps, 0.0, 2.2 * dt)
			_unload_timer += dt
			if _unload_timer >= UNLOAD_DURATION_SEC:
				_unload_timer = 0.0
				_trips_completed += 1
				if _game_state != null and _game_state.has_method("add_warehouse_stock"):
					_game_state.call("add_warehouse_stock", "fuel", 8)
				_state = STATE_INBOUND
				_wp_idx = ROUTE_WAYPOINTS.size() - 2
				_play_horn_if_near()
				_sync_oil_manager_status()

		STATE_INBOUND:
			var is_port := (_wp_idx <= 0)
			if is_port:
				# Final port docking: rotate in open water (Z>=205m) to yaw=PI (bow South) & align X=391.5,
				# then back stern-first straight North into PSV_PORT_BERTH (391.5, 72.0) keeping hullX strictly in [384.75..398.25]!
				var port_wp := ROUTE_WAYPOINTS[0]
				var yaw_err := absf(wrapf(PSV_PORT_YAW - _yaw, -PI, PI))
				var rem_z := _pos_xz.y - port_wp.y
				if rem_z <= 1.2 and absf(_pos_xz.x - port_wp.x) <= 1.4 and yaw_err <= 0.12:
					_pos_xz = port_wp
					_yaw = PSV_PORT_YAW
					_speed_mps = 0.0
					_state = STATE_BERT_PORT
					_play_horn_if_near()
					_sync_oil_manager_status()
					return
				if yaw_err > 0.04 or (_pos_xz.y > 195.0 and absf(_pos_xz.x - port_wp.x) > 0.45):
					# Sub-phase A: stop forward headway in open water, swing bow South (yaw=PI) & line up on X=391.5
					_speed_mps = move_toward(_speed_mps, 0.0, 2.8 * dt)
					_yaw = _step_angle(_yaw, PSV_PORT_YAW, 0.58 * dt)
					_pos_xz.x = move_toward(_pos_xz.x, port_wp.x, 2.4 * dt)
					if _pos_xz.y < 205.0 and yaw_err > 0.18:
						_pos_xz.y = move_toward(_pos_xz.y, 205.0, 2.0 * dt)
				else:
					# Sub-phase B: back stern-first straight North cleanly inside X[362..402] slip!
					_yaw = _step_angle(_yaw, PSV_PORT_YAW, 0.65 * dt)
					_pos_xz.x = move_toward(_pos_xz.x, port_wp.x, 1.8 * dt)
					if rem_z <= 0.5:
						_pos_xz = port_wp
						_yaw = PSV_PORT_YAW
						_speed_mps = 0.0
						_state = STATE_BERT_PORT
						_play_horn_if_near()
						_sync_oil_manager_status()
						return
					var astern_target := lerpf(1.4, APPROACH_SPEED_MPS, smoothstep(4.0, 90.0, maxf(rem_z, 0.0)))
					_speed_mps = move_toward(_speed_mps, astern_target, 1.8 * dt)
					var fwd_b := Vector2(-sin(_yaw), -cos(_yaw))
					_pos_xz -= fwd_b * (_speed_mps * dt)
				return

			var target_wp: Vector2 = ROUTE_WAYPOINTS[clampi(_wp_idx, 1, ROUTE_WAYPOINTS.size() - 1)]
			var to_wp := target_wp - _pos_xz
			var dist := to_wp.length()
			var arrive_r := 12.0 if _wp_idx == 1 else 26.0
			if dist <= arrive_r:
				_wp_idx -= 1
				if _wp_idx <= 0:
					return
				target_wp = ROUTE_WAYPOINTS[_wp_idx]
				to_wp = target_wp - _pos_xz
				dist = to_wp.length()

			var desired_spd := CRUISE_SPEED_MPS
			if _wp_idx == 1 and dist < 150.0:
				desired_spd = lerpf(2.2, CRUISE_SPEED_MPS, smoothstep(10.0, 150.0, dist))
			elif _wp_idx >= ROUTE_WAYPOINTS.size() - 2:
				desired_spd = lerpf(APPROACH_SPEED_MPS, CRUISE_SPEED_MPS, smoothstep(0.0, 120.0, _pos_xz.distance_to(ROUTE_WAYPOINTS[ROUTE_WAYPOINTS.size() - 1])))
			_speed_mps = move_toward(_speed_mps, desired_spd, 1.8 * dt)
			if dist > 0.2:
				var desired_yaw := atan2(-to_wp.x, -to_wp.y)
				_yaw = _step_angle(_yaw, desired_yaw, TURN_RATE_RAD * dt)
			var fwd := Vector2(-sin(_yaw), -cos(_yaw))
			_pos_xz += fwd * (_speed_mps * dt)


func _sync_oil_manager_status() -> void:
	if _oil_mgr == null or not is_instance_valid(_oil_mgr):
		return
	if _oil_mgr.has_method("set_psv_status"):
		_oil_mgr.call("set_psv_status", get_status_label(false))


func _play_horn_if_near() -> void:
	if _audio_mgr == null or not _audio_mgr.has_method("play_ship_horn"):
		return
	var vp := get_viewport()
	var cam: Camera3D = vp.get_camera_3d() if vp != null else null
	if cam != null and is_instance_valid(cam):
		var ship_wp := Vector3(_pos_xz.x, 0.0, _pos_xz.y)
		if cam.global_position.distance_squared_to(ship_wp) < 650.0 * 650.0:
			_audio_mgr.call("play_ship_horn")


# ==============================================================================
# BUOYANCY, CRANE/RADAR & CURVED WAKE TRAIL (ZERO ALLOC!)
# ==============================================================================
func _apply_transform(dt: float, snap: bool) -> void:
	if _hull_pivot == null:
		return

	var fwd2 := Vector2(-sin(_yaw), -cos(_yaw))
	var right2 := Vector2(cos(_yaw), -sin(_yaw))
	var is_moored := (_state == STATE_BERT_PORT)

	var vp := get_viewport()
	var cam: Camera3D = vp.get_camera_3d() if vp != null else null
	var cam_d2 := INF
	if cam != null and is_instance_valid(cam):
		cam_d2 = cam.global_position.distance_squared_to(Vector3(_pos_xz.x, 0.0, _pos_xz.y))

	if snap or is_moored or cam_d2 > BUOY_SKIP_DIST_SQ:
		var calm_y := 0.0
		if is_moored and _ocean_physics != null and cam_d2 < 320.0 * 320.0:
			calm_y = float(_ocean_physics.sample_wave_height(_pos_xz.x, _pos_xz.y)) * 0.25
		_heave_y = calm_y
		_pitch_rad = 0.0
		_roll_rad = 0.0
		_heave_vel = 0.0
		_pitch_vel = 0.0
		_roll_vel = 0.0
		_prev_yaw = _yaw
		_yaw_rate_smooth = 0.0
		_turn_heel = 0.0
	else:
		var yaw_diff := angle_difference(_prev_yaw, _yaw)
		var raw_yr := clampf(yaw_diff / maxf(dt, 0.001), -0.60, 0.60) if absf(yaw_diff) < 0.50 else 0.0
		_yaw_rate_smooth = lerpf(_yaw_rate_smooth, raw_yr, 1.0 - exp(-4.0 * dt))
		_prev_yaw = _yaw
		var raw_heel := clampf(-_speed_mps * _yaw_rate_smooth * 0.095, -0.13, 0.13)
		_turn_heel = lerpf(_turn_heel, raw_heel, 1.0 - exp(-4.5 * dt))

		var b4 := Vector4.ZERO
		if _ocean_physics != null:
			b4 = _ocean_physics.sample_vessel_buoyancy_4pt(_pos_xz, fwd2, right2, 24.5, 6.2)
		var target_y := b4.x * 0.85
		var target_pitch := clampf(b4.y * 0.60, -0.11, 0.11)
		var wave_roll: float = b4.z * 0.56
		if OceanPhysics != null:
			var beam_dot: float = absf(right2.dot(OceanPhysics.wind_dir))
			if beam_dot > 0.65:
				var beam_t: float = clampf((beam_dot - 0.65) / 0.35, 0.0, 1.0)
				wave_roll *= (1.0 + 0.22 * beam_t)
		var target_roll := clampf(wave_roll + _turn_heel, -0.18, 0.18)

		var sub_dt := minf(dt, 0.05)
		_heave_vel += ((target_y - _heave_y) * 7.6 - _heave_vel * 4.6) * sub_dt
		_heave_y += _heave_vel * sub_dt
		_pitch_vel += ((target_pitch - _pitch_rad) * 7.4 - _pitch_vel * 4.6) * sub_dt
		_roll_vel += ((target_roll - _roll_rad) * 6.6 - _roll_vel * 4.2) * sub_dt
		_pitch_rad = clampf(_pitch_rad + _pitch_vel * sub_dt, -0.14, 0.14)
		_roll_rad = clampf(_roll_rad + _roll_vel * sub_dt, -0.20, 0.20)

	position = Vector3(_pos_xz.x, _heave_y, _pos_xz.y)
	rotation = Vector3(0.0, _yaw, 0.0)
	_hull_pivot.rotation = Vector3(_pitch_rad, 0.0, _roll_rad)


func _update_crane_and_radar(dt: float) -> void:
	if _radar_pivot != null:
		_radar_pivot.rotation.y = wrapf(_radar_pivot.rotation.y + dt * 2.2, -PI, PI)
	if _crane_pivot != null:
		if _state == STATE_UNLOADING_RIG:
			# Actively slews offshore crane outboard over Starboard toward ĐẠI HÙNG-TS NW flank (clear of aft containers!)
			var target_slew := 0.85 + sin(_anim_t * 0.42) * 0.55
			_crane_pivot.rotation.y = lerpf(_crane_pivot.rotation.y, target_slew, clampf(dt * 2.4, 0.0, 1.0))
		else:
			# Neatly stowed along aft cargo deck centerline during transit & in port
			_crane_pivot.rotation.y = lerpf(_crane_pivot.rotation.y, 0.0, clampf(dt * 2.0, 0.0, 1.0))


func _update_wake_trail(dt: float) -> void:
	if _wake == null or not is_instance_valid(_wake):
		return
	var underway := (_state == STATE_OUTBOUND or (_state == STATE_INBOUND and _wp_idx > 0)) and _speed_mps > 0.6
	var in_range := false
	if underway:
		var vp := get_viewport()
		var cam: Camera3D = vp.get_camera_3d() if vp != null else null
		if cam != null and is_instance_valid(cam):
			in_range = cam.global_position.distance_squared_to(Vector3(_pos_xz.x, 0.0, _pos_xz.y)) < WAKE_MAX_DIST_SQ
	if not in_range:
		if _wake.visible:
			_wake.clear_trail()
		return

	var fwd2 := Vector2(-sin(_yaw), -cos(_yaw))
	var right2 := Vector2(cos(_yaw), -sin(_yaw))
	var stern_xz := Vector2(_pos_xz.x - fwd2.x * STERN_WAKE_Z, _pos_xz.y - fwd2.y * STERN_WAKE_Z)
	var drift_est := clampf(-_yaw_rate_smooth * 1.1, -0.22, 0.22)
	var thr_abs := clampf(_speed_mps / CRUISE_SPEED_MPS, 0.0, 1.0)
	_wake.update_trail(dt, stern_xz, fwd2, right2, _speed_mps, drift_est, thr_abs, underway)


static func _step_angle(from_ang: float, to_ang: float, max_step: float) -> float:
	var diff := wrapf(to_ang - from_ang, -PI, PI)
	if absf(diff) <= max_step:
		return to_ang
	return from_ang + signf(diff) * max_step


# ==============================================================================
# 62m x 13.5m MODERN OFFSHORE PSV MODEL BUILDER (<= 5 DC, 0 LIGHTS, cast_shadow = OFF)
# ==============================================================================
func _build_psv_model() -> void:
	_hull_pivot = Node3D.new()
	_hull_pivot.name = "PSVHullPivot"
	_hull_pivot.rotation_order = EULER_ORDER_YXZ
	add_child(_hull_pivot)

	var st_macro := SurfaceTool.new()
	st_macro.begin(Mesh.PRIMITIVE_TRIANGLES)

	var st_detail := SurfaceTool.new()
	st_detail.begin(Mesh.PRIMITIVE_TRIANGLES)

	var st_nav := SurfaceTool.new()
	st_nav.begin(Mesh.PRIMITIVE_TRIANGLES)

	var c_keel_red := Color(0.58, 0.14, 0.11)
	var c_hull_navy := Color(0.10, 0.20, 0.36)
	var c_hull_org := Color(0.94, 0.38, 0.08)
	var c_white := Color(0.92, 0.93, 0.93)
	var c_glass := Color(0.10, 0.22, 0.34)
	var c_wood_deck := Color(0.56, 0.40, 0.24)
	var c_steel_dk := Color(0.20, 0.24, 0.30)
	var c_steel_lt := Color(0.70, 0.74, 0.78)
	var c_cont_org := Color(0.96, 0.42, 0.08)
	var c_cont_teal := Color(0.14, 0.48, 0.50)
	var c_cont_yel := Color(0.94, 0.76, 0.12)
	var c_rubber := Color(0.10, 0.11, 0.13)
	var c_nav_red := Color(1.0, 0.16, 0.12)
	var c_nav_grn := Color(0.14, 1.0, 0.44)
	var c_nav_wht := Color(1.0, 0.98, 0.86)

	# --- 1. MACRO HULL & FORWARD BRIDGE SUPERSTRUCTURE (62.0m Z[-31..+31], 13.5m X[-6.75..+6.75]) ---
	# Main parallel hull body (Z[-18..+31])
	_st_add_box(st_macro, Vector3(0.0, -1.70, 6.5), Vector3(13.2, 3.40, 49.0), c_keel_red)
	_st_add_box(st_macro, Vector3(0.0,  1.80, 6.5), Vector3(13.5, 3.60, 49.0), c_hull_navy)
	# Iconic safety-orange shear stripe along full hull sides & stern transom
	_st_add_box(st_macro, Vector3(0.0,  3.15, 6.5), Vector3(13.64, 0.72, 49.2), c_hull_org)
	# Wide flat aft working cargo deck base (Z[-6..+31], Y = 3.60m) + protective orange crash-rail side bulwarks!
	_st_add_box(st_macro, Vector3(0.0,  3.62, 12.2), Vector3(13.1, 0.18, 36.8), c_steel_dk)
	_st_add_box(st_macro, Vector3(-6.45, 4.45, 12.2), Vector3(0.55, 1.65, 36.4), c_hull_org)
	_st_add_box(st_macro, Vector3( 6.45, 4.45, 12.2), Vector3(0.55, 1.65, 36.4), c_hull_org)
	_st_add_box(st_macro, Vector3(0.0, 4.10, 30.6), Vector3(13.2, 0.95, 0.55), c_hull_navy)

	# High-Freeboard Tapered Bow (Z[-31.0..-18.0]) + Bulbous Bow
	var bz: PackedFloat32Array = [-18.0, -22.5, -26.5, -29.5, -31.0]
	var bw: PackedFloat32Array = [13.5, 11.4, 8.2, 4.4, 1.4]
	for bi in range(bz.size() - 1):
		var zc := (bz[bi] + bz[bi + 1]) * 0.5
		var zl := absf(bz[bi + 1] - bz[bi]) + 0.15
		var w := (bw[bi] + bw[bi + 1]) * 0.5
		_st_add_box(st_macro, Vector3(0.0, -1.65, zc), Vector3(w * 0.92, 3.30, zl), c_keel_red)
		_st_add_box(st_macro, Vector3(0.0,  2.45, zc), Vector3(w, 4.90, zl), c_hull_navy)
		_st_add_box(st_macro, Vector3(0.0,  4.50, zc), Vector3(w + 0.12, 0.78, zl), c_hull_org)
	_st_add_cyl(st_macro, Vector3(0.0, -1.5, -30.5), 0.95, 1.35, 3.4, c_keel_red, 8, Vector3(PI * 0.5, 0.0, 0.0))

	# Tall Forward Bridge Superstructure (Z[-24.5..-6.2], 4 tiers rising to Y = 16.2m!)
	_st_add_box(st_macro, Vector3(0.0,  5.65, -14.8), Vector3(12.2, 4.10, 17.6), c_white)
	_st_add_box(st_macro, Vector3(0.0,  8.85, -14.2), Vector3(11.4, 2.50, 15.0), c_white)
	_st_add_box(st_macro, Vector3(0.0, 11.35, -13.6), Vector3(10.6, 2.50, 12.2), c_hull_org)
	# 360-Degree Offshore DP2 Navigation Wheelhouse (Y = 12.6..15.8m)
	_st_add_box(st_macro, Vector3(0.0, 14.15, -13.2), Vector3(11.8, 3.00, 8.6), c_white)
	_st_add_box(st_macro, Vector3(0.0, 14.35, -17.54), Vector3(10.6, 1.35, 0.12), c_glass)
	_st_add_box(st_macro, Vector3(0.0, 14.35,  -8.86), Vector3(10.2, 1.35, 0.12), c_glass)
	_st_add_box(st_macro, Vector3(-5.94, 14.35, -13.2), Vector3(0.12, 1.35, 7.6), c_glass)
	_st_add_box(st_macro, Vector3( 5.94, 14.35, -13.2), Vector3(0.12, 1.35, 7.6), c_glass)
	# Twin Side Exhaust Uptake Funnels behind Bridge (X = +/-4.4, Z = -6.8)
	for fx: float in [-4.4, 4.4]:
		_st_add_box(st_macro, Vector3(fx, 11.4, -6.8), Vector3(1.65, 8.4, 2.2), c_hull_org)
		_st_add_box(st_macro, Vector3(fx, 15.8, -6.8), Vector3(1.70, 0.85, 2.25), c_steel_dk)

	# --- 2. TIER 1 FINE CARGO & DECK DETAILS (visibility_range_end = 1800.0, FADE_DISABLED!) ---
	# Heavy Tropical Timber Planked Aft Working Deck (Z[-5.2..+29.6])
	_st_add_box(st_detail, Vector3(0.0, 3.74, 12.2), Vector3(12.2, 0.06, 34.8), c_wood_deck)
	# 6 Offshore Supply Containers (20ft bright orange, teal & yellow skips) on Aft Deck
	var cont_specs: Array[Array] = [
		[Vector3(-3.4, 5.02,  6.5), c_cont_org],
		[Vector3(-3.4, 5.02, 13.5), c_cont_teal],
		[Vector3(-3.4, 5.02, 20.5), c_cont_org],
		[Vector3(-3.4, 7.52,  6.5), c_cont_yel],
		[Vector3( 3.2, 5.02, 13.5), c_cont_org],
		[Vector3( 3.2, 5.02, 20.5), c_cont_teal],
	]
	for cs: Array in cont_specs:
		var cp := cs[0] as Vector3
		var cc := cs[1] as Color
		_st_add_box(st_detail, cp, Vector3(2.65, 2.48, 6.10), cc)
		_st_add_box(st_detail, cp + Vector3(0.0, 1.26, 0.0), Vector3(2.72, 0.08, 6.16), c_steel_dk)

	# Stacked Steel Drill Pipe Bundles secured in Pipe Racks on Port/Center Aft Deck (Z[-3.5..+2.8] & Z[+24..+29])
	for rack_z: float in [-1.2, 26.2]:
		_st_add_box(st_detail, Vector3(0.0, 3.92, rack_z), Vector3(9.4, 0.34, 3.4), c_steel_dk)
		for row in range(2):
			for pi in range(5):
				var pz := rack_z - 1.2 + float(pi) * 0.60
				_st_add_cyl(st_detail, Vector3(0.0, 4.30 + float(row) * 0.36, pz), 0.16, 0.16, 8.8, c_steel_lt, 8, Vector3(0.0, 0.0, PI * 0.5))

	# Cylindrical Bulk Mud / Chemical Tanks tucked forward under Superstructure overhang
	for mx: float in [-3.4, 0.0, 3.4]:
		_st_add_cyl(st_detail, Vector3(mx, 5.35, -4.6), 1.05, 1.05, 3.2, c_white, 10)
		_st_add_cyl(st_detail, Vector3(mx, 5.35, -4.6), 1.08, 1.08, 0.36, c_cont_yel, 10)

	# Starboard Deck Crane Pedestal Base at (5.4, 3.8, 2.2) (animated boom built as pivot!)
	_st_add_cyl(st_detail, Vector3(5.4, 5.1, 2.2), 0.64, 0.80, 2.6, c_cont_yel, 10)

	# Black Rubber Marine D-Fenders wrapping Hull Sides + Bridge Mast + Fast Rescue Craft
	for side_f: float in [-6.82, 6.82]:
		_st_add_box(st_detail, Vector3(side_f, 2.55, 6.0), Vector3(0.24, 0.42, 46.0), c_rubber)
	# Bridge Roof Mast Tower
	_st_add_cyl(st_detail, Vector3(0.0, 18.2, -13.4), 0.18, 0.34, 5.2, c_white, 8)
	_st_add_box(st_detail, Vector3(0.0, 19.2, -13.4), Vector3(4.2, 0.14, 0.16), c_white)
	# Orange Fast Rescue Craft (FRC) on Port Superstructure Deck
	_st_add_box(st_detail, Vector3(-5.2, 10.6, -9.8), Vector3(1.8, 1.1, 4.8), c_cont_org)

	# Emissive Navigation & Aft Working Deck Lamp Faces (0 dynamic lights!)
	_st_add_sphere(st_nav, Vector3(-6.1, 14.8, -13.6), 0.22, c_nav_red, 8, 5)
	_st_add_sphere(st_nav, Vector3( 6.1, 14.8, -13.6), 0.22, c_nav_grn, 8, 5)
	_st_add_sphere(st_nav, Vector3(0.0, 20.9, -13.4), 0.26, c_nav_wht, 8, 5)
	_st_add_sphere(st_nav, Vector3(0.0,  5.0,  30.6), 0.22, c_nav_wht, 8, 5)
	for lx: float in [-3.4, 3.4]:
		_st_add_box(st_nav, Vector3(lx, 12.8, -8.8), Vector3(0.95, 0.22, 0.10), c_nav_wht)

	# --- COMMIT MESHES (STRICT cast_shadow = OFF & visibility_range_end!) ---
	var macro_mi := MeshInstance3D.new()
	macro_mi.name = "PSV_MacroHullMesh"
	macro_mi.set_meta("no_batch", true)
	macro_mi.mesh = _commit_vc_mesh(st_macro, 0.74, 0.14, 0.22)
	macro_mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	macro_mi.visibility_range_end = 2800.0
	macro_mi.visibility_range_fade_mode = GeometryInstance3D.VISIBILITY_RANGE_FADE_DISABLED
	_hull_pivot.add_child(macro_mi)

	var detail_mi := MeshInstance3D.new()
	detail_mi.name = "PSV_Tier1_CargoAndDetails"
	detail_mi.set_meta("no_batch", true)
	detail_mi.mesh = _commit_vc_mesh(st_detail, 0.76, 0.16, 0.22)
	detail_mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	detail_mi.visibility_range_end = TIER1_VIS_END
	detail_mi.visibility_range_fade_mode = GeometryInstance3D.VISIBILITY_RANGE_FADE_DISABLED
	_hull_pivot.add_child(detail_mi)

	var nav_mat := StandardMaterial3D.new()
	nav_mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	nav_mat.vertex_color_use_as_albedo = true
	var nav_mesh := st_nav.commit()
	if nav_mesh != null and nav_mesh.get_surface_count() > 0:
		nav_mesh.surface_set_material(0, nav_mat)
	var nav_mi := MeshInstance3D.new()
	nav_mi.name = "PSV_Tier1_NavLights"
	nav_mi.set_meta("no_batch", true)
	nav_mi.mesh = nav_mesh
	nav_mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	nav_mi.visibility_range_end = TIER1_VIS_END
	nav_mi.visibility_range_fade_mode = GeometryInstance3D.VISIBILITY_RANGE_FADE_DISABLED
	_hull_pivot.add_child(nav_mi)

	# Animated Starboard Offshore Hydraulic Deck Crane Pivot (1 DC, culled > 1800m!)
	_crane_pivot = Node3D.new()
	_crane_pivot.name = "PSVDeckCranePivot"
	_crane_pivot.position = Vector3(5.4, 6.45, 2.2)
	_hull_pivot.add_child(_crane_pivot)
	var st_cr := SurfaceTool.new()
	st_cr.begin(Mesh.PRIMITIVE_TRIANGLES)
	_st_add_box(st_cr, Vector3(0.0, 0.75, 0.0), Vector3(1.5, 1.35, 1.9), c_cont_yel)
	_st_add_strut(st_cr, Vector3(0.0, 1.10, 0.5), Vector3(0.0, 6.20, 10.2), 0.24, c_cont_yel, 8)
	_st_add_strut(st_cr, Vector3(0.0, 6.20, 10.2), Vector3(0.0, 1.80, 10.2), 0.04, c_steel_lt, 5)
	_st_add_box(st_cr, Vector3(0.0, 1.55, 10.2), Vector3(0.36, 0.42, 0.34), c_cont_org)
	var cr_mi := MeshInstance3D.new()
	cr_mi.mesh = _commit_vc_mesh(st_cr, 0.72, 0.18, 0.24)
	cr_mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	cr_mi.visibility_range_end = TIER1_VIS_END
	cr_mi.visibility_range_fade_mode = GeometryInstance3D.VISIBILITY_RANGE_FADE_DISABLED
	_crane_pivot.add_child(cr_mi)

	# Rotating X-Band Radar Bar atop Forward Bridge Mast (1 DC, culled > 1000m!)
	_radar_pivot = Node3D.new()
	_radar_pivot.name = "PSVRadarPivot"
	_radar_pivot.position = Vector3(0.0, 20.3, -13.4)
	_hull_pivot.add_child(_radar_pivot)
	var st_rad := SurfaceTool.new()
	st_rad.begin(Mesh.PRIMITIVE_TRIANGLES)
	_st_add_box(st_rad, Vector3.ZERO, Vector3(2.6, 0.22, 0.24), c_white)
	var rad_mi := MeshInstance3D.new()
	rad_mi.mesh = _commit_vc_mesh(st_rad, 0.70, 0.14, 0.22)
	rad_mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	rad_mi.visibility_range_end = 1000.0
	rad_mi.visibility_range_fade_mode = GeometryInstance3D.VISIBILITY_RANGE_FADE_DISABLED
	_radar_pivot.add_child(rad_mi)

	# Solid Layer-1 Hull Collider (60.0m x 13.2m)
	var sb := StaticBody3D.new()
	sb.name = "PSVHullCollider"
	sb.collision_layer = 1
	sb.collision_mask = 0
	var col := CollisionShape3D.new()
	var shp := BoxShape3D.new()
	shp.size = Vector3(13.2, 8.0, 60.0)
	col.shape = shp
	col.position = Vector3(0.0, 2.5, 0.0)
	sb.add_child(col)
	_hull_pivot.add_child(sb)

	# Persistent World-Space CurvedWakeTrail (1 DC active underway < 520m, 0 DC berthed/far!)
	_wake = CurvedWakeTrail.new()
	_wake.name = "PSVCurvedWake"
	_wake.set_meta("no_batch", true)
	_wake.configure(5.6, 14.5, 3.0, 14.0)
	_wake.set_visibility_range(520.0)
	add_child(_wake)


# ==============================================================================
# SURFACE TOOL HELPERS (PURE CPU)
# ==============================================================================
func _st_add_strut(st: SurfaceTool, a: Vector3, b: Vector3, radius: float, col: Color, segs: int = 8) -> void:
	var diff := b - a
	var length := diff.length()
	if length < 0.01:
		return
	var mid := (a + b) * 0.5
	var dir := diff / length
	var ref_vec := Vector3.RIGHT if absf(dir.y) > 0.96 else Vector3.UP
	var x_axis := ref_vec.cross(dir).normalized()
	var z_axis := x_axis.cross(dir).normalized()
	var cm := CylinderMesh.new()
	cm.top_radius = radius
	cm.bottom_radius = radius
	cm.height = length
	cm.radial_segments = segs
	cm.rings = 1
	_st_append_prim(st, cm, Transform3D(Basis(x_axis, dir, z_axis), mid), col)


func _st_add_box(st: SurfaceTool, pos: Vector3, sz: Vector3, col: Color, rot_euler: Vector3 = Vector3.ZERO) -> void:
	var bm := BoxMesh.new()
	bm.size = sz
	_st_append_prim(st, bm, Transform3D(Basis.from_euler(rot_euler), pos), col)


func _st_add_cyl(
	st: SurfaceTool,
	pos: Vector3,
	top_r: float,
	bot_r: float,
	h: float,
	col: Color,
	segs: int = 10,
	rot_euler: Vector3 = Vector3.ZERO
) -> void:
	var cm := CylinderMesh.new()
	cm.top_radius = top_r
	cm.bottom_radius = bot_r
	cm.height = h
	cm.radial_segments = segs
	cm.rings = 1
	_st_append_prim(st, cm, Transform3D(Basis.from_euler(rot_euler), pos), col)


func _st_add_sphere(st: SurfaceTool, pos: Vector3, rad: float, col: Color, segs: int = 8, rings: int = 5) -> void:
	var sm := SphereMesh.new()
	sm.radius = rad
	sm.height = rad * 2.0
	sm.radial_segments = segs
	sm.rings = rings
	_st_append_prim(st, sm, Transform3D(Basis.IDENTITY, pos), col)


func _st_append_prim(st: SurfaceTool, prim: PrimitiveMesh, xform: Transform3D, col: Color) -> void:
	var arrs := prim.get_mesh_arrays()
	if arrs.size() < Mesh.ARRAY_MAX:
		return
	var verts_v: Variant = arrs[Mesh.ARRAY_VERTEX]
	if not (verts_v is PackedVector3Array):
		return
	var verts := verts_v as PackedVector3Array
	var nrms_v: Variant = arrs[Mesh.ARRAY_NORMAL]
	var has_nrm := (nrms_v is PackedVector3Array) and (nrms_v as PackedVector3Array).size() == verts.size()
	var nrms: PackedVector3Array = (nrms_v as PackedVector3Array) if has_nrm else PackedVector3Array()
	var idxs_v: Variant = arrs[Mesh.ARRAY_INDEX]
	var has_idx := (idxs_v is PackedInt32Array) and not (idxs_v as PackedInt32Array).is_empty()
	var idxs: PackedInt32Array = (idxs_v as PackedInt32Array) if has_idx else PackedInt32Array()
	var norm_basis := xform.basis.inverse().transposed()
	if has_idx:
		for k in range(idxs.size()):
			var vi := idxs[k]
			st.set_color(col)
			if has_nrm:
				st.set_normal((norm_basis * nrms[vi]).normalized())
			st.add_vertex(xform * verts[vi])
	else:
		for vi in range(verts.size()):
			st.set_color(col)
			if has_nrm:
				st.set_normal((norm_basis * nrms[vi]).normalized())
			st.add_vertex(xform * verts[vi])


func _commit_vc_mesh(st: SurfaceTool, rough: float, metal: float, spec: float) -> ArrayMesh:
	var mat := StandardMaterial3D.new()
	mat.vertex_color_use_as_albedo = true
	mat.albedo_color = Color.WHITE
	mat.roughness = rough
	mat.metallic = metal
	mat.metallic_specular = spec
	var mesh := st.commit()
	if mesh != null and mesh.get_surface_count() > 0:
		mesh.surface_set_material(0, mat)
	return mesh
