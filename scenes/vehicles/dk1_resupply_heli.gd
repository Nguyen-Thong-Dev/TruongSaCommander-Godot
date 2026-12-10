extends Node3D
class_name DK1ResupplyHeli

## V8.4.0 — Daily Autonomous DK1/15 & Offshore Oil Rig DAI HUNG-TS Naval Helicopter (VN-8618)
## Metal iOS 30/60 FPS Guardrails:
## - Built with photorealistic EC225ModelBuilder ("navy_vn8618", < 7 Draw Calls) with Naval Transport Livery
##   (White / Naval Blue / Crimson VN-8618 stripe), cast_shadow = OFF, 0 outdoor dynamic lights!
## - Dedicated non-colliding Island Pad at (156.0, 2.66, -266.0) (28m East of Commander's EC-225!)
## - Automatic daily sorties at 09:30 & 15:30 (honors MODE_STORM_HOLD) + on-demand trigger_sortie(dest_id, mission_kind)
##   supporting DK1/15 ("dk1") & Oil Rig DAI HUNG-TS ("oil_rig") with mission_kind in
##   ["supply", "crew_change", "rig_medevac", "storm_evac"] (emergency MEDEVAC & Storm Evac bypass storm hold!).
## - Implements Aircraft Observer Mode contract (get_observer_camera_transform, get_flight_phase,
##   get_aircraft_world_pos, get_airspeed_kmh, get_airspeed_knots) with zero per-frame heap allocations.
## - Clean 3D spatial rotor audio (max_distance = 360m, skipped headless, nulled in _exit_tree() -> 0 ObjectDB leaks!).

signal radio_announced(msg: String)
signal phase_changed(phase: String)
signal sar_mission_state_changed(unit_id: String, stage: String, detail: String)
signal sar_victim_landed_at_airfield(unit_id: String, pickup_pos: Vector3, victim_info: Dictionary)

const CALLSIGN: String = "VN-8618"
const SAR_AMBULANCE_PICKUP_POS := Vector3(143.5, 2.62, -260.0)
const SAR_HOVER_ALT_ABOVE_WAVE_M: float = 16.0
const SAR_CRUISE_ALT_M: float = 92.0
const COLLIDER_ENABLE_MAX_AGL_M: float = 4.0
const HELIPAD_CLEAR_ALT_M: float = 35.0
const ISLAND_HOLD_CENTER := Vector3(460.0, 96.0, 120.0)
const ISLAND_HOLD_RADIUS_M: float = 185.0
const ISLAND_HOLD_SPEED_MPS: float = 26.0

const PAD_TRUONG_SA_SUPPLY := Vector3(156.0, 2.66, -266.0)
const PAD_DK1 := Vector3(1555.0, 17.5, 1315.0)
const HOVER_SLING_DK1 := Vector3(1582.0, 40.0, 1315.0) # +27.0m XZ & +22.5m vertical clearance from EC-225 on DK1 (zero hover-sway boundary flip!)
const DK1_EAST_DECK_Y: float = 12.0
const PAD_OIL_RIG := Vector3(220.0, 24.50, 2600.0)
const HOVER_SLING_OIL_RIG := Vector3(241.0, 47.0, 2582.0) # +27.6m XZ & +22.5m vertical clearance from EC-225 on Oil Rig (zero hover-sway boundary flip!)
const OIL_RIG_HELIDECK_Y: float = 24.50

const PLAYER_HELI_CLEARANCE_M: float = 26.0
const TAKEOFF_ALT_Y: float = 42.0
const CRUISE_OUTBOUND_Y: float = 108.0      # >= 28m above EC-225 DK1 cruise (74m)
const CRUISE_OUTBOUND_RIG_Y: float = 112.0  # >= 32m above EC-225 Oil Rig cruise (80m)
const CRUISE_RETURN_Y: float = 118.0        # >= 38m above EC-225 cruise, >= 37m below UAV-01 (155..165m)
const CRUISE_SPEED_MPS: float = 40.0        # 144 km/h (Realistic-Balanced, strictly <= 44 m/s)
const SPOOL_UP_DURATION: float = 8.0
const SPOOL_DOWN_DURATION: float = 8.5
const UNLOADING_DURATION: float = 22.0
const HOVER_CHECK_AGL_M: float = 5.5
const HOVER_CHECK_HOLD_SEC: float = 2.0
const APPROACH_TRIGGER_DIST_M: float = 500.0
const APPROACH_HOVER_AGL_M: float = 7.0
const APPROACH_GLIDE_TAN: float = 0.14054   # tan(8.0 deg) glideslope
const APPROACH_DECEL_MPS2: float = 1.70
const MAX_APPROACH_SINK_MPS: float = 3.20

const PARKED_YAW_ISLAND: float = -PI * 0.25
const PARKED_YAW_DK1: float = PI * 0.75
const PARKED_YAW_OIL_RIG: float = 0.0
const HOVER_SLING_YAW: float = 0.0  # Nose North (-Z) -> starboard cargo winch boom (+X = +1.95m) drops cleanly!
const WINCH_BOOM_TIP_LOCAL := SarHeliHoistKit.HOIST_TIP_LOCAL
const OBS_COCKPIT_LOCAL := Vector3(0.0, 2.24, -3.55)
const OBS_TAIL_LOCAL := Vector3(0.0, 6.2, 18.5)
const OBS_PARKED_LOCAL := Vector3(11.5, 4.8, -14.5)
const OBS_PARKED_FOCUS_LOCAL := Vector3(0.0, 2.1, 0.0)
const SAMPLE_RATE: int = 22050

var _player_heli: Node3D = null
var _dk1_platform: Node3D = null
var _game_state: Node = null
var _audio_mgr: Node = null
var _interior_mgr: Node = null
var _oil_gas_mgr: Node = null
var _life_events: Node = null
var _atc_ref: Node = null
var _has_helipad_clearance: bool = false
var _helipad_clearance_purpose: String = ""
var _waiting_helipad_takeoff: bool = false
var _waiting_helipad_landing: bool = false
var _atc_retry_t: float = 0.0
var _atc_lock_refresh_t: float = 0.0
var _hold_orbit_angle: float = 0.0
var _hold_announced: bool = false

var _phase: String = "parked_island"
var _active_dest_id: String = "dk1"
var _active_mission_kind: String = "supply"
var _phase_timer: float = 0.0
var _anim_t: float = 0.0
var _deliveries_count: int = 0
var _delivery_done_this_sortie: bool = false
var _pallet_dropped: bool = false
var _use_hover_sling: bool = false
var _last_morning_sortie_day: int = -1
var _last_afternoon_sortie_day: int = -1
var _return_cleared_dk1: bool = false

var _rotor_rpm: float = 0.0
var _cur_yaw: float = PARKED_YAW_ISLAND
var _cur_yaw_rate: float = 0.0
var _cur_pitch: float = 0.0
var _cur_roll: float = 0.0
var _torque_shake_pitch: float = 0.0
var _torque_shake_roll: float = 0.0
var _vel: Vector3 = Vector3.ZERO
var _accel: Vector3 = Vector3.ZERO
var _cur_speed_mps: float = 0.0
var _prev_pos: Vector3 = PAD_TRUONG_SA_SUPPLY
var _obs_parked_blend: float = 1.0
var _sling_len: float = 0.0
var _sub_phase: int = 0
var _sub_timer: float = 0.0

var _hull_root: Node3D = null
var _hull_collider_data: Dictionary = {}
var _sar_hoist_kit: SarHeliHoistKit = null
var _ocean_physics: Node = null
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

## Autonomous Maritime SAR state (Wave 2 MaritimeSarManager contract)
var _sar_active: bool = false
var _sar_hoist_started: bool = false
var _sar_victim_secured: bool = false
var _sar_hover_stable_t: float = 0.0
var _sar_target_xz: Vector2 = Vector2.ZERO
var _sar_victim_info: Dictionary = {}
var _sar_on_victim_attached: Callable = Callable()
var _living_ai: Node = null
var _crew_mount: VehicleCrewVisualMount = null
var _hoist_copilot_hidden: bool = false


func _ready() -> void:
	_is_headless = (DisplayServer.get_name() == "headless")
	_game_state = get_node_or_null("/root/GameState")
	_ocean_physics = get_node_or_null("/root/OceanPhysics")
	_audio_mgr = get_node_or_null("/root/AudioManager")
	_interior_mgr = get_node_or_null("/root/InteriorManager")
	_oil_gas_mgr = get_node_or_null("/root/OilGasManager")
	_life_events = get_node_or_null("/root/IslandLifeEvents")

	global_position = PAD_TRUONG_SA_SUPPLY
	_prev_pos = PAD_TRUONG_SA_SUPPLY
	_cur_yaw = PARKED_YAW_ISLAND
	_get_atc_ref()
	_build_visuals()
	_setup_rotor_audio()
	_apply_pose()
	_sync_compound_collider()


func _exit_tree() -> void:
	if _atc_ref != null and is_instance_valid(_atc_ref) and _atc_ref.has_method("release_helipad"):
		_atc_ref.call("release_helipad", CALLSIGN)
	if _sar_hoist_kit != null and is_instance_valid(_sar_hoist_kit):
		_sar_hoist_kit.cancel_hoist()
	AircraftColliderUtils.clear_compound_ref(_hull_collider_data)
	_sar_on_victim_attached = Callable()
	_sar_victim_info.clear()
	_sar_active = false
	_sar_hoist_kit = null
	_ocean_physics = null
	_has_helipad_clearance = false
	_helipad_clearance_purpose = ""
	_waiting_helipad_takeoff = false
	_waiting_helipad_landing = false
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
	_oil_gas_mgr = null
	_life_events = null
	_atc_ref = null
	_hull_root = null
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
	_crew_mount = null
	_living_ai = null
	_hoist_copilot_hidden = false


func bind_living_ai(living_ai: Node) -> void:
	_living_ai = living_ai
	if _crew_mount != null and is_instance_valid(_crew_mount):
		_crew_mount.bind_living_ai(living_ai)
	if _sar_hoist_kit != null and is_instance_valid(_sar_hoist_kit) and _sar_hoist_kit.has_method("bind_living_ai"):
		_sar_hoist_kit.call("bind_living_ai", living_ai, "pil_vn8618_2")


func set_sar_victim_appearance_seed(seed_val: int) -> void:
	if _sar_hoist_kit != null and is_instance_valid(_sar_hoist_kit) and _sar_hoist_kit.has_method("set_victim_appearance_seed"):
		_sar_hoist_kit.call("set_victim_appearance_seed", seed_val)


func reset_for_new_game() -> void:
	_release_helipad_clearance()
	if _sar_hoist_kit != null and is_instance_valid(_sar_hoist_kit):
		_sar_hoist_kit.cancel_hoist()
		_sar_hoist_kit.set_rotor_rpm(0.0)
	_sar_active = false
	_sar_hoist_started = false
	_sar_victim_secured = false
	_sar_hover_stable_t = 0.0
	_sar_target_xz = Vector2.ZERO
	_sar_victim_info.clear()
	_sar_on_victim_attached = Callable()
	_active_dest_id = "dk1"
	_active_mission_kind = "supply"
	_phase = "parked_island"
	_phase_timer = 0.0
	_sub_phase = 0
	_sub_timer = 0.0
	_deliveries_count = 0
	_delivery_done_this_sortie = false
	_pallet_dropped = false
	_use_hover_sling = false
	_last_morning_sortie_day = -1
	_last_afternoon_sortie_day = -1
	_return_cleared_dk1 = false
	_atc_retry_t = 0.0
	_atc_lock_refresh_t = 0.0
	_hold_orbit_angle = 0.0
	_hold_announced = false
	_rotor_rpm = 0.0
	_cur_yaw = PARKED_YAW_ISLAND
	_cur_yaw_rate = 0.0
	_cur_pitch = 0.0
	_cur_roll = 0.0
	_torque_shake_pitch = 0.0
	_torque_shake_roll = 0.0
	_vel = Vector3.ZERO
	_accel = Vector3.ZERO
	_cur_speed_mps = 0.0
	_obs_parked_blend = 1.0
	_sling_len = 0.0
	global_position = PAD_TRUONG_SA_SUPPLY
	_prev_pos = PAD_TRUONG_SA_SUPPLY
	_apply_pose()
	_sync_compound_collider()
	_update_sling_visual(0.0, false)
	if _rotor_blur_disc != null and is_instance_valid(_rotor_blur_disc):
		_rotor_blur_disc.visible = false
	if _nav_lamps_root != null and is_instance_valid(_nav_lamps_root):
		_nav_lamps_root.visible = false
	if _rotor_audio_3d != null and is_instance_valid(_rotor_audio_3d):
		if _rotor_audio_3d.playing:
			_rotor_audio_3d.stop()
		_rotor_audio_3d.volume_db = -68.0
	_hoist_copilot_hidden = false
	if _crew_mount != null and is_instance_valid(_crew_mount):
		_crew_mount.set_slot_visibility_override("pilot_left", 0)
		_crew_mount.set_slot_visibility_override("copilot_right", 0)
		_crew_mount.sync_tick(0.0, Vector3.ZERO, true)
	phase_changed.emit(_phase)


# ==============================================================================
# PUBLIC SETUP & COMMAND API
# ==============================================================================
func setup_world_refs(player_heli: Node3D, dk1_platform: Node3D) -> void:
	_player_heli = player_heli
	_dk1_platform = dk1_platform


func trigger_supply_sortie_now() -> bool:
	return trigger_sortie("dk1", "supply")


func trigger_sortie(dest_id: String = "dk1", mission_kind: String = "supply") -> bool:
	if is_busy_with_sar():
		return false
	var dest := dest_id.strip_edges().to_lower()
	if dest != "oil_rig":
		dest = "dk1"
	var kind := mission_kind.strip_edges().to_lower()
	if kind != "supply" and kind != "crew_change" and kind != "rig_medevac" and kind != "storm_evac":
		kind = "supply"
	var is_emergency := (kind == "rig_medevac" or kind == "storm_evac")
	if not is_emergency and _is_storm_hold_active():
		radio_announced.emit("[KHÔNG QUÂN HẢI QUÂN] VN-8618 tạm hoãn cất cánh: Không phận đang TẠM HOÃN DO BÃO (chỉ bay khẩn cấp Cấp Cứu / Sơ Tán Bão)!")
		return false
	var can_override_held_spool := (is_emergency and _phase == "spool_up" and _waiting_helipad_takeoff)
	if _phase != "parked_island" and not can_override_held_spool:
		if dest == "oil_rig" or is_emergency:
			radio_announced.emit("[KHÔNG QUÂN HẢI QUÂN] VN-8618 đang bận nhiệm vụ (%s), vui lòng chờ trực thăng hạ cánh về sân đỗ!" % get_status_label())
		return false

	_active_dest_id = dest
	_active_mission_kind = kind
	_delivery_done_this_sortie = false
	_pallet_dropped = false
	_use_hover_sling = false
	_return_cleared_dk1 = false
	_waiting_helipad_takeoff = false
	_waiting_helipad_landing = false
	_atc_retry_t = 0.0
	_hold_announced = false
	_sling_len = 0.0
	_vel = Vector3.ZERO
	_accel = Vector3.ZERO
	_cur_yaw_rate = 0.0
	_sub_phase = 0
	_sub_timer = 0.0
	if _phase != "spool_up":
		_set_phase("spool_up")
	else:
		phase_changed.emit(_phase)

	if dest == "oil_rig":
		match kind:
			"crew_change":
				radio_announced.emit("[KHÔNG QUÂN HẢI QUÂN] Trực thăng VN-8618 chuẩn bị cất cánh bay THAY CA KỸ SƯ ra Giàn Khoan ĐẠI HÙNG-TS!")
			"rig_medevac":
				if _life_events == null or not is_instance_valid(_life_events):
					_life_events = get_node_or_null("/root/IslandLifeEvents")
				if _life_events != null and is_instance_valid(_life_events) and _life_events.has_method("mark_oil_medevac_dispatched") and bool(_life_events.get("oil_medevac_active")):
					_life_events.call("mark_oil_medevac_dispatched")
				radio_announced.emit("[KHÔNG QUÂN HẢI QUÂN] CẤP CỨU MEDEVAC KHẨN! VN-8618 xuất kích xuyên gió ra Giàn Khoan ĐẠI HÙNG-TS đón bệnh nhân!")
			"storm_evac":
				radio_announced.emit("[KHÔNG QUÂN HẢI QUÂN] SƠ TÁN BÃO KHẨN! VN-8618 vượt bão ra Giàn Khoan ĐẠI HÙNG-TS sơ tán kíp kỹ sư!")
			_:
				radio_announced.emit("[KHÔNG QUÂN HẢI QUÂN] Trực thăng VN-8618 chuẩn bị cất cánh tiếp tế Giàn Khoan ĐẠI HÙNG-TS!")
	else:
		match kind:
			"rig_medevac":
				radio_announced.emit("[KHÔNG QUÂN HẢI QUÂN] CẤP CỨU MEDEVAC KHẨN! VN-8618 xuất kích ra Nhà Giàn DK1/15!")
			"storm_evac":
				radio_announced.emit("[KHÔNG QUÂN HẢI QUÂN] SƠ TÁN KHẨN! VN-8618 xuất kích ra Nhà Giàn DK1/15!")
			_:
				radio_announced.emit("[KHÔNG QUÂN HẢI QUÂN] Trực thăng VN-8618 chuẩn bị cất cánh tiếp tế Nhà Giàn DK1/15!")
	return true


func get_phase() -> String:
	return _phase


func get_active_dest_id() -> String:
	return _active_dest_id


func get_active_mission_kind() -> String:
	return _active_mission_kind


func get_status_label() -> String:
	if _waiting_helipad_takeoff or _waiting_helipad_landing:
		if _is_held_by_commander():
			return "Chờ lệnh Thủ trưởng (HOLD)"
		var is_emerg := _sar_active or (_active_mission_kind == "rig_medevac" or _active_mission_kind == "storm_evac")
		if _waiting_helipad_takeoff and not is_emerg and _is_storm_hold_active():
			return "Chờ hết bão (Sân Đỗ Tiếp Tế)"
		return "Chờ ATC Sân Đỗ H"
	var is_rig := (_active_dest_id == "oil_rig")
	match _phase:
		"parked_island":
			if _is_held_by_commander():
				return "Chờ lệnh Thủ trưởng (HOLD)"
			return "Đậu Sân Đỗ Tiếp Tế"
		"spool_up":
			if _sar_active:
				return "Khởi Động SAR Khẩn Cấp"
			if is_rig:
				match _active_mission_kind:
					"crew_change":
						return "Khởi Động Thay Ca ĐẠI HÙNG-TS"
					"rig_medevac":
						return "Khởi Động Cấp Cứu ĐẠI HÙNG-TS"
					"storm_evac":
						return "Khởi Động Sơ Tán Bão Giàn"
					_:
						return "Khởi Động Bay ĐẠI HÙNG-TS"
			return "Khởi Động Cất Cánh"
		"sar_takeoff":
			return "SAR · Cất Cánh Khẩn Trường Sa"
		"sar_outbound":
			return "SAR · Bay Ra Hiện Trường Cứu Hộ"
		"sar_hoisting":
			return "SAR · Treo Thả Cáp Cứu Nạn Nhân"
		"sar_return":
			return "SAR · Đưa Nạn Nhân Về Trường Sa"
		"takeoff_island":
			return "Cất Cánh Trường Sa"
		"cruise_to_dk1":
			if is_rig:
				match _active_mission_kind:
					"crew_change":
						return "Bay Thay Ca ĐẠI HÙNG-TS"
					"rig_medevac":
						return "Bay Cấp Cứu ĐẠI HÙNG-TS"
					"storm_evac":
						return "Vượt Bão Sơ Tán ĐẠI HÙNG-TS"
					_:
						return "Bay Tiếp Tế ĐẠI HÙNG-TS"
			return "Bay Tiếp Tế DK1/15"
		"approach_dk1":
			if is_rig:
				return "Treo Cẩu Tiếp Cận ĐẠI HÙNG-TS" if _use_hover_sling else "Hạ Cánh Giàn ĐẠI HÙNG-TS"
			return "Treo Cẩu Tiếp Cận DK1/15" if _use_hover_sling else "Hạ Cánh Nhà Giàn DK1/15"
		"unloading_dk1":
			if is_rig:
				if _use_hover_sling:
					return "Treo Cẩu Đón/Giao ĐẠI HÙNG-TS"
				match _active_mission_kind:
					"crew_change":
						return "Đón/Trả Ca Kỹ Sư ĐẠI HÙNG-TS"
					"rig_medevac":
						return "Tiếp Nhận Cấp Cứu ĐẠI HÙNG-TS"
					"storm_evac":
						return "Đón Kíp Sơ Tán ĐẠI HÙNG-TS"
					_:
						return "Bốc Dỡ Hàng Tại ĐẠI HÙNG-TS"
			return "Thả Hàng Treo Cẩu DK1/15" if _use_hover_sling else "Bốc Dỡ Hàng Tại DK1/15"
		"return_to_island":
			if is_rig and _active_mission_kind == "rig_medevac":
				return "Đưa Bệnh Nhân Về Trường Sa"
			if is_rig and _active_mission_kind == "storm_evac":
				return "Đưa Kíp Sơ Tán Về Trường Sa"
			return "Bay Về Trường Sa"
		"landing_island":
			return "Hạ Cánh Sân Đỗ Tiếp Tế"
	return "Đậu Sân Đỗ Tiếp Tế"


# ==============================================================================
# AIRCRAFT OBSERVER CONTRACT (main_world.gd "vn8618" Observer Camera)
# ==============================================================================
func get_flight_phase() -> String:
	if _phase == "parked_island":
		if _is_held_by_commander():
			return "Chờ lệnh Thủ trưởng (HOLD)"
		if _is_storm_hold_active():
			return "Chờ hết bão (Sân Đỗ Tiếp Tế)"
	return get_status_label()


func get_aircraft_world_pos() -> Vector3:
	return _hull_root.global_position if _hull_root != null else global_position


func get_airspeed_kmh() -> float:
	return _cur_speed_mps * GameState.MPS_TO_KMH


func get_airspeed_knots() -> float:
	return get_airspeed_kmh() / 1.852


func get_observer_camera_transform(mode: String = "tail") -> Transform3D:
	var xf := _hull_root.global_transform if _hull_root != null else global_transform
	var basis_ortho := xf.basis.orthonormalized()
	var origin := xf.origin
	if mode == "cockpit":
		var cam_pos := origin + basis_ortho * OBS_COCKPIT_LOCAL
		var target := origin + basis_ortho * (OBS_COCKPIT_LOCAL + Vector3(0.0, -2.0, -55.0))
		var up_v := Vector3.UP.lerp(basis_ortho.y, 0.35).normalized()
		if up_v.length_squared() < 0.001:
			up_v = Vector3.UP
		var look_dir := (target - cam_pos).normalized()
		if look_dir.length_squared() < 0.0001:
			look_dir = Vector3.FORWARD
		return Transform3D(Basis.looking_at(look_dir, up_v), cam_pos)

	# Default: front 3/4 view when parked on supply pad, smoothly arcing into tail chase when airborne
	var s := _obs_parked_blend * _obs_parked_blend * (3.0 - 2.0 * _obs_parked_blend)
	var arc_x := sin(s * PI) * 8.0
	var local_cam := OBS_TAIL_LOCAL.lerp(OBS_PARKED_LOCAL, s) + Vector3(arc_x, 0.0, 0.0)
	var local_focus := Vector3(0.0, 2.4, -0.8).lerp(OBS_PARKED_FOCUS_LOCAL, s)
	var tail_pos := origin + basis_ortho * local_cam
	tail_pos.y = maxf(tail_pos.y, 4.2)
	var focus_pt := origin + basis_ortho * local_focus
	var chase_dir := (focus_pt - tail_pos).normalized()
	if chase_dir.length_squared() < 0.0001:
		chase_dir = Vector3.FORWARD
	return Transform3D(Basis.looking_at(chase_dir, Vector3.UP), tail_pos)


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


func is_player_heli_occupying_dest(clearance_m: float = PLAYER_HELI_CLEARANCE_M) -> bool:
	if _player_heli == null or not is_instance_valid(_player_heli):
		return false
	var pad := _get_active_dest_pad()
	var gp := _player_heli.global_position
	var hdist := Vector2(gp.x - pad.x, gp.z - pad.z).length()
	return hdist <= clearance_m


func _get_active_dest_pad() -> Vector3:
	return PAD_OIL_RIG if _active_dest_id == "oil_rig" else PAD_DK1


func _get_active_hover_sling_pos() -> Vector3:
	return HOVER_SLING_OIL_RIG if _active_dest_id == "oil_rig" else HOVER_SLING_DK1


func _get_active_sling_deck_y() -> float:
	return OIL_RIG_HELIDECK_Y if _active_dest_id == "oil_rig" else DK1_EAST_DECK_Y


func _get_active_parked_yaw() -> float:
	return PARKED_YAW_OIL_RIG if _active_dest_id == "oil_rig" else PARKED_YAW_DK1


func _get_active_outbound_alt() -> float:
	return CRUISE_OUTBOUND_RIG_Y if _active_dest_id == "oil_rig" else CRUISE_OUTBOUND_Y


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


func _get_takeoff_clearance_purpose() -> String:
	if _sar_active:
		return "TAKEOFF_MEDEVAC_SAR"
	if _active_mission_kind == "rig_medevac":
		return "TAKEOFF_MEDEVAC"
	if _active_mission_kind == "storm_evac":
		return "TAKEOFF_EVAC"
	return "TAKEOFF"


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


func _is_storm_hold_active() -> bool:
	var atc := _get_atc_ref()
	if atc != null:
		if str(atc.get("airspace_mode")) == AirfieldATCController.MODE_STORM_HOLD:
			return true
	if _game_state != null and float(_game_state.get("storm_factor")) > 0.60:
		return true
	return false


# ==============================================================================
# FLIGHT STATE MACHINE (8 REALISTIC PHASES + AUTOMATIC 09:30 / 15:30 SCHEDULE)
# ==============================================================================
func _process(delta: float) -> void:
	var dt := minf(delta, 0.05)
	if dt <= 0.0:
		return
	_anim_t += dt
	_phase_timer += dt
	_torque_shake_pitch = 0.0
	_torque_shake_roll = 0.0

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
		"sar_takeoff":
			_tick_sar_takeoff(dt)
		"sar_outbound":
			_tick_sar_outbound(dt)
		"sar_hoisting":
			_tick_sar_hoisting(dt)
		"sar_return":
			_tick_sar_return(dt)
		"landing_island":
			_tick_landing_island(dt)

	if dt > 0.0001:
		var step_spd := _vel.length()
		if _phase == "parked_island" and step_spd < 0.05:
			step_spd = 0.0
		_cur_speed_mps = lerpf(_cur_speed_mps, step_spd, clampf(dt * 8.0, 0.0, 1.0))
	_prev_pos = global_position

	var want_parked := 1.0 if (_phase == "parked_island" or _phase == "spool_up") else 0.0
	_obs_parked_blend = move_toward(_obs_parked_blend, want_parked, dt * 0.95)

	_apply_pose()
	_sync_compound_collider()
	_update_rotors_lights_and_audio(dt)

	if _crew_mount != null and is_instance_valid(_crew_mount):
		var hoisting_now: bool = (_sar_hoist_kit != null and is_instance_valid(_sar_hoist_kit) and _sar_hoist_kit.is_hoisting())
		if hoisting_now != _hoist_copilot_hidden:
			_hoist_copilot_hidden = hoisting_now
			_crew_mount.set_slot_visibility_override("copilot_right", -1 if hoisting_now else 0)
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


func _check_automatic_daily_schedule() -> void:
	if _game_state == null or bool(_game_state.get("cinematic_playing")):
		return
	if _is_storm_hold_active() or _is_held_by_commander():
		return
	var tod: float = float(_game_state.get("time_of_day"))
	var day: int = int(_game_state.get("day_count"))
	# Morning daily resupply slot: 09:30 (9.50 .. 9.75)
	if tod >= 9.50 and tod < 9.75 and _last_morning_sortie_day != day:
		_last_morning_sortie_day = day
		trigger_sortie("dk1", "supply")
	# Afternoon daily resupply slot: 15:30 (15.50 .. 15.75)
	elif tod >= 15.50 and tod < 15.75 and _last_afternoon_sortie_day != day:
		_last_afternoon_sortie_day = day
		trigger_sortie("dk1", "supply")


func _set_phase(new_phase: String) -> void:
	if _phase == new_phase:
		return
	_phase = new_phase
	_phase_timer = 0.0
	_sub_phase = 0
	_sub_timer = 0.0
	_sync_compound_collider()
	if new_phase == "parked_island":
		if _has_helipad_clearance or _waiting_helipad_takeoff or _waiting_helipad_landing:
			_release_helipad_clearance()
	elif new_phase == "cruise_to_dk1" or new_phase == "sar_outbound":
		if _has_helipad_clearance:
			_release_helipad_clearance()
	elif new_phase == "return_to_island" or new_phase == "sar_return":
		_return_cleared_dk1 = false
		_waiting_helipad_landing = false
		_atc_retry_t = 0.0
		_hold_announced = false
		_update_sling_visual(0.0, false)
	elif new_phase == "approach_dk1":
		_use_hover_sling = is_player_heli_occupying_dest(35.0)
	phase_changed.emit(_phase)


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
	var d2_ts := (gp.x - PAD_TRUONG_SA_SUPPLY.x) * (gp.x - PAD_TRUONG_SA_SUPPLY.x) + (gp.z - PAD_TRUONG_SA_SUPPLY.z) * (gp.z - PAD_TRUONG_SA_SUPPLY.z)
	if d2_ts <= 55.0 * 55.0:
		ref_y = PAD_TRUONG_SA_SUPPLY.y
	else:
		var d2_dk1 := (gp.x - PAD_DK1.x) * (gp.x - PAD_DK1.x) + (gp.z - PAD_DK1.z) * (gp.z - PAD_DK1.z)
		if d2_dk1 <= 45.0 * 45.0:
			ref_y = PAD_DK1.y
		else:
			var d2_rig := (gp.x - PAD_OIL_RIG.x) * (gp.x - PAD_OIL_RIG.x) + (gp.z - PAD_OIL_RIG.z) * (gp.z - PAD_OIL_RIG.z)
			if d2_rig <= 55.0 * 55.0:
				ref_y = PAD_OIL_RIG.y
			elif _ocean_physics != null and is_instance_valid(_ocean_physics) and _ocean_physics.has_method("get_normalized_island_t"):
				var it := float(_ocean_physics.call("get_normalized_island_t", gp.x, gp.z))
				if it < 1.02 and _ocean_physics.has_method("sample_truong_sa_terrain_y"):
					ref_y = float(_ocean_physics.call("sample_truong_sa_terrain_y", gp.x, gp.z))
				else:
					ref_y = _sample_wave_height(gp.x, gp.z)
			else:
				ref_y = _sample_wave_height(gp.x, gp.z)
	return maxf(gp.y - ref_y, 0.0)


func _sync_compound_collider() -> void:
	AircraftColliderUtils.set_compound_enabled(_hull_collider_data, _get_current_agl() <= COLLIDER_ENABLE_MAX_AGL_M)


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
	return atan2(wd.x, wd.y)


func _compute_hoist_hover_world_pos(target_xz: Vector2, hover_yaw: float) -> Vector3:
	var wave_y := _sample_wave_height(target_xz.x, target_xz.y)
	var right := Vector3(cos(hover_yaw), 0.0, -sin(hover_yaw))
	var fwd := Vector3(-sin(hover_yaw), 0.0, -cos(hover_yaw))
	var tip_ofs := right * SarHeliHoistKit.HOIST_TIP_LOCAL.x - fwd * SarHeliHoistKit.HOIST_TIP_LOCAL.z
	return Vector3(
		target_xz.x - tip_ofs.x,
		wave_y + SAR_HOVER_ALT_ABOVE_WAVE_M,
		target_xz.y - tip_ofs.z
	)


# ==============================================================================
# MARITIME SAR AI API (Wave 2 MaritimeSarManager Contract)
# ==============================================================================
func is_busy_with_sar() -> bool:
	return _sar_active or (_sar_hoist_kit != null and _sar_hoist_kit.is_hoisting())


func dispatch_maritime_sar(
	target_xz: Vector2,
	victim_info: Dictionary,
	on_victim_attached: Callable = Callable()
) -> bool:
	if is_busy_with_sar():
		return false
	var can_override_spool := (_phase == "spool_up" and not _sar_active and _get_current_agl() <= 1.2)
	if _phase != "parked_island" and not can_override_spool:
		return false

	# Cancel any routine resupply takeoff reservation cleanly so SAR claims priority ATC clearance immediately
	if _has_helipad_clearance or _waiting_helipad_takeoff or _waiting_helipad_landing:
		_release_helipad_clearance()

	_sar_active = true
	_sar_hoist_started = false
	_sar_victim_secured = false
	_sar_hover_stable_t = 0.0
	_sar_target_xz = target_xz
	_sar_victim_info = victim_info.duplicate(true)
	_sar_on_victim_attached = on_victim_attached
	if _sar_victim_info.has("appearance_seed"):
		set_sar_victim_appearance_seed(int(_sar_victim_info.get("appearance_seed", 0)))
	_active_dest_id = "dk1"
	_active_mission_kind = "maritime_sar"
	_delivery_done_this_sortie = false
	_pallet_dropped = false
	_use_hover_sling = false
	_return_cleared_dk1 = false
	_waiting_helipad_takeoff = false
	_waiting_helipad_landing = false
	_atc_retry_t = 0.0
	_hold_announced = false
	_sling_len = 0.0
	_vel = Vector3.ZERO
	_accel = Vector3.ZERO
	_cur_yaw_rate = 0.0
	_phase_timer = 0.0
	_sub_phase = 0
	_sub_timer = 0.0
	if _phase != "spool_up":
		_set_phase("spool_up")
	else:
		phase_changed.emit(_phase)

	var dist_km := Vector2(target_xz.x - PAD_TRUONG_SA_SUPPLY.x, target_xz.y - PAD_TRUONG_SA_SUPPLY.z).length() * 0.001
	var detail := "VN-8618 xuất kích SAR khẩn ra mục tiêu cách %.2f km!" % dist_km
	sar_mission_state_changed.emit("vn8618", "spool_up", detail)
	radio_announced.emit("[KHÔNG QUÂN HẢI QUÂN] %s" % detail)
	return true


func abort_maritime_sar() -> void:
	if not _sar_active:
		return
	if _sar_hoist_kit != null and is_instance_valid(_sar_hoist_kit):
		_sar_hoist_kit.cancel_hoist()
	_sar_on_victim_attached = Callable()
	_sar_victim_info.clear()
	_sar_active = false
	_sar_hoist_started = false
	_sar_victim_secured = false
	if _phase == "spool_up" or _get_current_agl() <= 1.2:
		_release_helipad_clearance()
		_active_mission_kind = "supply"
		_set_phase("parked_island")
	else:
		_set_phase("return_to_island")
		_sub_phase = 2
	sar_mission_state_changed.emit("vn8618", "aborted", "VN-8618 hủy nhiệm vụ SAR, quay về Sân đỗ Tiếp tế Trường Sa")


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


func _on_sar_victim_attached() -> void:
	_sar_victim_secured = true
	if _sar_on_victim_attached.is_valid():
		_sar_on_victim_attached.call()
	sar_mission_state_changed.emit("vn8618", "securing", "VN-8618 đã gắn đai cứu hộ nạn nhân, đang thu cáp kéo lên khoang!")


func _on_sar_hoist_complete() -> void:
	if not _sar_active:
		return
	var msg := "VN-8618 đã kéo nạn nhân lên khoang an toàn, bay khẩn về Sân bay Trường Sa!"
	sar_mission_state_changed.emit("vn8618", "victim_onboard", msg)
	radio_announced.emit("[KHÔNG QUÂN HẢI QUÂN] %s" % msg)
	_set_phase("sar_return")


func _step_flight_kinematics(
	desired_vel: Vector3,
	max_accel_h: float,
	max_decel_h: float,
	max_accel_v: float,
	desired_yaw: float,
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
		omega = clampf(yaw_err * 1.8, -0.50, 0.50)
	else:
		omega = AviationKinematics.compute_coordinated_turn_omega(h_spd, yaw_err, deg_to_rad(22.0), 0.48)
	_cur_yaw_rate = lerpf(_cur_yaw_rate, omega, clampf(dt * 6.0, 0.0, 1.0))
	_cur_yaw = wrapf(_cur_yaw + _cur_yaw_rate * dt, -PI, PI)

	var att := AviationKinematics.compute_heli_pitch_roll(_vel, _accel, _cur_yaw, _cur_yaw_rate, CRUISE_SPEED_MPS)
	_cur_pitch = lerpf(_cur_pitch, att.x, clampf(dt * 3.6, 0.0, 1.0))
	_cur_roll = lerpf(_cur_roll, att.y, clampf(dt * 3.6, 0.0, 1.0))


func _tick_parked_island(dt: float) -> void:
	global_position = global_position.move_toward(PAD_TRUONG_SA_SUPPLY, 1.5 * dt)
	_rotor_rpm = AviationKinematics.smooth_spool_rpm(_rotor_rpm, 0.0, SPOOL_UP_DURATION, SPOOL_DOWN_DURATION, dt)
	_cur_yaw = lerp_angle(_cur_yaw, PARKED_YAW_ISLAND, clampf(dt * 2.5, 0.0, 1.0))
	_cur_yaw_rate = 0.0
	_cur_pitch = lerpf(_cur_pitch, 0.0, clampf(dt * 3.5, 0.0, 1.0))
	_cur_roll = lerpf(_cur_roll, 0.0, clampf(dt * 3.5, 0.0, 1.0))
	_vel = Vector3.ZERO
	_accel = Vector3.ZERO
	_update_sling_visual(0.0, false)


func _tick_spool_up(dt: float) -> void:
	global_position = PAD_TRUONG_SA_SUPPLY
	_rotor_rpm = AviationKinematics.smooth_spool_rpm(_rotor_rpm, 1.0, SPOOL_UP_DURATION, SPOOL_DOWN_DURATION, dt)
	var shake_env := sin(clampf((_rotor_rpm - 0.15) / 0.80, 0.0, 1.0) * PI)
	_torque_shake_pitch = sin(_anim_t * 20.0) * 0.0045 * shake_env
	_torque_shake_roll = cos(_anim_t * 16.5) * 0.0075 * shake_env
	_cur_pitch = lerpf(_cur_pitch, 0.0, clampf(dt * 4.0, 0.0, 1.0))
	_cur_roll = lerpf(_cur_roll, 0.0, clampf(dt * 4.0, 0.0, 1.0))
	_cur_yaw_rate = 0.0
	_vel = Vector3.ZERO
	_accel = Vector3.ZERO
	_update_sling_visual(0.0, false)
	if _rotor_rpm >= 0.999:
		_rotor_rpm = 1.0
		if not _has_helipad_clearance:
			_atc_retry_t -= dt
			if _atc_retry_t <= 0.0:
				_atc_retry_t = 0.85
				if _request_helipad_clearance(_get_takeoff_clearance_purpose()):
					_waiting_helipad_takeoff = false
					_hold_announced = false
					if _sar_active:
						sar_mission_state_changed.emit("vn8618", "takeoff", "VN-8618 cất cánh khẩn cấp bay ra hiện trường SAR!")
						_set_phase("sar_takeoff")
					else:
						_set_phase("takeoff_island")
					return
				_waiting_helipad_takeoff = true
				if not _hold_announced:
					_hold_announced = true
					if _is_held_by_commander():
						radio_announced.emit("[KHÔNG QUÂN HẢI QUÂN] VN-8618 chờ lệnh Thủ trưởng (HOLD) tại Sân đỗ Tiếp tế!")
					else:
						radio_announced.emit("[KHÔNG QUÂN HẢI QUÂN] VN-8618 chờ huấn lệnh ATC Sân đỗ H để cất cánh...")
			return
		_waiting_helipad_takeoff = false
		_hold_announced = false
		if _sar_active:
			sar_mission_state_changed.emit("vn8618", "takeoff", "VN-8618 cất cánh khẩn cấp bay ra hiện trường SAR!")
			_set_phase("sar_takeoff")
		else:
			_set_phase("takeoff_island")


func _tick_takeoff_island(dt: float) -> void:
	_rotor_rpm = 1.0
	_update_sling_visual(0.0, false)
	if _has_helipad_clearance and _helipad_clearance_purpose != "LANDING" and (global_position.y - PAD_TRUONG_SA_SUPPLY.y) > HELIPAD_CLEAR_ALT_M:
		_release_helipad_clearance()
	var dest_pad := _get_active_dest_pad()
	var to_dest := Vector2(dest_pad.x - global_position.x, dest_pad.z - global_position.z)
	var dest_dir := to_dest / maxf(to_dest.length(), 0.001)
	var target_yaw := atan2(-dest_dir.x, -dest_dir.y)

	if _sub_phase == 0:
		# Sub-phase 0: Gentle 1.2 m/s lift to 5.5m AGL + 2.0s IGE hover check
		var hover_y := PAD_TRUONG_SA_SUPPLY.y + HOVER_CHECK_AGL_M
		var dy := hover_y - global_position.y
		var sway_x := 0.0
		var sway_z := 0.0
		if dy <= 0.30:
			_sub_timer += dt
			sway_x = sin(_anim_t * 1.05) * 0.07
			sway_z = cos(_anim_t * 0.88) * 0.07
		var des_vx := clampf((PAD_TRUONG_SA_SUPPLY.x + sway_x - global_position.x) * 1.2, -1.4, 1.4)
		var des_vz := clampf((PAD_TRUONG_SA_SUPPLY.z + sway_z - global_position.z) * 1.2, -1.4, 1.4)
		var des_vy := clampf(dy * 1.15, -1.0, 1.20)
		_step_flight_kinematics(Vector3(des_vx, des_vy, des_vz), 1.6, 1.6, 1.4, target_yaw, true, dt)
		global_position.y = maxf(global_position.y, PAD_TRUONG_SA_SUPPLY.y)
		if _sub_timer >= HOVER_CHECK_HOLD_SEC:
			_sub_phase = 1
			_sub_timer = 0.0
	else:
		# Sub-phase 1: Translational lift forward climb (2.2 m/s^2 accel, 3.5 m/s climb)
		var lift_ramp := clampf(0.50 + Vector2(_vel.x, _vel.z).length() / 18.0, 0.50, 1.0)
		var des_vy := clampf((TAKEOFF_ALT_Y + 8.0 - global_position.y) * 0.65, 0.8, 3.50 * lift_ramp)
		var desired_vel := Vector3(dest_dir.x * CRUISE_SPEED_MPS, des_vy, dest_dir.y * CRUISE_SPEED_MPS)
		_step_flight_kinematics(desired_vel, 2.2, 1.8, 1.8, target_yaw, false, dt)
		if global_position.y >= TAKEOFF_ALT_Y - 0.15:
			_set_phase("cruise_to_dk1")


func _tick_cruise_to_dk1(dt: float) -> void:
	_rotor_rpm = 1.0
	_update_sling_visual(0.0, false)
	var dest_pad := _get_active_dest_pad()
	var cruise_y := _get_active_outbound_alt()
	var to_xz := Vector2(dest_pad.x - global_position.x, dest_pad.z - global_position.z)
	var hdist := to_xz.length()
	var dir := to_xz / maxf(hdist, 0.001)

	# Smoothly pre-descend between 680..500m onto 8.0 deg glideslope entry so approach has ZERO nose dive!
	var hover_goal_y := dest_pad.y + APPROACH_HOVER_AGL_M
	var glide_entry_y := minf(hover_goal_y + APPROACH_TRIGGER_DIST_M * APPROACH_GLIDE_TAN, cruise_y)
	var target_y := cruise_y
	if hdist < 680.0:
		var pre_u := clampf((680.0 - hdist) / 180.0, 0.0, 1.0)
		target_y = lerpf(cruise_y, glide_entry_y, pre_u * pre_u * (3.0 - 2.0 * pre_u))

	var des_hspd := AviationKinematics.approach_speed_profile(hdist, CRUISE_SPEED_MPS, APPROACH_DECEL_MPS2, 0.0)
	var des_vy := clampf((target_y - global_position.y) * 0.70, -2.5, 3.50)
	var desired_vel := Vector3(dir.x * des_hspd, des_vy, dir.y * des_hspd)
	var target_yaw := atan2(-dir.x, -dir.y) if hdist > 8.0 else _cur_yaw
	_step_flight_kinematics(desired_vel, 2.2, 1.9, 1.8, target_yaw, false, dt)

	if hdist <= APPROACH_TRIGGER_DIST_M:
		_set_phase("approach_dk1")


func _tick_approach_dk1(dt: float) -> void:
	_rotor_rpm = 1.0
	_update_sling_visual(0.0, false)

	# Continuous 2-way safety check: if Commander's EC-225 is within 35m of target pad, yield seamlessly to hover-sling!
	var want_sling := is_player_heli_occupying_dest(35.0)
	if want_sling != _use_hover_sling:
		_use_hover_sling = want_sling
		if _use_hover_sling and _sub_phase == 1:
			# Smoothly break off final pad touchdown and drift to hover-sling without snap
			_sub_phase = 0
	var goal_pos := _get_active_hover_sling_pos() if _use_hover_sling else _get_active_dest_pad()
	var cruise_y := _get_active_outbound_alt()
	var to_xz := Vector2(goal_pos.x - global_position.x, goal_pos.z - global_position.z)
	var hdist := to_xz.length()
	var dir := to_xz / maxf(hdist, 0.001)
	var final_yaw := HOVER_SLING_YAW if _use_hover_sling else _get_active_parked_yaw()

	if _sub_phase == 0:
		# Sub-phase 0: 8.0 deg glideslope (sink <= 3.2 m/s), 1.7 m/s^2 braking -> +10 deg nose-up flare into hover!
		var hover_y := goal_pos.y if _use_hover_sling else (goal_pos.y + APPROACH_HOVER_AGL_M)
		var speed_cap := 5.5 if (_use_hover_sling and hdist < 42.0) else CRUISE_SPEED_MPS
		var des_hspd := AviationKinematics.approach_speed_profile(hdist, speed_cap, APPROACH_DECEL_MPS2, 0.0)
		if hdist < 6.0:
			des_hspd = minf(des_hspd, hdist * 0.85)
		var glide_y := minf(hover_y + hdist * APPROACH_GLIDE_TAN, cruise_y)
		var des_vy := clampf((glide_y - global_position.y) * 0.90, -MAX_APPROACH_SINK_MPS, 2.2)
		var desired_vel := Vector3(dir.x * des_hspd, des_vy, dir.y * des_hspd)
		var target_yaw := final_yaw
		var pedal_only := true
		if hdist > 28.0:
			target_yaw = atan2(-dir.x, -dir.y)
			pedal_only = false
		_step_flight_kinematics(desired_vel, 2.2, 1.9, 1.8, target_yaw, pedal_only, dt)

		var h_spd := Vector2(_vel.x, _vel.z).length()
		if hdist <= 1.8 and absf(global_position.y - hover_y) <= 1.5 and h_spd <= 1.8:
			if _use_hover_sling:
				_set_phase("unloading_dk1")
			else:
				_sub_phase = 1
				_sub_timer = 0.0
	else:
		# Sub-phase 1: Cushioned IGE final vertical descent (0.45 m/s touchdown, zero snaps!)
		var h_agl := maxf(global_position.y - goal_pos.y, 0.0)
		var sink := AviationKinematics.ground_effect_sink_rate(h_agl, 1.65, 0.90, 0.45)
		var center_spd := minf(hdist * 1.10, 3.0)
		var des_hx := dir.x * center_spd if hdist > 0.02 else 0.0
		var des_hz := dir.y * center_spd if hdist > 0.02 else 0.0
		var des_vy := -sink
		_step_flight_kinematics(Vector3(des_hx, des_vy, des_hz), 1.6, 1.6, 1.5, final_yaw, true, dt)
		global_position.y = maxf(global_position.y, goal_pos.y)

		var yaw_ok := absf(angle_difference(_cur_yaw, final_yaw)) <= 0.14 or _sub_timer >= 9.0
		_sub_timer += dt
		if h_agl <= 0.06 and hdist <= 0.45 and yaw_ok:
			global_position.y = goal_pos.y
			_vel = Vector3.ZERO
			_accel = Vector3.ZERO
			_set_phase("unloading_dk1")


func _tick_unloading_dk1(dt: float) -> void:
	var dest_pad := _get_active_dest_pad()
	var hover_base := _get_active_hover_sling_pos()
	var deck_y := _get_active_sling_deck_y()

	if _use_hover_sling:
		_rotor_rpm = AviationKinematics.smooth_spool_rpm(_rotor_rpm, 1.0, 4.0, SPOOL_DOWN_DURATION, dt)
		var hover_pt := hover_base + Vector3(
			sin(_anim_t * 0.85) * 0.08,
			sin(_anim_t * 1.35) * 0.18,
			cos(_anim_t * 0.72) * 0.16
		)
		var diff := hover_pt - global_position
		var h_diff := Vector2(diff.x, diff.z)
		var h_dist := h_diff.length()
		var drift_spd := minf(h_dist * 1.15, 5.5)
		var des_hx := (h_diff.x / maxf(h_dist, 0.001)) * drift_spd if h_dist > 0.02 else 0.0
		var des_hz := (h_diff.y / maxf(h_dist, 0.001)) * drift_spd if h_dist > 0.02 else 0.0
		var des_vy := clampf(diff.y * 1.25, -1.8, 2.4)
		_step_flight_kinematics(Vector3(des_hx, des_vy, des_hz), 1.6, 1.6, 1.5, HOVER_SLING_YAW, true, dt)

		# Winch timeline across 22.0s: lower (0..6.5s) -> release/hoist at deck (6.5s) -> retract (11..19.5s)
		# Per-sortie _pallet_dropped guard guarantees cargo pallet is NEVER shown or dropped twice!
		var min_cable := 12.0 if _active_dest_id == "oil_rig" else 16.0
		var max_cable := maxf((global_position.y + WINCH_BOOM_TIP_LOCAL.y) - (deck_y + 0.84), min_cable)
		var near_hover := global_position.distance_to(hover_base) <= 4.0
		if not near_hover:
			_sling_len = move_toward(_sling_len, 0.0, 8.0 * dt)
			_update_sling_visual(_sling_len, false)
		elif _phase_timer < 6.5:
			var u_dn := clampf(_phase_timer / 6.5, 0.0, 1.0)
			_sling_len = lerpf(0.0, max_cable, u_dn)
			_update_sling_visual(_sling_len, not _pallet_dropped)
		elif _phase_timer < 11.0:
			if not _pallet_dropped and not _delivery_done_this_sortie:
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
		# If Commander's EC-225 enters within 35m of pad while VN-8618 is parked, immediately lift into hover-sling!
		if is_player_heli_occupying_dest(35.0):
			_use_hover_sling = true
			if _active_dest_id == "oil_rig":
				radio_announced.emit("[KHÔNG QUÂN HẢI QUÂN] VN-8618 cất cánh nhường sàn đáp H ĐẠI HÙNG-TS cho trực thăng Thủ Trưởng, chuyển sang treo cẩu góc Đông Bắc!")
			else:
				radio_announced.emit("[KHÔNG QUÂN HẢI QUÂN] VN-8618 cất cánh nhường sàn đáp H DK1/15 cho trực thăng Thủ Trưởng, chuyển sang treo cẩu phía Đông!")
		else:
			# Landed cleanly on destination Helipad H
			global_position = global_position.move_toward(dest_pad, 1.5 * dt)
			_vel = Vector3.ZERO
			_accel = Vector3.ZERO
			_cur_yaw_rate = 0.0
			_cur_yaw = lerp_angle(_cur_yaw, _get_active_parked_yaw(), clampf(dt * 3.0, 0.0, 1.0))
			_cur_pitch = lerpf(_cur_pitch, 0.0, clampf(dt * 4.0, 0.0, 1.0))
			_cur_roll = lerpf(_cur_roll, 0.0, clampf(dt * 4.0, 0.0, 1.0))
			_update_sling_visual(0.0, false)
			var target_rpm := 0.65 if _phase_timer < 16.5 else 1.0
			_rotor_rpm = AviationKinematics.smooth_spool_rpm(_rotor_rpm, target_rpm, 5.5, 6.5, dt)
			if _phase_timer >= 4.0 and not _pallet_dropped and not _delivery_done_this_sortie:
				_deliver_resupply_cargo()

	if _phase_timer >= UNLOADING_DURATION and _rotor_rpm >= 0.98:
		if not _pallet_dropped and not _delivery_done_this_sortie:
			_deliver_resupply_cargo()
		_rotor_rpm = 1.0
		_sling_len = 0.0
		_update_sling_visual(0.0, false)
		_set_phase("return_to_island")


func _deliver_resupply_cargo() -> void:
	if _pallet_dropped or _delivery_done_this_sortie:
		return
	_pallet_dropped = true
	_delivery_done_this_sortie = true
	_deliveries_count += 1
	if _active_dest_id == "oil_rig":
		match _active_mission_kind:
			"crew_change":
				radio_announced.emit("[KHÔNG QUÂN HẢI QUÂN] VN-8618 đã bàn giao kíp kỹ sư mới & đón ca nghỉ tại Giàn Khoan ĐẠI HÙNG-TS, chuẩn bị bay về Trường Sa!")
			"rig_medevac":
				radio_announced.emit("[KHÔNG QUÂN HẢI QUÂN] VN-8618 đã tiếp nhận an toàn bệnh nhân cấp cứu tại Giàn ĐẠI HÙNG-TS, lập tức bay gấp về Bệnh Xá Trường Sa!")
			"storm_evac":
				radio_announced.emit("[KHÔNG QUÂN HẢI QUÂN] VN-8618 đã đón toàn bộ kíp kỹ sư sơ tán bão lên khoang từ Giàn ĐẠI HÙNG-TS, vượt bão bay về Trường Sa!")
			_:
				radio_announced.emit("[KHÔNG QUÂN HẢI QUÂN] VN-8618 đã giao an toàn vật tư kỹ thuật & nhu yếu phẩm tới Giàn Khoan ĐẠI HÙNG-TS!")
		return
	if _dk1_platform != null and is_instance_valid(_dk1_platform) and _dk1_platform.has_method("set_resupply_crates_visible"):
		_dk1_platform.call("set_resupply_crates_visible", true)
	radio_announced.emit("[KHÔNG QUÂN HẢI QUÂN] VN-8618 đã giao an toàn 2 kiện lương thực, rau xanh & thư đất liền tới Nhà Giàn DK1/15!")


func _tick_return_to_island(dt: float) -> void:
	_rotor_rpm = 1.0
	_update_sling_visual(0.0, false)

	var to_xz := Vector2(PAD_TRUONG_SA_SUPPLY.x - global_position.x, PAD_TRUONG_SA_SUPPLY.z - global_position.z)
	var hdist := to_xz.length()
	var dir := to_xz / maxf(hdist, 0.001)
	var target_yaw := atan2(-dir.x, -dir.y) if hdist > 8.0 else _cur_yaw
	var depart_alt := 56.0 if _active_dest_id == "oil_rig" else 48.0

	if _sub_phase == 0:
		# Sub-phase 0: 5.5m IGE hover check (2.0s) when lifting off DK1/Rig pad, or 1.0s stabilization from hover-sling
		var base_pad := _get_active_hover_sling_pos() if _use_hover_sling else _get_active_dest_pad()
		var hover_y := base_pad.y if _use_hover_sling else (base_pad.y + HOVER_CHECK_AGL_M)
		var hold_req := 1.0 if _use_hover_sling else HOVER_CHECK_HOLD_SEC
		var dy := hover_y - global_position.y
		if absf(dy) <= 0.45:
			_sub_timer += dt
		var des_vx := clampf((base_pad.x - global_position.x) * 1.2, -1.5, 1.5)
		var des_vz := clampf((base_pad.z - global_position.z) * 1.2, -1.5, 1.5)
		var des_vy := clampf(dy * 1.15, -1.0, 1.20)
		_step_flight_kinematics(Vector3(des_vx, des_vy, des_vz), 1.6, 1.6, 1.4, target_yaw, true, dt)
		if _sub_timer >= hold_req:
			_sub_phase = 1
			_sub_timer = 0.0
		return

	if _sub_phase == 1:
		# Sub-phase 1: Translational lift climb safely clearing 48m Oil Rig derrick -> 56m (DK1 -> 48m)
		var climb_hspd := 18.0 if (_active_dest_id == "oil_rig" and global_position.y < 52.0) else CRUISE_SPEED_MPS
		var lift_ramp := clampf(0.55 + Vector2(_vel.x, _vel.z).length() / 16.0, 0.55, 1.0)
		var des_vy := clampf((depart_alt + 6.0 - global_position.y) * 0.75, 0.8, 3.50 * lift_ramp)
		var desired_vel := Vector3(dir.x * climb_hspd, des_vy, dir.y * climb_hspd)
		_step_flight_kinematics(desired_vel, 2.2, 1.8, 1.8, target_yaw, false, dt)
		if global_position.y >= depart_alt - 0.35:
			_return_cleared_dk1 = true
			_sub_phase = 2
			_sub_timer = 0.0
		return

	# Sub-phase 2: Cruise at Y = 118.0m, 40.0 m/s back to Truong Sa Lon supply pad with gentle pre-descent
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
		var h_vy := clampf((ISLAND_HOLD_CENTER.y - global_position.y) * 0.75, -2.2, 2.5)
		var h_vel_now := Vector2(_vel.x, _vel.z)
		var h_yaw := atan2(-h_vel_now.x, -h_vel_now.y) if h_vel_now.length() > 3.0 else atan2(-h_dir.x, -h_dir.y)
		_step_flight_kinematics(Vector3(h_dir.x * ISLAND_HOLD_SPEED_MPS, h_vy, h_dir.y * ISLAND_HOLD_SPEED_MPS), 2.2, 1.9, 1.5, h_yaw, false, dt)
		_atc_retry_t -= dt
		if _atc_retry_t <= 0.0:
			_atc_retry_t = 0.85
			if _request_helipad_clearance("LANDING"):
				_waiting_helipad_landing = false
				_hold_announced = false
				_set_phase("landing_island")
		return

	var hover_goal_y := PAD_TRUONG_SA_SUPPLY.y + APPROACH_HOVER_AGL_M
	var glide_entry_y := minf(hover_goal_y + APPROACH_TRIGGER_DIST_M * APPROACH_GLIDE_TAN, CRUISE_RETURN_Y)
	var target_y := CRUISE_RETURN_Y
	if hdist < 780.0:
		var pre_u := clampf((780.0 - hdist) / 280.0, 0.0, 1.0)
		target_y = lerpf(CRUISE_RETURN_Y, glide_entry_y, pre_u * pre_u * (3.0 - 2.0 * pre_u))

	var des_hspd := AviationKinematics.approach_speed_profile(hdist, CRUISE_SPEED_MPS, APPROACH_DECEL_MPS2, 0.0)
	var des_vy := clampf((target_y - global_position.y) * 0.70, -2.5, 3.50)
	var desired_vel := Vector3(dir.x * des_hspd, des_vy, dir.y * des_hspd)
	_step_flight_kinematics(desired_vel, 2.2, 1.9, 1.8, target_yaw, false, dt)

	if hdist <= APPROACH_TRIGGER_DIST_M:
		if _request_helipad_clearance("LANDING"):
			_waiting_helipad_landing = false
			_hold_announced = false
			_set_phase("landing_island")
		else:
			_waiting_helipad_landing = true
			_atc_retry_t = 0.85
			var rel_hold := Vector2(global_position.x - ISLAND_HOLD_CENTER.x, global_position.z - ISLAND_HOLD_CENTER.z)
			_hold_orbit_angle = atan2(rel_hold.y, rel_hold.x)
			if not _hold_announced:
				_hold_announced = true
				if _is_held_by_commander():
					radio_announced.emit("[KHÔNG QUÂN HẢI QUÂN] VN-8618 bay chờ ngoài khơi theo lệnh Thủ trưởng (HOLD)!")
				else:
					radio_announced.emit("[KHÔNG QUÂN HẢI QUÂN] VN-8618 bay vòng chờ huấn lệnh hạ cánh ATC Sân đỗ H!")


func _tick_sar_takeoff(dt: float) -> void:
	_rotor_rpm = 1.0
	_update_sling_visual(0.0, false)
	if _has_helipad_clearance and _helipad_clearance_purpose != "LANDING" and (global_position.y - PAD_TRUONG_SA_SUPPLY.y) > HELIPAD_CLEAR_ALT_M:
		_release_helipad_clearance()
	var into_wind_yaw := _get_into_wind_yaw()
	var hover_goal := _compute_hoist_hover_world_pos(_sar_target_xz, into_wind_yaw)
	var to_dest := Vector2(hover_goal.x - global_position.x, hover_goal.z - global_position.z)
	var dest_dir := to_dest / maxf(to_dest.length(), 0.001)
	var target_yaw := atan2(-dest_dir.x, -dest_dir.y)

	if _sub_phase == 0:
		var hover_y := PAD_TRUONG_SA_SUPPLY.y + HOVER_CHECK_AGL_M
		var dy := hover_y - global_position.y
		var sway_x := 0.0
		var sway_z := 0.0
		if dy <= 0.30:
			_sub_timer += dt
			sway_x = sin(_anim_t * 1.05) * 0.07
			sway_z = cos(_anim_t * 0.88) * 0.07
		var des_vx := clampf((PAD_TRUONG_SA_SUPPLY.x + sway_x - global_position.x) * 1.2, -1.4, 1.4)
		var des_vz := clampf((PAD_TRUONG_SA_SUPPLY.z + sway_z - global_position.z) * 1.2, -1.4, 1.4)
		var des_vy := clampf(dy * 1.15, -1.0, 1.20)
		_step_flight_kinematics(Vector3(des_vx, des_vy, des_vz), 1.6, 1.6, 1.4, target_yaw, true, dt)
		global_position.y = maxf(global_position.y, PAD_TRUONG_SA_SUPPLY.y)
		if _sub_timer >= HOVER_CHECK_HOLD_SEC:
			_sub_phase = 1
			_sub_timer = 0.0
	else:
		var lift_ramp := clampf(0.50 + Vector2(_vel.x, _vel.z).length() / 18.0, 0.50, 1.0)
		var des_vy := clampf((TAKEOFF_ALT_Y + 8.0 - global_position.y) * 0.65, 0.8, 3.50 * lift_ramp)
		var desired_vel := Vector3(dest_dir.x * CRUISE_SPEED_MPS, des_vy, dest_dir.y * CRUISE_SPEED_MPS)
		_step_flight_kinematics(desired_vel, 2.2, 1.8, 1.8, target_yaw, false, dt)
		if global_position.y >= TAKEOFF_ALT_Y - 0.15:
			sar_mission_state_changed.emit("vn8618", "outbound", "VN-8618 đang bay hành trình ra hiện trường cứu hộ!")
			_set_phase("sar_outbound")


func _tick_sar_outbound(dt: float) -> void:
	_rotor_rpm = 1.0
	_update_sling_visual(0.0, false)
	var into_wind_yaw := _get_into_wind_yaw()
	var hover_goal := _compute_hoist_hover_world_pos(_sar_target_xz, into_wind_yaw)
	var to_xz := Vector2(hover_goal.x - global_position.x, hover_goal.z - global_position.z)
	var hdist := to_xz.length()
	var dir := to_xz / maxf(hdist, 0.001)

	var glide_y := minf(hover_goal.y + hdist * APPROACH_GLIDE_TAN, SAR_CRUISE_ALT_M)
	var des_hspd := AviationKinematics.approach_speed_profile(hdist, CRUISE_SPEED_MPS, APPROACH_DECEL_MPS2, 0.0)
	if hdist < 10.0:
		des_hspd = minf(des_hspd, hdist * 0.85)
	var des_vy := clampf((glide_y - global_position.y) * 0.85, -MAX_APPROACH_SINK_MPS, 3.5)
	var target_yaw := into_wind_yaw if hdist < 32.0 else atan2(-dir.x, -dir.y)
	_step_flight_kinematics(Vector3(dir.x * des_hspd, des_vy, dir.y * des_hspd), 2.2, 1.9, 1.8, target_yaw, hdist < 32.0, dt)

	var h_spd := Vector2(_vel.x, _vel.z).length()
	if hdist <= 12.0 and absf(global_position.y - hover_goal.y) <= 4.0 and h_spd <= 4.5:
		_sar_hoist_started = false
		_sar_hover_stable_t = 0.0
		sar_mission_state_changed.emit("vn8618", "hoisting", "VN-8618 bay treo ngược gió 16m trên sóng, mở cửa thả cáp tời cứu hộ!")
		_set_phase("sar_hoisting")


func _tick_sar_hoisting(dt: float) -> void:
	_rotor_rpm = 1.0
	_update_sling_visual(0.0, false)
	_sar_hover_stable_t += dt
	var into_wind_yaw := _get_into_wind_yaw()
	var hover_goal := _compute_hoist_hover_world_pos(_sar_target_xz, into_wind_yaw)
	var sway := Vector3(sin(_anim_t * 0.88) * 0.14, sin(_anim_t * 1.22) * 0.16, cos(_anim_t * 0.76) * 0.14)
	var diff := (hover_goal + sway) - global_position
	var h_diff := Vector2(diff.x, diff.z)
	var h_dist := h_diff.length()
	var drift_spd := minf(h_dist * 1.25, 5.5)
	var des_vx := (h_diff.x / maxf(h_dist, 0.001)) * drift_spd if h_dist > 0.03 else 0.0
	var des_vz := (h_diff.y / maxf(h_dist, 0.001)) * drift_spd if h_dist > 0.03 else 0.0
	var des_vy := clampf(diff.y * 1.35, -2.0, 2.5)
	_step_flight_kinematics(Vector3(des_vx, des_vy, des_vz), 1.8, 1.8, 1.6, into_wind_yaw, true, dt)

	if not _sar_hoist_started:
		var ready_to_hoist := (h_dist <= 3.5 and absf(diff.y) <= 2.2) or _sar_hover_stable_t >= 4.0
		if ready_to_hoist and _sar_hoist_kit != null and is_instance_valid(_sar_hoist_kit):
			_sar_hoist_started = true
			_sar_hoist_kit.start_hoist_sequence(
				_sar_target_xz,
				Callable(self, "_on_sar_victim_attached"),
				Callable(self, "_on_sar_hoist_complete")
			)


func _tick_sar_return(dt: float) -> void:
	_rotor_rpm = 1.0
	_update_sling_visual(0.0, false)

	var to_xz := Vector2(PAD_TRUONG_SA_SUPPLY.x - global_position.x, PAD_TRUONG_SA_SUPPLY.z - global_position.z)
	var hdist := to_xz.length()
	var dir := to_xz / maxf(hdist, 0.001)
	var target_yaw := atan2(-dir.x, -dir.y) if hdist > 8.0 else _cur_yaw

	if _sub_phase == 0:
		var lift_ramp := clampf(0.55 + Vector2(_vel.x, _vel.z).length() / 18.0, 0.55, 1.0)
		var des_vy := clampf((SAR_CRUISE_ALT_M - global_position.y) * 0.72, 0.5, 3.5 * lift_ramp)
		var des_hspd := AviationKinematics.approach_speed_profile(hdist, CRUISE_SPEED_MPS, APPROACH_DECEL_MPS2, 0.0)
		_step_flight_kinematics(Vector3(dir.x * des_hspd, des_vy, dir.y * des_hspd), 2.2, 1.9, 1.8, target_yaw, false, dt)
		if global_position.y >= SAR_CRUISE_ALT_M - 4.0 or hdist <= APPROACH_TRIGGER_DIST_M:
			_sub_phase = 1
			_sub_timer = 0.0
		return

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
		var h_vy := clampf((ISLAND_HOLD_CENTER.y - global_position.y) * 0.75, -2.2, 2.5)
		var h_vel_now := Vector2(_vel.x, _vel.z)
		var h_yaw := atan2(-h_vel_now.x, -h_vel_now.y) if h_vel_now.length() > 3.0 else atan2(-h_dir.x, -h_dir.y)
		_step_flight_kinematics(Vector3(h_dir.x * ISLAND_HOLD_SPEED_MPS, h_vy, h_dir.y * ISLAND_HOLD_SPEED_MPS), 2.2, 1.9, 1.5, h_yaw, false, dt)
		_atc_retry_t -= dt
		if _atc_retry_t <= 0.0:
			_atc_retry_t = 0.85
			if _request_helipad_clearance("LANDING"):
				_waiting_helipad_landing = false
				_hold_announced = false
				_set_phase("landing_island")
		return

	var hover_goal_y := PAD_TRUONG_SA_SUPPLY.y + APPROACH_HOVER_AGL_M
	var glide_entry_y := minf(hover_goal_y + APPROACH_TRIGGER_DIST_M * APPROACH_GLIDE_TAN, SAR_CRUISE_ALT_M)
	var target_y := SAR_CRUISE_ALT_M
	if hdist < 760.0:
		var pre_u := clampf((760.0 - hdist) / 260.0, 0.0, 1.0)
		target_y = lerpf(SAR_CRUISE_ALT_M, glide_entry_y, pre_u * pre_u * (3.0 - 2.0 * pre_u))
	var des_hspd := AviationKinematics.approach_speed_profile(hdist, CRUISE_SPEED_MPS, APPROACH_DECEL_MPS2, 0.0)
	var des_vy := clampf((target_y - global_position.y) * 0.72, -2.5, 3.5)
	_step_flight_kinematics(Vector3(dir.x * des_hspd, des_vy, dir.y * des_hspd), 2.2, 1.9, 1.8, target_yaw, false, dt)

	if hdist <= APPROACH_TRIGGER_DIST_M:
		if _request_helipad_clearance("LANDING"):
			_waiting_helipad_landing = false
			_hold_announced = false
			_set_phase("landing_island")
		else:
			_waiting_helipad_landing = true
			_atc_retry_t = 0.85
			var rel_hold := Vector2(global_position.x - ISLAND_HOLD_CENTER.x, global_position.z - ISLAND_HOLD_CENTER.z)
			_hold_orbit_angle = atan2(rel_hold.y, rel_hold.x)


func _tick_landing_island(dt: float) -> void:
	_rotor_rpm = 1.0
	_update_sling_visual(0.0, false)

	var to_xz := Vector2(PAD_TRUONG_SA_SUPPLY.x - global_position.x, PAD_TRUONG_SA_SUPPLY.z - global_position.z)
	var hdist := to_xz.length()
	var dir := to_xz / maxf(hdist, 0.001)

	if _sub_phase == 0:
		# Sub-phase 0: 8.0 deg glideslope (sink <= 3.2 m/s), 1.7 m/s^2 braking -> +10 deg nose-up flare to 7.0m hover!
		var hover_y := PAD_TRUONG_SA_SUPPLY.y + APPROACH_HOVER_AGL_M
		var des_hspd := AviationKinematics.approach_speed_profile(hdist, CRUISE_SPEED_MPS, APPROACH_DECEL_MPS2, 0.0)
		if hdist < 6.0:
			des_hspd = minf(des_hspd, hdist * 0.85)
		var glide_y := minf(hover_y + hdist * APPROACH_GLIDE_TAN, CRUISE_RETURN_Y)
		var des_vy := clampf((glide_y - global_position.y) * 0.90, -MAX_APPROACH_SINK_MPS, 2.0)
		var desired_vel := Vector3(dir.x * des_hspd, des_vy, dir.y * des_hspd)

		var target_yaw := PARKED_YAW_ISLAND
		var pedal_only := true
		if hdist > 28.0:
			target_yaw = atan2(-dir.x, -dir.y)
			pedal_only = false
		_step_flight_kinematics(desired_vel, 2.2, 1.9, 1.8, target_yaw, pedal_only, dt)

		var h_spd := Vector2(_vel.x, _vel.z).length()
		if hdist <= 1.8 and absf(global_position.y - hover_y) <= 1.5 and h_spd <= 1.8:
			_sub_phase = 1
			_sub_timer = 0.0
	else:
		# Sub-phase 1: Cushioned IGE final descent (0.45 m/s touchdown, zero snaps!)
		var h_agl := maxf(global_position.y - PAD_TRUONG_SA_SUPPLY.y, 0.0)
		var sink := AviationKinematics.ground_effect_sink_rate(h_agl, 1.65, 0.90, 0.45)
		var center_spd := minf(hdist * 1.10, 3.0)
		var des_hx := dir.x * center_spd if hdist > 0.02 else 0.0
		var des_hz := dir.y * center_spd if hdist > 0.02 else 0.0
		_step_flight_kinematics(Vector3(des_hx, -sink, des_hz), 1.6, 1.6, 1.5, PARKED_YAW_ISLAND, true, dt)
		global_position.y = maxf(global_position.y, PAD_TRUONG_SA_SUPPLY.y)

		var yaw_ok := absf(angle_difference(_cur_yaw, PARKED_YAW_ISLAND)) <= 0.14 or _sub_timer >= 9.0
		_sub_timer += dt
		if h_agl <= 0.06 and hdist <= 0.45 and yaw_ok:
			global_position.y = PAD_TRUONG_SA_SUPPLY.y
			_vel = Vector3.ZERO
			_accel = Vector3.ZERO
			_complete_sortie_at_island()


func _complete_sortie_at_island() -> void:
	_release_helipad_clearance()
	var was_sar := _sar_active
	var had_sar_victim := _sar_victim_secured
	var sar_info := _sar_victim_info.duplicate(true)
	_sar_active = false
	_sar_hoist_started = false
	_sar_victim_secured = false
	_sar_victim_info.clear()
	_sar_on_victim_attached = Callable()

	var done_dest := _active_dest_id
	var done_kind := _active_mission_kind
	_active_dest_id = "dk1"
	_active_mission_kind = "supply"
	_pallet_dropped = false
	_delivery_done_this_sortie = false
	_set_phase("parked_island")

	if was_sar:
		if had_sar_victim:
			sar_mission_state_changed.emit("vn8618", "landed", "VN-8618 đã đưa nạn nhân hạ cánh an toàn tại Sân đỗ Tiếp tế Trường Sa!")
			sar_victim_landed_at_airfield.emit("vn8618", SAR_AMBULANCE_PICKUP_POS, sar_info)
			radio_announced.emit("[KHÔNG QUÂN HẢI QUÂN] VN-8618 đã đưa nạn nhân SAR về tới Trường Sa an toàn! Xe Cấp Cứu 115 đang ra đón.")
		else:
			radio_announced.emit("[KHÔNG QUÂN HẢI QUÂN] VN-8618 đã hạ cánh an toàn tại Sân đỗ Tiếp tế Trường Sa.")
		return

	if done_dest == "oil_rig":
		match done_kind:
			"crew_change":
				if _oil_gas_mgr == null or not is_instance_valid(_oil_gas_mgr):
					_oil_gas_mgr = get_node_or_null("/root/OilGasManager")
				var rot_cnt := _deliveries_count
				if _oil_gas_mgr != null and is_instance_valid(_oil_gas_mgr):
					if _oil_gas_mgr.has_method("notify_shift_rotation_completed"):
						_oil_gas_mgr.call("notify_shift_rotation_completed")
					else:
						_oil_gas_mgr.set("shift_rotations_completed", int(_oil_gas_mgr.get("shift_rotations_completed")) + 1)
					rot_cnt = int(_oil_gas_mgr.get("shift_rotations_completed"))
				radio_announced.emit("[KHÔNG QUÂN HẢI QUÂN] VN-8618 hoàn tất bay THAY CA KỸ SƯ Giàn ĐẠI HÙNG-TS an toàn về Trường Sa (Ca luân phiên #%d)!" % rot_cnt)
			"rig_medevac":
				if _life_events == null or not is_instance_valid(_life_events):
					_life_events = get_node_or_null("/root/IslandLifeEvents")
				if _life_events != null and is_instance_valid(_life_events):
					if _life_events.has_method("mark_oil_medevac_dispatched") and not bool(_life_events.get("oil_medevac_dispatched")):
						_life_events.call("mark_oil_medevac_dispatched")
					if _life_events.has_method("resolve_oil_medevac"):
						_life_events.call("resolve_oil_medevac", true)
				radio_announced.emit("[KHÔNG QUÂN HẢI QUÂN] VN-8618 đã đưa bệnh nhân cấp cứu từ Giàn ĐẠI HÙNG-TS về tới Trường Sa an toàn, bàn giao ngay cho Bệnh Xá Quân Dân Y!")
			"storm_evac":
				radio_announced.emit("[KHÔNG QUÂN HẢI QUÂN] VN-8618 đã hoàn tất SƠ TÁN BÃO an toàn toàn bộ kíp kỹ sư Giàn ĐẠI HÙNG-TS về Đảo Trường Sa Lớn!")
			_:
				radio_announced.emit("[KHÔNG QUÂN HẢI QUÂN] Trực thăng VN-8618 đã hoàn tất tiếp tế Giàn ĐẠI HÙNG-TS và hạ cánh an toàn tại Sân đỗ Trường Sa!")
	else:
		radio_announced.emit("[KHÔNG QUÂN HẢI QUÂN] Trực thăng VN-8618 đã hạ cánh an toàn tại Sân đỗ Tiếp tế Trường Sa!")


func _apply_pose() -> void:
	if _hull_root != null:
		_hull_root.rotation_order = EULER_ORDER_YXZ
		_hull_root.rotation = Vector3(_cur_pitch + _torque_shake_pitch, _cur_yaw, _cur_roll + _torque_shake_roll)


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

	if _sar_hoist_kit != null and is_instance_valid(_sar_hoist_kit):
		_sar_hoist_kit.set_rotor_rpm(_rotor_rpm)

	# 3D Spatial Rotor Audio (max_distance = 360m, skipped headless, stopped when parked/muted!)
	if _rotor_audio_3d != null and is_instance_valid(_rotor_audio_3d) and not _is_headless:
		var cam := get_viewport().get_camera_3d()
		var underwater := (cam != null and cam.global_position.y < -1.2)
		var in_interior := (_interior_mgr != null and _interior_mgr.has_method("is_in_interior") and bool(_interior_mgr.call("is_in_interior")))
		var obs_open := (_game_state != null and bool(_game_state.get("aircraft_observer_open")))
		if underwater or (in_interior and not obs_open) or _rotor_rpm < 0.04:
			if _rotor_audio_3d.playing:
				_rotor_audio_3d.volume_db = lerpf(_rotor_audio_3d.volume_db, -68.0, clampf(dt * 6.0, 0.0, 1.0))
				if _rotor_audio_3d.volume_db <= -55.0 or (_phase == "parked_island" and _rotor_rpm < 0.01):
					_rotor_audio_3d.volume_db = -68.0
					_rotor_audio_3d.stop()
		else:
			if not _rotor_audio_3d.playing:
				_rotor_audio_3d.volume_db = -52.0
				_rotor_audio_3d.play()
			var target_db := clampf(-24.0 + _rotor_rpm * 15.5, -45.0, -7.5)
			_rotor_audio_3d.volume_db = lerpf(_rotor_audio_3d.volume_db, target_db, clampf(dt * 4.5, 0.0, 1.0))
			_rotor_audio_3d.pitch_scale = clampf(0.55 + _rotor_rpm * 0.68, 0.50, 1.30)


# ==============================================================================
# VISUAL ASSEMBLY (EC225ModelBuilder "navy_vn8618" + Cargo Winch Sling)
# ==============================================================================
func _build_visuals() -> void:
	_hull_root = Node3D.new()
	_hull_root.name = "VN8618HullRoot"
	add_child(_hull_root)

	# V11.0.0 Jolt 60Hz compound AnimatableBody3D collider matching EC-225 geometry (active whenever AGL <= 4.0m)
	var collider_boxes: Array[Dictionary] = [
		{"pos": Vector3(0.0, 1.25, -5.15), "size": Vector3(2.15, 2.35, 3.10)}, # Nose & cockpit
		{"pos": Vector3(0.0, 1.90, -0.45), "size": Vector3(2.50, 2.70, 6.80)}, # Main cabin
		{"pos": Vector3(0.0, 2.18,  5.95), "size": Vector3(0.90, 1.10, 6.40)}, # Tail boom
		{"pos": Vector3(0.0, 3.15,  8.75), "size": Vector3(0.85, 2.70, 2.35)}, # Vertical tail fin
		{"pos": Vector3(0.0, 2.32,  8.28), "size": Vector3(3.65, 0.72, 1.10)}, # Horizontal stabilizer
		{"pos": Vector3(0.0, 0.70, -0.28), "size": Vector3(3.90, 1.36, 2.85)}, # Sponsons, landing gear & float pods
	]
	_hull_collider_data = AircraftColliderUtils.build_compound_body(_hull_root, "VN8618CompoundCollider", collider_boxes)

	var built: Dictionary = EC225ModelBuilder.spawn_ec225(_hull_root, "navy_vn8618")
	var inst := built.get("root") as Node3D
	if inst != null:
		inst.name = "EC225_VN8618_Model"
	_main_rotor = built.get("main_rotor") as Node3D
	_tail_rotor = built.get("tail_rotor") as Node3D

	# V11.0.0 Maritime SAR Hoist Kit (unified starboard hoist boom, floats, sliding rescue door, wind cable & downwash)
	_sar_hoist_kit = SarHeliHoistKit.new()
	_sar_hoist_kit.name = "VN8618SarHoistKit"
	_hull_root.add_child(_sar_hoist_kit)
	_sar_hoist_kit.setup("navy_vn8618", true)
	if _living_ai != null and is_instance_valid(_living_ai) and _sar_hoist_kit.has_method("bind_living_ai"):
		_sar_hoist_kit.call("bind_living_ai", _living_ai, "pil_vn8618_2")

	_setup_crew_mount()

	# Crisp "VN-8618" side markings on lower fuselage band strictly below cabin windows (culled cleanly > 70m!)
	for sx: float in [-1.0, 1.0]:
		var lbl := Label3D.new()
		lbl.text = "VN-8618"
		lbl.position = Vector3(sx * 1.22, 1.44, -1.65)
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
		lbl.visibility_range_fade_mode = GeometryInstance3D.VISIBILITY_RANGE_FADE_DISABLED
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


func _setup_crew_mount() -> void:
	if _hull_root == null or not is_instance_valid(_hull_root):
		return
	var pilot_ids: PackedStringArray = PackedStringArray(["pil_vn8618_1", "pil_vn8618_2"])
	var slot_defs: Array[Dictionary] = []
	for si in range(EC225ModelBuilder.COCKPIT_SEAT_SLOTS.size()):
		var sd: Dictionary = EC225ModelBuilder.COCKPIT_SEAT_SLOTS[si].duplicate()
		sd["npc_id"] = pilot_ids[si] if si < pilot_ids.size() else ""
		sd["pose"] = "sit_pilot_stick"
		sd["helmet"] = "heli_helmet"
		sd["force_visible"] = false
		slot_defs.append(sd)
	_crew_mount = VehicleCrewVisualMount.new()
	_crew_mount.name = "VN8618_CrewMount"
	add_child(_crew_mount)
	_crew_mount.setup_slots(_hull_root, slot_defs)
	if _living_ai != null and is_instance_valid(_living_ai):
		_crew_mount.bind_living_ai(_living_ai)


func _build_cargo_sling_rig(parent: Node3D) -> void:
	# Cargo sling drops from the unified SarHeliHoistKit starboard boom tip (HOIST_TIP_LOCAL = +1.95, 2.48, -0.35),
	# eliminating duplicate boom geometry & Z-fighting while saving 1 Draw Call!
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
	mi.visibility_range_fade_mode = GeometryInstance3D.VISIBILITY_RANGE_FADE_DISABLED
	parent.add_child(mi)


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
	# Idle voice stays stopped until spin-up/flight (zero idle mixer voices on Metal iOS)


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
