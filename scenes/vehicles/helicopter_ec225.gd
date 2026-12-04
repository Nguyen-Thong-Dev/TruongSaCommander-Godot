extends Node3D
class_name HelicopterEC225

## Rideable EC-225 Super Puma Naval Helicopter parked on Helipad H (128.0, 2.66, -266.0).
## Implements Shared Vehicle Contract (group "interactable_vehicles", radius 10.0) with 2 authentic
## passenger-commander flight modes:
## - "heli_tour_island": 45-second 360-degree scenic orbit at 55m altitude over Dao Truong Sa Lon
## - "heli_fly_dk1": Bidirectional ocean flight between Helipad H (128, 2.66, -266) <-> DK1/15 (1555, 17.5, 1315)
## - "skip_flight": Safely completes current flight leg immediately onto destination helipad
## - "cam": Toggles scenic exterior orbit camera <-> cockpit/cabin panoramic camera (right-half touch look)
## Zero dynamic lights (emissive nav lights & strobes only), zero per-frame allocations.

signal flight_announcement(message: String)
signal flight_completed(pad_name: String)

enum PadLocation {
	TRUONG_SA,
	DK1_PLATFORM,
}

enum FlightMode {
	PARKED,
	TOUR_ISLAND,
	FLY_TO_DK1,
	FLY_TO_TRUONG_SA,
}

const PAD_TRUONG_SA := Vector3(128.0, 2.66, -266.0)
const PAD_DK1 := Vector3(1555.0, 17.5, 1315.0)
const DISEMBARK_TRUONG_SA := Vector3(122.0, 2.74, -260.5)
const DISEMBARK_DK1 := Vector3(1561.0, 17.58, 1320.5)

const INTERACT_RADIUS: float = 10.0
const TOUR_DURATION_SEC: float = 45.0
const TOUR_ALTITUDE: float = 55.0
const DK1_LEG_DURATION_SEC: float = 42.0
const DK1_CRUISE_ALTITUDE: float = 72.0

var _hull_root: Node3D = null
var _hull_collider_shape: CollisionShape3D = null
var _main_rotor: Node3D = null
var _tail_rotor: Node3D = null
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


func _process(delta: float) -> void:
	var dt := minf(delta, 0.05)
	_anim_t += dt

	match _flight_mode:
		FlightMode.PARKED:
			_tick_parked(dt)
		FlightMode.TOUR_ISLAND:
			_tick_tour_island(dt)
		FlightMode.FLY_TO_DK1, FlightMode.FLY_TO_TRUONG_SA:
			_tick_dk1_transfer(dt)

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
		elif event.keycode == KEY_K or event.keycode == KEY_SPACE:
			if _flight_mode != FlightMode.PARKED:
				trigger_action("skip_flight")


# ==============================================================================
# SHARED VEHICLE CONTRACT (Group: "interactable_vehicles")
# ==============================================================================
func get_interact_prompt() -> String:
	if _current_pad == PadLocation.DK1_PLATFORM:
		return "[E] Lên trực thăng EC-225 (Nhà Giàn DK1/15)"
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
	var loc_name := "Nhà Giàn DK1/15" if _current_pad == PadLocation.DK1_PLATFORM else "Đảo Trường Sa Lớn"
	flight_announcement.emit("Đã lên EC-225 Super Puma tại %s · Chọn hành trình bay!" % loc_name)


func exit_vehicle() -> Vector3:
	# If disembarking mid-flight, safely complete the flight onto destination helipad first!
	if _flight_mode != FlightMode.PARKED:
		_complete_flight_immediately()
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
	if _current_pad == PadLocation.DK1_PLATFORM:
		return DISEMBARK_DK1
	return DISEMBARK_TRUONG_SA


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
			var pad_lbl := "Nhà Giàn DK1/15" if _current_pad == PadLocation.DK1_PLATFORM else "Sân đỗ Trường Sa"
			return "EC-225 · %s · %d kt · %dm" % [pad_lbl, kts, alt_m]
		FlightMode.TOUR_ISLAND:
			var rem := int(ceil(maxf(_flight_duration - _flight_elapsed, 0.0)))
			return "EC-225 · Bay ngắm đảo (%ds) · %d kt · %dm" % [rem, kts, alt_m]
		FlightMode.FLY_TO_DK1:
			var dist_km := global_position.distance_to(PAD_DK1) / 1000.0
			return "EC-225 · Bay Nhà Giàn DK1 (%.1fkm) · %d kt · %dm" % [dist_km, kts, alt_m]
		FlightMode.FLY_TO_TRUONG_SA:
			var dist_km := global_position.distance_to(PAD_TRUONG_SA) / 1000.0
			return "EC-225 · Bay về Trường Sa (%.1fkm) · %d kt · %dm" % [dist_km, kts, alt_m]
	return "EC-225 · %d kt · %dm" % [kts, alt_m]


func get_action_buttons() -> Array[Dictionary]:
	var dk1_label := "Bay Nhà Giàn DK1" if _current_pad == PadLocation.TRUONG_SA else "Bay về Trường Sa"
	return [
		{"id": "heli_tour_island", "label": "Bay ngắm đảo (45s)"},
		{"id": "heli_fly_dk1", "label": dk1_label},
		{"id": "skip_flight", "label": "Bỏ qua nhanh"},
		{"id": "cam", "label": "Góc nhìn"},
	]


func trigger_action(action_id: String) -> void:
	match action_id:
		"heli_tour_island":
			start_island_tour()
		"heli_fly_dk1":
			start_dk1_transfer()
		"skip_flight":
			if _flight_mode != FlightMode.PARKED:
				_complete_flight_immediately()
		"cam":
			_is_cabin_cam = not _is_cabin_cam
			if _player_controlling:
				_activate_current_camera()


# ==============================================================================
# FLIGHT MODE ORCHESTRATION
# ==============================================================================
func start_island_tour() -> void:
	if _flight_mode != FlightMode.PARKED:
		return
	_flight_mode = FlightMode.TOUR_ISLAND
	_flight_elapsed = 0.0
	_flight_duration = TOUR_DURATION_SEC
	_flight_start_pos = PAD_DK1 if _current_pad == PadLocation.DK1_PLATFORM else PAD_TRUONG_SA
	_flight_dest_pos = _flight_start_pos
	_flight_dest_pad = _current_pad
	var msg := (
		"EC-225 cất cánh bay vòng ngắm Nhà Giàn DK1/15 (45s)!"
		if _current_pad == PadLocation.DK1_PLATFORM
		else "EC-225 cất cánh bay vòng ngắm toàn cảnh Đảo Trường Sa Lớn (45s)!"
	)
	flight_announcement.emit(msg)


func start_dk1_transfer() -> void:
	if _flight_mode != FlightMode.PARKED:
		return
	_flight_elapsed = 0.0
	_flight_duration = DK1_LEG_DURATION_SEC
	if _current_pad == PadLocation.TRUONG_SA:
		_flight_mode = FlightMode.FLY_TO_DK1
		_flight_start_pos = PAD_TRUONG_SA
		_flight_dest_pos = PAD_DK1
		_flight_dest_pad = PadLocation.DK1_PLATFORM
		flight_announcement.emit("EC-225 cất cánh bay ra Nhà Giàn DK1/15 ngoài khơi!")
	else:
		_flight_mode = FlightMode.FLY_TO_TRUONG_SA
		_flight_start_pos = PAD_DK1
		_flight_dest_pos = PAD_TRUONG_SA
		_flight_dest_pad = PadLocation.TRUONG_SA
		flight_announcement.emit("EC-225 cất cánh rời Nhà Giàn DK1/15 bay về Đảo Trường Sa Lớn!")


func _complete_flight_immediately() -> void:
	_current_pad = _flight_dest_pad
	global_position = _flight_dest_pos
	_prev_pos = _flight_dest_pos
	_flight_mode = FlightMode.PARKED
	_flight_elapsed = 0.0
	_cur_pitch = 0.0
	_cur_roll = 0.0
	_cur_speed_mps = 0.0
	_cur_yaw = -PI * 0.25 if _current_pad == PadLocation.TRUONG_SA else PI * 0.75
	_rotor_rpm = 0.42 if _player_controlling else 0.12
	var pad_name := "Nhà Giàn DK1/15" if _current_pad == PadLocation.DK1_PLATFORM else "Sân đỗ Trường Sa"
	flight_completed.emit(pad_name)
	flight_announcement.emit("EC-225 đã hạ cánh an toàn tại %s!" % pad_name)


func prepare_for_commander() -> void:
	_rotor_rpm = maxf(_rotor_rpm, 0.62)
	if not _player_controlling and _flight_mode == FlightMode.PARKED and _current_pad == PadLocation.DK1_PLATFORM:
		_current_pad = PadLocation.TRUONG_SA
		global_position = PAD_TRUONG_SA
		_prev_pos = PAD_TRUONG_SA
	flight_announcement.emit("Trực thăng EC-225 đã khởi động cánh quạt tại Sân đỗ H (128, -266), sẵn sàng đón Thủ Trưởng!")


func get_status_label() -> String:
	match _flight_mode:
		FlightMode.TOUR_ISLAND: return "Đang bay ngắm đảo"
		FlightMode.FLY_TO_DK1: return "Đang bay ra DK1/15"
		FlightMode.FLY_TO_TRUONG_SA: return "Đang bay về Trường Sa"
		_: return "Sẵn sàng tại %s" % ("DK1/15" if _current_pad == PadLocation.DK1_PLATFORM else "Sân đỗ H")


func _tick_parked(dt: float) -> void:
	var pad_pos := PAD_DK1 if _current_pad == PadLocation.DK1_PLATFORM else PAD_TRUONG_SA
	global_position = global_position.lerp(pad_pos, clampf(dt * 5.0, 0.0, 1.0))
	var target_rpm := 0.45 if _player_controlling else 0.08
	_rotor_rpm = move_toward(_rotor_rpm, target_rpm, dt * 0.28)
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
		# Phase 4: Smooth hover flare & vertical touchdown onto Helipad H
		_rotor_rpm = 1.0
		var u := smoothstep(orbit_end, land_end, t)
		var hover_start := _sample_tour_orbit_pos(1.0)
		var horiz_u := clampf(u * 1.45, 0.0, 1.0)
		var horiz_s := smoothstep(0.0, 1.0, horiz_u)
		var vert_s := smoothstep(0.20, 1.0, u)
		var target_pos := Vector3(
			lerpf(hover_start.x, _flight_dest_pos.x, horiz_s),
			lerpf(hover_start.y, _flight_dest_pos.y, vert_s),
			lerpf(hover_start.z, _flight_dest_pos.z, horiz_s)
		)
		var flare_pitch := sin(u * PI) * 0.09
		_cur_pitch = lerpf(_cur_pitch, flare_pitch, clampf(dt * 3.5, 0.0, 1.0))
		_cur_roll = lerpf(_cur_roll, 0.0, clampf(dt * 3.5, 0.0, 1.0))
		_cur_yaw = lerp_angle(_cur_yaw, -PI * 0.25, clampf(dt * 1.8, 0.0, 1.0))
		global_position = global_position.lerp(target_pos, clampf(dt * 6.0, 0.0, 1.0))


func _sample_tour_orbit_pos(u: float) -> Vector3:
	if _current_pad == PadLocation.DK1_PLATFORM:
		# Scenic 360 orbit around offshore Nha Gian DK1/15 at Y = 55m
		var ang := u * TAU - PI * 0.5
		return Vector3(
			PAD_DK1.x + cos(ang) * 145.0,
			PAD_DK1.y + 40.0,
			PAD_DK1.z + sin(ang) * 145.0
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


func _tick_dk1_transfer(dt: float) -> void:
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

	if t < spool_end:
		_rotor_rpm = move_toward(_rotor_rpm, 1.0, dt * 0.38)
		global_position = _flight_start_pos
		_cur_pitch = lerpf(_cur_pitch, 0.0, dt * 4.0)
		_cur_roll = lerpf(_cur_roll, 0.0, dt * 4.0)
	elif t < climb_end:
		# Vertical liftoff & smooth yaw alignment toward destination across the sea
		_rotor_rpm = 1.0
		var u := smoothstep(spool_end, climb_end, t)
		var climb_top := Vector3(_flight_start_pos.x, DK1_CRUISE_ALTITUDE, _flight_start_pos.z)
		global_position = _flight_start_pos.lerp(climb_top, u)
		_cur_yaw = lerp_angle(_cur_yaw, leg_yaw, clampf(dt * 2.2, 0.0, 1.0))
		_cur_pitch = lerpf(_cur_pitch, -0.05 * u, clampf(dt * 3.0, 0.0, 1.0))
		_cur_roll = lerpf(_cur_roll, 0.0, clampf(dt * 3.0, 0.0, 1.0))
	elif t < cruise_end:
		# High-speed forward ocean cruise at Y = 72m with graceful slight coastal arc
		_rotor_rpm = 1.0
		var u := (t - climb_end) / (cruise_end - climb_end)
		var s := smoothstep(0.0, 1.0, u)
		var p_lin := Vector3(
			lerpf(_flight_start_pos.x, _flight_dest_pos.x, s),
			DK1_CRUISE_ALTITUDE + sin(u * PI) * 14.0,
			lerpf(_flight_start_pos.z, _flight_dest_pos.z, s)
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
		# [M6] Smooth hover arrest & vertical landing right onto target Helipad H (2-way anti-overlap guard with VN-8618!)
		_rotor_rpm = 1.0
		var u := smoothstep(cruise_end, _flight_duration, t)
		var land_target := _flight_dest_pos
		if _flight_dest_pad == PadLocation.DK1_PLATFORM and get_parent() != null:
			var sup_heli := get_parent().get_node_or_null("DK1ResupplyHeli") as Node3D
			if sup_heli != null and is_instance_valid(sup_heli):
				var sup_d := Vector2(sup_heli.global_position.x - PAD_DK1.x, sup_heli.global_position.z - PAD_DK1.z).length()
				if sup_d < 9.5 and absf(sup_heli.global_position.y - PAD_DK1.y) < 7.0:
					land_target = Vector3(_flight_dest_pos.x - 4.2, maxf(_flight_dest_pos.y, 28.0), _flight_dest_pos.z)
		var hover_top := Vector3(land_target.x, DK1_CRUISE_ALTITUDE, land_target.z)
		global_position = hover_top.lerp(land_target, u)
		var flare := sin(u * PI) * 0.10
		_cur_pitch = lerpf(_cur_pitch, flare, clampf(dt * 3.2, 0.0, 1.0))
		_cur_roll = lerpf(_cur_roll, 0.0, clampf(dt * 3.5, 0.0, 1.0))
		var land_yaw := PI * 0.75 if _flight_dest_pad == PadLocation.DK1_PLATFORM else -PI * 0.25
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

	# Subtle translucent main rotor blur disc fades in cleanly at high RPM
	if _rotor_blur_mat != null:
		var blur_alpha := clampf((_rotor_rpm - 0.50) * 0.44, 0.0, 0.22)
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
	_orbit_cam.far = 9000.0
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
	_cabin_cam.far = 9000.0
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
# VISUAL ASSEMBLY (EC225_Heli.glb + Rotor Blur Disc + Nav Lights + Fallback)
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

	var loaded := false
	var res_path := "res://assets/models/EC225_Heli.glb"
	if ResourceLoader.exists(res_path):
		var packed := load(res_path) as PackedScene
		if packed != null:
			var inst := packed.instantiate() as Node3D
			if inst != null:
				_hull_root.add_child(inst)
				_enable_shadows_recursive(inst)
				_main_rotor = _find_node_by_name(inst, "MainRotorHub")
				_tail_rotor = _find_node_by_name(inst, "TailRotorHub")
				loaded = true

	if not loaded:
		_build_ec225_fallback(_hull_root)

	# Subtle translucent main rotor blur disc (scales in cleanly at high RPM, 0 Z-fighting!)
	_rotor_blur_mat = StandardMaterial3D.new()
	_rotor_blur_mat.albedo_color = Color(0.16, 0.19, 0.22, 0.0)
	_rotor_blur_mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	_rotor_blur_mat.cull_mode = BaseMaterial3D.CULL_DISABLED
	_rotor_blur_mat.roughness = 0.42

	var blur_disc := MeshInstance3D.new()
	blur_disc.name = "MainRotorBlurDisc"
	var cm := CylinderMesh.new()
	cm.top_radius = 7.55
	cm.bottom_radius = 7.55
	cm.height = 0.04
	cm.radial_segments = 28
	cm.material = _rotor_blur_mat
	blur_disc.mesh = cm
	blur_disc.position = Vector3(0.0, 4.26, -0.65)
	blur_disc.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	_hull_root.add_child(blur_disc)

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
	mi.visibility_range_fade_mode = GeometryInstance3D.VISIBILITY_RANGE_FADE_SELF
	parent.add_child(mi)


func _enable_shadows_recursive(root_node: Node) -> void:
	var stack: Array[Node] = [root_node]
	while not stack.is_empty():
		var n: Node = stack.pop_back()
		if n is MeshInstance3D:
			var mi := n as MeshInstance3D
			var aabb := mi.get_aabb()
			var max_dim := maxf(aabb.size.x, maxf(aabb.size.y, aabb.size.z))
			var is_major := max_dim >= 1.6
			mi.cast_shadow = (
				GeometryInstance3D.SHADOW_CASTING_SETTING_ON
				if is_major
				else GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
			)
			if not is_major:
				mi.visibility_range_end = 220.0
				mi.visibility_range_end_margin = 24.0
				mi.visibility_range_fade_mode = GeometryInstance3D.VISIBILITY_RANGE_FADE_SELF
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


func _build_ec225_fallback(parent: Node3D) -> void:
	var m_white := WorldBuilderUtils.get_mat("white_paint")
	var m_navy := WorldBuilderUtils.get_mat("navy_steel")
	var m_orange := WorldBuilderUtils.get_mat("container_orange")
	var m_dark := WorldBuilderUtils.get_mat("rubber_black")

	WorldBuilderUtils.add_box(parent, Vector3(0.0, 1.85, -1.2), Vector3(2.45, 2.2, 8.6), m_white, false, false)
	WorldBuilderUtils.add_box(parent, Vector3(0.0, 1.15, -1.2), Vector3(2.50, 0.7, 8.4), m_navy, false, false)
	WorldBuilderUtils.add_box(parent, Vector3(0.0, 2.25, 5.8), Vector3(0.75, 0.85, 6.8), m_white, false, false)
	WorldBuilderUtils.add_box(parent, Vector3(0.0, 3.35, 8.9), Vector3(0.28, 2.4, 1.5), m_orange, false, false)

	var mr := Node3D.new()
	mr.name = "MainRotorHub"
	mr.position = Vector3(0.0, 4.25, -0.65)
	parent.add_child(mr)
	for bi in range(5):
		var ang := (float(bi) / 5.0) * TAU
		var bl := WorldBuilderUtils.add_box(mr, Vector3(cos(ang) * 3.8, 0.0, sin(ang) * 3.8), Vector3(7.2, 0.06, 0.40), m_dark, false, false)
		bl.rotation.y = -ang
	_main_rotor = mr

	var tr := Node3D.new()
	tr.name = "TailRotorHub"
	tr.position = Vector3(-0.28, 3.65, 9.05)
	parent.add_child(tr)
	WorldBuilderUtils.add_box(tr, Vector3.ZERO, Vector3(0.05, 3.0, 0.20), m_dark, false, false)
	WorldBuilderUtils.add_box(tr, Vector3.ZERO, Vector3(0.05, 0.20, 3.0), m_dark, false, false)
	_tail_rotor = tr
