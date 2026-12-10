extends Node3D
class_name PSVSupplyVessel

## V14.0.0 Autonomous Offshore Platform Supply Vessel "PSV TRUONG SA-09"
## Dimensions: 62.0m x 13.5m (bow -Z, stern +Z), high-sheer curved wave-piercing offshore bow,
## 4-tier forward superstructure with 360-deg glass bridge & 2 bridge wings, twin funnels with
## Vietnam flags, timber-planked aft cargo deck with crash rails, slewing steel lattice crane,
## 4 white bulk cement/mud silos, steel-framed ISO chemical tanks, 2 drill-pipe racks with colored
## end caps, wire-lashed containers, large steel stern roller & rubber D-fenders.
##
## Autonomous Shuttle FSM along verified zero-conflict offshore waypoints:
##   PORT_BERTH (391.5, 72.0) -> (385, 240) -> (365, 580) -> (200, 880) -> (180, 1480)
##   -> (175, 2100) -> RIG_BERTH (165.0, 2580.0) (and exact reverse on INBOUND).
## States: "BERT_PORT", "OUTBOUND", "UNLOADING_RIG" (25s crane transfer -> +8 fuel), "INBOUND".
## Auto-schedules twice daily (08:00 & 14:30) and responds to OilGasManager.psv_dispatch_requested.
##
## Metal iOS 30/60 FPS Guardrails (<= 7 DC underway, 0 DC > 2400m):
## - cast_shadow = OFF on all meshes, 0 dynamic lights, VISIBILITY_RANGE_FADE_DISABLED,
##   AnimatableBody3D collider (sync_to_physics = false), OceanPhysics ship footprint registration
##   while underway (unregistered cleanly in _exit_tree), 0 heap allocs in _process.

const PSV_NAME: String = "PSV TRƯỜNG SA-09"
const PSV_FOOTPRINT_ID: String = "psv_truong_sa_09"
const PSV_PORT_BERTH := Vector3(391.5, 0.0, 72.0)
const PSV_PORT_YAW: float = PI
const OIL_RIG_PSV_BERTH := Vector3(165.0, 0.0, 2580.0)
const RIG_BERTH_YAW: float = -0.62 # Station-keeping along NW flank of Rig so Starboard crane faces Rig directly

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
const MACRO_VIS_END: float = 2400.0
const TIER1_VIS_END: float = 1800.0
const BUOY_SKIP_DIST_SQ: float = 2200.0 * 2200.0

# Verified zero-conflict offshore route waypoints (Port -> Rig; reverse for Rig -> Port)
const ROUTE_WAYPOINTS: Array[Vector2] = [
	Vector2(391.5,   72.0), # 0: PORT_BERTH (West of Outer Frigate Pier X=402, East of SE Breakwater X=362)
	Vector2(385.0,  240.0), # 1: South harbor departure gate
	Vector2(365.0,  580.0), # 2: SE offshore transit corridor (clears Express Ferry apex X=325 by > 40m)
	Vector2(200.0,  880.0), # 3: Mid-South open ocean
	Vector2(180.0, 1480.0), # 4: Deep South lane (clears DK1/15 at X=1555 by > 1.3 km)
	Vector2(175.0, 2100.0), # 5: Rig approach alignment
	Vector2(165.0, 2580.0), # 6: RIG_BERTH (NW of DAI HUNG-TS at (220, 2620))
]

var _hull_pivot: Node3D = null
var _crane_pivot: Node3D = null
var _radar_pivot: Node3D = null
var _wake: CurvedWakeTrail = null
var _livery_mat: StandardMaterial3D = null
var _livery_tex: ImageTexture = null
var _mesh_refs: Array[MeshInstance3D] = []

var _game_state: Node = null
var _ocean_physics: Node = null
var _oil_mgr: Node = null
var _audio_mgr: Node = null
var _sig_connected: bool = false
var _footprint_registered: bool = false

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

	if _ocean_physics != null and is_instance_valid(_ocean_physics) and _ocean_physics.has_method("unregister_ship_footprint"):
		_ocean_physics.unregister_ship_footprint(PSV_FOOTPRINT_ID)
	_footprint_registered = false

	for mi: MeshInstance3D in _mesh_refs:
		if mi != null and is_instance_valid(mi):
			mi.material_override = null
			mi.mesh = null
	_mesh_refs.clear()
	if _livery_mat != null:
		_livery_mat.albedo_texture = null
	_livery_mat = null
	_livery_tex = null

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
		_sync_footprint_registration()
		_play_horn_if_near()
		_sync_oil_manager_status()
	elif _state == STATE_INBOUND:
		_state = STATE_OUTBOUND
		_wp_idx = clampi(_wp_idx + 1, 1, ROUTE_WAYPOINTS.size() - 1)
		_sync_footprint_registration()
		_play_horn_if_near()
		_sync_oil_manager_status()
	else:
		_sync_oil_manager_status()


func _sync_footprint_registration() -> void:
	if _ocean_physics == null or not is_instance_valid(_ocean_physics):
		return
	if _state != STATE_BERT_PORT:
		if _ocean_physics.has_method("register_ship_footprint"):
			var fwd2 := Vector2(-sin(_yaw), -cos(_yaw))
			_ocean_physics.register_ship_footprint(PSV_FOOTPRINT_ID, _pos_xz, fwd2, 31.0, 6.75)
			_footprint_registered = true
	elif _footprint_registered:
		if _ocean_physics.has_method("unregister_ship_footprint"):
			_ocean_physics.unregister_ship_footprint(PSV_FOOTPRINT_ID)
		_footprint_registered = false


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
					_speed_mps = move_toward(_speed_mps, 0.0, 2.8 * dt)
					_yaw = _step_angle(_yaw, PSV_PORT_YAW, 0.58 * dt)
					_pos_xz.x = move_toward(_pos_xz.x, port_wp.x, 2.4 * dt)
					if _pos_xz.y < 205.0 and yaw_err > 0.18:
						_pos_xz.y = move_toward(_pos_xz.y, 205.0, 2.0 * dt)
				else:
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
# BUOYANCY, FOOTPRINT REGISTRATION, CRANE/RADAR & CURVED WAKE TRAIL (ZERO ALLOC!)
# ==============================================================================
func _apply_transform(dt: float, snap: bool) -> void:
	if _hull_pivot == null:
		return

	var fwd2 := Vector2(-sin(_yaw), -cos(_yaw))
	var right2 := Vector2(cos(_yaw), -sin(_yaw))
	var is_moored := (_state == STATE_BERT_PORT)

	# Register OceanPhysics 2D ship collision footprint while underway; unregister cleanly when berthed
	_sync_footprint_registration()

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
			var target_slew := 0.85 + sin(_anim_t * 0.42) * 0.55
			_crane_pivot.rotation.y = lerpf(_crane_pivot.rotation.y, target_slew, clampf(dt * 2.4, 0.0, 1.0))
		else:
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
# 62m x 13.5m MODERN OFFSHORE PSV MODEL BUILDER (<= 7 DC, 0 LIGHTS, cast_shadow = OFF)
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

	var c_keel_red  := Color(0.52, 0.13, 0.10) # Anti-fouling red bottom
	var c_hull_navy := Color(0.09, 0.19, 0.35) # Deep offshore navy hull
	var c_hull_org  := Color(0.93, 0.39, 0.08) # PetroVietnam high-vis offshore orange
	var c_pv_yel    := Color(0.95, 0.78, 0.12) # PetroVietnam yellow funnel & crane trim
	var c_white     := Color(0.92, 0.93, 0.92) # Ivory superstructure & railings
	var c_shade     := Color(0.80, 0.83, 0.84) # Subtle deckhouse shadow trim
	var c_win_frame := Color(0.13, 0.16, 0.21) # Bridge & cabin window frames
	var c_glass     := Color(0.08, 0.20, 0.33) # Dark-blue marine bridge glass
	var c_wood_deck := Color(0.54, 0.38, 0.23) # Anti-slip tropical timber cargo deck
	var c_timber_in := Color(0.46, 0.32, 0.19) # Inner timber cargo bulwark lining
	var c_steel_dk  := Color(0.19, 0.23, 0.28) # Heavy deck steel, stern roller, crash rails
	var c_steel_lt  := Color(0.74, 0.78, 0.82) # Stainless ISO tanks, drill pipes, wires
	var c_cont_org  := Color(0.95, 0.42, 0.08)
	var c_cont_teal := Color(0.14, 0.47, 0.50)
	var c_cont_yel  := Color(0.94, 0.76, 0.12)
	var c_cap_red   := Color(0.88, 0.16, 0.12) # Drill-pipe thread protector end caps
	var c_cap_blu   := Color(0.14, 0.46, 0.86)
	var c_rubber    := Color(0.09, 0.10, 0.12) # Heavy marine rubber D-fenders
	var c_nav_red   := Color(1.00, 0.16, 0.12)
	var c_nav_grn   := Color(0.14, 1.00, 0.44)
	var c_nav_wht   := Color(1.00, 0.98, 0.86)

	# --------------------------------------------------------------------------
	# 1. 18-STATION MODERN WAVE-PIERCING OFFSHORE SUPPLY HULL (62m x 13.5m)
	#    Each station: [z, half_keel, half_bilge, half_wl, half_deck, deck_y]
	# --------------------------------------------------------------------------
	var stations: Array[Array] = [
		[-31.00, 0.06, 0.14, 0.24, 0.32, 6.55], # High-sheer wave-piercing bow stem
		[-29.60, 0.32, 0.92, 1.55, 2.25, 6.45],
		[-27.60, 0.92, 2.15, 3.15, 4.10, 6.22],
		[-25.00, 1.95, 3.60, 4.65, 5.45, 5.82],
		[-21.80, 3.25, 4.95, 5.85, 6.32, 5.18], # Sweeping sheer curve down to aft cargo deck
		[-18.00, 4.35, 5.88, 6.52, 6.68, 4.35],
		[-13.50, 5.05, 6.35, 6.72, 6.75, 3.80],
		[ -8.00, 5.30, 6.52, 6.75, 6.75, 3.62], # Wide flat aft cargo deck starts
		[ -1.00, 5.35, 6.55, 6.75, 6.75, 3.62],
		[  7.00, 5.35, 6.55, 6.75, 6.75, 3.62],
		[ 15.00, 5.20, 6.48, 6.72, 6.75, 3.62],
		[ 22.00, 4.70, 6.20, 6.62, 6.70, 3.62],
		[ 27.00, 3.85, 5.55, 6.28, 6.52, 3.62],
		[ 31.00, 2.95, 4.75, 5.65, 6.18, 3.62], # Broad offshore transom stern for stern roller
	]

	var y_keel := -3.40
	var y_bilge := -1.85
	var y_red_top := 0.15
	var y_boot_top := 0.48

	for i in range(stations.size() - 1):
		var s0: Array = stations[i]
		var s1: Array = stations[i + 1]
		var z0: float = s0[0]; var bk0: float = s0[1]; var bb0: float = s0[2]; var bw0: float = s0[3]; var bd0: float = s0[4]; var dy0: float = s0[5]
		var z1: float = s1[0]; var bk1: float = s1[1]; var bb1: float = s1[2]; var bw1: float = s1[3]; var bd1: float = s1[4]; var dy1: float = s1[5]

		var y_org0 := dy0 - 0.82
		var y_org1 := dy1 - 0.82
		var b_boot0 := lerpf(bw0, bd0, clampf((y_boot_top - y_red_top) / maxf(dy0 - y_red_top, 0.2), 0.0, 1.0))
		var b_boot1 := lerpf(bw1, bd1, clampf((y_boot_top - y_red_top) / maxf(dy1 - y_red_top, 0.2), 0.0, 1.0))
		var b_org0 := lerpf(bw0, bd0, clampf((y_org0 - y_red_top) / maxf(dy0 - y_red_top, 0.2), 0.0, 1.0))
		var b_org1 := lerpf(bw1, bd1, clampf((y_org1 - y_red_top) / maxf(dy1 - y_red_top, 0.2), 0.0, 1.0))

		# Flat keel bottom
		_st_quad(st_macro, Vector3(-bk0, y_keel, z0), Vector3(-bk1, y_keel, z1), Vector3(bk1, y_keel, z1), Vector3(bk0, y_keel, z0), c_keel_red)

		# Starboard (+X) curved strakes: red keel -> bilge -> red wl -> white boot -> deep navy -> orange shear band
		_st_quad(st_macro, Vector3(bk1, y_keel, z1), Vector3(bb1, y_bilge, z1), Vector3(bb0, y_bilge, z0), Vector3(bk0, y_keel, z0), c_keel_red)
		_st_quad(st_macro, Vector3(bb1, y_bilge, z1), Vector3(bw1, y_red_top, z1), Vector3(bw0, y_red_top, z0), Vector3(bb0, y_bilge, z0), c_keel_red)
		_st_quad(st_macro, Vector3(bw1, y_red_top, z1), Vector3(b_boot1, y_boot_top, z1), Vector3(b_boot0, y_boot_top, z0), Vector3(bw0, y_red_top, z0), c_white)
		_st_quad(st_macro, Vector3(b_boot1, y_boot_top, z1), Vector3(b_org1, y_org1, z1), Vector3(b_org0, y_org0, z0), Vector3(b_boot0, y_boot_top, z0), c_hull_navy)
		_st_quad(st_macro, Vector3(b_org1, y_org1, z1), Vector3(bd1, dy1, z1), Vector3(bd0, dy0, z0), Vector3(b_org0, y_org0, z0), c_hull_org)

		# Port (-X) curved strakes
		_st_quad(st_macro, Vector3(-bk0, y_keel, z0), Vector3(-bb0, y_bilge, z0), Vector3(-bb1, y_bilge, z1), Vector3(-bk1, y_keel, z1), c_keel_red)
		_st_quad(st_macro, Vector3(-bb0, y_bilge, z0), Vector3(-bw0, y_red_top, z0), Vector3(-bw1, y_red_top, z1), Vector3(-bb1, y_bilge, z1), c_keel_red)
		_st_quad(st_macro, Vector3(-bw0, y_red_top, z0), Vector3(-b_boot0, y_boot_top, z0), Vector3(-b_boot1, y_boot_top, z1), Vector3(-bw1, y_red_top, z1), c_white)
		_st_quad(st_macro, Vector3(-b_boot0, y_boot_top, z0), Vector3(-b_org0, y_org0, z0), Vector3(-b_org1, y_org1, z1), Vector3(-b_boot1, y_boot_top, z1), c_hull_navy)
		_st_quad(st_macro, Vector3(-b_org0, y_org0, z0), Vector3(-bd0, dy0, z0), Vector3(-bd1, dy1, z1), Vector3(-b_org1, y_org1, z1), c_hull_org)

		# Main deck plating
		var dcol := c_steel_dk if z0 >= -8.0 else c_hull_navy
		_st_quad(st_macro, Vector3(-bd0, dy0, z0), Vector3(bd0, dy0, z0), Vector3(bd1, dy1, z1), Vector3(-bd1, dy1, z1), dcol)

		# High protective Timber-Lined Cargo Deck Bulwarks along aft cargo deck (Z[-8.0..+31.0]) & flared bow bulwark
		var bh := 1.75 if z0 >= -8.0 else 0.95
		var in_col := c_timber_in if z0 >= -8.0 else c_shade
		_st_quad(st_macro, Vector3(bd1, dy1, z1), Vector3(bd1, dy1 + bh, z1), Vector3(bd0, dy0 + bh, z0), Vector3(bd0, dy0, z0), c_hull_org)
		_st_quad(st_macro, Vector3(bd0 - 0.36, dy0, z0), Vector3(bd0 - 0.36, dy0 + bh, z0), Vector3(bd1 - 0.36, dy1 + bh, z1), Vector3(bd1 - 0.36, dy1, z1), in_col)
		_st_quad(st_macro, Vector3(bd0 - 0.38, dy0 + bh, z0), Vector3(bd0 + 0.02, dy0 + bh, z0), Vector3(bd1 + 0.02, dy1 + bh, z1), Vector3(bd1 - 0.38, dy1 + bh, z1), c_white)
		_st_quad(st_macro, Vector3(-bd0, dy0, z0), Vector3(-bd0, dy0 + bh, z0), Vector3(-bd1, dy1 + bh, z1), Vector3(-bd1, dy1, z1), c_hull_org)
		_st_quad(st_macro, Vector3(-bd1 + 0.36, dy1, z1), Vector3(-bd1 + 0.36, dy1 + bh, z1), Vector3(-bd0 + 0.36, dy0 + bh, z0), Vector3(-bd0 + 0.36, dy0, z0), in_col)
		_st_quad(st_macro, Vector3(-bd0 - 0.02, dy0 + bh, z0), Vector3(-bd0 + 0.38, dy0 + bh, z0), Vector3(-bd1 + 0.38, dy1 + bh, z1), Vector3(-bd1 - 0.02, dy1 + bh, z1), c_white)

	# Close wave-piercing bow stem (-Z) + underwater bulbous forefoot
	var sf: Array = stations[0]
	var fz: float = sf[0]; var fbk: float = sf[1]; var fbb: float = sf[2]; var fbw: float = sf[3]; var fbd: float = sf[4]; var fdy: float = sf[5]
	_st_quad(st_macro, Vector3(-fbk, y_keel, fz), Vector3(fbk, y_keel, fz), Vector3(fbb, y_bilge, fz), Vector3(-fbb, y_bilge, fz), c_keel_red)
	_st_quad(st_macro, Vector3(-fbb, y_bilge, fz), Vector3(fbb, y_bilge, fz), Vector3(fbw, y_red_top, fz), Vector3(-fbw, y_red_top, fz), c_keel_red)
	_st_quad(st_macro, Vector3(-fbw, y_red_top, fz), Vector3(fbw, y_red_top, fz), Vector3(fbd, fdy + 0.95, fz), Vector3(-fbd, fdy + 0.95, fz), c_hull_org)
	_st_sphere(st_macro, Vector3(0.0, -1.75, -31.15), Vector3(1.10, 1.30, 1.85), c_keel_red, 12, 8)

	# Close broad offshore transom stern (+Z) + Large Steel Stern Roller!
	var sl: Array = stations[stations.size() - 1]
	var lz: float = sl[0]; var lbk: float = sl[1]; var lbb: float = sl[2]; var lbw: float = sl[3]; var lbd: float = sl[4]; var ldy: float = sl[5]
	var lb_boot := lerpf(lbw, lbd, clampf((y_boot_top - y_red_top) / maxf(ldy - y_red_top, 0.2), 0.0, 1.0))
	var lb_org := lerpf(lbw, lbd, clampf((ldy - 0.82 - y_red_top) / maxf(ldy - y_red_top, 0.2), 0.0, 1.0))
	_st_quad(st_macro, Vector3(-lbk, y_keel, lz), Vector3(-lbb, y_bilge, lz), Vector3(lbb, y_bilge, lz), Vector3(lbk, y_keel, lz), c_keel_red)
	_st_quad(st_macro, Vector3(-lbb, y_bilge, lz), Vector3(-lbw, y_red_top, lz), Vector3(lbw, y_red_top, lz), Vector3(lbb, y_bilge, lz), c_keel_red)
	_st_quad(st_macro, Vector3(-lbw, y_red_top, lz), Vector3(-lb_boot, y_boot_top, lz), Vector3(lb_boot, y_boot_top, lz), Vector3(lbw, y_red_top, lz), c_white)
	_st_quad(st_macro, Vector3(-lb_boot, y_boot_top, lz), Vector3(-lb_org, ldy - 0.82, lz), Vector3(lb_org, ldy - 0.82, lz), Vector3(lb_boot, y_boot_top, lz), c_hull_navy)
	_st_quad(st_macro, Vector3(-lb_org, ldy - 0.82, lz), Vector3(-lbd, ldy, lz), Vector3(lbd, ldy, lz), Vector3(lb_org, ldy - 0.82, lz), c_hull_org)
	# Transom corner bulwarks leaving center notch for large steel stern roller
	_st_box(st_macro, Vector3(-4.55, 4.45, 30.72), Vector3(3.10, 1.65, 0.56), c_hull_org)
	_st_box(st_macro, Vector3( 4.55, 4.45, 30.72), Vector3(3.10, 1.65, 0.56), c_hull_org)
	# Heavy Steel Stern Roller cylinder + side bearing cheek plates
	_st_cyl(st_macro, Vector3(0.0, 3.65, 30.75), 0.92, 0.92, 5.20, c_steel_lt, 14, Vector3(0.0, 0.0, PI * 0.5))
	_st_box(st_macro, Vector3(-2.78, 3.85, 30.65), Vector3(0.36, 1.55, 1.45), c_steel_dk)
	_st_box(st_macro, Vector3( 2.78, 3.85, 30.65), Vector3(0.36, 1.55, 1.45), c_steel_dk)

	# --------------------------------------------------------------------------
	# 2. DETAILED FORWARD SUPERSTRUCTURE + 360-DEG GLASS BRIDGE + 2 BRIDGE WINGS + TWIN FUNNELS
	# --------------------------------------------------------------------------
	# Tier 1: Main Forecastle Deckhouse (Z[-21.8..-6.2], Y=3.6..7.6, nests cleanly inside curved bow sheer!)
	_st_box(st_macro, Vector3(0.0, 5.70, -14.0), Vector3(11.8, 4.00, 15.6), c_white)
	# Tier 2: Officer Accommodation Deck (Z[-20.6..-7.0], Y=7.6..10.2)
	_st_box(st_macro, Vector3(0.0, 8.95, -13.8), Vector3(11.0, 2.55, 13.6), c_white)
	# Tier 3: Boat / Rescue Deck (Z[-19.6..-8.0], Y=10.2..12.8) with orange PetroVietnam band
	_st_box(st_macro, Vector3(0.0, 11.50, -13.8), Vector3(10.2, 2.55, 11.6), c_hull_org)
	# Tier 4: 360-Degree Offshore DP2 Navigation Bridge (Z[-18.0..-9.4], Y=12.8..15.9)
	_st_box(st_macro, Vector3(0.0, 14.35, -13.7), Vector3(11.6, 3.10, 8.6), c_white)
	_st_box(st_macro, Vector3(0.0, 15.98, -13.7), Vector3(12.2, 0.22, 9.2), c_shade)
	# Two Cantilevered Bridge Wings extending Port & Starboard to X = +/-7.4m!
	for sx: float in [-1.0, 1.0]:
		_st_box(st_macro, Vector3(sx * 6.65, 13.05, -14.6), Vector3(1.65, 0.36, 3.20), c_white)
		_st_box(st_macro, Vector3(sx * 7.42, 13.65, -14.6), Vector3(0.16, 1.05, 3.20), c_white)
		_st_box(st_macro, Vector3(sx * 6.65, 13.65, -16.12), Vector3(1.65, 1.05, 0.16), c_white)
		_st_beam(st_macro, Vector3(sx * 5.25, 11.50, -14.6), Vector3(sx * 7.20, 12.90, -14.6), 0.18, 0.18, c_shade)
		_st_box(st_macro, Vector3(sx * 6.95, 13.80, -14.6), Vector3(0.55, 0.78, 0.55), c_steel_dk)
	# Twin Funnels Aft of Superstructure (X = +/-4.45, Z = -6.8) with PetroVietnam blue/yellow/orange livery
	for fx: float in [-4.45, 4.45]:
		_st_box(st_macro, Vector3(fx,  9.50, -6.8), Vector3(1.85, 4.40, 2.75), c_hull_navy)
		_st_box(st_macro, Vector3(fx, 13.30, -6.8), Vector3(1.75, 3.30, 2.55), c_pv_yel)
		_st_box(st_macro, Vector3(fx, 15.35, -6.8), Vector3(1.80, 0.85, 2.60), c_steel_dk)
		_st_cyl(st_macro, Vector3(fx, 16.15, -6.8), 0.36, 0.38, 0.90, c_steel_dk, 8)

	# --------------------------------------------------------------------------
	# 3. TIER 1 CARGO DECK, 4 SILOS, ISO TANKS, 2 PIPE RACKS, CONTAINERS, FRC, STAIRS & D-FENDERS
	# --------------------------------------------------------------------------
	# 360-Deg Framed Dark-Blue Glass Bridge Windows (Forward, Port, Starboard & Aft overlooking cargo deck!)
	_add_framed_window_row(st_detail, Vector3(0.0, 14.55, -18.04), 10.4, 1.32, 7, Vector3(0, 0, -1), c_win_frame, c_glass)
	_add_framed_window_row(st_detail, Vector3(0.0, 14.55,  -9.36), 10.2, 1.32, 7, Vector3(0, 0,  1), c_win_frame, c_glass)
	_add_framed_window_row(st_detail, Vector3(-5.84, 14.55, -13.7), 7.4, 1.32, 5, Vector3(-1, 0, 0), c_win_frame, c_glass)
	_add_framed_window_row(st_detail, Vector3( 5.84, 14.55, -13.7), 7.4, 1.32, 5, Vector3( 1, 0, 0), c_win_frame, c_glass)
	# Lower superstructure cabin window rows flush on each tier
	for wy: float in [6.40, 9.05, 11.60]:
		var fw := 8.8 if wy < 10.0 else 8.0
		var fz_w := -21.84 if wy < 7.5 else (-20.64 if wy < 10.0 else -19.64)
		_add_framed_window_row(st_detail, Vector3(0.0, wy, fz_w), fw, 0.72, 6, Vector3(0, 0, -1), c_win_frame, c_glass)
		var sx_w := 5.94 if wy < 7.5 else (5.54 if wy < 10.0 else 5.14)
		_add_framed_window_row(st_detail, Vector3(-sx_w, wy, -13.8), 8.6, 0.70, 5, Vector3(-1, 0, 0), c_win_frame, c_glass)
		_add_framed_window_row(st_detail, Vector3( sx_w, wy, -13.8), 8.6, 0.70, 5, Vector3( 1, 0, 0), c_win_frame, c_glass)

	# Exterior Steel Stairs & White Safety Railings on Superstructure
	for sx: float in [-1.0, 1.0]:
		_add_exterior_stair(st_detail, Vector3(sx * 5.95, 5.40, -8.0), Vector3(sx * 5.85, 7.70, -11.4), c_shade, c_white)
		_add_exterior_stair(st_detail, Vector3(sx * 5.60, 7.70, -11.8), Vector3(sx * 5.35, 10.25, -15.2), c_shade, c_white)
		_add_exterior_stair(st_detail, Vector3(sx * 5.30, 10.25, -15.6), Vector3(sx * 5.90, 12.80, -12.6), c_shade, c_white)
	_add_railing_run(st_detail, [Vector3(-5.8, 16.08, -18.2), Vector3(5.8, 16.08, -18.2), Vector3(5.8, 16.08, -9.4), Vector3(-5.8, 16.08, -9.4), Vector3(-5.8, 16.08, -18.2)], 1.00, c_white, 3.0)
	# Tier 3 & Tier 2 forward superstructure balconies tucked strictly inside tier roof slabs (0 overhang!)
	_add_railing_run(st_detail, [Vector3(-5.02, 12.78, -18.05), Vector3(-5.02, 12.78, -19.50), Vector3(5.02, 12.78, -19.50), Vector3(5.02, 12.78, -18.05)], 0.96, c_white, 2.8)
	_add_railing_run(st_detail, [Vector3(-5.42, 10.23, -19.62), Vector3(-5.42, 10.23, -20.52), Vector3(5.42, 10.23, -20.52), Vector3(5.42, 10.23, -19.62)], 0.96, c_white, 2.8)

	# Radar Mast, SATCOM Dome & Rescue Searchlight Housings (0 dynamic lights!)
	_st_cyl(st_detail, Vector3(0.0, 18.4, -13.8), 0.32, 0.18, 4.9, c_white, 8)
	_st_beam(st_detail, Vector3(-1.1, 16.0, -13.2), Vector3(0.0, 19.4, -13.8), 0.10, 0.10, c_white)
	_st_beam(st_detail, Vector3( 1.1, 16.0, -13.2), Vector3(0.0, 19.4, -13.8), 0.10, 0.10, c_white)
	_st_box(st_detail, Vector3(0.0, 19.2, -13.8), Vector3(4.4, 0.14, 0.16), c_white)
	_st_cyl(st_detail, Vector3(2.8, 16.6, -13.5), 0.24, 0.28, 1.1, c_shade, 8)
	_st_sphere(st_detail, Vector3(2.8, 17.6, -13.5), Vector3(0.68, 0.70, 0.68), c_white, 10, 7)
	# Bridge-roof & wing rescue searchlight cylindrical drums
	for slx: float in [-4.6, 4.6]:
		_st_cyl(st_detail, Vector3(slx, 16.45, -17.9), 0.24, 0.24, 0.56, c_white, 8, Vector3(PI * 0.5, 0.0, 0.0))
		_st_cyl(st_detail, Vector3(slx, 16.45,  -9.7), 0.24, 0.24, 0.56, c_white, 8, Vector3(PI * 0.5, 0.0, 0.0))

	# Fast Rescue Craft (FRC) hung on Curved Steel Gravity Davit (Port Superstructure X = -5.75, Z = -9.6)
	for dz: float in [-1.65, 1.65]:
		_st_box(st_detail, Vector3(-5.10, 10.65, -9.6 + dz), Vector3(0.20, 2.00, 0.22), c_white)
		_st_beam(st_detail, Vector3(-5.10, 11.55, -9.6 + dz), Vector3(-6.05, 11.95, -9.6 + dz), 0.16, 0.18, c_white)
		_st_cyl(st_detail, Vector3(-5.88, 11.35, -9.6 + dz), 0.035, 0.035, 1.00, c_steel_dk, 5)
	_st_box(st_detail, Vector3(-5.85, 10.65, -9.6), Vector3(1.60, 0.72, 4.65), c_cont_org)
	_st_box(st_detail, Vector3(-5.85, 10.90, -9.6), Vector3(1.82, 0.30, 4.82), c_rubber)
	_st_box(st_detail, Vector3(-5.85, 11.20, -10.2), Vector3(0.85, 0.55, 1.05), c_white)

	# Heavy Tropical Anti-Slip Wooden Aft Working Deck + Inner Tubular Steel Crash Rails!
	_st_box(st_detail, Vector3(0.0, 3.70, 11.6), Vector3(11.8, 0.08, 36.2), c_wood_deck)
	for side_cr: float in [-5.85, 5.85]:
		_st_cyl(st_detail, Vector3(side_cr, 4.85, 11.8), 0.16, 0.16, 35.0, c_steel_lt, 8, Vector3(PI * 0.5, 0.0, 0.0))
		_st_cyl(st_detail, Vector3(side_cr, 4.25, 11.8), 0.14, 0.14, 35.0, c_steel_lt, 8, Vector3(PI * 0.5, 0.0, 0.0))
		for cz in range(-4, 30, 5):
			_st_box(st_detail, Vector3(side_cr, 4.50, float(cz)), Vector3(0.18, 1.55, 0.18), c_steel_dk)

	# 4 White Pressurized Cement / Drilling-Mud Silos tucked forward at Z = -4.5 (X = -4.05, -1.35, +1.35, +4.05)
	for mx: float in [-4.05, -1.35, 1.35, 4.05]:
		_st_cyl(st_detail, Vector3(mx, 5.60, -4.5), 1.06, 1.06, 3.10, c_white, 12)
		_st_cyl(st_detail, Vector3(mx, 3.92, -4.5), 0.38, 1.04, 0.45, c_shade, 10)
		_st_cyl(st_detail, Vector3(mx, 5.65, -4.5), 1.09, 1.09, 0.34, c_pv_yel, 12)
		_st_sphere(st_detail, Vector3(mx, 7.15, -4.5), Vector3(1.06, 0.48, 1.06), c_white, 10, 6)
		_st_cyl(st_detail, Vector3(mx, 7.72, -4.5), 0.10, 0.10, 0.55, c_steel_lt, 6)

	# Steel-Framed ISO Chemical Tanks (2 units at Starboard Z=+7.2 and Port Z=+19.8)
	var iso_positions: Array[Vector3] = [Vector3(2.85, 4.98, 7.2), Vector3(-3.05, 4.98, 20.2)]
	for ip: Vector3 in iso_positions:
		# Outer 20ft yellow steel ISO open crash frame
		for sx_i: float in [-1.18, 1.18]:
			for sy_i: float in [-1.16, 1.16]:
				_st_box(st_detail, ip + Vector3(sx_i, sy_i, 0.0), Vector3(0.14, 0.14, 5.85), c_cont_yel)
			for sz_i: float in [-2.85, 2.85]:
				_st_box(st_detail, ip + Vector3(sx_i, 0.0, sz_i), Vector3(0.14, 2.42, 0.14), c_cont_yel)
		for sz_i: float in [-2.85, 2.85]:
			_st_box(st_detail, ip + Vector3(0.0,  1.16, sz_i), Vector3(2.46, 0.14, 0.14), c_cont_yel)
			_st_box(st_detail, ip + Vector3(0.0, -1.16, sz_i), Vector3(2.46, 0.14, 0.14), c_cont_yel)
		# Bright stainless cylindrical chemical tank + orange hazard rings + top manway
		_st_cyl(st_detail, ip, 1.02, 1.02, 5.45, c_steel_lt, 12, Vector3(PI * 0.5, 0.0, 0.0))
		_st_cyl(st_detail, ip + Vector3(0.0, 0.0, -1.4), 1.05, 1.05, 0.28, c_cont_org, 12, Vector3(PI * 0.5, 0.0, 0.0))
		_st_cyl(st_detail, ip + Vector3(0.0, 0.0,  1.4), 1.05, 1.05, 0.28, c_cont_org, 12, Vector3(PI * 0.5, 0.0, 0.0))
		_st_cyl(st_detail, ip + Vector3(0.0, 1.12, 0.0), 0.34, 0.34, 0.26, c_steel_dk, 8)

	# Wire-Lashed 20ft Offshore Supply Containers (Port Z=+6.6, Z=+13.4 + stacked skip; Stbd Z=+14.2, Z=+20.6)
	var cont_specs: Array[Array] = [
		[Vector3(-3.10, 4.98,  6.6), c_cont_org],
		[Vector3(-3.10, 4.98, 13.4), c_cont_teal],
		[Vector3(-3.10, 7.46,  6.6), c_cont_yel],
		[Vector3( 2.90, 4.98, 14.2), c_cont_org],
		[Vector3( 2.90, 4.98, 20.6), c_cont_teal],
	]
	for cs: Array in cont_specs:
		var cp := cs[0] as Vector3
		var cc := cs[1] as Color
		_st_box(st_detail, cp, Vector3(2.58, 2.44, 5.95), cc)
		_st_box(st_detail, cp + Vector3(0.0, 1.24, 0.0), Vector3(2.64, 0.08, 6.02), c_steel_dk)
		# Diagonal steel lashing turnbuckle wires anchoring containers to cargo deck padeyes
		if cp.y < 6.0:
			_st_beam(st_detail, cp + Vector3(-1.26, 1.18, -2.85), Vector3(cp.x - 1.75, 3.74, cp.z - 2.95), 0.045, 0.045, c_steel_lt)
			_st_beam(st_detail, cp + Vector3( 1.26, 1.18,  2.85), Vector3(cp.x + 1.75, 3.74, cp.z + 2.95), 0.045, 0.045, c_steel_lt)
			_st_beam(st_detail, cp + Vector3(-1.26, 1.18,  2.85), Vector3(cp.x - 1.75, 3.74, cp.z + 2.95), 0.045, 0.045, c_steel_lt)
			_st_beam(st_detail, cp + Vector3( 1.26, 1.18, -2.85), Vector3(cp.x + 1.75, 3.74, cp.z - 2.95), 0.045, 0.045, c_steel_lt)

	# 2 Drill-Pipe Racks with Colored Thread-Protector End Caps (Forward Z = -0.7 & Aft Z = +26.2)
	var cap_palette: Array[Color] = [c_cap_red, c_pv_yel, c_cap_blu, c_cap_red, c_pv_yel]
	for rack_z: float in [-0.7, 26.2]:
		_st_box(st_detail, Vector3(0.0, 3.90, rack_z), Vector3(9.4, 0.32, 3.3), c_steel_dk)
		for sx_p: float in [-4.5, 4.5]:
			_st_box(st_detail, Vector3(sx_p, 4.45, rack_z - 1.55), Vector3(0.18, 1.15, 0.18), c_pv_yel)
			_st_box(st_detail, Vector3(sx_p, 4.45, rack_z + 1.55), Vector3(0.18, 1.15, 0.18), c_pv_yel)
		for row in range(2):
			for pi in range(5):
				var pz := rack_z - 1.16 + float(pi) * 0.58
				var py := 4.26 + float(row) * 0.34
				_st_cyl(st_detail, Vector3(0.0, py, pz), 0.15, 0.15, 8.6, c_steel_lt, 8, Vector3(0.0, 0.0, PI * 0.5))
				var cap_col: Color = cap_palette[(pi + row) % cap_palette.size()]
				_st_cyl(st_detail, Vector3(-4.38, py, pz), 0.17, 0.17, 0.24, cap_col, 8, Vector3(0.0, 0.0, PI * 0.5))
				_st_cyl(st_detail, Vector3( 4.38, py, pz), 0.17, 0.17, 0.24, cap_col, 8, Vector3(0.0, 0.0, PI * 0.5))

	# Starboard Offshore Lattice Crane Pedestal Base at (5.35, 3.7, 2.2)
	_st_cyl(st_detail, Vector3(5.35, 5.05, 2.2), 0.80, 0.64, 2.7, c_cont_yel, 10)

	# Heavy Black Rubber Marine D-Fenders hugging parallel midbody hull flanks (clears "PETROVIETNAM" band Y[1.38..2.36] & curved bow/stern!)
	for side_f: float in [-6.82, 6.82]:
		_st_box(st_detail, Vector3(side_f, 2.75, 4.5), Vector3(0.28, 0.32, 35.0), c_rubber)
		_st_box(st_detail, Vector3(side_f, 1.00, 4.5), Vector3(0.26, 0.30, 34.0), c_rubber)
		for fz_b: float in [-12.0, -4.0, 21.5]:
			_st_box(st_detail, Vector3(side_f, 1.88, fz_b), Vector3(0.32, 1.48, 0.42), c_rubber)

	# Emissive Navigation Lights, Rescue Searchlight Lenses & Aft Deck Lamps (0 dynamic lights!)
	_st_sphere(st_nav, Vector3(-7.48, 14.30, -14.6), Vector3(0.22, 0.22, 0.22), c_nav_red, 8, 5)
	_st_sphere(st_nav, Vector3( 7.48, 14.30, -14.6), Vector3(0.22, 0.22, 0.22), c_nav_grn, 8, 5)
	_st_sphere(st_nav, Vector3(0.0, 20.95, -13.8), Vector3(0.26, 0.26, 0.26), c_nav_wht, 8, 5)
	_st_sphere(st_nav, Vector3(0.0,  5.35,  30.7), Vector3(0.22, 0.22, 0.22), c_nav_wht, 8, 5)
	# Emissive bright faces on bridge rescue searchlights & aft working floodlights
	for slx: float in [-4.6, 4.6]:
		_st_sphere(st_nav, Vector3(slx, 16.45, -18.22), Vector3(0.22, 0.22, 0.12), c_nav_wht, 8, 5)
		_st_sphere(st_nav, Vector3(slx, 16.45,  -9.38), Vector3(0.22, 0.22, 0.12), c_nav_wht, 8, 5)
	for lx: float in [-3.4, 3.4]:
		_st_box(st_nav, Vector3(lx, 12.75, -9.30), Vector3(0.95, 0.22, 0.10), c_nav_wht)

	# --- COMMIT STATIC MESHES (STRICT cast_shadow = OFF & VISIBILITY_RANGE_FADE_DISABLED!) ---
	var macro_mi := MeshInstance3D.new()
	macro_mi.name = "PSV_MacroHullMesh"
	macro_mi.set_meta("no_batch", true)
	macro_mi.mesh = _commit_vc_mesh(st_macro, 0.74, 0.14, 0.22)
	macro_mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	macro_mi.visibility_range_end = MACRO_VIS_END
	macro_mi.visibility_range_fade_mode = GeometryInstance3D.VISIBILITY_RANGE_FADE_DISABLED
	_hull_pivot.add_child(macro_mi)
	_mesh_refs.append(macro_mi)

	var detail_mi := MeshInstance3D.new()
	detail_mi.name = "PSV_Tier1_CargoAndDetails"
	detail_mi.set_meta("no_batch", true)
	detail_mi.mesh = _commit_vc_mesh(st_detail, 0.76, 0.16, 0.22)
	detail_mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	detail_mi.visibility_range_end = TIER1_VIS_END
	detail_mi.visibility_range_fade_mode = GeometryInstance3D.VISIBILITY_RANGE_FADE_DISABLED
	_hull_pivot.add_child(detail_mi)
	_mesh_refs.append(detail_mi)

	# 1-DC Procedural Livery Atlas ("PSV TRƯỜNG SA-09", "PETROVIETNAM", Vietnam Flags on twin funnels!)
	_build_livery_atlas_mesh()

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
	_mesh_refs.append(nav_mi)

	# Animated Starboard Offshore Steel Lattice Crane Pivot (1 DC, culled > 1800m!)
	_crane_pivot = Node3D.new()
	_crane_pivot.name = "PSVDeckCranePivot"
	_crane_pivot.position = Vector3(5.35, 6.40, 2.2)
	_hull_pivot.add_child(_crane_pivot)
	var st_cr := SurfaceTool.new()
	st_cr.begin(Mesh.PRIMITIVE_TRIANGLES)
	_st_box(st_cr, Vector3(0.0, 0.78, 0.0), Vector3(1.65, 1.45, 2.15), c_cont_yel)
	_st_box(st_cr, Vector3(-0.78, 0.88, 0.35), Vector3(0.75, 1.15, 1.15), c_cont_org)
	_st_box(st_cr, Vector3(-0.78, 0.96, 0.94), Vector3(0.60, 0.62, 0.08), c_glass)
	# A-frame gantry behind lattice boom
	var g_top := Vector3(0.0, 3.85, -0.65)
	_st_beam(st_cr, Vector3(-0.55, 1.45, -0.75), g_top, 0.11, 0.11, c_cont_yel)
	_st_beam(st_cr, Vector3( 0.55, 1.45, -0.75), g_top, 0.11, 0.11, c_cont_yel)
	# 4-chord open steel lattice boom extending aft (+Z) and upward
	var jb := Vector3(0.0, 1.05, 0.85)
	var jt := Vector3(0.0, 6.65, 11.40)
	var boff: Array[Vector3] = [Vector3(-0.36, -0.32, 0.0), Vector3(0.36, -0.32, 0.0), Vector3(0.36, 0.32, 0.0), Vector3(-0.36, 0.32, 0.0)]
	var toff: Array[Vector3] = [Vector3(-0.18, -0.16, 0.0), Vector3(0.18, -0.16, 0.0), Vector3(0.18, 0.16, 0.0), Vector3(-0.18, 0.16, 0.0)]
	for ci in range(4):
		_st_beam(st_cr, jb + boff[ci], jt + toff[ci], 0.08, 0.08, c_cont_yel)
	for bi in range(6):
		var u0 := float(bi) / 6.0
		var u1 := float(bi + 1) / 6.0
		var l0 := (jb + boff[0]).lerp(jt + toff[0], u0)
		var l1 := (jb + boff[3]).lerp(jt + toff[3], u1)
		var r0 := (jb + boff[1]).lerp(jt + toff[1], u0)
		var r1 := (jb + boff[2]).lerp(jt + toff[2], u1)
		_st_beam(st_cr, l0, l1, 0.055, 0.055, c_cont_org)
		_st_beam(st_cr, r0, r1, 0.055, 0.055, c_cont_org)
		_st_beam(st_cr, l0, r0, 0.055, 0.055, c_cont_org)
	_st_strut(st_cr, g_top, jt, 0.04, c_steel_lt, 5)
	_st_strut(st_cr, jt, Vector3(0.0, 1.80, 11.40), 0.04, c_steel_lt, 5)
	_st_box(st_cr, Vector3(0.0, 1.55, 11.40), Vector3(0.40, 0.48, 0.40), c_cont_org)
	var cr_mi := MeshInstance3D.new()
	cr_mi.name = "PSVDeckCraneMesh"
	cr_mi.mesh = _commit_vc_mesh(st_cr, 0.72, 0.18, 0.24)
	cr_mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	cr_mi.visibility_range_end = TIER1_VIS_END
	cr_mi.visibility_range_fade_mode = GeometryInstance3D.VISIBILITY_RANGE_FADE_DISABLED
	_crane_pivot.add_child(cr_mi)
	_mesh_refs.append(cr_mi)

	# Rotating X-Band Radar Bar atop Forward Bridge Mast (1 DC, culled > 1000m)
	_radar_pivot = Node3D.new()
	_radar_pivot.name = "PSVRadarPivot"
	_radar_pivot.position = Vector3(0.0, 20.55, -13.8)
	_hull_pivot.add_child(_radar_pivot)
	var st_rad := SurfaceTool.new()
	st_rad.begin(Mesh.PRIMITIVE_TRIANGLES)
	_st_box(st_rad, Vector3.ZERO, Vector3(2.8, 0.22, 0.24), c_white)
	var rad_mi := MeshInstance3D.new()
	rad_mi.name = "PSVRadarBar"
	rad_mi.mesh = _commit_vc_mesh(st_rad, 0.70, 0.14, 0.22)
	rad_mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	rad_mi.visibility_range_end = 1000.0
	rad_mi.visibility_range_fade_mode = GeometryInstance3D.VISIBILITY_RANGE_FADE_DISABLED
	_radar_pivot.add_child(rad_mi)
	_mesh_refs.append(rad_mi)

	# Solid Layer-1 Moving Hull Collider: AnimatableBody3D (sync_to_physics = false, zero Jolt static churn!)
	var ab := AnimatableBody3D.new()
	ab.name = "PSVHullCollider"
	ab.sync_to_physics = false
	ab.collision_layer = 1
	ab.collision_mask = 0
	var col := CollisionShape3D.new()
	var shp := BoxShape3D.new()
	shp.size = Vector3(13.2, 8.0, 60.0)
	col.shape = shp
	col.position = Vector3(0.0, 2.5, 0.0)
	ab.add_child(col)
	_hull_pivot.add_child(ab)

	# Persistent World-Space CurvedWakeTrail (1 DC active underway < 520m, 0 DC berthed/far)
	_wake = CurvedWakeTrail.new()
	_wake.name = "PSVCurvedWake"
	_wake.set_meta("no_batch", true)
	_wake.configure(5.6, 14.5, 3.0, 14.0)
	_wake.set_visibility_range(520.0)
	add_child(_wake)


# ==============================================================================
# 1-DC PROCEDURAL LIVERY ATLAS (TRANSPARENCY_ALPHA_SCISSOR, vis_end = 1800m, 0 Label3D)
# ==============================================================================
func _build_livery_atlas_mesh() -> void:
	# 1024x512 -> 512x256 Lanczos mipmapped RGBA8 texture (~0.5 MB VRAM)
	# - Band A [y:0..164]   : Sharp white "PSV TRƯỜNG SA-09"
	# - Band B [y:176..304] : Sharp white "PETROVIETNAM" + gold/red emblem bars
	# - Tile C [x:24..348, y:316..496]: Vietnam National Flag for twin funnels
	var img := Image.create(1024, 512, false, Image.FORMAT_RGBA8)
	img.fill(Color(0.0, 0.0, 0.0, 0.0))

	var c_white := Color(0.96, 0.97, 0.96, 1.0)
	var c_gold  := Color(0.98, 0.84, 0.12, 1.0)
	var c_red   := Color(0.84, 0.10, 0.12, 1.0)

	_img_draw_text_bold(img, "PSV TRƯỜNG SA-09", 88.0, 52.0, 46.0, 90.0, 12.5, 13.5, c_white)
	_img_draw_text_bold(img, "PETROVIETNAM", 132.0, 194.0, 50.0, 88.0, 13.5, 14.0, c_white)
	_img_fill_rect(img, 36.0, 206.0, 102.0, 234.0, c_gold)
	_img_fill_rect(img, 36.0, 242.0, 102.0, 270.0, c_red)
	_img_fill_rect(img, 922.0, 206.0, 988.0, 234.0, c_gold)
	_img_fill_rect(img, 922.0, 242.0, 988.0, 270.0, c_red)

	# Vietnam National Flag (288 x 180 -> 3:2)
	_img_fill_rect(img, 36.0, 316.0, 324.0, 496.0, c_red)
	_img_fill_star5(img, 180.0, 406.0, 54.0, 20.6, c_gold)

	img.resize(512, 256, Image.INTERPOLATE_LANCZOS)
	img.generate_mipmaps()
	_livery_tex = ImageTexture.create_from_image(img)

	_livery_mat = StandardMaterial3D.new()
	_livery_mat.albedo_color = Color.WHITE
	_livery_mat.albedo_texture = _livery_tex
	_livery_mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA_SCISSOR
	_livery_mat.alpha_scissor_threshold = 0.42
	_livery_mat.roughness = 0.72
	_livery_mat.metallic = 0.04
	_livery_mat.metallic_specular = 0.18
	_livery_mat.texture_filter = BaseMaterial3D.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS_ANISOTROPIC

	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)

	var uv_name_0 := Vector2(0.06, 0.02); var uv_name_1 := Vector2(0.94, 0.31)
	var uv_pv_0   := Vector2(0.02, 0.35); var uv_pv_1   := Vector2(0.98, 0.59)
	var uv_flag_0 := Vector2(0.036, 0.618); var uv_flag_1 := Vector2(0.316, 0.968)

	# 1. Port & Starboard "PSV TRƯỜNG SA-09" along aft cargo bulwark orange flank (Z[-4..+14], Y[4.12..5.20])
	var side_x := 6.84
	_st_quad_uv(st,
		Vector3(-side_x, 5.18, -4.0), Vector3(-side_x, 5.18, 13.5),
		Vector3(-side_x, 4.02, 13.5), Vector3(-side_x, 4.02, -4.0),
		Vector2(uv_name_0.x, uv_name_0.y), Vector2(uv_name_1.x, uv_name_0.y),
		Vector2(uv_name_1.x, uv_name_1.y), Vector2(uv_name_0.x, uv_name_1.y))
	_st_quad_uv(st,
		Vector3(side_x, 5.18, 13.5), Vector3(side_x, 5.18, -4.0),
		Vector3(side_x, 4.02, -4.0), Vector3(side_x, 4.02, 13.5),
		Vector2(uv_name_0.x, uv_name_0.y), Vector2(uv_name_1.x, uv_name_0.y),
		Vector2(uv_name_1.x, uv_name_1.y), Vector2(uv_name_0.x, uv_name_1.y))

	# 2. Port & Starboard "PETROVIETNAM" cleanly framed inside navy fender gap Y[1.38..2.36] (zero rub-block overlap!)
	_st_quad_uv(st,
		Vector3(-side_x, 2.36,  1.5), Vector3(-side_x, 2.36, 20.5),
		Vector3(-side_x, 1.38, 20.5), Vector3(-side_x, 1.38,  1.5),
		Vector2(uv_pv_0.x, uv_pv_0.y), Vector2(uv_pv_1.x, uv_pv_0.y),
		Vector2(uv_pv_1.x, uv_pv_1.y), Vector2(uv_pv_0.x, uv_pv_1.y))
	_st_quad_uv(st,
		Vector3(side_x, 2.36, 20.5), Vector3(side_x, 2.36,  1.5),
		Vector3(side_x, 1.38,  1.5), Vector3(side_x, 1.38, 20.5),
		Vector2(uv_pv_0.x, uv_pv_0.y), Vector2(uv_pv_1.x, uv_pv_0.y),
		Vector2(uv_pv_1.x, uv_pv_1.y), Vector2(uv_pv_0.x, uv_pv_1.y))

	# 3. Stern Transom (+Z = 31.08) "PSV TRƯỜNG SA-09" & "PETROVIETNAM" cleanly below stern roller
	_st_quad_uv(st,
		Vector3(-4.6, 2.65, 31.08), Vector3( 4.6, 2.65, 31.08),
		Vector3( 4.6, 1.82, 31.08), Vector3(-4.6, 1.82, 31.08),
		Vector2(uv_name_0.x, uv_name_0.y), Vector2(uv_name_1.x, uv_name_0.y),
		Vector2(uv_name_1.x, uv_name_1.y), Vector2(uv_name_0.x, uv_name_1.y))
	_st_quad_uv(st,
		Vector3(-3.8, 1.62, 31.08), Vector3( 3.8, 1.62, 31.08),
		Vector3( 3.8, 0.96, 31.08), Vector3(-3.8, 0.96, 31.08),
		Vector2(uv_pv_0.x, uv_pv_0.y), Vector2(uv_pv_1.x, uv_pv_0.y),
		Vector2(uv_pv_1.x, uv_pv_1.y), Vector2(uv_pv_0.x, uv_pv_1.y))

	# 4. Vietnam National Flags on BOTH Twin Funnels (Port outer X=-5.38, Starboard outer X=+5.38, Z[-7.9..-5.7], Y[12.5..14.0])
	_st_quad_uv(st,
		Vector3(-5.38, 14.02, -7.90), Vector3(-5.38, 14.02, -5.70),
		Vector3(-5.38, 12.55, -5.70), Vector3(-5.38, 12.55, -7.90),
		Vector2(uv_flag_0.x, uv_flag_0.y), Vector2(uv_flag_1.x, uv_flag_0.y),
		Vector2(uv_flag_1.x, uv_flag_1.y), Vector2(uv_flag_0.x, uv_flag_1.y))
	_st_quad_uv(st,
		Vector3(5.38, 14.02, -5.70), Vector3(5.38, 14.02, -7.90),
		Vector3(5.38, 12.55, -7.90), Vector3(5.38, 12.55, -5.70),
		Vector2(uv_flag_0.x, uv_flag_0.y), Vector2(uv_flag_1.x, uv_flag_0.y),
		Vector2(uv_flag_1.x, uv_flag_1.y), Vector2(uv_flag_0.x, uv_flag_1.y))

	var liv_mesh := st.commit()
	if liv_mesh != null and liv_mesh.get_surface_count() > 0:
		liv_mesh.surface_set_material(0, _livery_mat)

	var liv_mi := MeshInstance3D.new()
	liv_mi.name = "PSV_Tier1_LiveryAtlas"
	liv_mi.set_meta("no_batch", true)
	liv_mi.mesh = liv_mesh
	liv_mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	liv_mi.visibility_range_end = TIER1_VIS_END
	liv_mi.visibility_range_fade_mode = GeometryInstance3D.VISIBILITY_RANGE_FADE_DISABLED
	_hull_pivot.add_child(liv_mi)
	_mesh_refs.append(liv_mi)


# ==============================================================================
# ARCHITECTURAL & SURFACE TOOL HELPERS (PURE CPU)
# ==============================================================================
func _add_framed_window_row(
	st: SurfaceTool,
	center: Vector3,
	total_w: float,
	h: float,
	panes: int,
	normal_dir: Vector3,
	c_frame: Color,
	c_glass: Color
) -> void:
	var along_x := absf(normal_dir.z) > 0.5
	var f_sz := Vector3(total_w + 0.18, h + 0.18, 0.10) if along_x else Vector3(0.10, h + 0.18, total_w + 0.18)
	var g_sz := Vector3(total_w, h, 0.08) if along_x else Vector3(0.08, h, total_w)
	_st_box(st, center, f_sz, c_frame)
	_st_box(st, center + normal_dir * 0.04, g_sz, c_glass)
	var m_count := maxi(1, panes)
	for mi in range(1, m_count):
		var frac := float(mi) / float(m_count) - 0.5
		var off := Vector3(frac * total_w, 0.0, 0.0) if along_x else Vector3(0.0, 0.0, frac * total_w)
		var m_sz := Vector3(0.08, h + 0.04, 0.12) if along_x else Vector3(0.12, h + 0.04, 0.08)
		_st_box(st, center + off + normal_dir * 0.04, m_sz, c_frame)


func _add_exterior_stair(st: SurfaceTool, p_bot: Vector3, p_top: Vector3, c_step: Color, c_rail: Color) -> void:
	var half_w := 0.30
	var side := Vector3.RIGHT if absf(p_top.z - p_bot.z) >= absf(p_top.x - p_bot.x) else Vector3.BACK
	_st_beam(st, p_bot - side * half_w, p_top - side * half_w, 0.06, 0.14, c_step)
	_st_beam(st, p_bot + side * half_w, p_top + side * half_w, 0.06, 0.14, c_step)
	_st_beam(st, p_bot - side * half_w + Vector3(0, 0.88, 0), p_top - side * half_w + Vector3(0, 0.88, 0), 0.045, 0.045, c_rail)
	_st_beam(st, p_bot + side * half_w + Vector3(0, 0.88, 0), p_top + side * half_w + Vector3(0, 0.88, 0), 0.045, 0.045, c_rail)
	for si in range(6):
		var u := (float(si) + 0.5) / 6.0
		var sp := p_bot.lerp(p_top, u)
		var tread_sz := Vector3(half_w * 2.0, 0.05, 0.24) if side == Vector3.RIGHT else Vector3(0.24, 0.05, half_w * 2.0)
		_st_box(st, sp, tread_sz, c_step)


func _add_railing_run(st: SurfaceTool, pts: Array[Vector3], height: float, col: Color, stanchion_step: float = 3.0) -> void:
	for i in range(pts.size() - 1):
		var a: Vector3 = pts[i]
		var b: Vector3 = pts[i + 1]
		var seg_len := a.distance_to(b)
		if seg_len < 0.05:
			continue
		_st_beam(st, a + Vector3(0.0, height, 0.0), b + Vector3(0.0, height, 0.0), 0.055, 0.055, col)
		_st_beam(st, a + Vector3(0.0, height * 0.52, 0.0), b + Vector3(0.0, height * 0.52, 0.0), 0.04, 0.04, col)
		var count := maxi(1, int(ceil(seg_len / stanchion_step)))
		for k in range(count + 1):
			if i > 0 and k == 0:
				continue
			var sp := a.lerp(b, float(k) / float(count))
			_st_box(st, sp + Vector3(0.0, height * 0.5, 0.0), Vector3(0.045, height, 0.045), col)


static func _st_quad(st: SurfaceTool, p0: Vector3, p1: Vector3, p2: Vector3, p3: Vector3, col: Color) -> void:
	var n := (p2 - p0).cross(p1 - p0).normalized()
	if n.length_squared() < 0.0001:
		n = Vector3.UP
	st.set_color(col); st.set_normal(n); st.add_vertex(p0)
	st.set_color(col); st.set_normal(n); st.add_vertex(p1)
	st.set_color(col); st.set_normal(n); st.add_vertex(p2)
	st.set_color(col); st.set_normal(n); st.add_vertex(p0)
	st.set_color(col); st.set_normal(n); st.add_vertex(p2)
	st.set_color(col); st.set_normal(n); st.add_vertex(p3)


static func _st_quad_uv(
	st: SurfaceTool,
	p0: Vector3, p1: Vector3, p2: Vector3, p3: Vector3,
	uv0: Vector2, uv1: Vector2, uv2: Vector2, uv3: Vector2
) -> void:
	var n := (p2 - p0).cross(p1 - p0).normalized()
	if n.length_squared() < 0.0001:
		n = Vector3.UP
	st.set_normal(n); st.set_uv(uv0); st.add_vertex(p0)
	st.set_normal(n); st.set_uv(uv1); st.add_vertex(p1)
	st.set_normal(n); st.set_uv(uv2); st.add_vertex(p2)
	st.set_normal(n); st.set_uv(uv0); st.add_vertex(p0)
	st.set_normal(n); st.set_uv(uv2); st.add_vertex(p2)
	st.set_normal(n); st.set_uv(uv3); st.add_vertex(p3)


static func _st_box(st: SurfaceTool, center: Vector3, size: Vector3, col: Color, rot_euler: Vector3 = Vector3.ZERO) -> void:
	var hx := size.x * 0.5
	var hy := size.y * 0.5
	var hz := size.z * 0.5
	var b := Basis.from_euler(rot_euler)
	var v: Array[Vector3] = [
		center + b * Vector3(-hx, -hy,  hz),
		center + b * Vector3(-hx,  hy,  hz),
		center + b * Vector3( hx,  hy,  hz),
		center + b * Vector3( hx, -hy,  hz),
		center + b * Vector3(-hx, -hy, -hz),
		center + b * Vector3(-hx,  hy, -hz),
		center + b * Vector3( hx,  hy, -hz),
		center + b * Vector3( hx, -hy, -hz),
	]
	_st_quad(st, v[0], v[1], v[2], v[3], col)
	_st_quad(st, v[7], v[6], v[5], v[4], col)
	_st_quad(st, v[3], v[2], v[6], v[7], col)
	_st_quad(st, v[4], v[5], v[1], v[0], col)
	_st_quad(st, v[1], v[5], v[6], v[2], col)
	_st_quad(st, v[4], v[0], v[3], v[7], col)


static func _st_beam(st: SurfaceTool, a: Vector3, b: Vector3, w: float, h: float, col: Color) -> void:
	var seg := b - a
	var seg_len := seg.length()
	if seg_len < 0.005:
		return
	var mid := (a + b) * 0.5
	var yaw_s := atan2(seg.x, seg.z)
	var pit_s := -atan2(seg.y, Vector2(seg.x, seg.z).length())
	_st_box(st, mid, Vector3(w, h, seg_len), col, Vector3(pit_s, yaw_s, 0.0))


static func _st_cyl(
	st: SurfaceTool,
	center: Vector3,
	r_bot: float,
	r_top: float,
	height: float,
	col: Color,
	segs: int = 10,
	rot_euler: Vector3 = Vector3.ZERO
) -> void:
	var b := Basis.from_euler(rot_euler)
	var y0 := -height * 0.5
	var y1 := height * 0.5
	var c_bot := center + b * Vector3(0.0, y0, 0.0)
	var c_top := center + b * Vector3(0.0, y1, 0.0)
	var n_bot := (b * Vector3.DOWN).normalized()
	var n_top := (b * Vector3.UP).normalized()
	for s in range(segs):
		var a0 := (float(s) / float(segs)) * TAU
		var a1 := (float(s + 1) / float(segs)) * TAU
		var p_b0 := center + b * Vector3(cos(a0) * r_bot, y0, sin(a0) * r_bot)
		var p_b1 := center + b * Vector3(cos(a1) * r_bot, y0, sin(a1) * r_bot)
		var p_t0 := center + b * Vector3(cos(a0) * r_top, y1, sin(a0) * r_top)
		var p_t1 := center + b * Vector3(cos(a1) * r_top, y1, sin(a1) * r_top)
		_st_quad(st, p_b1, p_t1, p_t0, p_b0, col)
		if r_top > 0.001:
			st.set_color(col); st.set_normal(n_top); st.add_vertex(c_top)
			st.set_color(col); st.set_normal(n_top); st.add_vertex(p_t0)
			st.set_color(col); st.set_normal(n_top); st.add_vertex(p_t1)
		if r_bot > 0.001:
			st.set_color(col); st.set_normal(n_bot); st.add_vertex(c_bot)
			st.set_color(col); st.set_normal(n_bot); st.add_vertex(p_b1)
			st.set_color(col); st.set_normal(n_bot); st.add_vertex(p_b0)


static func _st_strut(st: SurfaceTool, a: Vector3, b: Vector3, radius: float, col: Color, segs: int = 8) -> void:
	var diff := b - a
	var length := diff.length()
	if length < 0.01:
		return
	var mid := (a + b) * 0.5
	var dir := diff / length
	var ref_vec := Vector3.RIGHT if absf(dir.y) > 0.96 else Vector3.UP
	var x_axis := ref_vec.cross(dir).normalized()
	var z_axis := x_axis.cross(dir).normalized()
	var rot_e := Basis(x_axis, dir, z_axis).get_euler()
	_st_cyl(st, mid, radius, radius, length, col, segs, rot_e)


static func _st_sphere(st: SurfaceTool, center: Vector3, radii: Vector3, col: Color, lon_segs: int = 10, lat_segs: int = 6) -> void:
	for li in range(lat_segs):
		var th0 := lerpf(-PI * 0.5, PI * 0.5, float(li) / float(lat_segs))
		var th1 := lerpf(-PI * 0.5, PI * 0.5, float(li + 1) / float(lat_segs))
		var c0 := cos(th0); var s0 := sin(th0)
		var c1 := cos(th1); var s1 := sin(th1)
		for si in range(lon_segs):
			var ph0 := (float(si) / float(lon_segs)) * TAU
			var ph1 := (float(si + 1) / float(lon_segs)) * TAU
			var p00 := center + Vector3(c0 * cos(ph0) * radii.x, s0 * radii.y, c0 * sin(ph0) * radii.z)
			var p10 := center + Vector3(c0 * cos(ph1) * radii.x, s0 * radii.y, c0 * sin(ph1) * radii.z)
			var p01 := center + Vector3(c1 * cos(ph0) * radii.x, s1 * radii.y, c1 * sin(ph0) * radii.z)
			var p11 := center + Vector3(c1 * cos(ph1) * radii.x, s1 * radii.y, c1 * sin(ph1) * radii.z)
			if li > 0 and li < lat_segs - 1:
				_st_quad(st, p10, p11, p01, p00, col)
			elif li == 0:
				var n := (p01 - p10).cross(p11 - p10).normalized()
				st.set_color(col); st.set_normal(n); st.add_vertex(p10)
				st.set_color(col); st.set_normal(n); st.add_vertex(p11)
				st.set_color(col); st.set_normal(n); st.add_vertex(p01)
			else:
				var n := (p00 - p10).cross(p11 - p10).normalized()
				st.set_color(col); st.set_normal(n); st.add_vertex(p10)
				st.set_color(col); st.set_normal(n); st.add_vertex(p11)
				st.set_color(col); st.set_normal(n); st.add_vertex(p00)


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


# ==============================================================================
# PROCEDURAL IMAGE RASTERIZERS FOR 1-DC LIVERY ATLAS (VIETNAMESE DIACRITICS)
# ==============================================================================
static func _img_fill_rect(img: Image, x0: float, y0: float, x1: float, y1: float, col: Color) -> void:
	var w := img.get_width()
	var h := img.get_height()
	var ix0 := clampi(int(floor(minf(x0, x1))), 0, w - 1)
	var ix1 := clampi(int(ceil(maxf(x0, x1))), 0, w - 1)
	var iy0 := clampi(int(floor(minf(y0, y1))), 0, h - 1)
	var iy1 := clampi(int(ceil(maxf(y0, y1))), 0, h - 1)
	for py in range(iy0, iy1 + 1):
		for px in range(ix0, ix1 + 1):
			img.set_pixel(px, py, col)


static func _img_fill_star5(img: Image, cx: float, cy: float, r_outer: float, r_inner: float, col: Color) -> void:
	var poly := PackedVector2Array()
	poly.resize(10)
	for i in range(10):
		var ang := -PI * 0.5 + float(i) * (PI / 5.0)
		var rad := r_outer if (i % 2 == 0) else r_inner
		poly[i] = Vector2(cx + cos(ang) * rad, cy + sin(ang) * rad)
	var w := img.get_width()
	var h := img.get_height()
	var ix0 := clampi(int(floor(cx - r_outer - 1.0)), 0, w - 1)
	var ix1 := clampi(int(ceil(cx + r_outer + 1.0)), 0, w - 1)
	var iy0 := clampi(int(floor(cy - r_outer - 1.0)), 0, h - 1)
	var iy1 := clampi(int(ceil(cy + r_outer + 1.0)), 0, h - 1)
	for py in range(iy0, iy1 + 1):
		for px in range(ix0, ix1 + 1):
			if Geometry2D.is_point_in_polygon(Vector2(float(px) + 0.5, float(py) + 0.5), poly):
				img.set_pixel(px, py, col)


static func _img_thick_line(img: Image, x0: float, y0: float, x1: float, y1: float, half_t: float, col: Color) -> void:
	var w := img.get_width()
	var h := img.get_height()
	var pad := half_t + 1.0
	var ix0 := clampi(int(floor(minf(x0, x1) - pad)), 0, w - 1)
	var ix1 := clampi(int(ceil(maxf(x0, x1) + pad)), 0, w - 1)
	var iy0 := clampi(int(floor(minf(y0, y1) - pad)), 0, h - 1)
	var iy1 := clampi(int(ceil(maxf(y0, y1) + pad)), 0, h - 1)
	var vx := x1 - x0
	var vy := y1 - y0
	var v_len2 := maxf(vx * vx + vy * vy, 0.0001)
	var ht2 := half_t * half_t
	for py in range(iy0, iy1 + 1):
		for px in range(ix0, ix1 + 1):
			var wx := float(px) - x0
			var wy := float(py) - y0
			var t := clampf((wx * vx + wy * vy) / v_len2, 0.0, 1.0)
			var dx := wx - vx * t
			var dy := wy - vy * t
			if dx * dx + dy * dy <= ht2:
				img.set_pixel(px, py, col)


static func _img_draw_text_bold(
	img: Image,
	text: String,
	start_x: float,
	start_y: float,
	char_w: float,
	char_h: float,
	gap: float,
	stroke_w: float,
	col: Color
) -> void:
	var ht := stroke_w * 0.5
	var cx := start_x
	for i in range(text.length()):
		var ch := text.substr(i, 1)
		if ch == " ":
			cx += char_w * 0.52
			continue
		var base_ch := ch
		var horn := false
		var grave := false
		match ch:
			"Ư":
				base_ch = "U"; horn = true
			"Ờ":
				base_ch = "O"; horn = true; grave = true
			"Ơ":
				base_ch = "O"; horn = true
		var w := char_w * (0.42 if (base_ch == "I" or base_ch == "1" or base_ch == "-") else 1.0)
		_draw_glyph_strokes(img, base_ch, cx, start_y, w, char_h, ht, col)
		if horn:
			_img_thick_line(img, cx + w * 0.94, start_y + char_h * 0.04, cx + w * 1.18, start_y - char_h * 0.14, ht * 0.72, col)
			_img_thick_line(img, cx + w * 1.18, start_y - char_h * 0.14, cx + w * 1.08, start_y + char_h * 0.16, ht * 0.65, col)
		if grave:
			_img_thick_line(img, cx + w * 0.24, start_y - char_h * 0.30, cx + w * 0.58, start_y - char_h * 0.10, ht * 0.74, col)
		cx += w + gap


static func _draw_glyph_strokes(img: Image, ch: String, x: float, y: float, w: float, h: float, ht: float, col: Color) -> void:
	var segs: Array[Array] = []
	match ch:
		"0":
			segs = [[0.18, 0.0, 0.82, 0.0], [0.82, 0.0, 1.0, 0.18], [1.0, 0.18, 1.0, 0.82], [1.0, 0.82, 0.82, 1.0],
				[0.82, 1.0, 0.18, 1.0], [0.18, 1.0, 0.0, 0.82], [0.0, 0.82, 0.0, 0.18], [0.0, 0.18, 0.18, 0.0]]
		"1":
			segs = [[0.20, 0.18, 0.56, 0.0], [0.56, 0.0, 0.56, 1.0], [0.14, 1.0, 0.94, 1.0]]
		"5":
			segs = [[0.96, 0.0, 0.06, 0.0], [0.06, 0.0, 0.06, 0.46], [0.06, 0.46, 0.80, 0.46], [0.80, 0.46, 1.0, 0.60],
				[1.0, 0.60, 1.0, 0.84], [1.0, 0.84, 0.80, 1.0], [0.80, 1.0, 0.04, 1.0]]
		"9":
			segs = [[0.10, 1.0, 0.80, 1.0], [0.80, 1.0, 1.0, 0.78], [1.0, 0.78, 1.0, 0.18], [1.0, 0.18, 0.80, 0.0],
				[0.80, 0.0, 0.18, 0.0], [0.18, 0.0, 0.0, 0.18], [0.0, 0.18, 0.0, 0.40], [0.0, 0.40, 0.20, 0.52], [0.20, 0.52, 1.0, 0.52]]
		"A":
			segs = [[0.0, 1.0, 0.48, 0.0], [0.52, 0.0, 1.0, 1.0], [0.18, 0.68, 0.82, 0.68]]
		"E":
			segs = [[0.0, 0.0, 0.0, 1.0], [0.0, 0.0, 0.96, 0.0], [0.0, 0.48, 0.80, 0.48], [0.0, 1.0, 0.98, 1.0]]
		"G":
			segs = [[0.96, 0.18, 0.78, 0.0], [0.78, 0.0, 0.22, 0.0], [0.22, 0.0, 0.0, 0.20], [0.0, 0.20, 0.0, 0.80],
				[0.0, 0.80, 0.22, 1.0], [0.22, 1.0, 0.84, 1.0], [0.84, 1.0, 1.0, 0.84], [1.0, 0.84, 1.0, 0.52], [1.0, 0.52, 0.52, 0.52]]
		"I":
			segs = [[0.50, 0.0, 0.50, 1.0]]
		"M":
			segs = [[0.0, 1.0, 0.0, 0.0], [0.0, 0.0, 0.50, 0.66], [0.50, 0.66, 1.0, 0.0], [1.0, 0.0, 1.0, 1.0]]
		"N":
			segs = [[0.0, 1.0, 0.0, 0.0], [0.0, 0.0, 1.0, 1.0], [1.0, 1.0, 1.0, 0.0]]
		"O":
			segs = [[0.20, 0.0, 0.80, 0.0], [0.80, 0.0, 1.0, 0.20], [1.0, 0.20, 1.0, 0.80], [1.0, 0.80, 0.80, 1.0],
				[0.80, 1.0, 0.20, 1.0], [0.20, 1.0, 0.0, 0.80], [0.0, 0.80, 0.0, 0.20], [0.0, 0.20, 0.20, 0.0]]
		"P":
			segs = [[0.0, 0.0, 0.0, 1.0], [0.0, 0.0, 0.78, 0.0], [0.78, 0.0, 0.98, 0.16], [0.98, 0.16, 0.98, 0.38],
				[0.98, 0.38, 0.78, 0.52], [0.78, 0.52, 0.0, 0.52]]
		"R":
			segs = [[0.0, 0.0, 0.0, 1.0], [0.0, 0.0, 0.78, 0.0], [0.78, 0.0, 0.98, 0.16], [0.98, 0.16, 0.98, 0.38],
				[0.98, 0.38, 0.78, 0.52], [0.78, 0.52, 0.0, 0.52], [0.56, 0.52, 1.0, 1.0]]
		"S":
			segs = [[0.94, 0.14, 0.78, 0.0], [0.78, 0.0, 0.20, 0.0], [0.20, 0.0, 0.02, 0.16], [0.02, 0.16, 0.02, 0.34],
				[0.02, 0.34, 0.20, 0.46], [0.20, 0.46, 0.80, 0.54], [0.80, 0.54, 0.98, 0.68], [0.98, 0.68, 0.98, 0.84],
				[0.98, 0.84, 0.80, 1.0], [0.80, 1.0, 0.20, 1.0], [0.20, 1.0, 0.02, 0.84]]
		"T":
			segs = [[0.0, 0.0, 1.0, 0.0], [0.50, 0.0, 0.50, 1.0]]
		"U":
			segs = [[0.0, 0.0, 0.0, 0.80], [0.0, 0.80, 0.20, 1.0], [0.20, 1.0, 0.80, 1.0], [0.80, 1.0, 1.0, 0.80], [1.0, 0.80, 1.0, 0.0]]
		"V":
			segs = [[0.0, 0.0, 0.50, 1.0], [0.50, 1.0, 1.0, 0.0]]
		"-":
			segs = [[0.08, 0.50, 0.92, 0.50]]
	for sg: Array in segs:
		_img_thick_line(img, x + float(sg[0]) * w, y + float(sg[1]) * h, x + float(sg[2]) * w, y + float(sg[3]) * h, ht, col)
