extends Node3D
class_name CommanderDrone

## V5.0 Wave 4 — Personal Commander Flycam Quadcopter (`CommanderDrone`)
## Metal iOS 60 FPS Guardrails:
## - Strictly 3 Draw Calls total (< 4 DC):
##   1. AirframeMesh (faceted titanium-grey + safety-orange trim, folding arms, skids, battery bar, green/red directional LEDs)
##   2. GimbalCamMesh (3-axis stabilized belly EO/IR optical turret on yaw/pitch pivots)
##   3. RotorBlurMultiMesh (4 counter-rotating translucent rotor blur discs via 1 MultiMeshInstance3D)
## - ZERO dynamic lights (emissive shader mask for nav LEDs & battery strip only), cast_shadow = OFF, layers = 1.
## - Procedural 16-bit PCM seamless looping 3D quadcopter buzz AudioStreamWAV (skipped in headless, stopped & nulled in _exit_tree -> 0 leaks).
## - Smooth Launch, 6-DOF Manual Free Flight with Layer-1 collision avoidance, Auto-Scenic (Orbit Player & Island Catmull-Rom Loop),
##   and 3-phase Return-to-Home (RTH) landing cleanly back to Commander's hand.

signal drone_deployed
signal drone_recalled
signal drone_mode_changed(mode_id: String)

enum DroneState {
	STOWED,
	LAUNCHING,
	MANUAL,
	ORBIT_PLAYER,
	SCENIC_ISLAND,
	RTH,
}

const MAX_HORIZ_SPEED: float = 22.0
const MAX_VERT_SPEED: float = 10.0
const HORIZ_ACCEL: float = 26.0
const HORIZ_DECEL: float = 20.0
const VERT_ACCEL: float = 18.0
const VERT_DECEL: float = 16.0
const MIN_ALTITUDE_FLOOR: float = 3.5
const WAVE_CLEARANCE_M: float = 1.8
const MAX_ALTITUDE: float = 220.0
const MAX_RANGE_M: float = 1200.0
const SOFT_RANGE_START_M: float = 1140.0
const GROUND_CLEARANCE_M: float = 1.6
const WALL_CLEARANCE_M: float = 0.80
const MAX_TILT_RAD: float = deg_to_rad(18.0)
const MIN_GIMBAL_PITCH_RAD: float = deg_to_rad(-85.0)
const MAX_GIMBAL_PITCH_RAD: float = deg_to_rad(15.0)
const LAUNCH_DURATION_SEC: float = 0.85
const LAUNCH_HOVER_ABOVE_PLAYER_M: float = 5.2
const CARRIER_LAUNCH_MIN_LOCAL_Y: float = 11.4
const CARRIER_HOVER_INHERIT_RADIUS_M: float = 30.0
const CARRIER_OPEN_AFT_Z_DEFAULT: float = 20.5
const CARRIER_LABEL_DEFAULT: String = "CSB 8002"
const HAND_FWD_OFFSET_M: float = 1.2
const HAND_UP_OFFSET_M: float = 1.5
const ORBIT_RADIUS_M: float = 28.0
const ORBIT_ALT_OFFSET_M: float = 22.0
const ORBIT_ANGULAR_SPEED: float = 0.24
const CARRIER_ORBIT_RADIUS_M: float = 58.0
const CARRIER_ORBIT_ALT_OFFSET_M: float = 24.0
const CARRIER_ORBIT_ANGULAR_SPEED: float = 0.20
const CARRIER_PANORAMIC_RADIUS_M: float = 80.0
const CARRIER_PANORAMIC_ALT_OFFSET_M: float = 34.0
const CARRIER_PANORAMIC_ANGULAR_SPEED: float = 0.16
const CARRIER_PANORAMIC_ISLAND_DIST_M: float = 950.0
const SCENIC_CRUISE_SPEED_MPS: float = 16.5
const SCENIC_ALT_MIN_M: float = 55.0
const SCENIC_ALT_MAX_M: float = 85.0
const SCENIC_SPLINE_SAMPLES: int = 120
const RTH_TRANSIT_CLEARANCE_M: float = 22.0
const CARRIER_RTH_MIN_TRANSIT_ALT_M: float = 34.0
const CARRIER_RTH_PURSUIT_SPEED_MPS: float = 24.0
const CARRIER_RTH_RECOVER_DIST_M: float = 1.05
const RTH_SKIP_CLIMB_HORIZ_M: float = 2.2
const RTH_FAILSAFE_SEC: float = 60.0
const RTH_ROOF_STOW_MAX_DIST_M: float = 8.0
const CARRIER_LANDING_EXCLUDE_DIST_M: float = 6.0
const LOOK_SENS_RAD_PER_PX: float = 0.0046
const KEY_LOOK_YAW_SPEED: float = 1.65
const KEY_LOOK_PITCH_SPEED: float = 1.15
const AUDIO_SAMPLE_RATE: int = 22050
const AUDIO_DURATION_SEC: float = 1.80
const AUDIO_FADE_SEC: float = 0.12

## 6 Iconic Truong Sa Lon aerial sightseeing waypoints (closed centripetal Catmull-Rom loop)
const SCENIC_WAYPOINTS: Array[Vector3] = [
	Vector3(0.0, 62.0, -165.0),    # 1. Quang Truong
	Vector3(108.0, 68.0, -184.0),  # 2. Chua & Hai Dang
	Vector3(140.0, 72.0, 20.0),    # 3. Quan Cang & Tau Chien
	Vector3(-40.0, 78.0, -320.0),  # 4. Duong Bang
	Vector3(-175.0, 64.0, -195.0), # 5. Thi Tran & Khu Cho
	Vector3(-185.0, 58.0, -110.0), # 6. Au Tau
]
const SCENIC_LOOK_TARGET := Vector3(0.0, 6.0, -165.0)

## 4 Motor rotor mount offsets in local drone coordinates (-Z forward, ~0.77m rotor tip-to-tip span)
const MOTOR_OFFSETS: Array[Vector3] = [
	Vector3(-0.245, 0.056, -0.205), # Front-Left (CW)
	Vector3( 0.245, 0.056, -0.205), # Front-Right (CCW)
	Vector3(-0.245, 0.030,  0.205), # Rear-Left (CCW)
	Vector3( 0.245, 0.030,  0.205), # Rear-Right (CW)
]
const MOTOR_SPIN_DIRS: PackedFloat32Array = [1.0, -1.0, -1.0, 1.0]

## Cached static GPU geometry & materials (shared cleanly across instances, 3 DC total)
static var _cached_body_mesh: ArrayMesh = null
static var _cached_gimbal_mesh: ArrayMesh = null
static var _cached_rotor_mesh: ArrayMesh = null
static var _cached_airframe_mat: ShaderMaterial = null
static var _cached_rotor_mat: StandardMaterial3D = null

## Scene hierarchy nodes
var _chassis_pivot: Node3D = null
var _body_mesh_inst: MeshInstance3D = null
var _gimbal_yaw_pivot: Node3D = null
var _gimbal_pitch_pivot: Node3D = null
var _gimbal_mesh_inst: MeshInstance3D = null
var _rotors_mm: MultiMeshInstance3D = null
var _tpp_cam: Camera3D = null
var _gimbal_cam: Camera3D = null
var _ir_env: Environment = null
var _buzz_audio: AudioStreamPlayer3D = null
var _buzz_wav: AudioStreamWAV = null

## Autoload & world references
var _player_ref: Node3D = null
var _carrier_node: Node3D = null
var _carrier_local_pad: Vector3 = Vector3.ZERO
var _carrier_exclude_rids: Array[RID] = []
var _carrier_rids_excluded_active: bool = false
var _prev_carrier_pad_world: Vector3 = Vector3.ZERO
var _has_prev_carrier_pad: bool = false
var _carrier_pad_vel: Vector3 = Vector3.ZERO
var _carrier_has_hull_xf: bool = false
var _carrier_label: String = CARRIER_LABEL_DEFAULT
var _carrier_orbit_radius: float = CARRIER_ORBIT_RADIUS_M
var _carrier_orbit_alt: float = CARRIER_ORBIT_ALT_OFFSET_M
var _carrier_panoramic_radius: float = CARRIER_PANORAMIC_RADIUS_M
var _carrier_panoramic_alt: float = CARRIER_PANORAMIC_ALT_OFFSET_M
var _carrier_rth_min_transit_y: float = CARRIER_RTH_MIN_TRANSIT_ALT_M
var _carrier_launch_min_local_y: float = CARRIER_LAUNCH_MIN_LOCAL_Y
var _carrier_open_aft_z: float = CARRIER_OPEN_AFT_Z_DEFAULT
var _carrier_hover_inherit_radius: float = CARRIER_HOVER_INHERIT_RADIUS_M
var _ocean_physics: Node = null
var _game_state: Node = null
var _ray_query: PhysicsRayQueryParameters3D = null
var _is_headless: bool = false

## Flight state machine & kinematics (zero allocations in hot loops)
var _state: DroneState = DroneState.STOWED
var _cam_mode: String = "tpp" # "tpp" | "eo" | "ir"
var _zoom_mult: float = 1.0   # 1.0 | 2.0 | 4.0
var _battery_pct: float = 100.0
var _velocity: Vector3 = Vector3.ZERO
var _prev_velocity: Vector3 = Vector3.ZERO
var _yaw: float = 0.0
var _chassis_pitch: float = 0.0
var _chassis_roll: float = 0.0
var _gimbal_yaw_offset_rad: float = 0.0
var _gimbal_pitch_rad: float = deg_to_rad(-14.0)
var _rotor_angle: float = 0.0
var _anim_t: float = 0.0
var _hover_bob_phase: float = 0.0

## Launch & RTH interpolation state
var _launch_home_pos: Vector3 = Vector3.ZERO
var _launch_home_fwd: Vector3 = Vector3.FORWARD
var _launch_start_pos: Vector3 = Vector3.ZERO
var _launch_end_pos: Vector3 = Vector3.ZERO
var _launch_elapsed: float = 0.0
var _launch_has_prev_cam: bool = false
var _launch_cam_start_xf: Transform3D = Transform3D.IDENTITY
var _rth_phase: int = 0 # 0 = climb, 1 = cruise over home, 2 = descend to hand
var _rth_transit_y: float = 25.0
var _rth_timer: float = 0.0

## Orbit & Scenic spline state
var _orbit_angle: float = 0.0
var _scenic_points: PackedVector3Array = PackedVector3Array()
var _scenic_arc_lens: PackedFloat32Array = PackedFloat32Array()
var _scenic_total_len: float = 1.0
var _scenic_dist: float = 0.0

## Input buffers (PC & Touch)
var _touch_move_xy: Vector2 = Vector2.ZERO
var _touch_vertical: float = 0.0
var _rmb_looking: bool = false

## Smooth TPP camera tracking state
var _tpp_cam_initialized: bool = false
var _tpp_cam_pos: Vector3 = Vector3.ZERO
var _tpp_cam_look: Vector3 = Vector3.ZERO


func _ready() -> void:
	add_to_group("commander_drone")
	_is_headless = (DisplayServer.get_name() == "headless")
	_ocean_physics = get_node_or_null("/root/OceanPhysics")
	_game_state = get_node_or_null("/root/GameState")
	_ray_query = PhysicsRayQueryParameters3D.new()
	_ray_query.collision_mask = 1
	_ray_query.collide_with_areas = false
	_ray_query.collide_with_bodies = true

	_ensure_cached_assets()
	_build_drone_rig()
	_build_cameras_and_ir_env()
	_setup_quadcopter_audio()
	_precompute_scenic_spline()

	visible = false
	_state = DroneState.STOWED


func _exit_tree() -> void:
	if _rmb_looking:
		_rmb_looking = false
		if _game_state != null and _game_state.has_method("release_mouse_capture"):
			_game_state.call("release_mouse_capture")
	if _buzz_audio != null and is_instance_valid(_buzz_audio):
		_buzz_audio.stop()
		_buzz_audio.stream = null
	_buzz_wav = null
	if _gimbal_cam != null and is_instance_valid(_gimbal_cam):
		_gimbal_cam.environment = null
		_gimbal_cam.current = false
	if _tpp_cam != null and is_instance_valid(_tpp_cam):
		_tpp_cam.current = false
	_ir_env = null
	if _ray_query != null:
		_ray_query.exclude = []
	_ray_query = null
	_carrier_exclude_rids.clear()
	_carrier_node = null
	_player_ref = null


# ==============================================================================
# PUBLIC SHARED TELEMETRY & PILOT API (UAVPilotHUD & MainWorld Compatible)
# ==============================================================================

func deploy_from_player(player: Node3D) -> bool:
	if player == null or not is_instance_valid(player):
		return false
	_player_ref = player
	_clear_carrier_binding()
	if _state != DroneState.STOWED:
		_sync_active_camera()
		return true

	var pfwd := _get_player_flat_forward(player)
	_launch_home_pos = player.global_position
	_launch_home_fwd = pfwd
	_launch_start_pos = player.global_position + pfwd * HAND_FWD_OFFSET_M + Vector3(0.0, HAND_UP_OFFSET_M, 0.0)
	var target_hover_y := maxf(
		player.global_position.y + LAUNCH_HOVER_ABOVE_PLAYER_M,
		_compute_min_altitude(_launch_start_pos.x, _launch_start_pos.z)
	)
	_launch_end_pos = Vector3(_launch_start_pos.x, clampf(target_hover_y, MIN_ALTITUDE_FLOOR, MAX_ALTITUDE), _launch_start_pos.z)

	global_position = _launch_start_pos
	_yaw = atan2(-pfwd.x, -pfwd.z)
	_chassis_pitch = 0.0
	_chassis_roll = 0.0
	_gimbal_yaw_offset_rad = 0.0
	_gimbal_pitch_rad = deg_to_rad(-12.0)
	_velocity = Vector3.ZERO
	_prev_velocity = Vector3.ZERO
	_touch_move_xy = Vector2.ZERO
	_touch_vertical = 0.0
	_battery_pct = 100.0
	_launch_elapsed = 0.0
	_cam_mode = "tpp"
	_zoom_mult = 1.0

	# Capture Commander's current viewport camera for seamless 0.85s launch camera blend
	_launch_has_prev_cam = false
	var vp := get_viewport()
	if vp != null:
		var prev_cam := vp.get_camera_3d()
		if prev_cam != null and prev_cam != _tpp_cam and prev_cam != _gimbal_cam:
			_launch_cam_start_xf = prev_cam.global_transform
			_launch_has_prev_cam = true

	_state = DroneState.LAUNCHING
	visible = true
	_tpp_cam_initialized = false
	_apply_rig_transforms(0.0, true)
	_sync_active_camera()
	_update_tpp_camera(0.0, true)
	_start_buzz_audio()

	drone_deployed.emit()
	drone_mode_changed.emit("manual")
	return true


func deploy_from_carrier(player: Node3D, carrier: Node3D, local_pad: Vector3) -> bool:
	if carrier == null or not is_instance_valid(carrier):
		return false
	_player_ref = player
	_carrier_node = carrier
	_carrier_local_pad = local_pad
	_carrier_has_hull_xf = carrier.has_method("get_hull_world_transform")
	_load_carrier_profile(carrier)
	_carrier_exclude_rids = _collect_carrier_rids(carrier)
	_carrier_rids_excluded_active = false
	_sync_carrier_ray_exclude(true)

	if _state != DroneState.STOWED:
		_sync_active_camera()
		return true

	var pad_world := _carrier_pad_to_world(_carrier_local_pad)
	var cfwd := _get_player_flat_forward(carrier)
	_launch_home_pos = pad_world
	_launch_home_fwd = cfwd
	_launch_start_pos = pad_world
	var cvel := _get_carrier_velocity()
	_prev_carrier_pad_world = pad_world
	_has_prev_carrier_pad = true
	_carrier_pad_vel = cvel
	# Guarantee launch rises cleanly above deck overhangs & shipborne helicopter rotors!
	var min_carrier_hover_y := _get_carrier_base_y() + _carrier_launch_min_local_y
	var target_hover_y := maxf(
		maxf(pad_world.y + LAUNCH_HOVER_ABOVE_PLAYER_M, min_carrier_hover_y),
		_compute_min_altitude(pad_world.x, pad_world.z)
	)
	_launch_end_pos = Vector3(pad_world.x, clampf(target_hover_y, MIN_ALTITUDE_FLOOR, MAX_ALTITUDE), pad_world.z)

	global_position = pad_world
	_yaw = atan2(-cfwd.x, -cfwd.z)
	_chassis_pitch = 0.0
	_chassis_roll = 0.0
	_gimbal_yaw_offset_rad = 0.0
	_gimbal_pitch_rad = deg_to_rad(-12.0)
	_velocity = Vector3(cvel.x, 0.0, cvel.z)
	_prev_velocity = _velocity
	_touch_move_xy = Vector2.ZERO
	_touch_vertical = 0.0
	_battery_pct = 100.0
	_launch_elapsed = 0.0
	_cam_mode = "tpp"
	_zoom_mult = 1.0

	_launch_has_prev_cam = false
	var vp := get_viewport()
	if vp != null:
		var prev_cam := vp.get_camera_3d()
		if prev_cam != null and prev_cam != _tpp_cam and prev_cam != _gimbal_cam:
			_launch_cam_start_xf = prev_cam.global_transform
			_launch_has_prev_cam = true

	_state = DroneState.LAUNCHING
	visible = true
	_tpp_cam_initialized = false
	_apply_rig_transforms(0.0, true)
	_sync_active_camera()
	_update_tpp_camera(0.0, true)
	_start_buzz_audio()

	drone_deployed.emit()
	drone_mode_changed.emit("manual")
	return true


func recall_rth() -> void:
	if _state == DroneState.STOWED:
		return
	if _state == DroneState.RTH:
		return
	_touch_move_xy = Vector2.ZERO
	_touch_vertical = 0.0
	var hand_pos := _get_hand_hover_pos()
	var horiz_dist := Vector2(global_position.x - hand_pos.x, global_position.z - hand_pos.z).length()
	var home_y := _get_home_pos().y
	var rth_floor_y := maxf(_carrier_rth_min_transit_y, _get_carrier_base_y() + _carrier_rth_min_transit_y)
	var safe_transit_y := maxf(home_y + RTH_TRANSIT_CLEARANCE_M, rth_floor_y) if _has_valid_carrier() else (home_y + RTH_TRANSIT_CLEARANCE_M)
	_rth_transit_y = clampf(
		maxf(global_position.y, safe_transit_y),
		_compute_min_altitude(global_position.x, global_position.z),
		MAX_ALTITUDE
	)
	var skip_climb := false
	if _has_valid_carrier():
		var drone_loc := _carrier_world_to_local(global_position)
		skip_climb = (
			horiz_dist <= RTH_SKIP_CLIMB_HORIZ_M
			and global_position.y >= hand_pos.y + 1.5
			and drone_loc.z >= _carrier_open_aft_z
		)
	else:
		skip_climb = (horiz_dist <= RTH_SKIP_CLIMB_HORIZ_M) and (global_position.y >= hand_pos.y + 1.5)
	_rth_phase = 2 if skip_climb else 0
	_rth_timer = 0.0
	_state = DroneState.RTH
	drone_mode_changed.emit("rth")


func force_recall_immediate() -> void:
	var was_active := (_state != DroneState.STOWED)
	_complete_stow_internal(was_active)


func set_flight_mode(mode_id: String) -> void:
	if _state == DroneState.STOWED:
		return
	var key := mode_id.strip_edges().to_lower()
	match key:
		"manual":
			_state = DroneState.MANUAL
			_gimbal_yaw_offset_rad = 0.0
			drone_mode_changed.emit("manual")
		"orbit_player", "orbit":
			var home := _carrier_node.global_position if _has_valid_carrier() else _get_home_pos()
			var rel_xz := Vector2(global_position.x - home.x, global_position.z - home.z)
			if rel_xz.length_squared() > 1.0:
				_orbit_angle = atan2(rel_xz.y, rel_xz.x)
			else:
				_orbit_angle = _yaw + PI * 0.5
			_state = DroneState.ORBIT_PLAYER
			_touch_move_xy = Vector2.ZERO
			_touch_vertical = 0.0
			drone_mode_changed.emit("orbit_player")
		"scenic_island", "scenic":
			if _should_panoramic_orbit_carrier():
				var cpos := _carrier_node.global_position
				var rel_xz := Vector2(global_position.x - cpos.x, global_position.z - cpos.z)
				if rel_xz.length_squared() > 1.0:
					_orbit_angle = atan2(rel_xz.y, rel_xz.x)
				else:
					_orbit_angle = _yaw + PI * 0.5
			else:
				_scenic_dist = _find_nearest_scenic_dist(global_position)
			_state = DroneState.SCENIC_ISLAND
			_touch_move_xy = Vector2.ZERO
			_touch_vertical = 0.0
			drone_mode_changed.emit("scenic_island")
		"rth":
			recall_rth()


func set_camera_mode(mode_id: String) -> void:
	var key := mode_id.strip_edges().to_lower()
	if key != "tpp" and key != "eo" and key != "ir":
		key = "tpp"
	_cam_mode = key
	_apply_camera_lens_settings()
	if _state != DroneState.STOWED:
		_sync_active_camera()


func set_zoom(zoom_mult: float) -> void:
	if zoom_mult >= 3.0:
		_zoom_mult = 4.0
	elif zoom_mult >= 1.5:
		_zoom_mult = 2.0
	else:
		_zoom_mult = 1.0
	_apply_camera_lens_settings()


func set_touch_flight_input(move_xy: Vector2, vertical_input: float, look_delta_px: Vector2) -> void:
	if _state == DroneState.STOWED:
		return
	_touch_move_xy = move_xy.limit_length(1.0)
	_touch_vertical = clampf(vertical_input, -1.0, 1.0)
	if look_delta_px.length_squared() > 0.0001:
		_apply_look_delta(look_delta_px)


func get_uav_telemetry_dict() -> Dictionary:
	var fwd := _get_heading_forward()
	var hdg_deg := fposmod(rad_to_deg(atan2(fwd.x, -fwd.z)), 360.0)
	var alt_m := maxf(global_position.y, 0.0)
	var spd_mps := _velocity.length()
	var dist_m := global_position.distance_to(_get_home_pos())
	var fmode := _get_telemetry_flight_mode_id()
	var status_str := _build_status_text(alt_m, spd_mps, dist_m)
	return {
		"heading_deg": hdg_deg,
		"alt_m": alt_m,
		"speed_mps": spd_mps,
		"dist_m": dist_m,
		"battery_pct": clampf(_battery_pct, 0.0, 100.0),
		"world_pos": global_position,
		"pitch_deg": rad_to_deg(_gimbal_pitch_rad),
		"cam_mode": _cam_mode,
		"zoom": _zoom_mult,
		"flight_mode": fmode,
		"status_text": status_str,
	}


func get_active_pilot_camera() -> Camera3D:
	if _cam_mode == "eo" or _cam_mode == "ir":
		return _gimbal_cam
	return _tpp_cam


func is_drone_active() -> bool:
	return _state != DroneState.STOWED


func get_drone_state_name() -> String:
	match _state:
		DroneState.STOWED:
			return "STOWED"
		DroneState.LAUNCHING:
			return "LAUNCHING"
		DroneState.MANUAL:
			return "MANUAL"
		DroneState.ORBIT_PLAYER:
			return "ORBIT_PLAYER"
		DroneState.SCENIC_ISLAND:
			return "SCENIC_ISLAND"
		DroneState.RTH:
			return "RTH"
	return "STOWED"


func get_draw_call_count() -> int:
	return 3


# ==============================================================================
# INPUT HANDLING (RIGHT-MOUSE LOOK DRAG + KEYBOARD FLIGHT POLLING)
# ==============================================================================

func _unhandled_input(event: InputEvent) -> void:
	if _state == DroneState.STOWED:
		return
	if _is_input_blocked():
		if _rmb_looking:
			_rmb_looking = false
			if _game_state != null and _game_state.has_method("release_mouse_capture"):
				_game_state.call("release_mouse_capture")
		return
	if event is InputEventMouseButton:
		var mb := event as InputEventMouseButton
		if mb.device == InputEvent.DEVICE_ID_EMULATION:
			return
		if mb.button_index == MOUSE_BUTTON_RIGHT:
			_rmb_looking = mb.pressed
			if _rmb_looking:
				Input.set_mouse_mode(Input.MOUSE_MODE_CAPTURED)
			elif _game_state != null and _game_state.has_method("release_mouse_capture"):
				_game_state.call("release_mouse_capture")
			get_viewport().set_input_as_handled()
	elif event is InputEventMouseMotion and _rmb_looking:
		var mm := event as InputEventMouseMotion
		if mm.device == InputEvent.DEVICE_ID_EMULATION:
			return
		var sens := float(_game_state.get("touch_sensitivity")) if _game_state != null else 1.0
		_apply_look_delta(mm.relative * sens)
		get_viewport().set_input_as_handled()


func _apply_look_delta(delta_px: Vector2) -> void:
	if _state == DroneState.MANUAL or _state == DroneState.LAUNCHING:
		_yaw = wrapf(_yaw - delta_px.x * LOOK_SENS_RAD_PER_PX, -PI, PI)
		_gimbal_pitch_rad = clampf(
			_gimbal_pitch_rad - delta_px.y * LOOK_SENS_RAD_PER_PX,
			MIN_GIMBAL_PITCH_RAD,
			MAX_GIMBAL_PITCH_RAD
		)
	elif _state == DroneState.ORBIT_PLAYER or _state == DroneState.SCENIC_ISLAND:
		_gimbal_yaw_offset_rad = clampf(
			_gimbal_yaw_offset_rad - delta_px.x * LOOK_SENS_RAD_PER_PX,
			-1.35,
			1.35
		)
		_gimbal_pitch_rad = clampf(
			_gimbal_pitch_rad - delta_px.y * LOOK_SENS_RAD_PER_PX,
			MIN_GIMBAL_PITCH_RAD,
			MAX_GIMBAL_PITCH_RAD
		)


# ==============================================================================
# SIMULATION LOOP (JOLT LAYER-1 COLLISION AVOIDANCE IN _physics_process)
# ==============================================================================

func _physics_process(delta: float) -> void:
	if _state == DroneState.STOWED:
		return
	var dt := minf(delta, 0.05)
	_prev_velocity = _velocity
	_update_carrier_pad_velocity(dt)
	var should_exclude_carrier := false
	if _has_valid_carrier():
		if _state == DroneState.LAUNCHING:
			should_exclude_carrier = true
		elif _state == DroneState.RTH and _rth_phase == 2:
			should_exclude_carrier = (global_position.distance_to(_get_hand_hover_pos()) < CARRIER_LANDING_EXCLUDE_DIST_M)
	_sync_carrier_ray_exclude(should_exclude_carrier)

	match _state:
		DroneState.LAUNCHING:
			_tick_launching(dt)
		DroneState.MANUAL:
			_tick_manual(dt)
		DroneState.ORBIT_PLAYER:
			_tick_orbit_player(dt)
		DroneState.SCENIC_ISLAND:
			_tick_scenic_island(dt)
		DroneState.RTH:
			_tick_rth(dt)

	if _state == DroneState.STOWED:
		return

	# Gentle realistic LiPo battery consumption (stays playable >= 15% for long sightseeing sessions)
	var load_factor := 1.0 + (_velocity.length() / MAX_HORIZ_SPEED) * 0.45 + maxf(_velocity.y, 0.0) * 0.04
	_battery_pct = maxf(15.0, _battery_pct - dt * 0.008 * load_factor)

	_update_chassis_tilt(dt)
	_apply_rig_transforms(dt, false)
	_update_tpp_camera(dt, false)


func _process(delta: float) -> void:
	if _state == DroneState.STOWED:
		return
	var dt := minf(delta, 0.05)
	_anim_t += dt
	_hover_bob_phase += dt * 2.35

	# Update anti-collision rear tail strobe pulse (0 dynamic lights!)
	if _cached_airframe_mat != null:
		var strobe_wave := sin(_anim_t * 6.8)
		var strobe_val := 1.0 if strobe_wave > 0.72 else 0.0
		_cached_airframe_mat.set_shader_parameter("u_strobe", strobe_val)

	# Spin all 4 translucent rotor blur discs visibly in 1 MultiMeshInstance3D draw call
	var spd_ratio := clampf(_velocity.length() / MAX_HORIZ_SPEED, 0.0, 1.0)
	var climb_ratio := clampf(maxf(_velocity.y, 0.0) / MAX_VERT_SPEED, 0.0, 1.0)
	var spin_rate := 36.0 + spd_ratio * 10.0 + climb_ratio * 8.0
	_rotor_angle = wrapf(_rotor_angle + spin_rate * dt, 0.0, TAU)
	_update_rotor_multimesh()

	# Modulate 3D quadcopter buzz audio pitch gently with horizontal speed & climb rate
	if _buzz_audio != null and _buzz_audio.playing:
		var target_pitch := clampf(0.94 + spd_ratio * 0.22 + climb_ratio * 0.16, 0.86, 1.38)
		_buzz_audio.pitch_scale = lerpf(_buzz_audio.pitch_scale, target_pitch, clampf(dt * 8.0, 0.0, 1.0))


func _tick_launching(dt: float) -> void:
	_launch_elapsed += dt
	var u := clampf(_launch_elapsed / LAUNCH_DURATION_SEC, 0.0, 1.0)
	var on_carrier := _has_valid_carrier()
	if on_carrier:
		var pad_world := _carrier_pad_to_world(_carrier_local_pad)
		_launch_home_pos = pad_world
		_launch_start_pos = pad_world
		var min_carrier_hover_y := _get_carrier_base_y() + _carrier_launch_min_local_y
		var target_hover_y := clampf(
			maxf(maxf(pad_world.y + LAUNCH_HOVER_ABOVE_PLAYER_M, min_carrier_hover_y), _compute_min_altitude(pad_world.x, pad_world.z)),
			MIN_ALTITUDE_FLOOR,
			MAX_ALTITUDE
		)
		_launch_end_pos = Vector3(pad_world.x, target_hover_y, pad_world.z)

	# Smooth cubic ease-out lift from Commander's hand / moving carrier pad to +3.2m hover (with ceiling raycast guard!)
	var ease_u := 1.0 - pow(1.0 - u, 3.0)
	var next_pos := _launch_start_pos.lerp(_launch_end_pos, ease_u)
	var hit_ceiling := false
	if is_inside_tree() and _ray_query != null:
		var w3d := get_world_3d()
		if w3d != null and w3d.direct_space_state != null:
			var step_v := next_pos - global_position
			if step_v.length_squared() > 0.00001:
				var sdir := step_v.normalized()
				_ray_query.from = global_position
				_ray_query.to = next_pos + sdir * 0.45
				var hit: Dictionary = w3d.direct_space_state.intersect_ray(_ray_query)
				if not hit.is_empty():
					var hpos: Vector3 = hit["position"] as Vector3
					var hnorm: Vector3 = hit["normal"] as Vector3
					next_pos = hpos + hnorm * 0.45
					hit_ceiling = true
	if dt > 0.0001:
		_velocity = (next_pos - global_position) / dt
	global_position = next_pos
	_gimbal_yaw_offset_rad = lerp_angle(_gimbal_yaw_offset_rad, 0.0, clampf(dt * 8.0, 0.0, 1.0))

	if hit_ceiling or u >= 1.0:
		if not hit_ceiling:
			global_position = _launch_end_pos
		if on_carrier:
			var pvel := _get_carrier_pad_world_velocity()
			_velocity = Vector3(pvel.x, 0.0, pvel.z)
		else:
			_velocity = Vector3.ZERO
		_state = DroneState.MANUAL
		_sync_carrier_ray_exclude(false)


func _tick_manual(dt: float) -> void:
	var blocked := _is_input_blocked()
	var move_x := 0.0
	var move_z := 0.0
	var climb_in := 0.0

	if not blocked:
		var kb_x := float(Input.is_key_pressed(KEY_D)) - float(Input.is_key_pressed(KEY_A))
		var kb_z := float(Input.is_key_pressed(KEY_S)) - float(Input.is_key_pressed(KEY_W))
		var kb_up := float(Input.is_key_pressed(KEY_SPACE) or Input.is_key_pressed(KEY_E))
		var kb_dn := float(Input.is_key_pressed(KEY_SHIFT) or Input.is_key_pressed(KEY_Q))
		var kb_v := kb_up - kb_dn

		if absf(kb_x) > 0.01 or absf(kb_z) > 0.01:
			var kb_v2 := Vector2(kb_x, kb_z).limit_length(1.0)
			move_x = kb_v2.x
			move_z = kb_v2.y
		else:
			move_x = _touch_move_xy.x
			move_z = _touch_move_xy.y

		climb_in = kb_v if absf(kb_v) > 0.01 else _touch_vertical

		# Arrow keys yaw & gimbal pitch support for PC users without right-mouse drag
		var yaw_key := float(Input.is_key_pressed(KEY_LEFT)) - float(Input.is_key_pressed(KEY_RIGHT))
		if absf(yaw_key) > 0.01:
			_yaw = wrapf(_yaw + yaw_key * KEY_LOOK_YAW_SPEED * dt, -PI, PI)
		var pitch_key := float(Input.is_key_pressed(KEY_UP)) - float(Input.is_key_pressed(KEY_DOWN))
		if absf(pitch_key) > 0.01:
			_gimbal_pitch_rad = clampf(
				_gimbal_pitch_rad + pitch_key * KEY_LOOK_PITCH_SPEED * dt,
				MIN_GIMBAL_PITCH_RAD,
				MAX_GIMBAL_PITCH_RAD
			)
	else:
		_touch_move_xy = Vector2.ZERO
		_touch_vertical = 0.0

	_gimbal_yaw_offset_rad = lerp_angle(_gimbal_yaw_offset_rad, 0.0, clampf(dt * 8.0, 0.0, 1.0))

	# Camera/heading-relative horizontal flight velocity + carrier velocity inheritance when hovering within 30m!
	var yaw_basis := Basis(Vector3.UP, _yaw)
	var desired_h := yaw_basis * Vector3(move_x * MAX_HORIZ_SPEED, 0.0, move_z * MAX_HORIZ_SPEED)
	desired_h.y = 0.0

	var has_carrier_ff := false
	if _has_valid_carrier():
		var ship_dist_xz := Vector2(global_position.x - _carrier_node.global_position.x, global_position.z - _carrier_node.global_position.z).length()
		var pad_home := _get_home_pos()
		var pad_dist_xz := Vector2(global_position.x - pad_home.x, global_position.z - pad_home.z).length()
		var ship_fade_start := maxf(_carrier_hover_inherit_radius - 8.0, 0.0)
		var ff_ship := clampf(1.0 - maxf(ship_dist_xz - ship_fade_start, 0.0) / 8.0, 0.0, 1.0) if ship_dist_xz <= _carrier_hover_inherit_radius else 0.0
		var ff_pad := clampf(1.0 - maxf(pad_dist_xz - 22.0, 0.0) / 8.0, 0.0, 1.0) if pad_dist_xz <= CARRIER_HOVER_INHERIT_RADIUS_M else 0.0
		var ff_w := maxf(ff_ship, ff_pad)
		if ff_w > 0.0:
			var pad_v := _get_carrier_pad_world_velocity()
			desired_h += Vector3(pad_v.x, 0.0, pad_v.z) * ff_w
			has_carrier_ff = true

	# Soft radial range brake as Flycam approaches 1200m max range from Commander
	var home := _get_home_pos()
	var from_home := global_position - home
	var from_home_xz := Vector3(from_home.x, 0.0, from_home.z)
	var dist_xz := from_home_xz.length()
	if dist_xz > SOFT_RANGE_START_M and dist_xz > 0.001:
		var out_dir := from_home_xz / dist_xz
		var out_comp := desired_h.dot(out_dir)
		if out_comp > 0.0:
			var remain := clampf((MAX_RANGE_M - dist_xz) / (MAX_RANGE_M - SOFT_RANGE_START_M), 0.0, 1.0)
			desired_h -= out_dir * (out_comp * (1.0 - remain))

	var cur_h := Vector3(_velocity.x, 0.0, _velocity.z)
	var h_rate := HORIZ_ACCEL if desired_h.length_squared() > 0.01 else HORIZ_DECEL
	if has_carrier_ff:
		h_rate = maxf(h_rate, 32.0)
	cur_h = cur_h.move_toward(desired_h, h_rate * dt)

	var desired_vy := climb_in * MAX_VERT_SPEED
	var v_rate := VERT_ACCEL if absf(desired_vy) > 0.01 else VERT_DECEL
	var cur_vy := move_toward(_velocity.y, desired_vy, v_rate * dt)

	_velocity = Vector3(cur_h.x, cur_vy, cur_h.z)
	_move_with_collision_avoidance(dt)


func _tick_orbit_player(dt: float) -> void:
	var on_carrier := _has_valid_carrier()
	var orbit_center := _carrier_node.global_position if on_carrier else _get_home_pos()
	var look_pt := (orbit_center + Vector3(0.0, 7.5, 0.0)) if on_carrier else (orbit_center + Vector3(0.0, 1.4, 0.0))
	var radius := _carrier_orbit_radius if on_carrier else ORBIT_RADIUS_M
	var alt_off := _carrier_orbit_alt if on_carrier else ORBIT_ALT_OFFSET_M
	var ang_spd := CARRIER_ORBIT_ANGULAR_SPEED if on_carrier else ORBIT_ANGULAR_SPEED
	var cvel := _get_carrier_velocity() if on_carrier else Vector3.ZERO
	var cvel_h := Vector3(cvel.x, 0.0, cvel.z)

	_orbit_angle = wrapf(_orbit_angle + ang_spd * dt, -PI, PI)

	var target_x := orbit_center.x + cos(_orbit_angle) * radius
	var target_z := orbit_center.z + sin(_orbit_angle) * radius
	var target_y := clampf(
		orbit_center.y + alt_off,
		_compute_min_altitude(target_x, target_z),
		MAX_ALTITUDE
	)
	var target_pos := Vector3(target_x, target_y, target_z)
	if on_carrier:
		var tan_ff := Vector3(-sin(_orbit_angle), 0.0, cos(_orbit_angle)) * (radius * ang_spd)
		_steer_towards_target_ff(target_pos, MAX_HORIZ_SPEED, MAX_VERT_SPEED, dt, 3.6, cvel_h + tan_ff * 0.65, 34.0)
	else:
		_steer_towards_target(target_pos, MAX_HORIZ_SPEED, MAX_VERT_SPEED, dt, 3.2)

	# Smoothly face & track Commander / CSB 8002 below
	var to_cmd := look_pt - global_position
	var flat_dist := Vector2(to_cmd.x, to_cmd.z).length()
	if flat_dist > 0.5:
		var want_yaw := atan2(-to_cmd.x, -to_cmd.z)
		_yaw = lerp_angle(_yaw, want_yaw, clampf(dt * 4.5, 0.0, 1.0))
	var want_pitch := clampf(atan2(to_cmd.y, maxf(flat_dist, 0.5)), MIN_GIMBAL_PITCH_RAD, MAX_GIMBAL_PITCH_RAD)
	_gimbal_pitch_rad = lerpf(_gimbal_pitch_rad, want_pitch, clampf(dt * 4.5, 0.0, 1.0))
	_gimbal_yaw_offset_rad = lerp_angle(_gimbal_yaw_offset_rad, 0.0, clampf(dt * 2.5, 0.0, 1.0))


func _tick_scenic_island(dt: float) -> void:
	# Offshore Panoramic Carrier Tour: when > 950m from Truong Sa island center, orbit panoramically at 80m around CSB 8002!
	if _should_panoramic_orbit_carrier():
		var cpos := _carrier_node.global_position
		var cvel := _get_carrier_velocity()
		var cvel_h := Vector3(cvel.x, 0.0, cvel.z)
		_orbit_angle = wrapf(_orbit_angle + CARRIER_PANORAMIC_ANGULAR_SPEED * dt, -PI, PI)
		var target_x := cpos.x + cos(_orbit_angle) * _carrier_panoramic_radius
		var target_z := cpos.z + sin(_orbit_angle) * _carrier_panoramic_radius
		var target_y := clampf(
			cpos.y + _carrier_panoramic_alt + sin(_anim_t * 0.35) * 5.0,
			_compute_min_altitude(target_x, target_z),
			MAX_ALTITUDE
		)
		var tan_ff := Vector3(-sin(_orbit_angle), 0.0, cos(_orbit_angle)) * (_carrier_panoramic_radius * CARRIER_PANORAMIC_ANGULAR_SPEED)
		_steer_towards_target_ff(Vector3(target_x, target_y, target_z), MAX_HORIZ_SPEED, MAX_VERT_SPEED, dt, 4.5, cvel_h + tan_ff * 0.65, 34.0)

		var look_ship := cpos + Vector3(0.0, 7.0, 0.0)
		var to_ship := look_ship - global_position
		var flat_d := Vector2(to_ship.x, to_ship.z).length()
		if flat_d > 1.0:
			var want_y := atan2(-to_ship.x, -to_ship.z)
			_yaw = lerp_angle(_yaw, want_y, clampf(dt * 3.8, 0.0, 1.0))
		var want_p := clampf(atan2(to_ship.y, maxf(flat_d, 1.0)), MIN_GIMBAL_PITCH_RAD, MAX_GIMBAL_PITCH_RAD)
		_gimbal_pitch_rad = lerpf(_gimbal_pitch_rad, want_p, clampf(dt * 3.8, 0.0, 1.0))
		_gimbal_yaw_offset_rad = lerp_angle(_gimbal_yaw_offset_rad, 0.0, clampf(dt * 3.0, 0.0, 1.0))
		return

	var cur_target := _sample_scenic_spline(_scenic_dist)
	var dist_to_spline := global_position.distance_to(cur_target)
	# Only advance spline once drone smoothly intercepts the loop (zero teleporting!)
	if dist_to_spline < 26.0:
		_scenic_dist = fposmod(_scenic_dist + SCENIC_CRUISE_SPEED_MPS * dt, _scenic_total_len)
		cur_target = _sample_scenic_spline(_scenic_dist)

	var lead_target := _sample_scenic_spline(fposmod(_scenic_dist + 8.0, _scenic_total_len))
	var goal := cur_target if dist_to_spline >= 26.0 else lead_target
	_steer_towards_target(goal, SCENIC_CRUISE_SPEED_MPS, MAX_VERT_SPEED, dt, 4.0)

	# Smoothly orient drone body along flight heading while aiming camera/gimbal toward island heart (0, 6, -165)
	var hvel := Vector2(_velocity.x, _velocity.z)
	if hvel.length() > 1.2:
		var travel_yaw := atan2(-hvel.x, -hvel.y)
		_yaw = lerp_angle(_yaw, travel_yaw, clampf(dt * 2.8, 0.0, 1.0))

	var to_heart := SCENIC_LOOK_TARGET - global_position
	var flat_dist := Vector2(to_heart.x, to_heart.z).length()
	var heart_pitch := clampf(atan2(to_heart.y, maxf(flat_dist, 1.0)), MIN_GIMBAL_PITCH_RAD, MAX_GIMBAL_PITCH_RAD)
	_gimbal_pitch_rad = lerpf(_gimbal_pitch_rad, heart_pitch, clampf(dt * 3.8, 0.0, 1.0))
	if flat_dist > 6.0:
		var heart_yaw := atan2(-to_heart.x, -to_heart.z)
		var rel_yaw := wrapf(heart_yaw - _yaw, -PI, PI)
		_gimbal_yaw_offset_rad = lerp_angle(_gimbal_yaw_offset_rad, rel_yaw, clampf(dt * 3.8, 0.0, 1.0))
	else:
		_gimbal_yaw_offset_rad = lerp_angle(_gimbal_yaw_offset_rad, 0.0, clampf(dt * 2.5, 0.0, 1.0))


func _tick_rth(dt: float) -> void:
	_rth_timer += dt
	var on_carrier := _has_valid_carrier()
	var hand_pos := _get_hand_hover_pos()
	# Universal RTH failsafe across ALL 3 phases (0=climb, 1=cruise, 2=descend)
	if _rth_timer > RTH_FAILSAFE_SEC:
		global_position = hand_pos
		_complete_stow_internal(true)
		return
	var home_y := _get_home_pos().y
	var cvel := _get_carrier_pad_world_velocity() if on_carrier else Vector3.ZERO
	var cvel_h := Vector3(cvel.x, 0.0, cvel.z)
	var rth_floor_y := maxf(_carrier_rth_min_transit_y, _get_carrier_base_y() + _carrier_rth_min_transit_y)
	var min_transit_y := maxf(home_y + RTH_TRANSIT_CLEARANCE_M, rth_floor_y) if on_carrier else (home_y + RTH_TRANSIT_CLEARANCE_M)
	_rth_transit_y = clampf(
		maxf(_rth_transit_y, min_transit_y),
		_compute_min_altitude(global_position.x, global_position.z),
		MAX_ALTITUDE
	)

	match _rth_phase:
		0: # Phase 0: Climb safely to transit altitude (34.0m clears CSB 8002 28.12m radar mast + storm swell!)
			var climb_goal := Vector3(global_position.x, _rth_transit_y, global_position.z)
			if on_carrier:
				_steer_towards_target_ff(climb_goal, 8.0, MAX_VERT_SPEED, dt, 2.5, cvel_h, 34.0)
			else:
				_steer_towards_target(climb_goal, 6.0, MAX_VERT_SPEED, dt, 2.5)
			if global_position.y >= _rth_transit_y - 0.85 or _rth_timer > 6.0:
				_rth_phase = 1
		1: # Phase 1: Pursuit & align over moving carrier pad (24 m/s + true pad_vel feedforward including omega x r_pad!)
			var over_home := Vector3(hand_pos.x, _rth_transit_y, hand_pos.z)
			if on_carrier:
				_steer_towards_target_ff(over_home, CARRIER_RTH_PURSUIT_SPEED_MPS, MAX_VERT_SPEED, dt, 3.2, cvel_h, 38.0)
			else:
				_steer_towards_target(over_home, MAX_HORIZ_SPEED, MAX_VERT_SPEED, dt, 3.0)
			var to_home_xz := Vector2(hand_pos.x - global_position.x, hand_pos.z - global_position.z)
			if to_home_xz.length() > 1.0:
				var want_yaw := atan2(-to_home_xz.x, -to_home_xz.y)
				_yaw = lerp_angle(_yaw, want_yaw, clampf(dt * 5.0, 0.0, 1.0))
			_gimbal_pitch_rad = lerpf(_gimbal_pitch_rad, deg_to_rad(-38.0), clampf(dt * 4.0, 0.0, 1.0))
			_gimbal_yaw_offset_rad = lerp_angle(_gimbal_yaw_offset_rad, 0.0, clampf(dt * 5.0, 0.0, 1.0))
			var align_r := 2.25 if on_carrier else 1.25
			if to_home_xz.length() <= align_r:
				_rth_phase = 2
		2: # Phase 2: Smooth precision descent onto moving carrier pad (auto-recover <= 1.05m) or Commander hand
			var diff := hand_pos - global_position
			var dist := diff.length()
			var recover_r := CARRIER_RTH_RECOVER_DIST_M if on_carrier else 0.45
			if dist <= recover_r:
				global_position = hand_pos
				_complete_stow_internal(true)
				return

			var desired_v := Vector3.ZERO
			if on_carrier:
				var diff_h := Vector3(diff.x, 0.0, diff.z)
				var dist_h := diff_h.length()
				var close_h := clampf(dist_h * 3.8, 0.0, CARRIER_RTH_PURSUIT_SPEED_MPS)
				var desired_h := cvel_h + ((diff_h / dist_h) * close_h if dist_h > 0.01 else Vector3.ZERO)
				var vert_mag := clampf(maxf(absf(diff.y) * 2.2, 2.2), 0.0, 9.5)
				var desired_vy := signf(diff.y) * vert_mag + cvel.y
				desired_v = Vector3(desired_h.x, desired_vy, desired_h.z)
				_velocity = _velocity.move_toward(desired_v, 38.0 * dt)
			else:
				var approach_spd := clampf(dist * 2.2, 2.2, 8.5)
				desired_v = (diff / maxf(dist, 0.001)) * approach_spd
				_velocity = _velocity.move_toward(desired_v, 18.0 * dt)

			var step_rth := _velocity * dt
			var blocked_by_roof := false
			if is_inside_tree() and _ray_query != null and step_rth.length_squared() > 0.00001:
				var w3d := get_world_3d()
				if w3d != null and w3d.direct_space_state != null:
					var rdir := step_rth.normalized()
					_ray_query.from = global_position
					_ray_query.to = global_position + step_rth + rdir * 0.45
					var rhit: Dictionary = w3d.direct_space_state.intersect_ray(_ray_query)
					if not rhit.is_empty():
						var rpos: Vector3 = rhit["position"] as Vector3
						var rnorm: Vector3 = rhit["normal"] as Vector3
						global_position = rpos + rnorm * 0.45
						_velocity = Vector3.ZERO
						blocked_by_roof = true
			if blocked_by_roof:
				if dist < RTH_ROOF_STOW_MAX_DIST_M:
					# Standing under a canopy/roof within 8.0m -> stow safely without clipping!
					_complete_stow_internal(true)
					return
				# Blocked > 8.0m away from home -> climb clear and re-approach from above!
				_rth_transit_y = clampf(
					maxf(_rth_transit_y, global_position.y + 8.0),
					_compute_min_altitude(global_position.x, global_position.z),
					MAX_ALTITUDE
				)
				_rth_phase = 0
				return
			global_position += step_rth
			var want_yaw := atan2(-_launch_home_fwd.x, -_launch_home_fwd.z)
			if on_carrier:
				var cf := _get_player_flat_forward(_carrier_node)
				want_yaw = atan2(-cf.x, -cf.z)
			elif _player_ref != null and is_instance_valid(_player_ref):
				var pf := _get_player_flat_forward(_player_ref)
				want_yaw = atan2(-pf.x, -pf.z)
			_yaw = lerp_angle(_yaw, want_yaw, clampf(dt * 5.5, 0.0, 1.0))
			_gimbal_pitch_rad = lerpf(_gimbal_pitch_rad, deg_to_rad(-10.0), clampf(dt * 5.0, 0.0, 1.0))
			_gimbal_yaw_offset_rad = lerp_angle(_gimbal_yaw_offset_rad, 0.0, clampf(dt * 6.0, 0.0, 1.0))


func _steer_towards_target(target_pos: Vector3, max_h_spd: float, max_v_spd: float, dt: float, slow_radius: float) -> void:
	_steer_towards_target_ff(target_pos, max_h_spd, max_v_spd, dt, slow_radius, Vector3.ZERO, HORIZ_ACCEL)


func _steer_towards_target_ff(
	target_pos: Vector3,
	max_h_spd: float,
	max_v_spd: float,
	dt: float,
	slow_radius: float,
	ff_horiz_vel: Vector3,
	h_accel: float
) -> void:
	var diff := target_pos - global_position
	var diff_h := Vector3(diff.x, 0.0, diff.z)
	var dist_h := diff_h.length()
	var desired_h := Vector3(ff_horiz_vel.x, 0.0, ff_horiz_vel.z)
	if dist_h > 0.05:
		var spd_h := max_h_spd * clampf(dist_h / maxf(slow_radius, 0.5), 0.0, 1.0)
		desired_h += (diff_h / dist_h) * spd_h

	var desired_vy := clampf(diff.y * 2.4, -max_v_spd, max_v_spd)
	var cur_h := Vector3(_velocity.x, 0.0, _velocity.z).move_toward(desired_h, h_accel * dt)
	var cur_vy := move_toward(_velocity.y, desired_vy, VERT_ACCEL * dt)
	_velocity = Vector3(cur_h.x, cur_vy, cur_h.z)
	_move_with_collision_avoidance(dt)


func _move_with_collision_avoidance(dt: float) -> void:
	var cur_pos := global_position
	var step := _velocity * dt
	var space_state: PhysicsDirectSpaceState3D = null
	if is_inside_tree():
		var w3d := get_world_3d()
		if w3d != null:
			space_state = w3d.direct_space_state

	# 1. Forward / directional Layer-1 obstacle raycast -> smooth wall slide/stop
	if space_state != null and _ray_query != null and step.length_squared() > 0.000001:
		var step_len := step.length()
		var step_dir := step / step_len
		_ray_query.from = cur_pos
		_ray_query.to = cur_pos + step_dir * (step_len + WALL_CLEARANCE_M)
		var hit: Dictionary = space_state.intersect_ray(_ray_query)
		if not hit.is_empty():
			var hit_pos: Vector3 = hit["position"] as Vector3
			var hit_norm: Vector3 = hit["normal"] as Vector3
			var into_wall := _velocity.dot(hit_norm)
			if into_wall < 0.0:
				_velocity -= hit_norm * into_wall
			# Re-check slid step to guarantee zero clipping into buildings/masts
			var slid_step := _velocity * dt
			if slid_step.length_squared() > 0.000001:
				var slid_len := slid_step.length()
				var slid_dir := slid_step / slid_len
				_ray_query.from = cur_pos
				_ray_query.to = cur_pos + slid_dir * (slid_len + WALL_CLEARANCE_M)
				var hit2: Dictionary = space_state.intersect_ray(_ray_query)
				if not hit2.is_empty():
					step = Vector3.ZERO
					_velocity = Vector3.ZERO
				else:
					step = slid_step
			else:
				step = Vector3.ZERO
			# Gentle standoff push if already closer than wall clearance
			var dist_wall := cur_pos.distance_to(hit_pos)
			if dist_wall < WALL_CLEARANCE_M:
				cur_pos += hit_norm * (WALL_CLEARANCE_M - dist_wall) * 0.5

	var next_pos := cur_pos + step

	# 2. Downward Layer-1 raycast -> strict ground & rooftop clearance >= 1.6m
	if space_state != null and _ray_query != null:
		_ray_query.from = next_pos + Vector3(0.0, 0.35, 0.0)
		_ray_query.to = next_pos - Vector3(0.0, GROUND_CLEARANCE_M + 1.4, 0.0)
		var g_hit: Dictionary = space_state.intersect_ray(_ray_query)
		if not g_hit.is_empty():
			var g_pos: Vector3 = g_hit["position"] as Vector3
			var min_clear_y := g_pos.y + GROUND_CLEARANCE_M
			if next_pos.y < min_clear_y:
				next_pos.y = min_clear_y
				if _velocity.y < 0.0:
					_velocity.y = 0.0

		# Upward ceiling/overhang safety check when climbing
		if _velocity.y > 0.1:
			_ray_query.from = next_pos
			_ray_query.to = next_pos + Vector3(0.0, 0.95, 0.0)
			var c_hit: Dictionary = space_state.intersect_ray(_ray_query)
			if not c_hit.is_empty():
				var c_pos: Vector3 = c_hit["position"] as Vector3
				next_pos.y = minf(next_pos.y, c_pos.y - 0.75)
				_velocity.y = 0.0

	# 3. Strict altitude floor [max(3.5, wave_y + 1.8) .. 220.0m]
	var min_alt := _compute_min_altitude(next_pos.x, next_pos.z)
	if next_pos.y < min_alt:
		next_pos.y = min_alt
		if _velocity.y < 0.0:
			_velocity.y = 0.0
	elif next_pos.y > MAX_ALTITUDE:
		next_pos.y = MAX_ALTITUDE
		if _velocity.y > 0.0:
			_velocity.y = 0.0

	# 4. Hard radial range clamp <= 1200.0m from Commander
	var home := _get_home_pos()
	var off_xz := Vector2(next_pos.x - home.x, next_pos.z - home.z)
	var dist_xz := off_xz.length()
	if dist_xz > MAX_RANGE_M:
		var clamped_xz := off_xz * (MAX_RANGE_M / dist_xz)
		next_pos.x = home.x + clamped_xz.x
		next_pos.z = home.z + clamped_xz.y
		var out_n := Vector3(off_xz.x / dist_xz, 0.0, off_xz.y / dist_xz)
		var out_v := _velocity.dot(out_n)
		if out_v > 0.0:
			_velocity -= out_n * out_v

	global_position = next_pos


func _update_chassis_tilt(dt: float) -> void:
	var inv_yaw := Basis(Vector3.UP, -_yaw)
	var local_vel := inv_yaw * Vector3(_velocity.x, 0.0, _velocity.z)
	var accel_w := (_velocity - _prev_velocity) / maxf(dt, 0.008)
	var local_acc := inv_yaw * Vector3(accel_w.x, 0.0, accel_w.z)

	# Forward (-Z) velocity/accel tilts nose down (-X rot); Right (+X) strafe banks right (-Z rot)
	var pitch_drive := clampf((local_vel.z / MAX_HORIZ_SPEED) * 0.72 + (local_acc.z / 28.0) * 0.38, -1.0, 1.0)
	var roll_drive := clampf((-local_vel.x / MAX_HORIZ_SPEED) * 0.72 + (-local_acc.x / 28.0) * 0.38, -1.0, 1.0)
	var target_pitch := pitch_drive * MAX_TILT_RAD
	var target_roll := roll_drive * MAX_TILT_RAD

	var blend := clampf(dt * 7.5, 0.0, 1.0)
	_chassis_pitch = lerpf(_chassis_pitch, target_pitch, blend)
	_chassis_roll = lerpf(_chassis_roll, target_roll, blend)


func _apply_rig_transforms(_dt: float, immediate: bool) -> void:
	rotation = Vector3(0.0, _yaw, 0.0)
	var hover_y := sin(_hover_bob_phase) * 0.028 if not immediate else 0.0
	if _chassis_pivot != null:
		_chassis_pivot.position = Vector3(0.0, hover_y, 0.0)
		_chassis_pivot.rotation = Vector3(_chassis_pitch, 0.0, _chassis_roll)

	# 3-axis stabilized belly gimbal: stays horizon-locked while tracking hover height & look angle
	if _gimbal_yaw_pivot != null:
		_gimbal_yaw_pivot.position = Vector3(0.0, -0.052 + hover_y, -0.148)
		_gimbal_yaw_pivot.rotation = Vector3(0.0, _gimbal_yaw_offset_rad, 0.0)
	if _gimbal_pitch_pivot != null:
		_gimbal_pitch_pivot.rotation = Vector3(_gimbal_pitch_rad, 0.0, 0.0)


func _update_tpp_camera(dt: float, immediate: bool) -> void:
	if _tpp_cam == null:
		return

	var drone_pos := global_position
	var cam_fwd := _get_heading_forward()
	var desired_cam_pos := Vector3.ZERO
	var desired_look := Vector3.ZERO

	if _state == DroneState.SCENIC_ISLAND:
		var look_center := (_carrier_node.global_position + Vector3(0.0, 7.0, 0.0)) if _should_panoramic_orbit_carrier() else SCENIC_LOOK_TARGET
		var to_heart := look_center - drone_pos
		var flat_h := Vector3(to_heart.x, 0.0, to_heart.z)
		if flat_h.length_squared() > 25.0:
			var away_dir := (-flat_h).normalized()
			desired_cam_pos = drone_pos + away_dir * 2.45 + Vector3(0.0, 0.72, 0.0)
			desired_look = drone_pos + flat_h.normalized() * 14.0 + Vector3(0.0, -3.5, 0.0)
		else:
			desired_cam_pos = drone_pos - cam_fwd * 2.35 + Vector3(0.0, 0.72, 0.0)
			desired_look = drone_pos + cam_fwd * 6.0 + Vector3(0.0, -0.8, 0.0)
	else:
		# Close smooth follow behind & slightly above Flycam showing quadcopter + spinning rotors + island ahead
		var pitch_lift := clampf(-sin(_gimbal_pitch_rad) * 0.85, -0.20, 0.95)
		desired_cam_pos = drone_pos - cam_fwd * 2.25 + Vector3(0.0, 0.62 + pitch_lift * 0.45, 0.0)
		var look_dir := (Basis(Vector3.UP, _yaw + _gimbal_yaw_offset_rad) * Basis(Vector3.RIGHT, _gimbal_pitch_rad)) * Vector3.FORWARD
		desired_look = drone_pos + look_dir * 7.5

	# Prevent TPP follow camera from clipping inside walls/roofs on Layer 1
	if is_inside_tree() and _ray_query != null:
		var w3d := get_world_3d()
		if w3d != null and w3d.direct_space_state != null:
			_ray_query.from = drone_pos
			_ray_query.to = desired_cam_pos
			var cam_hit: Dictionary = w3d.direct_space_state.intersect_ray(_ray_query)
			if not cam_hit.is_empty():
				var hp: Vector3 = cam_hit["position"] as Vector3
				var hn: Vector3 = cam_hit["normal"] as Vector3
				desired_cam_pos = hp + hn * 0.25

	if immediate or not _tpp_cam_initialized:
		_tpp_cam_pos = desired_cam_pos
		_tpp_cam_look = desired_look
		_tpp_cam_initialized = true
	else:
		var pos_blend := clampf(dt * 9.5, 0.0, 1.0)
		var look_blend := clampf(dt * 12.0, 0.0, 1.0)
		_tpp_cam_pos = _tpp_cam_pos.lerp(desired_cam_pos, pos_blend)
		_tpp_cam_look = _tpp_cam_look.lerp(desired_look, look_blend)

	var target_xf := Transform3D(Basis.IDENTITY, _tpp_cam_pos)
	if _tpp_cam_pos.distance_squared_to(_tpp_cam_look) > 0.01:
		target_xf = target_xf.looking_at(_tpp_cam_look, Vector3.UP)

	# Smoothly blend from Commander's view into drone TPP during the 0.85s LAUNCHING sequence
	if _state == DroneState.LAUNCHING and _launch_has_prev_cam:
		var u := clampf(_launch_elapsed / LAUNCH_DURATION_SEC, 0.0, 1.0)
		var s := u * u * (3.0 - 2.0 * u)
		var blended_origin := _launch_cam_start_xf.origin.lerp(target_xf.origin, s)
		var blended_quat := _launch_cam_start_xf.basis.get_rotation_quaternion().slerp(target_xf.basis.get_rotation_quaternion(), s)
		_tpp_cam.global_transform = Transform3D(Basis(blended_quat), blended_origin)
	else:
		_tpp_cam.global_transform = target_xf


func _complete_stow_internal(emit_signal_flag: bool) -> void:
	if _rmb_looking:
		_rmb_looking = false
		if _game_state != null and _game_state.has_method("release_mouse_capture"):
			_game_state.call("release_mouse_capture")
	_state = DroneState.STOWED
	visible = false
	_velocity = Vector3.ZERO
	_prev_velocity = Vector3.ZERO
	_touch_move_xy = Vector2.ZERO
	_touch_vertical = 0.0
	_tpp_cam_initialized = false
	if _tpp_cam != null:
		_tpp_cam.current = false
	if _gimbal_cam != null:
		_gimbal_cam.current = false
	if _buzz_audio != null and _buzz_audio.playing:
		_buzz_audio.stop()
	_clear_carrier_binding()
	if emit_signal_flag:
		drone_recalled.emit()


# ==============================================================================
# HELPERS: CARRIER BINDING, ALTITUDE, HOME POSITION, CAMERA LENS, SPLINE, TELEMETRY
# ==============================================================================

func _has_valid_carrier() -> bool:
	return _carrier_node != null and is_instance_valid(_carrier_node)


func _clear_carrier_binding() -> void:
	_carrier_node = null
	_carrier_local_pad = Vector3.ZERO
	_carrier_has_hull_xf = false
	_reset_carrier_profile_defaults()
	_carrier_exclude_rids.clear()
	_carrier_rids_excluded_active = false
	_has_prev_carrier_pad = false
	_carrier_pad_vel = Vector3.ZERO
	if _ray_query != null:
		_ray_query.exclude = []


func _reset_carrier_profile_defaults() -> void:
	_carrier_label = CARRIER_LABEL_DEFAULT
	_carrier_orbit_radius = CARRIER_ORBIT_RADIUS_M
	_carrier_orbit_alt = CARRIER_ORBIT_ALT_OFFSET_M
	_carrier_panoramic_radius = CARRIER_PANORAMIC_RADIUS_M
	_carrier_panoramic_alt = CARRIER_PANORAMIC_ALT_OFFSET_M
	_carrier_rth_min_transit_y = CARRIER_RTH_MIN_TRANSIT_ALT_M
	_carrier_launch_min_local_y = CARRIER_LAUNCH_MIN_LOCAL_Y
	_carrier_open_aft_z = CARRIER_OPEN_AFT_Z_DEFAULT
	_carrier_hover_inherit_radius = CARRIER_HOVER_INHERIT_RADIUS_M


func _load_carrier_profile(carrier: Node3D) -> void:
	_reset_carrier_profile_defaults()
	if carrier == null or not is_instance_valid(carrier):
		return
	if not carrier.has_method("get_drone_carrier_profile"):
		return
	var prof_v: Variant = carrier.call("get_drone_carrier_profile")
	if not (prof_v is Dictionary):
		return
	var prof := prof_v as Dictionary
	var lbl := str(prof.get("label", CARRIER_LABEL_DEFAULT)).strip_edges()
	if not lbl.is_empty():
		_carrier_label = lbl
	_carrier_orbit_radius = maxf(24.0, float(prof.get("orbit_radius", CARRIER_ORBIT_RADIUS_M)))
	_carrier_orbit_alt = maxf(14.0, float(prof.get("orbit_alt", CARRIER_ORBIT_ALT_OFFSET_M)))
	_carrier_panoramic_radius = maxf(40.0, float(prof.get("panoramic_radius", CARRIER_PANORAMIC_RADIUS_M)))
	_carrier_panoramic_alt = maxf(18.0, float(prof.get("panoramic_alt", CARRIER_PANORAMIC_ALT_OFFSET_M)))
	_carrier_rth_min_transit_y = maxf(20.0, float(prof.get("rth_min_transit_y", CARRIER_RTH_MIN_TRANSIT_ALT_M)))
	_carrier_launch_min_local_y = maxf(6.0, float(prof.get("launch_min_local_y", CARRIER_LAUNCH_MIN_LOCAL_Y)))
	_carrier_open_aft_z = float(prof.get("open_aft_z", CARRIER_OPEN_AFT_Z_DEFAULT))
	_carrier_hover_inherit_radius = maxf(20.0, float(prof.get("hover_inherit_radius", CARRIER_HOVER_INHERIT_RADIUS_M)))


func _carrier_pad_to_world(local_pt: Vector3) -> Vector3:
	if not _has_valid_carrier():
		return _launch_home_pos
	if _carrier_has_hull_xf:
		var hull_xf_v: Variant = _carrier_node.call("get_hull_world_transform")
		if hull_xf_v is Transform3D:
			return (hull_xf_v as Transform3D) * local_pt
	return _carrier_node.to_global(local_pt)


func _carrier_world_to_local(world_pt: Vector3) -> Vector3:
	if not _has_valid_carrier():
		return Vector3.ZERO
	if _carrier_has_hull_xf:
		var hull_xf_v: Variant = _carrier_node.call("get_hull_world_transform")
		if hull_xf_v is Transform3D:
			return (hull_xf_v as Transform3D).affine_inverse() * world_pt
	return _carrier_node.to_local(world_pt)


func _get_carrier_base_y() -> float:
	if not _has_valid_carrier():
		return 0.0
	if _carrier_has_hull_xf:
		var hull_xf_v: Variant = _carrier_node.call("get_hull_world_transform")
		if hull_xf_v is Transform3D:
			return (hull_xf_v as Transform3D).origin.y
	return _carrier_node.global_position.y


func _sync_carrier_ray_exclude(should_exclude: bool) -> void:
	if _ray_query == null:
		return
	var want := should_exclude and not _carrier_exclude_rids.is_empty()
	if want == _carrier_rids_excluded_active:
		return
	_carrier_rids_excluded_active = want
	_ray_query.exclude = _carrier_exclude_rids if want else []


func _update_carrier_pad_velocity(dt: float) -> void:
	if not _has_valid_carrier():
		_has_prev_carrier_pad = false
		_carrier_pad_vel = Vector3.ZERO
		return
	var cur_pad_w := _carrier_pad_to_world(_carrier_local_pad)
	if _has_prev_carrier_pad and dt > 0.0001:
		var raw_vel := (cur_pad_w - _prev_carrier_pad_world) / dt
		if raw_vel.length() <= 40.0:
			_carrier_pad_vel = _carrier_pad_vel.lerp(raw_vel, clampf(dt * 12.0, 0.0, 1.0))
		else:
			_carrier_pad_vel = _get_carrier_velocity()
	else:
		_carrier_pad_vel = _get_carrier_velocity()
		_has_prev_carrier_pad = true
	_prev_carrier_pad_world = cur_pad_w


func _get_carrier_pad_world_velocity() -> Vector3:
	if _has_valid_carrier() and _has_prev_carrier_pad:
		return _carrier_pad_vel
	return _get_carrier_velocity()


func _collect_carrier_rids(carrier: Node3D) -> Array[RID]:
	var rids: Array[RID] = []
	if carrier == null or not is_instance_valid(carrier):
		return rids
	var stack: Array[Node] = [carrier]
	while not stack.is_empty():
		var n: Node = stack.pop_back()
		if n is CollisionObject3D:
			rids.append((n as CollisionObject3D).get_rid())
		for c in n.get_children():
			stack.push_back(c)
	return rids


func _get_carrier_velocity() -> Vector3:
	if _has_valid_carrier() and _carrier_node.has_method("get_world_velocity"):
		var v: Variant = _carrier_node.call("get_world_velocity")
		if v is Vector3:
			return v as Vector3
	return Vector3.ZERO


func _should_panoramic_orbit_carrier() -> bool:
	if not _has_valid_carrier():
		return false
	var isl_c := Vector2(0.0, -240.0)
	if _ocean_physics != null:
		var cv: Variant = _ocean_physics.get("ISLAND_CENTER")
		if cv is Vector2:
			isl_c = cv as Vector2
	var carrier_xz := Vector2(_carrier_node.global_position.x, _carrier_node.global_position.z)
	return carrier_xz.distance_to(isl_c) > CARRIER_PANORAMIC_ISLAND_DIST_M


func _compute_min_altitude(wx: float, wz: float) -> float:
	var wave_y := 0.0
	if _ocean_physics != null and _ocean_physics.has_method("get_wave_height"):
		wave_y = float(_ocean_physics.call("get_wave_height", wx, wz))
	return maxf(MIN_ALTITUDE_FLOOR, wave_y + WAVE_CLEARANCE_M)


func _get_home_pos() -> Vector3:
	if _has_valid_carrier():
		return _carrier_pad_to_world(_carrier_local_pad)
	if _player_ref != null and is_instance_valid(_player_ref):
		return _player_ref.global_position
	return _launch_home_pos


func _get_hand_hover_pos() -> Vector3:
	if _has_valid_carrier():
		return _carrier_pad_to_world(_carrier_local_pad)
	if _player_ref != null and is_instance_valid(_player_ref):
		var pfwd := _get_player_flat_forward(_player_ref)
		return _player_ref.global_position + pfwd * HAND_FWD_OFFSET_M + Vector3(0.0, HAND_UP_OFFSET_M, 0.0)
	return _launch_home_pos + _launch_home_fwd * HAND_FWD_OFFSET_M + Vector3(0.0, HAND_UP_OFFSET_M, 0.0)


func _get_player_flat_forward(player: Node3D) -> Vector3:
	var pfwd := -player.global_transform.basis.z
	pfwd.y = 0.0
	if pfwd.length_squared() < 0.0001:
		return Vector3.FORWARD
	return pfwd.normalized()


func _get_heading_forward() -> Vector3:
	var h_yaw := _yaw + _gimbal_yaw_offset_rad
	return Vector3(-sin(h_yaw), 0.0, -cos(h_yaw))


func _is_input_blocked() -> bool:
	if _game_state != null and _game_state.has_method("is_gameplay_input_blocked"):
		return bool(_game_state.call("is_gameplay_input_blocked"))
	return false


func _sync_active_camera() -> void:
	if _tpp_cam == null or _gimbal_cam == null:
		return
	if _cam_mode == "eo" or _cam_mode == "ir":
		_tpp_cam.current = false
		_gimbal_cam.current = true
		_gimbal_cam.make_current()
	else:
		_gimbal_cam.current = false
		_tpp_cam.current = true
		_tpp_cam.make_current()


func _apply_camera_lens_settings() -> void:
	var target_fov := 64.0
	if _zoom_mult >= 3.5:
		target_fov = 17.0
	elif _zoom_mult >= 1.8:
		target_fov = 34.0
	else:
		target_fov = 64.0

	if _gimbal_cam != null:
		_gimbal_cam.fov = target_fov
		_gimbal_cam.environment = _ir_env if _cam_mode == "ir" else null
	if _tpp_cam != null:
		# Keep TPP view framed cleanly while giving subtle optical tightening if zoomed
		var tpp_fov := 64.0 if _zoom_mult < 1.5 else (48.0 if _zoom_mult < 3.0 else 36.0)
		_tpp_cam.fov = tpp_fov


func _get_telemetry_flight_mode_id() -> String:
	match _state:
		DroneState.STOWED:
			return "stowed"
		DroneState.LAUNCHING, DroneState.MANUAL:
			return "manual"
		DroneState.ORBIT_PLAYER:
			return "orbit_player"
		DroneState.SCENIC_ISLAND:
			return "scenic_island"
		DroneState.RTH:
			return "rth"
	return "manual"


func _build_status_text(alt_m: float, spd_mps: float, dist_m: float) -> String:
	var on_carrier := _has_valid_carrier()
	match _state:
		DroneState.STOWED:
			return "FLYCAM THU GỌN · SẴN SÀNG TRIỂN KHAI"
		DroneState.LAUNCHING:
			if on_carrier:
				return "FLYCAM CẤT CÁNH TỪ %s · ALT %dM" % [_carrier_label, roundi(alt_m)]
			return "FLYCAM CẤT CÁNH · ALT %dM" % roundi(alt_m)
		DroneState.MANUAL:
			return "FLYCAM TỰ LÁI · ALT %dM · %d M/S · CÁCH %dM" % [roundi(alt_m), roundi(spd_mps), roundi(dist_m)]
		DroneState.ORBIT_PLAYER:
			if on_carrier:
				return "FLYCAM QUỸ ĐẠO %s · R=%dM · ALT %dM" % [_carrier_label, roundi(_carrier_orbit_radius), roundi(alt_m)]
			return "FLYCAM QUỸ ĐẠO THỦ TRƯỞNG · R=28M · ALT %dM" % roundi(alt_m)
		DroneState.SCENIC_ISLAND:
			if _should_panoramic_orbit_carrier():
				return "FLYCAM TOÀN CẢNH %s · R=%dM · ALT %dM" % [_carrier_label, roundi(_carrier_panoramic_radius), roundi(alt_m)]
			return "FLYCAM NGẮM TOÀN CẢNH ĐẢO TRƯỜNG SA · ALT %dM" % roundi(alt_m)
		DroneState.RTH:
			if on_carrier:
				return "FLYCAM RTH · ĐANG HẠ CÁNH VỀ BOONG %s (%dM)" % [_carrier_label, roundi(dist_m)]
			return "FLYCAM RTH · ĐANG BAY VỀ THỦ TRƯỞNG (%dM)" % roundi(dist_m)
	return "FLYCAM THỦ TRƯỞNG"


func _precompute_scenic_spline() -> void:
	_scenic_points.resize(SCENIC_SPLINE_SAMPLES)
	_scenic_arc_lens.resize(SCENIC_SPLINE_SAMPLES + 1)
	var n_wp := SCENIC_WAYPOINTS.size()
	var total := 0.0
	_scenic_arc_lens[0] = 0.0

	for i in range(SCENIC_SPLINE_SAMPLES):
		var u_global: float = (float(i) / float(SCENIC_SPLINE_SAMPLES)) * float(n_wp)
		var seg: int = int(floorf(u_global)) % n_wp
		var local_t: float = u_global - floorf(u_global)
		var p0: Vector3 = SCENIC_WAYPOINTS[(seg - 1 + n_wp) % n_wp]
		var p1: Vector3 = SCENIC_WAYPOINTS[seg]
		var p2: Vector3 = SCENIC_WAYPOINTS[(seg + 1) % n_wp]
		var p3: Vector3 = SCENIC_WAYPOINTS[(seg + 2) % n_wp]
		var pt := _eval_catmull_rom_centripetal(p0, p1, p2, p3, local_t)
		pt.y = clampf(pt.y, SCENIC_ALT_MIN_M, SCENIC_ALT_MAX_M)
		_scenic_points[i] = pt
		if i > 0:
			total += _scenic_points[i - 1].distance_to(pt)
			_scenic_arc_lens[i] = total

	total += _scenic_points[SCENIC_SPLINE_SAMPLES - 1].distance_to(_scenic_points[0])
	_scenic_arc_lens[SCENIC_SPLINE_SAMPLES] = total
	_scenic_total_len = maxf(total, 1.0)


func _eval_catmull_rom_centripetal(p0: Vector3, p1: Vector3, p2: Vector3, p3: Vector3, t: float) -> Vector3:
	var t0 := 0.0
	var t1 := t0 + pow(maxf(p0.distance_to(p1), 0.01), 0.5)
	var t2 := t1 + pow(maxf(p1.distance_to(p2), 0.01), 0.5)
	var t3 := t2 + pow(maxf(p2.distance_to(p3), 0.01), 0.5)
	var u := lerpf(t1, t2, clampf(t, 0.0, 1.0))

	var a1 := p0 * ((t1 - u) / (t1 - t0)) + p1 * ((u - t0) / (t1 - t0))
	var a2 := p1 * ((t2 - u) / (t2 - t1)) + p2 * ((u - t1) / (t2 - t1))
	var a3 := p2 * ((t3 - u) / (t3 - t2)) + p3 * ((u - t2) / (t3 - t2))

	var b1 := a1 * ((t2 - u) / (t2 - t0)) + a2 * ((u - t0) / (t2 - t0))
	var b2 := a2 * ((t3 - u) / (t3 - t1)) + a3 * ((u - t1) / (t3 - t1))
	return b1 * ((t2 - u) / (t2 - t1)) + b2 * ((u - t1) / (t2 - t1))


func _sample_scenic_spline(dist_m: float) -> Vector3:
	if _scenic_points.is_empty():
		return SCENIC_WAYPOINTS[0]
	var d := fposmod(dist_m, _scenic_total_len)
	var lo := 0
	var hi := SCENIC_SPLINE_SAMPLES - 1
	while lo < hi:
		var mid := (lo + hi + 1) >> 1
		if _scenic_arc_lens[mid] <= d:
			lo = mid
		else:
			hi = mid - 1
	var seg_start := _scenic_arc_lens[lo]
	var seg_end := _scenic_arc_lens[lo + 1]
	var seg_len := maxf(seg_end - seg_start, 0.001)
	var frac := clampf((d - seg_start) / seg_len, 0.0, 1.0)
	var p_a := _scenic_points[lo]
	var p_b := _scenic_points[(lo + 1) % SCENIC_SPLINE_SAMPLES]
	return p_a.lerp(p_b, frac)


func _find_nearest_scenic_dist(pos: Vector3) -> float:
	if _scenic_points.is_empty():
		return 0.0
	var best_idx := 0
	var best_d2 := INF
	for i in range(SCENIC_SPLINE_SAMPLES):
		var d2 := pos.distance_squared_to(_scenic_points[i])
		if d2 < best_d2:
			best_d2 = d2
			best_idx = i
	return _scenic_arc_lens[best_idx]


# ==============================================================================
# PROCEDURAL 3D RIG, CAMERAS & IR ENVIRONMENT (0 DYNAMIC LIGHTS, 3 DRAW CALLS)
# ==============================================================================

func _build_drone_rig() -> void:
	_chassis_pivot = Node3D.new()
	_chassis_pivot.name = "ChassisPivot"
	add_child(_chassis_pivot)

	# DC 1: Static faceted Mavic-style military quadcopter body + arms + skids + emissive LEDs
	_body_mesh_inst = MeshInstance3D.new()
	_body_mesh_inst.name = "AirframeMesh"
	_body_mesh_inst.mesh = _cached_body_mesh
	_body_mesh_inst.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	_body_mesh_inst.layers = 1
	_chassis_pivot.add_child(_body_mesh_inst)

	# DC 2: 3-axis stabilized belly camera gimbal (yaw + pitch pivots)
	_gimbal_yaw_pivot = Node3D.new()
	_gimbal_yaw_pivot.name = "GimbalYawPivot"
	_gimbal_yaw_pivot.position = Vector3(0.0, -0.052, -0.148)
	add_child(_gimbal_yaw_pivot)

	_gimbal_pitch_pivot = Node3D.new()
	_gimbal_pitch_pivot.name = "GimbalPitchPivot"
	_gimbal_pitch_pivot.position = Vector3(0.0, -0.024, 0.0)
	_gimbal_yaw_pivot.add_child(_gimbal_pitch_pivot)

	_gimbal_mesh_inst = MeshInstance3D.new()
	_gimbal_mesh_inst.name = "GimbalCamMesh"
	_gimbal_mesh_inst.mesh = _cached_gimbal_mesh
	_gimbal_mesh_inst.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	_gimbal_mesh_inst.layers = 1
	_gimbal_pitch_pivot.add_child(_gimbal_mesh_inst)

	# DC 3: 4 Counter-rotating translucent rotor blur discs via 1 MultiMeshInstance3D
	var mm := MultiMesh.new()
	mm.transform_format = MultiMesh.TRANSFORM_3D
	mm.mesh = _cached_rotor_mesh
	mm.instance_count = 4

	_rotors_mm = MultiMeshInstance3D.new()
	_rotors_mm.name = "RotorBlurMultiMesh"
	_rotors_mm.multimesh = mm
	_rotors_mm.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	_rotors_mm.layers = 1
	_chassis_pivot.add_child(_rotors_mm)
	_update_rotor_multimesh()


func _update_rotor_multimesh() -> void:
	if _rotors_mm == null or _rotors_mm.multimesh == null:
		return
	var mm := _rotors_mm.multimesh
	for i in range(4):
		var ang := _rotor_angle * MOTOR_SPIN_DIRS[i] + float(i) * 0.7854
		var b := Basis(Vector3.UP, ang)
		mm.set_instance_transform(i, Transform3D(b, MOTOR_OFFSETS[i]))


func _build_cameras_and_ir_env() -> void:
	# Smooth trailing TPP follow camera (top_level = true for silky damped world tracking)
	_tpp_cam = Camera3D.new()
	_tpp_cam.name = "FlycamTPPCamera"
	_tpp_cam.top_level = true
	_tpp_cam.cull_mask = 1
	_tpp_cam.fov = 64.0
	_tpp_cam.near = 0.15
	_tpp_cam.far = 3600.0
	_tpp_cam.current = false
	add_child(_tpp_cam)

	# 1st-person stabilized belly optical EO/IR gimbal camera
	_gimbal_cam = Camera3D.new()
	_gimbal_cam.name = "FlycamGimbalCamera"
	_gimbal_cam.position = Vector3(0.0, 0.0, -0.068)
	_gimbal_cam.cull_mask = 1
	_gimbal_cam.fov = 64.0
	_gimbal_cam.near = 0.15
	_gimbal_cam.far = 3600.0
	_gimbal_cam.current = false
	_gimbal_pitch_pivot.add_child(_gimbal_cam)

	# Tactical IR thermal camera Environment (0 dynamic lights, Forward Mobile Metal native!)
	_ir_env = Environment.new()
	_ir_env.background_mode = Environment.BG_COLOR
	_ir_env.background_color = Color(0.06, 0.08, 0.10)
	_ir_env.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	_ir_env.ambient_light_color = Color(0.90, 0.74, 0.48)
	_ir_env.ambient_light_energy = 1.05
	_ir_env.tonemap_mode = Environment.TONE_MAPPER_ACES
	_ir_env.adjustment_enabled = true
	_ir_env.adjustment_brightness = 1.08
	_ir_env.adjustment_contrast = 1.38
	_ir_env.adjustment_saturation = 0.22
	_ir_env.fog_enabled = true
	_ir_env.fog_light_color = Color(0.14, 0.12, 0.09)
	_ir_env.fog_density = 0.00052


# ==============================================================================
# PROCEDURAL 16-BIT PCM 3D QUADCOPTER BUZZ AUDIO (ZERO EXTERNAL ASSETS, 0 LEAKS)
# ==============================================================================

func _setup_quadcopter_audio() -> void:
	_buzz_audio = AudioStreamPlayer3D.new()
	_buzz_audio.name = "QuadcopterBuzzAudio3D"
	_buzz_audio.unit_size = 7.5
	_buzz_audio.max_distance = 72.0
	_buzz_audio.volume_db = -11.5
	_buzz_audio.attenuation_filter_cutoff_hz = 4800.0
	add_child(_buzz_audio)

	if not _is_headless:
		_buzz_wav = _gen_quadcopter_buzz_wav(AUDIO_DURATION_SEC)
		_buzz_audio.stream = _buzz_wav


func _start_buzz_audio() -> void:
	if _is_headless or _buzz_audio == null or _buzz_wav == null:
		return
	if _buzz_audio.stream == null:
		_buzz_audio.stream = _buzz_wav
	_buzz_audio.pitch_scale = 0.96
	if not _buzz_audio.playing:
		_buzz_audio.play()


func _gen_quadcopter_buzz_wav(duration: float) -> AudioStreamWAV:
	var fade_n := int(AUDIO_FADE_SEC * float(AUDIO_SAMPLE_RATE))
	var base_n := int(duration * float(AUDIO_SAMPLE_RATE))
	var n := base_n + fade_n
	var samples := PackedFloat32Array()
	samples.resize(n)

	var rng := RandomNumberGenerator.new()
	rng.seed = 20261204
	var lp1 := 0.0
	var lp2 := 0.0
	# 4 slightly detuned quadcopter brushless motor blade-pass fundamentals (246..298Hz) + gentle air wash
	var f0 := 246.0
	var f1 := 262.0
	var f2 := 278.0
	var f3 := 296.0
	for i in range(n):
		var t := float(i) / float(AUDIO_SAMPLE_RATE)
		var white := rng.randf_range(-1.0, 1.0)
		lp1 += (white - lp1) * 0.16
		lp2 += (lp1 - lp2) * 0.22
		var rotors := (
			sin(TAU * f0 * t) * 0.22
			+ sin(TAU * f1 * t + 0.7) * 0.20
			+ sin(TAU * f2 * t + 1.5) * 0.19
			+ sin(TAU * f3 * t + 2.3) * 0.17
			+ sin(TAU * (f0 * 2.0) * t) * 0.08
			+ sin(TAU * (f2 * 2.0) * t) * 0.06
		)
		var beat := 0.90 + 0.10 * sin(TAU * (4.0 / duration) * t)
		samples[i] = clampf((rotors * 0.42 + lp2 * 0.30) * beat, -0.78, 0.78)

	# Seamless cosine crossfade tail -> head (zero clicks/pops on loop!)
	var buf := PackedByteArray()
	buf.resize(base_n * 2)
	for i in range(base_n):
		var s := samples[i]
		if i < fade_n:
			var u := float(i) / float(fade_n)
			var w_in := 0.5 - 0.5 * cos(PI * u)
			s = samples[i] * w_in + samples[base_n + i] * (1.0 - w_in)
		var v := clampi(int(roundf(s * 32767.0)), -32767, 32767)
		buf[i * 2] = v & 0xFF
		buf[i * 2 + 1] = (v >> 8) & 0xFF

	var wav := AudioStreamWAV.new()
	wav.format = AudioStreamWAV.FORMAT_16_BITS
	wav.mix_rate = AUDIO_SAMPLE_RATE
	wav.stereo = false
	wav.data = buf
	wav.loop_mode = AudioStreamWAV.LOOP_FORWARD
	wav.loop_begin = 0
	wav.loop_end = base_n
	return wav


# ==============================================================================
# CACHED PROCEDURAL MILITARY QUADCOPTER MESH BUILDERS (SURFACETOOL)
# ==============================================================================

func _ensure_cached_assets() -> void:
	if _cached_airframe_mat == null:
		var sh := Shader.new()
		sh.code = """shader_type spatial;
render_mode cull_back, diffuse_burley, specular_schlick_ggx;

uniform float u_strobe = 0.0;

void fragment() {
	float emit_const = step(0.45, UV.x) * (1.0 - step(0.85, UV.x));
	float emit_strobe = step(0.85, UV.x);
	float glass_mask = step(0.5, UV.y);
	ALBEDO = COLOR.rgb;
	ROUGHNESS = mix(0.78, 0.14, glass_mask);
	SPECULAR = mix(0.20, 0.62, glass_mask);
	METALLIC = mix(0.08, 0.16, glass_mask);
	float em_gain = emit_const * 2.4 + emit_strobe * (0.85 + 2.35 * u_strobe);
	EMISSION = COLOR.rgb * em_gain;
}
"""
		_cached_airframe_mat = ShaderMaterial.new()
		_cached_airframe_mat.shader = sh

	if _cached_rotor_mat == null:
		_cached_rotor_mat = StandardMaterial3D.new()
		_cached_rotor_mat.vertex_color_use_as_albedo = true
		_cached_rotor_mat.albedo_color = Color.WHITE
		_cached_rotor_mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
		_cached_rotor_mat.cull_mode = BaseMaterial3D.CULL_DISABLED
		_cached_rotor_mat.depth_draw_mode = BaseMaterial3D.DEPTH_DRAW_DISABLED
		_cached_rotor_mat.roughness = 0.78
		_cached_rotor_mat.metallic = 0.04
		_cached_rotor_mat.metallic_specular = 0.20

	if _cached_body_mesh == null:
		_cached_body_mesh = _build_quadcopter_body_mesh()
	if _cached_gimbal_mesh == null:
		_cached_gimbal_mesh = _build_gimbal_mesh()
	if _cached_rotor_mesh == null:
		_cached_rotor_mesh = _build_rotor_blur_mesh()


func _build_quadcopter_body_mesh() -> ArrayMesh:
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)

	var c_ti := Color(0.24, 0.27, 0.31)        # Matte military titanium-grey body
	var c_ti_hi := Color(0.30, 0.34, 0.39)     # Faceted upper stealth deck
	var c_dark := Color(0.13, 0.15, 0.19)      # Graphite underbelly, hinges, motors
	var c_arm := Color(0.21, 0.24, 0.28)       # Carbon-titanium folding arms
	var c_orange := Color(0.95, 0.34, 0.08)    # Aviation safety-orange trim accents
	var c_metal := Color(0.46, 0.50, 0.54)     # Brushed rotor shafts & rings
	var c_glass := Color(0.04, 0.06, 0.10)     # Obstacle avoidance optical sensors
	var c_led_green := Color(0.16, 1.0, 0.40)  # Front directional green LEDs
	var c_led_red := Color(1.0, 0.20, 0.14)    # Rear directional red LEDs & strobe
	var c_led_bat := Color(0.22, 0.96, 0.70)   # 4-segment battery pack indicator strip

	var uv_matte := Vector2(0.0, 0.0)
	var uv_glass := Vector2(0.0, 1.0)
	var uv_emit := Vector2(0.6, 0.0)
	var uv_strobe := Vector2(1.0, 0.0)

	# 1. Sleek Faceted Mavic-Style Central Fuselage (-Z nose to +Z tail)
	_st_box(st, Vector3(0.0, 0.005, 0.005), Vector3(0.142, 0.066, 0.250), c_ti, uv_matte)
	# Faceted upper stealth canopy shell (tapered crown)
	_st_box(st, Vector3(0.0, 0.042, -0.015), Vector3(0.118, 0.022, 0.225), c_ti_hi, uv_matte)
	# Tapered armored nose cowl overhanging belly gimbal
	_st_box(st, Vector3(0.0, 0.014, -0.148), Vector3(0.116, 0.052, 0.072), c_ti, uv_matte)
	_st_box(st, Vector3(0.0, 0.038, -0.152), Vector3(0.094, 0.016, 0.064), c_ti_hi, uv_matte)
	# Aviation safety-orange nose chevron brow stripe & twin forward obstacle sensor eyes
	_st_box(st, Vector3(0.0, 0.047, -0.140), Vector3(0.082, 0.007, 0.026), c_orange, uv_matte)
	for sx: float in [-1.0, 1.0]:
		_st_sphere(st, Vector3(sx * 0.036, 0.018, -0.184), 0.012, c_glass, uv_glass, 8, 4)
		_st_box(st, Vector3(sx * 0.074, 0.008, -0.005), Vector3(0.014, 0.034, 0.205), c_dark, uv_matte)
		_st_box(st, Vector3(sx * 0.082, 0.020, -0.015), Vector3(0.006, 0.012, 0.165), c_orange, uv_matte)

	# Tapered rear fuselage & dark underbelly optical-flow sensor bay
	_st_box(st, Vector3(0.0, -0.002, 0.148), Vector3(0.106, 0.052, 0.062), c_dark, uv_matte)
	_st_box(st, Vector3(0.0, -0.032, 0.010), Vector3(0.112, 0.016, 0.215), c_dark, uv_matte)
	_st_sphere(st, Vector3(0.0, -0.040, 0.030), 0.014, c_glass, uv_glass, 8, 4)

	# 2. Top Removable Smart Battery Pack + 4-Segment Emissive Charge Indicator Strip
	_st_box(st, Vector3(0.0, 0.054, 0.048), Vector3(0.096, 0.024, 0.150), c_dark, uv_matte)
	_st_box(st, Vector3(0.0, 0.064, 0.046), Vector3(0.084, 0.009, 0.132), c_ti, uv_matte)
	for bi in range(4):
		var bz := 0.012 + float(bi) * 0.022
		_st_box(st, Vector3(0.0, 0.070, bz), Vector3(0.028, 0.005, 0.011), c_led_bat, uv_emit)

	# Twin rear swept datalink antennas + pulsing red tail anti-collision beacon
	for sx: float in [-1.0, 1.0]:
		_st_beam(st, Vector3(sx * 0.034, 0.032, 0.168), Vector3(sx * 0.052, 0.098, 0.212), 0.007, 0.007, c_dark, uv_matte)
		_st_sphere(st, Vector3(sx * 0.052, 0.098, 0.212), 0.007, c_orange, uv_matte, 6, 3)
	_st_box(st, Vector3(0.0, 0.012, 0.182), Vector3(0.038, 0.012, 0.008), c_led_red, uv_strobe)

	# 3. Four Swept Folding Arms, Hinge Knuckles, Brushless Motor Pods & Directional Nav LEDs
	var arm_roots: Array[Vector3] = [
		Vector3(-0.068,  0.016, -0.072),
		Vector3( 0.068,  0.016, -0.072),
		Vector3(-0.062, -0.006,  0.088),
		Vector3( 0.062, -0.006,  0.088),
	]
	for i in range(4):
		var root_p: Vector3 = arm_roots[i]
		var pod_top: Vector3 = MOTOR_OFFSETS[i]
		var pod_center := pod_top + Vector3(0.0, -0.024, 0.0)
		var is_front := (i < 2)
		# Folding knuckle joint + orange hinge pin
		_st_cylinder(st, root_p, 0.019, 0.019, 0.032, c_dark, uv_matte, 8)
		_st_cylinder(st, root_p + Vector3(0.0, 0.017, 0.0), 0.011, 0.011, 0.006, c_orange, uv_matte, 8)
		# Tapered swept carbon-titanium folding boom + aviation orange tactical band
		var mid_a := root_p.lerp(pod_center, 0.42)
		var mid_b := root_p.lerp(pod_center, 0.62)
		_st_beam(st, root_p, mid_a, 0.024, 0.022, c_arm, uv_matte)
		_st_beam(st, mid_a, mid_b, 0.022, 0.020, c_orange, uv_matte)
		_st_beam(st, mid_b, pod_center, 0.020, 0.018, c_arm, uv_matte)
		# Motor pod housing, cooling ring & brushed rotor mast nut
		_st_cylinder(st, pod_center, 0.030, 0.027, 0.042, c_dark, uv_matte, 10)
		_st_cylinder(st, pod_center + Vector3(0.0, 0.012, 0.0), 0.032, 0.032, 0.008, c_ti_hi, uv_matte, 10)
		_st_cylinder(st, pod_top + Vector3(0.0, 0.004, 0.0), 0.010, 0.014, 0.014, c_metal, uv_matte, 8)
		# Integrated directional nav LED under motor pod (Green Front / Red Rear, 0 dynamic lights!)
		var led_col := c_led_green if is_front else c_led_red
		_st_cylinder(st, pod_center + Vector3(0.0, -0.024, 0.0), 0.016, 0.012, 0.010, led_col, uv_emit, 8)

	# 4. Tactical Landing Skids (clean side runners + orange skid bumpers)
	for sx: float in [-1.0, 1.0]:
		var f_top := Vector3(sx * 0.215, 0.018, -0.180)
		var f_bot := Vector3(sx * 0.195, -0.115, -0.175)
		var r_top := Vector3(sx * 0.145, -0.012, 0.138)
		var r_bot := Vector3(sx * 0.165, -0.115, 0.140)
		_st_beam(st, f_top, f_bot, 0.015, 0.015, c_dark, uv_matte)
		_st_beam(st, r_top, r_bot, 0.013, 0.013, c_dark, uv_matte)
		# Horizontal skid rail connecting front & rear legs
		var rail_f := Vector3(sx * 0.195, -0.118, -0.205)
		var rail_r := Vector3(sx * 0.165, -0.118,  0.168)
		_st_beam(st, rail_f, rail_r, 0.015, 0.012, c_arm, uv_matte)
		_st_box(st, rail_f, Vector3(0.020, 0.016, 0.024), c_orange, uv_matte)
		_st_box(st, rail_r, Vector3(0.018, 0.016, 0.022), c_orange, uv_matte)

	# Belly gimbal vibration-damping bracket under nose
	_st_box(st, Vector3(0.0, -0.036, -0.145), Vector3(0.064, 0.018, 0.056), c_dark, uv_matte)

	st.generate_normals()
	var arr_mesh: ArrayMesh = st.commit()
	arr_mesh.surface_set_material(0, _cached_airframe_mat)
	return arr_mesh


func _build_gimbal_mesh() -> ArrayMesh:
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)

	var c_ti := Color(0.24, 0.27, 0.31)
	var c_dark := Color(0.12, 0.14, 0.18)
	var c_bezel := Color(0.42, 0.46, 0.50)
	var c_orange := Color(0.95, 0.34, 0.08)
	var c_lens := Color(0.03, 0.06, 0.11)
	var c_led := Color(0.18, 1.0, 0.44)

	var uv_matte := Vector2(0.0, 0.0)
	var uv_glass := Vector2(0.0, 1.0)
	var uv_emit := Vector2(0.6, 0.0)

	# Stabilized U-yoke neck & armored EO/IR optical camera pod
	_st_box(st, Vector3(0.0, 0.026, 0.008), Vector3(0.056, 0.012, 0.036), c_dark, uv_matte)
	for sx: float in [-1.0, 1.0]:
		_st_box(st, Vector3(sx * 0.036, 0.008, 0.004), Vector3(0.010, 0.038, 0.022), c_dark, uv_matte)
	_st_box(st, Vector3(0.0, 0.0, 0.0), Vector3(0.062, 0.054, 0.066), c_ti, uv_matte)
	# Protruding optical lens barrel & metallic bezel ring facing -Z
	_st_cylinder_z(st, Vector3(0.0, -0.002, -0.038), 0.023, 0.020, c_dark, uv_matte, 12)
	_st_cylinder_z(st, Vector3(0.0, -0.002, -0.049), 0.024, 0.005, c_bezel, uv_matte, 12)
	_st_cylinder_z(st, Vector3(0.0, -0.002, -0.044), 0.0245, 0.004, c_orange, uv_matte, 12)
	# Recessed glossy dark optical glass lens element + micro thermal eye + record LED
	_st_disc(st, Vector3(0.0, -0.002, -0.0525), 0.0175, Vector3.FORWARD, c_lens, uv_glass, 12)
	_st_disc(st, Vector3(0.020, 0.014, -0.034), 0.007, Vector3.FORWARD, c_lens, uv_glass, 8)
	_st_box(st, Vector3(-0.021, 0.016, -0.034), Vector3(0.007, 0.005, 0.004), c_led, uv_emit)

	st.generate_normals()
	var arr_mesh: ArrayMesh = st.commit()
	arr_mesh.surface_set_material(0, _cached_airframe_mat)
	return arr_mesh


func _build_rotor_blur_mesh() -> ArrayMesh:
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)

	var r_outer := 0.140
	var r_ring_in := 0.125
	var r_hub := 0.018
	var segs := 20
	var c_disc := Color(0.15, 0.18, 0.22, 0.24)
	var c_blade := Color(0.08, 0.10, 0.13, 0.56)
	var c_tip_ring := Color(0.96, 0.38, 0.10, 0.44)
	var uv0 := Vector2.ZERO

	# Translucent circular motion-blur disc + crisp safety-orange tip arc ring
	for i in range(segs):
		var a0 := (float(i) / float(segs)) * TAU
		var a1 := (float(i + 1) / float(segs)) * TAU
		var d0 := Vector3(cos(a0), 0.0, sin(a0))
		var d1 := Vector3(cos(a1), 0.0, sin(a1))
		_st_quad(st, d0 * r_hub, d1 * r_hub, d1 * r_ring_in, d0 * r_ring_in, Vector3.UP, c_disc, uv0)
		_st_quad(st, d0 * r_ring_in, d1 * r_ring_in, d1 * r_outer, d0 * r_outer, Vector3.UP, c_tip_ring, uv0)

	# 2 opposing swept rotor blade motion-streaks slightly above disc so spin reads unmistakably
	for bi in range(2):
		var base_a := float(bi) * PI
		var a_lead := base_a - 0.16
		var a_trail := base_a + 0.16
		var p_in0 := Vector3(cos(a_lead) * r_hub, 0.002, sin(a_lead) * r_hub)
		var p_in1 := Vector3(cos(a_trail) * r_hub, 0.002, sin(a_trail) * r_hub)
		var p_out0 := Vector3(cos(a_lead) * r_ring_in, 0.002, sin(a_lead) * r_ring_in)
		var p_out1 := Vector3(cos(a_trail) * r_ring_in, 0.002, sin(a_trail) * r_ring_in)
		_st_quad(st, p_in0, p_in1, p_out1, p_out0, Vector3.UP, c_blade, uv0)

	st.generate_normals()
	var arr_mesh: ArrayMesh = st.commit()
	arr_mesh.surface_set_material(0, _cached_rotor_mat)
	return arr_mesh


# ==============================================================================
# LOW-LEVEL SURFACETOOL GEOMETRY HELPERS (OUTWARD WINDING GUARANTEED)
# ==============================================================================

func _st_tri(st: SurfaceTool, a: Vector3, b: Vector3, c: Vector3, hint: Vector3, col: Color, uv: Vector2) -> void:
	var n := (c - a).cross(b - a)
	st.set_color(col)
	st.set_uv(uv)
	if n.dot(hint) >= 0.0:
		st.add_vertex(a)
		st.add_vertex(b)
		st.add_vertex(c)
	else:
		st.add_vertex(a)
		st.add_vertex(c)
		st.add_vertex(b)


func _st_quad(st: SurfaceTool, p00: Vector3, p10: Vector3, p11: Vector3, p01: Vector3, hint: Vector3, col: Color, uv: Vector2) -> void:
	_st_tri(st, p00, p10, p11, hint, col, uv)
	_st_tri(st, p00, p11, p01, hint, col, uv)


func _st_box(st: SurfaceTool, center: Vector3, size: Vector3, col: Color, uv: Vector2) -> void:
	_st_box_xf(st, Transform3D.IDENTITY, center, size, col, uv)


func _st_box_xf(st: SurfaceTool, xf: Transform3D, local_center: Vector3, size: Vector3, col: Color, uv: Vector2) -> void:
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

	_st_quad(st, p011, p111, p101, p001,  dz, col, uv)
	_st_quad(st, p110, p010, p000, p100, -dz, col, uv)
	_st_quad(st, p111, p110, p100, p101,  dx, col, uv)
	_st_quad(st, p010, p011, p001, p000, -dx, col, uv)
	_st_quad(st, p010, p110, p111, p011,  dy, col, uv)
	_st_quad(st, p001, p101, p100, p000, -dy, col, uv)


func _st_beam(st: SurfaceTool, a: Vector3, b: Vector3, w: float, h: float, col: Color, uv: Vector2) -> void:
	var diff := b - a
	var length := diff.length()
	if length < 0.002:
		return
	var dir := diff / length
	var up_ref := Vector3.RIGHT if absf(dir.y) > 0.95 else Vector3.UP
	var rx := up_ref.cross(dir).normalized()
	var ry := dir.cross(rx).normalized()
	var xf := Transform3D(Basis(rx, ry, dir), (a + b) * 0.5)
	_st_box_xf(st, xf, Vector3.ZERO, Vector3(w, h, length), col, uv)


func _st_cylinder(st: SurfaceTool, center: Vector3, top_r: float, bot_r: float, height: float, col: Color, uv: Vector2, segs: int = 8) -> void:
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
		_st_quad(st, t0, t1, b1, b0, (d0 + d1).normalized(), col, uv)
		_st_tri(st, top_c, t1, t0, Vector3.UP, col, uv)
		_st_tri(st, bot_c, b0, b1, Vector3.DOWN, col, uv)


func _st_cylinder_z(st: SurfaceTool, center: Vector3, rad: float, length_z: float, col: Color, uv: Vector2, segs: int = 10) -> void:
	var hz := length_z * 0.5
	var fc := center + Vector3(0.0, 0.0, -hz)
	var bc := center + Vector3(0.0, 0.0,  hz)
	for i in range(segs):
		var a0 := (float(i) / float(segs)) * TAU
		var a1 := (float(i + 1) / float(segs)) * TAU
		var d0 := Vector3(cos(a0), sin(a0), 0.0)
		var d1 := Vector3(cos(a1), sin(a1), 0.0)
		var f0 := fc + d0 * rad
		var f1 := fc + d1 * rad
		var b0 := bc + d0 * rad
		var b1 := bc + d1 * rad
		_st_quad(st, f0, f1, b1, b0, (d0 + d1).normalized(), col, uv)
		_st_tri(st, fc, f1, f0, Vector3.FORWARD, col, uv)
		_st_tri(st, bc, b0, b1, Vector3.BACK, col, uv)


func _st_sphere(st: SurfaceTool, center: Vector3, rad: float, col: Color, uv: Vector2, segs: int = 8, rings: int = 4) -> void:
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
				_st_tri(st, v00, v11, v01, hint, col, uv)
			elif ri == rings - 1:
				_st_tri(st, v00, v10, v01, hint, col, uv)
			else:
				_st_quad(st, v00, v10, v11, v01, hint, col, uv)


func _st_disc(st: SurfaceTool, center: Vector3, rad: float, normal: Vector3, col: Color, uv: Vector2, segs: int = 10) -> void:
	var n := normal.normalized()
	var ref := Vector3.RIGHT if absf(n.y) > 0.9 else Vector3.UP
	var u := ref.cross(n).normalized()
	var v := n.cross(u).normalized()
	for i in range(segs):
		var a0 := (float(i) / float(segs)) * TAU
		var a1 := (float(i + 1) / float(segs)) * TAU
		var p0 := center + (u * cos(a0) + v * sin(a0)) * rad
		var p1 := center + (u * cos(a1) + v * sin(a1)) * rad
		_st_tri(st, center, p0, p1, n, col, uv)
