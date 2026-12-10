extends Node
class_name PatrolMissionManager

## V8.8.0 Wave 1 - Air-Sea Patrol & QRA Tactical Mission Director ("Dieu Phoi Nhien Vu Tuan Tra Khong - Hai Quan")
## Coordinates 6 real-time air, sea, and joint patrol/intercept missions across 5 Truong Sa sectors:
## - CAP_ADIZ, INTERCEPT_QRA, SEA_SOVEREIGNTY, RIG_SECURITY, RECON_ISR, JOINT_AIR_SEA (max 3 concurrent)
## - Tracks 100% live 3D progress at 2 Hz from Su-30MK2 squadron, HQ-179, CSB 8002, Kilo 636, AEW&C & C4ISR tracks
## - Soft fuel economy (-3% fuel stock per fighter scramble; emergency QRA always allowed < 15% with logistics warning)
## - Rewards Prestige, Morale, soldier merit (2 soldiers per unit), Diary d36/d37 & 8-entry debrief history
##
## Metal iOS 30/60 FPS Guardrails:
## - 100% zero-alloc in _process() (pre-allocated 3-slot mission pool, overlay pool & KPI snapshot, 2 Hz polling).
## - 0 3D nodes, 0 dynamic outdoor lights, 0 Unicode emojis or non-ASCII arrows (use ASCII ->).
## - Full reference & container cleanup in _exit_tree() -> 0 ObjectDB leaks.

signal mission_updated(mission: Dictionary)
signal mission_completed(mission: Dictionary)
signal mission_announced(msg: String)

const MAX_CONCURRENT_MISSIONS: int = 3
const MAX_HISTORY_ENTRIES: int = 8
const POLL_INTERVAL_SEC: float = 0.5 # 2 Hz live tracking loop
const LAZY_REF_REFRESH_POLLS: int = 4 # Refresh missing world refs every 2.0s

const STATE_DISPATCHED: String = "DISPATCHED"
const STATE_TRANSIT: String = "TRANSIT"
const STATE_EXECUTING: String = "EXECUTING"
const STATE_RTB: String = "RTB"
const STATE_COMPLETED: String = "COMPLETED"
const STATE_CANCELLED: String = "CANCELLED"

const STATE_LABELS_VI: Dictionary = {
	"DISPATCHED": "Xuất kích / Rời cảng",
	"TRANSIT": "Đang cơ động ra khu vực",
	"EXECUTING": "Đang tuần tra / Thực thi",
	"RTB": "Đang thu hồi về căn cứ",
	"COMPLETED": "Hoàn thành nhiệm vụ",
	"CANCELLED": "Đã hủy lệnh",
}

const HARBOR_REF_XZ := Vector2(240.0, 60.0)
const HQ179_BERTH_XZ := Vector2(433.0, 65.0)
const CSB8002_BERTH_XZ := Vector2(236.5, 58.0)
const KILO636_BERTH_XZ := Vector2(133.5, 58.0)
const CHECKPOINT_REACH_DIST_M: float = 280.0
const FUEL_SCRAMBLE_COST: int = 3
const FUEL_LOW_WARN_PCT: int = 15

## 5 Tactical Patrol Sectors across the Truong Sa Archipelago
const PATROL_SECTORS: Dictionary = {
	"north_adiz": {
		"id": "north_adiz",
		"label": "Bắc ADIZ",
		"center": Vector2(0.0, -900.0),
		"radius": 2200.0,
		"color": Color(0.24, 0.78, 1.0, 0.86),
	},
	"se_dk1": {
		"id": "se_dk1",
		"label": "Đông Nam DK1/15",
		"center": Vector2(1150.0, 950.0),
		"radius": 1400.0,
		"color": Color(0.24, 0.92, 0.66, 0.86),
	},
	"oil_rig": {
		"id": "oil_rig",
		"label": "Giàn Đại Hùng-TS",
		"center": Vector2(220.0, 2250.0),
		"radius": 1200.0,
		"color": Color(1.0, 0.72, 0.24, 0.88),
	},
	"outer_islands": {
		"id": "outer_islands",
		"label": "Đảo Ngoài Khơi",
		"center": Vector2(1800.0, -400.0),
		"radius": 2400.0,
		"color": Color(0.48, 0.86, 1.0, 0.86),
	},
	"archipelago": {
		"id": "archipelago",
		"label": "Toàn Quần Đảo",
		"center": Vector2(0.0, -200.0),
		"radius": 2600.0,
		"color": Color(0.98, 0.46, 0.32, 0.90),
	},
}

const SECTOR_ORDER: PackedStringArray = [
	"north_adiz",
	"se_dk1",
	"oil_rig",
	"outer_islands",
	"archipelago",
]

## Pre-allocated safe open-water surface patrol checkpoints per sector (clear of islands, piers & oil rig steel jacket)
const SECTOR_CHECKPOINTS: Dictionary = {
	"north_adiz": [
		Vector2(-680.0, -980.0),
		Vector2(680.0, -980.0),
		Vector2(0.0, -1480.0),
	],
	"se_dk1": [
		Vector2(880.0, 620.0),
		Vector2(1420.0, 1120.0),
		Vector2(980.0, 1260.0),
	],
	"oil_rig": [
		Vector2(-120.0, 2320.0),
		Vector2(220.0, 2120.0),
		Vector2(560.0, 2340.0),
	],
	"outer_islands": [
		Vector2(1380.0, -780.0),
		Vector2(1920.0, -240.0),
		Vector2(1480.0, 280.0),
	],
	"archipelago": [
		Vector2(820.0, -560.0),
		Vector2(980.0, 680.0),
		Vector2(-780.0, 520.0),
	],
}

## 6 Operational Patrol, QRA Intercept, Security, Recon & Joint Missions
const MISSION_DEFS: Dictionary = {
	"CAP_ADIZ": {
		"id": "CAP_ADIZ",
		"title": "Tuần Tra Chiến Đấu Không Phận (CAP)",
		"short_title": "CAP Không Phận",
		"desc": "Cất cánh biên đội tiêm kích Su-30MK2 (8581/8582) bay tuần tra bảo vệ vùng trời & quét radar Bars N011M 4km.",
		"default_sector": "north_adiz",
		"domain": "AIR",
		"uses_su30": true,
		"pair_mode": true,
		"assets": ["su30_1", "su30_2"],
		"merit_unit": "aviation",
		"merit_delta": 14,
		"prestige_reward": 5.0,
		"morale_reward": 4.0,
		"fuel_cost": FUEL_SCRAMBLE_COST,
		"target_exec_sec": 75.0,
		"color": Color(0.24, 0.80, 1.0, 0.90),
	},
	"INTERCEPT_QRA": {
		"id": "INTERCEPT_QRA",
		"title": "Đánh Chặn Trực Chiến Khẩn Cấp (QRA)",
		"short_title": "Đánh Chặn QRA",
		"desc": "Xuất kích khẩn cấp biên đội Su-30MK2 đánh chặn, xác minh IFF hoặc xua đuổi mục tiêu lạ từ mạng C4ISR.",
		"default_sector": "north_adiz",
		"domain": "AIR",
		"uses_su30": true,
		"pair_mode": true,
		"assets": ["su30_1", "su30_2"],
		"merit_unit": "aviation",
		"merit_delta": 18,
		"prestige_reward": 6.0,
		"morale_reward": 5.0,
		"fuel_cost": FUEL_SCRAMBLE_COST,
		"target_exec_sec": 60.0,
		"color": Color(1.0, 0.34, 0.24, 0.92),
	},
	"SEA_SOVEREIGNTY": {
		"id": "SEA_SOVEREIGNTY",
		"title": "Tuần Tra Chủ Quyền Biển (HQ-179 · CSB 8002)",
		"short_title": "Tuần Tra Biển",
		"desc": "Triển khai Kỳ Hạm HQ-179 & Tàu CSB 8002 tuần tra các chốt chủ quyền biển & bảo vệ ngư dân quanh quần đảo.",
		"default_sector": "se_dk1",
		"domain": "SEA",
		"uses_su30": false,
		"pair_mode": false,
		"assets": ["hq179", "csb8002"],
		"merit_unit": "marine",
		"merit_delta": 14,
		"prestige_reward": 5.0,
		"morale_reward": 5.0,
		"fuel_cost": 0,
		"target_exec_sec": 90.0,
		"color": Color(0.22, 0.90, 0.66, 0.88),
	},
	"RIG_SECURITY": {
		"id": "RIG_SECURITY",
		"title": "Bảo Vệ An Ninh Giàn Đại Hùng-TS",
		"short_title": "Bảo Vệ Giàn Khoan",
		"desc": "Cử CSB 8002 & HQ-179 tuần tra vòng ngoài bảo vệ vùng an toàn 500m Giàn Đại Hùng-TS và tàu kho nổi FSO.",
		"default_sector": "oil_rig",
		"domain": "SEA",
		"uses_su30": false,
		"pair_mode": false,
		"assets": ["csb8002", "hq179"],
		"merit_unit": "marine",
		"merit_delta": 15,
		"prestige_reward": 6.0,
		"morale_reward": 5.0,
		"fuel_cost": 0,
		"target_exec_sec": 85.0,
		"color": Color(1.0, 0.72, 0.22, 0.90),
	},
	"RECON_ISR": {
		"id": "RECON_ISR",
		"title": "Trinh Sát Không - Biển (ISR)",
		"short_title": "Trinh Sát ISR",
		"desc": "Cất cánh đơn chiếc Su-30MK2 8581 kết hợp C-295 AEW&C 8904 & UAV-01 trinh sát chuỗi đảo vệ tinh ngoài khơi.",
		"default_sector": "outer_islands",
		"domain": "AIR",
		"uses_su30": true,
		"pair_mode": false,
		"assets": ["su30_1", "c295_aewc", "uav01"],
		"merit_unit": "aviation",
		"merit_delta": 14,
		"prestige_reward": 5.0,
		"morale_reward": 4.0,
		"fuel_cost": FUEL_SCRAMBLE_COST,
		"target_exec_sec": 70.0,
		"color": Color(0.46, 0.86, 1.0, 0.88),
	},
	"JOINT_AIR_SEA": {
		"id": "JOINT_AIR_SEA",
		"title": "Tuần Tra Hiệp Đồng Không - Hải Quân",
		"short_title": "Hiệp Đồng Không-Hải",
		"desc": "Hiệp đồng toàn lực: Biên đội Su-30MK2 (8581/8582) yểm trợ trên không cho HQ-179, CSB 8002 & Tàu ngầm Kilo 636.",
		"default_sector": "archipelago",
		"domain": "JOINT",
		"uses_su30": true,
		"pair_mode": true,
		"assets": ["su30_1", "su30_2", "hq179", "csb8002", "kilo636"],
		"merit_unit": "sub_crew",
		"merit_delta": 20,
		"prestige_reward": 8.0,
		"morale_reward": 7.0,
		"fuel_cost": FUEL_SCRAMBLE_COST,
		"target_exec_sec": 95.0,
		"color": Color(0.98, 0.48, 0.30, 0.92),
	},
}

const MISSION_ORDER: PackedStringArray = [
	"CAP_ADIZ",
	"INTERCEPT_QRA",
	"SEA_SOVEREIGNTY",
	"RIG_SECURITY",
	"RECON_ISR",
	"JOINT_AIR_SEA",
]

## Autoload & live world references (nulled cleanly in _exit_tree)
var _game_state: Node = null
var _cmd_mgr: Node = null
var _life_events: Node = null
var _ocean_phys: Node = null
var _audio_mgr: Node = null

var _su30_squadron: Node = null
var _c4isr: Node = null
var _fleet_cmd: Node = null
var _hq179: Node = null
var _csb8002: Node = null
var _kilo636: Node = null
var _c295_aewc: Node = null
var _casa212: Node = null
var _uav01: Node = null
var _atc_ref: Node = null
var _maritime_sar_mgr: Node = null
var _phys_ops: Node = null
var _daily_life: Node = null

## Pre-allocated zero-alloc pools & views
var _mission_slots: Array[Dictionary] = []
var _active_missions_view: Array[Dictionary] = []
var _overlay_pool: Array[Dictionary] = []
var _active_overlays_view: Array[Dictionary] = []
var _history: Array[Dictionary] = []
var _summary_kpis: Dictionary = {}

## Runtime counters & 2 Hz polling timers
var _poll_accum: float = 0.0
var _ref_poll_counter: int = 0
var _mission_seq: int = 0
var _merit_cursor: int = 0
var _total_completed: int = 0
var _total_cancelled: int = 0
var _su30_sorties_completed: int = 0
var _intercepts_completed: int = 0
var _joint_ops_completed: int = 0
var _cached_clock_min: int = -1
var _cached_clock_str: String = "06:45"


func _ready() -> void:
	name = "PatrolMissionManager"
	add_to_group("patrol_mission_manager")
	_game_state = get_node_or_null("/root/GameState")
	_cmd_mgr = get_node_or_null("/root/IslandCommandManager")
	_life_events = get_node_or_null("/root/IslandLifeEvents")
	_ocean_phys = get_node_or_null("/root/OceanPhysics")
	_audio_mgr = get_node_or_null("/root/AudioManager")
	_phys_ops = get_node_or_null("/root/PhysicalOperationsDirector")
	_daily_life = get_node_or_null("/root/DailyLifeDirector")
	_init_preallocated_pools()
	_resolve_missing_refs()
	_refresh_views_and_kpis()
	set_process(true)


func _exit_tree() -> void:
	set_process(false)
	_game_state = null
	_cmd_mgr = null
	_life_events = null
	_ocean_phys = null
	_audio_mgr = null
	_su30_squadron = null
	_c4isr = null
	_fleet_cmd = null
	_hq179 = null
	_csb8002 = null
	_kilo636 = null
	_c295_aewc = null
	_casa212 = null
	_uav01 = null
	_atc_ref = null
	_maritime_sar_mgr = null
	_phys_ops = null
	_daily_life = null
	_mission_slots.clear()
	_active_missions_view.clear()
	_overlay_pool.clear()
	_active_overlays_view.clear()
	_history.clear()
	_summary_kpis.clear()


# ==============================================================================
# PUBLIC WORLD BINDING & LIFECYCLE API
# ==============================================================================

func bind_su30_squadron(sq: Node) -> void:
	_su30_squadron = sq
	_refresh_views_and_kpis()


func bind_c4isr(c4isr: Node) -> void:
	_c4isr = c4isr


func dispatch_qra_intercept_intruder() -> bool:
	_resolve_missing_refs()
	if _su30_squadron == null or not is_instance_valid(_su30_squadron):
		return false
	var target_track_id := "INTRUDER_ADIZ"
	if _c4isr != null and is_instance_valid(_c4isr) and _c4isr.has_method("is_track_active"):
		if bool(_c4isr.call("is_track_active", "OP_INTRUDER_AIR")):
			target_track_id = "OP_INTRUDER_AIR"
	var scrambled := false
	if _su30_squadron.has_method("scramble_intercept"):
		scrambled = bool(_su30_squadron.call("scramble_intercept", target_track_id, true))
	if not scrambled and _su30_squadron.has_method("scramble_cap"):
		scrambled = bool(_su30_squadron.call("scramble_cap", "north_adiz", true))
	if scrambled:
		_play_dispatch_audio()
		_log_patrol_quiet("[QRA - ADIZ] Biên đội Su-30MK2 8581/8582 cất cánh đánh chặn mục tiêu %s." % target_track_id)
	return scrambled


func reset_for_new_game() -> void:
	for i: int in range(_mission_slots.size()):
		_clear_mission_slot(_mission_slots[i])
	_history.clear()
	_mission_seq = 0
	_merit_cursor = 0
	_total_completed = 0
	_total_cancelled = 0
	_su30_sorties_completed = 0
	_intercepts_completed = 0
	_joint_ops_completed = 0
	_poll_accum = 0.0
	_ref_poll_counter = 0
	_refresh_views_and_kpis()


# ==============================================================================
# PUBLIC MISSION DISPATCH, CANCEL, QUERIES & PERSISTENCE API
# ==============================================================================

func dispatch_mission(mission_type: String, sector_id: String = "", options: Dictionary = {}) -> Dictionary:
	_resolve_missing_refs()
	var mtype := mission_type.strip_edges().to_upper()
	if not MISSION_DEFS.has(mtype):
		return {
			"ok": false,
			"error": "invalid_mission_type",
			"toast": "[TUẦN TRA] Loại nhiệm vụ không hợp lệ: %s" % mission_type,
		}

	var def: Dictionary = MISSION_DEFS[mtype]
	var sec_id := sector_id.strip_edges().to_lower()
	if not PATROL_SECTORS.has(sec_id):
		sec_id = str(def["default_sector"])
	var sec_def: Dictionary = PATROL_SECTORS[sec_id]

	# Prevent duplicate active missions on the same (type, sector_id) (blocks multi-reward exploit)
	for i: int in range(_mission_slots.size()):
		var act_slot: Dictionary = _mission_slots[i]
		if bool(act_slot["active"]) and str(act_slot["type"]) == mtype and str(act_slot["sector_id"]) == sec_id:
			var dup_msg := "Nhiệm vụ này tại khu vực đã chọn đang triển khai!"
			mission_announced.emit("[TUẦN TRA] " + dup_msg)
			return {
				"ok": false,
				"error": "duplicate_mission",
				"toast": dup_msg,
			}

	if _count_active_missions() >= MAX_CONCURRENT_MISSIONS:
		var max_msg := "[TUẦN TRA] Đã đạt tối đa %d nhiệm vụ tuần tra đồng thời! Hãy chờ hoàn thành hoặc hủy bớt lệnh." % MAX_CONCURRENT_MISSIONS
		mission_announced.emit(max_msg)
		return {
			"ok": false,
			"error": "max_concurrent_reached",
			"toast": max_msg,
		}

	var uses_su30 := bool(def["uses_su30"])
	var pair_mode := bool(options.get("pair_mode", bool(def["pair_mode"])))
	var track_id := str(options.get("track_id", "")).strip_edges()
	var target_callsign := ""

	# Pre-check storm hold & Su-30MK2 readiness BEFORE spawning any C4ISR intercept track (prevents orphan BOGEY-AIR!)
	if mtype == "INTERCEPT_QRA" or mtype == "CAP_ADIZ":
		if _su30_squadron != null and is_instance_valid(_su30_squadron):
			var storm_hold_pre := _is_airspace_storm_hold()
			var has_air_pre := _su30_squadron.has_method("has_airborne_jet") and bool(_su30_squadron.call("has_airborne_jet"))
			var ready_pre := _su30_squadron.has_method("is_ready_for_scramble") and bool(_su30_squadron.call("is_ready_for_scramble", false))
			if not has_air_pre and (storm_hold_pre or not ready_pre):
				var pre_fail_msg := (
					"[TUẦN TRA · QRA] Không phận đang TẠM HOÃN DO BÃO (STOP BAR ĐỎ) -> Giữ biên đội Su-30MK2 trực chiến tại sân đỗ!"
					if storm_hold_pre else
					"[TUẦN TRA · QRA] Biên đội Su-30MK2 (8581/8582) đang nạp nhiên liệu hoặc bận nhiệm vụ khác, chưa thể xuất kích!"
				)
				mission_announced.emit(pre_fail_msg)
				return {
					"ok": false,
					"error": "storm_hold" if storm_hold_pre else "su30_unavailable",
					"toast": pre_fail_msg,
				}

	# Resolve or spawn a real C4ISR track for QRA intercept missions (and bind active BOGEY-RIG for RIG_SECURITY)
	if mtype == "INTERCEPT_QRA":
		var resolved_tr := _resolve_or_spawn_intercept_track(track_id, bool(options.get("auto_spawn_target", true)))
		if not resolved_tr.is_empty():
			track_id = str(resolved_tr.get("id", track_id))
			target_callsign = str(resolved_tr.get("callsign", ""))
	elif mtype == "RIG_SECURITY" and track_id.is_empty():
		var rig_tr := _find_active_rig_intruder_track()
		if not rig_tr.is_empty():
			track_id = str(rig_tr.get("id", ""))
			target_callsign = str(rig_tr.get("callsign", ""))

	# Check fuel stock BEFORE scramble (soft fuel economy: < 15% STILL allows emergency QRA scramble with yellow warning!)
	var fuel_warning := ""
	var fuel_before := _get_fuel_stock_pct()
	if uses_su30 and fuel_before < FUEL_LOW_WARN_PCT:
		fuel_warning = "[CẢNH BÁO HẬU CẦN] Dự trữ nhiên liệu đảo chỉ còn %d%% (< 15%%) - Cho phép xuất kích khẩn cấp QRA, hãy điều KamAZ-65224 tiếp nhiên liệu ngay!" % fuel_before

	# Execute actual live 3D force dispatch
	var su30_dispatched := false
	var any_asset_dispatched := false
	if uses_su30:
		if _su30_squadron != null and is_instance_valid(_su30_squadron):
			var storm_hold := _is_airspace_storm_hold()
			if mtype == "CAP_ADIZ" or mtype == "JOINT_AIR_SEA":
				if _su30_squadron.has_method("scramble_cap"):
					su30_dispatched = bool(_su30_squadron.call("scramble_cap", sec_id, pair_mode))
			elif mtype == "INTERCEPT_QRA":
				if _su30_squadron.has_method("scramble_intercept"):
					su30_dispatched = bool(_su30_squadron.call("scramble_intercept", track_id, pair_mode))
			elif mtype == "RECON_ISR":
				if _su30_squadron.has_method("scramble_recon"):
					su30_dispatched = bool(_su30_squadron.call("scramble_recon", sec_id, pair_mode))

			if not su30_dispatched:
				# For RECON_ISR or JOINT_AIR_SEA, check if other domain assets can still carry or fail cleanly if purely Su-30
				if mtype == "CAP_ADIZ" or mtype == "INTERCEPT_QRA":
					var fail_msg := (
						"[TUẦN TRA · QRA] Không phận đang TẠM HOÃN DO BÃO (STOP BAR ĐỎ) -> Giữ biên đội Su-30MK2 trực chiến tại sân đỗ!"
						if storm_hold else
						"[TUẦN TRA · QRA] Biên đội Su-30MK2 (8581/8582) đang nạp nhiên liệu hoặc bận nhiệm vụ khác, chưa thể xuất kích!"
					)
					mission_announced.emit(fail_msg)
					return {
						"ok": false,
						"error": "storm_hold" if storm_hold else "su30_unavailable",
						"toast": fail_msg,
					}
			else:
				any_asset_dispatched = true
		else:
			# Allow clean progression when Su30SquadronAviation is not yet present in scene (e.g. headless/isolated tests)
			su30_dispatched = true
			any_asset_dispatched = true

	# Secondary ISR aircraft support (AEW&C 8904 + CASA-212)
	if mtype == "RECON_ISR":
		if _c295_aewc != null and is_instance_valid(_c295_aewc):
			var aewc_air := bool(_c295_aewc.call("is_airborne")) if _c295_aewc.has_method("is_airborne") else false
			if not aewc_air and _c295_aewc.has_method("scramble_aewc"):
				if bool(_c295_aewc.call("scramble_aewc", false)):
					any_asset_dispatched = true
			elif aewc_air:
				any_asset_dispatched = true
		if _casa212 != null and is_instance_valid(_casa212) and _casa212.has_method("force_recon_sortie"):
			if bool(_casa212.call("force_recon_sortie")):
				any_asset_dispatched = true
		if not any_asset_dispatched:
			var recon_fail := "[TUẦN TRA · ISR] Chưa có phi cơ trinh sát sẵn sàng (Su-30MK2 / AEW&C / CASA-212 đang bận hoặc bão lớn)!"
			mission_announced.emit(recon_fail)
			return {"ok": false, "error": "recon_unavailable", "toast": recon_fail}

	# Surface / Submarine fleet dispatch for SEA_SOVEREIGNTY, RIG_SECURITY, JOINT_AIR_SEA
	var checkpoints := _get_safe_sector_checkpoints(sec_id)
	var domain := str(def["domain"])
	var dispatched_ships := PackedStringArray()
	if domain == "SEA" or domain == "JOINT":
		dispatched_ships = _dispatch_surface_assets(mtype, sec_id, str(def["short_title"]), checkpoints)
		if not dispatched_ships.is_empty():
			any_asset_dispatched = true
		if not any_asset_dispatched:
			var asset_fail := (
				"[TUẦN TRA · HẢI QUÂN] Toàn bộ chiến hạm đang do Thủ trưởng tự lái hoặc chưa sẵn sàng rời cảng!"
				if domain == "SEA" else
				"[TUẦN TRA · HIỆP ĐỒNG] Không có lực lượng Không - Hải quân sẵn sàng triển khai (tàu đang tự lái & không phận bão/bận)!"
			)
			mission_announced.emit(asset_fail)
			return {
				"ok": false,
				"error": "sea_assets_unavailable" if domain == "SEA" else "joint_assets_unavailable",
				"toast": asset_fail,
			}

	# Soft fuel deduction (-3% warehouse fuel stock) when fighters scramble
	if uses_su30 and su30_dispatched:
		if _game_state != null and _game_state.has_method("add_warehouse_stock"):
			_game_state.call("add_warehouse_stock", "fuel", -int(def["fuel_cost"]))

	# Acquire free slot from pre-allocated 3-slot pool
	var slot := _acquire_free_slot()
	if slot.is_empty():
		return {"ok": false, "error": "no_slot", "toast": "[TUẦN TRA] Không còn ô nhiệm vụ trống."}

	_mission_seq += 1
	var mid := "MSN-%03d" % _mission_seq
	var clock_s := _get_clock_str()

	slot["active"] = true
	slot["id"] = mid
	slot["type"] = mtype
	slot["title"] = str(def["title"])
	slot["short_title"] = str(def["short_title"])
	slot["domain"] = domain
	slot["sector_id"] = sec_id
	slot["sector_label"] = str(sec_def["label"])
	slot["sector_center"] = sec_def["center"] as Vector2
	slot["sector_radius"] = float(sec_def["radius"])
	slot["color"] = def["color"] as Color
	slot["state"] = STATE_DISPATCHED
	slot["state_vi"] = str(STATE_LABELS_VI[STATE_DISPATCHED])
	slot["progress"] = 0.0
	slot["exec_elapsed_s"] = 0.0
	slot["air_exec_s"] = 0.0
	slot["sea_exec_s"] = 0.0
	var has_patrol_boost: bool = _has_meeting_buff("patrol_boost")
	var base_exec_s: float = float(def["target_exec_sec"])
	var eff_exec_s: float = snappedf(base_exec_s * 0.80, 1.0) if has_patrol_boost else base_exec_s
	slot["target_exec_s"] = eff_exec_s
	slot["patrol_boost_applied"] = has_patrol_boost
	slot["total_elapsed_s"] = 0.0
	slot["rtb_elapsed_s"] = 0.0
	slot["pair_mode"] = pair_mode
	slot["uses_su30"] = uses_su30
	slot["target_track_id"] = track_id
	slot["target_callsign"] = target_callsign
	slot["assets"] = (def["assets"] as Array).duplicate()
	slot["checkpoints"] = checkpoints
	slot["checkpoint_idx"] = 0
	slot["checkpoints_reached"] = 0
	slot["fuel_warning"] = fuel_warning
	slot["started_time_str"] = clock_s
	slot["merit_unit"] = str(def["merit_unit"])
	slot["merit_delta"] = int(def["merit_delta"])
	slot["prestige_reward"] = float(def["prestige_reward"])
	slot["morale_reward"] = float(def["morale_reward"])
	slot["intercept_resolved"] = false
	slot["airborne_seen"] = false
	slot["rig_bonus_awarded"] = false
	slot["dispatched_ships"] = dispatched_ships
	slot["sea_departed_seen"] = false
	slot["sea_departed_mask"] = 0

	_play_dispatch_audio()
	_refresh_views_and_kpis()

	var target_note := (" -> Mục tiêu %s (%s)" % [target_callsign, track_id]) if not track_id.is_empty() else ""
	var boost_disp_note := " [Nghị quyết Tuần tra: -20% thời gian · +25% thưởng]" if has_patrol_boost else ""
	var toast := "[TUẦN TRA · %s] Khởi động %s tại khu vực %s%s!%s" % [
		mid,
		str(def["short_title"]),
		str(sec_def["label"]),
		target_note,
		boost_disp_note,
	]
	if not fuel_warning.is_empty():
		toast += " | " + fuel_warning

	mission_updated.emit(slot)
	mission_announced.emit(toast)
	return {
		"ok": true,
		"mission_id": mid,
		"mission": slot,
		"fuel_warning": fuel_warning,
		"toast": toast,
	}


func cancel_mission(mission_id: String) -> bool:
	var cid := mission_id.strip_edges()
	if cid.is_empty():
		return false
	for i: int in range(_mission_slots.size()):
		var slot: Dictionary = _mission_slots[i]
		if bool(slot["active"]) and str(slot["id"]) == cid:
			var m_short := str(slot["short_title"])
			var sec_lbl := str(slot["sector_label"])
			var used_su30 := bool(slot["uses_su30"])
			var dom := str(slot["domain"])
			_total_cancelled += 1
			var cancel_copy := {
				"id": cid,
				"type": str(slot["type"]),
				"title": str(slot["title"]),
				"short_title": m_short,
				"sector_id": str(slot["sector_id"]),
				"sector_label": sec_lbl,
				"state": STATE_CANCELLED,
				"state_vi": str(STATE_LABELS_VI[STATE_CANCELLED]),
				"progress": float(slot["progress"]),
				"started_time_str": str(slot["started_time_str"]),
				"ended_time_str": _get_clock_str(),
				"prestige_reward": 0.0,
				"morale_reward": 0.0,
			}
			_clear_mission_slot(slot)
			_push_history_entry(cancel_copy)
			var still_uses_su30 := false
			var still_uses_sea := false
			for j: int in range(_mission_slots.size()):
				var other: Dictionary = _mission_slots[j]
				if not bool(other["active"]) or str(other["state"]) == STATE_RTB:
					continue
				if bool(other["uses_su30"]):
					still_uses_su30 = true
				var odom := str(other["domain"])
				if odom == "SEA" or odom == "JOINT":
					still_uses_sea = true
			_recall_unused_assets(used_su30 and not still_uses_su30, (dom == "SEA" or dom == "JOINT") and not still_uses_sea)
			_refresh_views_and_kpis()
			mission_updated.emit(cancel_copy)
			mission_announced.emit("[TUẦN TRA · %s] Đã hủy lệnh %s (%s) -> Thu hồi lực lượng về vị trí trực chiến!" % [cid, m_short, sec_lbl])
			return true
	return false


func get_active_missions() -> Array:
	return _active_missions_view


func get_active_sector_overlays() -> Array:
	return _active_overlays_view


func get_recent_history() -> Array:
	return _history


func get_summary_kpis() -> Dictionary:
	_refresh_kpis_in_place()
	return _summary_kpis


func serialize_state() -> Dictionary:
	var active_ser: Array[Dictionary] = []
	for i: int in range(_mission_slots.size()):
		var s: Dictionary = _mission_slots[i]
		if not bool(s["active"]):
			continue
		active_ser.append({
			"id": str(s["id"]),
			"type": str(s["type"]),
			"sector_id": str(s["sector_id"]),
			"state": str(s["state"]),
			"progress": snappedf(float(s["progress"]), 0.001),
			"exec_elapsed_s": snappedf(float(s["exec_elapsed_s"]), 0.1),
			"air_exec_s": snappedf(float(s["air_exec_s"]), 0.1),
			"sea_exec_s": snappedf(float(s["sea_exec_s"]), 0.1),
			"total_elapsed_s": snappedf(float(s["total_elapsed_s"]), 0.1),
			"rtb_elapsed_s": snappedf(float(s["rtb_elapsed_s"]), 0.1),
			"pair_mode": bool(s["pair_mode"]),
			"target_track_id": str(s["target_track_id"]),
			"target_callsign": str(s["target_callsign"]),
			"checkpoint_idx": int(s["checkpoint_idx"]),
			"checkpoints_reached": int(s["checkpoints_reached"]),
			"started_time_str": str(s["started_time_str"]),
			"fuel_warning": str(s["fuel_warning"]),
		})

	var hist_ser: Array[Dictionary] = []
	for h: Dictionary in _history:
		hist_ser.append({
			"id": str(h.get("id", "")),
			"type": str(h.get("type", "")),
			"title": str(h.get("title", "")),
			"short_title": str(h.get("short_title", "")),
			"sector_id": str(h.get("sector_id", "")),
			"sector_label": str(h.get("sector_label", "")),
			"state": str(h.get("state", STATE_COMPLETED)),
			"state_vi": str(h.get("state_vi", STATE_LABELS_VI[STATE_COMPLETED])),
			"progress": snappedf(float(h.get("progress", 1.0)), 0.001),
			"started_time_str": str(h.get("started_time_str", "--:--")),
			"ended_time_str": str(h.get("ended_time_str", "--:--")),
			"prestige_reward": float(h.get("prestige_reward", 0.0)),
			"morale_reward": float(h.get("morale_reward", 0.0)),
		})

	return {
		"version": 1,
		"mission_seq": _mission_seq,
		"merit_cursor": _merit_cursor,
		"total_completed": _total_completed,
		"total_cancelled": _total_cancelled,
		"su30_sorties_completed": _su30_sorties_completed,
		"intercepts_completed": _intercepts_completed,
		"joint_ops_completed": _joint_ops_completed,
		"active_missions": active_ser,
		"history": hist_ser,
	}


func deserialize_state(data: Dictionary) -> void:
	reset_for_new_game()
	if data.is_empty():
		return

	_mission_seq = maxi(0, int(data.get("mission_seq", 0)))
	_merit_cursor = maxi(0, int(data.get("merit_cursor", 0)))
	_total_completed = maxi(0, int(data.get("total_completed", 0)))
	_total_cancelled = maxi(0, int(data.get("total_cancelled", 0)))
	_su30_sorties_completed = maxi(0, int(data.get("su30_sorties_completed", 0)))
	_intercepts_completed = maxi(0, int(data.get("intercepts_completed", 0)))
	_joint_ops_completed = maxi(0, int(data.get("joint_ops_completed", 0)))

	var hist_v: Variant = data.get("history", [])
	if hist_v is Array:
		var h_arr := hist_v as Array
		var h_cnt := mini(h_arr.size(), MAX_HISTORY_ENTRIES)
		for i: int in range(h_cnt):
			var item: Variant = h_arr[i]
			if item is Dictionary:
				var hd := item as Dictionary
				var st_s := str(hd.get("state", STATE_COMPLETED))
				_history.append({
					"id": str(hd.get("id", "")),
					"type": str(hd.get("type", "")),
					"title": str(hd.get("title", "")),
					"short_title": str(hd.get("short_title", "")),
					"sector_id": str(hd.get("sector_id", "")),
					"sector_label": str(hd.get("sector_label", "")),
					"state": st_s,
					"state_vi": str(hd.get("state_vi", STATE_LABELS_VI.get(st_s, st_s))),
					"progress": clampf(float(hd.get("progress", 1.0)), 0.0, 1.0),
					"started_time_str": str(hd.get("started_time_str", "--:--")),
					"ended_time_str": str(hd.get("ended_time_str", "--:--")),
					"prestige_reward": float(hd.get("prestige_reward", 0.0)),
					"morale_reward": float(hd.get("morale_reward", 0.0)),
				})

	# Do NOT restore stale mid-flight active_missions from previous sessions:
	# SaveManager.load_game() returns fighters & naval units safely to QRA apron / berths, so keeping
	# old active_missions would cause frozen zombie missions or free INTERCEPT_QRA rewards on load.
	_active_missions_view.clear()
	_active_overlays_view.clear()
	_refresh_views_and_kpis()


# ==============================================================================
# ZERO-ALLOC 2 HZ SIMULATION LOOP
# ==============================================================================

func _process(delta: float) -> void:
	if delta <= 0.0:
		return
	var dt := minf(delta, 0.05)
	_poll_accum += dt
	if _poll_accum < POLL_INTERVAL_SEC:
		return
	var step_dt := _poll_accum
	_poll_accum = 0.0
	_tick_missions_2hz(step_dt)


func _tick_missions_2hz(step_dt: float) -> void:
	_ref_poll_counter += 1
	if _ref_poll_counter >= LAZY_REF_REFRESH_POLLS:
		_ref_poll_counter = 0
		_resolve_missing_refs()

	var in_title := (_game_state != null and bool(_game_state.get("title_screen_open")))
	var in_cinematic := (_game_state != null and bool(_game_state.get("cinematic_playing")))
	if in_title or in_cinematic:
		return

	# v15.0.0 Op #6: Sync airborne Su-30MK2 proximity to IntruderAircraft at 2 Hz (zero-alloc when idle)
	_poll_op_qra_air_intercept(POLL_INTERVAL_SEC)

	if _active_missions_view.is_empty():
		return

	var any_changed := false
	for i: int in range(MAX_CONCURRENT_MISSIONS):
		var s: Dictionary = _mission_slots[i]
		if not bool(s["active"]):
			continue
		if _step_single_mission(s, step_dt):
			any_changed = true

	if any_changed:
		_refresh_views_and_kpis()
	else:
		_refresh_kpis_in_place()


func _step_single_mission(s: Dictionary, step_dt: float) -> bool:
	var prev_state := str(s["state"])
	var prev_prog := float(s["progress"])
	s["total_elapsed_s"] = float(s["total_elapsed_s"]) + step_dt

	var mtype := str(s["type"])
	var dom := str(s["domain"])
	var sec_center := s["sector_center"] as Vector2
	var sec_radius := float(s["sector_radius"])
	var target_exec := maxf(float(s["target_exec_s"]), 10.0)
	var state := prev_state

	# Sample live asset telemetry without any allocations
	var sec_id := str(s["sector_id"])
	var air_accept_r := maxf(sec_radius + 650.0, 2200.0)
	var su30_air_cnt := _count_airborne_su30_in_sector(sec_center, air_accept_r, sec_id)
	var any_su30_air := _is_any_su30_airborne()
	if any_su30_air:
		s["airborne_seen"] = true
	var aewc_air := _is_aewc_airborne()
	var aewc_in_sec := aewc_air and (_get_aewc_xz().distance_to(sec_center) <= air_accept_r)
	var air_unit_air := any_su30_air or (mtype == "RECON_ISR" and aewc_air)
	var air_in_sec := (su30_air_cnt > 0) or (mtype == "RECON_ISR" and aewc_in_sec)

	var sea_underway := _is_any_surface_ship_underway(mtype == "JOINT_AIR_SEA")
	var sea_in_sec := _is_any_surface_ship_in_sector(sec_center, sec_radius, mtype == "JOINT_AIR_SEA")
	if dom == "SEA" or dom == "JOINT":
		_update_dispatched_sea_departure(s)

	# Check C4ISR intercept track live state for INTERCEPT_QRA
	var track_id := str(s["target_track_id"])
	var track_resolved := false
	var track_pos := Vector3.ZERO
	if mtype == "INTERCEPT_QRA" and not track_id.is_empty() and _c4isr != null and is_instance_valid(_c4isr):
		if _c4isr.has_method("is_track_resolved"):
			track_resolved = bool(_c4isr.call("is_track_resolved", track_id))
		elif _c4isr.has_method("is_track_active"):
			track_resolved = not bool(_c4isr.call("is_track_active", track_id))
		if not track_resolved and _c4isr.has_method("get_track_live_pos"):
			track_pos = _c4isr.call("get_track_live_pos", track_id, Vector3.ZERO) as Vector3

	match state:
		STATE_DISPATCHED:
			var departed := false
			if dom == "AIR":
				departed = air_unit_air or track_resolved
			elif dom == "SEA":
				departed = sea_underway or sea_in_sec
			else:
				departed = air_unit_air or sea_underway or sea_in_sec
			if departed:
				s["state"] = STATE_TRANSIT
				s["state_vi"] = str(STATE_LABELS_VI[STATE_TRANSIT])
				_log_patrol_quiet("[TUẦN TRA - %s] %s (%s) đã xuất kích -> đang cơ động ra khu vực." % [str(s["id"]), str(s["short_title"]), str(s["sector_label"])])
				mission_updated.emit(s)
				return true

		STATE_TRANSIT:
			var arrived := false
			if mtype == "INTERCEPT_QRA":
				if track_resolved:
					arrived = true
				elif any_su30_air:
					var d_trk := _get_min_su30_dist_to_xz(Vector2(track_pos.x, track_pos.z)) if not track_id.is_empty() else _get_min_su30_dist_to_xz(sec_center)
					arrived = (d_trk <= 2200.0) or air_in_sec
			elif dom == "AIR":
				arrived = air_in_sec
			elif dom == "SEA":
				arrived = sea_in_sec or _is_any_ship_near_active_checkpoint(s, 450.0)
			else:
				arrived = air_in_sec or sea_in_sec

			if arrived:
				s["state"] = STATE_EXECUTING
				s["state_vi"] = str(STATE_LABELS_VI[STATE_EXECUTING])
				_log_patrol_quiet("[TUẦN TRA - %s] %s đã tới khu vực %s -> bắt đầu tuần tra thực địa." % [str(s["id"]), str(s["short_title"]), str(s["sector_label"])])
				mission_updated.emit(s)
				return true

		STATE_EXECUTING:
			var prog := float(s["progress"])
			if mtype == "INTERCEPT_QRA":
				if track_resolved:
					s["intercept_resolved"] = true
					prog = 1.0
				elif not track_id.is_empty():
					if any_su30_air:
						s["exec_elapsed_s"] = float(s["exec_elapsed_s"]) + step_dt
						var d_b := _get_min_su30_dist_to_xz(Vector2(track_pos.x, track_pos.z))
						var close_p := clampf(1.0 - (d_b / 3200.0), 0.12, 0.90)
						var time_p := clampf(float(s["exec_elapsed_s"]) / target_exec, 0.0, 0.92)
						prog = maxf(prog, maxf(close_p, time_p))
					elif bool(s["airborne_seen"]):
						# Fighters returned after intercepting/losing track
						prog = 1.0
				else:
					if air_in_sec:
						var mult_q := 1.25 if su30_air_cnt >= 2 else 1.0
						s["exec_elapsed_s"] = float(s["exec_elapsed_s"]) + step_dt * mult_q
						prog = clampf(float(s["exec_elapsed_s"]) / target_exec, 0.0, 1.0)
					elif bool(s["airborne_seen"]) and not any_su30_air and prog >= 0.65:
						prog = 1.0

			elif mtype == "CAP_ADIZ" or mtype == "RECON_ISR":
				if air_in_sec:
					var mult_a := 1.25 if su30_air_cnt >= 2 else 1.0
					s["exec_elapsed_s"] = float(s["exec_elapsed_s"]) + step_dt * mult_a
					prog = clampf(float(s["exec_elapsed_s"]) / target_exec, 0.0, 1.0)
				elif bool(s["airborne_seen"]) and not air_unit_air and prog >= 0.70:
					prog = 1.0

			elif mtype == "SEA_SOVEREIGNTY" or mtype == "RIG_SECURITY":
				_advance_surface_checkpoints(s)
				if sea_in_sec:
					s["exec_elapsed_s"] = float(s["exec_elapsed_s"]) + step_dt
				var cps := s["checkpoints"] as PackedVector2Array
				var cp_total := maxi(cps.size(), 1)
				var cp_ratio := clampf(float(int(s["checkpoints_reached"])) / float(cp_total), 0.0, 1.0)
				var dwell_ratio := clampf(float(s["exec_elapsed_s"]) / target_exec, 0.0, 1.0)
				var rig_bonus := 0.0
				if mtype == "RIG_SECURITY":
					if not bool(s["rig_bonus_awarded"]) and not track_id.is_empty() and _c4isr != null and is_instance_valid(_c4isr):
						var rig_cleared := false
						if _c4isr.has_method("is_track_resolved"):
							rig_cleared = bool(_c4isr.call("is_track_resolved", track_id))
						elif _c4isr.has_method("is_track_active"):
							rig_cleared = not bool(_c4isr.call("is_track_active", track_id))
						if rig_cleared:
							s["rig_bonus_awarded"] = true
					if bool(s["rig_bonus_awarded"]):
						rig_bonus = 0.35
				prog = clampf(maxf(cp_ratio, dwell_ratio * 0.65 + cp_ratio * 0.35) + rig_bonus, 0.0, 1.0)

			else:
				# JOINT_AIR_SEA: combines live air CAP dwell + surface/sub checkpoints & sector presence
				_advance_surface_checkpoints(s)
				if air_in_sec:
					var mult_j := 1.25 if su30_air_cnt >= 2 else 1.0
					s["air_exec_s"] = float(s["air_exec_s"]) + step_dt * mult_j
				if sea_in_sec:
					s["sea_exec_s"] = float(s["sea_exec_s"]) + step_dt
				var cps_j := s["checkpoints"] as PackedVector2Array
				var cp_ratio_j := clampf(float(int(s["checkpoints_reached"])) / float(maxi(cps_j.size(), 1)), 0.0, 1.0)
				var air_p := clampf(float(s["air_exec_s"]) / (target_exec * 0.80), 0.0, 1.0)
				var sea_p := clampf(maxf(cp_ratio_j, float(s["sea_exec_s"]) / (target_exec * 0.85)), 0.0, 1.0)
				var combined := air_p * 0.5 + sea_p * 0.5
				# Allow completion if one domain performs extended sustained patrol (prevents softlock if other unit is recalled)
				var solo_fallback := maxf(
					clampf(float(s["air_exec_s"]) / (target_exec * 1.35), 0.0, 1.0),
					clampf(float(s["sea_exec_s"]) / (target_exec * 1.35), 0.0, 1.0)
				)
				prog = clampf(maxf(combined, solo_fallback), 0.0, 1.0)
				s["exec_elapsed_s"] = maxf(float(s["air_exec_s"]), float(s["sea_exec_s"]))

			s["progress"] = prog
			if prog >= 0.999:
				s["progress"] = 1.0
				s["state"] = STATE_RTB
				s["state_vi"] = str(STATE_LABELS_VI[STATE_RTB])
				s["rtb_elapsed_s"] = 0.0
				_trigger_rtb_for_slot(s)
				_log_patrol_quiet("[TUẦN TRA - %s] %s hoàn tất tuần tra %s -> đang thu hồi về căn cứ." % [str(s["id"]), str(s["short_title"]), str(s["sector_label"])])
				mission_updated.emit(s)
				return true

		STATE_RTB:
			var rtb_t := float(s["rtb_elapsed_s"]) + step_dt
			s["rtb_elapsed_s"] = rtb_t
			var ready_to_complete := false
			var sea_rtb_done := _is_dispatched_ship_returned_to_harbor(s)
			if dom == "AIR":
				ready_to_complete = (not air_unit_air) or (rtb_t >= 25.0)
			elif dom == "SEA":
				ready_to_complete = sea_rtb_done or (rtb_t >= 15.0)
			else:
				var has_sea_dispatched := not (s["dispatched_ships"] as PackedStringArray).is_empty()
				ready_to_complete = ((not air_unit_air) and ((not has_sea_dispatched) or sea_rtb_done)) or (rtb_t >= 20.0)
			if ready_to_complete:
				_complete_mission(s)
				return true

	if absf(float(s["progress"]) - prev_prog) >= 0.02:
		_sync_overlay_slot(int(s["slot_idx"]), s)
		mission_updated.emit(s)
		return true
	return false


func _complete_mission(s: Dictionary) -> void:
	var mid := str(s["id"])
	var mtype := str(s["type"])
	var mtitle := str(s["title"])
	var mshort := str(s["short_title"])
	var sec_id := str(s["sector_id"])
	var sec_lbl := str(s["sector_label"])
	var uses_su30 := bool(s["uses_su30"])
	var p_rew := float(s["prestige_reward"])
	var m_rew := float(s["morale_reward"])
	var merit_unit := str(s["merit_unit"])
	var merit_delta := int(s["merit_delta"])
	var has_patrol_boost: bool = bool(s.get("patrol_boost_applied", false)) or _has_meeting_buff("patrol_boost")
	if has_patrol_boost:
		p_rew = snappedf(p_rew * 1.25, 0.5)
		merit_delta = int(roundi(float(merit_delta) * 1.25))
	var started_s := str(s["started_time_str"])
	var ended_s := _get_clock_str()

	# 1. Prestige & Morale rewards
	if _game_state != null:
		if _game_state.has_method("add_prestige"):
			_game_state.call("add_prestige", p_rew)
		if _game_state.has_method("add_morale"):
			_game_state.call("add_morale", m_rew)

	# 2. Soldier merit for 2 matching personnel in IslandCommandManager
	var merit_reason := "Hoàn thành nhiệm vụ %s (%s)" % [mshort, sec_lbl]
	_award_soldier_merit_for_mission(mtype, merit_unit, merit_delta, merit_reason)

	# 3. Unlock milestone diaries: d36 (first Su-30MK2 sortie) & d37 (first JOINT_AIR_SEA mission)
	if _life_events != null and _life_events.has_method("unlock_diary"):
		if uses_su30:
			_life_events.call("unlock_diary", "d36")
		if mtype == "JOINT_AIR_SEA":
			_life_events.call("unlock_diary", "d37")

	# 4. Update KPIs & immutable 8-entry debrief history
	_total_completed += 1
	if uses_su30:
		_su30_sorties_completed += 1
	if mtype == "INTERCEPT_QRA":
		_intercepts_completed += 1
	if mtype == "JOINT_AIR_SEA":
		_joint_ops_completed += 1

	var completed_entry := {
		"id": mid,
		"type": mtype,
		"title": mtitle,
		"short_title": mshort,
		"sector_id": sec_id,
		"sector_label": sec_lbl,
		"state": STATE_COMPLETED,
		"state_vi": str(STATE_LABELS_VI[STATE_COMPLETED]),
		"progress": 1.0,
		"started_time_str": started_s,
		"ended_time_str": ended_s,
		"prestige_reward": p_rew,
		"morale_reward": m_rew,
		"merit_delta": merit_delta,
		"patrol_boost_applied": has_patrol_boost,
	}
	_push_history_entry(completed_entry)
	_clear_mission_slot(s)
	_refresh_views_and_kpis()
	_play_dispatch_audio()

	var p_fmt := ("%.1f" % p_rew) if absf(p_rew - roundf(p_rew)) > 0.05 else ("%.0f" % p_rew)
	var boost_done_note := " [Buff Nghị quyết Tuần tra +25% Uy tín & Công trạng]" if has_patrol_boost else ""
	var msg := "[TUẦN TRA · %s] HOÀN THÀNH %s (%s)! (+%s Uy tín · +%.0f Quân Dân · +%d Công trạng quân nhân)%s" % [
		mid, mshort, sec_lbl, p_fmt, m_rew, merit_delta, boost_done_note
	]
	mission_completed.emit(completed_entry)
	mission_announced.emit(msg)


func _has_meeting_buff(buff_id: String) -> bool:
	if not is_inside_tree():
		return false
	var tree := get_tree()
	if tree == null:
		return false
	var mm: Node = tree.get_first_node_in_group("hq_meeting_manager")
	if mm != null and is_instance_valid(mm) and mm.has_method("has_active_buff"):
		return bool(mm.call("has_active_buff", buff_id))
	return false


# ==============================================================================
# INTERNAL HELPERS (ZERO-ALLOC POOLS, ASSET DISPATCH, MERIT & QUERIES)
# ==============================================================================

func _init_preallocated_pools() -> void:
	_mission_slots.clear()
	_overlay_pool.clear()
	for i: int in range(MAX_CONCURRENT_MISSIONS):
		_mission_slots.append({
			"slot_idx": i,
			"active": false,
			"id": "",
			"type": "",
			"title": "",
			"short_title": "",
			"domain": "AIR",
			"sector_id": "north_adiz",
			"sector_label": "Bắc ADIZ",
			"sector_center": Vector2(0.0, -900.0),
			"sector_radius": 2200.0,
			"color": Color(0.24, 0.78, 1.0, 0.86),
			"state": STATE_DISPATCHED,
			"state_vi": str(STATE_LABELS_VI[STATE_DISPATCHED]),
			"progress": 0.0,
			"exec_elapsed_s": 0.0,
			"air_exec_s": 0.0,
			"sea_exec_s": 0.0,
			"target_exec_s": 75.0,
			"total_elapsed_s": 0.0,
			"rtb_elapsed_s": 0.0,
			"pair_mode": true,
			"uses_su30": false,
			"target_track_id": "",
			"target_callsign": "",
			"assets": [],
			"checkpoints": PackedVector2Array(),
			"checkpoint_idx": 0,
			"checkpoints_reached": 0,
			"fuel_warning": "",
			"started_time_str": "--:--",
			"merit_unit": "aviation",
			"merit_delta": 14,
			"prestige_reward": 5.0,
			"morale_reward": 4.0,
			"intercept_resolved": false,
			"airborne_seen": false,
			"rig_bonus_awarded": false,
			"dispatched_ships": PackedStringArray(),
			"sea_departed_seen": false,
			"sea_departed_mask": 0,
			"patrol_boost_applied": false,
		})
		_overlay_pool.append({
			"mission_id": "",
			"mission_type": "",
			"title": "",
			"short_title": "",
			"sector_id": "",
			"sector_label": "",
			"center": Vector2.ZERO,
			"radius": 1200.0,
			"color": Color(0.24, 0.78, 1.0, 0.86),
			"state": STATE_DISPATCHED,
			"progress": 0.0,
			"checkpoints": PackedVector2Array(),
			"checkpoint_idx": 0,
		})

	_summary_kpis = {
		"active_count": 0,
		"max_concurrent": MAX_CONCURRENT_MISSIONS,
		"completed_total": 0,
		"cancelled_total": 0,
		"su30_sorties": 0,
		"intercepts_completed": 0,
		"joint_ops_completed": 0,
		"fuel_stock_pct": 80,
		"fuel_low_warning": false,
		"su30_ready_count": 0,
		"su30_airborne_count": 0,
	}


func _clear_mission_slot(s: Dictionary) -> void:
	s["active"] = false
	s["id"] = ""
	s["type"] = ""
	s["title"] = ""
	s["short_title"] = ""
	s["state"] = STATE_DISPATCHED
	s["state_vi"] = str(STATE_LABELS_VI[STATE_DISPATCHED])
	s["progress"] = 0.0
	s["exec_elapsed_s"] = 0.0
	s["air_exec_s"] = 0.0
	s["sea_exec_s"] = 0.0
	s["total_elapsed_s"] = 0.0
	s["rtb_elapsed_s"] = 0.0
	s["uses_su30"] = false
	s["target_track_id"] = ""
	s["target_callsign"] = ""
	s["checkpoint_idx"] = 0
	s["checkpoints_reached"] = 0
	s["fuel_warning"] = ""
	s["intercept_resolved"] = false
	s["airborne_seen"] = false
	s["rig_bonus_awarded"] = false
	s["dispatched_ships"] = PackedStringArray()
	s["sea_departed_seen"] = false
	s["sea_departed_mask"] = 0
	s["patrol_boost_applied"] = false


func _acquire_free_slot() -> Dictionary:
	for i: int in range(_mission_slots.size()):
		if not bool(_mission_slots[i]["active"]):
			return _mission_slots[i]
	return {}


func _count_active_missions() -> int:
	var c := 0
	for i: int in range(_mission_slots.size()):
		if bool(_mission_slots[i]["active"]):
			c += 1
	return c


func _push_history_entry(entry: Dictionary) -> void:
	_history.insert(0, entry)
	if _history.size() > MAX_HISTORY_ENTRIES:
		_history.resize(MAX_HISTORY_ENTRIES)


func _refresh_views_and_kpis() -> void:
	_active_missions_view.clear()
	_active_overlays_view.clear()
	for i: int in range(_mission_slots.size()):
		var s: Dictionary = _mission_slots[i]
		if not bool(s["active"]):
			continue
		_active_missions_view.append(s)
		_sync_overlay_slot(i, s)
		_active_overlays_view.append(_overlay_pool[i])
	_refresh_kpis_in_place()


func _sync_overlay_slot(idx: int, s: Dictionary) -> void:
	if idx < 0 or idx >= _overlay_pool.size():
		return
	var ov: Dictionary = _overlay_pool[idx]
	ov["mission_id"] = str(s["id"])
	ov["mission_type"] = str(s["type"])
	ov["title"] = str(s["title"])
	ov["short_title"] = str(s["short_title"])
	ov["sector_id"] = str(s["sector_id"])
	ov["sector_label"] = str(s["sector_label"])
	ov["center"] = s["sector_center"] as Vector2
	ov["radius"] = float(s["sector_radius"])
	ov["color"] = s["color"] as Color
	ov["state"] = str(s["state"])
	ov["progress"] = float(s["progress"])
	ov["checkpoints"] = s["checkpoints"]
	ov["checkpoint_idx"] = int(s["checkpoint_idx"])


func _refresh_kpis_in_place() -> void:
	var fuel_pct := _get_fuel_stock_pct()
	var su_air := _count_total_airborne_su30()
	var su_ready := 0
	if _su30_squadron != null and is_instance_valid(_su30_squadron):
		if _su30_squadron.has_method("is_ready_for_scramble"):
			if bool(_su30_squadron.call("is_ready_for_scramble", true)):
				su_ready = 2
			elif bool(_su30_squadron.call("is_ready_for_scramble", false)):
				su_ready = 1
	_summary_kpis["active_count"] = _active_missions_view.size()
	_summary_kpis["max_concurrent"] = MAX_CONCURRENT_MISSIONS
	_summary_kpis["completed_total"] = _total_completed
	_summary_kpis["cancelled_total"] = _total_cancelled
	_summary_kpis["su30_sorties"] = _su30_sorties_completed
	_summary_kpis["intercepts_completed"] = _intercepts_completed
	_summary_kpis["joint_ops_completed"] = _joint_ops_completed
	_summary_kpis["fuel_stock_pct"] = fuel_pct
	_summary_kpis["fuel_low_warning"] = (fuel_pct < FUEL_LOW_WARN_PCT)
	_summary_kpis["su30_ready_count"] = su_ready
	_summary_kpis["su30_airborne_count"] = su_air


func _resolve_or_spawn_intercept_track(requested_id: String, allow_spawn: bool) -> Dictionary:
	if _c4isr == null or not is_instance_valid(_c4isr):
		return {}
	if not requested_id.is_empty():
		if _c4isr.has_method("get_track_by_id"):
			var ex_v: Variant = _c4isr.call("get_track_by_id", requested_id)
			if ex_v is Dictionary and not (ex_v as Dictionary).is_empty():
				return ex_v as Dictionary
	if _c4isr.has_method("get_active_tracks"):
		var trs_v: Variant = _c4isr.call("get_active_tracks")
		if trs_v is Array:
			var best_air: Dictionary = {}
			var best_any: Dictionary = {}
			for tv: Variant in (trs_v as Array):
				if not (tv is Dictionary):
					continue
				var tr := tv as Dictionary
				if not bool(tr.get("active", false)) or bool(tr.get("retreating", false)) or bool(tr.get("is_exercise", false)):
					continue
				if str(tr.get("iff", "")) == "CIVIL_SAFE":
					continue
				if str(tr.get("domain", "")) == "AIR" and best_air.is_empty():
					best_air = tr
				if best_any.is_empty():
					best_any = tr
			if not best_air.is_empty():
				return best_air
			if not best_any.is_empty():
				return best_any
	if allow_spawn and not is_maritime_sar_active() and _c4isr.has_method("trigger_adiz_drill"):
		var drill_v: Variant = _c4isr.call("trigger_adiz_drill", "BOGEY-AIR", false)
		if drill_v is Dictionary and bool((drill_v as Dictionary).get("ok", false)):
			var tr_v: Variant = (drill_v as Dictionary).get("track", {})
			if tr_v is Dictionary:
				return tr_v as Dictionary
	return {}


func _find_active_rig_intruder_track() -> Dictionary:
	if _c4isr == null or not is_instance_valid(_c4isr) or not _c4isr.has_method("get_active_tracks"):
		return {}
	var trs_v: Variant = _c4isr.call("get_active_tracks")
	if trs_v is Array:
		for tv: Variant in (trs_v as Array):
			if tv is Dictionary:
				var tr := tv as Dictionary
				if bool(tr.get("active", false)) and not bool(tr.get("retreating", false)) and str(tr.get("type", "")) == "BOGEY-RIG":
					return tr
	return {}


func _get_safe_sector_checkpoints(sec_id: String) -> PackedVector2Array:
	var raw_cps: Array = SECTOR_CHECKPOINTS.get(sec_id, SECTOR_CHECKPOINTS["se_dk1"]) as Array
	var out := PackedVector2Array()
	for idx: int in range(raw_cps.size()):
		var pt := raw_cps[idx] as Vector2
		if _ocean_phys != null and _ocean_phys.has_method("clamp_marine_destination"):
			pt = _ocean_phys.call("clamp_marine_destination", pt, false) as Vector2
		out.append(pt)
	return out


func _dispatch_surface_assets(
	mtype: String,
	_sec_id: String,
	label: String,
	checkpoints: PackedVector2Array
) -> PackedStringArray:
	var dispatched := PackedStringArray()
	if checkpoints.is_empty():
		return dispatched
	var use_hq := (mtype == "SEA_SOVEREIGNTY" or mtype == "RIG_SECURITY" or mtype == "JOINT_AIR_SEA")
	var use_csb := (mtype == "SEA_SOVEREIGNTY" or mtype == "RIG_SECURITY" or mtype == "JOINT_AIR_SEA")
	var use_kilo := (mtype == "JOINT_AIR_SEA")

	# Temporarily silence per-waypoint FleetCommandManager toasts (avoids 6-9 overlapping toasts on batch patrol dispatch)
	var blocked_fleet_sigs := false
	if _fleet_cmd != null and is_instance_valid(_fleet_cmd) and not _fleet_cmd.is_blocking_signals():
		_fleet_cmd.set_block_signals(true)
		blocked_fleet_sigs = true

	if use_hq and _hq179 != null and is_instance_valid(_hq179) and not _is_node_player_controlled(_hq179):
		_queue_ship_patrol_route("hq179", _hq179, checkpoints, label)
		dispatched.append("hq179")
	if use_csb and _csb8002 != null and is_instance_valid(_csb8002) and not _is_node_player_controlled(_csb8002) and not _is_csb8002_busy_with_sar():
		var csb_cps := PackedVector2Array()
		for i: int in range(checkpoints.size()):
			var off_pt := checkpoints[i] + Vector2(140.0, -90.0)
			if _ocean_phys != null and _ocean_phys.has_method("clamp_marine_destination"):
				off_pt = _ocean_phys.call("clamp_marine_destination", off_pt, false) as Vector2
			csb_cps.append(off_pt)
		_queue_ship_patrol_route("csb8002", _csb8002, csb_cps, label)
		dispatched.append("csb8002")
	if use_kilo and _kilo636 != null and is_instance_valid(_kilo636) and not _is_node_player_controlled(_kilo636):
		var kilo_cps := PackedVector2Array()
		for i: int in range(checkpoints.size()):
			var koff_pt := checkpoints[i] + Vector2(-150.0, 110.0)
			if _ocean_phys != null and _ocean_phys.has_method("clamp_marine_destination"):
				koff_pt = _ocean_phys.call("clamp_marine_destination", koff_pt, false) as Vector2
			kilo_cps.append(koff_pt)
		_queue_ship_patrol_route("kilo636", _kilo636, kilo_cps, label)
		dispatched.append("kilo636")

	if blocked_fleet_sigs and _fleet_cmd != null and is_instance_valid(_fleet_cmd):
		_fleet_cmd.set_block_signals(false)
		if not dispatched.is_empty() and _fleet_cmd.has_signal("fleet_command_changed"):
			_fleet_cmd.emit_signal("fleet_command_changed")
	return dispatched


func _queue_ship_patrol_route(ship_id: String, ship_node: Node, checkpoints: PackedVector2Array, label: String) -> void:
	if checkpoints.is_empty():
		return
	if _fleet_cmd != null and is_instance_valid(_fleet_cmd) and _fleet_cmd.has_method("add_ship_waypoint"):
		for i: int in range(mini(checkpoints.size(), 3)):
			_fleet_cmd.call("add_ship_waypoint", ship_id, checkpoints[i], i == 0)
		return
	var cp0 := checkpoints[0]
	if ship_id == "csb8002" and ship_node.has_method("start_gps_autopilot"):
		ship_node.call("start_gps_autopilot", cp0, label, false)
	elif ship_node.has_method("start_gps_autopilot"):
		ship_node.call("start_gps_autopilot", cp0, label)
	elif ship_node.has_method("command_goto_world_xz"):
		ship_node.call("command_goto_world_xz", cp0)


func _advance_surface_checkpoints(s: Dictionary) -> void:
	var cps := s["checkpoints"] as PackedVector2Array
	var cp_idx := int(s["checkpoint_idx"])
	var reached := int(s["checkpoints_reached"])
	if cps.is_empty() or reached >= cps.size():
		return
	var cur_cp := cps[clampi(cp_idx, 0, cps.size() - 1)]
	var include_kilo := (str(s["type"]) == "JOINT_AIR_SEA")
	var d_min := _get_min_surface_dist_to_xz(cur_cp, include_kilo)
	if d_min <= CHECKPOINT_REACH_DIST_M:
		reached += 1
		s["checkpoints_reached"] = reached
		if reached < cps.size():
			s["checkpoint_idx"] = reached
			# Guide ships toward next checkpoint if FleetCommandManager is not already holding the queue
			if _fleet_cmd == null or not is_instance_valid(_fleet_cmd):
				var next_cp := cps[reached]
				var lbl := str(s["short_title"])
				if _hq179 != null and is_instance_valid(_hq179) and not _is_node_player_controlled(_hq179) and _hq179.has_method("start_gps_autopilot"):
					_hq179.call("start_gps_autopilot", next_cp, lbl)
				if _csb8002 != null and is_instance_valid(_csb8002) and not _is_node_player_controlled(_csb8002) and not _is_csb8002_busy_with_sar() and _csb8002.has_method("start_gps_autopilot"):
					_csb8002.call("start_gps_autopilot", next_cp, lbl, false)


func _trigger_rtb_for_slot(s: Dictionary) -> void:
	var cur_id := str(s["id"])
	var need_su30_recall := bool(s["uses_su30"])
	var need_sea_recall := (str(s["domain"]) == "SEA" or str(s["domain"]) == "JOINT")
	for i: int in range(_mission_slots.size()):
		var other: Dictionary = _mission_slots[i]
		if not bool(other["active"]) or str(other["id"]) == cur_id:
			continue
		if str(other["state"]) == STATE_RTB:
			continue
		if bool(other["uses_su30"]):
			need_su30_recall = false
		var odom := str(other["domain"])
		if odom == "SEA" or odom == "JOINT":
			need_sea_recall = false
	_recall_unused_assets(need_su30_recall, need_sea_recall)


func _recall_unused_assets(recall_su30: bool, recall_sea: bool) -> void:
	if recall_su30 and _su30_squadron != null and is_instance_valid(_su30_squadron):
		if _su30_squadron.has_method("recall_to_base"):
			_su30_squadron.call("recall_to_base", false)
	if recall_sea:
		var blocked_recall_sigs := false
		if _fleet_cmd != null and is_instance_valid(_fleet_cmd) and not _fleet_cmd.is_blocking_signals():
			_fleet_cmd.set_block_signals(true)
			blocked_recall_sigs = true
		if _hq179 != null and is_instance_valid(_hq179) and not _is_node_player_controlled(_hq179):
			if _fleet_cmd != null and is_instance_valid(_fleet_cmd) and _fleet_cmd.has_method("clear_ship_orders"):
				_fleet_cmd.call("clear_ship_orders", "hq179")
			if _hq179.has_method("command_return_to_harbor"):
				_hq179.call("command_return_to_harbor")
		if _csb8002 != null and is_instance_valid(_csb8002) and not _is_node_player_controlled(_csb8002) and not _is_csb8002_busy_with_sar():
			if _fleet_cmd != null and is_instance_valid(_fleet_cmd) and _fleet_cmd.has_method("clear_ship_orders"):
				_fleet_cmd.call("clear_ship_orders", "csb8002")
			if _csb8002.has_method("start_autopilot_patrol"):
				_csb8002.call("start_autopilot_patrol", "return")
		if _kilo636 != null and is_instance_valid(_kilo636) and not _is_node_player_controlled(_kilo636):
			if _fleet_cmd != null and is_instance_valid(_fleet_cmd) and _fleet_cmd.has_method("clear_ship_orders"):
				_fleet_cmd.call("clear_ship_orders", "kilo636")
			if _kilo636.has_method("recall_to_berth"):
				_kilo636.call("recall_to_berth")
		if blocked_recall_sigs and _fleet_cmd != null and is_instance_valid(_fleet_cmd):
			_fleet_cmd.set_block_signals(false)
			if _fleet_cmd.has_signal("fleet_command_changed"):
				_fleet_cmd.emit_signal("fleet_command_changed")


func _award_soldier_merit_for_mission(mtype: String, merit_unit: String, delta: int, reason: String) -> void:
	if _cmd_mgr == null or not is_instance_valid(_cmd_mgr):
		return
	if not _cmd_mgr.has_method("get_personnel_roster") or not _cmd_mgr.has_method("record_soldier_merit"):
		return
	var awarded := 0
	var awarded_ids: Array[String] = []
	var unit_list: Array[String] = []
	if mtype == "JOINT_AIR_SEA":
		unit_list = ["aviation", "sub_crew", "marine", "hq"]
	elif merit_unit == "aviation":
		unit_list = ["aviation", "radar", "hq"]
	elif merit_unit == "sub_crew":
		unit_list = ["sub_crew", "marine", "hq"]
	else:
		unit_list = ["marine", "sub_crew", "hq"]

	if mtype == "JOINT_AIR_SEA":
		# Award 1 aviation + 1 sub_crew (fallback marine/hq) -> 2 soldiers across air & naval arms!
		for u_id: String in unit_list:
			if awarded >= 2:
				break
			var roster_v: Variant = _cmd_mgr.call("get_personnel_roster", u_id)
			if roster_v is Array and not (roster_v as Array).is_empty():
				var r_arr := roster_v as Array
				var pick: Variant = r_arr[_merit_cursor % r_arr.size()]
				if pick is Dictionary:
					var nid := str((pick as Dictionary).get("npc_id", ""))
					if not nid.is_empty() and not awarded_ids.has(nid):
						_cmd_mgr.call("record_soldier_merit", nid, delta, reason)
						awarded_ids.append(nid)
						awarded += 1
						_merit_cursor += 1
	else:
		for u_id: String in unit_list:
			if awarded >= 2:
				break
			var roster_v2: Variant = _cmd_mgr.call("get_personnel_roster", u_id)
			if not (roster_v2 is Array) or (roster_v2 as Array).is_empty():
				continue
			var r_arr2 := roster_v2 as Array
			var r_sz := r_arr2.size()
			for step: int in range(r_sz):
				if awarded >= 2:
					break
				var cand: Variant = r_arr2[(_merit_cursor + step) % r_sz]
				if cand is Dictionary:
					var nid2 := str((cand as Dictionary).get("npc_id", ""))
					if not nid2.is_empty() and not awarded_ids.has(nid2):
						_cmd_mgr.call("record_soldier_merit", nid2, delta, reason)
						awarded_ids.append(nid2)
						awarded += 1
			_merit_cursor += 2


func _is_any_su30_airborne() -> bool:
	if _su30_squadron == null or not is_instance_valid(_su30_squadron):
		return false
	if _su30_squadron.has_method("has_airborne_jet"):
		return bool(_su30_squadron.call("has_airborne_jet"))
	return _count_total_airborne_su30() > 0


func _count_total_airborne_su30() -> int:
	if _su30_squadron == null or not is_instance_valid(_su30_squadron):
		return 0
	if not _su30_squadron.has_method("get_jet_node"):
		return 0
	var cnt := 0
	for idx: int in range(2):
		var jv: Variant = _su30_squadron.call("get_jet_node", idx)
		if jv is Node and is_instance_valid(jv as Node):
			var j := jv as Node
			if j.has_method("is_airborne") and bool(j.call("is_airborne")):
				cnt += 1
	return cnt


func _count_airborne_su30_in_sector(center: Vector2, max_r: float, sector_id: String = "") -> int:
	if _su30_squadron == null or not is_instance_valid(_su30_squadron):
		return 0
	if not _su30_squadron.has_method("get_jet_node"):
		return 0
	var cnt := 0
	var max_r2 := max_r * max_r
	var is_outer_tour := (sector_id == "outer_islands")
	for idx: int in range(2):
		var jv: Variant = _su30_squadron.call("get_jet_node", idx)
		if not (jv is Node) or not is_instance_valid(jv as Node):
			continue
		var j := jv as Node
		if not (j.has_method("is_airborne") and bool(j.call("is_airborne"))):
			continue
		if is_outer_tour:
			var j_ph: Variant = j.get("_phase")
			if j_ph != null and int(j_ph) == Su30SquadronAviation.Phase.PATROL_CAP and str(j.get("_sector_id")) == "outer_islands":
				cnt += 1
				continue
		var jpos := _get_jet_pos_xz(j)
		var dx := jpos.x - center.x
		var dz := jpos.y - center.y
		if (dx * dx + dz * dz) <= max_r2:
			cnt += 1
	return cnt


func _get_min_su30_dist_to_xz(target_xz: Vector2) -> float:
	if _su30_squadron == null or not is_instance_valid(_su30_squadron):
		return INF
	if not _su30_squadron.has_method("get_jet_node"):
		return INF
	var best := INF
	for idx: int in range(2):
		var jv: Variant = _su30_squadron.call("get_jet_node", idx)
		if not (jv is Node) or not is_instance_valid(jv as Node):
			continue
		var j := jv as Node
		if not (j.has_method("is_airborne") and bool(j.call("is_airborne"))):
			continue
		var d := _get_jet_pos_xz(j).distance_to(target_xz)
		if d < best:
			best = d
	return best


func _get_jet_pos_xz(jet: Node) -> Vector2:
	if jet.has_method("get_aircraft_world_pos"):
		var pv: Variant = jet.call("get_aircraft_world_pos")
		if pv is Vector3:
			var p3 := pv as Vector3
			return Vector2(p3.x, p3.z)
	if jet is Node3D:
		var gp := (jet as Node3D).global_position
		return Vector2(gp.x, gp.z)
	return Vector2.ZERO


func _get_jet_pos_3d(jet: Node) -> Vector3:
	if jet.has_method("get_aircraft_world_pos"):
		var pv: Variant = jet.call("get_aircraft_world_pos")
		if pv is Vector3:
			return pv as Vector3
	if jet is Node3D:
		return (jet as Node3D).global_position
	return Vector3.ZERO


func _log_patrol_quiet(msg: String) -> void:
	if _daily_life == null or not is_instance_valid(_daily_life):
		_daily_life = get_node_or_null("/root/DailyLifeDirector")
	if _daily_life != null and is_instance_valid(_daily_life) and _daily_life.has_method("add_command_log"):
		_daily_life.call("add_command_log", "patrol", msg, false)


func _poll_op_qra_air_intercept(step_dt: float) -> void:
	if _phys_ops == null or not is_instance_valid(_phys_ops):
		return
	if _phys_ops.has_method("is_operation_active") and not bool(_phys_ops.call("is_operation_active")):
		return
	if not _phys_ops.has_method("get_active_operation") or not _phys_ops.has_method("get_intruder_aircraft") or not _phys_ops.has_method("report_air_intercept_proximity"):
		return
	var op_v: Variant = _phys_ops.call("get_active_operation")
	if not (op_v is Dictionary) or str((op_v as Dictionary).get("op_id", "")) != "op_qra_air_intercept":
		return
	if _su30_squadron == null or not is_instance_valid(_su30_squadron) or not _is_any_su30_airborne():
		return
	var ia_v: Variant = _phys_ops.call("get_intruder_aircraft")
	if not (ia_v is Node3D) or not is_instance_valid(ia_v):
		return
	var intruder := ia_v as Node3D
	var is_live := (int(intruder.call("get_state")) != 0) if intruder.has_method("get_state") else (intruder.has_method("is_active") and bool(intruder.call("is_active")))
	if not is_live:
		return
	var target_pos: Vector3 = intruder.call("get_world_pos") as Vector3 if intruder.has_method("get_world_pos") else intruder.global_position
	var best_dist := INF
	var best_jet_name := "Su-30MK2 8581"
	if _su30_squadron.has_method("get_jet_node"):
		for idx: int in range(2):
			var jv: Variant = _su30_squadron.call("get_jet_node", idx)
			if not (jv is Node) or not is_instance_valid(jv as Node):
				continue
			var jet := jv as Node
			if not (jet.has_method("is_airborne") and bool(jet.call("is_airborne"))):
				continue
			var d := _get_jet_pos_3d(jet).distance_to(target_pos)
			if d < best_dist:
				best_dist = d
				best_jet_name = "Su-30MK2 8581" if idx == 0 else "Su-30MK2 8582"
	elif _su30_squadron.has_method("get_jet_nodes"):
		var jets_v: Variant = _su30_squadron.call("get_jet_nodes")
		if jets_v is Array:
			var jets_arr := jets_v as Array
			for idx: int in range(jets_arr.size()):
				var jv2: Variant = jets_arr[idx]
				if not (jv2 is Node) or not is_instance_valid(jv2 as Node):
					continue
				var jet2 := jv2 as Node
				if jet2.has_method("is_airborne") and not bool(jet2.call("is_airborne")):
					continue
				var d2 := _get_jet_pos_3d(jet2).distance_to(target_pos)
				if d2 < best_dist:
					best_dist = d2
					best_jet_name = "Su-30MK2 8581" if idx == 0 else "Su-30MK2 8582"
	if best_dist < INF:
		_phys_ops.call("report_air_intercept_proximity", best_jet_name, best_dist, step_dt)


func _is_aewc_airborne() -> bool:
	if _c295_aewc != null and is_instance_valid(_c295_aewc):
		if _c295_aewc.has_method("is_airborne"):
			return bool(_c295_aewc.call("is_airborne"))
	return false


func _get_aewc_xz() -> Vector2:
	if _c295_aewc != null and is_instance_valid(_c295_aewc):
		return _get_jet_pos_xz(_c295_aewc)
	return Vector2(142.0, -296.0)


func _is_any_surface_ship_underway(include_kilo: bool) -> bool:
	if _hq179 != null and is_instance_valid(_hq179) and _hq179 is Node3D:
		var hp := (_hq179 as Node3D).global_position
		if Vector2(hp.x, hp.z).distance_to(HQ179_BERTH_XZ) > 45.0:
			return true
	if _csb8002 != null and is_instance_valid(_csb8002) and _csb8002 is Node3D:
		var cp := (_csb8002 as Node3D).global_position
		if Vector2(cp.x, cp.z).distance_to(CSB8002_BERTH_XZ) > 45.0:
			return true
	if include_kilo and _kilo636 != null and is_instance_valid(_kilo636) and _kilo636 is Node3D:
		var kp := (_kilo636 as Node3D).global_position
		if Vector2(kp.x, kp.z).distance_to(KILO636_BERTH_XZ) > 45.0:
			return true
	return false


func _is_any_surface_ship_in_sector(center: Vector2, radius: float, include_kilo: bool) -> bool:
	return _get_min_surface_dist_to_xz(center, include_kilo) <= radius


func _is_any_ship_near_active_checkpoint(s: Dictionary, max_dist: float) -> bool:
	var cps := s["checkpoints"] as PackedVector2Array
	if cps.is_empty():
		return false
	var idx := clampi(int(s["checkpoint_idx"]), 0, cps.size() - 1)
	return _get_min_surface_dist_to_xz(cps[idx], str(s["type"]) == "JOINT_AIR_SEA") <= max_dist


func _update_dispatched_sea_departure(s: Dictionary) -> void:
	var ships := s["dispatched_ships"] as PackedStringArray
	if ships.is_empty():
		return
	var mask := int(s["sea_departed_mask"])
	for i: int in range(ships.size()):
		var sid := ships[i]
		var bit := 0
		var node: Node = null
		if sid == "hq179":
			bit = 1
			node = _hq179
		elif sid == "csb8002":
			bit = 2
			node = _csb8002
		elif sid == "kilo636":
			bit = 4
			node = _kilo636
		if bit == 0 or (mask & bit) != 0:
			continue
		if node != null and is_instance_valid(node) and node is Node3D:
			var np := (node as Node3D).global_position
			if Vector2(np.x, np.z).distance_to(HARBOR_REF_XZ) > 380.0:
				mask |= bit
				s["sea_departed_mask"] = mask
				s["sea_departed_seen"] = true


func _is_dispatched_ship_returned_to_harbor(s: Dictionary) -> bool:
	if not bool(s["sea_departed_seen"]):
		return false
	var mask := int(s["sea_departed_mask"])
	var ships := s["dispatched_ships"] as PackedStringArray
	for i: int in range(ships.size()):
		var sid := ships[i]
		var bit := 0
		var node: Node = null
		if sid == "hq179":
			bit = 1
			node = _hq179
		elif sid == "csb8002":
			bit = 2
			node = _csb8002
		elif sid == "kilo636":
			bit = 4
			node = _kilo636
		if bit == 0 or (mask & bit) == 0:
			continue
		if node != null and is_instance_valid(node) and node is Node3D:
			var np := (node as Node3D).global_position
			if Vector2(np.x, np.z).distance_to(HARBOR_REF_XZ) < 360.0:
				return true
	return false


func _is_any_surface_ship_near_harbor(include_kilo: bool) -> bool:
	return _get_min_surface_dist_to_xz(HARBOR_REF_XZ, include_kilo) <= 320.0


func _get_min_surface_dist_to_xz(target_xz: Vector2, include_kilo: bool) -> float:
	var best := INF
	if _hq179 != null and is_instance_valid(_hq179) and _hq179 is Node3D:
		var hp := (_hq179 as Node3D).global_position
		best = minf(best, Vector2(hp.x, hp.z).distance_to(target_xz))
	if _csb8002 != null and is_instance_valid(_csb8002) and _csb8002 is Node3D:
		var cp := (_csb8002 as Node3D).global_position
		best = minf(best, Vector2(cp.x, cp.z).distance_to(target_xz))
	if include_kilo and _kilo636 != null and is_instance_valid(_kilo636) and _kilo636 is Node3D:
		var kp := (_kilo636 as Node3D).global_position
		best = minf(best, Vector2(kp.x, kp.z).distance_to(target_xz))
	return best


func is_maritime_sar_active() -> bool:
	if _maritime_sar_mgr == null or not is_instance_valid(_maritime_sar_mgr):
		var tree := get_tree()
		if tree != null:
			_maritime_sar_mgr = tree.get_first_node_in_group("maritime_sar_manager")
	if _maritime_sar_mgr != null and is_instance_valid(_maritime_sar_mgr) and _maritime_sar_mgr.has_method("is_mission_active"):
		return bool(_maritime_sar_mgr.call("is_mission_active"))
	return false


func _is_csb8002_busy_with_sar() -> bool:
	if _csb8002 != null and is_instance_valid(_csb8002) and _csb8002.has_method("is_busy_with_sar"):
		return bool(_csb8002.call("is_busy_with_sar"))
	return false


func _is_node_player_controlled(node: Node) -> bool:
	if node == null or not is_instance_valid(node):
		return false
	if node.has_method("is_controlling") and bool(node.call("is_controlling")):
		return true
	if node.has_method("is_controlled") and bool(node.call("is_controlled")):
		return true
	if node.has_method("is_player_controlling") and bool(node.call("is_player_controlling")):
		return true
	return false


func _is_airspace_storm_hold() -> bool:
	if _atc_ref != null and is_instance_valid(_atc_ref):
		if str(_atc_ref.get("airspace_mode")) == AirfieldATCController.MODE_STORM_HOLD:
			return true
	if _game_state != null and float(_game_state.get("storm_factor")) > 0.60:
		return true
	return false


func _get_fuel_stock_pct() -> int:
	if _game_state != null and _game_state.has_method("get_warehouse_stock"):
		return int(_game_state.call("get_warehouse_stock", "fuel"))
	return 80


func _get_clock_str() -> String:
	if _game_state != null:
		var tod: float = float(_game_state.get("time_of_day"))
		var total_m: int = int(floor(fposmod(tod, 24.0) * 60.0))
		if total_m != _cached_clock_min:
			_cached_clock_min = total_m
			if _game_state.has_method("get_time_string"):
				_cached_clock_str = str(_game_state.call("get_time_string"))
			else:
				_cached_clock_str = "%02d:%02d" % [int(total_m / 60) % 24, total_m % 60]
		return _cached_clock_str
	return "06:45"


func _play_dispatch_audio() -> void:
	if _audio_mgr != null and is_instance_valid(_audio_mgr):
		if _audio_mgr.has_method("play_radar_lock_tone"):
			_audio_mgr.call("play_radar_lock_tone")


func _resolve_missing_refs() -> void:
	var tree := get_tree()
	if tree == null:
		return
	if _su30_squadron == null or not is_instance_valid(_su30_squadron):
		_su30_squadron = tree.get_first_node_in_group("su30_squadron")
	if _c4isr == null or not is_instance_valid(_c4isr):
		_c4isr = tree.get_first_node_in_group("airspace_c4isr_network")
	if _fleet_cmd == null or not is_instance_valid(_fleet_cmd):
		_fleet_cmd = tree.get_first_node_in_group("fleet_command_manager")
	if _hq179 == null or not is_instance_valid(_hq179):
		_hq179 = tree.get_first_node_in_group("hq179_vessel")
	if _csb8002 == null or not is_instance_valid(_csb8002):
		_csb8002 = tree.get_first_node_in_group("csb8002_vessel")
		if (_csb8002 == null or not is_instance_valid(_csb8002)) and _cmd_mgr != null:
			var cv: Variant = _cmd_mgr.get("_csb8002")
			if cv is Node and is_instance_valid(cv as Node):
				_csb8002 = cv as Node
	if _kilo636 == null or not is_instance_valid(_kilo636):
		_kilo636 = tree.get_first_node_in_group("ssn189_submarine")
		if (_kilo636 == null or not is_instance_valid(_kilo636)) and _cmd_mgr != null:
			var kv: Variant = _cmd_mgr.get("_ssn189")
			if kv is Node and is_instance_valid(kv as Node):
				_kilo636 = kv as Node
	if _c295_aewc == null or not is_instance_valid(_c295_aewc):
		_c295_aewc = tree.get_first_node_in_group("c295_aewc")
	if _casa212 == null or not is_instance_valid(_casa212):
		_casa212 = tree.get_first_node_in_group("casa212_aviation")
		if (_casa212 == null or not is_instance_valid(_casa212)) and _cmd_mgr != null:
			var c2v: Variant = _cmd_mgr.get("_casa212")
			if c2v is Node and is_instance_valid(c2v as Node):
				_casa212 = c2v as Node
	if _uav01 == null or not is_instance_valid(_uav01):
		_uav01 = tree.get_first_node_in_group("uav_airfield_system")
	if _atc_ref == null or not is_instance_valid(_atc_ref):
		_atc_ref = tree.get_first_node_in_group("airfield_atc_controller")
	if _maritime_sar_mgr == null or not is_instance_valid(_maritime_sar_mgr):
		_maritime_sar_mgr = tree.get_first_node_in_group("maritime_sar_manager")
	if _phys_ops == null or not is_instance_valid(_phys_ops):
		_phys_ops = get_node_or_null("/root/PhysicalOperationsDirector")
	if _daily_life == null or not is_instance_valid(_daily_life):
		_daily_life = get_node_or_null("/root/DailyLifeDirector")
