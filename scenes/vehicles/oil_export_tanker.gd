extends Node3D
class_name OilExportTanker

## V14.0.0 Autonomous Crude Export Shuttle Tanker "PVTRANS TRUONG SA"
## Dimensions: 105.0m x 18.5m (bow -Z, stern +Z), exterior-only Aframax/Shuttle silhouette
## with bulbous bow, dark navy topsides, red bottom, brick-red cargo deck, cargo piping &
## bow loading manifold (BLS), 4-tier dark-glass superstructure with bridge wings, orange-blue
## PetroVietnam funnel with Vietnam flag, stern free-fall lifeboat & 1-DC procedural livery atlas.
##
## Autonomous FSM wired to OilGasManager:
## - STANDBY_HOLD: slow holding loiter SE of oilfield around ~(1180, 0, 3260)
## - APPROACHING_FSO: on fso_export_started / fso_export_active, steams in & lines up ~75m astern
##   of FSO Truong Sa-01 using fso.get_stern_tandem_point()
## - TANDEM_LOADING: holds station astern of FSO, deploys floating hawser & orange export hose
##   connecting FSO stern to PVTrans bow loading manifold, smoothly sinks draft as crude loads
## - DEPARTING: retracts hawser/hose once export completes and steams back to SE standby zone
##
## Metal iOS 30/60 FPS Guardrails (<= 6 DC max, 0 DC > 2400m, 0 CPU sleep > 2400m):
## - cast_shadow = OFF on all meshes, 0 dynamic lights, VISIBILITY_RANGE_FADE_DISABLED,
##   gentle OceanPhysics pitch/roll/heave strictly < 2200m, 0 heap allocs in _process,
##   clean _exit_tree() teardown (0 ObjectDB leaks).

const TANKER_NAME: String = "PVTRANS TRƯỜNG SA"
const FOOTPRINT_ID: String = "oil_export_tanker"

const HULL_LENGTH: float = 105.0
const HULL_HALF_LEN: float = 52.5
const HULL_BEAM: float = 18.5
const HULL_HALF_BEAM: float = 9.25

const STATE_STANDBY_HOLD: String = "STANDBY_HOLD"
const STATE_APPROACHING_FSO: String = "APPROACHING_FSO"
const STATE_TANDEM_LOADING: String = "TANDEM_LOADING"
const STATE_DEPARTING: String = "DEPARTING"

const STANDBY_SPAWN_XZ := Vector2(1180.0, 3260.0)
const STANDBY_CENTER_XZ := Vector2(1100.0, 3210.0)
const STANDBY_RX: float = 115.0
const STANDBY_RZ: float = 85.0
const FALLBACK_FSO_POS := Vector3(550.0, 0.0, 2710.0)
const FALLBACK_FSO_YAW: float = 0.28
const TANDEM_GAP_M: float = 75.0 # Bow-to-FSO-stern hawser separation

const LOITER_SPEED_MPS: float = 4.8
const APPROACH_MAX_SPEED_MPS: float = 12.0 # Realistic ~23 kn shuttle tanker approach speed
const DEPART_SPEED_MPS: float = 11.5
const TURN_RATE_RAD: float = 0.42
const STERN_WAKE_Z: float = 51.0
const MIN_LOADING_DWELL_SEC: float = 15.0
const RIG_DEPLOY_SEC: float = 2.5
const RIG_RETRACT_SEC: float = 3.0

const MACRO_VIS_END: float = 2400.0
const DETAIL_VIS_END: float = 1600.0
const BUOY_ACTIVE_DIST_SQ: float = 2200.0 * 2200.0
const SLEEP_DIST_SQ: float = 2400.0 * 2400.0
const WAKE_MAX_DIST_SQ: float = 520.0 * 520.0

const DRAFT_BALLAST_Y: float = 1.15
const DRAFT_LADEN_Y: float = -1.05
const BOW_MANIFOLD_LOCAL := Vector3(0.0, 5.85, -51.4)

var _hull_pivot: Node3D = null
var _tandem_rig_mi: MeshInstance3D = null
var _wake: CurvedWakeTrail = null
var _livery_mat: StandardMaterial3D = null
var _livery_tex: ImageTexture = null
var _mesh_refs: Array[MeshInstance3D] = []

var _fso_node: Node3D = null
var _game_state: Node = null
var _ocean_physics: Node = null
var _oil_mgr: Node = null
var _sig_start_connected: bool = false
var _sig_finish_connected: bool = false
var _footprint_registered: bool = false

var _state: String = STATE_STANDBY_HOLD
var _pos_xz: Vector2 = STANDBY_SPAWN_XZ
var _yaw: float = 2.15
var _speed_mps: float = LOITER_SPEED_MPS
var _orbit_angle: float = 0.56
var _load_progress: float = 0.0
var _loading_elapsed: float = 0.0
var _export_finished_flag: bool = false
var _depart_clear_timer: float = 0.0
var _rig_deploy_t: float = 0.0

var _anim_t: float = 0.0
var _far_accum: float = 0.0
var _cur_draft_y: float = DRAFT_BALLAST_Y
var _heave_y: float = 0.0
var _pitch_rad: float = 0.0
var _roll_rad: float = 0.0
var _prev_yaw: float = 2.15
var _yaw_rate_smooth: float = 0.0


func _ready() -> void:
	add_to_group("oil_export_tanker")
	set_meta("no_batch", true)

	_game_state = get_node_or_null("/root/GameState")
	_ocean_physics = get_node_or_null("/root/OceanPhysics")
	_oil_mgr = get_node_or_null("/root/OilGasManager")

	if _oil_mgr != null and is_instance_valid(_oil_mgr):
		if _oil_mgr.has_method("register_export_tanker"):
			_oil_mgr.call("register_export_tanker", true)
		if _oil_mgr.has_signal("fso_export_started") and not _oil_mgr.is_connected("fso_export_started", _on_fso_export_started):
			_oil_mgr.connect("fso_export_started", _on_fso_export_started)
			_sig_start_connected = true
		if _oil_mgr.has_signal("fso_export_finished") and not _oil_mgr.is_connected("fso_export_finished", _on_fso_export_finished):
			_oil_mgr.connect("fso_export_finished", _on_fso_export_finished)
			_sig_finish_connected = true

	if _fso_node == null:
		var tree := get_tree()
		if tree != null:
			var fso_found := tree.get_first_node_in_group("fso_tanker")
			if fso_found is Node3D:
				_fso_node = fso_found as Node3D

	_build_tanker_model()
	_build_livery_atlas_mesh()
	_build_tandem_transfer_rig()

	if _is_export_active():
		_begin_or_resume_export()

	_apply_transform(0.016, true)


func _exit_tree() -> void:
	if _oil_mgr != null and is_instance_valid(_oil_mgr):
		if _oil_mgr.has_method("register_export_tanker"):
			_oil_mgr.call("register_export_tanker", false)
		if _sig_start_connected and _oil_mgr.has_signal("fso_export_started") and _oil_mgr.is_connected("fso_export_started", _on_fso_export_started):
			_oil_mgr.disconnect("fso_export_started", _on_fso_export_started)
		if _sig_finish_connected and _oil_mgr.has_signal("fso_export_finished") and _oil_mgr.is_connected("fso_export_finished", _on_fso_export_finished):
			_oil_mgr.disconnect("fso_export_finished", _on_fso_export_finished)
	_sig_start_connected = false
	_sig_finish_connected = false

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
	_tandem_rig_mi = null

	if _wake != null and is_instance_valid(_wake):
		_wake.clear_trail()
	_wake = null
	_hull_pivot = null
	_fso_node = null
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

	var export_live := _is_export_active()
	if export_live and (_state == STATE_STANDBY_HOLD or _state == STATE_DEPARTING):
		_begin_or_resume_export()

	var hidden_in_tree := not is_visible_in_tree()
	var dist_sq := INF
	if not hidden_in_tree:
		var vp := get_viewport()
		var cam: Camera3D = vp.get_camera_3d() if vp != null else null
		if cam != null and is_instance_valid(cam):
			var cam_xz := Vector2(cam.global_position.x, cam.global_position.z)
			dist_sq = cam_xz.distance_squared_to(_pos_xz)

	# Strict 0-CPU sleep when hidden/far (> 2400m) AND tanker is idle in STANDBY_HOLD!
	# When active (including indoors in SCADA room oil_gas_hq or hq_command), still step kinematic FSM
	# at 2 Hz (_far_accum) so PVTrans reaches FSO & calls notify_export_tanker_hooked(), skipping ocean wave visuals.
	if hidden_in_tree or dist_sq > SLEEP_DIST_SQ:
		if _wake != null and _wake.visible:
			_wake.clear_trail()
		if _tandem_rig_mi != null and _tandem_rig_mi.visible:
			_tandem_rig_mi.visible = false
		if _state == STATE_STANDBY_HOLD and not export_live:
			if _footprint_registered and _ocean_physics != null and _ocean_physics.has_method("unregister_ship_footprint"):
				_ocean_physics.unregister_ship_footprint(FOOTPRINT_ID)
				_footprint_registered = false
			return
		# Low-rate 2 Hz scalar catch-up while hidden indoors or far from oilfield
		_far_accum += minf(delta, 0.10)
		if _far_accum < 0.50:
			return
		var fdt := _far_accum
		_far_accum = 0.0
		_anim_t += fdt
		_step_fsm(fdt, export_live)
		_apply_transform(fdt, true)
		return

	_far_accum = 0.0
	var dt := minf(delta, 0.08)
	_anim_t += dt

	_step_fsm(dt, export_live)
	_apply_transform(dt, dist_sq > BUOY_ACTIVE_DIST_SQ)
	_update_tandem_rig()
	_update_wake_trail(dt, dist_sq)


# ==============================================================================
# PUBLIC API
# ==============================================================================
func bind_fso_node(fso: Node3D) -> void:
	_fso_node = fso


func get_world_pos() -> Vector3:
	if is_inside_tree():
		return global_position
	return Vector3(_pos_xz.x, _cur_draft_y + _heave_y, _pos_xz.y)


func get_state() -> String:
	return _state


func get_draw_call_estimate() -> Dictionary:
	return {
		"macro_dc": 1,   # ExportTanker_MacroHull (vis_end = 2400m)
		"detail_dc": 5,  # Details + LiveryAtlas + NavLights + TandemRig(loading) / Wake(moving) <= 6 DC max
	}


func reset_for_new_game() -> void:
	_state = STATE_STANDBY_HOLD
	_pos_xz = STANDBY_SPAWN_XZ
	_yaw = 2.15
	_prev_yaw = 2.15
	_yaw_rate_smooth = 0.0
	_speed_mps = LOITER_SPEED_MPS
	_orbit_angle = 0.56
	_load_progress = 0.0
	_loading_elapsed = 0.0
	_export_finished_flag = false
	_depart_clear_timer = 0.0
	_rig_deploy_t = 0.0
	_far_accum = 0.0
	_cur_draft_y = DRAFT_BALLAST_Y
	_heave_y = 0.0
	_pitch_rad = 0.0
	_roll_rad = 0.0
	if _tandem_rig_mi != null and is_instance_valid(_tandem_rig_mi):
		_tandem_rig_mi.visible = false
	if _wake != null and is_instance_valid(_wake):
		_wake.clear_trail()
	if _footprint_registered and _ocean_physics != null and is_instance_valid(_ocean_physics) and _ocean_physics.has_method("unregister_ship_footprint"):
		_ocean_physics.unregister_ship_footprint(FOOTPRINT_ID)
	_footprint_registered = false
	_apply_transform(0.016, true)


# ==============================================================================
# OIL GAS MANAGER SIGNALS & HELPERS
# ==============================================================================
func _on_fso_export_started(_barrels: float) -> void:
	_begin_or_resume_export()


func _on_fso_export_finished() -> void:
	_export_finished_flag = true


func _is_export_active() -> bool:
	if _oil_mgr == null or not is_instance_valid(_oil_mgr):
		return false
	return bool(_oil_mgr.get("fso_export_active")) or bool(_oil_mgr.get("fso_offloading"))


func _is_awaiting_tanker_hookup() -> bool:
	if _oil_mgr == null or not is_instance_valid(_oil_mgr):
		return true
	if _oil_mgr.has_method("is_awaiting_tanker_hookup"):
		return bool(_oil_mgr.call("is_awaiting_tanker_hookup"))
	return true


func _begin_or_resume_export() -> void:
	_export_finished_flag = false
	if _state == STATE_TANDEM_LOADING:
		return
	# When loading a save that was already mid-offload (not awaiting hookup), snap cleanly onto FSO tandem station
	if _state == STATE_STANDBY_HOLD and not _is_awaiting_tanker_hookup():
		_snap_to_tandem_loading()
		return
	_load_progress = 0.0
	_loading_elapsed = 0.0
	_state = STATE_APPROACHING_FSO


func _snap_to_tandem_loading() -> void:
	var station_xz := _get_tandem_station_xz()
	var fso_yaw := _get_fso_yaw()
	_pos_xz = station_xz
	_yaw = fso_yaw
	_prev_yaw = fso_yaw
	_yaw_rate_smooth = 0.0
	_speed_mps = 0.0
	_export_finished_flag = false
	_loading_elapsed = MIN_LOADING_DWELL_SEC
	_rig_deploy_t = 1.0
	var vis_pct := 50.0
	if _oil_mgr != null and is_instance_valid(_oil_mgr):
		var vp_v: Variant = _oil_mgr.get("fso_visual_cargo_pct")
		if vp_v != null:
			vis_pct = clampf(float(vp_v), 0.0, 100.0)
	_load_progress = clampf(1.0 - vis_pct / 100.0, 0.0, 1.0)
	_state = STATE_TANDEM_LOADING
	_apply_transform(0.016, true)
	if is_visible_in_tree():
		_update_tandem_rig()


func _get_fso_stern_world() -> Vector3:
	if _fso_node == null or not is_instance_valid(_fso_node):
		var tree := get_tree()
		if tree != null:
			var found := tree.get_first_node_in_group("fso_tanker")
			if found is Node3D:
				_fso_node = found as Node3D
	if _fso_node != null and is_instance_valid(_fso_node) and _fso_node.has_method("get_stern_tandem_point"):
		return _fso_node.call("get_stern_tandem_point") as Vector3
	var stern_dir := Vector3(sin(FALLBACK_FSO_YAW), 0.0, cos(FALLBACK_FSO_YAW))
	return FALLBACK_FSO_POS + stern_dir * 57.2 + Vector3(0.0, 5.2, 0.0)


func _get_fso_yaw() -> float:
	if _fso_node != null and is_instance_valid(_fso_node):
		if _fso_node.has_method("get_fso_yaw"):
			return float(_fso_node.call("get_fso_yaw"))
		var vp_node := _fso_node.get_node_or_null("FSOVesselPivot") as Node3D
		if vp_node != null:
			return _fso_node.rotation.y + vp_node.rotation.y
		return _fso_node.rotation.y
	return FALLBACK_FSO_YAW


func _get_tandem_station_xz() -> Vector2:
	var stern_w := _get_fso_stern_world()
	var fso_yaw := _get_fso_yaw()
	var stern_dir_xz := Vector2(sin(fso_yaw), cos(fso_yaw))
	return Vector2(stern_w.x, stern_w.z) + stern_dir_xz * (TANDEM_GAP_M + HULL_HALF_LEN)


# ==============================================================================
# AUTONOMOUS SHUTTLE TANKER FSM (ZERO ALLOC!)
# ==============================================================================
func _step_fsm(dt: float, export_live: bool) -> void:
	var fso_yaw := _get_fso_yaw()
	match _state:
		STATE_STANDBY_HOLD:
			_rig_deploy_t = move_toward(_rig_deploy_t, 0.0, dt / RIG_RETRACT_SEC)
			# Smooth elliptical holding pattern SE of oilfield around ~(1180, 0, 3260)
			_orbit_angle = wrapf(_orbit_angle + dt * 0.044, -PI, PI)
			var target_xz := Vector2(
				STANDBY_CENTER_XZ.x + cos(_orbit_angle) * STANDBY_RX,
				STANDBY_CENTER_XZ.y + sin(_orbit_angle) * STANDBY_RZ
			)
			var to_t := target_xz - _pos_xz
			var dist := to_t.length()
			if dist > 0.5:
				var desired_yaw := atan2(-to_t.x, -to_t.y)
				_yaw = _step_angle(_yaw, desired_yaw, TURN_RATE_RAD * dt)
			_speed_mps = move_toward(_speed_mps, LOITER_SPEED_MPS, 1.5 * dt)
			var fwd := Vector2(-sin(_yaw), -cos(_yaw))
			_pos_xz += fwd * (_speed_mps * dt)
			_load_progress = move_toward(_load_progress, 0.0, dt * 0.12)

		STATE_APPROACHING_FSO:
			_rig_deploy_t = move_toward(_rig_deploy_t, 0.0, dt / RIG_RETRACT_SEC)
			if not export_live or _export_finished_flag:
				_depart_clear_timer = 0.0
				_state = STATE_DEPARTING
				return
			var station_xz := _get_tandem_station_xz()
			var to_st := station_xz - _pos_xz
			var dist := to_st.length()
			if dist <= 10.0:
				_pos_xz = _pos_xz.move_toward(station_xz, dt * 6.0)
				_yaw = _step_angle(_yaw, fso_yaw, 1.05 * dt)
				_speed_mps = move_toward(_speed_mps, 0.0, 6.5 * dt)
				var yaw_err := absf(wrapf(fso_yaw - _yaw, -PI, PI))
				if dist <= 4.5 and yaw_err <= 0.16:
					_pos_xz = station_xz
					_yaw = fso_yaw
					_speed_mps = 0.0
					_loading_elapsed = 0.0
					_load_progress = 0.0
					_export_finished_flag = false
					_state = STATE_TANDEM_LOADING
					if _oil_mgr != null and is_instance_valid(_oil_mgr) and _oil_mgr.has_method("notify_export_tanker_hooked"):
						_oil_mgr.call("notify_export_tanker_hooked")
					return
				return

			var approach_yaw := atan2(-to_st.x, -to_st.y)
			var bear_err := absf(wrapf(approach_yaw - _yaw, -PI, PI))
			_yaw = _step_angle(_yaw, approach_yaw, 0.75 * dt)
			var desired_spd := APPROACH_MAX_SPEED_MPS
			if dist < 110.0:
				desired_spd = lerpf(3.2, APPROACH_MAX_SPEED_MPS, smoothstep(10.0, 110.0, dist))
			if bear_err > 0.55:
				desired_spd *= 0.45
			_speed_mps = move_toward(_speed_mps, desired_spd, 2.8 * dt)
			var fwd := Vector2(-sin(_yaw), -cos(_yaw))
			_pos_xz += fwd * (_speed_mps * dt)
			if _ocean_physics != null and is_instance_valid(_ocean_physics) and _ocean_physics.has_method("push_out_other_ships"):
				_pos_xz = _ocean_physics.push_out_other_ships(FOOTPRINT_ID, _pos_xz, HULL_HALF_BEAM)

		STATE_TANDEM_LOADING:
			_rig_deploy_t = move_toward(_rig_deploy_t, 1.0, dt / RIG_DEPLOY_SEC)
			var station_xz := _get_tandem_station_xz()
			_pos_xz = _pos_xz.move_toward(station_xz, dt * 1.5)
			_yaw = _step_angle(_yaw, fso_yaw, 0.45 * dt)
			_speed_mps = move_toward(_speed_mps, 0.0, 3.0 * dt)
			_loading_elapsed += dt
			# Smoothly sink draft in sync with OilGasManager's 38s FSO cargo drain
			_load_progress = clampf(_load_progress + dt * (1.0 / 38.0), 0.0, 1.0)
			if (_export_finished_flag or not export_live) and _loading_elapsed >= MIN_LOADING_DWELL_SEC:
				_depart_clear_timer = 0.0
				_state = STATE_DEPARTING
			elif _loading_elapsed >= 55.0:
				_depart_clear_timer = 0.0
				_state = STATE_DEPARTING

		STATE_DEPARTING:
			_depart_clear_timer += dt
			_rig_deploy_t = move_toward(_rig_deploy_t, 0.0, dt / RIG_RETRACT_SEC)
			# Wait cleanly while floating hawser & export hose retract smoothly before swinging SE
			if _rig_deploy_t > 0.12:
				_speed_mps = move_toward(_speed_mps, 0.0, 2.5 * dt)
				return
			var to_hold := STANDBY_SPAWN_XZ - _pos_xz
			var dist := to_hold.length()
			if dist <= 55.0:
				_orbit_angle = atan2((_pos_xz.y - STANDBY_CENTER_XZ.y) / STANDBY_RZ, (_pos_xz.x - STANDBY_CENTER_XZ.x) / STANDBY_RX)
				_state = STATE_STANDBY_HOLD
				return
			var desired_yaw := atan2(-to_hold.x, -to_hold.y)
			_yaw = _step_angle(_yaw, desired_yaw, 0.42 * dt)
			var desired_spd := lerpf(2.5, DEPART_SPEED_MPS, clampf((_depart_clear_timer - RIG_RETRACT_SEC) / 4.5, 0.0, 1.0))
			_speed_mps = move_toward(_speed_mps, desired_spd, 2.0 * dt)
			var fwd := Vector2(-sin(_yaw), -cos(_yaw))
			_pos_xz += fwd * (_speed_mps * dt)
			if _ocean_physics != null and is_instance_valid(_ocean_physics) and _ocean_physics.has_method("push_out_other_ships"):
				_pos_xz = _ocean_physics.push_out_other_ships(FOOTPRINT_ID, _pos_xz, HULL_HALF_BEAM)


# ==============================================================================
# BUOYANCY, DYNAMIC DRAFT, TANDEM HOSE/HAWSER & WAKE (ZERO ALLOC!)
# ==============================================================================
func _apply_transform(dt: float, skip_buoyancy: bool) -> void:
	if _hull_pivot == null:
		return

	var target_draft := lerpf(DRAFT_BALLAST_Y, DRAFT_LADEN_Y, _load_progress)
	_cur_draft_y = target_draft if skip_buoyancy else lerpf(_cur_draft_y, target_draft, clampf(dt * 1.2, 0.0, 1.0))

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
		var raw_yr := clampf(yaw_diff / maxf(dt, 0.001), -0.50, 0.50) if absf(yaw_diff) < 0.50 else 0.0
		_yaw_rate_smooth = lerpf(_yaw_rate_smooth, raw_yr, clampf(dt * 4.0, 0.0, 1.0))
		_prev_yaw = _yaw
		var b4: Vector4 = _ocean_physics.sample_vessel_buoyancy_4pt(_pos_xz, fwd2, right2, 42.0, 8.5)
		var alpha := clampf(dt * 1.8, 0.0, 1.0)
		_heave_y = lerpf(_heave_y, b4.x * 0.52, alpha)
		_pitch_rad = lerpf(_pitch_rad, clampf(b4.y * 0.36, -0.06, 0.06), alpha)
		_roll_rad = lerpf(_roll_rad, clampf(b4.z * 0.42, -0.08, 0.08), alpha)

	position = Vector3(_pos_xz.x, _cur_draft_y + _heave_y, _pos_xz.y)
	rotation = Vector3(0.0, _yaw, 0.0)
	_hull_pivot.rotation = Vector3(_pitch_rad, 0.0, _roll_rad)


func _update_tandem_rig() -> void:
	if _tandem_rig_mi == null:
		return
	if _rig_deploy_t <= 0.01:
		if _tandem_rig_mi.visible:
			_tandem_rig_mi.visible = false
		return

	if not _tandem_rig_mi.visible:
		_tandem_rig_mi.visible = true
	var bow_w := _hull_pivot.to_global(BOW_MANIFOLD_LOCAL) if is_inside_tree() else (Vector3(_pos_xz.x, _cur_draft_y + 5.85, _pos_xz.y) + Vector3(-sin(_yaw), 0.0, -cos(_yaw)) * 51.4)
	var fso_w := _get_fso_stern_world()
	var diff := fso_w - bow_w
	var dist := diff.length()
	if dist < 1.0:
		return
	var z_axis := -(diff / dist)
	var x_axis := Vector3.UP.cross(z_axis).normalized()
	if x_axis.length_squared() < 0.001:
		x_axis = Vector3.RIGHT
	var y_axis := z_axis.cross(x_axis).normalized()
	var scale_z := clampf(dist / TANDEM_GAP_M, 0.25, 2.5) * _rig_deploy_t
	_tandem_rig_mi.global_transform = Transform3D(Basis(x_axis, y_axis, z_axis * scale_z), bow_w)


func _update_wake_trail(dt: float, dist_sq: float) -> void:
	if _wake == null or not is_instance_valid(_wake):
		return
	var moving := (_state != STATE_TANDEM_LOADING) and _speed_mps > 1.2 and dist_sq < WAKE_MAX_DIST_SQ
	if not moving:
		if _wake.visible:
			_wake.clear_trail()
		return
	var fwd2 := Vector2(-sin(_yaw), -cos(_yaw))
	var right2 := Vector2(cos(_yaw), -sin(_yaw))
	var stern_xz := Vector2(_pos_xz.x - fwd2.x * STERN_WAKE_Z, _pos_xz.y - fwd2.y * STERN_WAKE_Z)
	var drift_est := clampf(-_yaw_rate_smooth * 1.1, -0.22, 0.22)
	var thr_abs := clampf(_speed_mps / DEPART_SPEED_MPS, 0.25, 1.0)
	_wake.update_trail(dt, stern_xz, fwd2, right2, _speed_mps, drift_est, thr_abs, true)


static func _step_angle(from_ang: float, to_ang: float, max_step: float) -> float:
	var diff := wrapf(to_ang - from_ang, -PI, PI)
	if absf(diff) <= max_step:
		return to_ang
	return from_ang + signf(diff) * max_step


# ==============================================================================
# 105m x 18.5m SHUTTLE TANKER MODEL BUILDER (<= 6 DC, 0 LIGHTS, cast_shadow = OFF)
# ==============================================================================
func _build_tanker_model() -> void:
	_hull_pivot = Node3D.new()
	_hull_pivot.name = "ExportTankerHullPivot"
	_hull_pivot.rotation_order = EULER_ORDER_YXZ
	add_child(_hull_pivot)

	var st_macro := SurfaceTool.new()
	st_macro.begin(Mesh.PRIMITIVE_TRIANGLES)

	var st_detail := SurfaceTool.new()
	st_detail.begin(Mesh.PRIMITIVE_TRIANGLES)

	var st_nav := SurfaceTool.new()
	st_nav.begin(Mesh.PRIMITIVE_TRIANGLES)

	var c_hull_red   := Color(0.52, 0.13, 0.10) # Red anti-fouling lower hull
	var c_hull_navy  := Color(0.08, 0.16, 0.30) # Deep Aframax navy topsides
	var c_white      := Color(0.91, 0.92, 0.91) # Superstructure, railings & waterline band
	var c_shade      := Color(0.80, 0.82, 0.84) # Wing braces & stair treads
	var c_deck_brick := Color(0.55, 0.21, 0.14) # Brick-red cargo deck
	var c_tank_red   := Color(0.62, 0.25, 0.16) # Tank hatches & deck trunking
	var c_win_frame  := Color(0.13, 0.16, 0.20) # Bridge & cabin window frames
	var c_glass      := Color(0.08, 0.19, 0.30) # Dark blue-grey bridge glass
	var c_pv_blue    := Color(0.09, 0.25, 0.52) # PetroVietnam funnel blue base
	var c_pv_orange  := Color(0.94, 0.41, 0.08) # PetroVietnam funnel vivid orange upper
	var c_pv_yel     := Color(0.95, 0.78, 0.12) # BLS manifold, crude pipes & accents
	var c_steel_dk   := Color(0.16, 0.19, 0.23) # Funnel cap, windlass, manifold skid
	var c_pipe_silv  := Color(0.72, 0.76, 0.80) # Catwalk & deck pipe runs
	var c_lifeboat   := Color(0.96, 0.34, 0.06) # Stern free-fall lifeboat
	var c_nav_red    := Color(1.00, 0.16, 0.12)
	var c_nav_grn    := Color(0.14, 1.00, 0.44)
	var c_nav_wht    := Color(1.00, 0.98, 0.86)
	var c_nav_amb    := Color(1.00, 0.78, 0.16)

	# --------------------------------------------------------------------------
	# 1. 18-STATION SMOOTH LOFTED AFRAMAX / SHUTTLE TANKER HULL (105m x 18.5m)
	#    Each station: [z, half_keel, half_bilge, half_wl, half_deck, deck_y]
	# --------------------------------------------------------------------------
	var stations: Array[Array] = [
		[-52.50, 0.06, 0.12, 0.22, 0.44, 6.30], # Flared shuttle bow stem
		[-50.40, 0.22, 0.78, 1.50, 2.85, 6.18],
		[-47.60, 0.72, 2.00, 3.30, 5.05, 5.95],
		[-44.00, 1.70, 3.70, 5.25, 6.95, 5.60],
		[-39.60, 3.20, 5.65, 7.15, 8.35, 5.05], # Forecastle sheer sweep
		[-35.00, 5.05, 7.45, 8.55, 9.05, 4.45],
		[-30.00, 6.50, 8.55, 9.15, 9.25, 4.25], # Parallel midbody begins
		[-20.00, 7.10, 8.95, 9.25, 9.25, 4.25],
		[ -8.00, 7.15, 9.00, 9.25, 9.25, 4.25],
		[  4.00, 7.15, 9.00, 9.25, 9.25, 4.25],
		[ 16.00, 7.05, 8.92, 9.25, 9.25, 4.25],
		[ 27.00, 6.60, 8.65, 9.15, 9.25, 4.25], # Aft shoulder
		[ 34.00, 5.45, 7.80, 8.70, 9.00, 4.28],
		[ 40.00, 4.00, 6.45, 7.90, 8.55, 4.30],
		[ 45.50, 2.45, 4.65, 6.65, 7.80, 4.34],
		[ 49.50, 1.25, 2.95, 5.15, 6.75, 4.38],
		[ 52.50, 0.55, 1.50, 3.40, 5.40, 4.40], # Cruiser transom stern
	]

	var y_keel := -6.20
	var y_bilge := -3.70
	var y_red_top := 0.25
	var y_boot_top := 0.60

	for i in range(stations.size() - 1):
		var s0: Array = stations[i]
		var s1: Array = stations[i + 1]
		var z0: float = s0[0]; var bk0: float = s0[1]; var bb0: float = s0[2]; var bw0: float = s0[3]; var bd0: float = s0[4]; var dy0: float = s0[5]
		var z1: float = s1[0]; var bk1: float = s1[1]; var bb1: float = s1[2]; var bw1: float = s1[3]; var bd1: float = s1[4]; var dy1: float = s1[5]

		var y_tr0 := dy0 - 0.28
		var y_tr1 := dy1 - 0.28
		var b_boot0 := lerpf(bw0, bd0, clampf((y_boot_top - y_red_top) / maxf(dy0 - y_red_top, 0.2), 0.0, 1.0))
		var b_boot1 := lerpf(bw1, bd1, clampf((y_boot_top - y_red_top) / maxf(dy1 - y_red_top, 0.2), 0.0, 1.0))
		var b_tr0 := lerpf(bw0, bd0, clampf((y_tr0 - y_red_top) / maxf(dy0 - y_red_top, 0.2), 0.0, 1.0))
		var b_tr1 := lerpf(bw1, bd1, clampf((y_tr1 - y_red_top) / maxf(dy1 - y_red_top, 0.2), 0.0, 1.0))

		_st_quad(st_macro, Vector3(-bk0, y_keel, z0), Vector3(-bk1, y_keel, z1), Vector3(bk1, y_keel, z1), Vector3(bk0, y_keel, z0), c_hull_red)

		# Starboard (+X) curved strakes
		_st_quad(st_macro, Vector3(bk1, y_keel, z1), Vector3(bb1, y_bilge, z1), Vector3(bb0, y_bilge, z0), Vector3(bk0, y_keel, z0), c_hull_red)
		_st_quad(st_macro, Vector3(bb1, y_bilge, z1), Vector3(bw1, y_red_top, z1), Vector3(bw0, y_red_top, z0), Vector3(bb0, y_bilge, z0), c_hull_red)
		_st_quad(st_macro, Vector3(bw1, y_red_top, z1), Vector3(b_boot1, y_boot_top, z1), Vector3(b_boot0, y_boot_top, z0), Vector3(bw0, y_red_top, z0), c_white)
		_st_quad(st_macro, Vector3(b_boot1, y_boot_top, z1), Vector3(b_tr1, y_tr1, z1), Vector3(b_tr0, y_tr0, z0), Vector3(b_boot0, y_boot_top, z0), c_hull_navy)
		_st_quad(st_macro, Vector3(b_tr1, y_tr1, z1), Vector3(bd1, dy1, z1), Vector3(bd0, dy0, z0), Vector3(b_tr0, y_tr0, z0), c_white)

		# Port (-X) curved strakes
		_st_quad(st_macro, Vector3(-bk0, y_keel, z0), Vector3(-bb0, y_bilge, z0), Vector3(-bb1, y_bilge, z1), Vector3(-bk1, y_keel, z1), c_hull_red)
		_st_quad(st_macro, Vector3(-bb0, y_bilge, z0), Vector3(-bw0, y_red_top, z0), Vector3(-bw1, y_red_top, z1), Vector3(-bb1, y_bilge, z1), c_hull_red)
		_st_quad(st_macro, Vector3(-bw0, y_red_top, z0), Vector3(-b_boot0, y_boot_top, z0), Vector3(-b_boot1, y_boot_top, z1), Vector3(-bw1, y_red_top, z1), c_white)
		_st_quad(st_macro, Vector3(-b_boot0, y_boot_top, z0), Vector3(-b_tr0, y_tr0, z0), Vector3(-b_tr1, y_tr1, z1), Vector3(-b_boot1, y_boot_top, z1), c_hull_navy)
		_st_quad(st_macro, Vector3(-b_tr0, y_tr0, z0), Vector3(-bd0, dy0, z0), Vector3(-bd1, dy1, z1), Vector3(-b_tr1, y_tr1, z1), c_white)

		# Brick-red main cargo deck
		_st_quad(st_macro, Vector3(-bd0, dy0, z0), Vector3(bd0, dy0, z0), Vector3(bd1, dy1, z1), Vector3(-bd1, dy1, z1), c_deck_brick)

		# Forecastle bulwark around bow
		if z1 <= -35.0:
			var bh := 1.15
			_st_quad(st_macro, Vector3(bd1, dy1, z1), Vector3(bd1, dy1 + bh, z1), Vector3(bd0, dy0 + bh, z0), Vector3(bd0, dy0, z0), c_hull_navy)
			_st_quad(st_macro, Vector3(bd0 - 0.14, dy0, z0), Vector3(bd0 - 0.14, dy0 + bh, z0), Vector3(bd1 - 0.14, dy1 + bh, z1), Vector3(bd1 - 0.14, dy1, z1), c_shade)
			_st_quad(st_macro, Vector3(-bd0, dy0, z0), Vector3(-bd0, dy0 + bh, z0), Vector3(-bd1, dy1 + bh, z1), Vector3(-bd1, dy1, z1), c_hull_navy)
			_st_quad(st_macro, Vector3(-bd1 + 0.14, dy1, z1), Vector3(-bd1 + 0.14, dy1 + bh, z1), Vector3(-bd0 + 0.14, dy0 + bh, z0), Vector3(-bd0 + 0.14, dy0, z0), c_shade)

	# Close bow stem + Protruding Red Bulbous Bow
	var sf: Array = stations[0]
	var fz: float = sf[0]; var fbk: float = sf[1]; var fbb: float = sf[2]; var fbw: float = sf[3]; var fbd: float = sf[4]; var fdy: float = sf[5]
	_st_quad(st_macro, Vector3(-fbk, y_keel, fz), Vector3(fbk, y_keel, fz), Vector3(fbb, y_bilge, fz), Vector3(-fbb, y_bilge, fz), c_hull_red)
	_st_quad(st_macro, Vector3(-fbb, y_bilge, fz), Vector3(fbb, y_bilge, fz), Vector3(fbw, y_red_top, fz), Vector3(-fbw, y_red_top, fz), c_hull_red)
	_st_quad(st_macro, Vector3(-fbw, y_red_top, fz), Vector3(fbw, y_red_top, fz), Vector3(fbd, fdy + 1.15, fz), Vector3(-fbd, fdy + 1.15, fz), c_hull_navy)
	_st_sphere(st_macro, Vector3(0.0, -3.10, -53.20), Vector3(1.90, 2.10, 2.80), c_hull_red, 12, 8)
	_st_cyl(st_macro, Vector3(0.0, -3.10, -50.80), 1.85, 2.00, 4.00, c_hull_red, 10, Vector3(PI * 0.5, 0.0, 0.0))

	# Close transom stern (+Z)
	var sl: Array = stations[stations.size() - 1]
	var lz: float = sl[0]; var lbk: float = sl[1]; var lbb: float = sl[2]; var lbw: float = sl[3]; var lbd: float = sl[4]; var ldy: float = sl[5]
	var lb_boot := lerpf(lbw, lbd, clampf((y_boot_top - y_red_top) / maxf(ldy - y_red_top, 0.2), 0.0, 1.0))
	var lb_tr := lerpf(lbw, lbd, clampf((ldy - 0.28 - y_red_top) / maxf(ldy - y_red_top, 0.2), 0.0, 1.0))
	_st_quad(st_macro, Vector3(-lbk, y_keel, lz), Vector3(-lbb, y_bilge, lz), Vector3(lbb, y_bilge, lz), Vector3(lbk, y_keel, lz), c_hull_red)
	_st_quad(st_macro, Vector3(-lbb, y_bilge, lz), Vector3(-lbw, y_red_top, lz), Vector3(lbw, y_red_top, lz), Vector3(lbb, y_bilge, lz), c_hull_red)
	_st_quad(st_macro, Vector3(-lbw, y_red_top, lz), Vector3(-lb_boot, y_boot_top, lz), Vector3(lb_boot, y_boot_top, lz), Vector3(lbw, y_red_top, lz), c_white)
	_st_quad(st_macro, Vector3(-lb_boot, y_boot_top, lz), Vector3(-lb_tr, ldy - 0.28, lz), Vector3(lb_tr, ldy - 0.28, lz), Vector3(lb_boot, y_boot_top, lz), c_hull_navy)
	_st_quad(st_macro, Vector3(-lb_tr, ldy - 0.28, lz), Vector3(-lbd, ldy, lz), Vector3(lbd, ldy, lz), Vector3(lb_tr, ldy - 0.28, lz), c_white)

	# --------------------------------------------------------------------------
	# 2. 4-TIER DARK-GLASS AFT SUPERSTRUCTURE + BRIDGE WINGS + ORANGE-BLUE FUNNEL
	# --------------------------------------------------------------------------
	# Tier 1: Main Deckhouse (Y = 4.25..7.25, Z[+27.5..+44.5])
	_st_box(st_macro, Vector3(0.0,  5.75, 36.0), Vector3(15.2, 3.00, 17.0), c_white)
	# Tier 2: Officer Deck (Y = 7.25..10.10, Z[+28.5..+43.0])
	_st_box(st_macro, Vector3(0.0,  8.68, 35.8), Vector3(13.8, 2.85, 14.5), c_white)
	# Tier 3: Captain Deck (Y = 10.10..12.90, Z[+29.5..+41.2])
	_st_box(st_macro, Vector3(0.0, 11.50, 35.4), Vector3(12.4, 2.80, 11.7), c_white)
	# Tier 4: Panoramic Bridge + 2 Cantilevered Bridge Wings (Y = 12.90..15.70, Z[+30.4..+37.0])
	_st_box(st_macro, Vector3(0.0, 14.30, 33.7), Vector3(13.6, 2.80, 6.6), c_white)
	_st_box(st_macro, Vector3(0.0, 15.80, 33.2), Vector3(14.2, 0.20, 7.6), c_shade)
	for sx: float in [-1.0, 1.0]:
		_st_box(st_macro, Vector3(sx * 8.40, 13.15, 32.8), Vector3(3.40, 0.44, 2.80), c_white)
		_st_box(st_macro, Vector3(sx * 10.05, 13.80, 32.8), Vector3(0.16, 1.05, 2.80), c_white)
		_st_box(st_macro, Vector3(sx * 8.40, 13.80, 31.48), Vector3(3.40, 1.05, 0.16), c_white)
		_st_beam(st_macro, Vector3(sx * 6.20, 11.45, 32.8), Vector3(sx * 9.60, 12.95, 32.8), 0.22, 0.22, c_shade)

	# Orange-Blue PetroVietnam Funnel Aft of Bridge (Z = +42.6, Y = 10.1..20.4m)
	_st_box(st_macro, Vector3(0.0, 12.80, 42.6), Vector3(3.70, 5.40, 5.20), c_pv_blue)
	_st_box(st_macro, Vector3(0.0, 17.20, 42.7), Vector3(3.55, 3.60, 4.95), c_pv_orange)
	_st_box(st_macro, Vector3(0.0, 19.45, 42.8), Vector3(3.60, 0.90, 5.00), c_steel_dk)
	_st_cyl(st_macro, Vector3(-0.75, 20.35, 42.9), 0.38, 0.42, 1.10, c_steel_dk, 8)
	_st_cyl(st_macro, Vector3( 0.75, 20.35, 42.9), 0.38, 0.42, 1.10, c_steel_dk, 8)
	# Corporate orange-blue stripe across front of Tier 3
	_st_box(st_macro, Vector3(0.0, 12.60, 29.44), Vector3(12.4, 0.32, 0.10), c_pv_orange)
	_st_box(st_macro, Vector3(0.0, 12.24, 29.44), Vector3(12.4, 0.30, 0.10), c_pv_blue)

	# --------------------------------------------------------------------------
	# 3. DETAILS: CARGO PIPING, BOW LOADING MANIFOLD, WINDOWS, LIFEBOAT, CRANE & RAILINGS
	# --------------------------------------------------------------------------
	# Framed Dark Glass Bridge & Superstructure Windows (4 tiers!)
	_add_framed_window_row(st_detail, Vector3(0.0, 14.50, 30.34), 12.2, 1.18, 8, Vector3(0, 0, -1), c_win_frame, c_glass)
	_add_framed_window_row(st_detail, Vector3(-6.84, 14.50, 33.70), 5.4, 1.18, 4, Vector3(-1, 0, 0), c_win_frame, c_glass)
	_add_framed_window_row(st_detail, Vector3( 6.84, 14.50, 33.70), 5.4, 1.18, 4, Vector3( 1, 0, 0), c_win_frame, c_glass)
	for ti in range(3):
		var wy := 5.85 + float(ti) * 2.85
		var fz_w := 27.44 + float(ti) * 1.00
		var fw := 12.0 - float(ti) * 1.1
		var sx_w := 7.64 - float(ti) * 0.70
		_add_framed_window_row(st_detail, Vector3(0.0, wy, fz_w), fw, 0.78, 7, Vector3(0, 0, -1), c_win_frame, c_glass)
		_add_framed_window_row(st_detail, Vector3(-sx_w, wy, 35.8), 9.6 - float(ti) * 1.0, 0.76, 5, Vector3(-1, 0, 0), c_win_frame, c_glass)
		_add_framed_window_row(st_detail, Vector3( sx_w, wy, 35.8), 9.6 - float(ti) * 1.0, 0.76, 5, Vector3( 1, 0, 0), c_win_frame, c_glass)

	# Radar Mast & White SATCOM Dome atop Bridge Roof
	_st_cyl(st_detail, Vector3(0.0, 18.6, 33.7), 0.30, 0.16, 5.4, c_white, 8)
	_st_box(st_detail, Vector3(0.0, 19.6, 33.7), Vector3(4.6, 0.14, 0.16), c_white)
	_st_box(st_detail, Vector3(0.0, 21.1, 33.7), Vector3(3.0, 0.24, 0.24), c_white)
	_st_cyl(st_detail, Vector3(3.2, 16.5, 34.0), 0.26, 0.30, 1.2, c_shade, 8)
	_st_sphere(st_detail, Vector3(3.2, 17.6, 34.0), Vector3(0.80, 0.82, 0.80), c_white, 10, 7)

	# Stern Free-Fall Lifeboat on Angled Stern Launch Ramp (Center-Aft Z = +45.8..+52.0)
	var r_a := Vector3(0.0, 7.60, 45.6)
	var r_b := Vector3(0.0, 4.70, 51.6)
	_st_beam(st_detail, Vector3(-0.72, 7.60, 45.6), Vector3(-0.72, 4.70, 51.6), 0.16, 0.20, c_white)
	_st_beam(st_detail, Vector3( 0.72, 7.60, 45.6), Vector3( 0.72, 4.70, 51.6), 0.16, 0.20, c_white)
	_st_beam(st_detail, Vector3(-0.72, 4.40, 46.2), Vector3(-0.72, 7.60, 45.6), 0.18, 0.18, c_white)
	_st_beam(st_detail, Vector3( 0.72, 4.40, 46.2), Vector3( 0.72, 7.60, 45.6), 0.18, 0.18, c_white)
	var lb_c := (r_a + r_b) * 0.5 + Vector3(0.0, 0.88, 0.0)
	_st_box(st_detail, lb_c, Vector3(2.05, 1.30, 5.50), c_lifeboat, Vector3(0.45, 0.0, 0.0))
	_st_box(st_detail, lb_c + Vector3(0.0, 0.54, -0.35), Vector3(1.30, 0.42, 2.00), c_glass, Vector3(0.45, 0.0, 0.0))

	# Bow Loading System (BLS) Manifold, Coupler House & Hawser Fairlead at Bow (Z = -48.5..-51.6)!
	_st_box(st_detail, Vector3(0.0, 7.05, -47.6), Vector3(4.60, 2.20, 3.80), c_white)
	_st_box(st_detail, Vector3(0.0, 7.35, -49.54), Vector3(3.40, 0.90, 0.10), c_glass)
	_st_box(st_detail, Vector3(0.0, 6.20, -50.8), Vector3(2.40, 1.30, 1.80), c_pv_yel)
	_st_cyl(st_detail, Vector3(0.0, 6.10, -49.6), 0.34, 0.34, 3.60, c_pv_orange, 8, Vector3(PI * 0.5, 0.0, 0.0))
	for sx: float in [-1.0, 1.0]:
		_st_box(st_detail, Vector3(sx * 3.80, 4.20, -47.2), Vector3(0.36, 1.25, 0.85), c_steel_dk, Vector3(0.0, sx * 0.45, 0.0))

	# Elevated Central Cargo Catwalk + Twin Longitudinal Crude Oil Pipelines + Midship Manifold + Hose Crane
	_st_box(st_detail, Vector3(0.0, 5.75, -8.5), Vector3(1.80, 0.14, 71.0), c_pipe_silv)
	for px: float in [-2.6, -1.7, 1.7, 2.6]:
		var pc := c_pv_yel if absf(px) > 2.1 else c_pipe_silv
		_st_cyl(st_detail, Vector3(px, 5.45, -8.5), 0.22, 0.22, 70.0, pc, 8, Vector3(PI * 0.5, 0.0, 0.0))
	# Bow-to-midship crude trunk pipeline linking BLS bow loading manifold directly to cargo tanks!
	_st_cyl(st_detail, Vector3(0.0, 5.95, -42.5), 0.28, 0.28, 14.5, c_pv_orange, 8, Vector3(PI * 0.5, 0.0, 0.0))
	# Midship Manifold & Raised Cargo Tank Hatches (5 tank bays)
	_st_box(st_detail, Vector3(0.0, 5.10, -4.0), Vector3(16.8, 1.35, 3.4), c_steel_dk)
	for mz: float in [-4.8, -4.0, -3.2]:
		_st_cyl(st_detail, Vector3(0.0, 6.10, mz), 0.24, 0.24, 17.0, c_pv_yel, 8, Vector3(0.0, 0.0, PI * 0.5))
	for ti in range(5):
		var tz := -28.0 + float(ti) * 11.8
		_st_box(st_detail, Vector3(0.0, 4.78, tz), Vector3(13.8, 0.96, 8.6), c_tank_red)
		for sx: float in [-1.0, 1.0]:
			_st_cyl(st_detail, Vector3(sx * 4.8, 5.55, tz), 0.58, 0.62, 0.50, c_white, 8)
			_st_cyl(st_detail, Vector3(sx * 6.0, 6.25, tz + 2.0), 0.12, 0.14, 2.0, c_pipe_silv, 6)
	# Midship Starboard Hose-Handling Crane
	_st_cyl(st_detail, Vector3(6.8, 6.4, -4.0), 0.72, 0.58, 3.8, c_pv_orange, 10)
	_st_box(st_detail, Vector3(6.8, 8.6, -4.0), Vector3(1.6, 1.3, 2.2), c_pv_orange)
	_st_beam(st_detail, Vector3(6.8, 8.9, -4.5), Vector3(2.8, 13.8, -14.2), 0.34, 0.34, c_pv_orange)
	_st_strut(st_detail, Vector3(2.8, 13.8, -14.2), Vector3(2.8, 8.8, -14.2), 0.04, c_pipe_silv, 5)
	# Perimeter White Safety Railings curving tightly along hull half_beam(z) from forecastle to aft deck (0 overhang!)
	var port_rail_pts: Array[Vector3] = []
	var stbd_rail_pts: Array[Vector3] = []
	for rz: float in [-35.0, -30.0, 27.0, 34.0, 40.0, 42.0]:
		var edge_bd_dy := _sample_hull_deck_edge(stations, rz)
		var rx := maxf(edge_bd_dy.x - 0.20, 1.0)
		var ry := edge_bd_dy.y + 0.02
		port_rail_pts.append(Vector3(-rx, ry, rz))
		stbd_rail_pts.append(Vector3( rx, ry, rz))
	_add_railing_run(st_detail, port_rail_pts, 1.02, c_white, 6.0)
	_add_railing_run(st_detail, stbd_rail_pts, 1.02, c_white, 6.0)

	# Emissive Nav Lights & Bow Loading Floodlights (0 dynamic lights!)
	_st_sphere(st_nav, Vector3(-10.10, 14.50, 32.8), Vector3(0.24, 0.24, 0.24), c_nav_red, 8, 5)
	_st_sphere(st_nav, Vector3( 10.10, 14.50, 32.8), Vector3(0.24, 0.24, 0.24), c_nav_grn, 8, 5)
	_st_sphere(st_nav, Vector3(0.0, 21.65, 33.7), Vector3(0.30, 0.30, 0.30), c_nav_wht, 8, 5)
	_st_sphere(st_nav, Vector3(0.0,  8.65, -47.6), Vector3(0.28, 0.28, 0.28), c_nav_amb, 8, 5)
	_st_sphere(st_nav, Vector3(0.0,  5.20,  52.4), Vector3(0.24, 0.24, 0.24), c_nav_wht, 8, 5)
	for lx: float in [-4.5, 4.5]:
		_st_box(st_nav, Vector3(lx, 15.72, 30.20), Vector3(1.00, 0.22, 0.10), c_nav_wht)

	# --- COMMIT MESHES (STRICT cast_shadow = OFF, VISIBILITY_RANGE_FADE_DISABLED!) ---
	var macro_mi := MeshInstance3D.new()
	macro_mi.name = "ExportTanker_MacroHull"
	macro_mi.set_meta("no_batch", true)
	macro_mi.mesh = _commit_vc_mesh(st_macro, 0.76, 0.12, 0.22)
	macro_mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	macro_mi.visibility_range_end = MACRO_VIS_END
	macro_mi.visibility_range_fade_mode = GeometryInstance3D.VISIBILITY_RANGE_FADE_DISABLED
	_hull_pivot.add_child(macro_mi)
	_mesh_refs.append(macro_mi)

	var detail_mi := MeshInstance3D.new()
	detail_mi.name = "ExportTanker_Details"
	detail_mi.set_meta("no_batch", true)
	detail_mi.mesh = _commit_vc_mesh(st_detail, 0.74, 0.16, 0.22)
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
	nav_mi.name = "ExportTanker_NavLights"
	nav_mi.set_meta("no_batch", true)
	nav_mi.mesh = nav_mesh
	nav_mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	nav_mi.visibility_range_end = DETAIL_VIS_END
	nav_mi.visibility_range_fade_mode = GeometryInstance3D.VISIBILITY_RANGE_FADE_DISABLED
	_hull_pivot.add_child(nav_mi)
	_mesh_refs.append(nav_mi)

	# Solid Layer-1 Moving Hull Collider: AnimatableBody3D (sync_to_physics = false)
	var ab := AnimatableBody3D.new()
	ab.name = "ExportTankerCollider"
	ab.sync_to_physics = false
	ab.collision_layer = 1
	ab.collision_mask = 0
	var col := CollisionShape3D.new()
	var shp := BoxShape3D.new()
	shp.size = Vector3(HULL_BEAM, 10.5, HULL_LENGTH)
	col.shape = shp
	col.position = Vector3(0.0, 1.5, 0.0)
	ab.add_child(col)
	_hull_pivot.add_child(ab)

	# Light CurvedWakeTrail active strictly while underway & camera < 520m (0 DC loading/far!)
	_wake = CurvedWakeTrail.new()
	_wake.name = "ExportTanker_CurvedWake"
	_wake.set_meta("no_batch", true)
	_wake.configure(7.8, 19.0, 3.6, 15.0)
	_wake.set_visibility_range(520.0)
	add_child(_wake)


# ==============================================================================
# 1-DC PROCEDURAL LIVERY ATLAS ("PVTRANS TRUONG SA" + VIETNAM FLAG, vis_end = 1600m)
# ==============================================================================
func _build_livery_atlas_mesh() -> void:
	var img := Image.create(1024, 512, false, Image.FORMAT_RGBA8)
	img.fill(Color(0.0, 0.0, 0.0, 0.0))

	var c_white := Color(0.96, 0.97, 0.96, 1.0)
	var c_gold  := Color(0.98, 0.84, 0.12, 1.0)
	var c_red   := Color(0.84, 0.10, 0.12, 1.0)

	_img_draw_text_bold(img, "PVTRANS TRƯỜNG SA", 74.0, 52.0, 44.0, 90.0, 11.0, 13.0, c_white)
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

	var uv_name_0 := Vector2(0.05, 0.02); var uv_name_1 := Vector2(0.95, 0.31)
	var uv_pv_0   := Vector2(0.02, 0.35); var uv_pv_1   := Vector2(0.98, 0.59)
	var uv_flag_0 := Vector2(0.036, 0.618); var uv_flag_1 := Vector2(0.316, 0.968)

	var side_x := 9.33
	# Port & Starboard "PVTRANS TRƯỜNG SA" along dark navy hull midbody (Z[-26..+2], Y[2.05..3.72])
	_st_quad_uv(st,
		Vector3(-side_x, 3.72, -26.0), Vector3(-side_x, 3.72,  2.0),
		Vector3(-side_x, 2.05,   2.0), Vector3(-side_x, 2.05, -26.0),
		Vector2(uv_name_0.x, uv_name_0.y), Vector2(uv_name_1.x, uv_name_0.y),
		Vector2(uv_name_1.x, uv_name_1.y), Vector2(uv_name_0.x, uv_name_1.y))
	_st_quad_uv(st,
		Vector3(side_x, 3.72,   2.0), Vector3(side_x, 3.72, -26.0),
		Vector3(side_x, 2.05, -26.0), Vector3(side_x, 2.05,   2.0),
		Vector2(uv_name_0.x, uv_name_0.y), Vector2(uv_name_1.x, uv_name_0.y),
		Vector2(uv_name_1.x, uv_name_1.y), Vector2(uv_name_0.x, uv_name_1.y))

	# Port & Starboard "PETROVIETNAM" (Z[+6..+26], Y[2.15..3.55])
	_st_quad_uv(st,
		Vector3(-side_x, 3.55,  6.0), Vector3(-side_x, 3.55, 26.0),
		Vector3(-side_x, 2.15, 26.0), Vector3(-side_x, 2.15,  6.0),
		Vector2(uv_pv_0.x, uv_pv_0.y), Vector2(uv_pv_1.x, uv_pv_0.y),
		Vector2(uv_pv_1.x, uv_pv_1.y), Vector2(uv_pv_0.x, uv_pv_1.y))
	_st_quad_uv(st,
		Vector3(side_x, 3.55, 26.0), Vector3(side_x, 3.55,  6.0),
		Vector3(side_x, 2.15,  6.0), Vector3(side_x, 2.15, 26.0),
		Vector2(uv_pv_0.x, uv_pv_0.y), Vector2(uv_pv_1.x, uv_pv_0.y),
		Vector2(uv_pv_1.x, uv_pv_1.y), Vector2(uv_pv_0.x, uv_pv_1.y))

	# Stern Transom (+Z = 52.58) "PVTRANS TRƯỜNG SA"
	_st_quad_uv(st,
		Vector3(-4.2, 3.85, 52.58), Vector3( 4.2, 3.85, 52.58),
		Vector3( 4.2, 2.90, 52.58), Vector3(-4.2, 2.90, 52.58),
		Vector2(uv_name_0.x, uv_name_0.y), Vector2(uv_name_1.x, uv_name_0.y),
		Vector2(uv_name_1.x, uv_name_1.y), Vector2(uv_name_0.x, uv_name_1.y))

	# Vietnam National Flag on Orange-Blue PetroVietnam Funnel (X = +/-1.84, Z[40.9..44.3], Y[16.0..18.3])
	_st_quad_uv(st,
		Vector3(-1.84, 18.30, 40.9), Vector3(-1.84, 18.30, 44.3),
		Vector3(-1.84, 16.05, 44.3), Vector3(-1.84, 16.05, 40.9),
		Vector2(uv_flag_0.x, uv_flag_0.y), Vector2(uv_flag_1.x, uv_flag_0.y),
		Vector2(uv_flag_1.x, uv_flag_1.y), Vector2(uv_flag_0.x, uv_flag_1.y))
	_st_quad_uv(st,
		Vector3(1.84, 18.30, 44.3), Vector3(1.84, 18.30, 40.9),
		Vector3(1.84, 16.05, 40.9), Vector3(1.84, 16.05, 44.3),
		Vector2(uv_flag_0.x, uv_flag_0.y), Vector2(uv_flag_1.x, uv_flag_0.y),
		Vector2(uv_flag_1.x, uv_flag_1.y), Vector2(uv_flag_0.x, uv_flag_1.y))

	var liv_mesh := st.commit()
	if liv_mesh != null and liv_mesh.get_surface_count() > 0:
		liv_mesh.surface_set_material(0, _livery_mat)

	var liv_mi := MeshInstance3D.new()
	liv_mi.name = "ExportTanker_LiveryAtlas"
	liv_mi.set_meta("no_batch", true)
	liv_mi.mesh = liv_mesh
	liv_mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	liv_mi.visibility_range_end = DETAIL_VIS_END
	liv_mi.visibility_range_fade_mode = GeometryInstance3D.VISIBILITY_RANGE_FADE_DISABLED
	_hull_pivot.add_child(liv_mi)
	_mesh_refs.append(liv_mi)


# ==============================================================================
# PRE-BUILT 75m FLOATING HAWSER & ORANGE EXPORT HOSE (1 DC, 0 ALLOC, 1:1 SCALE!)
# ==============================================================================
func _build_tandem_transfer_rig() -> void:
	# Built at true 1:1 nominal 75m span along local -Z [0.0 (PVTrans bow) -> -75.0 (FSO stern)]
	# so runtime scale_z = dist / 75.0 stays ~1.0 with zero cylinder/collar distortion!
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)

	var c_hawser   := Color(0.86, 0.83, 0.74)
	var c_hose_org := Color(0.98, 0.42, 0.06)
	var c_collar   := Color(0.12, 0.14, 0.16)

	var segs := 16
	var prev_h := Vector3(0.0, 0.0, 0.0)
	var prev_f := Vector3(0.80, -0.20, 0.0)
	for i in range(1, segs + 1):
		var u := float(i) / float(segs)
		var z_m := -u * TANDEM_GAP_M
		var sag := sin(u * PI)
		# Braided white-tan tandem mooring hawser (gently dipping above water surface)
		var cur_h := Vector3(-0.35 * sag, -4.40 * sag, z_m)
		_st_strut(st, prev_h, cur_h, 0.15, c_hawser, 6)
		prev_h = cur_h

		# Segmented orange floating crude export hose sweeping out starboard on sea surface
		var hose_y := -5.45 * clampf(sin(u * PI) * 1.45, 0.0, 1.0)
		var hose_x := 0.80 + 7.50 * sin(u * PI)
		var cur_f := Vector3(hose_x, hose_y, z_m)
		_st_strut(st, prev_f, cur_f, 0.44, c_hose_org, 8)
		if i < segs:
			_st_sphere(st, cur_f, Vector3(0.58, 0.58, 0.45), c_collar, 8, 5)
		prev_f = cur_f

	_tandem_rig_mi = MeshInstance3D.new()
	_tandem_rig_mi.name = "ExportTanker_TandemTransferRig"
	_tandem_rig_mi.top_level = true
	_tandem_rig_mi.set_meta("no_batch", true)
	_tandem_rig_mi.mesh = _commit_vc_mesh(st, 0.74, 0.06, 0.20)
	_tandem_rig_mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	_tandem_rig_mi.visibility_range_end = DETAIL_VIS_END
	_tandem_rig_mi.visibility_range_fade_mode = GeometryInstance3D.VISIBILITY_RANGE_FADE_DISABLED
	_tandem_rig_mi.visible = false
	add_child(_tandem_rig_mi)
	_mesh_refs.append(_tandem_rig_mi)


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
	var f_sz := Vector3(total_w + 0.20, h + 0.18, 0.12) if along_x else Vector3(0.12, h + 0.18, total_w + 0.20)
	var g_sz := Vector3(total_w, h, 0.08) if along_x else Vector3(0.08, h, total_w)
	_st_box(st, center, f_sz, c_frame)
	_st_box(st, center + normal_dir * 0.04, g_sz, c_glass)
	var m_count := maxi(1, panes)
	for mi in range(1, m_count):
		var frac := float(mi) / float(m_count) - 0.5
		var off := Vector3(frac * total_w, 0.0, 0.0) if along_x else Vector3(0.0, 0.0, frac * total_w)
		var m_sz := Vector3(0.08, h + 0.04, 0.14) if along_x else Vector3(0.14, h + 0.04, 0.08)
		_st_box(st, center + off + normal_dir * 0.04, m_sz, c_frame)


static func _sample_hull_deck_edge(stations: Array[Array], z_query: float) -> Vector2:
	if stations.is_empty():
		return Vector2(HULL_HALF_BEAM, 4.25)
	var first_s: Array = stations[0]
	if z_query <= float(first_s[0]):
		return Vector2(float(first_s[4]), float(first_s[5]))
	var last_s: Array = stations[stations.size() - 1]
	if z_query >= float(last_s[0]):
		return Vector2(float(last_s[4]), float(last_s[5]))
	for i in range(stations.size() - 1):
		var s0: Array = stations[i]
		var s1: Array = stations[i + 1]
		var z0 := float(s0[0])
		var z1 := float(s1[0])
		if z_query >= z0 and z_query <= z1:
			var t := clampf((z_query - z0) / maxf(z1 - z0, 0.0001), 0.0, 1.0)
			return Vector2(lerpf(float(s0[4]), float(s1[4]), t), lerpf(float(s0[5]), float(s1[5]), t))
	return Vector2(float(last_s[4]), float(last_s[5]))


func _add_railing_run(st: SurfaceTool, pts: Array[Vector3], height: float, col: Color, stanchion_step: float = 5.0) -> void:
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
