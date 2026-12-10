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
signal action_buttons_changed()
signal sar_mission_state_changed(unit_id: String, stage: String, detail: String)
signal sar_victim_landed_at_airfield(unit_id: String, pickup_pos: Vector3, victim_info: Dictionary)

enum PadLocation {
	TRUONG_SA,
	DK1_PLATFORM,
	OIL_RIG,
	MOBILE_HELIDECK,
}

enum FlightMode {
	PARKED,
	TOUR_ISLAND,
	FLY_TO_DK1,
	FLY_TO_TRUONG_SA,
	FLY_TO_OIL_RIG,
	FLY_TO_MOBILE_DECK,
	SAR_MISSION,
	MANUAL_FLIGHT,
}

enum FlightPhase {
	IDLE,
	SPOOL_UP,
	HOVER_CHECK,
	CLIMB_OUT,
	CRUISE_OR_TOUR,
	APPROACH_FLARE,
	FINAL_DESCEND,
	SAR_HOISTING,
}

const PAD_TRUONG_SA := Vector3(128.0, 2.66, -266.0)
const PAD_DK1 := Vector3(1555.0, 17.5, 1315.0)
const PAD_OIL_RIG := Vector3(220.0, 24.50, 2600.0)
const OIL_RIG_POS := Vector3(220.0, 0.0, 2620.0)
const DISEMBARK_TRUONG_SA := Vector3(132.5, 2.74, -262.0) # Starboard rescue door side, >= 4.0m clear of collider on Helipad H
const DISEMBARK_DK1 := Vector3(1561.0, 17.58, 1320.5)
const DISEMBARK_OIL_RIG := Vector3(226.5, 24.58, 2606.0)
const SAR_AMBULANCE_PICKUP_POS := Vector3(120.5, 2.62, -260.0)
const SAR_HOVER_ALT_ABOVE_WAVE_M: float = 16.0
const SAR_CRUISE_ALT_M: float = 72.0
const MANUAL_SAR_MAX_DIST_M: float = 38.0
const MANUAL_SAR_MIN_ALT_M: float = 10.0
const MANUAL_SAR_MAX_ALT_M: float = 28.0
const MANUAL_SAR_MAX_SPEED_KMH: float = 25.0
const MANUAL_MAX_FWD_MPS: float = 48.0
const MANUAL_MAX_REV_MPS: float = 14.0
const MANUAL_MAX_VERT_MPS: float = 4.6
const COLLIDER_ENABLE_MAX_AGL_M: float = 4.0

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
var _hull_collider_data: Dictionary = {}
var _sar_hoist_kit: SarHeliHoistKit = null
var _ocean_physics: Node = null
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
var _touch_move_vec: Vector2 = Vector2.ZERO
var _touch_alt_input: float = 0.0

## Mobile helideck (CSB 8005 / group "mobile_helideck") live pose cache (duck-typed, throttled & per-tick cached)
var _mobile_deck_node: Node3D = null
var _mobile_deck_label: String = "Sân đáp CSB 8005"
var _mobile_deck_last_pos: Vector3 = Vector3.ZERO
var _mobile_deck_last_yaw: float = 0.0
var _mobile_deck_last_vel: Vector3 = Vector3.ZERO
var _mobile_deck_scan_t: float = 1.0
var _mobile_deck_pose_valid: bool = false
var _mobile_deck_pose_proc_frame: int = -1
var _mobile_deck_pose_phys_frame: int = -1
var _mobile_deck_pose_cache: Dictionary = {}
var _empty_pose_dict: Dictionary = {}

## Autonomous Maritime SAR mission state (Wave 2 API)
var _sar_active: bool = false
var _sar_returning: bool = false
var _sar_hoist_started: bool = false
var _sar_victim_secured: bool = false
var _sar_target_xz: Vector2 = Vector2.ZERO
var _sar_victim_info: Dictionary = {}
var _sar_on_victim_attached: Callable = Callable()
var _sar_hover_stable_t: float = 0.0

## Manual flight & Commander-piloted SAR hoist state
var _manual_sar_active: bool = false
var _manual_sar_target_xz: Vector2 = Vector2.ZERO
var _manual_sar_victim_info: Dictionary = {}
var _manual_sar_on_attached: Callable = Callable()
var _manual_sar_on_delivered: Callable = Callable()
var _manual_sar_hoist_lock: bool = false
var _manual_sar_victim_onboard: bool = false
var _manual_auto_transit_sar: bool = false
var _living_ai: Node = null
var _crew_mount: VehicleCrewVisualMount = null
var _hoist_copilot_hidden: bool = false


func _ready() -> void:
	_game_state = get_node_or_null("/root/GameState")
	_ocean_physics = get_node_or_null("/root/OceanPhysics")
	add_to_group("interactable_vehicles")
	global_position = PAD_TRUONG_SA
	_prev_pos = PAD_TRUONG_SA
	_get_atc_ref()
	_build_helicopter_visuals()
	_setup_cameras()
	_apply_pose()
	_sync_compound_collider()


func _exit_tree() -> void:
	if _atc_ref != null and is_instance_valid(_atc_ref) and _atc_ref.has_method("release_helipad"):
		_atc_ref.call("release_helipad", CALLSIGN)
	if _sar_hoist_kit != null and is_instance_valid(_sar_hoist_kit):
		_sar_hoist_kit.cancel_hoist()
	AircraftColliderUtils.clear_compound_ref(_hull_collider_data)
	_sar_on_victim_attached = Callable()
	_manual_sar_on_attached = Callable()
	_manual_sar_on_delivered = Callable()
	_sar_victim_info.clear()
	_manual_sar_victim_info.clear()
	_mobile_deck_node = null
	_mobile_deck_pose_valid = false
	_mobile_deck_pose_cache.clear()
	_empty_pose_dict.clear()
	_sar_hoist_kit = null
	_ocean_physics = null
	_atc_ref = null
	_has_helipad_clearance = false
	_helipad_clearance_purpose = ""
	_waiting_helipad_takeoff = false
	_waiting_helipad_landing = false
	_touch_alt_input = 0.0
	_player_ref = null
	_game_state = null
	_hull_root = null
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
	_crew_mount = null
	_living_ai = null
	_hoist_copilot_hidden = false


func bind_living_ai(living_ai: Node) -> void:
	_living_ai = living_ai
	if _crew_mount != null and is_instance_valid(_crew_mount):
		_crew_mount.bind_living_ai(living_ai)
	if _sar_hoist_kit != null and is_instance_valid(_sar_hoist_kit) and _sar_hoist_kit.has_method("bind_living_ai"):
		_sar_hoist_kit.call("bind_living_ai", living_ai, "pil_ec225_2")


func set_sar_victim_appearance_seed(seed_val: int) -> void:
	if _sar_hoist_kit != null and is_instance_valid(_sar_hoist_kit) and _sar_hoist_kit.has_method("set_victim_appearance_seed"):
		_sar_hoist_kit.call("set_victim_appearance_seed", seed_val)


func _physics_process(_delta: float) -> void:
	if _flight_mode == FlightMode.PARKED and _current_pad == PadLocation.MOBILE_HELIDECK:
		var pose := _query_mobile_helideck_pose()
		if not pose.is_empty():
			global_position = pose["pos"] as Vector3
			_cur_yaw = float(pose["yaw"])
			_apply_pose()
	_sync_compound_collider()


func _process(delta: float) -> void:
	var dt := minf(delta, 0.05)
	if dt <= 0.0:
		return
	_anim_t += dt
	_torque_shake_pitch = 0.0
	_torque_shake_roll = 0.0
	_mobile_deck_scan_t += dt

	match _flight_mode:
		FlightMode.PARKED:
			_tick_parked(dt)
		FlightMode.TOUR_ISLAND:
			_tick_tour_island(dt)
		FlightMode.FLY_TO_DK1, FlightMode.FLY_TO_TRUONG_SA, FlightMode.FLY_TO_OIL_RIG, FlightMode.FLY_TO_MOBILE_DECK:
			_tick_pad_transfer(dt)
		FlightMode.SAR_MISSION:
			_tick_sar_mission(dt)
		FlightMode.MANUAL_FLIGHT:
			_tick_manual_flight(dt)

	if dt > 0.0001:
		var raw_spd := _vel.length()
		if _flight_mode == FlightMode.PARKED:
			if _current_pad == PadLocation.MOBILE_HELIDECK:
				raw_spd = 0.0
			elif raw_spd < 0.05:
				raw_spd = (global_position - _prev_pos).length() / dt
		_cur_speed_mps = lerpf(_cur_speed_mps, raw_spd, clampf(dt * 8.0, 0.0, 1.0))
	_prev_pos = global_position

	_apply_pose()
	_sync_compound_collider()
	_update_rotors_and_lights(dt)
	_update_cameras(dt)

	if _crew_mount != null and is_instance_valid(_crew_mount):
		var hoisting_now: bool = (_sar_hoist_kit != null and is_instance_valid(_sar_hoist_kit) and _sar_hoist_kit.is_hoisting())
		if hoisting_now != _hoist_copilot_hidden:
			_hoist_copilot_hidden = hoisting_now
			_crew_mount.set_slot_visibility_override("pilot_2", -1 if hoisting_now else 0)
		var vp := get_viewport()
		var cam := vp.get_camera_3d() if vp != null else null
		var obs_pos: Vector3 = cam.global_position if cam != null else Vector3.ZERO
		_crew_mount.sync_tick(dt, obs_pos)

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
		var handled := false
		if event.keycode == KEY_V:
			trigger_action("cam")
			handled = true
		elif event.keycode == KEY_H:
			trigger_action("sar_hoist")
			handled = true
		elif event.keycode == KEY_F:
			trigger_action("heli_manual_fly")
			handled = true
		elif event.keycode == KEY_L:
			if _flight_mode == FlightMode.MANUAL_FLIGHT:
				_initiate_nearest_pad_landing()
				handled = true
		elif event.keycode == KEY_1:
			trigger_action("heli_tour_island")
			handled = true
		elif event.keycode == KEY_2:
			trigger_action("heli_fly_dk1")
			handled = true
		elif event.keycode == KEY_3:
			trigger_action("heli_fly_oil_rig")
			handled = true
		elif event.keycode == KEY_4:
			if _find_mobile_helideck_node(true) != null:
				trigger_action("heli_fly_mobile_deck")
				handled = true
		elif event.keycode == KEY_K or event.keycode == KEY_SPACE:
			if _flight_mode != FlightMode.PARKED and _flight_mode != FlightMode.MANUAL_FLIGHT and _flight_mode != FlightMode.SAR_MISSION:
				trigger_action("skip_flight")
				handled = true
		if handled:
			get_viewport().set_input_as_handled()


# ==============================================================================
# SHARED VEHICLE CONTRACT (Group: "interactable_vehicles")
# ==============================================================================
func get_interact_prompt() -> String:
	match _current_pad:
		PadLocation.DK1_PLATFORM:
			return "[E] Lên trực thăng EC-225 (Nhà Giàn DK1/15)"
		PadLocation.OIL_RIG:
			return "[E] Lên trực thăng EC-225 (Giàn Khoan ĐẠI HÙNG-TS)"
		PadLocation.MOBILE_HELIDECK:
			return "[E] Lên trực thăng EC-225 (%s)" % _mobile_deck_label
		_:
			return "[E] Lên trực thăng EC-225 (Sân đỗ Trường Sa)"


func get_interact_world_pos() -> Vector3:
	return global_position + Vector3(0.0, 1.8, 0.0)


func get_interact_radius() -> float:
	return INTERACT_RADIUS


func can_board_now() -> bool:
	if is_busy_with_sar():
		var hoisting := (_sar_hoist_kit != null and is_instance_valid(_sar_hoist_kit) and _sar_hoist_kit.is_hoisting())
		if hoisting or _phase != FlightPhase.SPOOL_UP or _get_current_agl() > 1.2:
			return false
	return true


func enter_vehicle(player: Node3D) -> void:
	if is_busy_with_sar():
		var hoisting := (_sar_hoist_kit != null and is_instance_valid(_sar_hoist_kit) and _sar_hoist_kit.is_hoisting())
		if hoisting or _phase != FlightPhase.SPOOL_UP or _get_current_agl() > 1.2:
			flight_announcement.emit("EC-225 đang thực hiện nhiệm vụ cứu hộ tự động!")
			return
		# Commander taking over while still on pad during SAR spool-up -> abort cleanly so MaritimeSarManager frees EN_ROUTE
		abort_maritime_sar()
	_player_ref = player
	_player_controlling = true
	if _crew_mount != null and is_instance_valid(_crew_mount):
		_crew_mount.set_override_commander_on_slot("pilot_1", true)
	_touch_move_vec = Vector2.ZERO
	_touch_alt_input = 0.0
	_cam_idle_timer = 0.0
	_sync_compound_collider()
	_activate_current_camera()
	action_buttons_changed.emit()
	var loc_name := "Đảo Trường Sa Lớn" if _current_pad == PadLocation.TRUONG_SA else _get_pad_display_name(_current_pad)
	flight_announcement.emit("Đã lên EC-225 Super Puma tại %s · Chọn hành trình bay hoặc [F] Tự lái!" % loc_name)


func _get_height_above_deck() -> float:
	if _flight_mode == FlightMode.MANUAL_FLIGHT:
		return _get_current_agl()
	var deck_pos := _get_pad_pos(_current_pad)
	if _flight_mode != FlightMode.PARKED:
		var dest_pos := _get_pad_pos(_flight_dest_pad)
		if global_position.distance_squared_to(dest_pos) < global_position.distance_squared_to(deck_pos):
			deck_pos = dest_pos
	return global_position.y - deck_pos.y


func exit_vehicle(force: bool = false) -> Vector3:
	if not force:
		if _manual_sar_hoist_lock or (_sar_hoist_kit != null and _sar_hoist_kit.is_hoisting()):
			flight_announcement.emit("Đang vận hành tời cáp cứu hộ SAR! Hãy chờ thu cáp hoàn tất rồi mới rời trực thăng.")
			return Vector3.INF
		var height_above_deck := _get_height_above_deck()
		if height_above_deck > MAX_DISEMBARK_DECK_HEIGHT_M:
			if _flight_mode == FlightMode.MANUAL_FLIGHT:
				flight_announcement.emit(
					"Không thể rời trực thăng ở độ cao %.1fm! Hãy hạ cánh xuống sân đỗ hoặc bấm [L] hạ cánh tự động." % height_above_deck
				)
			elif _flight_mode != FlightMode.PARKED:
				flight_announcement.emit(
					"Không thể rời trực thăng ở độ cao %.1fm! Hãy chờ hạ cánh hoặc bấm [Bỏ qua nhanh]." % height_above_deck
				)
			else:
				flight_announcement.emit(
					"Không thể rời trực thăng khi đang treo cao %.1fm chờ VN-8618 nhường sàn đáp!" % height_above_deck
				)
			return Vector3.INF
	if _flight_mode == FlightMode.MANUAL_FLIGHT:
		_manual_sar_hoist_lock = false
		_manual_auto_transit_sar = false
		if _sar_hoist_kit != null and _sar_hoist_kit.is_hoisting():
			_sar_hoist_kit.cancel_hoist()
		var nearest_pad := _find_nearest_pad_location()
		_flight_dest_pad = nearest_pad
		_flight_dest_pos = _get_pad_pos(nearest_pad)
		_complete_flight_immediately()
	elif _flight_mode != FlightMode.PARKED:
		_complete_flight_immediately()
		if not force:
			var post_height := global_position.y - _get_pad_pos(_current_pad).y
			if post_height > MAX_DISEMBARK_DECK_HEIGHT_M:
				flight_announcement.emit(
					"Không thể rời trực thăng khi đang treo cao %.1fm chờ VN-8618 nhường sàn đáp!" % post_height
				)
				return Vector3.INF
	var prev_player := _player_ref
	_player_controlling = false
	if _crew_mount != null and is_instance_valid(_crew_mount):
		_crew_mount.set_override_commander_on_slot("pilot_1", false)
	_touch_move_vec = Vector2.ZERO
	_touch_alt_input = 0.0
	_rmb_looking = false
	GameState.release_mouse_capture()
	_player_ref = null
	if _orbit_cam != null:
		_orbit_cam.current = false
	if _cabin_cam != null:
		_cabin_cam.current = false
	_sync_compound_collider()
	var safe_disembark_pos := _get_disembark_pos(_current_pad)
	if not force and _current_pad == PadLocation.MOBILE_HELIDECK and prev_player != null and is_instance_valid(prev_player):
		var ship := _find_mobile_helideck_node(true)
		if ship != null and is_instance_valid(ship) and ship.has_method("enter_onboard_walk_from_helideck"):
			var moored := false
			if ship.has_method("is_moored"):
				moored = bool(ship.call("is_moored"))
			elif ship.get("_is_moored_at_berth") != null:
				moored = bool(ship.get("_is_moored_at_berth"))
			var ship_spd := 0.0
			if ship.has_method("get_speed_mps"):
				ship_spd = absf(float(ship.call("get_speed_mps")))
			elif ship.get("_speed_mps") != null:
				ship_spd = absf(float(ship.get("_speed_mps")))
			if not moored or ship_spd > 0.3:
				ship.call("enter_onboard_walk_from_helideck", prev_player, safe_disembark_pos)
	return safe_disembark_pos


func is_player_controlling() -> bool:
	return _player_controlling


func set_manual_altitude_input(val: float) -> void:
	_touch_alt_input = clampf(val, -1.0, 1.0)


func is_manual_flight_active() -> bool:
	return _flight_mode == FlightMode.MANUAL_FLIGHT


func set_touch_input(move_vec: Vector2, look_delta: Vector2) -> void:
	if not _player_controlling:
		return
	_touch_move_vec = move_vec
	if look_delta.length_squared() > 0.0001:
		_cam_idle_timer = 0.0
	if _is_cabin_cam:
		_cabin_yaw = clampf(_cabin_yaw - look_delta.x * _touch_look_sens, -1.95, 1.95)
		_cabin_pitch = clampf(_cabin_pitch - look_delta.y * _touch_look_sens, -0.62, 0.42)
	else:
		_orbit_yaw = wrapf(_orbit_yaw - look_delta.x * _touch_look_sens, -PI, PI)
		_orbit_pitch = clampf(_orbit_pitch - look_delta.y * _touch_look_sens, -1.05, 0.25)
		if _flight_mode != FlightMode.MANUAL_FLIGHT and absf(move_vec.y) > 0.15:
			_orbit_dist = clampf(_orbit_dist + move_vec.y * 0.25, 11.5, 32.0)


func get_altitude_agl_m() -> float:
	return _get_current_agl()


func get_airspeed_kmh() -> float:
	return _cur_speed_mps * GameState.MPS_TO_KMH


func get_airspeed_knots() -> float:
	return get_airspeed_kmh() / 1.852


func get_hud_telemetry() -> String:
	var spd_str := GameState.format_speed_kmh(_cur_speed_mps)
	var alt_m := int(round(_get_current_agl()))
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
		FlightMode.FLY_TO_MOBILE_DECK:
			var deck_p := _get_pad_pos(PadLocation.MOBILE_HELIDECK)
			var dist_str := GameState.format_distance_metric(global_position.distance_to(deck_p))
			return "EC-225 · Bay %s (%s) · %s · %dm" % [_mobile_deck_label, dist_str, spd_str, alt_m]
		FlightMode.FLY_TO_TRUONG_SA:
			var dist_str := GameState.format_distance_metric(global_position.distance_to(PAD_TRUONG_SA))
			return "EC-225 · Bay về Trường Sa (%s) · %s · %dm" % [dist_str, spd_str, alt_m]
		FlightMode.SAR_MISSION:
			return "EC-225 · %s · %s · %dm" % [get_status_label(), spd_str, alt_m]
		FlightMode.MANUAL_FLIGHT:
			return "EC-225 · %s · %s · %dm" % [get_status_label(), spd_str, alt_m]
	return "EC-225 · %s · %dm" % [spd_str, alt_m]


func get_action_buttons() -> Array[Dictionary]:
	var tour_label := "Bay ngắm Giàn (~90s)" if _current_pad == PadLocation.OIL_RIG else ("Bay ngắm DK1 (~90s)" if _current_pad == PadLocation.DK1_PLATFORM else "Bay ngắm đảo (~90s)")
	var dk1_label := "Bay về Trường Sa" if _current_pad == PadLocation.DK1_PLATFORM else "Bay Nhà Giàn DK1"
	var rig_label := "Bay về Trường Sa" if _current_pad == PadLocation.OIL_RIG else "Bay Giàn Đại Hùng"
	var btns: Array[Dictionary] = [
		{"id": "heli_tour_island", "label": tour_label},
		{"id": "heli_fly_dk1", "label": dk1_label},
		{"id": "heli_fly_oil_rig", "label": rig_label},
	]
	if _find_mobile_helideck_node(true) != null:
		var mob_label := "Bay về Trường Sa" if _current_pad == PadLocation.MOBILE_HELIDECK else "Bay CSB 8005"
		btns.append({"id": "heli_fly_mobile_deck", "label": mob_label})
	var man_lbl := "Hạ Cánh Gần Nhất" if _flight_mode == FlightMode.MANUAL_FLIGHT else "Tự Lái [F]"
	btns.append({"id": "heli_manual_fly", "label": man_lbl})
	if _manual_sar_active and not _manual_sar_victim_onboard:
		btns.append({"id": "heli_fly_sar_target", "label": "Bay Tới SAR"})
	btns.append({"id": "skip_flight", "label": "Bỏ qua nhanh"})
	btns.append({"id": "cam", "label": "Góc nhìn"})
	return btns


func trigger_action(action_id: String) -> void:
	match action_id:
		"heli_tour_island":
			start_island_tour()
		"heli_fly_dk1":
			start_dk1_transfer()
		"heli_fly_oil_rig":
			start_oil_rig_transfer()
		"heli_fly_mobile_deck":
			start_mobile_deck_transfer()
		"heli_manual_fly":
			if _flight_mode == FlightMode.MANUAL_FLIGHT:
				_initiate_nearest_pad_landing()
			else:
				start_manual_flight()
		"heli_fly_sar_target":
			start_manual_sar_approach()
		"sar_hoist":
			trigger_manual_sar_hoist()
		"skip_flight":
			if _flight_mode != FlightMode.PARKED and _flight_mode != FlightMode.MANUAL_FLIGHT and _flight_mode != FlightMode.SAR_MISSION:
				_complete_flight_immediately()
		"cam":
			_is_cabin_cam = not _is_cabin_cam
			if _player_controlling:
				_activate_current_camera()


# ==============================================================================
# FLIGHT MODE ORCHESTRATION (4-PAD NETWORK: TRUONG SA / DK1 / OIL RIG / CSB 8005)
# ==============================================================================
func _find_mobile_helideck_node(force_scan: bool = false) -> Node3D:
	if _mobile_deck_node != null and is_instance_valid(_mobile_deck_node) and _mobile_deck_node.has_method("get_helideck_world_pose"):
		return _mobile_deck_node
	_mobile_deck_node = null
	if not is_inside_tree():
		return null
	if not force_scan and _mobile_deck_scan_t < 1.0:
		return null
	_mobile_deck_scan_t = 0.0
	var tree := get_tree()
	if tree == null:
		return null
	var nodes := tree.get_nodes_in_group("mobile_helideck")
	var best: Node3D = null
	var best_d2 := INF
	for n in nodes:
		if n is Node3D and is_instance_valid(n) and n.has_method("get_helideck_world_pose"):
			var d2 := (n as Node3D).global_position.distance_squared_to(global_position)
			if d2 < best_d2:
				best_d2 = d2
				best = n as Node3D
	_mobile_deck_node = best
	return _mobile_deck_node


func _query_mobile_helideck_pose(force_refresh: bool = false) -> Dictionary:
	var p_frame := Engine.get_process_frames()
	var phy_frame := Engine.get_physics_frames()
	if not force_refresh and p_frame == _mobile_deck_pose_proc_frame and phy_frame == _mobile_deck_pose_phys_frame:
		return _mobile_deck_pose_cache if _mobile_deck_pose_valid else _empty_pose_dict
	_mobile_deck_pose_proc_frame = p_frame
	_mobile_deck_pose_phys_frame = phy_frame
	var node := _find_mobile_helideck_node(force_refresh)
	if node == null:
		_mobile_deck_pose_valid = false
		return _empty_pose_dict
	var pose_v: Variant = node.call("get_helideck_world_pose")
	if not (pose_v is Dictionary):
		_mobile_deck_pose_valid = false
		return _empty_pose_dict
	var pose := pose_v as Dictionary
	var p_v: Variant = pose.get("pos", Vector3.ZERO)
	if not (p_v is Vector3):
		_mobile_deck_pose_valid = false
		return _empty_pose_dict
	_mobile_deck_last_pos = p_v as Vector3
	_mobile_deck_last_yaw = float(pose.get("yaw", 0.0))
	var v_v: Variant = pose.get("vel", Vector3.ZERO)
	_mobile_deck_last_vel = v_v as Vector3 if v_v is Vector3 else Vector3.ZERO
	var lbl := str(pose.get("label", "Sân đáp CSB 8005"))
	if not lbl.is_empty():
		_mobile_deck_label = lbl
	_mobile_deck_pose_cache["pos"] = _mobile_deck_last_pos
	_mobile_deck_pose_cache["yaw"] = _mobile_deck_last_yaw
	_mobile_deck_pose_cache["vel"] = _mobile_deck_last_vel
	_mobile_deck_pose_cache["label"] = _mobile_deck_label
	_mobile_deck_pose_valid = true
	return _mobile_deck_pose_cache


func _sample_wave_height(wx: float, wz: float) -> float:
	if _ocean_physics != null and is_instance_valid(_ocean_physics):
		if _ocean_physics.has_method("get_wave_height"):
			return float(_ocean_physics.call("get_wave_height", wx, wz))
		if _ocean_physics.has_method("sample_wave_height"):
			return float(_ocean_physics.call("sample_wave_height", wx, wz))
	return 0.0


func _get_current_agl() -> float:
	var gp := global_position
	var ref_y := 0.0
	var d2_ts := (gp.x - PAD_TRUONG_SA.x) * (gp.x - PAD_TRUONG_SA.x) + (gp.z - PAD_TRUONG_SA.z) * (gp.z - PAD_TRUONG_SA.z)
	if d2_ts <= 55.0 * 55.0:
		ref_y = PAD_TRUONG_SA.y
	else:
		var d2_dk1 := (gp.x - PAD_DK1.x) * (gp.x - PAD_DK1.x) + (gp.z - PAD_DK1.z) * (gp.z - PAD_DK1.z)
		if d2_dk1 <= 45.0 * 45.0:
			ref_y = PAD_DK1.y
		else:
			var d2_rig := (gp.x - PAD_OIL_RIG.x) * (gp.x - PAD_OIL_RIG.x) + (gp.z - PAD_OIL_RIG.z) * (gp.z - PAD_OIL_RIG.z)
			if d2_rig <= 55.0 * 55.0:
				ref_y = PAD_OIL_RIG.y
			else:
				var near_mob := false
				if _current_pad == PadLocation.MOBILE_HELIDECK or _flight_dest_pad == PadLocation.MOBILE_HELIDECK or _flight_mode == FlightMode.MANUAL_FLIGHT:
					var mpose := _query_mobile_helideck_pose()
					if not mpose.is_empty():
						var mp := mpose["pos"] as Vector3
						var d2_m := (gp.x - mp.x) * (gp.x - mp.x) + (gp.z - mp.z) * (gp.z - mp.z)
						if d2_m <= 32.0 * 32.0:
							ref_y = mp.y
							near_mob = true
				if not near_mob:
					if _ocean_physics != null and is_instance_valid(_ocean_physics) and _ocean_physics.has_method("get_normalized_island_t"):
						var it := float(_ocean_physics.call("get_normalized_island_t", gp.x, gp.z))
						if it < 1.02 and _ocean_physics.has_method("sample_truong_sa_terrain_y"):
							ref_y = float(_ocean_physics.call("sample_truong_sa_terrain_y", gp.x, gp.z))
						else:
							ref_y = _sample_wave_height(gp.x, gp.z)
					else:
						ref_y = _sample_wave_height(gp.x, gp.z)
	return maxf(gp.y - ref_y, 0.0)


func _sync_compound_collider() -> void:
	var want_enabled := (not _player_controlling) and (_get_current_agl() <= COLLIDER_ENABLE_MAX_AGL_M)
	AircraftColliderUtils.set_compound_enabled(_hull_collider_data, want_enabled)


func _get_into_wind_yaw() -> float:
	var wd := Vector2(-0.70710678, 0.70710678)
	if _ocean_physics != null and is_instance_valid(_ocean_physics):
		var wd_v: Variant = _ocean_physics.get("wind_dir")
		if wd_v is Vector2 and (wd_v as Vector2).length_squared() > 0.001:
			wd = (wd_v as Vector2).normalized()
	elif _game_state != null and is_instance_valid(_game_state):
		var wd2_v: Variant = _game_state.get("wind_dir_xz")
		if wd2_v is Vector2 and (wd2_v as Vector2).length_squared() > 0.001:
			wd = (wd2_v as Vector2).normalized()
	# Nose (-Z) = (-sin(yaw), -cos(yaw)); pointing into wind (-wd) gives yaw = atan2(wd.x, wd.y)
	return atan2(wd.x, wd.y)


func _find_nearest_pad_location() -> PadLocation:
	var best_pad := PadLocation.TRUONG_SA
	var best_d2 := global_position.distance_squared_to(PAD_TRUONG_SA)
	var d2_dk1 := global_position.distance_squared_to(PAD_DK1)
	if d2_dk1 < best_d2:
		best_d2 = d2_dk1
		best_pad = PadLocation.DK1_PLATFORM
	var d2_rig := global_position.distance_squared_to(PAD_OIL_RIG)
	if d2_rig < best_d2:
		best_d2 = d2_rig
		best_pad = PadLocation.OIL_RIG
	var mpose := _query_mobile_helideck_pose()
	if not mpose.is_empty():
		var mp := mpose["pos"] as Vector3
		var d2_mob := global_position.distance_squared_to(mp)
		if d2_mob < best_d2:
			best_pad = PadLocation.MOBILE_HELIDECK
	return best_pad


func _get_pad_pos(pad: PadLocation) -> Vector3:
	match pad:
		PadLocation.DK1_PLATFORM:
			return PAD_DK1
		PadLocation.OIL_RIG:
			return PAD_OIL_RIG
		PadLocation.MOBILE_HELIDECK:
			var mpose := _query_mobile_helideck_pose()
			if not mpose.is_empty():
				return mpose["pos"] as Vector3
			return _mobile_deck_last_pos if _mobile_deck_last_pos != Vector3.ZERO else PAD_TRUONG_SA
		_:
			return PAD_TRUONG_SA


func _get_disembark_pos(pad: PadLocation) -> Vector3:
	match pad:
		PadLocation.DK1_PLATFORM:
			return DISEMBARK_DK1
		PadLocation.OIL_RIG:
			return DISEMBARK_OIL_RIG
		PadLocation.MOBILE_HELIDECK:
			var mpose := _query_mobile_helideck_pose(true)
			var dp := (mpose["pos"] as Vector3) if not mpose.is_empty() else global_position
			var dyaw := float(mpose.get("yaw", _cur_yaw)) if not mpose.is_empty() else _cur_yaw
			var right := Vector3(cos(dyaw), 0.0, -sin(dyaw))
			# 4.5m starboard clear of 1.95m sponson collider edge (>= 2.55m margin) & inside 6.85m helideck rail
			return dp + right * 4.5 + Vector3(0.0, 0.08, 0.0)
		_:
			return DISEMBARK_TRUONG_SA


func _get_pad_parked_yaw(pad: PadLocation) -> float:
	match pad:
		PadLocation.DK1_PLATFORM:
			return PI * 0.75
		PadLocation.OIL_RIG:
			return 0.0
		PadLocation.MOBILE_HELIDECK:
			var mpose := _query_mobile_helideck_pose()
			if not mpose.is_empty():
				return float(mpose.get("yaw", _mobile_deck_last_yaw))
			return _mobile_deck_last_yaw
		_:
			return -PI * 0.25


func _get_pad_display_name(pad: PadLocation) -> String:
	match pad:
		PadLocation.DK1_PLATFORM:
			return "Nhà Giàn DK1/15"
		PadLocation.OIL_RIG:
			return "Giàn Khoan ĐẠI HÙNG-TS"
		PadLocation.MOBILE_HELIDECK:
			return _mobile_deck_label
		_:
			return "Sân đỗ Trường Sa"


func _get_pad_short_name(pad: PadLocation) -> String:
	match pad:
		PadLocation.DK1_PLATFORM:
			return "DK1/15"
		PadLocation.OIL_RIG:
			return "ĐẠI HÙNG-TS"
		PadLocation.MOBILE_HELIDECK:
			return "CSB 8005"
		_:
			return "Sân đỗ H"


func restore_to_pad(pad_i: int) -> void:
	_release_helipad_clearance()
	if _sar_hoist_kit != null and is_instance_valid(_sar_hoist_kit):
		_sar_hoist_kit.cancel_hoist()
	_sar_active = false
	_sar_returning = false
	_sar_hoist_started = false
	_sar_victim_secured = false
	_manual_sar_hoist_lock = false
	_manual_auto_transit_sar = false
	_touch_alt_input = 0.0
	var clamped := clampi(pad_i, 0, int(PadLocation.MOBILE_HELIDECK))
	match clamped:
		1:
			_current_pad = PadLocation.DK1_PLATFORM
		2:
			_current_pad = PadLocation.OIL_RIG
		3:
			if _find_mobile_helideck_node(true) != null and not _query_mobile_helideck_pose(true).is_empty():
				_current_pad = PadLocation.MOBILE_HELIDECK
			else:
				_current_pad = PadLocation.TRUONG_SA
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
	_sync_compound_collider()
	if _rotor_blur_disc != null:
		_rotor_blur_disc.visible = false
	_hoist_copilot_hidden = false
	if _crew_mount != null and is_instance_valid(_crew_mount):
		_crew_mount.set_override_commander_on_slot("pilot_1", false)
		_crew_mount.set_slot_visibility_override("pilot_2", 0)
	action_buttons_changed.emit()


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
	elif pad == PadLocation.MOBILE_HELIDECK:
		var m_pos := _get_pad_pos(PadLocation.MOBILE_HELIDECK)
		_tour_center_xz = Vector2(m_pos.x, m_pos.z)
		_tour_rx = 240.0
		_tour_rz = 240.0
		_tour_alt = 52.0
		_tour_dir = 1.0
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
	_touch_alt_input = 0.0
	_vel = Vector3.ZERO
	_prev_vel = Vector3.ZERO
	_accel = Vector3.ZERO
	action_buttons_changed.emit()
	var msg := "EC-225 khởi động cánh quạt cất cánh bay vòng ngắm toàn cảnh Đảo Trường Sa Lớn!"
	if _current_pad == PadLocation.DK1_PLATFORM:
		msg = "EC-225 khởi động cánh quạt cất cánh bay vòng ngắm Nhà Giàn DK1/15!"
	elif _current_pad == PadLocation.OIL_RIG:
		msg = "EC-225 khởi động cánh quạt cất cánh bay vòng ngắm Giàn Khoan ĐẠI HÙNG-TS & FSO Trường Sa-01!"
	flight_announcement.emit(msg)


func start_pad_transfer(dest_pad: PadLocation) -> void:
	if _flight_mode == FlightMode.SAR_MISSION:
		return
	var from_airborne_manual := (_flight_mode == FlightMode.MANUAL_FLIGHT)
	if not from_airborne_manual and (_flight_mode != FlightMode.PARKED or dest_pad == _current_pad):
		return
	if dest_pad == PadLocation.MOBILE_HELIDECK and _query_mobile_helideck_pose(true).is_empty():
		flight_announcement.emit("Chưa phát hiện sân đáp di động CSB 8005 trên hải đồ!")
		return
	_manual_sar_hoist_lock = false
	_manual_auto_transit_sar = false
	_touch_alt_input = 0.0
	_waiting_helipad_takeoff = false
	_waiting_helipad_landing = false
	_atc_retry_t = 0.0
	_hold_announced = false
	var involves_rig := (_current_pad == PadLocation.OIL_RIG or dest_pad == PadLocation.OIL_RIG)
	_phase = FlightPhase.CRUISE_OR_TOUR if from_airborne_manual else FlightPhase.SPOOL_UP
	_phase_t = 0.0
	_hover_hold_t = 0.0
	_spool_eff_up_sec = _compute_effective_spool_up_sec(_rotor_rpm)
	_flight_elapsed = 0.0
	_flight_duration = OIL_RIG_LEG_DURATION_SEC if involves_rig else DK1_LEG_DURATION_SEC
	_flight_cruise_alt = OIL_RIG_CRUISE_ALTITUDE if involves_rig else DK1_CRUISE_ALTITUDE
	_flight_start_pos = global_position if from_airborne_manual else _get_pad_pos(_current_pad)
	_flight_dest_pos = _get_pad_pos(dest_pad)
	_flight_dest_pad = dest_pad
	_smooth_land_target = _flight_dest_pos
	_descent_start_pos = _flight_start_pos
	_in_descent_phase = false
	_leg_total_dist = maxf(Vector2(_flight_dest_pos.x - _flight_start_pos.x, _flight_dest_pos.z - _flight_start_pos.z).length(), 100.0)
	if not from_airborne_manual:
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
		PadLocation.MOBILE_HELIDECK:
			_flight_mode = FlightMode.FLY_TO_MOBILE_DECK
			flight_announcement.emit("EC-225 khởi động cất cánh bay ra hạ cánh trên %s!" % _mobile_deck_label)
		_:
			_flight_mode = FlightMode.FLY_TO_TRUONG_SA
			flight_announcement.emit("EC-225 bay về hạ cánh tại Sân đỗ H Đảo Trường Sa Lớn!")
	action_buttons_changed.emit()


func start_dk1_transfer() -> void:
	if _current_pad == PadLocation.DK1_PLATFORM and _flight_mode == FlightMode.PARKED:
		start_pad_transfer(PadLocation.TRUONG_SA)
	else:
		start_pad_transfer(PadLocation.DK1_PLATFORM)


func start_oil_rig_transfer() -> void:
	if _current_pad == PadLocation.OIL_RIG and _flight_mode == FlightMode.PARKED:
		start_pad_transfer(PadLocation.TRUONG_SA)
	else:
		start_pad_transfer(PadLocation.OIL_RIG)


func start_mobile_deck_transfer() -> bool:
	if _current_pad == PadLocation.MOBILE_HELIDECK and _flight_mode == FlightMode.PARKED:
		start_pad_transfer(PadLocation.TRUONG_SA)
		return true
	if _query_mobile_helideck_pose(true).is_empty():
		flight_announcement.emit("Chưa phát hiện sân đáp di động CSB 8005!")
		return false
	start_pad_transfer(PadLocation.MOBILE_HELIDECK)
	return true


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
	var was_sar_ai := (_flight_mode == FlightMode.SAR_MISSION)
	_release_helipad_clearance()
	_current_pad = _flight_dest_pad
	if _current_pad == PadLocation.MOBILE_HELIDECK:
		var mpose := _query_mobile_helideck_pose()
		if not mpose.is_empty():
			_flight_dest_pos = mpose["pos"] as Vector3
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
	_touch_alt_input = 0.0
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
	action_buttons_changed.emit()
	flight_completed.emit(pad_name)
	if was_sar_ai:
		_finish_ai_sar_landing()
	elif _manual_sar_victim_onboard and _current_pad == PadLocation.TRUONG_SA:
		_deliver_manual_sar_victim_if_onboard()
	elif holding_offset:
		flight_announcement.emit("EC-225 đang treo chờ VN-8618 nhường sàn đáp tại %s!" % pad_name)
	else:
		flight_announcement.emit("EC-225 đã hạ cánh êm ái tại %s!" % pad_name)


func _complete_flight_immediately() -> void:
	var was_sar_ai := (_flight_mode == FlightMode.SAR_MISSION)
	_release_helipad_clearance()
	_current_pad = _flight_dest_pad
	if _current_pad == PadLocation.MOBILE_HELIDECK:
		var mpose := _query_mobile_helideck_pose()
		if not mpose.is_empty():
			_flight_dest_pos = mpose["pos"] as Vector3
	var safe_pos := _resolve_vn8618_safe_pad_pos(_current_pad, _flight_dest_pos)
	var holding_offset := safe_pos.distance_squared_to(_flight_dest_pos) > 0.25
	global_position = safe_pos
	_prev_pos = safe_pos
	_smooth_land_target = safe_pos
	_descent_start_pos = safe_pos
	_in_descent_phase = false
	_flight_mode = FlightMode.PARKED
	_phase = FlightPhase.IDLE
	_touch_alt_input = 0.0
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
	action_buttons_changed.emit()
	flight_completed.emit(pad_name)
	if was_sar_ai:
		_finish_ai_sar_landing()
	elif _manual_sar_victim_onboard and _current_pad == PadLocation.TRUONG_SA:
		_deliver_manual_sar_victim_if_onboard()
	elif holding_offset:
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
		FlightMode.FLY_TO_MOBILE_DECK:
			return "Đang bay ra %s" % _mobile_deck_label
		FlightMode.FLY_TO_TRUONG_SA:
			return "Đang bay về Trường Sa"
		FlightMode.SAR_MISSION:
			if _phase == FlightPhase.SAR_HOISTING:
				return "SAR · Thả cáp cứu hộ nạn nhân"
			if _sar_returning:
				return "SAR · Đưa nạn nhân về Trường Sa"
			return "SAR · Bay khẩn ra hiện trường"
		FlightMode.MANUAL_FLIGHT:
			if _manual_sar_hoist_lock:
				return "Tự lái · Treo thả cáp SAR"
			if _manual_sar_victim_onboard:
				return "Tự lái · Đưa nạn nhân về Sân đỗ H"
			if _manual_auto_transit_sar:
				return "Đang tiến tới hiện trường SAR"
			return "Thủ trưởng tự lái [WASD / Space / C / L]"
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
	if _current_pad == PadLocation.MOBILE_HELIDECK:
		var mpose := _query_mobile_helideck_pose()
		if not mpose.is_empty():
			global_position = mpose["pos"] as Vector3
			_cur_yaw = float(mpose.get("yaw", _cur_yaw))
			_cur_pitch = 0.0
			_cur_roll = 0.0
			_cur_yaw_rate = 0.0
			_vel = Vector3.ZERO
			_prev_vel = Vector3.ZERO
			_accel = Vector3.ZERO
		else:
			_current_pad = PadLocation.TRUONG_SA
			global_position = PAD_TRUONG_SA
			action_buttons_changed.emit()
		var mob_target_rpm := IDLE_BOARDED_RPM if _player_controlling else 0.0
		var mob_down_dur := _spool_down_eff_sec if _player_controlling else SPOOL_DOWN_SEC
		_rotor_rpm = AviationKinematics.smooth_spool_rpm(_rotor_rpm, mob_target_rpm, 5.5, mob_down_dur if mob_target_rpm < _rotor_rpm else SPOOL_DOWN_SEC, dt)
		return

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
	if _current_pad == PadLocation.MOBILE_HELIDECK:
		var mpose := _query_mobile_helideck_pose()
		if not mpose.is_empty():
			_flight_start_pos = mpose["pos"] as Vector3
			_cur_yaw = float(mpose.get("yaw", _cur_yaw))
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
				var atc_purpose := "TAKEOFF_MEDEVAC_SAR" if (_flight_mode == FlightMode.SAR_MISSION or _manual_sar_active) else "TAKEOFF"
				if _request_helipad_clearance(atc_purpose):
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
	var deck_vel := Vector3.ZERO
	if _flight_dest_pad == PadLocation.MOBILE_HELIDECK:
		var mpose := _query_mobile_helideck_pose()
		if not mpose.is_empty():
			_flight_dest_pos = mpose["pos"] as Vector3
			deck_vel = _mobile_deck_last_vel
	var dest_safe := _resolve_vn8618_safe_pad_pos(_flight_dest_pad, _flight_dest_pos)
	if _flight_dest_pad == PadLocation.MOBILE_HELIDECK:
		_smooth_land_target = dest_safe
	else:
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
	var desired_vel := Vector3(dir_x * desired_hspd + deck_vel.x, desired_vy, dir_z * desired_hspd + deck_vel.z)

	var desired_yaw := _get_pad_parked_yaw(_flight_dest_pad)
	var pedal_only := true
	if hdist > 28.0:
		desired_yaw = atan2(-dir_x, -dir_z)
		pedal_only = false

	_step_velocity_and_attitude(desired_vel, 2.2, 2.0, 1.8, desired_yaw, cruise_spd_cap, pedal_only, dt)

	var rel_h_spd := Vector2(_vel.x - deck_vel.x, _vel.z - deck_vel.z).length()
	var dist_tol := 2.4 if _flight_dest_pad == PadLocation.MOBILE_HELIDECK else 1.8
	if hdist <= dist_tol and absf(global_position.y - hover_pt.y) <= 1.6 and rel_h_spd <= 2.2:
		_phase = FlightPhase.FINAL_DESCEND
		_phase_t = 0.0


func _tick_final_descend_phase(dt: float) -> void:
	_rotor_rpm = 1.0
	var deck_vel := Vector3.ZERO
	if _flight_dest_pad == PadLocation.MOBILE_HELIDECK:
		var mpose := _query_mobile_helideck_pose()
		if not mpose.is_empty():
			_flight_dest_pos = mpose["pos"] as Vector3
			deck_vel = _mobile_deck_last_vel
	var dest_safe := _resolve_vn8618_safe_pad_pos(_flight_dest_pad, _flight_dest_pos)
	if _flight_dest_pad == PadLocation.MOBILE_HELIDECK:
		_smooth_land_target = dest_safe
	else:
		_smooth_land_target = _smooth_land_target.move_toward(dest_safe, 5.5 * dt)
	var to_xz := Vector2(_smooth_land_target.x - global_position.x, _smooth_land_target.z - global_position.z)
	var hdist := to_xz.length()
	var h_agl := maxf(global_position.y - _smooth_land_target.y, 0.0)

	var sink := AviationKinematics.ground_effect_sink_rate(h_agl, 1.65, 0.90, 0.45)
	var desired_vy := -sink
	if global_position.y < _smooth_land_target.y - 0.05:
		desired_vy = clampf((_smooth_land_target.y - global_position.y) * 1.2, 0.2, 2.2)

	var center_spd := minf(hdist * 1.35, 4.5 if _flight_dest_pad == PadLocation.MOBILE_HELIDECK else 3.2)
	var des_hx := (to_xz.x / maxf(hdist, 0.001)) * center_spd if hdist > 0.02 else 0.0
	var des_hz := (to_xz.y / maxf(hdist, 0.001)) * center_spd if hdist > 0.02 else 0.0
	var desired_vel := Vector3(des_hx + deck_vel.x, desired_vy, des_hz + deck_vel.z)

	var land_yaw := _get_pad_parked_yaw(_flight_dest_pad)
	_step_velocity_and_attitude(desired_vel, 1.8, 1.8, 1.5, land_yaw, CRUISE_SPEED_MPS, true, dt)
	# Clamp against physical deck height (never snap-warp upward at 5.5 m/s if VN-8618 arrives mid-descent!)
	global_position.y = maxf(global_position.y, _flight_dest_pos.y)

	var tol_h := 0.95 if _flight_dest_pad == PadLocation.MOBILE_HELIDECK else 0.45
	if h_agl <= 0.10 and hdist <= tol_h:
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
			if _has_helipad_clearance and _helipad_clearance_purpose != "LANDING" and (global_position.y - PAD_TRUONG_SA.y) > HELIPAD_CLEAR_ALT_M:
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
			if _has_helipad_clearance and _helipad_clearance_purpose != "LANDING" and (global_position.y - PAD_TRUONG_SA.y) > HELIPAD_CLEAR_ALT_M:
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

	if _flight_dest_pad == PadLocation.MOBILE_HELIDECK:
		var mpose := _query_mobile_helideck_pose()
		if not mpose.is_empty():
			_flight_dest_pos = mpose["pos"] as Vector3
		else:
			_flight_dest_pad = PadLocation.TRUONG_SA
			_flight_dest_pos = PAD_TRUONG_SA
			_flight_mode = FlightMode.FLY_TO_TRUONG_SA
			action_buttons_changed.emit()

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
			if _has_helipad_clearance and _helipad_clearance_purpose != "LANDING" and (global_position.y - PAD_TRUONG_SA.y) > HELIPAD_CLEAR_ALT_M:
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
			if _has_helipad_clearance and _helipad_clearance_purpose != "LANDING" and (global_position.y - PAD_TRUONG_SA.y) > HELIPAD_CLEAR_ALT_M:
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
			if _flight_dest_pad == PadLocation.MOBILE_HELIDECK:
				_smooth_land_target = desired_land
			elif raw_hdist < 950.0:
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


# ==============================================================================
# MARITIME SAR AI API (Wave 2 MaritimeSarManager Contract)
# ==============================================================================
func is_busy_with_sar() -> bool:
	return _sar_active or _flight_mode == FlightMode.SAR_MISSION or (_sar_hoist_kit != null and _sar_hoist_kit.is_hoisting())


func dispatch_maritime_sar(
	target_xz: Vector2,
	victim_info: Dictionary,
	on_victim_attached: Callable = Callable()
) -> bool:
	if _player_controlling or is_busy_with_sar() or _flight_mode != FlightMode.PARKED:
		return false
	_sar_active = true
	_sar_returning = false
	_sar_hoist_started = false
	_sar_victim_secured = false
	_sar_hover_stable_t = 0.0
	_sar_target_xz = target_xz
	_sar_victim_info = victim_info.duplicate(true)
	_sar_on_victim_attached = on_victim_attached
	if _sar_victim_info.has("appearance_seed"):
		set_sar_victim_appearance_seed(int(_sar_victim_info.get("appearance_seed", 0)))

	_waiting_helipad_takeoff = false
	_waiting_helipad_landing = false
	_atc_retry_t = 0.0
	_hold_announced = false
	_flight_mode = FlightMode.SAR_MISSION
	_phase = FlightPhase.SPOOL_UP
	_touch_alt_input = 0.0
	_phase_t = 0.0
	_hover_hold_t = 0.0
	_spool_eff_up_sec = _compute_effective_spool_up_sec(_rotor_rpm)
	_flight_elapsed = 0.0
	_flight_start_pos = _get_pad_pos(_current_pad)
	_flight_dest_pad = PadLocation.TRUONG_SA
	_flight_dest_pos = PAD_TRUONG_SA
	_smooth_land_target = PAD_TRUONG_SA
	_flight_cruise_alt = SAR_CRUISE_ALT_M
	_vel = Vector3.ZERO
	_prev_vel = Vector3.ZERO
	_accel = Vector3.ZERO

	var dist_km := Vector2(target_xz.x - _flight_start_pos.x, target_xz.y - _flight_start_pos.z).length() * 0.001
	var detail := "EC-225 xuất kích SAR khẩn ra mục tiêu cách %.2f km!" % dist_km
	action_buttons_changed.emit()
	sar_mission_state_changed.emit("ec225", "spool_up", detail)
	flight_announcement.emit(detail)
	return true


func abort_maritime_sar() -> void:
	if not _sar_active and _flight_mode != FlightMode.SAR_MISSION:
		return
	if _sar_hoist_kit != null and is_instance_valid(_sar_hoist_kit):
		_sar_hoist_kit.cancel_hoist()
	_sar_on_victim_attached = Callable()
	_sar_victim_info.clear()
	_sar_active = false
	_sar_returning = false
	_sar_hoist_started = false
	_sar_victim_secured = false
	if _phase == FlightPhase.SPOOL_UP or _get_current_agl() <= 1.2:
		_release_helipad_clearance()
		_flight_mode = FlightMode.PARKED
		_phase = FlightPhase.IDLE
		_vel = Vector3.ZERO
		_accel = Vector3.ZERO
	else:
		_flight_mode = FlightMode.FLY_TO_TRUONG_SA
		_flight_dest_pad = PadLocation.TRUONG_SA
		_flight_dest_pos = PAD_TRUONG_SA
		_smooth_land_target = PAD_TRUONG_SA
		_flight_start_pos = global_position
		_leg_total_dist = maxf(Vector2(PAD_TRUONG_SA.x - global_position.x, PAD_TRUONG_SA.z - global_position.z).length(), 100.0)
		_phase = FlightPhase.CRUISE_OR_TOUR
		_phase_t = 0.0
	_touch_alt_input = 0.0
	action_buttons_changed.emit()
	sar_mission_state_changed.emit("ec225", "aborted", "EC-225 hủy nhiệm vụ SAR, quay về Sân đỗ H Trường Sa")


func get_sar_observer_camera_pose() -> Dictionary:
	var fwd := Vector3(-sin(_cur_yaw), 0.0, -cos(_cur_yaw))
	var right := Vector3(cos(_cur_yaw), 0.0, -sin(_cur_yaw))
	var wave_y := _sample_wave_height(global_position.x, global_position.z)
	if _sar_hoist_kit != null and is_instance_valid(_sar_hoist_kit) and _sar_hoist_kit.is_hoisting():
		var tip_w := _sar_hoist_kit.get_hoist_tip_world_pos()
		var basket_w := _sar_hoist_kit.get_basket_world_pos()
		var focus := tip_w.lerp(basket_w, 0.52)
		var cam_pos := focus + right * 13.5 + fwd * 9.5 + Vector3(0.0, 2.2, 0.0)
		cam_pos.y = maxf(cam_pos.y, wave_y + 2.8)
		var dir := (focus - cam_pos).normalized()
		if dir.length_squared() < 0.0001:
			dir = Vector3.FORWARD
		return {
			"pos": cam_pos,
			"look_at": focus,
			"fov": 58.0,
			"transform": Transform3D(Basis.looking_at(dir, Vector3.UP), cam_pos),
		}
	var chase_pos := global_position - fwd * 18.5 + right * 7.5 + Vector3(0.0, 5.6, 0.0)
	chase_pos.y = maxf(chase_pos.y, wave_y + 3.5)
	var look_pt := global_position + Vector3(0.0, 1.8, 0.0)
	var chase_dir := (look_pt - chase_pos).normalized()
	if chase_dir.length_squared() < 0.0001:
		chase_dir = Vector3.FORWARD
	return {
		"pos": chase_pos,
		"look_at": look_pt,
		"fov": 62.0,
		"transform": Transform3D(Basis.looking_at(chase_dir, Vector3.UP), chase_pos),
	}


func _compute_hoist_hover_world_pos(target_xz: Vector2, hover_yaw: float) -> Vector3:
	var wave_y := _sample_wave_height(target_xz.x, target_xz.y)
	# Offset hull so starboard winch tip (+1.95, 2.48, -0.35) sits directly over sea victim
	var right := Vector3(cos(hover_yaw), 0.0, -sin(hover_yaw))
	var fwd := Vector3(-sin(hover_yaw), 0.0, -cos(hover_yaw))
	var tip_ofs := right * SarHeliHoistKit.HOIST_TIP_LOCAL.x - fwd * SarHeliHoistKit.HOIST_TIP_LOCAL.z
	return Vector3(
		target_xz.x - tip_ofs.x,
		wave_y + SAR_HOVER_ALT_ABOVE_WAVE_M,
		target_xz.y - tip_ofs.z
	)


func _tick_sar_mission(dt: float) -> void:
	if not _waiting_helipad_takeoff and not _waiting_helipad_landing:
		_flight_elapsed += dt
	_phase_t += dt

	var into_wind_yaw := _get_into_wind_yaw()
	var hover_goal := _compute_hoist_hover_world_pos(_sar_target_xz, into_wind_yaw)

	match _phase:
		FlightPhase.SPOOL_UP:
			if _tick_spool_up_phase(dt):
				sar_mission_state_changed.emit("ec225", "takeoff", "EC-225 cất cánh khẩn cấp bay ra hiện trường SAR!")
		FlightPhase.HOVER_CHECK:
			var to_tgt := Vector2(hover_goal.x - global_position.x, hover_goal.z - global_position.z)
			var dep_yaw := atan2(-to_tgt.x, -to_tgt.y) if to_tgt.length_squared() > 4.0 else _cur_yaw
			_tick_hover_check_phase(dt, dep_yaw)
		FlightPhase.CLIMB_OUT:
			_rotor_rpm = 1.0
			if _has_helipad_clearance and _helipad_clearance_purpose != "LANDING" and (global_position.y - PAD_TRUONG_SA.y) > HELIPAD_CLEAR_ALT_M:
				_release_helipad_clearance()
			var dst_xz := Vector2(PAD_TRUONG_SA.x, PAD_TRUONG_SA.z) if _sar_returning else Vector2(hover_goal.x, hover_goal.z)
			var to_dst := dst_xz - Vector2(global_position.x, global_position.z)
			var hdist := to_dst.length()
			var dir := to_dst / maxf(hdist, 0.001)
			var des_hspd := AviationKinematics.approach_speed_profile(hdist, CRUISE_SPEED_MPS, APPROACH_DECEL_MPS2, 0.0)
			var lift_ramp := clampf(0.50 + Vector2(_vel.x, _vel.z).length() / 20.0, 0.50, 1.0)
			var des_vy := clampf((SAR_CRUISE_ALT_M - global_position.y) * 0.72, -1.5, 3.85 * lift_ramp)
			var tgt_yaw := atan2(-dir.x, -dir.y) if hdist > 8.0 else _cur_yaw
			_step_velocity_and_attitude(Vector3(dir.x * des_hspd, des_vy, dir.y * des_hspd), 2.4, 2.0, 1.8, tgt_yaw, CRUISE_SPEED_MPS, false, dt)
			if global_position.y >= SAR_CRUISE_ALT_M - 3.5 or hdist <= 420.0:
				_phase = FlightPhase.CRUISE_OR_TOUR
				_phase_t = 0.0
				if not _sar_returning:
					sar_mission_state_changed.emit("ec225", "outbound", "EC-225 đang bay hành trình ra hiện trường cứu hộ!")
		FlightPhase.CRUISE_OR_TOUR:
			_rotor_rpm = 1.0
			if _has_helipad_clearance and _helipad_clearance_purpose != "LANDING" and (global_position.y - PAD_TRUONG_SA.y) > HELIPAD_CLEAR_ALT_M:
				_release_helipad_clearance()
			if not _sar_returning:
				# Outbound leg to maritime SAR target -> smooth descent onto 16m hover above waves
				var to_h := Vector2(hover_goal.x - global_position.x, hover_goal.z - global_position.z)
				var hdist := to_h.length()
				var dir := to_h / maxf(hdist, 0.001)
				var des_hspd := AviationKinematics.approach_speed_profile(hdist, CRUISE_SPEED_MPS, APPROACH_DECEL_MPS2, 0.0)
				if hdist < 10.0:
					des_hspd = minf(des_hspd, hdist * 0.85)
				var glide_y := minf(hover_goal.y + hdist * APPROACH_GLIDE_TAN, SAR_CRUISE_ALT_M)
				var des_vy := clampf((glide_y - global_position.y) * 0.90, -3.2, 2.5)
				var tgt_yaw := into_wind_yaw if hdist < 32.0 else atan2(-dir.x, -dir.y)
				_step_velocity_and_attitude(Vector3(dir.x * des_hspd, des_vy, dir.y * des_hspd), 2.4, 2.0, 1.8, tgt_yaw, CRUISE_SPEED_MPS, hdist < 32.0, dt)
				var h_spd := Vector2(_vel.x, _vel.z).length()
				if hdist <= 12.0 and absf(global_position.y - hover_goal.y) <= 4.0 and h_spd <= 4.5:
					_phase = FlightPhase.SAR_HOISTING
					_phase_t = 0.0
					_sar_hover_stable_t = 0.0
					_sar_hoist_started = false
					sar_mission_state_changed.emit("ec225", "hoisting", "EC-225 bay treo ngược gió 16m trên sóng, mở cửa thả cáp tời cứu hộ!")
			else:
				# Return leg to PAD_TRUONG_SA with priority ATC landing clearance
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
				var to_pad := Vector2(PAD_TRUONG_SA.x - global_position.x, PAD_TRUONG_SA.z - global_position.z)
				var hdist := to_pad.length()
				var dir := to_pad / maxf(hdist, 0.001)
				var des_hspd := AviationKinematics.approach_speed_profile(hdist, CRUISE_SPEED_MPS, APPROACH_DECEL_MPS2, 0.0)
				var des_vy := clampf((SAR_CRUISE_ALT_M - global_position.y) * 0.85, -2.2, 3.2)
				var tgt_yaw := atan2(-dir.x, -dir.y) if hdist > 8.0 else _cur_yaw
				_step_velocity_and_attitude(Vector3(dir.x * des_hspd, des_vy, dir.y * des_hspd), 2.4, 2.0, 1.8, tgt_yaw, CRUISE_SPEED_MPS, false, dt)
				if hdist <= APPROACH_TRIGGER_DIST_M:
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
		FlightPhase.SAR_HOISTING:
			_rotor_rpm = 1.0
			_sar_hover_stable_t += dt
			var sway := Vector3(sin(_anim_t * 0.9) * 0.14, sin(_anim_t * 1.2) * 0.16, cos(_anim_t * 0.78) * 0.14)
			var diff := (hover_goal + sway) - global_position
			var h_diff := Vector2(diff.x, diff.z)
			var h_dist := h_diff.length()
			var h_spd := minf(h_dist * 1.25, 5.5)
			var des_vx := (h_diff.x / maxf(h_dist, 0.001)) * h_spd if h_dist > 0.03 else 0.0
			var des_vz := (h_diff.y / maxf(h_dist, 0.001)) * h_spd if h_dist > 0.03 else 0.0
			var des_vy := clampf(diff.y * 1.35, -2.0, 2.5)
			_step_velocity_and_attitude(Vector3(des_vx, des_vy, des_vz), 1.8, 1.8, 1.6, into_wind_yaw, 28.0, true, dt)
			if not _sar_hoist_started:
				var ready_to_hoist := (h_dist <= 3.5 and absf(diff.y) <= 2.2) or _sar_hover_stable_t >= 4.0
				if ready_to_hoist and _sar_hoist_kit != null and is_instance_valid(_sar_hoist_kit):
					_sar_hoist_started = true
					_sar_hoist_kit.start_hoist_sequence(
						_sar_target_xz,
						Callable(self, "_on_ai_sar_victim_attached"),
						Callable(self, "_on_ai_sar_hoist_complete")
					)
		FlightPhase.APPROACH_FLARE:
			_tick_approach_flare_phase(dt, CRUISE_SPEED_MPS)
		FlightPhase.FINAL_DESCEND:
			_tick_final_descend_phase(dt)


func _on_ai_sar_victim_attached() -> void:
	_sar_victim_secured = true
	if _sar_on_victim_attached.is_valid():
		_sar_on_victim_attached.call()
	sar_mission_state_changed.emit("ec225", "securing", "EC-225 đã gắn đai cứu hộ nạn nhân, đang thu cáp kéo lên khoang!")


func _on_ai_sar_hoist_complete() -> void:
	if _flight_mode != FlightMode.SAR_MISSION:
		return
	_sar_returning = true
	_flight_dest_pad = PadLocation.TRUONG_SA
	_flight_dest_pos = PAD_TRUONG_SA
	_smooth_land_target = PAD_TRUONG_SA
	_phase = FlightPhase.CLIMB_OUT
	_phase_t = 0.0
	var msg := "EC-225 đã kéo nạn nhân lên khoang an toàn, bay khẩn về Sân đỗ H Trường Sa!"
	sar_mission_state_changed.emit("ec225", "victim_onboard", msg)
	flight_announcement.emit(msg)


func _finish_ai_sar_landing() -> void:
	var had_victim := _sar_victim_secured
	var info := _sar_victim_info.duplicate(true)
	_sar_active = false
	_sar_returning = false
	_sar_hoist_started = false
	_sar_victim_secured = false
	_sar_victim_info.clear()
	_sar_on_victim_attached = Callable()
	if had_victim:
		sar_mission_state_changed.emit("ec225", "landed", "EC-225 đã đưa nạn nhân hạ cánh an toàn tại Sân đỗ H Trường Sa!")
		sar_victim_landed_at_airfield.emit("ec225", SAR_AMBULANCE_PICKUP_POS, info)
		flight_announcement.emit("EC-225 đã đưa nạn nhân về tới Sân đỗ H Trường Sa! Xe Cấp Cứu 115 đang ra đón.")


# ==============================================================================
# COMMANDER MANUAL FLIGHT & MANUAL SAR HOIST MODE
# ==============================================================================
func set_manual_sar_target(
	active: bool,
	target_xz: Vector2,
	victim_info: Dictionary = {},
	on_victim_attached: Callable = Callable(),
	on_victim_delivered: Callable = Callable()
) -> void:
	_manual_sar_active = active
	if not active:
		_manual_sar_hoist_lock = false
		_manual_sar_victim_onboard = false
		_manual_auto_transit_sar = false
		_manual_sar_victim_info.clear()
		_manual_sar_on_attached = Callable()
		_manual_sar_on_delivered = Callable()
		if _sar_hoist_kit != null and is_instance_valid(_sar_hoist_kit) and _sar_hoist_kit.is_hoisting() and _flight_mode != FlightMode.SAR_MISSION:
			_sar_hoist_kit.cancel_hoist()
		action_buttons_changed.emit()
		return
	_manual_sar_target_xz = target_xz
	_manual_sar_victim_info = victim_info.duplicate(true)
	if _manual_sar_victim_info.has("appearance_seed"):
		set_sar_victim_appearance_seed(int(_manual_sar_victim_info.get("appearance_seed", 0)))
	_manual_sar_on_attached = on_victim_attached
	_manual_sar_on_delivered = on_victim_delivered
	_manual_sar_victim_onboard = false
	_manual_sar_hoist_lock = false
	action_buttons_changed.emit()
	if _player_controlling:
		var dist_km := Vector2(target_xz.x - global_position.x, target_xz.y - global_position.z).length() * 0.001
		flight_announcement.emit("Mục tiêu cứu hộ SAR cách %.2f km! Bay tới treo 10-28m (< 25 km/h) rồi bấm [H] HẠ CÁP CỨU HỘ." % dist_km)


func can_trigger_manual_sar_hoist() -> bool:
	if not _player_controlling or not _manual_sar_active or _manual_sar_victim_onboard or _manual_sar_hoist_lock:
		return false
	if _sar_hoist_kit == null or not is_instance_valid(_sar_hoist_kit) or _sar_hoist_kit.is_hoisting():
		return false
	var hdist := Vector2(global_position.x - _manual_sar_target_xz.x, global_position.z - _manual_sar_target_xz.y).length()
	if hdist > MANUAL_SAR_MAX_DIST_M:
		return false
	var wave_y := _sample_wave_height(_manual_sar_target_xz.x, _manual_sar_target_xz.y)
	var alt_wave := global_position.y - wave_y
	if alt_wave < MANUAL_SAR_MIN_ALT_M or alt_wave > MANUAL_SAR_MAX_ALT_M:
		return false
	if get_airspeed_kmh() >= MANUAL_SAR_MAX_SPEED_KMH:
		return false
	return true


func trigger_manual_sar_hoist() -> bool:
	if not _player_controlling or not _manual_sar_active:
		return false
	if _manual_sar_hoist_lock or (_sar_hoist_kit != null and _sar_hoist_kit.is_hoisting()):
		return false
	if not can_trigger_manual_sar_hoist():
		var hdist := Vector2(global_position.x - _manual_sar_target_xz.x, global_position.z - _manual_sar_target_xz.y).length()
		var wave_y := _sample_wave_height(_manual_sar_target_xz.x, _manual_sar_target_xz.y)
		var alt_wave := global_position.y - wave_y
		flight_announcement.emit(
			"Chưa đủ điều kiện hạ cáp SAR! Cần cách <= 38m (hiện %.0fm), cao 10-28m (hiện %.1fm), tốc độ < 25 km/h (hiện %.0f km/h)." % [
				hdist, alt_wave, get_airspeed_kmh()
			]
		)
		return false

	_manual_sar_hoist_lock = true
	_manual_auto_transit_sar = false
	_touch_alt_input = 0.0
	_flight_mode = FlightMode.MANUAL_FLIGHT
	_phase = FlightPhase.SAR_HOISTING
	_rotor_rpm = 1.0
	_sar_hoist_kit.start_hoist_sequence(
		_manual_sar_target_xz,
		Callable(self, "_on_manual_sar_victim_attached"),
		Callable(self, "_on_manual_sar_hoist_complete")
	)
	action_buttons_changed.emit()
	flight_announcement.emit("Bật khóa treo tự động (Auto-Hover Lock)! Đang mở cửa mạn phải thả nhân viên cứu hộ & giỏ tời xuống sóng...")
	sar_mission_state_changed.emit("ec225", "hoisting", "Thủ trưởng kích hoạt Auto-Hover Lock, thả cáp tời cứu hộ SAR!")
	return true


func _on_manual_sar_victim_attached() -> void:
	if _manual_sar_on_attached.is_valid():
		_manual_sar_on_attached.call()
	flight_announcement.emit("Nhân viên cứu hộ đã gắn đai cho nạn nhân, đang thu cáp kéo lên khoang EC-225!")
	sar_mission_state_changed.emit("ec225", "securing", "Đã gắn đai nạn nhân tại hiện trường SAR (Thủ trưởng lái)")


func _on_manual_sar_hoist_complete() -> void:
	_manual_sar_hoist_lock = false
	_manual_sar_victim_onboard = true
	_phase = FlightPhase.CRUISE_OR_TOUR
	action_buttons_changed.emit()
	flight_announcement.emit("Đã kéo nạn nhân lên khoang an toàn! Thủ trưởng hãy bay về hạ cánh tại Sân đỗ H Trường Sa để bàn giao Xe Cấp Cứu 115.")
	sar_mission_state_changed.emit("ec225", "victim_onboard", "Nạn nhân đã lên khoang EC-225, bay về Sân đỗ H Trường Sa")


func _deliver_manual_sar_victim_if_onboard() -> void:
	if not _manual_sar_victim_onboard or _current_pad != PadLocation.TRUONG_SA:
		return
	_manual_sar_victim_onboard = false
	_manual_sar_active = false
	var info := _manual_sar_victim_info.duplicate(true)
	var deliv_cb := _manual_sar_on_delivered
	_manual_sar_victim_info.clear()
	_manual_sar_on_attached = Callable()
	_manual_sar_on_delivered = Callable()
	action_buttons_changed.emit()
	if deliv_cb.is_valid():
		deliv_cb.call()
	sar_victim_landed_at_airfield.emit("ec225", SAR_AMBULANCE_PICKUP_POS, info)
	sar_mission_state_changed.emit("ec225", "landed", "Thủ trưởng đã đưa nạn nhân hạ cánh an toàn tại Sân đỗ H Trường Sa!")
	flight_announcement.emit("Đã hạ cánh bàn giao nạn nhân tại Sân đỗ H Trường Sa! Xe Cấp Cứu 115 đang ra tiếp nhận.")


func start_manual_flight() -> void:
	if _flight_mode == FlightMode.SAR_MISSION or not _player_controlling:
		return
	_release_helipad_clearance()
	_manual_sar_hoist_lock = false
	_manual_auto_transit_sar = false
	_touch_alt_input = 0.0
	_flight_mode = FlightMode.MANUAL_FLIGHT
	_phase = FlightPhase.CRUISE_OR_TOUR
	_rotor_rpm = maxf(_rotor_rpm, 0.85)
	if _get_current_agl() < 2.5:
		_vel.y = 2.6
	action_buttons_changed.emit()
	flight_announcement.emit("Chế độ Thủ trưởng tự lái EC-225: [W/S] Bay, [A/D] Rẽ, [Space/Shift/C] Lên/Xuống, [L] Hạ cánh sân gần nhất, [H] Hạ cáp SAR.")


func start_manual_sar_approach() -> void:
	if not _player_controlling or not _manual_sar_active or _manual_sar_victim_onboard:
		return
	if _flight_mode == FlightMode.SAR_MISSION:
		return
	_release_helipad_clearance()
	_manual_sar_hoist_lock = false
	_manual_auto_transit_sar = true
	_touch_alt_input = 0.0
	_flight_mode = FlightMode.MANUAL_FLIGHT
	_phase = FlightPhase.CRUISE_OR_TOUR
	_rotor_rpm = maxf(_rotor_rpm, 0.88)
	action_buttons_changed.emit()
	flight_announcement.emit("EC-225 đang tiến tới khu vực SAR, sẽ tự giảm tốc bay treo để Thủ trưởng bấm [H] HẠ CÁP CỨU HỘ!")


func _engage_auto_land_assist(pad: PadLocation, pad_pos: Vector3) -> void:
	_manual_sar_hoist_lock = false
	_manual_auto_transit_sar = false
	_touch_alt_input = 0.0
	_waiting_helipad_takeoff = false
	_waiting_helipad_landing = false
	_atc_retry_t = 0.0
	_hold_announced = false
	if pad == PadLocation.TRUONG_SA and not _has_helipad_clearance:
		_request_helipad_clearance("LANDING")
	_flight_dest_pad = pad
	_flight_dest_pos = pad_pos
	_smooth_land_target = pad_pos
	_flight_start_pos = global_position
	_descent_start_pos = global_position
	_in_descent_phase = true
	_flight_elapsed = 0.0
	_flight_duration = 12.0
	_phase = FlightPhase.FINAL_DESCEND
	_phase_t = 0.0
	match pad:
		PadLocation.DK1_PLATFORM:
			_flight_mode = FlightMode.FLY_TO_DK1
		PadLocation.OIL_RIG:
			_flight_mode = FlightMode.FLY_TO_OIL_RIG
		PadLocation.MOBILE_HELIDECK:
			_flight_mode = FlightMode.FLY_TO_MOBILE_DECK
		_:
			_flight_mode = FlightMode.FLY_TO_TRUONG_SA
	action_buttons_changed.emit()
	flight_announcement.emit("Hỗ trợ hạ cánh tự động: EC-225 đang đáp êm xuống %s!" % _get_pad_display_name(pad))


func _initiate_nearest_pad_landing() -> void:
	if _manual_sar_hoist_lock or (_sar_hoist_kit != null and _sar_hoist_kit.is_hoisting()):
		flight_announcement.emit("Đang thả cáp cứu hộ SAR, chưa thể hạ cánh!")
		return
	var target_pad := PadLocation.TRUONG_SA if _manual_sar_victim_onboard else _find_nearest_pad_location()
	var target_pos := _get_pad_pos(target_pad)
	var hdist := Vector2(global_position.x - target_pos.x, global_position.z - target_pos.z).length()
	var pad_agl := global_position.y - target_pos.y
	if hdist <= 18.0 and pad_agl >= -0.25 and pad_agl < 8.0:
		_engage_auto_land_assist(target_pad, target_pos)
		return
	start_pad_transfer(target_pad)


func _tick_manual_flight(dt: float) -> void:
	_rotor_rpm = AviationKinematics.smooth_spool_rpm(_rotor_rpm, 1.0, 2.2, SPOOL_DOWN_SEC, dt)

	# 1. Auto-Hover Lock while running manual SAR hoist sequence (360-deg camera stays free!)
	if _manual_sar_hoist_lock:
		var into_wind_yaw := _get_into_wind_yaw()
		var hover_goal := _compute_hoist_hover_world_pos(_manual_sar_target_xz, into_wind_yaw)
		var sway := Vector3(sin(_anim_t * 0.9) * 0.10, sin(_anim_t * 1.15) * 0.12, cos(_anim_t * 0.8) * 0.10)
		var diff := (hover_goal + sway) - global_position
		var h_diff := Vector2(diff.x, diff.z)
		var h_dist := h_diff.length()
		var h_spd := minf(h_dist * 1.35, 6.0)
		var des_vx := (h_diff.x / maxf(h_dist, 0.001)) * h_spd if h_dist > 0.03 else 0.0
		var des_vz := (h_diff.y / maxf(h_dist, 0.001)) * h_spd if h_dist > 0.03 else 0.0
		var des_vy := clampf(diff.y * 1.45, -2.0, 2.6)
		_step_velocity_and_attitude(Vector3(des_vx, des_vy, des_vz), 2.2, 2.2, 1.8, into_wind_yaw, 28.0, true, dt)
		return

	# Read player manual inputs (cancels _manual_auto_transit_sar immediately if Commander takes stick)
	var fwd_in := 0.0
	var yaw_in := 0.0
	var vert_in := 0.0
	if _player_controlling and not GameState.is_gameplay_input_blocked():
		fwd_in = float(Input.is_key_pressed(KEY_W) or Input.is_key_pressed(KEY_UP)) - float(Input.is_key_pressed(KEY_S) or Input.is_key_pressed(KEY_DOWN))
		yaw_in = float(Input.is_key_pressed(KEY_A) or Input.is_key_pressed(KEY_LEFT)) - float(Input.is_key_pressed(KEY_D) or Input.is_key_pressed(KEY_RIGHT))
		vert_in = float(Input.is_key_pressed(KEY_SPACE) or Input.is_key_pressed(KEY_PAGEUP)) - float(Input.is_key_pressed(KEY_SHIFT) or Input.is_key_pressed(KEY_C) or Input.is_key_pressed(KEY_CTRL) or Input.is_key_pressed(KEY_PAGEDOWN))
		if absf(_touch_alt_input) > 0.05:
			vert_in = clampf(vert_in + _touch_alt_input, -1.0, 1.0)
		if absf(_touch_move_vec.y) > 0.08:
			fwd_in = clampf(fwd_in - _touch_move_vec.y, -1.0, 1.0)
		if absf(_touch_move_vec.x) > 0.08:
			yaw_in = clampf(yaw_in - _touch_move_vec.x, -1.0, 1.0)
	if absf(fwd_in) > 0.05 or absf(yaw_in) > 0.05 or absf(vert_in) > 0.05:
		_manual_auto_transit_sar = false

	# 2. Optional guided transit to manual SAR hover zone (great for iOS touch & quick positioning)
	if _manual_auto_transit_sar and _manual_sar_active and not _manual_sar_victim_onboard:
		var into_wind_yaw := _get_into_wind_yaw()
		var hover_goal := _compute_hoist_hover_world_pos(_manual_sar_target_xz, into_wind_yaw)
		var to_h := Vector2(hover_goal.x - global_position.x, hover_goal.z - global_position.z)
		var hdist := to_h.length()
		var dir := to_h / maxf(hdist, 0.001)
		var des_hspd := AviationKinematics.approach_speed_profile(hdist, CRUISE_SPEED_MPS, APPROACH_DECEL_MPS2, 0.0)
		if hdist < 10.0:
			des_hspd = minf(des_hspd, hdist * 0.75)
		var cruise_y := minf(hover_goal.y + hdist * APPROACH_GLIDE_TAN, SAR_CRUISE_ALT_M)
		var des_vy := clampf((cruise_y - global_position.y) * 0.90, -3.2, 3.4)
		var tgt_yaw := into_wind_yaw if hdist < 30.0 else atan2(-dir.x, -dir.y)
		_step_velocity_and_attitude(Vector3(dir.x * des_hspd, des_vy, dir.y * des_hspd), 2.6, 2.2, 2.0, tgt_yaw, CRUISE_SPEED_MPS, hdist < 30.0, dt)
		if hdist <= 8.0 and absf(global_position.y - hover_goal.y) <= 2.5 and get_airspeed_kmh() < 16.0:
			_manual_auto_transit_sar = false
			flight_announcement.emit("Đã vào vị trí treo cứu hộ trên sóng! Bấm [H] HẠ CÁP CỨU HỘ để thả nhân viên cứu hộ.")
		return

	# 3. Direct Commander manual flight stick
	var desired_yaw := wrapf(_cur_yaw + yaw_in * 0.95 * dt, -PI, PI)
	var fwd_v := Vector3(-sin(desired_yaw), 0.0, -cos(desired_yaw))
	var spd_cmd := fwd_in * MANUAL_MAX_FWD_MPS if fwd_in >= 0.0 else fwd_in * MANUAL_MAX_REV_MPS
	var desired_vel := Vector3(fwd_v.x * spd_cmd, vert_in * MANUAL_MAX_VERT_MPS, fwd_v.z * spd_cmd)
	_step_velocity_and_attitude(desired_vel, 3.6, 3.2, 2.6, desired_yaw, MANUAL_MAX_FWD_MPS, absf(spd_cmd) < 8.0, dt)

	# Keep above minimum floor (waves / terrain / pads) and check smooth Auto-Land Assist on any valid pad (incl. CSB 8005!)
	var nearest_pad := _find_nearest_pad_location()
	var pad_pos := _get_pad_pos(nearest_pad)
	var pad_vel := Vector3.ZERO
	if nearest_pad == PadLocation.MOBILE_HELIDECK:
		var mpose := _query_mobile_helideck_pose()
		if not mpose.is_empty():
			pad_pos = mpose["pos"] as Vector3
			pad_vel = _mobile_deck_last_vel
	var pad_hdist := Vector2(global_position.x - pad_pos.x, global_position.z - pad_pos.z).length()
	if pad_hdist <= 18.0:
		if global_position.y <= pad_pos.y + 0.15:
			global_position.y = pad_pos.y
			if _vel.y < 0.0:
				_vel.y = 0.0
		var pad_agl := global_position.y - pad_pos.y
		var rel_h_kmh := Vector2(_vel.x - pad_vel.x, _vel.z - pad_vel.z).length() * GameState.MPS_TO_KMH
		if vert_in < -0.1 and pad_agl >= -0.25 and pad_agl < 8.0 and rel_h_kmh < 12.0:
			if pad_agl <= 0.95 and pad_hdist <= 4.0:
				_flight_dest_pad = nearest_pad
				_flight_dest_pos = pad_pos
				_complete_flight_smooth()
			else:
				_engage_auto_land_assist(nearest_pad, pad_pos)
			return
		elif pad_agl <= 0.95 and vert_in < -0.1 and Vector2(_vel.x - pad_vel.x, _vel.z - pad_vel.z).length() < 6.5:
			_flight_dest_pad = nearest_pad
			_flight_dest_pos = pad_pos
			_complete_flight_smooth()
			return
	else:
		var floor_y := _sample_wave_height(global_position.x, global_position.z) + 3.2
		if _ocean_physics != null and is_instance_valid(_ocean_physics) and _ocean_physics.has_method("get_normalized_island_t"):
			if float(_ocean_physics.call("get_normalized_island_t", global_position.x, global_position.z)) < 1.02:
				floor_y = maxf(floor_y, float(_ocean_physics.call("sample_truong_sa_terrain_y", global_position.x, global_position.z)) + 1.2)
		if global_position.y < floor_y:
			global_position.y = floor_y
			if _vel.y < 0.0:
				_vel.y = 0.0
	global_position.y = minf(global_position.y, 260.0)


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

	if _sar_hoist_kit != null and is_instance_valid(_sar_hoist_kit):
		_sar_hoist_kit.set_rotor_rpm(_rotor_rpm)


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
	# Gentle scenic auto-follow behind tail after 2.0s idle while flying (paused during SAR hoist so Commander can orbit freely!)
	var hoisting_now := _manual_sar_hoist_lock or (_sar_hoist_kit != null and _sar_hoist_kit.is_hoisting())
	if not _is_cabin_cam and not is_user_looking and not hoisting_now and _cam_idle_timer > 2.0 and absf(_cur_speed_mps) > 0.4:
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

	# V11.0.0 Jolt 60Hz compound AnimatableBody3D collider tightly hugging EC-225 fuselage, tail boom, fins & float sponsons
	var collider_boxes: Array[Dictionary] = [
		{"pos": Vector3(0.0, 1.25, -5.15), "size": Vector3(2.15, 2.35, 3.10)}, # Nose & cockpit
		{"pos": Vector3(0.0, 1.90, -0.45), "size": Vector3(2.50, 2.70, 6.80)}, # Main cabin
		{"pos": Vector3(0.0, 2.18,  5.95), "size": Vector3(0.90, 1.10, 6.40)}, # Tail boom
		{"pos": Vector3(0.0, 3.15,  8.75), "size": Vector3(0.85, 2.70, 2.35)}, # Vertical tail fin
		{"pos": Vector3(0.0, 2.32,  8.28), "size": Vector3(3.65, 0.72, 1.10)}, # Horizontal stabilizer
		{"pos": Vector3(0.0, 0.70, -0.28), "size": Vector3(3.90, 1.36, 2.85)}, # Sponsons, landing gear & float pods
	]
	_hull_collider_data = AircraftColliderUtils.build_compound_body(_hull_root, "EC225CompoundCollider", collider_boxes)

	var built: Dictionary = EC225ModelBuilder.spawn_ec225(_hull_root, "sar_island")
	_main_rotor = built.get("main_rotor") as Node3D
	_tail_rotor = built.get("tail_rotor") as Node3D

	# V11.0.0 Maritime SAR Hoist Kit (permanent SAR boom, floats, sliding door, wind-coupled cable & rotor downwash)
	_sar_hoist_kit = SarHeliHoistKit.new()
	_sar_hoist_kit.name = "EC225SarHoistKit"
	_hull_root.add_child(_sar_hoist_kit)
	_sar_hoist_kit.setup("sar_island", true)
	if _living_ai != null and is_instance_valid(_living_ai) and _sar_hoist_kit.has_method("bind_living_ai"):
		_sar_hoist_kit.call("bind_living_ai", _living_ai, "pil_ec225_2")

	_setup_crew_mount()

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


func _setup_crew_mount() -> void:
	if _hull_root == null or not is_instance_valid(_hull_root):
		return
	var slot_ids: PackedStringArray = PackedStringArray(["pilot_1", "pilot_2"])
	var pilot_ids: PackedStringArray = PackedStringArray(["pil_ec225_1", "pil_ec225_2"])
	var slot_defs: Array[Dictionary] = []
	for si in range(EC225ModelBuilder.COCKPIT_SEAT_SLOTS.size()):
		var sd: Dictionary = EC225ModelBuilder.COCKPIT_SEAT_SLOTS[si].duplicate()
		if si < slot_ids.size():
			sd["slot_id"] = slot_ids[si]
		sd["npc_id"] = pilot_ids[si] if si < pilot_ids.size() else ""
		sd["pose"] = "sit_pilot_stick"
		sd["helmet"] = "heli_helmet"
		sd["force_visible"] = false
		slot_defs.append(sd)
	_crew_mount = VehicleCrewVisualMount.new()
	_crew_mount.name = "EC225_CrewMount"
	add_child(_crew_mount)
	_crew_mount.setup_slots(_hull_root, slot_defs)
	if _living_ai != null and is_instance_valid(_living_ai):
		_crew_mount.bind_living_ai(_living_ai)
	if _player_controlling:
		_crew_mount.set_override_commander_on_slot("pilot_1", true)
