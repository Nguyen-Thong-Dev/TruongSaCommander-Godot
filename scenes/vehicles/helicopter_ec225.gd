extends Node3D
class_name HelicopterEC225

## Rideable EC-225 Super Puma Naval Helicopter parked on Helipad H (128.0, 2.66, -266.0).
## V8.6.0 Realistic-Balanced 6-Phase Flight Dynamics (AviationKinematics, zero-alloc 60 Hz):
## 1) SPOOL_UP (7.5s S-curve 0->1.0 / >=4.5s from 0.42 idle + subtle torque shake)
## 2) HOVER_CHECK (1.2 m/s lift to 5.5m AGL, 2.0s IGE check) -> CLIMB_OUT (2.4 m/s^2, 3.8 m/s climb)
## 3) CRUISE (54 m/s, <=58 m/s, 74/80m alt) / TOUR_ISLAND (30.5 m/s tangent orbit, <=0.29 G)
## 4) APPROACH_FLARE (480m 8.0 deg glideslope, 1.8 m/s^2 braking -> +9..+12 deg nose-up flare to 7.0m hover)
## 5) FINAL_DESCEND (IGE ground_effect_sink_rate -> 0.45 m/s gentle touchdown, 0 snap)
## 6) SPOOL_DOWN (8.0s smooth RPM coast-down on normal landing; skip_flight snaps safely)
## Zero dynamic lights (emissive nav lights & strobes only), zero per-frame allocations.

signal flight_announcement(message: String)
signal flight_completed(pad_name: String)

enum PadLocation {
	TRUONG_SA,
	DK1_PLATFORM,
	OIL_RIG,
}

enum FlightMode {
	PARKED,
	TOUR_ISLAND,
	FLY_TO_DK1,
	FLY_TO_TRUONG_SA,
	FLY_TO_OIL_RIG,
}

enum FlightPhase {
	IDLE,
	SPOOL_UP,
	HOVER_CHECK,
	CLIMB_OUT,
	CRUISE_OR_TOUR,
	APPROACH_FLARE,
	FINAL_DESCEND,
}

const PAD_TRUONG_SA := Vector3(128.0, 2.66, -266.0)
const PAD_DK1 := Vector3(1555.0, 17.5, 1315.0)
const PAD_OIL_RIG := Vector3(220.0, 24.50, 2600.0)
const OIL_RIG_POS := Vector3(220.0, 0.0, 2620.0)
const DISEMBARK_TRUONG_SA := Vector3(122.0, 2.74, -260.5)
const DISEMBARK_DK1 := Vector3(1561.0, 17.58, 1320.5)
const DISEMBARK_OIL_RIG := Vector3(226.5, 24.58, 2606.0)

const CALLSIGN: String = "EC-225"
const HELIPAD_CLEAR_ALT_M: float = 35.0
const ISLAND_HOLD_CENTER := Vector3(240.0, 68.0, 180.0)
const ISLAND_HOLD_RADIUS_M: float = 175.0
const ISLAND_HOLD_SPEED_MPS: float = 26.0

const INTERACT_RADIUS: float = 10.0
const TOUR_DURATION_SEC: float = 78.0
const TOUR_ALTITUDE: float = 58.0
const DK1_LEG_DURATION_SEC: float = 74.0
const DK1_CRUISE_ALTITUDE: float = 74.0      # >= 34m below VN-8618 (108..118m)
const OIL_RIG_LEG_DURATION_SEC: float = 86.0
const OIL_RIG_CRUISE_ALTITUDE: float = 80.0  # >= 32m below VN-8618 (112..118m)
const CRUISE_SPEED_MPS: float = 54.0         # 194 km/h (Realistic-Balanced 50-56 m/s, strictly <= 58 m/s)
const TOUR_SPEED_MPS: float = 30.5           # 110 km/h scenic orbit (30-34 m/s, <= 0.29 G)
const SPOOL_UP_FULL_SEC: float = 7.5
const SPOOL_UP_IDLE_SEC: float = 4.8         # >= 4.5s from 0.42 boarded idle -> 1.0
const SPOOL_DOWN_SEC: float = 8.0
const HOVER_CHECK_AGL_M: float = 5.5
const HOVER_CHECK_HOLD_SEC: float = 2.0
const APPROACH_TRIGGER_DIST_M: float = 480.0
const APPROACH_HOVER_AGL_M: float = 7.0
const APPROACH_GLIDE_TAN: float = 0.14054    # tan(8.0 deg) glideslope
const APPROACH_DECEL_MPS2: float = 1.80
const IDLE_BOARDED_RPM: float = 0.42
const SLING_HOVER_MIN_XZ_M: float = 22.0
const SLING_HOVER_MIN_Y_M: float = 18.0
const MAX_DISEMBARK_DECK_HEIGHT_M: float = 2.5

var _hull_root: Node3D = null
var _hull_collider_shape: CollisionShape3D = null
var _main_rotor: Node3D = null
var _tail_rotor: Node3D = null
var _rotor_blur_disc: MeshInstance3D = null
var _rotor_blur_mat: StandardMaterial3D = null
var _strobe_mat: StandardMaterial3D = null
var _beacon_mat: StandardMaterial3D = null

var _orbit_pivot: Node3D = null
var _orbit_cam: Camera3D = null
var _cabin_pivot: Node3D = null
var _cabin_cam: Camera3D = null

var _player_controlling: bool = false
var _player_ref: Node3D = null
var _is_cabin_cam: bool = false

var _current_pad: PadLocation = PadLocation.TRUONG_SA
var _flight_mode: FlightMode = FlightMode.PARKED
var _phase: FlightPhase = FlightPhase.IDLE
var _phase_t: float = 0.0
var _hover_hold_t: float = 0.0
var _spool_eff_up_sec: float = SPOOL_UP_FULL_SEC
var _spool_down_eff_sec: float = SPOOL_DOWN_SEC
var _flight_elapsed: float = 0.0
var _flight_duration: float = 0.0
var _flight_start_pos: Vector3 = PAD_TRUONG_SA
var _flight_dest_pos: Vector3 = PAD_TRUONG_SA
var _flight_dest_pad: PadLocation = PadLocation.TRUONG_SA
var _flight_cruise_alt: float = DK1_CRUISE_ALTITUDE
var _smooth_land_target: Vector3 = PAD_TRUONG_SA
var _descent_start_pos: Vector3 = PAD_TRUONG_SA
var _in_descent_phase: bool = false

var _vel: Vector3 = Vector3.ZERO
var _prev_vel: Vector3 = Vector3.ZERO
var _accel: Vector3 = Vector3.ZERO
var _cur_yaw: float = -PI * 0.25  # Parked facing NW toward island skyline
var _cur_yaw_rate: float = 0.0
var _cur_pitch: float = 0.0
var _cur_roll: float = 0.0
var _torque_shake_pitch: float = 0.0
var _torque_shake_roll: float = 0.0
var _rotor_rpm: float = 0.0
var _cur_speed_mps: float = 0.0
var _prev_pos: Vector3 = PAD_TRUONG_SA
var _anim_t: float = 0.0

var _tour_center_xz: Vector2 = Vector2(0.0, -215.0)
var _tour_rx: float = 335.0
var _tour_rz: float = 325.0
var _tour_alt: float = TOUR_ALTITUDE
var _tour_angle: float = 0.0
var _tour_traveled_rad: float = 0.0
var _tour_dir: float = -1.0
var _leg_total_dist: float = 2130.0

## Camera orbit & cabin pan state (driven by screen touch look drag)
var _game_state: Node = null
var _atc_ref: Node = null
var _has_helipad_clearance: bool = false
var _helipad_clearance_purpose: String = ""
var _waiting_helipad_takeoff: bool = false
var _waiting_helipad_landing: bool = false
var _atc_retry_t: float = 0.0
var _atc_lock_refresh_t: float = 0.0
var _hold_orbit_angle: float = 0.0
var _hold_announced: bool = false
var _orbit_yaw: float = 0.55
var _orbit_pitch: float = -0.26
var _orbit_dist: float = 18.5
var _cam_idle_timer: float = 0.0
var _cabin_yaw: float = 0.0
var _cabin_pitch: float = -0.06
var _touch_look_sens: float = 0.0052
var _rmb_looking: bool = false


func _ready() -> void:
	_game_state = get_node_or_null("/root/GameState")
	add_to_group("interactable_vehicles")
	global_position = PAD_TRUONG_SA
	_prev_pos = PAD_TRUONG_SA
	_get_atc_ref()
	_build_helicopter_visuals()
	_setup_cameras()
	_apply_pose()


func _exit_tree() -> void:
	if _atc_ref != null and is_instance_valid(_atc_ref) and _atc_ref.has_method("release_helipad"):
		_atc_ref.call("release_helipad", CALLSIGN)
	_atc_ref = null
	_has_helipad_clearance = false
	_helipad_clearance_purpose = ""
	_waiting_helipad_takeoff = false
	_waiting_helipad_landing = false
	_player_ref = null
	_game_state = null
	_hull_root = null
	_hull_collider_shape = null
	_main_rotor = null
	_tail_rotor = null
	_rotor_blur_disc = null
	_rotor_blur_mat = null
	_strobe_mat = null
	_beacon_mat = null
	_orbit_pivot = null
	_orbit_cam = null
	_cabin_pivot = null
	_cabin_cam = null


func _process(delta: float) -> void:
	var dt := minf(delta, 0.05)
	if dt <= 0.0:
		return
	_anim_t += dt
	_torque_shake_pitch = 0.0
	_torque_shake_roll = 0.0

	match _flight_mode:
		FlightMode.PARKED:
			_tick_parked(dt)
		FlightMode.TOUR_ISLAND:
			_tick_tour_island(dt)
		FlightMode.FLY_TO_DK1, FlightMode.FLY_TO_TRUONG_SA, FlightMode.FLY_TO_OIL_RIG:
			_tick_pad_transfer(dt)

	if dt > 0.0001:
		var raw_spd := _vel.length()
		if _flight_mode == FlightMode.PARKED and raw_spd < 0.05:
			raw_spd = (global_position - _prev_pos).length() / dt
		_cur_speed_mps = lerpf(_cur_speed_mps, raw_spd, clampf(dt * 8.0, 0.0, 1.0))
	_prev_pos = global_position

	_apply_pose()
	_update_rotors_and_lights(dt)
	_update_cameras(dt)

	if _has_helipad_clearance:
		_atc_lock_refresh_t += dt
		if _atc_lock_refresh_t >= 1.0:
			_atc_lock_refresh_t = 0.0
			var atc := _get_atc_ref()
			if atc != null and atc.has_method("refresh_helipad_lock"):
				atc.call("refresh_helipad_lock", CALLSIGN)

	# Keep boarded player synced seamlessly to cabin seat while riding
	if _player_controlling and _player_ref != null and is_instance_valid(_player_ref):
		_player_ref.global_position = global_position + Vector3(0.0, 1.6, 0.0)


func _unhandled_input(event: InputEvent) -> void:
	if not _player_controlling:
		return
	if GameState.is_gameplay_input_blocked():
		if _rmb_looking:
			_rmb_looking = false
			GameState.release_mouse_capture()
		return
	if event is InputEventMouseButton:
		var mb := event as InputEventMouseButton
		if mb.device == InputEvent.DEVICE_ID_EMULATION:
			return
		if mb.button_index == MOUSE_BUTTON_RIGHT:
			_rmb_looking = mb.pressed
			if _rmb_looking:
				_cam_idle_timer = 0.0
				Input.set_mouse_mode(Input.MOUSE_MODE_CAPTURED)
			else:
				GameState.release_mouse_capture()
			get_viewport().set_input_as_handled()
		elif mb.button_index == MOUSE_BUTTON_WHEEL_UP and mb.pressed and not _is_cabin_cam:
			_orbit_dist = clampf(_orbit_dist - 1.8, 11.5, 32.0)
			get_viewport().set_input_as_handled()
		elif mb.button_index == MOUSE_BUTTON_WHEEL_DOWN and mb.pressed and not _is_cabin_cam:
			_orbit_dist = clampf(_orbit_dist + 1.8, 11.5, 32.0)
			get_viewport().set_input_as_handled()
	elif event is InputEventMouseMotion and _rmb_looking:
		var mm := event as InputEventMouseMotion
		if mm.device == InputEvent.DEVICE_ID_EMULATION:
			return
		_cam_idle_timer = 0.0
		set_touch_input(Vector2.ZERO, mm.relative * GameState.touch_sensitivity)
		get_viewport().set_input_as_handled()


func _unhandled_key_input(event: InputEvent) -> void:
	if not _player_controlling or GameState.is_gameplay_input_blocked():
		return
	if event is InputEventKey and event.pressed and not event.echo:
		if event.keycode == KEY_V:
			trigger_action("cam")
		elif event.keycode == KEY_1:
			trigger_action("heli_tour_island")
		elif event.keycode == KEY_2:
			trigger_action("heli_fly_dk1")
		elif event.keycode == KEY_3:
			trigger_action("heli_fly_oil_rig")
		elif event.keycode == KEY_K or event.keycode == KEY_SPACE:
			if _flight_mode != FlightMode.PARKED:
				trigger_action("skip_flight")


# ==============================================================================
# SHARED VEHICLE CONTRACT (Group: "interactable_vehicles")
# ==============================================================================
func get_interact_prompt() -> String:
	match _current_pad:
		PadLocation.DK1_PLATFORM:
			return "[E] Lên trực thăng EC-225 (Nhà Giàn DK1/15)"
		PadLocation.OIL_RIG:
			return "[E] Lên trực thăng EC-225 (Giàn Khoan ĐẠI HÙNG-TS)"
		_:
			return "[E] Lên trực thăng EC-225 (Sân đỗ Trường Sa)"


func get_interact_world_pos() -> Vector3:
	return global_position + Vector3(0.0, 1.8, 0.0)


func get_interact_radius() -> float:
	return INTERACT_RADIUS


func enter_vehicle(player: Node3D) -> void:
	_player_ref = player
	_player_controlling = true
	_cam_idle_timer = 0.0
	if _hull_collider_shape != null:
		_hull_collider_shape.disabled = true
	_activate_current_camera()
	var loc_name := "Đảo Trường Sa Lớn" if _current_pad == PadLocation.TRUONG_SA else _get_pad_display_name(_current_pad)
	flight_announcement.emit("Đã lên EC-225 Super Puma tại %s · Chọn hành trình bay!" % loc_name)


func _get_height_above_deck() -> float:
	var deck_pos := _get_pad_pos(_current_pad)
	if _flight_mode != FlightMode.PARKED:
		var dest_pos := _get_pad_pos(_flight_dest_pad)
		if global_position.distance_squared_to(dest_pos) < global_position.distance_squared_to(deck_pos):
			deck_pos = dest_pos
	return global_position.y - deck_pos.y


func exit_vehicle(force: bool = false) -> Vector3:
	if not force:
		var height_above_deck := _get_height_above_deck()
		if height_above_deck > MAX_DISEMBARK_DECK_HEIGHT_M:
			if _flight_mode != FlightMode.PARKED:
				flight_announcement.emit(
					"Không thể rời trực thăng ở độ cao %.1fm! Hãy chờ hạ cánh hoặc bấm [Bỏ qua nhanh]." % height_above_deck
				)
			else:
				flight_announcement.emit(
					"Không thể rời trực thăng khi đang treo cao %.1fm chờ VN-8618 nhường sàn đáp!" % height_above_deck
				)
			return Vector3.INF
	if _flight_mode != FlightMode.PARKED:
		_complete_flight_immediately()
		if not force:
			var post_height := global_position.y - _get_pad_pos(_current_pad).y
			if post_height > MAX_DISEMBARK_DECK_HEIGHT_M:
				flight_announcement.emit(
					"Không thể rời trực thăng khi đang treo cao %.1fm chờ VN-8618 nhường sàn đáp!" % post_height
				)
				return Vector3.INF
	_player_controlling = false
	_rmb_looking = false
	GameState.release_mouse_capture()
	_player_ref = null
	if _orbit_cam != null:
		_orbit_cam.current = false
	if _cabin_cam != null:
		_cabin_cam.current = false
	if _hull_collider_shape != null:
		_hull_collider_shape.disabled = false
	return _get_disembark_pos(_current_pad)


func is_player_controlling() -> bool:
	return _player_controlling


func set_touch_input(move_vec: Vector2, look_delta: Vector2) -> void:
	if not _player_controlling:
		return
	if look_delta.length_squared() > 0.0001:
		_cam_idle_timer = 0.0
	if _is_cabin_cam:
		_cabin_yaw = clampf(_cabin_yaw - look_delta.x * _touch_look_sens, -1.95, 1.95)
		_cabin_pitch = clampf(_cabin_pitch - look_delta.y * _touch_look_sens, -0.62, 0.42)
	else:
		_orbit_yaw = wrapf(_orbit_yaw - look_delta.x * _touch_look_sens, -PI, PI)
		_orbit_pitch = clampf(_orbit_pitch - look_delta.y * _touch_look_sens, -1.05, 0.25)
		if absf(move_vec.y) > 0.15:
			_orbit_dist = clampf(_orbit_dist + move_vec.y * 0.25, 11.5, 32.0)


func get_airspeed_kmh() -> float:
	return _cur_speed_mps * GameState.MPS_TO_KMH


func get_airspeed_knots() -> float:
	return get_airspeed_kmh() / 1.852


func get_hud_telemetry() -> String:
	var spd_str := GameState.format_speed_kmh(_cur_speed_mps)
	var alt_m := int(round(maxf(global_position.y - 2.66, 0.0)))
	if _waiting_helipad_takeoff or _waiting_helipad_landing:
		return "EC-225 · %s · %s · %dm" % [get_status_label(), spd_str, alt_m]
	match _flight_mode:
		FlightMode.PARKED:
			if _current_pad == PadLocation.TRUONG_SA and _is_held_by_commander():
				return "EC-225 · Chờ lệnh Thủ trưởng (HOLD) · %s · %dm" % [spd_str, alt_m]
			return "EC-225 · %s · %s · %dm" % [_get_pad_display_name(_current_pad), spd_str, alt_m]
		FlightMode.TOUR_ISLAND:
			var rem := int(ceil(maxf(_flight_duration - _flight_elapsed, 0.0)))
			var tour_lbl := "Giàn Đại Hùng" if _current_pad == PadLocation.OIL_RIG else ("DK1/15" if _current_pad == PadLocation.DK1_PLATFORM else "đảo")
			return "EC-225 · Bay ngắm %s (%ds) · %s · %dm" % [tour_lbl, rem, spd_str, alt_m]
		FlightMode.FLY_TO_DK1:
			var dist_str := GameState.format_distance_metric(global_position.distance_to(PAD_DK1))
			return "EC-225 · Bay Nhà Giàn DK1 (%s) · %s · %dm" % [dist_str, spd_str, alt_m]
		FlightMode.FLY_TO_OIL_RIG:
			var dist_str := GameState.format_distance_metric(global_position.distance_to(PAD_OIL_RIG))
			return "EC-225 · Bay Giàn Đại Hùng (%s) · %s · %dm" % [dist_str, spd_str, alt_m]
		FlightMode.FLY_TO_TRUONG_SA:
			var dist_str := GameState.format_distance_metric(global_position.distance_to(PAD_TRUONG_SA))
			return "EC-225 · Bay về Trường Sa (%s) · %s · %dm" % [dist_str, spd_str, alt_m]
	return "EC-225 · %s · %dm" % [spd_str, alt_m]


func get_action_buttons() -> Array[Dictionary]:
	var tour_label := "Bay ngắm Giàn (~90s)" if _current_pad == PadLocation.OIL_RIG else ("Bay ngắm DK1 (~90s)" if _current_pad == PadLocation.DK1_PLATFORM else "Bay ngắm đảo (~90s)")
	var dk1_label := "Bay về Trường Sa" if _current_pad == PadLocation.DK1_PLATFORM else "Bay Nhà Giàn DK1"
	var rig_label := "Bay về Trường Sa" if _current_pad == PadLocation.OIL_RIG else "Bay Giàn Đại Hùng"
	return [
		{"id": "heli_tour_island", "label": tour_label},
		{"id": "heli_fly_dk1", "label": dk1_label},
		{"id": "heli_fly_oil_rig", "label": rig_label},
		{"id": "skip_flight", "label": "Bỏ qua nhanh"},
		{"id": "cam", "label": "Góc nhìn"},
	]


func trigger_action(action_id: String) -> void:
	match action_id:
		"heli_tour_island":
			start_island_tour()
		"heli_fly_dk1":
			start_dk1_transfer()
		"heli_fly_oil_rig":
			start_oil_rig_transfer()
		"skip_flight":
			if _flight_mode != FlightMode.PARKED:
				_complete_flight_immediately()
		"cam":
			_is_cabin_cam = not _is_cabin_cam
			if _player_controlling:
				_activate_current_camera()


# ==============================================================================
# FLIGHT MODE ORCHESTRATION (3-PAD NETWORK: TRUONG SA / DK1/15 / OIL RIG)
# ==============================================================================
func _get_pad_pos(pad: PadLocation) -> Vector3:
	match pad:
		PadLocation.DK1_PLATFORM:
			return PAD_DK1
		PadLocation.OIL_RIG:
			return PAD_OIL_RIG
		_:
			return PAD_TRUONG_SA


func _get_disembark_pos(pad: PadLocation) -> Vector3:
	match pad:
		PadLocation.DK1_PLATFORM:
			return DISEMBARK_DK1
		PadLocation.OIL_RIG:
			return DISEMBARK_OIL_RIG
		_:
			return DISEMBARK_TRUONG_SA


func _get_pad_parked_yaw(pad: PadLocation) -> float:
	match pad:
		PadLocation.DK1_PLATFORM:
			return PI * 0.75
		PadLocation.OIL_RIG:
			return 0.0
		_:
			return -PI * 0.25


func _get_pad_display_name(pad: PadLocation) -> String:
	match pad:
		PadLocation.DK1_PLATFORM:
			return "Nhà Giàn DK1/15"
		PadLocation.OIL_RIG:
			return "Giàn Khoan ĐẠI HÙNG-TS"
		_:
			return "Sân đỗ Trường Sa"


func _get_pad_short_name(pad: PadLocation) -> String:
	match pad:
		PadLocation.DK1_PLATFORM:
			return "DK1/15"
		PadLocation.OIL_RIG:
			return "ĐẠI HÙNG-TS"
		_:
			return "Sân đỗ H"


func restore_to_pad(pad_i: int) -> void:
	_release_helipad_clearance()
	var clamped := clampi(pad_i, 0, int(PadLocation.OIL_RIG))
	match clamped:
		1:
			_current_pad = PadLocation.DK1_PLATFORM
		2:
			_current_pad = PadLocation.OIL_RIG
		_:
			_current_pad = PadLocation.TRUONG_SA
	var target_pos := _get_pad_pos(_current_pad)
	_flight_mode = FlightMode.PARKED
	_phase = FlightPhase.IDLE
	_phase_t = 0.0
	_hover_hold_t = 0.0
	_flight_elapsed = 0.0
	_flight_duration = 0.0
	_flight_start_pos = target_pos
	_flight_dest_pos = target_pos
	_flight_dest_pad = _current_pad
	_smooth_land_target = target_pos
	_descent_start_pos = target_pos
	_in_descent_phase = false
	_flight_cruise_alt = OIL_RIG_CRUISE_ALTITUDE if _current_pad == PadLocation.OIL_RIG else DK1_CRUISE_ALTITUDE
	_vel = Vector3.ZERO
	_prev_vel = Vector3.ZERO
	_accel = Vector3.ZERO
	_cur_speed_mps = 0.0
	_cur_pitch = 0.0
	_cur_roll = 0.0
	_cur_yaw_rate = 0.0
	_cur_yaw = _get_pad_parked_yaw(_current_pad)
	_rotor_rpm = IDLE_BOARDED_RPM if _player_controlling else 0.0
	global_position = target_pos
	_prev_pos = target_pos
	_apply_pose()
	if _rotor_blur_disc != null:
		_rotor_blur_disc.visible = false


func _compute_effective_spool_up_sec(start_rpm: float) -> float:
	var r0 := clampf(start_rpm, 0.0, 0.98)
	var desired_dur := lerpf(SPOOL_UP_FULL_SEC, SPOOL_UP_IDLE_SEC, clampf(r0 / IDLE_BOARDED_RPM, 0.0, 1.0))
	var t0 := acos(clampf(1.0 - 2.0 * r0, -1.0, 1.0)) / PI
	return desired_dur / maxf(1.0 - t0, 0.15)


func _compute_effective_spool_down_sec(from_rpm: float, to_rpm: float) -> float:
	var t0 := acos(clampf(1.0 - 2.0 * clampf(from_rpm, 0.0, 1.0), -1.0, 1.0)) / PI
	var t1 := acos(clampf(1.0 - 2.0 * clampf(to_rpm, 0.0, 1.0), -1.0, 1.0)) / PI
	var span := maxf(absf(t0 - t1), 0.15)
	return SPOOL_DOWN_SEC / span


func _configure_tour_orbit_for_pad(pad: PadLocation) -> void:
	if pad == PadLocation.DK1_PLATFORM:
		_tour_center_xz = Vector2(PAD_DK1.x, PAD_DK1.z)
		_tour_rx = 325.0
		_tour_rz = 325.0
		_tour_alt = PAD_DK1.y + 42.0
		_tour_dir = 1.0
		_tour_angle = -PI * 0.5
	elif pad == PadLocation.OIL_RIG:
		_tour_center_xz = Vector2(OIL_RIG_POS.x, OIL_RIG_POS.z)
		_tour_rx = 325.0
		_tour_rz = 325.0
		_tour_alt = 68.0  # Safely 20m above 48m Derrick
		_tour_dir = -1.0
		_tour_angle = -PI * 0.5
	else:
		_tour_center_xz = Vector2(0.0, -215.0)
		_tour_rx = 335.0
		_tour_rz = 325.0
		_tour_alt = TOUR_ALTITUDE
		_tour_dir = -1.0
		var pad_ang := atan2(PAD_TRUONG_SA.z - _tour_center_xz.y, PAD_TRUONG_SA.x - _tour_center_xz.x)
		_tour_angle = wrapf(pad_ang - 0.55, -PI, PI)
	_tour_traveled_rad = 0.0


func start_island_tour() -> void:
	if _flight_mode != FlightMode.PARKED:
		return
	_waiting_helipad_takeoff = false
	_waiting_helipad_landing = false
	_atc_retry_t = 0.0
	_hold_announced = false
	_flight_mode = FlightMode.TOUR_ISLAND
	_phase = FlightPhase.SPOOL_UP
	_phase_t = 0.0
	_hover_hold_t = 0.0
	_spool_eff_up_sec = _compute_effective_spool_up_sec(_rotor_rpm)
	_flight_elapsed = 0.0
	_flight_duration = TOUR_DURATION_SEC
	_flight_start_pos = _get_pad_pos(_current_pad)
	_flight_dest_pos = _flight_start_pos
	_flight_dest_pad = _current_pad
	_smooth_land_target = _flight_dest_pos
	_descent_start_pos = _flight_start_pos
	_in_descent_phase = false
	_configure_tour_orbit_for_pad(_current_pad)
	_flight_cruise_alt = _tour_alt
	_vel = Vector3.ZERO
	_prev_vel = Vector3.ZERO
	_accel = Vector3.ZERO
	var msg := "EC-225 khởi động cánh quạt cất cánh bay vòng ngắm toàn cảnh Đảo Trường Sa Lớn!"
	if _current_pad == PadLocation.DK1_PLATFORM:
		msg = "EC-225 khởi động cánh quạt cất cánh bay vòng ngắm Nhà Giàn DK1/15!"
	elif _current_pad == PadLocation.OIL_RIG:
		msg = "EC-225 khởi động cánh quạt cất cánh bay vòng ngắm Giàn Khoan ĐẠI HÙNG-TS & FSO Trường Sa-01!"
	flight_announcement.emit(msg)


func start_pad_transfer(dest_pad: PadLocation) -> void:
	if _flight_mode != FlightMode.PARKED or dest_pad == _current_pad:
		return
	_waiting_helipad_takeoff = false
	_waiting_helipad_landing = false
	_atc_retry_t = 0.0
	_hold_announced = false
	var involves_rig := (_current_pad == PadLocation.OIL_RIG or dest_pad == PadLocation.OIL_RIG)
	_phase = FlightPhase.SPOOL_UP
	_phase_t = 0.0
	_hover_hold_t = 0.0
	_spool_eff_up_sec = _compute_effective_spool_up_sec(_rotor_rpm)
	_flight_elapsed = 0.0
	_flight_duration = OIL_RIG_LEG_DURATION_SEC if involves_rig else DK1_LEG_DURATION_SEC
	_flight_cruise_alt = OIL_RIG_CRUISE_ALTITUDE if involves_rig else DK1_CRUISE_ALTITUDE
	_flight_start_pos = _get_pad_pos(_current_pad)
	_flight_dest_pos = _get_pad_pos(dest_pad)
	_flight_dest_pad = dest_pad
	_smooth_land_target = _flight_dest_pos
	_descent_start_pos = _flight_start_pos
	_in_descent_phase = false
	_leg_total_dist = maxf(Vector2(_flight_dest_pos.x - _flight_start_pos.x, _flight_dest_pos.z - _flight_start_pos.z).length(), 100.0)
	_vel = Vector3.ZERO
	_prev_vel = Vector3.ZERO
	_accel = Vector3.ZERO
	match dest_pad:
		PadLocation.DK1_PLATFORM:
			_flight_mode = FlightMode.FLY_TO_DK1
			flight_announcement.emit("EC-225 khởi động cất cánh bay ra Nhà Giàn DK1/15 ngoài khơi!")
		PadLocation.OIL_RIG:
			_flight_mode = FlightMode.FLY_TO_OIL_RIG
			flight_announcement.emit("EC-225 khởi động cất cánh bay ra Giàn Khoan ĐẠI HÙNG-TS ngoài khơi!")
		_:
			_flight_mode = FlightMode.FLY_TO_TRUONG_SA
			flight_announcement.emit("EC-225 khởi động cất cánh rời %s bay về Đảo Trường Sa Lớn!" % _get_pad_display_name(_current_pad))


func start_dk1_transfer() -> void:
	if _current_pad == PadLocation.DK1_PLATFORM:
		start_pad_transfer(PadLocation.TRUONG_SA)
	else:
		start_pad_transfer(PadLocation.DK1_PLATFORM)


func start_oil_rig_transfer() -> void:
	if _current_pad == PadLocation.OIL_RIG:
		start_pad_transfer(PadLocation.TRUONG_SA)
	else:
		start_pad_transfer(PadLocation.OIL_RIG)


func _resolve_vn8618_safe_pad_pos(pad: PadLocation, base_pos: Vector3) -> Vector3:
	if (pad == PadLocation.DK1_PLATFORM or pad == PadLocation.OIL_RIG) and get_parent() != null:
		var sup_heli := get_parent().get_node_or_null("DK1ResupplyHeli") as Node3D
		if sup_heli != null and is_instance_valid(sup_heli):
			var sup_pos := sup_heli.global_position
			var sup_d := Vector2(sup_pos.x - base_pos.x, sup_pos.z - base_pos.z).length()
			if sup_d < SLING_HOVER_MIN_XZ_M and absf(sup_pos.y - base_pos.y) < SLING_HOVER_MIN_Y_M:
				var safe_y := maxf(base_pos.y + SLING_HOVER_MIN_Y_M, sup_pos.y + SLING_HOVER_MIN_Y_M)
				if pad == PadLocation.OIL_RIG:
					# Offset SW (-18m, -16m -> 24.08m XZ, >= 20m Y) clear of VN-8618 NE hover-sling & derrick!
					return Vector3(base_pos.x - 18.0, safe_y, base_pos.z - 16.0)
				# Offset West (-24m XZ, >= 20m Y) clear of VN-8618 East hover-sling!
				return Vector3(base_pos.x - SLING_HOVER_MIN_XZ_M, safe_y, base_pos.z)
	return base_pos


func _complete_flight_smooth() -> void:
	_release_helipad_clearance()
	_current_pad = _flight_dest_pad
	var safe_pos := _resolve_vn8618_safe_pad_pos(_current_pad, _flight_dest_pos)
	var holding_offset := safe_pos.distance_squared_to(_flight_dest_pos) > 0.25
	if not holding_offset:
		global_position = Vector3(safe_pos.x, safe_pos.y, safe_pos.z)
	_prev_pos = global_position
	_smooth_land_target = safe_pos
	_descent_start_pos = safe_pos
	_in_descent_phase = false
	_flight_mode = FlightMode.PARKED
	_phase = FlightPhase.IDLE
	_phase_t = 0.0
	_flight_elapsed = 0.0
	_vel = Vector3.ZERO
	_prev_vel = Vector3.ZERO
	_accel = Vector3.ZERO
	_cur_speed_mps = 0.0
	_cur_yaw_rate = 0.0
	# Preserve live _rotor_rpm (1.0) so Phase 6 SPOOL_DOWN coasts smoothly over 8.0s in _tick_parked!
	var idle_target := IDLE_BOARDED_RPM if _player_controlling else 0.0
	_spool_down_eff_sec = _compute_effective_spool_down_sec(_rotor_rpm, idle_target)
	var pad_name := _get_pad_display_name(_current_pad)
	flight_completed.emit(pad_name)
	if holding_offset:
		flight_announcement.emit("EC-225 đang treo chờ VN-8618 nhường sàn đáp tại %s!" % pad_name)
	else:
		flight_announcement.emit("EC-225 đã hạ cánh êm ái tại %s!" % pad_name)


func _complete_flight_immediately() -> void:
	_release_helipad_clearance()
	_current_pad = _flight_dest_pad
	var safe_pos := _resolve_vn8618_safe_pad_pos(_current_pad, _flight_dest_pos)
	var holding_offset := safe_pos.distance_squared_to(_flight_dest_pos) > 0.25
	global_position = safe_pos
	_prev_pos = safe_pos
	_smooth_land_target = safe_pos
	_descent_start_pos = safe_pos
	_in_descent_phase = false
	_flight_mode = FlightMode.PARKED
	_phase = FlightPhase.IDLE
	_phase_t = 0.0
	_flight_elapsed = 0.0
	_vel = Vector3.ZERO
	_prev_vel = Vector3.ZERO
	_accel = Vector3.ZERO
	_cur_pitch = 0.0
	_cur_roll = 0.0
	_cur_yaw_rate = 0.0
	_cur_speed_mps = 0.0
	_cur_yaw = _get_pad_parked_yaw(_current_pad)
	# Only skip_flight / forced exit snaps RPM immediately
	_rotor_rpm = 0.90 if holding_offset else (IDLE_BOARDED_RPM if _player_controlling else 0.0)
	var pad_name := _get_pad_display_name(_current_pad)
	flight_completed.emit(pad_name)
	if holding_offset:
		flight_announcement.emit("EC-225 đang treo chờ VN-8618 nhường sàn đáp tại %s!" % pad_name)
	else:
		flight_announcement.emit("EC-225 đã hạ cánh an toàn tại %s!" % pad_name)


func prepare_for_commander() -> void:
	if not _player_controlling and _flight_mode == FlightMode.PARKED and _current_pad != PadLocation.TRUONG_SA:
		restore_to_pad(int(PadLocation.TRUONG_SA))
	_rotor_rpm = maxf(_rotor_rpm, 0.62)
	flight_announcement.emit("Trực thăng EC-225 đã khởi động cánh quạt tại Sân đỗ H (128, -266), sẵn sàng đón Thủ Trưởng!")


func _get_atc_ref() -> Node:
	if _atc_ref != null and is_instance_valid(_atc_ref):
		return _atc_ref
	if is_inside_tree():
		var tree := get_tree()
		if tree != null:
			_atc_ref = tree.get_first_node_in_group("airfield_atc_controller")
	return _atc_ref


func _is_held_by_commander() -> bool:
	var atc := _get_atc_ref()
	if atc != null and atc.has_method("is_aircraft_held"):
		return bool(atc.call("is_aircraft_held", CALLSIGN))
	return false


func _request_helipad_clearance(purpose: String) -> bool:
	var atc := _get_atc_ref()
	if atc == null or not atc.has_method("request_helipad_clearance"):
		_has_helipad_clearance = true
		_helipad_clearance_purpose = purpose
		return true
	if bool(atc.call("request_helipad_clearance", CALLSIGN, purpose)):
		_has_helipad_clearance = true
		_helipad_clearance_purpose = purpose
		_atc_lock_refresh_t = 0.0
		return true
	return false


func _release_helipad_clearance() -> void:
	var atc := _get_atc_ref()
	if atc != null and atc.has_method("release_helipad"):
		atc.call("release_helipad", CALLSIGN)
	_has_helipad_clearance = false
	_helipad_clearance_purpose = ""
	_waiting_helipad_takeoff = false
	_waiting_helipad_landing = false
	_atc_lock_refresh_t = 0.0
	_hold_announced = false


func get_status_label() -> String:
	if _waiting_helipad_takeoff or _waiting_helipad_landing:
		if _is_held_by_commander():
			return "Chờ lệnh Thủ trưởng (HOLD)"
		var atc := _get_atc_ref()
		if _waiting_helipad_takeoff and atc != null and str(atc.get("airspace_mode")) == AirfieldATCController.MODE_STORM_HOLD:
			return "Chờ hết bão (Sân đỗ H)"
		return "Chờ ATC Sân Đỗ H"
	match _flight_mode:
		FlightMode.TOUR_ISLAND:
			if _current_pad == PadLocation.OIL_RIG:
				return "Đang bay ngắm Giàn"
			if _current_pad == PadLocation.DK1_PLATFORM:
				return "Đang bay ngắm DK1"
			return "Đang bay ngắm đảo"
		FlightMode.FLY_TO_DK1:
			return "Đang bay ra DK1/15"
		FlightMode.FLY_TO_OIL_RIG:
			return "Đang bay ra ĐẠI HÙNG-TS"
		FlightMode.FLY_TO_TRUONG_SA:
			return "Đang bay về Trường Sa"
		_:
			if _current_pad == PadLocation.TRUONG_SA and _is_held_by_commander():
				return "Chờ lệnh Thủ trưởng (HOLD)"
			return "Sẵn sàng tại %s" % _get_pad_short_name(_current_pad)


func _step_velocity_and_attitude(
	desired_vel: Vector3,
	max_accel_h: float,
	max_decel_h: float,
	max_accel_v: float,
	desired_yaw: float,
	cruise_spd: float,
	pedal_yaw_only: bool,
	dt: float
) -> void:
	var prev_v := _vel
	_vel = AviationKinematics.step_heli_velocity(_vel, desired_vel, max_accel_h, max_decel_h, max_accel_v, dt)
	global_position += _vel * dt
	var raw_accel := (_vel - prev_v) / maxf(dt, 0.001)
	_accel = _accel.lerp(raw_accel, clampf(dt * 8.0, 0.0, 1.0))
	_prev_vel = _vel

	var yaw_err := angle_difference(_cur_yaw, desired_yaw)
	var h_spd := Vector2(_vel.x, _vel.z).length()
	var omega := 0.0
	if pedal_yaw_only or h_spd < 6.0:
		omega = clampf(yaw_err * 1.8, -0.52, 0.52)
	else:
		omega = AviationKinematics.compute_coordinated_turn_omega(h_spd, yaw_err, deg_to_rad(22.0), 0.50)
	_cur_yaw_rate = lerpf(_cur_yaw_rate, omega, clampf(dt * 6.0, 0.0, 1.0))
	_cur_yaw = wrapf(_cur_yaw + _cur_yaw_rate * dt, -PI, PI)

	var att := AviationKinematics.compute_heli_pitch_roll(_vel, _accel, _cur_yaw, _cur_yaw_rate, cruise_spd)
	_cur_pitch = lerpf(_cur_pitch, att.x, clampf(dt * 3.6, 0.0, 1.0))
	_cur_roll = lerpf(_cur_roll, att.y, clampf(dt * 3.6, 0.0, 1.0))


func _tick_parked(dt: float) -> void:
	var pad_pos := _get_pad_pos(_current_pad)
	var safe_pos := _resolve_vn8618_safe_pad_pos(_current_pad, pad_pos)
	var holding_offset := safe_pos.distance_squared_to(pad_pos) > 0.25
	var pos_diff := safe_pos - global_position
	var h_diff := Vector2(pos_diff.x, pos_diff.z)
	var h_dist := h_diff.length()
	var v_diff := pos_diff.y

	if holding_offset or h_dist > 0.12 or absf(v_diff) > 0.08:
		# Velocity-clamped holding translation (<= 5.5 m/s) + gentle IGE sink onto pad (0 snap!)
		var target_h_spd := minf(h_dist * 1.15, 5.5)
		var des_hx := (h_diff.x / maxf(h_dist, 0.001)) * target_h_spd if h_dist > 0.02 else 0.0
		var des_hz := (h_diff.y / maxf(h_dist, 0.001)) * target_h_spd if h_dist > 0.02 else 0.0
		var des_vy := 0.0
		if v_diff < -0.02 and not holding_offset:
			var sink := AviationKinematics.ground_effect_sink_rate(maxf(global_position.y - pad_pos.y, 0.0), 1.65, 0.90, 0.45)
			des_vy = -minf(sink, absf(v_diff) * 2.5)
		else:
			des_vy = clampf(v_diff * 1.25, -1.6, 2.2)
		var hover_sway := Vector3.ZERO
		if holding_offset and h_dist < 1.2 and absf(v_diff) < 1.2:
			hover_sway = Vector3(sin(_anim_t * 0.85) * 0.08, sin(_anim_t * 1.25) * 0.12, cos(_anim_t * 0.72) * 0.08)
		var des_vel := Vector3(des_hx, des_vy, des_hz) + hover_sway
		_step_velocity_and_attitude(des_vel, 1.6, 1.6, 1.4, _get_pad_parked_yaw(_current_pad), 28.0, true, dt)
		if not holding_offset:
			global_position.y = maxf(global_position.y, pad_pos.y)
			if global_position.distance_squared_to(pad_pos) <= 0.02:
				global_position = pad_pos
				_vel = Vector3.ZERO
				_accel = Vector3.ZERO
	else:
		global_position = pad_pos
		_vel = Vector3.ZERO
		_prev_vel = Vector3.ZERO
		_accel = Vector3.ZERO
		_cur_yaw_rate = 0.0
		_cur_yaw = lerp_angle(_cur_yaw, _get_pad_parked_yaw(_current_pad), clampf(dt * 3.0, 0.0, 1.0))
		_cur_pitch = lerpf(_cur_pitch, 0.0, clampf(dt * 4.0, 0.0, 1.0))
		_cur_roll = lerpf(_cur_roll, 0.0, clampf(dt * 4.0, 0.0, 1.0))

	# Phase 6 SPOOL_DOWN: smooth 8.0s S-curve coast-down to 0.42 (boarded) or 0.0 (exited); keep 0.92 while holding
	var target_rpm := 0.92 if (holding_offset or global_position.y > pad_pos.y + 0.35) else (IDLE_BOARDED_RPM if _player_controlling else 0.0)
	var down_dur := _spool_down_eff_sec if _player_controlling else SPOOL_DOWN_SEC
	if target_rpm < _rotor_rpm:
		_rotor_rpm = AviationKinematics.smooth_spool_rpm(_rotor_rpm, target_rpm, 5.5, down_dur, dt)
	else:
		_rotor_rpm = AviationKinematics.smooth_spool_rpm(_rotor_rpm, target_rpm, 5.5, SPOOL_DOWN_SEC, dt)


func _tick_spool_up_phase(dt: float) -> bool:
	global_position = _flight_start_pos
	_vel = Vector3.ZERO
	_prev_vel = Vector3.ZERO
	_accel = Vector3.ZERO
	_cur_yaw_rate = 0.0
	_rotor_rpm = AviationKinematics.smooth_spool_rpm(_rotor_rpm, 1.0, _spool_eff_up_sec, SPOOL_DOWN_SEC, dt)
	# Subtle rotor torque shake during mid-spool turbine engagement
	var shake_env := sin(clampf((_rotor_rpm - 0.15) / 0.80, 0.0, 1.0) * PI)
	_torque_shake_pitch = sin(_anim_t * 21.0) * 0.005 * shake_env
	_torque_shake_roll = cos(_anim_t * 17.5) * 0.008 * shake_env
	_cur_pitch = lerpf(_cur_pitch, 0.0, clampf(dt * 4.0, 0.0, 1.0))
	_cur_roll = lerpf(_cur_roll, 0.0, clampf(dt * 4.0, 0.0, 1.0))
	if _rotor_rpm >= 0.999:
		_rotor_rpm = 1.0
		if _current_pad == PadLocation.TRUONG_SA and not _has_helipad_clearance:
			_atc_retry_t -= dt
			if _atc_retry_t <= 0.0:
				_atc_retry_t = 0.85
				if _request_helipad_clearance("TAKEOFF"):
					_waiting_helipad_takeoff = false
					_hold_announced = false
					_phase = FlightPhase.HOVER_CHECK
					_phase_t = 0.0
					_hover_hold_t = 0.0
					return true
				_waiting_helipad_takeoff = true
				if not _hold_announced:
					_hold_announced = true
					if _is_held_by_commander():
						flight_announcement.emit("EC-225 chờ lệnh Thủ trưởng (HOLD) tại Sân đỗ Trường Sa!")
					else:
						flight_announcement.emit("EC-225 đang chờ huấn lệnh ATC Sân đỗ H để cất cánh...")
			return false
		_waiting_helipad_takeoff = false
		_hold_announced = false
		_phase = FlightPhase.HOVER_CHECK
		_phase_t = 0.0
		_hover_hold_t = 0.0
		return true
	return false


func _tick_hover_check_phase(dt: float, depart_yaw: float) -> bool:
	_rotor_rpm = 1.0
	var hover_y := _flight_start_pos.y + HOVER_CHECK_AGL_M
	var dy := hover_y - global_position.y
	var sway_x := 0.0
	var sway_z := 0.0
	if dy <= 0.30:
		_hover_hold_t += dt
		sway_x = sin(_anim_t * 1.1) * 0.08
		sway_z = cos(_anim_t * 0.9) * 0.08
	var des_vx := (_flight_start_pos.x + sway_x - global_position.x) * 1.2
	var des_vz := (_flight_start_pos.z + sway_z - global_position.z) * 1.2
	var des_vy := clampf(dy * 1.15, -1.0, 1.20)  # Gentle 1.2 m/s IGE lift
	var desired_vel := Vector3(clampf(des_vx, -1.5, 1.5), des_vy, clampf(des_vz, -1.5, 1.5))
	_step_velocity_and_attitude(desired_vel, 1.6, 1.6, 1.4, depart_yaw, CRUISE_SPEED_MPS, true, dt)
	global_position.y = maxf(global_position.y, _flight_start_pos.y)
	if _hover_hold_t >= HOVER_CHECK_HOLD_SEC:
		_phase = FlightPhase.CLIMB_OUT
		_phase_t = 0.0
		return true
	return false


func _tick_approach_flare_phase(dt: float, cruise_spd_cap: float) -> void:
	_rotor_rpm = 1.0
	var dest_safe := _resolve_vn8618_safe_pad_pos(_flight_dest_pad, _flight_dest_pos)
	_smooth_land_target = _smooth_land_target.move_toward(dest_safe, 5.5 * dt)
	var hover_pt := _smooth_land_target + Vector3(0.0, APPROACH_HOVER_AGL_M, 0.0)
	var to_xz := Vector2(hover_pt.x - global_position.x, hover_pt.z - global_position.z)
	var hdist := to_xz.length()

	var desired_hspd := AviationKinematics.approach_speed_profile(hdist, cruise_spd_cap, APPROACH_DECEL_MPS2, 0.0)
	if hdist < 6.0:
		desired_hspd = minf(desired_hspd, hdist * 0.85)
	var dir_x := to_xz.x / maxf(hdist, 0.001)
	var dir_z := to_xz.y / maxf(hdist, 0.001)

	# 8.0 deg glideslope (tan = 0.14054) capped smoothly at ~3.0 m/s descent rate
	var glide_y := minf(hover_pt.y + hdist * APPROACH_GLIDE_TAN, _flight_cruise_alt)
	var desired_vy := clampf((glide_y - global_position.y) * 0.90, -3.1, 2.2)
	var desired_vel := Vector3(dir_x * desired_hspd, desired_vy, dir_z * desired_hspd)

	var desired_yaw := _get_pad_parked_yaw(_flight_dest_pad)
	var pedal_only := true
	if hdist > 28.0:
		desired_yaw = atan2(-dir_x, -dir_z)
		pedal_only = false

	_step_velocity_and_attitude(desired_vel, 2.2, 2.0, 1.8, desired_yaw, cruise_spd_cap, pedal_only, dt)

	var h_spd := Vector2(_vel.x, _vel.z).length()
	if hdist <= 1.8 and absf(global_position.y - hover_pt.y) <= 1.6 and h_spd <= 1.8:
		_phase = FlightPhase.FINAL_DESCEND
		_phase_t = 0.0


func _tick_final_descend_phase(dt: float) -> void:
	_rotor_rpm = 1.0
	var dest_safe := _resolve_vn8618_safe_pad_pos(_flight_dest_pad, _flight_dest_pos)
	_smooth_land_target = _smooth_land_target.move_toward(dest_safe, 5.5 * dt)
	var to_xz := Vector2(_smooth_land_target.x - global_position.x, _smooth_land_target.z - global_position.z)
	var hdist := to_xz.length()
	var h_agl := maxf(global_position.y - _smooth_land_target.y, 0.0)

	var sink := AviationKinematics.ground_effect_sink_rate(h_agl, 1.65, 0.90, 0.45)
	var desired_vy := -sink
	if global_position.y < _smooth_land_target.y - 0.05:
		desired_vy = clampf((_smooth_land_target.y - global_position.y) * 1.2, 0.2, 2.2)

	var center_spd := minf(hdist * 1.10, 3.2)
	var des_hx := (to_xz.x / maxf(hdist, 0.001)) * center_spd if hdist > 0.02 else 0.0
	var des_hz := (to_xz.y / maxf(hdist, 0.001)) * center_spd if hdist > 0.02 else 0.0
	var desired_vel := Vector3(des_hx, desired_vy, des_hz)

	var land_yaw := _get_pad_parked_yaw(_flight_dest_pad)
	_step_velocity_and_attitude(desired_vel, 1.6, 1.6, 1.5, land_yaw, CRUISE_SPEED_MPS, true, dt)
	# Clamp against physical deck height (never snap-warp upward at 5.5 m/s if VN-8618 arrives mid-descent!)
	global_position.y = maxf(global_position.y, _flight_dest_pos.y)

	if h_agl <= 0.06 and hdist <= 0.45:
		_complete_flight_smooth()


func _sample_tour_point(ang: float) -> Vector3:
	return Vector3(
		_tour_center_xz.x + cos(ang) * _tour_rx,
		_tour_alt,
		_tour_center_xz.y + sin(ang) * _tour_rz
	)


func _tick_tour_island(dt: float) -> void:
	if not _waiting_helipad_takeoff and not _waiting_helipad_landing:
		_flight_elapsed += dt
	_phase_t += dt
	if not _waiting_helipad_takeoff and not _waiting_helipad_landing and _flight_elapsed >= 240.0:
		_complete_flight_smooth()
		return

	var entry_pt := _sample_tour_point(_tour_angle)
	var to_entry := Vector2(entry_pt.x - _flight_start_pos.x, entry_pt.z - _flight_start_pos.z)
	var depart_yaw := atan2(-to_entry.x, -to_entry.y) if to_entry.length_squared() > 4.0 else _cur_yaw

	match _phase:
		FlightPhase.SPOOL_UP:
			_tick_spool_up_phase(dt)
		FlightPhase.HOVER_CHECK:
			_tick_hover_check_phase(dt, depart_yaw)
		FlightPhase.CLIMB_OUT:
			_rotor_rpm = 1.0
			if _has_helipad_clearance and _helipad_clearance_purpose == "TAKEOFF" and (global_position.y - PAD_TRUONG_SA.y) > HELIPAD_CLEAR_ALT_M:
				_release_helipad_clearance()
			var to_e := entry_pt - global_position
			var e_xz := Vector2(to_e.x, to_e.z)
			var e_hdist := e_xz.length()
			var e_dir := e_xz / maxf(e_hdist, 0.001)
			var desired_vy := clampf((_tour_alt - global_position.y) * 0.75, -1.5, 3.6)
			var desired_vel := Vector3(e_dir.x * TOUR_SPEED_MPS, desired_vy, e_dir.y * TOUR_SPEED_MPS)
			var tgt_yaw := atan2(-e_dir.x, -e_dir.y) if e_hdist > 6.0 else depart_yaw
			_step_velocity_and_attitude(desired_vel, 2.4, 1.8, 1.8, tgt_yaw, TOUR_SPEED_MPS, false, dt)
			if global_position.y >= _tour_alt - 4.0 or e_hdist <= 55.0:
				var rel := Vector2(global_position.x - _tour_center_xz.x, global_position.z - _tour_center_xz.y)
				if rel.length_squared() > 25.0:
					_tour_angle = atan2(rel.y / maxf(_tour_rz, 1.0), rel.x / maxf(_tour_rx, 1.0))
				_tour_traveled_rad = 0.0
				_phase = FlightPhase.CRUISE_OR_TOUR
				_phase_t = 0.0
		FlightPhase.CRUISE_OR_TOUR:
			_rotor_rpm = 1.0
			if _has_helipad_clearance and _helipad_clearance_purpose == "TAKEOFF" and (global_position.y - PAD_TRUONG_SA.y) > HELIPAD_CLEAR_ALT_M:
				_release_helipad_clearance()
			var mean_r := 0.5 * (_tour_rx + _tour_rz)
			var omega_orbit := TOUR_SPEED_MPS / maxf(mean_r, 100.0)
			var d_ang := omega_orbit * dt
			_tour_angle = wrapf(_tour_angle + _tour_dir * d_ang, -PI, PI)
			_tour_traveled_rad += d_ang
			# Smooth carrot pursuit 0.34 rad ahead along scenic ellipse (zero lateral snap!)
			var carrot := _sample_tour_point(_tour_angle + _tour_dir * 0.34)
			var to_c := carrot - global_position
			var c_xz := Vector2(to_c.x, to_c.z)
			var c_dir := c_xz / maxf(c_xz.length(), 0.001)
			var desired_vy := clampf((_tour_alt - global_position.y) * 0.85, -2.0, 2.5)
			var desired_vel := Vector3(c_dir.x * TOUR_SPEED_MPS, desired_vy, c_dir.y * TOUR_SPEED_MPS)
			var h_vel := Vector2(_vel.x, _vel.z)
			var tgt_yaw := atan2(-h_vel.x, -h_vel.y) if h_vel.length() > 3.0 else atan2(-c_dir.x, -c_dir.y)
			_step_velocity_and_attitude(desired_vel, 2.8, 1.9, 1.3, tgt_yaw, TOUR_SPEED_MPS, false, dt)

			# Update HUD remaining ETA cleanly from remaining arc + approach/landing
			var rem_arc := maxf((TAU - 1.15) - _tour_traveled_rad, 0.0)
			_flight_duration = _flight_elapsed + rem_arc / maxf(omega_orbit, 0.05) + 22.0

			var pad_hdist := Vector2(_flight_dest_pos.x - global_position.x, _flight_dest_pos.z - global_position.z).length()
			if (_tour_traveled_rad >= TAU - 1.15 and pad_hdist >= 270.0 and pad_hdist <= 520.0) or _tour_traveled_rad >= TAU:
				if _flight_dest_pad == PadLocation.TRUONG_SA:
					if _has_helipad_clearance and _helipad_clearance_purpose == "LANDING":
						_waiting_helipad_landing = false
						_hold_announced = false
						_phase = FlightPhase.APPROACH_FLARE
						_phase_t = 0.0
					else:
						_atc_retry_t -= dt
						if _atc_retry_t <= 0.0:
							_atc_retry_t = 0.85
							if _request_helipad_clearance("LANDING"):
								_waiting_helipad_landing = false
								_hold_announced = false
								_phase = FlightPhase.APPROACH_FLARE
								_phase_t = 0.0
							else:
								_waiting_helipad_landing = true
								if not _hold_announced:
									_hold_announced = true
									if _is_held_by_commander():
										flight_announcement.emit("EC-225 bay chờ trên không theo lệnh Thủ trưởng (HOLD)!")
									else:
										flight_announcement.emit("EC-225 đang bay vòng chờ huấn lệnh hạ cánh ATC Sân đỗ H...")
				else:
					_phase = FlightPhase.APPROACH_FLARE
					_phase_t = 0.0
		FlightPhase.APPROACH_FLARE:
			_tick_approach_flare_phase(dt, TOUR_SPEED_MPS)
			var pad_hdist := Vector2(_smooth_land_target.x - global_position.x, _smooth_land_target.z - global_position.z).length()
			_flight_duration = _flight_elapsed + sqrt(maxf(2.0 * pad_hdist / APPROACH_DECEL_MPS2, 0.0)) + 6.0
		FlightPhase.FINAL_DESCEND:
			_tick_final_descend_phase(dt)
			var h_agl := maxf(global_position.y - _smooth_land_target.y, 0.0)
			_flight_duration = _flight_elapsed + h_agl / 0.95


func _tick_pad_transfer(dt: float) -> void:
	if not _waiting_helipad_takeoff and not _waiting_helipad_landing:
		_flight_elapsed += dt
	_phase_t += dt
	if not _waiting_helipad_takeoff and not _waiting_helipad_landing and _flight_elapsed >= 260.0:
		_complete_flight_smooth()
		return

	var leg_vec := _flight_dest_pos - _flight_start_pos
	var leg_yaw := atan2(-leg_vec.x, -leg_vec.z)
	var cruise_alt := _flight_cruise_alt

	match _phase:
		FlightPhase.SPOOL_UP:
			_tick_spool_up_phase(dt)
		FlightPhase.HOVER_CHECK:
			_tick_hover_check_phase(dt, leg_yaw)
		FlightPhase.CLIMB_OUT:
			_rotor_rpm = 1.0
			if _has_helipad_clearance and _helipad_clearance_purpose == "TAKEOFF" and (global_position.y - PAD_TRUONG_SA.y) > HELIPAD_CLEAR_ALT_M:
				_release_helipad_clearance()
			var to_dst := Vector2(_flight_dest_pos.x - global_position.x, _flight_dest_pos.z - global_position.z)
			var hdist := to_dst.length()
			var dir := to_dst / maxf(hdist, 0.001)
			var desired_hspd := AviationKinematics.approach_speed_profile(hdist, CRUISE_SPEED_MPS, APPROACH_DECEL_MPS2, 0.0)
			# Translational lift climb at 3.5-4.0 m/s (~11-13 deg climb angle as speed builds)
			var lift_ramp := clampf(0.45 + Vector2(_vel.x, _vel.z).length() / 22.0, 0.45, 1.0)
			var desired_vy := clampf((cruise_alt - global_position.y) * 0.70, -1.5, 3.85 * lift_ramp)
			var desired_vel := Vector3(dir.x * desired_hspd, desired_vy, dir.y * desired_hspd)
			var tgt_yaw := atan2(-dir.x, -dir.y)
			_step_velocity_and_attitude(desired_vel, 2.4, 1.9, 1.8, tgt_yaw, CRUISE_SPEED_MPS, false, dt)
			if global_position.y >= cruise_alt - 3.0 or hdist <= APPROACH_TRIGGER_DIST_M:
				_phase = FlightPhase.CRUISE_OR_TOUR
				_phase_t = 0.0
		FlightPhase.CRUISE_OR_TOUR:
			_rotor_rpm = 1.0
			if _has_helipad_clearance and _helipad_clearance_purpose == "TAKEOFF" and (global_position.y - PAD_TRUONG_SA.y) > HELIPAD_CLEAR_ALT_M:
				_release_helipad_clearance()
			if _waiting_helipad_landing:
				var omega_h := ISLAND_HOLD_SPEED_MPS / ISLAND_HOLD_RADIUS_M
				_hold_orbit_angle = wrapf(_hold_orbit_angle - omega_h * dt, -PI, PI)
				var look_h := _hold_orbit_angle - 0.34
				var h_target := Vector3(
					ISLAND_HOLD_CENTER.x + cos(look_h) * ISLAND_HOLD_RADIUS_M,
					ISLAND_HOLD_CENTER.y,
					ISLAND_HOLD_CENTER.z + sin(look_h) * ISLAND_HOLD_RADIUS_M
				)
				var to_h := h_target - global_position
				var h_xz := Vector2(to_h.x, to_h.z)
				var h_dir := h_xz / maxf(h_xz.length(), 0.001)
				var h_vy := clampf((ISLAND_HOLD_CENTER.y - global_position.y) * 0.80, -2.2, 2.5)
				var h_vel_now := Vector2(_vel.x, _vel.z)
				var h_yaw := atan2(-h_vel_now.x, -h_vel_now.y) if h_vel_now.length() > 3.0 else atan2(-h_dir.x, -h_dir.y)
				_step_velocity_and_attitude(Vector3(h_dir.x * ISLAND_HOLD_SPEED_MPS, h_vy, h_dir.y * ISLAND_HOLD_SPEED_MPS), 2.4, 2.0, 1.5, h_yaw, ISLAND_HOLD_SPEED_MPS, false, dt)
				_atc_retry_t -= dt
				if _atc_retry_t <= 0.0:
					_atc_retry_t = 0.85
					if _request_helipad_clearance("LANDING"):
						_waiting_helipad_landing = false
						_hold_announced = false
						_phase = FlightPhase.APPROACH_FLARE
						_phase_t = 0.0
				return

			var desired_land := _resolve_vn8618_safe_pad_pos(_flight_dest_pad, _flight_dest_pos)
			var raw_to_dest := Vector2(_flight_dest_pos.x - global_position.x, _flight_dest_pos.z - global_position.z)
			var raw_hdist := raw_to_dest.length()
			if raw_hdist < 950.0:
				_smooth_land_target = _smooth_land_target.move_toward(desired_land, 5.5 * dt)
			else:
				_smooth_land_target = _flight_dest_pos

			# Gentle scenic lateral curve over open ocean that vanishes well before 480m approach
			var frac := clampf(1.0 - raw_hdist / _leg_total_dist, 0.0, 1.0)
			var arc_env := sin(clampf(frac / 0.68, 0.0, 1.0) * PI) if frac < 0.68 else 0.0
			var perp := Vector2(-leg_vec.z, leg_vec.x).normalized()
			var aim_xz := Vector2(_smooth_land_target.x, _smooth_land_target.z) + perp * (arc_env * 65.0)
			var to_aim := aim_xz - Vector2(global_position.x, global_position.z)
			var aim_dir := to_aim / maxf(to_aim.length(), 0.001)
			var to_land := Vector2(_smooth_land_target.x - global_position.x, _smooth_land_target.z - global_position.z)
			var hdist := to_land.length()

			# Continuous braking profile starts early (~810m) so speed is cleanly ~41 m/s at 480m glideslope entry
			var desired_hspd := AviationKinematics.approach_speed_profile(hdist, CRUISE_SPEED_MPS, APPROACH_DECEL_MPS2, 0.0)
			var desired_vy := clampf((cruise_alt - global_position.y) * 0.85, -2.2, 3.2)
			var desired_vel := Vector3(aim_dir.x * desired_hspd, desired_vy, aim_dir.y * desired_hspd)
			var tgt_yaw := atan2(-aim_dir.x, -aim_dir.y)
			_step_velocity_and_attitude(desired_vel, 2.4, 2.0, 1.8, tgt_yaw, CRUISE_SPEED_MPS, false, dt)

			if hdist <= APPROACH_TRIGGER_DIST_M:
				if _flight_dest_pad == PadLocation.TRUONG_SA:
					if _request_helipad_clearance("LANDING"):
						_waiting_helipad_landing = false
						_hold_announced = false
						_phase = FlightPhase.APPROACH_FLARE
						_phase_t = 0.0
					else:
						_waiting_helipad_landing = true
						_atc_retry_t = 0.85
						var rel_hold := Vector2(global_position.x - ISLAND_HOLD_CENTER.x, global_position.z - ISLAND_HOLD_CENTER.z)
						_hold_orbit_angle = atan2(rel_hold.y, rel_hold.x)
						if not _hold_announced:
							_hold_announced = true
							if _is_held_by_commander():
								flight_announcement.emit("EC-225 bay chờ ngoài khơi theo lệnh Thủ trưởng (HOLD)!")
							else:
								flight_announcement.emit("EC-225 đang bay vòng chờ huấn lệnh hạ cánh ATC Sân đỗ H...")
				else:
					_phase = FlightPhase.APPROACH_FLARE
					_phase_t = 0.0
		FlightPhase.APPROACH_FLARE:
			_tick_approach_flare_phase(dt, CRUISE_SPEED_MPS)
		FlightPhase.FINAL_DESCEND:
			_tick_final_descend_phase(dt)


func _apply_pose() -> void:
	if _hull_root != null:
		_hull_root.rotation_order = EULER_ORDER_YXZ
		_hull_root.rotation = Vector3(_cur_pitch + _torque_shake_pitch, _cur_yaw, _cur_roll + _torque_shake_roll)


func _update_rotors_and_lights(dt: float) -> void:
	if _rotor_rpm > 0.005:
		var main_spin := lerpf(0.0, 24.5, _rotor_rpm) * dt
		var tail_spin := lerpf(0.0, 62.0, _rotor_rpm) * dt
		if _main_rotor != null:
			_main_rotor.rotation.y = wrapf(_main_rotor.rotation.y + main_spin, -PI, PI)
		if _tail_rotor != null:
			_tail_rotor.rotation.x = wrapf(_tail_rotor.rotation.x + tail_spin, -PI, PI)

	# Hide MainRotorBlurDisc completely while parked at idle (<= 0.42 -> 0 DC parked) & fade smoothly during coast-down!
	if _rotor_blur_disc != null:
		var show_blur := (_rotor_rpm >= 0.45)
		_rotor_blur_disc.visible = show_blur
		if show_blur and _rotor_blur_mat != null:
			var blur_alpha := clampf((_rotor_rpm - 0.45) * 0.44, 0.0, 0.22)
			_rotor_blur_mat.albedo_color = Color(0.16, 0.19, 0.22, blur_alpha)

	if _strobe_mat != null:
		var cyc := fposmod(_anim_t, 1.25)
		var flash := 1.0 if (cyc < 0.08 or (cyc > 0.15 and cyc < 0.23)) else 0.0
		_strobe_mat.emission_energy_multiplier = 0.25 + flash * 6.0

	if _beacon_mat != null:
		var bp := 0.5 + 0.5 * sin(_anim_t * TAU * 1.4)
		_beacon_mat.emission_energy_multiplier = lerpf(0.35, 4.6, bp * bp)


# ==============================================================================
# CAMERAS (Scenic Exterior Orbit + Panoramic Cabin View, Touch-Look Ready)
# ==============================================================================
func _setup_cameras() -> void:
	_orbit_pivot = Node3D.new()
	_orbit_pivot.name = "ScenicOrbitPivot"
	add_child(_orbit_pivot)

	_orbit_cam = Camera3D.new()
	_orbit_cam.name = "ScenicOrbitCamera"
	_orbit_cam.fov = 66.0
	_orbit_cam.near = 0.25
	_orbit_cam.far = 11000.0
	_orbit_cam.current = false
	_orbit_pivot.add_child(_orbit_cam)

	_cabin_pivot = Node3D.new()
	_cabin_pivot.name = "CabinViewPivot"
	_cabin_pivot.position = Vector3(0.0, 2.22, -3.55)
	_hull_root.add_child(_cabin_pivot)

	_cabin_cam = Camera3D.new()
	_cabin_cam.name = "CabinViewCamera"
	_cabin_cam.fov = 74.0
	_cabin_cam.near = 0.15
	_cabin_cam.far = 11000.0
	_cabin_cam.current = false
	_cabin_pivot.add_child(_cabin_cam)


func _activate_current_camera() -> void:
	if _is_cabin_cam:
		if _orbit_cam != null:
			_orbit_cam.current = false
		if _cabin_cam != null:
			_cabin_cam.make_current()
	else:
		if _cabin_cam != null:
			_cabin_cam.current = false
		if _orbit_cam != null:
			_orbit_cam.make_current()


func _update_cameras(dt: float) -> void:
	if not _player_controlling:
		return
	var is_user_looking := _rmb_looking or (_game_state != null and bool(_game_state.get("touch_look_active")))
	if not GameState.is_gameplay_input_blocked():
		var kb_cam := float(Input.is_key_pressed(KEY_R)) - float(Input.is_key_pressed(KEY_Q))
		if absf(kb_cam) > 0.01:
			_cam_idle_timer = 0.0
			is_user_looking = true
			if _is_cabin_cam:
				_cabin_yaw = clampf(_cabin_yaw - kb_cam * 1.9 * dt, -1.95, 1.95)
			else:
				_orbit_yaw = wrapf(_orbit_yaw - kb_cam * 1.9 * dt, -PI, PI)
	if is_user_looking or _is_cabin_cam:
		_cam_idle_timer = 0.0
	else:
		_cam_idle_timer += dt
	# Gentle scenic auto-follow behind tail after 2.0s idle while flying (lerp_angle, never fights user touch!)
	if not _is_cabin_cam and not is_user_looking and _cam_idle_timer > 2.0 and absf(_cur_speed_mps) > 0.4:
		_orbit_yaw = lerp_angle(_orbit_yaw, 0.0, clampf(dt * 1.4, 0.0, 1.0))
		_orbit_pitch = lerpf(_orbit_pitch, -0.26, clampf(dt * 1.4, 0.0, 1.0))
	if _orbit_pivot != null and _orbit_cam != null:
		_orbit_pivot.position = Vector3(0.0, 2.4, 0.0)
		var total_yaw := _cur_yaw + _orbit_yaw
		var horiz := cos(_orbit_pitch) * _orbit_dist
		var vert := -sin(_orbit_pitch) * _orbit_dist
		var cam_ofs := Vector3(sin(total_yaw) * horiz, maxf(vert, 1.2), cos(total_yaw) * horiz)
		_orbit_cam.position = cam_ofs
		_orbit_cam.look_at(global_position + Vector3(0.0, 2.2, 0.0), Vector3.UP)

	if _cabin_pivot != null:
		_cabin_pivot.rotation = Vector3(_cabin_pitch, _cabin_yaw, 0.0)


# ==============================================================================
# VISUAL ASSEMBLY (EC225ModelBuilder "sar_island" + Rotor Blur Disc + Nav Lights)
# ==============================================================================
func _build_helicopter_visuals() -> void:
	_hull_root = Node3D.new()
	_hull_root.name = "EC225HullRoot"
	add_child(_hull_root)

	# Gentle hull static collider on layer 1 when parked (automatically disabled when boarded)
	var body := StaticBody3D.new()
	body.name = "HeliHullCollider"
	body.collision_layer = 1
	body.collision_mask = 0
	body.position = Vector3(0.0, 1.8, 0.2)
	var col := CollisionShape3D.new()
	var shape := BoxShape3D.new()
	shape.size = Vector3(2.8, 3.1, 9.2)
	col.shape = shape
	body.add_child(col)
	_hull_root.add_child(body)
	_hull_collider_shape = col

	var built: Dictionary = EC225ModelBuilder.spawn_ec225(_hull_root, "sar_island")
	_main_rotor = built.get("main_rotor") as Node3D
	_tail_rotor = built.get("tail_rotor") as Node3D

	# Subtle translucent main rotor blur disc (hidden when parked, render_priority=2 above ocean!)
	_rotor_blur_mat = StandardMaterial3D.new()
	_rotor_blur_mat.albedo_color = Color(0.16, 0.19, 0.22, 0.0)
	_rotor_blur_mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	_rotor_blur_mat.cull_mode = BaseMaterial3D.CULL_DISABLED
	_rotor_blur_mat.roughness = 0.42
	_rotor_blur_mat.render_priority = 2

	_rotor_blur_disc = MeshInstance3D.new()
	_rotor_blur_disc.name = "MainRotorBlurDisc"
	var cm := CylinderMesh.new()
	cm.top_radius = 7.55
	cm.bottom_radius = 7.55
	cm.height = 0.04
	cm.radial_segments = 28
	cm.material = _rotor_blur_mat
	_rotor_blur_disc.mesh = cm
	_rotor_blur_disc.position = Vector3(0.0, 4.26, -0.65)
	_rotor_blur_disc.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	_rotor_blur_disc.visible = false
	_hull_root.add_child(_rotor_blur_disc)

	# Aviation Nav Lights & Strobes (emissive only, 0 OmniLight / SpotLight!)
	_strobe_mat = StandardMaterial3D.new()
	_strobe_mat.albedo_color = Color(1.0, 0.98, 0.92)
	_strobe_mat.emission_enabled = true
	_strobe_mat.emission = Color(1.0, 0.98, 0.90)
	_strobe_mat.emission_energy_multiplier = 3.0

	_beacon_mat = StandardMaterial3D.new()
	_beacon_mat.albedo_color = Color(1.0, 0.14, 0.10)
	_beacon_mat.emission_enabled = true
	_beacon_mat.emission = Color(1.0, 0.14, 0.08)
	_beacon_mat.emission_energy_multiplier = 2.4

	# Port red sponson nav, Starboard green sponson nav, Tail white strobe, Top red beacon
	_add_nav_lamp(_hull_root, Vector3(-1.82, 1.06, -0.25), 0.12, WorldBuilderUtils.get_mat("beacon_red"))
	_add_nav_lamp(_hull_root, Vector3( 1.82, 1.06, -0.25), 0.12, WorldBuilderUtils.get_mat("beacon_green"))
	_add_nav_lamp(_hull_root, Vector3( 0.0,  4.48,  9.35), 0.14, _strobe_mat)
	_add_nav_lamp(_hull_root, Vector3( 0.0,  3.62,  2.25), 0.13, _beacon_mat)


func _add_nav_lamp(parent: Node3D, pos: Vector3, rad: float, mat: Material) -> void:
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
