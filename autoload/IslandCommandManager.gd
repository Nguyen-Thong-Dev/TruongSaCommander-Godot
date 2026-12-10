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
signal personnel_changed()
signal personnel_updated()
signal soldier_promoted(npc_id: String, new_rank_label: String, display_name: String)

const _SOCIAL_DATA = preload("res://scenes/systems/npc_social_data.gd")

const WAREHOUSE_LOAD_POS := Vector3(44.8, 2.52, -124.0)
const LOGISTICS_ZONE_RADIUS: float = 12.0
const MAX_PENDING_ROUTINE_DOSSIERS: int = 3
const MAX_PENDING_PERSONNEL_DOSSIERS: int = 4
const MAX_PROMOTION_HISTORY: int = 40
const ROUTINE_DOSSIER_INTERVAL_SEC: float = 240.0
const URGENT_DEFER_COOLDOWN_SEC: float = 120.0
const OFFSHORE_RESCUE_MIN_SESSION_SEC: float = 300.0

## V8.2.0 Canonical 13-Rank VPA Ladder (0..12: Enlisted -> NCO -> Company Officer -> Field Officer)
const VPA_RANKS: Array[Dictionary] = [
	{"code": "binh_nhi", "label": "Binh nhì", "index": 0, "tier": "enlisted", "merit_req": 60},
	{"code": "binh_nhat", "label": "Binh nhất", "index": 1, "tier": "enlisted", "merit_req": 60},
	{"code": "ha_si", "label": "Hạ sĩ", "index": 2, "tier": "enlisted", "merit_req": 60},
	{"code": "trung_si", "label": "Trung sĩ", "index": 3, "tier": "enlisted", "merit_req": 60},
	{"code": "thuong_si", "label": "Thượng sĩ", "index": 4, "tier": "enlisted", "merit_req": 60},
	{"code": "thieu_uy", "label": "Thiếu úy", "index": 5, "tier": "uy", "merit_req": 80},
	{"code": "trung_uy", "label": "Trung úy", "index": 6, "tier": "uy", "merit_req": 80},
	{"code": "thuong_uy", "label": "Thượng úy", "index": 7, "tier": "uy", "merit_req": 80},
	{"code": "dai_uy", "label": "Đại úy", "index": 8, "tier": "uy", "merit_req": 80},
	{"code": "thieu_ta", "label": "Thiếu tá", "index": 9, "tier": "ta", "merit_req": 110},
	{"code": "trung_ta", "label": "Trung tá", "index": 10, "tier": "ta", "merit_req": 110},
	{"code": "thuong_ta", "label": "Thượng tá", "index": 11, "tier": "ta", "merit_req": 110},
	{"code": "dai_ta", "label": "Đại tá", "index": 12, "tier": "ta", "merit_req": 110},
]

## V12.0.0 12 Reassignable Island Duty Posts (shared contract with LivingIslandAI & CommanderTablet)
const ASSIGNABLE_POSTS: Array[Dictionary] = [
	{"id": "default", "label": "Đơn vị gốc", "pos": Vector3(0.0, 2.52, -138.0)},
	{"id": "guard_monument", "label": "Chốt Cột Mốc Chủ Quyền", "pos": Vector3(6.8, 2.52, -138.0)},
	{"id": "guard_b147", "label": "Cổng Doanh Trại Lữ 147", "pos": Vector3(151.05, 2.78, -198.35)},
	{"id": "guard_s400_nw", "label": "Trận địa S-400 Tây Bắc", "pos": Vector3(-194.0, 2.48, -280.0)},
	{"id": "guard_bastion", "label": "Trận địa Bastion-P", "pos": Vector3(143.0, 2.48, -138.0)},
	{"id": "post_hq_command", "label": "Trực ban Sở Chỉ Huy", "pos": Vector3(0.0, 2.52, -204.5)},
	{"id": "post_radar_ops", "label": "Trạm Radar", "pos": Vector3(-64.0, 2.52, -217.0)},
	{"id": "post_aewc", "label": "Hầm AEW&C", "pos": Vector3(-20.0, 2.65, -361.0)},
	{"id": "post_logistics", "label": "Kho Hậu Cần", "pos": Vector3(44.0, 2.52, -127.8)},
	{"id": "post_clinic", "label": "Bệnh Viện Quân Dân Y", "pos": Vector3(-134.8, 2.62, -168.0)},
	{"id": "post_guest_house", "label": "Trực Nhà Khách Thủ Đô", "pos": Vector3(-31.8, 2.52, -172.0)},
	{"id": "post_pier_3", "label": "Cầu Cảng CSB 8002/8005", "pos": Vector3(218.0, 2.95, 54.0)},
]

## V12.0.0 Canonical Unit Filter Categories for Phòng Quân Lực (88 Military Personnel · 10 Units)
const PERSONNEL_UNITS: Array[Dictionary] = [
	{"id": "all", "label": "Tất Cả"},
	{"id": "hq", "label": "Sở Chỉ Huy"},
	{"id": "hq179", "label": "Tàu HQ-179"},
	{"id": "coast_guard", "label": "Cảnh Sát Biển"},
	{"id": "sub_crew", "label": "Tàu Ngầm"},
	{"id": "aviation", "label": "Không Quân"},
	{"id": "marine", "label": "Lữ 147 HQĐB"},
	{"id": "radar", "label": "Radar"},
	{"id": "uav", "label": "UAV"},
	{"id": "medical", "label": "Quân Y"},
	{"id": "guard", "label": "Vệ Binh"},
]

const PERSONNEL_TITLE_PREFIXES: PackedStringArray = [
	"Bác sĩ ",
	"Y tá ",
	"Điều dưỡng ",
	"Quân y sĩ ",
]

const DAY1_PROMOTION_SEED_IDS: PackedStringArray = [
	"mar_4",
	"hq_duty_off",
]

## 9 Paved-Road KamAZ-65224 Logistics Hauling Routes (6 Island + 3 Oil & Gas Fuel Depot Routes — 100% unobstructed aprons & asphalt roads)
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
		"title": "Cấp Phát Thuốc Men & Vật Tư Y Tế: Kho Hậu Cần -> Bệnh Viện Quân Dân Y",
		"short_title": "Kho Hậu Cần -> Bệnh Viện Quân Dân Y",
		"cargo_label": "Thuốc men & Vật tư y tế quân dân",
		"pickup_name": "Kho Hậu Cần Trường Sa",
		"pickup_pos": Vector3(44.8, 2.52, -124.0),
		"dropoff_name": "Sân Cấp Cứu Bệnh Viện Quân Dân Y",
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
	{
		"id": "haul_oil_depot_to_airfield",
		"title": "Chở Nhiên Liệu Hàng Không: Trạm Dầu Khí -> Sân Bay 09/27",
		"short_title": "Trạm Dầu Khí -> Sân Bay 09/27",
		"cargo_label": "Nhiên liệu máy bay & Dầu DO từ Cụm Dầu Khí",
		"pickup_name": "Trạm Cấp Nhiên Liệu · Trụ Sở Dầu Khí",
		"pickup_pos": Vector3(132.0, 2.48, -229.0),
		"dropoff_name": "Khu Kỹ Thuật & Nhiên Liệu Sân Bay 09/27",
		"dropoff_pos": Vector3(-146.0, 2.52, -286.0),
		"radius": 12.0,
		"stock_key": "fuel",
		"stock_delta": 18,
		"bonus_stock_key": "building_mat",
		"bonus_stock_delta": 4,
		"prestige_reward": 5.0,
		"morale_reward": 4.0,
		"icon": "fuel",
	},
	{
		"id": "haul_oil_depot_to_port",
		"title": "Chở Dầu Diesel Tiếp Tế Ngư Dân: Trạm Dầu Khí -> Âu Tàu",
		"short_title": "Trạm Dầu Khí -> Trạm Dầu Âu Tàu",
		"cargo_label": "Dầu DO tiếp tế tàu cá ngư dân & bến cảng",
		"pickup_name": "Trạm Cấp Nhiên Liệu · Trụ Sở Dầu Khí",
		"pickup_pos": Vector3(132.0, 2.48, -229.0),
		"dropoff_name": "Trạm Cấp Dầu & Đá Lạnh Âu Tàu",
		"dropoff_pos": Vector3(-204.0, 2.65, -124.0),
		"radius": 12.0,
		"stock_key": "fuel",
		"stock_delta": 15,
		"bonus_stock_key": "water",
		"bonus_stock_delta": 5,
		"prestige_reward": 5.0,
		"morale_reward": 5.0,
		"icon": "fuel",
	},
	{
		"id": "haul_oil_depot_to_b147",
		"title": "Chở Dầu DO Khí Tài: Trạm Dầu Khí -> Lữ Đoàn HQĐB 147",
		"short_title": "Trạm Dầu Khí -> Bãi Xe HQĐB 147",
		"cargo_label": "Phuy dầu DO phục vụ xe tăng PT-76 & BTR-60PB",
		"pickup_name": "Trạm Cấp Nhiên Liệu · Trụ Sở Dầu Khí",
		"pickup_pos": Vector3(132.0, 2.48, -229.0),
		"dropoff_name": "Bãi Xe Lữ Đoàn HQĐB 147",
		"dropoff_pos": Vector3(212.0, 2.48, -212.0),
		"radius": 12.0,
		"stock_key": "fuel",
		"stock_delta": 18,
		"bonus_stock_key": "rations",
		"bonus_stock_delta": 4,
		"prestige_reward": 5.0,
		"morale_reward": 4.0,
		"icon": "fuel",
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
		"sender": "Bác sĩ Phước · Bệnh Viện Quân Dân Y",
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
	{
		"kind": "oil_fso_export_clearance",
		"category": "oil_gas",
		"icon": "fuel",
		"badge": "THƯỜNG KỲ · DẦU KHÍ FSO",
		"title": "Phê Duyệt Xuất Bán Lô Dầu Thô FSO Trường Sa-01",
		"sender": "Chi Nhánh Dầu Khí Biển Đông · Chị Hoàng Ngọc Lan",
		"summary": "Đề nghị Thủ Trưởng phê duyệt lệnh xuất bán lô dầu thô từ tàu kho nổi FSO Trường Sa-01 (yêu cầu mức chứa >= 25%) nhằm tăng Quỹ Năng lượng và tiếp dầu cho đảo.",
		"approve_label": "Duyệt Xuất Dầu FSO",
		"defer_label": "Để Sau",
		"pos": Vector3(550.0, 4.0, 2710.0),
	},
	{
		"kind": "oil_fuel_subsidy_transfer",
		"category": "oil_gas",
		"icon": "fuel",
		"badge": "THƯỜNG KỲ · DẦU KHÍ",
		"title": "Cấp Bù Nhiên Liệu Dầu DO Cho Kho Dự Trữ Đảo",
		"sender": "KS. Bùi Thanh Hải · Điều Phối Hậu Cần Dầu Khí",
		"summary": "Đề nghị Thủ Trưởng ký duyệt bơm bổ sung +14% Dầu DO từ Trạm Cấp Dầu Khí vào kho dự trữ chung của Đảo Trường Sa Lớn và hỗ trợ bà con ngư dân (+3 Quân Dân).",
		"approve_label": "Duyệt Cấp Dầu (+14%)",
		"defer_label": "Để Sau",
		"pos": Vector3(132.0, 2.48, -229.0),
	},
	{
		"kind": "oil_rig_crew_rotation",
		"category": "oil_gas",
		"icon": "heli",
		"badge": "THƯỜNG KỲ · ĐỔI CA GIÀN",
		"title": "Lệnh Bay Đổi Ca Kỹ Sư Giàn Đại Hùng-TS (VN-8618)",
		"sender": "KS. Nguyễn Thành Công · Giám Đốc Chi Nhánh Dầu Khí",
		"summary": "Đề nghị điều động trực thăng hải quân VN-8618 bay từ Sân đỗ Trường Sa ra Giàn Đại Hùng-TS thực hiện đổi ca luân phiên cho tổ kỹ sư khoan và cơ điện.",
		"approve_label": "Duyệt Bay Đổi Ca",
		"defer_label": "Để Sau",
		"pos": Vector3(128.0, 2.66, -266.0),
	},
	{
		"kind": "oil_bop_maintenance",
		"category": "oil_gas",
		"icon": "oil_rig",
		"badge": "THƯỜNG KỲ · AN TOÀN HSE",
		"title": "Bảo Dưỡng Cụm Van Chống Phun Trào BOP & Đầu Giếng",
		"sender": "KS. Phạm Văn Dũng · Kỹ Sư An Toàn HSE Dầu Khí",
		"summary": "Đề nghị phê duyệt lịch kiểm định áp suất cụm van chống phun trào BOP trên 6 giếng khai thác WELL-01..06 tại Giàn Đại Hùng-TS (+4 Uy tín).",
		"approve_label": "Duyệt Bảo Dưỡng BOP",
		"defer_label": "Để Sau",
		"pos": Vector3(220.0, 24.50, 2600.0),
	},
	{
		"kind": "patrol_adiz_su30",
		"category": "defense",
		"icon": "fighter",
		"badge": "THƯỜNG KỲ · KHÔNG QUÂN QRA",
		"title": "Kế Hoạch Bay Tuần Tra Phòng Không CAP (Su-30MK2)",
		"sender": "Ban Tác Chiến Không Quân · Sân Đỗ QRA Lot P-I",
		"summary": "Đề nghị Thủ Trưởng Quốc Thông phê duyệt xuất kích biên đội tiêm kích Su-30MK2 (8581/8582) bay tuần tra phòng không CAP bảo vệ vùng trời Bắc ADIZ (radar Bars N011M 4km).",
		"approve_label": "Xuất Kích CAP Su-30",
		"defer_label": "Để Sau",
		"pos": Vector3(60.0, 2.585, -374.0),
	},
	{
		"kind": "patrol_joint_sea",
		"category": "defense",
		"icon": "patrol",
		"badge": "THƯỜNG KỲ · HIỆP ĐỒNG QUÂN BINH CHỦNG",
		"title": "Lệnh Tuần Tra Hiệp Đồng Không - Hải Quân Toàn Quần Đảo",
		"sender": "Sở Chỉ Huy Liên Hợp Không - Hải Quân Trường Sa",
		"summary": "Đề nghị phê duyệt triển khai nhiệm vụ tuần tra hiệp đồng toàn lực: Biên đội Su-30MK2 yểm trợ trên không cho Kỳ Hạm HQ-179, Tàu CSB 8002 và Tàu Ngầm Kilo 636 tuần tra toàn quần đảo.",
		"approve_label": "Triển Khai Hiệp Đồng",
		"defer_label": "Để Sau",
		"pos": Vector3(433.0, 3.0, 65.0),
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
		"title": "Thăm Trường Tiểu - Trung Học & Bệnh Viện Quân Dân Y",
		"giver": "Cô giáo Nguyễn Minh Thư & Bác sĩ Phước",
		"desc": "Ghé thăm lớp học các em nhỏ Trường Tiểu - Trung Học Trường Sa (-142, -230) và kiểm tra thuốc men tại Bệnh Viện Quân Dân Y.",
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
var _csb8005: Node = null
var _csb8005_rhib: Node = null
var _hq179: Node = null
var _hq179_boat: Node = null
var _cq_boat: Node = null
var _csb_rhib: Node = null
var _airfield_uav: Node = null
var _dk1_heli: Node = null
var _c295_transport: Node = null
var _c295_aewc: Node = null
var _su30_squadron: Node = null
var _patrol_mgr: Node = null
var _fleet_cmd_mgr: Node = null
var _c4isr_ref: Node = null
var _empty_wp_hq179: Array[Vector2] = []
var _empty_wp_csb8002: Array[Vector2] = []
var _empty_wp_csb8005: Array[Vector2] = []
var _empty_wp_kilo636: Array[Vector2] = []
var _empty_fleet_waypoints: Dictionary = {}
var _empty_dict: Dictionary = {}
var _empty_c4isr_tracks: Array = []
var _empty_patrol_missions: Array = []
var _empty_patrol_sectors: Array = []
var _uav01_tmp_dict: Dictionary = {}
var _empty_route_xz: PackedVector2Array = PackedVector2Array()
var _pending_patrol_missions_save: Dictionary = {}
const FLEET_SNAPSHOT_REFRESH_MS: int = 200
var _fleet_snapshot: Dictionary = {}
var _fleet_snapshot_last_msec: int = -1000
var _fleet_snapshot_last_frame: int = -1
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

# --- 2-Tier Official Approval Queue State (Tier 1 Live Urgent + Tier 2 Periodic Routine max 3) ---
var _routine_dossiers: Array[Dictionary] = []
var _routine_seq: int = 1
var _routine_template_cursor: int = 0
var _routine_shuffle_bag: Array[int] = []
var _routine_last_tpl_idx: int = -1
var _routine_rng: RandomNumberGenerator = RandomNumberGenerator.new()
var _routine_spawn_timer: float = 0.0
var _approval_elapsed: float = 0.0
var _approval_poll_accum: float = 0.0
var _last_emitted_pending: int = -1
var _last_emitted_urgent: int = -1
var approvals_completed_count: int = 0
var _deferred_urgent_until: Dictionary = {}
var _deferred_urgent_tokens: Dictionary = {}

# --- V8.2.0 Military Personnel, Rank & Promotion Engine (48 Live Military NPCs) ---
var _personnel_baselines: Dictionary = {}
var _personnel_records: Dictionary = {}
var _personnel_order: Array[String] = []
var _personnel_dossiers: Array[Dictionary] = []
var _personnel_dossier_seq: int = 1
var _promotion_history: Array[Dictionary] = []
var _pending_personnel_save: Dictionary = {}
var _last_tracked_morale: float = -1.0
var _morale_shield_refunding: bool = false


func _ready() -> void:
	_empty_fleet_waypoints = {
		"hq179": _empty_wp_hq179,
		"csb8002": _empty_wp_csb8002,
		"csb8005": _empty_wp_csb8005,
		"kilo636": _empty_wp_kilo636,
	}
	_cached_zone_result["mission"] = _empty_logistics_dict
	if _routine_rng == null:
		_routine_rng = RandomNumberGenerator.new()
	_routine_rng.randomize()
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
	if GameState != null and is_instance_valid(GameState):
		if GameState.has_signal("day_changed") and not GameState.is_connected("day_changed", _on_day_changed):
			GameState.connect("day_changed", _on_day_changed)
		if GameState.has_signal("settings_changed") and not GameState.is_connected("settings_changed", _on_life_events_changed):
			GameState.connect("settings_changed", _on_life_events_changed)
		if GameState.has_signal("commander_stats_changed") and not GameState.is_connected("commander_stats_changed", _on_commander_stats_changed):
			GameState.connect("commander_stats_changed", _on_commander_stats_changed)
		_last_tracked_morale = float(GameState.morale)
	if OilGasManager != null and is_instance_valid(OilGasManager):
		if OilGasManager.has_signal("oil_state_changed") and not OilGasManager.is_connected("oil_state_changed", _on_oil_state_changed):
			OilGasManager.connect("oil_state_changed", _on_oil_state_changed)
		if OilGasManager.has_signal("blowout_alert_changed") and not OilGasManager.is_connected("blowout_alert_changed", _on_oil_blowout_alert_changed):
			OilGasManager.connect("blowout_alert_changed", _on_oil_blowout_alert_changed)
	_sync_approval_counts_if_changed(true)


func _on_life_events_changed() -> void:
	_sync_approval_counts_if_changed(true)


func _on_oil_state_changed() -> void:
	_sync_approval_counts_if_changed(false)


func _on_life_events_stage_changed(_stage: int, _label: String) -> void:
	_sync_approval_counts_if_changed(true)


func _on_oil_blowout_alert_changed(_active: bool, _well_id: String) -> void:
	_sync_approval_counts_if_changed(true)


func _exit_tree() -> void:
	if _fleet_cmd_mgr != null and is_instance_valid(_fleet_cmd_mgr):
		if _fleet_cmd_mgr.has_signal("fleet_command_changed") and _fleet_cmd_mgr.is_connected("fleet_command_changed", _on_fleet_command_changed):
			_fleet_cmd_mgr.disconnect("fleet_command_changed", _on_fleet_command_changed)
	if _su30_squadron != null and is_instance_valid(_su30_squadron):
		if _su30_squadron.has_signal("squadron_status_changed") and _su30_squadron.is_connected("squadron_status_changed", _on_su30_squadron_changed):
			_su30_squadron.disconnect("squadron_status_changed", _on_su30_squadron_changed)
	if _patrol_mgr != null and is_instance_valid(_patrol_mgr):
		if _patrol_mgr.has_signal("mission_updated") and _patrol_mgr.is_connected("mission_updated", _on_patrol_mission_changed):
			_patrol_mgr.disconnect("mission_updated", _on_patrol_mission_changed)
		if _patrol_mgr.has_signal("mission_completed") and _patrol_mgr.is_connected("mission_completed", _on_patrol_mission_changed):
			_patrol_mgr.disconnect("mission_completed", _on_patrol_mission_changed)
	if IslandLifeEvents != null and is_instance_valid(IslandLifeEvents):
		if IslandLifeEvents.has_signal("life_data_changed") and IslandLifeEvents.is_connected("life_data_changed", _on_life_events_changed):
			IslandLifeEvents.disconnect("life_data_changed", _on_life_events_changed)
		if IslandLifeEvents.has_signal("medevac_stage_changed") and IslandLifeEvents.is_connected("medevac_stage_changed", _on_life_events_stage_changed):
			IslandLifeEvents.disconnect("medevac_stage_changed", _on_life_events_stage_changed)
		if IslandLifeEvents.has_signal("storm_stage_changed") and IslandLifeEvents.is_connected("storm_stage_changed", _on_life_events_stage_changed):
			IslandLifeEvents.disconnect("storm_stage_changed", _on_life_events_stage_changed)
	if GameState != null and is_instance_valid(GameState):
		if GameState.has_signal("day_changed") and GameState.is_connected("day_changed", _on_day_changed):
			GameState.disconnect("day_changed", _on_day_changed)
		if GameState.has_signal("settings_changed") and GameState.is_connected("settings_changed", _on_life_events_changed):
			GameState.disconnect("settings_changed", _on_life_events_changed)
		if GameState.has_signal("commander_stats_changed") and GameState.is_connected("commander_stats_changed", _on_commander_stats_changed):
			GameState.disconnect("commander_stats_changed", _on_commander_stats_changed)
	if OilGasManager != null and is_instance_valid(OilGasManager):
		if OilGasManager.has_signal("oil_state_changed") and OilGasManager.is_connected("oil_state_changed", _on_oil_state_changed):
			OilGasManager.disconnect("oil_state_changed", _on_oil_state_changed)
		if OilGasManager.has_signal("blowout_alert_changed") and OilGasManager.is_connected("blowout_alert_changed", _on_oil_blowout_alert_changed):
			OilGasManager.disconnect("blowout_alert_changed", _on_oil_blowout_alert_changed)
	_fleet_cmd_mgr = null
	_c4isr_ref = null
	_su30_squadron = null
	_patrol_mgr = null
	_empty_wp_hq179.clear()
	_empty_wp_csb8002.clear()
	_empty_wp_csb8005.clear()
	_empty_wp_kilo636.clear()
	_empty_fleet_waypoints.clear()
	_empty_dict.clear()
	_empty_c4isr_tracks.clear()
	_empty_patrol_missions.clear()
	_empty_patrol_sectors.clear()
	_uav01_tmp_dict.clear()
	_empty_route_xz.clear()
	_pending_patrol_missions_save.clear()
	_fleet_snapshot.clear()
	_fleet_snapshot_last_msec = -1000
	_fleet_snapshot_last_frame = -1
	_logistics_completed_ids.clear()
	_cached_active_mission.clear()
	_cached_zone_result.clear()
	_empty_logistics_dict.clear()
	_routine_dossiers.clear()
	_routine_shuffle_bag.clear()
	_routine_last_tpl_idx = -1
	_routine_rng = null
	_deferred_urgent_until.clear()
	_deferred_urgent_tokens.clear()
	_personnel_baselines.clear()
	_personnel_records.clear()
	_personnel_order.clear()
	_personnel_dossiers.clear()
	_promotion_history.clear()
	_pending_personnel_save.clear()
	_marine_base = null
	_living_ai = null
	_island_traffic = null
	_ssn189 = null
	_surface_fleet = null
	_casa212 = null
	_ec225 = null
	_csb8002 = null
	_csb8005 = null
	_csb8005_rhib = null
	_hq179 = null
	_hq179_boat = null
	_cq_boat = null
	_csb_rhib = null
	_airfield_uav = null
	_dk1_heli = null
	_c295_transport = null
	_c295_aewc = null


func invalidate_fleet_snapshot() -> void:
	_fleet_snapshot_last_msec = -1000
	_fleet_snapshot_last_frame = -1


func register_fleet_command_manager(mgr: Node) -> void:
	if _fleet_cmd_mgr != null and is_instance_valid(_fleet_cmd_mgr) and _fleet_cmd_mgr != mgr:
		if _fleet_cmd_mgr.has_signal("fleet_command_changed") and _fleet_cmd_mgr.is_connected("fleet_command_changed", _on_fleet_command_changed):
			_fleet_cmd_mgr.disconnect("fleet_command_changed", _on_fleet_command_changed)
	_fleet_cmd_mgr = mgr
	if _fleet_cmd_mgr != null and is_instance_valid(_fleet_cmd_mgr):
		if _fleet_cmd_mgr.has_signal("fleet_command_changed") and not _fleet_cmd_mgr.is_connected("fleet_command_changed", _on_fleet_command_changed):
			_fleet_cmd_mgr.connect("fleet_command_changed", _on_fleet_command_changed)
	invalidate_fleet_snapshot()
	fleet_status_changed.emit()


func _on_fleet_command_changed() -> void:
	invalidate_fleet_snapshot()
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
	invalidate_fleet_snapshot()
	fleet_status_changed.emit()


func register_c295_aircraft(c295_transport: Node = null, c295_aewc: Node = null) -> void:
	_c295_transport = c295_transport
	_c295_aewc = c295_aewc
	invalidate_fleet_snapshot()
	fleet_status_changed.emit()


func register_su30_squadron(sq: Node) -> void:
	if _su30_squadron != null and is_instance_valid(_su30_squadron) and _su30_squadron != sq:
		if _su30_squadron.has_signal("squadron_status_changed") and _su30_squadron.is_connected("squadron_status_changed", _on_su30_squadron_changed):
			_su30_squadron.disconnect("squadron_status_changed", _on_su30_squadron_changed)
	_su30_squadron = sq
	if _su30_squadron != null and is_instance_valid(_su30_squadron):
		if _su30_squadron.has_signal("squadron_status_changed") and not _su30_squadron.is_connected("squadron_status_changed", _on_su30_squadron_changed):
			_su30_squadron.connect("squadron_status_changed", _on_su30_squadron_changed)
	invalidate_fleet_snapshot()
	fleet_status_changed.emit()


func _on_su30_squadron_changed() -> void:
	invalidate_fleet_snapshot()
	fleet_status_changed.emit()


func get_su30_squadron() -> Node:
	if _su30_squadron != null and is_instance_valid(_su30_squadron):
		return _su30_squadron
	if not is_inside_tree():
		return null
	var tree := get_tree()
	if tree != null:
		var found := tree.get_first_node_in_group("su30_squadron")
		if found != null and is_instance_valid(found):
			register_su30_squadron(found)
			return _su30_squadron
	return null


func register_patrol_manager(pm: Node) -> void:
	if _patrol_mgr != null and is_instance_valid(_patrol_mgr) and _patrol_mgr != pm:
		if _patrol_mgr.has_signal("mission_updated") and _patrol_mgr.is_connected("mission_updated", _on_patrol_mission_changed):
			_patrol_mgr.disconnect("mission_updated", _on_patrol_mission_changed)
		if _patrol_mgr.has_signal("mission_completed") and _patrol_mgr.is_connected("mission_completed", _on_patrol_mission_changed):
			_patrol_mgr.disconnect("mission_completed", _on_patrol_mission_changed)
	_patrol_mgr = pm
	if _patrol_mgr != null and is_instance_valid(_patrol_mgr):
		if _patrol_mgr.has_signal("mission_updated") and not _patrol_mgr.is_connected("mission_updated", _on_patrol_mission_changed):
			_patrol_mgr.connect("mission_updated", _on_patrol_mission_changed)
		if _patrol_mgr.has_signal("mission_completed") and not _patrol_mgr.is_connected("mission_completed", _on_patrol_mission_changed):
			_patrol_mgr.connect("mission_completed", _on_patrol_mission_changed)
		if not _pending_patrol_missions_save.is_empty() and _patrol_mgr.has_method("deserialize_state"):
			var pending_copy: Dictionary = _pending_patrol_missions_save.duplicate(true)
			_pending_patrol_missions_save.clear()
			_patrol_mgr.call("deserialize_state", pending_copy)
	invalidate_fleet_snapshot()
	fleet_status_changed.emit()


func _on_patrol_mission_changed(_mission: Dictionary) -> void:
	invalidate_fleet_snapshot()
	fleet_status_changed.emit()


func get_patrol_manager() -> Node:
	if _patrol_mgr != null and is_instance_valid(_patrol_mgr):
		return _patrol_mgr
	if not is_inside_tree():
		return null
	var tree := get_tree()
	if tree != null:
		var found := tree.get_first_node_in_group("patrol_mission_manager")
		if found != null and is_instance_valid(found):
			register_patrol_manager(found)
			return _patrol_mgr
	return null


func register_hq179_vessel(hq179_node: Node, hq179_boat: Node = null) -> void:
	_hq179 = hq179_node
	_hq179_boat = hq179_boat
	invalidate_fleet_snapshot()
	fleet_status_changed.emit()


func register_csb8005_vessel(csb8005_node: Node, csb8005_rhib: Node = null) -> void:
	_csb8005 = csb8005_node
	_csb8005_rhib = csb8005_rhib
	invalidate_fleet_snapshot()
	fleet_status_changed.emit()


func register_auxiliary_units(cq_boat: Node = null, csb_rhib: Node = null, airfield_uav: Node = null) -> void:
	_cq_boat = cq_boat
	_csb_rhib = csb_rhib
	_airfield_uav = airfield_uav
	invalidate_fleet_snapshot()


func _clear_fleet_ship_orders(ship_id: String) -> void:
	var mgr := get_fleet_command_manager()
	if mgr != null and is_instance_valid(mgr) and mgr.has_method("clear_ship_orders"):
		mgr.call("clear_ship_orders", ship_id)


func _resolve_cq_boat() -> Node:
	if _cq_boat != null and is_instance_valid(_cq_boat):
		return _cq_boat
	if not is_inside_tree():
		return null
	var tree := get_tree()
	if tree != null and tree.current_scene != null:
		var found := tree.current_scene.get_node_or_null("CQBoat")
		if found != null and is_instance_valid(found):
			_cq_boat = found
			return _cq_boat
	return null


func _resolve_csb_rhib() -> Node:
	if _csb_rhib != null and is_instance_valid(_csb_rhib):
		return _csb_rhib
	if not is_inside_tree():
		return null
	var tree := get_tree()
	if tree != null and tree.current_scene != null:
		var found := tree.current_scene.get_node_or_null("CSBRhibCano")
		if found != null and is_instance_valid(found):
			_csb_rhib = found
			return _csb_rhib
	return null


func _resolve_hq179_boat() -> Node:
	if _hq179_boat != null and is_instance_valid(_hq179_boat):
		return _hq179_boat
	if not is_inside_tree():
		return null
	var tree := get_tree()
	if tree != null:
		var found := tree.get_first_node_in_group("hq179_boat")
		if found != null and is_instance_valid(found):
			_hq179_boat = found
			return _hq179_boat
	return null


func _resolve_airfield_uav() -> Node:
	if _airfield_uav != null and is_instance_valid(_airfield_uav):
		return _airfield_uav
	if not is_inside_tree():
		return null
	var tree := get_tree()
	if tree != null:
		var found := tree.get_first_node_in_group("uav_airfield_system")
		if found != null and is_instance_valid(found):
			_airfield_uav = found
			return _airfield_uav
	return null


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
	invalidate_fleet_snapshot()


func _process(delta: float) -> void:
	# Zero-allocation steady-state timers for garrison orders & live urgent badge sync
	# v15.0.0: Automatic 240s routine text dossier spawning disabled; daily correspondence is orchestrated by DailyLifeDirector.
	_approval_elapsed += delta
	var gameplay_live := (GameState == null) or (not GameState.title_screen_open and not GameState.cinematic_playing)
	if gameplay_live:
		if active_garrison_timer > 0.0:
			active_garrison_timer = maxf(0.0, active_garrison_timer - delta)
			if active_garrison_timer <= 0.0 and not active_garrison_order.is_empty():
				clear_garrison_order(true)

		_approval_poll_accum += delta
		if _approval_poll_accum >= 1.0:
			_approval_poll_accum = 0.0
			_sync_approval_counts_if_changed(false)


func _log_quiet_command_notice(msg: String, highlight_unread: bool = false) -> void:
	if msg.is_empty():
		return
	var dl: Node = get_node_or_null("/root/DailyLifeDirector")
	if dl != null and is_instance_valid(dl) and dl.has_method("add_command_log"):
		dl.call("add_command_log", "command", msg, highlight_unread)


func play_sonar_ping() -> void:
	if AudioManager != null:
		AudioManager.play_sonar_ping()


func play_alert_siren() -> void:
	if AudioManager != null:
		AudioManager.play_alert_siren()
		var sfx_p: Variant = AudioManager.get("_sfx_player")
		var siren_wav: Variant = AudioManager.get("_wav_siren")
		if sfx_p is AudioStreamPlayer and siren_wav != null:
			var sp := sfx_p as AudioStreamPlayer
			if is_instance_valid(sp) and sp.stream == siren_wav:
				sp.volume_db = -12.0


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


func restore_garrison_order(order_id: String, time_left: float, silent: bool = false) -> void:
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
		if silent and AudioManager != null:
			AudioManager.set("_suppress_alert_siren", true)
		_marine_base.trigger_combat_alert(time_left, "Khôi phục Save")
		if silent and AudioManager != null:
			AudioManager.set("_suppress_alert_siren", false)
	garrison_order_changed.emit(active_garrison_order, get_garrison_order_label(active_garrison_order), active_garrison_timer)


func clear_garrison_order_silent() -> void:
	active_garrison_order = ""
	active_garrison_timer = 0.0
	if _living_ai != null:
		_living_ai.set_garrison_order("", 0.0)
	if _island_traffic != null:
		_island_traffic.set_speed_multiplier(1.0)
	garrison_order_changed.emit("", "Sinh hoạt 24h thường nhật", 0.0)


func clear_garrison_order(is_auto_expiry: bool = false) -> String:
	active_garrison_order = ""
	active_garrison_timer = 0.0
	if _living_ai != null:
		_living_ai.set_garrison_order("", 0.0)
	if _island_traffic != null:
		_island_traffic.set_speed_multiplier(1.0)
	garrison_order_changed.emit("", "Sinh hoạt 24h thường nhật", 0.0)
	var msg := "Toàn đảo trở về chế độ sinh hoạt & trực ban thường nhật 24h."
	if is_auto_expiry:
		_log_quiet_command_notice(msg, false)
	else:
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
	var already_announced := false
	match unit_id:
		"ssn189":
			if _ssn189 != null:
				match mission_id:
					"north_patrol":
						_clear_fleet_ship_orders("kilo636")
						_ssn189.start_north_patrol()
						msg = "[HẠM ĐỘI] Kilo 636 HQ-182 Hà Nội: Thuyền phó kéo còi rời cảng đi tuần tra Tuyến Bắc & sẽ tự quay về neo Cầu Nhánh 2 Tây!"
					"rescue":
						_clear_fleet_ship_orders("kilo636")
						_ssn189.start_rescue_mission()
						GameState.add_morale(3.0)
						msg = "[CỨU HỘ] Kilo 636 HQ-182 Hà Nội: Xuất kích cứu hộ ngư dân ngoài khơi & tự quay về cầu cảng!"
					_:
						_clear_fleet_ship_orders("kilo636")
						_ssn189.recall_to_berth()
						msg = "[HẠM ĐỘI] Kilo 636 HQ-182 Hà Nội: Đang thu hồi về neo Cầu Nhánh 2 Tây Quân Cảng Trường Sa."
		"csb8005", "opv1800":
			if _csb8005 != null and is_instance_valid(_csb8005):
				match mission_id:
					"dk1", "dk1_patrol":
						_clear_fleet_ship_orders("csb8005")
						_csb8005.call("start_autopilot_patrol", "dk1")
						GameState.add_prestige(2.0)
						msg = "[HẠM ĐỘI] CSB 8005 · Damen OPV 1800: Xuất kích tuần tra bảo vệ Nhà Giàn DK1/15 (1555, 1315)!"
					"rescue", "escort_fishermen":
						_clear_fleet_ship_orders("csb8005")
						_csb8005.call("start_autopilot_patrol", "rescue")
						GameState.add_morale(3.0)
						msg = "[CỨU HỘ] CSB 8005 · Damen OPV 1800: Tăng tốc xuất kích cứu hộ & hộ tống ngư dân ngoài khơi!"
					"patrol", "sinhton_patrol", "intercept":
						_clear_fleet_ship_orders("csb8005")
						_csb8005.call("start_autopilot_patrol", "patrol")
						if mission_id == "intercept":
							GameState.add_prestige(2.0)
						msg = "[HẠM ĐỘI] CSB 8005 · Damen OPV 1800: Rời Cầu Cảng 3 Tây tuần tra chủ quyền Quần đảo Trường Sa!"
					"stop", "off":
						_clear_fleet_ship_orders("csb8005")
						_csb8005.call("start_autopilot_patrol", "stop")
						msg = "[HẠM ĐỘI] CSB 8005 · Damen OPV 1800: Đã tắt chế độ tự lái và dừng máy ngoài khơi."
					_:
						_clear_fleet_ship_orders("csb8005")
						_csb8005.call("start_autopilot_patrol", "return")
						msg = "[HẠM ĐỘI] CSB 8005 · Damen OPV 1800: Đang quay về cập Cầu Cảng 3 Tây (199.5, 58.0)!"
		"hq015", "csb8002":
			if _csb8002 != null and is_instance_valid(_csb8002):
				match mission_id:
					"csb_heli_patrol", "heli_patrol", "csb_heli_rescue", "heli_rescue", "csb_heli_recall", "heli_recall", "csb_heli_toggle":
						msg = _dispatch_csb_heli_order(mission_id)
					"dk1", "dk1_patrol":
						_clear_fleet_ship_orders("csb8002")
						_csb8002.call("start_autopilot_patrol", "dk1")
						GameState.add_prestige(2.0)
						msg = "[HẠM ĐỘI] CSB 8002 · DN-2000: Xuất kích hải trình tuần tra bảo vệ Nhà Giàn DK1/15 (1555, 1315)!"
					"rescue", "escort_fishermen":
						_clear_fleet_ship_orders("csb8002")
						_csb8002.call("start_autopilot_patrol", "rescue")
						GameState.add_morale(3.0)
						msg = "[CỨU HỘ] CSB 8002 · DN-2000: Tăng tốc xuất kích cứu hộ & hộ tống ngư dân ngoài khơi (-480, 140)!"
					"patrol", "sinhton_patrol", "intercept":
						_clear_fleet_ship_orders("csb8002")
						_csb8002.call("start_autopilot_patrol", "patrol")
						if mission_id == "intercept":
							GameState.add_prestige(2.0)
						msg = "[HẠM ĐỘI] CSB 8002 · DN-2000: Kéo còi rời Cầu Cảng 3 Đông xuất kích tuần tra Quần đảo Trường Sa!"
					"stop", "off":
						_clear_fleet_ship_orders("csb8002")
						_csb8002.call("start_autopilot_patrol", "stop")
						msg = "[HẠM ĐỘI] CSB 8002 · DN-2000: Đã tắt chế độ Thuyền Phó Tự Lái."
					_:
						_clear_fleet_ship_orders("csb8002")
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
						_clear_fleet_ship_orders("kilo636")
						_ssn189.recall_to_berth()
						msg = "[HẠM ĐỘI] Kilo 636 HQ-182 Hà Nội: Quay về neo đậu tại Cầu Nhánh 2 Tây Quân Cảng Trường Sa."
		"csb_heli_patrol", "csb_heli_rescue", "csb_heli_recall", "csb_heli_toggle":
			msg = _dispatch_csb_heli_order(unit_id)
		"hq179", "ka27pl":
			if _hq179 != null and is_instance_valid(_hq179):
				var eff_mission := mission_id if unit_id == "hq179" else ("ka27_launch" if mission_id == "launch" else ("ka27_recall" if mission_id == "recall" else "ka27_toggle"))
				match eff_mission:
					"patrol":
						_clear_fleet_ship_orders("hq179")
						if _hq179.has_method("start_autopilot_patrol"):
							_hq179.call("start_autopilot_patrol")
						GameState.add_prestige(2.0)
						msg = "[KỲ HẠM HQ-179] HQ-179 Đinh Tiên Hoàng rời Cầu Cảng Kỳ Hạm xuất kích tuần tra Biển Đông (Poliment AESA 3.6 km)!"
					"return", "rth", "dock", "recall":
						_clear_fleet_ship_orders("hq179")
						if _hq179.has_method("command_return_to_harbor"):
							_hq179.call("command_return_to_harbor")
						msg = "[KỲ HẠM HQ-179] HQ-179 Đinh Tiên Hoàng đang cơ động quay về cập Cầu Cảng Kỳ Hạm (433, 65)!"
					"stop", "off", "manual":
						_clear_fleet_ship_orders("hq179")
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
						var h_kmh := float(h_tel.get("speed_kmh", 0.0))
						if not is_finite(h_kmh) or absf(h_kmh) < 0.05:
							h_kmh = 0.0
						msg = "[KỲ HẠM HQ-179] Đinh Tiên Hoàng (Project 22350): %s · %.1f km/h · Ka-27PL: %s · 48 ống VLS sẵn sàng!" % [
							str(h_tel.get("autopilot_label", "Lái Tay")),
							h_kmh,
							str(h_tel.get("ka27_label", "Trong Hầm")),
						]
			else:
				msg = "[KỲ HẠM HQ-179] Kỳ Hạm HQ-179 Đinh Tiên Hoàng chưa sẵn sàng nhận lệnh."
		"hq375", "hq377":
			# V11.0.0: Molniya 1241.8 HQ-375 maintained on keel blocks in Floating Drydock 01 (HQ-377/378 berths reassigned to CSB 8005)
			if mission_id == "dk1_patrol" and _ssn189 != null:
				_ssn189.start_north_patrol()
				msg = "[HẠM ĐỘI] Tàu tên lửa Molniya HQ-375 đang bảo dưỡng kỹ thuật tại Ụ Nổi 01; Tàu Ngầm Kilo 636 HQ-182 xuất kích tuần tra thay thế!"
			else:
				msg = "[HẠM ĐỘI] Tàu tên lửa Molniya 1241.8 HQ-375 đang bảo dưỡng chuẩn sẵn sàng chiến đấu tại Ụ Nổi 01 (Cầu cảng 3 Tây thuộc biên chế CSB 8005)!"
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
		"su30", "su30_1", "su30_2":
			var sq := get_su30_squadron()
			var pm := get_patrol_manager()
			var su_act := mission_id.strip_edges().to_lower()
			var pair_mode := (unit_id == "su30")
			match su_act:
				"cap", "patrol":
					if pm != null and pm.has_method("dispatch_mission"):
						var disp_v: Variant = pm.call("dispatch_mission", "CAP_ADIZ", "", {"pair_mode": pair_mode})
						if disp_v is Dictionary:
							var disp := disp_v as Dictionary
							msg = str(disp.get("toast", ""))
							var err_k := str(disp.get("error", ""))
							if bool(disp.get("ok", false)) or err_k in ["duplicate_mission", "max_concurrent_reached", "storm_hold", "su30_unavailable", "recon_unavailable", "sea_assets_unavailable", "joint_assets_unavailable"]:
								already_announced = true
							if bool(disp.get("ok", false)) and msg.is_empty():
								msg = "[KHÔNG QUÂN · SU-30MK2] Đã triển khai nhiệm vụ tuần tra phòng không CAP Bắc ADIZ!"
					elif sq != null and sq.has_method("scramble_cap"):
						var launched_cap := bool(sq.call("scramble_cap", "north_adiz", pair_mode))
						if launched_cap:
							play_sonar_ping()
							if GameState != null:
								GameState.add_prestige(2.0)
							var su_lbl := "biên đội Su-30MK2 (8581/8582)" if pair_mode else ("tiêm kích Su-30MK2 " + ("8581" if unit_id == "su30_1" else "8582"))
							msg = "[KHÔNG QUÂN · SU-30MK2] Xuất kích %s tuần tra phòng không CAP Bắc ADIZ!" % su_lbl
						else:
							var storm_su := (GameState != null and GameState.storm_factor > 0.60)
							if storm_su:
								msg = "[KHÔNG QUÂN · SU-30MK2] Tạm hoãn xuất kích CAP: Không phận đang TẠM HOÃN DO BÃO (STOP BAR ĐỎ)!"
							else:
								msg = "[KHÔNG QUÂN · SU-30MK2] Biên đội Su-30MK2 đang tái trang bị hoặc bận nhiệm vụ khác!"
					else:
						msg = "[KHÔNG QUÂN · SU-30MK2] Biên đội tiêm kích Su-30MK2 chưa sẵn sàng nhận lệnh."
				"intercept":
					if sq != null and sq.has_method("scramble_intercept"):
						var launched_int := bool(sq.call("scramble_intercept", "", true))
						if launched_int:
							play_sonar_ping()
							if GameState != null:
								GameState.add_prestige(2.0)
							msg = "[KHÔNG QUÂN · QRA] Lệnh xuất kích khẩn cấp biên đội Su-30MK2 (8581/8582) đánh chặn mục tiêu ADIZ!"
						else:
							var storm_int := (GameState != null and GameState.storm_factor > 0.60)
							if storm_int:
								msg = "[KHÔNG QUÂN · QRA] Tạm hoãn xuất kích đánh chặn: Không phận đang TẠM HOÃN DO BÃO (STOP BAR ĐỎ)!"
							else:
								msg = "[KHÔNG QUÂN · QRA] Biên đội Su-30MK2 (8581/8582) đang tái trang bị hoặc bận nhiệm vụ khác!"
					else:
						msg = "[KHÔNG QUÂN · QRA] Biên đội tiêm kích Su-30MK2 chưa sẵn sàng nhận lệnh đánh chặn."
				"recon":
					if pm != null and pm.has_method("dispatch_mission"):
						var rec_v: Variant = pm.call("dispatch_mission", "RECON_ISR", "outer_islands", {"pair_mode": pair_mode})
						if rec_v is Dictionary:
							var rec_d := rec_v as Dictionary
							msg = str(rec_d.get("toast", ""))
							var rec_err := str(rec_d.get("error", ""))
							if bool(rec_d.get("ok", false)) or rec_err in ["duplicate_mission", "max_concurrent_reached", "storm_hold", "su30_unavailable", "recon_unavailable", "sea_assets_unavailable", "joint_assets_unavailable"]:
								already_announced = true
					elif sq != null and sq.has_method("scramble_recon"):
						var launched_rec := bool(sq.call("scramble_recon", "outer_islands", pair_mode))
						msg = "[KHÔNG QUÂN · SU-30MK2] Xuất kích trinh sát chuỗi đảo ngoài khơi!" if launched_rec else "[KHÔNG QUÂN · SU-30MK2] Biên đội Su-30MK2 chưa thể xuất kích trinh sát lúc này."
					else:
						msg = "[KHÔNG QUÂN · SU-30MK2] Biên đội tiêm kích Su-30MK2 chưa sẵn sàng nhận lệnh."
				"return", "recall", "rth", "land":
					if sq != null and sq.has_method("recall_to_base"):
						var recalled_su := bool(sq.call("recall_to_base", true))
						if recalled_su:
							msg = "[KHÔNG QUÂN · SU-30MK2] Lệnh thu hồi biên đội Su-30MK2 (8581/8582) quay về hạ cánh Sân đỗ QRA P-I!"
						else:
							msg = "[KHÔNG QUÂN · SU-30MK2] Biên đội Su-30MK2 hiện đã đậu sẵn sàng trực chiến tại Sân đỗ QRA P-I."
					else:
						msg = "[KHÔNG QUÂN · SU-30MK2] Biên đội tiêm kích Su-30MK2 chưa sẵn sàng nhận lệnh."
				_:
					if sq != null and sq.has_method("get_squadron_status"):
						var st_v: Variant = sq.call("get_squadron_status")
						var rdy_cnt := int((st_v as Dictionary).get("ready_count", 0)) if st_v is Dictionary else 0
						var air_cnt := int((st_v as Dictionary).get("airborne_count", 0)) if st_v is Dictionary else 0
						msg = "[KHÔNG QUÂN · SU-30MK2] Biên đội 8581/8582: %d sẵn sàng QRA · %d đang bay nhiệm vụ." % [rdy_cnt, air_cnt]
					else:
						msg = "[KHÔNG QUÂN · SU-30MK2] Biên đội tiêm kích Su-30MK2 chưa sẵn sàng nhận lệnh."

	invalidate_fleet_snapshot()
	fleet_status_changed.emit()
	if not msg.is_empty() and not already_announced:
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
	var cur_frame: int = Engine.get_process_frames()
	var now_msec: int = Time.get_ticks_msec()
	if not _fleet_snapshot.is_empty():
		if cur_frame == _fleet_snapshot_last_frame or (now_msec - _fleet_snapshot_last_msec) < FLEET_SNAPSHOT_REFRESH_MS:
			return _fleet_snapshot
	_fleet_snapshot_last_frame = cur_frame
	_fleet_snapshot_last_msec = now_msec

	var fleet_pos: Dictionary = _surface_fleet.get_fleet_world_positions() if _surface_fleet != null else _empty_dict
	var sub_tel: Dictionary = _ssn189.get_sub_telemetry_dict() if _ssn189 != null else _empty_dict
	var csb_pos: Vector2 = fleet_pos.get("csb8002", Vector2(236.5, 58.0))
	var csb_heading: int = 180
	var csb_state: String = "Neo Cầu Cảng 3"
	var csb_mode: String = str(fleet_pos.get("csb8002_mode", "standby"))
	var csb_speed_kmh: float = 0.0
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
				csb_speed_kmh = float(csb_tel.get("speed_kmh", 0.0))
				if not is_finite(csb_speed_kmh) or absf(csb_speed_kmh) < 0.05:
					csb_speed_kmh = 0.0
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

	var csb5_pos: Vector2 = Vector2(199.5, 58.0)
	var csb5_heading: int = 180
	var csb5_state: String = "Neo Cầu Cảng 3 Tây"
	var csb5_mode: String = "moored"
	var csb5_speed_kmh: float = 0.0
	var csb5_rhib_pos: Vector2 = Vector2(193.2, 49.8)
	var csb5_rhib_deployed: bool = false
	if _csb8005 != null and is_instance_valid(_csb8005):
		if _csb8005 is Node3D:
			var gp5 := (_csb8005 as Node3D).global_position
			csb5_pos = Vector2(gp5.x, gp5.z)
		if _csb8005.has_method("get_vessel_telemetry_dict"):
			var csb5_tel_v: Variant = _csb8005.call("get_vessel_telemetry_dict")
			if csb5_tel_v is Dictionary:
				var csb5_tel := csb5_tel_v as Dictionary
				var wp5_v: Variant = csb5_tel.get("world_pos")
				if wp5_v is Vector2:
					csb5_pos = wp5_v as Vector2
				csb5_heading = int(csb5_tel.get("heading", 180))
				csb5_state = str(csb5_tel.get("mission_label", "Neo Cầu Cảng 3 Tây"))
				csb5_speed_kmh = float(csb5_tel.get("speed_kmh", 0.0))
				if not is_finite(csb5_speed_kmh) or absf(csb5_speed_kmh) < 0.05:
					csb5_speed_kmh = 0.0
				var ap5_m := str(csb5_tel.get("autopilot_mode", ""))
				csb5_mode = ap5_m if not ap5_m.is_empty() else ("moored" if bool(csb5_tel.get("moored", true)) else "manual")
	if _csb8005_rhib != null and is_instance_valid(_csb8005_rhib):
		if _csb8005_rhib is Node3D:
			var rp5 := (_csb8005_rhib as Node3D).global_position
			csb5_rhib_pos = Vector2(rp5.x, rp5.z)
		if _csb8005_rhib.has_method("is_deployed"):
			csb5_rhib_deployed = bool(_csb8005_rhib.call("is_deployed"))

	var dk1_heli_pos: Vector3 = Vector3(156.0, 2.66, -266.0)
	var dk1_heli_phase: String = "parked_island"
	var dk1_heli_status: String = "Đậu Sân Đỗ Tiếp Tế"
	var dk1_heli_airborne: bool = false
	var dk1_heli_supplies_delivered: int = 0
	var dk1_heli_dest_id: String = "dk1"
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
		if _dk1_heli.has_method("get_active_dest_id"):
			var d_id := str(_dk1_heli.call("get_active_dest_id")).strip_edges()
			if not d_id.is_empty():
				dk1_heli_dest_id = d_id

	var c295m_pos: Vector3 = Vector3(90.0, 2.585, -296.0)
	var c295m_phase: String = "Đậu Sân Đỗ S1"
	var c295m_airborne: bool = false
	var c295m_speed_kmh: float = 0.0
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
		if _c295_transport.has_method("get_airspeed_kmh"):
			c295m_speed_kmh = float(_c295_transport.call("get_airspeed_kmh"))
			if not is_finite(c295m_speed_kmh) or absf(c295m_speed_kmh) < 0.05:
				c295m_speed_kmh = 0.0

	var c295_aewc_pos: Vector3 = Vector3(142.0, 2.585, -296.0)
	var c295_aewc_phase: String = "Trực Chiến Sân Đỗ S2"
	var c295_aewc_airborne: bool = false
	var c295_aewc_on_station: bool = false
	var c295_aewc_speed_kmh: float = 0.0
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
		if _c295_aewc.has_method("get_airspeed_kmh"):
			c295_aewc_speed_kmh = float(_c295_aewc.call("get_airspeed_kmh"))
			if not is_finite(c295_aewc_speed_kmh) or absf(c295_aewc_speed_kmh) < 0.05:
				c295_aewc_speed_kmh = 0.0

	var hq179_pos: Vector2 = Vector2(433.0, 65.0)
	var hq179_heading: int = 180
	var hq179_speed_kmh: float = 0.0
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
				hq179_speed_kmh = float(htel.get("speed_kmh", 0.0))
				if not is_finite(hq179_speed_kmh) or absf(hq179_speed_kmh) < 0.05:
					hq179_speed_kmh = 0.0
				hq179_mode = str(htel.get("autopilot_mode", "manual"))
				var at_berth := bool(htel.get("at_home_berth", true))
				hq179_state = "Neo Cầu Cảng HQ-179" if (at_berth and absf(hq179_speed_kmh) < 1.0 and hq179_mode == "manual") else str(htel.get("autopilot_label", "Cơ Động Biển Đông"))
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

	var c4isr_tracks: Array = _empty_c4isr_tracks
	var c4_net := _resolve_c4isr_network()
	if c4_net != null and c4_net.has_method("get_active_tracks"):
		var trk_v: Variant = c4_net.call("get_active_tracks")
		if trk_v is Array:
			c4isr_tracks = trk_v as Array

	var ssn189_pos: Vector2 = Vector2(133.5, 58.0)
	var ssn189_heading: int = int(sub_tel.get("heading", 180)) % 360
	var ssn189_speed_kmh: float = float(sub_tel.get("speed_kmh", 0.0))
	if not is_finite(ssn189_speed_kmh) or absf(ssn189_speed_kmh) < 0.05:
		ssn189_speed_kmh = 0.0
	var ssn189_depth: float = float(sub_tel.get("depth", 0.0))
	var ssn189_mode: String = "moored"
	var ssn189_active_route: PackedVector2Array = _empty_route_xz
	if _ssn189 != null and is_instance_valid(_ssn189):
		var sgp := _ssn189.global_position
		ssn189_pos = Vector2(sgp.x, sgp.z)
		var sub_ap_mode := str(sub_tel.get("autopilot_mode", "")).strip_edges().to_lower()
		var sub_rth := (_ssn189.has_method("is_rth_active") and bool(_ssn189.call("is_rth_active"))) or sub_ap_mode == "return" or sub_ap_mode == "rth"
		if sub_rth:
			ssn189_mode = "rth"
		elif bool(sub_tel.get("autopilot_active", false)):
			ssn189_mode = "gps" if sub_ap_mode == "gps" else "patrol"
		elif bool(sub_tel.get("moored", false)):
			ssn189_mode = "moored"
		else:
			ssn189_mode = "manual"
		if _ssn189.has_method("get_active_route_xz"):
			var sr_v: Variant = _ssn189.call("get_active_route_xz")
			if sr_v is PackedVector2Array:
				ssn189_active_route = sr_v as PackedVector2Array

	var hq179_active_route: PackedVector2Array = _empty_route_xz
	if _hq179 != null and is_instance_valid(_hq179) and _hq179.has_method("get_active_route_xz"):
		var hr_v: Variant = _hq179.call("get_active_route_xz")
		if hr_v is PackedVector2Array:
			hq179_active_route = hr_v as PackedVector2Array

	var csb8002_active_route: PackedVector2Array = _empty_route_xz
	if _csb8002 != null and is_instance_valid(_csb8002) and _csb8002.has_method("get_active_route_xz"):
		var cr_v: Variant = _csb8002.call("get_active_route_xz")
		if cr_v is PackedVector2Array:
			csb8002_active_route = cr_v as PackedVector2Array

	var csb8005_active_route: PackedVector2Array = _empty_route_xz
	if _csb8005 != null and is_instance_valid(_csb8005) and _csb8005.has_method("get_active_route_xz"):
		var cr5_v: Variant = _csb8005.call("get_active_route_xz")
		if cr5_v is PackedVector2Array:
			csb8005_active_route = cr5_v as PackedVector2Array

	var express_pos: Vector2 = Vector2(-19.5, -22.0)
	var exp_v: Variant = fleet_pos.get("express_ferry", fleet_pos.get("express", null))
	if exp_v is Vector2:
		express_pos = exp_v as Vector2
	elif _surface_fleet != null and is_instance_valid(_surface_fleet) and _surface_fleet.has_method("get_express_ferry_pos_xz"):
		var ep_v: Variant = _surface_fleet.call("get_express_ferry_pos_xz")
		if ep_v is Vector2:
			express_pos = ep_v as Vector2
	var express_status: String = "Đậu Bến Đông"
	if _surface_fleet != null and is_instance_valid(_surface_fleet) and _surface_fleet.has_method("get_express_ferry_status"):
		express_status = str(_surface_fleet.call("get_express_ferry_status"))

	var cq01_pos: Vector2 = GameState.aux_pos if GameState != null else Vector2(106.0, -17.6)
	var cq01_heading: int = 45
	var cq01_speed_kmh: float = 0.0
	if GameState != null:
		var ad := GameState.aux_dir
		if ad.length_squared() > 0.0001:
			cq01_heading = int(round(fposmod(rad_to_deg(atan2(ad.x, -ad.y)), 360.0))) % 360
	var cq_node := _resolve_cq_boat()
	if cq_node != null and is_instance_valid(cq_node):
		if cq_node is Node3D:
			var cgp := (cq_node as Node3D).global_position
			cq01_pos = Vector2(cgp.x, cgp.z)
		if cq_node.has_method("get_vessel_telemetry_dict"):
			var cqt_v: Variant = cq_node.call("get_vessel_telemetry_dict")
			if cqt_v is Dictionary:
				var cqt := cqt_v as Dictionary
				cq01_heading = int(cqt.get("heading", cq01_heading)) % 360
				cq01_speed_kmh = float(cqt.get("speed_kmh", 0.0))
				if not is_finite(cq01_speed_kmh) or absf(cq01_speed_kmh) < 0.05:
					cq01_speed_kmh = 0.0

	var rhib_pos: Vector2 = csb_pos
	var rhib_deployed: bool = false
	var rhib_node := _resolve_csb_rhib()
	if rhib_node != null and is_instance_valid(rhib_node):
		if rhib_node.has_method("is_deployed"):
			rhib_deployed = bool(rhib_node.call("is_deployed"))
		if rhib_deployed and rhib_node is Node3D:
			var rgp := (rhib_node as Node3D).global_position
			rhib_pos = Vector2(rgp.x, rgp.z)

	var hq179_boat_pos: Vector2 = hq179_pos
	var hq179_boat_deployed: bool = (hq179_boat_state != "stowed_in_bay")
	var hb_node := _resolve_hq179_boat()
	if hb_node != null and is_instance_valid(hb_node):
		if hb_node.has_method("is_deployed"):
			hq179_boat_deployed = bool(hb_node.call("is_deployed"))
		if hq179_boat_deployed and hb_node is Node3D:
			var bgp := (hb_node as Node3D).global_position
			hq179_boat_pos = Vector2(bgp.x, bgp.z)

	var uav01_pos: Vector3 = Vector3(-116.0, 2.52, -274.5)
	var uav01_active: bool = false
	var uav01_status: String = "STANDBY"
	var uav_node := _resolve_airfield_uav()
	if uav_node != null and is_instance_valid(uav_node):
		if uav_node.has_method("fill_uav01_c4isr_unit"):
			uav_node.call("fill_uav01_c4isr_unit", _uav01_tmp_dict)
			var up_v: Variant = _uav01_tmp_dict.get("pos", uav01_pos)
			if up_v is Vector3:
				uav01_pos = up_v as Vector3
			uav01_active = bool(_uav01_tmp_dict.get("active", false))
			uav01_status = str(_uav01_tmp_dict.get("status", "STANDBY"))
		elif uav_node.has_method("get_aircraft_world_pos"):
			var up2_v: Variant = uav_node.call("get_aircraft_world_pos")
			if up2_v is Vector3:
				uav01_pos = up2_v as Vector3

	var casa212_pos: Vector3 = _casa212.get_aircraft_world_pos() if _casa212 != null else Vector3(16.0, 2.57, -294.0)
	var casa212_airborne: bool = false
	if _casa212 != null and is_instance_valid(_casa212):
		if _casa212.has_method("is_airborne"):
			casa212_airborne = bool(_casa212.call("is_airborne"))
		else:
			var c212_ph: int = int(_casa212.get("_phase"))
			casa212_airborne = (
				c212_ph == Casa212Aviation.Phase.CLIMB_OUT
				or c212_ph == Casa212Aviation.Phase.PATROL_ORBIT
				or c212_ph == Casa212Aviation.Phase.FINAL_APPROACH
				or (c212_ph == Casa212Aviation.Phase.TAKEOFF_ROLL and casa212_pos.y > Casa212Aviation.RWY_Y + 1.0)
			)

	var ec225_pos: Vector3 = _ec225.global_position if _ec225 != null else Vector3(128.0, 2.66, -266.0)
	var ec225_airborne: bool = false
	var ec225_heading: int = 45
	if _ec225 != null and is_instance_valid(_ec225):
		if _ec225.has_method("is_airborne"):
			ec225_airborne = bool(_ec225.call("is_airborne"))
		else:
			var ec_fm: int = int(_ec225.get("_flight_mode"))
			var ec_ph: int = int(_ec225.get("_phase"))
			ec225_airborne = (ec_fm != HelicopterEC225.FlightMode.PARKED and ec_ph >= HelicopterEC225.FlightPhase.HOVER_CHECK)
		var ec_yaw_v: Variant = _ec225.get("_cur_yaw")
		var ec_yaw: float = float(ec_yaw_v) if (ec_yaw_v is float or ec_yaw_v is int) else _ec225.rotation.y
		ec225_heading = int(round(fposmod(rad_to_deg(-ec_yaw), 360.0))) % 360

	var su30_1_pos: Vector3 = Vector3(43.0, 2.585, -378.0)
	var su30_1_heading: int = 155
	var su30_1_speed_kmh: float = 0.0
	var su30_1_phase: String = "Đậu QRA P-I"
	var su30_1_airborne: bool = false
	var su30_1_alt_m: float = 0.0
	var su30_2_pos: Vector3 = Vector3(77.0, 2.585, -378.0)
	var su30_2_heading: int = 205
	var su30_2_speed_kmh: float = 0.0
	var su30_2_phase: String = "Đậu QRA P-I"
	var su30_2_airborne: bool = false
	var su30_2_alt_m: float = 0.0
	var su30_ready_count: int = 0
	var su_sq: Node = get_su30_squadron()
	if su_sq != null and is_instance_valid(su_sq):
		if su_sq.has_method("get_squadron_status"):
			var sq_st_v: Variant = su_sq.call("get_squadron_status")
			if sq_st_v is Dictionary:
				var sq_st := sq_st_v as Dictionary
				su30_ready_count = clampi(int(sq_st.get("ready_count", 0)), 0, 2)
				var jets_v: Variant = sq_st.get("jets")
				if jets_v is Array:
					var jets_arr := jets_v as Array
					if jets_arr.size() >= 1 and jets_arr[0] is Dictionary:
						var j1 := jets_arr[0] as Dictionary
						var jp1: Variant = j1.get("pos", su30_1_pos)
						if jp1 is Vector3 and (jp1 as Vector3).is_finite():
							su30_1_pos = jp1 as Vector3
						var jy1 := float(j1.get("yaw", -PI + 0.436332))
						if is_finite(jy1):
							su30_1_heading = int(round(fposmod(rad_to_deg(-jy1), 360.0))) % 360
						su30_1_speed_kmh = float(j1.get("speed_kmh", 0.0))
						if not is_finite(su30_1_speed_kmh) or absf(su30_1_speed_kmh) < 0.05:
							su30_1_speed_kmh = 0.0
						su30_1_phase = str(j1.get("phase_vi", su30_1_phase))
						su30_1_airborne = bool(j1.get("airborne", false))
						var ja1 := float(j1.get("alt_m", 0.0))
						su30_1_alt_m = maxf(0.0, ja1) if is_finite(ja1) else 0.0
					if jets_arr.size() >= 2 and jets_arr[1] is Dictionary:
						var j2 := jets_arr[1] as Dictionary
						var jp2: Variant = j2.get("pos", su30_2_pos)
						if jp2 is Vector3 and (jp2 as Vector3).is_finite():
							su30_2_pos = jp2 as Vector3
						var jy2 := float(j2.get("yaw", PI - 0.436332))
						if is_finite(jy2):
							su30_2_heading = int(round(fposmod(rad_to_deg(-jy2), 360.0))) % 360
						su30_2_speed_kmh = float(j2.get("speed_kmh", 0.0))
						if not is_finite(su30_2_speed_kmh) or absf(su30_2_speed_kmh) < 0.05:
							su30_2_speed_kmh = 0.0
						su30_2_phase = str(j2.get("phase_vi", su30_2_phase))
						su30_2_airborne = bool(j2.get("airborne", false))
						var ja2 := float(j2.get("alt_m", 0.0))
						su30_2_alt_m = maxf(0.0, ja2) if is_finite(ja2) else 0.0

	var active_patrol_missions: Array = _empty_patrol_missions
	var active_patrol_sectors: Array = _empty_patrol_sectors
	var pm_snap: Node = get_patrol_manager()
	if pm_snap != null and is_instance_valid(pm_snap):
		if pm_snap.has_method("get_active_missions"):
			var am_v: Variant = pm_snap.call("get_active_missions")
			if am_v is Array:
				active_patrol_missions = am_v as Array
		if pm_snap.has_method("get_active_sector_overlays"):
			var as_v: Variant = pm_snap.call("get_active_sector_overlays")
			if as_v is Array:
				active_patrol_sectors = as_v as Array

	_fleet_snapshot["ssn189_status"] = str(sub_tel.get("mission_label", "Neo Cầu Nhánh 2 Tây"))
	_fleet_snapshot["ssn189_autopilot"] = bool(sub_tel.get("autopilot_active", false))
	_fleet_snapshot["ssn189_pos"] = ssn189_pos
	_fleet_snapshot["ssn189_heading"] = ssn189_heading
	_fleet_snapshot["ssn189_speed_kmh"] = ssn189_speed_kmh
	_fleet_snapshot["ssn189_depth"] = ssn189_depth
	_fleet_snapshot["ssn189_mode"] = ssn189_mode
	_fleet_snapshot["ssn189_active_route"] = ssn189_active_route
	_fleet_snapshot["hq179_pos"] = hq179_pos
	_fleet_snapshot["hq179_heading"] = hq179_heading
	_fleet_snapshot["hq179_speed_kmh"] = hq179_speed_kmh
	_fleet_snapshot["hq179_mode"] = hq179_mode
	_fleet_snapshot["hq179_state"] = hq179_state
	_fleet_snapshot["hq179_active_route"] = hq179_active_route
	_fleet_snapshot["hq179_boat_state"] = hq179_boat_state
	_fleet_snapshot["hq179_boat_label"] = hq179_boat_label
	_fleet_snapshot["hq179_boat_pos"] = hq179_boat_pos
	_fleet_snapshot["hq179_boat_deployed"] = hq179_boat_deployed
	_fleet_snapshot["ka27pl_pos"] = ka27pl_pos
	_fleet_snapshot["ka27pl_state"] = ka27pl_state
	_fleet_snapshot["ka27pl_status"] = ka27pl_status
	_fleet_snapshot["ka27pl_airborne"] = ka27pl_airborne
	_fleet_snapshot["csb8002_mode"] = csb_mode
	_fleet_snapshot["csb8002_pos"] = csb_pos
	_fleet_snapshot["csb8002_heading"] = csb_heading
	_fleet_snapshot["csb8002_state"] = csb_state
	_fleet_snapshot["csb8002_speed_kmh"] = csb_speed_kmh
	_fleet_snapshot["csb8002_active_route"] = csb8002_active_route
	_fleet_snapshot["csb8005_mode"] = csb5_mode
	_fleet_snapshot["csb8005_pos"] = csb5_pos
	_fleet_snapshot["csb8005_heading"] = csb5_heading
	_fleet_snapshot["csb8005_state"] = csb5_state
	_fleet_snapshot["csb8005_speed_kmh"] = csb5_speed_kmh
	_fleet_snapshot["csb8005_active_route"] = csb8005_active_route
	_fleet_snapshot["csb8005_rhib_pos"] = csb5_rhib_pos
	_fleet_snapshot["csb8005_rhib_deployed"] = csb5_rhib_deployed
	_fleet_snapshot["csb_heli_pos"] = csb_heli_pos
	_fleet_snapshot["csb_heli_airborne"] = csb_heli_airborne
	_fleet_snapshot["csb_heli_state"] = csb_heli_state
	_fleet_snapshot["csb_heli_status"] = csb_heli_status
	_fleet_snapshot["rhib_pos"] = rhib_pos
	_fleet_snapshot["rhib_deployed"] = rhib_deployed
	_fleet_snapshot["cq01_pos"] = cq01_pos
	_fleet_snapshot["cq01_heading"] = cq01_heading
	_fleet_snapshot["cq01_speed_kmh"] = cq01_speed_kmh
	_fleet_snapshot["express_pos"] = express_pos
	_fleet_snapshot["express_status"] = express_status
	_fleet_snapshot["hq375_pos"] = fleet_pos.get("hq375", Vector2(303.0, 58.0))
	_fleet_snapshot["hq561_status"] = _surface_fleet.get_hq561_status() if _surface_fleet != null else "Đang hải trình"
	_fleet_snapshot["hq561_pos"] = fleet_pos.get("hq561", Vector2(-66.0, 760.0))
	_fleet_snapshot["casa212_phase"] = _casa212.get_flight_phase() if _casa212 != null else "Đậu sân đỗ"
	_fleet_snapshot["casa212_pos"] = casa212_pos
	_fleet_snapshot["casa212_airborne"] = casa212_airborne
	_fleet_snapshot["ec225_status"] = _ec225.get_status_label() if _ec225 != null else "Sẵn sàng tại Sân đỗ H"
	_fleet_snapshot["ec225_pos"] = ec225_pos
	_fleet_snapshot["ec225_airborne"] = ec225_airborne
	_fleet_snapshot["ec225_heading"] = ec225_heading
	_fleet_snapshot["uav01_pos"] = uav01_pos
	_fleet_snapshot["uav01_active"] = uav01_active
	_fleet_snapshot["uav01_status"] = uav01_status
	_fleet_snapshot["dk1_heli_pos"] = dk1_heli_pos
	_fleet_snapshot["dk1_heli_phase"] = dk1_heli_phase
	_fleet_snapshot["dk1_heli_status"] = dk1_heli_status
	_fleet_snapshot["dk1_heli_airborne"] = dk1_heli_airborne
	_fleet_snapshot["dk1_heli_supplies_delivered"] = dk1_heli_supplies_delivered
	_fleet_snapshot["dk1_heli_dest_id"] = dk1_heli_dest_id
	_fleet_snapshot["c4isr_tracks"] = c4isr_tracks
	_fleet_snapshot["c295m_phase"] = c295m_phase
	_fleet_snapshot["c295m_pos"] = c295m_pos
	_fleet_snapshot["c295m_airborne"] = c295m_airborne
	_fleet_snapshot["c295m_speed_kmh"] = c295m_speed_kmh
	_fleet_snapshot["c295_aewc_phase"] = c295_aewc_phase
	_fleet_snapshot["c295_aewc_pos"] = c295_aewc_pos
	_fleet_snapshot["c295_aewc_airborne"] = c295_aewc_airborne
	_fleet_snapshot["c295_aewc_on_station"] = c295_aewc_on_station
	_fleet_snapshot["c295_aewc_speed_kmh"] = c295_aewc_speed_kmh
	_fleet_snapshot["su30_1_pos"] = su30_1_pos
	_fleet_snapshot["su30_1_heading"] = su30_1_heading
	_fleet_snapshot["su30_1_speed_kmh"] = su30_1_speed_kmh
	_fleet_snapshot["su30_1_phase"] = su30_1_phase
	_fleet_snapshot["su30_1_airborne"] = su30_1_airborne
	_fleet_snapshot["su30_1_alt_m"] = su30_1_alt_m
	_fleet_snapshot["su30_2_pos"] = su30_2_pos
	_fleet_snapshot["su30_2_heading"] = su30_2_heading
	_fleet_snapshot["su30_2_speed_kmh"] = su30_2_speed_kmh
	_fleet_snapshot["su30_2_phase"] = su30_2_phase
	_fleet_snapshot["su30_2_airborne"] = su30_2_airborne
	_fleet_snapshot["su30_2_alt_m"] = su30_2_alt_m
	_fleet_snapshot["su30_ready_count"] = su30_ready_count
	_fleet_snapshot["active_patrol_missions"] = active_patrol_missions
	_fleet_snapshot["active_patrol_sectors"] = active_patrol_sectors
	_fleet_snapshot["alert_active"] = _marine_base != null and _marine_base.is_combat_alert_active()
	_fleet_snapshot["fleet_formation"] = fleet_formation
	_fleet_snapshot["fleet_formation_label"] = fleet_formation_label
	_fleet_snapshot["fleet_roe"] = fleet_roe
	_fleet_snapshot["fleet_roe_label"] = fleet_roe_label
	_fleet_snapshot["fleet_waypoints"] = fleet_waypoints
	_fleet_snapshot["fleet_kilo_target_depth"] = fleet_kilo_target_depth
	_fleet_snapshot["fleet_progress_summary"] = fleet_progress_summary
	return _fleet_snapshot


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
# LOGISTICS WAREHOUSE 9-ROUTE KAMAZ-65224 HAULING SYSTEM (6 ISLAND + 3 OIL DEPOT)
# State machine: IDLE -> TO_PICKUP -> TO_DROPOFF -> COMPLETE
# ==============================================================================
func get_logistics_missions_catalog() -> Array[Dictionary]:
	return LOGISTICS_MISSIONS


func _find_logistics_mission_def(mission_id: String) -> Dictionary:
	for m: Dictionary in LOGISTICS_MISSIONS:
		if str(m["id"]) == mission_id:
			return m
	return {}


func _pick_recommended_logistics_mission_id(force_cycle: bool = false) -> String:
	var n := LOGISTICS_MISSIONS.size()
	if n <= 0:
		return ""
	var start_cursor := _logistics_mission_cursor % n
	if force_cycle or GameState == null:
		var active_idx := -1
		if not _logistics_active_id.is_empty():
			for i in range(n):
				if str(LOGISTICS_MISSIONS[i]["id"]) == _logistics_active_id:
					active_idx = i
					break
		var next_idx := ((active_idx + 1) % n) if active_idx >= 0 else start_cursor
		for step in range(n):
			var cand_idx := (next_idx + step) % n
			var cand_id := str(LOGISTICS_MISSIONS[cand_idx]["id"])
			if cand_id == _logistics_active_id and n > 1:
				continue
			_logistics_mission_cursor = (cand_idx + 1) % n
			return cand_id
		_logistics_mission_cursor = (start_cursor + 1) % n
		return str(LOGISTICS_MISSIONS[start_cursor]["id"])
	var best_idx := start_cursor
	var best_id := str(LOGISTICS_MISSIONS[best_idx]["id"])
	var lowest_val := 101
	var found_lowest := false
	for offset in range(n):
		var idx := (start_cursor + offset) % n
		var m := LOGISTICS_MISSIONS[idx]
		var mid := str(m["id"])
		if n > 1 and (mid == _logistics_last_completed_id or mid == _logistics_active_id):
			continue
		var sk := str(m["stock_key"])
		var sval := GameState.get_warehouse_stock(sk)
		if not found_lowest or sval < lowest_val:
			lowest_val = sval
			best_id = mid
			best_idx = idx
			found_lowest = true
	_logistics_mission_cursor = (best_idx + 1) % n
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
		var is_switching := (_logistics_stage != "IDLE" and not _logistics_active_id.is_empty())
		target_id = _pick_recommended_logistics_mission_id(is_switching)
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
		var idle_msg := "[HẬU CẦN] Chưa có lệnh vận chuyển. Hãy mở Tablet -> Nhiệm Vụ -> Phê Duyệt để nhận chuyến hàng KamAZ-65224!"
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
# Tier 2: Periodic Routine Official Dossiers (capped at MAX_PENDING_ROUTINE_DOSSIERS = 3)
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
	if GameState == null or not is_instance_valid(GameState):
		return false
	if GameState._session_play_time_s < OFFSHORE_RESCUE_MIN_SESSION_SEC:
		return false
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


func _is_rig_storm_evac_urgent() -> bool:
	if IslandLifeEvents == null or not is_instance_valid(IslandLifeEvents):
		return false
	if bool(IslandLifeEvents.get("storm_prep_rig_evac")):
		return false
	if OilGasManager != null and is_instance_valid(OilGasManager) and bool(OilGasManager.get("rig_evacuated")):
		return false
	var st := IslandLifeEvents.storm_stage
	if st == 1 or st == 2:
		return true
	if GameState != null and int(GameState.get("wave_scale_level")) >= 4:
		return true
	return false


func _is_oil_medevac_urgent() -> bool:
	if IslandLifeEvents == null or not is_instance_valid(IslandLifeEvents):
		return false
	if not bool(IslandLifeEvents.get("oil_medevac_active")):
		return false
	if bool(IslandLifeEvents.get("oil_medevac_dispatched")):
		return false
	return true


func _compute_urgent_count_zero_alloc() -> int:
	var c := 0
	if OilGasManager != null and is_instance_valid(OilGasManager):
		if bool(OilGasManager.get("blowout_alert_active")):
			if not _deferred_urgent_until.has("urgent_oil_blowout") or not _is_urgent_deferred("urgent_oil_blowout", "blowout_%d" % int(OilGasManager.get("blowout_well_idx"))):
				c += 1
	if IslandLifeEvents != null and is_instance_valid(IslandLifeEvents):
		if _is_oil_medevac_urgent():
			if not _deferred_urgent_until.has("urgent_oil_medevac") or not _is_urgent_deferred("urgent_oil_medevac", "oilmed_%d" % int(IslandLifeEvents.get("oil_medevac_completed_count"))):
				c += 1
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
		if _is_rig_storm_evac_urgent():
			if not _deferred_urgent_until.has("urgent_storm_rig_evac") or not _is_urgent_deferred("urgent_storm_rig_evac", "rigevac_%d_%d" % [IslandLifeEvents.storm_completed_count, GameState.day_count if GameState != null else 1]):
				c += 1
		if _is_offshore_rescue_pending():
			if not _deferred_urgent_until.has("urgent_offshore_rescue") or not _is_urgent_deferred("urgent_offshore_rescue", "qng918"):
				c += 1
	if _has_live_c4isr_urgent_packet():
		c += 1
	return c


func _sync_approval_counts_if_changed(force_emit: bool = false) -> void:
	var urgent := _compute_urgent_count_zero_alloc()
	var pending := urgent + _routine_dossiers.size() + _personnel_dossiers.size()
	if force_emit or pending != _last_emitted_pending or urgent != _last_emitted_urgent:
		_last_emitted_pending = pending
		_last_emitted_urgent = urgent
		approvals_changed.emit(pending, urgent)


func get_approval_counts() -> Dictionary:
	var urgent := _compute_urgent_count_zero_alloc()
	var routine := _routine_dossiers.size()
	var personnel := _personnel_dossiers.size()
	return {
		"pending": urgent + routine + personnel,
		"urgent": urgent,
		"routine": routine,
		"personnel": personnel,
	}


func get_pending_approvals() -> Array[Dictionary]:
	var result: Array[Dictionary] = []

	# ---- TIER 1: LIVE URGENT (ALWAYS PINNED AT TOP) ----
	# 1-OIL-A. Offshore Oil Rig Wellhead Overpressure / Blowout Alert
	if OilGasManager != null and is_instance_valid(OilGasManager) and bool(OilGasManager.get("blowout_alert_active")):
		var b_widx := int(OilGasManager.get("blowout_well_idx"))
		var b_tok := "blowout_%d" % b_widx
		if not _is_urgent_deferred("urgent_oil_blowout", b_tok):
			var well_lbl := "WELL-%02d" % (maxi(b_widx, 0) + 1)
			result.append({
				"id": "urgent_oil_blowout",
				"tier": 1,
				"urgent": true,
				"category": "rig_emergency",
				"icon": "warning",
				"badge": "KHẨN CẤP · SỰ CỐ GIÀN KHOAN",
				"title": "Báo Động Áp Suất Cao Đầu Giếng %s · Giàn Đại Hùng-TS" % well_lbl,
				"sender": "Phòng SCADA Dầu Khí & Kỹ Sư HSE Giàn Khoan",
				"summary": "Cảm biến SCADA ghi nhận áp suất giếng %s vượt ngưỡng nguy hiểm! Đề nghị Thủ Trưởng duyệt khóa BOP/ESD từ xa hoặc ghim GPS ra Phòng CCR Giàn Đại Hùng-TS trực tiếp khống chế." % well_lbl,
				"approve_label": "Khóa BOP / ESD Từ Xa",
				"defer_label": "Tạm Hoãn",
				"actions": [
					{"id": "remote_bop_esd", "label": "Khóa BOP / ESD Từ Xa"},
					{"id": "manual_rig_override", "label": "Ghim GPS Tới CCR Giàn"},
				],
				"meta": {"token": b_tok, "well_idx": b_widx, "pos": Vector3(210.0, 19.65, 2629.25)},
			})

	# 1-OIL-B. Offshore Oil Rig Engineer MEDEVAC Emergency
	if _is_oil_medevac_urgent():
		var om_tok := "oilmed_%d" % int(IslandLifeEvents.get("oil_medevac_completed_count"))
		if not _is_urgent_deferred("urgent_oil_medevac", om_tok):
			var om_case := str(IslandLifeEvents.get("oil_medevac_case_title"))
			if om_case.is_empty():
				om_case = "Kỹ sư Giàn Đại Hùng-TS gặp tai nạn cần đưa gấp về Bệnh Xá"
			result.append({
				"id": "urgent_oil_medevac",
				"tier": 1,
				"urgent": true,
				"category": "rig_emergency",
				"icon": "sos",
				"badge": "KHẨN CẤP · CẤP CỨU GIÀN",
				"title": "Cấp Cứu Kỹ Sư Ngoài Giàn Khoan Đại Hùng-TS",
				"sender": "Bệnh Viện Quân Dân Y & Phòng SCADA Giàn Đại Hùng-TS",
				"summary": "Tình trạng: %s. Đề nghị Thủ Trưởng lệnh trực thăng hải quân VN-8618 bay cấp cứu ngay hoặc ghim GPS tới Bãi đáp H tự lái EC-225!" % om_case,
				"approve_label": "Điều Trực Thăng VN-8618",
				"defer_label": "Tạm Hoãn",
				"actions": [
					{"id": "dispatch_heli", "label": "Điều Trực Thăng VN-8618"},
					{"id": "self_fly_ec225", "label": "Ghim GPS Tự Lái EC-225"},
				],
				"meta": {"token": om_tok, "case_title": om_case, "pos": Vector3(220.0, 24.50, 2600.0), "helipad_pos": Vector3(128.0, 2.66, -266.0)},
			})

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
					"sender": "Bệnh Viện Quân Dân Y & Nhà Ga Hàng Không",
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
					var card_badge := "KHẨN CẤP · C4ISR"
					var card_title := "Báo Cáo Mục Tiêu: %s (%s)" % [cs, dom]
					var actions_arr: Array[Dictionary] = []
					if ttype == "CIVIL-UNID":
						primary_act = "verify_civil_atc"
						primary_lbl = "Xác Minh IFF (ATC)"
						actions_arr = [
							{"id": "verify_civil_atc", "label": "Xác Minh IFF (ATC)"},
							{"id": "scramble_su30", "label": "Xuất Kích Su-30MK2"},
							{"id": "scramble_aewc", "label": "Cất Cánh AEW&C"},
						]
					elif ttype == "BOGEY-RIG":
						primary_act = "intercept_csb8002"
						primary_lbl = "Cử CSB 8002 Ngăn Chặn"
						card_badge = "KHẨN CẤP · AN NINH GIÀN KHOAN"
						card_title = "Tàu Lạ Xâm Nhập Giàn Đại Hùng-TS: %s" % cs
						actions_arr = [
							{"id": "intercept_csb8002", "label": "Cử CSB 8002 Ngăn Chặn"},
							{"id": "scramble_su30", "label": "Xuất Kích Su-30MK2"},
							{"id": "escort_hq179_rig", "label": "Cử HQ-179 Hộ Tống Giàn"},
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
							{"id": "scramble_su30", "label": "Xuất Kích Su-30MK2"},
							{"id": "scramble_aewc", "label": "Cất Cánh AEW&C"},
						]
					var pkt_pos: Vector3 = pkt.get("pos", Vector3(220.0, 0.0, 2620.0) if ttype == "BOGEY-RIG" else Vector3(0.0, 0.0, -240.0)) as Vector3
					result.append({
						"id": "urgent_c4isr",
						"tier": 1,
						"urgent": true,
						"category": "c4isr",
						"icon": "radar",
						"badge": card_badge,
						"title": card_title,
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
							"type": ttype,
							"pos": pkt_pos,
							"default_action": primary_act,
							"can_scramble_su30": (dom == "AIR" or ttype == "BOGEY-RIG"),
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

		# 1C-4. 4th Storm Preparedness / Rough Sea Action: Offshore Oil Rig ESD & Evacuation
		if _is_rig_storm_evac_urgent():
			var re_tok := "rigevac_%d_%d" % [IslandLifeEvents.storm_completed_count, GameState.day_count if GameState != null else 1]
			if not _is_urgent_deferred("urgent_storm_rig_evac", re_tok):
				result.append({
					"id": "urgent_storm_rig_evac",
					"tier": 1,
					"urgent": true,
					"category": "rig_emergency",
					"icon": "storm",
					"badge": "KHẨN CẤP · SƠ TÁN GIÀN",
					"title": "Lệnh Khóa ESD & Sơ Tán Kỹ Sư Giàn Đại Hùng-TS",
					"sender": "Chi Nhánh Dầu Khí & Trạm Khí Tượng Trường Sa",
					"summary": "Sóng gió cấp cao / bão nhiệt đới đe dọa trực tiếp Giàn Đại Hùng-TS! Đề nghị khóa khẩn cấp ESD, cử trực thăng VN-8618 đón toàn bộ kỹ sư về đảo & điều CSB 8002 ứng trực.",
					"approve_label": "Khóa ESD & Sơ Tán Giàn",
					"defer_label": "Tạm Hoãn",
					"actions": [{"id": "evacuate_oil_rig", "label": "Khóa ESD & Sơ Tán Giàn"}],
					"meta": {"token": re_tok, "prep_id": "evacuate_oil_rig", "pos": Vector3(220.0, 24.50, 2600.0)},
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

	# ---- TIER 2A: PERSONNEL PROMOTION DOSSIERS (CAPPED AT MAX 4, INDEPENDENT OF ROUTINE!) ----
	for pd: Dictionary in _personnel_dossiers:
		var pd_copy: Dictionary = pd.duplicate(true)
		var pmeta_v: Variant = pd_copy.get("meta")
		if pmeta_v is Dictionary:
			var pmeta := pmeta_v as Dictionary
			var pid := str(pmeta.get("npc_id", ""))
			if _personnel_records.has(pid):
				pmeta["pos"] = _resolve_soldier_world_pos(_personnel_records[pid] as Dictionary)
		result.append(pd_copy)

	# ---- TIER 2B: PERIODIC ROUTINE OFFICIAL DOSSIERS (CAPPED AT MAX 3) ----
	for rd: Dictionary in _routine_dossiers:
		result.append(rd.duplicate(true))

	return result


func approve_dossier(id: String, action: String = "approve") -> Dictionary:
	var clean_id := id.strip_edges()
	var clean_action := action.strip_edges().to_lower()
	if clean_action.is_empty():
		clean_action = "approve"

	# ---- TIER 1 LIVE URGENT HANDLERS ----
	if clean_id == "urgent_oil_blowout":
		if OilGasManager == null or not is_instance_valid(OilGasManager):
			return _approval_result(false, clean_id, clean_action, 1, "[PHÊ DUYỆT] Hệ thống SCADA Dầu khí chưa sẵn sàng.")
		var b_widx := int(OilGasManager.get("blowout_well_idx"))
		var b_tok := "blowout_%d" % b_widx
		_deferred_urgent_until.erase("urgent_oil_blowout")
		if clean_action == "manual_rig_override":
			if GameState != null:
				GameState.set_gps_pin("CCR Giàn Đại Hùng-TS · Khống Chế Áp Suất", Vector3(210.0, 19.65, 2629.25), "oil_rig")
			var pin_msg := "[DẦU KHÍ] Đã ghim GPS tới Phòng Điều Khiển CCR Giàn Đại Hùng-TS (210, 2629)! Thủ Trưởng có thể bay EC-225 hoặc chạy xuồng CQ-01 ra trực tiếp xử lý sự cố."
			command_announced.emit(pin_msg)
			_deferred_urgent_tokens["urgent_oil_blowout"] = b_tok
			_deferred_urgent_until["urgent_oil_blowout"] = _approval_elapsed + URGENT_DEFER_COOLDOWN_SEC
			_sync_approval_counts_if_changed(true)
			return _approval_result(true, clean_id, "manual_rig_override", 1, pin_msg)
		if OilGasManager.has_method("resolve_blowout_alert"):
			OilGasManager.call("resolve_blowout_alert", false)
		if GameState != null:
			GameState.add_prestige(2.0)
			GameState.add_morale(2.0)
		var bop_msg := "[DẦU KHÍ · SCADA] Đã kích hoạt khóa van chống phun trào BOP / ESD từ xa thành công trên Giàn Đại Hùng-TS (+2 Uy tín · +2 Quân Dân)!"
		command_announced.emit(bop_msg)
		_sync_approval_counts_if_changed(true)
		return _approval_result(true, clean_id, "remote_bop_esd", 1, bop_msg)

	if clean_id == "urgent_oil_medevac":
		if IslandLifeEvents == null or not is_instance_valid(IslandLifeEvents):
			return _approval_result(false, clean_id, clean_action, 1, "[PHÊ DUYỆT] Hệ thống cấp cứu giàn khoan chưa sẵn sàng.")
		var om_tok := "oilmed_%d" % int(IslandLifeEvents.get("oil_medevac_completed_count"))
		if clean_action == "self_fly_ec225":
			_deferred_urgent_until.erase("urgent_oil_medevac")
			if GameState != null:
				GameState.set_gps_pin("Bãi Đáp H · EC-225 Cấp Cứu Giàn Khoan", Vector3(128.0, 2.66, -266.0), "helicopter")
			var fly_msg := "[CẤP CỨU GIÀN KHOAN] Đã ghim GPS tới Bãi Đáp H (128, -266)! Thủ Trưởng có thể lên trực thăng EC-225 tự bay thẳng ra Giàn Đại Hùng-TS đón bệnh nhân."
			command_announced.emit(fly_msg)
			_deferred_urgent_tokens["urgent_oil_medevac"] = om_tok
			_deferred_urgent_until["urgent_oil_medevac"] = _approval_elapsed + URGENT_DEFER_COOLDOWN_SEC
			_sync_approval_counts_if_changed(true)
			return _approval_result(true, clean_id, "self_fly_ec225", 1, fly_msg)
		var dispatched := false
		if OilGasManager != null and is_instance_valid(OilGasManager) and OilGasManager.has_method("request_crew_heli_sortie"):
			dispatched = bool(OilGasManager.call("request_crew_heli_sortie", "rig_medevac"))
		if not dispatched:
			var busy_om_msg := "[CẤP CỨU GIÀN KHOAN] VN-8618 đang bận bay nhiệm vụ khác hoặc bị thời tiết giữ chân - vui lòng thử lại hoặc tự lái EC-225!"
			command_announced.emit(busy_om_msg)
			return _approval_result(false, clean_id, "dispatch_heli", 1, busy_om_msg)
		_deferred_urgent_until.erase("urgent_oil_medevac")
		if IslandLifeEvents.has_method("mark_oil_medevac_dispatched"):
			IslandLifeEvents.call("mark_oil_medevac_dispatched")
		var go_om_msg := "[CẤP CỨU GIÀN KHOAN] Đã điều trực thăng hải quân VN-8618 cất cánh bay ra Giàn Đại Hùng-TS đón bệnh nhân về Bệnh Xá Trường Sa!"
		command_announced.emit(go_om_msg)
		_sync_approval_counts_if_changed(true)
		return _approval_result(true, clean_id, "dispatch_heli", 1, go_om_msg)

	if clean_id == "urgent_medevac":
		if IslandLifeEvents == null or not is_instance_valid(IslandLifeEvents):
			return _approval_result(false, clean_id, clean_action, 1, "[PHÊ DUYỆT] Hệ thống MEDEVAC chưa sẵn sàng.")
		_deferred_urgent_until.erase("urgent_medevac")
		var res := IslandLifeEvents.confirm_medevac_transfer("tablet")
		_sync_approval_counts_if_changed(true)
		return _approval_result(bool(res.get("ok", true)), clean_id, clean_action, 1, str(res.get("toast", "")))

	if clean_id == "urgent_c4isr":
		var c4 := _resolve_c4isr_network()
		if clean_action == "scramble_su30":
			var sq_c4 := get_su30_squadron()
			if c4 != null and is_instance_valid(c4) and c4.has_method("approve_hq_response"):
				if sq_c4 != null and c4.has_method("bind_su30_squadron") and c4.get("_su30_squadron_ref") == null:
					c4.call("bind_su30_squadron", sq_c4)
				var pkt_su_v: Variant = c4.call("get_latest_hq_packet") if c4.has_method("get_latest_hq_packet") else {}
				var pkt_su: Dictionary = pkt_su_v as Dictionary if pkt_su_v is Dictionary else {}
				var tid_su := str(pkt_su.get("track_id", ""))
				_deferred_urgent_until.erase("urgent_c4isr")
				var su_res_v: Variant = c4.call("approve_hq_response", tid_su, "scramble_su30", true)
				var su_res: Dictionary = su_res_v as Dictionary if su_res_v is Dictionary else {}
				var su_ok := bool(su_res.get("ok", false))
				if su_ok:
					play_sonar_ping()
					invalidate_fleet_snapshot()
					fleet_status_changed.emit()
				_sync_approval_counts_if_changed(true)
				return _approval_result(su_ok, clean_id, "scramble_su30", 1, str(su_res.get("toast", "")))
			if sq_c4 != null and is_instance_valid(sq_c4) and sq_c4.has_method("scramble_intercept"):
				_deferred_urgent_until.erase("urgent_c4isr")
				var dir_ok := bool(sq_c4.call("scramble_intercept", "", true))
				var dir_msg := (
					"[HQ -> BIÊN ĐỘI SU-30MK2] Đã lệnh xuất kích khẩn cấp QRA biên đội Su-30MK2 (8581/8582) đánh chặn mục tiêu!"
					if dir_ok else
					"[HQ -> BIÊN ĐỘI SU-30MK2] Biên đội Su-30MK2 đang tái trang bị hoặc tạm hoãn do thời tiết!"
				)
				if dir_ok:
					play_sonar_ping()
					invalidate_fleet_snapshot()
					fleet_status_changed.emit()
				command_announced.emit(dir_msg)
				_sync_approval_counts_if_changed(true)
				return _approval_result(dir_ok, clean_id, "scramble_su30", 1, dir_msg)
			return _approval_result(false, clean_id, clean_action, 1, "[PHÊ DUYỆT] Chưa kết nối được biên đội tiêm kích Su-30MK2 hoặc mạng C4ISR.")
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

	if clean_id in ["urgent_storm_shelter_boats", "urgent_storm_brace_roofs", "urgent_storm_rescue_standby", "urgent_storm_rig_evac", "urgent_storm_prep"]:
		if IslandLifeEvents == null or not is_instance_valid(IslandLifeEvents):
			return _approval_result(false, clean_id, clean_action, 1, "[PHÊ DUYỆT] Hệ thống ứng phó bão chưa sẵn sàng.")
		var prep_id := ""
		if clean_id == "urgent_storm_shelter_boats":
			prep_id = "shelter_boats"
		elif clean_id == "urgent_storm_brace_roofs":
			prep_id = "brace_roofs"
		elif clean_id == "urgent_storm_rescue_standby":
			prep_id = "rescue_standby"
		elif clean_id == "urgent_storm_rig_evac":
			prep_id = "evacuate_oil_rig"
		elif clean_action in ["shelter_boats", "brace_roofs", "rescue_standby", "evacuate_oil_rig"]:
			prep_id = clean_action
		elif not IslandLifeEvents.storm_prep_boats:
			prep_id = "shelter_boats"
		elif not IslandLifeEvents.storm_prep_roofs:
			prep_id = "brace_roofs"
		elif not IslandLifeEvents.storm_prep_rescue:
			prep_id = "rescue_standby"
		else:
			prep_id = "evacuate_oil_rig"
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

	# ---- TIER 2A PERSONNEL PROMOTION DOSSIER HANDLERS ----
	var p_idx := -1
	for i in range(_personnel_dossiers.size()):
		if str(_personnel_dossiers[i].get("id", "")) == clean_id:
			p_idx = i
			break
	if p_idx >= 0:
		return _handle_personnel_dossier_action(p_idx, clean_id, clean_action)

	# ---- TIER 2B ROUTINE DOSSIER HANDLERS ----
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

	# Guard FSO export clearance until FSO Truong Sa-01 holds >= 25% crude oil cargo!
	if kind == "oil_fso_export_clearance":
		var cur_cargo := float(OilGasManager.get("fso_cargo_pct")) if (OilGasManager != null and is_instance_valid(OilGasManager)) else 0.0
		if cur_cargo < 25.0:
			var wait_fso_msg := "[PHÊ DUYỆT · DẦU KHÍ] Tàu kho nổi FSO Trường Sa-01 hiện mới đạt %.1f%% bồn chứa (cần >= 25%% để xuất bán dầu thô)!" % cur_cargo
			command_announced.emit(wait_fso_msg)
			return _approval_result(false, clean_id, clean_action, 2, wait_fso_msg)

	# Guard oil rig crew rotation: do NOT consume dossier if VN-8618 is busy or storm-held!
	if kind == "oil_rig_crew_rotation":
		var crew_dispatched := false
		if OilGasManager != null and is_instance_valid(OilGasManager) and OilGasManager.has_method("request_crew_heli_sortie"):
			crew_dispatched = bool(OilGasManager.call("request_crew_heli_sortie", "crew_change"))
		if not crew_dispatched:
			var wait_heli_msg := "[PHÊ DUYỆT · ĐỔI CA GIÀN] VN-8618 đang bận bay nhiệm vụ khác hoặc bị thời tiết giữ chân - chưa thể cất cánh đổi ca, vui lòng thử lại sau!"
			command_announced.emit(wait_heli_msg)
			return _approval_result(false, clean_id, clean_action, 2, wait_heli_msg)

	# Guard Tier 2 Air-Sea Patrol dossiers: dispatch BEFORE consuming dossier so storm hold or full queue keeps dossier pending!
	var patrol_dispatch_res: Dictionary = {}
	var patrol_already_announced := false
	if kind == "patrol_adiz_su30" or kind == "patrol_joint_sea":
		var pm_app := get_patrol_manager()
		var target_mtype := "CAP_ADIZ" if kind == "patrol_adiz_su30" else "JOINT_AIR_SEA"
		var target_sec := "north_adiz" if kind == "patrol_adiz_su30" else "archipelago"
		if pm_app != null and pm_app.has_method("dispatch_mission"):
			var pdr_v: Variant = pm_app.call("dispatch_mission", target_mtype, target_sec, {"pair_mode": true})
			if pdr_v is Dictionary:
				patrol_dispatch_res = pdr_v as Dictionary
			var pdr_err := str(patrol_dispatch_res.get("error", ""))
			if bool(patrol_dispatch_res.get("ok", false)) or pdr_err in ["duplicate_mission", "max_concurrent_reached", "storm_hold", "su30_unavailable", "recon_unavailable", "sea_assets_unavailable", "joint_assets_unavailable"]:
				patrol_already_announced = true
			if not bool(patrol_dispatch_res.get("ok", false)):
				var p_fail_msg := str(patrol_dispatch_res.get("toast", "[PHÊ DUYỆT · TUẦN TRA] Chưa thể triển khai nhiệm vụ tuần tra lúc này."))
				if not patrol_already_announced:
					command_announced.emit(p_fail_msg)
				return _approval_result(false, clean_id, clean_action, 2, p_fail_msg)
		else:
			var sq_fb := get_su30_squadron()
			var fb_ok := false
			if sq_fb != null and sq_fb.has_method("scramble_cap"):
				fb_ok = bool(sq_fb.call("scramble_cap", target_sec, true))
			if kind == "patrol_joint_sea" and _hq179 != null and is_instance_valid(_hq179) and _hq179.has_method("start_autopilot_patrol"):
				_clear_fleet_ship_orders("hq179")
				_hq179.call("start_autopilot_patrol")
				fb_ok = true
			if not fb_ok:
				var no_pm_msg := "[PHÊ DUYỆT · TUẦN TRA] Hệ thống điều phối tuần tra & biên đội Su-30MK2 chưa sẵn sàng triển khai lúc này."
				command_announced.emit(no_pm_msg)
				return _approval_result(false, clean_id, clean_action, 2, no_pm_msg)
			patrol_dispatch_res = {
				"ok": true,
				"toast": (
					"[PHÊ DUYỆT · KHÔNG QUÂN QRA] Đã xuất kích biên đội Su-30MK2 (8581/8582) bay tuần tra phòng không CAP Bắc ADIZ!"
					if kind == "patrol_adiz_su30" else
					"[PHÊ DUYỆT · HIỆP ĐỒNG] Đã triển khai tuần tra hiệp đồng Không - Hải quân toàn Quần đảo Trường Sa!"
				),
			}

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
		"oil_fso_export_clearance":
			var exported := false
			if OilGasManager != null and is_instance_valid(OilGasManager) and OilGasManager.has_method("start_fso_export"):
				exported = bool(OilGasManager.call("start_fso_export"))
			if exported:
				toast_msg = "[PHÊ DUYỆT · DẦU KHÍ] Đã duyệt xuất bán lô dầu thô từ tàu kho nổi FSO Trường Sa-01 (+5 Uy tín · +5 Quân Dân · +12% Dầu DO kho đảo)!"
			else:
				toast_msg = "[PHÊ DUYỆT · DẦU KHÍ] Đã chuyển lệnh xuất bán dầu thô sang Phòng Điều độ FSO Trường Sa-01."
			command_announced.emit(toast_msg)
		"oil_fuel_subsidy_transfer":
			if GameState != null:
				GameState.add_warehouse_stock("fuel", 14)
				GameState.add_morale(3.0)
				GameState.add_prestige(2.0)
			toast_msg = "[PHÊ DUYỆT · DẦU KHÍ] Đã bơm cấp bù +14% Dầu DO từ Cụm Dầu Khí vào kho dự trữ Đảo Trường Sa Lớn (+2 Uy tín · +3 Quân Dân)!"
			command_announced.emit(toast_msg)
		"oil_rig_crew_rotation":
			if GameState != null:
				GameState.add_prestige(3.0)
				GameState.add_morale(3.0)
			toast_msg = "[PHÊ DUYỆT · ĐỔI CA GIÀN] Đã điều trực thăng hải quân VN-8618 bay đổi ca luân phiên kíp kỹ sư Giàn Đại Hùng-TS (+3 Uy tín · +3 Quân Dân)!"
			command_announced.emit(toast_msg)
		"oil_bop_maintenance":
			var bop_awarded := false
			if OilGasManager != null and is_instance_valid(OilGasManager) and OilGasManager.has_method("perform_bop_maintenance"):
				bop_awarded = bool(OilGasManager.call("perform_bop_maintenance"))
			if bop_awarded:
				toast_msg = "[PHÊ DUYỆT · AN TOÀN HSE] Đã hoàn tất kiểm định & bảo dưỡng cụm van chống phun trào BOP 6 giếng tại Giàn Đại Hùng-TS (+4 Uy tín)!"
			else:
				toast_msg = "[PHÊ DUYỆT · AN TOÀN HSE] Đã kiểm tra định kỳ cụm van chống phun trào BOP 6 giếng tại Giàn Đại Hùng-TS (áp suất và độ kín ổn định)."
			command_announced.emit(toast_msg)
		"patrol_adiz_su30":
			started_mission = patrol_dispatch_res
			toast_msg = str(patrol_dispatch_res.get("toast", "[PHÊ DUYỆT · KHÔNG QUÂN QRA] Đã duyệt lệnh xuất kích biên đội Su-30MK2 tuần tra CAP Bắc ADIZ!"))
			invalidate_fleet_snapshot()
			fleet_status_changed.emit()
			if not patrol_already_announced:
				command_announced.emit(toast_msg)
		"patrol_joint_sea":
			started_mission = patrol_dispatch_res
			toast_msg = str(patrol_dispatch_res.get("toast", "[PHÊ DUYỆT · HIỆP ĐỒNG] Đã duyệt lệnh tuần tra hiệp đồng Không - Hải quân toàn Quần đảo Trường Sa!"))
			invalidate_fleet_snapshot()
			fleet_status_changed.emit()
			if not patrol_already_announced:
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
		if clean_id == "urgent_oil_blowout" and OilGasManager != null:
			tok = "blowout_%d" % int(OilGasManager.get("blowout_well_idx"))
		elif clean_id == "urgent_oil_medevac" and IslandLifeEvents != null:
			tok = "oilmed_%d" % int(IslandLifeEvents.get("oil_medevac_completed_count"))
		elif clean_id == "urgent_storm_rig_evac" and IslandLifeEvents != null:
			tok = "rigevac_%d_%d" % [IslandLifeEvents.storm_completed_count, GameState.day_count if GameState != null else 1]
		elif clean_id == "urgent_medevac" and IslandLifeEvents != null:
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

	# Tier 2A personnel promotion dossier defer -> cool down 1 day cleanly
	for i in range(_personnel_dossiers.size()):
		if str(_personnel_dossiers[i].get("id", "")) == clean_id:
			var pd := _personnel_dossiers[i]
			var p_title := str(pd.get("title", clean_id))
			var pmeta_v: Variant = pd.get("meta")
			if pmeta_v is Dictionary:
				var p_npc_id := str((pmeta_v as Dictionary).get("npc_id", ""))
				if _personnel_records.has(p_npc_id):
					var rec := _personnel_records[p_npc_id] as Dictionary
					var cur_day := GameState.day_count if GameState != null else 1
					rec["rejected_until_day"] = cur_day + 1
			_personnel_dossiers.remove_at(i)
			var p_msg := "[PHÒNG QUÂN LỰC] Đã hoãn (1 ngày) tờ trình: %s." % p_title
			command_announced.emit(p_msg)
			_emit_personnel_changed()
			_sync_approval_counts_if_changed(true)
			return _approval_result(true, clean_id, "defer", 2, p_msg)

	# Tier 2B routine defer -> dismiss cleanly from active queue so fresh dossiers can arrive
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
		"personnel": int(counts.get("personnel", 0)),
	}


func _seed_initial_routine_dossiers() -> void:
	_routine_dossiers.clear()
	_routine_seq = 1
	_routine_template_cursor = 0
	_routine_spawn_timer = 0.0
	_routine_last_tpl_idx = -1
	_routine_shuffle_bag.clear()
	# Clean minute-0: seed ONLY 1 calm initial routine dossier (Logistics KamAZ dispatch)
	if _append_routine_dossier_by_template_idx(0):
		_routine_last_tpl_idx = 0
		_routine_template_cursor = 1
	_refill_routine_shuffle_bag(_routine_last_tpl_idx)


func _refill_routine_shuffle_bag(exclude_idx: int = -1) -> void:
	_routine_shuffle_bag.clear()
	var n := ROUTINE_DOSSIER_TEMPLATES.size()
	if n <= 0:
		return
	for i in range(n):
		if i == exclude_idx and n > 1:
			continue
		_routine_shuffle_bag.append(i)
	if _routine_rng == null:
		_routine_rng = RandomNumberGenerator.new()
		_routine_rng.randomize()
	for i in range(_routine_shuffle_bag.size() - 1, 0, -1):
		var j := _routine_rng.randi_range(0, i)
		var tmp := _routine_shuffle_bag[i]
		_routine_shuffle_bag[i] = _routine_shuffle_bag[j]
		_routine_shuffle_bag[j] = tmp
	# Guarantee the next pop_back() NEVER repeats _routine_last_tpl_idx across bag refills
	if _routine_shuffle_bag.size() >= 2 and _routine_last_tpl_idx >= 0:
		var back_i := _routine_shuffle_bag.size() - 1
		if _routine_shuffle_bag[back_i] == _routine_last_tpl_idx:
			var swap_i := _routine_rng.randi_range(0, back_i - 1)
			var tmp2 := _routine_shuffle_bag[back_i]
			_routine_shuffle_bag[back_i] = _routine_shuffle_bag[swap_i]
			_routine_shuffle_bag[swap_i] = tmp2


func _has_routine_kind_pending(kind: String) -> bool:
	for rd: Dictionary in _routine_dossiers:
		var meta: Dictionary = rd.get("meta", {}) as Dictionary if rd.get("meta") is Dictionary else {}
		if str(meta.get("kind", "")) == kind:
			return true
	return false


func _find_routine_template_by_kind(kind: String) -> Dictionary:
	var clean_k := kind.strip_edges()
	if clean_k.is_empty():
		return {}
	for tpl: Dictionary in ROUTINE_DOSSIER_TEMPLATES:
		if str(tpl.get("kind", "")) == clean_k:
			return tpl
	return {}


func _build_routine_dossier_from_template(tpl: Dictionary, forced_id: String = "", forced_route_id: String = "") -> Dictionary:
	var kind := str(tpl["kind"])
	var did := forced_id.strip_edges()
	if did.is_empty():
		did = "routine_%s_%03d" % [kind, _routine_seq]
		_routine_seq += 1

	var title_str := str(tpl["title"])
	var summary_str := str(tpl["summary"])
	var meta: Dictionary = {"kind": kind}
	if tpl.has("pos") and tpl["pos"] is Vector3:
		meta["pos"] = tpl["pos"]

	if kind == "logistics_dispatch":
		var route_id := forced_route_id.strip_edges()
		if route_id.is_empty() or _find_logistics_mission_def(route_id).is_empty():
			route_id = _pick_recommended_logistics_mission_id()
		var route_def := _find_logistics_mission_def(route_id)
		if not route_def.is_empty():
			meta["route_id"] = route_id
			if route_def.has("pickup_pos") and route_def["pickup_pos"] is Vector3:
				meta["pos"] = route_def["pickup_pos"]
			title_str = "Lệnh Vận Chuyển KamAZ: %s" % str(route_def["short_title"])
			summary_str = "Đề nghị Thủ Trưởng Quốc Thông duyệt điều xe KamAZ-65224 chở '%s' từ %s -> %s." % [
				str(route_def["cargo_label"]),
				str(route_def["pickup_name"]),
				str(route_def["dropoff_name"]),
			]

	var approve_lbl := str(tpl["approve_label"])
	return {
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
	}


func _append_routine_dossier_by_template_idx(tpl_idx: int) -> bool:
	if _routine_dossiers.size() >= MAX_PENDING_ROUTINE_DOSSIERS:
		return false
	var tpl: Dictionary = ROUTINE_DOSSIER_TEMPLATES[tpl_idx % ROUTINE_DOSSIER_TEMPLATES.size()]
	var kind := str(tpl["kind"])
	if _has_routine_kind_pending(kind):
		return false
	_routine_dossiers.append(_build_routine_dossier_from_template(tpl))
	return true


func _spawn_next_routine_dossier(emit_signal: bool = true) -> bool:
	if _routine_dossiers.size() >= MAX_PENDING_ROUTINE_DOSSIERS:
		return false
	var n := ROUTINE_DOSSIER_TEMPLATES.size()
	if n <= 0:
		return false
	var max_attempts := maxi(n * 2, 4)
	for _attempt in range(max_attempts):
		if _routine_shuffle_bag.is_empty():
			_refill_routine_shuffle_bag()
		var idx: int = _routine_shuffle_bag.pop_back()
		if idx == _routine_last_tpl_idx and n > 1:
			_routine_shuffle_bag.insert(0, idx)
			continue
		if _append_routine_dossier_by_template_idx(idx):
			_routine_last_tpl_idx = idx
			_routine_template_cursor = (idx + 1) % n
			if emit_signal:
				_sync_approval_counts_if_changed(true)
			return true
	return false


# ==============================================================================
# V8.2.0 MILITARY PERSONNEL, RANK & PROMOTION ENGINE (48 LIVE MILITARY NPCS)
# ==============================================================================
func _emit_personnel_changed() -> void:
	personnel_changed.emit()
	personnel_updated.emit()


func get_assignable_posts() -> Array:
	return ASSIGNABLE_POSTS


func get_personnel_units() -> Array:
	return PERSONNEL_UNITS


func get_promotion_history() -> Array[Dictionary]:
	return _promotion_history


func _get_rank_def_by_code(rank_code: String) -> Dictionary:
	var c := rank_code.strip_edges().to_lower()
	for r: Dictionary in VPA_RANKS:
		if str(r["code"]) == c:
			return r
	return VPA_RANKS[1]


func _get_rank_def_by_index(rank_idx: int) -> Dictionary:
	return VPA_RANKS[clampi(rank_idx, 0, VPA_RANKS.size() - 1)]


func _get_rank_index(rank_code: String) -> int:
	return int(_get_rank_def_by_code(rank_code)["index"])


func _get_rank_label(rank_code: String) -> String:
	return str(_get_rank_def_by_code(rank_code)["label"])


func _get_merit_req_for_index(rank_idx: int) -> int:
	return int(_get_rank_def_by_index(rank_idx)["merit_req"])


static func _format_rank_with_qncn(rank_label: String, is_qncn: bool) -> String:
	return "%s QNCN" % rank_label if is_qncn else rank_label


static func _format_soldier_display_name(title_prefix: String, rank_label: String, is_qncn: bool, base_name: String) -> String:
	var qncn_part := " QNCN" if is_qncn else ""
	var clean_base := base_name.strip_edges()
	if clean_base.is_empty():
		return "%s%s%s" % [title_prefix, rank_label, qncn_part]
	return "%s%s%s %s" % [title_prefix, rank_label, qncn_part, clean_base]


func _is_valid_post_id(post_id: String) -> bool:
	for p: Dictionary in ASSIGNABLE_POSTS:
		if str(p["id"]) == post_id:
			return true
	return false


func _get_post_index(post_id: String) -> int:
	for i: int in range(ASSIGNABLE_POSTS.size()):
		if str(ASSIGNABLE_POSTS[i]["id"]) == post_id:
			return i
	return -1


func _get_unit_label_by_id(unit_id: String) -> String:
	for u: Dictionary in PERSONNEL_UNITS:
		if str(u["id"]) == unit_id:
			return str(u["label"])
	return "Sở Chỉ Huy"


func _find_rank_index_from_label(rank_lbl: String) -> int:
	var clean := rank_lbl.strip_edges()
	if clean.ends_with(" QNCN"):
		clean = clean.left(clean.length() - 5).strip_edges()
	for r: Dictionary in VPA_RANKS:
		if str(r["label"]) == clean:
			return int(r["index"])
	return -1


func _get_post_label(post_id: String) -> String:
	for p: Dictionary in ASSIGNABLE_POSTS:
		if str(p["id"]) == post_id:
			return str(p["label"])
	return "Đơn vị gốc"


func _get_post_pos(post_id: String) -> Vector3:
	for p: Dictionary in ASSIGNABLE_POSTS:
		if str(p["id"]) == post_id:
			return p["pos"] as Vector3
	return Vector3(0.0, 2.52, -204.5)


func _resolve_unit_info(faction_group: String) -> Dictionary:
	var grp := faction_group.strip_edges().to_lower()
	match grp:
		"military", "cultural", "hq":
			return {"unit_id": "hq", "unit_label": "Sở Chỉ Huy"}
		"hq179", "hq_179", "frigate":
			return {"unit_id": "hq179", "unit_label": "Tàu HQ-179"}
		"coast_guard", "csb", "csb8002", "csb8005":
			return {"unit_id": "coast_guard", "unit_label": "Cảnh Sát Biển"}
		"marine":
			return {"unit_id": "marine", "unit_label": "Lữ 147 HQĐB"}
		"radar":
			return {"unit_id": "radar", "unit_label": "Radar"}
		"uav_battalion", "uav":
			return {"unit_id": "uav", "unit_label": "UAV"}
		"sub_crew":
			return {"unit_id": "sub_crew", "unit_label": "Tàu Ngầm"}
		"medical":
			return {"unit_id": "medical", "unit_label": "Quân Y"}
		"aviation":
			return {"unit_id": "aviation", "unit_label": "Không Quân"}
		"hq_guard", "airfield_guard", "guard":
			return {"unit_id": "guard", "unit_label": "Vệ Binh"}
		_:
			return {"unit_id": "hq", "unit_label": "Sở Chỉ Huy"}


func _normalize_unit_filter(unit_filter: String) -> String:
	var f := unit_filter.strip_edges().to_lower()
	if f.is_empty() or f == "all":
		return "all"
	match f:
		"hq", "military", "hq_command", "cultural":
			return "hq"
		"hq179", "hq_179", "frigate":
			return "hq179"
		"coast_guard", "csb", "csb8002", "csb8005":
			return "coast_guard"
		"marine", "b147", "brigade_147":
			return "marine"
		"radar":
			return "radar"
		"uav", "uav_battalion":
			return "uav"
		"sub_crew", "sub", "submarine":
			return "sub_crew"
		"medical", "clinic":
			return "medical"
		"aviation", "air":
			return "aviation"
		"guard", "guards", "hq_guard", "airfield_guard":
			return "guard"
		_:
			return f


func parse_initial_military_identity(raw_name: String) -> Dictionary:
	return _parse_military_identity(raw_name)


func _parse_military_identity(raw_name: String) -> Dictionary:
	var s := raw_name.strip_edges()
	var title_prefix := ""
	for pfx: String in PERSONNEL_TITLE_PREFIXES:
		if s.begins_with(pfx):
			title_prefix = pfx
			s = s.substr(pfx.length()).strip_edges()
			break

	var rank_code := "binh_nhat"
	var rank_idx := 1
	var matched := false
	var rank_prefixes: Array[Array] = [
		["Binh nhì ", "binh_nhi", 0],
		["Binh nhất ", "binh_nhat", 1],
		["Chiến sĩ ", "binh_nhat", 1],
		["Hạ sĩ ", "ha_si", 2],
		["Trung sĩ ", "trung_si", 3],
		["Thượng sĩ ", "thuong_si", 4],
		["Thiếu úy ", "thieu_uy", 5],
		["Thiếu uý ", "thieu_uy", 5],
		["Trung úy ", "trung_uy", 6],
		["Trung uý ", "trung_uy", 6],
		["Thượng úy ", "thuong_uy", 7],
		["Thượng uý ", "thuong_uy", 7],
		["Đại úy ", "dai_uy", 8],
		["Đại uý ", "dai_uy", 8],
		["Thiếu tá ", "thieu_ta", 9],
		["Trung tá ", "trung_ta", 10],
		["Thượng tá ", "thuong_ta", 11],
		["Đại tá ", "dai_ta", 12],
	]
	for entry: Array in rank_prefixes:
		var lbl_pfx := str(entry[0])
		if s.begins_with(lbl_pfx):
			rank_code = str(entry[1])
			rank_idx = int(entry[2])
			s = s.substr(lbl_pfx.length()).strip_edges()
			matched = true
			break

	var is_qncn := false
	if s.begins_with("QNCN "):
		is_qncn = true
		s = s.substr(5).strip_edges()
	elif s == "QNCN":
		is_qncn = true
		s = ""

	if not matched and s.is_empty():
		s = raw_name.strip_edges()

	var rdef := _get_rank_def_by_index(rank_idx)
	return {
		"title_prefix": title_prefix,
		"rank_code": rank_code,
		"rank_label": str(rdef["label"]),
		"rank_index": rank_idx,
		"is_qncn": is_qncn,
		"base_name": s,
	}


func _resolve_role_rank_cap(npc_id: String, init_rank_idx: int, _role_title: String, is_qncn: bool) -> int:
	var cap: int = 4
	# 1. Chính ủy Đảo: Đại tá (12 — đồng cấp Thủ Trưởng)
	if npc_id == "cmd_pol":
		cap = 12
	# 2. Phó CHT/Tham mưu trưởng, Phó Chính ủy, Phó CHT Hậu cần-Kỹ thuật: Thượng tá (11)
	elif npc_id in ["cmd_cos", "cmd_dpol", "cmd_dlog"]:
		cap = 11
	# 3. Chủ nhiệm ban / Trưởng ban chủ chốt / Thuyền trưởng & CTV HQ-179 / Phi đội trưởng Su-30 / ĐĐT HQĐB / Bệnh xá trưởng / TĐT UAV: Trung tá (10)
	elif npc_id in [
		"cmd_pol_chief",
		"cmd_ops",
		"cmd_log",
		"hq_personnel",
		"hq179_cpt",
		"hq179_pol",
		"pil_su30_8581_1",
		"mar_1",
		"med_doc",
		"uav_cmd_1",
	]:
		cap = 10
	# 4. Thuyền trưởng & CTV CSB 8002/8005 & Tàu ngầm, Phó TT/Trưởng ngành HQ-179, Trưởng ban TT-C4ISR, SQ Trực ban, Phi công chính/Cơ trưởng, Bác sĩ 2: Thiếu tá (9)
	elif npc_id in [
		"csb8002_cpt",
		"csb8002_pol",
		"csb8005_cpt",
		"csb8005_pol",
		"sub_6",
		"sub_5",
		"hq179_nav",
		"hq179_wpn",
		"hq_c4isr",
		"hq_duty_off",
		"pil_ec225_1",
		"pil_vn8618_1",
		"pil_su30_8581_2",
		"pil_su30_8582_1",
		"pil_c295m_1",
		"pil_aewc_1",
		"pil_casa_1",
		"pil_ka27_1",
		"pil_csbsar_1",
		"av_1",
		"med_doc_2",
	]:
		cap = 9
	# 5. Quân nhân chuyên nghiệp (QNCN): Thiếu tá QNCN (9)
	elif is_qncn:
		cap = 9
	# 6. Sĩ quan phụ / Phó TT CSB / SQ RHIB / Cơ phó / SQ Cơ điện-CIC / Trung đội trưởng / Đài trưởng Radar / Trắc thủ SQ UAV / SQ Tàu ngầm: Đại úy (8)
	elif (
		npc_id in [
			"csb8002_xo",
			"csb8002_rhib",
			"csb8005_xo",
			"csb8005_rhib",
			"hq179_eng",
			"hq179_cic",
			"mar_2",
			"mar_6",
			"radar_s1a",
			"radar_s2a",
			"radar_s3a",
			"uav_op_1",
			"uav_op_2",
			"sub_1",
			"sub_2",
			"sub_3",
			"lib_guitar",
		]
		or (npc_id.begins_with("pil_") and npc_id.ends_with("_2"))
	):
		cap = 8
	# 7. Hạ sĩ quan - Chiến sĩ (định danh biên chế HSQ-CS hoặc init_rank_idx <= 4, không phải sĩ quan/QNCN): Thượng sĩ (4)
	elif (
		npc_id in [
			"hq_comms",
			"hq_aide",
			"hq_guard_1",
			"hq_guard_2",
			"hq_guard_3",
			"hq_guard_4",
			"gate_guard_1",
			"gate_guard_2",
			"mar_3",
			"mar_4",
			"mar_5",
			"mar_7",
			"mar_8",
			"mar_9",
			"mar_10",
			"radar_s1b",
			"radar_s2b",
			"radar_s3b",
			"uav_crew_1",
			"med_medic",
			"sub_4",
		]
		or init_rank_idx <= 4
	):
		cap = 4
	# Fallback cho sĩ quan cấp úy khác: Đại úy (8)
	else:
		cap = 8
	return maxi(init_rank_idx, cap)


func _upgrade_role_title_on_promotion(old_role: String, old_rank_code: String, new_rank_code: String) -> String:
	if old_rank_code == "thuong_si" and new_rank_code == "thieu_uy":
		if old_role.contains("Tiểu đội trưởng"):
			return old_role.replace("Tiểu đội trưởng", "Trung đội phó")
		if old_role.contains("Chiến sĩ Thông tin"):
			return old_role.replace("Chiến sĩ Thông tin", "Sĩ quan Thông tin")
		if old_role.contains("Chiến sĩ Văn thư"):
			return "Trợ lý Văn thư · Sở Chỉ Huy"
		if old_role.contains("Chiến sĩ"):
			return old_role.replace("Chiến sĩ", "Sĩ quan")
		if old_role.contains("Quân y Cấp cứu"):
			return "Sĩ quan Quân y Cấp cứu MEDEVAC"
		if old_role.contains("Trắc thủ Radar"):
			return old_role.replace("Trắc thủ", "Sĩ quan Trắc thủ")
		if old_role.contains("Xạ thủ S-400"):
			return "Khẩu đội trưởng S-400 / HQĐB"
		if old_role.contains("Vệ Binh"):
			return "Đội phó " + old_role
		if old_role.contains("Tuần Tra"):
			return "Tổ trưởng " + old_role
		if old_role.contains("Đầu bếp Tàu ngầm"):
			return "Quản lý Hậu cần · Kilo 636 HQ-182"
		if old_role.contains("Hậu cần & Nội vụ"):
			return "Sĩ quan Hậu cần · Tiểu đoàn UAV"
		if old_role.contains("Kỹ thuật xe tăng") or old_role.contains("Thợ máy"):
			return "Sĩ quan Kỹ thuật · " + old_role
	elif old_rank_code == "dai_uy" and new_rank_code == "thieu_ta":
		if old_role.contains("Đại đội trưởng"):
			return "Tiểu đoàn phó HQĐB 147"
		if old_role.contains("Sĩ quan Trực Hạm đội"):
			return "Phó Ban Tác chiến Hạm đội"
		if old_role.contains("Chủ nhiệm Hậu cần"):
			return "Phó Chỉ huy Hậu cần · Kho Tiếp Tế"
		if old_role.contains("Kỹ sư Cơ Điện"):
			return "Ngành trưởng Cơ Điện · Kilo 636 HQ-182"
	return old_role


func _build_fresh_personnel_record(base: Dictionary, npc_ref: Node) -> Dictionary:
	var npc_id := str(base["npc_id"])
	var init_idx := int(base["rank_index"])
	var rdef := _get_rank_def_by_index(init_idx)
	var rank_code := str(rdef["code"])
	var rank_label := str(rdef["label"])
	var merit_req := int(rdef["merit_req"])
	var is_qncn := bool(base["is_qncn"])
	var title_prefix := str(base["title_prefix"])
	var base_name := str(base["base_name"])
	var role_title := str(base["role_title"])
	var unit_id := str(base["unit_id"])
	var unit_label := str(base["unit_label"])
	var cap_idx := int(base["max_rank_index"])
	var cap_def := _get_rank_def_by_index(cap_idx)
	var assigned_veh := str(base.get("assigned_vehicle_id", ""))

	var h := absi(npc_id.hash())
	var duty_days := 18
	var merit := 20
	if npc_id == "mar_4":
		duty_days = 112
		merit = 66
	elif npc_id == "hq_duty_off":
		duty_days = 164
		merit = 86
	elif npc_id == "radar_s1a":
		duty_days = 156
		merit = 74
	elif npc_id == "uav_tech_2":
		duty_days = 134
		merit = 72
	else:
		if init_idx >= 9:
			duty_days = 125 + (h % 66)
		elif init_idx >= 5:
			duty_days = 64 + (h % 82)
		else:
			duty_days = 18 + (h % 78)
		if npc_id == "cmd_ops":
			merit = 74
		elif npc_id == "hq_guard_3":
			merit = 55
		else:
			var max_seed := maxi(16, int(floorf(float(merit_req) * 0.68)))
			merit = 14 + (h % maxi(1, max_seed - 14))

	return {
		"npc_id": npc_id,
		"display_name": _format_soldier_display_name(title_prefix, rank_label, is_qncn, base_name),
		"base_name": base_name,
		"title_prefix": title_prefix,
		"rank_code": rank_code,
		"rank_label": rank_label,
		"rank_index": init_idx,
		"max_rank_index": cap_idx,
		"rank_cap_index": cap_idx,
		"rank_cap_label": str(cap_def["label"]),
		"is_at_rank_cap": init_idx >= cap_idx,
		"is_qncn": is_qncn,
		"unit_id": unit_id,
		"unit_label": unit_label,
		"role_title": role_title,
		"assigned_vehicle_id": assigned_veh,
		"assigned_post_id": "default",
		"assigned_post_label": _get_post_label("default"),
		"duty_days": duty_days,
		"merit": merit,
		"promoted_count": 0,
		"rejected_until_day": -1,
		"last_merit_reason": "",
		"npc_ref": npc_ref,
	}


func _sync_record_to_npc(rec: Dictionary, force_apply: bool = false) -> void:
	var npc_v: Variant = rec.get("npc_ref", null)
	if npc_v == null or not is_instance_valid(npc_v):
		return
	var npc: Node = npc_v as Node
	var rcode := str(rec["rank_code"])
	var rlabel := str(rec["rank_label"])
	var rtitle := str(rec["role_title"])
	var bname := str(rec["base_name"])
	var tpfx := str(rec["title_prefix"])
	var qncn := bool(rec["is_qncn"])
	var post_id := str(rec["assigned_post_id"])
	var promo_cnt := int(rec["promoted_count"])
	var disp := str(rec["display_name"])

	var needs_apply := force_apply
	if not needs_apply:
		var cur_rc := str(npc.get("rank_code")) if ("rank_code" in npc) else ""
		var cur_q := bool(npc.get("is_qncn")) if ("is_qncn" in npc) else false
		var cur_dn := str(npc.get("display_name")) if ("display_name" in npc) else ""
		var cur_rt := str(npc.get("role_title")) if ("role_title" in npc) else ""
		var cur_pc := int(npc.get("promoted_count")) if ("promoted_count" in npc) else -1
		if cur_rc != rcode or cur_q != qncn or cur_dn != disp or cur_rt != rtitle or cur_pc != promo_cnt:
			needs_apply = true

	if "base_name" in npc:
		npc.set("base_name", bname)
	if "title_prefix" in npc:
		npc.set("title_prefix", tpfx)
	if "is_qncn" in npc:
		npc.set("is_qncn", qncn)
	if "assigned_post_id" in npc:
		npc.set("assigned_post_id", post_id)
	if "promoted_count" in npc:
		npc.set("promoted_count", promo_cnt)

	if not needs_apply:
		return

	if npc.has_method("apply_rank_update"):
		npc.call("apply_rank_update", rcode, rlabel, rtitle)
		if "rank_code" in npc and str(npc.get("rank_code")) != rcode:
			npc.set("rank_code", rcode)
	else:
		if "rank_code" in npc:
			npc.set("rank_code", rcode)
		if "display_name" in npc:
			npc.set("display_name", disp)
		if "role_title" in npc and not rtitle.is_empty():
			npc.set("role_title", rtitle)
		var spec_v: Variant = npc.get("appearance_spec")
		if spec_v is Dictionary:
			var spec := spec_v as Dictionary
			spec["rank_code"] = rcode
			spec["is_qncn"] = qncn
			if npc.has_method("swap_appearance"):
				npc.call("swap_appearance", spec)


func register_military_roster(npcs: Array) -> void:
	var has_pending_save := not _pending_personnel_save.is_empty()
	var saved_schema_v: int = int(_pending_personnel_save.get("v", 1)) if has_pending_save else 1
	var is_compact_v2: bool = has_pending_save and (saved_schema_v >= 2 or (_pending_personnel_save.has("r") and not _pending_personnel_save.has("records")))
	var saved_dd_off: int = int(_pending_personnel_save.get("dd_off", 0)) if is_compact_v2 else 0
	var saved_records: Dictionary = {}
	if has_pending_save:
		var sr_v: Variant = _pending_personnel_save.get("r" if is_compact_v2 else "records")
		if sr_v is Dictionary:
			saved_records = sr_v as Dictionary
	var created_any_record := false

	for item: Variant in npcs:
		if not (item is Node):
			continue
		var npc := item as Node
		if not is_instance_valid(npc) or not bool(npc.get("is_military")):
			continue
		var npc_id := str(npc.get("npc_id")).strip_edges()
		if npc_id.is_empty():
			continue

		var npc_veh_id: String = str(npc.get("assigned_vehicle_id")).strip_edges() if ("assigned_vehicle_id" in npc) else ""

		if not _personnel_baselines.has(npc_id):
			var raw_name := str(npc.get("display_name"))
			var raw_role := str(npc.get("role_title"))
			var raw_grp := str(npc.get("faction_group"))
			var parsed := _parse_military_identity(raw_name)
			var uinfo := _resolve_unit_info(raw_grp)
			var init_idx := int(parsed["rank_index"])
			var npc_qncn := bool(npc.get("is_qncn")) if ("is_qncn" in npc) else false
			var init_qncn := bool(parsed["is_qncn"]) or npc_qncn
			var resolved_cap := _resolve_role_rank_cap(npc_id, init_idx, raw_role, init_qncn)
			_personnel_baselines[npc_id] = {
				"npc_id": npc_id,
				"title_prefix": str(parsed["title_prefix"]),
				"rank_code": str(parsed["rank_code"]),
				"rank_label": str(parsed["rank_label"]),
				"rank_index": init_idx,
				"is_qncn": init_qncn,
				"base_name": str(parsed["base_name"]),
				"role_title": raw_role,
				"unit_id": str(uinfo["unit_id"]),
				"unit_label": str(uinfo["unit_label"]),
				"assigned_vehicle_id": npc_veh_id,
				"max_rank_index": resolved_cap,
			}

		if not _personnel_order.has(npc_id):
			_personnel_order.append(npc_id)

		var base := _personnel_baselines[npc_id] as Dictionary
		var rec: Dictionary
		var force_sync := false

		if has_pending_save or not _personnel_records.has(npc_id):
			rec = _build_fresh_personnel_record(base, npc)
			if has_pending_save:
				if is_compact_v2:
					if saved_dd_off != 0:
						rec["duty_days"] = maxi(1, int(rec["duty_days"]) + saved_dd_off)
					if saved_records.has(npc_id):
						var diff_v: Variant = saved_records[npc_id]
						if diff_v is int or diff_v is float:
							rec["merit"] = clampi(int(diff_v), 0, 999)
						elif diff_v is Dictionary:
							var sd := diff_v as Dictionary
							if sd.has("r") or sd.has("rank_code"):
								var r_v: Variant = sd.get("r")
								var saved_idx: int = int(rec["rank_index"])
								if r_v is int or r_v is float:
									saved_idx = clampi(int(r_v), 0, VPA_RANKS.size() - 1)
								else:
									saved_idx = int(_get_rank_def_by_code(str(sd.get("rank_code", rec["rank_code"])))["index"])
								var cap_i := int(rec["max_rank_index"])
								var eff_cap := maxi(cap_i, saved_idx)
								var r_idx := clampi(saved_idx, 0, eff_cap)
								var rdef := _get_rank_def_by_index(r_idx)
								var eff_cap_def := _get_rank_def_by_index(eff_cap)
								rec["rank_code"] = str(rdef["code"])
								rec["rank_label"] = str(rdef["label"])
								rec["rank_index"] = r_idx
								rec["max_rank_index"] = eff_cap
								rec["rank_cap_index"] = eff_cap
								rec["rank_cap_label"] = str(eff_cap_def["label"])
								rec["is_at_rank_cap"] = (r_idx >= eff_cap)
							if sd.has("q"):
								var q_v: Variant = sd["q"]
								rec["is_qncn"] = (int(q_v) != 0) if (q_v is int or q_v is float) else bool(q_v)
							if sd.has("t"):
								var saved_role := str(sd["t"]).strip_edges()
								if not saved_role.is_empty():
									rec["role_title"] = saved_role
							if sd.has("p"):
								var p_v: Variant = sd["p"]
								var saved_post := "default"
								if p_v is int or p_v is float:
									var pi := int(p_v)
									if pi >= 0 and pi < ASSIGNABLE_POSTS.size():
										saved_post = str(ASSIGNABLE_POSTS[pi]["id"])
								else:
									saved_post = str(p_v).strip_edges()
								if not _is_valid_post_id(saved_post):
									saved_post = "default"
								rec["assigned_post_id"] = saved_post
								rec["assigned_post_label"] = _get_post_label(saved_post)
							if sd.has("d"):
								rec["duty_days"] = maxi(1, int(sd["d"]))
							if sd.has("m"):
								rec["merit"] = clampi(int(sd["m"]), 0, 999)
							if sd.has("c"):
								rec["promoted_count"] = maxi(0, int(sd["c"]))
							if sd.has("j"):
								rec["rejected_until_day"] = int(sd["j"])
							rec["display_name"] = _format_soldier_display_name(
								str(rec["title_prefix"]),
								str(rec["rank_label"]),
								bool(rec["is_qncn"]),
								str(rec["base_name"])
							)
				elif saved_records.has(npc_id) and saved_records[npc_id] is Dictionary:
					var sd := saved_records[npc_id] as Dictionary
					var saved_rc := str(sd.get("rank_code", rec["rank_code"]))
					var rdef := _get_rank_def_by_code(saved_rc)
					var cap_i := int(rec["max_rank_index"])
					var saved_idx := int(rdef["index"])
					var eff_cap := maxi(cap_i, saved_idx)
					var r_idx := clampi(saved_idx, 0, eff_cap)
					rdef = _get_rank_def_by_index(r_idx)
					var eff_cap_def := _get_rank_def_by_index(eff_cap)
					rec["rank_code"] = str(rdef["code"])
					rec["rank_label"] = str(rdef["label"])
					rec["rank_index"] = r_idx
					rec["max_rank_index"] = eff_cap
					rec["rank_cap_index"] = eff_cap
					rec["rank_cap_label"] = str(eff_cap_def["label"])
					rec["is_at_rank_cap"] = (r_idx >= eff_cap)
					rec["is_qncn"] = bool(sd.get("is_qncn", rec["is_qncn"]))
					var saved_role := str(sd.get("role_title", rec["role_title"])).strip_edges()
					if not saved_role.is_empty():
						rec["role_title"] = saved_role
					var saved_post := str(sd.get("assigned_post_id", "default")).strip_edges()
					if not _is_valid_post_id(saved_post):
						saved_post = "default"
					rec["assigned_post_id"] = saved_post
					rec["assigned_post_label"] = _get_post_label(saved_post)
					rec["duty_days"] = maxi(1, int(sd.get("duty_days", rec["duty_days"])))
					rec["merit"] = clampi(int(sd.get("merit", rec["merit"])), 0, 999)
					rec["promoted_count"] = maxi(0, int(sd.get("promoted_count", 0)))
					rec["rejected_until_day"] = int(sd.get("rejected_until_day", -1))
					rec["display_name"] = _format_soldier_display_name(
						str(rec["title_prefix"]),
						str(rec["rank_label"]),
						bool(rec["is_qncn"]),
						str(rec["base_name"])
					)
			rec["assigned_vehicle_id"] = npc_veh_id
			_personnel_records[npc_id] = rec
			force_sync = true
			created_any_record = true
		else:
			rec = _personnel_records[npc_id] as Dictionary
			rec["npc_ref"] = npc
			if not npc_veh_id.is_empty():
				rec["assigned_vehicle_id"] = npc_veh_id

		_sync_record_to_npc(rec, force_sync)

	if has_pending_save:
		_restore_personnel_dossiers_from_save(_pending_personnel_save)
		_restore_promotion_history_from_save(_pending_personnel_save)
		_pending_personnel_save.clear()
	elif created_any_record:
		_check_auto_promotion_proposals(false, 1)

	_emit_personnel_changed()
	_sync_approval_counts_if_changed(true)


func _resolve_soldier_world_pos(rec: Dictionary) -> Vector3:
	var npc_v: Variant = rec.get("npc_ref", null)
	if npc_v != null and is_instance_valid(npc_v) and npc_v is Node3D:
		var npc := npc_v as Node3D
		if npc.has_method("get_gps_world_position"):
			var gps_v: Variant = npc.call("get_gps_world_position")
			if gps_v is Vector3:
				var gps_pos := gps_v as Vector3
				if gps_pos.is_finite() and gps_pos.y > -50.0:
					return gps_pos
		var is_in := bool(npc.get("_staged_indoors")) or (str(npc.get("goal_mode")) == "indoor" and int(npc.get("_indoor_state")) == 2)
		if is_in:
			var bldg := str(npc.get("goal_building_id"))
			if not bldg.is_empty() and InteriorManager != null and InteriorManager.has_method("get_door_by_id"):
				var door: Dictionary = InteriorManager.get_door_by_id(bldg)
				if door.has("return_pos") and door["return_pos"] is Vector3:
					return door["return_pos"] as Vector3
		var gp := npc.global_position
		if gp.is_finite() and gp.y > -50.0:
			return gp
	return _get_post_pos(str(rec.get("assigned_post_id", "default")))


func _get_personnel_sender_label() -> String:
	if _personnel_records.has("hq_personnel"):
		var chief := _personnel_records["hq_personnel"] as Dictionary
		return "%s · Trợ lý Quân lực" % str(chief.get("display_name", "Thiếu tá Hoàng Minh Đức"))
	return "Thiếu tá Hoàng Minh Đức · Trợ lý Quân lực"


func _has_pending_personnel_dossier(npc_id: String) -> bool:
	for pd: Dictionary in _personnel_dossiers:
		var meta_v: Variant = pd.get("meta")
		if meta_v is Dictionary and str((meta_v as Dictionary).get("npc_id", "")) == npc_id:
			return true
	return false


func _is_record_eligible_for_promotion(rec: Dictionary) -> bool:
	var rank_idx := int(rec.get("rank_index", 0))
	var cap_idx := int(rec.get("max_rank_index", 5))
	if rank_idx >= cap_idx or rank_idx >= VPA_RANKS.size() - 1:
		return false
	var merit_req := _get_merit_req_for_index(rank_idx)
	return int(rec.get("merit", 0)) >= merit_req


func _build_personnel_dossier_dict(rec: Dictionary, forced_id: String = "") -> Dictionary:
	var npc_id := str(rec["npc_id"])
	var cur_idx := int(rec["rank_index"])
	var next_idx := mini(cur_idx + 1, VPA_RANKS.size() - 1)
	var cur_def := _get_rank_def_by_index(cur_idx)
	var next_def := _get_rank_def_by_index(next_idx)
	var is_qncn := bool(rec["is_qncn"])
	var cur_lbl := _format_rank_with_qncn(str(cur_def["label"]), is_qncn)
	var next_lbl := _format_rank_with_qncn(str(next_def["label"]), is_qncn)
	var disp_name := str(rec["display_name"])
	var unit_id := str(rec["unit_id"])
	var unit_lbl := str(rec["unit_label"])
	var role_t := str(rec["role_title"])
	var duty_days := int(rec["duty_days"])
	var merit := int(rec["merit"])
	var merit_req := int(cur_def["merit_req"])

	var did := forced_id
	if did.is_empty():
		did = "personnel_promo_%s_%03d" % [npc_id, _personnel_dossier_seq]
		_personnel_dossier_seq += 1

	return {
		"id": did,
		"tier": 2,
		"urgent": false,
		"category": "personnel",
		"icon": "promotion",
		"badge": "PHÒNG QUÂN LỰC · ĐỀ NGHỊ THĂNG HÀM",
		"title": "Đề Nghị Thăng Hàm: %s (%s -> %s)" % [disp_name, cur_lbl, next_lbl],
		"sender": _get_personnel_sender_label(),
		"summary": "Quân nhân: %s (%s · %s). Công tác %d ngày · Điểm thi đua %d/%d. Đề nghị Thủ Trưởng Quốc Thông phê duyệt thăng quân hàm %s -> %s!" % [
			disp_name, unit_lbl, role_t, duty_days, merit, merit_req, cur_lbl, next_lbl
		],
		"approve_label": "Ký Thăng Hàm",
		"defer_label": "Hoãn (1 ngày)",
		"actions": [
			{"id": "approve", "label": "Ký Thăng Hàm"},
		],
		"meta": {
			"kind": "personnel_promotion",
			"npc_id": npc_id,
			"from_rank_code": str(cur_def["code"]),
			"to_rank_code": str(next_def["code"]),
			"from_rank_label": cur_lbl,
			"to_rank_label": next_lbl,
			"unit_id": unit_id,
			"unit_label": unit_lbl,
			"duty_days": duty_days,
			"merit": merit,
			"merit_req": merit_req,
			"pos": _resolve_soldier_world_pos(rec),
		},
	}


func _check_auto_promotion_proposals(emit_signals: bool = true, max_new: int = -1) -> int:
	if _personnel_dossiers.size() >= MAX_PENDING_PERSONNEL_DOSSIERS:
		return 0
	var cur_day := GameState.day_count if GameState != null else 1
	var candidates: Array[Dictionary] = []
	for npc_id: String in _personnel_order:
		if not _personnel_records.has(npc_id):
			continue
		var rec := _personnel_records[npc_id] as Dictionary
		if not _is_record_eligible_for_promotion(rec):
			continue
		if _has_pending_personnel_dossier(npc_id):
			continue
		if int(rec.get("rejected_until_day", -1)) > cur_day:
			continue
		candidates.append(rec)

	if candidates.is_empty():
		return 0

	candidates.sort_custom(func(a: Dictionary, b: Dictionary) -> bool:
		var a_seed := 1 if DAY1_PROMOTION_SEED_IDS.has(str(a["npc_id"])) else 0
		var b_seed := 1 if DAY1_PROMOTION_SEED_IDS.has(str(b["npc_id"])) else 0
		if a_seed != b_seed:
			return a_seed > b_seed
		var a_surplus := int(a["merit"]) - _get_merit_req_for_index(int(a["rank_index"]))
		var b_surplus := int(b["merit"]) - _get_merit_req_for_index(int(b["rank_index"]))
		if a_surplus != b_surplus:
			return a_surplus > b_surplus
		return int(a["duty_days"]) > int(b["duty_days"])
	)

	var added := 0
	for rec: Dictionary in candidates:
		if _personnel_dossiers.size() >= MAX_PENDING_PERSONNEL_DOSSIERS:
			break
		if max_new > 0 and added >= max_new:
			break
		_personnel_dossiers.append(_build_personnel_dossier_dict(rec))
		added += 1

	if added > 0 and emit_signals:
		_emit_personnel_changed()
		_sync_approval_counts_if_changed(true)
	return added


func _has_meeting_buff(buff_id: String) -> bool:
	if not is_inside_tree():
		return false
	var tree_b: SceneTree = get_tree()
	if tree_b == null:
		return false
	var mm_b: Node = tree_b.get_first_node_in_group("hq_meeting_manager")
	if mm_b != null and is_instance_valid(mm_b) and mm_b.has_method("has_active_buff"):
		return bool(mm_b.call("has_active_buff", buff_id))
	return false


func apply_morale_delta(delta: float, reason: String = "") -> float:
	if GameState == null or not is_instance_valid(GameState):
		return 0.0
	var eff_delta: float = delta
	var shielded: bool = false
	if eff_delta < 0.0 and _has_meeting_buff("morale_shield"):
		eff_delta = snappedf(eff_delta * 0.5, 0.1)
		shielded = true
	_morale_shield_refunding = true
	GameState.add_morale(eff_delta)
	_last_tracked_morale = float(GameState.morale)
	_morale_shield_refunding = false
	if shielded:
		var reason_txt := (" (%s)" % reason) if not reason.is_empty() else ""
		_log_quiet_command_notice("[LÁ CHẮN TINH THẦN] Nghị quyết giữ vững sĩ khí giảm 50%% mức tụt Tình Quân Dân%s (%.1f -> %.1f)!" % [reason_txt, delta, eff_delta], false)
	return eff_delta


func _on_commander_stats_changed() -> void:
	if _morale_shield_refunding or GameState == null or not is_instance_valid(GameState):
		return
	var cur_m: float = float(GameState.morale)
	if _last_tracked_morale >= 0.0 and cur_m < _last_tracked_morale - 0.05:
		var drop: float = _last_tracked_morale - cur_m
		if drop <= 20.0 and _has_meeting_buff("morale_shield"):
			var refund: float = snappedf(drop * 0.5, 0.1)
			if refund > 0.0:
				_morale_shield_refunding = true
				GameState.add_morale(refund)
				_last_tracked_morale = float(GameState.morale)
				_morale_shield_refunding = false
				_log_quiet_command_notice("[LÁ CHẮN TINH THẦN] Nghị quyết bảo vệ tinh thần quân dân: giảm 50%% mức tụt Sĩ khí (+%.1f bù bảo vệ)!" % refund, false)
				return
	_last_tracked_morale = cur_m


func _on_day_changed(new_day: int) -> void:
	var has_fuel_saver: bool = false
	var has_promo_drive: bool = false
	var has_morale_shield: bool = false
	var tree_day: SceneTree = get_tree() if is_inside_tree() else null
	if tree_day != null:
		var mm_node: Node = tree_day.get_first_node_in_group("hq_meeting_manager")
		if mm_node != null and is_instance_valid(mm_node) and mm_node.has_method("has_active_buff"):
			has_fuel_saver = bool(mm_node.call("has_active_buff", "fuel_saver"))
			has_promo_drive = bool(mm_node.call("has_active_buff", "promotion_drive"))
			has_morale_shield = bool(mm_node.call("has_active_buff", "morale_shield"))

	if has_morale_shield and GameState != null and GameState.has_method("add_morale"):
		_morale_shield_refunding = true
		GameState.add_morale(2.0)
		_last_tracked_morale = float(GameState.morale)
		_morale_shield_refunding = false
		_log_quiet_command_notice("[LÁ CHẮN TINH THẦN · NGÀY %d] Nghị quyết giữ vững đoàn kết quân dân: +2 Tình Quân Dân buổi sáng & giảm 50%% tụt Sĩ khí khi xảy ra sự cố!" % new_day, false)

	# V8.4.0 + V12.0.0 Daily Fuel Economy Loop: gentle island consumption (-9 fuel, or -6 with fuel_saver -30% buff) offset by +OilGasManager.get_daily_fuel_feed()
	if GameState != null and GameState.has_method("add_warehouse_stock"):
		var oil_feed := 0
		if OilGasManager != null and is_instance_valid(OilGasManager) and OilGasManager.has_method("get_daily_fuel_feed"):
			oil_feed = int(OilGasManager.call("get_daily_fuel_feed"))
		var base_consume: int = 9
		var daily_consume: int = int(roundf(float(base_consume) * 0.7)) if has_fuel_saver else base_consume
		var net_fuel := oil_feed - daily_consume
		if net_fuel != 0:
			GameState.add_warehouse_stock("fuel", net_fuel)
		var cur_fuel := int(GameState.warehouse_stock.get("fuel", 0)) if GameState.get("warehouse_stock") is Dictionary else 0
		var saver_tag := " (Tiết kiệm -30% Nghị quyết)" if has_fuel_saver else ""
		if oil_feed > 0:
			_log_quiet_command_notice("[HẬU CẦN · DẦU KHÍ] Ngày %d: Đảo tiêu thụ -%d%% Dầu DO%s, Cụm Giàn Đại Hùng-TS cấp bù +%d%% (Ròng %+d%% -> Tồn kho %d%%)." % [new_day, daily_consume, saver_tag, oil_feed, net_fuel, cur_fuel], false)
		else:
			_log_quiet_command_notice("[HẬU CẦN · DẦU KHÍ] Ngày %d: Đảo tiêu thụ -%d%% Dầu DO%s (Giàn Đại Hùng-TS tạm khóa ESD -> Tồn kho %d%%)." % [new_day, daily_consume, saver_tag, cur_fuel], false)

	if _personnel_records.is_empty():
		return
	var promo_bonus: int = 5 if has_promo_drive else 0
	for npc_id: String in _personnel_order:
		if not _personnel_records.has(npc_id):
			continue
		var rec := _personnel_records[npc_id] as Dictionary
		rec["duty_days"] = int(rec["duty_days"]) + 1
		var daily_gain := 12 + promo_bonus + (absi(("%s_%d" % [npc_id, new_day]).hash()) % 7)
		rec["merit"] = clampi(int(rec["merit"]) + daily_gain, 0, 999)
	_check_auto_promotion_proposals(false)
	_emit_personnel_changed()
	_sync_approval_counts_if_changed(true)


func grant_bulk_merit(amount: int, unit_filter: String = "all", reason: String = "") -> int:
	if amount == 0 or _personnel_records.is_empty():
		return 0
	var norm_filter := _normalize_unit_filter(unit_filter)
	var affected: int = 0
	for npc_id: String in _personnel_order:
		if not _personnel_records.has(npc_id):
			continue
		var rec := _personnel_records[npc_id] as Dictionary
		if norm_filter != "all" and str(rec.get("unit_id", "")) != norm_filter:
			continue
		rec["merit"] = clampi(int(rec.get("merit", 0)) + amount, 0, 999)
		if amount > 0 and not reason.is_empty():
			rec["last_merit_reason"] = reason
		affected += 1
	if affected > 0:
		_check_auto_promotion_proposals(false)
		_emit_personnel_changed()
		_sync_approval_counts_if_changed(true)
	return affected


func get_personnel_count() -> int:
	return _personnel_records.size()


func record_soldier_merit(npc_id: String, delta: int, reason: String = "") -> void:
	var cid := npc_id.strip_edges()
	if cid.is_empty() or not _personnel_records.has(cid):
		return
	var rec := _personnel_records[cid] as Dictionary
	rec["merit"] = clampi(int(rec["merit"]) + delta, 0, 999)
	if delta > 0 and not reason.is_empty():
		rec["last_merit_reason"] = reason
	var added := _check_auto_promotion_proposals(false)
	_emit_personnel_changed()
	if added > 0:
		_sync_approval_counts_if_changed(true)


func request_manual_promotion_dossier(npc_id: String) -> Dictionary:
	var cid := npc_id.strip_edges()
	if cid.is_empty() or not _personnel_records.has(cid):
		return {
			"ok": false,
			"toast": "[PHÒNG QUÂN LỰC] Không tìm thấy hồ sơ quân nhân cần đề xuất.",
		}
	var rec := _personnel_records[cid] as Dictionary
	var disp := str(rec["display_name"])
	var cur_idx := int(rec["rank_index"])
	var cap_idx := int(rec["max_rank_index"])
	if cur_idx >= cap_idx or cur_idx >= VPA_RANKS.size() - 1:
		return {
			"ok": false,
			"toast": "[PHÒNG QUÂN LỰC] Đồng chí %s đã đạt cấp bậc trần theo biên chế hiện tại." % disp,
		}
	for pd: Dictionary in _personnel_dossiers:
		var pm_v: Variant = pd.get("meta")
		if pm_v is Dictionary and str((pm_v as Dictionary).get("npc_id", "")) == cid:
			return {
				"ok": false,
				"already_pending": true,
				"dossier_id": str(pd.get("id", "")),
				"toast": "[PHÒNG QUÂN LỰC] Tờ trình thăng hàm cho %s đã có sẵn tại Tab Nhiệm Vụ -> Phê Duyệt!" % disp,
			}
	var merit := int(rec["merit"])
	var merit_req := _get_merit_req_for_index(cur_idx)
	if merit < merit_req:
		return {
			"ok": false,
			"toast": "[PHÒNG QUÂN LỰC] Đồng chí %s chưa đủ điểm thi đua (%d/%d) để đề xuất thăng hàm." % [disp, merit, merit_req],
		}
	if _personnel_dossiers.size() >= MAX_PENDING_PERSONNEL_DOSSIERS:
		return {
			"ok": false,
			"toast": "[PHÒNG QUÂN LỰC] Hàng chờ Phê Duyệt đã đủ %d hồ sơ thăng hàm. Hãy xử lý bớt tại Tab Nhiệm Vụ -> Phê Duyệt!" % MAX_PENDING_PERSONNEL_DOSSIERS,
		}

	rec["rejected_until_day"] = -1
	var dossier := _build_personnel_dossier_dict(rec)
	_personnel_dossiers.append(dossier)
	var pmeta := dossier["meta"] as Dictionary
	var toast := "[PHÒNG QUÂN LỰC] Đã lập tờ trình thăng hàm %s -> %s cho %s. Mời Thủ Trưởng mở Tab Nhiệm Vụ -> Phê Duyệt để ký!" % [
		str(pmeta["from_rank_label"]),
		str(pmeta["to_rank_label"]),
		str(rec["base_name"]),
	]
	command_announced.emit(toast)
	_emit_personnel_changed()
	_sync_approval_counts_if_changed(true)
	return {
		"ok": true,
		"dossier_id": str(dossier["id"]),
		"dossier": dossier.duplicate(true),
		"toast": toast,
	}


func _handle_personnel_dossier_action(p_idx: int, clean_id: String, clean_action: String) -> Dictionary:
	var dossier: Dictionary = _personnel_dossiers[p_idx]
	var meta: Dictionary = dossier.get("meta", {}) as Dictionary if dossier.get("meta") is Dictionary else {}
	var npc_id := str(meta.get("npc_id", ""))
	if not _personnel_records.has(npc_id):
		_personnel_dossiers.remove_at(p_idx)
		_emit_personnel_changed()
		_sync_approval_counts_if_changed(true)
		return _approval_result(false, clean_id, clean_action, 2, "[PHÒNG QUÂN LỰC] Hồ sơ quân nhân không còn hiệu lực.")

	var rec := _personnel_records[npc_id] as Dictionary
	var cur_day := GameState.day_count if GameState != null else 1
	var old_disp := str(rec["display_name"])

	if clean_action == "defer" or clean_action == "reject":
		var cooldown_days := 1 if clean_action == "defer" else 3
		rec["rejected_until_day"] = cur_day + cooldown_days
		_personnel_dossiers.remove_at(p_idx)
		var shield_note := ""
		if clean_action == "reject":
			var m_eff: float = apply_morale_delta(-2.0, "chưa xét thăng hàm %s" % old_disp)
			if _has_meeting_buff("morale_shield"):
				shield_note = " (Lá chắn tinh thần giảm 50%% tụt Sĩ khí: %.1f)" % m_eff
		var rej_msg := (
			"[PHÒNG QUÂN LỰC] Đã hoãn (1 ngày) tờ trình thăng hàm cho %s (sẽ rà soát lại vào ngày mai)." % old_disp
			if cooldown_days == 1 else
			"[PHÒNG QUÂN LỰC] Chưa xét thăng hàm đợt này cho %s (sẽ rà soát lại sau 3 ngày).%s" % [old_disp, shield_note]
		)
		command_announced.emit(rej_msg)
		_emit_personnel_changed()
		_sync_approval_counts_if_changed(true)
		return _approval_result(true, clean_id, clean_action, 2, rej_msg)

	var cur_idx := int(rec["rank_index"])
	var cap_idx := int(rec["max_rank_index"])
	if cur_idx >= cap_idx or cur_idx >= VPA_RANKS.size() - 1:
		_personnel_dossiers.remove_at(p_idx)
		_emit_personnel_changed()
		_sync_approval_counts_if_changed(true)
		return _approval_result(false, clean_id, clean_action, 2, "[PHÒNG QUÂN LỰC] Đồng chí %s đã đạt cấp bậc trần." % old_disp)

	_personnel_dossiers.remove_at(p_idx)

	var old_def := _get_rank_def_by_index(cur_idx)
	var new_idx := cur_idx + 1
	var new_def := _get_rank_def_by_index(new_idx)
	var old_code := str(old_def["code"])
	var new_code := str(new_def["code"])
	var new_label := str(new_def["label"])
	var is_qncn := bool(rec["is_qncn"])
	var old_lbl_full := _format_rank_with_qncn(str(old_def["label"]), is_qncn)
	var new_lbl_full := _format_rank_with_qncn(new_label, is_qncn)
	var merit_req := int(old_def["merit_req"])

	rec["rank_index"] = new_idx
	rec["rank_code"] = new_code
	rec["rank_label"] = new_label
	rec["is_at_rank_cap"] = (new_idx >= cap_idx)
	rec["merit"] = maxi(0, int(rec["merit"]) - merit_req)
	rec["promoted_count"] = int(rec["promoted_count"]) + 1
	rec["rejected_until_day"] = -1
	rec["role_title"] = _upgrade_role_title_on_promotion(str(rec["role_title"]), old_code, new_code)
	rec["display_name"] = _format_soldier_display_name(
		str(rec["title_prefix"]),
		new_label,
		is_qncn,
		str(rec["base_name"])
	)

	_sync_record_to_npc(rec, true)

	if AudioManager != null and AudioManager.has_method("play_promotion_fanfare"):
		AudioManager.call("play_promotion_fanfare")

	if GameState != null:
		GameState.add_prestige(2.0)
		GameState.add_morale(3.0)

	approvals_completed_count += 1
	_promotion_history.insert(0, {
		"npc_id": npc_id,
		"name": str(rec["display_name"]),
		"base_name": str(rec["base_name"]),
		"from_rank": old_lbl_full,
		"to_rank": new_lbl_full,
		"unit_id": str(rec["unit_id"]),
		"unit_label": str(rec["unit_label"]),
		"day": cur_day,
	})
	if _promotion_history.size() > MAX_PROMOTION_HISTORY:
		_promotion_history.resize(MAX_PROMOTION_HISTORY)

	var promo_disp_name: String = str(rec["display_name"])
	var promo_tree: SceneTree = get_tree() if is_inside_tree() else null
	if promo_tree != null:
		var social_mem_node: Node = promo_tree.get_first_node_in_group("npc_social_memory")
		if social_mem_node != null and is_instance_valid(social_mem_node):
			if social_mem_node.has_method("add_commander_rapport"):
				social_mem_node.call("add_commander_rapport", npc_id, 15.0)
			if social_mem_node.has_method("set_mood_energy"):
				social_mem_node.call("set_mood_energy", npc_id, 0.98)

	var promo_msg := "[QUYẾT ĐỊNH THĂNG QUÂN HÀM] Thủ Trưởng Quốc Thông ký thăng quân hàm %s -> %s cho đồng chí %s (%s)! (+2 Uy tín · +3 Quân Dân)" % [
		old_lbl_full,
		new_lbl_full,
		str(rec["base_name"]),
		str(rec["unit_label"]),
	]
	soldier_promoted.emit(npc_id, new_lbl_full, promo_disp_name)
	command_announced.emit(promo_msg)
	_emit_personnel_changed()
	_sync_approval_counts_if_changed(true)
	return _approval_result(true, clean_id, "approve", 2, promo_msg)


func reassign_soldier_post(npc_id: String, post_id: String) -> bool:
	var cid := npc_id.strip_edges()
	if cid.is_empty() or not _personnel_records.has(cid):
		return false
	var target_post := post_id.strip_edges()
	if target_post.is_empty():
		target_post = "default"
	if not _is_valid_post_id(target_post):
		return false

	var rec := _personnel_records[cid] as Dictionary
	var post_lbl := _get_post_label(target_post)
	rec["assigned_post_id"] = target_post
	rec["assigned_post_label"] = post_lbl

	var npc_v: Variant = rec.get("npc_ref", null)
	if npc_v != null and is_instance_valid(npc_v):
		var npc := npc_v as Node
		if "assigned_post_id" in npc:
			npc.set("assigned_post_id", target_post)

	if _living_ai != null and is_instance_valid(_living_ai) and _living_ai.has_method("apply_schedule_for_hour"):
		var cur_hr := GameState.time_of_day if GameState != null else 8.0
		_living_ai.call("apply_schedule_for_hour", cur_hr, true)

	command_announced.emit("[PHÒNG QUÂN LỰC] Đã điều chuyển %s nhận nhiệm vụ tại: %s." % [
		str(rec["display_name"]),
		post_lbl,
	])
	_emit_personnel_changed()
	return true


func get_personnel_roster(unit_filter: String = "all") -> Array[Dictionary]:
	var norm_filter := _normalize_unit_filter(unit_filter)
	var social_mem_node: Node = null
	var roster_tree: SceneTree = get_tree() if is_inside_tree() else null
	if roster_tree != null:
		var found_sm: Node = roster_tree.get_first_node_in_group("npc_social_memory")
		if found_sm != null and is_instance_valid(found_sm):
			social_mem_node = found_sm
	var out: Array[Dictionary] = []
	for npc_id: String in _personnel_order:
		if not _personnel_records.has(npc_id):
			continue
		var rec := _personnel_records[npc_id] as Dictionary
		if norm_filter != "all" and str(rec["unit_id"]) != norm_filter:
			continue
		var r_idx := int(rec["rank_index"])
		var cap_idx := int(rec["max_rank_index"])
		var has_next := (r_idx < cap_idx and r_idx < VPA_RANKS.size() - 1)
		var next_def := _get_rank_def_by_index(r_idx + 1) if has_next else {}
		var cap_def := _get_rank_def_by_index(cap_idx)
		var merit_req := _get_merit_req_for_index(r_idx)
		var merit := int(rec["merit"])
		var assigned_veh: String = str(rec.get("assigned_vehicle_id", ""))
		var live_status: String = str(rec["assigned_post_label"])
		var npc_body_type: String = "male_adult"
		var npc_v: Variant = rec.get("npc_ref", null)
		if npc_v != null and is_instance_valid(npc_v):
			var npc_node: Node = npc_v as Node
			if assigned_veh.is_empty() and ("assigned_vehicle_id" in npc_node):
				assigned_veh = str(npc_node.get("assigned_vehicle_id")).strip_edges()
			if "body_type" in npc_node:
				var bt_str: String = str(npc_node.get("body_type")).strip_edges()
				if not bt_str.is_empty():
					npc_body_type = bt_str
			if npc_node.has_method("get_live_duty_status_text"):
				var live_txt: String = str(npc_node.call("get_live_duty_status_text")).strip_edges()
				if not live_txt.is_empty():
					live_status = live_txt
		var unit_id_str: String = str(rec["unit_id"])
		var mood_energy: float = 0.74
		var rapport_value: float = 48.0 if unit_id_str == "hq" else 22.0
		var rapport_tier_label: String = ""
		var trait_label: String = ""
		if social_mem_node != null:
			if social_mem_node.has_method("get_mood_energy"):
				mood_energy = clampf(float(social_mem_node.call("get_mood_energy", npc_id)), 0.0, 1.0)
			if social_mem_node.has_method("get_commander_rapport"):
				rapport_value = clampf(float(social_mem_node.call("get_commander_rapport", npc_id)), 0.0, 100.0)
			if social_mem_node.has_method("get_rapport_tier_label"):
				rapport_tier_label = str(social_mem_node.call("get_rapport_tier_label", npc_id))
			if social_mem_node.has_method("get_traits"):
				var tr_v: Variant = social_mem_node.call("get_traits", npc_id)
				if tr_v is Dictionary:
					trait_label = str((tr_v as Dictionary).get("label", ""))
		var mood_label: String = str(_SOCIAL_DATA.get_mood_label(mood_energy))
		if rapport_tier_label.is_empty():
			rapport_tier_label = str(_SOCIAL_DATA.get_rapport_tier_label(rapport_value))
		if trait_label.is_empty():
			var fallback_traits: Dictionary = _SOCIAL_DATA.get_traits_for_npc(npc_id, unit_id_str, true, false, npc_body_type)
			trait_label = str(fallback_traits.get("label", "Kỷ luật"))
		var cap_label: String = str(cap_def["label"])
		var at_cap: bool = (r_idx >= cap_idx)
		out.append({
			"npc_id": npc_id,
			"display_name": str(rec["display_name"]),
			"base_name": str(rec["base_name"]),
			"title_prefix": str(rec["title_prefix"]),
			"rank_code": str(rec["rank_code"]),
			"rank_label": str(rec["rank_label"]),
			"rank_index": r_idx,
			"next_rank_code": str(next_def.get("code", "")) if has_next else "",
			"next_rank_label": str(next_def.get("label", "")) if has_next else "",
			"max_rank_code": str(cap_def["code"]),
			"max_rank_label": cap_label,
			"rank_cap_index": cap_idx,
			"rank_cap_label": cap_label,
			"is_at_rank_cap": at_cap,
			"at_max_rank": not has_next,
			"is_qncn": bool(rec["is_qncn"]),
			"unit_id": unit_id_str,
			"unit_label": str(rec["unit_label"]),
			"role_title": str(rec["role_title"]),
			"assigned_vehicle_id": assigned_veh,
			"assigned_post_id": str(rec["assigned_post_id"]),
			"assigned_post_label": str(rec["assigned_post_label"]),
			"live_status_text": live_status,
			"duty_days": int(rec["duty_days"]),
			"merit": merit,
			"merit_req": merit_req,
			"eligible": has_next and merit >= merit_req,
			"has_pending_dossier": _has_pending_personnel_dossier(npc_id),
			"promoted_count": int(rec["promoted_count"]),
			"world_pos": _resolve_soldier_world_pos(rec),
			"mood_energy": mood_energy,
			"mood_label": mood_label,
			"rapport_value": rapport_value,
			"rapport_tier_label": rapport_tier_label,
			"trait_label": trait_label,
		})

	out.sort_custom(func(a: Dictionary, b: Dictionary) -> bool:
		var ra := int(a["rank_index"])
		var rb := int(b["rank_index"])
		if ra != rb:
			return ra > rb
		var ma := int(a["merit"])
		var mb := int(b["merit"])
		if ma != mb:
			return ma > mb
		return str(a["npc_id"]) < str(b["npc_id"])
	)
	return out


func get_personnel_summary() -> Dictionary:
	var total := 0
	var officers := 0
	var qncn := 0
	var enlisted := 0
	var field_officers := 0
	var company_officers := 0
	var ncos := 0
	var soldiers := 0
	var eligible_count := 0
	var unit_breakdown: Dictionary = {
		"hq": 0,
		"hq179": 0,
		"coast_guard": 0,
		"sub_crew": 0,
		"aviation": 0,
		"marine": 0,
		"radar": 0,
		"uav": 0,
		"medical": 0,
		"guard": 0,
	}

	for npc_id: String in _personnel_order:
		if not _personnel_records.has(npc_id):
			continue
		var rec := _personnel_records[npc_id] as Dictionary
		total += 1
		var r_idx := int(rec["rank_index"])
		var is_q := bool(rec["is_qncn"])
		if is_q:
			qncn += 1
		elif r_idx >= 5:
			officers += 1
		else:
			enlisted += 1

		if r_idx >= 9:
			field_officers += 1
		elif r_idx >= 5:
			company_officers += 1
		elif r_idx >= 2:
			ncos += 1
		else:
			soldiers += 1

		if _is_record_eligible_for_promotion(rec):
			eligible_count += 1

		var uid := str(rec["unit_id"])
		unit_breakdown[uid] = int(unit_breakdown.get(uid, 0)) + 1

	return {
		"total": total,
		"officers": officers,
		"qncn": qncn,
		"enlisted": enlisted,
		"field_officers": field_officers,
		"company_officers": company_officers,
		"ncos": ncos,
		"soldiers": soldiers,
		"eligible_count": eligible_count,
		"pending_dossiers": _personnel_dossiers.size(),
		"promoted_total": _promotion_history.size(),
		"unit_breakdown": unit_breakdown,
	}


func _serialize_personnel_state() -> Dictionary:
	if _personnel_records.is_empty() and not _pending_personnel_save.is_empty():
		return _pending_personnel_save.duplicate(true)

	# 1. Compute common duty_days offset across all soldiers (day rollovers shift all 88 equally)
	var fresh_cache: Dictionary = {}
	var dd_counts: Dictionary = {}
	var best_dd_off: int = 0
	var best_dd_cnt: int = 0
	for npc_id: String in _personnel_order:
		if not _personnel_records.has(npc_id) or not _personnel_baselines.has(npc_id):
			continue
		var rec := _personnel_records[npc_id] as Dictionary
		var fresh := _build_fresh_personnel_record(_personnel_baselines[npc_id] as Dictionary, null)
		fresh_cache[npc_id] = fresh
		var delta_d: int = int(rec["duty_days"]) - int(fresh["duty_days"])
		var cnt: int = int(dd_counts.get(delta_d, 0)) + 1
		dd_counts[delta_d] = cnt
		if cnt > best_dd_cnt or (cnt == best_dd_cnt and absi(delta_d) < absi(best_dd_off)):
			best_dd_cnt = cnt
			best_dd_off = delta_d

	# 2. Emit minimal per-soldier diff against deterministic fresh baseline (+ common dd_off)
	var diffs_out: Dictionary = {}
	for npc_id: String in _personnel_order:
		if not _personnel_records.has(npc_id):
			continue
		var rec := _personnel_records[npc_id] as Dictionary
		var rec_rank_idx: int = int(rec["rank_index"])
		var rec_qncn: bool = bool(rec["is_qncn"])
		var rec_role: String = str(rec["role_title"])
		var rec_post: String = str(rec["assigned_post_id"])
		var rec_dd: int = int(rec["duty_days"])
		var rec_merit: int = int(rec["merit"])
		var rec_promo: int = int(rec["promoted_count"])
		var rec_rej: int = int(rec.get("rejected_until_day", -1))

		if not fresh_cache.has(npc_id):
			var full_d: Dictionary = {
				"r": rec_rank_idx,
				"d": rec_dd,
				"m": rec_merit,
			}
			if rec_qncn:
				full_d["q"] = 1
			if not rec_role.is_empty():
				full_d["t"] = rec_role
			if rec_post != "default":
				var fp_idx := _get_post_index(rec_post)
				full_d["p"] = fp_idx if fp_idx >= 0 else rec_post
			if rec_promo > 0:
				full_d["c"] = rec_promo
			if rec_rej != -1:
				full_d["j"] = rec_rej
			diffs_out[npc_id] = full_d
			continue

		var fresh := fresh_cache[npc_id] as Dictionary
		var expected_dd: int = maxi(1, int(fresh["duty_days"]) + best_dd_off)
		var diff: Dictionary = {}
		if rec_rank_idx != int(fresh["rank_index"]):
			diff["r"] = rec_rank_idx
		if rec_qncn != bool(fresh["is_qncn"]):
			diff["q"] = 1 if rec_qncn else 0
		if rec_role != str(fresh["role_title"]):
			diff["t"] = rec_role
		if rec_post != str(fresh["assigned_post_id"]):
			var p_idx := _get_post_index(rec_post)
			diff["p"] = p_idx if p_idx >= 0 else rec_post
		if rec_dd != expected_dd:
			diff["d"] = rec_dd
		if rec_promo != 0:
			diff["c"] = rec_promo
		if rec_rej != -1:
			diff["j"] = rec_rej

		var merit_changed: bool = (rec_merit != int(fresh["merit"]))
		if diff.is_empty():
			if merit_changed:
				diffs_out[npc_id] = rec_merit
		else:
			if merit_changed:
				diff["m"] = rec_merit
			diffs_out[npc_id] = diff

	# 3. Compact pending promotion dossiers
	var dossiers_out: Array[Dictionary] = []
	for pd: Dictionary in _personnel_dossiers:
		var pm_v: Variant = pd.get("meta")
		var pm: Dictionary = pm_v as Dictionary if pm_v is Dictionary else {}
		dossiers_out.append({
			"id": str(pd.get("id", "")),
			"n": str(pm.get("npc_id", "")),
		})

	# 4. Compact promotion history (rehydrated from VPA_RANKS + _personnel_baselines on load)
	var hist_out: Array[Dictionary] = []
	for h: Dictionary in _promotion_history:
		var h_nid := str(h.get("npc_id", "")).strip_edges()
		var from_s := str(h.get("from_rank", ""))
		var to_s := str(h.get("to_rank", ""))
		var is_q := from_s.ends_with(" QNCN") or to_s.ends_with(" QNCN")
		var fi := _find_rank_index_from_label(from_s)
		var ti := _find_rank_index_from_label(to_s)
		var h_entry: Dictionary = {
			"id": h_nid,
			"f": fi if fi >= 0 else from_s,
			"t": ti if ti >= 0 else to_s,
			"d": maxi(1, int(h.get("day", 1))),
		}
		if is_q:
			h_entry["q"] = 1
		if h_nid.is_empty() or not _personnel_baselines.has(h_nid):
			h_entry["bn"] = str(h.get("base_name", ""))
			h_entry["u"] = str(h.get("unit_id", "hq"))
		hist_out.append(h_entry)

	var out: Dictionary = {
		"v": 2,
		"ds": _personnel_dossier_seq,
	}
	if best_dd_off != 0:
		out["dd_off"] = best_dd_off
	if not diffs_out.is_empty():
		out["r"] = diffs_out
	if not dossiers_out.is_empty():
		out["pd"] = dossiers_out
	if not hist_out.is_empty():
		out["ph"] = hist_out
	return out


func _restore_personnel_dossiers_from_save(pdict: Dictionary) -> void:
	_personnel_dossiers.clear()
	_personnel_dossier_seq = maxi(1, int(pdict.get("ds", pdict.get("dossier_seq", 1))))
	var pd_v: Variant = pdict.get("pd", pdict.get("personnel_dossiers"))
	if pd_v is Array:
		for item: Variant in (pd_v as Array):
			if _personnel_dossiers.size() >= MAX_PENDING_PERSONNEL_DOSSIERS:
				break
			if not (item is Dictionary):
				continue
			var idict := item as Dictionary
			var pid := str(idict.get("n", idict.get("npc_id", ""))).strip_edges()
			if pid.is_empty():
				var mv: Variant = idict.get("meta")
				if mv is Dictionary:
					pid = str((mv as Dictionary).get("npc_id", "")).strip_edges()
			if pid.is_empty() or not _personnel_records.has(pid) or _has_pending_personnel_dossier(pid):
				continue
			var rec := _personnel_records[pid] as Dictionary
			if not _is_record_eligible_for_promotion(rec):
				continue
			var saved_did := str(idict.get("id", "")).strip_edges()
			_personnel_dossiers.append(_build_personnel_dossier_dict(rec, saved_did))


func _restore_promotion_history_from_save(pdict: Dictionary) -> void:
	_promotion_history.clear()
	var hist_v: Variant = pdict.get("ph", pdict.get("promotion_history"))
	if not (hist_v is Array):
		return
	for h_item: Variant in (hist_v as Array):
		if _promotion_history.size() >= MAX_PROMOTION_HISTORY:
			break
		if not (h_item is Dictionary):
			continue
		var hd := h_item as Dictionary
		if hd.has("from_rank") and hd.has("to_rank") and hd.has("name"):
			_promotion_history.append(hd.duplicate(true))
			continue
		var h_nid := str(hd.get("id", hd.get("npc_id", ""))).strip_edges()
		var base: Dictionary = {}
		if _personnel_baselines.has(h_nid):
			base = _personnel_baselines[h_nid] as Dictionary
		elif _personnel_records.has(h_nid):
			base = _personnel_records[h_nid] as Dictionary
		var q_v: Variant = hd.get("q", base.get("is_qncn", false))
		var is_q: bool = (int(q_v) != 0) if (q_v is int or q_v is float) else bool(q_v)
		var f_v: Variant = hd.get("f", hd.get("from_rank", 0))
		var t_v: Variant = hd.get("t", hd.get("to_rank", 1))
		var from_lbl: String = ""
		if f_v is int or f_v is float:
			from_lbl = _format_rank_with_qncn(str(_get_rank_def_by_index(int(f_v))["label"]), is_q)
		else:
			from_lbl = str(f_v)
		var to_plain: String = ""
		var to_lbl: String = ""
		if t_v is int or t_v is float:
			to_plain = str(_get_rank_def_by_index(int(t_v))["label"])
			to_lbl = _format_rank_with_qncn(to_plain, is_q)
		else:
			to_lbl = str(t_v)
			to_plain = to_lbl.left(to_lbl.length() - 5).strip_edges() if to_lbl.ends_with(" QNCN") else to_lbl
		var title_pfx := str(base.get("title_prefix", ""))
		var base_name := str(hd.get("bn", hd.get("base_name", base.get("base_name", h_nid))))
		var disp_name := str(hd.get("name", ""))
		if disp_name.is_empty():
			disp_name = _format_soldier_display_name(title_pfx, to_plain, is_q, base_name)
		var unit_id := str(hd.get("u", hd.get("unit_id", base.get("unit_id", "hq"))))
		var unit_lbl := str(hd.get("unit_label", base.get("unit_label", _get_unit_label_by_id(unit_id))))
		var day_n := maxi(1, int(hd.get("d", hd.get("day", 1))))
		_promotion_history.append({
			"npc_id": h_nid,
			"name": disp_name,
			"base_name": base_name,
			"from_rank": from_lbl,
			"to_rank": to_lbl,
			"unit_id": unit_id,
			"unit_label": unit_lbl,
			"day": day_n,
		})


func _reset_personnel_state_for_session(resync_live: bool = true) -> void:
	_personnel_records.clear()
	_personnel_dossiers.clear()
	_promotion_history.clear()
	_pending_personnel_save.clear()
	_personnel_dossier_seq = 1
	if resync_live and _living_ai != null and is_instance_valid(_living_ai):
		var npcs_v: Variant = _living_ai.get("npcs")
		if npcs_v is Array and not (npcs_v as Array).is_empty():
			register_military_roster(npcs_v as Array)


func _deserialize_personnel_state(pdict: Dictionary) -> void:
	_personnel_records.clear()
	_personnel_dossiers.clear()
	_promotion_history.clear()
	_personnel_dossier_seq = maxi(1, int(pdict.get("ds", pdict.get("dossier_seq", 1))))
	_restore_promotion_history_from_save(pdict)
	_pending_personnel_save = pdict.duplicate(true)
	if _living_ai != null and is_instance_valid(_living_ai):
		var npcs_v: Variant = _living_ai.get("npcs")
		if npcs_v is Array and not (npcs_v as Array).is_empty():
			register_military_roster(npcs_v as Array)


# ==============================================================================
# SERIALIZATION & NEW-GAME RESET (100% BACKWARD COMPATIBLE WITH OLDER SAVES)
# ==============================================================================
func reset_for_new_game() -> void:
	reset_session_for_new_game()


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
	_reset_personnel_state_for_session(true)
	_pending_patrol_missions_save.clear()
	var pm_new: Node = get_patrol_manager()
	if pm_new != null and is_instance_valid(pm_new) and pm_new.has_method("reset_for_new_game"):
		pm_new.call("reset_for_new_game")
	invalidate_fleet_snapshot()

	civic_tasks_changed.emit()
	logistics_mission_changed.emit({})
	_emit_personnel_changed()
	fleet_status_changed.emit()
	_sync_approval_counts_if_changed(true)


static func _decode_vec3_variant(val: Variant) -> Variant:
	if val is Vector3:
		var v := val as Vector3
		return v if v.is_finite() else null
	if val is Array:
		var arr := val as Array
		if arr.size() >= 3 and (arr[0] is float or arr[0] is int) and (arr[1] is float or arr[1] is int) and (arr[2] is float or arr[2] is int):
			var v := Vector3(float(arr[0]), float(arr[1]), float(arr[2]))
			return v if v.is_finite() else null
	if val is String:
		var s := (val as String).strip_edges()
		if s.begins_with("(") and s.ends_with(")"):
			s = s.substr(1, s.length() - 2)
		var parts := s.split(",")
		if parts.size() == 3:
			var sx := parts[0].strip_edges()
			var sy := parts[1].strip_edges()
			var sz := parts[2].strip_edges()
			if sx.is_valid_float() and sy.is_valid_float() and sz.is_valid_float():
				var v := Vector3(sx.to_float(), sy.to_float(), sz.to_float())
				return v if v.is_finite() else null
	return null


func serialize_state() -> Dictionary:
	var cmd_done: Array[String] = []
	var cmd_dismissed: Array[String] = []
	for t: Dictionary in civic_tasks:
		var st_str := str(t.get("status", "active"))
		if st_str == "done":
			cmd_done.append(str(t.get("id", "")))
		elif st_str == "dismissed":
			cmd_dismissed.append(str(t.get("id", "")))

	var saved_routine_dossiers: Array[Dictionary] = []
	for rd: Dictionary in _routine_dossiers:
		var rid := str(rd.get("id", "")).strip_edges()
		if rid.is_empty():
			continue
		var m_v: Variant = rd.get("meta")
		var m_dict: Dictionary = m_v as Dictionary if m_v is Dictionary else {}
		var kind := str(m_dict.get("kind", "")).strip_edges()
		if not kind.is_empty() and not _find_routine_template_by_kind(kind).is_empty():
			var compact_rd: Dictionary = {"id": rid, "k": kind}
			var route_id := str(m_dict.get("route_id", "")).strip_edges()
			if not route_id.is_empty():
				compact_rd["r"] = route_id
			saved_routine_dossiers.append(compact_rd)
		else:
			var rd_copy: Dictionary = rd.duplicate(true)
			var cm_v: Variant = rd_copy.get("meta")
			if cm_v is Dictionary:
				var cm_d := cm_v as Dictionary
				if cm_d.has("pos") and cm_d["pos"] is Vector3:
					var pv := cm_d["pos"] as Vector3
					cm_d["pos"] = [pv.x, pv.y, pv.z]
			saved_routine_dossiers.append(rd_copy)

	var patrol_missions_state: Dictionary = {}
	var pm_ser: Node = get_patrol_manager()
	if pm_ser != null and is_instance_valid(pm_ser) and pm_ser.has_method("serialize_state"):
		var pm_v: Variant = pm_ser.call("serialize_state")
		if pm_v is Dictionary:
			patrol_missions_state = pm_v as Dictionary
	elif not _pending_patrol_missions_save.is_empty():
		patrol_missions_state = _pending_patrol_missions_save.duplicate(true)

	var logistics_out: Dictionary = {}
	if _logistics_stage != "IDLE" and not _logistics_active_id.is_empty():
		logistics_out["active_id"] = _logistics_active_id
		logistics_out["stage"] = _logistics_stage
		if _logistics_cargo_loaded:
			logistics_out["cargo_loaded"] = true
	if logistics_completed_count > 0:
		logistics_out["completed_count"] = logistics_completed_count
	if not _logistics_completed_ids.is_empty():
		logistics_out["completed_ids"] = _logistics_completed_ids.duplicate()
	if _logistics_mission_cursor > 0:
		logistics_out["cursor"] = _logistics_mission_cursor
	if not _logistics_last_completed_id.is_empty():
		logistics_out["last_completed_id"] = _logistics_last_completed_id

	var out: Dictionary = {
		"approvals": {
			"routine_dossiers": saved_routine_dossiers,
			"approved_count": approvals_completed_count,
			"routine_seq": _routine_seq,
			"template_cursor": _routine_template_cursor,
			"shuffle_bag": _routine_shuffle_bag.duplicate(),
			"last_tpl_idx": _routine_last_tpl_idx,
		},
		"personnel": _serialize_personnel_state(),
	}
	if not active_garrison_order.is_empty():
		out["active_order"] = active_garrison_order
		out["active_order_timer"] = snappedf(active_garrison_timer, 0.1)
	if _last_urgent_supply_day >= 0:
		out["last_urgent_supply_day"] = _last_urgent_supply_day
	if not cmd_done.is_empty():
		out["civic_done"] = cmd_done
	if not cmd_dismissed.is_empty():
		out["civic_dismissed"] = cmd_dismissed
	if not logistics_out.is_empty():
		out["logistics"] = logistics_out
	if not patrol_missions_state.is_empty():
		out["patrol_missions"] = patrol_missions_state
	return out


func deserialize_state(data: Dictionary) -> void:
	_deferred_urgent_until.clear()
	_deferred_urgent_tokens.clear()
	_approval_elapsed = 0.0
	_approval_poll_accum = 0.0
	_morale_shield_refunding = false
	_last_tracked_morale = float(GameState.morale) if (GameState != null and is_instance_valid(GameState)) else -1.0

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
		_reset_personnel_state_for_session(true)
		_pending_patrol_missions_save.clear()
		var pm_empty: Node = get_patrol_manager()
		if pm_empty != null and is_instance_valid(pm_empty) and pm_empty.has_method("reset_for_new_game"):
			pm_empty.call("reset_for_new_game")
		invalidate_fleet_snapshot()
		civic_tasks_changed.emit()
		logistics_mission_changed.emit({})
		_emit_personnel_changed()
		fleet_status_changed.emit()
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
	restore_garrison_order(saved_ord, saved_timer, true)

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
						var compact_kind := str(idict.get("k", "")).strip_edges()
						if compact_kind.is_empty() and not idict.has("title"):
							var dm_probe: Variant = idict.get("meta")
							if dm_probe is Dictionary:
								compact_kind = str((dm_probe as Dictionary).get("kind", "")).strip_edges()
						var matched_tpl := _find_routine_template_by_kind(compact_kind) if not compact_kind.is_empty() else {}
						if not matched_tpl.is_empty():
							var saved_route := str(idict.get("r", "")).strip_edges()
							if saved_route.is_empty() and idict.get("meta") is Dictionary:
								saved_route = str((idict["meta"] as Dictionary).get("route_id", "")).strip_edges()
							_routine_dossiers.append(_build_routine_dossier_from_template(matched_tpl, rid, saved_route))
						else:
							var clean_d: Dictionary = idict.duplicate(true)
							clean_d["tier"] = int(clean_d.get("tier", 2))
							clean_d["urgent"] = bool(clean_d.get("urgent", false))
							var dm_v: Variant = clean_d.get("meta")
							if dm_v is Dictionary:
								var dm := dm_v as Dictionary
								if dm.has("pos"):
									var decoded_pos: Variant = _decode_vec3_variant(dm["pos"])
									if decoded_pos is Vector3:
										dm["pos"] = decoded_pos as Vector3
									else:
										dm.erase("pos")
							_routine_dossiers.append(clean_d)
		_routine_spawn_timer = 0.0
		_routine_last_tpl_idx = int(ad.get("last_tpl_idx", -1))
		_routine_shuffle_bag.clear()
		var bag_v: Variant = ad.get("shuffle_bag")
		if bag_v is Array:
			var n_tpl := ROUTINE_DOSSIER_TEMPLATES.size()
			for bv: Variant in (bag_v as Array):
				var bi := int(bv)
				if bi >= 0 and bi < n_tpl and not _routine_shuffle_bag.has(bi):
					_routine_shuffle_bag.append(bi)
		if _routine_shuffle_bag.is_empty():
			_refill_routine_shuffle_bag(_routine_last_tpl_idx)
	else:
		approvals_completed_count = 0
		_seed_initial_routine_dossiers()

	# 4. V8.2.0 Military Personnel, Rank & Promotion State (100% backward-compatible with v6 saves!)
	var pers_v: Variant = data.get("personnel")
	if pers_v is Dictionary and not (pers_v as Dictionary).is_empty():
		_deserialize_personnel_state(pers_v as Dictionary)
	else:
		_reset_personnel_state_for_session(true)

	# 5. V8.8.0 Air-Sea Patrol Missions State (100% backward-compatible with v1..v8 saves!)
	_pending_patrol_missions_save.clear()
	var pm_data_v: Variant = data.get("patrol_missions")
	var pm_node: Node = get_patrol_manager()
	if pm_data_v is Dictionary and not (pm_data_v as Dictionary).is_empty():
		if pm_node != null and is_instance_valid(pm_node) and pm_node.has_method("deserialize_state"):
			pm_node.call("deserialize_state", pm_data_v as Dictionary)
		else:
			_pending_patrol_missions_save = (pm_data_v as Dictionary).duplicate(true)
	else:
		if pm_node != null and is_instance_valid(pm_node) and pm_node.has_method("reset_for_new_game"):
			pm_node.call("reset_for_new_game")

	invalidate_fleet_snapshot()
	civic_tasks_changed.emit()
	logistics_mission_changed.emit(get_active_logistics_mission())
	_emit_personnel_changed()
	fleet_status_changed.emit()
	_sync_approval_counts_if_changed(true)
