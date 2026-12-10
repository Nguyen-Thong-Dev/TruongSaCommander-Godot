extends Node

## v15.0.0 Physical 3D Operations Director (Autoload: PhysicalOperationsDirector)
## Orchestrates ALL 12 real-world 3D operations across Truong Sa archipelago with a
## 4-Stage Physical Lifecycle (Planning -> Deploying -> Executing -> Debrief),
## natural slow-and-quality pacing (anti-spam), 360-degree Field Observer Camera poses,
## and zero-idle-cost pooled 3D targets/props (0 DC when idle, 0 outdoor dynamic lights).
##
## Metal iOS 30/60 FPS Guardrails:
## - Lazy 3D targets/props (IntruderVessel <= 6 DC, IntruderAircraft <= 4 DC,
##   3 escort wooden fishing boats <= 2 DC each, 1-DC oil rig fire plume, 1-DC guard ring):
##   ALL hidden (0 DC, 0 CPU) when idle, cast_shadow = SHADOW_CASTING_SETTING_OFF,
##   0 dynamic point/spot lights, visibility fade disabled.
## - Zero per-frame heap allocations in _process(delta); full cleanup in _exit_tree().
## - Safe external lookups: DailyLifeDirector ONLY via get_node_or_null("/root/DailyLifeDirector").
## - 100% metric units (m, km, km/h, m/s), 0 Unicode emojis, 0 non-ASCII arrows, 0 U+2022,
##   always "Bệnh Viện Quân Dân Y".

signal operation_available(op_id: String, summary: Dictionary)
signal operation_started(op_id: String, stage: int, info: Dictionary)
signal operation_stage_changed(op_id: String, stage: int, info: Dictionary)
signal operation_progress_updated(op_id: String, progress_pct: float, status_text: String)
signal operation_completed(op_id: String, result: Dictionary)
signal operation_cancelled(op_id: String)
signal operation_announced(title: String, message: String, level: String)
signal operation_toast_requested(msg: String, duration: float, icon_id: String, source: String)
signal operation_state_changed(op_id: String, active: bool, stage: int)

const STAGE_IDLE: int = 0
const STAGE_PLANNING: int = 1
const STAGE_DEPLOYING: int = 2
const STAGE_EXECUTING: int = 3
const STAGE_DEBRIEF: int = 4

const STAGE_NAMES: PackedStringArray = [
	"idle",
	"planning",
	"deploying",
	"executing",
	"debrief",
]

const STAGE_LABELS_VI: PackedStringArray = [
	"Sẵn sàng tác chiến",
	"Giai đoạn 1: Duyệt Phương Án & Lực Lượng",
	"Giai đoạn 2: Lực Lượng Xuất Kích Thực Địa",
	"Giai đoạn 3: Đang Triển Khai Chiến Dịch 3D",
	"Giai đoạn 4: Thu Quân & Tổng Kết Chiến Dịch",
]

const OP_IDS: Array[String] = [
	"op_combined_arms",
	"op_intruder_watercannon",
	"op_maritime_sar",
	"op_storm_fishing_escort",
	"op_oil_rig_fire",
	"op_qra_air_intercept",
	"op_c295_medevac",
	"op_civic_action",
	"op_vip_delegation",
	"op_dk1_resupply",
	"op_night_guard_check",
	"op_volleyball_cultural",
]

## Canonical world coordinates (verified 1:1 with TruongSaIsland, OilGasManager, DK1Platform & FishingLockAndTown)
const ISLAND_CENTER_XZ := Vector2(0.0, -240.0)
const OIL_RIG_XZ := Vector2(220.0, 2620.0)
const OIL_RIG_FIRE_POS := Vector3(220.0, 26.8, 2620.0)
const DK1_XZ := Vector2(1555.0, 1315.0)
const DK1_POS := Vector3(1555.0, 14.0, 1315.0)
const SHELTER_BASIN_XZ := Vector2(-205.0, 85.0)
const FLAG_SQUARE_POS := Vector3(0.0, 2.52, -155.0)
const GUEST_HOUSE_POS := Vector3(-42.0, 2.52, -172.0)
const VOLLEYBALL_COURT_POS := Vector3(-240.0, 2.52, -203.0)
const CULTURAL_HALL_POS := Vector3(-219.0, 2.52, -222.0)

const NIGHT_GUARD_CHECKPOINTS: Array[Dictionary] = [
	{"id": "hq_gate", "label": "Cổng Sở Chỉ Huy", "pos": Vector3(0.0, 2.58, -196.0), "guard_line": "Báo cáo Thủ trưởng! Vọng gác Cổng Sở Chỉ Huy quân số đủ, khu vực an toàn tuyệt đối!"},
	{"id": "airfield_gate", "label": "Cổng Sân Bay", "pos": Vector3(24.0, 2.6, -245.0), "guard_line": "Báo cáo Thủ trưởng! Chốt trực Cổng Sân Bay 09/27 và đài canh QRA duy trì nghiêm kíp trực đêm!"},
	{"id": "naval_pier", "label": "Cầu Tàu Quân Cảng", "pos": Vector3(155.0, 2.8, 35.0), "guard_line": "Báo cáo Thủ trưởng! Cầu Tàu Quân Cảng bảo vệ nghiêm mật tàu ngầm Kilo 636 và biên đội tàu trực!"},
]
const NIGHT_GUARD_DETECT_RADIUS_M: float = 14.0

const CIVIC_ACTION_SITES: Array[Dictionary] = [
	{"label": "Vườn Tăng Gia Thị Trấn Tây", "pos": Vector3(-187.0, 2.50, -234.0)},
	{"label": "Âu Tàu Ngư Dân Trường Sa", "pos": Vector3(-174.0, 2.80, -120.0)},
	{"label": "Trường Tiểu - Trung Học Trường Sa", "pos": Vector3(-142.0, 2.65, -230.0)},
	{"label": "Bãi Biển & Khu Văn Hóa Tây", "pos": Vector3(-219.0, 2.52, -222.0)},
]

const ESCORT_BOAT_SPAWNS_XZ: Array[Vector2] = [
	Vector2(-760.0, 280.0),
	Vector2(-845.0, 345.0),
	Vector2(-930.0, 415.0),
]
const ESCORT_BOAT_SPEED_MPS: float = 7.6  # ~27.4 km/h
const ESCORT_BOAT_COUNT: int = 3

## Natural anti-spam pacing guardrails (max 1 natural op every 1-2 in-game days AND >= 420s real time)
const NATURAL_MIN_REAL_ELAPSED_SEC: float = 420.0
const NATURAL_CHECK_INTERVAL_SEC: float = 5.0
const PROGRESS_EMIT_INTERVAL_SEC: float = 0.50
const MAX_RECENT_HISTORY: int = 10
const MAX_SAVE_RECENT: int = 5
const LIVING_AI_OP_IDS: PackedStringArray = [
	"op_combined_arms",
	"op_civic_action",
	"op_volleyball_cultural",
	"op_storm_fishing_escort",
	"op_vip_delegation",
]

const OP_CATALOG_DEFS: Dictionary = {
	"op_combined_arms": {
		"id": "op_combined_arms",
		"title": "Diễn Tập Hiệp Đồng Quân Binh Chủng",
		"category": "combat",
		"summary": "Hiệp đồng Lữ đoàn HQĐB 147, BTR-60PB, tiêm kích Su-30MK2, Kỳ hạm HQ-179, tàu ngầm Kilo 636 cùng trận địa S-400 và Bastion-P.",
		"forces_text": "Lữ 147, BTR-60PB, Su-30MK2, HQ-179, Kilo 636, S-400 & Bastion-P",
		"location_label": "Vùng biển & Không phận Trường Sa",
		"location_pos": Vector3(1250.0, 28.0, -650.0),
		"supports_manual": true,
		"supports_observer_cam": true,
		"preferred_hours": Vector2(8.0, 16.5),
		"reward_prestige": 12.0,
		"reward_morale": 10.0,
		"rapport_npcs": ["cmd_cos", "cmd_ops", "hq179_cpt", "mar_1"],
	},
	"op_intruder_watercannon": {
		"id": "op_intruder_watercannon",
		"title": "Xua Đuổi Tàu Lạ Áp Sát Giàn Dầu / DK1",
		"category": "maritime",
		"summary": "Tàu giám sát nước ngoài 4601 tiến áp sát hành lang an toàn. Điều CSB 8005 hoặc CSB 8002 cắt mũi, phun vòi rồng cao áp đẩy ra ngoài khơi.",
		"forces_text": "CSB 8005 (OPV 1800) hoặc CSB 8002 (tự lái hoặc AI tự động)",
		"location_label": "Vùng biển Giàn ĐẠI HÙNG-TS / Nhà Giàn DK1/15",
		"location_pos": Vector3(220.0, 6.0, 2620.0),
		"supports_manual": true,
		"supports_observer_cam": true,
		"preferred_hours": Vector2(7.0, 17.5),
		"reward_prestige": 12.0,
		"reward_morale": 10.0,
		"rapport_npcs": ["csb8002_cpt", "cmd_ops", "cmd_cos"],
	},
	"op_maritime_sar": {
		"id": "op_maritime_sar",
		"title": "Tìm Kiếm Cứu Nạn Hàng Hải Toàn Chuỗi",
		"category": "rescue",
		"summary": "Triển khai cứu hộ ngư dân gặp nạn trên biển bằng EC-225, VN-8618 hoặc tàu CSB, bàn giao Xe Cấp Cứu 115 đưa vào Bệnh Viện Quân Dân Y.",
		"forces_text": "Trực thăng EC-225 / VN-8618 / Tàu CSB -> Xe 115 -> Bệnh Viện Quân Dân Y",
		"location_label": "Vùng biển cứu nạn SOS Trường Sa",
		"location_pos": Vector3(-760.0, 8.0, 580.0),
		"supports_manual": true,
		"supports_observer_cam": true,
		"preferred_hours": Vector2(7.0, 18.0),
		"reward_prestige": 10.0,
		"reward_morale": 12.0,
		"rapport_npcs": ["med_doc", "csb8002_cpt", "civ_1"],
	},
	"op_storm_fishing_escort": {
		"id": "op_storm_fishing_escort",
		"title": "Hộ Tống Đội Tàu Cá Ngư Dân Tránh Bão",
		"category": "maritime",
		"summary": "Hộ tống 3 tàu cá gỗ ngư dân từ ngoài khơi Tây Nam vào khu neo đậu tránh trú bão (-205, 85) với tàu CSB 8005, xuồng CQ-01 và Lữ đoàn 147 chằng buộc.",
		"forces_text": "CSB 8005 / CQ-01 + Đội 3 tàu cá gỗ ngư dân + Lữ đoàn 147",
		"location_label": "Cửa Âu Tàu Tránh Bão (-205, 85)",
		"location_pos": Vector3(-205.0, 4.0, 85.0),
		"supports_manual": true,
		"supports_observer_cam": true,
		"preferred_hours": Vector2(7.0, 17.5),
		"reward_prestige": 9.0,
		"reward_morale": 12.0,
		"rapport_npcs": ["civ_1", "csb8002_cpt", "mar_1"],
	},
	"op_oil_rig_fire": {
		"id": "op_oil_rig_fire",
		"title": "Chữa Cháy & Ứng Cứu Sự Cố Giàn ĐẠI HÙNG-TS",
		"category": "oil_gas",
		"summary": "Khống chế sự cố áp suất và cháy sàn khoan Giàn ĐẠI HÙNG-TS: tàu AHTS PVS Trường Sa-05 phun vòi rồng FiFi-1, VN-8618 sơ tán kíp trực, PSV chở van BOP.",
		"forces_text": "AHTS PVS Trường Sa-05 (FiFi-1) + VN-8618 + PSV Trường Sa-09",
		"location_label": "Giàn Khoan ĐẠI HÙNG-TS (220, 2620)",
		"location_pos": Vector3(220.0, 24.0, 2620.0),
		"supports_manual": true,
		"supports_observer_cam": true,
		"preferred_hours": Vector2(7.0, 18.0),
		"reward_prestige": 11.0,
		"reward_morale": 10.0,
		"rapport_npcs": ["cmd_cos", "cmd_ops", "cmd_log"],
	},
	"op_qra_air_intercept": {
		"id": "op_qra_air_intercept",
		"title": "Đánh Chặn Máy Bay Trinh Sát Lạ QRA",
		"category": "aviation",
		"summary": "Phát hiện máy bay trinh sát lạ xâm nhập rìa Bắc vùng nhận dạng phòng không ADIZ. Biên đội tiêm kích Su-30MK2 8581/8582 cất cánh bám cánh ép chuyển hướng.",
		"forces_text": "Biên đội QRA Su-30MK2 8581 & 8582 + Đài Radar / Hầm AEW&C",
		"location_label": "Không phận ADIZ Bắc (Y = 215 m, Z = -950 m)",
		"location_pos": Vector3(0.0, 215.0, -950.0),
		"supports_manual": false,
		"supports_observer_cam": true,
		"preferred_hours": Vector2(7.5, 17.0),
		"reward_prestige": 12.0,
		"reward_morale": 9.0,
		"rapport_npcs": ["av_1", "radar_s1a", "cmd_ops"],
	},
	"op_c295_medevac": {
		"id": "op_c295_medevac",
		"title": "Chuyển Viện Cấp Cứu Hàng Không C-295M",
		"category": "rescue",
		"summary": "Hiệp đồng Bệnh Viện Quân Dân Y, Xe Cấp Cứu 115 và vận tải cơ C-295M 8901 chuyển khẩn bệnh nhân nặng từ Đảo Trường Sa về đất liền.",
		"forces_text": "Bệnh Viện Quân Dân Y -> Xe 115 -> Nhà Ga Hàng Không -> C-295M 8901",
		"location_label": "Bệnh Viện Quân Dân Y -> Sân bay 09/27",
		"location_pos": Vector3(76.0, 4.0, -242.0),
		"supports_manual": false,
		"supports_observer_cam": true,
		"preferred_hours": Vector2(7.5, 17.5),
		"reward_prestige": 10.0,
		"reward_morale": 12.0,
		"rapport_npcs": ["med_doc", "av_1", "civ_1"],
	},
	"op_civic_action": {
		"id": "op_civic_action",
		"title": "Hành Quân Dân Vận Toàn Đảo",
		"category": "civic",
		"summary": "Lữ đoàn HQĐB 147 phối hợp bà con Thị trấn tổ chức ngày dân vận tại Vườn Tăng Gia, Âu Tàu, Trường Tiểu - Trung Học Trường Sa và Bãi Biển.",
		"forces_text": "Các tiểu đội Lữ đoàn 147 + Nhân dân Thị trấn Trường Sa",
		"location_label": "Vườn Tăng Gia, Âu Tàu, Trường Học & Bãi Biển",
		"location_pos": Vector3(-187.0, 2.5, -234.0),
		"supports_manual": true,
		"supports_observer_cam": true,
		"preferred_hours": Vector2(8.0, 16.5),
		"reward_prestige": 8.0,
		"reward_morale": 12.0,
		"rapport_npcs": ["mar_1", "civ_1", "sch_teacher", "cmd_pol"],
	},
	"op_vip_delegation": {
		"id": "op_vip_delegation",
		"title": "Đón & Hộ Tống Đoàn Công Tác Đất Liền",
		"category": "civic",
		"summary": "Đón đoàn công tác từ đất liền ra thăm bằng tàu HQ-571 / chuyên cơ C-295M, đội tiêu binh danh dự hộ tống về Nhà Khách Thủ Đô và Phòng Họp Tầng 2 Sở Chỉ Huy.",
		"forces_text": "HQ-571 / C-295M + Đội Tiêu Binh + Nhà Khách Thủ Đô & Sở Chỉ Huy",
		"location_label": "Cầu Tàu / Nhà Ga -> Nhà Khách Thủ Đô",
		"location_pos": Vector3(-42.0, 2.52, -172.0),
		"supports_manual": true,
		"supports_observer_cam": true,
		"preferred_hours": Vector2(8.5, 16.0),
		"reward_prestige": 10.0,
		"reward_morale": 9.0,
		"rapport_npcs": ["cmd_pol", "cmd_cos", "vis_1"],
	},
	"op_dk1_resupply": {
		"id": "op_dk1_resupply",
		"title": "Tiếp Tế & Luân Chuyển Nhà Giàn DK1/15",
		"category": "aviation",
		"summary": "Điều trực thăng Hải quân VN-8618 hoặc xuồng cao tốc CQ-01 vượt sóng mang nhu yếu phẩm, thư quà đất liền ra Nhà Giàn DK1/15 (1555, 1315).",
		"forces_text": "Trực thăng VN-8618 hoặc Xuồng CQ-01 -> Nhà Giàn DK1/15",
		"location_label": "Nhà Giàn DK1/15 (1555, 1315)",
		"location_pos": Vector3(1555.0, 14.0, 1315.0),
		"supports_manual": true,
		"supports_observer_cam": true,
		"preferred_hours": Vector2(7.5, 16.5),
		"reward_prestige": 9.0,
		"reward_morale": 11.0,
		"rapport_npcs": ["cmd_log", "cmd_cos", "av_1"],
	},
	"op_night_guard_check": {
		"id": "op_night_guard_check",
		"title": "Kiểm Tra Đột Xuất Chốt Gác Đêm",
		"category": "garrison",
		"summary": "Trực tiếp đi bộ hoặc lái xe Jeep kiểm tra 3 vọng gác trọng yếu lúc đêm khuya (22:00 - 04:00): Cổng Sở Chỉ Huy, Cổng Sân Bay và Cầu Tàu Quân Cảng.",
		"forces_text": "Chỉ Huy Trưởng (đi bộ / xe Jeep) kiểm tra 3 chốt gác đêm",
		"location_label": "Cổng SCH, Cổng Sân Bay & Cầu Tàu Quân Cảng",
		"location_pos": Vector3(0.0, 2.58, -196.0),
		"supports_manual": true,
		"supports_observer_cam": true,
		"preferred_hours": Vector2(22.0, 4.0),
		"reward_prestige": 10.0,
		"reward_morale": 9.0,
		"rapport_npcs": ["mar_1", "mar_4", "cmd_ops"],
	},
	"op_volleyball_cultural": {
		"id": "op_volleyball_cultural",
		"title": "Giải Bóng Chuyền 3v3 & Đêm Văn Nghệ Quân Dân",
		"category": "civic",
		"summary": "Ban ngày sôi nổi giải bóng chuyền 3v3 tại Sân Văn Hóa Tây; buổi tối ấm cúng Đêm Văn Nghệ Quân Dân với tiếng đàn ghi-ta tại Nhà Văn Hóa.",
		"forces_text": "Cán bộ chiến sĩ, nghệ sĩ ghi-ta & nhân dân Thị trấn Trường Sa",
		"location_label": "Sân Bóng Chuyền Tây / Nhà Văn Hóa",
		"location_pos": Vector3(-240.0, 2.52, -203.0),
		"supports_manual": true,
		"supports_observer_cam": true,
		"preferred_hours": Vector2(15.0, 21.0),
		"reward_prestige": 7.0,
		"reward_morale": 14.0,
		"rapport_npcs": ["lib_guitar", "civ_1", "mar_4", "cmd_pol"],
	},
}

## Bound world context references (populated via bind_world_context + lazy group lookup)
var _world_root: Node3D = null
var _props_root: Node3D = null
var _player: Node3D = null
var _commander_jeep: Node3D = null
var _csb8002: Node3D = null
var _csb8005: Node3D = null
var _hq179: Node3D = null
var _kilo636: Node3D = null
var _cq_boat: Node3D = null
var _ec225: Node3D = null
var _vn8618: Node3D = null
var _su30_squadron: Node = null
var _c295_transport: Node = null
var _surface_fleet: Node = null
var _oil_ahts: Node3D = null
var _psv_vessel: Node3D = null
var _oil_rig: Node3D = null
var _dk1_platform: Node3D = null
var _ambulance: Node3D = null
var _living_ai: Node = null
var _social_memory: Node = null
var _patrol_mgr: Node = null
var _exercise_director: Node = null
var _sar_manager: Node = null
var _meeting_manager: Node = null
var _fishing_town: Node = null
var _c4isr_network: Node = null

## Lazy 3D Targets & Pooled Op Props (0 DC when idle!)
var _intruder_vessel: IntruderVessel = null
var _intruder_aircraft: IntruderAircraft = null
var _intruder_vessel_external: bool = false
var _intruder_aircraft_external: bool = false
var _escort_boats: Array[Node3D] = []
var _escort_pos_xz: PackedVector2Array = PackedVector2Array()
var _escort_yaw: PackedFloat32Array = PackedFloat32Array()
var _escort_mat_hull: StandardMaterial3D = null
var _escort_mat_flag: StandardMaterial3D = null
var _rig_fire_plume: MeshInstance3D = null
var _rig_fire_mat: StandardMaterial3D = null
var _checkpoint_ring_mi: MeshInstance3D = null
var _checkpoint_ring_mat: StandardMaterial3D = null

## Active Operation FSM State
var _active_op_id: String = ""
var _active_stage: int = STAGE_IDLE
var _active_mode: String = "command"
var _active_manual_trigger: bool = false
var _progress_pct: float = 0.0
var _status_text: String = ""
var _stage_elapsed_sec: float = 0.0
var _op_elapsed_sec: float = 0.0
var _progress_emit_accum: float = 0.0
var _last_emitted_progress: float = -1.0
var _last_emitted_status: String = ""
var _anim_t: float = 0.0

## Per-operation live trackers (zero-alloc flat fields)
var _intruder_target_toggle: int = 0
var _intruder_target_xz: Vector2 = OIL_RIG_XZ
var _intruder_target_label: String = "Giàn ĐẠI HÙNG-TS"
var _intruder_ai_ship_id: String = ""
var _intruder_using_deter_autopilot: bool = false
var _intruder_ai_wc_enabled: bool = false
var _intruder_repath_accum: float = 0.0
var _intruder_retreat_watch_t: float = 0.0
var _ext_wc_report_hold_t: float = 0.0
var _ext_qra_report_hold_t: float = 0.0
var _last_ext_progress_ms: int = 0
var _sar_start_completed_count: int = 0
var _sar_auto_dispatched: bool = false
var _qra_retreat_watch_t: float = 0.0
var _qra_c4isr_track_active: bool = false
var _qra_c4isr_accum: float = 0.0
var _c295_took_off: bool = false
var _oil_fire_was_active: bool = false
var _dk1_start_deliveries: int = 0
var _dk1_using_cq: bool = false
var _civic_site_idx: int = 0
var _civic_visit_bonus_given: bool = false
var _vball_is_evening: bool = false
var _guard_checked: PackedByteArray = PackedByteArray([0, 0, 0])
var _rainbow_clear_timer: float = 0.0
## Zero-alloc cached numeric telemetry for 2 Hz status text updates
var _live_bda_destroyed: int = 0
var _live_bda_total: int = 0
var _live_intruder_dist_m: float = 1400.0
var _live_escort_avg_rem_m: float = 840.0
var _live_ahts_fifi: bool = false
var _live_qra_dist_m: float = 2000.0
var _live_qra_airborne: bool = false
var _live_c295_amb_busy: bool = false
var _live_dk1_dist_m: float = 2000.0
var _live_guard_count: int = 0

## Natural Slow-and-Quality Pacing State
var _real_since_last_natural_sec: float = NATURAL_MIN_REAL_ELAPSED_SEC
var _natural_check_accum: float = 0.0
var _last_natural_op_day: int = -2
var _next_natural_gap_days: int = 1
var _natural_cycle_idx: int = 0

## Persistent Stats & History
var _completed_counts: Dictionary = {}
var _total_completed: int = 0
var _recent_completed: Array[Dictionary] = []

## Pre-allocated reusable return dictionary for camera pose (0 alloc in hot cam polling)
var _cam_pose_cache: Dictionary = {
	"active": false,
	"pos": Vector3.ZERO,
	"look_at": Vector3.ZERO,
	"yaw": 0.0,
	"default_dist": 24.0,
	"label": "",
	"stage": "",
	"target_kind": "",
}


func _ready() -> void:
	_guard_checked.resize(3)
	for i in range(3):
		_guard_checked[i] = 0
	_escort_pos_xz.resize(ESCORT_BOAT_COUNT)
	_escort_yaw.resize(ESCORT_BOAT_COUNT)


func _exit_tree() -> void:
	_cleanup_3d_props()
	_clear_world_refs()


# ==============================================================================
# PUBLIC CONTRACT 0.2 API
# ==============================================================================
func reset_for_new_game() -> void:
	if _active_stage != STAGE_IDLE:
		cancel_active_operation("reset_new_game")
	_hide_all_op_props(true)
	_completed_counts.clear()
	_total_completed = 0
	_recent_completed.clear()
	_last_natural_op_day = -1
	_next_natural_gap_days = 1
	_real_since_last_natural_sec = NATURAL_MIN_REAL_ELAPSED_SEC * 0.5
	_natural_check_accum = 0.0
	_natural_cycle_idx = 0
	_intruder_target_toggle = 0
	_rainbow_clear_timer = 0.0


func bind_world_nodes(refs: Dictionary) -> void:
	if refs.is_empty():
		_resolve_world_refs()
		return
	var world_node: Node3D = refs.get("main_world", refs.get("world_root", _world_root)) as Node3D
	bind_world_context(world_node, refs)


func bind_world_context(world_root: Node3D, refs: Dictionary = {}) -> void:
	if world_root != null and is_instance_valid(world_root):
		_world_root = world_root
	if not refs.is_empty():
		_player = refs.get("player", _player) as Node3D
		_commander_jeep = refs.get("commander_jeep", _commander_jeep) as Node3D
		_csb8002 = refs.get("csb8002", _csb8002) as Node3D
		_csb8005 = refs.get("csb8005", _csb8005) as Node3D
		_hq179 = refs.get("hq179", _hq179) as Node3D
		_kilo636 = refs.get("kilo636", _kilo636) as Node3D
		_cq_boat = refs.get("cq_boat", _cq_boat) as Node3D
		_ec225 = refs.get("ec225", _ec225) as Node3D
		_vn8618 = refs.get("vn8618", refs.get("dk1_resupply_heli", _vn8618)) as Node3D
		_su30_squadron = refs.get("su30_squadron", _su30_squadron) as Node
		_c295_transport = refs.get("c295_transport", _c295_transport) as Node
		_surface_fleet = refs.get("surface_fleet", _surface_fleet) as Node
		_oil_ahts = refs.get("ahts", refs.get("oil_ahts", refs.get("oil_ahts_vessel", _oil_ahts))) as Node3D
		_psv_vessel = refs.get("psv", refs.get("psv_vessel", _psv_vessel)) as Node3D
		_oil_rig = refs.get("oil_rig", _oil_rig) as Node3D
		_dk1_platform = refs.get("dk1_platform", _dk1_platform) as Node3D
		_ambulance = refs.get("ambulance", refs.get("hospital_ambulance", _ambulance)) as Node3D
		_living_ai = refs.get("living_ai", _living_ai) as Node
		_social_memory = refs.get("social_memory", _social_memory) as Node
		_patrol_mgr = refs.get("patrol_mgr", refs.get("patrol_mission_manager", _patrol_mgr)) as Node
		_exercise_director = refs.get("live_fire", refs.get("exercise_director", _exercise_director)) as Node
		_sar_manager = refs.get("sar_mgr", refs.get("sar_manager", _sar_manager)) as Node
		_meeting_manager = refs.get("meeting_manager", _meeting_manager) as Node
		_fishing_town = refs.get("fishing_town", _fishing_town) as Node
		_c4isr_network = refs.get("c4isr_network", _c4isr_network) as Node

		var ext_v: Variant = refs.get("intruder_vessel", null)
		if ext_v is IntruderVessel and is_instance_valid(ext_v):
			if _intruder_vessel != null and is_instance_valid(_intruder_vessel) and _intruder_vessel != ext_v and not _intruder_vessel_external:
				_intruder_vessel.hide_and_reset()
				_intruder_vessel.queue_free()
			_intruder_vessel = ext_v as IntruderVessel
			_intruder_vessel_external = true

		var ext_a: Variant = refs.get("intruder_aircraft", null)
		if ext_a is IntruderAircraft and is_instance_valid(ext_a):
			if _intruder_aircraft != null and is_instance_valid(_intruder_aircraft) and _intruder_aircraft != ext_a and not _intruder_aircraft_external:
				_intruder_aircraft.hide_and_reset()
				_intruder_aircraft.queue_free()
			_intruder_aircraft = ext_a as IntruderAircraft
			_intruder_aircraft_external = true

	_ensure_props_root()
	_resolve_world_refs()


func get_operation_catalog() -> Array[Dictionary]:
	var out: Array[Dictionary] = []
	for op_id: String in OP_IDS:
		out.append(get_operation_spec(op_id))
	return out


func get_operation_spec(op_id: String) -> Dictionary:
	var cid := op_id.strip_edges()
	if not OP_CATALOG_DEFS.has(cid):
		return {}
	var base: Dictionary = (OP_CATALOG_DEFS[cid] as Dictionary).duplicate(true)
	base["completed_count"] = int(_completed_counts.get(cid, 0))
	base["is_active"] = (_active_stage != STAGE_IDLE and _active_op_id == cid)
	return base


func get_active_operation() -> Dictionary:
	if _active_stage == STAGE_IDLE or _active_op_id.is_empty():
		return {
			"active": false,
			"op_id": "",
			"title": "",
			"stage": STAGE_IDLE,
			"stage_name": STAGE_NAMES[STAGE_IDLE],
			"stage_label_vi": STAGE_LABELS_VI[STAGE_IDLE],
			"mode": "",
			"progress_pct": 0.0,
			"status_text": "",
			"elapsed_sec": 0.0,
			"manual_trigger": false,
			"supports_observer_cam": false,
		}
	var spec: Dictionary = OP_CATALOG_DEFS.get(_active_op_id, {})
	return {
		"active": true,
		"op_id": _active_op_id,
		"title": str(spec.get("title", _active_op_id)),
		"category": str(spec.get("category", "")),
		"summary": str(spec.get("summary", "")),
		"forces_text": str(spec.get("forces_text", "")),
		"location_label": str(spec.get("location_label", "")),
		"location_pos": spec.get("location_pos", Vector3.ZERO),
		"stage": _active_stage,
		"stage_name": STAGE_NAMES[clampi(_active_stage, 0, STAGE_NAMES.size() - 1)],
		"stage_label_vi": STAGE_LABELS_VI[clampi(_active_stage, 0, STAGE_LABELS_VI.size() - 1)],
		"mode": _active_mode,
		"progress_pct": snappedf(_progress_pct, 0.1),
		"status_text": _status_text,
		"elapsed_sec": snappedf(_op_elapsed_sec, 0.1),
		"manual_trigger": _active_manual_trigger,
		"supports_observer_cam": bool(spec.get("supports_observer_cam", true)),
	}


func is_operation_active() -> bool:
	return _active_stage != STAGE_IDLE and not _active_op_id.is_empty()


func start_operation(
	op_id: String,
	manual_trigger: bool = true,
	mode: String = "command",
	skip_planning: bool = false
) -> Dictionary:
	var cid := op_id.strip_edges()
	if not OP_CATALOG_DEFS.has(cid):
		return {"ok": false, "error": "unknown_op", "op_id": cid}
	if is_operation_active():
		return {
			"ok": false,
			"error": "already_active",
			"op_id": cid,
			"active_op_id": _active_op_id,
			"info": get_active_operation(),
		}

	_resolve_world_refs()
	_active_op_id = cid
	_active_mode = _normalize_mode(mode)
	_active_manual_trigger = manual_trigger
	_progress_pct = 0.0
	_stage_elapsed_sec = 0.0
	_op_elapsed_sec = 0.0
	_progress_emit_accum = 0.0
	_last_emitted_progress = -1.0
	_last_emitted_status = ""
	_reset_per_op_trackers()

	var spec: Dictionary = OP_CATALOG_DEFS[cid]
	var title: String = str(spec["title"])

	if skip_planning:
		_active_stage = STAGE_DEPLOYING
		_status_text = "Lực lượng đang xuất kích triển khai: %s" % title
		var info := get_active_operation()
		operation_started.emit(cid, _active_stage, info)
		operation_stage_changed.emit(cid, _active_stage, info)
		operation_state_changed.emit(cid, true, _active_stage)
		_deploy_active_operation()
		_emit_op_announcement(title, "Đã phát lệnh xuất kích trực tiếp: %s." % str(spec["forces_text"]), "info")
		return {"ok": true, "op_id": cid, "stage": _active_stage, "info": get_active_operation()}

	_active_stage = STAGE_PLANNING
	_status_text = "Chờ Thủ trưởng phê duyệt phương án tại Sở Chỉ Huy hoặc Bảng Nhiệm Vụ."
	var plan_info := get_active_operation()
	operation_available.emit(cid, get_operation_spec(cid))
	operation_started.emit(cid, _active_stage, plan_info)
	operation_stage_changed.emit(cid, _active_stage, plan_info)
	operation_state_changed.emit(cid, true, _active_stage)
	if manual_trigger:
		_emit_op_announcement(title, "Đã lập phương án chiến dịch. Nhấn Phê Duyệt để các đơn vị xuất kích thực địa.", "info")
	else:
		_log_to_daily_life("operation", "[CHIẾN DỊCH 3D] Đề xuất phương án mới: %s." % title, true)
		_emit_op_announcement("Đề Xuất Chiến Dịch Mới", "%s - Chờ Chỉ Huy Trưởng phê duyệt phương án." % title, "info")
	return {"ok": true, "op_id": cid, "stage": _active_stage, "info": plan_info}


func approve_active_operation(mode: String = "command") -> bool:
	if _active_stage != STAGE_PLANNING or _active_op_id.is_empty():
		return false
	if not mode.strip_edges().is_empty():
		_active_mode = _normalize_mode(mode)
	_active_stage = STAGE_DEPLOYING
	_stage_elapsed_sec = 0.0
	var spec: Dictionary = OP_CATALOG_DEFS[_active_op_id]
	_status_text = "Các đơn vị đã nhận lệnh và đang xuất kích thực địa!"
	var info := get_active_operation()
	operation_stage_changed.emit(_active_op_id, _active_stage, info)
	operation_state_changed.emit(_active_op_id, true, _active_stage)
	_deploy_active_operation()
	_emit_op_announcement(str(spec["title"]), "Đã duyệt phương án (%s) -> Lực lượng đang xuất kích thực địa." % ("Tự lái / Trực tiếp" if _active_mode == "manual" else "Chỉ huy điều hành"), "info")
	return true


func cancel_active_operation(reason: String = "") -> void:
	if not is_operation_active():
		return
	var cancelled_id := _active_op_id
	_cleanup_active_op_world_state(true)
	_active_stage = STAGE_IDLE
	_active_op_id = ""
	_progress_pct = 0.0
	_status_text = ""
	_stage_elapsed_sec = 0.0
	_op_elapsed_sec = 0.0
	operation_state_changed.emit(cancelled_id, false, STAGE_IDLE)
	operation_cancelled.emit(cancelled_id)
	if reason != "reset_new_game":
		var spec: Dictionary = OP_CATALOG_DEFS.get(cancelled_id, {})
		var title := str(spec.get("title", cancelled_id))
		var msg := "Đã hủy chiến dịch %s%s." % [title, (": " + reason) if not reason.strip_edges().is_empty() else ""]
		_log_to_daily_life("operation", "[CHIẾN DỊCH 3D] " + msg, false)
		_emit_op_announcement(title, msg, "warning")


func complete_active_operation_now(summary_note: String = "") -> Dictionary:
	if not is_operation_active():
		return {"ok": false, "error": "no_active_op"}
	return _finalize_active_operation(summary_note)


func report_water_cannon_hit(vessel_name: String, dt: float, impact_world_pos: Vector3) -> float:
	if _intruder_vessel == null or not is_instance_valid(_intruder_vessel):
		return 0.0
	if _intruder_vessel.get_state() == IntruderVessel.STATE_HIDDEN:
		return 0.0
	var was_retreating: bool = (_intruder_vessel.get_state() == IntruderVessel.STATE_RETREATING)
	var pct: float = _intruder_vessel.receive_water_cannon_spray(dt, impact_world_pos)
	_ext_wc_report_hold_t = 0.65
	if _active_op_id == "op_intruder_watercannon" and (_active_stage == STAGE_DEPLOYING or _active_stage == STAGE_EXECUTING):
		if _active_stage == STAGE_DEPLOYING:
			_active_stage = STAGE_EXECUTING
			_stage_elapsed_sec = 0.0
			operation_stage_changed.emit(_active_op_id, _active_stage, get_active_operation())
			operation_state_changed.emit(_active_op_id, true, _active_stage)
		var now_ms: int = Time.get_ticks_msec()
		if pct >= 100.0:
			if _intruder_vessel.get_state() != IntruderVessel.STATE_RETREATING and _intruder_vessel.has_method("_begin_retreat"):
				_intruder_vessel.call("_begin_retreat")
			_disable_ai_csb_water_cannons()
			_progress_pct = maxf(_progress_pct, 92.0)
			if not was_retreating:
				var ship_lbl: String = vessel_name if not vessel_name.is_empty() else "Tàu CSB"
				_status_text = "%s đã phun vòi rồng áp chế 100%%, Tàu lạ 4601 đang quay đầu rút chạy!" % ship_lbl
				_last_ext_progress_ms = now_ms
				_last_emitted_progress = _progress_pct
				_last_emitted_status = _status_text
				operation_progress_updated.emit(_active_op_id, snappedf(_progress_pct, 0.1), _status_text)
		else:
			_progress_pct = maxf(_progress_pct, clampf(pct * 0.92, 0.0, 91.9))
			if now_ms - _last_ext_progress_ms >= 500 or absf(_progress_pct - _last_emitted_progress) >= 5.0:
				_last_ext_progress_ms = now_ms
				_last_emitted_progress = _progress_pct
				var ship_lbl2: String = vessel_name if not vessel_name.is_empty() else "Tàu CSB"
				_status_text = "%s đang phun vòi rồng cao áp vào Tàu lạ 4601 (Áp chế: %.0f%%)." % [ship_lbl2, pct]
				_last_emitted_status = _status_text
				operation_progress_updated.emit(_active_op_id, snappedf(_progress_pct, 0.1), _status_text)
	return pct


func report_air_intercept_proximity(jet_name: String, dist_m: float, dt: float) -> float:
	if _intruder_aircraft == null or not is_instance_valid(_intruder_aircraft):
		return 0.0
	if _intruder_aircraft.get_state() == IntruderAircraft.STATE_HIDDEN:
		return 0.0
	var pre_state: int = _intruder_aircraft.get_state()
	var was_turning: bool = (pre_state == IntruderAircraft.STATE_INTERCEPTED_TURNING or pre_state == IntruderAircraft.STATE_DEPARTING)
	var pct: float = _intruder_aircraft.apply_intercept_escort(dt, dist_m)
	if dist_m < IntruderAircraft.ESCORT_MAX_DIST_M:
		_ext_qra_report_hold_t = 1.10
	_live_qra_dist_m = minf(maxf(dist_m, 0.0), 9999.0)
	_live_qra_airborne = true
	if _active_op_id == "op_qra_air_intercept" and (_active_stage == STAGE_DEPLOYING or _active_stage == STAGE_EXECUTING):
		if _active_stage == STAGE_DEPLOYING:
			_active_stage = STAGE_EXECUTING
			_stage_elapsed_sec = 0.0
			operation_stage_changed.emit(_active_op_id, _active_stage, get_active_operation())
			operation_state_changed.emit(_active_op_id, true, _active_stage)
		var now_ms: int = Time.get_ticks_msec()
		if pct >= 100.0:
			var cur_state: int = _intruder_aircraft.get_state()
			if cur_state != IntruderAircraft.STATE_INTERCEPTED_TURNING and cur_state != IntruderAircraft.STATE_DEPARTING:
				if _intruder_aircraft.has_method("_begin_intercept_turnback"):
					_intruder_aircraft.call("_begin_intercept_turnback")
			_progress_pct = maxf(_progress_pct, 92.0)
			if not was_turning:
				var jet_lbl: String = jet_name if not jet_name.is_empty() else "Biên đội Su-30MK2"
				_status_text = "%s đã ép máy bay trinh sát lạ nghiêng cánh 32 độ chuyển hướng rời ADIZ!" % jet_lbl
				_last_ext_progress_ms = now_ms
				_last_emitted_progress = _progress_pct
				_last_emitted_status = _status_text
				operation_progress_updated.emit(_active_op_id, snappedf(_progress_pct, 0.1), _status_text)
		else:
			_progress_pct = maxf(_progress_pct, clampf(pct * 0.92, 0.0, 91.9))
			if now_ms - _last_ext_progress_ms >= 500 or absf(_progress_pct - _last_emitted_progress) >= 5.0:
				_last_ext_progress_ms = now_ms
				_last_emitted_progress = _progress_pct
				var jet_lbl2: String = jet_name if not jet_name.is_empty() else "Su-30MK2"
				_status_text = "%s đang áp sát bám cánh mục tiêu ADIZ Bắc (Cự ly: %.0f m | %.0f%%)." % [jet_lbl2, _live_qra_dist_m, pct]
				_last_emitted_status = _status_text
				operation_progress_updated.emit(_active_op_id, snappedf(_progress_pct, 0.1), _status_text)
	return pct


func report_external_op_progress(op_id: String, stage: int, progress_pct: float, note: String = "") -> void:
	if not is_operation_active():
		return
	var cid := op_id.strip_edges()
	if cid.is_empty() or cid != _active_op_id:
		return

	var clamped_pct := clampf(progress_pct, 0.0, 100.0)
	var clean_note := note.strip_edges()
	if not clean_note.is_empty():
		_status_text = clean_note

	var target_stage := clampi(stage, STAGE_PLANNING, STAGE_DEBRIEF)
	if target_stage < STAGE_DEBRIEF and target_stage > _active_stage:
		_active_stage = target_stage
		_stage_elapsed_sec = 0.0
		operation_stage_changed.emit(_active_op_id, _active_stage, get_active_operation())
		operation_state_changed.emit(_active_op_id, true, _active_stage)

	_progress_pct = maxf(_progress_pct, clamped_pct)
	_last_emitted_progress = _progress_pct
	_last_emitted_status = _status_text
	operation_progress_updated.emit(_active_op_id, snappedf(_progress_pct, 0.1), _status_text)

	if stage >= STAGE_DEBRIEF or clamped_pct >= 100.0:
		_finalize_active_operation(clean_note)


func get_field_observer_camera_pose() -> Dictionary:
	if not is_operation_active():
		_cam_pose_cache["active"] = false
		_cam_pose_cache["target_kind"] = ""
		return _cam_pose_cache

	_resolve_world_refs()
	var spec: Dictionary = OP_CATALOG_DEFS.get(_active_op_id, {})
	var title: String = str(spec.get("title", _active_op_id))
	var default_loc: Vector3 = spec.get("location_pos", Vector3(0.0, 12.0, -40.0)) as Vector3

	match _active_op_id:
		"op_intruder_watercannon":
			if _intruder_vessel != null and is_instance_valid(_intruder_vessel) and _intruder_vessel.get_state() != IntruderVessel.STATE_HIDDEN:
				var vpos := _intruder_vessel.get_world_pos()
				var look := vpos + Vector3(0.0, 7.5, 0.0)
				var csb := _get_closest_csb_to(vpos)
				var cam_off := Vector3(58.0, 26.0, 58.0)
				if csb != null and is_instance_valid(csb):
					var d_csb := csb.global_position.distance_to(vpos)
					if d_csb < 320.0:
						look = vpos.lerp(csb.global_position, 0.35) + Vector3(0.0, 7.0, 0.0)
						var sep := (csb.global_position - vpos)
						sep.y = 0.0
						if sep.length_squared() > 4.0:
							var side := Vector3(-sep.z, 0.0, sep.x).normalized()
							cam_off = side * maxf(68.0, d_csb * 0.58) + Vector3(0.0, 28.0, 0.0)
				return _set_cam_pose(look + cam_off, look, _intruder_vessel.rotation.y, 78.0, title + " - Tàu Lạ 4601", _status_text, "intruder_vessel")

		"op_qra_air_intercept":
			if _intruder_aircraft != null and is_instance_valid(_intruder_aircraft) and _intruder_aircraft.get_state() != IntruderAircraft.STATE_HIDDEN:
				var apos := _intruder_aircraft.get_world_pos()
				var vel := _intruder_aircraft.get_velocity()
				var fwd := vel.normalized() if vel.length_squared() > 1.0 else Vector3(0.0, 0.0, 1.0)
				var right := fwd.cross(Vector3.UP).normalized()
				if right.length_squared() < 0.01:
					right = Vector3.RIGHT
				var cam_p := apos - fwd * 36.0 + right * 20.0 + Vector3(0.0, 9.0, 0.0)
				return _set_cam_pose(cam_p, apos, _intruder_aircraft.rotation.y, 42.0, title + " - ADIZ Bắc", _status_text, "intruder_aircraft")

		"op_maritime_sar":
			if _sar_manager != null and is_instance_valid(_sar_manager) and _sar_manager.has_method("get_active_sar_camera_pose"):
				var sar_pose_v: Variant = _sar_manager.call("get_active_sar_camera_pose")
				if sar_pose_v is Dictionary and bool((sar_pose_v as Dictionary).get("active", false)):
					var sp := sar_pose_v as Dictionary
					return _set_cam_pose(
						sp.get("pos", default_loc + Vector3(24.0, 16.0, 24.0)) as Vector3,
						sp.get("look_at", default_loc) as Vector3,
						float(sp.get("yaw", 0.0)),
						float(sp.get("default_dist", 26.0)),
						str(sp.get("label", title)),
						str(sp.get("stage", _status_text)),
						str(sp.get("target_kind", "sar"))
					)

		"op_combined_arms":
			if _exercise_director != null and is_instance_valid(_exercise_director) and _exercise_director.has_method("get_nearest_alive_target"):
				var t_v: Variant = _exercise_director.call("get_nearest_alive_target", Vector3(0.0, 10.0, -240.0), "")
				if t_v is Dictionary and not (t_v as Dictionary).is_empty():
					var t_pos: Vector3 = (t_v as Dictionary).get("pos", default_loc) as Vector3
					return _set_cam_pose(t_pos + Vector3(65.0, 32.0, 65.0), t_pos, 0.4, 82.0, title, _status_text, "exercise_target")
			if _hq179 != null and is_instance_valid(_hq179):
				var hpos := _hq179.global_position
				return _set_cam_pose(hpos + Vector3(72.0, 30.0, 72.0), hpos + Vector3(0.0, 8.0, 0.0), _hq179.rotation.y, 92.0, title + " - Kỳ hạm HQ-179", _status_text, "hq179")

		"op_storm_fishing_escort":
			if not _escort_boats.is_empty() and is_instance_valid(_escort_boats[0]) and _escort_boats[0].visible:
				var bpos := _escort_boats[0].global_position
				return _set_cam_pose(bpos + Vector3(38.0, 18.0, 38.0), bpos + Vector3(0.0, 3.5, 0.0), _escort_boats[0].rotation.y, 48.0, title + " - Đội Tàu Cá Ngư Dân", _status_text, "escort_boats")

		"op_oil_rig_fire":
			var look_rig := OIL_RIG_FIRE_POS - Vector3(0.0, 4.0, 0.0)
			var ang := _anim_t * 0.14
			var cam_rig := look_rig + Vector3(cos(ang) * 95.0, 32.0, sin(ang) * 95.0)
			return _set_cam_pose(cam_rig, look_rig, ang, 105.0, title + " - Giàn ĐẠI HÙNG-TS", _status_text, "oil_rig")

		"op_c295_medevac":
			if _ambulance != null and is_instance_valid(_ambulance) and _ambulance.has_method("is_ambulance_active_on_mission") and bool(_ambulance.call("is_ambulance_active_on_mission")):
				if _ambulance.has_method("get_chase_camera_pose"):
					var ap_v: Variant = _ambulance.call("get_chase_camera_pose")
					if ap_v is Dictionary and not (ap_v as Dictionary).is_empty():
						var ap := ap_v as Dictionary
						return _set_cam_pose(
							ap.get("pos", default_loc + Vector3(12.0, 6.0, 12.0)) as Vector3,
							ap.get("look_at", default_loc) as Vector3,
							_ambulance.rotation.y,
							16.0,
							title + " - Xe Cấp Cứu 115",
							_status_text,
							"ambulance"
						)
			if _c295_transport != null and is_instance_valid(_c295_transport) and _c295_transport.has_method("get_observer_camera_transform"):
				var tr: Transform3D = _c295_transport.call("get_observer_camera_transform", "tail")
				var look_c: Vector3 = _c295_transport.call("get_aircraft_world_pos") if _c295_transport.has_method("get_aircraft_world_pos") else default_loc
				return _set_cam_pose(tr.origin, look_c, 0.0, 34.0, title + " - C-295M 8901", _status_text, "c295m")

		"op_civic_action":
			var site: Dictionary = CIVIC_ACTION_SITES[clampi(_civic_site_idx, 0, CIVIC_ACTION_SITES.size() - 1)]
			var spos: Vector3 = site["pos"] as Vector3
			return _set_cam_pose(spos + Vector3(22.0, 13.0, 22.0), spos + Vector3(0.0, 1.8, 0.0), 0.6, 28.0, title + " - " + str(site["label"]), _status_text, "civic_site")

		"op_vip_delegation":
			var focus_v := FLAG_SQUARE_POS if _progress_pct < 55.0 else GUEST_HOUSE_POS
			return _set_cam_pose(focus_v + Vector3(26.0, 14.0, 26.0), focus_v + Vector3(0.0, 2.2, 0.0), 0.5, 32.0, title, _status_text, "delegation")

		"op_dk1_resupply":
			if not _dk1_using_cq and _vn8618 != null and is_instance_valid(_vn8618) and _vn8618.has_method("get_observer_camera_transform"):
				var htr: Transform3D = _vn8618.call("get_observer_camera_transform", "tail")
				var hlook: Vector3 = _vn8618.call("get_aircraft_world_pos") if _vn8618.has_method("get_aircraft_world_pos") else DK1_POS
				return _set_cam_pose(htr.origin, hlook, 0.0, 28.0, title + " - VN-8618", _status_text, "vn8618")
			if _dk1_using_cq and _cq_boat != null and is_instance_valid(_cq_boat):
				var cq_p := _cq_boat.global_position
				return _set_cam_pose(cq_p + Vector3(22.0, 11.0, 22.0), cq_p + Vector3(0.0, 2.0, 0.0), _cq_boat.rotation.y, 28.0, title + " - Xuồng CQ-01", _status_text, "cq_boat")
			return _set_cam_pose(DK1_POS + Vector3(58.0, 24.0, 58.0), DK1_POS, 0.5, 68.0, title + " - Nhà Giàn DK1/15", _status_text, "dk1")

		"op_night_guard_check":
			var next_idx := _get_next_unchecked_guard_idx()
			var cp: Dictionary = NIGHT_GUARD_CHECKPOINTS[clampi(next_idx, 0, NIGHT_GUARD_CHECKPOINTS.size() - 1)]
			var cp_pos: Vector3 = cp["pos"] as Vector3
			return _set_cam_pose(cp_pos + Vector3(16.0, 9.5, 16.0), cp_pos + Vector3(0.0, 1.6, 0.0), 0.4, 20.0, title + " - " + str(cp["label"]), _status_text, "guard_checkpoint")

		"op_volleyball_cultural":
			var f_pos := CULTURAL_HALL_POS if _vball_is_evening else VOLLEYBALL_COURT_POS
			return _set_cam_pose(f_pos + Vector3(22.0, 11.5, 22.0), f_pos + Vector3(0.0, 1.8, 0.0), 0.4, 26.0, title, _status_text, "cultural_sports")

	return _set_cam_pose(default_loc + Vector3(38.0, 20.0, 38.0), default_loc, 0.5, 46.0, title, _status_text, _active_op_id)


func get_intruder_vessel() -> Node3D:
	return _ensure_intruder_vessel()


func get_intruder_aircraft() -> Node3D:
	return _ensure_intruder_aircraft()


func get_active_props_draw_call_count() -> int:
	var dc := 0
	if _intruder_vessel != null and is_instance_valid(_intruder_vessel):
		dc += _intruder_vessel.get_draw_call_count()
	if _intruder_aircraft != null and is_instance_valid(_intruder_aircraft):
		dc += _intruder_aircraft.get_draw_call_count()
	for b: Node3D in _escort_boats:
		if b != null and is_instance_valid(b) and b.visible:
			for ch: Node in b.get_children():
				if ch is MeshInstance3D:
					var mi := ch as MeshInstance3D
					if mi.visible and mi.mesh != null:
						dc += mi.mesh.get_surface_count()
	if _rig_fire_plume != null and is_instance_valid(_rig_fire_plume) and _rig_fire_plume.visible and _rig_fire_plume.mesh != null:
		dc += _rig_fire_plume.mesh.get_surface_count()
	if _checkpoint_ring_mi != null and is_instance_valid(_checkpoint_ring_mi) and _checkpoint_ring_mi.visible and _checkpoint_ring_mi.mesh != null:
		dc += _checkpoint_ring_mi.mesh.get_surface_count()
	return dc


func get_completed_count(op_id: String = "") -> int:
	var cid := op_id.strip_edges()
	if cid.is_empty():
		return _total_completed
	return int(_completed_counts.get(cid, 0))


func get_recent_completed_ops(limit: int = 5) -> Array[Dictionary]:
	var max_n := clampi(limit, 0, MAX_RECENT_HISTORY)
	var out: Array[Dictionary] = []
	var count := mini(max_n, _recent_completed.size())
	for i in range(count):
		out.append((_recent_completed[i] as Dictionary).duplicate(true))
	return out


func export_save_dict() -> Dictionary:
	# Strictly compact JSON (< 2 KB)
	var compact_counts: Dictionary = {}
	for k: Variant in _completed_counts.keys():
		var cnt := int(_completed_counts[k])
		if cnt > 0:
			compact_counts[str(k)] = cnt
	var compact_recent: Array[Dictionary] = []
	var n := mini(MAX_SAVE_RECENT, _recent_completed.size())
	for i in range(n):
		var rec: Dictionary = _recent_completed[i]
		compact_recent.append({
			"op_id": str(rec.get("op_id", "")),
			"day": int(rec.get("day", 1)),
			"mode": str(rec.get("mode", "command")),
		})
	return {
		"v": 15,
		"completed_counts": compact_counts,
		"total_completed": _total_completed,
		"recent": compact_recent,
		"last_nat_day": _last_natural_op_day,
		"nat_gap": _next_natural_gap_days,
		"nat_idx": _natural_cycle_idx,
		"tgt_toggle": _intruder_target_toggle,
	}


func import_save_dict(d: Dictionary) -> void:
	if _active_stage != STAGE_IDLE:
		cancel_active_operation("reset_new_game")
	_hide_all_op_props(true)
	_completed_counts.clear()
	_recent_completed.clear()
	_total_completed = 0
	_rainbow_clear_timer = 0.0

	if d.is_empty():
		_last_natural_op_day = -1
		_next_natural_gap_days = 1
		_natural_cycle_idx = 0
		_intruder_target_toggle = 0
		_real_since_last_natural_sec = NATURAL_MIN_REAL_ELAPSED_SEC * 0.5
		return

	var raw_counts: Variant = d.get("completed_counts", {})
	if raw_counts is Dictionary:
		for k: Variant in (raw_counts as Dictionary).keys():
			var ks := str(k)
			if OP_CATALOG_DEFS.has(ks):
				var v := maxi(0, int((raw_counts as Dictionary)[k]))
				if v > 0:
					_completed_counts[ks] = v
					_total_completed += v
	_total_completed = maxi(_total_completed, int(d.get("total_completed", 0)))

	var raw_recent: Variant = d.get("recent", [])
	if raw_recent is Array:
		for item_v: Variant in (raw_recent as Array):
			if item_v is Dictionary and _recent_completed.size() < MAX_RECENT_HISTORY:
				var it := item_v as Dictionary
				var oid := str(it.get("op_id", ""))
				if OP_CATALOG_DEFS.has(oid):
					var spec: Dictionary = OP_CATALOG_DEFS[oid]
					_recent_completed.append({
						"op_id": oid,
						"title": str(spec["title"]),
						"day": maxi(1, int(it.get("day", 1))),
						"mode": _normalize_mode(str(it.get("mode", "command"))),
					})

	_last_natural_op_day = int(d.get("last_nat_day", -1))
	_next_natural_gap_days = clampi(int(d.get("nat_gap", 1)), 1, 2)
	_natural_cycle_idx = maxi(0, int(d.get("nat_idx", 0)))
	_intruder_target_toggle = maxi(0, int(d.get("tgt_toggle", 0)))
	_real_since_last_natural_sec = 0.0


# ==============================================================================
# MAIN SIMULATION LOOP (ZERO PER-FRAME HEAP ALLOCATIONS)
# ==============================================================================
func _process(delta: float) -> void:
	var gs := _get_game_state()
	if gs != null and (
		bool(gs.get("title_screen_open"))
		or bool(gs.get("cinematic_playing"))
		or bool(gs.get("time_paused"))
	):
		return

	var dt := minf(delta, 0.12)
	_anim_t = fmod(_anim_t + dt, TAU * 64.0)

	# Post-escort thank-you rainbow cleanup timer
	if _rainbow_clear_timer > 0.0:
		_rainbow_clear_timer = maxf(0.0, _rainbow_clear_timer - dt)
		if _rainbow_clear_timer <= 0.0:
			var ile := get_node_or_null("/root/IslandLifeEvents")
			if ile != null and _get_int_prop(ile, "storm_stage", 0) == 0 and ile.has_signal("rainbow_visibility_changed"):
				ile.emit_signal("rainbow_visibility_changed", false)

	if _active_stage == STAGE_IDLE:
		_real_since_last_natural_sec = minf(_real_since_last_natural_sec + dt, 3600.0)
		_natural_check_accum += dt
		if _natural_check_accum >= NATURAL_CHECK_INTERVAL_SEC:
			_natural_check_accum = 0.0
			_try_trigger_natural_operation(gs)
		return

	_stage_elapsed_sec += dt
	_op_elapsed_sec += dt

	if _active_stage == STAGE_PLANNING:
		return

	if _active_stage == STAGE_DEPLOYING:
		_step_deploying_stage(dt)
		return

	if _active_stage == STAGE_EXECUTING:
		_step_executing_stage(dt)
		if _active_stage != STAGE_EXECUTING:
			return
		_progress_emit_accum += dt
		if _progress_emit_accum >= PROGRESS_EMIT_INTERVAL_SEC:
			_progress_emit_accum = 0.0
			_refresh_live_status_text()
			if absf(_progress_pct - _last_emitted_progress) >= 0.8 or _status_text != _last_emitted_status:
				_last_emitted_progress = _progress_pct
				_last_emitted_status = _status_text
				operation_progress_updated.emit(_active_op_id, snappedf(_progress_pct, 0.1), _status_text)


func _try_trigger_natural_operation(gs: Node) -> void:
	if _active_stage != STAGE_IDLE:
		return
	if gs == null:
		return
	if _real_since_last_natural_sec < NATURAL_MIN_REAL_ELAPSED_SEC:
		return
	var cur_day := _get_int_prop(gs, "day_count", 1)
	if cur_day - _last_natural_op_day < _next_natural_gap_days:
		return
	# Never interrupt sleep, modals, meetings, or active minigames
	if _get_bool_prop(gs, "modal_open", false) or _get_bool_prop(gs, "minigame_active", false):
		return
	if _meeting_manager != null and is_instance_valid(_meeting_manager) and _meeting_manager.has_method("is_meeting_active"):
		if bool(_meeting_manager.call("is_meeting_active")):
			return
	# Respect game event pacing mode ("relaxed" spaces ops to 2 days)
	var pacing := str(gs.get("event_pacing_mode")) if gs.get("event_pacing_mode") != null else "balanced"
	if pacing == "relaxed" and cur_day - _last_natural_op_day < 2:
		return

	var hr := _get_float_prop(gs, "time_of_day", 10.0)
	var chosen_id := _pick_natural_op_for_hour(hr)
	if chosen_id.is_empty():
		return

	_last_natural_op_day = cur_day
	_next_natural_gap_days = 2 if (pacing == "relaxed" or (_natural_cycle_idx % 2 == 1)) else 1
	_real_since_last_natural_sec = 0.0
	_natural_cycle_idx += 1
	start_operation(chosen_id, false, "command", false)


func _pick_natural_op_for_hour(hr: float) -> String:
	# Night window (22:00..04:00) -> Night Guard Inspection
	if hr >= 22.0 or hr < 4.0:
		return "op_night_guard_check"
	# Quiet pre-dawn / late evening buffer -> do not spam
	if hr < 7.5 or hr >= 20.5:
		return ""
	# Evening social window (18:00..20:30)
	if hr >= 18.0:
		return "op_volleyball_cultural"
	# Daytime rich rotation across maritime, rescue, oil, aviation & civic operations
	var day_pool: PackedStringArray = [
		"op_intruder_watercannon",
		"op_maritime_sar",
		"op_qra_air_intercept",
		"op_storm_fishing_escort",
		"op_dk1_resupply",
		"op_oil_rig_fire",
		"op_civic_action",
		"op_c295_medevac",
		"op_vip_delegation",
		"op_combined_arms",
		"op_volleyball_cultural",
	]
	return day_pool[_natural_cycle_idx % day_pool.size()]


# ==============================================================================
# STAGE 2: PHYSICAL DEPLOYMENT OF ALL 12 OPERATIONS (ZERO TELEPORT!)
# ==============================================================================
func _deploy_active_operation() -> void:
	_resolve_world_refs()
	_sync_living_ai_op_order(_active_op_id, true)
	match _active_op_id:
		"op_combined_arms":
			if _living_ai != null and is_instance_valid(_living_ai):
				if _living_ai.has_method("set_combat_alert_active"):
					_living_ai.call("set_combat_alert_active", true)
				if _living_ai.has_method("set_garrison_order"):
					_living_ai.call("set_garrison_order", "brigade_training", 120.0)
			if _exercise_director != null and is_instance_valid(_exercise_director) and _exercise_director.has_method("start_exercise"):
				_exercise_director.call("start_exercise", {"scenario": "JOINT_ALL_ARMS", "moving_targets": true})
			if _su30_squadron != null and is_instance_valid(_su30_squadron) and _su30_squadron.has_method("scramble_exercise"):
				_su30_squadron.call("scramble_exercise", true)
			if _hq179 != null and is_instance_valid(_hq179) and _hq179.has_method("start_autopilot_patrol"):
				if not bool(_hq179.call("is_controlling")):
					_hq179.call("start_autopilot_patrol")
			_status_text = "Toàn quân báo động hiệp đồng: Lữ 147, HQ-179, Kilo 636, Su-30MK2 & phòng không triển khai đội hình!"

		"op_intruder_watercannon":
			var use_dk1 := (_intruder_target_toggle % 2 == 1)
			_intruder_target_toggle += 1
			_intruder_target_xz = DK1_XZ if use_dk1 else OIL_RIG_XZ
			_intruder_target_label = "Nhà Giàn DK1/15" if use_dk1 else "Giàn ĐẠI HÙNG-TS"
			var approach_offset := Vector2(1050.0, 950.0) if not use_dk1 else Vector2(1180.0, 760.0)
			var vessel := _ensure_intruder_vessel()
			if vessel != null:
				vessel.deploy_near_target(_intruder_target_xz, _intruder_target_xz + approach_offset, _intruder_target_label)
			_dispatch_csb_for_intruder()
			_status_text = "Tàu lạ 4601 xuất hiện cách %s 1.4 km! Tàu Cảnh Sát Biển đang tăng tốc cắt mũi." % _intruder_target_label

		"op_maritime_sar":
			_sar_auto_dispatched = false
			if _sar_manager != null and is_instance_valid(_sar_manager):
				if _sar_manager.has_method("get_completed_count"):
					_sar_start_completed_count = int(_sar_manager.call("get_completed_count"))
				var already_active := _sar_manager.has_method("is_mission_active") and bool(_sar_manager.call("is_mission_active"))
				if not already_active and _sar_manager.has_method("trigger_manual_sar_mission"):
					_sar_manager.call("trigger_manual_sar_mission")
				if _active_mode == "command":
					_auto_dispatch_sar_asset()
			_status_text = "Đã mở kênh cứu nạn hàng hải SOS 24/7 -> lực lượng SAR chuẩn bị xuất kích!"

		"op_storm_fishing_escort":
			_activate_escort_fishing_boats()
			if _fishing_town != null and is_instance_valid(_fishing_town) and _fishing_town.has_method("set_storm_shelter_active"):
				_fishing_town.call("set_storm_shelter_active", true)
			if _living_ai != null and is_instance_valid(_living_ai) and _living_ai.has_method("set_garrison_order"):
				_living_ai.call("set_garrison_order", "civic_outreach", 100.0)
			# Dispatch CSB 8005 or CQ-01 to escort the fishing boats into shelter basin (-205, 85)
			if _csb8005 != null and is_instance_valid(_csb8005) and _csb8005.has_method("is_player_controlling") and not bool(_csb8005.call("is_player_controlling")):
				if _csb8005.has_method("start_gps_autopilot"):
					_csb8005.call("start_gps_autopilot", Vector2(-460.0, 200.0), "Hộ tống Đội Tàu Cá", true)
			elif _cq_boat != null and is_instance_valid(_cq_boat) and _cq_boat.has_method("is_player_controlling") and not bool(_cq_boat.call("is_player_controlling")):
				if _cq_boat.has_method("start_gps_autopilot"):
					_cq_boat.call("start_gps_autopilot", Vector2(-340.0, 140.0), "Hộ tống Tàu Cá Tránh Bão")
			_status_text = "3 tàu cá ngư dân đang theo hộ tống CSB 8005 / CQ-01 tiến về Âu Tàu (-205, 85)."

		"op_oil_rig_fire":
			_oil_fire_was_active = false
			var og := get_node_or_null("/root/OilGasManager")
			if og != null:
				if bool(og.get("esd_active")) and og.has_method("reset_from_esd"):
					og.call("reset_from_esd")
				if og.has_method("trigger_blowout_alert"):
					og.call("trigger_blowout_alert", 0, true)
				_oil_fire_was_active = bool(og.get("blowout_alert_active"))
				if og.has_method("request_crew_heli_sortie"):
					og.call("request_crew_heli_sortie", "storm_evac")
				if og.has_method("request_psv_dispatch"):
					og.call("request_psv_dispatch")
			if _psv_vessel != null and is_instance_valid(_psv_vessel) and _psv_vessel.has_method("dispatch_supply_run_now"):
				_psv_vessel.call("dispatch_supply_run_now")
			if _vn8618 != null and is_instance_valid(_vn8618) and _vn8618.has_method("trigger_sortie"):
				_vn8618.call("trigger_sortie", "oil_rig", "storm_evac")
			var plume := _ensure_rig_fire_plume()
			if plume != null:
				plume.position = OIL_RIG_FIRE_POS
				plume.scale = Vector3.ONE
				plume.visible = true
			_status_text = "Báo động cháy sàn khoan ĐẠI HÙNG-TS! PVS Trường Sa-05 tiến vào phun FiFi-1, VN-8618 sơ tán kíp trực."

		"op_qra_air_intercept":
			var aircraft := _ensure_intruder_aircraft()
			if aircraft != null:
				var entry_x := lerpf(-720.0, 720.0, float(_natural_cycle_idx % 5) * 0.25)
				aircraft.deploy_adiz_intrusion(Vector3(entry_x, 215.0, -2300.0), Vector2(0.0, -950.0))
			_sync_qra_c4isr_track(true)
			var qra_dispatched := false
			if _patrol_mgr != null and is_instance_valid(_patrol_mgr) and _patrol_mgr.has_method("dispatch_qra_intercept_intruder"):
				qra_dispatched = bool(_patrol_mgr.call("dispatch_qra_intercept_intruder"))
			if not qra_dispatched and _su30_squadron != null and is_instance_valid(_su30_squadron):
				var scrambled := false
				if _su30_squadron.has_method("scramble_intercept"):
					scrambled = bool(_su30_squadron.call("scramble_intercept", "OP_INTRUDER_AIR", true))
				if not scrambled and _su30_squadron.has_method("scramble_cap"):
					_su30_squadron.call("scramble_cap", "north_adiz", true)
			_status_text = "Mục tiêu trinh sát lạ tiến vào ADIZ Bắc ở độ cao 215 m! Biên đội Su-30MK2 8581/8582 báo động QRA cất cánh."

		"op_c295_medevac":
			_c295_took_off = false
			var ile := get_node_or_null("/root/IslandLifeEvents")
			if ile != null:
				if ile.has_method("start_or_trigger_medevac_event"):
					ile.call("start_or_trigger_medevac_event", false)
				if _active_mode == "command" and ile.has_method("confirm_medevac_transfer"):
					ile.call("confirm_medevac_transfer", "medical_clinic")
			if _ambulance != null and is_instance_valid(_ambulance) and _ambulance.has_method("dispatch_pickup"):
				if not (_ambulance.has_method("is_busy") and bool(_ambulance.call("is_busy"))):
					_ambulance.call("dispatch_pickup", "ec225_pad", "Chuyển viện C-295M 8901", {"name": "Bệnh nhân chuyển tuyến khẩn", "vessel_name": "Bệnh Viện Quân Dân Y"})
			if _c295_transport != null and is_instance_valid(_c295_transport) and _c295_transport.has_method("dispatch_medevac_flight"):
				_c295_transport.call("dispatch_medevac_flight", true)
			_status_text = "Bệnh Viện Quân Dân Y bàn giao bệnh nhân cho Xe Cấp Cứu 115 -> C-295M 8901 chuẩn bị cất cánh!"

		"op_civic_action":
			_civic_site_idx = 0
			_civic_visit_bonus_given = false
			if _living_ai != null and is_instance_valid(_living_ai) and _living_ai.has_method("set_garrison_order"):
				_living_ai.call("set_garrison_order", "civic_outreach", 110.0)
			_status_text = "Các tiểu đội Lữ 147 hành quân dân vận cùng bà con tới Vườn Tăng Gia, Âu Tàu và Trường Học!"

		"op_vip_delegation":
			if _meeting_manager != null and is_instance_valid(_meeting_manager) and _meeting_manager.has_method("trigger_delegation_arrival"):
				_meeting_manager.call("trigger_delegation_arrival", "Tàu HQ-571 / Chuyên cơ C-295M")
			if _surface_fleet != null and is_instance_valid(_surface_fleet) and _surface_fleet.has_method("call_hq561_urgent_supply"):
				_surface_fleet.call("call_hq561_urgent_supply")
			if _c295_transport != null and is_instance_valid(_c295_transport) and _c295_transport.has_method("dispatch_supply_flight"):
				_c295_transport.call("dispatch_supply_flight", false, false)
			if _living_ai != null and is_instance_valid(_living_ai) and _living_ai.has_method("set_garrison_order"):
				_living_ai.call("set_garrison_order", "flag_parade", 85.0)
			_status_text = "Đoàn công tác đất liền cập đảo -> Đội tiêu binh chỉnh đốn hàng ngũ đón về Nhà Khách Thủ Đô!"

		"op_dk1_resupply":
			_dk1_using_cq = false
			var dispatched_heli := false
			if _vn8618 != null and is_instance_valid(_vn8618):
				if _vn8618.has_method("get_deliveries_count"):
					_dk1_start_deliveries = int(_vn8618.call("get_deliveries_count"))
				if _vn8618.has_method("trigger_sortie"):
					dispatched_heli = bool(_vn8618.call("trigger_sortie", "dk1", "supply"))
			if not dispatched_heli and _cq_boat != null and is_instance_valid(_cq_boat):
				_dk1_using_cq = true
				if _cq_boat.has_method("start_gps_autopilot") and not (_cq_boat.has_method("is_player_controlling") and bool(_cq_boat.call("is_player_controlling"))):
					_cq_boat.call("start_gps_autopilot", DK1_XZ, "Tiếp tế Nhà Giàn DK1/15")
			_status_text = "Đang cử %s mang hàng tiếp tế và thư đất liền ra Nhà Giàn DK1/15 (1555, 1315)." % ("Xuồng CQ-01" if _dk1_using_cq else "Trực thăng VN-8618")

		"op_night_guard_check":
			for i in range(3):
				_guard_checked[i] = 0
			_sync_guard_checkpoint_ring()
			var gs := _get_game_state()
			var hr := _get_float_prop(gs, "time_of_day", 23.0) if gs != null else 23.0
			var night_note := "" if (hr >= 22.0 or hr < 4.0) else " (Kiểm tra đột xuất ngoài khung 22:00-04:00)"
			_status_text = "Kiểm tra 0/3 chốt gác: Cổng SCH, Cổng Sân Bay, Cầu Tàu Quân Cảng%s." % night_note

		"op_volleyball_cultural":
			var gs_v := _get_game_state()
			var hr_v := _get_float_prop(gs_v, "time_of_day", 16.0) if gs_v != null else 16.0
			_vball_is_evening = (hr_v >= 18.0 or hr_v < 5.0)
			if _living_ai != null and is_instance_valid(_living_ai) and _living_ai.has_method("set_garrison_order"):
				_living_ai.call("set_garrison_order", "cultural_sports", 100.0)
			if _vball_is_evening:
				_status_text = "Đêm Văn Nghệ Quân Dân tại Nhà Văn Hóa: tiếng đàn ghi-ta và quân dân đang tụ họp!"
			else:
				_status_text = "Giải Bóng Chuyền 3v3 Quân Dân tại Sân Văn Hóa Tây: vận động viên và khán giả đang khởi động!"


func _step_deploying_stage(_dt: float) -> void:
	# Short physical spin-up / departure beat before entering live Stage 3 Execution
	var deploy_wait := 1.0 if _active_op_id == "op_night_guard_check" else 3.5
	if _stage_elapsed_sec >= deploy_wait:
		_active_stage = STAGE_EXECUTING
		_stage_elapsed_sec = 0.0
		operation_stage_changed.emit(_active_op_id, _active_stage, get_active_operation())
		operation_state_changed.emit(_active_op_id, true, _active_stage)


# ==============================================================================
# STAGE 3: LIVE 3D EXECUTION TRACKERS FOR ALL 12 OPERATIONS
# ==============================================================================
func _step_executing_stage(dt: float) -> void:
	match _active_op_id:
		"op_combined_arms":
			_tick_op_combined_arms(dt)
		"op_intruder_watercannon":
			_tick_op_intruder_watercannon(dt)
		"op_maritime_sar":
			_tick_op_maritime_sar(dt)
		"op_storm_fishing_escort":
			_tick_op_storm_fishing_escort(dt)
		"op_oil_rig_fire":
			_tick_op_oil_rig_fire(dt)
		"op_qra_air_intercept":
			_tick_op_qra_air_intercept(dt)
		"op_c295_medevac":
			_tick_op_c295_medevac(dt)
		"op_civic_action":
			_tick_op_civic_action(dt)
		"op_vip_delegation":
			_tick_op_vip_delegation(dt)
		"op_dk1_resupply":
			_tick_op_dk1_resupply(dt)
		"op_night_guard_check":
			_tick_op_night_guard_check(dt)
		"op_volleyball_cultural":
			_tick_op_volleyball_cultural(dt)

	if _progress_pct >= 100.0 and _active_stage == STAGE_EXECUTING:
		_finalize_active_operation("")


func _tick_op_combined_arms(_dt: float) -> void:
	var bda_pct := -1.0
	_live_bda_total = 0
	_live_bda_destroyed = 0
	if _exercise_director != null and is_instance_valid(_exercise_director):
		var ex_active := _exercise_director.has_method("is_exercise_active") and bool(_exercise_director.call("is_exercise_active"))
		if _exercise_director.has_method("get_bda_snapshot"):
			var bda: Dictionary = _exercise_director.call("get_bda_snapshot")
			var tot_raw := int(bda.get("total_targets", 0))
			var dst := int(bda.get("destroyed", 0))
			_live_bda_total = tot_raw
			_live_bda_destroyed = dst
			if tot_raw > 0:
				bda_pct = (float(dst) / float(tot_raw)) * 100.0
		if not ex_active and _stage_elapsed_sec > 8.0:
			bda_pct = 100.0

	var time_floor := clampf((_stage_elapsed_sec / 95.0) * 100.0, 0.0, 100.0)
	_progress_pct = maxf(_progress_pct, maxf(bda_pct, time_floor))


func _tick_op_intruder_watercannon(dt: float) -> void:
	var vessel := _ensure_intruder_vessel()
	if vessel == null:
		_progress_pct = minf(100.0, _progress_pct + dt * 4.5)
		return

	var v_state := vessel.get_state()
	if v_state == IntruderVessel.STATE_HIDDEN:
		_finalize_active_operation("Tàu lạ 4601 đã quay đầu rời khỏi vùng biển.")
		return

	if v_state == IntruderVessel.STATE_RETREATING:
		_disable_ai_csb_water_cannons()
		_intruder_retreat_watch_t += dt
		_live_intruder_dist_m = vessel.get_world_pos().distance_to(Vector3(_intruder_target_xz.x, 0.0, _intruder_target_xz.y))
		_progress_pct = clampf(92.0 + (_intruder_retreat_watch_t / 6.0) * 8.0, 92.0, 100.0)
		if _intruder_retreat_watch_t >= 6.0:
			_finalize_active_operation("Tàu lạ 4601 đã quay đầu rời khỏi vùng biển.")
		return

	var vpos := vessel.get_world_pos()
	var csb := _get_active_or_closest_csb(vpos)
	var min_dist := 9999.0

	# Keep AI CSB intercepting and cutting the intruder's bow when not under player manual helm
	_ext_wc_report_hold_t = maxf(0.0, _ext_wc_report_hold_t - dt)
	_intruder_repath_accum += dt
	if csb != null and is_instance_valid(csb):
		min_dist = csb.global_position.distance_to(vpos)
		var player_helming := csb.has_method("is_player_controlling") and bool(csb.call("is_player_controlling"))

		if not player_helming and not _intruder_using_deter_autopilot and _intruder_repath_accum >= 2.0:
			_intruder_repath_accum = 0.0
			var v_fwd := Vector2(-sin(vessel.rotation.y), -cos(vessel.rotation.y))
			var v_side := Vector2(-v_fwd.y, v_fwd.x)
			var intercept_xz := Vector2(vpos.x, vpos.z) + v_fwd * 55.0 + v_side * 65.0
			if csb.has_method("update_gps_intercept_target"):
				csb.call("update_gps_intercept_target", intercept_xz, "Cắt mũi Tàu lạ 4601")
			elif csb.has_method("start_gps_autopilot"):
				csb.call("start_gps_autopilot", intercept_xz, "Cắt mũi Tàu lạ 4601", true)

		if _ext_wc_report_hold_t <= 0.0:
			if player_helming:
				if min_dist <= 220.0 and _is_csb_water_cannon_spraying(csb):
					var boost := 1.38 if min_dist < 140.0 else 1.0
					vessel.receive_water_cannon_spray(dt, csb.global_position, boost)
			elif not _intruder_using_deter_autopilot:
				if min_dist <= 215.0:
					_set_ai_csb_water_cannon(csb, true)
					var boost_ai := 1.35 if min_dist < 140.0 else 1.0
					vessel.receive_water_cannon_spray(dt, csb.global_position, boost_ai)
				elif _intruder_ai_wc_enabled:
					_set_ai_csb_water_cannon(csb, false)
	else:
		# Headless / fallback scene without CSB nodes
		if _stage_elapsed_sec > 8.0 and _ext_wc_report_hold_t <= 0.0:
			vessel.receive_water_cannon_spray(dt, vpos + Vector3(85.0, 4.0, 0.0), 1.0)

	_live_intruder_dist_m = minf(min_dist, 9999.0)
	var sup := vessel.get_suppression_pct()
	var approach_pct := clampf((1.0 - clampf((min_dist - 160.0) / 1400.0, 0.0, 1.0)) * 22.0, 0.0, 22.0)
	_progress_pct = maxf(_progress_pct, clampf(approach_pct + sup * 0.70, 0.0, 91.9))


func _tick_op_maritime_sar(dt: float) -> void:
	if _sar_manager != null and is_instance_valid(_sar_manager):
		if _active_mode == "command" and not _sar_auto_dispatched and _sar_manager.has_method("is_waiting_dispatch") and bool(_sar_manager.call("is_waiting_dispatch")):
			_auto_dispatch_sar_asset()
		var active_sar := _sar_manager.has_method("is_mission_active") and bool(_sar_manager.call("is_mission_active"))
		var comp_now := int(_sar_manager.call("get_completed_count")) if _sar_manager.has_method("get_completed_count") else _sar_start_completed_count
		if comp_now > _sar_start_completed_count or (not active_sar and _stage_elapsed_sec > 6.0):
			_progress_pct = 100.0
			return
		var step_i := int(_sar_manager.call("get_step_index")) if _sar_manager.has_method("get_step_index") else 0
		var target_pct := clampf(14.0 + float(maxi(0, step_i)) * 20.0, 12.0, 94.0)
		_progress_pct = maxf(_progress_pct, lerpf(_progress_pct, target_pct, clampf(dt * 1.5, 0.0, 1.0)))
		return

	# Headless fallback when MaritimeSarManager is not mounted
	_progress_pct = minf(100.0, _progress_pct + dt * 5.0)


func _tick_op_storm_fishing_escort(dt: float) -> void:
	var ocean := get_node_or_null("/root/OceanPhysics")
	var total_rem := 0.0
	var max_start := 840.0
	for i in range(ESCORT_BOAT_COUNT):
		var cur_xz := _escort_pos_xz[i]
		# Staggered anchor points inside shelter basin (-205, 85)
		var slot_xz := SHELTER_BASIN_XZ + Vector2(float(i - 1) * 18.0, float(i) * 12.0)
		var to_slot := slot_xz - cur_xz
		var dist := to_slot.length()
		total_rem += dist
		if dist > 4.0:
			var want_yaw := atan2(-to_slot.x, -to_slot.y)
			_escort_yaw[i] = _step_angle(_escort_yaw[i], want_yaw, 0.65 * dt)
			var spd := ESCORT_BOAT_SPEED_MPS * clampf(dist / 35.0, 0.35, 1.0)
			cur_xz.x += -sin(_escort_yaw[i]) * spd * dt
			cur_xz.y += -cos(_escort_yaw[i]) * spd * dt
			_escort_pos_xz[i] = cur_xz

		if i < _escort_boats.size() and is_instance_valid(_escort_boats[i]):
			var boat := _escort_boats[i]
			var wy := 0.0
			if ocean != null and ocean.has_method("sample_wave_height"):
				wy = float(ocean.call("sample_wave_height", cur_xz.x, cur_xz.y))
			boat.position = Vector3(cur_xz.x, wy + 0.05, cur_xz.y)
			boat.rotation = Vector3(sin(_anim_t * 1.9 + float(i)) * 0.04, _escort_yaw[i], cos(_anim_t * 2.2 + float(i) * 1.3) * 0.06)

	var avg_rem := total_rem / float(ESCORT_BOAT_COUNT)
	_live_escort_avg_rem_m = avg_rem
	_progress_pct = clampf((1.0 - (avg_rem / max_start)) * 100.0, 5.0, 100.0)
	if avg_rem <= 18.0:
		_progress_pct = 100.0


func _tick_op_oil_rig_fire(dt: float) -> void:
	var og := get_node_or_null("/root/OilGasManager")
	var blowout_now := (og != null and _get_bool_prop(og, "blowout_alert_active", false))
	if _oil_fire_was_active and not blowout_now:
		_progress_pct = 100.0
		return

	_live_ahts_fifi = false
	if _oil_ahts != null and is_instance_valid(_oil_ahts) and _oil_ahts.has_method("get_state"):
		_live_ahts_fifi = (str(_oil_ahts.call("get_state")) == "EMERGENCY_FIFI")

	var rate := 4.4 if _live_ahts_fifi else 1.85
	_progress_pct = clampf(_progress_pct + dt * rate, 0.0, 100.0)

	# Scale down the 1-DC fire/smoke plume smoothly as FiFi-1 extinguishes the fire
	if _rig_fire_plume != null and is_instance_valid(_rig_fire_plume) and _rig_fire_plume.visible:
		var remain := clampf(1.0 - (_progress_pct / 100.0), 0.12, 1.0)
		var pulse := 1.0 + sin(_anim_t * 8.5) * 0.09
		_rig_fire_plume.scale = Vector3(remain * pulse, remain * (0.95 + cos(_anim_t * 6.2) * 0.12), remain * pulse)


func _tick_op_qra_air_intercept(dt: float) -> void:
	var aircraft := _ensure_intruder_aircraft()
	if aircraft == null:
		_progress_pct = minf(100.0, _progress_pct + dt * 4.5)
		return

	_qra_c4isr_accum += dt
	if _qra_c4isr_accum >= 0.25:
		_qra_c4isr_accum = 0.0
		_sync_qra_c4isr_track(true)

	var a_state := aircraft.get_state()
	if a_state == IntruderAircraft.STATE_HIDDEN:
		_finalize_active_operation("Máy bay trinh sát lạ đã rời khỏi vùng nhận dạng phòng không ADIZ.")
		return

	if a_state == IntruderAircraft.STATE_INTERCEPTED_TURNING or a_state == IntruderAircraft.STATE_DEPARTING:
		_qra_retreat_watch_t += dt
		_progress_pct = clampf(92.0 + (_qra_retreat_watch_t / 6.0) * 8.0, 92.0, 100.0)
		if _qra_retreat_watch_t >= 6.0:
			_finalize_active_operation("Máy bay trinh sát lạ đã rời khỏi vùng nhận dạng phòng không ADIZ.")
		return

	var apos := aircraft.get_world_pos()
	var min_jet_dist := 9999.0
	var any_airborne := false
	if _su30_squadron != null and is_instance_valid(_su30_squadron):
		if _su30_squadron.has_method("has_airborne_jet"):
			any_airborne = bool(_su30_squadron.call("has_airborne_jet"))
		if _su30_squadron.has_method("get_jet_nodes"):
			var jets_v: Variant = _su30_squadron.call("get_jet_nodes")
			if jets_v is Array:
				for j_v: Variant in (jets_v as Array):
					if j_v is Node3D and is_instance_valid(j_v):
						var jd := (j_v as Node3D).global_position.distance_to(apos)
						if jd < min_jet_dist:
							min_jet_dist = jd

	_ext_qra_report_hold_t = maxf(0.0, _ext_qra_report_hold_t - dt)
	if _ext_qra_report_hold_t <= 0.0:
		if min_jet_dist < 520.0:
			aircraft.apply_intercept_escort(dt, min_jet_dist)
		elif any_airborne and _stage_elapsed_sec > 14.0:
			aircraft.apply_intercept_escort(dt * 0.72, 420.0)
		elif _su30_squadron == null and _stage_elapsed_sec > 8.0:
			aircraft.apply_intercept_escort(dt, 350.0)

	_live_qra_dist_m = minf(min_jet_dist, 9999.0)
	_live_qra_airborne = any_airborne
	var ipct := aircraft.get_intercept_pct()
	var climb_pct := 24.0 if any_airborne else clampf((_stage_elapsed_sec / 20.0) * 22.0, 0.0, 22.0)
	_progress_pct = maxf(_progress_pct, clampf(climb_pct + ipct * 0.68, 0.0, 91.9))


func _tick_op_c295_medevac(dt: float) -> void:
	_live_c295_amb_busy = (_ambulance != null and is_instance_valid(_ambulance) and _ambulance.has_method("is_ambulance_active_on_mission") and bool(_ambulance.call("is_ambulance_active_on_mission")))
	var c295_airborne := (_c295_transport != null and is_instance_valid(_c295_transport) and _c295_transport.has_method("is_airborne") and bool(_c295_transport.call("is_airborne")))
	if c295_airborne:
		_c295_took_off = true
	var rate := 3.8 if _c295_took_off else (2.4 if not _live_c295_amb_busy else 1.7)
	_progress_pct = clampf(_progress_pct + dt * rate, 0.0, 100.0)


func _tick_op_civic_action(dt: float) -> void:
	_civic_site_idx = clampi(int(_progress_pct / 25.0), 0, CIVIC_ACTION_SITES.size() - 1)
	var site: Dictionary = CIVIC_ACTION_SITES[_civic_site_idx]
	var site_pos: Vector3 = site["pos"] as Vector3
	var boost := 1.0
	var actor_pos := _get_commander_world_pos()
	if actor_pos.is_finite() and actor_pos.distance_to(site_pos) <= 26.0:
		boost = 2.4
		if not _civic_visit_bonus_given:
			_civic_visit_bonus_given = true
			var gs := _get_game_state()
			if gs != null and gs.has_method("add_morale"):
				gs.call("add_morale", 2.0)
	_progress_pct = clampf(_progress_pct + dt * 2.1 * boost, 0.0, 100.0)


func _tick_op_vip_delegation(dt: float) -> void:
	if _meeting_manager != null and is_instance_valid(_meeting_manager) and _meeting_manager.has_method("get_delegation_state"):
		var ds: Dictionary = _meeting_manager.call("get_delegation_state")
		if bool(ds.get("received_today", false)):
			_progress_pct = 100.0
			return
	_progress_pct = clampf(_progress_pct + dt * 2.3, 0.0, 100.0)


func _tick_op_dk1_resupply(dt: float) -> void:
	if not _dk1_using_cq and _vn8618 != null and is_instance_valid(_vn8618):
		var deliv_now := int(_vn8618.call("get_deliveries_count")) if _vn8618.has_method("get_deliveries_count") else _dk1_start_deliveries
		if deliv_now > _dk1_start_deliveries:
			_progress_pct = 100.0
			return
		var hpos: Vector3 = _vn8618.call("get_aircraft_world_pos") if _vn8618.has_method("get_aircraft_world_pos") else Vector3.ZERO
		_live_dk1_dist_m = Vector2(hpos.x, hpos.z).distance_to(DK1_XZ)
		var prox_pct := clampf((1.0 - clampf(_live_dk1_dist_m / 2150.0, 0.0, 1.0)) * 75.0, 5.0, 75.0)
		_progress_pct = maxf(_progress_pct, maxf(prox_pct, clampf(_stage_elapsed_sec * 1.6, 0.0, 96.0)))
		return

	if _dk1_using_cq and _cq_boat != null and is_instance_valid(_cq_boat):
		_live_dk1_dist_m = Vector2(_cq_boat.global_position.x, _cq_boat.global_position.z).distance_to(DK1_XZ)
		if _live_dk1_dist_m <= 115.0:
			_progress_pct = 100.0
			return
		_progress_pct = maxf(_progress_pct, clampf((1.0 - clampf(_live_dk1_dist_m / 2100.0, 0.0, 1.0)) * 95.0, 5.0, 95.0))
		return

	_progress_pct = clampf(_progress_pct + dt * 2.8, 0.0, 100.0)


func _tick_op_night_guard_check(_dt: float) -> void:
	# Pulse 1-DC checkpoint beacon ring cleanly
	if _checkpoint_ring_mi != null and is_instance_valid(_checkpoint_ring_mi) and _checkpoint_ring_mi.visible:
		var pulse := 1.0 + sin(_anim_t * 3.8) * 0.08
		_checkpoint_ring_mi.scale = Vector3(pulse, 1.0, pulse)

	var checked_cnt := 0
	for i in range(3):
		if _guard_checked[i] == 1:
			checked_cnt += 1
			continue
		var cp: Dictionary = NIGHT_GUARD_CHECKPOINTS[i]
		var cp_pos: Vector3 = cp["pos"] as Vector3
		if _is_player_or_jeep_near(cp_pos, NIGHT_GUARD_DETECT_RADIUS_M):
			_guard_checked[i] = 1
			checked_cnt += 1
			_sync_guard_checkpoint_ring()
			var audio := get_node_or_null("/root/AudioManager")
			if audio != null and audio.has_method("play_cinematic_dialogue_chime"):
				audio.call("play_cinematic_dialogue_chime", true)
			_emit_op_announcement(
				"Chốt Gác: " + str(cp["label"]),
				str(cp["guard_line"]),
				"info"
			)

	_live_guard_count = checked_cnt
	_progress_pct = (float(checked_cnt) / 3.0) * 100.0


func _tick_op_volleyball_cultural(dt: float) -> void:
	var venue := CULTURAL_HALL_POS if _vball_is_evening else VOLLEYBALL_COURT_POS
	var boost := 1.0
	var actor_pos := _get_commander_world_pos()
	if actor_pos.is_finite() and actor_pos.distance_to(venue) <= 28.0:
		boost = 2.0
	_progress_pct = clampf(_progress_pct + dt * 2.35 * boost, 0.0, 100.0)


func _refresh_live_status_text() -> void:
	# Runs at 2 Hz only (NEVER per frame -> zero hot-loop heap allocations!)
	match _active_op_id:
		"op_combined_arms":
			if _live_bda_total > 0:
				_status_text = "Diễn tập bắn đạn thật hiệp đồng: đã tiêu diệt %d/%d mục tiêu biển - không - bờ." % [_live_bda_destroyed, _live_bda_total]
			else:
				_status_text = "Đội hình hiệp đồng Lữ 147, HQ-179, Kilo 636, Su-30MK2 đang thực hành tác chiến (%.0f%%)." % _progress_pct
		"op_intruder_watercannon":
			var sup := _intruder_vessel.get_suppression_pct() if (_intruder_vessel != null and is_instance_valid(_intruder_vessel)) else 0.0
			if _intruder_vessel != null and is_instance_valid(_intruder_vessel) and _intruder_vessel.get_state() == IntruderVessel.STATE_RETREATING:
				_status_text = "Tàu lạ 4601 đã quay đầu rút chạy ra khơi xa (cách mục tiêu %.0f m)!" % _live_intruder_dist_m
			elif sup > 0.5:
				_status_text = "Đang phun vòi rồng cao áp vào Tàu lạ 4601 (Áp chế: %.0f%% | Cự ly: %.0f m)." % [sup, _live_intruder_dist_m]
			else:
				_status_text = "Tàu CSB đang áp sát cắt mũi Tàu lạ 4601 quanh %s (Cự ly: %.0f m)." % [_intruder_target_label, _live_intruder_dist_m]
		"op_maritime_sar":
			if _sar_manager != null and is_instance_valid(_sar_manager) and _sar_manager.has_method("get_sar_ui_snapshot"):
				var snap: Dictionary = _sar_manager.call("get_sar_ui_snapshot")
				var detail := str(snap.get("stage_detail", ""))
				if not detail.is_empty():
					_status_text = detail
					return
			_status_text = "Đội cứu nạn SAR đang đón ngư dân và chuyển vào Bệnh Viện Quân Dân Y (%.0f%%)." % _progress_pct
		"op_storm_fishing_escort":
			_status_text = "Đang hộ tống 3 tàu cá vào Âu Tàu Tránh Bão (-205, 85), còn cách %.0f m." % _live_escort_avg_rem_m
		"op_oil_rig_fire":
			if _live_ahts_fifi:
				_status_text = "Tàu AHTS PVS Trường Sa-05 đang phun vòi rồng FiFi-1 dập lửa sàn khoan ĐẠI HÙNG-TS (%.0f%%)." % _progress_pct
			else:
				_status_text = "PVS Trường Sa-05 áp sát giàn, VN-8618 sơ tán kíp trực & PSV chở van BOP (%.0f%%)." % _progress_pct
		"op_qra_air_intercept":
			var ipct := _intruder_aircraft.get_intercept_pct() if (_intruder_aircraft != null and is_instance_valid(_intruder_aircraft)) else 0.0
			if _intruder_aircraft != null and is_instance_valid(_intruder_aircraft) and (_intruder_aircraft.get_state() == IntruderAircraft.STATE_INTERCEPTED_TURNING or _intruder_aircraft.get_state() == IntruderAircraft.STATE_DEPARTING):
				_status_text = "Biên đội Su-30MK2 đã ép máy bay lạ nghiêng cánh 32 độ chuyển hướng thoát ly Đông Bắc!"
			elif ipct > 0.5:
				_status_text = "Su-30MK2 đang áp sát bám cánh ép máy bay trinh sát lạ chuyển hướng (%.0f%%)." % ipct
			elif _live_qra_airborne:
				_status_text = "Biên đội Su-30MK2 8581/8582 đã cất cánh đánh chặn mục tiêu ADIZ Bắc (%.0f m)." % _live_qra_dist_m
			else:
				_status_text = "Biên đội QRA Su-30MK2 8581/8582 đang tăng lực lăn ra Đường băng 09 cất cánh."
		"op_c295_medevac":
			if _c295_took_off:
				_status_text = "C-295M 8901 đã cất cánh chuyển viện cấp cứu về đất liền (%.0f%%)." % _progress_pct
			elif _live_c295_amb_busy:
				_status_text = "Xe Cấp Cứu 115 đang chở bệnh nhân từ Bệnh Viện Quân Dân Y ra Nhà Ga Hàng Không (%.0f%%)." % _progress_pct
			else:
				_status_text = "C-295M 8901 đang khởi động động cơ PW127G và lăn ra Đường băng 09 (%.0f%%)." % _progress_pct
		"op_civic_action":
			var site: Dictionary = CIVIC_ACTION_SITES[clampi(_civic_site_idx, 0, CIVIC_ACTION_SITES.size() - 1)]
			_status_text = "Dân vận điểm %d/4 (%s) - bộ đội Lữ 147 và bà con đang chung tay (%.0f%%)." % [_civic_site_idx + 1, str(site["label"]), _progress_pct]
		"op_vip_delegation":
			if _progress_pct < 35.0:
				_status_text = "Đoàn Công Tác Đất Liền đang cập đảo bằng tàu HQ-571 / C-295M (%.0f%%)." % _progress_pct
			elif _progress_pct < 72.0:
				_status_text = "Đội Tiêu Binh danh dự hộ tống Đoàn Công Tác qua Quảng trường Cột Mốc (%.0f%%)." % _progress_pct
			else:
				_status_text = "Đoàn Công Tác đang dự lễ tiếp đón tại Nhà Khách Thủ Đô và Sở Chỉ Huy Tầng 2 (%.0f%%)." % _progress_pct
		"op_dk1_resupply":
			if _dk1_using_cq:
				_status_text = "Xuồng CQ-01 đang vượt sóng ra Nhà Giàn DK1/15 (còn %.0f m)." % _live_dk1_dist_m
			else:
				_status_text = "Trực thăng VN-8618 đang tiếp tế và luân chuyển Nhà Giàn DK1/15 (cách %.0f m)." % _live_dk1_dist_m
		"op_night_guard_check":
			if _live_guard_count >= 3:
				_status_text = "Hoàn thành kiểm tra cả 3/3 chốt gác đêm! Toàn đảo duy trì kỷ luật nghiêm."
			else:
				var next_i := _get_next_unchecked_guard_idx()
				var next_lbl := str((NIGHT_GUARD_CHECKPOINTS[clampi(next_i, 0, 2)] as Dictionary)["label"])
				_status_text = "Đã kiểm tra %d/3 chốt gác -> Điểm tiếp theo: %s (lại gần <= 14 m bằng đi bộ hoặc xe Jeep)." % [_live_guard_count, next_lbl]
		"op_volleyball_cultural":
			if _vball_is_evening:
				_status_text = "Đêm Văn Nghệ Quân Dân tại Nhà Văn Hóa đang ngân vang tiếng đàn ghi-ta (%.0f%%)." % _progress_pct
			else:
				_status_text = "Giải Bóng Chuyền 3v3 Quân Dân tại Sân Văn Hóa Tây diễn ra sôi nổi (%.0f%%)." % _progress_pct


# ==============================================================================
# STAGE 4: DEBRIEF, REWARDS, DAILY LIFE & SOCIAL MEMORY INTEGRATION
# ==============================================================================
func _finalize_active_operation(summary_note: String) -> Dictionary:
	var op_id := _active_op_id
	var mode_used := _active_mode
	var elapsed := _op_elapsed_sec
	var spec: Dictionary = OP_CATALOG_DEFS.get(op_id, {})
	var title := str(spec.get("title", op_id))
	var p_add := float(spec.get("reward_prestige", 8.0))
	var m_add := float(spec.get("reward_morale", 8.0))
	if mode_used == "manual":
		p_add += 2.0
		m_add += 2.0

	_active_stage = STAGE_DEBRIEF
	_progress_pct = 100.0
	_status_text = "Chiến dịch hoàn thành xuất sắc! Các đơn vị thu quân an toàn."
	operation_stage_changed.emit(op_id, STAGE_DEBRIEF, get_active_operation())

	# Award Prestige & Morale
	var gs := _get_game_state()
	var cur_day := 1
	if gs != null:
		cur_day = _get_int_prop(gs, "day_count", 1)
		if gs.has_method("add_prestige"):
			gs.call("add_prestige", p_add)
		if gs.has_method("add_morale"):
			gs.call("add_morale", m_add)

	# Special post-op visual celebration for Storm Fishing Escort: thank-you rainbow!
	if op_id == "op_storm_fishing_escort":
		var ile := get_node_or_null("/root/IslandLifeEvents")
		if ile != null and ile.has_signal("rainbow_visibility_changed"):
			ile.emit_signal("rainbow_visibility_changed", true)
			_rainbow_clear_timer = 26.0

	# Update persistent counts & recent history ring buffer
	_completed_counts[op_id] = int(_completed_counts.get(op_id, 0)) + 1
	_total_completed += 1
	_recent_completed.insert(0, {
		"op_id": op_id,
		"title": title,
		"day": cur_day,
		"mode": mode_used,
	})
	while _recent_completed.size() > MAX_RECENT_HISTORY:
		_recent_completed.pop_back()

	var clean_note := summary_note.strip_edges()
	var summary_line := "%s hoàn tất xuất sắc (+%.0f Uy tín, +%.0f Tình Quân Dân)%s." % [
		title,
		p_add,
		m_add,
		(" - " + clean_note) if not clean_note.is_empty() else "",
	]

	var result := {
		"ok": true,
		"op_id": op_id,
		"title": title,
		"day": cur_day,
		"mode": mode_used,
		"elapsed_sec": snappedf(elapsed, 0.1),
		"prestige_delta": p_add,
		"morale_delta": m_add,
		"summary": summary_line,
		"completed_count": int(_completed_counts[op_id]),
		"total_completed": _total_completed,
	}

	# Safe cross-module sync with DailyLifeDirector ONLY via get_node_or_null("/root/DailyLifeDirector")
	var dl := get_node_or_null("/root/DailyLifeDirector")
	if dl != null:
		if dl.has_method("record_day_highlight"):
			dl.call("record_day_highlight", "operation", "Hoàn thành chiến dịch: %s (+%.0f Uy tín, +%.0f Tình Quân Dân)." % [title, p_add, m_add])
		if dl.has_method("notify_story_world_event"):
			dl.call("notify_story_world_event", "op_done_" + op_id, result)
		if dl.has_method("increment_career_stat"):
			dl.call("increment_career_stat", "ops_completed", 1)
		if dl.has_method("add_command_log"):
			dl.call("add_command_log", "operation", "[TỔNG KẾT] " + summary_line, false)

	# Inject shared memory & rapport into NPCSocialMemory if present
	_inject_completion_memory(op_id, title, spec)

	# Clean up world state & hide temporary op props (strictly 0 DC post-debrief!)
	_cleanup_active_op_world_state(true)

	_active_stage = STAGE_IDLE
	_active_op_id = ""
	_progress_pct = 0.0
	_status_text = ""
	_stage_elapsed_sec = 0.0
	_op_elapsed_sec = 0.0

	operation_state_changed.emit(op_id, false, STAGE_IDLE)
	_emit_op_announcement("Hoàn Thành: " + title, summary_line, "success")
	operation_completed.emit(op_id, result)
	return result


func _inject_completion_memory(op_id: String, title: String, spec: Dictionary) -> void:
	if _social_memory == null or not is_instance_valid(_social_memory):
		var tree := get_tree()
		if tree != null:
			_social_memory = tree.get_first_node_in_group("npc_social_memory")
	if _social_memory == null or not is_instance_valid(_social_memory):
		return

	var npcs_v: Variant = spec.get("rapport_npcs", ["cmd_cos", "cmd_ops"])
	var npc_ids: Array = npcs_v if npcs_v is Array else ["cmd_cos", "cmd_ops"]
	var now_t := Time.get_ticks_msec() * 0.001
	if _social_memory.has_method("broadcast_memory_to_npcs"):
		_social_memory.call("broadcast_memory_to_npcs", npc_ids, "op_" + op_id, title, now_t, 0, "PhysicalOperationsDirector")
	if _social_memory.has_method("add_commander_rapport"):
		for nid_v: Variant in npc_ids:
			_social_memory.call("add_commander_rapport", str(nid_v), 3.0)


func _cleanup_active_op_world_state(force_hide_intruders: bool) -> void:
	_disable_ai_csb_water_cannons()
	if _qra_c4isr_track_active:
		_sync_qra_c4isr_track(false)
	_sync_living_ai_op_order(_active_op_id, false)

	match _active_op_id:
		"op_combined_arms":
			if _living_ai != null and is_instance_valid(_living_ai) and _living_ai.has_method("set_combat_alert_active"):
				_living_ai.call("set_combat_alert_active", false)
			if _exercise_director != null and is_instance_valid(_exercise_director):
				if _exercise_director.has_method("is_exercise_active") and bool(_exercise_director.call("is_exercise_active")):
					if _exercise_director.has_method("stop_and_cleanup_exercise"):
						_exercise_director.call("stop_and_cleanup_exercise")

		"op_intruder_watercannon":
			if _intruder_vessel != null and is_instance_valid(_intruder_vessel):
				if force_hide_intruders or _intruder_vessel.get_state() != IntruderVessel.STATE_RETREATING:
					_intruder_vessel.hide_and_reset()
			if _intruder_ai_ship_id == "csb8005" and _csb8005 != null and is_instance_valid(_csb8005):
				if _csb8005.has_method("is_player_controlling") and not bool(_csb8005.call("is_player_controlling")):
					if _csb8005.has_method("command_return_port"):
						_csb8005.call("command_return_port", true)
			elif force_hide_intruders and _intruder_ai_ship_id == "csb8002" and _csb8002 != null and is_instance_valid(_csb8002):
				if _csb8002.has_method("is_player_controlling") and not bool(_csb8002.call("is_player_controlling")):
					if _csb8002.has_method("start_autopilot_patrol"):
						_csb8002.call("start_autopilot_patrol", "return")
			_intruder_ai_ship_id = ""
			_intruder_using_deter_autopilot = false

		"op_qra_air_intercept":
			if _intruder_aircraft != null and is_instance_valid(_intruder_aircraft):
				var ast := _intruder_aircraft.get_state()
				if force_hide_intruders or (ast != IntruderAircraft.STATE_INTERCEPTED_TURNING and ast != IntruderAircraft.STATE_DEPARTING):
					_intruder_aircraft.hide_and_reset()
			if _su30_squadron != null and is_instance_valid(_su30_squadron) and _su30_squadron.has_method("recall_to_base"):
				_su30_squadron.call("recall_to_base", false)

		"op_storm_fishing_escort":
			_hide_escort_fishing_boats()
			if _fishing_town != null and is_instance_valid(_fishing_town) and _fishing_town.has_method("set_storm_shelter_active"):
				var ile := get_node_or_null("/root/IslandLifeEvents")
				if ile == null or _get_int_prop(ile, "storm_stage", 0) == 0:
					_fishing_town.call("set_storm_shelter_active", false)

		"op_oil_rig_fire":
			if _rig_fire_plume != null and is_instance_valid(_rig_fire_plume):
				_rig_fire_plume.visible = false
			var og := get_node_or_null("/root/OilGasManager")
			if og != null and _get_bool_prop(og, "blowout_alert_active", false) and og.has_method("resolve_blowout_alert"):
				og.call("resolve_blowout_alert", false)

		"op_night_guard_check":
			if _checkpoint_ring_mi != null and is_instance_valid(_checkpoint_ring_mi):
				_checkpoint_ring_mi.visible = false

	if force_hide_intruders:
		_hide_all_op_props(true)


func _hide_all_op_props(include_intruders: bool) -> void:
	_hide_escort_fishing_boats()
	if _rig_fire_plume != null and is_instance_valid(_rig_fire_plume):
		_rig_fire_plume.visible = false
	if _checkpoint_ring_mi != null and is_instance_valid(_checkpoint_ring_mi):
		_checkpoint_ring_mi.visible = false
	if include_intruders:
		if _intruder_vessel != null and is_instance_valid(_intruder_vessel):
			_intruder_vessel.hide_and_reset()
		if _intruder_aircraft != null and is_instance_valid(_intruder_aircraft):
			_intruder_aircraft.hide_and_reset()


# ==============================================================================
# HELPER DISPATCHERS & WORLD QUERIES
# ==============================================================================
func _dispatch_csb_for_intruder() -> void:
	_intruder_ai_ship_id = ""
	_intruder_using_deter_autopilot = false
	if _active_mode == "manual":
		return
	var target_pt := _intruder_vessel.get_world_pos() if (_intruder_vessel != null and is_instance_valid(_intruder_vessel)) else Vector3(_intruder_target_xz.x, 0.0, _intruder_target_xz.y)
	var dest_xz := Vector2(target_pt.x, target_pt.z)
	if _csb8005 != null and is_instance_valid(_csb8005) and not (_csb8005.has_method("is_player_controlling") and bool(_csb8005.call("is_player_controlling"))):
		if _csb8005.has_method("start_autopilot_patrol"):
			_csb8005.call("start_autopilot_patrol", "deter_intruder")
			_intruder_ai_ship_id = "csb8005"
			_intruder_using_deter_autopilot = true
			return
		if _csb8005.has_method("start_gps_autopilot"):
			_csb8005.call("start_gps_autopilot", dest_xz, "Xua đuổi Tàu lạ 4601", true)
			_intruder_ai_ship_id = "csb8005"
			return
	if _csb8002 != null and is_instance_valid(_csb8002) and not (_csb8002.has_method("is_player_controlling") and bool(_csb8002.call("is_player_controlling"))):
		if _csb8002.has_method("start_autopilot_patrol"):
			_csb8002.call("start_autopilot_patrol", "deter_intruder")
			_intruder_ai_ship_id = "csb8002"
			_intruder_using_deter_autopilot = true
			return
		if _csb8002.has_method("start_gps_autopilot"):
			_csb8002.call("start_gps_autopilot", dest_xz, "Xua đuổi Tàu lạ 4601", true)
			_intruder_ai_ship_id = "csb8002"


func _get_active_or_closest_csb(ref_pos: Vector3) -> Node3D:
	if _csb8002 != null and is_instance_valid(_csb8002) and _csb8002.has_method("is_player_controlling") and bool(_csb8002.call("is_player_controlling")):
		return _csb8002
	if _csb8005 != null and is_instance_valid(_csb8005) and _csb8005.has_method("is_player_controlling") and bool(_csb8005.call("is_player_controlling")):
		return _csb8005
	if _intruder_ai_ship_id == "csb8005" and _csb8005 != null and is_instance_valid(_csb8005):
		return _csb8005
	if _intruder_ai_ship_id == "csb8002" and _csb8002 != null and is_instance_valid(_csb8002):
		return _csb8002
	return _get_closest_csb_to(ref_pos)


func _get_closest_csb_to(ref_pos: Vector3) -> Node3D:
	var best: Node3D = null
	var best_d := INF
	if _csb8005 != null and is_instance_valid(_csb8005):
		var d5 := _csb8005.global_position.distance_squared_to(ref_pos)
		if d5 < best_d:
			best_d = d5
			best = _csb8005
	if _csb8002 != null and is_instance_valid(_csb8002):
		var d2 := _csb8002.global_position.distance_squared_to(ref_pos)
		if d2 < best_d:
			best = _csb8002
	return best


func _is_csb_water_cannon_spraying(csb: Node3D) -> bool:
	if csb == null or not is_instance_valid(csb):
		return false
	if csb.has_method("is_water_cannon_active"):
		return bool(csb.call("is_water_cannon_active"))
	if csb == _csb8002:
		return bool(csb.get("_wc_active_l")) or bool(csb.get("_wc_active_r"))
	if csb == _csb8005:
		return bool(csb.get("_water_cannon_on"))
	return false


func _set_ai_csb_water_cannon(csb: Node3D, active: bool) -> void:
	if csb == null or not is_instance_valid(csb):
		return
	if csb == _csb8002 and csb.has_method("set_water_cannon_active"):
		if active != _intruder_ai_wc_enabled:
			csb.call("set_water_cannon_active", "both", active)
			_intruder_ai_wc_enabled = active
	elif csb == _csb8005:
		if csb.has_method("set_water_cannon_active"):
			if active != _intruder_ai_wc_enabled:
				csb.call("set_water_cannon_active", active)
				_intruder_ai_wc_enabled = active
		elif csb.has_method("toggle_water_cannons"):
			var cur_on := bool(csb.get("_water_cannon_on"))
			if cur_on != active:
				csb.call("toggle_water_cannons")
			_intruder_ai_wc_enabled = active


func _disable_ai_csb_water_cannons() -> void:
	if not _intruder_ai_wc_enabled:
		return
	if _csb8002 != null and is_instance_valid(_csb8002) and not (_csb8002.has_method("is_player_controlling") and bool(_csb8002.call("is_player_controlling"))):
		if _csb8002.has_method("set_water_cannon_active"):
			_csb8002.call("set_water_cannon_active", "both", false)
	if _csb8005 != null and is_instance_valid(_csb8005) and not (_csb8005.has_method("is_player_controlling") and bool(_csb8005.call("is_player_controlling"))):
		if _csb8005.has_method("set_water_cannon_active"):
			_csb8005.call("set_water_cannon_active", false)
		elif bool(_csb8005.get("_water_cannon_on")) and _csb8005.has_method("toggle_water_cannons"):
			_csb8005.call("toggle_water_cannons")
	_intruder_ai_wc_enabled = false


func _auto_dispatch_sar_asset() -> void:
	if _sar_manager == null or not is_instance_valid(_sar_manager):
		return
	if not _sar_manager.has_method("get_dispatch_options") or not _sar_manager.has_method("dispatch_asset"):
		return
	var opts_v: Variant = _sar_manager.call("get_dispatch_options")
	if opts_v is Array:
		for opt_v: Variant in (opts_v as Array):
			if opt_v is Dictionary and bool((opt_v as Dictionary).get("ready", false)):
				var aid := str((opt_v as Dictionary).get("id", ""))
				if not aid.is_empty() and bool(_sar_manager.call("dispatch_asset", aid)):
					_sar_auto_dispatched = true
					return


func _sync_qra_c4isr_track(active: bool) -> void:
	if _c4isr_network == null or not is_instance_valid(_c4isr_network):
		return
	if active and _intruder_aircraft != null and is_instance_valid(_intruder_aircraft) and _intruder_aircraft.get_state() != IntruderAircraft.STATE_HIDDEN:
		if _c4isr_network.has_method("upsert_exercise_track"):
			_c4isr_network.call(
				"upsert_exercise_track",
				"OP_INTRUDER_AIR",
				"AIR",
				_intruder_aircraft.get_world_pos(),
				_intruder_aircraft.get_velocity(),
				"Máy bay Trinh sát lạ ADIZ",
				clampf(1.0 - _intruder_aircraft.get_intercept_pct() * 0.01, 0.05, 1.0)
			)
			_qra_c4isr_track_active = true
	else:
		if _c4isr_network.has_method("remove_exercise_track"):
			_c4isr_network.call("remove_exercise_track", "OP_INTRUDER_AIR")
		_qra_c4isr_track_active = false


func _is_player_or_jeep_near(target_pos: Vector3, max_radius_m: float) -> bool:
	var r_sq := max_radius_m * max_radius_m
	if _player != null and is_instance_valid(_player):
		var d_p := Vector2(_player.global_position.x - target_pos.x, _player.global_position.z - target_pos.z).length_squared()
		if d_p <= r_sq:
			return true
	if _commander_jeep != null and is_instance_valid(_commander_jeep):
		var d_j := Vector2(_commander_jeep.global_position.x - target_pos.x, _commander_jeep.global_position.z - target_pos.z).length_squared()
		if d_j <= r_sq:
			return true
	return false


func _get_commander_world_pos() -> Vector3:
	if _commander_jeep != null and is_instance_valid(_commander_jeep) and _commander_jeep.has_method("is_player_controlling") and bool(_commander_jeep.call("is_player_controlling")):
		return _commander_jeep.global_position
	if _player != null and is_instance_valid(_player):
		return _player.global_position
	return Vector3.INF


func _get_next_unchecked_guard_idx() -> int:
	for i in range(3):
		if _guard_checked[i] == 0:
			return i
	return 2


func _sync_guard_checkpoint_ring() -> void:
	var ring := _ensure_checkpoint_ring()
	if ring == null:
		return
	var next_i := -1
	for i in range(3):
		if _guard_checked[i] == 0:
			next_i = i
			break
	if next_i < 0:
		ring.visible = false
		return
	var cp_pos: Vector3 = (NIGHT_GUARD_CHECKPOINTS[next_i] as Dictionary)["pos"] as Vector3
	ring.position = cp_pos + Vector3(0.0, 0.08, 0.0)
	ring.visible = true


func _set_cam_pose(
	cam_pos: Vector3,
	look_at: Vector3,
	yaw: float,
	default_dist: float,
	label: String,
	stage: String,
	target_kind: String
) -> Dictionary:
	_cam_pose_cache["active"] = true
	_cam_pose_cache["pos"] = cam_pos
	_cam_pose_cache["look_at"] = look_at
	_cam_pose_cache["yaw"] = yaw
	_cam_pose_cache["default_dist"] = default_dist
	_cam_pose_cache["label"] = label
	_cam_pose_cache["stage"] = stage
	_cam_pose_cache["target_kind"] = target_kind
	return _cam_pose_cache


func _reset_per_op_trackers() -> void:
	_intruder_ai_ship_id = ""
	_intruder_using_deter_autopilot = false
	_intruder_ai_wc_enabled = false
	_intruder_repath_accum = 2.0
	_intruder_retreat_watch_t = 0.0
	_ext_wc_report_hold_t = 0.0
	_ext_qra_report_hold_t = 0.0
	_last_ext_progress_ms = 0
	_sar_start_completed_count = 0
	_sar_auto_dispatched = false
	_qra_retreat_watch_t = 0.0
	_qra_c4isr_track_active = false
	_qra_c4isr_accum = 0.25
	_c295_took_off = false
	_oil_fire_was_active = false
	_dk1_start_deliveries = 0
	_dk1_using_cq = false
	_civic_site_idx = 0
	_civic_visit_bonus_given = false
	_vball_is_evening = false
	_live_bda_destroyed = 0
	_live_bda_total = 0
	_live_intruder_dist_m = 1400.0
	_live_escort_avg_rem_m = 840.0
	_live_ahts_fifi = false
	_live_qra_dist_m = 2000.0
	_live_qra_airborne = false
	_live_c295_amb_busy = false
	_live_dk1_dist_m = 2000.0
	_live_guard_count = 0
	for i in range(3):
		_guard_checked[i] = 0


static func _get_bool_prop(obj: Object, prop: String, fallback: bool = false) -> bool:
	if obj == null:
		return fallback
	var v: Variant = obj.get(prop)
	return bool(v) if v != null else fallback


static func _get_int_prop(obj: Object, prop: String, fallback: int = 0) -> int:
	if obj == null:
		return fallback
	var v: Variant = obj.get(prop)
	return int(v) if v != null else fallback


static func _get_float_prop(obj: Object, prop: String, fallback: float = 0.0) -> float:
	if obj == null:
		return fallback
	var v: Variant = obj.get(prop)
	return float(v) if v != null else fallback


func _normalize_mode(raw: String) -> String:
	var m := raw.strip_edges().to_lower()
	return "manual" if m == "manual" else "command"


func _get_game_state() -> Node:
	return get_node_or_null("/root/GameState")


func _emit_op_announcement(title: String, message: String, level: String = "info", duration: float = 4.5) -> void:
	operation_announced.emit(title, message, level)
	var clean_t := title.strip_edges()
	var clean_m := message.strip_edges()
	var toast_msg := ""
	if clean_t.is_empty():
		toast_msg = "[CHIẾN DỊCH] " + clean_m
	elif clean_m.is_empty():
		toast_msg = "[CHIẾN DỊCH] " + clean_t
	else:
		toast_msg = "[CHIẾN DỊCH] %s: %s" % [clean_t, clean_m]
	operation_toast_requested.emit(toast_msg, duration, "mission", "operation")


func _sync_living_ai_op_order(op_id: String, active: bool) -> void:
	if op_id.is_empty() or not LIVING_AI_OP_IDS.has(op_id):
		return
	if _living_ai != null and is_instance_valid(_living_ai) and _living_ai.has_method("apply_physical_op_order"):
		_living_ai.call("apply_physical_op_order", op_id, active)


func _log_to_daily_life(category: String, message: String, highlight_unread: bool) -> void:
	var dl := get_node_or_null("/root/DailyLifeDirector")
	if dl != null and dl.has_method("add_command_log"):
		dl.call("add_command_log", category, message, highlight_unread)


func _resolve_world_refs() -> void:
	var tree := get_tree()
	if tree == null:
		return
	if _player == null or not is_instance_valid(_player):
		_player = tree.get_first_node_in_group("player") as Node3D
	if _csb8005 == null or not is_instance_valid(_csb8005):
		_csb8005 = tree.get_first_node_in_group("csb8005_vessel") as Node3D
	if _hq179 == null or not is_instance_valid(_hq179):
		_hq179 = tree.get_first_node_in_group("hq179_vessel") as Node3D
	if _su30_squadron == null or not is_instance_valid(_su30_squadron):
		_su30_squadron = tree.get_first_node_in_group("su30_squadron")
	if _c295_transport == null or not is_instance_valid(_c295_transport):
		_c295_transport = tree.get_first_node_in_group("c295_transport")
	if _oil_ahts == null or not is_instance_valid(_oil_ahts):
		_oil_ahts = tree.get_first_node_in_group("oil_ahts_vessel") as Node3D
	if _psv_vessel == null or not is_instance_valid(_psv_vessel):
		_psv_vessel = tree.get_first_node_in_group("psv_supply_vessel") as Node3D
	if _ambulance == null or not is_instance_valid(_ambulance):
		_ambulance = tree.get_first_node_in_group("hospital_ambulance") as Node3D
	if _exercise_director == null or not is_instance_valid(_exercise_director):
		_exercise_director = tree.get_first_node_in_group("live_fire_exercise_director")
	if _sar_manager == null or not is_instance_valid(_sar_manager):
		_sar_manager = tree.get_first_node_in_group("maritime_sar_manager")
	if _meeting_manager == null or not is_instance_valid(_meeting_manager):
		_meeting_manager = tree.get_first_node_in_group("hq_meeting_manager")
	if _fishing_town == null or not is_instance_valid(_fishing_town):
		_fishing_town = tree.get_first_node_in_group("fishing_lock_and_town")
	if _c4isr_network == null or not is_instance_valid(_c4isr_network):
		_c4isr_network = tree.get_first_node_in_group("airspace_c4isr_network")
	if _social_memory == null or not is_instance_valid(_social_memory):
		_social_memory = tree.get_first_node_in_group("npc_social_memory")
	if _patrol_mgr == null or not is_instance_valid(_patrol_mgr):
		_patrol_mgr = tree.get_first_node_in_group("patrol_mission_manager")

	# Resolve CSB8002, CommanderJeep, CQBoat, EC225 via lightweight duck-typing (zero heavy class preloads!)
	if (
		_csb8002 == null or not is_instance_valid(_csb8002)
		or _commander_jeep == null or not is_instance_valid(_commander_jeep)
		or _cq_boat == null or not is_instance_valid(_cq_boat)
		or _ec225 == null or not is_instance_valid(_ec225)
	):
		for vn: Node in tree.get_nodes_in_group("interactable_vehicles"):
			if not is_instance_valid(vn) or not (vn is Node3D):
				continue
			if (_csb8002 == null or not is_instance_valid(_csb8002)) and vn != _csb8005 and not vn.is_in_group("csb8005_vessel") and (vn.name == "CSB8002Vessel" or vn.has_method("set_water_cannon_active")):
				_csb8002 = vn as Node3D
			elif (_commander_jeep == null or not is_instance_valid(_commander_jeep)) and (vn.name == "CommanderJeep" or vn.has_method("enter_chauffeur_mode")):
				_commander_jeep = vn as Node3D
			elif (_cq_boat == null or not is_instance_valid(_cq_boat)) and (vn.name == "CQBoat" or vn.has_method("start_auto_dock")):
				_cq_boat = vn as Node3D
			elif (_ec225 == null or not is_instance_valid(_ec225)) and (vn.name == "HelicopterEC225" or vn.has_method("start_mobile_deck_transfer")):
				_ec225 = vn as Node3D

	if _world_root != null and is_instance_valid(_world_root):
		if _living_ai == null or not is_instance_valid(_living_ai):
			_living_ai = _world_root.get_node_or_null("LivingIslandAI")
		if _vn8618 == null or not is_instance_valid(_vn8618) or _surface_fleet == null or not is_instance_valid(_surface_fleet) or _patrol_mgr == null or not is_instance_valid(_patrol_mgr):
			for ch: Node in _world_root.get_children():
				if (_vn8618 == null or not is_instance_valid(_vn8618)) and ch is Node3D and ch.has_method("trigger_sortie"):
					_vn8618 = ch as Node3D
				elif (_surface_fleet == null or not is_instance_valid(_surface_fleet)) and ch.has_method("call_hq561_urgent_supply"):
					_surface_fleet = ch
				elif (_patrol_mgr == null or not is_instance_valid(_patrol_mgr)) and ch.has_method("dispatch_qra_intercept_intruder"):
					_patrol_mgr = ch


func _clear_world_refs() -> void:
	_world_root = null
	_player = null
	_commander_jeep = null
	_csb8002 = null
	_csb8005 = null
	_hq179 = null
	_kilo636 = null
	_cq_boat = null
	_ec225 = null
	_vn8618 = null
	_su30_squadron = null
	_c295_transport = null
	_surface_fleet = null
	_oil_ahts = null
	_psv_vessel = null
	_oil_rig = null
	_dk1_platform = null
	_ambulance = null
	_living_ai = null
	_social_memory = null
	_patrol_mgr = null
	_exercise_director = null
	_sar_manager = null
	_meeting_manager = null
	_fishing_town = null
	_c4isr_network = null


static func _step_angle(cur: float, target: float, max_step: float) -> float:
	var diff := wrapf(target - cur, -PI, PI)
	if absf(diff) <= max_step:
		return target
	return wrapf(cur + signf(diff) * max_step, -PI, PI)


# ==============================================================================
# LAZY 3D PROP BUILDERS (0 DC WHEN IDLE, 0 DYNAMIC LIGHTS, cast_shadow = OFF)
# ==============================================================================
func _ensure_props_root() -> Node3D:
	var desired_parent: Node = _world_root if (_world_root != null and is_instance_valid(_world_root)) else self
	if _props_root != null and is_instance_valid(_props_root):
		if _props_root.get_parent() != desired_parent and desired_parent != null:
			if _props_root.get_parent() != null:
				_props_root.get_parent().remove_child(_props_root)
			desired_parent.add_child(_props_root)
		return _props_root

	_props_root = Node3D.new()
	_props_root.name = "PhysicalOpsPropsRoot"
	_props_root.set_meta("no_batch", true)
	desired_parent.add_child(_props_root)
	return _props_root


func _ensure_intruder_vessel() -> IntruderVessel:
	if _intruder_vessel != null and is_instance_valid(_intruder_vessel):
		return _intruder_vessel
	var tree := get_tree()
	if tree != null:
		var existing := tree.get_first_node_in_group("intruder_vessel")
		if existing is IntruderVessel and is_instance_valid(existing):
			_intruder_vessel = existing as IntruderVessel
			_intruder_vessel_external = true
			return _intruder_vessel
	var root := _ensure_props_root()
	_intruder_vessel = IntruderVessel.new()
	_intruder_vessel_external = false
	root.add_child(_intruder_vessel)
	return _intruder_vessel


func _ensure_intruder_aircraft() -> IntruderAircraft:
	if _intruder_aircraft != null and is_instance_valid(_intruder_aircraft):
		return _intruder_aircraft
	var tree := get_tree()
	if tree != null:
		var existing := tree.get_first_node_in_group("intruder_aircraft")
		if existing is IntruderAircraft and is_instance_valid(existing):
			_intruder_aircraft = existing as IntruderAircraft
			_intruder_aircraft_external = true
			return _intruder_aircraft
	var root := _ensure_props_root()
	_intruder_aircraft = IntruderAircraft.new()
	_intruder_aircraft_external = false
	root.add_child(_intruder_aircraft)
	return _intruder_aircraft


func _activate_escort_fishing_boats() -> void:
	_ensure_escort_fishing_boats()
	var ocean := get_node_or_null("/root/OceanPhysics")
	for i in range(ESCORT_BOAT_COUNT):
		var sp := ESCORT_BOAT_SPAWNS_XZ[i]
		_escort_pos_xz[i] = sp
		var to_basin := SHELTER_BASIN_XZ - sp
		_escort_yaw[i] = atan2(-to_basin.x, -to_basin.y)
		if i < _escort_boats.size() and is_instance_valid(_escort_boats[i]):
			var wy := float(ocean.call("sample_wave_height", sp.x, sp.y)) if (ocean != null and ocean.has_method("sample_wave_height")) else 0.0
			_escort_boats[i].position = Vector3(sp.x, wy + 0.05, sp.y)
			_escort_boats[i].rotation = Vector3(0.0, _escort_yaw[i], 0.0)
			_escort_boats[i].visible = true


func _hide_escort_fishing_boats() -> void:
	for b: Node3D in _escort_boats:
		if b != null and is_instance_valid(b):
			b.visible = false


func _ensure_escort_fishing_boats() -> void:
	if _escort_boats.size() == ESCORT_BOAT_COUNT and is_instance_valid(_escort_boats[0]):
		return
	var root := _ensure_props_root()
	_escort_boats.clear()

	if _escort_mat_hull == null:
		_escort_mat_hull = StandardMaterial3D.new()
		_escort_mat_hull.vertex_color_use_as_albedo = true
		_escort_mat_hull.albedo_color = Color.WHITE
		_escort_mat_hull.roughness = 0.80
		_escort_mat_hull.metallic = 0.05
		_escort_mat_hull.metallic_specular = 0.18

	if _escort_mat_flag == null:
		_escort_mat_flag = StandardMaterial3D.new()
		_escort_mat_flag.vertex_color_use_as_albedo = true
		_escort_mat_flag.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
		_escort_mat_flag.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
		_escort_mat_flag.depth_draw_mode = BaseMaterial3D.DEPTH_DRAW_DISABLED
		_escort_mat_flag.cull_mode = BaseMaterial3D.CULL_DISABLED

	var palettes: Array[Color] = [
		Color(0.11, 0.34, 0.62), # Quang Ngai blue
		Color(0.10, 0.46, 0.50), # Binh Dinh turquoise
		Color(0.14, 0.42, 0.66), # Khanh Hoa cerulean
	]

	for i in range(ESCORT_BOAT_COUNT):
		var boat := Node3D.new()
		boat.name = "EscortFishingBoat_%d" % (i + 1)
		boat.visible = false
		boat.set_meta("no_batch", true)

		# Strictly 2 Draw Calls per escort wooden fishing boat (<= 3 DC cap!):
		# DC 1: Pointed wooden hull + wheelhouse cabin + mast + orange lifebuoys
		var hull_mi := MeshInstance3D.new()
		hull_mi.name = "BoatHullCabinMesh"
		hull_mi.mesh = _build_escort_fishing_boat_hull_mesh(palettes[i])
		hull_mi.material_override = _escort_mat_hull
		hull_mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		hull_mi.visibility_range_end = 1400.0
		hull_mi.visibility_range_fade_mode = GeometryInstance3D.VISIBILITY_RANGE_FADE_DISABLED
		boat.add_child(hull_mi)

		# DC 2: Red-gold VN flag + soft bow wake foam skirt
		var fw_mi := MeshInstance3D.new()
		fw_mi.name = "BoatFlagWakeMesh"
		fw_mi.mesh = _build_escort_fishing_boat_flag_wake_mesh()
		fw_mi.material_override = _escort_mat_flag
		fw_mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		fw_mi.visibility_range_end = 1200.0
		fw_mi.visibility_range_fade_mode = GeometryInstance3D.VISIBILITY_RANGE_FADE_DISABLED
		boat.add_child(fw_mi)

		root.add_child(boat)
		_escort_boats.append(boat)


func _ensure_rig_fire_plume() -> MeshInstance3D:
	if _rig_fire_plume != null and is_instance_valid(_rig_fire_plume):
		return _rig_fire_plume
	var root := _ensure_props_root()

	_rig_fire_mat = StandardMaterial3D.new()
	_rig_fire_mat.vertex_color_use_as_albedo = true
	_rig_fire_mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	_rig_fire_mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	_rig_fire_mat.depth_draw_mode = BaseMaterial3D.DEPTH_DRAW_DISABLED
	_rig_fire_mat.cull_mode = BaseMaterial3D.CULL_DISABLED

	# Compact 1-DC emissive fire core + rising dark-orange smoke plume (0 dynamic lights!)
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var c_core := Color(1.0, 0.78, 0.18, 0.94)
	var c_flame := Color(0.98, 0.34, 0.06, 0.78)
	var c_smoke_low := Color(0.16, 0.13, 0.12, 0.68)
	var c_smoke_top := Color(0.10, 0.10, 0.11, 0.0)

	for k in range(3):
		var ang := float(k) * (PI / 3.0)
		var dx := cos(ang)
		var dz := sin(ang)
		# Lower flame sheets (0..9 m)
		_st_tri_col(st, Vector3(-dx * 2.4, 0.0, -dz * 2.4), Vector3(dx * 2.4, 0.0, dz * 2.4), Vector3(0.0, 9.2, 0.0), c_core, c_core, c_flame)
		# Upper smoke column (5..26 m)
		_st_tri_col(st, Vector3(-dx * 2.2, 5.0, -dz * 2.2), Vector3(dx * 2.2, 5.0, dz * 2.2), Vector3(dx * 5.2, 26.0, dz * 5.2), c_smoke_low, c_smoke_low, c_smoke_top)
		_st_tri_col(st, Vector3(-dx * 2.2, 5.0, -dz * 2.2), Vector3(dx * 5.2, 26.0, dz * 5.2), Vector3(-dx * 5.2, 26.0, -dz * 5.2), c_smoke_low, c_smoke_top, c_smoke_top)

	_rig_fire_plume = MeshInstance3D.new()
	_rig_fire_plume.name = "OilRigFirePlumeMesh"
	_rig_fire_plume.mesh = st.commit()
	_rig_fire_plume.material_override = _rig_fire_mat
	_rig_fire_plume.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	_rig_fire_plume.visibility_range_end = 3500.0
	_rig_fire_plume.visibility_range_fade_mode = GeometryInstance3D.VISIBILITY_RANGE_FADE_DISABLED
	_rig_fire_plume.position = OIL_RIG_FIRE_POS
	_rig_fire_plume.visible = false
	_rig_fire_plume.set_meta("no_batch", true)
	root.add_child(_rig_fire_plume)
	return _rig_fire_plume


func _ensure_checkpoint_ring() -> MeshInstance3D:
	if _checkpoint_ring_mi != null and is_instance_valid(_checkpoint_ring_mi):
		return _checkpoint_ring_mi
	var root := _ensure_props_root()

	_checkpoint_ring_mat = StandardMaterial3D.new()
	_checkpoint_ring_mat.vertex_color_use_as_albedo = true
	_checkpoint_ring_mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	_checkpoint_ring_mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	_checkpoint_ring_mat.depth_draw_mode = BaseMaterial3D.DEPTH_DRAW_DISABLED
	_checkpoint_ring_mat.cull_mode = BaseMaterial3D.CULL_DISABLED

	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var c_ring := Color(0.98, 0.80, 0.22, 0.72)
	var c_fade := Color(0.98, 0.80, 0.22, 0.0)
	var segs := 20
	for s in range(segs):
		var a0 := (float(s) / float(segs)) * TAU
		var a1 := (float(s + 1) / float(segs)) * TAU
		var p0 := Vector3(cos(a0) * 2.4, 0.05, sin(a0) * 2.4)
		var p1 := Vector3(cos(a1) * 2.4, 0.05, sin(a1) * 2.4)
		var q0 := Vector3(cos(a0) * 2.8, 0.05, sin(a0) * 2.8)
		var q1 := Vector3(cos(a1) * 2.8, 0.05, sin(a1) * 2.8)
		var t0 := Vector3(cos(a0) * 2.6, 2.2, sin(a0) * 2.6)
		var t1 := Vector3(cos(a1) * 2.6, 2.2, sin(a1) * 2.6)
		_st_tri_col(st, p0, q0, q1, c_ring, c_ring, c_ring)
		_st_tri_col(st, p0, q1, p1, c_ring, c_ring, c_ring)
		_st_tri_col(st, p0, p1, t1, c_ring, c_ring, c_fade)
		_st_tri_col(st, p0, t1, t0, c_ring, c_fade, c_fade)

	_checkpoint_ring_mi = MeshInstance3D.new()
	_checkpoint_ring_mi.name = "GuardCheckpointRing"
	_checkpoint_ring_mi.mesh = st.commit()
	_checkpoint_ring_mi.material_override = _checkpoint_ring_mat
	_checkpoint_ring_mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	_checkpoint_ring_mi.visibility_range_end = 450.0
	_checkpoint_ring_mi.visibility_range_fade_mode = GeometryInstance3D.VISIBILITY_RANGE_FADE_DISABLED
	_checkpoint_ring_mi.visible = false
	_checkpoint_ring_mi.set_meta("no_batch", true)
	root.add_child(_checkpoint_ring_mi)
	return _checkpoint_ring_mi


func _cleanup_3d_props() -> void:
	for b: Node3D in _escort_boats:
		if b != null and is_instance_valid(b):
			for ch: Node in b.get_children():
				if ch is MeshInstance3D:
					var mi := ch as MeshInstance3D
					mi.material_override = null
					mi.mesh = null
			b.queue_free()
	_escort_boats.clear()

	if _rig_fire_plume != null and is_instance_valid(_rig_fire_plume):
		_rig_fire_plume.material_override = null
		_rig_fire_plume.mesh = null
		_rig_fire_plume.queue_free()
	_rig_fire_plume = null

	if _checkpoint_ring_mi != null and is_instance_valid(_checkpoint_ring_mi):
		_checkpoint_ring_mi.material_override = null
		_checkpoint_ring_mi.mesh = null
		_checkpoint_ring_mi.queue_free()
	_checkpoint_ring_mi = null

	if _intruder_vessel != null and is_instance_valid(_intruder_vessel):
		if not _intruder_vessel.is_queued_for_deletion():
			_intruder_vessel.hide_and_reset()
		if not _intruder_vessel_external:
			_intruder_vessel.queue_free()
	_intruder_vessel = null
	_intruder_vessel_external = false

	if _intruder_aircraft != null and is_instance_valid(_intruder_aircraft):
		if not _intruder_aircraft.is_queued_for_deletion():
			_intruder_aircraft.hide_and_reset()
		if not _intruder_aircraft_external:
			_intruder_aircraft.queue_free()
	_intruder_aircraft = null
	_intruder_aircraft_external = false

	if _props_root != null and is_instance_valid(_props_root):
		_props_root.queue_free()
	_props_root = null

	_escort_mat_hull = null
	_escort_mat_flag = null
	_rig_fire_mat = null
	_checkpoint_ring_mat = null


# ==============================================================================
# COMPACT WOODEN ESCORT FISHING BOAT MESH HELPERS (2 DC TOTAL PER BOAT!)
# ==============================================================================
static func _build_escort_fishing_boat_hull_mesh(hull_col: Color) -> ArrayMesh:
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)

	var col_red := Color(0.72, 0.16, 0.14)
	var col_trim := Color(0.90, 0.89, 0.84)
	var col_deck := Color(0.54, 0.40, 0.26)
	var col_cabin := Color(0.48, 0.30, 0.17)
	var col_glass := Color(0.08, 0.16, 0.22)
	var col_buoy := Color(0.94, 0.36, 0.08)

	# 18.0 m x 5.0 m pointed Central VN wooden fishing boat hull (bow -9.0m -> stern +9.0m)
	var stns: Array[Array] = [
		[-9.0, 0.06, 0.12, -0.35, 2.35],
		[-6.5, 1.35, 1.85, -0.82, 2.05],
		[-2.0, 2.25, 2.50, -0.88, 1.95],
		[ 4.5, 2.20, 2.48, -0.82, 2.00],
		[ 9.0, 1.55, 1.95, -0.50, 2.15],
	]
	for i in range(stns.size() - 1):
		var a: Array = stns[i]
		var b: Array = stns[i + 1]
		var za := float(a[0]); var zb := float(b[0])
		var wka := float(a[1]); var wkb := float(b[1])
		var wda := float(a[2]); var wdb := float(b[2])
		var yka := float(a[3]); var ykb := float(b[3])
		var yda := float(a[4]); var ydb := float(b[4])
		for s_i in range(2):
			var sgn := -1.0 if s_i == 0 else 1.0
			var out_h := Vector3(sgn, 0.2, 0.0)
			_st_quad_outward(st, Vector3(sgn * wka, yka, za), Vector3(sgn * wda, yda - 0.35, za), Vector3(sgn * wdb, ydb - 0.35, zb), Vector3(sgn * wkb, ykb, zb), hull_col, out_h)
			_st_quad_outward(st, Vector3(sgn * wda, yda - 0.35, za), Vector3(sgn * wda, yda, za), Vector3(sgn * wdb, ydb, zb), Vector3(sgn * wdb, ydb - 0.35, zb), col_red if i == 0 else col_trim, out_h)
		_st_quad_outward(st, Vector3(-wda, yda, za), Vector3(wda, yda, za), Vector3(wdb, ydb, zb), Vector3(-wdb, ydb, zb), col_deck, Vector3.UP)

	# Stern transom closure
	_st_quad_outward(st, Vector3(-1.55, -0.50, 9.0), Vector3(1.55, -0.50, 9.0), Vector3(1.95, 2.15, 9.0), Vector3(-1.95, 2.15, 9.0), hull_col, Vector3.BACK)

	# Wheelhouse cabin, sun awning, mast, stern flagpole (+0 DC) & 2 orange lifebuoys
	_st_box(st, Vector3(0.0, 3.05, 1.4), Vector3(3.1, 2.1, 4.4), col_cabin)
	_st_box(st, Vector3(0.0, 4.18, 1.4), Vector3(3.4, 0.22, 4.8), col_trim)
	_st_box(st, Vector3(0.0, 3.45, -0.82), Vector3(2.6, 0.65, 0.10), col_glass)
	_st_box(st, Vector3(0.0, 5.10, -2.8), Vector3(0.20, 6.2, 0.20), col_deck)
	_st_box(st, Vector3(0.0, 4.95, 3.76), Vector3(0.08, 1.45, 0.08), col_trim)
	_st_box(st, Vector3(-1.62, 3.15, 2.0), Vector3(0.14, 0.62, 0.62), col_buoy)
	_st_box(st, Vector3(1.62, 3.15, 2.0), Vector3(0.14, 0.62, 0.62), col_buoy)
	return st.commit()


static func _build_escort_fishing_boat_flag_wake_mesh() -> ArrayMesh:
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)

	# Red national flag with gold star emblem behind cabin
	var c_flag := Color(0.88, 0.12, 0.12, 1.0)
	var c_star := Color(0.98, 0.86, 0.16, 1.0)
	_st_tri_col(st, Vector3(0.0, 4.6, 3.8), Vector3(0.0, 5.6, 3.8), Vector3(0.0, 5.6, 5.3), c_flag, c_flag, c_flag)
	_st_tri_col(st, Vector3(0.0, 4.6, 3.8), Vector3(0.0, 5.6, 5.3), Vector3(0.0, 4.6, 5.3), c_flag, c_flag, c_flag)
	_st_tri_col(st, Vector3(0.03, 5.32, 4.55), Vector3(0.03, 4.92, 4.35), Vector3(0.03, 4.92, 4.75), c_star, c_star, c_star)

	# Lightweight bow wake V ribbon
	var c_foam := Color(0.94, 0.98, 1.0, 0.62)
	var c_clear := Color(0.90, 0.96, 1.0, 0.0)
	for s_i in range(2):
		var sgn := -1.0 if s_i == 0 else 1.0
		_st_tri_col(st, Vector3(sgn * 0.1, 0.16, -9.2), Vector3(sgn * 2.5, 0.12, 8.8), Vector3(sgn * 6.8, 0.08, 15.0), c_foam, c_foam, c_clear)
	return st.commit()


static func _st_quad(st: SurfaceTool, p0: Vector3, p1: Vector3, p2: Vector3, p3: Vector3, col: Color) -> void:
	var n := (p2 - p0).cross(p1 - p0)
	if n.length_squared() < 1e-8:
		return
	n = n.normalized()
	st.set_color(col); st.set_normal(n); st.add_vertex(p0)
	st.set_color(col); st.set_normal(n); st.add_vertex(p1)
	st.set_color(col); st.set_normal(n); st.add_vertex(p2)
	st.set_color(col); st.set_normal(n); st.add_vertex(p0)
	st.set_color(col); st.set_normal(n); st.add_vertex(p2)
	st.set_color(col); st.set_normal(n); st.add_vertex(p3)


static func _st_quad_outward(st: SurfaceTool, p0: Vector3, p1: Vector3, p2: Vector3, p3: Vector3, col: Color, hint: Vector3) -> void:
	var n := (p2 - p0).cross(p1 - p0)
	if n.length_squared() < 1e-8:
		return
	if n.dot(hint) >= 0.0:
		_st_quad(st, p0, p1, p2, p3, col)
	else:
		_st_quad(st, p0, p3, p2, p1, col)


static func _st_box(st: SurfaceTool, center: Vector3, size: Vector3, col: Color) -> void:
	var hx := size.x * 0.5
	var hy := size.y * 0.5
	var hz := size.z * 0.5
	var v0 := center + Vector3(-hx, -hy,  hz)
	var v1 := center + Vector3(-hx,  hy,  hz)
	var v2 := center + Vector3( hx,  hy,  hz)
	var v3 := center + Vector3( hx, -hy,  hz)
	var v4 := center + Vector3(-hx, -hy, -hz)
	var v5 := center + Vector3(-hx,  hy, -hz)
	var v6 := center + Vector3( hx,  hy, -hz)
	var v7 := center + Vector3( hx, -hy, -hz)
	_st_quad(st, v0, v1, v2, v3, col)
	_st_quad(st, v7, v6, v5, v4, col)
	_st_quad(st, v3, v2, v6, v7, col)
	_st_quad(st, v4, v5, v1, v0, col)
	_st_quad(st, v1, v5, v6, v2, col)
	_st_quad(st, v4, v0, v3, v7, col)


static func _st_tri_col(st: SurfaceTool, p0: Vector3, p1: Vector3, p2: Vector3, c0: Color, c1: Color, c2: Color) -> void:
	st.set_color(c0); st.add_vertex(p0)
	st.set_color(c1); st.add_vertex(p1)
	st.set_color(c2); st.add_vertex(p2)
