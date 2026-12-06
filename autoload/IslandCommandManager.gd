extends Node

## Wave 5 Island Garrison, Fleet, Aviation & Civic Outreach Command Manager
## (Autoload: IslandCommandManager)
## Connects CommanderTablet Tab 2, Tab 3, and Commander Office Desk directly to live 3D systems:
## - 5 Garrison Orders with immediate 3D troop/vehicle/missile/audio effects
## - Autonomous Fleet & Aviation Missions (SSN-189, Molniya 1241.8 Squadron, HQ-561, CASA-212, EC-225 + Wave 4 CSB-8002 hook)
## - Living Civic Requests (optional pin-to-GPS or dismiss tasks from civilians, fishermen & DK1/15)

signal command_announced(msg: String)
signal garrison_order_changed(order_id: String, label: String, time_left: float)
signal fleet_status_changed()
signal civic_tasks_changed()
signal logistics_mission_changed(state_dict: Dictionary)
signal approvals_changed(pending_count: int, urgent_count: int)

const WAREHOUSE_LOAD_POS := Vector3(44.8, 2.52, -124.0)
const LOGISTICS_ZONE_RADIUS: float = 12.0
const MAX_PENDING_ROUTINE_DOSSIERS: int = 4
const ROUTINE_DOSSIER_INTERVAL_SEC: float = 95.0
const URGENT_DEFER_COOLDOWN_SEC: float = 120.0

## 6 Paved-Road KamAZ-65224 Logistics Hauling Routes (100% unobstructed aprons & asphalt roads)
const LOGISTICS_MISSIONS: Array[Dictionary] = [
	{
		"id": "haul_port_to_wh",
		"title": "Chở Lương Thực & Nhu Yếu Phẩm: Cảng Đất Liền -> Kho Hậu Cần",
		"short_title": "Cảng Đất Liền -> Kho Hậu Cần",
		"cargo_label": "Lương thực & Nhu yếu phẩm HQ-571",
		"pickup_name": "Bến Hàng Cảng Đất Liền",
		"pickup_pos": Vector3(-34.0, 2.85, -39.0),
		"dropoff_name": "Kho Hậu Cần Trường Sa",
		"dropoff_pos": Vector3(44.8, 2.52, -124.0),
		"radius": 12.0,
		"stock_key": "rations",
		"stock_delta": 15,
		"bonus_stock_key": "water",
		"bonus_stock_delta": 6,
		"prestige_reward": 4.0,
		"morale_reward": 4.0,
		"icon": "truck",
	},
	{
		"id": "haul_dock_to_b147",
		"title": "Chở Dầu DO & Phụ Tùng Kỹ Thuật: Quân Cảng -> Lữ Đoàn HQĐB 147",
		"short_title": "Quân Cảng -> Bãi Xe HQĐB 147",
		"cargo_label": "Phuy dầu DO & Phụ tùng kỹ thuật",
		"pickup_name": "Sân Kỹ Thuật Quân Cảng (Khu B)",
		"pickup_pos": Vector3(259.0, 2.85, -2.0),
		"dropoff_name": "Bãi Xe Lữ Đoàn HQĐB 147",
		"dropoff_pos": Vector3(212.0, 2.48, -212.0),
		"radius": 12.0,
		"stock_key": "fuel",
		"stock_delta": 15,
		"bonus_stock_key": "building_mat",
		"bonus_stock_delta": 6,
		"prestige_reward": 5.0,
		"morale_reward": 3.0,
		"icon": "fuel",
	},
	{
		"id": "haul_wh_to_clinic",
		"title": "Cấp Phát Thuốc Men & Vật Tư Y Tế: Kho Hậu Cần -> Trạm Y Tế",
		"short_title": "Kho Hậu Cần -> Bệnh Xá Quân Dân Y",
		"cargo_label": "Thuốc men & Vật tư y tế quân dân",
		"pickup_name": "Kho Hậu Cần Trường Sa",
		"pickup_pos": Vector3(44.8, 2.52, -124.0),
		"dropoff_name": "Sân Cấp Cứu Trạm Y Tế Quân Dân Y",
		"dropoff_pos": Vector3(-124.0, 2.52, -158.8),
		"radius": 12.0,
		"stock_key": "med_supplies",
		"stock_delta": 15,
		"bonus_stock_key": "",
		"bonus_stock_delta": 0,
		"prestige_reward": 4.0,
		"morale_reward": 5.0,
		"icon": "clinic",
	},
	{
		"id": "haul_wh_to_school",
		"title": "Chở Sách Vở & Thiết Bị: Kho Hậu Cần -> Trường Tiểu - Trung Học",
		"short_title": "Kho Hậu Cần -> Trường Tiểu - THCS",
		"cargo_label": "Sách giáo khoa & Thiết bị học tập",
		"pickup_name": "Kho Hậu Cần Trường Sa",
		"pickup_pos": Vector3(44.8, 2.52, -124.0),
		"dropoff_name": "Cổng Trường Tiểu - Trung Học Trường Sa",
		"dropoff_pos": Vector3(-142.0, 2.52, -224.0),
		"radius": 12.0,
		"stock_key": "school_culture",
		"stock_delta": 15,
		"bonus_stock_key": "",
		"bonus_stock_delta": 0,
		"prestige_reward": 4.0,
		"morale_reward": 6.0,
		"icon": "school",
	},
	{
		"id": "haul_wh_to_cultural",
		"title": "Chở Vật Tư & Ấn Phẩm: Kho Hậu Cần -> Nhà Văn Hóa Trường Sa",
		"short_title": "Kho Hậu Cần -> Nhà Văn Hóa",
		"cargo_label": "Vật tư xây dựng & Ấn phẩm văn hóa",
		"pickup_name": "Kho Hậu Cần Trường Sa",
		"pickup_pos": Vector3(44.8, 2.52, -124.0),
		"dropoff_name": "Đường Mới Nhà Văn Hóa Trường Sa",
		"dropoff_pos": Vector3(-206.5, 2.52, -216.0),
		"radius": 12.0,
		"stock_key": "building_mat",
		"stock_delta": 15,
		"bonus_stock_key": "school_culture",
		"bonus_stock_delta": 6,
		"prestige_reward": 4.0,
		"morale_reward": 5.0,
		"icon": "book",
	},
	{
		"id": "haul_airlift_to_wh",
		"title": "Tiếp Nhận Hàng Cầu Hàng Không C-295M -> Kho Hậu Cần",
		"short_title": "Sân Đỗ C-295M -> Kho Hậu Cần",
		"cargo_label": "Kiện hàng tiếp tế đường không C-295M",
		"pickup_name": "Sân Đỗ C-295M · Nhà Ga Hàng Không",
		"pickup_pos": Vector3(88.0, 2.585, -280.8),
		"dropoff_name": "Kho Hậu Cần Trường Sa",
		"dropoff_pos": Vector3(44.8, 2.52, -124.0),
		"radius": 12.0,
		"stock_key": "water",
		"stock_delta": 15,
		"bonus_stock_key": "med_supplies",
		"bonus_stock_delta": 6,
		"prestige_reward": 5.0,
		"morale_reward": 5.0,
		"icon": "plane",
	},
]

const STOCK_LABELS_VI: Dictionary = {
	"rations": "Lương thực",
	"water": "Nước ngọt RO",
	"fuel": "Dầu DO",
	"med_supplies": "Quân y",
	"building_mat": "Vật tư XD",
	"school_culture": "Giáo dục - VH",
}

const ROUTINE_DOSSIER_TEMPLATES: Array[Dictionary] = [
	{
		"kind": "logistics_dispatch",
		"category": "logistics",
		"icon": "truck",
		"badge": "THƯỜNG KỲ · HẬU CẦN",
		"title": "Lệnh Điều Xe KamAZ-65224 Vận Chuyển Hàng Hậu Cần",
		"sender": "Ban Hậu Cần - Kỹ Thuật Đảo Trường Sa",
		"summary": "Đề nghị Thủ Trưởng Quốc Thông phê duyệt điều động xe vận tải KamAZ-65224 thực hiện chuyến hàng tiếp tế giữa Kho Hậu Cần và các phân khu trên đảo.",
		"approve_label": "Cấp Lệnh Chạy Xe",
		"defer_label": "Để Sau",
	},
	{
		"kind": "lock_ice_fuel",
		"category": "fishing_lock",
		"icon": "fuel",
		"badge": "THƯỜNG KỲ · ÂU TÀU",
		"title": "Duyệt Hạn Mức Đá Lạnh & Dầu Diesel Cho Ngư Dân",
		"sender": "Ban Quản Lý Âu Tàu Trường Sa",
		"summary": "Đề nghị ký duyệt xuất cấp miễn phí nước ngọt, đá cây và dầu DO giá đất liền cho 4 tàu cá ngư dân chuẩn bị vươn khơi đánh bắt dài ngày.",
		"approve_label": "Duyệt Cấp Đá & Dầu",
		"defer_label": "Để Sau",
	},
	{
		"kind": "berth_clearance",
		"category": "berth",
		"icon": "fish",
		"badge": "THƯỜNG KỲ · CẢNG VỤ",
		"title": "Phê Duyệt Cầu Bến Tránh Trú Gió Cho Tàu Cá",
		"sender": "Trạm Kiểm Soát Biên Phòng & Âu Tàu",
		"summary": "Đề nghị cấp phép ưu tiên cầu bến tránh trú gió mùa tại Âu Tàu Tây Nam và mở kênh vô tuyến hướng dẫn luồng lạch cho đội tàu cá ngoài khơi.",
		"approve_label": "Duyệt Mở Cầu Bến",
		"defer_label": "Để Sau",
	},
	{
		"kind": "b147_drill_recon",
		"category": "defense",
		"icon": "radar",
		"badge": "THƯỜNG KỲ · TÁC CHIẾN",
		"title": "Kế Hoạch Huấn Luyện HQĐB 147 & Quét Radar Tầm Xa",
		"sender": "Tham Mưu Trưởng · Lữ Đoàn HQĐB 147",
		"summary": "Đề nghị phê duyệt tăng cường quét Radar tầm xa 3.1km kết hợp trực bay trinh sát CASA-212 và diễn tập cơ động Lữ đoàn HQĐB 147.",
		"approve_label": "Duyệt Kế Hoạch",
		"defer_label": "Để Sau",
	},
	{
		"kind": "clinic_outreach",
		"category": "clinic",
		"icon": "clinic",
		"badge": "THƯỜNG KỲ · QUÂN DÂN Y",
		"title": "Kế Hoạch Khám Bệnh & Phát Thuốc Lưu Động Thị Trấn",
		"sender": "Bác sĩ Phước · Trạm Y Tế Quân Dân Y",
		"summary": "Đề nghị phê duyệt tổ quân y lưu động khám sức khỏe định kỳ cho bà con 11 hộ dân Thị trấn, ngư dân Âu Tàu và học sinh Trường Tiểu - Trung Học.",
		"approve_label": "Duyệt Khám Lưu Động",
		"defer_label": "Để Sau",
	},
	{
		"kind": "infra_maintenance",
		"category": "infra",
		"icon": "lighthouse",
		"badge": "THƯỜNG KỲ · KỸ THUẬT",
		"title": "Bảo Dưỡng Điện Mặt Trời, Lọc Nước RO & Hải Đăng 30m",
		"sender": "Tổ Kỹ Thuật Điện - Nước & Hải Đăng Trường Sa",
		"summary": "Đề nghị phê duyệt lịch bảo dưỡng hệ thống pin mặt trời, màng lọc nước biển RO và trục quay thấu kính Fresnel Hải Đăng Trường Sa.",
		"approve_label": "Duyệt Bảo Dưỡng",
		"defer_label": "Để Sau",
	},
]

const GARRISON_ORDERS: Array[Dictionary] = [
	{
		"id": "combat_alert",
		"icon": "warning",
		"title": "Báo Động SSCĐ Toàn Đảo",
		"desc": "Hú còi báo động, S-400 & Bastion-P dựng thẳng 90° bật đèn đỏ, HQĐB 147 chạy vào công sự, BTR/Kamaz tăng tốc.",
		"duration": 48.0,
	},
	{
		"id": "flag_parade",
		"icon": "flag",
		"title": "Tập Hợp Chào Cờ / Duyệt Binh",
		"desc": "Toàn thể sĩ quan & chiến sĩ tập hợp đội hình chỉnh tề tại Quảng trường Cột Mốc Chủ Quyền.",
		"duration": 60.0,
	},
	{
		"id": "brigade_training",
		"icon": "soldier",
		"title": "Huấn Luyện Lữ Đoàn 147",
		"desc": "Vượt bãi vật cản, chạy vũ trang quanh đường băng 1.05km và diễn tập cơ động xe thiết giáp BTR-60PB.",
		"duration": 65.0,
	},
	{
		"id": "civic_outreach",
		"icon": "shield",
		"title": "Hành Quân Dân Vận",
		"desc": "Bộ đội tỏa sang Thị trấn, Vườn rau & Âu Tàu sửa lưới, tưới rau, giúp đỡ bà con và ngư dân.",
		"duration": 65.0,
	},
	{
		"id": "cultural_sports",
		"icon": "guitar",
		"title": "Giao Lưu Văn Nghệ / Thể Thao",
		"desc": "Ban ngày tổ chức Bóng chuyền 3v3 sôi nổi; buổi tối mở Đêm Nhạc Guitar tại Nhà Văn Hóa.",
		"duration": 65.0,
	},
]

var active_garrison_order: String = ""
var active_garrison_timer: float = 0.0

var civic_tasks: Array[Dictionary] = [
	{
		"id": "visit_dk1",
		"icon": "dk1",
		"title": "Thăm & Tặng Quà Chiến Sĩ Nhà Giàn DK1/15",
		"giver": "Đại úy Lê Văn Hùng (Nhà Giàn DK1/15)",
		"desc": "Bay trực thăng EC-225 hoặc chạy xuồng CQ-01 ra DK1/15 (1555, 1315) trò chuyện & trao quà đất liền cho 5 chiến sĩ.",
		"pos": Vector3(1555.0, 12.0, 1315.0),
		"reward": "+8 Uy tín · +8 QĐ",
		"status": "active",
	},
	{
		"id": "fishermen_lock",
		"icon": "fish",
		"title": "Thăm Hỏi & Hỗ Trợ Ngư Dân Âu Tàu",
		"giver": "Thuyền trưởng Huỳnh Văn Ba (Bình Định)",
		"desc": "Ghé Âu Tàu (-184, -124) kiểm tra nước ngọt, đá lạnh và động viên bà con ngư dân chuẩn bị vươn khơi.",
		"pos": Vector3(-184.0, 2.65, -124.0),
		"reward": "+4 Uy tín · +6 QĐ",
		"status": "active",
	},
	{
		"id": "inspect_defense",
		"icon": "radar",
		"title": "Kiểm Tra SSCĐ Trận Địa S-400 & Bastion-P",
		"giver": "Thiếu tá Nguyễn Quang Hùng (Tham mưu trưởng)",
		"desc": "Kiểm tra trực tiếp trận địa phòng không S-400 Tây Bắc (-221, -280) hoặc phát lệnh huấn luyện Lữ đoàn 147.",
		"pos": Vector3(-221.0, 2.52, -280.0),
		"reward": "+6 Uy tín · +3 QĐ",
		"status": "active",
	},
	{
		"id": "visit_school_clinic",
		"icon": "school",
		"title": "Thăm Trường Tiểu - Trung Học & Trạm Y Tế Quân Dân Y",
		"giver": "Cô giáo Nguyễn Minh Thư & Bác sĩ Phước",
		"desc": "Ghé thăm lớp học các em nhỏ Trường Tiểu - Trung Học Trường Sa (-142, -230) và kiểm tra thuốc men tại Trạm Y tế.",
		"pos": Vector3(-142.0, 2.65, -230.0),
		"reward": "+4 Uy tín · +6 QĐ",
		"status": "active",
	},
	{
		"id": "photo_coral_whale",
		"icon": "camera",
		"title": "Chụp Ảnh Kỳ Quan Bãi San Hô & Cá Voi Xanh",
		"giver": "Nhà báo Trần Thanh Tùng (Đoàn Công tác)",
		"desc": "Mở Máy Ảnh lưu lại khoảnh khắc Bãi San Hô Cạn (-1275, -1515) hoặc Cá Voi Xanh ngoài khơi.",
		"pos": Vector3(-1275.0, 0.0, -1515.0),
		"reward": "+6 Uy tín · +5 QĐ",
		"status": "active",
	},
	{
		"id": "explore_abyss_wreck",
		"icon": "submarine",
		"title": "Lặn Kilo 636 HQ-182 Thám Hiểm Xác Tàu Cổ -182m",
		"giver": "Tổ Trinh Sát Thủy Âm Kilo 636 HQ-182",
		"desc": "Trực tiếp lái tàu ngầm Kilo 636 HQ-182 tới Rãnh Đại Dương (2260, -182, -2500), lặn sâu bật đèn pha khám phá xác tàu cổ.",
		"pos": Vector3(2260.0, -182.0, -2500.0),
		"reward": "+9 Uy tín · +5 QĐ",
		"status": "active",
	},
]

# Registered live 3D world references
var _marine_base: MarineBaseAndDefense = null
var _living_ai: LivingIslandAI = null
var _island_traffic: IslandTraffic = null
var _ssn189: SSN189Submarine = null
var _surface_fleet: SurfaceFleet = null
var _casa212: Casa212Aviation = null
var _ec225: HelicopterEC225 = null
var _csb8002: Node = null
var _hq179: Node = null
var _hq179_boat: Node = null
var _dk1_heli: Node = null
var _c295_transport: Node = null
var _c295_aewc: Node = null
var _fleet_cmd_mgr: Node = null
var _c4isr_ref: Node = null
var _empty_wp_hq179: Array[Vector2] = []
var _empty_wp_csb8002: Array[Vector2] = []
var _empty_wp_kilo636: Array[Vector2] = []
var _empty_fleet_waypoints: Dictionary = {}
var _last_urgent_supply_day: int = -1

# --- Logistics 6-Route Hauling State Machine (IDLE -> TO_PICKUP -> TO_DROPOFF -> COMPLETE) ---
var _logistics_active_id: String = ""
var _logistics_stage: String = "IDLE"
var _logistics_cargo_loaded: bool = false
var logistics_completed_count: int = 0
var _logistics_completed_ids: Array[String] = []
var _logistics_mission_cursor: int = 0
var _logistics_last_completed_id: String = ""
var _cached_active_mission: Dictionary = {}
var _empty_logistics_dict: Dictionary = {}
var _cached_zone_result: Dictionary = {
	"can_load": false,
	"can_unload": false,
	"mission": {},
	"prompt": "",
	"button_label": "",
}
var _cached_load_prompt: String = ""
var _cached_unload_prompt: String = ""

# --- 2-Tier Official Approval Queue State (Tier 1 Live Urgent + Tier 2 Periodic Routine max 4) ---
var _routine_dossiers: Array[Dictionary] = []
var _routine_seq: int = 1
var _routine_template_cursor: int = 0
var _routine_spawn_timer: float = 0.0
var _approval_elapsed: float = 0.0
var _approval_poll_accum: float = 0.0
var _last_emitted_pending: int = -1
var _last_emitted_urgent: int = -1
var approvals_completed_count: int = 0
var _deferred_urgent_until: Dictionary = {}
var _deferred_urgent_tokens: Dictionary = {}


func _ready() -> void:
	_empty_fleet_waypoints = {
		"hq179": _empty_wp_hq179,
		"csb8002": _empty_wp_csb8002,
		"kilo636": _empty_wp_kilo636,
	}
	_cached_zone_result["mission"] = _empty_logistics_dict
	_seed_initial_routine_dossiers()
	call_deferred("_connect_life_event_signals")


func _connect_life_event_signals() -> void:
	if IslandLifeEvents != null and is_instance_valid(IslandLifeEvents):
		if IslandLifeEvents.has_signal("life_data_changed") and not IslandLifeEvents.is_connected("life_data_changed", _on_life_events_changed):
			IslandLifeEvents.connect("life_data_changed", _on_life_events_changed)
		if IslandLifeEvents.has_signal("medevac_stage_changed") and not IslandLifeEvents.is_connected("medevac_stage_changed", _on_life_events_stage_changed):
			IslandLifeEvents.connect("medevac_stage_changed", _on_life_events_stage_changed)
		if IslandLifeEvents.has_signal("storm_stage_changed") and not IslandLifeEvents.is_connected("storm_stage_changed", _on_life_events_stage_changed):
			IslandLifeEvents.connect("storm_stage_changed", _on_life_events_stage_changed)
	_sync_approval_counts_if_changed(true)


func _on_life_events_changed() -> void:
	_sync_approval_counts_if_changed(true)


func _on_life_events_stage_changed(_stage: int, _label: String) -> void:
	_sync_approval_counts_if_changed(true)


func _exit_tree() -> void:
	if _fleet_cmd_mgr != null and is_instance_valid(_fleet_cmd_mgr):
		if _fleet_cmd_mgr.has_signal("fleet_command_changed") and _fleet_cmd_mgr.is_connected("fleet_command_changed", _on_fleet_command_changed):
			_fleet_cmd_mgr.disconnect("fleet_command_changed", _on_fleet_command_changed)
	if IslandLifeEvents != null and is_instance_valid(IslandLifeEvents):
		if IslandLifeEvents.has_signal("life_data_changed") and IslandLifeEvents.is_connected("life_data_changed", _on_life_events_changed):
			IslandLifeEvents.disconnect("life_data_changed", _on_life_events_changed)
		if IslandLifeEvents.has_signal("medevac_stage_changed") and IslandLifeEvents.is_connected("medevac_stage_changed", _on_life_events_stage_changed):
			IslandLifeEvents.disconnect("medevac_stage_changed", _on_life_events_stage_changed)
		if IslandLifeEvents.has_signal("storm_stage_changed") and IslandLifeEvents.is_connected("storm_stage_changed", _on_life_events_stage_changed):
			IslandLifeEvents.disconnect("storm_stage_changed", _on_life_events_stage_changed)
	_fleet_cmd_mgr = null
	_c4isr_ref = null
	_empty_wp_hq179.clear()
	_empty_wp_csb8002.clear()
	_empty_wp_kilo636.clear()
	_empty_fleet_waypoints.clear()
	_logistics_completed_ids.clear()
	_cached_active_mission.clear()
	_cached_zone_result.clear()
	_empty_logistics_dict.clear()
	_routine_dossiers.clear()
	_deferred_urgent_until.clear()
	_deferred_urgent_tokens.clear()
	_marine_base = null
	_living_ai = null
	_island_traffic = null
	_ssn189 = null
	_surface_fleet = null
	_casa212 = null
	_ec225 = null
	_csb8002 = null
	_hq179 = null
	_hq179_boat = null
	_dk1_heli = null
	_c295_transport = null
	_c295_aewc = null


func register_fleet_command_manager(mgr: Node) -> void:
	if _fleet_cmd_mgr != null and is_instance_valid(_fleet_cmd_mgr) and _fleet_cmd_mgr != mgr:
		if _fleet_cmd_mgr.has_signal("fleet_command_changed") and _fleet_cmd_mgr.is_connected("fleet_command_changed", _on_fleet_command_changed):
			_fleet_cmd_mgr.disconnect("fleet_command_changed", _on_fleet_command_changed)
	_fleet_cmd_mgr = mgr
	if _fleet_cmd_mgr != null and is_instance_valid(_fleet_cmd_mgr):
		if _fleet_cmd_mgr.has_signal("fleet_command_changed") and not _fleet_cmd_mgr.is_connected("fleet_command_changed", _on_fleet_command_changed):
			_fleet_cmd_mgr.connect("fleet_command_changed", _on_fleet_command_changed)
	fleet_status_changed.emit()


func _on_fleet_command_changed() -> void:
	fleet_status_changed.emit()


func get_fleet_command_manager() -> Node:
	if _fleet_cmd_mgr != null and is_instance_valid(_fleet_cmd_mgr):
		return _fleet_cmd_mgr
	var tree := get_tree()
	if tree != null:
		var found := tree.get_first_node_in_group("fleet_command_manager")
		if found != null and is_instance_valid(found):
			register_fleet_command_manager(found)
			return _fleet_cmd_mgr
	return null


func command_fleet_formation(formation_id: String, anchor_xz: Vector2 = Vector2.INF) -> String:
	var mgr := get_fleet_command_manager()
	if mgr != null and mgr.has_method("command_formation"):
		return str(mgr.call("command_formation", formation_id, anchor_xz))
	return ""


func set_fleet_roe(roe_id: String) -> String:
	var mgr := get_fleet_command_manager()
	if mgr != null and mgr.has_method("set_roe"):
		return str(mgr.call("set_roe", roe_id))
	return ""


func add_fleet_ship_waypoint(ship_id: String, world_xz: Vector2, clear_existing: bool = false) -> bool:
	var mgr := get_fleet_command_manager()
	if mgr != null and mgr.has_method("add_ship_waypoint"):
		return bool(mgr.call("add_ship_waypoint", ship_id, world_xz, clear_existing))
	return false


func clear_fleet_ship_waypoints(ship_id: String) -> void:
	var mgr := get_fleet_command_manager()
	if mgr != null and mgr.has_method("clear_ship_waypoints"):
		mgr.call("clear_ship_waypoints", ship_id)


func clear_all_fleet_waypoints() -> void:
	var mgr := get_fleet_command_manager()
	if mgr != null and mgr.has_method("clear_all_waypoints"):
		mgr.call("clear_all_waypoints")


func command_fleet_waypoint(world_xz: Vector2, clear_existing: bool = false) -> void:
	var mgr := get_fleet_command_manager()
	if mgr != null and mgr.has_method("command_fleet_waypoint"):
		mgr.call("command_fleet_waypoint", world_xz, clear_existing)


func set_fleet_kilo_target_depth(depth_m: float) -> void:
	var mgr := get_fleet_command_manager()
	if mgr != null and mgr.has_method("set_kilo_target_depth"):
		mgr.call("set_kilo_target_depth", depth_m)


func command_fleet_heli(which: String) -> String:
	var mgr := get_fleet_command_manager()
	if mgr != null and mgr.has_method("command_launch_or_recall_heli"):
		return str(mgr.call("command_launch_or_recall_heli", which))
	return ""


func command_fleet_return_to_harbor() -> String:
	var mgr := get_fleet_command_manager()
	if mgr != null and mgr.has_method("command_fleet_return_to_harbor"):
		return str(mgr.call("command_fleet_return_to_harbor"))
	return ""


func get_fleet_command_state() -> Dictionary:
	var mgr := get_fleet_command_manager()
	if mgr != null and mgr.has_method("get_fleet_command_state"):
		var st_v: Variant = mgr.call("get_fleet_command_state")
		if st_v is Dictionary:
			return st_v as Dictionary
	return {
		"formation": "NONE",
		"formation_label": "Độc Lập",
		"roe": "PEACEFUL",
		"roe_label": "Hòa Bình",
		"kilo_target_depth": 0.0,
		"waypoints": _empty_fleet_waypoints,
		"progress_summary": "Biên đội sẵn sàng nhận lệnh",
	}


func register_dk1_resupply_heli(heli_node: Node) -> void:
	_dk1_heli = heli_node
	fleet_status_changed.emit()


func register_c295_aircraft(c295_transport: Node = null, c295_aewc: Node = null) -> void:
	_c295_transport = c295_transport
	_c295_aewc = c295_aewc
	fleet_status_changed.emit()


func register_hq179_vessel(hq179_node: Node, hq179_boat: Node = null) -> void:
	_hq179 = hq179_node
	_hq179_boat = hq179_boat
	fleet_status_changed.emit()


func register_world_units(
	marine_base: MarineBaseAndDefense,
	living_ai: LivingIslandAI,
	island_traffic: IslandTraffic,
	ssn189: SSN189Submarine,
	surface_fleet: SurfaceFleet,
	casa212: Casa212Aviation,
	ec225: HelicopterEC225,
	csb8002: Node = null
) -> void:
	_marine_base = marine_base
	_living_ai = living_ai
	_island_traffic = island_traffic
	_ssn189 = ssn189
	_surface_fleet = surface_fleet
	_casa212 = casa212
	_ec225 = ec225
	_csb8002 = csb8002


func _process(delta: float) -> void:
	if active_garrison_timer > 0.0:
		active_garrison_timer = maxf(0.0, active_garrison_timer - delta)
		if active_garrison_timer <= 0.0 and not active_garrison_order.is_empty():
			clear_garrison_order()

	# Zero-allocation steady-state timers for periodic routine dossiers & live urgent badge sync
	_approval_elapsed += delta
	var gameplay_live := (GameState == null) or (not GameState.title_screen_open and not GameState.cinematic_playing)
	if gameplay_live:
		if _routine_dossiers.size() < MAX_PENDING_ROUTINE_DOSSIERS:
			_routine_spawn_timer += delta
			if _routine_spawn_timer >= ROUTINE_DOSSIER_INTERVAL_SEC:
				_routine_spawn_timer = 0.0
				_spawn_next_routine_dossier(true)
		_approval_poll_accum += delta
		if _approval_poll_accum >= 1.0:
			_approval_poll_accum = 0.0
			_sync_approval_counts_if_changed(false)


func play_sonar_ping() -> void:
	if AudioManager != null:
		AudioManager.play_sonar_ping()


func play_alert_siren() -> void:
	if AudioManager != null:
		AudioManager.play_alert_siren()


func is_hq561_available_for_gifts() -> bool:
	if _surface_fleet != null and _surface_fleet.has_method("is_hq561_available_for_gifts"):
		return bool(_surface_fleet.call("is_hq561_available_for_gifts"))
	return false


# ==============================================================================
# 5 GARRISON ORDERS (IMMEDIATE 3D WORLD EFFECTS)
# ==============================================================================
func issue_garrison_order(order_id: String) -> String:
	var msg := ""
	match order_id:
		"combat_alert":
			active_garrison_order = "combat_alert"
			active_garrison_timer = 48.0
			if _marine_base != null:
				# Siren is played once via combat_alert_changed -> main_world -> AudioManager
				_marine_base.trigger_combat_alert(48.0, "Lệnh Thủ Trưởng")
			else:
				play_alert_siren()
			if _living_ai != null:
				_living_ai.set_garrison_order("combat_alert", 48.0)
			if _island_traffic != null:
				_island_traffic.set_speed_multiplier(1.65)
			GameState.add_prestige(2.0)
			msg = "[CHỈ HUY] BÁO ĐỘNG SSCĐ: Còi hú toàn đảo! S-400 & Bastion-P dựng thẳng 90°, HQĐB 147 cơ động vào công sự!"
		"flag_parade":
			active_garrison_order = "flag_parade"
			active_garrison_timer = 60.0
			if _living_ai != null:
				_living_ai.set_garrison_order("flag_parade", 60.0)
			if _island_traffic != null:
				_island_traffic.set_speed_multiplier(1.0)
			GameState.add_prestige(4.0)
			GameState.add_morale(3.0)
			GameState.set_gps_pin("Quảng Trường Chào Cờ", Vector3(0.0, 2.52, -130.0), "flag")
			msg = "[CHỈ HUY] LỆNH TẬP HỢP DUYỆT BINH: Toàn quân tập hợp đội hình tại Quảng trường Cột Mốc Chủ Quyền!"
		"brigade_training":
			active_garrison_order = "brigade_training"
			active_garrison_timer = 65.0
			if _living_ai != null:
				_living_ai.set_garrison_order("brigade_training", 65.0)
			if _island_traffic != null:
				_island_traffic.set_speed_multiplier(1.45)
			GameState.add_prestige(3.0)
			complete_civic_task("inspect_defense")
			msg = "[CHỈ HUY] HUẤN LUYỆN LỮ ĐOÀN 147: Chạy vũ trang 1.05km quanh đường băng, vượt vật cản & diễn tập BTR-60PB!"
		"civic_outreach":
			active_garrison_order = "civic_outreach"
			active_garrison_timer = 65.0
			if _living_ai != null:
				_living_ai.set_garrison_order("civic_outreach", 65.0)
			if _island_traffic != null:
				_island_traffic.set_speed_multiplier(1.0)
			GameState.add_morale(5.0)
			GameState.add_prestige(3.0)
			msg = "[DÂN VẬN] HÀNH QUÂN DÂN VẬN: Bộ đội tỏa sang Thị trấn, Vườn rau & Âu Tàu giúp dân, hỗ trợ ngư dân!"
		"cultural_sports":
			active_garrison_order = "cultural_sports"
			active_garrison_timer = 65.0
			if _living_ai != null:
				_living_ai.set_garrison_order("cultural_sports", 65.0)
			if _island_traffic != null:
				_island_traffic.set_speed_multiplier(1.0)
			GameState.add_morale(6.0)
			var is_day := GameState.time_of_day >= 6.0 and GameState.time_of_day < 18.0
			if is_day:
				if IslandLifeEvents != null:
					IslandLifeEvents.unlock_diary("d24")
				GameState.set_gps_pin("Sân Bóng Chuyền 3v3", Vector3(-240.0, 2.52, -203.0), "volleyball")
				msg = "[CHỈ HUY] GIAO LƯU THỂ THAO: Mở trận Bóng chuyền 3v3 sôi nổi tại Sân Bóng Chuyền Khu Văn Hóa Tây!"
			else:
				GameState.set_gps_pin("Nhà Văn Hóa · Đêm Guitar", Vector3(-219.0, 2.52, -212.6), "guitar")
				msg = "[CHỈ HUY] ĐÊM VĂN NGHỆ TRƯỜNG SA: Ban nhạc Guitar & quân dân hội tụ tại Nhà Văn Hóa!"
		_:
			return clear_garrison_order()

	garrison_order_changed.emit(active_garrison_order, get_garrison_order_label(active_garrison_order), active_garrison_timer)
	command_announced.emit(msg)
	return msg


func restore_garrison_order(order_id: String, time_left: float) -> void:
	if order_id.is_empty() or time_left <= 0.1:
		clear_garrison_order_silent()
		return
	active_garrison_order = order_id
	active_garrison_timer = time_left
	if _living_ai != null:
		_living_ai.set_garrison_order(order_id, time_left)
	if _island_traffic != null:
		var spd := 1.65 if order_id == "combat_alert" else (1.45 if order_id == "brigade_training" else 1.0)
		_island_traffic.set_speed_multiplier(spd)
	if order_id == "combat_alert" and _marine_base != null:
		_marine_base.trigger_combat_alert(time_left, "Khôi phục Save")
	garrison_order_changed.emit(active_garrison_order, get_garrison_order_label(active_garrison_order), active_garrison_timer)


func clear_garrison_order_silent() -> void:
	active_garrison_order = ""
	active_garrison_timer = 0.0
	if _living_ai != null:
		_living_ai.set_garrison_order("", 0.0)
	if _island_traffic != null:
		_island_traffic.set_speed_multiplier(1.0)
	garrison_order_changed.emit("", "Sinh hoạt 24h thường nhật", 0.0)


func clear_garrison_order() -> String:
	active_garrison_order = ""
	active_garrison_timer = 0.0
	if _living_ai != null:
		_living_ai.set_garrison_order("", 0.0)
	if _island_traffic != null:
		_island_traffic.set_speed_multiplier(1.0)
	garrison_order_changed.emit("", "Sinh hoạt 24h thường nhật", 0.0)
	var msg := "Toàn đảo trở về chế độ sinh hoạt & trực ban thường nhật 24h."
	command_announced.emit(msg)
	return msg


func get_garrison_order_label(order_id: String = "") -> String:
	var oid := active_garrison_order if order_id.is_empty() else order_id
	for o in GARRISON_ORDERS:
		if str(o["id"]) == oid:
			return str(o["title"])
	return "Sinh hoạt 24h thường nhật"


# ==============================================================================
# 5 AUTONOMOUS FLEET & AVIATION ORDERS
# ==============================================================================
func issue_fleet_order(unit_id: String, mission_id: String) -> String:
	var msg := ""
	match unit_id:
		"ssn189":
			if _ssn189 != null:
				match mission_id:
					"north_patrol":
						_ssn189.start_north_patrol()
						msg = "[HẠM ĐỘI] Kilo 636 HQ-182 Hà Nội: Thuyền phó kéo còi rời cảng đi tuần tra Tuyến Bắc & sẽ tự quay về neo Cầu Cảng 1!"
					"rescue":
						_ssn189.start_rescue_mission()
						GameState.add_morale(3.0)
						msg = "[CỨU HỘ] Kilo 636 HQ-182 Hà Nội: Xuất kích cứu hộ ngư dân ngoài khơi & tự quay về cầu cảng!"
					_:
						_ssn189.recall_to_berth()
						msg = "[HẠM ĐỘI] Kilo 636 HQ-182 Hà Nội: Đang thu hồi về neo Cầu Cảng 1 Quân Cảng Trường Sa."
		"hq015", "csb8002":
			if _csb8002 != null and is_instance_valid(_csb8002):
				match mission_id:
					"csb_heli_patrol", "heli_patrol", "csb_heli_rescue", "heli_rescue", "csb_heli_recall", "heli_recall", "csb_heli_toggle":
						msg = _dispatch_csb_heli_order(mission_id)
					"dk1", "dk1_patrol":
						_csb8002.call("start_autopilot_patrol", "dk1")
						GameState.add_prestige(2.0)
						msg = "[HẠM ĐỘI] CSB 8002 · DN-2000: Xuất kích hải trình tuần tra bảo vệ Nhà Giàn DK1/15 (1555, 1315)!"
					"rescue", "escort_fishermen":
						_csb8002.call("start_autopilot_patrol", "rescue")
						GameState.add_morale(3.0)
						msg = "[CỨU HỘ] CSB 8002 · DN-2000: Tăng tốc xuất kích cứu hộ & hộ tống ngư dân ngoài khơi (-480, 140)!"
					"patrol", "sinhton_patrol", "intercept":
						_csb8002.call("start_autopilot_patrol", "patrol")
						if mission_id == "intercept":
							GameState.add_prestige(2.0)
						msg = "[HẠM ĐỘI] CSB 8002 · DN-2000: Kéo còi rời Cầu Cảng 3 Đông xuất kích tuần tra Quần đảo Trường Sa!"
					"stop", "off":
						_csb8002.call("start_autopilot_patrol", "stop")
						msg = "[HẠM ĐỘI] CSB 8002 · DN-2000: Đã tắt chế độ Thuyền Phó Tự Lái."
					_:
						_csb8002.call("start_autopilot_patrol", "return")
						msg = "[HẠM ĐỘI] CSB 8002 · DN-2000: Đang quay về cập Cầu Cảng 3 Đông (236.5, 58.0)!"
			elif _ssn189 != null:
				match mission_id:
					"escort_fishermen", "rescue":
						_ssn189.start_rescue_mission()
						GameState.add_morale(3.0)
						msg = "[CỨU HỘ] Kilo 636 HQ-182 Hà Nội: Xuất kích hộ tống & cứu hộ ngư dân ngoài khơi Tây Nam!"
					"sinhton_patrol", "intercept", "patrol":
						_ssn189.start_north_patrol()
						if mission_id == "intercept":
							GameState.add_prestige(2.0)
						msg = "[HẠM ĐỘI] Kilo 636 HQ-182 Hà Nội: Xuất kích tuần tra bảo vệ vùng biển Quần đảo Trường Sa!"
					_:
						_ssn189.recall_to_berth()
						msg = "[HẠM ĐỘI] Kilo 636 HQ-182 Hà Nội: Quay về neo đậu tại Cầu Cảng 1 Quân Cảng Trường Sa."
		"csb_heli_patrol", "csb_heli_rescue", "csb_heli_recall", "csb_heli_toggle":
			msg = _dispatch_csb_heli_order(unit_id)
		"hq179", "ka27pl":
			if _hq179 != null and is_instance_valid(_hq179):
				var eff_mission := mission_id if unit_id == "hq179" else ("ka27_launch" if mission_id == "launch" else ("ka27_recall" if mission_id == "recall" else "ka27_toggle"))
				match eff_mission:
					"patrol":
						if _hq179.has_method("start_autopilot_patrol"):
							_hq179.call("start_autopilot_patrol")
						GameState.add_prestige(2.0)
						msg = "[KỲ HẠM HQ-179] HQ-179 Đinh Tiên Hoàng rời Cầu Cảng Kỳ Hạm xuất kích tuần tra Biển Đông (Poliment AESA 3.6 km)!"
					"return", "rth", "dock":
						if _hq179.has_method("command_return_to_harbor"):
							_hq179.call("command_return_to_harbor")
						msg = "[KỲ HẠM HQ-179] HQ-179 Đinh Tiên Hoàng đang cơ động quay về cập Cầu Cảng Kỳ Hạm (433, 65)!"
					"stop", "off", "manual":
						if _hq179.has_method("stop_autopilot"):
							_hq179.call("stop_autopilot")
						msg = "[KỲ HẠM HQ-179] Đã chuyển Kỳ Hạm HQ-179 về chế độ Lái Tay CODAG."
					"ka27_launch", "asw_sortie":
						var ka_l: Node = _hq179.call("get_ka27_heli") as Node if _hq179.has_method("get_ka27_heli") else null
						if ka_l != null and is_instance_valid(ka_l) and ka_l.has_method("command_launch_asw"):
							ka_l.call("command_launch_asw", Vector2.INF)
							play_sonar_ping()
							GameState.add_prestige(2.0)
							msg = "[KỲ HẠM HQ-179 · ASW] Lệnh xuất kích trực thăng đồng trục Ka-27PL săn ngầm!"
					"ka27_recall":
						var ka_r: Node = _hq179.call("get_ka27_heli") as Node if _hq179.has_method("get_ka27_heli") else null
						if ka_r != null and is_instance_valid(ka_r) and ka_r.has_method("command_return_and_stow"):
							ka_r.call("command_return_and_stow")
							msg = "[KỲ HẠM HQ-179 · ASW] Lệnh thu hồi trực thăng Ka-27PL hạ cánh về hầm đuôi tàu!"
					"ka27_toggle":
						if _hq179.has_method("command_toggle_ka27"):
							_hq179.call("command_toggle_ka27")
							play_sonar_ping()
							var ka_t: Node = _hq179.call("get_ka27_heli") as Node if _hq179.has_method("get_ka27_heli") else null
							var ka_lbl := str(ka_t.call("get_status_label")) if (ka_t != null and is_instance_valid(ka_t) and ka_t.has_method("get_status_label")) else "Đang vận hành"
							msg = "[KỲ HẠM HQ-179 · Ka-27PL] Trạng thái trực thăng săn ngầm: %s." % ka_lbl
					"boat_toggle":
						if _hq179.has_method("command_toggle_ship_boat"):
							_hq179.call("command_toggle_ship_boat")
					"reload":
						if _hq179.has_method("reload_all_weapons"):
							_hq179.call("reload_all_weapons", false)
					_:
						var h_tel: Dictionary = _hq179.call("get_vessel_telemetry_dict") as Dictionary if _hq179.has_method("get_vessel_telemetry_dict") else {}
						msg = "[KỲ HẠM HQ-179] Đinh Tiên Hoàng (Project 22350): %s · %.1f kt · Ka-27PL: %s · 48 ống VLS sẵn sàng!" % [
							str(h_tel.get("autopilot_label", "Lái Tay")),
							float(h_tel.get("speed_kts", 0.0)),
							str(h_tel.get("ka27_label", "Trong Hầm")),
						]
			else:
				msg = "[KỲ HẠM HQ-179] Kỳ Hạm HQ-179 Đinh Tiên Hoàng chưa sẵn sàng nhận lệnh."
		"hq377":
			# V4.0 Wave 2: Molniya 1241.8 Squadron (HQ-377, HQ-378) moored at Finger Piers 2 & 3; HQ-375 in Floating Drydock
			if mission_id == "dk1_patrol" and _ssn189 != null:
				_ssn189.start_north_patrol()
				msg = "[HẠM ĐỘI] Biên đội Molniya 377/378 trực chiến tại Cầu 2-3; Tàu Ngầm Kilo 636 HQ-182 xuất kích tuần tra thay thế!"
			else:
				msg = "[HẠM ĐỘI] Biên đội Molniya 1241.8 (HQ-377 Cầu 2 · HQ-378 Cầu 3 · HQ-375 Ụ Nổi) giữ vững trạng thái sẵn sàng chiến đấu!"
		"hq561":
			if _surface_fleet != null:
				_surface_fleet.call_hq561_urgent_supply()
				if _last_urgent_supply_day != GameState.day_count:
					_last_urgent_supply_day = GameState.day_count
					GameState.add_inventory("fresh_veg", 4)
					GameState.add_morale(5.0)
					msg = "[HẠM ĐỘI] Tàu HQ-571: Đã gọi chuyến tiếp tế khẩn cấp cập Cảng Đất Liền (+4 Rau xanh, +5 Quân dân)! Thủ Trưởng có thể nhận 4 kiện Quà Đất Liền tại Cảng hoặc Tab Dân Vận."
				else:
					msg = "[HẠM ĐỘI] Tàu HQ-571 đang triển khai chuyến tiếp tế khẩn cấp hôm nay về Cảng Đất Liền!"
		"casa212":
			if _casa212 != null:
				var launched_c212 := bool(_casa212.force_recon_sortie())
				if launched_c212:
					play_sonar_ping()
					msg = "[KHÔNG QUÂN] CASA-212: Cất cánh bay trinh sát Đường băng 09, quét Radar toàn bộ mục tiêu biển (60s)!"
				else:
					var storm_hold_c212 := (GameState != null and GameState.storm_factor > 0.60)
					if storm_hold_c212:
						msg = "[KHÔNG QUÂN] CASA-212: Đang tạm hoãn xuất kích do bão lớn (ATC Storm Hold)!"
					else:
						msg = "[KHÔNG QUÂN] CASA-212 hiện đang thực hiện hành trình bay trinh sát trên không!"
		"ec225":
			if _ec225 != null:
				_ec225.prepare_for_commander()
				GameState.set_gps_pin("Sân Đỗ Trực Thăng EC-225", Vector3(128.0, 2.7, -266.0), "helicopter")
				msg = "[KHÔNG QUÂN] Trực thăng EC-225: Khởi động cánh quạt sẵn sàng đón Thủ Trưởng tại Sân đỗ H (128, -266)!"
		"dk1_heli":
			if _dk1_heli != null and is_instance_valid(_dk1_heli) and _dk1_heli.has_method("trigger_supply_sortie_now"):
				var started := bool(_dk1_heli.call("trigger_supply_sortie_now"))
				if started:
					msg = "[KHÔNG QUÂN HẢI QUÂN] Lệnh xuất kích tiếp tế: Trực thăng VN-8618 đang khởi động cất cánh ra Nhà Giàn DK1/15!"
				else:
					var cur_status := str(_dk1_heli.call("get_status_label")) if _dk1_heli.has_method("get_status_label") else "Đang bay nhiệm vụ"
					msg = "[KHÔNG QUÂN HẢI QUÂN] Trực thăng VN-8618 hiện đang thực hiện chuyến bay tiếp tế DK1/15 (%s)!" % cur_status
			else:
				msg = "[KHÔNG QUÂN HẢI QUÂN] Trực thăng tiếp tế VN-8618 chưa sẵn sàng nhận lệnh."
		"c295m":
			if _c295_transport != null and is_instance_valid(_c295_transport) and _c295_transport.has_method("dispatch_supply_flight"):
				var c295_storm_hold := (GameState != null and GameState.storm_factor > 0.60)
				if not c295_storm_hold:
					var tree_m := get_tree()
					if tree_m != null:
						var atc_m := tree_m.get_first_node_in_group("airfield_atc_controller")
						if atc_m != null and str(atc_m.get("airspace_mode")) == AirfieldATCController.MODE_STORM_HOLD:
							c295_storm_hold = true
				match mission_id:
					"medevac_flight":
						var started_med := false
						if _c295_transport.has_method("dispatch_medevac_flight"):
							started_med = bool(_c295_transport.call("dispatch_medevac_flight", false))
						else:
							started_med = bool(_c295_transport.call("dispatch_supply_flight", true, false))
						if started_med:
							play_sonar_ping()
							if GameState != null:
								GameState.add_morale(3.0)
							msg = "[KHÔNG QUÂN] Vận tải C-295M (8901): Lệnh xuất kích chuyến bay cấp cứu MEDEVAC khẩn cấp!"
						elif c295_storm_hold:
							msg = "[KHÔNG QUÂN] Tạm hoãn cất cánh MEDEVAC C-295M (8901): Không phận đang TẠM HOÃN DO BÃO (STOP BAR ĐỎ)!"
						else:
							var cur_ph_m := str(_c295_transport.call("get_flight_phase")) if _c295_transport.has_method("get_flight_phase") else "Đang thực hiện nhiệm vụ"
							msg = "[KHÔNG QUÂN] C-295M (8901) hiện đang thực hiện nhiệm vụ bay (%s)!" % cur_ph_m
					_:
						var started_sup := bool(_c295_transport.call("dispatch_supply_flight", false, false))
						if started_sup:
							play_sonar_ping()
							if GameState != null:
								GameState.add_prestige(2.0)
							msg = "[KHÔNG QUÂN] Vận tải C-295M (8901): Lệnh xuất kích vận tải tiếp tế trên Đường băng 09/27!"
						elif c295_storm_hold:
							msg = "[KHÔNG QUÂN] Tạm hoãn cất cánh C-295M (8901): Không phận đang TẠM HOÃN DO BÃO (STOP BAR ĐỎ)!"
						else:
							var cur_ph_s := str(_c295_transport.call("get_flight_phase")) if _c295_transport.has_method("get_flight_phase") else "Đang thực hiện nhiệm vụ"
							msg = "[KHÔNG QUÂN] C-295M (8901) hiện đang thực hiện chuyến bay (%s)!" % cur_ph_s
			else:
				msg = "[KHÔNG QUÂN] Máy bay vận tải C-295M (8901) chưa sẵn sàng nhận lệnh."
		"c295_aewc":
			if _c295_aewc != null and is_instance_valid(_c295_aewc):
				var aewc_storm_hold := (GameState != null and GameState.storm_factor > 0.60)
				if not aewc_storm_hold:
					var tree_a := get_tree()
					if tree_a != null:
						var atc_a := tree_a.get_first_node_in_group("airfield_atc_controller")
						if atc_a != null and str(atc_a.get("airspace_mode")) == AirfieldATCController.MODE_STORM_HOLD:
							aewc_storm_hold = true
				match mission_id:
					"scramble":
						if _c295_aewc.has_method("scramble_aewc"):
							var launched := bool(_c295_aewc.call("scramble_aewc", false))
							if launched:
								play_sonar_ping()
								if GameState != null:
									GameState.add_prestige(2.0)
								msg = "[KHÔNG QUÂN · LINK-T] C-295 AEW&C (8904): Cất cánh cảnh giới radar tầm xa bảo vệ Trường Sa!"
							elif aewc_storm_hold:
								msg = "[KHÔNG QUÂN · LINK-T] Tạm hoãn xuất kích C-295 AEW&C (8904): Không phận đang TẠM HOÃN DO BÃO (STOP BAR ĐỎ)!"
							else:
								var cur_ph_a := str(_c295_aewc.call("get_flight_phase")) if _c295_aewc.has_method("get_flight_phase") else "Đang cơ động cảnh giới"
								msg = "[KHÔNG QUÂN · LINK-T] C-295 AEW&C (8904) hiện đang thực hiện nhiệm vụ (%s)!" % cur_ph_a
					"recall":
						if _c295_aewc.has_method("recall_to_base"):
							var recalled := bool(_c295_aewc.call("recall_to_base", false))
							if recalled:
								msg = "[KHÔNG QUÂN · LINK-T] C-295 AEW&C (8904): Đang quay về hạ cánh / thu hồi vào Nhà vòm S2 Trường Sa!"
							else:
								var cur_ph_r := str(_c295_aewc.call("get_flight_phase")) if _c295_aewc.has_method("get_flight_phase") else "Trực Chiến Sân Đỗ S2"
								msg = "[KHÔNG QUÂN · LINK-T] C-295 AEW&C (8904) hiện đã ở sân đỗ hoặc đang hạ cánh (%s)." % cur_ph_r
					_:
						msg = "[KHÔNG QUÂN · LINK-T] C-295 AEW&C (8904): Duy trì trạng thái trực chiến cảnh giới."
			else:
				msg = "[KHÔNG QUÂN · LINK-T] Máy bay cảnh báo sớm C-295 AEW&C (8904) chưa sẵn sàng nhận lệnh."

	fleet_status_changed.emit()
	if not msg.is_empty():
		command_announced.emit(msg)
	return msg


func _dispatch_csb_heli_order(order_id: String) -> String:
	if _csb8002 == null or not is_instance_valid(_csb8002) or not _csb8002.has_method("get_sar_heli"):
		return ""
	var heli: Node = _csb8002.call("get_sar_heli") as Node
	if heli == null or not is_instance_valid(heli):
		return ""
	match order_id:
		"csb_heli_patrol", "heli_patrol":
			heli.call("command_patrol")
			return "[KHÔNG QUÂN] Trực thăng SAR CSB 8002: Cất cánh bay tuần tra bảo vệ quanh tàu!"
		"csb_heli_rescue", "heli_rescue":
			heli.call("command_rescue")
			GameState.add_morale(2.0)
			return "[CỨU HỘ] Trực thăng SAR CSB 8002: Xuất kích cẩu cứu hộ khẩn cấp ngoài khơi!"
		"csb_heli_recall", "heli_recall":
			heli.call("command_recall")
			return "[KHÔNG QUÂN] Trực thăng SAR CSB 8002: Đang bay về hạ cánh lên sàn đáp đuôi tàu!"
		"csb_heli_toggle":
			var st := str(heli.call("get_state")) if heli.has_method("get_state") else "parked"
			var airborne := bool(heli.call("is_airborne")) if heli.has_method("is_airborne") else false
			if airborne or st == "spool_up":
				heli.call("command_recall")
				return "[KHÔNG QUÂN] Trực thăng SAR CSB 8002: Lệnh thu hồi về hạ cánh sàn đáp đuôi tàu!"
			else:
				heli.call("command_patrol")
				return "[KHÔNG QUÂN] Trực thăng SAR CSB 8002: Khởi động cánh quạt cất cánh tuần tra quanh tàu!"
	return ""


func get_fleet_snapshot() -> Dictionary:
	var fleet_pos := _surface_fleet.get_fleet_world_positions() if _surface_fleet != null else {}
	var sub_tel := _ssn189.get_sub_telemetry_dict() if _ssn189 != null else {}
	var csb_pos: Vector2 = fleet_pos.get("csb8002", Vector2(236.5, 58.0))
	var csb_heading: int = 180
	var csb_state: String = "Neo Cầu Cảng 3"
	var csb_mode: String = str(fleet_pos.get("csb8002_mode", "standby"))
	var csb_knots: float = 0.0
	var csb_heli_pos: Vector3 = Vector3(236.5, 4.65, 28.5)
	var csb_heli_airborne: bool = false
	var csb_heli_state: String = "parked"
	var csb_heli_status: String = "Đậu Sàn Đáp"

	if _csb8002 != null and is_instance_valid(_csb8002):
		if _csb8002 is Node3D:
			var gp := (_csb8002 as Node3D).global_position
			csb_pos = Vector2(gp.x, gp.z)
		if _csb8002.has_method("get_vessel_telemetry_dict"):
			var csb_tel_v: Variant = _csb8002.call("get_vessel_telemetry_dict")
			if csb_tel_v is Dictionary:
				var csb_tel := csb_tel_v as Dictionary
				var wp_v: Variant = csb_tel.get("world_pos")
				if wp_v is Vector2:
					csb_pos = wp_v as Vector2
				csb_heading = int(csb_tel.get("heading", 180))
				csb_state = str(csb_tel.get("mission_label", "Neo Cầu Cảng 3"))
				csb_knots = float(csb_tel.get("knots", 0.0))
				var ap_m := str(csb_tel.get("autopilot_mode", ""))
				csb_mode = ap_m if not ap_m.is_empty() else ("moored" if bool(csb_tel.get("moored", true)) else "manual")
				csb_heli_airborne = bool(csb_tel.get("heli_airborne", false))
				csb_heli_state = str(csb_tel.get("heli_state", "parked"))
				csb_heli_status = str(csb_tel.get("heli_status", "Đậu Sàn Đáp"))
		if _csb8002.has_method("get_sar_heli"):
			var heli: Node = _csb8002.call("get_sar_heli") as Node
			if heli != null and is_instance_valid(heli) and heli is Node3D:
				csb_heli_pos = (heli as Node3D).global_position
				if heli.has_method("is_airborne"):
					csb_heli_airborne = bool(heli.call("is_airborne"))
				if heli.has_method("get_state"):
					csb_heli_state = str(heli.call("get_state"))
				if heli.has_method("get_status_label"):
					csb_heli_status = str(heli.call("get_status_label"))

	var dk1_heli_pos: Vector3 = Vector3(156.0, 2.66, -266.0)
	var dk1_heli_phase: String = "parked_island"
	var dk1_heli_status: String = "Đậu Sân Đỗ Tiếp Tế"
	var dk1_heli_airborne: bool = false
	var dk1_heli_supplies_delivered: int = 0
	if _dk1_heli != null and is_instance_valid(_dk1_heli):
		if _dk1_heli is Node3D:
			dk1_heli_pos = (_dk1_heli as Node3D).global_position
		if _dk1_heli.has_method("get_phase"):
			dk1_heli_phase = str(_dk1_heli.call("get_phase"))
		if _dk1_heli.has_method("get_status_label"):
			dk1_heli_status = str(_dk1_heli.call("get_status_label"))
		if _dk1_heli.has_method("is_airborne"):
			dk1_heli_airborne = bool(_dk1_heli.call("is_airborne"))
		if _dk1_heli.has_method("get_deliveries_count"):
			dk1_heli_supplies_delivered = int(_dk1_heli.call("get_deliveries_count"))

	var c295m_pos: Vector3 = Vector3(90.0, 2.585, -296.0)
	var c295m_phase: String = "Đậu Sân Đỗ S1"
	var c295m_airborne: bool = false
	var c295m_knots: float = 0.0
	if _c295_transport != null and is_instance_valid(_c295_transport):
		if _c295_transport.has_method("get_aircraft_world_pos"):
			var mp_v: Variant = _c295_transport.call("get_aircraft_world_pos")
			if mp_v is Vector3:
				c295m_pos = mp_v as Vector3
		elif _c295_transport is Node3D:
			c295m_pos = (_c295_transport as Node3D).global_position
		if _c295_transport.has_method("get_flight_phase"):
			c295m_phase = str(_c295_transport.call("get_flight_phase"))
		if _c295_transport.has_method("is_airborne"):
			c295m_airborne = bool(_c295_transport.call("is_airborne"))
		if _c295_transport.has_method("get_airspeed_knots"):
			c295m_knots = float(_c295_transport.call("get_airspeed_knots"))

	var c295_aewc_pos: Vector3 = Vector3(142.0, 2.585, -296.0)
	var c295_aewc_phase: String = "Trực Chiến Sân Đỗ S2"
	var c295_aewc_airborne: bool = false
	var c295_aewc_on_station: bool = false
	var c295_aewc_knots: float = 0.0
	if _c295_aewc != null and is_instance_valid(_c295_aewc):
		if _c295_aewc.has_method("get_aircraft_world_pos"):
			var ap_v: Variant = _c295_aewc.call("get_aircraft_world_pos")
			if ap_v is Vector3:
				c295_aewc_pos = ap_v as Vector3
		elif _c295_aewc is Node3D:
			c295_aewc_pos = (_c295_aewc as Node3D).global_position
		if _c295_aewc.has_method("get_flight_phase"):
			c295_aewc_phase = str(_c295_aewc.call("get_flight_phase"))
		if _c295_aewc.has_method("is_airborne"):
			c295_aewc_airborne = bool(_c295_aewc.call("is_airborne"))
		if _c295_aewc.has_method("is_on_station"):
			c295_aewc_on_station = bool(_c295_aewc.call("is_on_station"))
		if _c295_aewc.has_method("get_airspeed_knots"):
			c295_aewc_knots = float(_c295_aewc.call("get_airspeed_knots"))

	var hq179_pos: Vector2 = Vector2(433.0, 65.0)
	var hq179_heading: int = 180
	var hq179_knots: float = 0.0
	var hq179_mode: String = "manual"
	var hq179_state: String = "Neo Cầu Cảng HQ-179"
	var hq179_boat_state: String = "stowed_in_bay"
	var hq179_boat_label: String = "Trong Khoang"
	var ka27pl_pos: Vector3 = Vector3(433.0, 5.44, 105.5)
	var ka27pl_state: String = "hangar_stowed"
	var ka27pl_status: String = "Trong Hầm"
	var ka27pl_airborne: bool = false
	if _hq179 != null and is_instance_valid(_hq179):
		if _hq179 is Node3D:
			var hgp := (_hq179 as Node3D).global_position
			hq179_pos = Vector2(hgp.x, hgp.z)
		if _hq179.has_method("get_vessel_telemetry_dict"):
			var htel_v: Variant = _hq179.call("get_vessel_telemetry_dict")
			if htel_v is Dictionary:
				var htel := htel_v as Dictionary
				hq179_heading = int(roundf(float(htel.get("heading_deg", 180.0)))) % 360
				hq179_knots = float(htel.get("speed_kts", 0.0))
				hq179_mode = str(htel.get("autopilot_mode", "manual"))
				var at_berth := bool(htel.get("at_home_berth", true))
				hq179_state = "Neo Cầu Cảng HQ-179" if (at_berth and absf(hq179_knots) < 0.5 and hq179_mode == "manual") else str(htel.get("autopilot_label", "Cơ Động Biển Đông"))
				hq179_boat_state = str(htel.get("boat_state", "stowed_in_bay"))
				hq179_boat_label = str(htel.get("boat_label", "Trong Khoang"))
				ka27pl_state = str(htel.get("ka27_state", "hangar_stowed"))
				ka27pl_status = str(htel.get("ka27_label", "Trong Hầm"))
		if _hq179.has_method("get_ka27_heli"):
			var ka_n: Node = _hq179.call("get_ka27_heli") as Node
			if ka_n != null and is_instance_valid(ka_n):
				if ka_n is Node3D:
					ka27pl_pos = (ka_n as Node3D).global_position
				if ka_n.has_method("is_airborne"):
					ka27pl_airborne = bool(ka_n.call("is_airborne"))
				if ka_n.has_method("get_state"):
					ka27pl_state = str(ka_n.call("get_state"))
				if ka_n.has_method("get_status_label"):
					ka27pl_status = str(ka_n.call("get_status_label"))

	var fleet_formation: String = "NONE"
	var fleet_formation_label: String = "Độc Lập"
	var fleet_roe: String = "PEACEFUL"
	var fleet_roe_label: String = "Hòa Bình"
	var fleet_waypoints: Dictionary = _empty_fleet_waypoints
	var fleet_kilo_target_depth: float = 0.0
	var fleet_progress_summary: String = "Biên đội sẵn sàng nhận lệnh"
	var fcm: Node = get_fleet_command_manager()
	if fcm != null and fcm.has_method("get_fleet_command_state"):
		var fcs_v: Variant = fcm.call("get_fleet_command_state")
		if fcs_v is Dictionary:
			var fcs := fcs_v as Dictionary
			fleet_formation = str(fcs.get("formation", "NONE"))
			fleet_formation_label = str(fcs.get("formation_label", "Độc Lập"))
			fleet_roe = str(fcs.get("roe", "PEACEFUL"))
			fleet_roe_label = str(fcs.get("roe_label", "Hòa Bình"))
			var fwp_v: Variant = fcs.get("waypoints")
			if fwp_v is Dictionary:
				fleet_waypoints = fwp_v as Dictionary
			fleet_kilo_target_depth = float(fcs.get("kilo_target_depth", 0.0))
			fleet_progress_summary = str(fcs.get("progress_summary", "Biên đội sẵn sàng nhận lệnh"))

	return {
		"ssn189_status": str(sub_tel.get("mission_label", "Neo Cầu Cảng 1")),
		"ssn189_autopilot": bool(sub_tel.get("autopilot_active", false)),
		"hq179_pos": hq179_pos,
		"hq179_heading": hq179_heading,
		"hq179_knots": hq179_knots,
		"hq179_mode": hq179_mode,
		"hq179_state": hq179_state,
		"hq179_boat_state": hq179_boat_state,
		"hq179_boat_label": hq179_boat_label,
		"ka27pl_pos": ka27pl_pos,
		"ka27pl_state": ka27pl_state,
		"ka27pl_status": ka27pl_status,
		"ka27pl_airborne": ka27pl_airborne,
		"csb8002_mode": csb_mode,
		"csb8002_pos": csb_pos,
		"csb8002_heading": csb_heading,
		"csb8002_state": csb_state,
		"csb8002_knots": csb_knots,
		"csb_heli_pos": csb_heli_pos,
		"csb_heli_airborne": csb_heli_airborne,
		"csb_heli_state": csb_heli_state,
		"csb_heli_status": csb_heli_status,
		"hq377_pos": fleet_pos.get("hq377", Vector2(166.5, 52.0)),
		"hq378_pos": fleet_pos.get("hq378", Vector2(201.5, 52.0)),
		"hq375_pos": fleet_pos.get("hq375", Vector2(303.0, 58.0)),
		"hq561_status": _surface_fleet.get_hq561_status() if _surface_fleet != null else "Đang hải trình",
		"hq561_pos": fleet_pos.get("hq561", Vector2(-66.0, 760.0)),
		"casa212_phase": _casa212.get_flight_phase() if _casa212 != null else "Đậu sân đỗ",
		"casa212_pos": _casa212.get_aircraft_world_pos() if _casa212 != null else Vector3(16.0, 2.57, -294.0),
		"ec225_status": _ec225.get_status_label() if _ec225 != null else "Sẵn sàng tại Sân đỗ H",
		"ec225_pos": _ec225.global_position if _ec225 != null else Vector3(128.0, 2.66, -266.0),
		"dk1_heli_pos": dk1_heli_pos,
		"dk1_heli_phase": dk1_heli_phase,
		"dk1_heli_status": dk1_heli_status,
		"dk1_heli_airborne": dk1_heli_airborne,
		"dk1_heli_supplies_delivered": dk1_heli_supplies_delivered,
		"c295m_phase": c295m_phase,
		"c295m_pos": c295m_pos,
		"c295m_airborne": c295m_airborne,
		"c295m_knots": c295m_knots,
		"c295_aewc_phase": c295_aewc_phase,
		"c295_aewc_pos": c295_aewc_pos,
		"c295_aewc_airborne": c295_aewc_airborne,
		"c295_aewc_on_station": c295_aewc_on_station,
		"c295_aewc_knots": c295_aewc_knots,
		"alert_active": _marine_base != null and _marine_base.is_combat_alert_active(),
		"fleet_formation": fleet_formation,
		"fleet_formation_label": fleet_formation_label,
		"fleet_roe": fleet_roe,
		"fleet_roe_label": fleet_roe_label,
		"fleet_waypoints": fleet_waypoints,
		"fleet_kilo_target_depth": fleet_kilo_target_depth,
		"fleet_progress_summary": fleet_progress_summary,
	}


# ==============================================================================
# CIVIC REQUESTS & LIVING ISLAND TASKS (TAB 3)
# ==============================================================================
func pin_civic_task(task_id: String) -> void:
	for t in civic_tasks:
		if str(t["id"]) == task_id:
			t["status"] = "active"
			GameState.set_gps_pin(str(t["title"]), t["pos"] as Vector3, str(t["icon"]))
			command_announced.emit("[GPS] Đã ghim GPS dẫn đường tới: %s" % t["title"])
			civic_tasks_changed.emit()
			return


func dismiss_civic_task(task_id: String) -> void:
	for t in civic_tasks:
		if str(t["id"]) == task_id:
			t["status"] = "dismissed"
			if GameState.gps_active and GameState.gps_label == str(t["title"]):
				GameState.clear_gps_pin()
			civic_tasks_changed.emit()
			return


func complete_civic_task(task_id: String) -> bool:
	for t in civic_tasks:
		if str(t["id"]) == task_id:
			if str(t["status"]) == "done":
				return false
			t["status"] = "done"
			GameState.add_prestige(5.0)
			GameState.add_morale(5.0)
			if GameState.gps_active and GameState.gps_label == str(t["title"]):
				GameState.clear_gps_pin()
			command_announced.emit("[HOÀN THÀNH] Công tác: %s (%s)!" % [t["title"], t["reward"]])
			civic_tasks_changed.emit()
			return true
	return false


# ==============================================================================
# LOGISTICS WAREHOUSE 6-ROUTE KAMAZ-65224 HAULING SYSTEM (REQ #9)
# State machine: IDLE -> TO_PICKUP -> TO_DROPOFF -> COMPLETE
# ==============================================================================
func get_logistics_missions_catalog() -> Array[Dictionary]:
	return LOGISTICS_MISSIONS


func _find_logistics_mission_def(mission_id: String) -> Dictionary:
	for m: Dictionary in LOGISTICS_MISSIONS:
		if str(m["id"]) == mission_id:
			return m
	return {}


func _pick_recommended_logistics_mission_id() -> String:
	var best_id := str(LOGISTICS_MISSIONS[_logistics_mission_cursor % LOGISTICS_MISSIONS.size()]["id"])
	if GameState == null:
		_logistics_mission_cursor += 1
		return best_id
	var lowest_val := 101
	var found_lowest := false
	var n := LOGISTICS_MISSIONS.size()
	for offset in range(n):
		var idx := (_logistics_mission_cursor + offset) % n
		var m := LOGISTICS_MISSIONS[idx]
		var mid := str(m["id"])
		if mid == _logistics_last_completed_id and n > 1:
			continue
		var sk := str(m["stock_key"])
		var sval := GameState.get_warehouse_stock(sk)
		if not found_lowest or sval < lowest_val:
			lowest_val = sval
			best_id = mid
			found_lowest = true
	_logistics_mission_cursor = (_logistics_mission_cursor + 1) % n
	return best_id


func _rebuild_cached_active_mission() -> void:
	if _logistics_stage == "IDLE" or _logistics_active_id.is_empty():
		_cached_active_mission.clear()
		_cached_load_prompt = ""
		_cached_unload_prompt = ""
		return
	var m := _find_logistics_mission_def(_logistics_active_id)
	if m.is_empty():
		_logistics_active_id = ""
		_logistics_stage = "IDLE"
		_logistics_cargo_loaded = false
		_cached_active_mission.clear()
		_cached_load_prompt = ""
		_cached_unload_prompt = ""
		return
	var p_pos: Vector3 = m["pickup_pos"] as Vector3
	var d_pos: Vector3 = m["dropoff_pos"] as Vector3
	var is_pickup := (_logistics_stage == "TO_PICKUP")
	var cargo_lbl := str(m["cargo_label"])
	_cached_active_mission["id"] = str(m["id"])
	_cached_active_mission["title"] = str(m["title"])
	_cached_active_mission["short_title"] = str(m["short_title"])
	_cached_active_mission["cargo_label"] = cargo_lbl
	_cached_active_mission["stage"] = _logistics_stage
	_cached_active_mission["pickup_pos"] = p_pos
	_cached_active_mission["dropoff_pos"] = d_pos
	_cached_active_mission["target_pos"] = p_pos if is_pickup else d_pos
	_cached_active_mission["pickup_name"] = str(m["pickup_name"])
	_cached_active_mission["dropoff_name"] = str(m["dropoff_name"])
	_cached_active_mission["target_name"] = str(m["pickup_name"]) if is_pickup else str(m["dropoff_name"])
	_cached_active_mission["radius"] = float(m.get("radius", LOGISTICS_ZONE_RADIUS))
	_cached_active_mission["stock_key"] = str(m["stock_key"])
	_cached_active_mission["stock_delta"] = int(m.get("stock_delta", 15))
	_cached_active_mission["cargo_loaded"] = _logistics_cargo_loaded
	_cached_active_mission["icon"] = str(m.get("icon", "truck"))
	_cached_load_prompt = "[E] Xếp hàng lên KamAZ: %s" % cargo_lbl
	_cached_unload_prompt = "[E] Dỡ hàng bàn giao: %s" % cargo_lbl


func _clear_logistics_gps_if_ours() -> void:
	if GameState != null and GameState.gps_active:
		if GameState.gps_label.begins_with("[XẾP HÀNG]") or GameState.gps_label.begins_with("[DỠ HÀNG]"):
			GameState.clear_gps_pin()


func start_logistics_mission(mission_id: String = "") -> Dictionary:
	var target_id := mission_id.strip_edges()
	if target_id.is_empty():
		target_id = _pick_recommended_logistics_mission_id()
	var m := _find_logistics_mission_def(target_id)
	if m.is_empty():
		m = LOGISTICS_MISSIONS[0]
		target_id = str(m["id"])

	_logistics_active_id = target_id
	_logistics_stage = "TO_PICKUP"
	_logistics_cargo_loaded = false
	_rebuild_cached_active_mission()

	var pickup_name := str(m["pickup_name"])
	var pickup_pos: Vector3 = m["pickup_pos"] as Vector3
	if GameState != null:
		GameState.set_gps_pin("[XẾP HÀNG] %s" % pickup_name, pickup_pos, "truck")

	var state := get_active_logistics_mission()
	var msg := "[HẬU CẦN · KAMAZ] Nhận lệnh vận chuyển: %s. Lái xe KamAZ-65224 tới %s theo GPS để xếp hàng!" % [
		str(m["short_title"]),
		pickup_name,
	]
	logistics_mission_changed.emit(state)
	command_announced.emit(msg)
	var out := state.duplicate()
	out["ok"] = true
	out["mission"] = state
	out["toast"] = msg
	return out


func complete_logistics_pickup() -> Dictionary:
	if _logistics_stage != "TO_PICKUP" or _logistics_active_id.is_empty():
		return {
			"ok": false,
			"stage": _logistics_stage,
			"toast": "[HẬU CẦN] Hiện không có chuyến hàng nào đang chờ xếp lên xe KamAZ-65224.",
		}
	var m := _find_logistics_mission_def(_logistics_active_id)
	if m.is_empty():
		cancel_logistics_mission()
		return {"ok": false, "stage": "IDLE", "toast": "[HẬU CẦN] Không tìm thấy lộ trình vận chuyển hợp lệ."}

	_logistics_stage = "TO_DROPOFF"
	_logistics_cargo_loaded = true
	_rebuild_cached_active_mission()

	var dropoff_name := str(m["dropoff_name"])
	var dropoff_pos: Vector3 = m["dropoff_pos"] as Vector3
	var cargo_lbl := str(m["cargo_label"])
	if GameState != null:
		GameState.set_gps_pin("[DỠ HÀNG] %s" % dropoff_name, dropoff_pos, "warehouse")

	var state := get_active_logistics_mission()
	var msg := "[HẬU CẦN · XẾP HÀNG] Đã xếp '%s' lên thùng xe KamAZ-65224! Đưa hàng tới %s theo GPS." % [
		cargo_lbl,
		dropoff_name,
	]
	logistics_mission_changed.emit(state)
	command_announced.emit(msg)
	var out := state.duplicate()
	out["ok"] = true
	out["mission"] = state
	out["toast"] = msg
	return out


func complete_logistics_dropoff() -> Dictionary:
	if _logistics_stage != "TO_DROPOFF" or _logistics_active_id.is_empty():
		return {
			"ok": false,
			"stage": _logistics_stage,
			"toast": "[HẬU CẦN] Thùng xe KamAZ-65224 chưa có kiện hàng cần bàn giao.",
		}
	var m := _find_logistics_mission_def(_logistics_active_id)
	if m.is_empty():
		cancel_logistics_mission()
		return {"ok": false, "stage": "IDLE", "toast": "[HẬU CẦN] Không tìm thấy lộ trình vận chuyển hợp lệ."}

	var mid := str(m["id"])
	var cargo_lbl := str(m["cargo_label"])
	var dropoff_name := str(m["dropoff_name"])
	var stock_key := str(m["stock_key"])
	var stock_delta := int(m.get("stock_delta", 15))
	var bonus_key := str(m.get("bonus_stock_key", ""))
	var bonus_delta := int(m.get("bonus_stock_delta", 0))
	var p_rew := float(m.get("prestige_reward", 4.0))
	var m_rew := float(m.get("morale_reward", 4.0))

	var new_stock := 100
	if GameState != null:
		new_stock = GameState.add_warehouse_stock(stock_key, stock_delta)
		if not bonus_key.is_empty() and bonus_delta != 0:
			GameState.add_warehouse_stock(bonus_key, bonus_delta)
		if mid == "haul_wh_to_clinic":
			GameState.add_inventory("med_kits", 1)
		elif mid == "haul_port_to_wh":
			GameState.add_inventory("fresh_veg", 1)
		GameState.add_prestige(p_rew)
		GameState.add_morale(m_rew)

	logistics_completed_count += 1
	_logistics_last_completed_id = mid
	if not _logistics_completed_ids.has(mid):
		_logistics_completed_ids.append(mid)
	_clear_logistics_gps_if_ours()

	var stock_vi := str(STOCK_LABELS_VI.get(stock_key, stock_key))
	var msg := "[HẬU CẦN · HOÀN THÀNH] Đã bàn giao '%s' tại %s! Kho %s +%d%% (%d%%) · +%.0f Uy tín · +%.0f Quân Dân." % [
		cargo_lbl,
		dropoff_name,
		stock_vi,
		stock_delta,
		new_stock,
		p_rew,
		m_rew,
	]

	var complete_state: Dictionary = {
		"ok": true,
		"completed": true,
		"id": mid,
		"title": str(m["title"]),
		"short_title": str(m["short_title"]),
		"cargo_label": cargo_lbl,
		"stage": "COMPLETE",
		"pickup_pos": m["pickup_pos"] as Vector3,
		"dropoff_pos": m["dropoff_pos"] as Vector3,
		"target_pos": m["dropoff_pos"] as Vector3,
		"pickup_name": str(m["pickup_name"]),
		"dropoff_name": dropoff_name,
		"radius": float(m.get("radius", LOGISTICS_ZONE_RADIUS)),
		"stock_key": stock_key,
		"stock_delta": stock_delta,
		"stock_value": new_stock,
		"cargo_loaded": false,
		"prestige_delta": p_rew,
		"morale_delta": m_rew,
		"completed_count": logistics_completed_count,
		"toast": msg,
	}

	_logistics_active_id = ""
	_logistics_stage = "IDLE"
	_logistics_cargo_loaded = false
	_rebuild_cached_active_mission()

	logistics_mission_changed.emit(complete_state)
	command_announced.emit(msg)
	_sync_approval_counts_if_changed(true)
	return complete_state


func cancel_logistics_mission() -> void:
	if _logistics_stage == "IDLE" and _logistics_active_id.is_empty():
		return
	_clear_logistics_gps_if_ours()
	_logistics_active_id = ""
	_logistics_stage = "IDLE"
	_logistics_cargo_loaded = false
	_rebuild_cached_active_mission()
	logistics_mission_changed.emit({})
	command_announced.emit("[HẬU CẦN] Đã hủy chuyến vận chuyển KamAZ-65224 hiện tại.")


func get_active_logistics_mission() -> Dictionary:
	if _logistics_stage == "IDLE" or _logistics_active_id.is_empty() or _cached_active_mission.is_empty():
		return {}
	return _cached_active_mission.duplicate()


func check_truck_logistics_zone(truck_pos: Vector3) -> Dictionary:
	# Zero-allocation steady-state check (safe for per-frame or 4-10 Hz VehicleHUD polling!)
	if _logistics_stage == "IDLE" or _logistics_active_id.is_empty() or _cached_active_mission.is_empty():
		_cached_zone_result["can_load"] = false
		_cached_zone_result["can_unload"] = false
		_cached_zone_result["mission"] = _empty_logistics_dict
		_cached_zone_result["prompt"] = ""
		_cached_zone_result["button_label"] = ""
		return _cached_zone_result

	var tpos: Vector3 = _cached_active_mission["target_pos"] as Vector3
	var rad: float = float(_cached_active_mission["radius"])
	var dx := truck_pos.x - tpos.x
	var dz := truck_pos.z - tpos.z
	var dy := absf(truck_pos.y - tpos.y)
	var in_zone := (dx * dx + dz * dz <= rad * rad) and (dy <= 4.5)

	_cached_zone_result["mission"] = _cached_active_mission
	if in_zone and _logistics_stage == "TO_PICKUP":
		_cached_zone_result["can_load"] = true
		_cached_zone_result["can_unload"] = false
		_cached_zone_result["prompt"] = _cached_load_prompt
		_cached_zone_result["button_label"] = "Xếp Hàng"
	elif in_zone and _logistics_stage == "TO_DROPOFF":
		_cached_zone_result["can_load"] = false
		_cached_zone_result["can_unload"] = true
		_cached_zone_result["prompt"] = _cached_unload_prompt
		_cached_zone_result["button_label"] = "Dỡ Hàng"
	else:
		_cached_zone_result["can_load"] = false
		_cached_zone_result["can_unload"] = false
		_cached_zone_result["prompt"] = ""
		_cached_zone_result["button_label"] = ""
	return _cached_zone_result


func perform_truck_cargo_op(truck_pos: Vector3) -> Dictionary:
	var zone := check_truck_logistics_zone(truck_pos)
	if bool(zone.get("can_load", false)):
		return complete_logistics_pickup()
	if bool(zone.get("can_unload", false)):
		return complete_logistics_dropoff()
	if _logistics_stage == "IDLE" or _cached_active_mission.is_empty():
		var idle_msg := "[HẬU CẦN] Chưa có lệnh vận chuyển. Hãy mở Tablet -> Phê Duyệt để nhận chuyến hàng KamAZ-65224!"
		command_announced.emit(idle_msg)
		return {"ok": false, "toast": idle_msg}
	var tpos: Vector3 = _cached_active_mission["target_pos"] as Vector3
	var dist_m := Vector2(truck_pos.x - tpos.x, truck_pos.z - tpos.z).length()
	var tname := str(_cached_active_mission.get("target_name", "điểm tập kết"))
	var verb := "xếp hàng" if _logistics_stage == "TO_PICKUP" else "dỡ hàng"
	var far_msg := "[HẬU CẦN] Hãy lái xe KamAZ-65224 tới gần %s (còn %.0fm) để %s!" % [tname, dist_m, verb]
	command_announced.emit(far_msg)
	return {"ok": false, "distance_m": dist_m, "toast": far_msg}


# ==============================================================================
# 2-TIER OFFICIAL APPROVAL QUEUE (REQ #10)
# Tier 1: Live Urgent (always pinned at top, dynamically synthesized)
# Tier 2: Periodic Routine Official Dossiers (capped at MAX_PENDING_ROUTINE_DOSSIERS = 4)
# ==============================================================================
func _resolve_c4isr_network() -> Node:
	if _c4isr_ref != null and is_instance_valid(_c4isr_ref):
		return _c4isr_ref
	var tree := get_tree()
	if tree != null:
		var found := tree.get_first_node_in_group("airspace_c4isr_network")
		if found != null and is_instance_valid(found):
			_c4isr_ref = found
			return _c4isr_ref
	return null


func _is_urgent_deferred(urgent_id: String, token: String) -> bool:
	if not _deferred_urgent_until.has(urgent_id):
		return false
	var saved_tok := str(_deferred_urgent_tokens.get(urgent_id, ""))
	if saved_tok != token:
		return false
	return _approval_elapsed < float(_deferred_urgent_until[urgent_id])


func _is_offshore_rescue_pending() -> bool:
	if IslandLifeEvents == null or not is_instance_valid(IslandLifeEvents):
		return false
	for s: Dictionary in IslandLifeEvents.civic_situations:
		if str(s.get("id", "")) == "boat_rescue_choice":
			return not bool(s.get("done", false))
	return false


func _has_live_c4isr_urgent_packet() -> bool:
	var c4 := _resolve_c4isr_network()
	if c4 == null or not c4.has_method("get_latest_hq_packet"):
		return false
	var pkt_v: Variant = c4.call("get_latest_hq_packet")
	if not (pkt_v is Dictionary):
		return false
	var pkt := pkt_v as Dictionary
	if not bool(pkt.get("has_packet", false)) or bool(pkt.get("resolved", false)):
		return false
	if not str(pkt.get("assigned_action", "")).is_empty():
		return false
	var tid := str(pkt.get("track_id", ""))
	if tid.is_empty():
		return false
	if c4.has_method("is_track_active") and not bool(c4.call("is_track_active", tid)):
		return false
	var tok := str(pkt.get("packet_id", tid))
	return not _is_urgent_deferred("urgent_c4isr", tok)


func _compute_urgent_count_zero_alloc() -> int:
	var c := 0
	if IslandLifeEvents != null and is_instance_valid(IslandLifeEvents):
		if IslandLifeEvents.has_active_medevac():
			if not _deferred_urgent_until.has("urgent_medevac") or not _is_urgent_deferred("urgent_medevac", "%d_%d" % [IslandLifeEvents.medevac_case_index, IslandLifeEvents.medevac_completed_count]):
				c += 1
		if IslandLifeEvents.storm_stage == 1 or IslandLifeEvents.storm_stage == 2:
			if not IslandLifeEvents.storm_prep_boats:
				if not _deferred_urgent_until.has("urgent_storm_shelter_boats") or not _is_urgent_deferred("urgent_storm_shelter_boats", str(IslandLifeEvents.storm_completed_count)):
					c += 1
			if not IslandLifeEvents.storm_prep_roofs:
				if not _deferred_urgent_until.has("urgent_storm_brace_roofs") or not _is_urgent_deferred("urgent_storm_brace_roofs", str(IslandLifeEvents.storm_completed_count)):
					c += 1
			if not IslandLifeEvents.storm_prep_rescue:
				if not _deferred_urgent_until.has("urgent_storm_rescue_standby") or not _is_urgent_deferred("urgent_storm_rescue_standby", str(IslandLifeEvents.storm_completed_count)):
					c += 1
		if _is_offshore_rescue_pending():
			if not _deferred_urgent_until.has("urgent_offshore_rescue") or not _is_urgent_deferred("urgent_offshore_rescue", "qng918"):
				c += 1
	if _has_live_c4isr_urgent_packet():
		c += 1
	return c


func _sync_approval_counts_if_changed(force_emit: bool = false) -> void:
	var urgent := _compute_urgent_count_zero_alloc()
	var pending := urgent + _routine_dossiers.size()
	if force_emit or pending != _last_emitted_pending or urgent != _last_emitted_urgent:
		_last_emitted_pending = pending
		_last_emitted_urgent = urgent
		approvals_changed.emit(pending, urgent)


func get_approval_counts() -> Dictionary:
	var urgent := _compute_urgent_count_zero_alloc()
	var routine := _routine_dossiers.size()
	return {
		"pending": urgent + routine,
		"urgent": urgent,
		"routine": routine,
	}


func get_pending_approvals() -> Array[Dictionary]:
	var result: Array[Dictionary] = []

	# ---- TIER 1: LIVE URGENT (ALWAYS PINNED AT TOP) ----
	if IslandLifeEvents != null and is_instance_valid(IslandLifeEvents):
		# 1A. C-295M MEDEVAC Airlift
		if IslandLifeEvents.has_active_medevac():
			var med_tok := "%d_%d" % [IslandLifeEvents.medevac_case_index, IslandLifeEvents.medevac_completed_count]
			if not _is_urgent_deferred("urgent_medevac", med_tok):
				var patient := IslandLifeEvents.get_medevac_patient_label()
				result.append({
					"id": "urgent_medevac",
					"tier": 1,
					"urgent": true,
					"category": "medevac",
					"icon": "sos",
					"badge": "KHẨN CẤP · MEDEVAC",
					"title": "Duyệt Bay Cấp Cứu Đường Không C-295M",
					"sender": "Trạm Y Tế Quân Dân Y & Nhà Ga Hàng Không",
					"summary": "Bệnh nhân: %s. Đề nghị Thủ Trưởng Quốc Thông ký lệnh chuyển tuyến khẩn lên phi cơ C-295M 8901 bay về đất liền!" % patient,
					"approve_label": "Duyệt Bay MEDEVAC",
					"defer_label": "Tạm Hoãn",
					"actions": [
						{"id": "approve", "label": "Duyệt Bay MEDEVAC"},
					],
					"meta": {"token": med_tok, "patient": patient},
				})

	# 1B. C4ISR Airspace / Radar Alert Packet
	var c4 := _resolve_c4isr_network()
	if c4 != null and c4.has_method("get_latest_hq_packet"):
		var pkt_v: Variant = c4.call("get_latest_hq_packet")
		if pkt_v is Dictionary:
			var pkt := pkt_v as Dictionary
			var tid := str(pkt.get("track_id", ""))
			var has_pkt := (
				bool(pkt.get("has_packet", false))
				and not bool(pkt.get("resolved", false))
				and str(pkt.get("assigned_action", "")).is_empty()
				and not tid.is_empty()
				and (not c4.has_method("is_track_active") or bool(c4.call("is_track_active", tid)))
			)
			if has_pkt:
				var c4_tok := str(pkt.get("packet_id", tid))
				if not _is_urgent_deferred("urgent_c4isr", c4_tok):
					var cs := str(pkt.get("callsign", tid))
					var dom := str(pkt.get("domain", "AIR"))
					var ttype := str(pkt.get("type", ""))
					var det_by := str(pkt.get("detected_by", "RADAR ĐẢO"))
					var sum_vi := str(pkt.get("summary_vi", "Phát hiện mục tiêu lạ tiếp cận vùng trời/vùng biển Trường Sa."))
					var primary_act := "handoff_s400"
					var primary_lbl := "Bàn Giao S-400"
					var actions_arr: Array[Dictionary] = []
					if ttype == "CIVIL-UNID":
						primary_act = "verify_civil_atc"
						primary_lbl = "Xác Minh IFF (ATC)"
						actions_arr = [
							{"id": "verify_civil_atc", "label": "Xác Minh IFF (ATC)"},
							{"id": "scramble_aewc", "label": "Cất Cánh AEW&C"},
						]
					elif dom == "SEA":
						primary_act = "intercept_csb8002"
						primary_lbl = "Cử CSB 8002 Ngăn Chặn"
						actions_arr = [
							{"id": "intercept_csb8002", "label": "Cử CSB 8002 Ngăn Chặn"},
							{"id": "handoff_bastion", "label": "Bàn Giao Bastion-P"},
						]
					else:
						primary_act = "handoff_s400"
						primary_lbl = "Bàn Giao S-400"
						actions_arr = [
							{"id": "handoff_s400", "label": "Bàn Giao S-400"},
							{"id": "scramble_aewc", "label": "Cất Cánh AEW&C"},
						]
					result.append({
						"id": "urgent_c4isr",
						"tier": 1,
						"urgent": true,
						"category": "c4isr",
						"icon": "radar",
						"badge": "KHẨN CẤP · C4ISR",
						"title": "Báo Cáo Mục Tiêu: %s (%s)" % [cs, dom],
						"sender": "Hầm Cảnh Báo Sớm AEW&C (P5) · %s" % det_by,
						"summary": sum_vi,
						"approve_label": primary_lbl,
						"defer_label": "Tạm Hoãn",
						"actions": actions_arr,
						"meta": {
							"token": c4_tok,
							"track_id": tid,
							"domain": dom,
							"track_type": ttype,
							"default_action": primary_act,
						},
					})

	# 1C. Storm Preparedness Directives (Stage 1 & 2)
	if IslandLifeEvents != null and is_instance_valid(IslandLifeEvents):
		if IslandLifeEvents.storm_stage == 1 or IslandLifeEvents.storm_stage == 2:
			var st_tok := "%d" % IslandLifeEvents.storm_completed_count
			if not IslandLifeEvents.storm_prep_boats and not _is_urgent_deferred("urgent_storm_shelter_boats", st_tok):
				result.append({
					"id": "urgent_storm_shelter_boats",
					"tier": 1,
					"urgent": true,
					"category": "storm",
					"icon": "storm",
					"badge": "KHẨN CẤP · PHÒNG BÃO",
					"title": "Lệnh Gọi 4 Tàu Cá Vào Âu Tàu Tránh Bão",
					"sender": "Trạm Khí Tượng Thủy Văn Trường Sa",
					"summary": "Áp suất giảm nhanh, bão nhiệt đới tiến sát đảo! Đề nghị phát còi gọi toàn bộ tàu cá ngoài khơi vào Âu Tàu neo đậu an toàn.",
					"approve_label": "Gọi Tàu Vào Âu",
					"defer_label": "Tạm Hoãn",
					"actions": [{"id": "shelter_boats", "label": "Gọi Tàu Vào Âu"}],
					"meta": {"token": st_tok, "prep_id": "shelter_boats"},
				})
			if not IslandLifeEvents.storm_prep_roofs and not _is_urgent_deferred("urgent_storm_brace_roofs", st_tok):
				result.append({
					"id": "urgent_storm_brace_roofs",
					"tier": 1,
					"urgent": true,
					"category": "storm",
					"icon": "shield",
					"badge": "KHẨN CẤP · PHÒNG BÃO",
					"title": "Điều Lữ Đoàn HQĐB 147 Chằng Chống Nhà Dân",
					"sender": "Ban Chỉ Huy Phòng Chống Thiên Tai Đảo",
					"summary": "Đề nghị điều động chiến sĩ Lữ đoàn HQĐB 147 tỏa sang Thị trấn hỗ trợ bà con gia cố mái ngói và cửa sổ trước khi tâm bão đổ bộ.",
					"approve_label": "Điều HQĐB 147",
					"defer_label": "Tạm Hoãn",
					"actions": [{"id": "brace_roofs", "label": "Điều HQĐB 147"}],
					"meta": {"token": st_tok, "prep_id": "brace_roofs"},
				})
			if not IslandLifeEvents.storm_prep_rescue and not _is_urgent_deferred("urgent_storm_rescue_standby", st_tok):
				result.append({
					"id": "urgent_storm_rescue_standby",
					"tier": 1,
					"urgent": true,
					"category": "storm",
					"icon": "csb",
					"badge": "KHẨN CẤP · CỨU HỘ BÃO",
					"title": "Cử CSB 8002 & Trực Thăng SAR Ứng Trực Cứu Hộ",
					"sender": "Sở Chỉ Huy Cứu Hộ Hàng Hải Trường Sa",
					"summary": "Đề nghị phê duyệt lệnh xuất kích ứng trực cho tàu Cảnh sát biển CSB 8002 và trực thăng SAR sẵn sàng cứu nạn trong mưa bão.",
					"approve_label": "Cử CSB 8002 & SAR",
					"defer_label": "Tạm Hoãn",
					"actions": [{"id": "rescue_standby", "label": "Cử CSB 8002 & SAR"}],
					"meta": {"token": st_tok, "prep_id": "rescue_standby"},
				})

		# 1D. Fishing Vessel QNg-918 Offshore Distress Rescue
		if _is_offshore_rescue_pending() and not _is_urgent_deferred("urgent_offshore_rescue", "qng918"):
			result.append({
				"id": "urgent_offshore_rescue",
				"tier": 1,
				"urgent": true,
				"category": "rescue",
				"icon": "sos",
				"badge": "KHẨN CẤP · SOS NGƯ DÂN",
				"title": "Tín Hiệu SOS Tàu Cá QNg-918 Hỏng Máy Ngoài Khơi",
				"sender": "Đài Thông Tin Duyên Hải Trường Sa (-480, 140)",
				"summary": "Tàu cá QNg-918 báo hỏng trục chân vịt cách đảo về phía Tây Nam! Đề nghị Thủ Trưởng duyệt cử CSB 8002 & Trực thăng SAR đi cứu hộ ngay.",
				"approve_label": "Cử CSB 8002 Cứu Hộ",
				"defer_label": "Tạm Hoãn",
				"actions": [
					{"id": "fleet", "label": "Cử CSB 8002 Cứu Hộ"},
					{"id": "self", "label": "Ghim GPS Tự Lái Ra Cứu"},
				],
				"meta": {"token": "qng918", "pos": Vector3(-480.0, 0.0, 140.0)},
			})

	# ---- TIER 2: PERIODIC ROUTINE OFFICIAL DOSSIERS (CAPPED AT MAX 4) ----
	for rd: Dictionary in _routine_dossiers:
		result.append(rd.duplicate(true))

	return result


func approve_dossier(id: String, action: String = "approve") -> Dictionary:
	var clean_id := id.strip_edges()
	var clean_action := action.strip_edges().to_lower()
	if clean_action.is_empty():
		clean_action = "approve"

	# ---- TIER 1 LIVE URGENT HANDLERS ----
	if clean_id == "urgent_medevac":
		if IslandLifeEvents == null or not is_instance_valid(IslandLifeEvents):
			return _approval_result(false, clean_id, clean_action, 1, "[PHÊ DUYỆT] Hệ thống MEDEVAC chưa sẵn sàng.")
		_deferred_urgent_until.erase("urgent_medevac")
		var res := IslandLifeEvents.confirm_medevac_transfer("tablet")
		_sync_approval_counts_if_changed(true)
		return _approval_result(bool(res.get("ok", true)), clean_id, clean_action, 1, str(res.get("toast", "")))

	if clean_id == "urgent_c4isr":
		var c4 := _resolve_c4isr_network()
		if c4 == null or not c4.has_method("approve_hq_response"):
			return _approval_result(false, clean_id, clean_action, 1, "[PHÊ DUYỆT] Mạng C4ISR chưa sẵn sàng tiếp nhận lệnh.")
		var pkt_v: Variant = c4.call("get_latest_hq_packet") if c4.has_method("get_latest_hq_packet") else {}
		var pkt: Dictionary = pkt_v as Dictionary if pkt_v is Dictionary else {}
		var tid := str(pkt.get("track_id", ""))
		var mapped_act := clean_action
		if mapped_act == "approve":
			var ttype := str(pkt.get("type", ""))
			var dom := str(pkt.get("domain", "AIR"))
			if ttype == "CIVIL-UNID":
				mapped_act = "verify_civil_atc"
			elif dom == "SEA":
				mapped_act = "intercept_csb8002"
			else:
				mapped_act = "handoff_s400"
		_deferred_urgent_until.erase("urgent_c4isr")
		var c4_res_v: Variant = c4.call("approve_hq_response", tid, mapped_act, true)
		var c4_res: Dictionary = c4_res_v as Dictionary if c4_res_v is Dictionary else {}
		_sync_approval_counts_if_changed(true)
		return _approval_result(bool(c4_res.get("ok", false)), clean_id, mapped_act, 1, str(c4_res.get("toast", "")))

	if clean_id in ["urgent_storm_shelter_boats", "urgent_storm_brace_roofs", "urgent_storm_rescue_standby", "urgent_storm_prep"]:
		if IslandLifeEvents == null or not is_instance_valid(IslandLifeEvents):
			return _approval_result(false, clean_id, clean_action, 1, "[PHÊ DUYỆT] Hệ thống ứng phó bão chưa sẵn sàng.")
		var prep_id := ""
		if clean_id == "urgent_storm_shelter_boats":
			prep_id = "shelter_boats"
		elif clean_id == "urgent_storm_brace_roofs":
			prep_id = "brace_roofs"
		elif clean_id == "urgent_storm_rescue_standby":
			prep_id = "rescue_standby"
		elif clean_action in ["shelter_boats", "brace_roofs", "rescue_standby"]:
			prep_id = clean_action
		elif not IslandLifeEvents.storm_prep_boats:
			prep_id = "shelter_boats"
		elif not IslandLifeEvents.storm_prep_roofs:
			prep_id = "brace_roofs"
		else:
			prep_id = "rescue_standby"
		_deferred_urgent_until.erase(clean_id)
		var storm_msg := IslandLifeEvents.issue_storm_prep_action(prep_id)
		_sync_approval_counts_if_changed(true)
		return _approval_result(true, clean_id, prep_id, 1, storm_msg)

	if clean_id == "urgent_offshore_rescue":
		if IslandLifeEvents == null or not is_instance_valid(IslandLifeEvents):
			return _approval_result(false, clean_id, clean_action, 1, "[PHÊ DUYỆT] Hệ thống dân vận cứu hộ chưa sẵn sàng.")
		_deferred_urgent_until.erase("urgent_offshore_rescue")
		if clean_action == "self" or clean_action == "personal":
			if GameState != null:
				GameState.set_gps_pin("Cứu Hộ Tàu Cá QNg-918", Vector3(-480.0, 0.0, 140.0), "sos")
			var self_msg := "[CỨU HỘ] Đã ghim GPS tọa độ tàu cá QNg-918 (-480, 140)! Thủ Trưởng có thể trực tiếp lái CSB 8002 hoặc xuồng CQ-01 ra cứu."
			command_announced.emit(self_msg)
			_deferred_urgent_tokens["urgent_offshore_rescue"] = "qng918"
			_deferred_urgent_until["urgent_offshore_rescue"] = _approval_elapsed + URGENT_DEFER_COOLDOWN_SEC
			_sync_approval_counts_if_changed(true)
			return _approval_result(true, clean_id, "self", 1, self_msg)
		var r_msg := IslandLifeEvents.resolve_offshore_boat_rescue(true)
		_sync_approval_counts_if_changed(true)
		return _approval_result(true, clean_id, "fleet", 1, r_msg)

	# ---- TIER 2 ROUTINE DOSSIER HANDLERS ----
	var found_idx := -1
	for i in range(_routine_dossiers.size()):
		if str(_routine_dossiers[i].get("id", "")) == clean_id:
			found_idx = i
			break
	if found_idx < 0:
		return _approval_result(false, clean_id, clean_action, 2, "[PHÊ DUYỆT] Công văn đã được xử lý hoặc không còn hiệu lực.")

	var dossier: Dictionary = _routine_dossiers[found_idx]
	var meta: Dictionary = dossier.get("meta", {}) as Dictionary if dossier.get("meta") is Dictionary else {}
	var kind := str(meta.get("kind", dossier.get("category", "")))

	# Never overwrite an active KamAZ-65224 delivery that already has cargo loaded in TO_DROPOFF!
	if kind == "logistics_dispatch" and _logistics_stage == "TO_DROPOFF":
		var cur_drop_name := str(_cached_active_mission.get("dropoff_name", "điểm bàn giao"))
		var busy_msg := "[PHÊ DUYỆT · HẬU CẦN] Xe KamAZ-65224 đang chở hàng tới %s! Hãy hoàn tất dỡ hàng trước khi nhận lệnh điều vận mới." % cur_drop_name
		command_announced.emit(busy_msg)
		return _approval_result(false, clean_id, clean_action, 2, busy_msg)

	_routine_dossiers.remove_at(found_idx)
	approvals_completed_count += 1

	var toast_msg := ""
	var started_mission: Dictionary = {}

	match kind:
		"logistics_dispatch":
			var route_id := str(meta.get("route_id", ""))
			started_mission = start_logistics_mission(route_id)
			toast_msg = str(started_mission.get("toast", "[PHÊ DUYỆT] Đã ký lệnh điều xe KamAZ-65224 thực hiện chuyến hàng hậu cần!"))
		"lock_ice_fuel":
			if GameState != null:
				GameState.add_morale(4.0)
				GameState.add_prestige(3.0)
			if IslandLifeEvents != null and is_instance_valid(IslandLifeEvents):
				IslandLifeEvents.complete_civic_situation("ice_fuel_lock")
			toast_msg = "[PHÊ DUYỆT · ÂU TÀU] Thủ Trưởng Quốc Thông đã duyệt xuất cấp đá lạnh, nước ngọt và dầu DO cho ngư dân Âu Tàu! (+3 Uy tín · +4 Quân Dân)"
			command_announced.emit(toast_msg)
		"berth_clearance":
			if GameState != null:
				GameState.add_morale(3.0)
				GameState.add_prestige(3.0)
			toast_msg = "[PHÊ DUYỆT · CẢNG VỤ] Đã phê duyệt cầu bến tránh trú gió và mở kênh vô tuyến dẫn luồng Âu Tàu cho tàu cá! (+3 Uy tín · +3 Quân Dân)"
			command_announced.emit(toast_msg)
		"b147_drill_recon":
			if GameState != null:
				GameState.trigger_radar_long_scan(45.0)
				GameState.add_prestige(4.0)
			var casa_launched := false
			if _casa212 != null:
				casa_launched = bool(_casa212.force_recon_sortie())
				if casa_launched:
					play_sonar_ping()
			var b147_started := false
			if _living_ai != null and active_garrison_order.is_empty():
				issue_garrison_order("brigade_training")
				b147_started = true
			if casa_launched and b147_started:
				toast_msg = "[PHÊ DUYỆT · TÁC CHIẾN] Đã duyệt quét Radar tầm xa 3.1km, Lữ đoàn HQĐB 147 cơ động huấn luyện & xuất kích trinh sát CASA-212! (+4 Uy tín)"
			elif casa_launched:
				toast_msg = "[PHÊ DUYỆT · TÁC CHIẾN] Đã duyệt quét Radar tầm xa 3.1km & xuất kích trinh sát CASA-212 bảo vệ Trường Sa! (+4 Uy tín)"
			elif b147_started:
				toast_msg = "[PHÊ DUYỆT · TÁC CHIẾN] Đã duyệt quét Radar tầm xa 3.1km & Lữ đoàn HQĐB 147 cơ động huấn luyện (CASA-212 đang bận hoặc tạm hoãn do thời tiết)! (+4 Uy tín)"
			else:
				toast_msg = "[PHÊ DUYỆT · TÁC CHIẾN] Đã duyệt quét Radar tầm xa 3.1km (CASA-212 đang bận hoặc tạm hoãn do thời tiết)! (+4 Uy tín)"
			command_announced.emit(toast_msg)
		"clinic_outreach":
			if GameState != null:
				GameState.add_morale(5.0)
				GameState.add_prestige(3.0)
				GameState.add_inventory("med_kits", 1)
			if IslandLifeEvents != null and is_instance_valid(IslandLifeEvents):
				IslandLifeEvents.complete_civic_situation("fever_fisherman")
			toast_msg = "[PHÊ DUYỆT · QUÂN DÂN Y] Đã duyệt tổ quân y lưu động khám bệnh, phát thuốc cho bà con Thị trấn & Trường Tiểu - Trung Học! (+1 Túi y tế · +3 Uy tín · +5 Quân Dân)"
			command_announced.emit(toast_msg)
		"infra_maintenance":
			if GameState != null:
				GameState.add_prestige(4.0)
				GameState.add_morale(3.0)
				GameState.add_warehouse_stock("water", 8)
			if IslandLifeEvents != null and is_instance_valid(IslandLifeEvents):
				if not IslandLifeEvents.complete_civic_situation("solar_ro_check"):
					IslandLifeEvents.complete_civic_situation("lighthouse_check")
			toast_msg = "[PHÊ DUYỆT · KỸ THUẬT] Đã duyệt bảo dưỡng Trạm Điện Mặt Trời, lọc nước RO & thấu kính Hải Đăng 30m! (Nước RO +8% · +4 Uy tín · +3 Quân Dân)"
			command_announced.emit(toast_msg)
		_:
			if GameState != null:
				GameState.add_prestige(2.0)
				GameState.add_morale(2.0)
			toast_msg = "[PHÊ DUYỆT] Thủ Trưởng Quốc Thông đã ký duyệt công văn: %s (+2 Uy tín · +2 Quân Dân)." % str(dossier.get("title", clean_id))
			command_announced.emit(toast_msg)

	_sync_approval_counts_if_changed(true)
	var out := _approval_result(true, clean_id, clean_action, 2, toast_msg)
	if not started_mission.is_empty():
		out["mission"] = started_mission
	return out


func defer_dossier(id: String) -> Dictionary:
	var clean_id := id.strip_edges()

	# Tier 1 live urgent defer -> snooze temporarily for URGENT_DEFER_COOLDOWN_SEC unless event token changes
	if clean_id.begins_with("urgent_"):
		var tok := "default"
		if clean_id == "urgent_medevac" and IslandLifeEvents != null:
			tok = "%d_%d" % [IslandLifeEvents.medevac_case_index, IslandLifeEvents.medevac_completed_count]
		elif clean_id == "urgent_c4isr":
			var c4 := _resolve_c4isr_network()
			if c4 != null and c4.has_method("get_latest_hq_packet"):
				var pkt_v: Variant = c4.call("get_latest_hq_packet")
				if pkt_v is Dictionary:
					var pkt := pkt_v as Dictionary
					tok = str(pkt.get("packet_id", pkt.get("track_id", "c4isr")))
		elif clean_id.begins_with("urgent_storm_") and IslandLifeEvents != null:
			tok = "%d" % IslandLifeEvents.storm_completed_count
		elif clean_id == "urgent_offshore_rescue":
			tok = "qng918"
		_deferred_urgent_tokens[clean_id] = tok
		_deferred_urgent_until[clean_id] = _approval_elapsed + URGENT_DEFER_COOLDOWN_SEC
		var u_msg := "[PHÊ DUYỆT] Đã tạm hoãn báo cáo khẩn (sẽ nhắc lại sau 2 phút nếu chưa xử lý)."
		command_announced.emit(u_msg)
		_sync_approval_counts_if_changed(true)
		return _approval_result(true, clean_id, "defer", 1, u_msg)

	# Tier 2 routine defer -> dismiss cleanly from active queue so fresh dossiers can arrive
	for i in range(_routine_dossiers.size()):
		if str(_routine_dossiers[i].get("id", "")) == clean_id:
			var d_title := str(_routine_dossiers[i].get("title", clean_id))
			_routine_dossiers.remove_at(i)
			var r_msg := "[PHÊ DUYỆT] Đã tạm hoãn công văn: %s." % d_title
			command_announced.emit(r_msg)
			_sync_approval_counts_if_changed(true)
			return _approval_result(true, clean_id, "defer", 2, r_msg)

	return _approval_result(false, clean_id, "defer", 2, "[PHÊ DUYỆT] Không tìm thấy công văn cần tạm hoãn.")


func _approval_result(ok: bool, id: String, action: String, tier: int, toast: String) -> Dictionary:
	var counts := get_approval_counts()
	return {
		"ok": ok,
		"id": id,
		"action": action,
		"tier": tier,
		"toast": toast,
		"pending": int(counts["pending"]),
		"urgent": int(counts["urgent"]),
		"routine": int(counts["routine"]),
	}


func _seed_initial_routine_dossiers() -> void:
	_routine_dossiers.clear()
	_routine_seq = 1
	_routine_template_cursor = 0
	_routine_spawn_timer = 0.0
	# Seed 3 balanced initial routine dossiers (Logistics KamAZ dispatch + Fishing Lock + Readiness)
	_append_routine_dossier_by_template_idx(0)
	_append_routine_dossier_by_template_idx(1)
	_append_routine_dossier_by_template_idx(3)
	_routine_template_cursor = 2


func _has_routine_kind_pending(kind: String) -> bool:
	for rd: Dictionary in _routine_dossiers:
		var meta: Dictionary = rd.get("meta", {}) as Dictionary if rd.get("meta") is Dictionary else {}
		if str(meta.get("kind", "")) == kind:
			return true
	return false


func _append_routine_dossier_by_template_idx(tpl_idx: int) -> bool:
	if _routine_dossiers.size() >= MAX_PENDING_ROUTINE_DOSSIERS:
		return false
	var tpl: Dictionary = ROUTINE_DOSSIER_TEMPLATES[tpl_idx % ROUTINE_DOSSIER_TEMPLATES.size()]
	var kind := str(tpl["kind"])
	if _has_routine_kind_pending(kind):
		return false

	var did := "routine_%s_%03d" % [kind, _routine_seq]
	_routine_seq += 1

	var title_str := str(tpl["title"])
	var summary_str := str(tpl["summary"])
	var meta: Dictionary = {"kind": kind}

	if kind == "logistics_dispatch":
		var route_id := _pick_recommended_logistics_mission_id()
		var route_def := _find_logistics_mission_def(route_id)
		if not route_def.is_empty():
			meta["route_id"] = route_id
			title_str = "Lệnh Vận Chuyển KamAZ: %s" % str(route_def["short_title"])
			summary_str = "Đề nghị Thủ Trưởng Quốc Thông duyệt điều xe KamAZ-65224 chở '%s' từ %s -> %s." % [
				str(route_def["cargo_label"]),
				str(route_def["pickup_name"]),
				str(route_def["dropoff_name"]),
			]

	var approve_lbl := str(tpl["approve_label"])
	_routine_dossiers.append({
		"id": did,
		"tier": 2,
		"urgent": false,
		"category": str(tpl["category"]),
		"icon": str(tpl["icon"]),
		"badge": str(tpl["badge"]),
		"title": title_str,
		"sender": str(tpl["sender"]),
		"summary": summary_str,
		"approve_label": approve_lbl,
		"defer_label": str(tpl["defer_label"]),
		"actions": [{"id": "approve", "label": approve_lbl}],
		"meta": meta,
	})
	return true


func _spawn_next_routine_dossier(emit_signal: bool = true) -> bool:
	if _routine_dossiers.size() >= MAX_PENDING_ROUTINE_DOSSIERS:
		return false
	var n := ROUTINE_DOSSIER_TEMPLATES.size()
	for offset in range(n):
		var idx := (_routine_template_cursor + offset) % n
		if _append_routine_dossier_by_template_idx(idx):
			_routine_template_cursor = (idx + 1) % n
			if emit_signal:
				_sync_approval_counts_if_changed(true)
			return true
	return false


# ==============================================================================
# SERIALIZATION & NEW-GAME RESET (100% BACKWARD COMPATIBLE WITH OLDER SAVES)
# ==============================================================================
func reset_session_for_new_game() -> void:
	clear_garrison_order_silent()
	_last_urgent_supply_day = -1
	for t: Dictionary in civic_tasks:
		t["status"] = "active"
	_clear_logistics_gps_if_ours()
	_logistics_active_id = ""
	_logistics_stage = "IDLE"
	_logistics_cargo_loaded = false
	logistics_completed_count = 0
	_logistics_completed_ids.clear()
	_logistics_mission_cursor = 0
	_logistics_last_completed_id = ""
	_rebuild_cached_active_mission()

	approvals_completed_count = 0
	_deferred_urgent_until.clear()
	_deferred_urgent_tokens.clear()
	_approval_elapsed = 0.0
	_approval_poll_accum = 0.0
	_seed_initial_routine_dossiers()

	civic_tasks_changed.emit()
	logistics_mission_changed.emit({})
	_sync_approval_counts_if_changed(true)


func serialize_state() -> Dictionary:
	var cmd_done: Array[String] = []
	var cmd_dismissed: Array[String] = []
	for t: Dictionary in civic_tasks:
		var st_str := str(t.get("status", "active"))
		if st_str == "done":
			cmd_done.append(str(t.get("id", "")))
		elif st_str == "dismissed":
			cmd_dismissed.append(str(t.get("id", "")))

	return {
		"active_order": active_garrison_order,
		"active_order_timer": active_garrison_timer,
		"last_urgent_supply_day": _last_urgent_supply_day,
		"civic_done": cmd_done,
		"civic_dismissed": cmd_dismissed,
		"logistics": {
			"active_id": _logistics_active_id,
			"stage": _logistics_stage,
			"cargo_loaded": _logistics_cargo_loaded,
			"completed_count": logistics_completed_count,
			"completed_ids": _logistics_completed_ids.duplicate(),
			"cursor": _logistics_mission_cursor,
			"last_completed_id": _logistics_last_completed_id,
		},
		"approvals": {
			"routine_dossiers": _routine_dossiers.duplicate(true),
			"approved_count": approvals_completed_count,
			"routine_seq": _routine_seq,
			"template_cursor": _routine_template_cursor,
		},
	}


func deserialize_state(data: Dictionary) -> void:
	_deferred_urgent_until.clear()
	_deferred_urgent_tokens.clear()
	_approval_elapsed = 0.0
	_approval_poll_accum = 0.0

	if data.is_empty():
		for t: Dictionary in civic_tasks:
			t["status"] = "active"
		_last_urgent_supply_day = -1
		clear_garrison_order_silent()
		_logistics_active_id = ""
		_logistics_stage = "IDLE"
		_logistics_cargo_loaded = false
		logistics_completed_count = 0
		_logistics_completed_ids.clear()
		_logistics_mission_cursor = 0
		_logistics_last_completed_id = ""
		_rebuild_cached_active_mission()
		approvals_completed_count = 0
		_seed_initial_routine_dossiers()
		civic_tasks_changed.emit()
		logistics_mission_changed.emit({})
		_sync_approval_counts_if_changed(true)
		return

	# 1. Legacy & current civic tasks + garrison order
	var done_v: Variant = data.get("civic_done", [])
	var done_arr: Array = done_v as Array if done_v is Array else []
	var dis_v: Variant = data.get("civic_dismissed", [])
	var dismissed_arr: Array = dis_v as Array if dis_v is Array else []
	for t: Dictionary in civic_tasks:
		var tid := str(t.get("id", ""))
		if done_arr.has(tid):
			t["status"] = "done"
		elif dismissed_arr.has(tid):
			t["status"] = "dismissed"
		else:
			t["status"] = "active"
	var saved_ord := str(data.get("active_order", ""))
	var saved_timer := float(data.get("active_order_timer", 45.0 if not saved_ord.is_empty() else 0.0))
	_last_urgent_supply_day = int(data.get("last_urgent_supply_day", -1))
	restore_garrison_order(saved_ord, saved_timer)

	# 2. Logistics 6-route hauling state (gracefully defaults to IDLE on older saves!)
	_logistics_active_id = ""
	_logistics_stage = "IDLE"
	_logistics_cargo_loaded = false
	logistics_completed_count = 0
	_logistics_completed_ids.clear()
	_logistics_mission_cursor = 0
	_logistics_last_completed_id = ""
	var log_v: Variant = data.get("logistics")
	if log_v is Dictionary:
		var ld := log_v as Dictionary
		var aid := str(ld.get("active_id", ""))
		var stg := str(ld.get("stage", "IDLE"))
		if (stg == "TO_PICKUP" or stg == "TO_DROPOFF") and not _find_logistics_mission_def(aid).is_empty():
			_logistics_active_id = aid
			_logistics_stage = stg
			_logistics_cargo_loaded = (stg == "TO_DROPOFF") or bool(ld.get("cargo_loaded", false))
		logistics_completed_count = maxi(0, int(ld.get("completed_count", 0)))
		_logistics_mission_cursor = maxi(0, int(ld.get("cursor", 0)))
		_logistics_last_completed_id = str(ld.get("last_completed_id", ""))
		var cids_v: Variant = ld.get("completed_ids")
		if cids_v is Array:
			for cid: Variant in (cids_v as Array):
				var cs := str(cid)
				if not cs.is_empty() and not _logistics_completed_ids.has(cs):
					_logistics_completed_ids.append(cs)
	_rebuild_cached_active_mission()

	# 3. 2-Tier Official Approval Queue state (seeds defaults cleanly on older saves!)
	var app_v: Variant = data.get("approvals")
	if app_v is Dictionary:
		var ad := app_v as Dictionary
		approvals_completed_count = maxi(0, int(ad.get("approved_count", 0)))
		_routine_seq = maxi(1, int(ad.get("routine_seq", 1)))
		_routine_template_cursor = maxi(0, int(ad.get("template_cursor", 0)))
		_routine_dossiers.clear()
		var rd_v: Variant = ad.get("routine_dossiers")
		if rd_v is Array:
			for item: Variant in (rd_v as Array):
				if _routine_dossiers.size() >= MAX_PENDING_ROUTINE_DOSSIERS:
					break
				if item is Dictionary:
					var idict := item as Dictionary
					var rid := str(idict.get("id", "")).strip_edges()
					if not rid.is_empty():
						var clean_d: Dictionary = idict.duplicate(true)
						clean_d["tier"] = int(clean_d.get("tier", 2))
						clean_d["urgent"] = bool(clean_d.get("urgent", false))
						_routine_dossiers.append(clean_d)
		_routine_spawn_timer = 0.0
	else:
		approvals_completed_count = 0
		_seed_initial_routine_dossiers()

	civic_tasks_changed.emit()
	logistics_mission_changed.emit(get_active_logistics_mission())
	_sync_approval_counts_if_changed(true)
