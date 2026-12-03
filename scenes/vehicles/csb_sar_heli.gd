extends Node3D
class_name CSBSarHeli

## Vietnam Coast Guard Shipborne SAR Helicopter aboard CSB 8002 · DN-2000 (Metal iOS 60 FPS)
## - Reuses res://assets/models/EC225_Heli.glb (0 new heavy assets) with crisp Coast Guard
##   White-Orange-Navy matte Wave-1 PBR livery, cast_shadow = OFF, 0 outdoor dynamic lights!
## - Full state machine: "parked", "spool_up", "takeoff", "patrol", "rescue_outbound",
##   "rescue_hover", "returning", "landing"
## - Rigidly locks onto moving CSB 8002 helideck transform when parked, orbits live ship during
##   patrol (R=260m, Y=58m), performs offshore fishing boat hoist rescue (cable + basket down to Y=2m),
##   and smoothly tracks & lands back onto the moving aft helideck H pad!

signal status_changed(state: String, label: String)
signal heli_announcement(msg: String)
signal rescue_completed(msg: String)

const DEFAULT_PAD_LOCAL := Vector3(0.0, 4.65, 29.5)
const DEFAULT_RESCUE_XZ := Vector2(-480.0, 140.0)
const PATROL_RADIUS_M: float = 260.0
const PATROL_ALTITUDE_M: float = 58.0
const TAKEOFF_CLIMB_M: float = 18.0
const RESCUE_HOVER_Y: float = 18.0
const RESCUE_BASKET_SEA_Y: float = 2.0
const CRUISE_SPEED_MPS: float = 42.0
const SAMPLE_RATE: int = 22050

var _ship_ref: Node3D = null
var _helideck_pad_local: Vector3 = DEFAULT_PAD_LOCAL
var _game_state: Node = null
var _audio_mgr: Node = null
var _life_events: Node = null
var _interior_mgr: Node = null

var _state: String = "parked"
var _pending_mission: String = "patrol"  # "patrol" or "rescue"
var _state_timer: float = 0.0
var _anim_t: float = 0.0
var _patrol_angle: float = 0.0
var _patrol_report_timer: float = 0.0

var _rescue_target_xz: Vector2 = DEFAULT_RESCUE_XZ
var _rescue_target_label: String = "Tàu cá QNg-918 (-480, 140)"
var _hoist_phase: int = 0  # 0=lowering, 1=holding_at_sea, 2=raising
var _hoist_len: float = 0.0
var _rescue_resolved_this_sortie: bool = false

var _rotor_rpm: float = 0.0
var _cur_yaw: float = 0.0
var _cur_pitch: float = 0.0
var _cur_roll: float = 0.0
var _vel: Vector3 = Vector3.ZERO
var _prev_pad_pos: Vector3 = Vector3.ZERO
var _has_prev_pad_pos: bool = false
var _landing_height_offset: float = 12.0
var _takeoff_height_offset: float = 0.0
var _takeoff_base_yaw: float = 0.0

var _hull_root: Node3D = null
var _main_rotor: Node3D = null
var _tail_rotor: Node3D = null
var _rotor_blur_disc: MeshInstance3D = null
var _rotor_blur_mat: StandardMaterial3D = null
var _nav_lamps_root: Node3D = null
var _strobe_mat: StandardMaterial3D = null
var _beacon_mat: StandardMaterial3D = null
var _searchlight_cone: MeshInstance3D = null
var _searchlight_mat: ShaderMaterial = null
var _hoist_root: Node3D = null
var _hoist_cable: MeshInstance3D = null
var _hoist_basket: Node3D = null

var _rotor_audio_3d: AudioStreamPlayer3D = null
var _local_rotor_wav: AudioStreamWAV = null
var _is_headless: bool = false

var _mat_cg_white: StandardMaterial3D = null
var _mat_cg_orange: StandardMaterial3D = null
var _mat_cg_navy: StandardMaterial3D = null
var _mat_cg_dark: StandardMaterial3D = null
var _mat_cg_glass: StandardMaterial3D = null


func _ready() -> void:
	top_level = true
	_is_headless = (DisplayServer.get_name() == "headless")
	_game_state = get_node_or_null("/root/GameState")
	_audio_mgr = get_node_or_null("/root/AudioManager")
	_life_events = get_node_or_null("/root/IslandLifeEvents")
	_interior_mgr = get_node_or_null("/root/InteriorManager")
	_init_livery_materials()
	_build_visuals()
	_setup_rotor_audio()
	_snap_to_ship_pad()


func _exit_tree() -> void:
	if _rotor_audio_3d != null and is_instance_valid(_rotor_audio_3d):
		_rotor_audio_3d.stop()
		_rotor_audio_3d.stream = null
	_local_rotor_wav = null


func setup(ship_node: Node3D, pad_local: Vector3 = DEFAULT_PAD_LOCAL) -> void:
	_ship_ref = ship_node
	_helideck_pad_local = pad_local
	if _state == "parked" or _state == "spool_up":
		_snap_to_ship_pad()


func set_helideck_pad_local(pad_local: Vector3) -> void:
	_helideck_pad_local = pad_local
	if _state == "parked" or _state == "spool_up":
		_snap_to_ship_pad()


# ==============================================================================
# PUBLIC COMMAND & QUERY API
# ==============================================================================
func command_patrol() -> void:
	_pending_mission = "patrol"
	if _state == "patrol":
		heli_announcement.emit("[KHÔNG QUÂN] Trực thăng SAR CSB 8002 đang bay tuần tra bảo vệ quanh tàu!")
		return
	if _state == "parked":
		_set_state("spool_up")
		heli_announcement.emit("[KHÔNG QUÂN] Trực thăng SAR CSB 8002 khởi động cánh quạt trên sàn đáp — chuẩn bị cất cánh tuần tra!")
	elif _state == "spool_up":
		heli_announcement.emit("[KHÔNG QUÂN] Đã chuyển lệnh cất cánh sang Tuần Tra Quanh Tàu!")
	else:
		_retract_hoist_immediate()
		_init_patrol_angle_from_current_pos()
		_set_state("patrol")
		heli_announcement.emit("[KHÔNG QUÂN] Trực thăng SAR CSB 8002 chuyển sang quỹ đạo tuần tra R=260m quanh tàu!")


func command_rescue(target_xz: Vector2 = DEFAULT_RESCUE_XZ) -> void:
	_pending_mission = "rescue"
	_rescue_resolved_this_sortie = false
	var use_xz := target_xz
	var lbl := "Tàu cá QNg-918 (%.0f, %.0f)" % [target_xz.x, target_xz.y]

	# Use active GPS pin when caller passes the default coordinate and a valid offshore GPS pin is active
	if target_xz.is_equal_approx(DEFAULT_RESCUE_XZ) and _game_state != null and bool(_game_state.get("gps_active")):
		var gpos: Vector3 = _game_state.get("gps_target") as Vector3
		var gp := Vector2(gpos.x, gpos.z)
		if gp.length() > 1.0:
			var ship_xz := _get_ship_xz()
			if gp.distance_to(ship_xz) > 45.0:
				use_xz = gp
				var glbl := str(_game_state.get("gps_label"))
				lbl = glbl if not glbl.is_empty() else ("Tọa độ GPS (%.0f, %.0f)" % [gp.x, gp.y])

	_rescue_target_xz = use_xz
	_rescue_target_label = lbl

	if _state == "parked":
		_set_state("spool_up")
		heli_announcement.emit("[CỨU HỘ] Báo động SAR! Trực thăng CSB 8002 khởi động khẩn cấp đi cứu hộ tại %s!" % _rescue_target_label)
	elif _state == "spool_up":
		heli_announcement.emit("[CỨU HỘ] Đã cập nhật tọa độ cứu hộ khẩn cấp: %s!" % _rescue_target_label)
	else:
		_retract_hoist_immediate()
		_set_state("rescue_outbound")
		heli_announcement.emit("[CỨU HỘ] Trực thăng SAR CSB 8002 đổi hướng bay thẳng tới %s thực hiện cẩu cứu hộ!" % _rescue_target_label)


func command_recall() -> void:
	if _state == "parked":
		heli_announcement.emit("[KHÔNG QUÂN] Trực thăng SAR CSB 8002 hiện đang đậu an toàn trên sàn đáp đuôi tàu.")
		return
	if _state == "spool_up":
		_set_state("parked")
		heli_announcement.emit("[KHÔNG QUÂN] Đã hủy lệnh cất cánh — trực thăng SAR tắt máy tại sàn đáp đuôi tàu.")
		return
	if _state == "returning" or _state == "landing":
		heli_announcement.emit("[KHÔNG QUÂN] Trực thăng SAR CSB 8002 đang tiếp cận sàn đáp đuôi tàu!")
		return
	_retract_hoist_immediate()
	_set_state("returning")
	heli_announcement.emit("[KHÔNG QUÂN] Lệnh thu hồi! Trực thăng SAR CSB 8002 đang bay về hạ cánh trên sàn đáp đuôi tàu.")


func get_state() -> String:
	return _state


func get_status_label() -> String:
	match _state:
		"parked":
			return "Đậu Sàn Đáp"
		"spool_up":
			return "Khởi Động"
		"takeoff":
			return "Đang Cất Cánh"
		"patrol":
			return "Tuần Tra"
		"rescue_outbound":
			return "Bay Cứu Hộ"
		"rescue_hover":
			return "Treo Cẩu SAR"
		"returning":
			return "Đang Về Tàu"
		"landing":
			return "Hạ Cánh Sàn Đáp"
	return "Đậu Sàn Đáp"


func is_airborne() -> bool:
	return _state != "parked" and _state != "spool_up"


func is_taking_off_or_landing() -> bool:
	if _state == "spool_up" or _state == "takeoff" or _state == "landing":
		return true
	if _state == "returning":
		var pad_pos := _get_ship_pad_world_xform().origin
		var hdist := Vector2(global_position.x - pad_pos.x, global_position.z - pad_pos.z).length()
		return hdist < 62.0
	return false


func get_save_state() -> Dictionary:
	return {
		"state": _state,
		"pending_mission": _pending_mission,
		"pos": [global_position.x, global_position.y, global_position.z],
		"yaw": _cur_yaw,
		"patrol_angle": _patrol_angle,
		"rescue_xz": [_rescue_target_xz.x, _rescue_target_xz.y],
	}


func restore_save_state(data: Dictionary) -> void:
	if data.is_empty():
		_set_state("parked")
		_snap_to_ship_pad()
		return
	var saved_state := str(data.get("state", "parked"))
	_pending_mission = str(data.get("pending_mission", "patrol"))
	_patrol_angle = float(data.get("patrol_angle", 0.0))
	var rxz: Variant = data.get("rescue_xz")
	if rxz is Array and (rxz as Array).size() == 2:
		_rescue_target_xz = Vector2(float(rxz[0]), float(rxz[1]))

	if saved_state == "parked" or saved_state == "spool_up" or saved_state == "landing" or saved_state == "takeoff":
		_rotor_rpm = 0.0
		_retract_hoist_immediate()
		_set_state("parked")
		_snap_to_ship_pad()
	else:
		var pv: Variant = data.get("pos")
		if pv is Array and (pv as Array).size() == 3:
			global_position = Vector3(float(pv[0]), maxf(float(pv[1]), 14.0), float(pv[2]))
		_cur_yaw = float(data.get("yaw", 0.0))
		_rotor_rpm = 1.0
		_retract_hoist_immediate()
		_set_state(saved_state if saved_state in ["patrol", "rescue_outbound", "rescue_hover", "returning"] else "patrol")


# ==============================================================================
# FLIGHT STATE MACHINE & KINEMATICS
# ==============================================================================
func _process(delta: float) -> void:
	var dt := minf(delta, 0.05)
	_anim_t += dt
	_state_timer += dt

	match _state:
		"parked":
			_tick_parked(dt)
		"spool_up":
			_tick_spool_up(dt)
		"takeoff":
			_tick_takeoff(dt)
		"patrol":
			_tick_patrol(dt)
		"rescue_outbound":
			_tick_rescue_outbound(dt)
		"rescue_hover":
			_tick_rescue_hover(dt)
		"returning":
			_tick_returning(dt)
		"landing":
			_tick_landing(dt)

	_update_rotors_lights_and_audio(dt)


func _set_state(new_state: String) -> void:
	if _state == new_state:
		return
	_state = new_state
	_state_timer = 0.0
	if new_state == "takeoff":
		var pad_xf := _get_ship_pad_world_xform()
		_takeoff_height_offset = 0.0
		_takeoff_base_yaw = pad_xf.basis.get_euler().y
		_cur_yaw = _takeoff_base_yaw
		_cur_pitch = 0.0
		_cur_roll = 0.0
		global_position = pad_xf.origin
		global_rotation = Vector3(0.0, _cur_yaw, 0.0)
	elif new_state == "patrol":
		_patrol_report_timer = 18.0
	elif new_state == "rescue_hover":
		_hoist_phase = 0
		_hoist_len = 0.0
	elif new_state == "returning":
		_has_prev_pad_pos = false
	elif new_state == "landing":
		var pad_pos := _get_ship_pad_world_xform().origin
		_landing_height_offset = maxf(global_position.y - pad_pos.y, 6.0)
	status_changed.emit(_state, get_status_label())


func _get_ship_pad_world_xform() -> Transform3D:
	if _ship_ref != null and is_instance_valid(_ship_ref):
		return _ship_ref.global_transform * Transform3D(Basis(Vector3.UP, PI), _helideck_pad_local)
	return Transform3D(Basis(Vector3.UP, PI), Vector3(236.5, 4.65, 28.5))


func _get_ship_xz() -> Vector2:
	if _ship_ref != null and is_instance_valid(_ship_ref):
		return Vector2(_ship_ref.global_position.x, _ship_ref.global_position.z)
	return Vector2(236.5, 58.0)


func _snap_to_ship_pad() -> void:
	var pad_xf := _get_ship_pad_world_xform()
	global_transform = pad_xf
	_cur_yaw = pad_xf.basis.get_euler().y
	_cur_pitch = 0.0
	_cur_roll = 0.0
	if _hull_root != null:
		_hull_root.rotation = Vector3.ZERO


func _tick_parked(dt: float) -> void:
	_snap_to_ship_pad()
	_rotor_rpm = move_toward(_rotor_rpm, 0.0, dt * 0.24)
	_vel = Vector3.ZERO
	_update_hoist_visual(0.0)


func _tick_spool_up(dt: float) -> void:
	_snap_to_ship_pad()
	_rotor_rpm = move_toward(_rotor_rpm, 1.0, dt * 0.36)
	_vel = Vector3.ZERO
	if _rotor_rpm >= 0.99 and _state_timer >= 2.8:
		_set_state("takeoff")


func _tick_takeoff(dt: float) -> void:
	_rotor_rpm = 1.0
	var pad_xf := _get_ship_pad_world_xform()
	var ship_vel := _estimate_ship_world_vel()
	global_position += Vector3(ship_vel.x, 0.0, ship_vel.z) * dt
	var climb_rate := 5.6
	_takeoff_height_offset = move_toward(_takeoff_height_offset, TAKEOFF_CLIMB_M, climb_rate * dt)
	var target_pos := pad_xf.origin + Vector3(0.0, _takeoff_height_offset, 0.0)
	global_position = global_position.lerp(target_pos, clampf(dt * 8.0, 0.0, 1.0))

	_cur_yaw = lerp_angle(_cur_yaw, pad_xf.basis.get_euler().y, clampf(dt * 2.5, 0.0, 1.0))
	_cur_pitch = lerpf(_cur_pitch, -0.04, clampf(dt * 3.0, 0.0, 1.0))
	_cur_roll = lerpf(_cur_roll, 0.0, clampf(dt * 3.5, 0.0, 1.0))
	_apply_airborne_pose()

	if _takeoff_height_offset >= TAKEOFF_CLIMB_M - 0.15:
		if _pending_mission == "rescue":
			_set_state("rescue_outbound")
			heli_announcement.emit("[CỨU HỘ] Trực thăng SAR CSB 8002 đã cất cánh khỏi sàn đáp, đang bay nhanh tới %s!" % _rescue_target_label)
		else:
			_init_patrol_angle_from_current_pos()
			_set_state("patrol")
			heli_announcement.emit("[KHÔNG QUÂN] Trực thăng SAR CSB 8002 cất cánh thành công — thiết lập vòng tuần tra R=260m quanh tàu!")


func _init_patrol_angle_from_current_pos() -> void:
	var ship_xz := _get_ship_xz()
	var rel := Vector2(global_position.x - ship_xz.x, global_position.z - ship_xz.y)
	if rel.length_squared() > 9.0:
		_patrol_angle = atan2(rel.y, rel.x)
	else:
		_patrol_angle = _cur_yaw


func _tick_patrol(dt: float) -> void:
	_rotor_rpm = 1.0
	var ship_xz := _get_ship_xz()
	# Angular rate ~ 0.145 rad/s at R=260m (~37.7 m/s smooth naval patrol speed)
	_patrol_angle = wrapf(_patrol_angle - 0.145 * dt, -PI, PI)
	var orbit_target := Vector3(
		ship_xz.x + cos(_patrol_angle) * PATROL_RADIUS_M,
		PATROL_ALTITUDE_M + sin(_anim_t * 0.55) * 1.4,
		ship_xz.y + sin(_patrol_angle) * PATROL_RADIUS_M
	)

	var to_target := orbit_target - global_position
	var dist := to_target.length()
	var desired_speed := clampf(dist * 1.35, 24.0, 48.0)
	var desired_vel := (to_target / maxf(dist, 0.01)) * desired_speed
	_vel = _vel.lerp(desired_vel, clampf(dt * 2.4, 0.0, 1.0))
	global_position += _vel * dt

	var horiz_vel := Vector2(_vel.x, _vel.z)
	if horiz_vel.length() > 1.5:
		var target_yaw := atan2(-horiz_vel.x, -horiz_vel.y)
		var yaw_diff := angle_difference(_cur_yaw, target_yaw)
		_cur_yaw = lerp_angle(_cur_yaw, target_yaw, clampf(dt * 2.8, 0.0, 1.0))
		var bank := clampf(yaw_diff * 0.85 + 0.18, -0.32, 0.34)
		_cur_roll = lerpf(_cur_roll, bank, clampf(dt * 2.5, 0.0, 1.0))
	_cur_pitch = lerpf(_cur_pitch, -0.11, clampf(dt * 2.5, 0.0, 1.0))
	_apply_airborne_pose()

	_patrol_report_timer -= dt
	if _patrol_report_timer <= 0.0:
		_patrol_report_timer = 32.0
		heli_announcement.emit("[RADAR] Trực thăng SAR CSB 8002 báo cáo: Đang bay tuần tra độ cao %.0fm quanh tàu, vùng biển an toàn!" % global_position.y)


func _tick_rescue_outbound(dt: float) -> void:
	_rotor_rpm = 1.0
	var cur_xz := Vector2(global_position.x, global_position.z)
	var to_xz := _rescue_target_xz - cur_xz
	var hdist := to_xz.length()

	var target_y := RESCUE_HOVER_Y if hdist < 95.0 else lerpf(RESCUE_HOVER_Y, 54.0, clampf((hdist - 95.0) / 140.0, 0.0, 1.0))
	var goal_pos := Vector3(_rescue_target_xz.x, target_y, _rescue_target_xz.y)
	var diff := goal_pos - global_position
	var dist := diff.length()
	var spd := clampf(dist * 0.58, 6.0, CRUISE_SPEED_MPS + 6.0)
	if hdist < 40.0:
		spd = clampf(dist * 0.65, 2.5, 16.0)
	var desired_vel := (diff / maxf(dist, 0.001)) * spd
	_vel = _vel.lerp(desired_vel, clampf(dt * 3.0, 0.0, 1.0))
	global_position += _vel * dt

	if hdist > 5.0:
		var target_yaw := atan2(-to_xz.x, -to_xz.y)
		var yaw_err := angle_difference(_cur_yaw, target_yaw)
		_cur_yaw = lerp_angle(_cur_yaw, target_yaw, clampf(dt * 3.0, 0.0, 1.0))
		_cur_roll = lerpf(_cur_roll, clampf(yaw_err * 0.65, -0.28, 0.28), clampf(dt * 3.0, 0.0, 1.0))
	else:
		_cur_roll = lerpf(_cur_roll, 0.0, clampf(dt * 3.2, 0.0, 1.0))

	var fwd_ratio := clampf(Vector2(_vel.x, _vel.z).length() / CRUISE_SPEED_MPS, 0.0, 1.0)
	var flare := 0.08 if hdist < 35.0 else -0.14 * fwd_ratio
	_cur_pitch = lerpf(_cur_pitch, flare, clampf(dt * 2.8, 0.0, 1.0))
	_apply_airborne_pose()

	if hdist < 4.0 and absf(global_position.y - RESCUE_HOVER_Y) < 1.8:
		_set_state("rescue_hover")
		heli_announcement.emit("[CỨU HỘ] Trực thăng SAR CSB 8002 đã tới %s — treo ở độ cao 18m, hạ giỏ cẩu cứu hộ!" % _rescue_target_label)


func _tick_rescue_hover(dt: float) -> void:
	_rotor_rpm = 1.0
	var hover_pos := Vector3(
		_rescue_target_xz.x + sin(_anim_t * 0.9) * 0.35,
		RESCUE_HOVER_Y + sin(_anim_t * 1.4) * 0.28,
		_rescue_target_xz.y + cos(_anim_t * 0.75) * 0.35
	)
	global_position = global_position.lerp(hover_pos, clampf(dt * 4.5, 0.0, 1.0))
	_vel = Vector3.ZERO
	_cur_pitch = lerpf(_cur_pitch, 0.02, clampf(dt * 3.5, 0.0, 1.0))
	_cur_roll = lerpf(_cur_roll, 0.0, clampf(dt * 3.5, 0.0, 1.0))
	_apply_airborne_pose()

	var max_cable := maxf(global_position.y + 1.35 - RESCUE_BASKET_SEA_Y, 10.0)
	if _hoist_phase == 0:
		# Lower hoist cable & orange rescue basket smoothly down to Y = 2.0m above sea
		_hoist_len = move_toward(_hoist_len, max_cable, 4.4 * dt)
		_update_hoist_visual(_hoist_len)
		if _hoist_len >= max_cable - 0.1:
			_hoist_phase = 1
			_state_timer = 0.0
	elif _hoist_phase == 1:
		# Hold rescue basket gently above boat while securing distressed fisherman
		_update_hoist_visual(max_cable + sin(_anim_t * 2.6) * 0.22)
		if _state_timer >= 2.6:
			_hoist_phase = 2
			_state_timer = 0.0
			heli_announcement.emit("[CỨU HỘ] Đã đưa ngư dân lên giỏ cứu hộ an toàn — đang thu dây tời lên khoang trực thăng!")
	else:
		# Reel cable & basket smoothly back up into cabin
		_hoist_len = move_toward(_hoist_len, 0.0, 5.2 * dt)
		_update_hoist_visual(_hoist_len)
		if _hoist_len <= 0.05:
			_update_hoist_visual(0.0)
			_finish_rescue_and_return()


func _finish_rescue_and_return() -> void:
	if not _rescue_resolved_this_sortie:
		_rescue_resolved_this_sortie = true
		_notify_island_life_rescue()
		var msg := "[HOÀN THÀNH] Trực thăng SAR CSB 8002 cứu hộ thành công tại %s! Đang bay về hạ cánh trên sàn đáp đuôi tàu." % _rescue_target_label
		rescue_completed.emit(msg)
		heli_announcement.emit(msg)
	_set_state("returning")


func _notify_island_life_rescue() -> void:
	if _life_events == null:
		_life_events = get_node_or_null("/root/IslandLifeEvents")
	if _life_events == null:
		return
	if _life_events.has_method("resolve_offshore_boat_rescue"):
		# Check parameter type dynamically: supports both Wave-4 String("csb8002") and legacy bool(false) safely!
		var expects_bool := false
		for m in _life_events.get_method_list():
			if str(m.get("name", "")) == "resolve_offshore_boat_rescue":
				var args_v: Variant = m.get("args", [])
				if args_v is Array and not (args_v as Array).is_empty():
					var arg0: Dictionary = (args_v as Array)[0] as Dictionary
					expects_bool = (int(arg0.get("type", TYPE_NIL)) == TYPE_BOOL)
				break
		if expects_bool:
			_life_events.call("resolve_offshore_boat_rescue", false)
		else:
			_life_events.call("resolve_offshore_boat_rescue", "csb8002")


func _tick_returning(dt: float) -> void:
	_rotor_rpm = 1.0
	_update_hoist_visual(0.0)
	var pad_xf := _get_ship_pad_world_xform()
	var pad_pos := pad_xf.origin
	# Read smooth physics-tick ship velocity directly (eliminates 120Hz ProMotion frame-diff jitter!)
	var pad_vel := _estimate_ship_world_vel()
	if pad_vel.length() > 35.0:
		pad_vel = Vector3.ZERO
	_prev_pad_pos = pad_pos
	_has_prev_pad_pos = true

	var hover_goal := pad_pos + Vector3(0.0, 12.0, 0.0)
	var cur_xz := Vector2(global_position.x, global_position.z)
	var goal_xz := Vector2(hover_goal.x, hover_goal.z)
	var to_xz := goal_xz - cur_xz
	var hdist := to_xz.length()

	var cruise_y := lerpf(hover_goal.y, 48.0, clampf((hdist - 35.0) / 145.0, 0.0, 1.0))
	var nav_goal := Vector3(hover_goal.x, cruise_y, hover_goal.z)
	var diff := nav_goal - global_position
	var dist := diff.length()

	# Critically damped approach + live moving helideck velocity feedforward (zero overshoot!)
	var approach_spd := clampf(dist * 1.15, 0.0, CRUISE_SPEED_MPS + 8.0)
	var desired_vel := (diff / maxf(dist, 0.001)) * approach_spd + Vector3(pad_vel.x, 0.0, pad_vel.z) * clampf(1.0 - hdist / 140.0, 0.0, 1.0)
	_vel = _vel.lerp(desired_vel, clampf(dt * 4.5, 0.0, 1.0))
	global_position += _vel * dt
	if hdist < 14.0:
		global_position = global_position.lerp(hover_goal, clampf(dt * 3.5, 0.0, 1.0))

	var pad_yaw := pad_xf.basis.get_euler().y
	if hdist > 18.0:
		var target_yaw := atan2(-to_xz.x, -to_xz.y)
		var yaw_err := angle_difference(_cur_yaw, target_yaw)
		_cur_yaw = lerp_angle(_cur_yaw, target_yaw, clampf(dt * 3.0, 0.0, 1.0))
		_cur_roll = lerpf(_cur_roll, clampf(yaw_err * 0.55, -0.25, 0.25), clampf(dt * 3.0, 0.0, 1.0))
		_cur_pitch = lerpf(_cur_pitch, -0.10, clampf(dt * 2.5, 0.0, 1.0))
	else:
		# Align heading cleanly with aft helideck pad prior to vertical descent
		_cur_yaw = lerp_angle(_cur_yaw, pad_yaw, clampf(dt * 3.6, 0.0, 1.0))
		_cur_roll = lerpf(_cur_roll, 0.0, clampf(dt * 4.0, 0.0, 1.0))
		_cur_pitch = lerpf(_cur_pitch, 0.04, clampf(dt * 3.5, 0.0, 1.0))
	_apply_airborne_pose()

	if hdist < 3.5 and absf(global_position.y - hover_goal.y) < 2.2:
		_set_state("landing")


func _tick_landing(dt: float) -> void:
	_rotor_rpm = 1.0
	_update_hoist_visual(0.0)
	var pad_xf := _get_ship_pad_world_xform()
	var ship_vel := _estimate_ship_world_vel()
	global_position += Vector3(ship_vel.x, 0.0, ship_vel.z) * dt
	var descent_rate := 3.2 if _landing_height_offset > 3.0 else 1.75
	_landing_height_offset = move_toward(_landing_height_offset, 0.0, descent_rate * dt)

	var target_pos := pad_xf.origin + Vector3(0.0, _landing_height_offset, 0.0)
	global_position = global_position.lerp(target_pos, clampf(dt * 8.5, 0.0, 1.0))
	var pad_yaw := pad_xf.basis.get_euler().y
	_cur_yaw = lerp_angle(_cur_yaw, pad_yaw, clampf(dt * 4.5, 0.0, 1.0))
	_cur_pitch = lerpf(_cur_pitch, 0.0, clampf(dt * 4.5, 0.0, 1.0))
	_cur_roll = lerpf(_cur_roll, 0.0, clampf(dt * 4.5, 0.0, 1.0))
	_apply_airborne_pose()

	if _landing_height_offset <= 0.05:
		_snap_to_ship_pad()
		_set_state("parked")
		heli_announcement.emit("[KHÔNG QUÂN] Trực thăng SAR CSB 8002 đã hạ cánh an toàn lên sàn đáp chữ H đuôi tàu!")


func _estimate_ship_world_vel() -> Vector3:
	if _ship_ref != null and is_instance_valid(_ship_ref) and _ship_ref.has_method("get_world_velocity"):
		return _ship_ref.call("get_world_velocity") as Vector3
	return Vector3.ZERO


func _apply_airborne_pose() -> void:
	rotation_order = EULER_ORDER_YXZ
	global_rotation = Vector3(_cur_pitch, _cur_yaw, _cur_roll)
	if _hull_root != null:
		_hull_root.rotation = Vector3.ZERO


func _retract_hoist_immediate() -> void:
	_hoist_len = 0.0
	_hoist_phase = 0
	_update_hoist_visual(0.0)


func _update_hoist_visual(cable_len: float) -> void:
	if _hoist_root == null:
		return
	var active := cable_len > 0.12
	_hoist_root.visible = active
	if not active:
		return
	# Keep hoist hanging straight downward vertically in world space regardless of subtle airframe tilt
	_hoist_root.global_basis = Basis.IDENTITY
	if _hoist_cable != null:
		_hoist_cable.scale = Vector3(1.0, cable_len, 1.0)
		_hoist_cable.position = Vector3(0.0, -cable_len * 0.5, 0.0)
	if _hoist_basket != null:
		_hoist_basket.position = Vector3(0.0, -cable_len - 0.32, 0.0)
		_hoist_basket.rotation.y = sin(_anim_t * 1.1) * 0.18


func _update_rotors_lights_and_audio(dt: float) -> void:
	var main_spin := lerpf(0.0, 25.0, _rotor_rpm) * dt
	var tail_spin := lerpf(0.0, 64.0, _rotor_rpm) * dt
	if _main_rotor != null and _rotor_rpm > 0.005:
		_main_rotor.rotation.y = wrapf(_main_rotor.rotation.y + main_spin, -PI, PI)
	if _tail_rotor != null and _rotor_rpm > 0.005:
		_tail_rotor.rotation.x = wrapf(_tail_rotor.rotation.x + tail_spin, -PI, PI)

	if _rotor_blur_disc != null:
		var show_blur := (_rotor_rpm >= 0.45)
		_rotor_blur_disc.visible = show_blur
		if show_blur and _rotor_blur_mat != null:
			var blur_alpha := clampf((_rotor_rpm - 0.45) * 0.42, 0.0, 0.24)
			_rotor_blur_mat.albedo_color = Color(0.16, 0.19, 0.22, blur_alpha)

	var active_lights := (_state != "parked")
	if _nav_lamps_root != null:
		_nav_lamps_root.visible = active_lights
	if _strobe_mat != null:
		var cyc := fposmod(_anim_t, 1.15)
		var flash := 1.0 if (active_lights and (cyc < 0.08 or (cyc > 0.14 and cyc < 0.22))) else 0.0
		_strobe_mat.emission_energy_multiplier = 0.2 + flash * 6.5
	if _beacon_mat != null:
		var bp := (0.5 + 0.5 * sin(_anim_t * TAU * 1.5)) if active_lights else 0.0
		_beacon_mat.emission_energy_multiplier = 0.25 + bp * bp * 4.8

	# Emissive searchlight cone active during patrol, rescue, and approach (brighter at night/rescue!)
	if _searchlight_cone != null:
		var show_cone := _state in ["patrol", "rescue_outbound", "rescue_hover", "returning"]
		_searchlight_cone.visible = show_cone
		if show_cone and _searchlight_mat != null:
			var nf: float = float(_game_state.get("night_factor")) if _game_state != null else 0.0
			var rescue_boost := 0.14 if (_state == "rescue_hover" or _state == "rescue_outbound") else 0.0
			var a := clampf(0.14 + nf * 0.18 + rescue_boost, 0.12, 0.38)
			_searchlight_mat.set_shader_parameter("beam_color", Color(0.95, 0.98, 1.0, a))

	# 3D Spatial Rotor Audio smoothly modulated by RPM
	if _rotor_audio_3d != null and is_instance_valid(_rotor_audio_3d) and not _is_headless:
		var cam := get_viewport().get_camera_3d()
		var underwater := (cam != null and cam.global_position.y < -1.2)
		var in_other_interior := (_interior_mgr != null and _interior_mgr.has_method("is_in_interior") and bool(_interior_mgr.call("is_in_interior")))
		if underwater or in_other_interior or _rotor_rpm < 0.04:
			_rotor_audio_3d.volume_db = lerpf(_rotor_audio_3d.volume_db, -68.0, clampf(dt * 6.0, 0.0, 1.0))
		else:
			var target_db := clampf(-24.0 + _rotor_rpm * 15.5, -45.0, -7.5)
			_rotor_audio_3d.volume_db = lerpf(_rotor_audio_3d.volume_db, target_db, clampf(dt * 4.5, 0.0, 1.0))
			_rotor_audio_3d.pitch_scale = clampf(0.56 + _rotor_rpm * 0.68, 0.50, 1.32)


# ==============================================================================
# VISUAL ASSEMBLY (EC225_Heli.glb + Coast Guard White-Orange-Navy Livery + Hoist)
# ==============================================================================
func _init_livery_materials() -> void:
	_mat_cg_white = StandardMaterial3D.new()
	_mat_cg_white.albedo_color = Color(0.90, 0.91, 0.92)
	_mat_cg_white.roughness = 0.76
	_mat_cg_white.metallic_specular = 0.22

	_mat_cg_orange = StandardMaterial3D.new()
	_mat_cg_orange.albedo_color = Color(0.92, 0.30, 0.08)
	_mat_cg_orange.roughness = 0.72
	_mat_cg_orange.metallic_specular = 0.22

	_mat_cg_navy = StandardMaterial3D.new()
	_mat_cg_navy.albedo_color = Color(0.09, 0.17, 0.32)
	_mat_cg_navy.roughness = 0.78
	_mat_cg_navy.metallic_specular = 0.20

	_mat_cg_dark = StandardMaterial3D.new()
	_mat_cg_dark.albedo_color = Color(0.14, 0.15, 0.17)
	_mat_cg_dark.roughness = 0.80
	_mat_cg_dark.metallic_specular = 0.20

	_mat_cg_glass = StandardMaterial3D.new()
	_mat_cg_glass.albedo_color = Color(0.07, 0.15, 0.23, 0.78)
	_mat_cg_glass.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	_mat_cg_glass.roughness = 0.14
	_mat_cg_glass.metallic = 0.12
	_mat_cg_glass.metallic_specular = 0.45


func _build_visuals() -> void:
	_hull_root = Node3D.new()
	_hull_root.name = "CSBSarHeliHull"
	add_child(_hull_root)

	var loaded := false
	var res_path := "res://assets/models/EC225_Heli.glb"
	if ResourceLoader.exists(res_path):
		var packed := load(res_path) as PackedScene
		if packed != null:
			var inst := packed.instantiate() as Node3D
			if inst != null:
				inst.name = "EC225_CSB_Model"
				# Slightly compact 0.86x scale fits CSB 8002 18m x 12.5m aft helideck with realistic clearance
				inst.scale = Vector3(0.86, 0.86, 0.86)
				_hull_root.add_child(inst)
				_apply_coast_guard_livery(inst)
				_main_rotor = _find_node_by_name(inst, "MainRotorHub")
				_tail_rotor = _find_node_by_name(inst, "TailRotorHub")
				if _main_rotor != null:
					_main_rotor.set_meta("no_batch", true)
				if _tail_rotor != null:
					_tail_rotor.set_meta("no_batch", true)
				WorldBuilderUtils.batch_static_meshes(inst)
				loaded = true

	if not loaded:
		_build_fallback_cg_heli(_hull_root)

	# Ensure functional spinning rotors even if GLB hierarchy changes
	if _main_rotor == null:
		_main_rotor = _build_procedural_main_rotor(_hull_root, Vector3(0.0, 3.66, -0.56))
	if _tail_rotor == null:
		_tail_rotor = _build_procedural_tail_rotor(_hull_root, Vector3(-0.24, 3.14, 7.78))

	# Batched 1-DC Coast Guard side livery stripes (4 slanted boxes merged into 1 ArrayMesh, culled at 110m!)
	_build_batched_cg_stripes(_hull_root)

	# Crisp "CSB · SAR" side markings (culled tightly at 50m so 0 DC at Naval Port overview!)
	for sx: float in [-1.0, 1.0]:
		var lbl := Label3D.new()
		lbl.text = "CSB · SAR"
		lbl.position = Vector3(sx * 1.12, 1.64, -1.75)
		lbl.rotation.y = PI * 0.5 if sx > 0.0 else -PI * 0.5
		lbl.font_size = 56
		lbl.pixel_size = 0.0046
		lbl.outline_size = 4
		lbl.modulate = Color(0.08, 0.16, 0.32)
		lbl.outline_modulate = Color(0.95, 0.96, 0.98)
		lbl.shaded = false
		lbl.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		lbl.visibility_range_end = 50.0
		lbl.visibility_range_end_margin = 6.0
		lbl.visibility_range_fade_mode = GeometryInstance3D.VISIBILITY_RANGE_FADE_SELF
		_hull_root.add_child(lbl)

	# Translucent main rotor blur disc (hidden whenever RPM < 0.45 -> 0 DC parked; render_priority=2 above ocean!)
	_rotor_blur_mat = StandardMaterial3D.new()
	_rotor_blur_mat.albedo_color = Color(0.16, 0.19, 0.22, 0.0)
	_rotor_blur_mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	_rotor_blur_mat.cull_mode = BaseMaterial3D.CULL_DISABLED
	_rotor_blur_mat.roughness = 0.45
	_rotor_blur_mat.render_priority = 2
	_rotor_blur_disc = MeshInstance3D.new()
	_rotor_blur_disc.name = "SarRotorBlurDisc"
	var cm := CylinderMesh.new()
	cm.top_radius = 6.45
	cm.bottom_radius = 6.45
	cm.height = 0.03
	cm.radial_segments = 24
	cm.material = _rotor_blur_mat
	_rotor_blur_disc.mesh = cm
	_rotor_blur_disc.position = Vector3(0.0, 3.67, -0.56)
	_rotor_blur_disc.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	_rotor_blur_disc.visible = false
	_hull_root.add_child(_rotor_blur_disc)

	# Aviation nav lights & strobes (emissive only, 0 dynamic lights, hidden when parked -> 0 DC parked!)
	_strobe_mat = StandardMaterial3D.new()
	_strobe_mat.albedo_color = Color(1.0, 0.98, 0.92)
	_strobe_mat.emission_enabled = true
	_strobe_mat.emission = Color(1.0, 0.98, 0.90)
	_strobe_mat.emission_energy_multiplier = 0.2

	_beacon_mat = StandardMaterial3D.new()
	_beacon_mat.albedo_color = Color(1.0, 0.20, 0.08)
	_beacon_mat.emission_enabled = true
	_beacon_mat.emission = Color(1.0, 0.22, 0.08)
	_beacon_mat.emission_energy_multiplier = 0.25

	_nav_lamps_root = Node3D.new()
	_nav_lamps_root.name = "SarNavLamps"
	_nav_lamps_root.visible = false
	_hull_root.add_child(_nav_lamps_root)
	_add_nav_lamp(_nav_lamps_root, Vector3(-1.56, 0.92, -0.22), 0.10, WorldBuilderUtils.get_mat("beacon_red"))
	_add_nav_lamp(_nav_lamps_root, Vector3( 1.56, 0.92, -0.22), 0.10, WorldBuilderUtils.get_mat("beacon_green"))
	_add_nav_lamp(_nav_lamps_root, Vector3( 0.0,  3.84,  8.02), 0.12, _strobe_mat)
	_add_nav_lamp(_nav_lamps_root, Vector3( 0.0,  3.12,  1.92), 0.11, _beacon_mat)

	# Emissive Volumetric SAR Searchlight Cone under nose (0 SpotLight, render_priority=2 above ocean!)
	var cone_shader := Shader.new()
	cone_shader.code = """
shader_type spatial;
render_mode blend_add, depth_draw_never, cull_disabled, unshaded;
uniform vec4 beam_color : source_color = vec4(0.95, 0.98, 1.0, 0.22);
void fragment() {
	float along = clamp(1.0 - UV.y, 0.0, 1.0);
	float len_fade = pow(along, 1.5) * smoothstep(0.0, 0.08, UV.y);
	float edge_fade = pow(abs(dot(normalize(NORMAL), normalize(VIEW))), 1.35);
	ALBEDO = beam_color.rgb;
	ALPHA = beam_color.a * len_fade * edge_fade;
}
"""
	_searchlight_mat = ShaderMaterial.new()
	_searchlight_mat.shader = cone_shader
	_searchlight_mat.render_priority = 2
	var scone := CylinderMesh.new()
	scone.top_radius = 0.22
	scone.bottom_radius = 8.2
	scone.height = 46.0
	scone.radial_segments = 16
	scone.rings = 3
	scone.cap_top = false
	scone.cap_bottom = false
	scone.material = _searchlight_mat

	_searchlight_cone = MeshInstance3D.new()
	_searchlight_cone.name = "SarSearchlightCone"
	_searchlight_cone.mesh = scone
	_searchlight_cone.position = Vector3(0.0, -18.5, -14.2)
	_searchlight_cone.rotation.x = 0.44
	_searchlight_cone.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	_searchlight_cone.visible = false
	_hull_root.add_child(_searchlight_cone)

	# 3D Hoist Cable & Orange SAR Rescue Basket mounted to starboard rescue winch
	_hoist_root = Node3D.new()
	_hoist_root.name = "SarHoistRig"
	_hoist_root.position = Vector3(1.12, 1.35, -0.95)
	_hoist_root.visible = false
	_hull_root.add_child(_hoist_root)

	var m_steel := WorldBuilderUtils.get_mat("stainless")
	var cable_mesh := CylinderMesh.new()
	cable_mesh.top_radius = 0.025
	cable_mesh.bottom_radius = 0.025
	cable_mesh.height = 1.0
	cable_mesh.radial_segments = 6
	cable_mesh.material = m_steel
	_hoist_cable = MeshInstance3D.new()
	_hoist_cable.name = "HoistCable"
	_hoist_cable.mesh = cable_mesh
	_hoist_cable.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	_hoist_root.add_child(_hoist_cable)

	_hoist_basket = Node3D.new()
	_hoist_basket.name = "RescueBasket"
	_hoist_root.add_child(_hoist_basket)
	# Bright orange Coast Guard rescue litter/basket with white floatation collar & sling bridle
	WorldBuilderUtils.add_box(_hoist_basket, Vector3(0.0, 0.0, 0.0), Vector3(0.82, 0.12, 1.65), _mat_cg_orange, false, false)
	WorldBuilderUtils.add_box(_hoist_basket, Vector3(-0.39, 0.22, 0.0), Vector3(0.06, 0.36, 1.65), _mat_cg_orange, false, false)
	WorldBuilderUtils.add_box(_hoist_basket, Vector3( 0.39, 0.22, 0.0), Vector3(0.06, 0.36, 1.65), _mat_cg_orange, false, false)
	WorldBuilderUtils.add_box(_hoist_basket, Vector3(0.0, 0.22, -0.80), Vector3(0.82, 0.36, 0.06), _mat_cg_white, false, false)
	WorldBuilderUtils.add_box(_hoist_basket, Vector3(0.0, 0.22,  0.80), Vector3(0.82, 0.36, 0.06), _mat_cg_white, false, false)
	WorldBuilderUtils.add_cylinder(_hoist_basket, Vector3(0.0, 0.56, 0.0), 0.04, 0.42, 0.56, m_steel, false, false, 6)


func _build_batched_cg_stripes(parent: Node3D) -> void:
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var col_orange := Color(0.92, 0.30, 0.08)
	var col_navy := Color(0.09, 0.17, 0.32)
	var rot_b := Basis(Vector3.RIGHT, 0.34)
	for sx: float in [-1.0, 1.0]:
		_append_colored_box(st, Transform3D(rot_b, Vector3(sx * 1.07, 1.48, -0.35)), Vector3(0.04, 0.56, 1.35), col_orange)
		_append_colored_box(st, Transform3D(rot_b, Vector3(sx * 1.07, 1.48, 0.42)), Vector3(0.04, 0.54, 0.38), col_navy)
	var mat := StandardMaterial3D.new()
	mat.vertex_color_use_as_albedo = true
	mat.roughness = 0.74
	mat.metallic_specular = 0.22
	var mesh := st.commit()
	mesh.surface_set_material(0, mat)
	var mi := MeshInstance3D.new()
	mi.name = "CoastGuardSideStripes"
	mi.mesh = mesh
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	mi.visibility_range_end = 110.0
	mi.visibility_range_end_margin = 14.0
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


func _apply_coast_guard_livery(root_node: Node) -> void:
	var stack: Array[Node] = [root_node]
	while not stack.is_empty():
		var n: Node = stack.pop_back()
		if n is MeshInstance3D:
			var mi := n as MeshInstance3D
			mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
			var aabb := mi.get_aabb()
			var max_dim := maxf(aabb.size.x, maxf(aabb.size.y, aabb.size.z))
			if max_dim < 1.6:
				mi.visibility_range_end = 120.0 if max_dim >= 0.65 else 75.0
				mi.visibility_range_end_margin = 14.0
				mi.visibility_range_fade_mode = GeometryInstance3D.VISIBILITY_RANGE_FADE_SELF
			if mi.mesh != null:
				var n_lower := mi.name.to_lower()
				var surf_cnt := mi.mesh.get_surface_count()
				for si in range(surf_cnt):
					var orig_mat := mi.get_active_material(si)
					var m_name := orig_mat.resource_name.to_lower() if orig_mat != null else ""
					var override_mat: Material = _mat_cg_white
					if n_lower.contains("glass") or n_lower.contains("window") or m_name.contains("glass") or m_name.contains("wind"):
						override_mat = _mat_cg_glass
					elif n_lower.contains("rotor") or n_lower.contains("blade") or n_lower.contains("wheel") or n_lower.contains("tire") or m_name.contains("rubber") or m_name.contains("dark"):
						override_mat = _mat_cg_dark
					elif n_lower.contains("tail") or n_lower.contains("fin") or n_lower.contains("stripe") or m_name.contains("orange") or m_name.contains("red") or m_name.contains("accent"):
						override_mat = _mat_cg_orange
					elif n_lower.contains("belly") or n_lower.contains("sponson") or m_name.contains("navy") or m_name.contains("blue"):
						override_mat = _mat_cg_navy
					elif orig_mat is BaseMaterial3D:
						var bm := orig_mat as BaseMaterial3D
						if bm.transparency != BaseMaterial3D.TRANSPARENCY_DISABLED or bm.albedo_color.a < 0.85:
							override_mat = _mat_cg_glass
						else:
							var c := bm.albedo_color
							var lum := c.r * 0.3 + c.g * 0.59 + c.b * 0.11
							if lum < 0.22:
								override_mat = _mat_cg_dark
							elif c.r > 0.55 and c.g < 0.42 and c.b < 0.35:
								override_mat = _mat_cg_orange
							elif c.b > c.r + 0.12 and lum < 0.55:
								override_mat = _mat_cg_navy
							else:
								override_mat = _mat_cg_white
					mi.set_surface_override_material(si, override_mat)
		for c in n.get_children():
			stack.push_back(c)


func _build_fallback_cg_heli(parent: Node3D) -> void:
	WorldBuilderUtils.add_box(parent, Vector3(0.0, 1.58, -1.0), Vector3(2.15, 1.90, 7.4), _mat_cg_white, false, false)
	WorldBuilderUtils.add_box(parent, Vector3(0.0, 0.96, -1.0), Vector3(2.20, 0.60, 7.2), _mat_cg_navy, false, false)
	WorldBuilderUtils.add_box(parent, Vector3(0.0, 1.92,  4.9), Vector3(0.66, 0.72, 5.8), _mat_cg_white, false, false)
	WorldBuilderUtils.add_box(parent, Vector3(0.0, 2.86,  7.6), Vector3(0.24, 2.05, 1.3), _mat_cg_orange, false, false)
	WorldBuilderUtils.add_box(parent, Vector3(0.0, 1.65, -4.4), Vector3(1.82, 0.85, 1.2), _mat_cg_glass, false, false)


func _build_procedural_main_rotor(parent: Node3D, pos: Vector3) -> Node3D:
	var mr := Node3D.new()
	mr.name = "MainRotorHub"
	mr.position = pos
	parent.add_child(mr)
	WorldBuilderUtils.add_cylinder(mr, Vector3.ZERO, 0.28, 0.32, 0.28, _mat_cg_dark, false, false, 10)
	for bi in range(5):
		var ang := (float(bi) / 5.0) * TAU
		var bl := WorldBuilderUtils.add_box(mr, Vector3(cos(ang) * 3.1, 0.0, sin(ang) * 3.1), Vector3(6.2, 0.05, 0.34), _mat_cg_dark, false, false)
		bl.rotation.y = -ang
	return mr


func _build_procedural_tail_rotor(parent: Node3D, pos: Vector3) -> Node3D:
	var tr := Node3D.new()
	tr.name = "TailRotorHub"
	tr.position = pos
	parent.add_child(tr)
	WorldBuilderUtils.add_box(tr, Vector3.ZERO, Vector3(0.05, 2.4, 0.16), _mat_cg_dark, false, false)
	WorldBuilderUtils.add_box(tr, Vector3.ZERO, Vector3(0.05, 0.16, 2.4), _mat_cg_dark, false, false)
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
	mi.visibility_range_end = 90.0
	mi.visibility_range_end_margin = 12.0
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
# 3D SPATIAL ROTOR AUDIO (Reuses AudioManager stream or lightweight PCM, 0 leaks!)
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
	_rotor_audio_3d.name = "CSBSarRotorAudio3D"
	_rotor_audio_3d.stream = stream_to_use
	_rotor_audio_3d.unit_size = 20.0
	_rotor_audio_3d.max_distance = 320.0
	_rotor_audio_3d.volume_db = -68.0
	add_child(_rotor_audio_3d)
	if not _is_headless:
		_rotor_audio_3d.play()


func _gen_lightweight_rotor_loop(duration: float) -> AudioStreamWAV:
	var n := int(duration * float(SAMPLE_RATE))
	var buf := PackedByteArray()
	buf.resize(n * 2)
	var rng := RandomNumberGenerator.new()
	rng.seed = 80021
	var lp := 0.0
	for i in range(n):
		var t := float(i) / float(SAMPLE_RATE)
		var blade_env := pow(0.5 + 0.5 * sin(TAU * 13.0 * t), 2.4)
		var w := rng.randf_range(-1.0, 1.0)
		lp += (w - lp) * (0.045 + blade_env * 0.14)
		var thump := sin(TAU * 52.0 * t) * blade_env * 0.42 + lp * (0.35 + blade_env * 0.55)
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
