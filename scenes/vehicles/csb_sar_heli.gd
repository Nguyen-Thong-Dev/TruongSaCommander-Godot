extends Node3D
class_name CSBSarHeli

## Vietnam Coast Guard Shipborne SAR Helicopter aboard CSB 8002 · DN-2000 (Metal iOS 60 FPS)
## - Built with photorealistic EC225ModelBuilder ("csb_sar", 0.86x scale, < 7 Draw Calls) with Coast Guard
##   White-Orange-Blue matte PBR livery, cast_shadow = OFF, 0 outdoor dynamic lights!
## - Full state machine: "parked", "spool_up", "takeoff", "patrol", "rescue_outbound",
##   "rescue_hover", "returning", "landing"
## - Rigidly locks onto moving CSB 8002 helideck transform (Basis.IDENTITY, nose forward matching bow -Z) when parked,
##   orbits live ship during patrol (R=260m, Y=58m), performs offshore fishing boat hoist rescue (cable + basket down to Y=2m),
##   and smoothly tracks & lands back onto the moving aft helideck H pad!

signal status_changed(state: String, label: String)
signal heli_announcement(msg: String)
signal rescue_completed(msg: String)

const AIRCRAFT_ID: String = "csb_sar"
const CALLSIGN: String = "CSB SAR-01"
const STAND_ID_DECK: String = "BOONG CSB 8002"
const ATC_UPDATE_INTERVAL_SEC: float = 0.50

const DEFAULT_PAD_LOCAL := Vector3(0.0, 4.65, 29.5)
const DEFAULT_RESCUE_XZ := Vector2(-480.0, 140.0)
const PATROL_RADIUS_M: float = 260.0
const PATROL_ALTITUDE_M: float = 58.0
const TAKEOFF_CLIMB_M: float = 5.5
const HOVER_CHECK_HOLD_SEC: float = 1.8
const APPROACH_HOVER_ALT_M: float = 7.0
const APPROACH_BRAKE_DIST_M: float = 320.0
const RESCUE_HOVER_Y: float = 18.0
const RESCUE_BASKET_SEA_Y: float = 2.0
const PATROL_SPEED_MPS: float = 28.0         # 101 km/h coordinated patrol (28-30 m/s, <= 0.31 G)
const CRUISE_SPEED_MPS: float = 40.0         # 144 km/h SAR rescue max (0.24 G accel)
const APPROACH_SPEED_MPS: float = 34.0       # Smooth approach braking from 320m @ 1.8 m/s^2
const APPROACH_DECEL_MPS2: float = 1.80
const SPOOL_UP_DUR_SEC: float = 6.00         # 6.0s S-curve turbine spool-up
const SPOOL_DOWN_DUR_SEC: float = 7.00       # 7.0s S-curve coast-down
const STORM_TOUCHDOWN_LOCK_SEC: float = 14.0
const STORM_TOUCHDOWN_FAILSAFE_SEC: float = 20.0
const SAMPLE_RATE: int = 22050

var _ship_ref: Node3D = null
var _helideck_pad_local: Vector3 = DEFAULT_PAD_LOCAL
var _game_state: Node = null
var _audio_mgr: Node = null
var _life_events: Node = null
var _interior_mgr: Node = null
var _atc_ref: Node = null
var _atc_registered: bool = false
var _atc_telem_accum: float = 0.0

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
var _cur_yaw_rate: float = 0.0
var _cur_pitch: float = 0.0
var _cur_roll: float = 0.0
var _vel: Vector3 = Vector3.ZERO
var _accel: Vector3 = Vector3.ZERO
var _prev_pad_pos: Vector3 = Vector3.ZERO
var _has_prev_pad_pos: bool = false
var _pad_vel: Vector3 = Vector3.ZERO
var _landing_height_offset: float = APPROACH_HOVER_ALT_M
var _takeoff_height_offset: float = 0.0
var _takeoff_sub_phase: int = 0
var _takeoff_hover_t: float = 0.0
var _takeoff_base_yaw: float = 0.0

var _hull_root: Node3D = null
var _hull_collider_data: Dictionary = {}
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

# V14.0.0 Dynamic 25-bone cockpit crew + real hoist swimmer & survivor rigs (0 alloc in _process!)
const CSB_MODEL_SCALE: float = 0.86
const HOIST_RIG_CULL_DIST_SQ: float = 85.0 * 85.0
var _living_ai: Node = null
var _crew_mount: VehicleCrewVisualMount = null
var _hoist_copilot_hidden: bool = false
var _hoist_swimmer_holder: Node3D = null
var _hoist_swimmer_rig: Dictionary = {}
var _hoist_swimmer_built_from_npc: bool = false
var _hoist_npc_retry_accum: float = 0.0
var _hoist_victim_holder: Node3D = null
var _hoist_victim_rig: Dictionary = {}
var _victim_appearance_seed: int = 14001
var _hoist_victim_built_seed: int = -1


func _ready() -> void:
	add_to_group("csb_sar_heli")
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
	_tick_atc_telemetry(ATC_UPDATE_INTERVAL_SEC)


func _exit_tree() -> void:
	_clear_atc_vip_flag()
	_atc_ref = null
	_atc_registered = false
	if _rotor_audio_3d != null and is_instance_valid(_rotor_audio_3d):
		_rotor_audio_3d.stop()
		_rotor_audio_3d.stream = null
	_local_rotor_wav = null
	_ship_ref = null
	_game_state = null
	_audio_mgr = null
	_life_events = null
	_interior_mgr = null
	_hull_root = null
	AircraftColliderUtils.clear_compound_ref(_hull_collider_data)
	_main_rotor = null
	_tail_rotor = null
	_rotor_blur_disc = null
	_rotor_blur_mat = null
	_nav_lamps_root = null
	_strobe_mat = null
	_beacon_mat = null
	_searchlight_cone = null
	_searchlight_mat = null
	_hoist_root = null
	_hoist_cable = null
	_hoist_basket = null
	_mat_cg_white = null
	_mat_cg_orange = null
	_hoist_swimmer_rig.clear()
	_hoist_victim_rig.clear()
	_hoist_swimmer_holder = null
	_hoist_victim_holder = null
	_hoist_swimmer_built_from_npc = false
	_hoist_victim_built_seed = -1
	_hoist_copilot_hidden = false
	_crew_mount = null
	_living_ai = null


func bind_living_ai(living_ai: Node) -> void:
	_living_ai = living_ai
	if _crew_mount != null and is_instance_valid(_crew_mount):
		_crew_mount.bind_living_ai(living_ai)
	if not _hoist_swimmer_built_from_npc and _hoist_swimmer_holder != null and is_instance_valid(_hoist_swimmer_holder):
		_rebuild_hoist_swimmer_rig()


func set_victim_appearance_seed(seed_val: int) -> void:
	var clean_seed: int = absi(seed_val) if seed_val != 0 else 14001
	if clean_seed == _victim_appearance_seed and not _hoist_victim_rig.is_empty():
		return
	_victim_appearance_seed = clean_seed
	if _hoist_victim_holder != null and is_instance_valid(_hoist_victim_holder):
		_rebuild_hoist_victim_rig()


func setup(ship_node: Node3D, pad_local: Vector3 = DEFAULT_PAD_LOCAL) -> void:
	_ship_ref = ship_node
	_helideck_pad_local = pad_local
	if _state == "parked" or _state == "spool_up":
		_snap_to_ship_pad()
	_sync_compound_collider()


func set_helideck_pad_local(pad_local: Vector3) -> void:
	_helideck_pad_local = pad_local
	if _state == "parked" or _state == "spool_up":
		_snap_to_ship_pad()
	_sync_compound_collider()


# ==============================================================================
# PUBLIC COMMAND & QUERY API
# ==============================================================================
func command_patrol() -> void:
	if _is_held_by_commander() and (_state == "parked" or _state == "spool_up"):
		if _state == "spool_up":
			_set_state("parked")
		_clear_atc_vip_flag()
		heli_announcement.emit("[KHÔNG QUÂN] CSB SAR-01 đang ở trạng thái GIỮ CHỜ (HOLD) theo lệnh Thủ trưởng - giữ nguyên trên sàn đáp CSB 8002!")
		return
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
	if _is_held_by_commander() and (_state == "parked" or _state == "spool_up"):
		if _state == "spool_up":
			_set_state("parked")
		_clear_atc_vip_flag()
		heli_announcement.emit("[CỨU HỘ] CSB SAR-01 đang ở trạng thái GIỮ CHỜ (HOLD) theo lệnh Thủ trưởng - giữ nguyên trên sàn đáp CSB 8002!")
		return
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
			return "Đậu Sàn Đáp (HOLD)" if _is_held_by_commander() else "Đậu Sàn Đáp"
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


func get_airspeed_kmh() -> float:
	return (_vel.length() * GameState.MPS_TO_KMH) if is_airborne() else 0.0


func get_airspeed_knots() -> float:
	return get_airspeed_kmh() / 1.852


func trigger_priority_sortie() -> bool:
	if _is_held_by_commander():
		_clear_atc_vip_flag()
		heli_announcement.emit("[KHÔNG QUÂN] CSB SAR-01 đang ở trạng thái GIỮ CHỜ (HOLD) theo lệnh Thủ trưởng - giữ nguyên trên sàn đáp CSB 8002!")
		return false
	if _state == "parked":
		command_patrol()
		return true
	return false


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
	_vel = Vector3.ZERO
	_accel = Vector3.ZERO
	_cur_yaw_rate = 0.0
	_state_timer = 0.0
	_patrol_report_timer = 0.0
	_rescue_resolved_this_sortie = false
	_has_prev_pad_pos = false
	_pad_vel = Vector3.ZERO
	_landing_height_offset = APPROACH_HOVER_ALT_M
	_takeoff_height_offset = 0.0
	_takeoff_sub_phase = 0
	_takeoff_hover_t = 0.0
	_retract_hoist_immediate()

	if data.is_empty():
		_pending_mission = "patrol"
		_patrol_angle = 0.0
		_rescue_target_xz = DEFAULT_RESCUE_XZ
		_rescue_target_label = "Tàu cá QNg-918 (-480, 140)"
		_rotor_rpm = 0.0
		if _rotor_blur_disc != null:
			_rotor_blur_disc.visible = false
		if _nav_lamps_root != null:
			_nav_lamps_root.visible = false
		if _searchlight_cone != null:
			_searchlight_cone.visible = false
		if _rotor_audio_3d != null and is_instance_valid(_rotor_audio_3d):
			_rotor_audio_3d.volume_db = -68.0
			if _rotor_audio_3d.playing:
				_rotor_audio_3d.stop()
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
		if _rotor_blur_disc != null:
			_rotor_blur_disc.visible = false
		if _nav_lamps_root != null:
			_nav_lamps_root.visible = false
		if _searchlight_cone != null:
			_searchlight_cone.visible = false
		if _rotor_audio_3d != null and is_instance_valid(_rotor_audio_3d):
			_rotor_audio_3d.volume_db = -68.0
			if _rotor_audio_3d.playing:
				_rotor_audio_3d.stop()
		_set_state("parked")
		_snap_to_ship_pad()
	else:
		var pv: Variant = data.get("pos")
		if pv is Array and (pv as Array).size() == 3:
			global_position = Vector3(float(pv[0]), maxf(float(pv[1]), 14.0), float(pv[2]))
		_cur_yaw = float(data.get("yaw", 0.0))
		_cur_pitch = 0.0
		_cur_roll = 0.0
		_rotor_rpm = 1.0
		var valid_air := (saved_state == "patrol" or saved_state == "rescue_outbound" or saved_state == "rescue_hover" or saved_state == "returning")
		_set_state(saved_state if valid_air else "patrol")
		_apply_airborne_pose()


# ==============================================================================
# FLIGHT STATE MACHINE & KINEMATICS
# ==============================================================================
func _physics_process(delta: float) -> void:
	var dt := minf(delta, 0.05)
	if dt <= 0.0:
		return
	# Sample real 60 Hz stern helideck velocity (captures ship surge + omega x 29.5m yaw swing + pitch/roll heave!)
	var pad_xf := _get_ship_pad_world_xform()
	var pad_pos := pad_xf.origin
	if _has_prev_pad_pos:
		var raw_vel := (pad_pos - _prev_pad_pos) / dt
		if raw_vel.length_squared() < 120.0 * 120.0:
			var track_gain := 24.0 if (_state == "landing" or _state == "returning" or _state == "takeoff") else 14.0
			_pad_vel = _pad_vel.lerp(raw_vel, clampf(dt * track_gain, 0.0, 1.0))
		else:
			_pad_vel = _estimate_ship_world_vel()
	else:
		_pad_vel = _estimate_ship_world_vel()
		_has_prev_pad_pos = true
	_prev_pad_pos = pad_pos

	if _state == "parked" or _state == "spool_up":
		_snap_to_ship_pad()
	_sync_compound_collider()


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
	_tick_crew_and_hoist_rigs(dt)
	_tick_atc_telemetry(dt)


func _ensure_atc_ref() -> Node:
	if _atc_ref != null and is_instance_valid(_atc_ref):
		return _atc_ref
	_atc_registered = false
	if is_inside_tree():
		var tree := get_tree()
		if tree != null:
			_atc_ref = tree.get_first_node_in_group("airfield_atc_controller")
	return _atc_ref


func _is_held_by_commander() -> bool:
	var atc := _ensure_atc_ref()
	if atc != null and is_instance_valid(atc) and atc.has_method("is_aircraft_held"):
		return bool(atc.call("is_aircraft_held", CALLSIGN))
	return false


func _clear_atc_vip_flag() -> void:
	var atc := _ensure_atc_ref()
	if atc != null and is_instance_valid(atc) and atc.has_method("clear_vip_flag"):
		atc.call("clear_vip_flag", CALLSIGN)


func _tick_atc_telemetry(dt: float) -> void:
	_atc_telem_accum += dt
	if _atc_telem_accum < ATC_UPDATE_INTERVAL_SEC:
		return
	_atc_telem_accum = 0.0
	_ensure_atc_ref()
	if _atc_ref == null or not is_instance_valid(_atc_ref):
		return
	var air := is_airborne()
	var alt_m := maxf(global_position.y, 0.0) if air else 0.0
	var spd_kmh := get_airspeed_kmh()
	var spd_kts := get_airspeed_knots()
	var stand := "AIR" if air else STAND_ID_DECK
	if not _atc_registered:
		_atc_registered = true
		if _atc_ref.has_method("register_ship_helis"):
			_atc_ref.call("register_ship_helis", null, self)
		if _atc_ref.has_method("register_aircraft"):
			_atc_ref.call("register_aircraft", AIRCRAFT_ID, {
				"callsign": CALLSIGN,
				"short_callsign": "CSB SAR",
				"role": "MILITARY",
				"schedule": "HẠM TÀU CSB 8002",
				"mission_vi": "CỨU HỘ SAR BIỂN",
				"stand_id": stand,
				"phase_vi": get_status_label(),
				"pos": global_position,
				"alt_m": alt_m,
				"speed_kmh": spd_kmh,
				"knots": spd_kts,
				"node_ref": self,
			})
	if _atc_ref.has_method("update_aircraft_status"):
		_atc_ref.call("update_aircraft_status", AIRCRAFT_ID, get_status_label(), stand, global_position, alt_m, spd_kts, spd_kmh)


func _set_state(new_state: String) -> void:
	if _state == new_state:
		return
	_state = new_state
	_state_timer = 0.0
	if new_state == "parked":
		_clear_atc_vip_flag()
	elif new_state == "takeoff":
		_clear_atc_vip_flag()
		var pad_xf := _get_ship_pad_world_xform()
		var pad_eul := pad_xf.basis.get_euler(EULER_ORDER_YXZ)
		_takeoff_height_offset = 0.0
		_takeoff_sub_phase = 0
		_takeoff_hover_t = 0.0
		_takeoff_base_yaw = _get_pad_world_yaw(pad_xf)
		_cur_yaw = _takeoff_base_yaw
		_cur_yaw_rate = 0.0
		_cur_pitch = clampf(pad_eul.x, -0.35, 0.35)
		_cur_roll = clampf(pad_eul.z, -0.40, 0.40)
		global_position = pad_xf.origin
		_vel = _pad_vel
		_accel = Vector3.ZERO
		_apply_airborne_pose()
	elif new_state == "patrol":
		_clear_atc_vip_flag()
		_patrol_report_timer = 18.0
	elif new_state == "rescue_outbound":
		_clear_atc_vip_flag()
	elif new_state == "rescue_hover":
		_hoist_phase = 0
		_hoist_len = 0.0
	elif new_state == "returning":
		_has_prev_pad_pos = false
	elif new_state == "landing":
		var pad_pos := _get_ship_pad_world_xform().origin
		_landing_height_offset = maxf(global_position.y - pad_pos.y, 0.40)
	status_changed.emit(_state, get_status_label())
	_sync_compound_collider()


func _get_ship_pad_world_xform() -> Transform3D:
	if _ship_ref != null and is_instance_valid(_ship_ref):
		return _ship_ref.global_transform * Transform3D(Basis.IDENTITY, _helideck_pad_local)
	# Default moored CSB 8002 berth faces South (BERTH_YAW = PI -> local -Z nose faces world +Z)
	return Transform3D(Basis(Vector3.UP, PI), Vector3(236.5, 4.65, 28.5))


func _get_pad_world_yaw(pad_xf: Transform3D) -> float:
	var fwd := -pad_xf.basis.z
	return atan2(-fwd.x, -fwd.z)


func _get_ship_xz() -> Vector2:
	if _ship_ref != null and is_instance_valid(_ship_ref):
		return Vector2(_ship_ref.global_position.x, _ship_ref.global_position.z)
	return Vector2(236.5, 58.0)


func _snap_to_ship_pad() -> void:
	var pad_xf := _get_ship_pad_world_xform()
	global_transform = pad_xf
	_cur_yaw = _get_pad_world_yaw(pad_xf)
	_cur_pitch = 0.0
	_cur_roll = 0.0
	if _hull_root != null:
		_hull_root.rotation = Vector3.ZERO


func _tick_parked(dt: float) -> void:
	_snap_to_ship_pad()
	_rotor_rpm = AviationKinematics.smooth_spool_rpm(_rotor_rpm, 0.0, SPOOL_UP_DUR_SEC, SPOOL_DOWN_DUR_SEC, dt)
	_vel = Vector3.ZERO
	_accel = Vector3.ZERO
	_cur_yaw_rate = 0.0
	_update_hoist_visual(0.0)


func _tick_spool_up(dt: float) -> void:
	_snap_to_ship_pad()
	_rotor_rpm = AviationKinematics.smooth_spool_rpm(_rotor_rpm, 1.0, SPOOL_UP_DUR_SEC, SPOOL_DOWN_DUR_SEC, dt)
	_vel = Vector3.ZERO
	_accel = Vector3.ZERO
	_cur_yaw_rate = 0.0
	if _rotor_rpm >= 0.999:
		_rotor_rpm = 1.0
		if _is_held_by_commander():
			_set_state("parked")
			heli_announcement.emit("[KHÔNG QUÂN] Tạm hoãn cất cánh do lệnh GIỮ CHỜ (HOLD) của Thủ trưởng - giữ CSB SAR-01 trên sàn đáp CSB 8002!")
		else:
			_set_state("takeoff")


func _step_airborne_kinematics(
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

	var yaw_err := angle_difference(_cur_yaw, desired_yaw)
	var h_spd := Vector2(_vel.x, _vel.z).length()
	var omega := 0.0
	if pedal_yaw_only or h_spd < 6.0:
		omega = clampf(yaw_err * 1.9, -0.52, 0.52)
	else:
		omega = AviationKinematics.compute_coordinated_turn_omega(h_spd, yaw_err, deg_to_rad(22.0), 0.50)
	_cur_yaw_rate = lerpf(_cur_yaw_rate, omega, clampf(dt * 6.0, 0.0, 1.0))
	_cur_yaw = wrapf(_cur_yaw + _cur_yaw_rate * dt, -PI, PI)

	var att := AviationKinematics.compute_heli_pitch_roll(_vel, _accel, _cur_yaw, _cur_yaw_rate, cruise_spd)
	_cur_pitch = lerpf(_cur_pitch, att.x, clampf(dt * 3.8, 0.0, 1.0))
	_cur_roll = lerpf(_cur_roll, att.y, clampf(dt * 3.8, 0.0, 1.0))


func _compute_deck_plane_y(pad_xf: Transform3D, world_pos: Vector3) -> float:
	var n := pad_xf.basis.y.normalized()
	if n.y < 0.35:
		return pad_xf.origin.y
	var dx := clampf(world_pos.x - pad_xf.origin.x, -10.0, 10.0)
	var dz := clampf(world_pos.z - pad_xf.origin.z, -11.0, 11.0)
	var plane_y := pad_xf.origin.y - (n.x * dx + n.z * dz) / n.y
	return maxf(plane_y, pad_xf.origin.y - 1.5)


func _tick_takeoff(dt: float) -> void:
	_rotor_rpm = 1.0
	var pad_xf := _get_ship_pad_world_xform()
	var pad_pos := pad_xf.origin
	var pad_yaw := _get_pad_world_yaw(pad_xf)

	if _takeoff_sub_phase == 0:
		# Sub-phase 0: Gentle 1.1 m/s lift to +5.5m IGE hover check (1.8s), tracking real 60 Hz _pad_vel!
		_takeoff_height_offset = move_toward(_takeoff_height_offset, TAKEOFF_CLIMB_M, 1.10 * dt)
		var target_pos := pad_pos + Vector3(0.0, _takeoff_height_offset, 0.0)
		var pos_err := target_pos - global_position
		var rel_des := Vector3(
			clampf(pos_err.x * 2.2, -3.5, 3.5),
			clampf(pos_err.y * 2.4, -1.2, 2.0),
			clampf(pos_err.z * 2.2, -3.5, 3.5)
		)
		var cur_rel := _vel - _pad_vel
		var next_rel := AviationKinematics.step_heli_velocity(cur_rel, rel_des, 2.2, 2.0, 1.8, dt)
		var prev_v := _vel
		_vel = _pad_vel + next_rel
		global_position += _vel * dt
		_accel = _accel.lerp((_vel - prev_v) / maxf(dt, 0.001), clampf(dt * 8.0, 0.0, 1.0))

		# Anti-sink tilted flight-deck plane Y clamp during storm swell liftoff
		var deck_plane_y := _compute_deck_plane_y(pad_xf, global_position)
		global_position.y = maxf(global_position.y, maxf(pad_pos.y, deck_plane_y) + 0.02)

		var deck_match := clampf(1.0 - _takeoff_height_offset / 3.5, 0.0, 1.0)
		var pad_eul := pad_xf.basis.get_euler(EULER_ORDER_YXZ)
		_cur_yaw = lerp_angle(_cur_yaw, pad_yaw, clampf(dt * 2.4, 0.0, 1.0))
		_cur_pitch = lerpf(_cur_pitch, clampf(pad_eul.x, -0.35, 0.35) * deck_match, clampf(dt * 4.2, 0.0, 1.0))
		_cur_roll = lerpf(_cur_roll, clampf(pad_eul.z, -0.40, 0.40) * deck_match, clampf(dt * 4.2, 0.0, 1.0))
		_apply_airborne_pose()

		if _takeoff_height_offset >= TAKEOFF_CLIMB_M - 0.10 and (global_position.y - pad_pos.y) >= TAKEOFF_CLIMB_M - 0.60:
			_takeoff_hover_t += dt
			if _takeoff_hover_t >= HOVER_CHECK_HOLD_SEC:
				_takeoff_sub_phase = 1
				_takeoff_hover_t = 0.0
		return

	# Sub-phase 1: Forward climb 3.2 m/s, 2.4 m/s^2 accel (-6 deg nose-down), clearing CSB 8002 bridge
	var depart_yaw := wrapf(pad_yaw - 0.72, -PI, PI)  # Starboard clear of CSB 8002 superstructure
	var climb_goal_y := PATROL_ALTITUDE_M
	if _pending_mission == "rescue":
		var to_r := Vector2(_rescue_target_xz.x - global_position.x, _rescue_target_xz.y - global_position.z)
		if to_r.length() > 15.0:
			depart_yaw = atan2(-to_r.x, -to_r.y)
		climb_goal_y = maxf(pad_pos.y + 24.0, 32.0) if to_r.length() < 220.0 else 50.0

	var fwd_x := -sin(depart_yaw)
	var fwd_z := -cos(depart_yaw)
	var lift_ramp := clampf(0.55 + Vector2(_vel.x, _vel.z).length() / 16.0, 0.55, 1.0)
	var des_vy := clampf((climb_goal_y - global_position.y) * 0.75, 0.6, 3.20 * lift_ramp)
	var des_hspd := CRUISE_SPEED_MPS if _pending_mission == "rescue" else PATROL_SPEED_MPS
	var desired_vel := Vector3(fwd_x * des_hspd, des_vy, fwd_z * des_hspd)
	_step_airborne_kinematics(desired_vel, 2.4, 1.8, 1.8, depart_yaw, CRUISE_SPEED_MPS, false, dt)

	var deck_plane_y := _compute_deck_plane_y(pad_xf, global_position)
	if Vector2(global_position.x - pad_pos.x, global_position.z - pad_pos.z).length() < 26.0:
		global_position.y = maxf(global_position.y, maxf(pad_pos.y, deck_plane_y) + 2.0)
	_apply_airborne_pose()

	if global_position.y >= climb_goal_y - 1.5:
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
	var ship_vel := _estimate_ship_world_vel()
	# Coordinated naval patrol orbit: R=260m @ 28.0 m/s (~101 km/h, physical bank ~17 deg, <=0.31 G!)
	var omega_orbit := PATROL_SPEED_MPS / PATROL_RADIUS_M
	_patrol_angle = wrapf(_patrol_angle - omega_orbit * dt, -PI, PI)
	var look_ang := _patrol_angle - 0.28
	var orbit_target := Vector3(
		ship_xz.x + cos(look_ang) * PATROL_RADIUS_M,
		PATROL_ALTITUDE_M + sin(_anim_t * 0.55) * 1.4,
		ship_xz.y + sin(look_ang) * PATROL_RADIUS_M
	)

	var to_target := orbit_target - global_position
	var to_h := Vector2(to_target.x, to_target.z)
	var h_dir := to_h / maxf(to_h.length(), 0.001)
	var des_h := h_dir * PATROL_SPEED_MPS + Vector2(ship_vel.x, ship_vel.z) * 0.35
	var des_h_len := des_h.length()
	if des_h_len > CRUISE_SPEED_MPS:
		des_h = (des_h / des_h_len) * CRUISE_SPEED_MPS
	var des_vy := clampf(to_target.y * 0.80, -2.2, 2.6)
	var desired_vel := Vector3(des_h.x, des_vy, des_h.y)
	var horiz_vel := Vector2(_vel.x, _vel.z)
	var target_yaw := atan2(-horiz_vel.x, -horiz_vel.y) if horiz_vel.length() > 3.0 else atan2(-h_dir.x, -h_dir.y)
	_step_airborne_kinematics(desired_vel, 3.05, 2.0, 1.2, target_yaw, PATROL_SPEED_MPS, false, dt)
	_apply_airborne_pose()

	_patrol_report_timer -= dt
	if _patrol_report_timer <= 0.0:
		_patrol_report_timer = 32.0
		heli_announcement.emit("[RADAR] Trực thăng SAR CSB 8002 báo cáo: Đang bay tuần tra độ cao %.0fm quanh tàu, vùng biển an toàn!" % global_position.y)


func _tick_rescue_outbound(dt: float) -> void:
	_rotor_rpm = 1.0
	var to_xz := Vector2(_rescue_target_xz.x - global_position.x, _rescue_target_xz.y - global_position.z)
	var hdist := to_xz.length()
	var dir := to_xz / maxf(hdist, 0.001)

	# Continuous braking profile (40 m/s max, 0.24 G accel, 1.8 m/s^2 decel -> eliminates 40m speed step & 14.7 G spikes!)
	var des_hspd := AviationKinematics.approach_speed_profile(hdist, CRUISE_SPEED_MPS, APPROACH_DECEL_MPS2, 0.0)
	if hdist < 6.0:
		des_hspd = minf(des_hspd, hdist * 0.85)
	var glide_y := minf(RESCUE_HOVER_Y + hdist * 0.14054, 54.0)
	var des_vy := clampf((glide_y - global_position.y) * 0.85, -3.0, 2.6)
	var desired_vel := Vector3(dir.x * des_hspd, des_vy, dir.y * des_hspd)
	var target_yaw := atan2(-dir.x, -dir.y) if hdist > 8.0 else _cur_yaw
	_step_airborne_kinematics(desired_vel, 2.4, 2.0, 1.8, target_yaw, CRUISE_SPEED_MPS, hdist <= 16.0, dt)
	_apply_airborne_pose()

	var h_spd := Vector2(_vel.x, _vel.z).length()
	if hdist < 4.0 and absf(global_position.y - RESCUE_HOVER_Y) < 1.8 and h_spd < 3.0:
		_set_state("rescue_hover")
		heli_announcement.emit("[CỨU HỘ] Trực thăng SAR CSB 8002 đã tới %s — treo ở độ cao 18m, hạ giỏ cẩu cứu hộ!" % _rescue_target_label)


func _tick_rescue_hover(dt: float) -> void:
	_rotor_rpm = 1.0
	var hover_pos := Vector3(
		_rescue_target_xz.x + sin(_anim_t * 0.9) * 0.35,
		RESCUE_HOVER_Y + sin(_anim_t * 1.4) * 0.28,
		_rescue_target_xz.y + cos(_anim_t * 0.75) * 0.35
	)
	var diff := hover_pos - global_position
	var des_vel := Vector3(clampf(diff.x * 1.4, -3.5, 3.5), clampf(diff.y * 1.4, -2.0, 2.0), clampf(diff.z * 1.4, -3.5, 3.5))
	_step_airborne_kinematics(des_vel, 1.8, 1.8, 1.6, _cur_yaw, CRUISE_SPEED_MPS, true, dt)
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
	var pad_yaw := _get_pad_world_yaw(pad_xf)

	# Single clean velocity-integrated approach from 320m (ZERO double integration!) -> +10 deg flare -> 7.0m hover!
	var hover_goal := pad_pos + Vector3(0.0, APPROACH_HOVER_ALT_M, 0.0)
	var to_xz := Vector2(hover_goal.x - global_position.x, hover_goal.z - global_position.z)
	var hdist := to_xz.length()
	var dir := to_xz / maxf(hdist, 0.001)

	var approach_spd := AviationKinematics.approach_speed_profile(hdist, APPROACH_SPEED_MPS, APPROACH_DECEL_MPS2, 0.0)
	if hdist < 6.0:
		approach_spd = minf(approach_spd, hdist * 0.90)
	var ff_w := clampf(1.0 - maxf(hdist - 40.0, 0.0) / 180.0, 0.0, 1.0)
	var glide_y := minf(hover_goal.y + hdist * 0.14054, maxf(pad_pos.y + 46.0, PATROL_ALTITUDE_M))
	var des_vy := clampf((glide_y - global_position.y) * 0.95, -3.2, 2.6) + _pad_vel.y * ff_w
	var desired_vel := Vector3(dir.x * approach_spd + _pad_vel.x * ff_w, des_vy, dir.y * approach_spd + _pad_vel.z * ff_w)

	var target_yaw := pad_yaw
	var pedal_only := true
	if hdist > 24.0:
		target_yaw = atan2(-dir.x, -dir.y)
		pedal_only = false

	# Inside 110m step SHIP-RELATIVE velocity so a hard-turning 37 km/h patrol ship's centripetal stern acceleration never starves closing authority!
	var capture_boost := 1.0 + clampf((_state_timer - 25.0) / 15.0, 0.0, 1.0) * (1.2 if hdist < 40.0 else 0.0)
	if hdist < 110.0:
		var ship_ff := _pad_vel * ff_w
		var cur_rel := _vel - ship_ff
		var rel_des := desired_vel - ship_ff
		var next_rel := AviationKinematics.step_heli_velocity(cur_rel, rel_des, 2.4 * capture_boost, 2.1 * capture_boost, 2.2 * capture_boost, dt)
		var prev_v := _vel
		_vel = ship_ff + next_rel
		global_position += _vel * dt
		_accel = _accel.lerp((_vel - prev_v) / maxf(dt, 0.001), clampf(dt * 8.0, 0.0, 1.0))
		var yaw_err := angle_difference(_cur_yaw, target_yaw)
		var h_spd := Vector2(_vel.x, _vel.z).length()
		var omega := clampf(yaw_err * 1.9, -0.52, 0.52) if (pedal_only or h_spd < 6.0) else AviationKinematics.compute_coordinated_turn_omega(h_spd, yaw_err, deg_to_rad(22.0), 0.50)
		_cur_yaw_rate = lerpf(_cur_yaw_rate, omega, clampf(dt * 6.0, 0.0, 1.0))
		_cur_yaw = wrapf(_cur_yaw + _cur_yaw_rate * dt, -PI, PI)
		var att := AviationKinematics.compute_heli_pitch_roll(_vel, _accel, _cur_yaw, _cur_yaw_rate, APPROACH_SPEED_MPS)
		_cur_pitch = lerpf(_cur_pitch, att.x, clampf(dt * 3.8, 0.0, 1.0))
		_cur_roll = lerpf(_cur_roll, att.y, clampf(dt * 3.8, 0.0, 1.0))
	else:
		_step_airborne_kinematics(desired_vel, 2.4, 2.0, 1.8, target_yaw, APPROACH_SPEED_MPS, pedal_only, dt)

	if hdist < 35.0:
		# Anti-sink flight-deck clearance clamp (+3.5m) above pitching stern & superstructure
		var deck_plane_y := _compute_deck_plane_y(pad_xf, global_position)
		global_position.y = maxf(global_position.y, maxf(pad_pos.y, deck_plane_y) + 3.5)
	_apply_airborne_pose()

	var rel_hspd := Vector2(_vel.x - _pad_vel.x, _vel.z - _pad_vel.z).length()
	var dy_gate := 2.6 if _state_timer >= 25.0 else 1.8
	if hdist < 2.8 and absf(global_position.y - hover_goal.y) < dy_gate and rel_hspd < 2.6:
		_set_state("landing")


func _tick_landing(dt: float) -> void:
	_rotor_rpm = 1.0
	_update_hoist_visual(0.0)
	var pad_xf := _get_ship_pad_world_xform()
	var pad_pos := pad_xf.origin
	var pad_yaw := _get_pad_world_yaw(pad_xf)

	# Engage progressive storm deck capture only after 8.0s so calm/moderate IGE touchdown finishes cleanly at 0.45 m/s!
	var lock_alpha := clampf((_state_timer - 8.0) / maxf(STORM_TOUCHDOWN_LOCK_SEC - 8.0, 1.0), 0.0, 1.0)
	var descent_rate := AviationKinematics.ground_effect_sink_rate(_landing_height_offset, 1.65, 0.90, 0.45)
	if _state_timer >= STORM_TOUCHDOWN_LOCK_SEC:
		descent_rate = maxf(descent_rate, 1.45)
	_landing_height_offset = move_toward(_landing_height_offset, 0.0, descent_rate * dt)

	# Pure single-integration 3D stern lever-arm deck velocity tracking (ZERO double integration!)
	var target_pos := pad_pos + Vector3(0.0, _landing_height_offset, 0.0)
	var pos_err := target_pos - global_position
	var h_gain := lerpf(2.2, 8.5, lock_alpha)
	var v_gain := lerpf(2.4, 9.5, lock_alpha)
	var rel_cap := lerpf(4.5, 18.0, lock_alpha)
	var rel_des := Vector3(pos_err.x * h_gain, pos_err.y * v_gain, pos_err.z * h_gain)
	var rel_len := rel_des.length()
	if rel_len > rel_cap:
		rel_des = (rel_des / rel_len) * rel_cap
	var cur_rel := _vel - _pad_vel
	var lim_h := lerpf(2.0, 12.0, lock_alpha)
	var lim_v := lerpf(1.8, 12.0, lock_alpha)
	var next_rel := AviationKinematics.step_heli_velocity(cur_rel, rel_des, lim_h, lim_h, lim_v, dt)
	var prev_v := _vel
	_vel = _pad_vel + next_rel
	global_position += _vel * dt
	_accel = _accel.lerp((_vel - prev_v) / maxf(dt, 0.001), clampf(dt * 8.0, 0.0, 1.0))

	# Anti-sink flight-deck plane Y clamp (never clips through pitching/rolling CSB 8002 stern deck!)
	var deck_plane_y := _compute_deck_plane_y(pad_xf, global_position)
	global_position.y = maxf(global_position.y, maxf(pad_pos.y, deck_plane_y) + 0.02)

	# Track stern lever-arm pitch/roll smoothly onto moving flight deck
	var deck_match := maxf(clampf(1.0 - maxf(global_position.y - pad_pos.y, 0.0) / 3.5, 0.0, 1.0), lock_alpha * 0.85)
	var pad_eul := pad_xf.basis.get_euler(EULER_ORDER_YXZ)
	_cur_yaw = lerp_angle(_cur_yaw, pad_yaw, clampf(dt * lerpf(3.2, 8.5, lock_alpha), 0.0, 1.0))
	_cur_pitch = lerpf(_cur_pitch, clampf(pad_eul.x, -0.35, 0.35) * deck_match, clampf(dt * 6.5, 0.0, 1.0))
	_cur_roll = lerpf(_cur_roll, clampf(pad_eul.z, -0.40, 0.40) * deck_match, clampf(dt * 6.5, 0.0, 1.0))
	_apply_airborne_pose()

	var final_dy := absf(global_position.y - pad_pos.y)
	var final_hdist := Vector2(global_position.x - pad_pos.x, global_position.z - pad_pos.z).length()
	var calm_ok := (_landing_height_offset <= 0.05 and final_dy <= 0.18 and final_hdist <= 0.45)
	var storm_ok := (_state_timer >= STORM_TOUCHDOWN_LOCK_SEC and _landing_height_offset <= 0.08 and final_dy <= 0.45 and final_hdist <= 1.25)
	var failsafe_ok := (_state_timer >= STORM_TOUCHDOWN_FAILSAFE_SEC and final_hdist <= 4.0)
	if calm_ok or storm_ok or failsafe_ok:
		_vel = Vector3.ZERO
		_accel = Vector3.ZERO
		_snap_to_ship_pad()
		_set_state("parked")
		heli_announcement.emit("[KHÔNG QUÂN] Trực thăng SAR CSB 8002 đã hạ cánh êm ái lên sàn đáp chữ H đuôi tàu!")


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
		_hoist_basket.position = Vector3(0.0, -cable_len - 0.96, 0.0)
		_hoist_basket.rotation.y = sin(_anim_t * 1.1) * 0.18
	if _hoist_swimmer_holder != null and is_instance_valid(_hoist_swimmer_holder):
		_hoist_swimmer_holder.visible = active
	if _hoist_victim_holder != null and is_instance_valid(_hoist_victim_holder):
		var show_vic: bool = active and (_hoist_phase >= 2 or (_hoist_phase == 1 and _state_timer >= 1.25))
		_hoist_victim_holder.visible = show_vic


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

	# Emissive searchlight cone gated strictly on night_factor > 0.25 during patrol, rescue, and approach (0 dynamic lights!)
	if _searchlight_cone != null:
		var nf: float = float(_game_state.get("night_factor")) if _game_state != null else 0.0
		var show_cone := (nf > 0.25) and (_state == "patrol" or _state == "rescue_outbound" or _state == "rescue_hover" or _state == "returning")
		_searchlight_cone.visible = show_cone
		if show_cone and _searchlight_mat != null:
			var rescue_boost := 0.14 if (_state == "rescue_hover" or _state == "rescue_outbound") else 0.0
			var a := clampf(0.14 + nf * 0.18 + rescue_boost, 0.12, 0.38)
			_searchlight_mat.set_shader_parameter("beam_color", Color(0.95, 0.98, 1.0, a))

	# 3D Spatial Rotor Audio smoothly modulated by RPM (stopped when parked/silent!)
	if _rotor_audio_3d != null and is_instance_valid(_rotor_audio_3d) and not _is_headless:
		var cam := get_viewport().get_camera_3d()
		var underwater := (cam != null and cam.global_position.y < -1.2)
		var in_other_interior := (_interior_mgr != null and _interior_mgr.has_method("is_in_interior") and bool(_interior_mgr.call("is_in_interior")))
		if underwater or in_other_interior or _rotor_rpm < 0.04:
			if _rotor_audio_3d.playing:
				_rotor_audio_3d.volume_db = lerpf(_rotor_audio_3d.volume_db, -68.0, clampf(dt * 6.0, 0.0, 1.0))
				if _rotor_audio_3d.volume_db <= -55.0 or (_state == "parked" and _rotor_rpm < 0.01):
					_rotor_audio_3d.volume_db = -68.0
					_rotor_audio_3d.stop()
		else:
			if not _rotor_audio_3d.playing:
				_rotor_audio_3d.volume_db = -52.0
				_rotor_audio_3d.play()
			var target_db := clampf(-24.0 + _rotor_rpm * 15.5, -45.0, -7.5)
			_rotor_audio_3d.volume_db = lerpf(_rotor_audio_3d.volume_db, target_db, clampf(dt * 4.5, 0.0, 1.0))
			_rotor_audio_3d.pitch_scale = clampf(0.56 + _rotor_rpm * 0.68, 0.50, 1.32)


# ==============================================================================
# VISUAL ASSEMBLY (EC225ModelBuilder "csb_sar" @ 0.86x + Coast Guard Hoist)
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


func _sync_compound_collider() -> void:
	if _hull_collider_data.is_empty():
		return
	var enable_col := (_state == "parked" or _state == "spool_up")
	if not enable_col:
		var pad_y := _get_ship_pad_world_xform().origin.y
		enable_col = (global_position.y - pad_y) <= 4.0
	AircraftColliderUtils.set_compound_enabled(_hull_collider_data, enable_col)


func _build_visuals() -> void:
	_hull_root = Node3D.new()
	_hull_root.name = "CSBSarHeliHull"
	add_child(_hull_root)

	# Compound Jolt AnimatableBody3D collider scaled 0.86x for CSB 8002 helideck (cabin, tail boom/fin, sponsons/gear)
	var sc := 0.86
	var box_specs: Array[Dictionary] = [
		{"pos": Vector3(0.0, 1.85 * sc, -1.75 * sc), "size": Vector3(2.45 * sc, 2.75 * sc, 9.60 * sc)},
		{"pos": Vector3(0.0, 2.45 * sc, 6.25 * sc), "size": Vector3(2.40 * sc, 2.70 * sc, 6.80 * sc)},
		{"pos": Vector3(0.0, 0.68 * sc, -0.35 * sc), "size": Vector3(3.70 * sc, 1.32 * sc, 3.20 * sc)},
	]
	_hull_collider_data = AircraftColliderUtils.build_compound_body(_hull_root, "CSBSar_CompoundCollider", box_specs)
	_sync_compound_collider()

	# Photorealistic EC-225 Super Puma in Vietnam Coast Guard SAR livery at 0.86x scale
	# Fits CSB 8002 18m x 12.5m aft helideck with authentic deck clearance (< 7 Draw Calls)!
	var built: Dictionary = EC225ModelBuilder.spawn_ec225(_hull_root, "csb_sar")
	var inst := built.get("root") as Node3D
	if inst != null:
		inst.name = "EC225_CSB_Model"
		inst.scale = Vector3(0.86, 0.86, 0.86)
	_main_rotor = built.get("main_rotor") as Node3D
	_tail_rotor = built.get("tail_rotor") as Node3D

	# Crisp "CSB · SAR" side markings on lower fuselage band strictly below cabin windows (culled tightly at 50m!)
	for sx: float in [-1.0, 1.0]:
		var lbl := Label3D.new()
		lbl.text = "CSB · SAR"
		lbl.position = Vector3(sx * 1.05, 1.24, -1.75)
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
		lbl.visibility_range_fade_mode = GeometryInstance3D.VISIBILITY_RANGE_FADE_DISABLED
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

	# 3D Hoist Cable & Orange SAR Rescue Basket attached directly to starboard rescue hoist pod (0.86x scale!)
	_hoist_root = Node3D.new()
	_hoist_root.name = "SarHoistRig"
	_hoist_root.position = Vector3(1.084, 2.305, -0.989)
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
	_hoist_cable.visibility_range_end = 85.0
	_hoist_cable.visibility_range_fade_mode = GeometryInstance3D.VISIBILITY_RANGE_FADE_DISABLED
	_hoist_root.add_child(_hoist_cable)

	_hoist_basket = Node3D.new()
	_hoist_basket.name = "RescueBasket"
	_hoist_root.add_child(_hoist_basket)
	# Bright orange Coast Guard rescue litter/basket with white floatation collar & 4 open bridle cables
	WorldBuilderUtils.add_box(_hoist_basket, Vector3(0.0, 0.0, 0.0), Vector3(0.82, 0.12, 1.65), _mat_cg_orange, false, false)
	WorldBuilderUtils.add_box(_hoist_basket, Vector3(-0.39, 0.22, 0.0), Vector3(0.06, 0.36, 1.65), _mat_cg_orange, false, false)
	WorldBuilderUtils.add_box(_hoist_basket, Vector3( 0.39, 0.22, 0.0), Vector3(0.06, 0.36, 1.65), _mat_cg_orange, false, false)
	WorldBuilderUtils.add_box(_hoist_basket, Vector3(0.0, 0.22, -0.80), Vector3(0.82, 0.36, 0.06), _mat_cg_white, false, false)
	WorldBuilderUtils.add_box(_hoist_basket, Vector3(0.0, 0.22,  0.80), Vector3(0.82, 0.36, 0.06), _mat_cg_white, false, false)
	# 4 open steel bridle cables (radius=0.015m) from upper corners (+-0.38, 0.36, +-0.66) to hook apex (0, 0.96, 0) (1 DC, 0 chest clip!)
	var bridle_st := SurfaceTool.new()
	bridle_st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var bridle_apex := Vector3(0.0, 0.96, 0.0)
	var bridle_corners: Array[Vector3] = [
		Vector3(-0.38, 0.36, -0.66),
		Vector3( 0.38, 0.36, -0.66),
		Vector3(-0.38, 0.36,  0.66),
		Vector3( 0.38, 0.36,  0.66),
	]
	for ci in range(bridle_corners.size()):
		var p0: Vector3 = bridle_corners[ci]
		var diff_v: Vector3 = bridle_apex - p0
		var seg_len: float = diff_v.length()
		var dir_v: Vector3 = diff_v / maxf(seg_len, 0.001)
		var ref_v: Vector3 = Vector3.RIGHT if absf(dir_v.x) < 0.9 else Vector3.FORWARD
		var x_ax: Vector3 = dir_v.cross(ref_v).normalized()
		var z_ax: Vector3 = x_ax.cross(dir_v).normalized()
		var b_mat := Basis(x_ax, dir_v, z_ax)
		var xform := Transform3D(b_mat, (p0 + bridle_apex) * 0.5)
		var seg_cm := CylinderMesh.new()
		seg_cm.top_radius = 0.015
		seg_cm.bottom_radius = 0.015
		seg_cm.height = seg_len
		seg_cm.radial_segments = 6
		seg_cm.rings = 1
		var arrs := seg_cm.get_mesh_arrays()
		var verts := arrs[Mesh.ARRAY_VERTEX] as PackedVector3Array
		var nrms := arrs[Mesh.ARRAY_NORMAL] as PackedVector3Array
		var uvs := arrs[Mesh.ARRAY_TEX_UV] as PackedVector2Array
		var idxs := arrs[Mesh.ARRAY_INDEX] as PackedInt32Array
		for ki in range(idxs.size()):
			var vi := idxs[ki]
			if uvs.size() > vi:
				bridle_st.set_uv(uvs[vi])
			bridle_st.set_normal((b_mat * nrms[vi]).normalized())
			bridle_st.add_vertex(xform * verts[vi])
	var bridle_mi := MeshInstance3D.new()
	bridle_mi.name = "HoistBridleCables"
	bridle_mi.mesh = bridle_st.commit()
	bridle_mi.material_override = m_steel
	_hoist_basket.add_child(bridle_mi)
	for child in _hoist_basket.get_children():
		if child is MeshInstance3D:
			var bmi := child as MeshInstance3D
			bmi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
			bmi.visibility_range_end = 85.0
			bmi.visibility_range_fade_mode = GeometryInstance3D.VISIBILITY_RANGE_FADE_DISABLED

	# V14.0.0 Real 25-bone Rescue Swimmer (pil_csbsar_2) & Survivor (victim_appearance_seed) on hoist basket
	_hoist_swimmer_holder = Node3D.new()
	_hoist_swimmer_holder.name = "HoistSwimmer25Bone"
	_hoist_swimmer_holder.position = Vector3(0.56, -0.42, 0.04)
	_hoist_swimmer_holder.rotation.y = PI * 0.5
	_hoist_swimmer_holder.scale = Vector3(0.90, 0.90, 0.90)
	_hoist_swimmer_holder.visible = false
	_hoist_swimmer_holder.set_meta("no_batch", true)
	_hoist_basket.add_child(_hoist_swimmer_holder)

	_hoist_victim_holder = Node3D.new()
	_hoist_victim_holder.name = "HoistSurvivor25Bone"
	_hoist_victim_holder.position = Vector3(0.0, 0.08, 0.04)
	_hoist_victim_holder.scale = Vector3(0.84, 0.84, 0.84)
	_hoist_victim_holder.visible = false
	_hoist_victim_holder.set_meta("no_batch", true)
	_hoist_basket.add_child(_hoist_victim_holder)

	_setup_crew_mount()


func _setup_crew_mount() -> void:
	if _hull_root == null or not is_instance_valid(_hull_root):
		return
	var pilot_ids: PackedStringArray = PackedStringArray(["pil_csbsar_1", "pil_csbsar_2"])
	var slot_defs: Array[Dictionary] = []
	for si in range(EC225ModelBuilder.COCKPIT_SEAT_SLOTS.size()):
		var sd: Dictionary = EC225ModelBuilder.COCKPIT_SEAT_SLOTS[si].duplicate()
		sd["npc_id"] = pilot_ids[si] if si < pilot_ids.size() else ""
		sd["pos"] = (sd["pos"] as Vector3) * CSB_MODEL_SCALE
		sd["mount_y_offset"] = float(sd.get("mount_y_offset", 0.0)) * CSB_MODEL_SCALE
		sd["scale"] = float(sd.get("scale", 0.90)) * CSB_MODEL_SCALE
		sd["pose"] = "sit_pilot_stick"
		sd["helmet"] = "heli_helmet"
		sd["force_visible"] = false
		slot_defs.append(sd)
	_crew_mount = VehicleCrewVisualMount.new()
	_crew_mount.name = "CSBSar_CrewMount"
	add_child(_crew_mount)
	_crew_mount.setup_slots(_hull_root, slot_defs)
	if _living_ai != null and is_instance_valid(_living_ai):
		_crew_mount.bind_living_ai(_living_ai)


func _lookup_living_npc(npc_id: String) -> Object:
	if _living_ai == null or not is_instance_valid(_living_ai) or npc_id.is_empty():
		return null
	if _living_ai.has_method("get_npc_by_id"):
		var found_v: Variant = _living_ai.call("get_npc_by_id", npc_id)
		if found_v is Object and is_instance_valid(found_v):
			return found_v as Object
	var npcs_v: Variant = _living_ai.get("npcs")
	if npcs_v is Array:
		var arr := npcs_v as Array
		for i in range(arr.size()):
			var cand_v: Variant = arr[i]
			if cand_v is Object and is_instance_valid(cand_v):
				var cand := cand_v as Object
				if str(cand.get("npc_id")) == npc_id:
					return cand
	return null


func _rebuild_hoist_swimmer_rig() -> void:
	if _hoist_swimmer_holder == null or not is_instance_valid(_hoist_swimmer_holder):
		return
	var npc_obj: Object = _lookup_living_npc("pil_csbsar_2")
	if _hoist_swimmer_built_from_npc and not _hoist_swimmer_rig.is_empty():
		return
	if npc_obj == null and not _hoist_swimmer_rig.is_empty():
		return
	for c in _hoist_swimmer_holder.get_children():
		c.queue_free()
	_hoist_swimmer_rig.clear()
	var src: Variant = npc_obj if npc_obj != null else 80022
	_hoist_swimmer_rig = VehicleCrewVisualMount.build_standalone_avatar(_hoist_swimmer_holder, src, "sar_hoist_rappel", "sar_swimmer")
	_hoist_swimmer_built_from_npc = (npc_obj != null)


func _rebuild_hoist_victim_rig() -> void:
	if _hoist_victim_holder == null or not is_instance_valid(_hoist_victim_holder):
		return
	if _hoist_victim_built_seed == _victim_appearance_seed and not _hoist_victim_rig.is_empty():
		return
	for c in _hoist_victim_holder.get_children():
		c.queue_free()
	_hoist_victim_rig.clear()
	_hoist_victim_rig = VehicleCrewVisualMount.build_standalone_avatar(_hoist_victim_holder, _victim_appearance_seed, "bed_rest", "solas_lifejacket")
	_hoist_victim_built_seed = _victim_appearance_seed


func _tick_crew_and_hoist_rigs(dt: float) -> void:
	var vp := get_viewport()
	var cam := vp.get_camera_3d() if vp != null else null
	var obs_pos: Vector3 = cam.global_position if cam != null else Vector3.ZERO
	var hoist_active: bool = (_hoist_root != null and is_instance_valid(_hoist_root) and _hoist_root.visible)

	if _crew_mount != null and is_instance_valid(_crew_mount):
		if hoist_active != _hoist_copilot_hidden:
			_hoist_copilot_hidden = hoist_active
			_crew_mount.set_slot_visibility_override("copilot_right", -1 if hoist_active else 0)
		_crew_mount.sync_tick(dt, obs_pos)

	if not hoist_active:
		return

	if _hoist_swimmer_rig.is_empty():
		_rebuild_hoist_swimmer_rig()
	elif not _hoist_swimmer_built_from_npc and _living_ai != null:
		_hoist_npc_retry_accum += dt
		if _hoist_npc_retry_accum >= 0.5:
			_hoist_npc_retry_accum = 0.0
			_rebuild_hoist_swimmer_rig()
	if _hoist_victim_rig.is_empty() or _hoist_victim_built_seed != _victim_appearance_seed:
		_rebuild_hoist_victim_rig()

	if _hoist_basket != null and is_instance_valid(_hoist_basket):
		var d_sq: float = _hoist_basket.global_position.distance_squared_to(obs_pos)
		if d_sq <= HOIST_RIG_CULL_DIST_SQ:
			if not _hoist_swimmer_rig.is_empty() and _hoist_swimmer_holder != null and _hoist_swimmer_holder.visible:
				HumanoidRigHelper.apply_pose(_hoist_swimmer_rig, "sar_hoist_rappel", _anim_t, 0.0, 0.28, 0.0, 0.0, 0.0, 0.0, 0.46, dt, d_sq > 2025.0)
			if not _hoist_victim_rig.is_empty() and _hoist_victim_holder != null and _hoist_victim_holder.visible:
				HumanoidRigHelper.apply_pose(_hoist_victim_rig, "bed_rest", _anim_t + 0.7, 0.0, 0.28, 0.0, 0.0, 0.0, 0.0, 0.46, dt, d_sq > 2025.0)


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
	mi.visibility_range_fade_mode = GeometryInstance3D.VISIBILITY_RANGE_FADE_DISABLED
	parent.add_child(mi)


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
	# Idle voice stays stopped until spin-up/flight (zero idle mixer voices on Metal iOS)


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
