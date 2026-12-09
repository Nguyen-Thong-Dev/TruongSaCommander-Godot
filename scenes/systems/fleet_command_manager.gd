extends Node
class_name FleetCommandManager

## V7.4.0 Wave 6 - Naval Fleet Command & Formation Manager ("Chỉ Huy Biên Đội Hải Quân")
## Coordinates HQ-179 Dinh Tien Hoang, CSB 8002 DN-2000 & Kilo 636 HQ-182:
## - Per-ship Multi-Waypoint GPS queues (1..4 safe clamped waypoints with automatic arrival progression)
## - 4 Automatic Naval Formations (LINE_AHEAD 220m, ECHELON 180m, ESCORT_FLAGSHIP, SCREEN_PERIMETER 320m)
## - 3 Rules of Engagement (PEACEFUL, TRACK_ONLY, WEAPONS_FREE) integrated with LiveFireExerciseDirector & AirspaceC4ISRNetwork
## - Kilo 636 tactical depth selector (0m / 18m / 80m), Ka-27PL & SAR-01 helicopter toggles, and full fleet harbor recall
##
## Metal iOS 30 FPS & Jetsam Guardrails:
## - 0 per-frame heap allocations in _process(); coordination & ROE loop runs on a clean 0.30s tick.
## - 0 dynamic outdoor lights, 0 Unicode emojis or non-ASCII arrows.
## - Full cleanup in _exit_tree() -> 0 ObjectDB leaks.

signal fleet_command_changed()
signal fleet_announcement(msg: String)

# Formation IDs (exact cross-worker contract)
const FORMATION_NONE: String = "NONE"
const FORMATION_LINE_AHEAD: String = "LINE_AHEAD"
const FORMATION_ECHELON: String = "ECHELON"
const FORMATION_ESCORT_FLAGSHIP: String = "ESCORT_FLAGSHIP"
const FORMATION_SCREEN_PERIMETER: String = "SCREEN_PERIMETER"

# ROE IDs (exact cross-worker contract)
const ROE_PEACEFUL: String = "PEACEFUL"
const ROE_TRACK_ONLY: String = "TRACK_ONLY"
const ROE_WEAPONS_FREE: String = "WEAPONS_FREE"

# Ship IDs (exact cross-worker contract)
const SHIP_HQ179: String = "hq179"
const SHIP_CSB8002: String = "csb8002"
const SHIP_CSB8005: String = "csb8005"
const SHIP_KILO636: String = "kilo636"

# Coordination & tactical engagement tuning
const MAX_WAYPOINTS_PER_SHIP: int = 4
const WAYPOINT_ARRIVAL_DIST_M: float = 68.0
const TICK_INTERVAL_SEC: float = 0.30
const LAZY_REF_REFRESH_SEC: float = 2.0

const FORMATION_REISSUE_DIST_M: float = 52.0
const FORMATION_REISSUE_MIN_SEC: float = 1.85
const FORMATION_STATION_HOLD_M: float = 42.0
const SCREEN_RADIUS_M: float = 320.0
const PAIR_MIN_SEP_M: float = 95.0

const LINE_AHEAD_SPACING_M: float = 220.0
const ECHELON_SPACING_M: float = 180.0
const ESCORT_BEAM_M: float = 145.0
const ESCORT_AFT_M: float = 55.0

const HQ179_BERTH_XZ := Vector2(433.0, 65.0)
const TRUONG_SA_CENTER_XZ := Vector2(0.0, -240.0)
const OFFSHORE_STAGING_XZ := Vector2(580.0, 390.0)
const OFFSHORE_SCREEN_FALLBACK_XZ := Vector2(680.0, 420.0)

# ROE weapon envelopes & cinematic salvo cooldowns
const HQ179_RANGE_SAM_M: float = 4200.0
const HQ179_RANGE_KALIBR_M: float = 5200.0
const HQ179_RANGE_ONIKS_M: float = 4800.0
const HQ179_RANGE_130MM_M: float = 2200.0
const HQ179_RANGE_CIWS_M: float = 950.0
const CSB8002_RANGE_76MM_M: float = 1900.0
const KILO636_RANGE_WEAPON_M: float = 3600.0
const KILO636_RANGE_TORPEDO_M: float = 1650.0

const CD_HQ179_VLS_SEC: float = 3.6
const CD_HQ179_GUN_SEC: float = 2.4
const CD_HQ179_CIWS_SEC: float = 4.8
const CD_CSB8002_76MM_SEC: float = 2.6
const CD_KILO636_WEAPON_SEC: float = 4.6
const CD_TRACK_REPORT_SEC: float = 14.0

# Bound world references (nulled cleanly in _exit_tree)
var _hq179: Node = null
var _csb8002: Node = null
var _csb8005: Node = null
var _kilo636: Node = null
var _c4isr_net: Node = null
var _exercise_dir: Node = null

var _game_state: Node = null
var _ocean_physics: Node = null
var _cmd_mgr: Node = null
var _audio_mgr: Node = null

# Active command state
var _active_formation: String = FORMATION_NONE
var _formation_anchor_xz: Vector2 = Vector2.INF
var _active_roe: String = ROE_PEACEFUL
var _kilo_target_depth: float = 0.0

# Pre-allocated waypoint queues (manual user routes + public view arrays for Tablet)
var _manual_wps_hq179: Array[Vector2] = []
var _manual_wps_csb8002: Array[Vector2] = []
var _manual_wps_csb8005: Array[Vector2] = []
var _manual_wps_kilo636: Array[Vector2] = []

var _view_wps_hq179: Array[Vector2] = []
var _view_wps_csb8002: Array[Vector2] = []
var _view_wps_csb8005: Array[Vector2] = []
var _view_wps_kilo636: Array[Vector2] = []
var _waypoints_dict: Dictionary = {}

# Flat formation & dispatch state (0 dict hash allocs in tick)
var _form_goal_hq179: Vector2 = Vector2.INF
var _form_goal_csb8002: Vector2 = Vector2.INF
var _form_goal_csb8005: Vector2 = Vector2.INF
var _form_goal_kilo636: Vector2 = Vector2.INF

var _last_sent_xz_hq179: Vector2 = Vector2.INF
var _last_sent_xz_csb8002: Vector2 = Vector2.INF
var _last_sent_xz_csb8005: Vector2 = Vector2.INF
var _last_sent_xz_kilo636: Vector2 = Vector2.INF

var _last_reissue_hq179: float = -10.0
var _last_reissue_csb8002: float = -10.0
var _last_reissue_csb8005: float = -10.0
var _last_reissue_kilo636: float = -10.0

var _rth_detached_ships: Dictionary = {}

# Timers & ROE cooldowns
var _elapsed_t: float = 0.0
var _tick_accum: float = 0.0
var _lazy_ref_accum: float = 0.0

var _cd_hq179_vls: float = 0.0
var _cd_hq179_gun: float = 0.0
var _cd_hq179_ciws: float = 0.0
var _cd_csb8002: float = 0.0
var _cd_csb8005: float = 0.0
var _cd_kilo636: float = 0.0
var _hq179_prefer_shore_next: bool = false

var _track_report_cd: float = 0.0
var _last_tracked_id: String = ""
var _tracked_contact_summary: String = ""

# Pre-allocated reusable dictionaries (0 per-frame heap allocs!)
var _state_snapshot: Dictionary = {}
var _tmp_target_out: Dictionary = {}


func _ready() -> void:
	name = "FleetCommandManager"
	add_to_group("fleet_command_manager")
	_game_state = get_node_or_null("/root/GameState")
	_ocean_physics = get_node_or_null("/root/OceanPhysics")
	_cmd_mgr = get_node_or_null("/root/IslandCommandManager")
	_audio_mgr = get_node_or_null("/root/AudioManager")
	_init_preallocated_containers()
	if _cmd_mgr != null and _cmd_mgr.has_method("register_fleet_command_manager"):
		_cmd_mgr.call("register_fleet_command_manager", self)
	_refresh_state_snapshot()
	set_process(true)


func _exit_tree() -> void:
	set_process(false)
	_hq179 = null
	_csb8002 = null
	_csb8005 = null
	_kilo636 = null
	_c4isr_net = null
	_exercise_dir = null
	_game_state = null
	_ocean_physics = null
	_cmd_mgr = null
	_audio_mgr = null
	_manual_wps_hq179.clear()
	_manual_wps_csb8002.clear()
	_manual_wps_csb8005.clear()
	_manual_wps_kilo636.clear()
	_view_wps_hq179.clear()
	_view_wps_csb8002.clear()
	_view_wps_csb8005.clear()
	_view_wps_kilo636.clear()
	_waypoints_dict.clear()
	_rth_detached_ships.clear()
	_state_snapshot.clear()
	_tmp_target_out.clear()


func _init_preallocated_containers() -> void:
	_manual_wps_hq179.clear()
	_manual_wps_csb8002.clear()
	_manual_wps_csb8005.clear()
	_manual_wps_kilo636.clear()
	_view_wps_hq179.clear()
	_view_wps_csb8002.clear()
	_view_wps_csb8005.clear()
	_view_wps_kilo636.clear()

	_rth_detached_ships = {
		SHIP_HQ179: false,
		SHIP_CSB8002: false,
		SHIP_CSB8005: false,
		SHIP_KILO636: false,
	}

	_waypoints_dict = {
		SHIP_HQ179: _view_wps_hq179,
		SHIP_CSB8002: _view_wps_csb8002,
		SHIP_CSB8005: _view_wps_csb8005,
		SHIP_KILO636: _view_wps_kilo636,
	}

	_tmp_target_out = {
		"found": false,
		"id": "",
		"kind": "",
		"name": "",
		"pos": Vector3.ZERO,
		"vel": Vector3.ZERO,
		"dist": INF,
	}

	_state_snapshot = {
		"formation": FORMATION_NONE,
		"formation_label": get_formation_label(FORMATION_NONE),
		"roe": ROE_PEACEFUL,
		"roe_label": get_roe_label(ROE_PEACEFUL),
		"kilo_target_depth": 0.0,
		"waypoints": _waypoints_dict,
		"progress_summary": "Biên đội sẵn sàng nhận lệnh",
	}


# ==============================================================================
# PUBLIC BINDING & LIFECYCLE
# ==============================================================================

func bind_fleet_systems(
	hq179: Node,
	csb8002: Node,
	kilo636: Node,
	c4isr_net: Node = null,
	exercise_dir: Node = null,
	csb8005: Node = null
) -> void:
	_hq179 = hq179
	_csb8002 = csb8002
	_kilo636 = kilo636
	if csb8005 != null:
		_csb8005 = csb8005
	if c4isr_net != null:
		_c4isr_net = c4isr_net
	if exercise_dir != null:
		_exercise_dir = exercise_dir
	if _cmd_mgr == null:
		_cmd_mgr = get_node_or_null("/root/IslandCommandManager")
	if _cmd_mgr != null and _cmd_mgr.has_method("register_fleet_command_manager"):
		_cmd_mgr.call("register_fleet_command_manager", self)
	_refresh_state_snapshot()
	fleet_command_changed.emit()


func reset_fleet_commands() -> void:
	_manual_wps_hq179.clear()
	_manual_wps_csb8002.clear()
	_manual_wps_csb8005.clear()
	_manual_wps_kilo636.clear()

	_active_formation = FORMATION_NONE
	_formation_anchor_xz = Vector2.INF
	_active_roe = ROE_PEACEFUL
	_kilo_target_depth = 0.0

	_form_goal_hq179 = Vector2.INF
	_form_goal_csb8002 = Vector2.INF
	_form_goal_csb8005 = Vector2.INF
	_form_goal_kilo636 = Vector2.INF

	_last_sent_xz_hq179 = Vector2.INF
	_last_sent_xz_csb8002 = Vector2.INF
	_last_sent_xz_csb8005 = Vector2.INF
	_last_sent_xz_kilo636 = Vector2.INF

	_last_reissue_hq179 = -10.0
	_last_reissue_csb8002 = -10.0
	_last_reissue_csb8005 = -10.0
	_last_reissue_kilo636 = -10.0
	_rth_detached_ships[SHIP_HQ179] = false
	_rth_detached_ships[SHIP_CSB8002] = false
	_rth_detached_ships[SHIP_CSB8005] = false
	_rth_detached_ships[SHIP_KILO636] = false

	_elapsed_t = 0.0
	_tick_accum = 0.0
	_lazy_ref_accum = 0.0

	_cd_hq179_vls = 0.0
	_cd_hq179_gun = 0.0
	_cd_hq179_ciws = 0.0
	_cd_csb8002 = 0.0
	_cd_csb8005 = 0.0
	_cd_kilo636 = 0.0
	_hq179_prefer_shore_next = false

	_track_report_cd = 0.0
	_last_tracked_id = ""
	_tracked_contact_summary = ""

	_rebuild_public_waypoints_view()
	_refresh_state_snapshot()
	fleet_command_changed.emit()


# ==============================================================================
# MULTI-WAYPOINT GPS QUEUES (1..4 SAFE CLAMPED WAYPOINTS PER SHIP)
# ==============================================================================

func _is_ship_busy_with_sar(ship: Node) -> bool:
	return ship != null and is_instance_valid(ship) and ship.has_method("is_busy_with_sar") and bool(ship.call("is_busy_with_sar"))


func add_ship_waypoint(ship_id: String, world_xz: Vector2, clear_existing: bool = false) -> bool:
	var sid := _normalize_ship_id(ship_id)
	if sid.is_empty() or not world_xz.is_finite():
		return false
	_resolve_missing_refs()
	var ship_node := _get_ship_node(sid)
	if _is_ship_busy_with_sar(ship_node):
		fleet_announcement.emit("[HẠM ĐỘI] %s đang làm nhiệm vụ cứu hộ SAR khẩn cấp - giữ nguyên hành trình SAR!" % _get_ship_display_name(sid))
		return false

	var safe_xz := _clamp_marine_xz(world_xz)
	var q := _get_manual_queue(sid)
	if clear_existing:
		q.clear()
		_set_last_sent_xz(sid, Vector2.INF)

	if q.size() >= MAX_WAYPOINTS_PER_SHIP:
		var full_msg := "[HẠM ĐỘI] %s đã đạt tối đa %d điểm GPS! Hãy nhấn Xóa Tuyến để lập lộ trình mới." % [_get_ship_display_name(sid), MAX_WAYPOINTS_PER_SHIP]
		fleet_announcement.emit(full_msg)
		return false

	_rth_detached_ships[sid] = false
	var was_empty := q.is_empty()
	q.append(safe_xz)

	# Immediately start navigating to waypoint 0 if newly queued or ship is idle
	if was_empty or not _is_ship_on_autopilot(_get_ship_node(sid)):
		_dispatch_ship_goto(sid, q[0], "GPS %d/%d" % [1, q.size()])

	_rebuild_public_waypoints_view()
	_refresh_state_snapshot()
	fleet_command_changed.emit()

	var msg := "[HẠM ĐỘI · GPS] %s: Đã thêm điểm #%d (%.0f, %.0f) -> Đang hành trình!" % [
		_get_ship_display_name(sid),
		q.size(),
		safe_xz.x,
		safe_xz.y,
	]
	fleet_announcement.emit(msg)
	return true


func clear_ship_orders(ship_id: String) -> void:
	var sid := _normalize_ship_id(ship_id)
	if sid.is_empty():
		return
	_rth_detached_ships[sid] = true
	clear_ship_waypoints(sid)
	_set_last_sent_xz(sid, Vector2.INF)


func clear_ship_waypoints(ship_id: String) -> void:
	var sid := _normalize_ship_id(ship_id)
	if sid.is_empty():
		return
	var q := _get_manual_queue(sid)
	var had_any := not q.is_empty()
	q.clear()
	_set_last_sent_xz(sid, Vector2.INF)
	_stop_ship_gps_if_idle_and_allowed(sid)
	_rebuild_public_waypoints_view()
	_refresh_state_snapshot()
	fleet_command_changed.emit()
	if had_any:
		fleet_announcement.emit("[HẠM ĐỘI · GPS] Đã xóa tuyến GPS của %s." % _get_ship_display_name(sid))


func clear_all_waypoints() -> void:
	var had_any := (
		not _manual_wps_hq179.is_empty()
		or not _manual_wps_csb8002.is_empty()
		or not _manual_wps_csb8005.is_empty()
		or not _manual_wps_kilo636.is_empty()
	)
	_manual_wps_hq179.clear()
	_manual_wps_csb8002.clear()
	_manual_wps_csb8005.clear()
	_manual_wps_kilo636.clear()
	_last_sent_xz_hq179 = Vector2.INF
	_last_sent_xz_csb8002 = Vector2.INF
	_last_sent_xz_csb8005 = Vector2.INF
	_last_sent_xz_kilo636 = Vector2.INF
	if _active_formation == FORMATION_NONE:
		_stop_ship_gps_if_idle_and_allowed(SHIP_HQ179)
		_stop_ship_gps_if_idle_and_allowed(SHIP_CSB8002)
		_stop_ship_gps_if_idle_and_allowed(SHIP_CSB8005)
		_stop_ship_gps_if_idle_and_allowed(SHIP_KILO636)
	else:
		_stop_ship_gps_if_idle_and_allowed(SHIP_HQ179)
	_rebuild_public_waypoints_view()
	_refresh_state_snapshot()
	fleet_command_changed.emit()
	if had_any:
		fleet_announcement.emit("[HẠM ĐỘI · GPS] Đã xóa toàn bộ tuyến GPS của biên đội hải quân.")


func get_ship_waypoints(ship_id: String) -> Array[Vector2]:
	var sid := _normalize_ship_id(ship_id)
	match sid:
		SHIP_HQ179:
			return _view_wps_hq179
		SHIP_CSB8002:
			return _view_wps_csb8002
		SHIP_CSB8005:
			return _view_wps_csb8005
		SHIP_KILO636:
			return _view_wps_kilo636
		_:
			return _view_wps_hq179


# ==============================================================================
# 4 AUTOMATIC FORMATION SAILING MODES & FLEET WAYPOINTS
# ==============================================================================

func command_formation(formation_id: String, anchor_xz: Vector2 = Vector2.INF) -> String:
	_resolve_missing_refs()
	var fid := formation_id.strip_edges().to_upper()
	if (
		fid != FORMATION_NONE
		and fid != FORMATION_LINE_AHEAD
		and fid != FORMATION_ECHELON
		and fid != FORMATION_ESCORT_FLAGSHIP
		and fid != FORMATION_SCREEN_PERIMETER
	):
		fid = FORMATION_NONE

	_active_formation = fid
	_form_goal_hq179 = Vector2.INF
	_form_goal_csb8002 = Vector2.INF
	_form_goal_csb8005 = Vector2.INF
	_form_goal_kilo636 = Vector2.INF
	_last_sent_xz_csb8002 = Vector2.INF
	_last_sent_xz_csb8005 = Vector2.INF
	_last_sent_xz_kilo636 = Vector2.INF
	if fid != FORMATION_NONE:
		_rth_detached_ships[SHIP_HQ179] = false
		_rth_detached_ships[SHIP_CSB8002] = false
		_rth_detached_ships[SHIP_CSB8005] = false
		_rth_detached_ships[SHIP_KILO636] = false

	var msg := ""
	match fid:
		FORMATION_NONE:
			_formation_anchor_xz = Vector2.INF
			msg = "[BIÊN ĐỘI] Đã tắt đội hình tự động - Các tàu hành trình độc lập."
		FORMATION_LINE_AHEAD:
			_manual_wps_csb8002.clear()
			_manual_wps_csb8005.clear()
			_manual_wps_kilo636.clear()
			_setup_flagship_lead_departure(anchor_xz)
			_apply_formation_stations(true)
			msg = "[BIÊN ĐỘI] Lập đội hình HÀNG DỌC (220m): HQ-179 -> CSB 8002 -> CSB 8005 -> Kilo 636!"
		FORMATION_ECHELON:
			_manual_wps_csb8002.clear()
			_manual_wps_csb8005.clear()
			_manual_wps_kilo636.clear()
			_setup_flagship_lead_departure(anchor_xz)
			_apply_formation_stations(true)
			msg = "[BIÊN ĐỘI] Lập đội hình BẬC THANG (180m): HQ-179 dẫn đầu · CSB 8002, CSB 8005 & Kilo 636 chếch phải-sau 45°!"
		FORMATION_ESCORT_FLAGSHIP:
			_manual_wps_csb8002.clear()
			_manual_wps_csb8005.clear()
			_manual_wps_kilo636.clear()
			if anchor_xz.is_finite() and not _is_ship_manually_piloted(SHIP_HQ179):
				var safe_a := _clamp_marine_xz(anchor_xz)
				_manual_wps_hq179.clear()
				_manual_wps_hq179.append(safe_a)
				_dispatch_ship_goto(SHIP_HQ179, safe_a, "Hộ Tống Kỳ Hạm")
			_apply_formation_stations(true)
			msg = "[BIÊN ĐỘI] Kích hoạt HỘ TỐNG KỲ HẠM: CSB 8002 mạn trái, Kilo 636 mạn phải & CSB 8005 bọc hậu bảo vệ HQ-179!"
		FORMATION_SCREEN_PERIMETER:
			_manual_wps_hq179.clear()
			_manual_wps_csb8002.clear()
			_manual_wps_csb8005.clear()
			_manual_wps_kilo636.clear()
			_last_sent_xz_hq179 = Vector2.INF
			_formation_anchor_xz = _resolve_screen_anchor_xz(anchor_xz)
			_apply_formation_stations(true)
			msg = "[BIÊN ĐỘI] Triển khai CẢNH GIỚI 3 HƯỚNG (R=320m · 120°) quanh (%.0f, %.0f)!" % [
				_formation_anchor_xz.x,
				_formation_anchor_xz.y,
			]

	var sar_busy_names: Array[String] = []
	if _is_ship_busy_with_sar(_csb8002):
		sar_busy_names.append("CSB 8002")
	if _is_ship_busy_with_sar(_csb8005):
		sar_busy_names.append("CSB 8005")
	if fid != FORMATION_NONE and not sar_busy_names.is_empty() and not msg.is_empty():
		msg += " (Giữ nguyên hành trình cứu hộ SAR cho %s)" % " & ".join(sar_busy_names)

	_rebuild_public_waypoints_view()
	_refresh_state_snapshot()
	fleet_command_changed.emit()
	if not msg.is_empty():
		fleet_announcement.emit(msg)
	return msg


func command_fleet_waypoint(world_xz: Vector2, clear_existing: bool = false) -> void:
	if not world_xz.is_finite():
		return
	_resolve_missing_refs()
	_rth_detached_ships[SHIP_HQ179] = false
	_rth_detached_ships[SHIP_CSB8002] = false
	_rth_detached_ships[SHIP_CSB8005] = false
	_rth_detached_ships[SHIP_KILO636] = false
	var safe_xz := _clamp_marine_xz(world_xz)

	if _active_formation == FORMATION_SCREEN_PERIMETER:
		_formation_anchor_xz = safe_xz
		_manual_wps_hq179.clear()
		_manual_wps_csb8002.clear()
		_manual_wps_csb8005.clear()
		_manual_wps_kilo636.clear()
		_last_sent_xz_hq179 = Vector2.INF
		_last_sent_xz_csb8002 = Vector2.INF
		_last_sent_xz_csb8005 = Vector2.INF
		_last_sent_xz_kilo636 = Vector2.INF
		_apply_formation_stations(true)
		_rebuild_public_waypoints_view()
		_refresh_state_snapshot()
		fleet_command_changed.emit()
		fleet_announcement.emit("[BIÊN ĐỘI] Dịch chuyển vùng CẢNH GIỚI (R=320m) tới (%.0f, %.0f)!" % [safe_xz.x, safe_xz.y])
		return

	if _active_formation == FORMATION_NONE:
		if clear_existing:
			_manual_wps_hq179.clear()
			_manual_wps_csb8002.clear()
			_manual_wps_csb8005.clear()
			_manual_wps_kilo636.clear()
			_last_sent_xz_hq179 = Vector2.INF
			_last_sent_xz_csb8002 = Vector2.INF
			_last_sent_xz_csb8005 = Vector2.INF
			_last_sent_xz_kilo636 = Vector2.INF

		# Compute staggered anti-collision approach offsets along fleet travel axis
		var ref_from := _manual_wps_hq179[_manual_wps_hq179.size() - 1] if not _manual_wps_hq179.is_empty() else _get_ship_xz(SHIP_HQ179, HQ179_BERTH_XZ)
		var travel := safe_xz - ref_from
		var fwd := travel.normalized() if travel.length_squared() > 25.0 else _get_ship_forward_xz(SHIP_HQ179)
		var right := Vector2(-fwd.y, fwd.x)

		var wp_hq := safe_xz
		var wp_csb := _clamp_marine_xz(safe_xz - right * 140.0 - fwd * 75.0)
		var wp_csb5 := _clamp_marine_xz(safe_xz - fwd * 175.0)
		var wp_kilo := _clamp_marine_xz(safe_xz + right * 140.0 - fwd * 75.0)
		wp_csb = _ensure_min_separation(wp_csb, wp_hq, right, -1.0)
		wp_kilo = _ensure_min_separation(wp_kilo, wp_hq, right, 1.0)
		wp_kilo = _ensure_min_separation(wp_kilo, wp_csb, right, 1.0)
		wp_csb5 = _ensure_min_separation_multi(wp_csb5, [wp_hq, wp_csb, wp_kilo], -fwd)

		var added_any := false
		var sar_skipped: Array[String] = []
		if _manual_wps_hq179.size() < MAX_WAYPOINTS_PER_SHIP:
			var empty_hq := _manual_wps_hq179.is_empty()
			_manual_wps_hq179.append(wp_hq)
			if empty_hq or not _is_ship_on_autopilot(_hq179):
				_dispatch_ship_goto(SHIP_HQ179, _manual_wps_hq179[0], "Biên Đội GPS")
			added_any = true
		if _is_ship_busy_with_sar(_csb8002):
			sar_skipped.append("CSB 8002")
		elif _manual_wps_csb8002.size() < MAX_WAYPOINTS_PER_SHIP:
			var empty_csb := _manual_wps_csb8002.is_empty()
			_manual_wps_csb8002.append(wp_csb)
			if empty_csb or not _is_ship_on_autopilot(_csb8002):
				_dispatch_ship_goto(SHIP_CSB8002, _manual_wps_csb8002[0], "Biên Đội GPS")
			added_any = true
		if _is_ship_busy_with_sar(_csb8005):
			sar_skipped.append("CSB 8005")
		elif _csb8005 != null and is_instance_valid(_csb8005) and _manual_wps_csb8005.size() < MAX_WAYPOINTS_PER_SHIP:
			var empty_csb5 := _manual_wps_csb8005.is_empty()
			_manual_wps_csb8005.append(wp_csb5)
			if empty_csb5 or not _is_ship_on_autopilot(_csb8005):
				_dispatch_ship_goto(SHIP_CSB8005, _manual_wps_csb8005[0], "Biên Đội GPS")
			added_any = true
		if _manual_wps_kilo636.size() < MAX_WAYPOINTS_PER_SHIP:
			var empty_kilo := _manual_wps_kilo636.is_empty()
			_manual_wps_kilo636.append(wp_kilo)
			if empty_kilo or not _is_ship_on_autopilot(_kilo636):
				_dispatch_ship_goto(SHIP_KILO636, _manual_wps_kilo636[0], "Biên Đội GPS")
			added_any = true

		_rebuild_public_waypoints_view()
		_refresh_state_snapshot()
		fleet_command_changed.emit()
		if added_any:
			var sar_note := (" (Giữ nguyên nhiệm vụ SAR cho %s)" % " & ".join(sar_skipped)) if not sar_skipped.is_empty() else ""
			fleet_announcement.emit("[BIÊN ĐỘI · GPS] Toàn biên đội cơ động tới (%.0f, %.0f) (giãn cách an toàn chống va chạm)!%s" % [safe_xz.x, safe_xz.y, sar_note])
		else:
			fleet_announcement.emit("[BIÊN ĐỘI · GPS] Các tàu đã đạt tối đa 4 điểm GPS! Hãy nhấn Xóa Tuyến để lập lộ trình mới.")
		return

	# Active flagship-led formation (LINE_AHEAD, ECHELON, ESCORT_FLAGSHIP):
	# Queue waypoint onto HQ-179 while CSB 8002 & Kilo 636 hold formation stations dynamically
	if clear_existing:
		_manual_wps_hq179.clear()
		_last_sent_xz_hq179 = Vector2.INF
	if _manual_wps_hq179.size() >= MAX_WAYPOINTS_PER_SHIP:
		fleet_announcement.emit("[BIÊN ĐỘI · GPS] Tuyến Kỳ Hạm HQ-179 đã đạt tối đa 4 điểm! Hãy nhấn Xóa Tuyến.")
		return

	var hq_was_empty := _manual_wps_hq179.is_empty()
	_manual_wps_hq179.append(safe_xz)
	if hq_was_empty or not _is_ship_on_autopilot(_hq179):
		_dispatch_ship_goto(SHIP_HQ179, _manual_wps_hq179[0], "Biên Đội %s" % get_formation_label(_active_formation))
	_apply_formation_stations(true)
	_rebuild_public_waypoints_view()
	_refresh_state_snapshot()
	fleet_command_changed.emit()
	fleet_announcement.emit("[BIÊN ĐỘI · %s] Kỳ Hạm HQ-179 dẫn đội hình tới điểm #%d (%.0f, %.0f)!" % [
		get_formation_label(_active_formation),
		_manual_wps_hq179.size(),
		safe_xz.x,
		safe_xz.y,
	])


func get_formation() -> String:
	return _active_formation


func get_formation_label(formation_id: String = "") -> String:
	var fid := _active_formation if formation_id.is_empty() else formation_id.strip_edges().to_upper()
	match fid:
		FORMATION_LINE_AHEAD:
			return "Hàng Dọc (220m)"
		FORMATION_ECHELON:
			return "Bậc Thang (180m)"
		FORMATION_ESCORT_FLAGSHIP:
			return "Hộ Tống Kỳ Hạm"
		FORMATION_SCREEN_PERIMETER:
			return "Cảnh Giới 3 Hướng"
		_:
			return "Độc Lập"


# ==============================================================================
# ROE MODES & SPECIALIZED FLEET ORDERS
# ==============================================================================

func set_roe(roe_id: String) -> String:
	var rid := roe_id.strip_edges().to_upper()
	if rid != ROE_PEACEFUL and rid != ROE_TRACK_ONLY and rid != ROE_WEAPONS_FREE:
		rid = ROE_PEACEFUL

	_active_roe = rid
	_last_tracked_id = ""
	if rid == ROE_PEACEFUL:
		_tracked_contact_summary = ""
	elif rid == ROE_WEAPONS_FREE:
		# Reset fire cooldowns to a short staggered opening salvo
		_cd_hq179_vls = minf(_cd_hq179_vls, 0.4)
		_cd_hq179_gun = minf(_cd_hq179_gun, 0.8)
		_cd_csb8002 = minf(_cd_csb8002, 1.0)
		_cd_csb8005 = minf(_cd_csb8005, 1.2)
		_cd_kilo636 = minf(_cd_kilo636, 1.4)

	var msg := ""
	match rid:
		ROE_PEACEFUL:
			msg = "[ROE · HÒA BÌNH] Biên đội chuyển chế độ tuần tra hòa bình - Khóa an toàn toàn bộ vũ khí."
		ROE_TRACK_ONLY:
			msg = "[ROE · BÁM MỤC TIÊU] Radar Poliment AESA & cảm biến biên đội bám chặt mục tiêu lạ - Cấm khai hỏa."
		ROE_WEAPONS_FREE:
			msg = "[ROE · TỰ DO KHAI HỎA] Cho phép biên đội HQ-179 · CSB 8002 · Kilo 636 tự động tiêu diệt mục tiêu tập trận & địch trong tầm!"
			if _audio_mgr != null and _audio_mgr.has_method("play_sonar_ping"):
				_audio_mgr.call("play_sonar_ping")

	_refresh_state_snapshot()
	fleet_command_changed.emit()
	fleet_announcement.emit(msg)
	return msg


func get_roe() -> String:
	return _active_roe


func get_roe_label(roe_id: String = "") -> String:
	var rid := _active_roe if roe_id.is_empty() else roe_id.strip_edges().to_upper()
	match rid:
		ROE_TRACK_ONLY:
			return "Bám Mục Tiêu"
		ROE_WEAPONS_FREE:
			return "Tự Do Khai Hỏa"
		_:
			return "Hòa Bình"


func set_kilo_target_depth(depth_m: float) -> void:
	_resolve_missing_refs()
	var clamped := clampf(depth_m, 0.0, 360.0)
	_kilo_target_depth = clamped

	if _kilo636 != null and is_instance_valid(_kilo636):
		if _kilo636.has_method("set_ai_target_depth"):
			_kilo636.call("set_ai_target_depth", clamped)
		elif _kilo636.has_method("set_target_depth") and not _is_ship_on_autopilot(_kilo636):
			_kilo636.call("set_target_depth", clamped)

	_refresh_state_snapshot()
	fleet_command_changed.emit()

	var depth_lbl := "Nổi mặt nước (0m)"
	if clamped >= 60.0:
		depth_lbl = "Lặn sâu tác chiến (-%.0fm)" % clamped
	elif clamped >= 10.0:
		depth_lbl = "Độ sâu kính tiềm vọng (-%.0fm)" % clamped
	elif clamped > 0.5:
		depth_lbl = "Lặn nông (-%.0fm)" % clamped
	fleet_announcement.emit("[KILO 636 · ĐỘ SÂU] Lệnh độ sâu mục tiêu: %s (tự động giữ an toàn đáy biển)." % depth_lbl)


func get_kilo_target_depth() -> float:
	return _kilo_target_depth


func command_launch_or_recall_heli(which: String) -> String:
	_resolve_missing_refs()
	var w := which.strip_edges().to_lower()
	var msg := ""

	if w == "ka27pl" or w == "ka27":
		if _hq179 != null and is_instance_valid(_hq179) and _hq179.has_method("command_toggle_ka27"):
			_hq179.call("command_toggle_ka27")
			if _audio_mgr != null and _audio_mgr.has_method("play_sonar_ping"):
				_audio_mgr.call("play_sonar_ping")
			var ka_lbl := "Đang vận hành"
			if _hq179.has_method("get_ka27_heli"):
				var ka: Node = _hq179.call("get_ka27_heli") as Node
				if ka != null and is_instance_valid(ka) and ka.has_method("get_status_label"):
					ka_lbl = str(ka.call("get_status_label"))
			msg = "[BIÊN ĐỘI · Ka-27PL] Trực thăng săn ngầm đồng trục HQ-179: %s." % ka_lbl
		else:
			msg = "[BIÊN ĐỘI · Ka-27PL] Kỳ Hạm HQ-179 chưa sẵn sàng điều động Ka-27PL."
	elif w == "sar01" or w == "sar" or w == "csb_heli":
		if _csb8002 != null and is_instance_valid(_csb8002) and _csb8002.has_method("get_sar_heli"):
			var heli: Node = _csb8002.call("get_sar_heli") as Node
			if heli != null and is_instance_valid(heli):
				var st := str(heli.call("get_state")) if heli.has_method("get_state") else "parked"
				var airborne := bool(heli.call("is_airborne")) if heli.has_method("is_airborne") else false
				if airborne or st == "spool_up":
					if heli.has_method("command_recall"):
						heli.call("command_recall")
					msg = "[BIÊN ĐỘI · SAR-01] Lệnh thu hồi trực thăng SAR-01 hạ cánh về sàn đáp đuôi CSB 8002!"
				else:
					if heli.has_method("command_patrol"):
						heli.call("command_patrol")
					if _audio_mgr != null and _audio_mgr.has_method("play_sonar_ping"):
						_audio_mgr.call("play_sonar_ping")
					msg = "[BIÊN ĐỘI · SAR-01] Trực thăng SAR-01 CSB 8002 cất cánh tuần tra bảo vệ biên đội!"
			else:
				msg = "[BIÊN ĐỘI · SAR-01] Trực thăng SAR-01 chưa sẵn sàng."
		else:
			msg = "[BIÊN ĐỘI · SAR-01] Tàu CSB 8002 chưa sẵn sàng điều động SAR-01."
	else:
		msg = "[BIÊN ĐỘI] Không xác định được trực thăng: %s." % which

	_refresh_state_snapshot()
	fleet_command_changed.emit()
	if not msg.is_empty():
		fleet_announcement.emit(msg)
	return msg


func command_fleet_return_to_harbor() -> String:
	_resolve_missing_refs()
	_manual_wps_hq179.clear()
	_manual_wps_csb8002.clear()
	_manual_wps_csb8005.clear()
	_manual_wps_kilo636.clear()
	_active_formation = FORMATION_NONE
	_formation_anchor_xz = Vector2.INF
	_kilo_target_depth = 0.0
	_form_goal_hq179 = Vector2.INF
	_form_goal_csb8002 = Vector2.INF
	_form_goal_csb8005 = Vector2.INF
	_form_goal_kilo636 = Vector2.INF
	_last_sent_xz_hq179 = Vector2.INF
	_last_sent_xz_csb8002 = Vector2.INF
	_last_sent_xz_csb8005 = Vector2.INF
	_last_sent_xz_kilo636 = Vector2.INF
	_rth_detached_ships[SHIP_HQ179] = true
	_rth_detached_ships[SHIP_CSB8002] = true
	_rth_detached_ships[SHIP_CSB8005] = true
	_rth_detached_ships[SHIP_KILO636] = true

	var sar_busy_names: Array[String] = []
	if _hq179 != null and is_instance_valid(_hq179) and _hq179.has_method("command_return_to_harbor"):
		_hq179.call("command_return_to_harbor")
	if _is_ship_busy_with_sar(_csb8002):
		sar_busy_names.append("CSB 8002")
	elif _csb8002 != null and is_instance_valid(_csb8002) and _csb8002.has_method("start_autopilot_patrol"):
		_csb8002.call("start_autopilot_patrol", "return")
	if _is_ship_busy_with_sar(_csb8005):
		sar_busy_names.append("CSB 8005")
	elif _csb8005 != null and is_instance_valid(_csb8005) and _csb8005.has_method("start_autopilot_patrol"):
		_csb8005.call("start_autopilot_patrol", "return")
	if _kilo636 != null and is_instance_valid(_kilo636) and _kilo636.has_method("recall_to_berth"):
		_kilo636.call("recall_to_berth")

	_rebuild_public_waypoints_view()
	_refresh_state_snapshot()
	fleet_command_changed.emit()
	var sar_note := (" (Giữ nguyên nhiệm vụ cứu hộ SAR cho %s)" % " & ".join(sar_busy_names)) if not sar_busy_names.is_empty() else ""
	var msg := "[BIÊN ĐỘI · VỀ CẢNG] Biên đội hải quân cơ động quay về neo đậu an toàn tại Quân Cảng Trường Sa!%s" % sar_note
	fleet_announcement.emit(msg)
	return msg


func get_fleet_command_state() -> Dictionary:
	return _state_snapshot


# ==============================================================================
# ZERO-ALLOC COORDINATION & ROE SIMULATION LOOP (0.30s TICK)
# ==============================================================================

func _process(delta: float) -> void:
	if delta <= 0.0:
		return
	var dt := minf(delta, 0.05)
	_elapsed_t += dt

	if _cd_hq179_vls > 0.0:
		_cd_hq179_vls = maxf(0.0, _cd_hq179_vls - dt)
	if _cd_hq179_gun > 0.0:
		_cd_hq179_gun = maxf(0.0, _cd_hq179_gun - dt)
	if _cd_hq179_ciws > 0.0:
		_cd_hq179_ciws = maxf(0.0, _cd_hq179_ciws - dt)
	if _cd_csb8002 > 0.0:
		_cd_csb8002 = maxf(0.0, _cd_csb8002 - dt)
	if _cd_csb8005 > 0.0:
		_cd_csb8005 = maxf(0.0, _cd_csb8005 - dt)
	if _cd_kilo636 > 0.0:
		_cd_kilo636 = maxf(0.0, _cd_kilo636 - dt)
	if _track_report_cd > 0.0:
		_track_report_cd = maxf(0.0, _track_report_cd - dt)

	_tick_accum += dt
	if _tick_accum < TICK_INTERVAL_SEC:
		return
	var step_dt := _tick_accum
	_tick_accum = 0.0
	_tick_fleet_coordination(step_dt)


func _tick_fleet_coordination(step_dt: float) -> void:
	_lazy_ref_accum += step_dt
	if _lazy_ref_accum >= LAZY_REF_REFRESH_SEC:
		_lazy_ref_accum = 0.0
		_resolve_missing_refs()

	var in_title := (_game_state != null and bool(_game_state.get("title_screen_open")))
	var in_cinematic := (_game_state != null and bool(_game_state.get("cinematic_playing")))
	if in_title or in_cinematic:
		return

	var changed := false
	if _step_ship_waypoint_queue(SHIP_HQ179, _manual_wps_hq179):
		changed = true
	if _step_ship_waypoint_queue(SHIP_CSB8002, _manual_wps_csb8002):
		changed = true
	if _step_ship_waypoint_queue(SHIP_CSB8005, _manual_wps_csb8005):
		changed = true
	if _step_ship_waypoint_queue(SHIP_KILO636, _manual_wps_kilo636):
		changed = true

	if _active_formation != FORMATION_NONE:
		if _apply_formation_stations(false):
			changed = true

	if _active_roe == ROE_WEAPONS_FREE:
		_tick_roe_weapons_free()
	elif _active_roe == ROE_TRACK_ONLY:
		if _tick_roe_track_only():
			changed = true

	if changed:
		_rebuild_public_waypoints_view()
		_refresh_state_snapshot()
		fleet_command_changed.emit()


func _step_ship_waypoint_queue(ship_id: String, queue: Array[Vector2]) -> bool:
	if queue.is_empty():
		return false
	var ship := _get_ship_node(ship_id)
	if ship == null or not is_instance_valid(ship) or not (ship is Node3D):
		return false
	if bool(_rth_detached_ships.get(ship_id, false)) or (ship.has_method("is_rth_active") and bool(ship.call("is_rth_active"))):
		return false
	if _is_ship_busy_with_sar(ship):
		return false

	var cur_p := (ship as Node3D).global_position
	var cur_xz := Vector2(cur_p.x, cur_p.z)
	var target_xz: Vector2 = queue[0]
	var dist := cur_xz.distance_to(target_xz)

	if dist <= WAYPOINT_ARRIVAL_DIST_M:
		queue.remove_at(0)
		if not queue.is_empty():
			var next_wp: Vector2 = queue[0]
			if not _is_ship_manually_piloted(ship_id):
				_dispatch_ship_goto(ship_id, next_wp, "GPS (%d còn lại)" % queue.size())
			fleet_announcement.emit("[HẠM ĐỘI · GPS] %s đã qua điểm hẹn, chuyển hướng điểm kế tiếp (còn %d điểm)." % [
				_get_ship_display_name(ship_id),
				queue.size(),
			])
		else:
			_set_last_sent_xz(ship_id, Vector2.INF)
			fleet_announcement.emit("[HẠM ĐỘI · GPS] %s đã hoàn thành toàn bộ lộ trình GPS!" % _get_ship_display_name(ship_id))
		return true

	# If ship is not manually piloted and its autopilot somehow stopped before arriving, resume smoothly
	if not _is_ship_manually_piloted(ship_id) and not _is_ship_on_autopilot(ship):
		if (_elapsed_t - _get_last_reissue_t(ship_id)) >= FORMATION_REISSUE_MIN_SEC:
			_dispatch_ship_goto(ship_id, target_xz, "GPS")
	return false


# ==============================================================================
# FORMATION STATION GEOMETRY & DYNAMIC ESCORT TRACKING
# ==============================================================================

func _setup_flagship_lead_departure(anchor_xz: Vector2) -> void:
	if _is_ship_manually_piloted(SHIP_HQ179):
		return
	if anchor_xz.is_finite():
		var safe_a := _clamp_marine_xz(anchor_xz)
		_manual_wps_hq179.clear()
		_manual_wps_hq179.append(safe_a)
		_dispatch_ship_goto(SHIP_HQ179, safe_a, get_formation_label(_active_formation))
		return

	# If HQ-179 already has waypoints or is sailing offshore, keep its current course!
	if not _manual_wps_hq179.is_empty() or _is_ship_on_autopilot(_hq179):
		return
	var hq_xz := _get_ship_xz(SHIP_HQ179, HQ179_BERTH_XZ)
	if hq_xz.distance_to(HQ179_BERTH_XZ) < 60.0:
		# Cast off from Outer Frigate Pier to open offshore staging water (or active GPS pin) so escorts form cleanly
		var dep_xz := OFFSHORE_STAGING_XZ
		if _game_state != null and bool(_game_state.get("gps_active")):
			var gp: Variant = _game_state.get("gps_target")
			if gp is Vector3:
				dep_xz = Vector2((gp as Vector3).x, (gp as Vector3).z)
		var safe_dep := _clamp_marine_xz(dep_xz)
		_manual_wps_hq179.clear()
		_manual_wps_hq179.append(safe_dep)
		_dispatch_ship_goto(SHIP_HQ179, safe_dep, get_formation_label(_active_formation))


func _resolve_screen_anchor_xz(explicit_anchor: Vector2) -> Vector2:
	if explicit_anchor.is_finite():
		return _clamp_marine_xz(explicit_anchor)
	if _game_state != null and bool(_game_state.get("gps_active")):
		var gp: Variant = _game_state.get("gps_target")
		if gp is Vector3:
			var gxz := Vector2((gp as Vector3).x, (gp as Vector3).z)
			if gxz.distance_to(TRUONG_SA_CENTER_XZ) > 360.0:
				return _clamp_marine_xz(gxz)
	var hq_xz := _get_ship_xz(SHIP_HQ179, HQ179_BERTH_XZ)
	if hq_xz.distance_to(TRUONG_SA_CENTER_XZ) > 480.0 and hq_xz.distance_to(HQ179_BERTH_XZ) > 80.0:
		return _clamp_marine_xz(hq_xz)
	return _clamp_marine_xz(OFFSHORE_SCREEN_FALLBACK_XZ)


func _apply_formation_stations(force_reissue: bool) -> bool:
	var view_changed := false
	var hq_xz := _get_ship_xz(SHIP_HQ179, HQ179_BERTH_XZ)
	var hq_fwd := _get_ship_forward_xz(SHIP_HQ179)
	var hq_right := Vector2(-hq_fwd.y, hq_fwd.x)
	var hq_vel := _get_ship_velocity_xz(SHIP_HQ179)
	var hq_spd := hq_vel.length()

	# Smooth forward lead while HQ-179 is underway so escorts hold station tightly without GPS slowdown lag
	var lead_xz := Vector2.ZERO
	if hq_spd > 1.2:
		lead_xz = hq_vel * 3.5
		var lead_len := lead_xz.length()
		if lead_len > 45.0:
			lead_xz *= (45.0 / lead_len)

	var st_hq := Vector2.INF
	var st_csb := Vector2.INF
	var st_csb5 := Vector2.INF
	var st_kilo := Vector2.INF

	match _active_formation:
		FORMATION_LINE_AHEAD:
			st_csb = _clamp_marine_xz(hq_xz - hq_fwd * LINE_AHEAD_SPACING_M + lead_xz)
			st_csb = _ensure_min_separation(st_csb, hq_xz, -hq_fwd, 1.0)
			st_csb5 = _clamp_marine_xz(hq_xz - hq_fwd * (LINE_AHEAD_SPACING_M * 1.85) + lead_xz)
			st_csb5 = _ensure_min_separation_multi(st_csb5, [hq_xz, st_csb], -hq_fwd)
			st_kilo = _clamp_marine_xz(hq_xz - hq_fwd * (LINE_AHEAD_SPACING_M * 2.7) + lead_xz)
			st_kilo = _ensure_min_separation_multi(st_kilo, [hq_xz, st_csb, st_csb5], -hq_fwd)
		FORMATION_ECHELON:
			var ech_dir := (hq_right - hq_fwd).normalized()
			st_csb = _clamp_marine_xz(hq_xz + ech_dir * ECHELON_SPACING_M + lead_xz)
			st_csb = _ensure_min_separation(st_csb, hq_xz, ech_dir, 1.0)
			st_csb5 = _clamp_marine_xz(hq_xz + ech_dir * (ECHELON_SPACING_M * 1.85) + lead_xz)
			st_csb5 = _ensure_min_separation_multi(st_csb5, [hq_xz, st_csb], ech_dir)
			st_kilo = _clamp_marine_xz(hq_xz + ech_dir * (ECHELON_SPACING_M * 2.7) + lead_xz)
			st_kilo = _ensure_min_separation_multi(st_kilo, [hq_xz, st_csb, st_csb5], ech_dir)
		FORMATION_ESCORT_FLAGSHIP:
			st_csb = _clamp_marine_xz(hq_xz - hq_right * ESCORT_BEAM_M - hq_fwd * ESCORT_AFT_M + lead_xz)
			st_csb = _ensure_min_separation(st_csb, hq_xz, -hq_right, 1.0)
			st_kilo = _clamp_marine_xz(hq_xz + hq_right * ESCORT_BEAM_M - hq_fwd * ESCORT_AFT_M + lead_xz)
			st_kilo = _ensure_min_separation_multi(st_kilo, [hq_xz, st_csb], hq_right)
			st_csb5 = _clamp_marine_xz(hq_xz - hq_fwd * (ESCORT_AFT_M + 140.0) + lead_xz)
			st_csb5 = _ensure_min_separation_multi(st_csb5, [hq_xz, st_csb, st_kilo], -hq_fwd)
		FORMATION_SCREEN_PERIMETER:
			if not _formation_anchor_xz.is_finite():
				_formation_anchor_xz = _resolve_screen_anchor_xz(Vector2.INF)
			var anc := _formation_anchor_xz
			st_hq = _clamp_marine_xz(anc + Vector2(0.0, -1.0) * SCREEN_RADIUS_M)
			st_csb = _clamp_marine_xz(anc + Vector2(1.0, 0.0) * SCREEN_RADIUS_M)
			st_csb5 = _clamp_marine_xz(anc + Vector2(0.0, 1.0) * SCREEN_RADIUS_M)
			st_kilo = _clamp_marine_xz(anc + Vector2(-1.0, 0.0) * SCREEN_RADIUS_M)
			st_csb = _ensure_min_separation(st_csb, st_hq, Vector2(1.0, 0.0), 1.0)
			st_csb5 = _ensure_min_separation_multi(st_csb5, [st_hq, st_csb], Vector2(0.0, 1.0))
			st_kilo = _ensure_min_separation_multi(st_kilo, [st_hq, st_csb, st_csb5], Vector2(-1.0, 0.0))
		_:
			return false

	if st_hq.is_finite():
		if not _form_goal_hq179.is_finite() or _form_goal_hq179.distance_squared_to(st_hq) > 100.0:
			view_changed = true
		_form_goal_hq179 = st_hq
		if _manual_wps_hq179.is_empty():
			_maybe_reissue_formation_ship(SHIP_HQ179, st_hq, 0.0, force_reissue)

	if st_csb.is_finite():
		if not _form_goal_csb8002.is_finite() or _form_goal_csb8002.distance_squared_to(st_csb) > 100.0:
			view_changed = true
		_form_goal_csb8002 = st_csb
		if _manual_wps_csb8002.is_empty():
			_maybe_reissue_formation_ship(SHIP_CSB8002, st_csb, hq_spd, force_reissue)

	if st_csb5.is_finite() and _csb8005 != null and is_instance_valid(_csb8005):
		if not _form_goal_csb8005.is_finite() or _form_goal_csb8005.distance_squared_to(st_csb5) > 100.0:
			view_changed = true
		_form_goal_csb8005 = st_csb5
		if _manual_wps_csb8005.is_empty():
			_maybe_reissue_formation_ship(SHIP_CSB8005, st_csb5, hq_spd, force_reissue)

	if st_kilo.is_finite():
		if not _form_goal_kilo636.is_finite() or _form_goal_kilo636.distance_squared_to(st_kilo) > 100.0:
			view_changed = true
		_form_goal_kilo636 = st_kilo
		if _manual_wps_kilo636.is_empty():
			_maybe_reissue_formation_ship(SHIP_KILO636, st_kilo, hq_spd, force_reissue)

	return view_changed


func _maybe_reissue_formation_ship(ship_id: String, station_xz: Vector2, leader_spd: float, force_reissue: bool) -> void:
	if _is_ship_manually_piloted(ship_id):
		return
	var ship := _get_ship_node(ship_id)
	if ship == null or not is_instance_valid(ship) or not (ship is Node3D):
		return
	if bool(_rth_detached_ships.get(ship_id, false)) or (ship.has_method("is_rth_active") and bool(ship.call("is_rth_active"))):
		return
	if _is_ship_busy_with_sar(ship):
		return

	var cur_p := (ship as Node3D).global_position
	var cur_xz := Vector2(cur_p.x, cur_p.z)
	var dist_to_station := cur_xz.distance_to(station_xz)
	var last_sent := _get_last_sent_xz(ship_id)
	var since_last := _elapsed_t - _get_last_reissue_t(ship_id)
	var on_ap := _is_ship_on_autopilot(ship)

	if not force_reissue:
		# If already holding station while leader is stationary, avoid unnecessary micro-maneuvers
		if dist_to_station <= FORMATION_STATION_HOLD_M and leader_spd < 0.8:
			return
		if since_last < FORMATION_REISSUE_MIN_SEC:
			return
		var station_shifted := (not last_sent.is_finite()) or (last_sent.distance_to(station_xz) >= FORMATION_REISSUE_DIST_M)
		var needs_resume := (not on_ap) and (dist_to_station > FORMATION_STATION_HOLD_M + 16.0)
		if not station_shifted and not needs_resume:
			return

	_dispatch_ship_goto(ship_id, station_xz, get_formation_label(_active_formation))


# ==============================================================================
# ROE ENGAGEMENT & TRACKING LOOPS (ZERO-ALLOC)
# ==============================================================================

func _tick_roe_track_only() -> bool:
	var ref_p := _get_ship_world_pos(SHIP_HQ179, Vector3(HQ179_BERTH_XZ.x, 0.0, HQ179_BERTH_XZ.y))
	var ex_active := _is_exercise_active()
	var tgt := _find_roe_target("", ref_p, "", 5600.0, ex_active, true)
	if not bool(tgt["found"]):
		if not _tracked_contact_summary.is_empty():
			_tracked_contact_summary = ""
			_last_tracked_id = ""
			return true
		return false

	var tid := str(tgt["id"])
	var tname := str(tgt["name"])
	var tdist := roundi(float(tgt["dist"]))
	var next_summary := "Bám mục tiêu %s (%dm)" % [tname, tdist]
	var changed := (next_summary != _tracked_contact_summary)
	_tracked_contact_summary = next_summary

	if tid != _last_tracked_id and _track_report_cd <= 0.0:
		_last_tracked_id = tid
		_track_report_cd = CD_TRACK_REPORT_SEC
		fleet_announcement.emit("[ROE · BÁM MỤC TIÊU] Radar biên đội đang bám chặt %s (cự ly %dm) - Giữ hỏa lực." % [tname, tdist])
	return changed


func _tick_roe_weapons_free() -> void:
	var ex_active := _is_exercise_active()

	# 1. HQ-179 Dinh Tien Hoang (Redut SAM < 4200m, Kalibr < 5200m, Oniks < 4800m, 130mm < 2200m, CIWS < 950m)
	if _hq179 != null and is_instance_valid(_hq179) and _hq179 is Node3D:
		var hq_pos := (_hq179 as Node3D).global_position
		var ammo_oniks := 0
		var ammo_kalibr := 0
		var ammo_9m96e2 := 0
		var ammo_9m96d := 0
		var ammo_130mm := 0
		var ammo_ciws := 0
		if _hq179.has_method("get_vessel_telemetry_dict"):
			var tel_v: Variant = _hq179.call("get_vessel_telemetry_dict")
			if tel_v is Dictionary:
				var tel := tel_v as Dictionary
				ammo_oniks = int(tel.get("ammo_oniks", 0))
				ammo_kalibr = int(tel.get("ammo_kalibr", 0))
				ammo_9m96e2 = int(tel.get("ammo_9m96e2", 0))
				ammo_9m96d = int(tel.get("ammo_9m96d", 0))
				ammo_130mm = int(tel.get("ammo_130mm", 0))
				ammo_ciws = int(tel.get("ammo_ciws", 0))

		# 1a. VLS Salvo (Air threat priority -> alternate Sea Oniks / Shore Kalibr)
		if _cd_hq179_vls <= 0.0:
			var vls_fired := false
			if (ammo_9m96e2 > 0 or ammo_9m96d > 0) and _hq179.has_method("fire_redut_sam"):
				var air_t := _find_roe_target(SHIP_HQ179, hq_pos, "AIR", HQ179_RANGE_SAM_M, ex_active, false)
				if bool(air_t["found"]):
					var sam_var := "9m96e2" if ammo_9m96e2 > 0 else "9m96d"
					if bool(_hq179.call("fire_redut_sam", sam_var, str(air_t["id"]), air_t["pos"] as Vector3, false)):
						_cd_hq179_vls = CD_HQ179_VLS_SEC
						vls_fired = true

			if not vls_fired:
				if _hq179_prefer_shore_next:
					vls_fired = _try_hq179_kalibr(hq_pos, ammo_kalibr, ex_active)
					if not vls_fired:
						vls_fired = _try_hq179_oniks(hq_pos, ammo_oniks, ex_active)
				else:
					vls_fired = _try_hq179_oniks(hq_pos, ammo_oniks, ex_active)
					if not vls_fired:
						vls_fired = _try_hq179_kalibr(hq_pos, ammo_kalibr, ex_active)
				if vls_fired:
					_hq179_prefer_shore_next = not _hq179_prefer_shore_next

		# 1b. A-192M 130mm Naval Gun (< 2200m Sea or Shore)
		if _cd_hq179_gun <= 0.0 and ammo_130mm > 0 and _hq179.has_method("fire_130mm_gun"):
			var gun_t := _find_roe_target(SHIP_HQ179, hq_pos, "SEA", HQ179_RANGE_130MM_M, ex_active, false)
			if not bool(gun_t["found"]):
				gun_t = _find_roe_target(SHIP_HQ179, hq_pos, "SHORE", HQ179_RANGE_130MM_M, ex_active, false)
			if bool(gun_t["found"]):
				if bool(_hq179.call("fire_130mm_gun", gun_t["pos"] as Vector3)):
					_cd_hq179_gun = CD_HQ179_GUN_SEC

		# 1c. Palash CIWS close-in air/sea-skimmer point defense (< 950m)
		if _cd_hq179_ciws <= 0.0 and ammo_ciws > 0 and _hq179.has_method("fire_palash_ciws"):
			var ciws_t := _find_roe_target(SHIP_HQ179, hq_pos, "AIR", HQ179_RANGE_CIWS_M, ex_active, false)
			if bool(ciws_t["found"]):
				if bool(_hq179.call("fire_palash_ciws", ciws_t["pos"] as Vector3)):
					_cd_hq179_ciws = CD_HQ179_CIWS_SEC

	# 2. CSB 8002 DN-2000 (76mm Naval Gun at SEA / SHORE targets < 1900m with moving-USV velocity lead)
	if _cd_csb8002 <= 0.0 and _csb8002 != null and is_instance_valid(_csb8002) and _csb8002 is Node3D:
		if _csb8002.has_method("ai_fire_76mm_at"):
			var csb_pos := (_csb8002 as Node3D).global_position
			var csb_t := _find_roe_target(SHIP_CSB8002, csb_pos, "SEA", CSB8002_RANGE_76MM_M, ex_active, false)
			if not bool(csb_t["found"]):
				csb_t = _find_roe_target(SHIP_CSB8002, csb_pos, "SHORE", CSB8002_RANGE_76MM_M, ex_active, false)
			if bool(csb_t["found"]):
				if bool(_csb8002.call("ai_fire_76mm_at", csb_t["pos"] as Vector3, csb_t["vel"] as Vector3)):
					_cd_csb8002 = CD_CSB8002_76MM_SEC

	# 2b. CSB 8005 Damen OPV 1800 (Stealth Bow Naval Gun at SEA / SHORE targets < 1900m)
	if _cd_csb8005 <= 0.0 and _csb8005 != null and is_instance_valid(_csb8005) and _csb8005 is Node3D:
		if _csb8005.has_method("ai_fire_76mm_at"):
			var csb5_pos := (_csb8005 as Node3D).global_position
			var csb5_t := _find_roe_target(SHIP_CSB8005, csb5_pos, "SEA", CSB8002_RANGE_76MM_M, ex_active, false)
			if not bool(csb5_t["found"]):
				csb5_t = _find_roe_target(SHIP_CSB8005, csb5_pos, "SHORE", CSB8002_RANGE_76MM_M, ex_active, false)
			if bool(csb5_t["found"]):
				if bool(_csb8005.call("ai_fire_76mm_at", csb5_t["pos"] as Vector3, csb5_t["vel"] as Vector3)):
					_cd_csb8005 = CD_CSB8002_76MM_SEC

	# 3. Kilo 636 HQ-182 (<= 22m: Klub-S missile <= 3600m SEA/SHORE; > 22m: 533mm torpedo <= 1650m SEA only!)
	if _cd_kilo636 <= 0.0 and _kilo636 != null and is_instance_valid(_kilo636) and _kilo636 is Node3D:
		if _kilo636.has_method("ai_fire_weapon_at"):
			var kilo_pos := (_kilo636 as Node3D).global_position
			var kilo_depth := float(_kilo636.get("_current_depth"))
			var kilo_t: Dictionary
			if kilo_depth > 22.0:
				kilo_t = _find_roe_target(SHIP_KILO636, kilo_pos, "SEA", KILO636_RANGE_TORPEDO_M, ex_active, false)
			else:
				kilo_t = _find_roe_target(SHIP_KILO636, kilo_pos, "SEA", KILO636_RANGE_WEAPON_M, ex_active, false)
				if not bool(kilo_t["found"]):
					kilo_t = _find_roe_target(SHIP_KILO636, kilo_pos, "SHORE", KILO636_RANGE_WEAPON_M, ex_active, false)
			if bool(kilo_t["found"]):
				if bool(_kilo636.call("ai_fire_weapon_at", kilo_t["pos"] as Vector3, str(kilo_t["id"]), str(kilo_t["kind"]))):
					_cd_kilo636 = CD_KILO636_WEAPON_SEC


func _try_hq179_oniks(hq_pos: Vector3, ammo_oniks: int, ex_active: bool) -> bool:
	if ammo_oniks <= 0 or not _hq179.has_method("fire_uksk_oniks"):
		return false
	var sea_t := _find_roe_target(SHIP_HQ179, hq_pos, "SEA", HQ179_RANGE_ONIKS_M, ex_active, false)
	if bool(sea_t["found"]):
		if bool(_hq179.call("fire_uksk_oniks", sea_t["pos"] as Vector3, false)):
			_cd_hq179_vls = CD_HQ179_VLS_SEC + 0.4
			return true
	return false


func _try_hq179_kalibr(hq_pos: Vector3, ammo_kalibr: int, ex_active: bool) -> bool:
	if ammo_kalibr <= 0 or not _hq179.has_method("fire_uksk_kalibr"):
		return false
	var shore_t := _find_roe_target(SHIP_HQ179, hq_pos, "SHORE", HQ179_RANGE_KALIBR_M, ex_active, false)
	if bool(shore_t["found"]):
		if bool(_hq179.call("fire_uksk_kalibr", shore_t["pos"] as Vector3, false)):
			_cd_hq179_vls = CD_HQ179_VLS_SEC + 0.6
			return true
	return false


func _find_roe_target(
	ship_id: String,
	from_pos: Vector3,
	kind_filter: String,
	max_range_m: float,
	ex_active: bool,
	allow_unknown_track: bool
) -> Dictionary:
	_tmp_target_out["found"] = false
	_tmp_target_out["id"] = ""
	_tmp_target_out["kind"] = ""
	_tmp_target_out["name"] = ""
	_tmp_target_out["pos"] = Vector3.ZERO
	_tmp_target_out["vel"] = Vector3.ZERO
	_tmp_target_out["dist"] = INF

	# 1. Live Fire Exercise targets take priority while an exercise is active
	if ex_active and _exercise_dir != null and is_instance_valid(_exercise_dir):
		if not ship_id.is_empty() and _exercise_dir.has_method("is_force_enabled"):
			if not bool(_exercise_dir.call("is_force_enabled", ship_id)):
				return _tmp_target_out
		if _exercise_dir.has_method("get_nearest_alive_target"):
			var ex_v: Variant = _exercise_dir.call("get_nearest_alive_target", from_pos, kind_filter)
			if ex_v is Dictionary:
				var ex_d := ex_v as Dictionary
				if not ex_d.is_empty() and bool(ex_d.get("alive", true)):
					var p_v: Variant = ex_d.get("pos", Vector3.INF)
					if p_v is Vector3 and (p_v as Vector3).is_finite():
						var tp := p_v as Vector3
						var d := from_pos.distance_to(tp)
						if d <= max_range_m:
							_tmp_target_out["found"] = true
							_tmp_target_out["id"] = str(ex_d.get("id", ""))
							_tmp_target_out["kind"] = str(ex_d.get("kind", kind_filter))
							_tmp_target_out["name"] = str(ex_d.get("name", "Mục tiêu tập trận"))
							_tmp_target_out["pos"] = tp
							var vel_v: Variant = ex_d.get("vel", Vector3.ZERO)
							_tmp_target_out["vel"] = vel_v as Vector3 if vel_v is Vector3 else Vector3.ZERO
							_tmp_target_out["dist"] = d
							return _tmp_target_out
		# During an active exercise, weapons focus on exercise targets only
		if not allow_unknown_track:
			return _tmp_target_out

	# 2. Live C4ISR Hostile Tracks (strictly skip CIVIL_SAFE / FRIENDLY / CIVIL-UNID!)
	if kind_filter != "SHORE" and _c4isr_net != null and is_instance_valid(_c4isr_net) and _c4isr_net.has_method("get_active_tracks"):
		var tracks_v: Variant = _c4isr_net.call("get_active_tracks")
		if tracks_v is Array:
			var tracks := tracks_v as Array
			var best_d := max_range_m
			var best_idx := -1
			for i: int in range(tracks.size()):
				var tr_v: Variant = tracks[i]
				if not (tr_v is Dictionary):
					continue
				var tr := tr_v as Dictionary
				if not bool(tr.get("active", false)) or bool(tr.get("retreating", false)):
					continue
				var t_type := str(tr.get("type", ""))
				if t_type == "CIVIL-UNID":
					continue
				var iff_s := str(tr.get("iff", ""))
				if iff_s == "CIVIL_SAFE" or iff_s == "FRIENDLY":
					continue
				if not allow_unknown_track and iff_s != "HOSTILE":
					continue
				var dom := str(tr.get("domain", "")).to_upper()
				if not kind_filter.is_empty() and dom != kind_filter:
					continue
				var p_v: Variant = tr.get("pos", Vector3.INF)
				if not (p_v is Vector3) or not (p_v as Vector3).is_finite():
					continue
				var d := from_pos.distance_to(p_v as Vector3)
				if d <= best_d:
					best_d = d
					best_idx = i
			if best_idx >= 0:
				var best_tr := tracks[best_idx] as Dictionary
				_tmp_target_out["found"] = true
				_tmp_target_out["id"] = str(best_tr.get("id", ""))
				_tmp_target_out["kind"] = str(best_tr.get("domain", ""))
				_tmp_target_out["name"] = str(best_tr.get("callsign", "Mục tiêu lạ"))
				_tmp_target_out["pos"] = best_tr.get("pos", Vector3.ZERO) as Vector3
				_tmp_target_out["dist"] = best_d
				return _tmp_target_out

	return _tmp_target_out


# ==============================================================================
# INTERNAL VESSEL HELPERS, SAFE CLAMPING & ZERO-ALLOC SNAPSHOT SYNC
# ==============================================================================

func _resolve_missing_refs() -> void:
	var tree := get_tree()
	if tree == null:
		return
	if _cmd_mgr == null or not is_instance_valid(_cmd_mgr):
		_cmd_mgr = get_node_or_null("/root/IslandCommandManager")
	if _hq179 == null or not is_instance_valid(_hq179):
		_hq179 = tree.get_first_node_in_group("hq179_vessel")
	if (_csb8002 == null or not is_instance_valid(_csb8002)) and _cmd_mgr != null:
		var cv: Variant = _cmd_mgr.get("_csb8002")
		if cv is Node and is_instance_valid(cv as Node):
			_csb8002 = cv as Node
	if _csb8005 == null or not is_instance_valid(_csb8005):
		_csb8005 = tree.get_first_node_in_group("csb8005_vessel")
		if (_csb8005 == null or not is_instance_valid(_csb8005)) and _cmd_mgr != null:
			var cv5: Variant = _cmd_mgr.get("_csb8005")
			if cv5 is Node and is_instance_valid(cv5 as Node):
				_csb8005 = cv5 as Node
	if (_kilo636 == null or not is_instance_valid(_kilo636)) and _cmd_mgr != null:
		var kv: Variant = _cmd_mgr.get("_ssn189")
		if kv is Node and is_instance_valid(kv as Node):
			_kilo636 = kv as Node
	if _c4isr_net == null or not is_instance_valid(_c4isr_net):
		_c4isr_net = tree.get_first_node_in_group("airspace_c4isr_network")
	if _exercise_dir == null or not is_instance_valid(_exercise_dir):
		_exercise_dir = tree.get_first_node_in_group("live_fire_exercise_director")


func _is_exercise_active() -> bool:
	if _exercise_dir != null and is_instance_valid(_exercise_dir) and _exercise_dir.has_method("is_exercise_active"):
		return bool(_exercise_dir.call("is_exercise_active"))
	return false


func _normalize_ship_id(raw: String) -> String:
	var s := raw.strip_edges().to_lower()
	match s:
		"hq179", "hq-179", "hq_179", "flagship":
			return SHIP_HQ179
		"csb8002", "csb-8002", "csb_8002", "hq015", "csb":
			return SHIP_CSB8002
		"csb8005", "csb-8005", "csb_8005", "opv1800", "opv":
			return SHIP_CSB8005
		"kilo636", "kilo-636", "kilo_636", "ssn189", "hq182", "hq-182", "sub":
			return SHIP_KILO636
		_:
			return ""


func _get_ship_display_name(ship_id: String) -> String:
	match ship_id:
		SHIP_HQ179:
			return "Kỳ Hạm HQ-179"
		SHIP_CSB8002:
			return "CSB 8002"
		SHIP_CSB8005:
			return "CSB 8005"
		SHIP_KILO636:
			return "Kilo 636 HQ-182"
		_:
			return ship_id


func _get_ship_node(ship_id: String) -> Node:
	match ship_id:
		SHIP_HQ179:
			return _hq179
		SHIP_CSB8002:
			return _csb8002
		SHIP_CSB8005:
			return _csb8005
		SHIP_KILO636:
			return _kilo636
		_:
			return null


func _get_manual_queue(ship_id: String) -> Array[Vector2]:
	match ship_id:
		SHIP_HQ179:
			return _manual_wps_hq179
		SHIP_CSB8002:
			return _manual_wps_csb8002
		SHIP_CSB8005:
			return _manual_wps_csb8005
		SHIP_KILO636:
			return _manual_wps_kilo636
		_:
			return _manual_wps_hq179


func _get_last_sent_xz(ship_id: String) -> Vector2:
	match ship_id:
		SHIP_HQ179:
			return _last_sent_xz_hq179
		SHIP_CSB8002:
			return _last_sent_xz_csb8002
		SHIP_CSB8005:
			return _last_sent_xz_csb8005
		SHIP_KILO636:
			return _last_sent_xz_kilo636
		_:
			return Vector2.INF


func _set_last_sent_xz(ship_id: String, wp: Vector2) -> void:
	match ship_id:
		SHIP_HQ179:
			_last_sent_xz_hq179 = wp
		SHIP_CSB8002:
			_last_sent_xz_csb8002 = wp
		SHIP_CSB8005:
			_last_sent_xz_csb8005 = wp
		SHIP_KILO636:
			_last_sent_xz_kilo636 = wp


func _get_last_reissue_t(ship_id: String) -> float:
	match ship_id:
		SHIP_HQ179:
			return _last_reissue_hq179
		SHIP_CSB8002:
			return _last_reissue_csb8002
		SHIP_CSB8005:
			return _last_reissue_csb8005
		SHIP_KILO636:
			return _last_reissue_kilo636
		_:
			return -10.0


func _set_last_reissue_t(ship_id: String, t_val: float) -> void:
	match ship_id:
		SHIP_HQ179:
			_last_reissue_hq179 = t_val
		SHIP_CSB8002:
			_last_reissue_csb8002 = t_val
		SHIP_CSB8005:
			_last_reissue_csb8005 = t_val
		SHIP_KILO636:
			_last_reissue_kilo636 = t_val


func _is_ship_player_controlled(ship: Node) -> bool:
	if ship == null or not is_instance_valid(ship):
		return false
	if ship.has_method("is_controlling"):
		return bool(ship.call("is_controlling"))
	if ship.has_method("is_controlled"):
		return bool(ship.call("is_controlled"))
	if ship.has_method("is_player_controlling"):
		return bool(ship.call("is_player_controlling"))
	return false


func _is_ship_on_autopilot(ship: Node) -> bool:
	if ship == null or not is_instance_valid(ship):
		return false
	if ship.has_method("is_autopilot_active"):
		return bool(ship.call("is_autopilot_active"))
	var ap_v: Variant = ship.get("autopilot_mission")
	if ap_v is bool:
		return bool(ap_v)
	return false


func _is_ship_manually_piloted(ship_id: String) -> bool:
	var ship := _get_ship_node(ship_id)
	if ship == null or not is_instance_valid(ship):
		return false
	return _is_ship_player_controlled(ship) and not _is_ship_on_autopilot(ship)


func _get_ship_world_pos(ship_id: String, fallback: Vector3) -> Vector3:
	var ship := _get_ship_node(ship_id)
	if ship != null and is_instance_valid(ship) and ship is Node3D:
		return (ship as Node3D).global_position
	return fallback


func _get_ship_xz(ship_id: String, fallback: Vector2) -> Vector2:
	var ship := _get_ship_node(ship_id)
	if ship != null and is_instance_valid(ship) and ship is Node3D:
		var gp := (ship as Node3D).global_position
		return Vector2(gp.x, gp.z)
	return fallback


func _get_ship_forward_xz(ship_id: String) -> Vector2:
	var ship := _get_ship_node(ship_id)
	if ship != null and is_instance_valid(ship) and ship is Node3D:
		var fwd3 := -(ship as Node3D).global_basis.z
		var f2 := Vector2(fwd3.x, fwd3.z)
		if f2.length_squared() > 0.0001:
			return f2.normalized()
	return Vector2(0.0, 1.0)


func _get_ship_velocity_xz(ship_id: String) -> Vector2:
	var ship := _get_ship_node(ship_id)
	if ship != null and is_instance_valid(ship):
		if ship.has_method("get_world_velocity"):
			var v3_v: Variant = ship.call("get_world_velocity")
			if v3_v is Vector3:
				var v3 := v3_v as Vector3
				return Vector2(v3.x, v3.z)
		var spd_v: Variant = ship.get("_speed_mps")
		if spd_v is float:
			return _get_ship_forward_xz(ship_id) * float(spd_v)
	return Vector2.ZERO


func _clamp_marine_xz(raw_xz: Vector2) -> Vector2:
	if _ocean_physics != null and _ocean_physics.has_method("clamp_marine_destination"):
		var clamped_v: Variant = _ocean_physics.call("clamp_marine_destination", raw_xz, false, false)
		if clamped_v is Vector2:
			return clamped_v as Vector2
	return raw_xz


func _ensure_min_separation(pt: Vector2, other: Vector2, pref_dir: Vector2, dir_sign: float) -> Vector2:
	if not other.is_finite():
		return pt
	var diff := pt - other
	var d := diff.length()
	if d >= PAIR_MIN_SEP_M:
		return pt
	var push_dir := diff.normalized() if d > 1.0 else (pref_dir.normalized() * dir_sign)
	if push_dir.length_squared() < 0.01:
		push_dir = Vector2(dir_sign, 0.0)
	var sep_r := PAIR_MIN_SEP_M + 20.0
	var best := _clamp_marine_xz(other + push_dir * sep_r)
	if best.distance_to(other) >= PAIR_MIN_SEP_M:
		return best
	# Coastal fallback: probe perpendicular & opposite arcs so escorts never collapse onto HQ-179 near an island!
	var perp_l := Vector2(-push_dir.y, push_dir.x)
	var best_d := best.distance_to(other)
	for alt_dir: Vector2 in [perp_l, -perp_l, -push_dir]:
		var cand := _clamp_marine_xz(other + alt_dir * sep_r)
		var cd := cand.distance_to(other)
		if cd >= PAIR_MIN_SEP_M:
			return cand
		if cd > best_d:
			best = cand
			best_d = cd
	return best


func _ensure_min_separation_multi(pt: Vector2, others: Array[Vector2], pref_dir: Vector2) -> Vector2:
	var valid_others: Array[Vector2] = []
	for o: Vector2 in others:
		if o.is_finite():
			valid_others.append(o)
	if valid_others.is_empty():
		return pt
	var min_d := INF
	for o: Vector2 in valid_others:
		min_d = minf(min_d, pt.distance_to(o))
	if min_d >= PAIR_MIN_SEP_M:
		return pt
	var base_dir := pref_dir.normalized() if pref_dir.length_squared() > 0.01 else Vector2(1.0, 0.0)
	var best := pt
	var best_min_d := min_d
	var sep_r := PAIR_MIN_SEP_M + 25.0
	for anchor: Vector2 in valid_others:
		for step_i: int in range(8):
			var ang := float(step_i) * (PI * 0.25)
			var dir := base_dir.rotated(ang)
			for mult: float in [1.0, 1.55]:
				var cand := _clamp_marine_xz(anchor + dir * (sep_r * mult))
				var c_min := INF
				for o: Vector2 in valid_others:
					c_min = minf(c_min, cand.distance_to(o))
				if c_min >= PAIR_MIN_SEP_M:
					return cand
				if c_min > best_min_d:
					best_min_d = c_min
					best = cand
	return best


func _dispatch_ship_goto(ship_id: String, target_xz: Vector2, label: String) -> void:
	var ship := _get_ship_node(ship_id)
	if ship == null or not is_instance_valid(ship):
		return
	if _is_ship_busy_with_sar(ship):
		return

	var safe_xz := _clamp_marine_xz(target_xz)
	if ship.has_method("command_goto_world_xz"):
		ship.call("command_goto_world_xz", safe_xz)
	elif ship_id == SHIP_CSB8002:
		if ship.has_method("update_gps_intercept_target") and bool(ship.call("update_gps_intercept_target", safe_xz, label)):
			pass
		elif ship.has_method("start_gps_autopilot"):
			ship.call("start_gps_autopilot", safe_xz, label, false)
	elif ship.has_method("start_gps_autopilot"):
		ship.call("start_gps_autopilot", safe_xz, label)

	_set_last_sent_xz(ship_id, safe_xz)
	_set_last_reissue_t(ship_id, _elapsed_t)


func _stop_ship_gps_if_idle_and_allowed(ship_id: String) -> void:
	if _is_ship_manually_piloted(ship_id):
		return
	var ship := _get_ship_node(ship_id)
	if ship == null or not is_instance_valid(ship):
		return
	if _is_ship_busy_with_sar(ship):
		return
	if ship_id == SHIP_HQ179:
		if ship.has_method("get_autopilot_mode") and str(ship.call("get_autopilot_mode")) == "gps":
			if ship.has_method("stop_autopilot"):
				ship.call("stop_autopilot")
	elif ship_id == SHIP_CSB8002 or ship_id == SHIP_CSB8005:
		var csb_ap_v: Variant = ship.get("autopilot_mission")
		if csb_ap_v is bool and bool(csb_ap_v) and str(ship.get("_ap_mode")) == "gps":
			if ship.has_method("start_autopilot_patrol"):
				ship.call("start_autopilot_patrol", "stop")
	elif ship_id == SHIP_KILO636:
		var kilo_ap_v: Variant = ship.get("autopilot_mission")
		if kilo_ap_v is bool and bool(kilo_ap_v) and str(ship.get("_ap_route_id")) == "gps":
			if ship.has_method("trigger_action"):
				ship.call("trigger_action", "gps_auto")


func _rebuild_public_waypoints_view() -> void:
	_sync_ship_view_array(SHIP_HQ179, _manual_wps_hq179, _form_goal_hq179, _view_wps_hq179)
	_sync_ship_view_array(SHIP_CSB8002, _manual_wps_csb8002, _form_goal_csb8002, _view_wps_csb8002)
	_sync_ship_view_array(SHIP_CSB8005, _manual_wps_csb8005, _form_goal_csb8005, _view_wps_csb8005)
	_sync_ship_view_array(SHIP_KILO636, _manual_wps_kilo636, _form_goal_kilo636, _view_wps_kilo636)


func _sync_ship_view_array(ship_id: String, manual_q: Array[Vector2], form_goal: Vector2, out_view: Array[Vector2]) -> void:
	out_view.clear()
	if not manual_q.is_empty():
		for i: int in range(manual_q.size()):
			out_view.append(manual_q[i])
		return
	var ship_ref: Node = _get_ship_node(ship_id)
	var is_rth := (ship_ref != null and ship_ref.has_method("is_rth_active") and bool(ship_ref.call("is_rth_active")))
	if _active_formation != FORMATION_NONE and form_goal.is_finite() and not _is_ship_manually_piloted(ship_id) and not bool(_rth_detached_ships.get(ship_id, false)) and not is_rth and not _is_ship_busy_with_sar(ship_ref):
		var cur_xz := _get_ship_xz(ship_id, form_goal)
		if cur_xz.distance_to(form_goal) > FORMATION_STATION_HOLD_M:
			out_view.append(form_goal)


func _build_progress_summary() -> String:
	var total_wps := _manual_wps_hq179.size() + _manual_wps_csb8002.size() + _manual_wps_csb8005.size() + _manual_wps_kilo636.size()
	var form_lbl := get_formation_label(_active_formation)
	var roe_lbl := get_roe_label(_active_roe)
	if not _tracked_contact_summary.is_empty() and _active_roe == ROE_TRACK_ONLY:
		return "%s · %s · %s" % [form_lbl, roe_lbl, _tracked_contact_summary]
	if total_wps > 0:
		return "%s · %s · Tuyến GPS: HQ:%d CSB2:%d CSB5:%d Kilo:%d" % [
			form_lbl,
			roe_lbl,
			_manual_wps_hq179.size(),
			_manual_wps_csb8002.size(),
			_manual_wps_csb8005.size(),
			_manual_wps_kilo636.size(),
		]
	if _active_formation != FORMATION_NONE:
		return "Đội hình %s · ROE: %s" % [form_lbl, roe_lbl]
	return "Biên đội %s · ROE: %s · Sẵn sàng nhận lệnh" % [form_lbl, roe_lbl]


func _refresh_state_snapshot() -> void:
	_state_snapshot["formation"] = _active_formation
	_state_snapshot["formation_label"] = get_formation_label(_active_formation)
	_state_snapshot["roe"] = _active_roe
	_state_snapshot["roe_label"] = get_roe_label(_active_roe)
	_state_snapshot["kilo_target_depth"] = _kilo_target_depth
	_state_snapshot["waypoints"] = _waypoints_dict
	_state_snapshot["progress_summary"] = _build_progress_summary()
