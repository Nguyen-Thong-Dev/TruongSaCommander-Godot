extends Node3D
class_name OilAHTSVessel

## V14.0.0 Autonomous Anchor-Handling / Rig Safety Vessel "PVS TRUONG SA-05"
## Dimensions: 68.0m x 15.0m (bow -Z, stern +Z), exterior-only AHTS silhouette:
## - Curved orange-navy high-sheer bow hull, dual-aspect bridge glass (forward + aft windows
##   overlooking towing winch), 2 cantilevered bridge wings, 2 tall funnels mounting twin FiFi-1
##   fire monitors, wide timber aft working deck with heavy double-drum towing winch, large steel
##   stern roller, safety crash rails & 1-DC procedural livery atlas ("PVS TRUONG SA-05" + VN flag).
##
## Smart Autonomous Behavior:
## - Normal Ops (PATROL): steady 6.5 m/s (~23 km/h) patrol along safe ~420m oval orbit around
##   DAI HUNG-TS (220, 0, 2620) & FSO Truong Sa-01 (550, 0, 2710).
## - Emergency (EMERGENCY_APPROACH -> EMERGENCY_FIFI): whenever OilGasManager.is_esd_or_emergency_active()
##   is true, steams briskly to a ~110m stand-off perimeter facing the rig and activates 2 lightweight
##   translucent curved-mesh FiFi-1 water jets (0 particles, 1 DC) aimed at the rig until cleared.
##
## Metal iOS 30/60 FPS Guardrails (<= 6 DC max, 0 DC > 2200m on Truong Sa Lon):
## - cast_shadow = OFF on all meshes, 0 dynamic lights, VISIBILITY_RANGE_FADE_DISABLED,
##   AnimatableBody3D collider (sync_to_physics = false), OceanPhysics footprint cleanup in _exit_tree(),
##   0 heap allocs in _process, 0 ObjectDB leaks.

const VESSEL_NAME: String = "PVS TRƯỜNG SA-05"
const FOOTPRINT_ID: String = "oil_ahts_vessel"

const HULL_LENGTH: float = 68.0
const HULL_HALF_LEN: float = 34.0
const HULL_BEAM: float = 15.0
const HULL_HALF_BEAM: float = 7.5

const STATE_PATROL: String = "PATROL"
const STATE_EMERGENCY_APPROACH: String = "EMERGENCY_APPROACH"
const STATE_EMERGENCY_FIFI: String = "EMERGENCY_FIFI"

const RIG_POS_XZ := Vector2(220.0, 2620.0)
const FSO_POS_XZ := Vector2(550.0, 2710.0)
const ORBIT_CENTER_XZ := Vector2(385.0, 2665.0)
const ORBIT_TILT_RAD: float = 0.2663 # Aligned along Rig-to-FSO axis
const ORBIT_RX: float = 460.0        # Semi-major axis (clears Rig & FSO by >= 289m)
const ORBIT_RZ: float = 355.0        # Semi-minor axis (clears tandem tanker > 70m & > 2220m from island -> 0 DC!)
const STANDOFF_DIST_M: float = 110.0

# Verified zero-conflict stand-off gates (exact 110m from Rig, >= 105m from PSV/hose, >= 360m from FSO/tandem)
const STANDOFF_SW_XZ := Vector2(180.0, 2722.5)
const GATE_SW_XZ     := Vector2(160.0, 2768.0)
const STANDOFF_N_XZ  := Vector2(248.0, 2513.6)
const GATE_N_XZ      := Vector2(262.0, 2465.0)

const PATROL_SPEED_MPS: float = 6.5
const EMERGENCY_SPEED_MPS: float = 12.5
const TURN_RATE_RAD: float = 0.56
const STERN_WAKE_Z: float = 33.0

const MACRO_VIS_END: float = 2200.0
const DETAIL_VIS_END: float = 1400.0
const BUOY_ACTIVE_DIST_SQ: float = 2200.0 * 2200.0
const SLEEP_DIST_SQ: float = 2400.0 * 2400.0
const WAKE_MAX_DIST_SQ: float = 520.0 * 520.0
const FIFI_NOMINAL_RANGE_M: float = 104.0

var _hull_pivot: Node3D = null
var _fifi_jets_pivot: Node3D = null
var _fifi_jets_mi: MeshInstance3D = null
var _fifi_mat: StandardMaterial3D = null
var _wake: CurvedWakeTrail = null
var _livery_mat: StandardMaterial3D = null
var _livery_tex: ImageTexture = null
var _mesh_refs: Array[MeshInstance3D] = []

var _game_state: Node = null
var _ocean_physics: Node = null
var _oil_mgr: Node = null
var _footprint_registered: bool = false

var _state: String = STATE_PATROL
var _orbit_angle: float = 0.85
var _pos_xz: Vector2 = Vector2.ZERO
var _yaw: float = 0.0
var _speed_mps: float = PATROL_SPEED_MPS
var _standoff_target_xz: Vector2 = STANDOFF_SW_XZ
var _approach_gate_xz: Vector2 = GATE_SW_XZ
var _emg_stage: int = 0          # 0 = orbit to clear sector, 1 = transit to 160m gate, 2 = drive to 110m stand-off, 3 = DP capture/align
var _emg_orbit_dir: float = 1.0
var _emg_use_north: bool = false
var _emg_stage_timer: float = 0.0

var _anim_t: float = 0.0
var _far_accum: float = 0.0
var _heave_y: float = 0.0
var _pitch_rad: float = 0.0
var _roll_rad: float = 0.0
var _prev_yaw: float = 0.0
var _yaw_rate_smooth: float = 0.0


func _ready() -> void:
	add_to_group("oil_ahts_vessel")
	set_meta("no_batch", true)

	_game_state = get_node_or_null("/root/GameState")
	_ocean_physics = get_node_or_null("/root/OceanPhysics")
	_oil_mgr = get_node_or_null("/root/OilGasManager")

	_pos_xz = _sample_orbit_point(_orbit_angle)
	var next_p := _sample_orbit_point(_orbit_angle + 0.05)
	var tang := next_p - _pos_xz
	_yaw = atan2(-tang.x, -tang.y)
	_prev_yaw = _yaw

	_build_ahts_model()
	_build_livery_atlas_mesh()
	_build_fifi_water_jets()

	_apply_transform(0.016, true)


func _exit_tree() -> void:
	if _ocean_physics != null and is_instance_valid(_ocean_physics) and _ocean_physics.has_method("unregister_ship_footprint"):
		_ocean_physics.unregister_ship_footprint(FOOTPRINT_ID)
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
	_fifi_mat = null
	_fifi_jets_mi = null
	_fifi_jets_pivot = null

	if _wake != null and is_instance_valid(_wake):
		_wake.clear_trail()
	_wake = null
	_hull_pivot = null
	_game_state = null
	_ocean_physics = null
	_oil_mgr = null


func _process(delta: float) -> void:
	if _game_state != null and (
		bool(_game_state.get("title_screen_open"))
		or bool(_game_state.get("cinematic_playing"))
		or bool(_game_state.get("time_paused"))
	):
		return

	var emergency := _is_emergency_active()
	var hidden_in_tree := not is_visible_in_tree()
	var dist_sq := INF
	if not hidden_in_tree:
		var vp := get_viewport()
		var cam: Camera3D = vp.get_camera_3d() if vp != null else null
		if cam != null and is_instance_valid(cam):
			var cam_xz := Vector2(cam.global_position.x, cam.global_position.z)
			dist_sq = cam_xz.distance_squared_to(_pos_xz)

	# Strict 0-CPU sleep beyond 2400m (e.g. on Truong Sa Lon) when visible-far & not in emergency!
	# When hidden indoors (e.g. ESD triggered from SCADA room oil_gas_hq) or far during emergency,
	# continue stepping patrol / FiFi approach FSM at 2 Hz (_far_accum) while skipping wave/wake visuals!
	if not hidden_in_tree and dist_sq > SLEEP_DIST_SQ and not emergency:
		if _wake != null and _wake.visible:
			_wake.clear_trail()
		if _fifi_jets_pivot != null and _fifi_jets_pivot.visible:
			_fifi_jets_pivot.visible = false
		if _fifi_jets_mi != null and _fifi_jets_mi.visible:
			_fifi_jets_mi.visible = false
		if _footprint_registered and _ocean_physics != null and _ocean_physics.has_method("unregister_ship_footprint"):
			_ocean_physics.unregister_ship_footprint(FOOTPRINT_ID)
			_footprint_registered = false
		if _state != STATE_PATROL:
			_orbit_angle = _project_orbit_angle(_pos_xz)
			_state = STATE_PATROL
		return

	# Throttle cleanly at 2 Hz when hidden indoors or past 2200m (0 DC on Truong Sa Lon)
	if hidden_in_tree or dist_sq > BUOY_ACTIVE_DIST_SQ:
		if _wake != null and _wake.visible:
			_wake.clear_trail()
		if _fifi_jets_pivot != null and _fifi_jets_pivot.visible:
			_fifi_jets_pivot.visible = false
		if _fifi_jets_mi != null and _fifi_jets_mi.visible:
			_fifi_jets_mi.visible = false
		if _footprint_registered and _ocean_physics != null and _ocean_physics.has_method("unregister_ship_footprint"):
			_ocean_physics.unregister_ship_footprint(FOOTPRINT_ID)
			_footprint_registered = false
		_far_accum += minf(delta, 0.10)
		if _far_accum < 0.50:
			return
		var fdt := _far_accum
		_far_accum = 0.0
		_anim_t += fdt
		_step_fsm(fdt, emergency)
		_apply_transform(fdt, true)
		return

	_far_accum = 0.0
	var dt := minf(delta, 0.08)
	_anim_t += dt

	_step_fsm(dt, emergency)
	_apply_transform(dt, false)
	_update_fifi_jets()
	_update_wake_trail(dt, dist_sq)


# ==============================================================================
# PUBLIC API
# ==============================================================================
func get_world_pos() -> Vector3:
	if is_inside_tree():
		return global_position
	return Vector3(_pos_xz.x, _heave_y, _pos_xz.y)


func get_state() -> String:
	return _state


func get_draw_call_estimate() -> Dictionary:
	return {
		"macro_dc": 1,   # AHTS_MacroHull (vis_end = 2200m)
		"detail_dc": 5,  # Details + LiveryAtlas + NavLights + FiFiWaterJets(emergency) / Wake(patrol) <= 6 DC max
	}


func reset_for_new_game() -> void:
	_state = STATE_PATROL
	_orbit_angle = 0.85
	_pos_xz = _sample_orbit_point(_orbit_angle)
	var next_p := _sample_orbit_point(_orbit_angle + 0.05)
	var tang := next_p - _pos_xz
	_yaw = atan2(-tang.x, -tang.y)
	_prev_yaw = _yaw
	_yaw_rate_smooth = 0.0
	_speed_mps = PATROL_SPEED_MPS
	_standoff_target_xz = STANDOFF_SW_XZ
	_approach_gate_xz = GATE_SW_XZ
	_emg_stage = 0
	_emg_orbit_dir = 1.0
	_emg_use_north = false
	_emg_stage_timer = 0.0
	_far_accum = 0.0
	_heave_y = 0.0
	_pitch_rad = 0.0
	_roll_rad = 0.0
	if _fifi_jets_pivot != null and is_instance_valid(_fifi_jets_pivot):
		_fifi_jets_pivot.visible = false
		_fifi_jets_pivot.rotation = Vector3.ZERO
		_fifi_jets_pivot.scale = Vector3.ONE
	if _fifi_jets_mi != null and is_instance_valid(_fifi_jets_mi):
		_fifi_jets_mi.visible = false
	if _wake != null and is_instance_valid(_wake):
		_wake.clear_trail()
	if _footprint_registered and _ocean_physics != null and is_instance_valid(_ocean_physics) and _ocean_physics.has_method("unregister_ship_footprint"):
		_ocean_physics.unregister_ship_footprint(FOOTPRINT_ID)
	_footprint_registered = false
	_apply_transform(0.016, true)


# ==============================================================================
# AUTONOMOUS PATROL & EMERGENCY FiFi-1 FSM (ZERO ALLOC!)
# ==============================================================================
func _is_emergency_active() -> bool:
	if _oil_mgr == null or not is_instance_valid(_oil_mgr):
		return false
	if _oil_mgr.has_method("is_esd_or_emergency_active"):
		return bool(_oil_mgr.call("is_esd_or_emergency_active"))
	return bool(_oil_mgr.get("esd_active")) or bool(_oil_mgr.get("blowout_alert_active"))


func _sample_orbit_point(ang: float) -> Vector2:
	var lx := cos(ang) * ORBIT_RX
	var lz := sin(ang) * ORBIT_RZ
	var ca := cos(ORBIT_TILT_RAD)
	var sa := sin(ORBIT_TILT_RAD)
	return Vector2(
		ORBIT_CENTER_XZ.x + lx * ca - lz * sa,
		ORBIT_CENTER_XZ.y + lx * sa + lz * ca
	)


func _project_orbit_angle(p_xz: Vector2) -> float:
	var rel := p_xz - ORBIT_CENTER_XZ
	var ca := cos(-ORBIT_TILT_RAD)
	var sa := sin(-ORBIT_TILT_RAD)
	var rx := rel.x * ca - rel.y * sa
	var rz := rel.x * sa + rel.y * ca
	return atan2(rz / ORBIT_RZ, rx / ORBIT_RX)


func _is_orbit_angle_in_clear_sector(ang: float, use_north: bool) -> bool:
	if use_north:
		return ang >= -2.35 and ang <= -1.15
	return ang >= 1.25 and ang <= 2.90


func _init_emergency_route() -> void:
	_orbit_angle = _project_orbit_angle(_pos_xz)
	_emg_stage_timer = 0.0
	# Choose North stand-off gate when on northern half (ang < -0.15) or SW stand-off gate when on southern half!
	_emg_use_north = (_orbit_angle < -0.15 and _orbit_angle > -2.85)
	if _emg_use_north:
		_approach_gate_xz = GATE_N_XZ
		_standoff_target_xz = STANDOFF_N_XZ
		if _is_orbit_angle_in_clear_sector(_orbit_angle, true):
			_emg_stage = 1
		else:
			# Shortest direction along safe patrol oval toward [-2.35..-1.15] (never cuts through FSO/SPM/PSV!)
			_emg_orbit_dir = -1.0 if _orbit_angle > -1.15 else 1.0
			_emg_stage = 0
	else:
		_approach_gate_xz = GATE_SW_XZ
		_standoff_target_xz = STANDOFF_SW_XZ
		if _is_orbit_angle_in_clear_sector(_orbit_angle, false):
			_emg_stage = 1
		else:
			# Shortest direction along safe patrol oval toward [+1.25..+2.90]
			var d_ccw := wrapf(1.30 - _orbit_angle, 0.0, TAU)
			var d_cw := wrapf(_orbit_angle - 2.85, 0.0, TAU)
			_emg_orbit_dir = 1.0 if d_ccw <= d_cw else -1.0
			_emg_stage = 0


func _step_fsm(dt: float, emergency: bool) -> void:
	if emergency:
		if _state == STATE_PATROL:
			_init_emergency_route()
			_state = STATE_EMERGENCY_APPROACH
	else:
		if _state != STATE_PATROL:
			_orbit_angle = _project_orbit_angle(_pos_xz)
			_state = STATE_PATROL

	match _state:
		STATE_PATROL:
			# Steady slow 6.5 m/s patrol along safe ~420m oval around DAI HUNG-TS & FSO
			var avg_circum_r := 0.5 * (ORBIT_RX + ORBIT_RZ)
			var ang_rate := PATROL_SPEED_MPS / avg_circum_r
			_orbit_angle = wrapf(_orbit_angle + dt * ang_rate, -PI, PI)
			var target_xz := _sample_orbit_point(_orbit_angle)
			var to_t := target_xz - _pos_xz
			var dist := to_t.length()
			if dist > 0.5:
				var desired_yaw := atan2(-to_t.x, -to_t.y)
				_yaw = _step_angle(_yaw, desired_yaw, TURN_RATE_RAD * dt)
			var desired_spd := PATROL_SPEED_MPS if dist < 85.0 else minf(EMERGENCY_SPEED_MPS * 0.85, PATROL_SPEED_MPS + (dist - 85.0) * 0.04)
			_speed_mps = move_toward(_speed_mps, desired_spd, 2.2 * dt)
			var fwd := Vector2(-sin(_yaw), -cos(_yaw))
			_pos_xz += fwd * (_speed_mps * dt)
			if _ocean_physics != null and is_instance_valid(_ocean_physics) and _ocean_physics.has_method("push_out_other_ships"):
				_pos_xz = _ocean_physics.push_out_other_ships(FOOTPRINT_ID, _pos_xz, HULL_HALF_BEAM)

		STATE_EMERGENCY_APPROACH:
			_emg_stage_timer += dt
			var to_rig := RIG_POS_XZ - _pos_xz
			var rig_yaw := atan2(-to_rig.x, -to_rig.y)

			if _emg_stage == 0:
				# Stage 0: Sprint along the verified safe patrol oval until reaching the clear open-ocean sector!
				var avg_r := 0.5 * (ORBIT_RX + ORBIT_RZ)
				var ang_step := (EMERGENCY_SPEED_MPS / avg_r) * dt * _emg_orbit_dir
				_orbit_angle = wrapf(_orbit_angle + ang_step, -PI, PI)
				var oval_pt := _sample_orbit_point(_orbit_angle)
				var to_ov := oval_pt - _pos_xz
				if to_ov.length_squared() > 1.0:
					var ov_yaw := atan2(-to_ov.x, -to_ov.y)
					_yaw = _step_angle(_yaw, ov_yaw, 1.05 * dt)
				_speed_mps = move_toward(_speed_mps, EMERGENCY_SPEED_MPS, 4.2 * dt)
				var fwd0 := Vector2(-sin(_yaw), -cos(_yaw))
				_pos_xz += fwd0 * (_speed_mps * dt)
				var cur_ang := _project_orbit_angle(_pos_xz)
				if _is_orbit_angle_in_clear_sector(cur_ang, _emg_use_north):
					_emg_stage = 1
					_emg_stage_timer = 0.0
				return

			if _emg_stage == 1:
				# Stage 1: Drive purely at outer 160m approach gate (guarantees zero 110m Rig ring intrusion!)
				var to_gate := _approach_gate_xz - _pos_xz
				var d_gate := to_gate.length()
				if d_gate <= 32.0 or _emg_stage_timer > 42.0:
					_emg_stage = 2
					_emg_stage_timer = 0.0
					return
				var gate_yaw := atan2(-to_gate.x, -to_gate.y)
				var g_err := absf(wrapf(gate_yaw - _yaw, -PI, PI))
				_yaw = _step_angle(_yaw, gate_yaw, 1.15 * dt)
				var g_spd := EMERGENCY_SPEED_MPS * (0.45 if g_err > 0.65 else 1.0)
				_speed_mps = move_toward(_speed_mps, g_spd, 4.5 * dt)
				var fwd1 := Vector2(-sin(_yaw), -cos(_yaw))
				_pos_xz += fwd1 * (_speed_mps * dt)
				return

			if _emg_stage == 2:
				# Stage 2: Steer purely at 110m stand-off target (no premature heading blend -> zero limit cycle!)
				var to_st := _standoff_target_xz - _pos_xz
				var dist := to_st.length()
				if dist <= 25.0 or (_emg_stage_timer > 20.0 and dist <= 60.0):
					_emg_stage = 3
					_emg_stage_timer = 0.0
					return
				var st_yaw := atan2(-to_st.x, -to_st.y)
				var st_err := absf(wrapf(st_yaw - _yaw, -PI, PI))
				_yaw = _step_angle(_yaw, st_yaw, 1.20 * dt)
				var st_spd := lerpf(4.0, EMERGENCY_SPEED_MPS, smoothstep(22.0, 95.0, dist))
				if st_err > 0.65:
					st_spd *= 0.45
				_speed_mps = move_toward(_speed_mps, st_spd, 4.5 * dt)
				var fwd2 := Vector2(-sin(_yaw), -cos(_yaw))
				_pos_xz += fwd2 * (_speed_mps * dt)
				return

			# Stage 3: DP station-keeping capture onto exact 110m stand-off point & swing bow to lock FiFi-1 onto Rig
			var dist_cap := _pos_xz.distance_to(_standoff_target_xz)
			_pos_xz = _pos_xz.move_toward(_standoff_target_xz, dt * 6.5)
			_speed_mps = move_toward(_speed_mps, 0.0, 5.5 * dt)
			_yaw = _step_angle(_yaw, rig_yaw, 1.25 * dt)
			if (dist_cap <= 6.0 and absf(wrapf(rig_yaw - _yaw, -PI, PI)) <= 0.16) or _emg_stage_timer >= 9.0:
				_pos_xz = _standoff_target_xz
				_yaw = rig_yaw
				_speed_mps = 0.0
				_state = STATE_EMERGENCY_FIFI

		STATE_EMERGENCY_FIFI:
			# DP station-keeping on exact ~110m stand-off ring with bow & twin FiFi-1 monitors locked onto Rig!
			_pos_xz = _pos_xz.move_toward(_standoff_target_xz, dt * 1.8)
			_speed_mps = move_toward(_speed_mps, 0.0, 3.5 * dt)
			var to_rig := RIG_POS_XZ - _pos_xz
			if to_rig.length_squared() > 1.0:
				var rig_yaw := atan2(-to_rig.x, -to_rig.y)
				_yaw = _step_angle(_yaw, rig_yaw, 0.70 * dt)


# ==============================================================================
# BUOYANCY, FiFi-1 WATER JETS & CURVED WAKE (ZERO ALLOC!)
# ==============================================================================
func _apply_transform(dt: float, skip_buoyancy: bool) -> void:
	if _hull_pivot == null:
		return

	var fwd2 := Vector2(-sin(_yaw), -cos(_yaw))
	var right2 := Vector2(cos(_yaw), -sin(_yaw))

	if not skip_buoyancy and _ocean_physics != null and is_instance_valid(_ocean_physics) and _ocean_physics.has_method("register_ship_footprint"):
		_ocean_physics.register_ship_footprint(FOOTPRINT_ID, _pos_xz, fwd2, HULL_HALF_LEN, HULL_HALF_BEAM)
		_footprint_registered = true

	if skip_buoyancy or _ocean_physics == null:
		_heave_y = 0.0
		_pitch_rad = 0.0
		_roll_rad = 0.0
		_prev_yaw = _yaw
		_yaw_rate_smooth = 0.0
	else:
		var yaw_diff := angle_difference(_prev_yaw, _yaw)
		var raw_yr := clampf(yaw_diff / maxf(dt, 0.001), -0.60, 0.60) if absf(yaw_diff) < 0.50 else 0.0
		_yaw_rate_smooth = lerpf(_yaw_rate_smooth, raw_yr, clampf(dt * 4.0, 0.0, 1.0))
		_prev_yaw = _yaw
		var b4: Vector4 = _ocean_physics.sample_vessel_buoyancy_4pt(_pos_xz, fwd2, right2, 26.5, 6.8)
		var alpha := clampf(dt * 2.4, 0.0, 1.0)
		_heave_y = lerpf(_heave_y, b4.x * 0.72, alpha)
		_pitch_rad = lerpf(_pitch_rad, clampf(b4.y * 0.50, -0.10, 0.10), alpha)
		_roll_rad = lerpf(_roll_rad, clampf(b4.z * 0.52, -0.13, 0.13), alpha)

	position = Vector3(_pos_xz.x, _heave_y, _pos_xz.y)
	rotation = Vector3(0.0, _yaw, 0.0)
	_hull_pivot.rotation = Vector3(_pitch_rad, 0.0, _roll_rad)


func _update_fifi_jets() -> void:
	if _fifi_jets_mi == null or _fifi_jets_pivot == null:
		return
	var active := (_state == STATE_EMERGENCY_FIFI)
	if not active:
		if _fifi_jets_pivot.visible:
			_fifi_jets_pivot.visible = false
		if _fifi_jets_mi.visible:
			_fifi_jets_mi.visible = false
		return

	if not _fifi_jets_pivot.visible:
		_fifi_jets_pivot.visible = true
	if not _fifi_jets_mi.visible:
		_fifi_jets_mi.visible = true

	# Aim twin FiFi-1 parabolic arcs cleanly onto Rig upper decks with subtle hydraulic sweep & pulse
	var dist_to_rig := _pos_xz.distance_to(RIG_POS_XZ)
	var range_scale := clampf((dist_to_rig - 6.0) / FIFI_NOMINAL_RANGE_M, 0.72, 1.28)
	var sweep_yaw := sin(_anim_t * 0.65) * 0.055
	var pulse_pitch := sin(_anim_t * 3.8) * 0.015
	_fifi_jets_pivot.rotation = Vector3(pulse_pitch, sweep_yaw, 0.0)
	_fifi_jets_pivot.scale = Vector3(1.0, 1.0 + sin(_anim_t * 5.2) * 0.03, range_scale)


func _update_wake_trail(dt: float, dist_sq: float) -> void:
	if _wake == null or not is_instance_valid(_wake):
		return
	var moving := (_state != STATE_EMERGENCY_FIFI) and _speed_mps > 1.0 and dist_sq < WAKE_MAX_DIST_SQ
	if not moving:
		if _wake.visible:
			_wake.clear_trail()
		return
	var fwd2 := Vector2(-sin(_yaw), -cos(_yaw))
	var right2 := Vector2(cos(_yaw), -sin(_yaw))
	var stern_xz := Vector2(_pos_xz.x - fwd2.x * STERN_WAKE_Z, _pos_xz.y - fwd2.y * STERN_WAKE_Z)
	var drift_est := clampf(-_yaw_rate_smooth * 1.1, -0.22, 0.22)
	var thr_abs := clampf(_speed_mps / EMERGENCY_SPEED_MPS, 0.35, 1.0)
	_wake.update_trail(dt, stern_xz, fwd2, right2, _speed_mps, drift_est, thr_abs, true)


static func _step_angle(from_ang: float, to_ang: float, max_step: float) -> float:
	var diff := wrapf(to_ang - from_ang, -PI, PI)
	if absf(diff) <= max_step:
		return to_ang
	return from_ang + signf(diff) * max_step


# ==============================================================================
# 68m x 15m AHTS VESSEL MODEL BUILDER (<= 6 DC, 0 LIGHTS, cast_shadow = OFF)
# ==============================================================================
func _build_ahts_model() -> void:
	_hull_pivot = Node3D.new()
	_hull_pivot.name = "AHTSHullPivot"
	_hull_pivot.rotation_order = EULER_ORDER_YXZ
	add_child(_hull_pivot)

	var st_macro := SurfaceTool.new()
	st_macro.begin(Mesh.PRIMITIVE_TRIANGLES)

	var st_detail := SurfaceTool.new()
	st_detail.begin(Mesh.PRIMITIVE_TRIANGLES)

	var st_nav := SurfaceTool.new()
	st_nav.begin(Mesh.PRIMITIVE_TRIANGLES)

	var c_keel_red  := Color(0.52, 0.13, 0.10) # Red anti-fouling underwater hull
	var c_hull_navy := Color(0.08, 0.17, 0.32) # Deep AHTS navy lower topsides
	var c_hull_org  := Color(0.95, 0.36, 0.07) # High-vis rescue/offshore orange upper hull
	var c_pv_yel    := Color(0.95, 0.78, 0.12) # PetroVietnam yellow funnel & winch accents
	var c_white     := Color(0.92, 0.93, 0.92) # Forward superstructure & railings
	var c_shade     := Color(0.80, 0.83, 0.84) # Wing struts & stairways
	var c_win_frame := Color(0.13, 0.16, 0.21) # Bridge window frames
	var c_glass     := Color(0.08, 0.20, 0.33) # Dual-aspect forward + aft bridge glass
	var c_wood_deck := Color(0.53, 0.37, 0.22) # Heavy timber anchor-handling aft deck
	var c_steel_dk  := Color(0.18, 0.22, 0.27) # Towing winch frame, shark jaws, stern cheeks
	var c_steel_lt  := Color(0.74, 0.78, 0.82) # Large stern roller, wound tow wire, crash rails
	var c_fifi_red  := Color(0.88, 0.14, 0.12) # FiFi-1 fire monitor barrels & nozzles
	var c_rubber    := Color(0.09, 0.10, 0.12) # Heavy marine rubber D-fenders
	var c_nav_red   := Color(1.00, 0.16, 0.12)
	var c_nav_grn   := Color(0.14, 1.00, 0.44)
	var c_nav_wht   := Color(1.00, 0.98, 0.86)
	var c_nav_amb   := Color(1.00, 0.68, 0.10)

	# --------------------------------------------------------------------------
	# 1. 16-STATION CURVED ORANGE-NAVY AHTS HULL WITH HIGH BOW (68.0m x 15.0m)
	#    Each station: [z, half_keel, half_bilge, half_wl, half_deck, deck_y]
	# --------------------------------------------------------------------------
	var stations: Array[Array] = [
		[-34.00, 0.08, 0.18, 0.30, 0.46, 7.15], # High wave-punching AHTS bow stem
		[-32.40, 0.36, 1.05, 1.85, 2.75, 7.02],
		[-30.00, 1.05, 2.45, 3.65, 4.75, 6.75],
		[-27.00, 2.25, 4.10, 5.35, 6.25, 6.28],
		[-23.20, 3.65, 5.55, 6.55, 7.05, 5.45], # Steep AHTS sheer sweeping down to low aft deck
		[-19.00, 4.85, 6.55, 7.22, 7.42, 4.45],
		[-14.00, 5.60, 7.05, 7.45, 7.50, 3.82],
		[ -8.00, 5.90, 7.25, 7.50, 7.50, 3.65], # Broad low aft anchor-handling deck starts
		[  0.00, 5.95, 7.28, 7.50, 7.50, 3.65],
		[  9.00, 5.95, 7.28, 7.50, 7.50, 3.65],
		[ 18.00, 5.75, 7.18, 7.45, 7.50, 3.65],
		[ 25.00, 5.20, 6.80, 7.28, 7.40, 3.65],
		[ 30.00, 4.25, 6.10, 6.88, 7.12, 3.65],
		[ 34.00, 3.30, 5.25, 6.20, 6.72, 3.65], # Wide AHTS open transom for giant stern roller
	]

	var y_keel := -4.00
	var y_bilge := -2.15
	var y_red_top := 0.18
	var y_boot_top := 0.52

	for i in range(stations.size() - 1):
		var s0: Array = stations[i]
		var s1: Array = stations[i + 1]
		var z0: float = s0[0]; var bk0: float = s0[1]; var bb0: float = s0[2]; var bw0: float = s0[3]; var bd0: float = s0[4]; var dy0: float = s0[5]
		var z1: float = s1[0]; var bk1: float = s1[1]; var bb1: float = s1[2]; var bw1: float = s1[3]; var bd1: float = s1[4]; var dy1: float = s1[5]

		var y_org0 := lerpf(y_boot_top, dy0, 0.44)
		var y_org1 := lerpf(y_boot_top, dy1, 0.44)
		var b_boot0 := lerpf(bw0, bd0, clampf((y_boot_top - y_red_top) / maxf(dy0 - y_red_top, 0.2), 0.0, 1.0))
		var b_boot1 := lerpf(bw1, bd1, clampf((y_boot_top - y_red_top) / maxf(dy1 - y_red_top, 0.2), 0.0, 1.0))
		var b_org0 := lerpf(bw0, bd0, clampf((y_org0 - y_red_top) / maxf(dy0 - y_red_top, 0.2), 0.0, 1.0))
		var b_org1 := lerpf(bw1, bd1, clampf((y_org1 - y_red_top) / maxf(dy1 - y_red_top, 0.2), 0.0, 1.0))

		_st_quad(st_macro, Vector3(-bk0, y_keel, z0), Vector3(-bk1, y_keel, z1), Vector3(bk1, y_keel, z1), Vector3(bk0, y_keel, z0), c_keel_red)

		# Starboard (+X) curved orange-navy AHTS hull strakes
		_st_quad(st_macro, Vector3(bk1, y_keel, z1), Vector3(bb1, y_bilge, z1), Vector3(bb0, y_bilge, z0), Vector3(bk0, y_keel, z0), c_keel_red)
		_st_quad(st_macro, Vector3(bb1, y_bilge, z1), Vector3(bw1, y_red_top, z1), Vector3(bw0, y_red_top, z0), Vector3(bb0, y_bilge, z0), c_keel_red)
		_st_quad(st_macro, Vector3(bw1, y_red_top, z1), Vector3(b_boot1, y_boot_top, z1), Vector3(b_boot0, y_boot_top, z0), Vector3(bw0, y_red_top, z0), c_white)
		_st_quad(st_macro, Vector3(b_boot1, y_boot_top, z1), Vector3(b_org1, y_org1, z1), Vector3(b_org0, y_org0, z0), Vector3(b_boot0, y_boot_top, z0), c_hull_navy)
		_st_quad(st_macro, Vector3(b_org1, y_org1, z1), Vector3(bd1, dy1, z1), Vector3(bd0, dy0, z0), Vector3(b_org0, y_org0, z0), c_hull_org)

		# Port (-X) curved orange-navy AHTS hull strakes
		_st_quad(st_macro, Vector3(-bk0, y_keel, z0), Vector3(-bb0, y_bilge, z0), Vector3(-bb1, y_bilge, z1), Vector3(-bk1, y_keel, z1), c_keel_red)
		_st_quad(st_macro, Vector3(-bb0, y_bilge, z0), Vector3(-bw0, y_red_top, z0), Vector3(-bw1, y_red_top, z1), Vector3(-bb1, y_bilge, z1), c_keel_red)
		_st_quad(st_macro, Vector3(-bw0, y_red_top, z0), Vector3(-b_boot0, y_boot_top, z0), Vector3(-b_boot1, y_boot_top, z1), Vector3(-bw1, y_red_top, z1), c_white)
		_st_quad(st_macro, Vector3(-b_boot0, y_boot_top, z0), Vector3(-b_org0, y_org0, z0), Vector3(-b_org1, y_org1, z1), Vector3(-b_boot1, y_boot_top, z1), c_hull_navy)
		_st_quad(st_macro, Vector3(-b_org0, y_org0, z0), Vector3(-bd0, dy0, z0), Vector3(-bd1, dy1, z1), Vector3(-b_org1, y_org1, z1), c_hull_org)

		# Deck plating
		_st_quad(st_macro, Vector3(-bd0, dy0, z0), Vector3(bd0, dy0, z0), Vector3(bd1, dy1, z1), Vector3(-bd1, dy1, z1), c_steel_dk)

		# Tall AHTS aft cargo/anchor-handling bulwarks & forecastle bulwark
		var bh := 1.85 if z0 >= -8.0 else 1.05
		_st_quad(st_macro, Vector3(bd1, dy1, z1), Vector3(bd1, dy1 + bh, z1), Vector3(bd0, dy0 + bh, z0), Vector3(bd0, dy0, z0), c_hull_org)
		_st_quad(st_macro, Vector3(bd0 - 0.40, dy0, z0), Vector3(bd0 - 0.40, dy0 + bh, z0), Vector3(bd1 - 0.40, dy1 + bh, z1), Vector3(bd1 - 0.40, dy1, z1), c_steel_dk)
		_st_quad(st_macro, Vector3(bd0 - 0.42, dy0 + bh, z0), Vector3(bd0 + 0.02, dy0 + bh, z0), Vector3(bd1 + 0.02, dy1 + bh, z1), Vector3(bd1 - 0.42, dy1 + bh, z1), c_white)
		_st_quad(st_macro, Vector3(-bd0, dy0, z0), Vector3(-bd0, dy0 + bh, z0), Vector3(-bd1, dy1 + bh, z1), Vector3(-bd1, dy1, z1), c_hull_org)
		_st_quad(st_macro, Vector3(-bd1 + 0.40, dy1, z1), Vector3(-bd1 + 0.40, dy1 + bh, z1), Vector3(-bd0 + 0.40, dy0 + bh, z0), Vector3(-bd0 + 0.40, dy0, z0), c_steel_dk)
		_st_quad(st_macro, Vector3(-bd0 - 0.02, dy0 + bh, z0), Vector3(-bd0 + 0.42, dy0 + bh, z0), Vector3(-bd1 + 0.42, dy1 + bh, z1), Vector3(-bd1 - 0.02, dy1 + bh, z1), c_white)

	# Close bow stem + bulbous forefoot
	var sf: Array = stations[0]
	var fz: float = sf[0]; var fbk: float = sf[1]; var fbb: float = sf[2]; var fbw: float = sf[3]; var fbd: float = sf[4]; var fdy: float = sf[5]
	_st_quad(st_macro, Vector3(-fbk, y_keel, fz), Vector3(fbk, y_keel, fz), Vector3(fbb, y_bilge, fz), Vector3(-fbb, y_bilge, fz), c_keel_red)
	_st_quad(st_macro, Vector3(-fbb, y_bilge, fz), Vector3(fbb, y_bilge, fz), Vector3(fbw, y_red_top, fz), Vector3(-fbw, y_red_top, fz), c_keel_red)
	_st_quad(st_macro, Vector3(-fbw, y_red_top, fz), Vector3(fbw, y_red_top, fz), Vector3(fbd, fdy + 1.05, fz), Vector3(-fbd, fdy + 1.05, fz), c_hull_org)
	_st_sphere(st_macro, Vector3(0.0, -2.00, -34.20), Vector3(1.25, 1.45, 2.05), c_keel_red, 12, 8)

	# Close broad stern transom (+Z) + Massive Steel AHTS Stern Roller!
	var sl: Array = stations[stations.size() - 1]
	var lz: float = sl[0]; var lbk: float = sl[1]; var lbb: float = sl[2]; var lbw: float = sl[3]; var lbd: float = sl[4]; var ldy: float = sl[5]
	var lb_boot := lerpf(lbw, lbd, clampf((y_boot_top - y_red_top) / maxf(ldy - y_red_top, 0.2), 0.0, 1.0))
	var lb_org := lerpf(lbw, lbd, 0.44)
	_st_quad(st_macro, Vector3(-lbk, y_keel, lz), Vector3(-lbb, y_bilge, lz), Vector3(lbb, y_bilge, lz), Vector3(lbk, y_keel, lz), c_keel_red)
	_st_quad(st_macro, Vector3(-lbb, y_bilge, lz), Vector3(-lbw, y_red_top, lz), Vector3(lbw, y_red_top, lz), Vector3(lbb, y_bilge, lz), c_keel_red)
	_st_quad(st_macro, Vector3(-lbw, y_red_top, lz), Vector3(-lb_boot, y_boot_top, lz), Vector3(lb_boot, y_boot_top, lz), Vector3(lbw, y_red_top, lz), c_white)
	_st_quad(st_macro, Vector3(-lb_boot, y_boot_top, lz), Vector3(-lb_org, lerpf(y_boot_top, ldy, 0.44), lz), Vector3(lb_org, lerpf(y_boot_top, ldy, 0.44), lz), Vector3(lb_boot, y_boot_top, lz), c_hull_navy)
	_st_quad(st_macro, Vector3(-lb_org, lerpf(y_boot_top, ldy, 0.44), lz), Vector3(-lbd, ldy, lz), Vector3(lbd, ldy, lz), Vector3(lb_org, lerpf(y_boot_top, ldy, 0.44), lz), c_hull_org)
	# Corner transom bulwarks flanking wide open stern roller slot
	_st_box(st_macro, Vector3(-5.05, 4.55, 33.70), Vector3(3.30, 1.85, 0.62), c_hull_org)
	_st_box(st_macro, Vector3( 5.05, 4.55, 33.70), Vector3(3.30, 1.85, 0.62), c_hull_org)
	# Giant AHTS Steel Stern Roller (radius 1.35m, width 6.2m) + heavy steel cheeks
	_st_cyl(st_macro, Vector3(0.0, 3.62, 33.65), 1.35, 1.35, 6.20, c_steel_lt, 16, Vector3(0.0, 0.0, PI * 0.5))
	_st_box(st_macro, Vector3(-3.32, 3.95, 33.40), Vector3(0.46, 2.05, 1.85), c_steel_dk)
	_st_box(st_macro, Vector3( 3.32, 3.95, 33.40), Vector3(0.46, 2.05, 1.85), c_steel_dk)

	# --------------------------------------------------------------------------
	# 2. FORWARD SUPERSTRUCTURE + DUAL-ASPECT BRIDGE + 2 BRIDGE WINGS + 2 TALL FUNNELS
	# --------------------------------------------------------------------------
	# Tier 1: Main Forecastle Deckhouse (Z[-22.5..-6.2], Y=3.65..7.9)
	_st_box(st_macro, Vector3(0.0,  5.80, -14.35), Vector3(13.0, 4.25, 16.3), c_white)
	# Tier 2: Officer Deck (Z[-21.2..-7.0], Y=7.9..10.6)
	_st_box(st_macro, Vector3(0.0,  9.25, -14.10), Vector3(12.2, 2.70, 14.2), c_white)
	# Tier 3: Rescue / Boat Deck (Z[-20.0..-8.0], Y=10.6..13.2) in bold AHTS orange
	_st_box(st_macro, Vector3(0.0, 11.90, -14.00), Vector3(11.4, 2.60, 12.0), c_hull_org)
	# Tier 4: Dual-Aspect AHTS Bridge (Z[-18.6..-9.2], Y=13.2..16.5) + 2 Cantilevered Bridge Wings!
	_st_box(st_macro, Vector3(0.0, 14.85, -13.90), Vector3(12.6, 3.30, 9.4), c_white)
	_st_box(st_macro, Vector3(0.0, 16.58, -13.90), Vector3(13.2, 0.22, 10.0), c_shade)
	for sx: float in [-1.0, 1.0]:
		_st_box(st_macro, Vector3(sx * 7.25, 13.45, -14.6), Vector3(1.90, 0.40, 3.40), c_white)
		_st_box(st_macro, Vector3(sx * 8.12, 14.10, -14.6), Vector3(0.18, 1.12, 3.40), c_white)
		_st_box(st_macro, Vector3(sx * 7.25, 14.10, -16.22), Vector3(1.90, 1.12, 0.18), c_white)
		_st_beam(st_macro, Vector3(sx * 5.65, 11.85, -14.6), Vector3(sx * 7.90, 13.30, -14.6), 0.20, 0.20, c_shade)
		_st_box(st_macro, Vector3(sx * 7.60, 14.25, -14.6), Vector3(0.60, 0.85, 0.60), c_steel_dk)

	# 2 Tall Twin Funnels Aft of Bridge (X = +/-4.90, Z = -6.8, rising to Y = 17.8m!) mounting Roof FiFi-1 Platforms
	for fx: float in [-4.90, 4.90]:
		_st_box(st_macro, Vector3(fx,  9.80, -6.8), Vector3(2.10, 4.80, 3.10), c_hull_navy)
		_st_box(st_macro, Vector3(fx, 14.20, -6.8), Vector3(2.00, 4.20, 2.90), c_hull_org)
		_st_box(st_macro, Vector3(fx, 16.75, -6.8), Vector3(2.05, 0.95, 2.95), c_steel_dk)
		_st_cyl(st_macro, Vector3(fx, 17.65, -5.85), 0.40, 0.42, 1.10, c_steel_dk, 8)
		# High FiFi-1 Fire Monitor Platform atop forward half of funnel roof (Y = 17.35m > bridge roof 16.69m, Z = -7.20m)
		_st_box(st_macro, Vector3(fx, 17.35, -7.20), Vector3(2.25, 0.26, 1.70), c_shade)

	# --------------------------------------------------------------------------
	# 3. DETAILS: DUAL-ASPECT GLASS, TOWING WINCH, CRASH RAILS, FiFi-1 MONITORS, MAST & FRC
	# --------------------------------------------------------------------------
	# Dual-Aspect Bridge Windows: Forward Panorama + Broad Aft Windows Overlooking Towing Winch & Aft Deck!
	_add_framed_window_row(st_detail, Vector3(0.0, 15.05, -18.64), 11.4, 1.42, 8, Vector3(0, 0, -1), c_win_frame, c_glass)
	_add_framed_window_row(st_detail, Vector3(0.0, 15.05,  -9.16), 11.6, 1.48, 8, Vector3(0, 0,  1), c_win_frame, c_glass)
	_add_framed_window_row(st_detail, Vector3(-6.34, 15.05, -13.9), 8.2, 1.40, 5, Vector3(-1, 0, 0), c_win_frame, c_glass)
	_add_framed_window_row(st_detail, Vector3( 6.34, 15.05, -13.9), 8.2, 1.40, 5, Vector3( 1, 0, 0), c_win_frame, c_glass)
	# Lower cabin window rows
	for wy: float in [6.55, 9.35, 11.95]:
		var fw := 9.6 if wy < 10.0 else 8.8
		var fz_w := -22.54 if wy < 7.8 else (-21.24 if wy < 10.5 else -20.04)
		_add_framed_window_row(st_detail, Vector3(0.0, wy, fz_w), fw, 0.76, 6, Vector3(0, 0, -1), c_win_frame, c_glass)
		var sx_w := 6.54 if wy < 7.8 else (6.14 if wy < 10.5 else 5.74)
		_add_framed_window_row(st_detail, Vector3(-sx_w, wy, -14.1), 9.4, 0.74, 5, Vector3(-1, 0, 0), c_win_frame, c_glass)
		_add_framed_window_row(st_detail, Vector3( sx_w, wy, -14.1), 9.4, 0.74, 5, Vector3( 1, 0, 0), c_win_frame, c_glass)

	# Twin FiFi-1 Fire Monitors mounted atop High Funnel Roof Platforms (X = +/-4.90, Z = -7.20, clearing bridge roof 16.69m!)
	# Rotated -PI * 0.42 around X so barrel rises UP & FORWARD (-Z) with r_bot > r_top seamlessly from swivel ball to yellow nozzle!
	for fx: float in [-4.90, 4.90]:
		_st_cyl(st_detail, Vector3(fx, 17.78, -7.20), 0.28, 0.22, 0.64, c_fifi_red, 10)
		_st_sphere(st_detail, Vector3(fx, 18.12, -7.20), Vector3(0.25, 0.25, 0.25), c_white, 8, 6)
		_st_cyl(st_detail, Vector3(fx, 18.263, -7.757), 0.19, 0.14, 1.15, c_fifi_red, 8, Vector3(-PI * 0.42, 0.0, 0.0))
		_st_cyl(st_detail, Vector3(fx, 18.441, -8.449), 0.14, 0.11, 0.28, c_pv_yel, 8, Vector3(-PI * 0.42, 0.0, 0.0))

	# Heavy Timber Aft Working Deck + Heavy Double-Drum Anchor-Handling / Towing Winch + Shark Jaws + Crash Rails!
	_st_box(st_detail, Vector3(0.0, 3.74, 13.5), Vector3(13.6, 0.10, 39.2), c_wood_deck)
	# Heavy Waterfall Double-Drum Towing Winch House (Z = -2.2, X[-4.2..+4.2], Y=3.8..7.4)
	_st_box(st_detail, Vector3(0.0, 5.55, -3.8), Vector3(8.60, 3.40, 3.80), c_steel_dk) # Protective winch shelter bulkhead
	_st_box(st_detail, Vector3(-3.85, 5.10, -1.2), Vector3(0.95, 2.65, 3.60), c_pv_yel)  # Port winch cheek / gearbox
	_st_box(st_detail, Vector3( 3.85, 5.10, -1.2), Vector3(0.95, 2.65, 3.60), c_pv_yel)  # Stbd winch cheek / gearbox
	_st_box(st_detail, Vector3( 0.00, 5.10, -1.2), Vector3(0.75, 2.55, 3.40), c_steel_dk) # Center bearing support
	# Massive dual cable drums wound with thick steel tow wire!
	_st_cyl(st_detail, Vector3(-1.90, 5.15, -1.2), 1.38, 1.38, 2.85, c_steel_lt, 14, Vector3(0.0, 0.0, PI * 0.5))
	_st_cyl(st_detail, Vector3( 1.90, 5.15, -1.2), 1.38, 1.38, 2.85, c_steel_lt, 14, Vector3(0.0, 0.0, PI * 0.5))
	# Steel towing wire stretching aft down centerline toward towing pins & stern roller
	_st_cyl(st_detail, Vector3(0.0, 3.92, 15.8), 0.09, 0.09, 34.0, c_steel_lt, 6, Vector3(PI * 0.5, 0.0, 0.0))
	# Pop-up Shark Jaws, Towing Pins & Steel Tow-Wire Guide Arch near stern (Z = +26..+30)
	for px_t: float in [-1.45, 1.45]:
		_st_cyl(st_detail, Vector3(px_t, 4.35, 29.8), 0.24, 0.24, 1.20, c_pv_yel, 8)
	_st_box(st_detail, Vector3(0.0, 3.92, 28.2), Vector3(2.40, 0.36, 1.65), c_steel_dk)
	# Heavy Safety Crash Rails lining Port & Starboard Aft Working Deck Bulwarks (Z[-4..+32])
	for side_cr: float in [-6.55, 6.55]:
		_st_cyl(st_detail, Vector3(side_cr, 5.05, 14.0), 0.20, 0.20, 36.5, c_steel_lt, 8, Vector3(PI * 0.5, 0.0, 0.0))
		_st_cyl(st_detail, Vector3(side_cr, 4.35, 14.0), 0.16, 0.16, 36.5, c_steel_lt, 8, Vector3(PI * 0.5, 0.0, 0.0))
		for cz in range(-2, 32, 5):
			_st_box(st_detail, Vector3(side_cr, 4.65, float(cz)), Vector3(0.22, 1.75, 0.22), c_steel_dk)
	# Aft Tugger Winches & Deck Capstans tucked forward of crash rails
	for sx: float in [-1.0, 1.0]:
		_st_cyl(st_detail, Vector3(sx * 5.20, 4.35, 4.5), 0.52, 0.52, 1.15, c_pv_yel, 10, Vector3(0.0, 0.0, PI * 0.5))
		_st_cyl(st_detail, Vector3(sx * 5.20, 4.35, 26.5), 0.45, 0.48, 0.98, c_steel_dk, 8)

	# Radar Mast, SATCOM Dome, White Safety Railings & Port Rescue Boat on Davit
	_st_cyl(st_detail, Vector3(0.0, 19.3, -13.9), 0.34, 0.18, 5.4, c_white, 8)
	_st_beam(st_detail, Vector3(-1.3, 16.6, -13.2), Vector3(0.0, 20.5, -13.9), 0.11, 0.11, c_white)
	_st_beam(st_detail, Vector3( 1.3, 16.6, -13.2), Vector3(0.0, 20.5, -13.9), 0.11, 0.11, c_white)
	_st_box(st_detail, Vector3(0.0, 20.2, -13.9), Vector3(4.8, 0.15, 0.16), c_white)
	_st_box(st_detail, Vector3(0.0, 21.8, -13.9), Vector3(2.9, 0.24, 0.24), c_white)
	_st_cyl(st_detail, Vector3(3.1, 17.2, -13.6), 0.24, 0.28, 1.1, c_shade, 8)
	_st_sphere(st_detail, Vector3(3.1, 18.2, -13.6), Vector3(0.72, 0.74, 0.72), c_white, 10, 7)
	_add_railing_run(st_detail, [Vector3(-6.2, 16.70, -18.5), Vector3(6.2, 16.70, -18.5), Vector3(6.2, 16.70, -9.2), Vector3(-6.2, 16.70, -9.2), Vector3(-6.2, 16.70, -18.5)], 1.00, c_white, 3.2)
	# Heavy Black Rubber Marine D-Fenders hugging parallel midbody hull flanks (clears "PETROVIETNAM" band Y[1.25..2.35] & curved bow/stern!)
	for side_f: float in [-7.58, 7.58]:
		_st_box(st_detail, Vector3(side_f, 2.95, 5.0), Vector3(0.30, 0.34, 38.0), c_rubber)
		_st_box(st_detail, Vector3(side_f, 0.88, 5.0), Vector3(0.28, 0.30, 36.0), c_rubber)
	# Port Fast Rescue Craft on Twin Steel Gravity Davits aft of Port Funnel (X = -6.55, Y = 7.45, Z = -2.20, 0 extra DC!)
	for dz: float in [-1.65, 1.65]:
		_st_box(st_detail, Vector3(-5.35, 3.94, -2.20 + dz), Vector3(0.55, 0.40, 0.55), c_steel_dk)
		_st_box(st_detail, Vector3(-5.35, 6.35, -2.20 + dz), Vector3(0.24, 5.22, 0.26), c_white)
		_st_beam(st_detail, Vector3(-5.35, 8.75, -2.20 + dz), Vector3(-6.75, 9.15, -2.20 + dz), 0.20, 0.24, c_white)
		_st_beam(st_detail, Vector3(-5.35, 7.95, -2.20 + dz), Vector3(-6.20, 8.95, -2.20 + dz), 0.14, 0.14, c_shade)
		_st_cyl(st_detail, Vector3(-6.55, 8.42, -2.20 + dz), 0.04, 0.04, 1.35, c_steel_dk, 5)
	_st_beam(st_detail, Vector3(-5.35, 8.40, -3.85), Vector3(-5.35, 8.40, -0.55), 0.16, 0.18, c_white)
	_st_box(st_detail, Vector3(-6.55, 7.45, -2.20), Vector3(1.65, 0.78, 4.70), c_hull_org)
	_st_box(st_detail, Vector3(-6.55, 7.72, -2.20), Vector3(1.86, 0.28, 4.86), c_rubber)
	_st_box(st_detail, Vector3(-6.55, 7.98, -2.65), Vector3(0.82, 0.48, 0.95), c_white)

	# Emissive Nav Lights, Towing Masthead Lights & Deck Work Floodlights (0 dynamic lights!)
	_st_sphere(st_nav, Vector3(-8.18, 14.85, -14.6), Vector3(0.24, 0.24, 0.24), c_nav_red, 8, 5)
	_st_sphere(st_nav, Vector3( 8.18, 14.85, -14.6), Vector3(0.24, 0.24, 0.24), c_nav_grn, 8, 5)
	_st_sphere(st_nav, Vector3(0.0, 22.35, -13.9), Vector3(0.28, 0.28, 0.28), c_nav_wht, 8, 5)
	_st_sphere(st_nav, Vector3(0.0, 21.15, -13.9), Vector3(0.24, 0.24, 0.24), c_nav_amb, 8, 5) # Towing amber mast light
	_st_sphere(st_nav, Vector3(0.0,  5.60,  33.6), Vector3(0.24, 0.24, 0.24), c_nav_amb, 8, 5)
	for lx: float in [-3.8, 0.0, 3.8]:
		_st_box(st_nav, Vector3(lx, 13.30, -9.12), Vector3(1.05, 0.22, 0.10), c_nav_wht)

	# --- COMMIT MESHES (STRICT cast_shadow = OFF, VISIBILITY_RANGE_FADE_DISABLED!) ---
	var macro_mi := MeshInstance3D.new()
	macro_mi.name = "AHTS_MacroHull"
	macro_mi.set_meta("no_batch", true)
	macro_mi.mesh = _commit_vc_mesh(st_macro, 0.74, 0.14, 0.22)
	macro_mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	macro_mi.visibility_range_end = MACRO_VIS_END
	macro_mi.visibility_range_fade_mode = GeometryInstance3D.VISIBILITY_RANGE_FADE_DISABLED
	_hull_pivot.add_child(macro_mi)
	_mesh_refs.append(macro_mi)

	var detail_mi := MeshInstance3D.new()
	detail_mi.name = "AHTS_Details"
	detail_mi.set_meta("no_batch", true)
	detail_mi.mesh = _commit_vc_mesh(st_detail, 0.76, 0.16, 0.22)
	detail_mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	detail_mi.visibility_range_end = DETAIL_VIS_END
	detail_mi.visibility_range_fade_mode = GeometryInstance3D.VISIBILITY_RANGE_FADE_DISABLED
	_hull_pivot.add_child(detail_mi)
	_mesh_refs.append(detail_mi)

	var nav_mat := StandardMaterial3D.new()
	nav_mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	nav_mat.vertex_color_use_as_albedo = true
	var nav_mesh := st_nav.commit()
	if nav_mesh != null and nav_mesh.get_surface_count() > 0:
		nav_mesh.surface_set_material(0, nav_mat)
	var nav_mi := MeshInstance3D.new()
	nav_mi.name = "AHTS_NavLights"
	nav_mi.set_meta("no_batch", true)
	nav_mi.mesh = nav_mesh
	nav_mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	nav_mi.visibility_range_end = DETAIL_VIS_END
	nav_mi.visibility_range_fade_mode = GeometryInstance3D.VISIBILITY_RANGE_FADE_DISABLED
	_hull_pivot.add_child(nav_mi)
	_mesh_refs.append(nav_mi)

	# Solid Layer-1 Moving Hull Collider: AnimatableBody3D (sync_to_physics = false)
	var ab := AnimatableBody3D.new()
	ab.name = "AHTSHullCollider"
	ab.sync_to_physics = false
	ab.collision_layer = 1
	ab.collision_mask = 0
	var col := CollisionShape3D.new()
	var shp := BoxShape3D.new()
	shp.size = Vector3(HULL_BEAM, 8.8, HULL_LENGTH)
	col.shape = shp
	col.position = Vector3(0.0, 2.4, 0.0)
	ab.add_child(col)
	_hull_pivot.add_child(ab)

	# CurvedWakeTrail active strictly while patrolling / responding & camera < 520m (0 DC on station/far!)
	_wake = CurvedWakeTrail.new()
	_wake.name = "AHTS_CurvedWake"
	_wake.set_meta("no_batch", true)
	_wake.configure(6.2, 15.8, 3.2, 14.0)
	_wake.set_visibility_range(520.0)
	add_child(_wake)


# ==============================================================================
# 1-DC PROCEDURAL LIVERY ATLAS ("PVS TRUONG SA-05" + VIETNAM FLAG, vis_end = 1400m)
# ==============================================================================
func _build_livery_atlas_mesh() -> void:
	var img := Image.create(1024, 512, false, Image.FORMAT_RGBA8)
	img.fill(Color(0.0, 0.0, 0.0, 0.0))

	var c_white := Color(0.96, 0.97, 0.96, 1.0)
	var c_gold  := Color(0.98, 0.84, 0.12, 1.0)
	var c_red   := Color(0.84, 0.10, 0.12, 1.0)

	_img_draw_text_bold(img, "PVS TRƯỜNG SA-05", 92.0, 52.0, 46.0, 90.0, 12.5, 13.5, c_white)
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

	var side_x := 7.60
	# Port & Starboard "PVS TRƯỜNG SA-05" on high-vis orange aft bulwark flank (Z[-4..+16], Y[4.10..5.30])
	_st_quad_uv(st,
		Vector3(-side_x, 5.28, -4.0), Vector3(-side_x, 5.28, 16.0),
		Vector3(-side_x, 4.02, 16.0), Vector3(-side_x, 4.02, -4.0),
		Vector2(uv_name_0.x, uv_name_0.y), Vector2(uv_name_1.x, uv_name_0.y),
		Vector2(uv_name_1.x, uv_name_1.y), Vector2(uv_name_0.x, uv_name_1.y))
	_st_quad_uv(st,
		Vector3(side_x, 5.28, 16.0), Vector3(side_x, 5.28, -4.0),
		Vector3(side_x, 4.02, -4.0), Vector3(side_x, 4.02, 16.0),
		Vector2(uv_name_0.x, uv_name_0.y), Vector2(uv_name_1.x, uv_name_0.y),
		Vector2(uv_name_1.x, uv_name_1.y), Vector2(uv_name_0.x, uv_name_1.y))

	# Port & Starboard "PETROVIETNAM" cleanly framed in unobstructed navy fender gap Y[1.25..2.35] (zero fender strike-through!)
	_st_quad_uv(st,
		Vector3(-side_x, 2.35,  2.0), Vector3(-side_x, 2.35, 22.0),
		Vector3(-side_x, 1.25, 22.0), Vector3(-side_x, 1.25,  2.0),
		Vector2(uv_pv_0.x, uv_pv_0.y), Vector2(uv_pv_1.x, uv_pv_0.y),
		Vector2(uv_pv_1.x, uv_pv_1.y), Vector2(uv_pv_0.x, uv_pv_1.y))
	_st_quad_uv(st,
		Vector3(side_x, 2.35, 22.0), Vector3(side_x, 2.35,  2.0),
		Vector3(side_x, 1.25,  2.0), Vector3(side_x, 1.25, 22.0),
		Vector2(uv_pv_0.x, uv_pv_0.y), Vector2(uv_pv_1.x, uv_pv_0.y),
		Vector2(uv_pv_1.x, uv_pv_1.y), Vector2(uv_pv_0.x, uv_pv_1.y))

	# Stern Transom (+Z = 34.08) "PVS TRƯỜNG SA-05" neatly below giant stern roller
	_st_quad_uv(st,
		Vector3(-4.8, 2.25, 34.08), Vector3( 4.8, 2.25, 34.08),
		Vector3( 4.8, 1.40, 34.08), Vector3(-4.8, 1.40, 34.08),
		Vector2(uv_name_0.x, uv_name_0.y), Vector2(uv_name_1.x, uv_name_0.y),
		Vector2(uv_name_1.x, uv_name_1.y), Vector2(uv_name_0.x, uv_name_1.y))

	# Vietnam National Flag on BOTH Tall Funnels (X = +/-5.96, Z[-8.0..-5.6], Y[13.4..15.0])
	_st_quad_uv(st,
		Vector3(-5.96, 15.02, -8.0), Vector3(-5.96, 15.02, -5.6),
		Vector3(-5.96, 13.42, -5.6), Vector3(-5.96, 13.42, -8.0),
		Vector2(uv_flag_0.x, uv_flag_0.y), Vector2(uv_flag_1.x, uv_flag_0.y),
		Vector2(uv_flag_1.x, uv_flag_1.y), Vector2(uv_flag_0.x, uv_flag_1.y))
	_st_quad_uv(st,
		Vector3(5.96, 15.02, -5.6), Vector3(5.96, 15.02, -8.0),
		Vector3(5.96, 13.42, -8.0), Vector3(5.96, 13.42, -5.6),
		Vector2(uv_flag_0.x, uv_flag_0.y), Vector2(uv_flag_1.x, uv_flag_0.y),
		Vector2(uv_flag_1.x, uv_flag_1.y), Vector2(uv_flag_0.x, uv_flag_1.y))

	var liv_mesh := st.commit()
	if liv_mesh != null and liv_mesh.get_surface_count() > 0:
		liv_mesh.surface_set_material(0, _livery_mat)

	var liv_mi := MeshInstance3D.new()
	liv_mi.name = "AHTS_LiveryAtlas"
	liv_mi.set_meta("no_batch", true)
	liv_mi.mesh = liv_mesh
	liv_mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	liv_mi.visibility_range_end = DETAIL_VIS_END
	liv_mi.visibility_range_fade_mode = GeometryInstance3D.VISIBILITY_RANGE_FADE_DISABLED
	_hull_pivot.add_child(liv_mi)
	_mesh_refs.append(liv_mi)


# ==============================================================================
# TWIN TRANSLUCENT CURVED-MESH FiFi-1 WATER JETS (1 DC, 0 PARTICLES, 0 ALLOC!)
# ==============================================================================
func _build_fifi_water_jets() -> void:
	_fifi_jets_pivot = Node3D.new()
	_fifi_jets_pivot.name = "AHTSFiFiJetsPivot"
	# Exact tip of twin elevated yellow FiFi-1 nozzles (X = +/-4.90, Y = 18.48m, Z = -8.58m -> clears bridge roof 16.69m cleanly!)
	_fifi_jets_pivot.position = Vector3(0.0, 18.48, -8.58)
	_fifi_jets_pivot.visible = false
	_hull_pivot.add_child(_fifi_jets_pivot)

	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)

	# Build 2 parabolic tapered hollow aerated water streams (Port X=-4.90 & Stbd X=+4.90)
	# arching gracefully across ~104m forward (-Z) onto DAI HUNG-TS upper decks!
	const SEGS := 18
	const RING := 8
	for side_x: float in [-4.90, 4.90]:
		var pts: Array[Vector3] = []
		var rads: Array[float] = []
		var cols: Array[Color] = []
		for i in range(SEGS + 1):
			var u := float(i) / float(SEGS)
			# Converge twin streams gently toward rig center while arching up +22m then dropping onto rig
			var px := lerpf(side_x, side_x * 0.22, u)
			var py := 24.5 * sin(u * PI * 0.90) - 2.5 * u * u
			var pz := -u * FIFI_NOMINAL_RANGE_M
			pts.append(Vector3(px, py, pz))
			# Expands from crisp high-pressure nozzle (0.18m) into wide billowing foam plume (2.6m)
			rads.append(lerpf(0.18, 2.65, pow(u, 1.35)))
			var alpha := lerpf(0.78, 0.06, pow(u, 1.65))
			cols.append(Color(0.86, 0.96, 1.00, alpha))

		var rings: Array[Array] = []
		for i in range(pts.size()):
			var tang := (pts[1] - pts[0]).normalized() if i == 0 else ((pts[i] - pts[i - 1]).normalized() if i == pts.size() - 1 else (pts[i + 1] - pts[i - 1]).normalized())
			var side := tang.cross(Vector3.UP).normalized()
			if side.length_squared() < 0.001:
				side = Vector3.RIGHT
			var ortho := side.cross(tang).normalized()
			var r_cur: float = rads[i]
			var ring: Array[Vector3] = []
			for r in range(RING):
				var ang := (float(r) / float(RING)) * TAU
				ring.append(pts[i] + (side * cos(ang) + ortho * sin(ang)) * r_cur)
			rings.append(ring)

		for i in range(SEGS):
			var r0: Array = rings[i]
			var r1: Array = rings[i + 1]
			var c0: Color = cols[i]
			var c1: Color = cols[i + 1]
			for r in range(RING):
				var rn := (r + 1) % RING
				var p00 := r0[r] as Vector3
				var p01 := r0[rn] as Vector3
				var p10 := r1[r] as Vector3
				var p11 := r1[rn] as Vector3
				st.set_color(c0); st.add_vertex(p00)
				st.set_color(c0); st.add_vertex(p01)
				st.set_color(c1); st.add_vertex(p11)
				st.set_color(c0); st.add_vertex(p00)
				st.set_color(c1); st.add_vertex(p11)
				st.set_color(c1); st.add_vertex(p10)

	_fifi_mat = StandardMaterial3D.new()
	_fifi_mat.vertex_color_use_as_albedo = true
	_fifi_mat.albedo_color = Color.WHITE
	_fifi_mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	_fifi_mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	_fifi_mat.cull_mode = BaseMaterial3D.CULL_DISABLED
	_fifi_mat.depth_draw_mode = BaseMaterial3D.DEPTH_DRAW_DISABLED

	var fifi_mesh := st.commit()
	if fifi_mesh != null and fifi_mesh.get_surface_count() > 0:
		fifi_mesh.surface_set_material(0, _fifi_mat)

	_fifi_jets_mi = MeshInstance3D.new()
	_fifi_jets_mi.name = "AHTS_FiFiWaterJets"
	_fifi_jets_mi.set_meta("no_batch", true)
	_fifi_jets_mi.mesh = fifi_mesh
	_fifi_jets_mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	_fifi_jets_mi.visibility_range_end = DETAIL_VIS_END
	_fifi_jets_mi.visibility_range_fade_mode = GeometryInstance3D.VISIBILITY_RANGE_FADE_DISABLED
	_fifi_jets_mi.visible = false
	_fifi_jets_pivot.add_child(_fifi_jets_mi)
	_mesh_refs.append(_fifi_jets_mi)


# ==============================================================================
# SURFACE TOOL & IMAGE RASTER HELPERS (PURE CPU)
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


func _add_railing_run(st: SurfaceTool, pts: Array[Vector3], height: float, col: Color, stanchion_step: float = 3.2) -> void:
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
		"5":
			segs = [[0.96, 0.0, 0.06, 0.0], [0.06, 0.0, 0.06, 0.46], [0.06, 0.46, 0.80, 0.46], [0.80, 0.46, 1.0, 0.60],
				[1.0, 0.60, 1.0, 0.84], [1.0, 0.84, 0.80, 1.0], [0.80, 1.0, 0.04, 1.0]]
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
