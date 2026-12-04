extends Node3D
class_name DK1ResupplyHeli

## V5.0 Wave 6 — Daily Autonomous DK1/15 Naval Resupply Helicopter (VN-8618)
## Metal iOS 60 FPS Guardrails:
## - Reuses res://assets/models/EC225_Heli.glb (zero asset bloat!) with Naval Transport Livery
##   (Navy Blue / White / Crimson stripe), cast_shadow = OFF, 0 outdoor dynamic lights!
## - Dedicated non-colliding Island Pad at (156.0, 2.66, -266.0) (28m East of Commander's EC-225!)
## - Automatic daily sorties at 09:30 & 15:30 (tracked per day+slot) + on-demand trigger_supply_sortie_now()
## - 8 realistic phases: parked_island -> spool_up (6s) -> takeoff_island -> cruise_to_dk1 (72m, 36m/s)
##   -> approach_dk1 (checks player heli <= 18m -> hover-sling at (1566, 25.5, 1315) or land on (1555, 17.5, 1315))
##   -> unloading_dk1 (22s, delivers 2 strapped crates to DK1 East deck) -> return_to_island (78m, 36m/s)
##   -> landing_island -> parked_island.
## - Clean 3D spatial rotor audio (max_distance = 360m, skipped headless, nulled in _exit_tree() -> 0 ObjectDB leaks!).

signal radio_announced(msg: String)
signal phase_changed(phase: String)

const PAD_TRUONG_SA_SUPPLY := Vector3(156.0, 2.66, -266.0)
const PAD_DK1 := Vector3(1555.0, 17.5, 1315.0)
const HOVER_SLING_DK1 := Vector3(1566.0, 25.5, 1315.0)
const DK1_EAST_DECK_Y: float = 12.0

const PLAYER_HELI_CLEARANCE_M: float = 18.0
const TAKEOFF_ALT_Y: float = 38.0
const CRUISE_OUTBOUND_Y: float = 72.0
const CRUISE_RETURN_Y: float = 78.0
const CRUISE_SPEED_MPS: float = 36.0
const SPOOL_UP_DURATION: float = 6.0
const UNLOADING_DURATION: float = 22.0

const PARKED_YAW_ISLAND: float = -PI * 0.25
const PARKED_YAW_DK1: float = PI * 0.75
const HOVER_SLING_YAW: float = 0.0  # Nose North (-Z) -> starboard cargo winch boom (+X = +1.95m) drops cleanly at DK1 local x = +12.95m!
const WINCH_BOOM_TIP_LOCAL := Vector3(1.95, 2.10, -0.35)
const SAMPLE_RATE: int = 22050

var _player_heli: Node3D = null
var _dk1_platform: Node3D = null
var _game_state: Node = null
var _audio_mgr: Node = null
var _interior_mgr: Node = null

var _phase: String = "parked_island"
var _phase_timer: float = 0.0
var _anim_t: float = 0.0
var _deliveries_count: int = 0
var _delivery_done_this_sortie: bool = false
var _use_hover_sling: bool = false
var _last_morning_sortie_day: int = -1
var _last_afternoon_sortie_day: int = -1
var _return_cleared_dk1: bool = false

var _rotor_rpm: float = 0.0
var _cur_yaw: float = PARKED_YAW_ISLAND
var _cur_pitch: float = 0.0
var _cur_roll: float = 0.0
var _vel: Vector3 = Vector3.ZERO
var _sling_len: float = 0.0

var _hull_root: Node3D = null
var _parked_col: CollisionShape3D = null
var _main_rotor: Node3D = null
var _tail_rotor: Node3D = null
var _rotor_blur_disc: MeshInstance3D = null
var _rotor_blur_mat: StandardMaterial3D = null
var _nav_lamps_root: Node3D = null
var _strobe_mat: StandardMaterial3D = null
var _beacon_mat: StandardMaterial3D = null
var _sling_root: Node3D = null
var _sling_cable: MeshInstance3D = null
var _sling_hook: MeshInstance3D = null
var _sling_cargo_node: Node3D = null

var _rotor_audio_3d: AudioStreamPlayer3D = null
var _local_rotor_wav: AudioStreamWAV = null
var _is_headless: bool = false

var _mat_navy: StandardMaterial3D = null
var _mat_white: StandardMaterial3D = null
var _mat_crimson: StandardMaterial3D = null
var _mat_dark: StandardMaterial3D = null
var _mat_glass: StandardMaterial3D = null


func _ready() -> void:
	_is_headless = (DisplayServer.get_name() == "headless")
	_game_state = get_node_or_null("/root/GameState")
	_audio_mgr = get_node_or_null("/root/AudioManager")
	_interior_mgr = get_node_or_null("/root/InteriorManager")

	global_position = PAD_TRUONG_SA_SUPPLY
	_cur_yaw = PARKED_YAW_ISLAND
	_init_livery_materials()
	_build_visuals()
	_setup_rotor_audio()
	_apply_pose()


func _exit_tree() -> void:
	if _rotor_audio_3d != null and is_instance_valid(_rotor_audio_3d):
		_rotor_audio_3d.stop()
		_rotor_audio_3d.stream = null
	_rotor_audio_3d = null
	_local_rotor_wav = null
	_player_heli = null
	_dk1_platform = null
	_game_state = null
	_audio_mgr = null
	_interior_mgr = null
	_hull_root = null
	_parked_col = null
	_main_rotor = null
	_tail_rotor = null
	_rotor_blur_disc = null
	_rotor_blur_mat = null
	_nav_lamps_root = null
	_strobe_mat = null
	_beacon_mat = null
	_sling_root = null
	_sling_cable = null
	_sling_hook = null
	_sling_cargo_node = null
	_mat_navy = null
	_mat_white = null
	_mat_crimson = null
	_mat_dark = null
	_mat_glass = null


# ==============================================================================
# PUBLIC SETUP & COMMAND API
# ==============================================================================
func setup_world_refs(player_heli: Node3D, dk1_platform: Node3D) -> void:
	_player_heli = player_heli
	_dk1_platform = dk1_platform


func trigger_supply_sortie_now() -> bool:
	if _phase != "parked_island":
		return false
	_delivery_done_this_sortie = false
	_use_hover_sling = false
	_return_cleared_dk1 = false
	_sling_len = 0.0
	_vel = Vector3.ZERO
	_set_phase("spool_up")
	radio_announced.emit("[KHÔNG QUÂN HẢI QUÂN] Trực thăng VN-8618 chuẩn bị cất cánh tiếp tế Nhà Giàn DK1/15!")
	return true


func get_phase() -> String:
	return _phase


func get_status_label() -> String:
	match _phase:
		"parked_island":
			return "Đậu Sân Đỗ Tiếp Tế"
		"spool_up":
			return "Khởi Động Cất Cánh"
		"takeoff_island":
			return "Cất Cánh Trường Sa"
		"cruise_to_dk1":
			return "Bay Tiếp Tế DK1/15"
		"approach_dk1":
			return "Treo Cẩu Tiếp Cận DK1/15" if _use_hover_sling else "Hạ Cánh Nhà Giàn DK1/15"
		"unloading_dk1":
			return "Thả Hàng Treo Cẩu DK1/15" if _use_hover_sling else "Bốc Dỡ Hàng Tại DK1/15"
		"return_to_island":
			return "Bay Về Trường Sa"
		"landing_island":
			return "Hạ Cánh Sân Đỗ Tiếp Tế"
	return "Đậu Sân Đỗ Tiếp Tế"


func is_airborne() -> bool:
	return _phase != "parked_island" and _phase != "spool_up"


func get_deliveries_count() -> int:
	return _deliveries_count


func is_using_hover_sling() -> bool:
	return _use_hover_sling


func is_player_heli_occupying_dk1(clearance_m: float = PLAYER_HELI_CLEARANCE_M) -> bool:
	if _player_heli == null or not is_instance_valid(_player_heli):
		return false
	var gp := _player_heli.global_position
	var hdist := Vector2(gp.x - PAD_DK1.x, gp.z - PAD_DK1.z).length()
	return hdist <= clearance_m


# ==============================================================================
# FLIGHT STATE MACHINE (8 REALISTIC PHASES + AUTOMATIC 09:30 / 15:30 SCHEDULE)
# ==============================================================================
func _process(delta: float) -> void:
	var dt := minf(delta, 0.05)
	_anim_t += dt
	_phase_timer += dt

	if _phase == "parked_island":
		_check_automatic_daily_schedule()

	match _phase:
		"parked_island":
			_tick_parked_island(dt)
		"spool_up":
			_tick_spool_up(dt)
		"takeoff_island":
			_tick_takeoff_island(dt)
		"cruise_to_dk1":
			_tick_cruise_to_dk1(dt)
		"approach_dk1":
			_tick_approach_dk1(dt)
		"unloading_dk1":
			_tick_unloading_dk1(dt)
		"return_to_island":
			_tick_return_to_island(dt)
		"landing_island":
			_tick_landing_island(dt)

	_apply_pose()
	_update_rotors_lights_and_audio(dt)


func _check_automatic_daily_schedule() -> void:
	if _game_state == null:
		return
	var tod: float = float(_game_state.get("time_of_day"))
	var day: int = int(_game_state.get("day_count"))
	# Morning daily resupply slot: 09:30 (9.50 .. 9.75)
	if tod >= 9.50 and tod < 9.75 and _last_morning_sortie_day != day:
		_last_morning_sortie_day = day
		trigger_supply_sortie_now()
	# Afternoon daily resupply slot: 15:30 (15.50 .. 15.75)
	elif tod >= 15.50 and tod < 15.75 and _last_afternoon_sortie_day != day:
		_last_afternoon_sortie_day = day
		trigger_supply_sortie_now()


func _set_phase(new_phase: String) -> void:
	if _phase == new_phase:
		return
	_phase = new_phase
	_phase_timer = 0.0
	if _parked_col != null:
		_parked_col.disabled = (_phase != "parked_island" and _phase != "spool_up")
	if new_phase == "return_to_island":
		_return_cleared_dk1 = false
		_update_sling_visual(0.0, false)
	elif new_phase == "approach_dk1":
		_use_hover_sling = is_player_heli_occupying_dk1()
	phase_changed.emit(_phase)


func _tick_parked_island(dt: float) -> void:
	global_position = global_position.lerp(PAD_TRUONG_SA_SUPPLY, clampf(dt * 6.0, 0.0, 1.0))
	_rotor_rpm = move_toward(_rotor_rpm, 0.0, dt * 0.24)
	_cur_yaw = lerp_angle(_cur_yaw, PARKED_YAW_ISLAND, clampf(dt * 4.0, 0.0, 1.0))
	_cur_pitch = lerpf(_cur_pitch, 0.0, clampf(dt * 4.0, 0.0, 1.0))
	_cur_roll = lerpf(_cur_roll, 0.0, clampf(dt * 4.0, 0.0, 1.0))
	_vel = Vector3.ZERO
	_update_sling_visual(0.0, false)


func _tick_spool_up(dt: float) -> void:
	global_position = PAD_TRUONG_SA_SUPPLY
	_rotor_rpm = clampf(_phase_timer / SPOOL_UP_DURATION, 0.0, 1.0)
	_cur_pitch = lerpf(_cur_pitch, 0.0, clampf(dt * 4.0, 0.0, 1.0))
	_cur_roll = lerpf(_cur_roll, 0.0, clampf(dt * 4.0, 0.0, 1.0))
	_vel = Vector3.ZERO
	_update_sling_visual(0.0, false)
	if _phase_timer >= SPOOL_UP_DURATION:
		_rotor_rpm = 1.0
		_set_phase("takeoff_island")


func _tick_takeoff_island(dt: float) -> void:
	_rotor_rpm = 1.0
	_update_sling_visual(0.0, false)
	var climb_spd := 6.8
	global_position.y = move_toward(global_position.y, TAKEOFF_ALT_Y, climb_spd * dt)
	var climb_frac := clampf((global_position.y - PAD_TRUONG_SA_SUPPLY.y) / maxf(TAKEOFF_ALT_Y - PAD_TRUONG_SA_SUPPLY.y, 1.0), 0.0, 1.0)
	var to_dk1 := Vector2(PAD_DK1.x - global_position.x, PAD_DK1.z - global_position.z)
	var target_yaw := atan2(-to_dk1.x, -to_dk1.y)
	_cur_yaw = lerp_angle(_cur_yaw, target_yaw, clampf(dt * 1.8, 0.0, 1.0))
	_cur_pitch = lerpf(_cur_pitch, -0.06 * climb_frac, clampf(dt * 2.5, 0.0, 1.0))
	_cur_roll = lerpf(_cur_roll, 0.0, clampf(dt * 3.0, 0.0, 1.0))
	if global_position.y >= TAKEOFF_ALT_Y - 0.12:
		_set_phase("cruise_to_dk1")


func _tick_cruise_to_dk1(dt: float) -> void:
	_rotor_rpm = 1.0
	_update_sling_visual(0.0, false)
	var cur_xz := Vector2(global_position.x, global_position.z)
	var dst_xz := Vector2(PAD_DK1.x, PAD_DK1.z)
	var to_xz := dst_xz - cur_xz
	var hdist := to_xz.length()

	var target_pt := Vector3(PAD_DK1.x, CRUISE_OUTBOUND_Y, PAD_DK1.z)
	var diff := target_pt - global_position
	var dist := diff.length()
	var desired_vel := (diff / maxf(dist, 0.001)) * CRUISE_SPEED_MPS
	_vel = _vel.lerp(desired_vel, clampf(dt * 2.6, 0.0, 1.0))
	global_position += _vel * dt

	if hdist > 6.0:
		var target_yaw := atan2(-to_xz.x, -to_xz.y)
		var yaw_err := angle_difference(_cur_yaw, target_yaw)
		_cur_yaw = lerp_angle(_cur_yaw, target_yaw, clampf(dt * 2.6, 0.0, 1.0))
		_cur_roll = lerpf(_cur_roll, clampf(yaw_err * 0.55, -0.24, 0.24), clampf(dt * 2.6, 0.0, 1.0))
	_cur_pitch = lerpf(_cur_pitch, -0.12, clampf(dt * 2.4, 0.0, 1.0))

	if hdist <= 135.0:
		_set_phase("approach_dk1")


func _tick_approach_dk1(dt: float) -> void:
	_rotor_rpm = 1.0
	_update_sling_visual(0.0, false)

	# [M6] Continuous 2-way safety check: if Commander's EC-225 is within 35m of DK1 pad, yield seamlessly to East hover-sling!
	_use_hover_sling = is_player_heli_occupying_dk1(35.0)
	var goal_pos := HOVER_SLING_DK1 if _use_hover_sling else PAD_DK1

	var cur_xz := Vector2(global_position.x, global_position.z)
	var dst_xz := Vector2(goal_pos.x, goal_pos.z)
	var to_xz := dst_xz - cur_xz
	var hdist := to_xz.length()

	if hdist > 5.0:
		var hold_alt := goal_pos.y + 14.0
		var target_y := lerpf(hold_alt, CRUISE_OUTBOUND_Y, clampf((hdist - 20.0) / 110.0, 0.0, 1.0))
		var nav_pt := Vector3(goal_pos.x, target_y, goal_pos.z)
		var diff := nav_pt - global_position
		var dist := diff.length()
		var spd := clampf(hdist * 0.40, 4.5, 28.0)
		var desired_vel := (diff / maxf(dist, 0.001)) * spd
		_vel = _vel.lerp(desired_vel, clampf(dt * 3.4, 0.0, 1.0))
		global_position += _vel * dt

		var target_yaw := atan2(-to_xz.x, -to_xz.y)
		var yaw_err := angle_difference(_cur_yaw, target_yaw)
		_cur_yaw = lerp_angle(_cur_yaw, target_yaw, clampf(dt * 2.8, 0.0, 1.0))
		_cur_roll = lerpf(_cur_roll, clampf(yaw_err * 0.45, -0.22, 0.22), clampf(dt * 3.0, 0.0, 1.0))
		var flare := 0.06 if hdist < 32.0 else -0.08
		_cur_pitch = lerpf(_cur_pitch, flare, clampf(dt * 2.8, 0.0, 1.0))
	else:
		# Final vertical descent cleanly onto yellow 'H' or East hover-sling point!
		_vel = Vector3.ZERO
		global_position.x = move_toward(global_position.x, goal_pos.x, 4.2 * dt)
		global_position.z = move_toward(global_position.z, goal_pos.z, 4.2 * dt)
		var descent_rate := 4.4 if absf(global_position.y - goal_pos.y) > 4.0 else 2.2
		global_position.y = move_toward(global_position.y, goal_pos.y, descent_rate * dt)
		var final_yaw := HOVER_SLING_YAW if _use_hover_sling else PARKED_YAW_DK1
		_cur_yaw = lerp_angle(_cur_yaw, final_yaw, clampf(dt * 3.6, 0.0, 1.0))
		_cur_pitch = lerpf(_cur_pitch, 0.0, clampf(dt * 4.0, 0.0, 1.0))
		_cur_roll = lerpf(_cur_roll, 0.0, clampf(dt * 4.0, 0.0, 1.0))

		if hdist <= 0.65 and absf(global_position.y - goal_pos.y) <= 0.25:
			global_position = goal_pos
			if _use_hover_sling:
				_cur_yaw = HOVER_SLING_YAW
			_set_phase("unloading_dk1")


func _tick_unloading_dk1(dt: float) -> void:
	_vel = Vector3.ZERO
	_cur_pitch = lerpf(_cur_pitch, 0.0, clampf(dt * 4.0, 0.0, 1.0))
	_cur_roll = lerpf(_cur_roll, 0.0, clampf(dt * 4.0, 0.0, 1.0))

	if _use_hover_sling:
		_rotor_rpm = 1.0
		var hover_pt := HOVER_SLING_DK1 + Vector3(
			sin(_anim_t * 0.85) * 0.08,
			sin(_anim_t * 1.35) * 0.18,
			cos(_anim_t * 0.72) * 0.16
		)
		global_position = global_position.lerp(hover_pt, clampf(dt * 5.0, 0.0, 1.0))
		_cur_yaw = lerp_angle(_cur_yaw, HOVER_SLING_YAW, clampf(dt * 4.5, 0.0, 1.0))

		# Winch timeline across 22.0s: lower (0..6.5s) -> release cargo on East deck Y=12.0m (6.5s) -> retract (11..19.5s)
		var max_cable := maxf((global_position.y + WINCH_BOOM_TIP_LOCAL.y) - (DK1_EAST_DECK_Y + 0.84), 12.0)
		if _phase_timer < 6.5:
			var u_dn := clampf(_phase_timer / 6.5, 0.0, 1.0)
			_sling_len = lerpf(0.0, max_cable, u_dn)
			_update_sling_visual(_sling_len, true)
		elif _phase_timer < 11.0:
			if not _delivery_done_this_sortie:
				_deliver_resupply_cargo()
			_sling_len = max_cable
			_update_sling_visual(_sling_len, false)
		elif _phase_timer < 19.5:
			var u_up := clampf((_phase_timer - 11.0) / 8.5, 0.0, 1.0)
			_sling_len = lerpf(max_cable, 0.0, u_up)
			_update_sling_visual(_sling_len, false)
		else:
			_sling_len = 0.0
			_update_sling_visual(0.0, false)
	else:
		# [M6] If Commander's EC-225 enters within 35m of DK1 while VN-8618 is parked on PAD_DK1, immediately lift into East hover-sling (+11m)!
		if is_player_heli_occupying_dk1(35.0):
			_use_hover_sling = true
			_rotor_rpm = 1.0
			radio_announced.emit("[KHÔNG QUÂN HẢI QUÂN] VN-8618 cất cánh nhường sàn đáp H DK1/15 cho trực thăng Thủ Trưởng, chuyển sang treo cẩu phía Đông!")
		else:
			# Landed cleanly on DK1 Helipad H (1555, 17.5, 1315)
			global_position = PAD_DK1
			_update_sling_visual(0.0, false)
			var target_rpm := 0.65 if _phase_timer < 17.5 else 1.0
			_rotor_rpm = move_toward(_rotor_rpm, target_rpm, dt * 0.25)
			if _phase_timer >= 4.0 and not _delivery_done_this_sortie:
				_deliver_resupply_cargo()

	if _phase_timer >= UNLOADING_DURATION:
		if not _delivery_done_this_sortie:
			_deliver_resupply_cargo()
		_rotor_rpm = 1.0
		_sling_len = 0.0
		_update_sling_visual(0.0, false)
		_set_phase("return_to_island")


func _deliver_resupply_cargo() -> void:
	_delivery_done_this_sortie = true
	_deliveries_count += 1
	if _dk1_platform != null and is_instance_valid(_dk1_platform) and _dk1_platform.has_method("set_resupply_crates_visible"):
		_dk1_platform.call("set_resupply_crates_visible", true)
	radio_announced.emit("[KHÔNG QUÂN HẢI QUÂN] VN-8618 đã giao an toàn 2 kiện lương thực, rau xanh & thư đất liền tới Nhà Giàn DK1/15!")


func _tick_return_to_island(dt: float) -> void:
	_rotor_rpm = 1.0
	_update_sling_visual(0.0, false)

	# Step 1: Smooth vertical climb off DK1 pad/sling up to safe departure altitude before cruising NW
	if not _return_cleared_dk1:
		global_position.y = move_toward(global_position.y, 48.0, 7.2 * dt)
		var to_isl := Vector2(PAD_TRUONG_SA_SUPPLY.x - global_position.x, PAD_TRUONG_SA_SUPPLY.z - global_position.z)
		_cur_yaw = lerp_angle(_cur_yaw, atan2(-to_isl.x, -to_isl.y), clampf(dt * 2.2, 0.0, 1.0))
		_cur_pitch = lerpf(_cur_pitch, -0.05, clampf(dt * 3.0, 0.0, 1.0))
		_cur_roll = lerpf(_cur_roll, 0.0, clampf(dt * 3.0, 0.0, 1.0))
		if global_position.y >= 47.6:
			_return_cleared_dk1 = true
		return

	# Step 2: Cruise cleanly at Y = 78.0m, speed 36.0 m/s back to Truong Sa Lon supply pad
	var cur_xz := Vector2(global_position.x, global_position.z)
	var dst_xz := Vector2(PAD_TRUONG_SA_SUPPLY.x, PAD_TRUONG_SA_SUPPLY.z)
	var to_xz := dst_xz - cur_xz
	var hdist := to_xz.length()

	var target_pt := Vector3(PAD_TRUONG_SA_SUPPLY.x, CRUISE_RETURN_Y, PAD_TRUONG_SA_SUPPLY.z)
	var diff := target_pt - global_position
	var dist := diff.length()
	var desired_vel := (diff / maxf(dist, 0.001)) * CRUISE_SPEED_MPS
	_vel = _vel.lerp(desired_vel, clampf(dt * 2.6, 0.0, 1.0))
	global_position += _vel * dt

	if hdist > 6.0:
		var target_yaw := atan2(-to_xz.x, -to_xz.y)
		var yaw_err := angle_difference(_cur_yaw, target_yaw)
		_cur_yaw = lerp_angle(_cur_yaw, target_yaw, clampf(dt * 2.6, 0.0, 1.0))
		_cur_roll = lerpf(_cur_roll, clampf(yaw_err * 0.55, -0.24, 0.24), clampf(dt * 2.6, 0.0, 1.0))
	_cur_pitch = lerpf(_cur_pitch, -0.12, clampf(dt * 2.4, 0.0, 1.0))

	if hdist <= 95.0:
		_set_phase("landing_island")


func _tick_landing_island(dt: float) -> void:
	_rotor_rpm = 1.0
	_update_sling_visual(0.0, false)

	var cur_xz := Vector2(global_position.x, global_position.z)
	var dst_xz := Vector2(PAD_TRUONG_SA_SUPPLY.x, PAD_TRUONG_SA_SUPPLY.z)
	var to_xz := dst_xz - cur_xz
	var hdist := to_xz.length()

	if hdist > 4.5:
		var hold_alt := PAD_TRUONG_SA_SUPPLY.y + 16.0
		var target_y := lerpf(hold_alt, CRUISE_RETURN_Y, clampf((hdist - 14.0) / 80.0, 0.0, 1.0))
		var nav_pt := Vector3(PAD_TRUONG_SA_SUPPLY.x, target_y, PAD_TRUONG_SA_SUPPLY.z)
		var diff := nav_pt - global_position
		var dist := diff.length()
		var spd := clampf(hdist * 0.42, 4.0, 26.0)
		var desired_vel := (diff / maxf(dist, 0.001)) * spd
		_vel = _vel.lerp(desired_vel, clampf(dt * 3.5, 0.0, 1.0))
		global_position += _vel * dt

		var target_yaw := atan2(-to_xz.x, -to_xz.y)
		var yaw_err := angle_difference(_cur_yaw, target_yaw)
		_cur_yaw = lerp_angle(_cur_yaw, target_yaw, clampf(dt * 2.8, 0.0, 1.0))
		_cur_roll = lerpf(_cur_roll, clampf(yaw_err * 0.45, -0.20, 0.20), clampf(dt * 3.0, 0.0, 1.0))
		var flare := 0.07 if hdist < 28.0 else -0.07
		_cur_pitch = lerpf(_cur_pitch, flare, clampf(dt * 2.8, 0.0, 1.0))
	else:
		_vel = Vector3.ZERO
		global_position.x = move_toward(global_position.x, PAD_TRUONG_SA_SUPPLY.x, 4.0 * dt)
		global_position.z = move_toward(global_position.z, PAD_TRUONG_SA_SUPPLY.z, 4.0 * dt)
		var descent_rate := 4.4 if absf(global_position.y - PAD_TRUONG_SA_SUPPLY.y) > 4.0 else 2.0
		global_position.y = move_toward(global_position.y, PAD_TRUONG_SA_SUPPLY.y, descent_rate * dt)
		_cur_yaw = lerp_angle(_cur_yaw, PARKED_YAW_ISLAND, clampf(dt * 3.2, 0.0, 1.0))
		_cur_pitch = lerpf(_cur_pitch, 0.0, clampf(dt * 4.2, 0.0, 1.0))
		_cur_roll = lerpf(_cur_roll, 0.0, clampf(dt * 4.2, 0.0, 1.0))

		if hdist <= 0.65 and absf(global_position.y - PAD_TRUONG_SA_SUPPLY.y) <= 0.25:
			global_position = PAD_TRUONG_SA_SUPPLY
			_cur_yaw = PARKED_YAW_ISLAND
			_cur_pitch = 0.0
			_cur_roll = 0.0
			radio_announced.emit("[KHÔNG QUÂN HẢI QUÂN] Trực thăng VN-8618 đã hạ cánh an toàn tại Sân đỗ Tiếp tế Trường Sa!")
			_set_phase("parked_island")


func _apply_pose() -> void:
	if _hull_root != null:
		_hull_root.rotation_order = EULER_ORDER_YXZ
		_hull_root.rotation = Vector3(_cur_pitch, _cur_yaw, _cur_roll)


func _update_sling_visual(cable_len: float, show_cargo: bool) -> void:
	if _sling_root == null:
		return
	var active := cable_len > 0.12
	_sling_root.visible = active
	if not active:
		return
	_sling_root.global_basis = Basis.IDENTITY
	if _sling_cable != null:
		_sling_cable.scale = Vector3(1.0, cable_len, 1.0)
		_sling_cable.position = Vector3(0.0, -cable_len * 0.5, 0.0)
	if _sling_hook != null:
		_sling_hook.position = Vector3(0.0, -cable_len - 0.14, 0.0)
	if _sling_cargo_node != null:
		_sling_cargo_node.visible = show_cargo
		_sling_cargo_node.position = Vector3(0.0, -cable_len - 0.50, 0.0)
		_sling_cargo_node.rotation.y = sin(_anim_t * 0.9) * 0.08


func _update_rotors_lights_and_audio(dt: float) -> void:
	if _rotor_rpm > 0.005:
		var main_spin := lerpf(0.0, 24.5, _rotor_rpm) * dt
		var tail_spin := lerpf(0.0, 62.0, _rotor_rpm) * dt
		if _main_rotor != null:
			_main_rotor.rotation.y = wrapf(_main_rotor.rotation.y + main_spin, -PI, PI)
		if _tail_rotor != null:
			_tail_rotor.rotation.x = wrapf(_tail_rotor.rotation.x + tail_spin, -PI, PI)

	if _rotor_blur_disc != null:
		var show_blur := (_rotor_rpm >= 0.45)
		_rotor_blur_disc.visible = show_blur
		if show_blur and _rotor_blur_mat != null:
			var blur_alpha := clampf((_rotor_rpm - 0.45) * 0.42, 0.0, 0.24)
			_rotor_blur_mat.albedo_color = Color(0.16, 0.19, 0.22, blur_alpha)

	var lights_on := (_phase != "parked_island") or (_rotor_rpm > 0.05)
	if _nav_lamps_root != null:
		_nav_lamps_root.visible = lights_on
	if _strobe_mat != null:
		var cyc := fposmod(_anim_t, 1.20)
		var flash := 1.0 if (lights_on and (cyc < 0.08 or (cyc > 0.14 and cyc < 0.22))) else 0.0
		_strobe_mat.emission_energy_multiplier = 0.20 + flash * 6.5
	if _beacon_mat != null:
		var bp := (0.5 + 0.5 * sin(_anim_t * TAU * 1.45)) if lights_on else 0.0
		_beacon_mat.emission_energy_multiplier = 0.25 + bp * bp * 4.8

	# 3D Spatial Rotor Audio (max_distance = 360m, skipped headless, muted underwater/indoors)
	if _rotor_audio_3d != null and is_instance_valid(_rotor_audio_3d) and not _is_headless:
		var cam := get_viewport().get_camera_3d()
		var underwater := (cam != null and cam.global_position.y < -1.2)
		var in_interior := (_interior_mgr != null and _interior_mgr.has_method("is_in_interior") and bool(_interior_mgr.call("is_in_interior")))
		if underwater or in_interior or _rotor_rpm < 0.04:
			_rotor_audio_3d.volume_db = lerpf(_rotor_audio_3d.volume_db, -68.0, clampf(dt * 6.0, 0.0, 1.0))
		else:
			var target_db := clampf(-24.0 + _rotor_rpm * 15.5, -45.0, -7.5)
			_rotor_audio_3d.volume_db = lerpf(_rotor_audio_3d.volume_db, target_db, clampf(dt * 4.5, 0.0, 1.0))
			_rotor_audio_3d.pitch_scale = clampf(0.55 + _rotor_rpm * 0.68, 0.50, 1.30)


# ==============================================================================
# VISUAL ASSEMBLY (EC225_Heli.glb + VN-8618 Naval Blue/White/Crimson Livery + Sling)
# ==============================================================================
func _init_livery_materials() -> void:
	_mat_navy = StandardMaterial3D.new()
	_mat_navy.albedo_color = Color(0.08, 0.17, 0.34)
	_mat_navy.roughness = 0.74
	_mat_navy.metallic_specular = 0.22

	_mat_white = StandardMaterial3D.new()
	_mat_white.albedo_color = Color(0.90, 0.92, 0.94)
	_mat_white.roughness = 0.76
	_mat_white.metallic_specular = 0.22

	_mat_crimson = StandardMaterial3D.new()
	_mat_crimson.albedo_color = Color(0.76, 0.12, 0.14)
	_mat_crimson.roughness = 0.74
	_mat_crimson.metallic_specular = 0.22

	_mat_dark = StandardMaterial3D.new()
	_mat_dark.albedo_color = Color(0.14, 0.15, 0.17)
	_mat_dark.roughness = 0.80
	_mat_dark.metallic_specular = 0.20

	_mat_glass = StandardMaterial3D.new()
	_mat_glass.albedo_color = Color(0.07, 0.15, 0.23, 0.78)
	_mat_glass.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	_mat_glass.roughness = 0.16
	_mat_glass.metallic = 0.12
	_mat_glass.metallic_specular = 0.42


func _build_visuals() -> void:
	_hull_root = Node3D.new()
	_hull_root.name = "VN8618HullRoot"
	add_child(_hull_root)

	# Gentle hull collider active ONLY while parked at Island supply pad (disabled when airborne!)
	var body := StaticBody3D.new()
	body.name = "VN8618ParkedCollider"
	body.collision_layer = 1
	body.collision_mask = 0
	body.position = Vector3(0.0, 1.8, 0.2)
	var col := CollisionShape3D.new()
	var shp := BoxShape3D.new()
	shp.size = Vector3(2.8, 3.0, 9.0)
	col.shape = shp
	body.add_child(col)
	_hull_root.add_child(body)
	_parked_col = col

	var loaded := false
	var res_path := "res://assets/models/EC225_Heli.glb"
	if ResourceLoader.exists(res_path):
		var packed := load(res_path) as PackedScene
		if packed != null:
			var inst := packed.instantiate() as Node3D
			if inst != null:
				inst.name = "EC225_VN8618_Model"
				_hull_root.add_child(inst)
				_apply_naval_transport_livery(inst)
				_main_rotor = _find_node_by_name(inst, "MainRotorHub")
				_tail_rotor = _find_node_by_name(inst, "TailRotorHub")
				if _main_rotor != null:
					_main_rotor.set_meta("no_batch", true)
				if _tail_rotor != null:
					_tail_rotor.set_meta("no_batch", true)
				WorldBuilderUtils.batch_static_meshes(inst)
				loaded = true

	if not loaded:
		_build_fallback_transport_heli(_hull_root)

	if _main_rotor == null:
		_main_rotor = _build_procedural_main_rotor(_hull_root, Vector3(0.0, 4.25, -0.65))
	if _tail_rotor == null:
		_tail_rotor = _build_procedural_tail_rotor(_hull_root, Vector3(-0.28, 3.65, 9.05))

	# Batched 1-DC Naval Transport Crimson/White Livery Stripes along fuselage sides
	_build_batched_transport_stripes(_hull_root)

	# Crisp "VN-8618" side tail/fuselage markings (culled cleanly > 70m!)
	for sx: float in [-1.0, 1.0]:
		var lbl := Label3D.new()
		lbl.text = "VN-8618"
		lbl.position = Vector3(sx * 1.28, 1.92, -1.65)
		lbl.rotation.y = PI * 0.5 if sx > 0.0 else -PI * 0.5
		lbl.font_size = 56
		lbl.pixel_size = 0.0048
		lbl.outline_size = 4
		lbl.modulate = Color(0.96, 0.97, 0.99)
		lbl.outline_modulate = Color(0.08, 0.16, 0.32)
		lbl.shaded = false
		lbl.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		lbl.visibility_range_end = 70.0
		lbl.visibility_range_end_margin = 10.0
		lbl.visibility_range_fade_mode = GeometryInstance3D.VISIBILITY_RANGE_FADE_SELF
		_hull_root.add_child(lbl)

	# Translucent main rotor blur disc (hidden whenever RPM < 0.45 -> 0 DC parked, render_priority = 2 above ocean!)
	_rotor_blur_mat = StandardMaterial3D.new()
	_rotor_blur_mat.albedo_color = Color(0.16, 0.19, 0.22, 0.0)
	_rotor_blur_mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	_rotor_blur_mat.cull_mode = BaseMaterial3D.CULL_DISABLED
	_rotor_blur_mat.roughness = 0.44
	_rotor_blur_mat.render_priority = 2
	_rotor_blur_disc = MeshInstance3D.new()
	_rotor_blur_disc.name = "VN8618RotorBlurDisc"
	var cm := CylinderMesh.new()
	cm.top_radius = 7.50
	cm.bottom_radius = 7.50
	cm.height = 0.04
	cm.radial_segments = 24
	cm.material = _rotor_blur_mat
	_rotor_blur_disc.mesh = cm
	_rotor_blur_disc.position = Vector3(0.0, 4.26, -0.65)
	_rotor_blur_disc.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	_rotor_blur_disc.visible = false
	_hull_root.add_child(_rotor_blur_disc)

	# Emissive aviation nav lights + tail strobe (0 dynamic lights!)
	_strobe_mat = StandardMaterial3D.new()
	_strobe_mat.albedo_color = Color(1.0, 0.98, 0.92)
	_strobe_mat.emission_enabled = true
	_strobe_mat.emission = Color(1.0, 0.98, 0.90)
	_strobe_mat.emission_energy_multiplier = 0.20

	_beacon_mat = StandardMaterial3D.new()
	_beacon_mat.albedo_color = Color(1.0, 0.16, 0.10)
	_beacon_mat.emission_enabled = true
	_beacon_mat.emission = Color(1.0, 0.18, 0.10)
	_beacon_mat.emission_energy_multiplier = 0.25

	_nav_lamps_root = Node3D.new()
	_nav_lamps_root.name = "VN8618NavLamps"
	_nav_lamps_root.visible = false
	_hull_root.add_child(_nav_lamps_root)
	_add_nav_lamp(_nav_lamps_root, Vector3(-1.82, 1.06, -0.25), 0.11, WorldBuilderUtils.get_mat("beacon_red"))
	_add_nav_lamp(_nav_lamps_root, Vector3( 1.82, 1.06, -0.25), 0.11, WorldBuilderUtils.get_mat("beacon_green"))
	_add_nav_lamp(_nav_lamps_root, Vector3( 0.0,  4.48,  9.35), 0.13, _strobe_mat)
	_add_nav_lamp(_nav_lamps_root, Vector3( 0.0,  3.62,  2.25), 0.12, _beacon_mat)

	# Belly Winch Cable & Slung Naval Resupply Cargo Pallet (for hover-sling delivery when DK1 pad occupied!)
	_build_cargo_sling_rig(_hull_root)


func _build_cargo_sling_rig(parent: Node3D) -> void:
	# Starboard external naval cargo winch hoist boom (+X = +1.95m -> drops cable cleanly at DK1 local x = +12.95m,
	# 100% clear East of Helipad edge x=+11.0 and safety net lip x=+12.03, straight onto East working deck!)
	var st_boom := SurfaceTool.new()
	st_boom.begin(Mesh.PRIMITIVE_TRIANGLES)
	var c_boom_steel := Color(0.24, 0.30, 0.38)
	var c_winch_y := Color(0.88, 0.68, 0.16)
	# Upper horizontal davit arm extending from cabin roof (+1.05 -> +2.02)
	_append_colored_box(st_boom, Transform3D(Basis.IDENTITY, Vector3(1.52, 2.20, -0.35)), Vector3(1.00, 0.12, 0.14), c_boom_steel)
	# Diagonal lower brace strut transferring cargo load back into starboard cabin frame
	_append_colored_box(st_boom, Transform3D(Basis(Vector3.BACK, 0.68), Vector3(1.46, 1.84, -0.35)), Vector3(0.98, 0.09, 0.10), c_boom_steel)
	# Yellow naval winch motor housing + tip pulley sheave at WINCH_BOOM_TIP_LOCAL
	_append_colored_box(st_boom, Transform3D(Basis.IDENTITY, Vector3(1.42, 2.34, -0.35)), Vector3(0.38, 0.24, 0.32), c_winch_y)
	_append_colored_box(st_boom, Transform3D(Basis.IDENTITY, Vector3(1.95, 2.12, -0.35)), Vector3(0.18, 0.18, 0.18), c_winch_y)
	var boom_mat := StandardMaterial3D.new()
	boom_mat.vertex_color_use_as_albedo = true
	boom_mat.roughness = 0.72
	boom_mat.metallic = 0.18
	boom_mat.metallic_specular = 0.24
	var boom_mesh := st_boom.commit()
	if boom_mesh != null and boom_mesh.get_surface_count() > 0:
		boom_mesh.surface_set_material(0, boom_mat)
	var boom_mi := MeshInstance3D.new()
	boom_mi.name = "VN8618StarboardWinchBoom"
	boom_mi.mesh = boom_mesh
	boom_mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	parent.add_child(boom_mi)

	_sling_root = Node3D.new()
	_sling_root.name = "VN8618CargoSlingRig"
	_sling_root.position = WINCH_BOOM_TIP_LOCAL
	_sling_root.visible = false
	parent.add_child(_sling_root)

	var m_steel := WorldBuilderUtils.get_mat("stainless")
	var cable_mesh := CylinderMesh.new()
	cable_mesh.top_radius = 0.028
	cable_mesh.bottom_radius = 0.028
	cable_mesh.height = 1.0
	cable_mesh.radial_segments = 6
	cable_mesh.material = m_steel
	_sling_cable = MeshInstance3D.new()
	_sling_cable.name = "SlingCable"
	_sling_cable.mesh = cable_mesh
	_sling_cable.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	_sling_root.add_child(_sling_cable)

	var hook_mesh := BoxMesh.new()
	hook_mesh.size = Vector3(0.22, 0.24, 0.22)
	hook_mesh.material = WorldBuilderUtils.get_mat("yellow_paint")
	_sling_hook = MeshInstance3D.new()
	_sling_hook.name = "SlingHookBlock"
	_sling_hook.mesh = hook_mesh
	_sling_hook.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	_sling_root.add_child(_sling_hook)

	_sling_cargo_node = Node3D.new()
	_sling_cargo_node.name = "SlungCargoPallet"
	_sling_root.add_child(_sling_cargo_node)

	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var c_pallet := Color(0.56, 0.40, 0.22)
	var c_olive := Color(0.24, 0.36, 0.22)
	var c_navy := Color(0.14, 0.30, 0.54)
	var c_strap := Color(0.92, 0.72, 0.16)
	# Compact 1.06m-wide naval airdrop pallet (spans DK1 local x in [12.42..13.48], cleanly clear of net 12.03 & rail 13.78!)
	_append_colored_box(st, Transform3D(Basis.IDENTITY, Vector3(0.0, -0.28, 0.0)), Vector3(1.06, 0.12, 1.62), c_pallet)
	_append_colored_box(st, Transform3D(Basis.IDENTITY, Vector3(0.0, 0.08, -0.38)), Vector3(0.94, 0.62, 0.70), c_olive)
	_append_colored_box(st, Transform3D(Basis.IDENTITY, Vector3(0.0, 0.05,  0.38)), Vector3(0.92, 0.58, 0.68), c_navy)
	_append_colored_box(st, Transform3D(Basis.IDENTITY, Vector3(0.0, 0.08, -0.38)), Vector3(0.98, 0.66, 0.07), c_strap)
	_append_colored_box(st, Transform3D(Basis.IDENTITY, Vector3(0.0, 0.05,  0.38)), Vector3(0.96, 0.62, 0.07), c_strap)

	var mat := StandardMaterial3D.new()
	mat.vertex_color_use_as_albedo = true
	mat.roughness = 0.78
	mat.metallic_specular = 0.20
	var mesh := st.commit()
	if mesh != null and mesh.get_surface_count() > 0:
		mesh.surface_set_material(0, mat)
	var cmi := MeshInstance3D.new()
	cmi.name = "SlungCargoPalletMesh"
	cmi.mesh = mesh
	cmi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	_sling_cargo_node.add_child(cmi)


func _build_batched_transport_stripes(parent: Node3D) -> void:
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var c_crimson := Color(0.76, 0.12, 0.14)
	var c_white := Color(0.92, 0.94, 0.96)
	for sx: float in [-1.0, 1.0]:
		_append_colored_box(st, Transform3D(Basis.IDENTITY, Vector3(sx * 1.24, 1.48, -0.60)), Vector3(0.04, 0.24, 6.20), c_crimson)
		_append_colored_box(st, Transform3D(Basis.IDENTITY, Vector3(sx * 1.24, 1.72, -0.60)), Vector3(0.04, 0.16, 5.80), c_white)
	var mat := StandardMaterial3D.new()
	mat.vertex_color_use_as_albedo = true
	mat.roughness = 0.74
	mat.metallic_specular = 0.22
	var mesh := st.commit()
	if mesh != null and mesh.get_surface_count() > 0:
		mesh.surface_set_material(0, mat)
	var mi := MeshInstance3D.new()
	mi.name = "VN8618NavalStripes"
	mi.mesh = mesh
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	mi.visibility_range_end = 140.0
	mi.visibility_range_end_margin = 16.0
	mi.visibility_range_fade_mode = GeometryInstance3D.VISIBILITY_RANGE_FADE_SELF
	parent.add_child(mi)


func _append_colored_box(st: SurfaceTool, xform: Transform3D, sz: Vector3, col: Color) -> void:
	var bm := BoxMesh.new()
	bm.size = sz
	var arrs := bm.get_mesh_arrays()
	var verts := arrs[Mesh.ARRAY_VERTEX] as PackedVector3Array
	var nrms := arrs[Mesh.ARRAY_NORMAL] as PackedVector3Array
	var idxs := arrs[Mesh.ARRAY_INDEX] as PackedInt32Array
	var n_basis := xform.basis.inverse().transposed()
	for k in range(idxs.size()):
		var vi := idxs[k]
		st.set_color(col)
		st.set_normal((n_basis * nrms[vi]).normalized())
		st.add_vertex(xform * verts[vi])


func _apply_naval_transport_livery(root_node: Node) -> void:
	var stack: Array[Node] = [root_node]
	while not stack.is_empty():
		var n: Node = stack.pop_back()
		if n is MeshInstance3D:
			var mi := n as MeshInstance3D
			mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
			var aabb := mi.get_aabb()
			var max_dim := maxf(aabb.size.x, maxf(aabb.size.y, aabb.size.z))
			if max_dim < 1.6:
				mi.visibility_range_end = 135.0 if max_dim >= 0.65 else 85.0
				mi.visibility_range_end_margin = 14.0
				mi.visibility_range_fade_mode = GeometryInstance3D.VISIBILITY_RANGE_FADE_SELF
			if mi.mesh != null:
				var n_lower := mi.name.to_lower()
				var surf_cnt := mi.mesh.get_surface_count()
				for si in range(surf_cnt):
					var orig_mat := mi.get_active_material(si)
					var m_name := orig_mat.resource_name.to_lower() if orig_mat != null else ""
					var override_mat: Material = _mat_navy
					if n_lower.contains("glass") or n_lower.contains("window") or m_name.contains("glass") or m_name.contains("wind"):
						override_mat = _mat_glass
					elif n_lower.contains("rotor") or n_lower.contains("blade") or n_lower.contains("wheel") or n_lower.contains("tire") or m_name.contains("rubber") or m_name.contains("dark"):
						override_mat = _mat_dark
					elif n_lower.contains("tail") or n_lower.contains("fin") or n_lower.contains("stripe") or m_name.contains("orange") or m_name.contains("red") or m_name.contains("accent"):
						override_mat = _mat_crimson
					elif n_lower.contains("roof") or n_lower.contains("upper") or n_lower.contains("cabin") or m_name.contains("white"):
						override_mat = _mat_white
					elif orig_mat is BaseMaterial3D:
						var bm := orig_mat as BaseMaterial3D
						if bm.transparency != BaseMaterial3D.TRANSPARENCY_DISABLED or bm.albedo_color.a < 0.85:
							override_mat = _mat_glass
						else:
							var c := bm.albedo_color
							var lum := c.r * 0.3 + c.g * 0.59 + c.b * 0.11
							if lum < 0.22:
								override_mat = _mat_dark
							elif c.r > 0.55 and c.g < 0.42 and c.b < 0.35:
								override_mat = _mat_crimson
							elif lum > 0.62:
								override_mat = _mat_white
							else:
								override_mat = _mat_navy
					mi.set_surface_override_material(si, override_mat)
		for c in n.get_children():
			stack.push_back(c)


func _build_fallback_transport_heli(parent: Node3D) -> void:
	WorldBuilderUtils.add_box(parent, Vector3(0.0, 1.85, -1.2), Vector3(2.45, 2.2, 8.6), _mat_white, false, false)
	WorldBuilderUtils.add_box(parent, Vector3(0.0, 1.15, -1.2), Vector3(2.50, 0.72, 8.4), _mat_navy, false, false)
	WorldBuilderUtils.add_box(parent, Vector3(0.0, 2.25,  5.8), Vector3(0.75, 0.85, 6.8), _mat_navy, false, false)
	WorldBuilderUtils.add_box(parent, Vector3(0.0, 3.35,  8.9), Vector3(0.28, 2.4, 1.5), _mat_crimson, false, false)
	WorldBuilderUtils.add_box(parent, Vector3(0.0, 1.92, -5.0), Vector3(2.05, 0.92, 1.3), _mat_glass, false, false)


func _build_procedural_main_rotor(parent: Node3D, pos: Vector3) -> Node3D:
	var mr := Node3D.new()
	mr.name = "MainRotorHub"
	mr.position = pos
	parent.add_child(mr)
	WorldBuilderUtils.add_cylinder(mr, Vector3.ZERO, 0.30, 0.34, 0.30, _mat_dark, false, false, 10)
	for bi in range(5):
		var ang := (float(bi) / 5.0) * TAU
		var bl := WorldBuilderUtils.add_box(mr, Vector3(cos(ang) * 3.6, 0.0, sin(ang) * 3.6), Vector3(7.2, 0.06, 0.38), _mat_dark, false, false)
		bl.rotation.y = -ang
	return mr


func _build_procedural_tail_rotor(parent: Node3D, pos: Vector3) -> Node3D:
	var tr := Node3D.new()
	tr.name = "TailRotorHub"
	tr.position = pos
	parent.add_child(tr)
	WorldBuilderUtils.add_box(tr, Vector3.ZERO, Vector3(0.05, 2.8, 0.18), _mat_dark, false, false)
	WorldBuilderUtils.add_box(tr, Vector3.ZERO, Vector3(0.05, 0.18, 2.8), _mat_dark, false, false)
	return tr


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
	mi.visibility_range_end = 180.0
	mi.visibility_range_end_margin = 20.0
	mi.visibility_range_fade_mode = GeometryInstance3D.VISIBILITY_RANGE_FADE_SELF
	parent.add_child(mi)


func _find_node_by_name(root_node: Node, target: String) -> Node3D:
	var stack: Array[Node] = [root_node]
	while not stack.is_empty():
		var n: Node = stack.pop_back()
		if n is Node3D and n.name == target:
			return n as Node3D
		for c in n.get_children():
			stack.push_back(c)
	return null


# ==============================================================================
# 3D SPATIAL ROTOR AUDIO (max_distance = 360.0m, SKIPPED HEADLESS, 0 LEAKS!)
# ==============================================================================
func _setup_rotor_audio() -> void:
	var stream_to_use: AudioStreamWAV = null
	if _audio_mgr != null:
		var wav_v: Variant = _audio_mgr.get("_wav_heli_rotor")
		if wav_v is AudioStreamWAV:
			stream_to_use = wav_v as AudioStreamWAV
	if stream_to_use == null:
		_local_rotor_wav = _gen_lightweight_rotor_loop(1.0)
		stream_to_use = _local_rotor_wav

	_rotor_audio_3d = AudioStreamPlayer3D.new()
	_rotor_audio_3d.name = "VN8618RotorAudio3D"
	_rotor_audio_3d.stream = stream_to_use
	_rotor_audio_3d.unit_size = 24.0
	_rotor_audio_3d.max_distance = 360.0
	_rotor_audio_3d.volume_db = -68.0
	add_child(_rotor_audio_3d)
	if not _is_headless:
		_rotor_audio_3d.play()


func _gen_lightweight_rotor_loop(duration: float) -> AudioStreamWAV:
	var n := int(duration * float(SAMPLE_RATE))
	var buf := PackedByteArray()
	buf.resize(n * 2)
	var rng := RandomNumberGenerator.new()
	rng.seed = 86185
	var lp := 0.0
	for i in range(n):
		var t := float(i) / float(SAMPLE_RATE)
		var blade_env := pow(0.5 + 0.5 * sin(TAU * 12.5 * t), 2.4)
		var w := rng.randf_range(-1.0, 1.0)
		lp += (w - lp) * (0.045 + blade_env * 0.14)
		var thump := sin(TAU * 48.0 * t) * blade_env * 0.44 + lp * (0.34 + blade_env * 0.54)
		var sample := clampi(int(roundf(clampf(thump * 0.72, -0.9, 0.9) * 32767.0)), -32767, 32767)
		buf[i * 2] = sample & 0xFF
		buf[i * 2 + 1] = (sample >> 8) & 0xFF
	var wav := AudioStreamWAV.new()
	wav.format = AudioStreamWAV.FORMAT_16_BITS
	wav.mix_rate = SAMPLE_RATE
	wav.stereo = false
	wav.data = buf
	wav.loop_mode = AudioStreamWAV.LOOP_FORWARD
	wav.loop_begin = 0
	wav.loop_end = n
	return wav
