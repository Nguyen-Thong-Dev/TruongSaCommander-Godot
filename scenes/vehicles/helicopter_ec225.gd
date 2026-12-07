extends Node3D
class_name HelicopterEC225

## Rideable EC-225 Super Puma Naval Helicopter parked on Helipad H (128.0, 2.66, -266.0).
## Implements Shared Vehicle Contract (group "interactable_vehicles", radius 10.0) with 3-pad
## passenger-commander flight modes:
## - "heli_tour_island": 45-second 360-degree scenic orbit over Truong Sa Lon / DK1/15 / Oil Rig DAI HUNG-TS
## - "heli_fly_dk1": Ocean flight to/from Nha Gian DK1/15 (1555, 17.5, 1315)
## - "heli_fly_oil_rig": Ocean flight to/from Oil Rig DAI HUNG-TS (220, 24.50, 2600) (48s at 78m)
## - "skip_flight": Safely completes current flight leg immediately onto destination helipad
## - "cam": Toggles scenic exterior orbit camera <-> cockpit/cabin panoramic camera (right-half touch look)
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

const PAD_TRUONG_SA := Vector3(128.0, 2.66, -266.0)
const PAD_DK1 := Vector3(1555.0, 17.5, 1315.0)
const PAD_OIL_RIG := Vector3(220.0, 24.50, 2600.0)
const OIL_RIG_POS := Vector3(220.0, 0.0, 2620.0)
const DISEMBARK_TRUONG_SA := Vector3(122.0, 2.74, -260.5)
const DISEMBARK_DK1 := Vector3(1561.0, 17.58, 1320.5)
const DISEMBARK_OIL_RIG := Vector3(226.5, 24.58, 2606.0)

const INTERACT_RADIUS: float = 10.0
const TOUR_DURATION_SEC: float = 45.0
const TOUR_ALTITUDE: float = 55.0
const DK1_LEG_DURATION_SEC: float = 42.0
const DK1_CRUISE_ALTITUDE: float = 70.0
const OIL_RIG_LEG_DURATION_SEC: float = 48.0
const OIL_RIG_CRUISE_ALTITUDE: float = 76.0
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
var _flight_elapsed: float = 0.0
var _flight_duration: float = 0.0
var _flight_start_pos: Vector3 = PAD_TRUONG_SA
var _flight_dest_pos: Vector3 = PAD_TRUONG_SA
var _flight_dest_pad: PadLocation = PadLocation.TRUONG_SA
var _flight_cruise_alt: float = DK1_CRUISE_ALTITUDE
var _smooth_land_target: Vector3 = PAD_TRUONG_SA
var _descent_start_pos: Vector3 = PAD_TRUONG_SA
var _in_descent_phase: bool = false

var _cur_yaw: float = -PI * 0.25  # Parked facing NW toward island skyline
var _cur_pitch: float = 0.0
var _cur_roll: float = 0.0
var _rotor_rpm: float = 0.08
var _cur_speed_mps: float = 0.0
var _prev_pos: Vector3 = PAD_TRUONG_SA
var _anim_t: float = 0.0

## Camera orbit & cabin pan state (driven by screen touch look drag)
var _game_state: Node = null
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
	_build_helicopter_visuals()
	_setup_cameras()
	_apply_pose()


func _exit_tree() -> void:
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
	_anim_t += dt

	match _flight_mode:
		FlightMode.PARKED:
			_tick_parked(dt)
		FlightMode.TOUR_ISLAND:
			_tick_tour_island(dt)
		FlightMode.FLY_TO_DK1, FlightMode.FLY_TO_TRUONG_SA, FlightMode.FLY_TO_OIL_RIG:
			_tick_pad_transfer(dt)

	if dt > 0.0001:
		var step_vel := (global_position - _prev_pos) / dt
		_cur_speed_mps = lerpf(_cur_speed_mps, step_vel.length(), clampf(dt * 6.0, 0.0, 1.0))
	_prev_pos = global_position

	_apply_pose()
	_update_rotors_and_lights(dt)
	_update_cameras(dt)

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


func get_hud_telemetry() -> String:
	var kts := int(round(_cur_speed_mps * 1.94384))
	var alt_m := int(round(maxf(global_position.y - 2.66, 0.0)))
	match _flight_mode:
		FlightMode.PARKED:
			return "EC-225 · %s · %d kt · %dm" % [_get_pad_display_name(_current_pad), kts, alt_m]
		FlightMode.TOUR_ISLAND:
			var rem := int(ceil(maxf(_flight_duration - _flight_elapsed, 0.0)))
			var tour_lbl := "Giàn Đại Hùng" if _current_pad == PadLocation.OIL_RIG else ("DK1/15" if _current_pad == PadLocation.DK1_PLATFORM else "đảo")
			return "EC-225 · Bay ngắm %s (%ds) · %d kt · %dm" % [tour_lbl, rem, kts, alt_m]
		FlightMode.FLY_TO_DK1:
			var dist_km := global_position.distance_to(PAD_DK1) / 1000.0
			return "EC-225 · Bay Nhà Giàn DK1 (%.1fkm) · %d kt · %dm" % [dist_km, kts, alt_m]
		FlightMode.FLY_TO_OIL_RIG:
			var dist_km := global_position.distance_to(PAD_OIL_RIG) / 1000.0
			return "EC-225 · Bay Giàn Đại Hùng (%.1fkm) · %d kt · %dm" % [dist_km, kts, alt_m]
		FlightMode.FLY_TO_TRUONG_SA:
			var dist_km := global_position.distance_to(PAD_TRUONG_SA) / 1000.0
			return "EC-225 · Bay về Trường Sa (%.1fkm) · %d kt · %dm" % [dist_km, kts, alt_m]
	return "EC-225 · %d kt · %dm" % [kts, alt_m]


func get_action_buttons() -> Array[Dictionary]:
	var tour_label := "Bay ngắm Giàn (45s)" if _current_pad == PadLocation.OIL_RIG else ("Bay ngắm DK1 (45s)" if _current_pad == PadLocation.DK1_PLATFORM else "Bay ngắm đảo (45s)")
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
	_flight_elapsed = 0.0
	_flight_duration = 0.0
	_flight_start_pos = target_pos
	_flight_dest_pos = target_pos
	_flight_dest_pad = _current_pad
	_smooth_land_target = target_pos
	_descent_start_pos = target_pos
	_in_descent_phase = false
	_flight_cruise_alt = OIL_RIG_CRUISE_ALTITUDE if _current_pad == PadLocation.OIL_RIG else DK1_CRUISE_ALTITUDE
	_cur_speed_mps = 0.0
	_cur_pitch = 0.0
	_cur_roll = 0.0
	_cur_yaw = _get_pad_parked_yaw(_current_pad)
	_rotor_rpm = 0.42 if _player_controlling else 0.08
	global_position = target_pos
	_prev_pos = target_pos
	_apply_pose()
	if _rotor_blur_disc != null:
		_rotor_blur_disc.visible = false


func start_island_tour() -> void:
	if _flight_mode != FlightMode.PARKED:
		return
	_flight_mode = FlightMode.TOUR_ISLAND
	_flight_elapsed = 0.0
	_flight_duration = TOUR_DURATION_SEC
	_flight_start_pos = _get_pad_pos(_current_pad)
	_flight_dest_pos = _flight_start_pos
	_flight_dest_pad = _current_pad
	_smooth_land_target = _flight_dest_pos
	_descent_start_pos = _flight_start_pos
	_in_descent_phase = false
	var msg := "EC-225 cất cánh bay vòng ngắm toàn cảnh Đảo Trường Sa Lớn (45s)!"
	if _current_pad == PadLocation.DK1_PLATFORM:
		msg = "EC-225 cất cánh bay vòng ngắm Nhà Giàn DK1/15 (45s)!"
	elif _current_pad == PadLocation.OIL_RIG:
		msg = "EC-225 cất cánh bay vòng ngắm Giàn Khoan ĐẠI HÙNG-TS & FSO Trường Sa-01 (45s)!"
	flight_announcement.emit(msg)


func start_pad_transfer(dest_pad: PadLocation) -> void:
	if _flight_mode != FlightMode.PARKED or dest_pad == _current_pad:
		return
	var involves_rig := (_current_pad == PadLocation.OIL_RIG or dest_pad == PadLocation.OIL_RIG)
	_flight_elapsed = 0.0
	_flight_duration = OIL_RIG_LEG_DURATION_SEC if involves_rig else DK1_LEG_DURATION_SEC
	_flight_cruise_alt = OIL_RIG_CRUISE_ALTITUDE if involves_rig else DK1_CRUISE_ALTITUDE
	_flight_start_pos = _get_pad_pos(_current_pad)
	_flight_dest_pos = _get_pad_pos(dest_pad)
	_flight_dest_pad = dest_pad
	_smooth_land_target = _flight_dest_pos
	_descent_start_pos = _flight_start_pos
	_in_descent_phase = false
	match dest_pad:
		PadLocation.DK1_PLATFORM:
			_flight_mode = FlightMode.FLY_TO_DK1
			flight_announcement.emit("EC-225 cất cánh bay ra Nhà Giàn DK1/15 ngoài khơi!")
		PadLocation.OIL_RIG:
			_flight_mode = FlightMode.FLY_TO_OIL_RIG
			flight_announcement.emit("EC-225 cất cánh bay ra Giàn Khoan ĐẠI HÙNG-TS ngoài khơi (48s)!")
		_:
			_flight_mode = FlightMode.FLY_TO_TRUONG_SA
			flight_announcement.emit("EC-225 cất cánh rời %s bay về Đảo Trường Sa Lớn!" % _get_pad_display_name(_current_pad))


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


func _complete_flight_immediately() -> void:
	_current_pad = _flight_dest_pad
	var safe_pos := _resolve_vn8618_safe_pad_pos(_current_pad, _flight_dest_pos)
	var holding_offset := safe_pos.distance_squared_to(_flight_dest_pos) > 0.25
	global_position = safe_pos
	_prev_pos = safe_pos
	_smooth_land_target = safe_pos
	_descent_start_pos = safe_pos
	_in_descent_phase = false
	_flight_mode = FlightMode.PARKED
	_flight_elapsed = 0.0
	_cur_pitch = 0.0
	_cur_roll = 0.0
	_cur_speed_mps = 0.0
	_cur_yaw = _get_pad_parked_yaw(_current_pad)
	_rotor_rpm = 0.90 if holding_offset else (0.42 if _player_controlling else 0.12)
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


func get_status_label() -> String:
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
			return "Sẵn sàng tại %s" % _get_pad_short_name(_current_pad)


func _tick_parked(dt: float) -> void:
	var pad_pos := _get_pad_pos(_current_pad)
	var safe_pos := _resolve_vn8618_safe_pad_pos(_current_pad, pad_pos)
	var holding_offset := safe_pos.distance_squared_to(pad_pos) > 0.25
	if global_position.distance_squared_to(safe_pos) > 0.25:
		global_position = global_position.move_toward(safe_pos, 10.5 * dt)
	else:
		global_position = global_position.lerp(safe_pos, clampf(dt * 5.0, 0.0, 1.0))
	var target_rpm := 0.92 if holding_offset else (0.45 if _player_controlling else 0.08)
	_rotor_rpm = move_toward(_rotor_rpm, target_rpm, dt * (0.55 if holding_offset else 0.28))
	_cur_pitch = lerpf(_cur_pitch, 0.0, clampf(dt * 4.0, 0.0, 1.0))
	_cur_roll = lerpf(_cur_roll, 0.0, clampf(dt * 4.0, 0.0, 1.0))


func _tick_tour_island(dt: float) -> void:
	_flight_elapsed += dt
	if _flight_elapsed >= _flight_duration:
		_complete_flight_immediately()
		return

	var t := _flight_elapsed
	var spool_end := 3.5
	var climb_end := 8.0
	var orbit_end := 38.5
	var land_end := _flight_duration

	if t < spool_end:
		# Phase 1: Spool twin Makila-2A turbines to full flight RPM
		_rotor_rpm = move_toward(_rotor_rpm, 1.0, dt * 0.35)
		global_position = _flight_start_pos
		_cur_pitch = lerpf(_cur_pitch, 0.0, dt * 4.0)
		_cur_roll = lerpf(_cur_roll, 0.0, dt * 4.0)
	elif t < climb_end:
		# Phase 2: Smooth vertical liftoff & transition onto scenic orbit altitude (55m)
		_rotor_rpm = 1.0
		var u := smoothstep(spool_end, climb_end, t)
		var orbit_entry := _sample_tour_orbit_pos(0.0)
		var p_mid := Vector3(
			lerpf(_flight_start_pos.x, orbit_entry.x, u * u),
			lerpf(_flight_start_pos.y, orbit_entry.y, u),
			lerpf(_flight_start_pos.z, orbit_entry.z, u * u)
		)
		_steer_helicopter_toward(p_mid, dt, -0.07 * u, 0.0)
	elif t < orbit_end:
		# Phase 3: Majestic 360-degree scenic orbit overlooking entire Dao Truong Sa Lon at 55m
		_rotor_rpm = 1.0
		var u := (t - climb_end) / (orbit_end - climb_end)
		var pos_now := _sample_tour_orbit_pos(u)
		var pos_ahead := _sample_tour_orbit_pos(minf(u + 0.02, 1.0))
		var tangent := pos_ahead - pos_now
		var desired_yaw := atan2(-tangent.x, -tangent.z)
		_cur_yaw = lerp_angle(_cur_yaw, desired_yaw, clampf(dt * 2.8, 0.0, 1.0))
		_cur_pitch = lerpf(_cur_pitch, -0.10, clampf(dt * 2.5, 0.0, 1.0))
		# Coordinated gentle inward banking during 360 scenic orbit
		_cur_roll = lerpf(_cur_roll, 0.22, clampf(dt * 2.2, 0.0, 1.0))
		global_position = global_position.lerp(pos_now, clampf(dt * 5.0, 0.0, 1.0))
	else:
		# Phase 4: Smooth hover flare & vertical touchdown onto Helipad H (smooth slew, zero lateral snap!)
		_rotor_rpm = 1.0
		var u := smoothstep(orbit_end, land_end, t)
		var hover_start := _sample_tour_orbit_pos(1.0)
		var horiz_u := clampf(u * 1.45, 0.0, 1.0)
		var horiz_s := smoothstep(0.0, 1.0, horiz_u)
		var vert_s := smoothstep(0.20, 1.0, u)
		var dest_safe := _resolve_vn8618_safe_pad_pos(_flight_dest_pad, _flight_dest_pos)
		_smooth_land_target = _smooth_land_target.move_toward(dest_safe, 12.0 * dt)
		var target_pos := Vector3(
			lerpf(hover_start.x, _smooth_land_target.x, horiz_s),
			lerpf(hover_start.y, _smooth_land_target.y, vert_s),
			lerpf(hover_start.z, _smooth_land_target.z, horiz_s)
		)
		var flare_pitch := sin(u * PI) * 0.09
		_cur_pitch = lerpf(_cur_pitch, flare_pitch, clampf(dt * 3.5, 0.0, 1.0))
		_cur_roll = lerpf(_cur_roll, 0.0, clampf(dt * 3.5, 0.0, 1.0))
		_cur_yaw = lerp_angle(_cur_yaw, _get_pad_parked_yaw(_flight_dest_pad), clampf(dt * 1.8, 0.0, 1.0))
		global_position = global_position.lerp(target_pos, clampf(dt * 4.8, 0.0, 1.0))


func _sample_tour_orbit_pos(u: float) -> Vector3:
	if _current_pad == PadLocation.DK1_PLATFORM:
		# Scenic 360 orbit around offshore Nha Gian DK1/15 at Y = 57.5m
		var ang := u * TAU - PI * 0.5
		return Vector3(
			PAD_DK1.x + cos(ang) * 145.0,
			PAD_DK1.y + 40.0,
			PAD_DK1.z + sin(ang) * 145.0
		)
	if _current_pad == PadLocation.OIL_RIG:
		# Scenic 360 orbit around Oil Rig DAI HUNG-TS & FSO Truong Sa-01 well above 48m Derrick (Y = 66m)
		var ang := -PI * 0.5 - u * TAU
		return Vector3(
			OIL_RIG_POS.x + cos(ang) * 165.0,
			66.0,
			OIL_RIG_POS.z + sin(ang) * 165.0
		)
	# Wide scenic elliptical 360 orbit starting/ending smoothly right above Helipad H (128, 55, -266)
	# Sweeps over Runway 09/27, West Town & Fishing Lock, South Naval Pier (SSN-189), Lighthouse, Pagoda & Marine Base!
	var center := Vector2(0.0, -215.0)
	var start_ang := atan2(PAD_TRUONG_SA.z - center.y, PAD_TRUONG_SA.x - center.x)
	var ang := start_ang - u * TAU  # Counter-clockwise scenic panorama
	# Smoothly blend radius from exact Helipad radius at u=0/1 to wide island-framing ellipse
	var pad_rx := absf(PAD_TRUONG_SA.x - center.x)
	var pad_rz := absf(PAD_TRUONG_SA.z - center.y)
	var orbit_blend := sin(u * PI)
	var rx := lerpf(maxf(pad_rx, 140.0), 275.0, orbit_blend)
	var rz := lerpf(maxf(pad_rz, 95.0), 205.0, orbit_blend)
	var px := center.x + cos(ang) * rx
	var pz := center.y + sin(ang) * rz
	# Blend endpoints right onto Helipad X/Z so climb & descent transitions are silk-smooth
	var end_pin := smoothstep(0.0, 0.08, u) * (1.0 - smoothstep(0.92, 1.0, u))
	px = lerpf(PAD_TRUONG_SA.x, px, end_pin)
	pz = lerpf(PAD_TRUONG_SA.z, pz, end_pin)
	return Vector3(px, TOUR_ALTITUDE, pz)


func _tick_pad_transfer(dt: float) -> void:
	_flight_elapsed += dt
	if _flight_elapsed >= _flight_duration:
		_complete_flight_immediately()
		return

	var t := _flight_elapsed
	var spool_end := 3.0
	var climb_end := 7.5
	var cruise_end := _flight_duration - 6.5

	var leg_vec := _flight_dest_pos - _flight_start_pos
	var leg_yaw := atan2(-leg_vec.x, -leg_vec.z)
	var cruise_alt := _flight_cruise_alt

	if t < spool_end:
		_rotor_rpm = move_toward(_rotor_rpm, 1.0, dt * 0.38)
		global_position = _flight_start_pos
		_cur_pitch = lerpf(_cur_pitch, 0.0, dt * 4.0)
		_cur_roll = lerpf(_cur_roll, 0.0, dt * 4.0)
	elif t < climb_end:
		# Vertical liftoff & smooth yaw alignment toward destination across the sea
		_rotor_rpm = 1.0
		var u := smoothstep(spool_end, climb_end, t)
		var climb_top := Vector3(_flight_start_pos.x, cruise_alt, _flight_start_pos.z)
		global_position = _flight_start_pos.lerp(climb_top, u)
		_cur_yaw = lerp_angle(_cur_yaw, leg_yaw, clampf(dt * 2.2, 0.0, 1.0))
		_cur_pitch = lerpf(_cur_pitch, -0.05 * u, clampf(dt * 3.0, 0.0, 1.0))
		_cur_roll = lerpf(_cur_roll, 0.0, clampf(dt * 3.0, 0.0, 1.0))
	elif t < cruise_end:
		# High-speed forward ocean cruise at 70..78m (DK1) / 76..84m (Oil Rig) (>= 25m below VN-8618 105..118m!)
		_rotor_rpm = 1.0
		var u := (t - climb_end) / (cruise_end - climb_end)
		var s := smoothstep(0.0, 1.0, u)
		var desired_land := _resolve_vn8618_safe_pad_pos(_flight_dest_pad, _flight_dest_pos)
		if u > 0.65:
			_smooth_land_target = _smooth_land_target.move_toward(desired_land, 14.0 * dt)
		else:
			_smooth_land_target = _flight_dest_pos
		var p_lin := Vector3(
			lerpf(_flight_start_pos.x, _smooth_land_target.x, s),
			cruise_alt + sin(u * PI) * 8.0,
			lerpf(_flight_start_pos.z, _smooth_land_target.z, s)
		)
		# Gentle lateral scenic curve over open ocean
		var perp := Vector3(-leg_vec.z, 0.0, leg_vec.x).normalized()
		var arc_offset := sin(u * PI) * 95.0
		var target_pos := p_lin + perp * arc_offset
		var vel_dir := target_pos - global_position
		if Vector2(vel_dir.x, vel_dir.z).length() > 0.1:
			var d_yaw := atan2(-vel_dir.x, -vel_dir.z)
			_cur_yaw = lerp_angle(_cur_yaw, d_yaw, clampf(dt * 3.2, 0.0, 1.0))
		var fwd_tilt := -0.14 * sin(u * PI)
		_cur_pitch = lerpf(_cur_pitch, fwd_tilt, clampf(dt * 2.5, 0.0, 1.0))
		_cur_roll = lerpf(_cur_roll, 0.08 * cos(u * PI), clampf(dt * 2.5, 0.0, 1.0))
		global_position = target_pos
	else:
		# Smooth hover arrest & vertical landing onto target Helipad H (smooth lateral slew, ZERO frame-1 teleport snap!)
		_rotor_rpm = 1.0
		if not _in_descent_phase:
			_in_descent_phase = true
			_descent_start_pos = global_position
		var u := smoothstep(cruise_end, _flight_duration, t)
		var desired_land := _resolve_vn8618_safe_pad_pos(_flight_dest_pad, _flight_dest_pos)
		_smooth_land_target = _smooth_land_target.move_toward(desired_land, 12.0 * dt)
		var desired_pos := Vector3(
			lerpf(_descent_start_pos.x, _smooth_land_target.x, u),
			lerpf(_descent_start_pos.y, _smooth_land_target.y, u),
			lerpf(_descent_start_pos.z, _smooth_land_target.z, u)
		)
		var step_spd := maxf(18.0, global_position.distance_to(desired_pos) * 5.0)
		global_position = global_position.move_toward(desired_pos, step_spd * dt)
		var flare := sin(u * PI) * 0.10
		_cur_pitch = lerpf(_cur_pitch, flare, clampf(dt * 3.2, 0.0, 1.0))
		_cur_roll = lerpf(_cur_roll, 0.0, clampf(dt * 3.5, 0.0, 1.0))
		var land_yaw := _get_pad_parked_yaw(_flight_dest_pad)
		_cur_yaw = lerp_angle(_cur_yaw, land_yaw, clampf(dt * 1.8, 0.0, 1.0))


func _steer_helicopter_toward(target_pos: Vector3, dt: float, pitch_target: float, roll_target: float) -> void:
	var diff := target_pos - global_position
	if Vector2(diff.x, diff.z).length() > 0.4:
		var desired_yaw := atan2(-diff.x, -diff.z)
		_cur_yaw = lerp_angle(_cur_yaw, desired_yaw, clampf(dt * 2.4, 0.0, 1.0))
	_cur_pitch = lerpf(_cur_pitch, pitch_target, clampf(dt * 3.0, 0.0, 1.0))
	_cur_roll = lerpf(_cur_roll, roll_target, clampf(dt * 3.0, 0.0, 1.0))
	global_position = target_pos


func _apply_pose() -> void:
	if _hull_root != null:
		_hull_root.rotation = Vector3(_cur_pitch, _cur_yaw, _cur_roll)


func _update_rotors_and_lights(dt: float) -> void:
	var main_spin := lerpf(1.4, 24.5, _rotor_rpm) * dt
	var tail_spin := lerpf(4.2, 62.0, _rotor_rpm) * dt
	if _main_rotor != null:
		_main_rotor.rotation.y += main_spin
	if _tail_rotor != null:
		_tail_rotor.rotation.x += tail_spin

	# V6.0.1: Hide MainRotorBlurDisc completely while parked (0 DC parked) and render cleanly above ocean!
	if _rotor_blur_disc != null:
		var show_blur := (_flight_mode != FlightMode.PARKED) and (_rotor_rpm >= 0.45)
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
